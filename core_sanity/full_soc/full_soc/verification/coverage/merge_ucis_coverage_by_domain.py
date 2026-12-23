#!/usr/bin/env python3

import argparse
import csv
import subprocess
import sys
from collections import defaultdict
from pathlib import Path


CATEGORIES = [
    "COVBLOCK",
    "EXPRESSION",
    "TOGGLE",
    "FSM",
    "FUNCTIONAL",
    "ASSERTION",
    "COVER",
    "OTHER",
]

DOMAINS = ["INSTANCE", "DU", "UNKNOWN"]


def dump_ucd(dumper, ucd):
    process = subprocess.Popen(
        [str(dumper), str(ucd)],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        universal_newlines=True,
    )

    stdout, stderr = process.communicate()

    if process.returncode != 0:
        raise RuntimeError(
            "UCIS dump failed for %s\n%s" % (ucd, stderr)
        )

    items = {}
    duplicate_count = 0

    for row in csv.DictReader(stdout.splitlines(), delimiter="\t"):
        key = (
            row["DOMAIN"],
            row["CATEGORY"],
            int(row["TYPE"]),
            row["HIERARCHY"],
            int(row["INDEX"]),
            row["ITEM"],
        )

        item = {
            "domain": row["DOMAIN"],
            "category": row["CATEGORY"],
            "type": int(row["TYPE"]),
            "hierarchy": row["HIERARCHY"],
            "index": int(row["INDEX"]),
            "item": row["ITEM"],
            "eligible": int(row["ELIGIBLE"]),
            "covered": int(row["COVERED"]),
            "unreachable": int(row["UNREACHABLE"]),
            "disabled": int(row["DISABLED"]),
            "source_file": row["SOURCE_FILE"],
            "source_line": int(row["SOURCE_LINE"]),
        }

        if key in items:
            duplicate_count += 1

            if items[key] != item:
                raise RuntimeError(
                    "Non-identical duplicate key in %s: %s"
                    % (ucd, key)
                )

            continue

        items[key] = item

    if not items:
        raise RuntimeError("No UCIS items found in %s" % ucd)

    print(
        "RUN=%s UNIQUE_ITEMS=%d DUPLICATES=%d"
        % (ucd.parent.name, len(items), duplicate_count)
    )

    return items


def load_exclusions(filename):
    exclusions = []

    if not filename:
        return exclusions

    exclusion_path = Path(filename)

    with exclusion_path.open(newline="") as handle:
        reader = csv.DictReader(handle, delimiter="\t")

        required = {
            "DOMAIN",
            "CATEGORY",
            "SOURCE_FILE",
            "SOURCE_LINE",
            "REASON",
        }

        if not reader.fieldnames or not required.issubset(reader.fieldnames):
            raise RuntimeError(
                "Invalid exclusion file columns: %s" % exclusion_path
            )

        for row in reader:
            index_text = row.get("INDEX", "").strip()

            exclusions.append({
                "domain": row["DOMAIN"].strip(),
                "category": row["CATEGORY"].strip(),
                "source_file": row["SOURCE_FILE"].strip(),
                "source_line": int(row["SOURCE_LINE"]),
                "hierarchy": row.get("HIERARCHY", "").strip(),
                "index": int(index_text) if index_text else None,
                "item": row.get("ITEM", "").strip(),
                "reason": row["REASON"].strip(),
            })

    return exclusions


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--dumper",
        default="verification/coverage/bin/ucis_dump_items",
    )
    parser.add_argument(
        "--output",
        default="verification/reports/"
                "full_soc_domain_coverage_summary.txt",
    )
    parser.add_argument(
        "--uncovered",
        default="verification/reports/"
                "full_soc_domain_uncovered_items.tsv",
    )
    parser.add_argument(
        "--exclusions",
        default=None,
        help="TSV file containing approved coverage exclusions",
    )
    parser.add_argument(
        "--excluded-report",
        default="verification/reports/"
                "full_soc_domain_applied_exclusions.tsv",
    )
    parser.add_argument("ucd", nargs="+")
    args = parser.parse_args()

    dumper = Path(args.dumper).resolve()
    ucd_files = [Path(name).resolve() for name in args.ucd]

    exclusions = load_exclusions(args.exclusions)

    merged = {}
    baseline_keys = None
    baseline_file = None

    for ucd in ucd_files:
        run_items = dump_ucd(dumper, ucd)
        run_keys = set(run_items)

        if baseline_keys is None:
            baseline_keys = run_keys
            baseline_file = ucd
        elif run_keys != baseline_keys:
            raise RuntimeError(
                "Coverage model mismatch:\n"
                "BASELINE=%s\n"
                "CURRENT=%s\n"
                "MISSING=%d EXTRA=%d"
                % (
                    baseline_file,
                    ucd,
                    len(baseline_keys - run_keys),
                    len(run_keys - baseline_keys),
                )
            )

        for key, item in run_items.items():
            if key not in merged:
                merged[key] = dict(item)
                merged[key]["covered"] = 0

            if item["covered"]:
                merged[key]["covered"] = 1

    applied_exclusions = []

    for exclusion in exclusions:
        matches = []

        for item in merged.values():
            source_name = item["source_file"].replace("\\\\", "/").split("/")[-1]

            if (
                item["domain"] == exclusion["domain"]
                and item["category"] == exclusion["category"]
                and source_name == exclusion["source_file"]
                and item["source_line"] == exclusion["source_line"]
                and (
                    not exclusion["hierarchy"]
                    or item["hierarchy"] == exclusion["hierarchy"]
                )
                and (
                    exclusion["index"] is None
                    or item["index"] == exclusion["index"]
                )
                and (
                    not exclusion["item"]
                    or item["item"] == exclusion["item"]
                )
            ):
                matches.append(item)

        if len(matches) != 1:
            raise RuntimeError(
                "Exclusion must match exactly one coverage item: "
                "%s:%d DOMAIN=%s CATEGORY=%s MATCHES=%d"
                % (
                    exclusion["source_file"],
                    exclusion["source_line"],
                    exclusion["domain"],
                    exclusion["category"],
                    len(matches),
                )
            )

        item = matches[0]

        if not item["eligible"]:
            raise RuntimeError(
                "Exclusion matched an ineligible item: %s:%d"
                % (
                    exclusion["source_file"],
                    exclusion["source_line"],
                )
            )

        if item["covered"]:
            raise RuntimeError(
                "Exclusion matched an already covered item: %s:%d"
                % (
                    exclusion["source_file"],
                    exclusion["source_line"],
                )
            )

        item["eligible"] = 0
        item["unreachable"] = 1
        item["exclusion_reason"] = exclusion["reason"]
        applied_exclusions.append(item)

    totals = defaultdict(
        lambda: {
            "eligible": 0,
            "covered": 0,
            "unreachable": 0,
            "disabled": 0,
        }
    )

    for item in merged.values():
        key = (item["domain"], item["category"])
        totals[key]["eligible"] += item["eligible"]
        totals[key]["covered"] += item["covered"]
        totals[key]["unreachable"] += item["unreachable"]
        totals[key]["disabled"] += item["disabled"]

    lines = [
        "FULL SOC DOMAIN-AWARE UCIS COVERAGE SUMMARY",
        "===========================================",
        "UCIS_RUNS_MERGED=%d" % len(ucd_files),
        "MODEL_COMPATIBILITY=PASS",
        "SIGNOFF_BASIS=INSTANCE",
        "EXCLUSION_FILE=%s" % (
            Path(args.exclusions) if args.exclusions else "NONE"
        ),
        "EXCLUSIONS_REQUESTED=%d" % len(exclusions),
        "EXCLUSIONS_APPLIED=%d" % len(applied_exclusions),
        "",
    ]

    for domain in DOMAINS:
        domain_items = sum(
            1 for item in merged.values()
            if item["domain"] == domain
        )

        lines.append("DOMAIN=%s ITEMS=%d" % (domain, domain_items))

        for category in CATEGORIES:
            stat = totals[(domain, category)]
            eligible = stat["eligible"]
            covered = stat["covered"]
            uncovered = eligible - covered

            if eligible:
                percent = "%.2f" % (
                    100.0 * covered / eligible
                )
            else:
                percent = "N/A"

            lines.append(
                "%-12s ELIGIBLE=%d COVERED=%d "
                "UNCOVERED=%d UNREACHABLE=%d "
                "DISABLED=%d PERCENT=%s"
                % (
                    category,
                    eligible,
                    covered,
                    uncovered,
                    stat["unreachable"],
                    stat["disabled"],
                    percent,
                )
            )

        lines.append("")

    lines.append("DOMAIN_AWARE_COVERAGE_REPORT=PASS")

    report = "\n".join(lines) + "\n"

    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(report)

    uncovered = Path(args.uncovered)
    uncovered.parent.mkdir(parents=True, exist_ok=True)

    with uncovered.open("w", newline="") as handle:
        writer = csv.writer(handle, delimiter="\t")

        writer.writerow([
            "DOMAIN",
            "CATEGORY",
            "TYPE",
            "HIERARCHY",
            "INDEX",
            "ITEM",
            "SOURCE_FILE",
            "SOURCE_LINE",
        ])

        for key in sorted(merged):
            item = merged[key]

            if item["eligible"] and not item["covered"]:
                writer.writerow([
                    item["domain"],
                    item["category"],
                    item["type"],
                    item["hierarchy"],
                    item["index"],
                    item["item"],
                    item["source_file"],
                    item["source_line"],
                ])

    excluded_report = Path(args.excluded_report)
    excluded_report.parent.mkdir(parents=True, exist_ok=True)

    with excluded_report.open("w", newline="") as handle:
        writer = csv.writer(handle, delimiter="\t")

        writer.writerow([
            "DOMAIN",
            "CATEGORY",
            "HIERARCHY",
            "SOURCE_FILE",
            "SOURCE_LINE",
            "REASON",
        ])

        for item in applied_exclusions:
            writer.writerow([
                item["domain"],
                item["category"],
                item["hierarchy"],
                item["source_file"],
                item["source_line"],
                item["exclusion_reason"],
            ])

    print()
    print(report, end="")
    print("SUMMARY_REPORT=%s" % output)
    print("UNCOVERED_REPORT=%s" % uncovered)
    print("EXCLUDED_REPORT=%s" % excluded_report)


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print("ERROR: %s" % error, file=sys.stderr)
        sys.exit(1)
