#!/usr/bin/env bash
set -euo pipefail
out="${1:-/tmp/cva6_sbi}"
rm -rf "$out" && mkdir -p "$out"
root="$(cd "$(dirname "$0")/.." && pwd)"

OPENSBI_BIN="${OPENSBI_BIN:-}"
if [ -z "$OPENSBI_BIN" ]; then
  for cand in /usr/share/qemu/opensbi-riscv64-generic-fw_dynamic.bin /usr/lib/riscv64-linux-gnu/opensbi/generic/fw_dynamic.bin; do
    [ -f "$cand" ] && { OPENSBI_BIN="$cand"; break; }
  done
fi
[ -f "$OPENSBI_BIN" ] || { echo "Missing OpenSBI fw_dynamic.bin at $OPENSBI_BIN" >&2; exit 1; }

dtc -I dts -O dtb -o "$out/virt.dtb" "$root/htest/sbi_virt.dts" 2>/dev/null

riscv64-unknown-elf-gcc -march=rv64imac -mabi=lp64 -mcmodel=medany -Os -ffreestanding -nostdlib \
  -Wl,-Ttext=0x80200000 "$root/htest/sbi_payload.S" -o "$out/payload.elf"
riscv64-unknown-elf-objcopy -O binary "$out/payload.elf" "$out/payload.bin"

cat > "$out/boot0.S" <<'ASM'
.section .text
.globl _start
_start:
  li a0, 0
  li a1, 0x803f0000
  li a2, 0x803ff000
  li t0, 0x80000000
  jr t0
ASM
riscv64-unknown-elf-gcc -march=rv64imac -mabi=lp64 -mcmodel=medany -Os -ffreestanding -nostdlib \
  -Wl,-Ttext=0x803fe000 "$out/boot0.S" -o "$out/boot0.elf"
riscv64-unknown-elf-objcopy -O binary "$out/boot0.elf" "$out/boot0.bin"

python3 - "$out/boot0.bin" "$OPENSBI_BIN" "$out/payload.bin" "$out/virt.dtb" "$out/sbi.hex" <<'PY'
import pathlib, struct, sys

mem = bytearray(4 * 1024 * 1024)
def load(off, data):
    assert off + len(data) <= len(mem)
    mem[off:off + len(data)] = data

load(0x000000, pathlib.Path(sys.argv[2]).read_bytes())  # 0x8000_0000: OpenSBI fw_dynamic
load(0x3fe000, pathlib.Path(sys.argv[1]).read_bytes())  # 0x803F_E000: boot0
load(0x200000, pathlib.Path(sys.argv[3]).read_bytes())  # 0x8020_0000: S-mode payload
load(0x3f0000, pathlib.Path(sys.argv[4]).read_bytes())  # 0x803F_0000: DTB

# fw_dynamic_info at 0x803F_F000: magic, version=2, next_addr, next_mode=1 (S), options=0, boot_hart=0
info = struct.pack("<QQQQQQ", 0x4942534F, 2, 0x80200000, 1, 0, 0)
load(0x3ff000, info)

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
"$VERILATOR_BIN" --binary --timing -j 0 \
  -Wno-lint -Wno-SELRANGE -Wno-REDEFMACRO -Wno-UNOPTFLAT -Wno-BLKANDNBLK \
  -Wno-BLKSEQ -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-CASEINCOMPLETE -Wno-IMPLICIT \
  -Wno-ASCRANGE -Wno-LITENDIAN -Wno-fatal \
  --Mdir "$out/obj" -o "$out/sim" --top-module tb_sbi \
  "${vargs[@]}" "$root/htest/tb_sbi.sv"

(cd "$out" && "$out/sim" +hex="$out/sbi.hex") | tee "$out/sbi.log"
grep -q "OpenSBI v" "$out/sbi.log"
grep -q "OPENSBI_CVA6_RTL_PASS impl=1" "$out/sbi.log"
