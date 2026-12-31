spi_flash_boot_loader_axi | Individual simulation package
================================================

ONE COMMAND
-----------
After extracting this ZIP, run from the module folder:
    bash run.sh

Requirements: Linux, Cadence Xcelium (xrun) on PATH, a valid license.
SimVision must be on PATH with a working X11 DISPLAY for automatic GUI opening.

The command creates a fresh results/run_<timestamp>_<id>/ directory:
    simulation.log     Complete Xcelium log
    xrun_console.log   Complete stdout/stderr
    test_results.log   Compact PASS/FAIL report suitable for PPT
    waveform.shm/      Native Cadence SHM waveform database
    simvision.log      Viewer startup output (when launched)

For the two screenshots:
  1. Take the terminal screenshot showing actual test_results.log and its
     TOTAL / PASS / FAIL / OVERALL RESULT. The command prints this report.
  2. Take the SimVision waveform screenshot. Selected signals are preloaded
     by view_waveform.tcl; Zoom Full or zoom to the interesting transition.
     All accessible DUT/TB signals are captured in the SHM database.
     If selection or GUI startup fails, open waveform.shm in SimVision
     (File -> Open Database) and add the signals listed below. In the
     result directory you can also run:
         simvision -waves waveform.shm -input ../../view_waveform.tcl &

RTL: spi_flash_boot_loader_axi.v (unmodified original)
Additional RTL: spi_byte_master_cont.v
Testbench: tb_spi_flash_boot_loader_axi.sv (SystemVerilog for readable test tasks; RTL remains .v)
Test clock: 25 MHz (40 ns period), simulation timescale 1ns/1fs.
Coverage: Bit-level SPI NOR flash model, independent AXI address/data backpressure, two-word load with known CRC32, header/CRC/AXI error paths, timeout, bypass.

Suggested waveform signals in tb_spi_flash_boot_loader_axi:
    scenario, boot_en, spi_cs_n, spi_sclk, spi_mosi, spi_miso, dut.state, M_AXI_AWADDR, M_AXI_WDATA, M_AXI_AWVALID, M_AXI_AWREADY, M_AXI_WVALID, M_AXI_WREADY, M_AXI_BVALID, M_AXI_BREADY, words_loaded, loader_done, loader_error, loader_error_code, test_pass

Validation note:
The package was reviewed against the supplied RTL. Actual HDL simulation
and SimVision startup could not be executed in the preparation environment
because Xcelium, SimVision and open-source HDL simulators were not installed.
The logs and SHM database are intentionally NOT pre-created. They are
generated only by a real run on your machine. FAIL is never suppressed.
These are directed functional tests, not exhaustive protocol compliance or
formal verification.

Xcelium batch waveform syntax reference:
https://community.cadence.com/cadence_technology_forums/f/functional-verification/57941/xrun-dump-all-internal-signals

Boot-loader waveform: scenario 1 = correct image, 2 = bad magic, 3 = CRC mismatch,
4 = AXI SLVERR, 5 = AXI stall/timeout, 6 = boot disabled. The first scenario
uses a two-word image. Expected CRC is independently computed with Python
zlib.crc32 over the 8 little-endian payload bytes; no CPU is instantiated.
Focus on scenario 1 and the two AW/W/B handshakes for the PPT screenshot.
A CRC error is detected AFTER writes, matching the supplied RTL.

SPI timing scope: checks MSB-first data, 8 sample edges, rise-to-rise
divider spacing and completion. The supplied RTL returns SCLK to zero
at DONE rather than waiting an additional divider period after the
last rising edge; these directed tests do not assert a full final
SCLK high duration or external-device chip-select hold requirements.
