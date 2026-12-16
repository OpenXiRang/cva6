#!/usr/bin/env bash
set -euo pipefail
out="${1:-/tmp/cva6_rustsbi}"
rm -rf "$out" && mkdir -p "$out"
root="$(cd "$(dirname "$0")/.." && pwd)"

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
