# SimVision Tcl (run after Xcelium has generated waveform.shm).
# The command line loads the database; select the presentation signal list.
set w [waveform new]
set signals {
    tb_spi_master.rst
    tb_spi_master.start
    tb_spi_master.tx_data
    tb_spi_master.clk_div
    tb_spi_master.busy
    tb_spi_master.spi_cs_n
    tb_spi_master.spi_sclk
    tb_spi_master.spi_mosi
    tb_spi_master.spi_miso
    tb_spi_master.rx_data
    tb_spi_master.done
    tb_spi_master.captured_tx
    tb_spi_master.edge_count
    tb_spi_master.test_pass
}
foreach sig $signals {
    if {[catch {waveform add -using $w -signals $sig} msg]} {
        if {[catch {waveform add -using $w -signals waves::$sig} msg2]} {
            puts "Could not auto-add $sig: $msg2"
        }
    }
}
catch {waveform zoom -using $w -full}
