#!/usr/bin/env python3

import argparse
import csv
import subprocess
import sys
from collections import defaultdict
from pathlib import Path


CATEGORY_ORDER = [
    "COVBLOCK",
    "EXPRESSION",
    "TOGGLE",
    "FSM",
    "FUNCTIONAL",
    "ASSERTION",
    "COVER",
    "OTHER",
]


def read_ucd(dumper: Path, ucd: Path):
    result = subprocess.run(
        [str(dumper), str(ucd)],
        universal_newlines=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )

    if result.returncode != 0:
        print(result.stderr, file=sys.stderr)
        raise RuntimeError(f"UCIS dump failed for {ucd}")

    reader = csv.DictReader(result.stdout.splitlines(), delimiter="	")
    items = {}
    duplicate_count = 0

    for row in reader:
        key = (
            row["CATEGORY"],
            int(row["TYPE"]),
            row["HIERARCHY"],
            int(row["INDEX"]),
            row["ITEM"],
        )

        item = {
            "category": row["CATEGORY"],
            "type": int(row["TYPE"]),
            "hierarchy": row["HIERARCHY"],
            "index": int(row["INDEX"]),
            "item": row["ITEM"],
            "eligible": int(row["ELIGIBLE"]),
            "covered": int(row["COVERED"]),
            "unreachable": int(row["UNREACHABLE"]),
            "disabled": int(row["DISABLED"]),
            "source_file": row.get("SOURCE_FILE", "<unknown>"),
            "source_line": int(row.get("SOURCE_LINE", "0")),
        }

        if key in items:
            duplicate_count += 1

            if items[key] != item:
                raise RuntimeError(
                    f"Non-identical duplicate coverage key in {ucd}: {key}"
                )

            continue

        items[key] = item

    if not items:
        raise RuntimeError(f"No coverage items found in {ucd}")

    print(
        f"DEDUPLICATED_ITEMS={duplicate_count} "
        f"UNIQUE_ITEMS={len(items)}"
    )

    return items


def main():
    parser = argparse.ArgumentParser(
        description="Logically merge Xcelium UCIS coverage runs."
    )
    parser.add_argument(
        "--dumper",
        default="verification/coverage/bin/ucis_dump_items",
    )
    parser.add_argument(
        "--output",
        default="verification/reports/merged_coverage_summary.txt",
    )
    parser.add_argument(
        "--uncovered",
        default="verification/reports/merged_uncovered_items.tsv",
    )
    parser.add_argument("ucd", nargs="+")
    args = parser.parse_args()

    dumper = Path(args.dumper).resolve()
    ucd_files = [Path(path).resolve() for path in args.ucd]

    if not dumper.is_file():
        raise RuntimeError(f"UCIS dumper not found: {dumper}")

    merged = {}
    baseline_keys = None
    baseline_file = None

    for run_number, ucd in enumerate(ucd_files, start=1):
        if not ucd.is_file():
            raise RuntimeError(f"UCD file not found: {ucd}")

        run_items = read_ucd(dumper, ucd)
        run_keys = set(run_items)

        if baseline_keys is None:
            baseline_keys = run_keys
            baseline_file = ucd
        elif run_keys != baseline_keys:
            missing = baseline_keys - run_keys
            extra = run_keys - baseline_keys

            raise RuntimeError(
                f"Incompatible coverage model: {ucd}\n"
                f"Baseline: {baseline_file}\n"
                f"Missing keys: {len(missing)}\n"
                f"Extra keys: {len(extra)}"
            )

        for key, item in run_items.items():
            if key not in merged:
                merged[key] = dict(item)
                merged[key]["covered"] = 0
                merged[key]["hit_runs"] = 0
            else:
                current = merged[key]

                metadata_now = (
                    item["eligible"],
                    item["unreachable"],
                    item["disabled"],
                )
                metadata_saved = (
                    current["eligible"],
                    current["unreachable"],
                    current["disabled"],
                )

                if metadata_now != metadata_saved:
                    raise RuntimeError(
                        f"Coverage metadata mismatch for key: {key}"
                    )

            if item["covered"]:
                merged[key]["covered"] = 1
                merged[key]["hit_runs"] += 1

        print(
            f"LOADED_RUN={run_number} ITEMS={len(run_items)} "
            f"UCD={ucd}"
        )

    totals = defaultdict(
        lambda: {
            "eligible": 0,
            "covered": 0,
            "unreachable": 0,
            "disabled": 0,
        }
    )

    for item in merged.values():
        category = item["category"]
        totals[category]["eligible"] += item["eligible"]
        totals[category]["covered"] += item["covered"]
        totals[category]["unreachable"] += item["unreachable"]
        totals[category]["disabled"] += item["disabled"]

    lines = [
        "FULL SOC MERGED UCIS COVERAGE SUMMARY",
        "=====================================",
        f"UCIS_RUNS_MERGED={len(ucd_files)}",
        f"UNIQUE_COVERAGE_ITEMS={len(merged)}",
        "MODEL_COMPATIBILITY=PASS",
        "",
    ]

    for category in CATEGORY_ORDER:
        stat = totals[category]
        eligible = stat["eligible"]
        covered = stat["covered"]
        uncovered = eligible - covered

        percent = (
            f"{100.0 * covered / eligible:.2f}"
            if eligible
            else "N/A"
        )

        lines.append(
            f"{category:<12} "
            f"ELIGIBLE={eligible} "
            f"COVERED={covered} "
            f"UNCOVERED={uncovered} "
            f"UNREACHABLE={stat['unreachable']} "
            f"DISABLED={stat['disabled']} "
            f"PERCENT={percent}"
        )

    lines.extend(
        [
            "",
            "MERGED_COVERAGE_REPORT_GENERATED=PASS",
        ]
    )

    report_text = "\n".join(lines) + "\n"

    output_path = Path(args.output)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(report_text)

    uncovered_path = Path(args.uncovered)
    uncovered_path.parent.mkdir(parents=True, exist_ok=True)

    with uncovered_path.open("w", newline="") as handle:
        writer = csv.writer(handle, delimiter="\t")
        writer.writerow(
            [
                "CATEGORY",
                "TYPE",
                "HIERARCHY",
                "INDEX",
                "ITEM",
                "SOURCE_FILE",
                "SOURCE_LINE",
            ]
        )

        for key in sorted(merged):
            item = merged[key]

            if item["eligible"] and not item["covered"]:
                writer.writerow(
                    [
                        item["category"],
                        item["type"],
                        item["hierarchy"],
                        item["index"],
                        item["item"],
                        item["source_file"],
                        item["source_line"],
                    ]
                )

    print()
    print(report_text, end="")
    print(f"SUMMARY_REPORT={output_path}")
    print(f"UNCOVERED_ITEMS={uncovered_path}")


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(f"ERROR: {error}", file=sys.stderr)
        sys.exit(1)
