apb_spi_slave | Individual simulation package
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

RTL: apb_spi_slave.v (unmodified original)
Additional RTL: spi_master.v
Testbench: tb_apb_spi_slave.sv (SystemVerilog for readable test tasks; RTL remains .v)
Test clock: 25 MHz (40 ns period), simulation timescale 1ns/1fs.
Coverage: APB register reset/strobe/read, full SPI transfers, busy/done/IRQ, zero-divider clamp, invalid writes/address alias.

Suggested waveform signals in tb_apb_spi_slave:
    rst, PSEL, PENABLE, PWRITE, PADDR, PWDATA, PRDATA, spi_cs_n, spi_sclk, spi_mosi, spi_miso, spi_irq, dut.spi_busy, dut.spi_done, dut.rx_reg, test_pass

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

SPI timing scope: checks MSB-first data, 8 sample edges, rise-to-rise
divider spacing and completion. The supplied RTL returns SCLK to zero
at DONE rather than waiting an additional divider period after the
last rising edge; these directed tests do not assert a full final
SCLK high duration or external-device chip-select hold requirements.
