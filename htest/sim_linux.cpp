#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <string>
#include <vector>
#include "Vtb_linux.h"
#include "verilated.h"

static constexpr size_t RAM_BYTES = 32u * 1024u * 1024u;
static std::vector<uint64_t> g_ram(RAM_BYTES / 8, 0);
static volatile bool g_done = false;
static int g_exit_code = 0;
static std::string g_stop_on;
static std::string g_uart_buf;

extern "C" {
uint64_t dpi_ram_read64(uint64_t off) {
    size_t idx = (off >> 3);
    return (idx < g_ram.size()) ? g_ram[idx] : 0ULL;
}

void dpi_ram_write64(uint64_t off, uint64_t data, uint8_t strb) {
    size_t idx = (off >> 3);
    if (idx >= g_ram.size()) return;
    if (strb == 0xFF) {
        g_ram[idx] = data;
        return;
    }
    uint64_t cur = g_ram[idx];
    uint64_t mask = 0;
    for (int b = 0; b < 8; ++b) {
        if (strb & (1u << b)) mask |= (0xFFULL << (b * 8));
    }
    g_ram[idx] = (cur & ~mask) | (data & mask);
}

void dpi_uart_tx(uint8_t ch) {
    std::putchar(static_cast<int>(ch));
    std::fflush(stdout);
    if (!g_stop_on.empty() && !g_done) {
        g_uart_buf.push_back(static_cast<char>(ch));
        if (g_uart_buf.size() > 4096) {
            g_uart_buf.erase(0, g_uart_buf.size() - 2048);
        }
        if (g_uart_buf.find(g_stop_on) != std::string::npos) {
            g_exit_code = 0;
            g_done = true;
        }
    }
}

void dpi_sim_exit(int code) {
    g_exit_code = code;
    g_done = true;
}
}

static bool load_bin(const char *path, uint64_t paddr) {
    std::ifstream ifs(path, std::ios::binary | std::ios::ate);
    if (!ifs) return false;
    std::streamsize sz = ifs.tellg();
    ifs.seekg(0, std::ios::beg);
    if (paddr < 0x80000000ULL || (paddr - 0x80000000ULL) + static_cast<uint64_t>(sz) > RAM_BYTES) {
        std::fprintf(stderr, "load_bin out of range: %s at 0x%llx (%lld bytes)\n",
                     path, static_cast<unsigned long long>(paddr), static_cast<long long>(sz));
        return false;
    }
    uint8_t *dst = reinterpret_cast<uint8_t *>(g_ram.data()) + (paddr - 0x80000000ULL);
    return static_cast<bool>(ifs.read(reinterpret_cast<char *>(dst), sz));
}

int main(int argc, char **argv) {
    Verilated::commandArgs(argc, argv);
    const char *sbi_path = nullptr;
    const char *img_path = nullptr;
    const char *dtb_path = nullptr;
    const char *boot0_path = nullptr;
    const char *fwinfo_path = nullptr;
    uint64_t max_cyc = 40000000ULL;

    for (int i = 1; i < argc; ++i) {
        std::string a(argv[i]);
        if (a.rfind("+sbi=", 0) == 0) sbi_path = argv[i] + 5;
        else if (a.rfind("+kernel=", 0) == 0) img_path = argv[i] + 8;
        else if (a.rfind("+dtb=", 0) == 0) dtb_path = argv[i] + 5;
        else if (a.rfind("+boot0=", 0) == 0) boot0_path = argv[i] + 7;
        else if (a.rfind("+fwinfo=", 0) == 0) fwinfo_path = argv[i] + 8;
        else if (a.rfind("+max_cyc=", 0) == 0) max_cyc = std::strtoull(argv[i] + 9, nullptr, 10);
        else if (a.rfind("+stop_on=", 0) == 0) g_stop_on = argv[i] + 9;
    }

    if (!sbi_path || !img_path || !dtb_path || !boot0_path || !fwinfo_path) {
        std::fprintf(stderr, "Usage: %s +sbi=... +kernel=... +dtb=... +boot0=... +fwinfo=...\n", argv[0]);
        return 2;
    }
    if (!load_bin(sbi_path, 0x80000000ULL) ||
        !load_bin(img_path, 0x80200000ULL) ||
        !load_bin(dtb_path, 0x81F00000ULL) ||
        !load_bin(boot0_path, 0x81FE0000ULL) ||
        !load_bin(fwinfo_path, 0x81FF0000ULL)) {
        return 2;
    }

    auto *top = new Vtb_linux;
    top->clk_i = 0;
    top->rst_ni = 0;
    for (int i = 0; i < 16; ++i) {
        top->clk_i ^= 1;
        top->eval();
    }
    top->rst_ni = 1;

    uint64_t cyc = 0;
    while (!g_done && !Verilated::gotFinish() && cyc < max_cyc) {
        top->clk_i = 1;
        top->eval();
        top->clk_i = 0;
        top->eval();
        ++cyc;
        if ((cyc % 2000000ULL) == 0ULL) {
            std::fprintf(stderr, "HB cyc=%llu pc=0x%016llx\n",
                         static_cast<unsigned long long>(cyc),
                         static_cast<unsigned long long>(top->pc_o));
            std::fflush(stderr);
        }
    }
    if (!g_done) {
        std::fprintf(stderr, "TIMEOUT cyc=%llu pc=0x%016llx\n",
                     static_cast<unsigned long long>(cyc),
                     static_cast<unsigned long long>(top->pc_o));
        delete top;
        return 1;
    }
    std::fprintf(stderr, "LINUX_SIM_DONE cyc=%llu code=%d\n",
                 static_cast<unsigned long long>(cyc), g_exit_code);
    delete top;
    return g_exit_code;
}
