# Xcelium simulator Tcl: native SimVision SHM capture.
database -open -shm waves -into waveform.shm -default
probe -create tb_spi_flash_boot_loader_axi -all -depth all -database waves
run
exit
