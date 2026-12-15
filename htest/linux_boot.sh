#!/usr/bin/env bash
set -euo pipefail
out="${1:-/tmp/cva6_linux}"
cache="${LINUX_CACHE:-/tmp/linux_build}"
kver="${LINUX_VER:-6.12.9}"
root="$(cd "$(dirname "$0")/.." && pwd)"

mkdir -p "$out" "$cache"
if [ ! -f "$root/gen/cva6_config_pkg.sv" ]; then
  mkdir -p "$root/gen"
  cat > "$root/gen/cva6_config_pkg.sv" <<'SVPKG'
// 息壤按解出来的旋钮生成，别手改。模板 third_party/cva6/core/include/cv64a6_imafdc_sv39_config_pkg.sv
// 换了 99 处

// Copyright 2021 Thales DIS design services SAS
//
// Licensed under the Solderpad Hardware Licence, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// SPDX-License-Identifier: Apache-2.0 WITH SHL-2.0
// You may obtain a copy of the License at https://solderpad.org/licenses/
//
// Original Author: Jean-Roch COULON - Thales


package cva6_config_pkg;

  localparam CVA6ConfigXlen = 64;

  localparam CVA6ConfigRVF = 1;
  localparam CVA6ConfigRVD = 1;
  localparam CVA6ConfigF16En = 0;
  localparam CVA6ConfigF16AltEn = 0;
  localparam CVA6ConfigF8En = 0;
  localparam CVA6ConfigFVecEn = 0;

  localparam CVA6ConfigCvxifEn = 1;
  localparam CVA6ConfigCExtEn = 1;
  localparam CVA6ConfigZcbExtEn = 1;
  localparam CVA6ConfigZcmpExtEn = 0;
  localparam CVA6ConfigAExtEn = 1;
  localparam CVA6ConfigHExtEn = 0;  // always disabled
  localparam CVA6ConfigBExtEn = 1;
  localparam CVA6ConfigVExtEn = 0;
  localparam CVA6ConfigRVZiCond = 1;

  localparam CVA6ConfigAxiIdWidth = 4;
  localparam CVA6ConfigAxiAddrWidth = 64;
  localparam CVA6ConfigAxiDataWidth = 64;
  localparam CVA6ConfigFetchUserEn = 0;
  localparam CVA6ConfigFetchUserWidth = 64;
  localparam CVA6ConfigDataUserEn = 0;
  localparam CVA6ConfigDataUserWidth = 64;

  localparam CVA6ConfigIcacheByteSize = 16384;
  localparam CVA6ConfigIcacheSetAssoc = 4;
  localparam CVA6ConfigIcacheLineWidth = 128;
  localparam CVA6ConfigDcacheByteSize = 32768;
  localparam CVA6ConfigDcacheSetAssoc = 8;
  localparam CVA6ConfigDcacheLineWidth = 128;

  localparam CVA6ConfigDcacheFlushOnFence = 0;
  localparam CVA6ConfigDcacheFlushOnFenceI = 0;
  localparam CVA6ConfigDcacheInvalidateOnFlush = 0;

  localparam CVA6ConfigDcacheIdWidth = 1;
  localparam CVA6ConfigMemTidWidth = 2;

  localparam CVA6ConfigWtDcacheWbufDepth = 8;

  localparam CVA6ConfigNrScoreboardEntries = 8;

  localparam CVA6ConfigNrLoadPipeRegs = 1;
  localparam CVA6ConfigNrStorePipeRegs = 0;
  localparam CVA6ConfigNrLoadBufEntries = 2;

  localparam CVA6ConfigRASDepth = 2;
  localparam CVA6ConfigBTBEntries = 32;
  localparam CVA6ConfigBHTEntries = 128;

  localparam CVA6ConfigTvalEn = 1;

  localparam CVA6ConfigNrPMPEntries = 8;

  localparam CVA6ConfigPerfCounterEn = 1;

  localparam config_pkg::cache_type_t CVA6ConfigDcacheType = config_pkg::WT;

  localparam CVA6ConfigMmuPresent = 1;

  localparam CVA6ConfigRvfiTrace = 1;

  localparam config_pkg::cva6_user_cfg_t cva6_cfg = '{
      XLEN: unsigned'(CVA6ConfigXlen),
      VLEN: unsigned'(64),
      FpgaEn: bit'(0),  // for Xilinx and Altera
      FpgaAlteraEn: bit'(0),  // for Altera (only)
      TechnoCut: bit'(0),
      SuperscalarEn: bit'(0),
      ALUBypass: bit'(0),
      NrCommitPorts: unsigned'(2),
      AxiAddrWidth: unsigned'(CVA6ConfigAxiAddrWidth),
      AxiDataWidth: unsigned'(CVA6ConfigAxiDataWidth),
      AxiIdWidth: unsigned'(CVA6ConfigAxiIdWidth),
      AxiUserWidth: unsigned'(CVA6ConfigDataUserWidth),
      MemTidWidth: unsigned'(CVA6ConfigMemTidWidth),
      NrLoadBufEntries: unsigned'(CVA6ConfigNrLoadBufEntries),
      RVF: bit'(CVA6ConfigRVF),
      RVD: bit'(CVA6ConfigRVD),
      XF16: bit'(CVA6ConfigF16En),
      XF16ALT: bit'(CVA6ConfigF16AltEn),
      XF8: bit'(CVA6ConfigF8En),
      RVA: bit'(CVA6ConfigAExtEn),
      RVB: bit'(CVA6ConfigBExtEn),
      ZKN: bit'(1),
      RVV: bit'(CVA6ConfigVExtEn),
      RVC: bit'(CVA6ConfigCExtEn),
      RVH: bit'(CVA6ConfigHExtEn),
      RVZCB: bit'(CVA6ConfigZcbExtEn),
      RVZCMT: bit'(0),
      RVZCMP: bit'(CVA6ConfigZcmpExtEn),
      XFVec: bit'(CVA6ConfigFVecEn),
      CvxifEn: bit'(CVA6ConfigCvxifEn),
      CoproType: config_pkg::COPRO_NONE,
      RVZiCond: bit'(CVA6ConfigRVZiCond),
      RVZiCbom: bit'(0),
      RVZicntr: bit'(1),
      RVZihpm: bit'(1),
      NrScoreboardEntries: unsigned'(CVA6ConfigNrScoreboardEntries),
      PerfCounterEn: bit'(CVA6ConfigPerfCounterEn),
      MmuPresent: bit'(CVA6ConfigMmuPresent),
      RVS: bit'(1),
      RVU: bit'(1),
      SoftwareInterruptEn: bit'(1),
      HaltAddress: 2048,
      ExceptionAddress: 2056,
      RASDepth: unsigned'(CVA6ConfigRASDepth),
      BTBEntries: unsigned'(CVA6ConfigBTBEntries),
      BPType: config_pkg::BHT,
      BHTEntries: unsigned'(CVA6ConfigBHTEntries),
      BHTHist: unsigned'(3),
      DmBaseAddress: 0,
      TvalEn: bit'(CVA6ConfigTvalEn),
      DirectVecOnly: bit'(0),
      NrPMPEntries: unsigned'(CVA6ConfigNrPMPEntries),
      PMPCfgRstVal: {64{64'h0}},
      PMPAddrRstVal: {64{64'h0}},
      PMPEntryReadOnly: 0,
      PMPNapotEn: bit'(1),
      NOCType: config_pkg::NOC_TYPE_AXI4_ATOP,
      NrNonIdempotentRules: unsigned'(2),
      NonIdempotentAddrBase: 1024'({64'b0, 64'b0}),
      NonIdempotentLength: 1024'({64'b0, 64'b0}),
      NrExecuteRegionRules: unsigned'(3),
      ExecuteRegionAddrBase: 1024'({64'h8000_0000, 64'h1_0000, 64'h0}),
      ExecuteRegionLength: 1024'({64'h40000000, 64'h10000, 64'h1000}),
      NrCachedRegionRules: unsigned'(1),
      CachedRegionAddrBase: 1024'({64'h8000_0000}),
      CachedRegionLength: 1024'({64'h40000000}),
      MaxOutstandingStores: unsigned'(7),
      DebugEn: bit'(1),
      Sdtrig: bit'(0),
      SdtrigMcontrol6: bit'(0),
      SdtrigMcontrol6ExecAddr: bit'(0),
      SdtrigMcontrol6ExecData: bit'(0),
      SdtrigMcontrol6Store: bit'(0),
      SdtrigMcontrol6LoadAddr: bit'(0),
      SdtrigMcontrol6LoadData: bit'(0),
      SdtrigIcount: bit'(0),
      SdtrigEtrigger: bit'(0),
      SdtrigItrigger: bit'(0),
      SdtrigNrTriggers: int'(4),
      SdtrigTriggerChaining: bit'(0),
      SdtrigSupportedActions: {2{2'b01}},
      SdtrigSupportedMatch: {10{10'b00_0000_0001}},
      SdtrigSupportTextra: bit'(0),
      AxiBurstWriteEn: bit'(0),
      IcacheByteSize: unsigned'(CVA6ConfigIcacheByteSize),
      IcacheSetAssoc: unsigned'(CVA6ConfigIcacheSetAssoc),
      IcacheLineWidth: unsigned'(CVA6ConfigIcacheLineWidth),
      DCacheType: CVA6ConfigDcacheType,
      DcacheByteSize: unsigned'(CVA6ConfigDcacheByteSize),
      DcacheSetAssoc: unsigned'(CVA6ConfigDcacheSetAssoc),
      DcacheLineWidth: unsigned'(CVA6ConfigDcacheLineWidth),
      DcacheFlushOnFence: unsigned'(CVA6ConfigDcacheFlushOnFence),
      DcacheFlushOnFenceI: unsigned'(CVA6ConfigDcacheFlushOnFenceI),
      DcacheInvalidateOnFlush: unsigned'(CVA6ConfigDcacheInvalidateOnFlush),
      DcacheEccEnable: bit'(0),
      DcacheEccScrubberEnable: bit'(0),
      DataUserEn: unsigned'(CVA6ConfigDataUserEn),
      WtDcacheWbufDepth: int'(CVA6ConfigWtDcacheWbufDepth),
      FetchUserWidth: unsigned'(CVA6ConfigFetchUserWidth),
      FetchUserEn: unsigned'(CVA6ConfigFetchUserEn),
      InstrTlbEntries: int'(16),
      DataTlbEntries: int'(16),
      UseSharedTlb: bit'(0),
      SvnapotEn: bit'(1),
      SharedTlbDepth: int'(64),
      NrLoadPipeRegs: int'(CVA6ConfigNrLoadPipeRegs),
      NrStorePipeRegs: int'(CVA6ConfigNrStorePipeRegs),
      DcacheIdWidth: int'(CVA6ConfigDcacheIdWidth)
  };

endpackage
SVPKG
fi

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
