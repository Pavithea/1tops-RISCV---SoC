
#!/bin/bash

set -o pipefail

TEST_NAME="${1:-irq_vip_smoke_test}"

echo "========================================"
echo " Compiling IRQ VIP with VCS"
echo " Selected test: ${TEST_NAME}"
echo "========================================"

vcs -full64 \
    -sverilog \
    -ntb_opts uvm \
    -timescale=1ns/1ps \
    -mfcu \
    -Mdir=csrc \
    +incdir+tb/irq_vip \
    +incdir+tb/irq_vip/agent \
    +incdir+tb/irq_vip/seq \
    +incdir+tb/irq_vip/tests \
    +incdir+tb/irq_vip/coverage \
    +incdir+tb/irq_vip/scoreboard \
    -top irq_vip_tb \
    tb/irq_vip/irq_if.sv \
    tb/irq_vip/irq_transaction.sv \
    tb/irq_vip/agent/irq_driver.sv \
    tb/irq_vip/agent/irq_monitor.sv \
    tb/irq_vip/agent/irq_agent.sv \
    tb/irq_vip/seq/irq_gpio_pulse_sequence.sv \
    tb/irq_vip/tests/irq_vip_smoke_test.sv \
    tb/irq_vip/tests/irq_vip_passive_test.sv \
    tb/irq_vip/irq_vip_tb.sv \
    -o simv_irq

if [ $? -ne 0 ]; then
    echo "ERROR: VCS compilation failed"
    exit 1
fi

echo "========================================"
echo " Running test: ${TEST_NAME}"
echo "========================================"

./simv_irq \
    +UVM_TESTNAME=${TEST_NAME} \
    +UVM_VERBOSITY=UVM_MEDIUM

if [ $? -ne 0 ]; then
    echo "ERROR: Simulation failed"
    exit 1
fi

echo "========================================"
echo " IRQ VIP test completed"
echo " Test: ${TEST_NAME}"
echo "========================================"

