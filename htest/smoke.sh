#!/usr/bin/env bash
set -euo pipefail
out="${1:-/tmp/cva6_smoke}"
mkdir -p "$out"
root="$(cd "$(dirname "$0")/.." && pwd)"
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
  --Mdir "$out/obj" -o "$out/sim" --top-module tb_smoke \
  "${vargs[@]}" "$root/htest/tb_smoke.sv"
(cd "$out" && "$out/sim") | tee "$out/sim.log"
grep -q "^CVA6_SMOKE_PASS " "$out/sim.log"
