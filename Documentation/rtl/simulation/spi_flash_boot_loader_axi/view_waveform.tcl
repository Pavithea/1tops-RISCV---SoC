# SimVision Tcl (run after Xcelium has generated waveform.shm).
# The command line loads the database; select the presentation signal list.
set w [waveform new]
set signals {
    tb_spi_flash_boot_loader_axi.scenario
    tb_spi_flash_boot_loader_axi.boot_en
    tb_spi_flash_boot_loader_axi.spi_cs_n
    tb_spi_flash_boot_loader_axi.spi_sclk
    tb_spi_flash_boot_loader_axi.spi_mosi
    tb_spi_flash_boot_loader_axi.spi_miso
    tb_spi_flash_boot_loader_axi.dut.state
    tb_spi_flash_boot_loader_axi.M_AXI_AWADDR
    tb_spi_flash_boot_loader_axi.M_AXI_WDATA
    tb_spi_flash_boot_loader_axi.M_AXI_AWVALID
    tb_spi_flash_boot_loader_axi.M_AXI_AWREADY
    tb_spi_flash_boot_loader_axi.M_AXI_WVALID
    tb_spi_flash_boot_loader_axi.M_AXI_WREADY
    tb_spi_flash_boot_loader_axi.M_AXI_BVALID
    tb_spi_flash_boot_loader_axi.M_AXI_BREADY
    tb_spi_flash_boot_loader_axi.words_loaded
    tb_spi_flash_boot_loader_axi.loader_done
    tb_spi_flash_boot_loader_axi.loader_error
    tb_spi_flash_boot_loader_axi.loader_error_code
    tb_spi_flash_boot_loader_axi.test_pass
}
foreach sig $signals {
    if {[catch {waveform add -using $w -signals $sig} msg]} {
        if {[catch {waveform add -using $w -signals waves::$sig} msg2]} {
            puts "Could not auto-add $sig: $msg2"
        }
    }
}
# Focus on the first (successful image) scenario. Use Zoom Full for others.
catch {waveform xview limits 0 28000000ps}
