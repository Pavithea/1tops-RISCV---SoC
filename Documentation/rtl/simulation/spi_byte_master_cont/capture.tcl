# Xcelium simulator Tcl: native SimVision SHM capture.
database -open -shm waves -into waveform.shm -default
probe -create tb_spi_byte_master_cont -all -depth all -database waves
run
exit
