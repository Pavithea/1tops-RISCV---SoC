# SimVision Tcl (run after Xcelium has generated waveform.shm).
# The command line loads the database; select the presentation signal list.
set w [waveform new]
set signals {
    tb_apb_timer.rst
    tb_apb_timer.PSEL
    tb_apb_timer.PENABLE
    tb_apb_timer.PWRITE
    tb_apb_timer.PADDR
    tb_apb_timer.PWDATA
    tb_apb_timer.PRDATA
    tb_apb_timer.dut.ctrl_reg
    tb_apb_timer.dut.count_reg
    tb_apb_timer.dut.compare_reg
    tb_apb_timer.dut.irq_pending_reg
    tb_apb_timer.timer_irq
    tb_apb_timer.test_pass
}
foreach sig $signals {
    if {[catch {waveform add -using $w -signals $sig} msg]} {
        if {[catch {waveform add -using $w -signals waves::$sig} msg2]} {
            puts "Could not auto-add $sig: $msg2"
        }
    }
}
catch {waveform zoom -using $w -full}
