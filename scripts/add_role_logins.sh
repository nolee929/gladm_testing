#!/usr/bin/env bash
# Makes demo.<role> logins on the local stack through GLADM's own Admin > Users (no Docker), passwords into .env.
#
#   scripts/add_role_logins.sh                  # demo.tester (role TESTER)
#   scripts/add_role_logins.sh TESTER TESTLEAD  # several roles
#   RENEW=1 scripts/add_role_logins.sh          # new passwords even for logins .env already has
#
# Runs tasks/add_role_logins.robot with the repo's .venv Robot Framework. On Windows, run that task with robot
# (see the task's documentation).
set -euo pipefail
cd "$(dirname "$0")/.."
ROLES="${*:-TESTER}"
ROBOT="${ROBOT:-$(pwd)/.venv/bin/robot}"
[[ -x "$ROBOT" ]] || ROBOT=robot
OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT
renew=False
[[ -n "${RENEW:-}" ]] && renew=True
if "$ROBOT" --variable TARGET:local --variable "ROLES:${ROLES// /,}" --variable "RENEW:$renew" \
     --outputdir "$OUT" --console dotted tasks/add_role_logins.robot | grep -E '^\[local\]|FAIL|Fail|Error'; then :; fi
python3 -c 'import sys, xml.etree.ElementTree as E; s = E.parse(sys.argv[1]).getroot().find("statistics/total/stat"); sys.exit(s.get("fail") != "0")' "$OUT/output.xml" \
  || { echo "Failed: see the log above, or run the task with .venv/bin/robot for the full log." >&2; exit 1; }
