
########################################################################
# File       : connectivity_check.tcl
# Tool       : Synopsys SpyGlass U-2023.03-SP2
# Design     : RV32I Processor SoC
# Purpose    : Targeted connectivity checks for G3.16
########################################################################

# --------------------------------------------------
# 1. Directories
# --------------------------------------------------

set SOURCE_DIR "/home/user/Documents/1tops/SPYGLASS_LINT"
set RUN_DIR    "$SOURCE_DIR/connectivity_check/results"

set RTL_DIR       "$SOURCE_DIR/rtl"
set FILELIST      "$SOURCE_DIR/filelist/rtl_filelist.f"
set BLACKBOX_FILE "$SOURCE_DIR/models/blackbox/sram_macro_blackbox.v"

file mkdir $RUN_DIR

# --------------------------------------------------
# 2. Design information
# --------------------------------------------------

set TOP_MODULE "rv32i_soc_top_bootrom_spiflash"
set DESIGN_NAME "rv32i_soc_connectivity"

# --------------------------------------------------
# 3. Check required files
# --------------------------------------------------

if {![file isdirectory $RTL_DIR]} {
    error "RTL directory not found: $RTL_DIR"
}

if {![file exists $FILELIST]} {
    error "RTL filelist not found: $FILELIST"
}

if {![file exists $BLACKBOX_FILE]} {
    error "SRAM blackbox not found: $BLACKBOX_FILE"
}

# --------------------------------------------------
# 4. Create an independent SpyGlass project
# --------------------------------------------------

new_project $DESIGN_NAME -projectwdir $RUN_DIR

set_option top $TOP_MODULE

# --------------------------------------------------
# 5. Read RTL files
# --------------------------------------------------

set fp [open $FILELIST r]
set RTL_COUNT 0

while {[gets $fp line] >= 0} {

    set line [string trim $line]

    if {$line eq ""} {
        continue
    }

    if {[string index $line 0] eq "#"} {
        continue
    }

    set RTL_FILE [file join $RTL_DIR $line]

    if {![file exists $RTL_FILE]} {
        close $fp
        error "RTL file not found: $RTL_FILE"
    }

    read_file -type verilog $RTL_FILE
    incr RTL_COUNT
}

close $fp

puts "Total RTL files read: $RTL_COUNT"

# --------------------------------------------------
# 6. Read SRAM black-box declaration
# --------------------------------------------------

read_file -type verilog $BLACKBOX_FILE

# --------------------------------------------------
# 7. Select the existing RTL lint goal
# --------------------------------------------------

current_goal lint/lint_rtl -top $TOP_MODULE

# --------------------------------------------------
# 8. Add targeted connectivity rules
# --------------------------------------------------

set_goal_option addrules {
    UndrivenOutTermNLoaded-ML
    UndrivenNet-ML
    UndrivenOutPort-ML
    UnloadedNet-ML
    UnloadedOutTerm-ML
    UnloadedInPort-ML
}

# --------------------------------------------------
# 9. Run targeted connectivity analysis
# --------------------------------------------------

puts "========================================"
puts "Starting SoC Connectivity Analysis"
puts "Top module: $TOP_MODULE"
puts "========================================"

run_goal

# --------------------------------------------------
# 10. Save project
# --------------------------------------------------

save_project

puts "========================================"
puts "Connectivity Analysis Completed"
puts "RTL files read: $RTL_COUNT"
puts "Project directory: $RUN_DIR"
puts "========================================"

