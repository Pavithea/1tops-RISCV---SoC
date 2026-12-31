#!/usr/bin/env bash
# One-command simulation + genuine test log + SHM + automatic waveform viewer.
set -u
here=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
if ! command -v xrun >/dev/null 2>&1; then
    echo "ERROR: xrun not found. Load your Cadence Xcelium environment first." >&2
    exit 127
fi
mkdir -p "$here/results" || exit 1
out=$(mktemp -d "$here/results/run_$(date +%Y%m%d_%H%M%S)_XXXXXX") || exit 1
cd "$out" || exit 1
echo "Running spi_flash_boot_loader_axi in Xcelium..."
echo "Results: $out"

# -sv enables SystemVerilog for self-checking testbench; RTL is unchanged.
# Capture the entire simulator output, while also saving its native log.
xrun -64bit -sv -access +rwc -top tb_spi_flash_boot_loader_axi -input "$here/capture.tcl" \
    -l simulation.log "$here/spi_byte_master_cont.v" "$here/spi_flash_boot_loader_axi.v" "$here/tb_spi_flash_boot_loader_axi.sv" > xrun_console.log 2>&1
xrun_rc=$?

echo
if [[ -f test_results.log ]]; then
    cat test_results.log
else
    echo "No completed test report. Last simulator messages:"
    tail -n 35 xrun_console.log
fi

status=0
if [[ "$xrun_rc" -ne 0 ]]; then
    echo "ERROR: xrun exited with code $xrun_rc (see xrun_console.log and simulation.log)."
    status=$xrun_rc
elif ! grep -qx 'OVERALL RESULT: PASS' test_results.log 2>/dev/null; then
    echo "ERROR: simulation did not report an overall PASS."
    status=1
fi

if [[ -d waveform.shm ]]; then
    echo "Waveform: $out/waveform.shm"
    if command -v simvision >/dev/null 2>&1 && [[ -n "${DISPLAY:-}" ]]; then
        # Nonblocking so the terminal remains available for the log screenshot.
        nohup simvision -waves waveform.shm -input "$here/view_waveform.tcl" \
            > simvision.log 2>&1 < /dev/null &
        echo "Opening SimVision (if the GUI is licensed and DISPLAY is working)."
    else
        echo "GUI unavailable in this shell. Open waveform.shm from SimVision on a graphical session."
    fi
else
    echo "ERROR: no SHM database generated; inspect xrun_console.log."
    [[ "$status" -ne 0 ]] || status=1
fi
echo "Full log: $out/simulation.log"
echo "Test log: $out/test_results.log"
exit "$status"
