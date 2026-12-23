#------------------------------------------------------------------------------
# SpyGlass CDC Setup - RV32I SoC
# Tool       : Synopsys SpyGlass U-2023.03-SP2
# Top        : rv32i_soc_top_bootrom_spiflash
# Project    : /home/user/Documents/1tops/SPYGLASS_SOC_CDC
#------------------------------------------------------------------------------

# SpyGlass installation
set SPYGLASS_HOME /home/sysn/spyglass/U-2023.03-SP2/SPYGLASS_HOME

# Select RTL handoff methodology
current_methodology $SPYGLASS_HOME/GuideWare/latest/block/rtl_handoff

# Design configuration
set_option top rv32i_soc_top_bootrom_spiflash
set_option enableSV yes
set_option language_mode mixed
set_option libext {.v .sv .vh}

# Read RTL source list
read_file -type sourcelist /home/user/Documents/1tops/SPYGLASS_SOC_CDC/rtl/filelist.f

# Read CDC constraints
read_file -type sgdc /home/user/Documents/1tops/SPYGLASS_SOC_CDC/constraints/constraint.sgdc

#------------------------------------------------------------------------------
# End of setup
# Run cdc_setup_check first and review the setup reports before running
# clock_reset_integrity / cdc_verify_struct / cdc_verify.
#------------------------------------------------------------------------------
