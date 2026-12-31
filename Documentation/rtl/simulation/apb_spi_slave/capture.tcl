# Xcelium simulator Tcl: native SimVision SHM capture.
database -open -shm waves -into waveform.shm -default
probe -create tb_apb_spi_slave -all -depth all -database waves
run
exit
