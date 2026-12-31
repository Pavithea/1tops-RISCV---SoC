# SimVision Tcl (run after Xcelium has generated waveform.shm).
# The command line loads the database; select the presentation signal list.
set w [waveform new]
set signals {
    tb_apb_gpio.rst
    tb_apb_gpio.PSEL
    tb_apb_gpio.PENABLE
    tb_apb_gpio.PWRITE
    tb_apb_gpio.PADDR
    tb_apb_gpio.PWDATA
    tb_apb_gpio.PRDATA
    tb_apb_gpio.gpio_in
    tb_apb_gpio.gpio_out
    tb_apb_gpio.gpio_oe
    tb_apb_gpio.gpio_irq
    tb_apb_gpio.dut.irq_status_reg
    tb_apb_gpio.debug_out
    tb_apb_gpio.test_pass
}
foreach sig $signals {
    if {[catch {waveform add -using $w -signals $sig} msg]} {
        if {[catch {waveform add -using $w -signals waves::$sig} msg2]} {
            puts "Could not auto-add $sig: $msg2"
        }
    }
}
catch {waveform zoom -using $w -full}
