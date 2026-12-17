#!/usr/bin/env bash
# Forwards the feedback drafts you approved on the local stack (Admin > Feedback: status Triaged) to a GLADM site.
#
#   scripts/forward_feedback.sh              # to live, as the .env USERNAME (asks for the one-time code if needed)
#   FEEDBACK_OTP=123456 scripts/forward_feedback.sh   # with the one-time code, when live asks for one
#   scripts/forward_feedback.sh --to local   # a dry run of the whole flow against the local stack itself
#
# 1. export: copies the approved drafts and their screenshots to feedback/outbox/<local id>/ (local stack)
# 2. you check the list (and the screenshots) and say yes
# 3. send:   files each one on the target site with its screenshots (writes sent.json beside it)
# 4. mark:   sets each local draft Done, links it to the new item, and moves it to feedback/sent/
# Re-running is safe: a sent draft is never sent again, and a half-finished run picks up where it stopped.
set -euo pipefail
cd "$(dirname "$0")/.."
TO=live
[[ "${1:-}" == "--to" ]] && TO="${2:?--to needs live or local}"
ROBOT="${ROBOT:-$(pwd)/.venv/bin/robot}"
[[ -x "$ROBOT" ]] || ROBOT=robot
OUT="$(mktemp -d)"
# A dry run to the local stack sends as another demo account, so the copy is not mistaken for the draft itself.
SEND_USER="${FEEDBACK_SEND_USER:-demo.dispatcher}"
phase() { local extra=(); [[ "$1" == local && "$2" == send ]] && extra=(--variable "LOCAL_USER:$SEND_USER")
          # Live asks for a one-time code when the saved sign-in has expired: FEEDBACK_OTP=123456 passes it on.
          [[ "$1" == live && -n "${FEEDBACK_OTP:-}" ]] && extra+=(--variable "OTP:$FEEDBACK_OTP")
          "$ROBOT" --variable TARGET:"$1" --variable FEEDBACK_PHASE:"$2" "${extra[@]}" --outputdir "$OUT/$2" --console dotted \
            tasks/feedback_forward.robot | grep -E '^\[feedback\]|FAIL|Fail|Error' || true
          python3 -c 'import sys, xml.etree.ElementTree as E; s = E.parse(sys.argv[1]).getroot().find("statistics/total/stat"); sys.exit(s.get("fail") != "0")' "$OUT/$2/output.xml" \
            || { echo "The $2 step failed: see $OUT/$2/log.html"; exit 1; }; return 0; }

phase local export
shopt -s nullglob
pending=()
for d in feedback/outbox/*/; do [[ -f "$d/sent.json" ]] || pending+=("$d"); done
if ((${#pending[@]})); then
  echo; echo "Approved feedback ready to send to $TO:"
  for d in "${pending[@]}"; do
    python3 - "$d" <<'PY'
import json, sys, pathlib
d = pathlib.Path(sys.argv[1]); i = json.loads((d / "item.json").read_text())
print(f"\n  #{i['localId']} [{i['type']}] {i['title']}\n     page: {i.get('pageUrl') or '-'}")
for p in i.get("pictures") or []: print(f"     screenshot: {(d / p).resolve()}")
PY
  done
  echo
  user=$(grep -E '^USERNAME=' .env 2>/dev/null | cut -d= -f2- || true); [[ "$TO" == local ]] && user="$SEND_USER"
  read -r -p "Send these ${#pending[@]} item(s) to $TO${user:+ as $user}? [y/N] " answer
  [[ "$answer" =~ ^[Yy]$ ]] || { echo "Nothing sent. They stay approved; run this again when ready."; exit 0; }
  phase "$TO" send
fi
if compgen -G "feedback/outbox/*/sent.json" >/dev/null; then phase local mark; fi
echo "Done."
