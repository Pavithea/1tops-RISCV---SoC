# ####################################################################

#  Created by Genus(TM) Synthesis Solution 21.14-s082_1 on Sat Sep 26 12:03:56 IST 2026

# ####################################################################

set sdc_version 2.0

set_units -capacitance 1000fF
set_units -time 1000ps

# Set the current design
current_design rv32i_chip_top_bootrom_spiflash_cio250

set_case_analysis 0 [get_ports test_mode_pad]
set_case_analysis 0 [get_ports scan_en_pad]
create_clock -name "SYS_CLK" -period 20.0 -waveform {0.0 10.0} [get_ports clk_pad]
create_clock -name "SPI_IF_CLK" -period 40.0 -waveform {0.0 20.0} 
set_clock_transition 0.8 [get_clocks SYS_CLK]
set_load -pin_load 8.0 [get_ports spi_flash_sclk_pad]
set_load -pin_load 8.0 [get_ports spi_flash_mosi_pad]
set_load -pin_load 8.0 [get_ports spi_flash_cs_n_pad]
set_load -pin_load 8.0 [get_ports spi_peripheral_cs_n_pad]
set_load -pin_load 8.0 [get_ports uart0_tx_pad]
set_load -pin_load 8.0 [get_ports uart1_tx_pad]
set_load -pin_load 8.0 [get_ports boot_ok_pad]
set_load -pin_load 8.0 [get_ports boot_error_pad]
set_load -pin_load 8.0 [get_ports DFT_sdo_1_pad]
set_load -pin_load 8.0 [get_ports DFT_sdo_2_pad]
set_load -pin_load 8.0 [get_ports {gpio_pad[31]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[30]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[29]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[28]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[27]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[26]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[25]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[24]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[23]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[22]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[21]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[20]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[19]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[18]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[17]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[16]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[15]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[14]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[13]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[12]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[11]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[10]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[9]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[8]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[7]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[6]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[5]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[4]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[3]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[2]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[1]}]
set_load -pin_load 8.0 [get_ports {gpio_pad[0]}]
set_false_path -from [get_ports uart0_rx_pad] -to [get_pins soc_i/apb_subsystem_i/uart_i0/uart16550_apb_i/u_core/u_rx_engine/rx_sync0_reg/D]
set_false_path -from [get_ports uart1_rx_pad] -to [get_pins soc_i/apb_subsystem_i/uart_i1/uart16550_apb_i/u_core/u_rx_engine/rx_sync0_reg/D]
set_false_path -from [get_ports {gpio_pad[0]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[0]/D}]
set_false_path -from [get_ports {gpio_pad[1]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[1]/D}]
set_false_path -from [get_ports {gpio_pad[2]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[2]/D}]
set_false_path -from [get_ports {gpio_pad[3]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[3]/D}]
set_false_path -from [get_ports {gpio_pad[4]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[4]/D}]
set_false_path -from [get_ports {gpio_pad[5]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[5]/D}]
set_false_path -from [get_ports {gpio_pad[6]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[6]/D}]
set_false_path -from [get_ports {gpio_pad[7]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[7]/D}]
set_false_path -from [get_ports {gpio_pad[8]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[8]/D}]
set_false_path -from [get_ports {gpio_pad[9]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[9]/D}]
set_false_path -from [get_ports {gpio_pad[10]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[10]/D}]
set_false_path -from [get_ports {gpio_pad[11]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[11]/D}]
set_false_path -from [get_ports {gpio_pad[12]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[12]/D}]
set_false_path -from [get_ports {gpio_pad[13]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[13]/D}]
set_false_path -from [get_ports {gpio_pad[14]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[14]/D}]
set_false_path -from [get_ports {gpio_pad[15]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[15]/D}]
set_false_path -from [get_ports {gpio_pad[16]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[16]/D}]
set_false_path -from [get_ports {gpio_pad[17]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[17]/D}]
set_false_path -from [get_ports {gpio_pad[18]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[18]/D}]
set_false_path -from [get_ports {gpio_pad[19]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[19]/D}]
set_false_path -from [get_ports {gpio_pad[20]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[20]/D}]
set_false_path -from [get_ports {gpio_pad[21]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[21]/D}]
set_false_path -from [get_ports {gpio_pad[22]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[22]/D}]
set_false_path -from [get_ports {gpio_pad[23]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[23]/D}]
set_false_path -from [get_ports {gpio_pad[24]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[24]/D}]
set_false_path -from [get_ports {gpio_pad[25]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[25]/D}]
set_false_path -from [get_ports {gpio_pad[26]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[26]/D}]
set_false_path -from [get_ports {gpio_pad[27]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[27]/D}]
set_false_path -from [get_ports {gpio_pad[28]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[28]/D}]
set_false_path -from [get_ports {gpio_pad[29]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[29]/D}]
set_false_path -from [get_ports {gpio_pad[30]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[30]/D}]
set_false_path -from [get_ports {gpio_pad[31]}] -to [get_pins {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[31]/D}]
set_false_path -from [get_ports rst_n_pad] -to [list \
  [get_pins soc_i/reset_sync_i/sync_ff2_reg/SDN]  \
  [get_pins soc_i/reset_sync_i/sync_ff1_reg/SDN] ]
set_false_path -from [list \
  [get_ports scan_en_pad]  \
  [get_ports test_mode_pad]  \
  [get_ports DFT_sdi_1_pad]  \
  [get_ports DFT_sdi_2_pad] ]
set_false_path -to [list \
  [get_ports DFT_sdo_2_pad]  \
  [get_ports DFT_sdo_1_pad]  \
  [get_ports spi_peripheral_cs_n_pad]  \
  [get_ports boot_error_pad]  \
  [get_ports boot_ok_pad]  \
  [get_ports uart1_tx_pad]  \
  [get_ports uart0_tx_pad]  \
  [get_ports {gpio_pad[0]}]  \
  [get_ports {gpio_pad[1]}]  \
  [get_ports {gpio_pad[2]}]  \
  [get_ports {gpio_pad[3]}]  \
  [get_ports {gpio_pad[4]}]  \
  [get_ports {gpio_pad[5]}]  \
  [get_ports {gpio_pad[6]}]  \
  [get_ports {gpio_pad[7]}]  \
  [get_ports {gpio_pad[8]}]  \
  [get_ports {gpio_pad[9]}]  \
  [get_ports {gpio_pad[10]}]  \
  [get_ports {gpio_pad[11]}]  \
  [get_ports {gpio_pad[12]}]  \
  [get_ports {gpio_pad[13]}]  \
  [get_ports {gpio_pad[14]}]  \
  [get_ports {gpio_pad[15]}]  \
  [get_ports {gpio_pad[16]}]  \
  [get_ports {gpio_pad[17]}]  \
  [get_ports {gpio_pad[18]}]  \
  [get_ports {gpio_pad[19]}]  \
  [get_ports {gpio_pad[20]}]  \
  [get_ports {gpio_pad[21]}]  \
  [get_ports {gpio_pad[22]}]  \
  [get_ports {gpio_pad[23]}]  \
  [get_ports {gpio_pad[24]}]  \
  [get_ports {gpio_pad[25]}]  \
  [get_ports {gpio_pad[26]}]  \
  [get_ports {gpio_pad[27]}]  \
  [get_ports {gpio_pad[28]}]  \
  [get_ports {gpio_pad[29]}]  \
  [get_ports {gpio_pad[30]}]  \
  [get_ports {gpio_pad[31]}] ]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks SPI_IF_CLK] -clock_fall -add_delay -max 8.0 [get_ports spi_flash_miso_pad]
set_input_delay -clock [get_clocks SPI_IF_CLK] -clock_fall -add_delay -min 0.0 [get_ports spi_flash_miso_pad]
set_output_delay -clock [get_clocks SPI_IF_CLK] -add_delay -max 2.0 [get_ports spi_flash_mosi_pad]
set_output_delay -clock [get_clocks SPI_IF_CLK] -add_delay -min -1.0 [get_ports spi_flash_mosi_pad]
set_input_transition 0.8 [get_ports rst_n_pad]
set_input_transition 0.8 [get_ports spi_flash_miso_pad]
set_input_transition 0.8 [get_ports uart0_rx_pad]
set_input_transition 0.8 [get_ports uart1_rx_pad]
set_input_transition 0.8 [get_ports scan_en_pad]
set_input_transition 0.8 [get_ports test_mode_pad]
set_input_transition 0.8 [get_ports DFT_sdi_1_pad]
set_input_transition 0.8 [get_ports DFT_sdi_2_pad]
set_input_transition 0.8 [get_ports {gpio_pad[31]}]
set_input_transition 0.8 [get_ports {gpio_pad[30]}]
set_input_transition 0.8 [get_ports {gpio_pad[29]}]
set_input_transition 0.8 [get_ports {gpio_pad[28]}]
set_input_transition 0.8 [get_ports {gpio_pad[27]}]
set_input_transition 0.8 [get_ports {gpio_pad[26]}]
set_input_transition 0.8 [get_ports {gpio_pad[25]}]
set_input_transition 0.8 [get_ports {gpio_pad[24]}]
set_input_transition 0.8 [get_ports {gpio_pad[23]}]
set_input_transition 0.8 [get_ports {gpio_pad[22]}]
set_input_transition 0.8 [get_ports {gpio_pad[21]}]
set_input_transition 0.8 [get_ports {gpio_pad[20]}]
set_input_transition 0.8 [get_ports {gpio_pad[19]}]
set_input_transition 0.8 [get_ports {gpio_pad[18]}]
set_input_transition 0.8 [get_ports {gpio_pad[17]}]
set_input_transition 0.8 [get_ports {gpio_pad[16]}]
set_input_transition 0.8 [get_ports {gpio_pad[15]}]
set_input_transition 0.8 [get_ports {gpio_pad[14]}]
set_input_transition 0.8 [get_ports {gpio_pad[13]}]
set_input_transition 0.8 [get_ports {gpio_pad[12]}]
set_input_transition 0.8 [get_ports {gpio_pad[11]}]
set_input_transition 0.8 [get_ports {gpio_pad[10]}]
set_input_transition 0.8 [get_ports {gpio_pad[9]}]
set_input_transition 0.8 [get_ports {gpio_pad[8]}]
set_input_transition 0.8 [get_ports {gpio_pad[7]}]
set_input_transition 0.8 [get_ports {gpio_pad[6]}]
set_input_transition 0.8 [get_ports {gpio_pad[5]}]
set_input_transition 0.8 [get_ports {gpio_pad[4]}]
set_input_transition 0.8 [get_ports {gpio_pad[3]}]
set_input_transition 0.8 [get_ports {gpio_pad[2]}]
set_input_transition 0.8 [get_ports {gpio_pad[1]}]
set_input_transition 0.8 [get_ports {gpio_pad[0]}]
set_wire_load_mode "segmented"
set_dont_touch [get_cells u_DFT_sdi_1_pad]
set_dont_touch [get_cells u_DFT_sdi_2_pad]
set_dont_touch [get_cells u_DFT_sdo_1_pad]
set_dont_touch [get_cells u_DFT_sdo_2_pad]
set_dont_touch [get_cells u_scan_en_pad]
set_dont_touch [get_cells u_test_mode_pad]
set_dont_use true [get_lib_cells tsl18fs120_scl_ss/slbhb2]
set_dont_use true [get_lib_cells tsl18fs120_scl_ss/slbhb1]
set_dont_use true [get_lib_cells tsl18fs120_scl_ss/slbhb4]
set_clock_uncertainty -setup 0.5 [get_clocks SYS_CLK]
set_clock_uncertainty -hold 0.1 [get_clocks SYS_CLK]
