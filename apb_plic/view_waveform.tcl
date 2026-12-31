# SimVision Tcl (run after Xcelium has generated waveform.shm).
# The command line loads the database; select the presentation signal list.
set w [waveform new]
set signals {
    tb_apb_plic.rst
    tb_apb_plic.PSEL
    tb_apb_plic.PENABLE
    tb_apb_plic.PWRITE
    tb_apb_plic.PADDR
    tb_apb_plic.PWDATA
    tb_apb_plic.PRDATA
    tb_apb_plic.gpio_irq
    tb_apb_plic.timer_irq
    tb_apb_plic.uart0_irq
    tb_apb_plic.uart1_irq
    tb_apb_plic.spi_irq
    tb_apb_plic.dut.pending_reg
    tb_apb_plic.dut.claim_irq_id
    tb_apb_plic.machine_external_irq
    tb_apb_plic.test_pass
}
foreach sig $signals {
    if {[catch {waveform add -using $w -signals $sig} msg]} {
        if {[catch {waveform add -using $w -signals waves::$sig} msg2]} {
            puts "Could not auto-add $sig: $msg2"
        }
    }
}
catch {waveform zoom -using $w -full}
