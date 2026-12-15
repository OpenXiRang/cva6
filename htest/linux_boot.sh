#!/usr/bin/env bash
set -euo pipefail
out="${1:-/tmp/cva6_linux}"
cache="${LINUX_CACHE:-/tmp/linux_build}"
kver="${LINUX_VER:-6.12.9}"
root="$(cd "$(dirname "$0")/.." && pwd)"

mkdir -p "$out" "$cache"

OPENSBI_BIN="${OPENSBI_BIN:-}"
if [ -z "$OPENSBI_BIN" ]; then
  for cand in /usr/share/qemu/opensbi-riscv64-generic-fw_dynamic.bin /usr/lib/riscv64-linux-gnu/opensbi/generic/fw_dynamic.bin; do
    [ -f "$cand" ] && { OPENSBI_BIN="$cand"; break; }
  done
fi
[ -f "$OPENSBI_BIN" ] || { echo "Missing OpenSBI fw_dynamic.bin" >&2; exit 1; }

IMAGE_BIN="${LINUX_IMAGE:-$cache/Image-$kver}"
if [ ! -f "$IMAGE_BIN" ]; then
  src="$cache/linux-$kver"
  if [ ! -d "$src" ]; then
    tb="$cache/linux-$kver.tar.xz"
    if [ ! -f "$tb" ]; then
      echo "Downloading Linux $kver..."
      curl -fSL --retry 3 "https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-$kver.tar.xz" -o "$tb"
    fi
    tar -xf "$tb" -C "$cache"
  fi
  mkdir -p "$cache/initramfs"
  riscv64-linux-gnu-gcc -march=rv64imac -mabi=lp64 -nostdlib -static -Os "$root/htest/init.S" -o "$cache/initramfs/init"
  chmod +x "$cache/initramfs/init"
  cat > "$cache/initramfs.list" <<EOF
dir /dev 0755 0 0
nod /dev/console 0600 0 0 c 5 1
file /init $cache/initramfs/init 0755 0 0
EOF

  make -C "$src" O="$cache/kbuild" ARCH=riscv CROSS_COMPILE=riscv64-linux-gnu- tinyconfig
  cat "$root/htest/cva6_tiny.config" > "$cache/kbuild/fragment.config"
  echo "CONFIG_INITRAMFS_SOURCE=\"$cache/initramfs.list\"" >> "$cache/kbuild/fragment.config"
  KCONFIG_CONFIG="$cache/kbuild/.config" "$src/scripts/kconfig/merge_config.sh" -m -O "$cache/kbuild" "$cache/kbuild/.config" "$cache/kbuild/fragment.config"
  make -C "$src" O="$cache/kbuild" ARCH=riscv CROSS_COMPILE=riscv64-linux-gnu- olddefconfig
  grep -q "^CONFIG_SERIAL_8250_CONSOLE=y" "$cache/kbuild/.config"
  make -C "$src" O="$cache/kbuild" ARCH=riscv CROSS_COMPILE=riscv64-linux-gnu- -j"$(nproc)" Image
  cp "$cache/kbuild/arch/riscv/boot/Image" "$IMAGE_BIN"
  ls -lh "$IMAGE_BIN"
fi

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
  +kernel="$IMAGE_BIN" \
  +dtb="$out/virt.dtb" \
  +boot0="$out/boot0.bin" \
  +fwinfo="$out/fwinfo.bin" \
  +max_cyc="${MAX_CYC:-60000000}" | tee "$out/linux.log"

grep -q "OpenSBI v" "$out/linux.log"
grep -q "Linux version" "$out/linux.log"
grep -q "LINUX_CVA6_RTL_INIT_PASS" "$out/linux.log"
