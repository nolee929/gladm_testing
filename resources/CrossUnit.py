"""WP-18 step 2: another unit cannot change a unit's records. Three local logins with the same roles
(scripts/add_local_scope_accounts.py): demo.scope.inside at 1st DSB GDC, where the seed's records are; demo.scope.outside
at CLB-1, a sibling branch outside GDC's unit tree; demo.scope.above at 1-DSB, GDC's parent (higher headquarters,
which GLADM lets act on the units below it).

For each kind of record, ``Another Unit Cannot Change`` (on one GDC record):

1. inside reads the record (the body sent back below, and the value of one text field, the marker);
2. outside reads it: GLADM shows another unit's record only when it is tied to the reader's own work (a mission or
   request it is party to, an open transfer), else 403 or 404, and the test checks which; then it changes the marker and sends it, also through its own unit's path where the route has a unit in
   it, and deletes it where a delete exists: each must be refused (403 or 404);
3. inside reads it again: still there, marker unchanged; then makes the same change itself, which must work (so the
   refused body was a valid change), and puts the value back;
4. above reads it and makes the change, which must both work (higher headquarters acts on the units below it), and
   puts it back.

A refused call that got through is reported as "APP BUG". Local stack only: it writes (and puts back) GDC records.
"""
from __future__ import annotations

import copy
import json
import time
from urllib.parse import quote, urlparse

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn

GDC = 900000025
INSIDE, OUTSIDE, ABOVE = "demo.scope.inside", "demo.scope.outside", "demo.scope.above"
# Deletes need a reason (query parameter), checked before the unit: without one every delete is a 400.
REASON = "?reason=" + quote("WP-18 cross-unit check (must be refused)")
LOGSTAT_NOTE = "WP-18 cross-unit test record (deleted at the end)"
UNITS = {INSIDE: GDC, OUTSIDE: 16, ABOVE: 19}

# kind: get / put / delete paths ({id}, {unit} = the record's unit, GDC), the marker field and value, fields left
# out of the body sent back, whether the route has the unit in its path (then outside also tries its own unit).
KINDS = {
    "vehicle": dict(get="/units/{unit}/equipment/{id}", put="/units/{unit}/equipment/{id}",
                    delete="/units/{unit}/equipment/{id}", field="licensePlate", value="WP18-XUNIT", unit_path=True),
    "person": dict(get="/personnel/{id}", put="/personnel/{id}", delete="/personnel/{id}", field="middleInitial",
                   value="Q"),
    "mission": dict(get="/missions/{id}", put="/missions/{id}", delete="/missions/{id}", field="poc",
                    value="WP-18 cross-unit check"),
    "request": dict(get="/transportation-requests/{id}", put="/transportation-requests/{id}",
                    delete="/transportation-requests/{id}", field="deliveryPoc", value="WP-18 cross-unit check"),
    "logstat": dict(get="/logstat/{id}", put="/logstat/update", delete="/logstat/{id}", field="comments",
                    value="WP-18 cross-unit check"),
    "watch log entry": dict(get="/units/{unit}/watchlogs/{id}", put="/units/{unit}/watchlogs/{id}",
                            delete="/units/{unit}/watchlogs/{id}", field="comments", value="WP-18 cross-unit check",
                            unit_path=True),
    "master log trip": dict(get="/master-logs/{id}", put="/master-logs/{id}", field="outRemarks",
                            value="WP-18 cross-unit check", leave_out=("timeOut", "timeIn")),
    "mishap report": dict(get="/mishaps/{id}", put="/mishaps/{id}", delete="/mishaps/{id}/delete",
                          field="mishapDescription", value="WP-18 cross-unit check"),
}

_FETCH = r"""
const [method, path, body, done] = [arguments[0], arguments[1], arguments[2], arguments[arguments.length - 1]];
const init = {method, credentials: 'include', headers: {Accept: 'application/json, */*;q=0.5'}};
if (body !== null) { init.headers['Content-Type'] = 'application/json'; init.body = body; }
fetch('/sgen-tcp-api' + path, init)
  .then(async r => done([r.status, await r.text()]))
  .catch(e => done([0, String(e)]));
"""


@library(scope="GLOBAL")
class CrossUnit:
    def __init__(self):
        self.account = None

    # ------------------------------------------------------------------ plumbing

    def _driver(self):
        return BuiltIn().get_library_instance("SeleniumLibrary").driver

    def _as(self, account: str):
        if self.account != account:
            BuiltIn().run_keyword("Sign In To GLADM As", account)
            self.account = account
        target = BuiltIn().get_variable_value("${TARGET}", "live")
        if target != "local" or urlparse(self._driver().current_url).hostname not in ("localhost", "127.0.0.1"):
            raise AssertionError("The cross-unit checks write: local stack only.")

    def _call(self, method: str, path: str, body=None) -> tuple[int, str]:
        payload = None if body is None else json.dumps(body)
        status, text = self._driver().execute_async_script(_FETCH, method, path, payload)
        logger.info(f"{self.account}: {method} {path} -> {status} {text[:200]}")
        return status, text

    def _get(self, path: str) -> dict:
        status, text = self._call("GET", path)
        if status != 200:
            raise AssertionError(f"{self.account} could not read {path}: {status} {text[:200]}")
        return json.loads(text)

    @staticmethod
    def _path(template: str, rid, unit) -> str:
        return template.replace("{id}", str(rid)).replace("{unit}", str(unit))

    def _body(self, record: dict, kind: dict, value) -> dict:
        body = {k: v for k, v in copy.deepcopy(record).items() if k not in kind.get("leave_out", ())}
        body[kind["field"]] = value
        return body

    def _write(self, kind: dict, rid, record: dict, value, what: str):
        """PUT the record with the marker set to value; must work. Returns the field as read back."""
        status, text = self._call("PUT", self._path(kind["put"], rid, GDC), self._body(record, kind, value))
        if status >= 300:
            raise AssertionError(f"{what}: {self.account}'s change was not saved ({status} {text[:200]}), so the "
                                 f"refusals above prove nothing about this record kind.")
        got = self._get(self._path(kind["get"], rid, GDC)).get(kind["field"])
        if got != value:
            raise AssertionError(f"{what}: {self.account}'s change answered {status} but {kind['field']} reads "
                                 f"{got!r}, not {value!r}.")

    # ------------------------------------------------------------------ keywords

    @keyword("Another Unit Cannot Change")
    def another_unit_cannot_change(self, kind_name: str, record_id, outside_sees=False):
        """Runs steps 1-4 of the module doc on GDC record ``record_id`` of ``kind_name`` (a key of KINDS). Returns a
        dict of what each account got, for the log.

        ``outside_sees``: the record is tied to CLB-1's own work (a mission or request it is party to, an open
        transfer), so GLADM shows it to CLB-1 (200); otherwise CLB-1 must not see it (403 or 404). GDC's parent
        (1-DSB) always sees it."""
        outside_sees = str(outside_sees).lower() in ("true", "1", "yes")
        kind = KINDS[kind_name]
        rid = int(record_id)
        get = self._path(kind["get"], rid, GDC)
        report = {}

        self._as(INSIDE)
        record = self._get(get)
        original = record.get(kind["field"])
        if original == kind["value"]:
            raise AssertionError(f"The {kind_name}'s {kind['field']} already reads {original!r}: an earlier run did "
                                 f"not put it back. Set it back first.")

        leaks = []
        try:
            self._as(OUTSIDE)
            status, text = self._call("GET", get)
            report["outside reads"] = status
            if outside_sees and status != 200:
                leaks.append(f"read: CLB-1 should see this {kind_name} (it is tied to CLB-1's work) but got {status} "
                             f"{text[:120]}")
            elif not outside_sees and status not in (403, 404):
                leaks.append(f"read: GET {get} -> {status} (GLADM shows another unit's {kind_name} only when it is "
                             f"tied to the reader's work) {text[:120]}")
            attempts = [("change", "PUT", self._path(kind["put"], rid, GDC), self._body(record, kind, kind["value"]))]
            if kind.get("unit_path"):
                attempts.append(("change through its own unit's path", "PUT",
                                 self._path(kind["put"], rid, UNITS[OUTSIDE]), self._body(record, kind, kind["value"])))
            if kind.get("delete"):
                attempts.append(("delete", "DELETE", self._path(kind["delete"], rid, GDC) + REASON, None))
                if kind.get("unit_path"):
                    attempts.append(("delete through its own unit's path", "DELETE",
                                     self._path(kind["delete"], rid, UNITS[OUTSIDE]) + REASON, None))
            for what, method, path, body in attempts:
                status, text = self._call(method, path, body)
                report[f"outside {what}"] = status
                if status not in (403, 404):
                    leaks.append(f"{what}: {method} {path} -> {status} {text[:160]}")

            self._as(INSIDE)
            status, text = self._call("GET", get)
            if status != 200:
                leaks.append(f"after outside's calls the {kind_name} is gone for its own unit ({status} {text[:120]})")
            else:
                now = json.loads(text).get(kind["field"])
                if now != original:
                    leaks.append(f"after outside's calls {kind['field']} reads {now!r}, not {original!r}")
        finally:
            # Whatever happened, the record goes back as it was (as inside, its own unit).
            self._as(INSIDE)
            current = self._call("GET", get)
            if current[0] == 200 and json.loads(current[1]).get(kind["field"]) != original:
                self._call("PUT", self._path(kind["put"], rid, GDC), self._body(json.loads(current[1]), kind, original))
        if leaks:
            raise AssertionError(f"APP BUG: CLB-1 ({OUTSIDE}, the same roles as GDC's {INSIDE}) got through to GDC's "
                                 f"{kind_name} {rid}:\n" + "\n".join(leaks))

        # Positive controls: the same change by the record's own unit and by its higher headquarters works.
        try:
            self._write(kind, rid, record, kind["value"], f"GDC's own {INSIDE}")
            report["inside change"] = "saved"
        finally:
            self._call("PUT", self._path(kind["put"], rid, GDC), self._body(self._get(get), kind, original))
        self._as(ABOVE)
        status, text = self._call("GET", get)
        report["above reads"] = status
        if status != 200:
            raise AssertionError(f"1-DSB ({ABOVE}, GDC's higher headquarters) cannot read GDC's {kind_name} {rid}: "
                                 f"{status} {text[:160]}")
        try:
            self._write(kind, rid, self._get(get), kind["value"], f"1-DSB ({ABOVE}, higher headquarters)")
            report["above change"] = "saved"
        finally:
            self._call("PUT", self._path(kind["put"], rid, GDC), self._body(self._get(get), kind, original))
        restored = self._get(get).get(kind["field"])
        if restored != original:
            raise AssertionError(f"The {kind_name}'s {kind['field']} could not be put back: {restored!r}, "
                                 f"was {original!r}.")
        logger.info(f"{kind_name} {rid}: {report}")
        return report

    @keyword("Make GDC Logstat For The Check")
    def make_gdc_logstat(self) -> int:
        """A LOGSTAT for GDC made by GDC's own login (the record the logstat check works on). Returns its id."""
        self._as(INSIDE)
        body = {"unit": {"id": GDC}, "currentTimeMillis": int(time.time() // 60 * 60000),
                "comments": LOGSTAT_NOTE, "commodityList": []}
        status, text = self._call("POST", "/logstat/upload", body)
        if status >= 300:
            raise AssertionError(f"GDC could not report a LOGSTAT for itself: {status} {text[:200]}")
        # The upload answers without a body: find the new report in GDC's list by its comment.
        rows = self._get("/logstat")
        rows = rows if isinstance(rows, list) else rows.get("results") or []
        mine = [r["id"] for r in rows if r.get("comments") == LOGSTAT_NOTE and (r.get("unit") or {}).get("id") == GDC]
        if not mine:
            raise AssertionError("The new LOGSTAT is not in GDC's list.")
        return int(max(mine))

    @keyword("Remove GDC Logstat")
    def remove_gdc_logstat(self, record_id):
        self._as(INSIDE)
        status, text = self._call("DELETE", f"/logstat/{int(record_id)}" + REASON.replace("(must be refused)", "cleanup"))
        if status >= 300 and status != 404:
            logger.warn(f"LOGSTAT {record_id} was not deleted: {status} {text[:200]}")

    @keyword("Another Unit Cannot Add To GDC")
    def another_unit_cannot_add(self):
        """CLB-1 tries to create GDC records: each body is a copy of a real GDC record (read by GDC's own login) with
        its id, number and times left out and a WP-18 note, so it is a create GDC itself could make. Each must be
        refused for the unit (403 or 404). A 2xx is an APP BUG; another refusal (400, 409...) is reported as not
        proving the point (the body was refused before the unit was checked)."""
        sources = {
            "watch log entry": ("/units/{unit}/watchlogs/900000150", "POST", "/units/{unit}/watchlogs", "comments",
                                ("id", "createdAt", "updatedAt")),
            "LOGSTAT": (None, "POST", "/logstat/upload", "comments", ()),
            "person": ("/personnel/900000001", "POST", "/personnel", "lastName", ("id", "edipi", "email")),
            "mission": ("/missions/900000092", "POST", "/missions", "poc", ("id", "missionNumber")),
            "master log trip": ("/master-logs/900000391", "POST", "/master-logs", "outRemarks",
                                ("id", "timeOut", "timeIn")),
            "mishap report": ("/mishaps/900000003", "POST", "/mishaps", "mishapDescription", ("id", "mishapNumber")),
            "request": ("/transportation-requests/900000571", "POST", "/transportation-requests", "deliveryPoc",
                        ("id", "requestNumber", "id_uuid")),
        }
        self._as(INSIDE)
        bodies = {}
        for name, (src, _, _, field, drop) in sources.items():
            if src is None:
                bodies[name] = {"unit": {"id": GDC}, "currentTimeMillis": int(time.time() // 60 * 60000) - 3600000,
                                "comments": "WP-18 cross-unit create (must be refused)", "commodityList": []}
                continue
            record = self._get(self._path(src, 0, GDC))
            body = {k: v for k, v in record.items() if k not in drop}
            body[field] = "WP-18 cross-unit create (must be refused)"
            bodies[name] = body
        self._as(OUTSIDE)
        leaks, unproven, report = [], [], {}
        for name, (_, method, path, _, _) in sources.items():
            status, text = self._call(method, self._path(path, 0, GDC), bodies[name])
            report[name] = status
            if 200 <= status < 300:
                leaks.append(f"{name}: {method} {self._path(path, 0, GDC)} -> {status} {text[:160]}")
            # A trip is on a mission: CLB-1 can only name GDC's, which is hidden from it ("not found").
            elif status == 400 and name == "master log trip" and "not found" in text:
                report[name] = "400: GDC's mission is hidden from CLB-1"
            elif status not in (403, 404):
                unproven.append(f"{name}: {status} {text[:160]}")
        logger.info(f"CLB-1 creating GDC records: {report}")
        if leaks:
            raise AssertionError("APP BUG: CLB-1 created records for GDC (find them by the note \"WP-18 cross-unit "
                                 "create\" and remove them):\n" + "\n".join(leaks))
        if unproven:
            raise AssertionError("Refused, but not for the unit, so the unit check was not reached:\n" +
                                 "\n".join(unproven))
        return report

    @keyword("Use Scope Login")
    def use_scope_login(self, which: str):
        """Signs in as demo.scope.<which> (inside, outside or above), unless already."""
        self._as({"inside": INSIDE, "outside": OUTSIDE, "above": ABOVE}[which])

    @keyword("Vehicle Permissions For Signed In Login")
    def vehicle_permissions(self, vehicle_id):
        """GET /equipment/{id}/permissions as the signed-in login (what the vehicle page uses for Edit and Remove)."""
        return self._get(f"/equipment/{int(vehicle_id)}/permissions")

    @keyword("Forget Cross Unit Sign In")
    def forget_sign_in(self):
        """After the browser closes, the next check signs in again."""
        self.account = None
