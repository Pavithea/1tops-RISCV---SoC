#!/usr/bin/env bash

set -u
set -o pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TESTLIST="${ROOT_DIR}/verification/testlist/full_soc_regression.list"

RUN_DIR="${ROOT_DIR}/verification/out/full_soc_regression"
LOG_DIR="${ROOT_DIR}/verification/logs/full_soc_regression"
REPORT="${ROOT_DIR}/verification/reports/full_soc_regression_summary.txt"

mkdir -p "${RUN_DIR}" "${LOG_DIR}" "$(dirname "${REPORT}")"

if [[ ! -f "${TESTLIST}" ]]; then
    echo "ERROR: testlist not found: ${TESTLIST}"
    exit 1
fi

cd "${ROOT_DIR}" || exit 1

total_runs=0
passed_runs=0
failed_runs=0
total_checks=0
passed_checks=0

{
    echo "FULL SOC REGRESSION SUMMARY"
    echo "==========================="
    date
    echo
} > "${REPORT}"

while IFS='|' read -r run_name tb_name compile_mode plusargs expected_summary checks; do
    [[ -z "${run_name//[[:space:]]/}" ]] && continue
    [[ "${run_name}" == \#* ]] && continue

    total_runs=$((total_runs + 1))
    total_checks=$((total_checks + checks))

    log="${LOG_DIR}/${run_name}.log"
    console="${LOG_DIR}/${run_name}.console.log"
    libdir="${RUN_DIR}/${run_name}.d"

    rm -rf "${libdir}" "${log}" "${console}"

    cmd=(xrun -64bit)

    case "${compile_mode}" in
        APB_DECODER)
            cmd+=(
                rtl/apb_peripheral_decoder.v
                "verification/tb/${tb_name}.v"
            )
            ;;

        AXI_INTERCONNECT)
            cmd+=(
                rtl/axi4lite_soc_interconnect.v
                "verification/tb/${tb_name}.v"
            )
            ;;

        AXI_APB_BRIDGE)
            cmd+=(
                rtl/axi4lite_to_apb_bridge.v
                "verification/tb/${tb_name}.v"
            )
            ;;

        FULL_SOC)
            cmd+=(
                -f verification/scripts/rtl_sim.f
                rtl/spi_flash_model.v
                "verification/tb/${tb_name}.v"
            )
            ;;

        *)
            echo "[FAIL] ${run_name}: unknown compile mode ${compile_mode}"
            failed_runs=$((failed_runs + 1))
            continue
            ;;
    esac

    cmd+=(
        -top "${tb_name}"
        -xmlibdirname "${libdir}"
        -logfile "${log}"
    )

    if [[ "${plusargs}" != "-" ]]; then
        cmd+=("${plusargs}")
    fi

    echo "------------------------------------------------------------"
    echo "RUN ${total_runs}: ${run_name}"
    echo "TOP          : ${tb_name}"
    echo "MODE         : ${compile_mode}"
    echo "EXPECTED     : ${expected_summary}"

    "${cmd[@]}" > "${console}" 2>&1
    run_rc=$?

    if [[ ${run_rc} -eq 0 ]] &&
       [[ -f "${log}" ]] &&
       grep -Fq "${expected_summary}" "${log}" &&
       ! grep -Fq "[FAIL]" "${log}"; then

        echo "[PASS] ${run_name} CHECKS=${checks}"
        passed_runs=$((passed_runs + 1))
        passed_checks=$((passed_checks + checks))
        status="PASS"
    else
        echo "[FAIL] ${run_name} RC=${run_rc}"
        echo "       LOG=${log}"
        echo "       CONSOLE=${console}"
        failed_runs=$((failed_runs + 1))
        status="FAIL"
    fi

    {
        echo "RUN=${run_name}"
        echo "TOP=${tb_name}"
        echo "MODE=${compile_mode}"
        echo "CHECKS=${checks}"
        echo "STATUS=${status}"
        echo "LOG=${log}"
        echo
    } >> "${REPORT}"

done < "${TESTLIST}"

{
    echo "============================================================"
    echo "REGRESSION_RUNS=${total_runs}"
    echo "REGRESSION_PASSED=${passed_runs}"
    echo "REGRESSION_FAILED=${failed_runs}"
    echo "TOTAL_EXPECTED_CHECKS=${total_checks}"
    echo "TOTAL_PASSED_CHECKS=${passed_checks}"

    if [[ ${failed_runs} -eq 0 ]] &&
       [[ ${passed_runs} -eq ${total_runs} ]] &&
       [[ ${passed_checks} -eq ${total_checks} ]]; then
        echo "FULL_SOC_REGRESSION_SIGNOFF=PASS"
    else
        echo "FULL_SOC_REGRESSION_SIGNOFF=FAIL"
    fi
} | tee -a "${REPORT}"

if [[ ${failed_runs} -ne 0 ]]; then
    exit 1
fi

exit 0
