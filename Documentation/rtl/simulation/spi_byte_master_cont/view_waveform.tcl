# SimVision Tcl (run after Xcelium has generated waveform.shm).
# The command line loads the database; select the presentation signal list.
set w [waveform new]
set signals {
    tb_spi_byte_master_cont.rst
    tb_spi_byte_master_cont.start
    tb_spi_byte_master_cont.tx_data
    tb_spi_byte_master_cont.clk_div
    tb_spi_byte_master_cont.busy
    tb_spi_byte_master_cont.spi_sclk
    tb_spi_byte_master_cont.spi_mosi
    tb_spi_byte_master_cont.spi_miso
    tb_spi_byte_master_cont.rx_data
    tb_spi_byte_master_cont.done
    tb_spi_byte_master_cont.captured_tx
    tb_spi_byte_master_cont.edge_count
    tb_spi_byte_master_cont.test_pass
}
foreach sig $signals {
    if {[catch {waveform add -using $w -signals $sig} msg]} {
        if {[catch {waveform add -using $w -signals waves::$sig} msg2]} {
            puts "Could not auto-add $sig: $msg2"
        }
    }
}
catch {waveform zoom -using $w -full}
