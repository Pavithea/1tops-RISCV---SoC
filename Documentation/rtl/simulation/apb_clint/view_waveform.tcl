# SimVision Tcl (run after Xcelium has generated waveform.shm).
# The command line loads the database; select the presentation signal list.
set w [waveform new]
set signals {
    tb_apb_clint.rst
    tb_apb_clint.PSEL
    tb_apb_clint.PENABLE
    tb_apb_clint.PWRITE
    tb_apb_clint.PADDR
    tb_apb_clint.PWDATA
    tb_apb_clint.PRDATA
    tb_apb_clint.software_irq
    tb_apb_clint.timer_irq
    tb_apb_clint.dut.mtime_reg
    tb_apb_clint.dut.mtimecmp_reg
    tb_apb_clint.test_pass
}
foreach sig $signals {
    if {[catch {waveform add -using $w -signals $sig} msg]} {
        if {[catch {waveform add -using $w -signals waves::$sig} msg2]} {
            puts "Could not auto-add $sig: $msg2"
        }
    }
}
catch {waveform zoom -using $w -full}
