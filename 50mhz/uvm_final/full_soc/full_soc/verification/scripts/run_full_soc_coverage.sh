#!/usr/bin/env bash

set -u
set -o pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TESTLIST="${ROOT_DIR}/verification/testlist/full_soc_regression.list"

COV_WORK="${ROOT_DIR}/verification/out/cov_work_full_soc"
RUN_DIR="${ROOT_DIR}/verification/out/full_soc_coverage"
LOG_DIR="${ROOT_DIR}/verification/logs/full_soc_coverage"

RUN_REPORT="${ROOT_DIR}/verification/reports/full_soc_coverage_regression_summary.txt"
MERGED_REPORT="${ROOT_DIR}/verification/reports/full_soc_merged_coverage_summary.txt"
UNCOVERED_REPORT="${ROOT_DIR}/verification/reports/full_soc_uncovered_items.tsv"

MERGER="${ROOT_DIR}/verification/coverage/merge_ucis_coverage.py"

rm -rf "${COV_WORK}" "${RUN_DIR}" "${LOG_DIR}"

mkdir -p \
    "${COV_WORK}" \
    "${RUN_DIR}" \
    "${LOG_DIR}" \
    "$(dirname "${RUN_REPORT}")"

cd "${ROOT_DIR}" || exit 1

total_runs=0
passed_runs=0
failed_runs=0
total_checks=0
passed_checks=0

{
    echo "FULL SOC COVERAGE REGRESSION"
    echo "============================"
    date
    echo
} > "${RUN_REPORT}"

while IFS='|' read -r run_name tb_name compile_mode plusargs expected_summary checks; do
    [[ -z "${run_name//[[:space:]]/}" ]] && continue
    [[ "${run_name}" == \#* ]] && continue
    [[ "${compile_mode}" != "FULL_SOC" ]] && continue

    total_runs=$((total_runs + 1))
    total_checks=$((total_checks + checks))

    log="${LOG_DIR}/${run_name}.log"
    console="${LOG_DIR}/${run_name}.console.log"
    libdir="${RUN_DIR}/${run_name}.d"

    rm -rf "${libdir}" "${log}" "${console}"

    cmd=(
        xrun -64bit
        -f verification/scripts/rtl_sim.f
        rtl/spi_flash_model.v
        "verification/tb/${tb_name}.v"
        -top "${tb_name}"
        -coverage all
        -covdut rv32i_soc_top_bootrom_spiflash
        -covtest "${run_name}"
        -covworkdir "${COV_WORK}"
        -covoverwrite
        -xmlibdirname "${libdir}"
        -logfile "${log}"
    )

    if [[ "${plusargs}" != "-" ]]; then
        cmd+=("${plusargs}")
    fi

    echo "------------------------------------------------------------"
    echo "COVERAGE RUN ${total_runs}: ${run_name}"
    echo "TOP      : ${tb_name}"
    echo "EXPECTED : ${expected_summary}"

    "${cmd[@]}" > "${console}" 2>&1
    run_rc=$?

    if [[ ${run_rc} -eq 0 ]] &&
       [[ -f "${log}" ]] &&
       grep -Fq "${expected_summary}" "${log}" &&
       ! grep -Fq "[FAIL]" "${log}"; then

        echo "[PASS] ${run_name} CHECKS=${checks}"
        status="PASS"
        passed_runs=$((passed_runs + 1))
        passed_checks=$((passed_checks + checks))
    else
        echo "[FAIL] ${run_name} RC=${run_rc}"
        echo "       LOG=${log}"
        echo "       CONSOLE=${console}"
        status="FAIL"
        failed_runs=$((failed_runs + 1))
    fi

    {
        echo "RUN=${run_name}"
        echo "TOP=${tb_name}"
        echo "CHECKS=${checks}"
        echo "STATUS=${status}"
        echo "LOG=${log}"
        echo
    } >> "${RUN_REPORT}"

done < "${TESTLIST}"

{
    echo "============================================================"
    echo "COVERAGE_RUNS=${total_runs}"
    echo "COVERAGE_RUNS_PASSED=${passed_runs}"
    echo "COVERAGE_RUNS_FAILED=${failed_runs}"
    echo "TOTAL_EXPECTED_CHECKS=${total_checks}"
    echo "TOTAL_PASSED_CHECKS=${passed_checks}"
} | tee -a "${RUN_REPORT}"

if [[ ${failed_runs} -ne 0 ]]; then
    echo "FULL_SOC_COVERAGE_REGRESSION=FAIL" | tee -a "${RUN_REPORT}"
    exit 1
fi

ucd_files=()

while IFS= read -r ucd; do
    ucd_files+=("${ucd}")
done < <(
    find "${COV_WORK}" -type f -name '*.ucd' | sort
)

echo "UCD_DATABASE_COUNT=${#ucd_files[@]}" | tee -a "${RUN_REPORT}"

if [[ ${#ucd_files[@]} -ne ${total_runs} ]]; then
    echo "ERROR: expected ${total_runs} UCD files" | tee -a "${RUN_REPORT}"
    echo "FULL_SOC_COVERAGE_REGRESSION=FAIL" | tee -a "${RUN_REPORT}"
    exit 1
fi

"${MERGER}" \
    --output "${MERGED_REPORT}" \
    --uncovered "${UNCOVERED_REPORT}" \
    "${ucd_files[@]}"

merge_rc=$?

if [[ ${merge_rc} -ne 0 ]]; then
    echo "FULL_SOC_COVERAGE_MERGE=FAIL" | tee -a "${RUN_REPORT}"
    exit 1
fi

{
    echo "FULL_SOC_COVERAGE_REGRESSION=PASS"
    echo "FULL_SOC_COVERAGE_MERGE=PASS"
    echo "MERGED_REPORT=${MERGED_REPORT}"
    echo "UNCOVERED_REPORT=${UNCOVERED_REPORT}"
} | tee -a "${RUN_REPORT}"

exit 0
