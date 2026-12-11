# ============================================================================
# Cadence Genus synthesis run
# Top  : rv32i_chip_top_bootrom_spiflash_cio250
# Flow : Final functional synthesis of DFT-pad-ready RTL
# Date : 2026-08-24
#
# Expected project layout:
#   <project>/genus_run_final_dftpad_synthesis.tcl
#   <project>/rv32i_chip_top_bootrom_spiflash_cio250_final_dftpad_v2.sdc
#   <project>/rtl/*.v
#
# IMPORTANT:
#   - Do NOT read rtl/SPRAM_1024x36_sim.v for synthesis.
#   - Do NOT read behavioral iopad_files/*.v for synthesis.
#   - SRAM and CIO250 pads are resolved from the foundry Liberty libraries.
#   - No RTL is modified by this script.
# ============================================================================

set TOP rv32i_chip_top_bootrom_spiflash_cio250
set SCRIPT_DIR [file dirname [file normalize [info script]]]
set RTL_DIR    [file join $SCRIPT_DIR rtl]
set SDC_FILE   [file join $SCRIPT_DIR rv32i_chip_top_50MHz.sdc]
set OUT_DIR    [file join $SCRIPT_DIR outputs_cio250_final_dftpad_synth_20260824_v6]

# ----------------------------------------------------------------------------
# Output folders
# ----------------------------------------------------------------------------
foreach d {
    logs reports netlist constraints lec db sdf
} {
    file mkdir [file join $OUT_DIR $d]
}

puts "============================================================"
puts " FINAL RV32I SOC GENUS SYNTHESIS"
puts " TOP      : $TOP"
puts " RTL_DIR  : $RTL_DIR"
puts " SDC      : $SDC_FILE"
puts " OUT_DIR  : $OUT_DIR"
puts "============================================================"

# ----------------------------------------------------------------------------
# Foundry/library paths
# ----------------------------------------------------------------------------
set STDCELL_SS {/home/install/sclpdkv3/SCLPDK_V3.0_KIT/scl180/stdcell/fs120/4M1IL/liberty/lib_flow_ss/tsl18fs120_scl_ss.lib}
set STDCELL_FF {/home/install/sclpdkv3/SCLPDK_V3.0_KIT/scl180/stdcell/fs120/4M1IL/liberty/lib_flow_ff/tsl18fs120_scl_ff.lib}
set SRAM_MAX   {/home/install/sclpdkv3/SCLPDK_V3.0_KIT/scl180/memory/spram/4M1L/SPRAM_1024x36/SPRAM_1024x36_max_SP.lib}
set SRAM_MIN   {/home/install/sclpdkv3/SCLPDK_V3.0_KIT/scl180/memory/spram/4M1L/SPRAM_1024x36/SPRAM_1024x36_min_SP.lib}
set IO_MAX     {/home/install/sclpdkv3/SCLPDK_V3.0_KIT/scl180/iopad/cio250/4M1L/liberty/tsl18cio250_max.lib}
set IO_MIN     {/home/install/sclpdkv3/SCLPDK_V3.0_KIT/scl180/iopad/cio250/4M1L/liberty/tsl18cio250_min.lib}

# Cap table can be overridden without editing the script:
#   setenv CAP_TABLE /absolute/path/SCL_NEW_26092019_basic.CapTbl
if {[info exists ::env(CAP_TABLE)] && $::env(CAP_TABLE) ne ""} {
    set CAP_TABLE $::env(CAP_TABLE)
} else {
    set CAP_CANDIDATES {
        /home/ragesh/Documents/captable/SCL_NEW_26092019_basic.CapTbl
        /home/user/captable/SCL_NEW_26092019_basic.CapTbl
        /home/user/Documents/captable/SCL_NEW_26092019_basic.CapTbl
    }
    set CAP_TABLE ""
    foreach c $CAP_CANDIDATES {
        if {[file exists $c]} {
            set CAP_TABLE $c
            break
        }
    }
    if {$CAP_TABLE eq ""} {
        # Preserve the path from the supplied reference Tcl so the error below
        # clearly tells the user what must be fixed.
        set CAP_TABLE /home/ragesh/Documents/captable/SCL_NEW_26092019_basic.CapTbl
    }
}

# ----------------------------------------------------------------------------
# Pre-flight file checks
# ----------------------------------------------------------------------------
set REQUIRED_EXTERNAL_FILES [list \
    $STDCELL_SS $STDCELL_FF $SRAM_MAX $SRAM_MIN $IO_MAX $IO_MIN $CAP_TABLE $SDC_FILE]

foreach f $REQUIRED_EXTERNAL_FILES {
    if {![file exists $f]} {
        error "PRE-FLIGHT ERROR: required file not found: $f"
    }
}

# ----------------------------------------------------------------------------
# Library search paths and RC model
# ----------------------------------------------------------------------------
set_db init_lib_search_path {
/home/install/sclpdkv3/SCLPDK_V3.0_KIT/scl180/stdcell/fs120/4M1IL/liberty/lib_flow_ff
/home/install/sclpdkv3/SCLPDK_V3.0_KIT/scl180/stdcell/fs120/4M1IL/liberty/lib_flow_ss
/home/install/sclpdkv3/SCLPDK_V3.0_KIT/scl180/memory/spram/4M1L/SPRAM_1024x36
/home/install/sclpdkv3/SCLPDK_V3.0_KIT/scl180/iopad/cio250/4M1L/liberty
}

set_db cap_table_file $CAP_TABLE
set_db interconnect_mode wireload

# ----------------------------------------------------------------------------
# MMMC library / RC corners
# Slow corner for setup, fast corner for hold.
# ----------------------------------------------------------------------------
create_library_set -name LS_slow -timing [list \
    $STDCELL_SS \
    $SRAM_MAX \
    $IO_MAX]

create_library_set -name LS_fast -timing [list \
    $STDCELL_FF \
    $SRAM_MIN \
    $IO_MIN]

create_timing_condition -name TC_slow -library_sets {LS_slow}
create_timing_condition -name TC_fast -library_sets {LS_fast}

create_rc_corner -name RC_cap -cap_table $CAP_TABLE

create_delay_corner -name DC_slow \
    -timing_condition TC_slow \
    -rc_corner RC_cap

create_delay_corner -name DC_fast \
    -timing_condition TC_fast \
    -rc_corner RC_cap

# ----------------------------------------------------------------------------
# MMMC objects -- proven Genus 21.14 sequence used by the earlier successful
# SoC synthesis flow.  The SDC file is ASSOCIATED here, but it is explicitly
# read only after elaboration because it contains hierarchical CDC/reset pins.
# ----------------------------------------------------------------------------
puts "===== CREATE MMMC CONSTRAINT MODE / ANALYSIS VIEWS ====="
create_constraint_mode -name func -sdc_files [list $SDC_FILE]
create_analysis_view -name setup_view -constraint_mode func -delay_corner DC_slow
create_analysis_view -name hold_view  -constraint_mode func -delay_corner DC_fast
set_analysis_view -setup {setup_view} -hold {hold_view}

# ----------------------------------------------------------------------------
# IMPORTANT:
# Do NOT call read_libs here.
#
# In Genus 21.14, creating/activating the MMMC analysis views above causes the
# MMMC database to load the library sets.  The log should show:
#
#   Set default library domain ... TC_slow
#
# After read_mmmc/MMMC has loaded the libraries, Genus rejects a later
# read_libs command with:
#
#   Cannot use read_libs after read_mmmc
#
# Therefore the active MMMC views provide the technology libraries used for
# elaboration and synthesis in this flow.
# ----------------------------------------------------------------------------
puts "===== MMMC LIBRARIES ACTIVE; PROCEED TO RTL ELABORATION ====="

# ----------------------------------------------------------------------------
# Read ONLY synthesizable project RTL.
# Do not use rtl/SPRAM_1024x36_sim.v or simulation I/O-pad models.
# ----------------------------------------------------------------------------
set RTL_FILES [list \
    [file join $RTL_DIR reset_sync.v] \
    [file join $RTL_DIR csla_bec_block.v] \
    [file join $RTL_DIR rv32i_csla_bec_32_.v] \
    [file join $RTL_DIR adder_unit.v] \
    [file join $RTL_DIR alu.v] \
    [file join $RTL_DIR br_cond.v] \
    [file join $RTL_DIR controller.v] \
    [file join $RTL_DIR csr_reg.v] \
    [file join $RTL_DIR hazard_unit.v] \
    [file join $RTL_DIR imm_gen.v] \
    [file join $RTL_DIR inst_dec.v] \
    [file join $RTL_DIR mux_2x1.v] \
    [file join $RTL_DIR mux_4x1.v] \
    [file join $RTL_DIR pc.v] \
    [file join $RTL_DIR reg_file.v] \
    [file join $RTL_DIR processor_soc.v] \
    [file join $RTL_DIR rv32i_axi_master_wrapper.v] \
    [file join $RTL_DIR axi4lite_boot_rom.v] \
    [file join $RTL_DIR axi4lite_soc_interconnect.v] \
    [file join $RTL_DIR axi4lite_sram_slave.v] \
    [file join $RTL_DIR axi4lite_to_apb_bridge.v] \
    [file join $RTL_DIR apb_clint.v] \
    [file join $RTL_DIR apb_gpio.v] \
    [file join $RTL_DIR apb_peripheral_decoder.v] \
    [file join $RTL_DIR apb_plic.v] \
    [file join $RTL_DIR apb_spi_slave.v] \
    [file join $RTL_DIR apb_timer.v] \
    [file join $RTL_DIR spi_master.v] \
    [file join $RTL_DIR spi_byte_master_cont.v] \
    [file join $RTL_DIR spi_flash_boot_loader_axi.v] \
    [file join $RTL_DIR sync_fifo.v] \
    [file join $RTL_DIR uart_baud_gen_dyn.v] \
    [file join $RTL_DIR uart_tx_engine.v] \
    [file join $RTL_DIR uart_rx_engine.v] \
    [file join $RTL_DIR uart16550_core.v] \
    [file join $RTL_DIR uart16550_apb.v] \
    [file join $RTL_DIR apb_uart_soc_wrapper.v] \
    [file join $RTL_DIR axi_apb_peripheral_subsystem.v] \
    [file join $RTL_DIR sram_16kb_collar.v] \
    [file join $RTL_DIR rv32i_soc_top_bootrom_spiflash.v] \
    [file join $RTL_DIR rv32i_chip_top_bootrom_spiflash_cio250.v]]

foreach f $RTL_FILES {
    if {![file exists $f]} {
        error "PRE-FLIGHT ERROR: RTL file not found: $f"
    }
}

read_hdl -language v2001 $RTL_FILES
elaborate $TOP

# ----------------------------------------------------------------------------
# Elaboration/design integrity check
# ----------------------------------------------------------------------------
check_design -all > [file join $OUT_DIR reports check_design_pre_synth.rpt]

# ----------------------------------------------------------------------------
# Preserve the six dedicated DFT pad instances.
# They are intentionally unused by functional RTL before scan insertion.
# Without preservation, synthesis is allowed to remove unused instances.
# ----------------------------------------------------------------------------
set DFT_PAD_INST_NAMES {
    u_scan_en_pad
    u_test_mode_pad
    u_DFT_sdi_1_pad
    u_DFT_sdi_2_pad
    u_DFT_sdo_1_pad
    u_DFT_sdo_2_pad
}

foreach inst_name $DFT_PAD_INST_NAMES {
    set obj [get_db insts $inst_name]
    if {[llength $obj] != 1} {
        error "DFT PAD ERROR: expected one top-level instance named $inst_name"
    }
    set_db $obj .dont_touch true
}

#------------------------------------------------------------------------
# Read timing constraints AFTER elaboration.
# This ordering is proven on the same Genus 21.14 flow and is required because
# the SDC references elaborated UART/GPIO/reset synchronizer pins.
# ----------------------------------------------------------------------------
puts "===== READ FUNCTIONAL SDC AFTER ELABORATION ====="
read_sdc $SDC_FILE

# Hard fail if either intended clock is absent.
puts "===== PRE-SYNTHESIS CLOCK CHECK ====="
set SYS_CLK_OBJ [get_clocks SYS_CLK]
if {[sizeof_collection $SYS_CLK_OBJ] != 1} {
    error "CONSTRAINT ERROR: SYS_CLK was not created from the SDC"
}
set SPI_IF_CLK_OBJ [get_clocks SPI_IF_CLK]
if {[sizeof_collection $SPI_IF_CLK_OBJ] != 1} {
    error "CONSTRAINT ERROR: SPI_IF_CLK was not created from the SDC"
}

report_clocks > [file join $OUT_DIR reports clocks_pre_synth.rpt]
check_timing_intent > [file join $OUT_DIR reports timing_intent_pre_synth.rpt]
report_analysis_views -type active > [file join $OUT_DIR reports analysis_views.rpt]

# ----------------------------------------------------------------------------
# Synthesis
# ----------------------------------------------------------------------------
set_db syn_global_effort high
set_db auto_ungroup none

puts "===== SYN_GENERIC ====="
syn_generic

puts "===== SYN_MAP ====="
syn_map

puts "===== SYN_OPT ====="
syn_opt

# ----------------------------------------------------------------------------
# Post-synthesis checks and reports
# ----------------------------------------------------------------------------
if {[sizeof_collection [get_clocks SYS_CLK]] != 1} {
    error "POST-SYNTH CONSTRAINT ERROR: SYS_CLK disappeared"
}
if {[sizeof_collection [get_clocks SPI_IF_CLK]] != 1} {
    error "POST-SYNTH CONSTRAINT ERROR: SPI_IF_CLK disappeared"
}
report_clocks > [file join $OUT_DIR reports clocks_post_synth.rpt]

check_design -all > [file join $OUT_DIR reports check_design_post_synth.rpt]
check_timing_intent > [file join $OUT_DIR reports timing_intent_post_synth.rpt]
report_timing > [file join $OUT_DIR reports timing.rpt]
report_timing -nworst 20 > [file join $OUT_DIR reports timing_setup.rpt]
report_timing -unconstrained > [file join $OUT_DIR reports timing_unconstrained.rpt]
report_qor > [file join $OUT_DIR reports qor.rpt]
report_area > [file join $OUT_DIR reports area.rpt]
report_power > [file join $OUT_DIR reports power.rpt]
report_gates -power > [file join $OUT_DIR reports gates.rpt]
report_messages > [file join $OUT_DIR reports msgs.rpt]
report_hierarchy > [file join $OUT_DIR reports hier.rpt]

# ----------------------------------------------------------------------------
# Deliverables
# ----------------------------------------------------------------------------
set NETLIST_OUT [file join $OUT_DIR netlist ${TOP}_netlist.v]
set SDC_OUT     [file join $OUT_DIR constraints ${TOP}_post_synth.sdc]
set DB_OUT      [file join $OUT_DIR db ${TOP}_syn_opt.db]
set SDF_OUT     [file join $OUT_DIR sdf ${TOP}_post_synth.sdf]

write_hdl > $NETLIST_OUT
write_sdc > $SDC_OUT
write_db $DB_OUT
write_sdf > $SDF_OUT

# Conformal LEC handoff script.
write_do_lec \
    -golden fv_map \
    -revised $NETLIST_OUT \
    > [file join $OUT_DIR lec fv_map_to_final.do]

puts ""
puts "============================================================"
puts " SYNTHESIS COMPLETE"
puts " Netlist : $NETLIST_OUT"
puts " SDC     : $SDC_OUT"
puts " DB      : $DB_OUT"
puts " SDF     : $SDF_OUT"
puts " Reports : [file join $OUT_DIR reports]"
puts "============================================================"
puts "NOTE: Genus will remain open so the mapped design can be inspected."
puts "In the GUI select the top Hier Cell and open Schematic View -> In Main."
puts "============================================================"

# ----------------------------------------------------------------------------
# Keep GUI open for mapped schematic inspection.
# Do NOT put 'exit' after this command.
# ----------------------------------------------------------------------------
gui_show
