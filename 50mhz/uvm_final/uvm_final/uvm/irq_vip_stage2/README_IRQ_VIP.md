# IRQ VIP starter for the supplied 1TOPS RV32I SoC RTL

## RTL facts checked
- SoC top: `rv32i_soc_top_bootrom_spiflash`
- CPU instance in top: `core` (`processor_soc`)
- CPU interrupt inputs: CLINT timer -> `clint_timer_irq_internal`; CLINT software -> `software_irq_internal`; PLIC MEIP -> `machine_external_irq_internal`
- SoC top has a real testbench stimulus input `gpio_in[31:0]`.
- GPIO has rising/falling edge enable, sticky IRQ status and IRQ enable registers.
- PLIC sources are GPIO=1, timer=2, UART0=3, UART1=4, SPI=5.
- PLIC base is 0x10006000; CLINT base is 0x10005000.

## Included VIP parts
- `irq_if.sv`: GPIO input driver signals + hierarchical CPU/SoC IRQ observations.
- `irq_transaction.sv`: IRQ stimulus and observed-event transaction classes.
- `irq_gpio_pulse_sequence.sv`: pulse a selected GPIO input.
- `irq_driver.sv`: drives GPIO input pin(s) for requested cycles.
- `irq_monitor.sv`: observes software/timer/external IRQs and CPU `trap_taken`.
- `irq_coverage.sv`: event/trap coverage.
- `irq_agent.sv`: active UVM agent.
- `irq_vip_smoke_test.sv`: initial smoke test.

## Integration in the SoC testbench top
Instantiate the interface, connect its GPIO input to the DUT, and bind observation signals from the supplied RTL hierarchy:

```systemverilog
irq_if irq_vif(clk);

rv32i_soc_top_bootrom_spiflash dut (
    .clk(clk),
    .rst_n(rst_n),
    .gpio_in(irq_vif.gpio_in),
    // Connect all other actual top ports to your existing SoC TB signals.
    ...
);

assign irq_vif.rst_n       = rst_n;
assign irq_vif.software_irq = dut.software_irq_internal;
assign irq_vif.timer_irq    = dut.clint_timer_irq_internal;
assign irq_vif.external_irq = dut.machine_external_irq_internal;
assign irq_vif.trap_taken   = dut.trap_taken;
assign irq_vif.epc_debug    = dut.epc_debug;
assign irq_vif.pc_debug     = dut.pc_debug;

initial uvm_config_db#(virtual irq_if)::set(null,"*","vif",irq_vif);
```

The `...` is a reminder to retain the other real DUT port connections; it is not compilable SystemVerilog. These internal hierarchical references are simulation-only observation hooks, not synthesizable RTL.

## Required firmware for full IRQ functional PASS
A CPU trap is not guaranteed merely by toggling `gpio_in`. Firmware must:
1. Configure GPIO rising/falling edge IRQ enable and GPIO IRQ enable registers.
2. Configure PLIC source 1 priority, enable bit, threshold.
3. Set `mtvec` to an aligned trap handler.
4. Enable `mie.MEIE` and global `mstatus.MIE`.
5. Wait for the testbench GPIO edge.
6. Handler must record a signature, read PLIC claim/complete as required, clear GPIO sticky IRQ status, and return with `mret`.

Then the scoreboard/test should check: GPIO event -> PLIC external IRQ -> CPU trap -> handler signature -> source clear/claim-complete -> return to main program.

## Scope / caveat
This is a source-level starter, not a claimed compile/simulation pass. Add the files to your existing Stage 2 file list, compile in VCS, fix any tool/version syntax issue, and then build the interrupt-enabled firmware and end-to-end assertions. The smoke test's GPIO pulse alone does not prove CPU interrupt servicing.
