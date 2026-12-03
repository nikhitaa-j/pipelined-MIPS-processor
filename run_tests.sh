#!/usr/bin/env bash
# Runs the integration testbench and all unit testbenches with Icarus Verilog.
# Install: sudo apt install iverilog   (macOS: brew install icarus-verilog)
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
rtl=(rtl/*.v)

echo "===== testbench (integration) ====="
iverilog -g2012 -s testbench -o build/testbench.vvp "${rtl[@]}" tb/testbench.sv
vvp build/testbench.vvp

for tb in tb/unit/*; do
  t=$(basename "${tb%.*}")
  echo "===== $t ====="
  iverilog -g2012 -s "$t" -o "build/$t.vvp" "${rtl[@]}" "$tb"
  vvp "build/$t.vvp"
done
echo "ALL TESTBENCHES PASSED"
