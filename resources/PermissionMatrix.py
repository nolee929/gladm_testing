"""WP-18 step 1: the role permission matrix. Calls every GLADM server endpoint as a signed-in account and compares
each answer with what that account's roles may do under the site's own Casbin rules.

How it decides, per endpoint (resources/testdata/permission_catalog.json, built by scripts/build_permission_catalog.py):

- **Allowed by the rules**: every ``@EnforcePermissions`` entry of the endpoint passes for one of the account's roles,
  read the way the server means its rules: a rule for the whole table (column ``*``; the table may be a ``prefix*``
  pattern), or a role check (``PermissionRole`` with no actions: the account holds the role). ItemEyes tables count only
  the ItemEyes roles (System Support: view), as ``ItemEyesRoleGate`` does.
- **Refused by the permission check**: the answer is 403 with ``{"error": "Access denied"}``, the body only
  ``EnforcePermissionsInterceptor`` sends. Any other answer means the call got past the check (a 404 for the missing
  record, a 400 for the empty body, a unit-scope 403 with its own message...).

Ids in paths are 999999999 (no such record) and bodies are ``{}`` (retried as ``[]`` or an empty form when the server
could not read ``{}``), so an allowed call finds nothing to change. Calls that could act on real data even so (a
POST with no id in its path, or a PUT/PATCH/DELETE with none) are made only by accounts the rules refuse; for
accounts they allow, those are recorded as "not tried".

Outcomes: ``refused`` and ``allowed`` (as the rules say), ``LEAK`` (the rules refuse it but the server let the account
through: a security bug; ``field rule`` when only a rule for one field of the table matches, see feedback #5),
``too strict`` (the rules allow it but the check refused: the endpoint asks for more than it declares; reported, not
failed), ``server error`` (5xx on an allowed call with a missing id; reported), ``inconclusive`` (no route matched,
the body or content type was refused before the check, a time-out). Local stack only: it sends writes.
"""
from __future__ import annotations

import csv
import json
import re
from pathlib import Path
from urllib.parse import urlparse

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn

_API = "/sgen-tcp-api"
_HERE = Path(__file__).resolve().parent
CATALOG = _HERE / "testdata" / "permission_catalog.json"
MISSING_ID = "999999999"
# Answers given before the permission check (it runs last, just before the method): they say nothing about it.
_BEFORE_CHECK_400 = re.compile(r"Invalid request body|JSON|deserializ|Cannot construct|Unrecognized field")
_UNIT_SCOPE = re.compile(r"only for your own unit and its subordinate units")
_FEATURE_OFF = re.compile(r"(isn't|is not|not) (available|on|switched on) (on|for) this (site|server)", re.I)
_ITEMEYES_ROLES = {"RESPONSIBLEOFFICER", "RESPONSIBLEINDIVIDUAL", "INVENTORYMARINE", "SUPPLYOFFICER", "SUPPLYMARINE",
                   "COMMANDINGOFFICER"}
_SUPPORT = "SYSTEMSUPPORTPERSONNEL"
# Calls an account never makes on itself here, whatever the rules say: they end or change the prober's own session.
_SELF_SESSION = re.compile(r"/(sign-out|logout|session|acting-as|testing/acting|password|end-oldest)(/|$)")

# One pool of fetch() calls in the page: [verb, url, bodyKind] each; answers [status, first 300 characters].
_POOL = r"""
const [calls, width, timeoutMs, done] = [arguments[0], arguments[1], arguments[2], arguments[arguments.length - 1]];
const out = new Array(calls.length);
const send = async (verb, url, kind) => {
  const ctl = new AbortController(); const t = setTimeout(() => ctl.abort(), timeoutMs);
  const init = {method: verb, credentials: 'include', headers: {Accept: 'application/json, */*;q=0.5'}, signal: ctl.signal};
  if (kind === 'json') { init.headers['Content-Type'] = 'application/json'; init.body = '{}'; }
  if (kind === 'list') { init.headers['Content-Type'] = 'application/json'; init.body = '[]'; }
  if (kind === 'form') { init.body = new FormData(); }
  try { const r = await fetch(url, init); const text = await r.text(); return [r.status, text.slice(0, 300)]; }
  catch (e) { return [e.name === 'AbortError' ? -1 : 0, String(e).slice(0, 300)]; }
  finally { clearTimeout(t); }
};
let next = 0;
const worker = async () => {
  while (next < calls.length) {
    const i = next++; const [verb, url, kind] = calls[i];
    let a = await send(verb, url, kind);
    // The body is read before the permission check: when {} could not be read, try a list, then an empty form.
    if (kind === 'json' && (a[0] === 400 || a[0] === 422) && (!a[1].trim() || /Invalid request body|JSON|deserializ|Cannot construct|parse/i.test(a[1]))) {
      const b = await send(verb, url, 'list'); if (b[0] !== 400) a = b;
      else { const c = await send(verb, url, 'form'); if (c[0] !== 400 && c[0] !== 415) a = c; }
    }
    if (kind === 'json' && a[0] === 415) a = await send(verb, url, 'form');
    out[i] = a;
  }
};
Promise.all(Array.from({length: width}, worker)).then(() => done(out), e => done({error: String(e)}));
"""


def _key_match(key: str, pattern: str) -> bool:
    """Casbin keyMatch: ``pattern`` may end in ``*`` (any rest)."""
    i = pattern.find("*")
    return key == pattern if i < 0 else key.startswith(pattern[:i])


@library(scope="GLOBAL")
class PermissionMatrix:
    def __init__(self):
        self.catalog = json.loads(CATALOG.read_text())
        self.rules: list[tuple[str, str, str, str]] = []   # (role, action, table pattern, column)
        self.summaries: list[dict] = []

    # ------------------------------------------------------------------ plumbing

    def _driver(self):
        return BuiltIn().get_library_instance("SeleniumLibrary").driver

    def _guard(self):
        target = BuiltIn().get_variable_value("${TARGET}", "live")
        host = urlparse(self._driver().current_url).hostname or ""
        if target != "local" or host not in ("localhost", "127.0.0.1"):
            raise AssertionError(f"The permission matrix sends writes: it runs only with TARGET:local on a localhost "
                                 f"page (TARGET={target}, page host {host or 'none'}).")

    def _get(self, path: str):
        status, text = self._driver().execute_async_script(_POOL, [["GET", _API + path, None]], 1, 60000)[0]
        if status != 200:
            raise AssertionError(f"GET {path} answered {status}: {text[:200]}")
        return json.loads(text) if text else None

    def _get_full(self, path: str):
        """As _get, but the whole body (the pool keeps 300 characters)."""
        script = ("const done = arguments[arguments.length - 1]; fetch(arguments[0], {credentials: 'include', "
                  "headers: {Accept: 'application/json'}}).then(async r => done([r.status, await r.text()]), "
                  "e => done([0, String(e)]));")
        status, text = self._driver().execute_async_script(script, _API + path)
        if status != 200:
            raise AssertionError(f"GET {path} answered {status}: {text[:200]}")
        return json.loads(text)

    # ------------------------------------------------------------------ rules

    @keyword("Load Permission Rules")
    def load_permission_rules(self):
        """Reads the site's live Casbin policy rows through Admin > Data browser (needs System Support). Returns how
        many. Run once per suite, signed in as demo.systemsupportpersonnel."""
        self._guard()
        rows, page = [], 0
        while True:
            reply = self._get_full(f"/data-browser/tables/casbin_rules/rows?page={page}&size=200")
            rows += reply.get("rows") or []
            if not reply.get("hasMore"):
                break
            page += 1
        self.rules = [(r["v0"], r["v1"], r["v2"], r["v3"] or "*") for r in rows
                      if r.get("ptype") == "p" and not r.get("deleted_at")]
        if len(self.rules) < 100:
            raise AssertionError(f"Only {len(self.rules)} permission rules came back from the data browser.")
        logger.info(f"{len(self.rules)} live permission rules; catalog built from server {self.catalog['serverCommit']}")
        return len(self.rules)

    def _allows(self, roles: set[str], table: str, action: str, field_rules: bool) -> bool:
        """Does a rule of one of ``roles`` allow ``action`` on ``table``? With field_rules, a rule for one column counts
        too (how the server's matcher reads them today)."""
        norm = {r.replace(" ", "").upper(): r for r in roles}
        if table.startswith("itemeyes"):
            counting = {r for n, r in norm.items() if n in _ITEMEYES_ROLES or (n == _SUPPORT and action == "view")}
        else:
            counting = roles
        return any(role in counting and act == action and _key_match(table, pattern) and (field_rules or col == "*")
                   for role, act, pattern, col in self.rules)

    def _expected(self, roles: set[str], perms: list[dict], field_rules: bool = False) -> bool:
        for p in perms:
            table = p["table"] or p["role"]
            if not p["actions"]:
                if p["role"] not in roles:
                    return False
                continue
            if not all(self._allows(roles, table, a, field_rules) for a in p["actions"]):
                return False
        return True

    # ------------------------------------------------------------------ the probe

    @keyword("Permission Matrix For Signed In Account")
    def permission_matrix_for_signed_in_account(self, width: int = 12, timeout_ms: int = 30000):
        """Calls every catalogued endpoint as the signed-in account and sorts each answer (see the module doc).
        Writes permission-matrix-<account>.csv to the output directory and returns a summary dict with the lists."""
        self._guard()
        if not self.rules:
            raise AssertionError("Run Load Permission Rules first.")
        me = self._get_full("/me/access")
        account, roles = me["user"]["username"], set(me.get("roles") or [])
        own_unit = str((me.get("unit") or {}).get("id") or MISSING_ID)
        plan, calls = [], []
        for e in self.catalog["endpoints"]:
            if _SELF_SESSION.search(e["path"]):
                continue
            allowed = self._expected(roles, e["perms"])
            # /units/{x} and {unitId}: the account's own unit, so the unit check in the /units/{unitId} locator (which runs before
            # the method's permission check) lets the call reach it. Every other id: a record that does not exist.
            path = re.sub(r"^/units/\{[^}]+\}", "/units/" + own_unit, e["path"])
            path = re.sub(r"\{unitId[^}]*\}", own_unit, path)
            has_id = "{" in path
            url = _API + re.sub(r"\{[^}]+\}", MISSING_ID, path)
            writes = e["verb"] != "GET"
            if writes and allowed and not has_id:
                plan.append((e, allowed, None))
                continue
            plan.append((e, allowed, len(calls)))
            calls.append([e["verb"], url, "json" if e["verb"] in ("POST", "PUT", "PATCH") else None])
        driver = self._driver()
        previous = driver.timeouts.script
        driver.set_script_timeout(900)          # the whole pool; each call has its own time-out (timeout_ms)
        try:
            answers = driver.execute_async_script(_POOL, calls, int(width), int(timeout_ms))
        finally:
            driver.set_script_timeout(previous)
        if isinstance(answers, dict):
            raise AssertionError(f"The calls stopped: {answers.get('error')}")
        if any(a[0] == 401 for a in answers):
            raise AssertionError(f"The session of {account} ended during the calls (401): the results are not usable.")
        rows, out = [], {k: [] for k in ("refused", "allowed", "LEAK", "too strict", "server error", "inconclusive",
                                         "not tried")}
        for e, allowed, idx in plan:
            route = f"{e['verb']} {e['path']}"
            if idx is None:
                kind, status, body = "not tried", "", "would act on real data: no id in its path"
            else:
                status, body = answers[idx]
                # The interceptor's refusal: JSON, or the same object as text on endpoints that send files or text.
                denied = status == 403 and (re.sub(r"\s", "", body) == '{"error":"Accessdenied"}'
                                            or body.startswith("ErrorResponse(error=Access denied,"))
                if status in (0, -1, 405, 406, 415) or (status == 404 and not body.strip() and not allowed) or \
                        (status == 400 and not denied and (not body.strip() or _BEFORE_CHECK_400.search(body))) or \
                        _FEATURE_OFF.search(body) or (status == 403 and not allowed and _UNIT_SCOPE.search(body)):
                    kind = "inconclusive"
                elif allowed:
                    kind = "too strict" if denied else ("server error" if status >= 500 else "allowed")
                else:
                    kind = "refused" if denied else "LEAK"
            note = ""
            if kind == "LEAK" and self._expected(roles, e["perms"], field_rules=True):
                note = "field rule"
            out[kind].append(f"{route} -> {status}{' (' + note + ')' if note else ''}")
            rows.append([e["verb"], e["path"], "allowed" if allowed else "refused", status, kind, note,
                         " / ".join(f"{p['table'] or p['role']}:{','.join(p['actions']) or 'role'}" for p in e["perms"]),
                         e["fn"], body[:160].replace("\n", " ")])
        outdir = Path(BuiltIn().get_variable_value("${OUTPUT DIR}", "."))
        with open(outdir / f"permission-matrix-{account}.csv", "w", newline="") as fh:
            w = csv.writer(fh)
            w.writerow(["verb", "path", "rules say", "status", "outcome", "note", "declares", "method", "answer"])
            w.writerows(sorted(rows, key=lambda r: (r[4] != "LEAK", r[4], r[1])))
        summary = {"account": account, "roles": sorted(roles), **{k: v for k, v in out.items()},
                   "counts": {k: len(v) for k, v in out.items()}}
        logger.info(f"{account} ({', '.join(sorted(roles)) or 'no roles'}): {summary['counts']}")
        self.summaries.append(summary)
        for k in ("too strict", "server error", "inconclusive"):
            if out[k]:
                logger.info(f"{k} ({len(out[k])}):\n" + "\n".join(out[k][:60]))
        return summary

    @keyword("Write Permission Matrix Summary")
    def write_permission_matrix_summary(self):
        """permission-matrix-summary.csv in the output directory: one row per account probed in this run, with its
        roles and how many endpoints fell in each outcome, and every leak. Returns its path (None when none ran)."""
        if not self.summaries:
            return None
        outdir = Path(BuiltIn().get_variable_value("${OUTPUT DIR}", "."))
        path = outdir / "permission-matrix-summary.csv"
        kinds = ["refused", "allowed", "LEAK", "too strict", "server error", "inconclusive", "not tried"]
        with open(path, "w", newline="") as fh:
            w = csv.writer(fh)
            w.writerow(["account", "roles", *kinds, "leaks"])
            for s in sorted(self.summaries, key=lambda s: s["account"]):
                w.writerow([s["account"], " ".join(s["roles"]), *[s["counts"][k] for k in kinds], " | ".join(s["LEAK"])])
        logger.info(f"Permission matrix summary: {path}", html=False)
        return str(path)
