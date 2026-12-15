#!/usr/bin/env bash
set -euo pipefail
out="${1:-/tmp/cva6_uboot}"
rm -rf "$out" && mkdir -p "$out"
root="$(cd "$(dirname "$0")/.." && pwd)"

if [ ! -f "$root/gen/cva6_config_pkg.sv" ]; then
  mkdir -p "$root/gen"
  python3 - "$root" <<'PY'
import pathlib, sys, yaml
cv = pathlib.Path(sys.argv[1])
d = yaml.safe_load((cv / "ip.yaml").read_text())
p = (d.get("params") or {}).get("cfg") or {}
presets = ((d.get("presets") or {}).get("cfg") or {}) if isinstance(d.get("presets"), dict) else {}
lines = ["// Auto-generated default CVA6 configuration package", "package cva6_config_pkg;"]
for k, v in (d.get("params") or {}).items():
    if isinstance(v, dict) and "default" in v and k not in ("cfg", "dataUserWidth", "fetchUserWidth"):
        dv = v["default"]
        if isinstance(dv, bool):
            lines.append(f"  localparam bit {k} = 1'b{1 if dv else 0};")
        elif isinstance(dv, int):
            lines.append(f"  localparam int {k} = {dv};")
lines.append("endpackage")
(cv / "gen/cva6_config_pkg.sv").write_text("\n".join(lines) + "\n")
PY
fi

OPENSBI_BIN="${OPENSBI_BIN:-}"
for cand in /usr/share/qemu/opensbi-riscv64-generic-fw_dynamic.bin /usr/lib/riscv64-linux-gnu/opensbi/generic/fw_dynamic.bin; do
  [ -z "$OPENSBI_BIN" ] && [ -f "$cand" ] && OPENSBI_BIN="$cand"
done
[ -f "$OPENSBI_BIN" ] || { echo "Missing OpenSBI fw_dynamic.bin" >&2; exit 1; }

UBOOT_BIN="${UBOOT_BIN:-/usr/lib/u-boot/qemu-riscv64_smode/u-boot.bin}"
[ -f "$UBOOT_BIN" ] || { echo "Missing U-Boot binary at $UBOOT_BIN" >&2; exit 1; }

dtc -I dts -O dtb -o "$out/virt.dtb" "$root/htest/linux_virt.dts" 2>/dev/null

cat > "$out/boot0.S" <<'ASM'
.section .text
.globl _start
_start:
  li a0, 0
  li a1, 0x81f00000
  li a2, 0x81ff0000
  li t0, 0x80000000
  jr t0
ASM
riscv64-unknown-elf-gcc -march=rv64imac -mabi=lp64 -mcmodel=medany -Os -ffreestanding -nostdlib \
  -Wl,-Ttext=0x81fe0000 "$out/boot0.S" -o "$out/boot0.elf"
riscv64-unknown-elf-objcopy -O binary "$out/boot0.elf" "$out/boot0.bin"

python3 - "$out/fwinfo.bin" <<'PY'
import pathlib, struct, sys
pathlib.Path(sys.argv[1]).write_bytes(struct.pack("<QQQQQQ", 0x4942534F, 2, 0x80200000, 1, 0, 0))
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
"$VERILATOR_BIN" --cc --exe --build --no-timing -O3 -j 0 \
  -Wno-lint -Wno-SELRANGE -Wno-REDEFMACRO -Wno-UNOPTFLAT -Wno-BLKANDNBLK \
  -Wno-BLKSEQ -Wno-WIDTHEXPAND -Wno-WIDTHTRUNC -Wno-CASEINCOMPLETE -Wno-IMPLICIT \
  -Wno-ASCRANGE -Wno-LITENDIAN -Wno-fatal \
  --Mdir "$out/obj" -o "$out/sim" --top-module tb_linux \
  "${vargs[@]}" "$root/htest/tb_linux.sv" "$root/htest/sim_linux.cpp"

"$out/sim" \
  +sbi="$OPENSBI_BIN" \
  +kernel="$UBOOT_BIN" \
  +dtb="$out/virt.dtb" \
  +boot0="$out/boot0.bin" \
  +fwinfo="$out/fwinfo.bin" \
  +max_cyc="${MAX_CYC:-30000000}" \
  "+stop_on=Hit any key to stop autoboot" | tee "$out/uboot.log"

grep -q "OpenSBI v" "$out/uboot.log"
grep -q "U-Boot 202" "$out/uboot.log"
grep -q "DRAM:" "$out/uboot.log"
echo "UBOOT_CVA6_RTL_PASS"
