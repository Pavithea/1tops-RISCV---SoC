database -open waves -shm -into /home/pranav_j/Pranav_Task/08_csr_reg/csr_reg_20261231_141738_33693.shm -default
probe -create -database waves tb_csr_reg -all -depth all
run
exit
