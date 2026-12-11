# ============================================================
# G2 RV32I - SpyGlass CDC Setup
# Tool: U-2023.03-SP2
# Top: processor_soc
# ============================================================

set SPYGLASS_HOME /home/sysn/spyglass/U-2023.03-SP2/SPYGLASS_HOME

# CDC methodology
current_methodology $SPYGLASS_HOME/GuideWare/latest/block/rtl_handoff

# Design configuration
set_option top processor_soc
set_option enableSV yes
set_option language_mode mixed
set_option libext {.v .sv .vh}

# RTL source list
read_file -type sourcelist /home/user/Documents/1tops/SPYGLASS_CDC/rtl/filelist.f

# CDC constraints
read_file -type sgdc /home/user/Documents/1tops/SPYGLASS_CDC/constraints/cdc_constraints.sgdc
