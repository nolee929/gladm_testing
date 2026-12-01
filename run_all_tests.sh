#!/usr/bin/env bash
set -uo pipefail

# Run every Robot Framework suite separately so reports are available by suite and by test.
cd "$(dirname "$0")"

if [[ ! -x .venv/bin/robot ]]; then
    echo "Error: .venv/bin/robot was not found. Activate or create the virtual environment first." >&2
    exit 1
fi

mkdir -p results/by-suite results/combined
rm -rf results/by-suite/*
rm -rf results/combined/*

suites=()
while IFS= read -r -d '' suite; do
    suite_name=$(basename "$suite" .robot)
    if [[ "$suite_name" == "run_all_tests" ]]; then
        continue
    fi
    suites+=("$suite")
done < <(find tests -maxdepth 1 -type f -name '*.robot' -print0 | sort -z)

failed_suites=0
xml_files=()

for suite in "${suites[@]}"; do
    suite_name=$(basename "$suite" .robot)
    suite_output="results/by-suite/$suite_name"
    mkdir -p "$suite_output"

    echo ""
    echo "Running $suite_name"
    echo "------------------------------"

    if .venv/bin/robot "$@" --outputdir "$suite_output" "$suite"; then
        echo "$suite_name: PASS"
    else
        echo "$suite_name: FAIL"
        failed_suites=$((failed_suites + 1))
    fi

    if [[ -f "$suite_output/output.xml" ]]; then
        xml_files+=("$suite_output/output.xml")
    fi
done

if (( ${#xml_files[@]} > 0 )); then
    .venv/bin/rebot --name "GLADM Combined Test Results" --outputdir results/combined "${xml_files[@]}"
fi

.venv/bin/python scripts/build_test_results_index.py "$PWD"

echo ""
echo "Results index: results/index.html"
echo "Combined report: results/combined/report.html"
echo "Suite reports: results/by-suite/<suite>/report.html"

echo "Suites failed: $failed_suites"
exit "$failed_suites"
