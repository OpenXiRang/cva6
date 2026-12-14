#!/usr/bin/env bash
set -euo pipefail
out="${1:-/tmp/cva6_rtos}"
rm -rf "$out" && mkdir -p "$out"
root="$(cd "$(dirname "$0")/.." && pwd)"

FK="${FREERTOS_KERNEL:-/tmp/os-cache/FreeRTOS-Kernel}"
if [ ! -d "$FK/portable/GCC/RISC-V" ]; then
  mkdir -p "$(dirname "$FK")"
  git clone --depth=1 https://github.com/FreeRTOS/FreeRTOS-Kernel.git "$FK"
fi

riscv64-unknown-elf-gcc -march=rv64imac_zicsr -mabi=lp64 -mcmodel=medany -Os -ffreestanding -nostdlib \
  -DportasmHANDLE_INTERRUPT=0 -I"$root/htest" -I"$root/htest/include" -I"$FK/include" \
  -I"$FK/portable/GCC/RISC-V" \
  -I"$FK/portable/GCC/RISC-V/chip_specific_extensions/RV32I_CLINT_no_extensions" \
  -T "$root/htest/rtos.ld" \
  "$root/htest/rtos_start.S" "$root/htest/rtos_app.c" \
  "$FK/tasks.c" "$FK/queue.c" "$FK/list.c" \
  "$FK/portable/MemMang/heap_4.c" \
  "$FK/portable/GCC/RISC-V/port.c" \
  "$FK/portable/GCC/RISC-V/portASM.S" \
  -lgcc -o "$out/rtos.elf"

riscv64-unknown-elf-size "$out/rtos.elf"
riscv64-unknown-elf-objcopy -O binary "$out/rtos.elf" "$out/rtos.bin"
python3 - "$out/rtos.bin" "$out/rtos.hex" <<'HEXPY'
import sys
b = open(sys.argv[1], "rb").read()
b += b"\x00" * ((-len(b)) % 8)
with open(sys.argv[2], "w") as out:
    for i in range(0, len(b), 8):
        out.write(f"{int.from_bytes(b[i:i+8], 'little'):016x}\n")
HEXPY

mapfile -t vargs < <(python3 - "$root" <<'PY'
import pathlib, sys, yaml
cv = pathlib.Path(sys.argv[1])
d = yaml.safe_load((cv / "ip.yaml").read_text())
em = d["emit"][0]
defs = em.get("defines") or []
if isinstance(defs, dict):
    for k, v in defs.items():
        if k == "VERILATOR":
            continue
        print(f"-D{k}={v}" if v not in (None, True, "") else f"-D{k}")
elif isinstance(defs, list):
    for item in defs:
        if isinstance(item, str) and item not in ("VERILATOR", "-DVERILATOR"):
            print(item if item.startswith("-D") else f"-D{item}")
for inc in (em.get("includes") or []):
    print(f"-I{cv / inc}")
rtls = [r for r in (em.get("rtl") or []) if isinstance(r, str)]
for r in rtls:
    if "pkg" in r:
        print(str(cv / r))
for r in rtls:
    if "pkg" not in r:
        print(str(cv / r))
PY
)
verilator --binary --timing -j 0 \
  -Wno-lint -Wno-SELRANGE -Wno-REDEFMACRO -Wno-UNOPTFLAT -Wno-BLKANDNBLK \
  -Wno-BLKSEQ -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-CASEINCOMPLETE -Wno-IMPLICIT \
  -Wno-ASCRANGE -Wno-LITENDIAN -Wno-fatal \
  --Mdir "$out/obj" -o "$out/sim" --top-module tb_rtos \
  "${vargs[@]}" "$root/htest/tb_rtos.sv"
(cd "$out" && "$out/sim") | tee "$out/sim.log"
grep -q "FREERTOS_CVA6_RTL_PASS" "$out/sim.log"
