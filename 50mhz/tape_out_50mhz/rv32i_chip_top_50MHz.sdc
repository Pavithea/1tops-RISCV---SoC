# ============================================================================
# SDC : rv32i_chip_top_bootrom_spiflash_cio250
# Flow: Final functional synthesis / pre-CTS timing, DFT-pad-ready top
# Date: 2026-08-24
#
# Design clock : 50 MHz
# Period       : 20 ns
# Target       : Cadence Genus synthesis (functional mode)
#
# UPDATED FOR FINAL RTL BUNDLE:
#   - Uses 50 MHz SYS_CLK timing intent.
#   - Keeps SPI virtual interface timing used before DFT-pad addition.
#   - Implements executable UART RX CDC exceptions.
#   - Implements bit-matched GPIO CDC exceptions.
#   - Implements narrow external-reset synchronizer exceptions only.
#   - Does NOT false-path the internally generated soc_i/rst path.
#   - Adds functional-mode handling for the six dedicated DFT pads.
#
# IMPORTANT:
#   Read this SDC only AFTER elaboration.  Hierarchical synchronizer register
#   objects referenced below must already exist.
#
# DFT NOTE:
#   scan_en_pad/test_mode_pad/DFT_sdi*/DFT_sdo* are reserved test interfaces.
#   This is the FUNCTIONAL constraint mode.  A later scan/test timing mode must
#   use its own DFT/test constraints after scan insertion.
# ============================================================================

# ============================================================================
# 1. PROJECT TIMING PARAMETERS
# ============================================================================
set SYS_CLK_NAME            SYS_CLK
set SYS_CLK_PERIOD          20.000
set SYS_CLK_TRANSITION       0.800
set SYS_CLK_SETUP_UNC        0.500
set SYS_CLK_HOLD_UNC         0.100

# Working package/PCB electrical assumptions used in the previous flow.
set EXT_INPUT_TRANSITION     0.800
set EXT_OUTPUT_LOAD          8.000

# ============================================================================
# 2. PRIMARY SYSTEM CLOCK
# ============================================================================
create_clock \
    -name $SYS_CLK_NAME \
    -period $SYS_CLK_PERIOD \
    -waveform {0.000 10.000} \
    [get_ports clk_pad]

set_clock_transition \
    $SYS_CLK_TRANSITION \
    [get_clocks $SYS_CLK_NAME]

# ============================================================================
# 3. PRE-CTS CLOCK UNCERTAINTY
# ============================================================================
set_clock_uncertainty \
    -setup $SYS_CLK_SETUP_UNC \
    [get_clocks $SYS_CLK_NAME]

set_clock_uncertainty \
    -hold $SYS_CLK_HOLD_UNC \
    [get_clocks $SYS_CLK_NAME]

# No set_clock_latency is imposed at synthesis/pre-CTS stage.

# ============================================================================
# 4. EXTERNAL INPUT TRANSITIONS
# ============================================================================
set_input_transition $EXT_INPUT_TRANSITION [get_ports rst_n_pad]
set_input_transition $EXT_INPUT_TRANSITION [get_ports spi_flash_miso_pad]
set_input_transition $EXT_INPUT_TRANSITION [get_ports uart0_rx_pad]
set_input_transition $EXT_INPUT_TRANSITION [get_ports uart1_rx_pad]
set_input_transition $EXT_INPUT_TRANSITION [get_ports {gpio_pad[*]}]

# Dedicated DFT/test package inputs.  These are electrically modeled here,
# while their functional timing paths are disabled in Section 10.
set_input_transition $EXT_INPUT_TRANSITION [get_ports scan_en_pad]
set_input_transition $EXT_INPUT_TRANSITION [get_ports test_mode_pad]
set_input_transition $EXT_INPUT_TRANSITION [get_ports DFT_sdi_1_pad]
set_input_transition $EXT_INPUT_TRANSITION [get_ports DFT_sdi_2_pad]

# ============================================================================
# 5. EXTERNAL OUTPUT LOADS
# ============================================================================
set_load $EXT_OUTPUT_LOAD [get_ports {
    spi_flash_sclk_pad
    spi_flash_mosi_pad
    spi_flash_cs_n_pad
    spi_peripheral_cs_n_pad
    uart0_tx_pad
    uart1_tx_pad
    boot_ok_pad
    boot_error_pad
    DFT_sdo_1_pad
    DFT_sdo_2_pad
}]

set_load $EXT_OUTPUT_LOAD [get_ports {gpio_pad[*]}]

# ============================================================================
# 6. SPI FLASH INTERFACE
# ============================================================================
# SYS_CLK = 50 MHz
# FLASH_CLK_DIV = 1 fastest configuration
# SPI SCLK = 50 MHz / (2*1) = 25 MHz -> 40 ns period
# SPI mode 0 project timing assumptions retained from the previous clean flow.
set SPI_IF_PERIOD           40.000
set SPI_MISO_TCO_MAX         8.000
set SPI_MISO_TCO_MIN         0.000
set SPI_MOSI_SETUP           2.000
set SPI_MOSI_HOLD            1.000

# Virtual external interface clock: no source object is specified.
create_clock \
    -name SPI_IF_CLK \
    -period $SPI_IF_PERIOD \
    -waveform {0.000 20.000}

# MISO changes following falling SCLK in SPI mode 0.
set_input_delay \
    -clock [get_clocks SPI_IF_CLK] \
    -clock_fall \
    -max $SPI_MISO_TCO_MAX \
    [get_ports spi_flash_miso_pad]

set_input_delay \
    -clock [get_clocks SPI_IF_CLK] \
    -clock_fall \
    -min $SPI_MISO_TCO_MIN \
    [get_ports spi_flash_miso_pad]

# MOSI receiver setup/hold requirement.
set_output_delay \
    -clock [get_clocks SPI_IF_CLK] \
    -max $SPI_MOSI_SETUP \
    [get_ports spi_flash_mosi_pad]

# Minimum output delay is negative receiver hold time.
set_output_delay \
    -clock [get_clocks SPI_IF_CLK] \
    -min [expr {-$SPI_MOSI_HOLD}] \
    [get_ports spi_flash_mosi_pad]

# ============================================================================
# 7. UART RX ASYNCHRONOUS CDC EXCEPTIONS
# ============================================================================
# External RX pin -> rx_sync0 is the asynchronous boundary.
# rx_sync0 -> rx_sync1 remains normally timed by SYS_CLK.
# Target only the generic register data pin 'd'.  This is the actual timing
# endpoint observed after elaboration in this Genus 21.14 design.
set UART0_RX_SYNC0_D [get_pins {soc_i/apb_subsystem_i/uart_i0/uart16550_apb_i/u_core/u_rx_engine/rx_sync0_reg/d}]
set UART1_RX_SYNC0_D [get_pins {soc_i/apb_subsystem_i/uart_i1/uart16550_apb_i/u_core/u_rx_engine/rx_sync0_reg/d}]

if {[sizeof_collection $UART0_RX_SYNC0_D] != 1} {
    error "SDC ERROR: expected exactly one UART0 rx_sync0_reg/d pin"
}
if {[sizeof_collection $UART1_RX_SYNC0_D] != 1} {
    error "SDC ERROR: expected exactly one UART1 rx_sync0_reg/d pin"
}

set_false_path \
    -from [get_ports uart0_rx_pad] \
    -to   $UART0_RX_SYNC0_D

set_false_path \
    -from [get_ports uart1_rx_pad] \
    -to   $UART1_RX_SYNC0_D

# ============================================================================
# 8. GPIO ASYNCHRONOUS INPUT CDC EXCEPTIONS
# ============================================================================
# Bit-matched only:
#   gpio_pad[n] -> gpio_sync1[n] is asynchronous.
#   gpio_sync1[n] -> gpio_sync2[n] -> gpio_prev[n] remains normally timed.
for {set gpio_bit 0} {$gpio_bit < 32} {incr gpio_bit} {
    set GPIO_PORT_NAME  [format {gpio_pad[%d]} $gpio_bit]
    set GPIO_SYNC1_D_PIN [get_pins [format {soc_i/apb_subsystem_i/gpio_i/gpio_sync1_reg[%d]/d} $gpio_bit]]

    if {[sizeof_collection $GPIO_SYNC1_D_PIN] != 1} {
        error [format "SDC ERROR: expected one gpio_sync1_reg[%d]/d pin" $gpio_bit]
    }

    set_false_path \
        -from [get_ports $GPIO_PORT_NAME] \
        -to   $GPIO_SYNC1_D_PIN
}

# ============================================================================
# 9. EXTERNAL RESET ASYNCHRONOUS BOUNDARY
# ============================================================================
# rst_n_pad -> input pad -> soc_i/reset_sync_i/{sync_ff1,sync_ff2}
# Only these two reset-synchronizer flops are excluded from asynchronous reset
# timing.  The internally generated soc_i/rst functional reset is NOT broadly
# false-pathed.
# reset_sync RTL asynchronously PRESETS both synchronizer stages when arst_n=0.
# After Genus elaboration those generic asynchronous-control pins are named
# 'apre'.  Targeting them avoids false-pathing clk/d/q and preserves the
# normal sync_ff1 -> sync_ff2 data timing.
set RESET_SYNC_FF1_APRE [get_pins {soc_i/reset_sync_i/sync_ff1_reg/apre}]
set RESET_SYNC_FF2_APRE [get_pins {soc_i/reset_sync_i/sync_ff2_reg/apre}]

if {[sizeof_collection $RESET_SYNC_FF1_APRE] != 1} {
    error "SDC ERROR: expected exactly one reset_sync_i/sync_ff1_reg/apre pin"
}
if {[sizeof_collection $RESET_SYNC_FF2_APRE] != 1} {
    error "SDC ERROR: expected exactly one reset_sync_i/sync_ff2_reg/apre pin"
}

set_false_path \
    -from [get_ports rst_n_pad] \
    -to   $RESET_SYNC_FF1_APRE

set_false_path \
    -from [get_ports rst_n_pad] \
    -to   $RESET_SYNC_FF2_APRE

# ============================================================================
# 10. DFT/SCAN PADS IN FUNCTIONAL MODE
# ============================================================================
# The uploaded RTL contains the external DFT pads but does NOT contain inserted
# scan chains in RTL.  For functional synthesis/STA, scan/test controls are
# inactive and scan serial inputs/outputs are not functional timing interfaces.
#
# After scan insertion, create a separate test-mode SDC for scan-shift/capture.
set_case_analysis 0 [get_ports scan_en_pad]
set_case_analysis 0 [get_ports test_mode_pad]

set_false_path -from [get_ports {
    scan_en_pad
    test_mode_pad
    DFT_sdi_1_pad
    DFT_sdi_2_pad
}]

set_false_path -to [get_ports {
    DFT_sdo_1_pad
    DFT_sdo_2_pad
}]

# ============================================================================
# 11. INTENTIONALLY ASYNCHRONOUS / UNCLOCKED FUNCTIONAL OUTPUTS
# ============================================================================
# No external synchronous capture clock is defined for these outputs.
# Keep their electrical loads, but do not invent SYS_CLK-referenced IO timing.
set_false_path -to [get_ports {
    uart0_tx_pad
    uart1_tx_pad
    boot_ok_pad
    boot_error_pad
    spi_peripheral_cs_n_pad
}]

set_false_path -to [get_ports {gpio_pad[*]}]

# ============================================================================
# 12. INTENTIONALLY NO EXTRA INTERNAL CLOCKS OR MULTICYCLE PATHS
# ============================================================================
# AXI/APB/SRAM/PLIC/CLINT/UART register logic uses SYS_CLK.
# UART baud ticks are enables, not clocks.
# SRAM/AXI/APB transaction latency is implemented by protocol/FSM logic and is
# not modeled as a multicycle path.

# ============================================================================
# 13. SPI SCLK / FLASH CS STATUS
# ============================================================================
# spi_flash_sclk_pad and spi_flash_cs_n_pad are deliberately NOT false-pathed.
# Their final interface signoff must be based on package/PCB/flash timing.
# No arbitrary SYS_CLK output delay is added here.

# ============================================================================
# END OF SDC
# ============================================================================
