#!/usr/bin/env bash
set -euo pipefail
out="${1:-/tmp/cva6_rustsbi}"
rm -rf "$out" && mkdir -p "$out"
root="$(cd "$(dirname "$0")/.." && pwd)"

RUSTSBI_BIN="${RUSTSBI_BIN:-/tmp/os-cache/rustsbi-qemu.bin}"
if [ ! -s "$RUSTSBI_BIN" ]; then
  mkdir -p "$(dirname "$RUSTSBI_BIN")"
  curl -fsSL -o /tmp/rustsbi-qemu-release.zip     "https://github.com/rustsbi/rustsbi-qemu/releases/download/v0.1.1/rustsbi-qemu-release.zip"
  python3 -c 'import zipfile, sys; zipfile.ZipFile("/tmp/rustsbi-qemu-release.zip").extract("rustsbi-qemu.bin", sys.argv[1])' "$(dirname "$RUSTSBI_BIN")"
  rm -f /tmp/rustsbi-qemu-release.zip
fi

dtc -I dts -O dtb -o "$out/virt.dtb" "$root/htest/sbi_virt.dts" 2>/dev/null

cat > "$out/payload.S" <<'ASM'
.section .text.init
.globl _start
_start:
  li a7, 0x10
  li a6, 0
  ecall
  bnez a0, fail

  li a7, 0x10
  li a6, 1
  ecall
  bnez a0, fail
  li t0, 4
  bne a1, t0, fail

  la s0, msg_pass
1:
  lbu a0, 0(s0)
  beqz a0, 2f
  li a7, 1
  ecall
  addi s0, s0, 1
  j 1b
2:
  li t0, 0x10001000
  li t1, 1
  sw t1, 0(t0)
fail:
  wfi
  j fail

.section .rodata
msg_pass:
  .asciz "RUSTSBI_CVA6_RTL_PASS impl=4\n"
ASM

riscv64-unknown-elf-gcc -march=rv64imac -mabi=lp64 -mcmodel=medany -Os -ffreestanding -nostdlib   -Wl,-Ttext=0x80200000 "$out/payload.S" -o "$out/payload.elf"
riscv64-unknown-elf-objcopy -O binary "$out/payload.elf" "$out/payload.bin"

cat > "$out/boot0.S" <<'ASM'
.section .text
.globl _start
_start:
  li a0, 0
  li a1, 0x803f0000
  li t0, 0x80000000
  jr t0
ASM
riscv64-unknown-elf-gcc -march=rv64imac -mabi=lp64 -mcmodel=medany -Os -ffreestanding -nostdlib   -Wl,-Ttext=0x803fe000 "$out/boot0.S" -o "$out/boot0.elf"
riscv64-unknown-elf-objcopy -O binary "$out/boot0.elf" "$out/boot0.bin"

python3 - "$out/boot0.bin" "$RUSTSBI_BIN" "$out/payload.bin" "$out/virt.dtb" "$out/sbi.hex" <<'PY'
import pathlib, sys

mem = bytearray(4 * 1024 * 1024)
def load(off, data):
    assert off + len(data) <= len(mem), f"overlap/oob off={off:#x} len={len(data):#x}"
    mem[off:off + len(data)] = data

load(0x000000, pathlib.Path(sys.argv[2]).read_bytes())  # 0x8000_0000: RustSBI
load(0x3fe000, pathlib.Path(sys.argv[1]).read_bytes())  # 0x803F_E000: boot0
load(0x200000, pathlib.Path(sys.argv[3]).read_bytes())  # 0x8020_0000: S-mode payload
load(0x3f0000, pathlib.Path(sys.argv[4]).read_bytes())  # 0x803F_0000: DTB

with open(sys.argv[5], "w") as f:
    for i in range(0, len(mem), 8):
        w = int.from_bytes(mem[i:i+8], "little")
        f.write(f"{w:016x}\n")
PY

mapfile -t vargs < <(python3 - "$root" <<'PY'
import pathlib, sys, yaml
cv = pathlib.Path(sys.argv[1])
d = yaml.safe_load((cv / "ip.yaml").read_text())
em = d["emit"][0]
defs = em.get("defines") or []
if isinstance(defs, dict):
    for k, v in defs.items():
        if k == "VERILATOR": continue
        print(f"-D{k}={v}" if v not in (None, True, "") else f"-D{k}")
elif isinstance(defs, list):
    for item in defs:
        if isinstance(item, str) and item not in ("VERILATOR", "-DVERILATOR"):
            print(item if item.startswith("-D") else f"-D{item}")
for inc in (em.get("includes") or []):
    print(f"-I{cv / inc}")
rtls = [r for r in (em.get("rtl") or []) if isinstance(r, str)]
for r in rtls:
    if "pkg" in r: print(str(cv / r))
for r in rtls:
    if "pkg" not in r: print(str(cv / r))
PY
)

VERILATOR_BIN=/usr/bin/verilator
[ -x "$VERILATOR_BIN" ] || VERILATOR_BIN=verilator
"$VERILATOR_BIN" --binary --timing -j 0   -Wno-lint -Wno-SELRANGE -Wno-REDEFMACRO -Wno-UNOPTFLAT -Wno-BLKANDNBLK   -Wno-BLKSEQ -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-CASEINCOMPLETE -Wno-IMPLICIT   -Wno-ASCRANGE -Wno-LITENDIAN -Wno-fatal   --Mdir "$out/obj" -o "$out/sim" --top-module tb_sbi   "${vargs[@]}" "$root/htest/tb_sbi.sv"

(cd "$out" && timeout 180 "$out/sim" +hex="$out/sbi.hex") | tee "$out/sbi.log"
grep -q "RustSBI" "$out/sbi.log"
grep -q "RUSTSBI_CVA6_RTL_PASS impl=4" "$out/sbi.log"
