#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")"

if [[ ! -x .venv/bin/robot ]]; then
    echo "Error: .venv/bin/robot was not found. Create the virtual environment and install requirements.txt." >&2
    exit 1
fi

# Let Robot discover the suites, apply filters, and report each test in one run.
exec .venv/bin/robot --name GLADM --outputdir results/combined "$@" tests/
