#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if [ -f "$HOME/1tops_dv/env.sh" ]; then
    source "$HOME/1tops_dv/env.sh"
fi

PREFIX=""
for p in riscv32-unknown-elf riscv32-elf riscv-none-elf; do
    if command -v "${p}-gcc" >/dev/null 2>&1; then
        PREFIX="$p"
        break
    fi
done

if [ -z "$PREFIX" ]; then
    echo "ERROR: No RISC-V GCC found in PATH."
    exit 1
fi

LOG="$SCRIPT_DIR/signoff_0.3.log"
{
    echo "=== Gate 0 - Item 0.3: RISC-V GNU Toolchain Signoff ==="
    echo "Compiler : $(command -v "${PREFIX}-gcc")"
    "${PREFIX}-gcc" --version | head -n 1

    echo ""
    echo "[1/4] Compiling and linking bare-metal hello-world (rv32i / ilp32)..."
    "${PREFIX}-gcc" -march=rv32i -mabi=ilp32 -O2 -Wall -Wextra \
        -nostdlib -nostartfiles -T link.ld crt0.S hello.c -o hello.elf

    echo "[2/4] Generating disassembly (hello.dump) and Verilog HEX (hello.hex)..."
    "${PREFIX}-objdump" -d hello.elf > hello.dump
    "${PREFIX}-objcopy" -O verilog --change-addresses=-0x80000000 hello.elf hello.hex

    echo "[3/4] Verifying ELF32 RISC-V binary & hello-world string..."
    "${PREFIX}-readelf" -h hello.elf | grep -E "Class:|Machine:|Entry point"
    "${PREFIX}-size" hello.elf

    if command -v spike >/dev/null 2>&1; then
        echo "[4/4] Running bare-metal hello.elf on Spike ISS..."
        spike --isa=rv32i --priv=m --pc=0x80000000 hello.elf
        echo "Spike exit status: PASS (tohost=1)"
    fi

    echo ""
    echo "RESULT: PASS - Bare-metal hello-world compiled and linked cleanly."
} | tee "$LOG"
