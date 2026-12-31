# SimVision Tcl (run after Xcelium has generated waveform.shm).
# The command line loads the database; select the presentation signal list.
set w [waveform new]
set signals {
    tb_apb_spi_slave.rst
    tb_apb_spi_slave.PSEL
    tb_apb_spi_slave.PENABLE
    tb_apb_spi_slave.PWRITE
    tb_apb_spi_slave.PADDR
    tb_apb_spi_slave.PWDATA
    tb_apb_spi_slave.PRDATA
    tb_apb_spi_slave.spi_cs_n
    tb_apb_spi_slave.spi_sclk
    tb_apb_spi_slave.spi_mosi
    tb_apb_spi_slave.spi_miso
    tb_apb_spi_slave.spi_irq
    tb_apb_spi_slave.dut.spi_busy
    tb_apb_spi_slave.dut.spi_done
    tb_apb_spi_slave.dut.rx_reg
    tb_apb_spi_slave.test_pass
}
foreach sig $signals {
    if {[catch {waveform add -using $w -signals $sig} msg]} {
        if {[catch {waveform add -using $w -signals waves::$sig} msg2]} {
            puts "Could not auto-add $sig: $msg2"
        }
    }
}
catch {waveform zoom -using $w -full}
