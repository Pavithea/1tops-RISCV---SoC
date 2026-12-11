# SpyGlass RDC setup - RV32I SoC
# Tool: SpyGlass U-2023.03-SP2
# Top: rv32i_soc_top_bootrom_spiflash
# Run from project root: spyglass -tcl Scripts/run_rdc.tcl
# This script does not modify RTL and does not add blanket waivers.

set SPYGLASS_HOME "/home/sysn/spyglass/U-2023.03-SP2/SPYGLASS_HOME"

# Resolve project paths relative to this script
set SCRIPT_DIR [file dirname [file normalize [info script]]]
set RDC_HOME   [file normalize [file join $SCRIPT_DIR ..]]

set RTL_FILELIST [file join $RDC_HOME rtl filelist.f]
set RDC_SGDC     [file join $RDC_HOME Constraints constraint.sgdc]
set REPORT_DIR   [file join $RDC_HOME reports]

if {![file isdirectory $SPYGLASS_HOME]} {
    error "SpyGlass installation directory not found: $SPYGLASS_HOME"
}
if {![file exists $RTL_FILELIST]} {
    error "RTL filelist not found: $RTL_FILELIST"
}
if {![file exists $RDC_SGDC]} {
    error "RDC SGDC file not found: $RDC_SGDC"
}

file mkdir $REPORT_DIR

puts "===== RV32I SoC SpyGlass RDC setup ====="
puts "Project root : $RDC_HOME"
puts "RTL filelist: $RTL_FILELIST"
puts "SGDC        : $RDC_SGDC"
puts "Top         : rv32i_soc_top_bootrom_spiflash"

new_project rv32i_rdc -projectwdir $RDC_HOME
current_methodology [file join $SPYGLASS_HOME GuideWare latest block rtl_handoff]

set_option top rv32i_soc_top_bootrom_spiflash
set_option enableSV yes
set_option language_mode mixed
set_option libext {.v .sv .vh}

read_file -type sourcelist $RTL_FILELIST
read_file -type sgdc $RDC_SGDC

save_project
puts "SpyGlass project setup completed."
puts "Run the RDC verification goal selected for this installation."
