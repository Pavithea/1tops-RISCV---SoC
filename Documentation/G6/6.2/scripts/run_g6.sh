#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p logs coverage waves
case "${1:-}" in
  compile)
    vcs -full64 -sverilog -ntb_opts uvm-1.2 -timescale=1ns/1fs -debug_access+all \
      -f rtl_peripherals.f -f uvm_tb/g6_coreless_extra.f -f uvm_tb/g6_uvm.f \
      -o simv_g6_uvm -l logs/g6_uvm_compile.log
    exit
    ;;
  gpio) testname=gpio_reg_test ;;
  all) testname=all_reg_test ;;
  *) echo "Usage: bash scripts/run_g6.sh compile|gpio|all"; exit 2 ;;
esac
if [[ ! -x simv_g6_uvm ]]; then
  echo "Compile first: bash scripts/run_g6.sh compile"; exit 2
fi
log="logs/${testname}.log"
# Preserve per-test ledger. Remove stale shared ledger before simulation.
rm -f coverage/g6_register_access.csv
./simv_g6_uvm -no_save "+UVM_TESTNAME=$testname" +UVM_VERBOSITY=UVM_LOW +WAVES -l "$log"
if [[ -f coverage/g6_register_access.csv ]]; then
  cp coverage/g6_register_access.csv "coverage/${testname}_register_access.csv"
else
  echo "FAIL: missing register coverage ledger"; exit 1
fi
# UVM may report errors even when simulation exits with status zero.
if grep -Eq 'UVM_ERROR[[:space:]]*:[[:space:]]*0[[:space:]]*$' "$log" \
   && grep -Eq 'UVM_FATAL[[:space:]]*:[[:space:]]*0[[:space:]]*$' "$log"; then
  expected=49
  [[ "$testname" == gpio_reg_test ]] && expected=8
  if awk -F, -v expected="$expected" 'NR>1 {n++; if ($3==1 && $4==1) good++} END {exit !(n==expected && good==expected)}' coverage/g6_register_access.csv; then
    echo "G6_RESULT PASS: $testname, $expected/$expected addresses checked read and write attempt"
    exit 0
  fi
fi
echo "G6_RESULT FAIL: inspect $log and coverage/${testname}_register_access.csv"
exit 1
