
########################################################################
# File       : lint.tcl
# Tool       : Synopsys SpyGlass U-2023.03-SP2
# Design     : RV32I Processor SoC
# Purpose    : RTL Static Lint Analysis
########################################################################

# --------------------------------------------------
# 1. Define project directories
# --------------------------------------------------

set PROJECT_DIR [file normalize "/home/user/Documents/1tops/SPYGLASS_LINT"]

set RTL_DIR       "$PROJECT_DIR/rtl"
set FILELIST      "$PROJECT_DIR/filelist/rtl_filelist.f"
set REPORT_DIR    "$PROJECT_DIR/reports_etc"
set LOG_DIR       "$PROJECT_DIR/logs_etc"
set BLACKBOX_FILE "$PROJECT_DIR/models/blackbox/sram_macro_blackbox.v"

# --------------------------------------------------
# 2. Design information
# --------------------------------------------------

set TOP_MODULE "rv32i_soc_top_bootrom_spiflash"

set DESIGN_NAME "rv32i_processor_soc_etc"

# --------------------------------------------------
# 3. Create output directories
# --------------------------------------------------

file mkdir $REPORT_DIR
file mkdir $LOG_DIR

puts "========================================"
puts "RV32I SPYGLASS RTL LINT"
puts "========================================"

puts "Project directory : $PROJECT_DIR"
puts "RTL directory     : $RTL_DIR"
puts "File list         : $FILELIST"
puts "Top module        : $TOP_MODULE"
puts "SRAM blackbox     : $BLACKBOX_FILE"

# --------------------------------------------------
# 4. Check required files
# --------------------------------------------------
if {![file isdirectory $RTL_DIR]} {
    error "ERROR: RTL directory not found: $RTL_DIR"
}
if {![file exists $FILELIST]} {
    error "ERROR: RTL filelist not found: $FILELIST"
}

if {![file exists $BLACKBOX_FILE]} {
    error "ERROR: SRAM blackbox not found: $BLACKBOX_FILE"
}

# --------------------------------------------------
# 5. Create SpyGlass project
# --------------------------------------------------

new_project $DESIGN_NAME -projectwdir $PROJECT_DIR

# --------------------------------------------------
# 6. Configure design
# --------------------------------------------------

set_option top $TOP_MODULE

# --------------------------------------------------
# 7. Read RTL source files
# --------------------------------------------------

puts "========================================"
puts "Reading RTL source files"
puts "========================================"

set fp [open $FILELIST r]

set RTL_COUNT 0

while {[gets $fp line] >= 0} {

    set line [string trim $line]

    # Ignore empty lines
    if {$line eq ""} {
        continue
    }

    # Ignore comments
    if {[string index $line 0] eq "#"} {
        continue
    }

    set RTL_FILE [file join $RTL_DIR $line]

    if {![file exists $RTL_FILE]} {
        close $fp
        error "ERROR: RTL file not found: $RTL_FILE"
    }

    puts "Reading RTL: $RTL_FILE"

    read_file -type verilog $RTL_FILE

    incr RTL_COUNT
}

close $fp

puts "Total RTL files read: $RTL_COUNT"

# --------------------------------------------------
# 8. Read SRAM black-box declaration
# --------------------------------------------------

puts "========================================"
puts "Reading SRAM black-box declaration"
puts "========================================"

read_file -type verilog $BLACKBOX_FILE

puts "SRAM black-box declaration loaded."

# --------------------------------------------------
# 9. Select RTL lint goal
# --------------------------------------------------

puts "========================================"
puts "Selecting RTL lint goal"
puts "========================================"

current_goal lint/lint_rtl -top $TOP_MODULE

# --------------------------------------------------
# 10. Run RTL lint
# --------------------------------------------------

puts "========================================"
puts "Starting RTL Lint Analysis"
puts "========================================"

run_goal

# --------------------------------------------------
# 11. Save SpyGlass project
# --------------------------------------------------

save_project

puts "========================================"
puts "SpyGlass RTL Lint Completed"
puts "========================================"

puts "RTL files read : $RTL_COUNT"
puts "Top module     : $TOP_MODULE"

puts "Review reports in:"
puts "$REPORT_DIR"

puts "========================================"

