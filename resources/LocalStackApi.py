"""Test data on the local GLADM developer stack (TARGET:local), through the signed-in browser.

The calls are the ones the app's own pages make (Admin > System > Test data, Admin > Testing > Practice units), sent
with fetch() from the open GLADM page, so they carry the browser's session like a click would. Every keyword refuses
to run unless TARGET is local and the page is on a localhost origin: nothing here can write to the live site.
"""

from __future__ import annotations

import contextlib
import functools
import importlib.util
import json
import logging
from pathlib import Path

try:
    import fcntl
except ImportError:  # Windows: no parallel runs there (scripts/run_parallel.sh is Linux/WSL), so no lock needed
    fcntl = None
from urllib.parse import urlparse

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn
from robot.utils import timestr_to_secs

_API = "/sgen-tcp-api"
# Selenium logs each command's response at DEBUG; a generated password comes back in one, so these stay quiet then.
_SELENIUM_LOGGERS = ("selenium.webdriver.remote.remote_connection", "urllib3.connectionpool")
_HOME_UNIT = 900000025  # Group Distribution Company, 1st DSB: demo.dispatcher's, as scripts/add_local_role_accounts.py


# Parallel runs (scripts/run_parallel.sh) share one local stack: two runs must not both find a test scenario missing
# and load it at once. Every "Ensure Local ..." keyword holds this lock, shared by all runs on this machine, while it
# checks and fills. The depth count lets one of them call another (practice unit -> scenario) without deadlock.
_LOCK_FILE = Path(__file__).resolve().parent.parent / ".auth" / ".local_test_data.lock"
_lock_depth = 0


@contextlib.contextmanager
def _test_data_lock():
    global _lock_depth
    if fcntl is None or _lock_depth:
        _lock_depth += 1
        try:
            yield
        finally:
            _lock_depth -= 1
        return
    _LOCK_FILE.parent.mkdir(parents=True, exist_ok=True)
    with open(_LOCK_FILE, "a") as handle:
        fcntl.flock(handle, fcntl.LOCK_EX)
        _lock_depth += 1
        try:
            yield
        finally:
            _lock_depth -= 1
            fcntl.flock(handle, fcntl.LOCK_UN)


def _holds_test_data_lock(method):
    @functools.wraps(method)
    def wrapper(*args, **kwargs):
        with _test_data_lock():
            return method(*args, **kwargs)
    return wrapper


def _role_script():
    """scripts/add_local_role_accounts.py, for its slug() and its .env block: both ways write the same block."""
    path = Path(__file__).resolve().parent.parent / "scripts" / "add_local_role_accounts.py"
    spec = importlib.util.spec_from_file_location("add_local_role_accounts", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module

_FETCH = r"""
const [method, path, body, done] = [arguments[0], arguments[1], arguments[2], arguments[arguments.length - 1]];
const init = {method, credentials: 'include', headers: {Accept: 'application/json'}};
if (body !== null) { init.headers['Content-Type'] = 'application/json'; init.body = body; }
fetch(path, init)
  .then(async r => done({status: r.status, text: await r.text()}))
  .catch(e => done({status: 0, text: String(e)}));
"""


@library(scope="GLOBAL")
class LocalStackApi:

    def _selenium(self):
        return BuiltIn().get_library_instance("SeleniumLibrary")

    def _guard(self):
        target = BuiltIn().get_variable_value("${TARGET}", "live")
        host = urlparse(self._selenium().driver.current_url).hostname or ""
        if target != "local" or host not in ("localhost", "127.0.0.1"):
            raise AssertionError(
                f"Local test data keywords only run with TARGET:local on a localhost page "
                f"(TARGET={target}, page host={host or 'none'})."
            )

    @keyword("Local Api Request")
    def local_api_request(self, method: str, path: str, body=None, timeout: str = "300 s"):
        """Sends ``method`` ``/sgen-tcp-api<path>`` from the signed-in local page; returns ``{status, json, text}``."""
        self._guard()
        driver = self._selenium().driver
        previous = driver.timeouts.script
        driver.set_script_timeout(timestr_to_secs(timeout))
        try:
            payload = None if body is None else (body if isinstance(body, str) else json.dumps(body))
            result = driver.execute_async_script(_FETCH, method.upper(), _API + path, payload)
        finally:
            driver.set_script_timeout(previous)
        try:
            parsed = json.loads(result["text"]) if result["text"] else None
        except ValueError:
            parsed = None
        logger.info(f"{method.upper()} {path} -> {result['status']}")
        return {"status": result["status"], "json": parsed, "text": result["text"]}

    def _scenario_status(self, key: str) -> str:
        reply = self.local_api_request("GET", "/admin/test-scenarios")
        if reply["status"] != 200:
            raise AssertionError(f"Listing test scenarios failed ({reply['status']}): {reply['text'][:300]}")
        for scenario in (reply["json"] or {}).get("scenarios", []):
            if scenario.get("key") == key:
                return scenario.get("status", "not_loaded")
        raise AssertionError(f"No test scenario named {key} on this stack.")

    @keyword("Ensure Local Test Scenario Loaded")
    @_holds_test_data_lock
    def ensure_local_test_scenario_loaded(self, key: str):
        """Loads the test scenario ``key`` (Admin > System > Test data) unless it is already fully loaded.

        Safe to call every run: a fresh database (reset-db) just loads it again.
        """
        status = self._scenario_status(key)
        if status == "loaded":
            logger.info(f"Test scenario {key} is already loaded.")
            return
        logger.console(f"\n[local] Loading test scenario {key} (was {status})...")
        reply = self.local_api_request("POST", f"/admin/test-scenarios/{key}/load")
        if reply["status"] not in (200, 201):
            raise AssertionError(f"Loading test scenario {key} failed ({reply['status']}): {reply['text'][:400]}")
        status = self._scenario_status(key)
        if status != "loaded":
            raise AssertionError(f"Test scenario {key} is '{status}' after loading, not 'loaded'.")

    @keyword("Ensure Local Practice Unit")
    @_holds_test_data_lock
    def ensure_local_practice_unit(self, unit_id: int, scenario: str):
        """Makes unit ``unit_id`` of test scenario ``scenario`` a practice unit (for Test as), unless it already is.

        A scenario's unit needs no reason; the practice unit table keeps every row (no delete) until reset-db.
        """
        unit_id = int(unit_id)
        self.ensure_local_test_scenario_loaded(scenario)
        reply = self.local_api_request("GET", "/testing/acting/practice-units")
        if reply["status"] != 200:
            raise AssertionError(f"Listing practice units failed ({reply['status']}): {reply['text'][:300]}")
        current = reply["json"] or []
        if any(isinstance(u, dict) and u.get("unitId") == unit_id for u in current):
            logger.info(f"Unit {unit_id} is already a practice unit.")
            return
        logger.console(f"\n[local] Adding practice unit {unit_id} (test scenario {scenario})...")
        reply = self.local_api_request(
            "POST", "/testing/acting/practice-units",
            {"unitId": unit_id, "note": f"E2E local tests (test scenario {scenario})"},
        )
        if reply["status"] not in (200, 201):
            raise AssertionError(f"Adding practice unit {unit_id} failed ({reply['status']}): {reply['text'][:400]}")

    @keyword("Ensure Local Logstat")
    @_holds_test_data_lock
    def ensure_local_logstat(self, unit_id: int, item_name: str, amount: float = 5000):
        """Reports one LOGSTAT for unit ``unit_id`` with one line of the item named ``item_name`` unless it has any.

        The body is the one Supply > LOGSTAT > Report LOGSTAT sends (POST /logstat/upload, editor.ts toWrite), timed
        now. A Class III item also fills Supply > Bulk fuel, which reads each unit's newest LOGSTAT.
        """
        unit_id = int(unit_id)
        count = self.local_api_request("GET", f"/units/{unit_id}/logstat/count")
        if count["status"] != 200:
            raise AssertionError(f"Counting unit {unit_id}'s LOGSTATs failed ({count['status']}): {count['text'][:300]}")
        if (count["json"] or 0) > 0:
            logger.info(f"Unit {unit_id} already has {count['json']} LOGSTAT(s).")
            return
        found = self.local_api_request("POST", "/logstat/definitions/search", {"commodityName": item_name})
        if found["status"] != 200 or not isinstance(found["json"], list):
            raise AssertionError(f"Looking up item {item_name!r} failed ({found['status']}): {found['text'][:300]}")
        exact = [d for d in found["json"] if isinstance(d, dict) and d.get("commodityName") == item_name]
        if not exact:
            raise AssertionError(f"No item named exactly {item_name!r} on this stack.")
        definition = {"json": exact[0]}
        units = self.local_api_request("GET", f"/units/{unit_id}")
        unit_name = (units["json"] or {}).get("name") if units["status"] == 200 and isinstance(units["json"], dict) else None
        item = definition["json"]
        now_ms = int(self._selenium().driver.execute_script("return Date.now()"))
        iso = self._selenium().driver.execute_script("return new Date(arguments[0]).toISOString()", now_ms)
        body = {
            "commodityList": [{
                "commodity": {
                    "commodityAmount": amount,
                    "commodityName": item.get("commodityName"),
                    "ownerId": unit_name,
                },
                "commodityDefinition": {
                    **item,
                    "sourceId": item.get("sourceId") or "CUSTOM",
                    "commodityMeasureType": item.get("commodityMeasureType") or "UNITS",
                },
            }],
            "currentTimeMillis": now_ms,
            "atakCreatedAt": iso,
            "ownerClassType": "onr.vitlbma.atak.plugin.database.entity.sgen.Asset",
            "unit": {"id": unit_id, **({"name": unit_name} if unit_name else {})},
            "comments": "E2E local tests: test data",
        }
        logger.console(f"\n[local] Reporting a LOGSTAT for unit {unit_id} ({item.get('commodityName')}, {amount})...")
        reply = self.local_api_request("POST", "/logstat/upload", body)
        if reply["status"] not in (200, 201, 204):
            raise AssertionError(f"Reporting the LOGSTAT failed ({reply['status']}): {reply['text'][:400]}")

    # Ensure Local Logstat History: (item, counts oldest first, target or None). Water falls 300 gl a day and ends far
    # below its target (red, so it may be ticked for resupply); diesel falls too and fills the Class III table.
    _HISTORY_DAYS_AGO = (6, 4, 2, 0.05)
    _HISTORY = (
        ("Water, potable, bulk", (4000, 3400, 2800, 2200), 20000),
        ("Diesel fuel, bulk", (5000, 4600, 4200, 3800), None),
    )

    def _definition(self, item_name: str) -> dict:
        found = self.local_api_request("POST", "/logstat/definitions/search", {"commodityName": item_name})
        if found["status"] != 200 or not isinstance(found["json"], list):
            raise AssertionError(f"Looking up item {item_name!r} failed ({found['status']}): {found['text'][:300]}")
        exact = [d for d in found["json"] if isinstance(d, dict) and d.get("commodityName") == item_name]
        if not exact:
            raise AssertionError(f"No item named exactly {item_name!r} on this stack.")
        return exact[0]

    @keyword("Ensure Local Logstat History")
    @_holds_test_data_lock
    def ensure_local_logstat_history(self, unit_id: int):
        """Gives unit ``unit_id`` what Supply's LOGSTAT pages need to show estimates, unless it has them already.

        Four LOGSTATs over the last 6 days (Supply > LOGSTAT > Report LOGSTAT's body, back-dated) with falling potable
        water and diesel: GLADM's run-out trend needs at least 3 counts in 14 days, so "Runs out first" and the Runs
        out column have an estimate with its How?. And a stock target for the water (Supply > LOGSTAT > Targets) that
        the newest count is far below: a red line, which may be ticked for resupply. Done again only when the unit has
        no water estimate (a fresh database, or the counts aged out of the 14 days).
        """
        unit_id = int(unit_id)
        runout = self.local_api_request("GET", f"/logstat/run-out?unitId={unit_id}&sub=false&classes=water")
        if runout["status"] != 200:
            raise AssertionError(f"Reading unit {unit_id}'s run-out failed ({runout['status']}): {runout['text'][:300]}")
        items = (runout["json"] or {}).get("items") or []
        has_estimate = any(isinstance(i, dict) and i.get("outcome") == "RUNS_OUT" for i in items)
        units = self.local_api_request("GET", f"/units/{unit_id}")
        unit_name = (units["json"] or {}).get("name") if units["status"] == 200 and isinstance(units["json"], dict) else None
        definitions = {name: self._definition(name) for name, _, _ in self._HISTORY}
        if has_estimate:
            logger.info(f"Unit {unit_id} already has a water run-out estimate.")
        else:
            now_ms = int(self._selenium().driver.execute_script("return Date.now()"))
            logger.console(f"\n[local] Reporting {len(self._HISTORY_DAYS_AGO)} back-dated LOGSTATs for unit {unit_id}...")
            for k, days in enumerate(self._HISTORY_DAYS_AGO):
                at = now_ms - int(days * 86_400_000)
                iso = self._selenium().driver.execute_script("return new Date(arguments[0]).toISOString()", at)
                lines = []
                for name, counts, _ in self._HISTORY:
                    item = definitions[name]
                    lines.append({
                        "commodity": {"commodityAmount": counts[k], "commodityName": name, "ownerId": unit_name},
                        "commodityDefinition": {
                            **item,
                            "sourceId": item.get("sourceId") or "CUSTOM",
                            "commodityMeasureType": item.get("commodityMeasureType") or "UNITS",
                        },
                    })
                body = {
                    "commodityList": lines,
                    "currentTimeMillis": at,
                    "atakCreatedAt": iso,
                    "ownerClassType": "onr.vitlbma.atak.plugin.database.entity.sgen.Asset",
                    "unit": {"id": unit_id, **({"name": unit_name} if unit_name else {})},
                    "comments": "E2E local tests: test data (history)",
                }
                reply = self.local_api_request("POST", "/logstat/upload", body)
                if reply["status"] not in (200, 201, 204):
                    raise AssertionError(f"Reporting a LOGSTAT failed ({reply['status']}): {reply['text'][:400]}")
        targets = self.local_api_request("GET", f"/commodity-capacity/unit/{unit_id}")
        if targets["status"] != 200:
            raise AssertionError(f"Reading unit {unit_id}'s targets failed ({targets['status']}): {targets['text'][:300]}")
        have = {((t.get("definition") or {}).get("commodityName")) for t in (targets["json"] or []) if isinstance(t, dict)}
        wanted = [
            {"definition": {"id": definitions[name]["id"]}, "unit": {"id": unit_id}, "maxCapacity": target,
             "daysOfSupply": 10}
            for name, _, target in self._HISTORY if target is not None and name not in have
        ]
        if wanted:
            logger.console(f"\n[local] Setting {len(wanted)} stock target(s) for unit {unit_id}...")
            reply = self.local_api_request("PUT", f"/commodity-capacity/list/{unit_id}", wanted)
            if reply["status"] not in (200, 201, 204):
                raise AssertionError(f"Setting the targets failed ({reply['status']}): {reply['text'][:400]}")

    def _quiet_request(self, method: str, path: str, body=None) -> dict:
        """Local Api Request without logging the reply, which may hold a password."""
        loggers = [logging.getLogger(name) for name in _SELENIUM_LOGGERS]
        levels = [log.level for log in loggers]
        try:
            for log in loggers:
                log.setLevel(logging.WARNING)
            self._guard()
            payload = None if body is None else json.dumps(body)
            result = self._selenium().driver.execute_async_script(_FETCH, method.upper(), _API + path, payload)
        finally:
            for log, level in zip(loggers, levels):
                log.setLevel(level)
        try:
            parsed = json.loads(result["text"]) if result["text"] else None
        except ValueError:
            parsed = None
        logger.info(f"{method.upper()} {path} -> {result['status']}")
        return {"status": result["status"], "json": parsed, "text": result["text"]}

    @keyword("Ensure Local Role Login")
    def ensure_local_role_login(self, role: str, env_file: str, renew: bool = False) -> str:
        """Makes ``demo.<role>`` on the local stack through GLADM's own Admin > Users API, and keeps its password in
        ``env_file`` (the block scripts/add_local_role_accounts.py writes, so either way finds it). Returns the username.

        The browser must be signed in as System Support Personnel. A new login gets the role plus GENERALUSER (GLADM
        adds it to every account), home unit 1st DSB GDC and password-only sign-in; GLADM generates its password, which
        is never logged. A login that exists but has no password in ``env_file`` (or with ``renew``) gets a new one.
        Needs the role's group in Keycloak: the seed makes most; scripts/add_local_role_accounts.py makes the rest.
        """
        script = _role_script()
        env_file = str(Path(env_file).resolve())
        username = f"demo.{script.slug(role)}"
        passwords = script._ours_passwords(env_file)
        if username in passwords and not renew:
            logger.console(f"\n[local] {username}: already set up (password in {env_file}).")
            return username

        options = self._quiet_request("GET", "/admin/accounts")
        if options["status"] == 403:
            raise AssertionError("Managing accounts is for System Support Personnel: sign in as "
                                 "demo.systemsupportpersonnel (or demo.all) first.")
        if options["status"] != 200 or not isinstance(options["json"], dict):
            raise AssertionError(f"Reading Admin > Users failed ({options['status']}): {options['text'][:300]}")
        if not options["json"].get("passwordCreate"):
            raise AssertionError("This GLADM does not set passwords from Admin > Users (passwordCreate off).")
        groups = {g.get("name") if isinstance(g, dict) else g for g in options["json"].get("groups") or []}
        if role not in groups:
            raise AssertionError(f"Keycloak has no {role} group, so GLADM can't grant it. Make it once with "
                                 "scripts/add_local_role_accounts.py (needs Docker), or ask for it in the seed.")

        reply = self._quiet_request("POST", "/admin/accounts", {
            "username": username, "firstName": "Demo", "lastName": script.slug(role),
            "email": f"{username}@example.mil", "unitId": _HOME_UNIT, "roles": {"groups": [role]},
            "twoFactor": "exempt", "generate": True, "temporary": False,
        })
        if reply["status"] == 201:
            action = "created"
        elif reply["status"] == 409 and "ACCOUNT_EXISTS" in reply["text"]:
            reply = self._quiet_request("POST", f"/admin/accounts/{username}/reset-password",
                                        {"generate": True, "temporary": False})
            if reply["status"] != 200:
                raise AssertionError(f"{username} exists, and setting its password failed ({reply['status']}): "
                                     f"{(reply['json'] or {}).get('message') or reply['text'][:300]}")
            action = "existed: new password set"
        else:
            raise AssertionError(f"Creating {username} failed ({reply['status']}): "
                                 f"{(reply['json'] or {}).get('message') or reply['text'][:300]}")
        password = (reply["json"] or {}).get("generatedPassword")
        if not password:
            raise AssertionError(f"GLADM {action.split(':')[0]} {username} but returned no password.")
        passwords[username] = password
        script._write_block(env_file, passwords)
        logger.console(f"\n[local] {username}: {action}; password in {env_file} ({script._env_key(username)}).")
        return username

    # WP-17 Send supplies (CLC2S C384, tests/e2e/e2e_wp17_supply_feeds_tests.robot): two fuel points of the test's own,
    # made through Operations map > Add supplies' API (POST /operations/supply-points) and removed again with its Remove
    # (DELETE /operations/supply-points/{id}: kept marked removed, as the app removes one). Their names start with this.
    _SEND_POINT_PREFIX = "E2E WP-17 fuel point"

    @keyword("Make Local Send Supply Points")
    @_holds_test_data_lock
    def make_local_send_supply_points(self, item_query: str = "JP-8", from_quantity: float = 4000,
                                      to_quantity: float = 600) -> dict:
        """Makes two fuel points for one Send supplies test and returns ``{from, to, stamp}`` (the server's points).

        ``from`` is at the signed-in user's unit (``from_quantity`` of the first Class III catalogue item matching
        ``item_query``); ``to`` is at the first unit below it (another unit, as the spec's 1/5), or at the same unit when it
        has none, with ``to_quantity`` of the same item. Both names carry a stamp of this call, so parallel runs never
        share them. Points of this kind more than an hour old (a run that stopped before its teardown) are removed first.
        Remove them with Remove Local Supply Points.
        """
        self._remove_stale_send_points()
        found = self.local_api_request("GET", f"/logstat/definitions/suggest?q={item_query}&class=3&limit=5")
        if found["status"] != 200 or not isinstance(found["json"], list) or not found["json"]:
            raise AssertionError(f"No Class III catalogue item matches {item_query!r} ({found['status']}): "
                                 f"{found['text'][:300]}")
        commodity_id = found["json"][0]["id"]
        stamp = self._selenium().driver.execute_script("return Date.now().toString(36);")

        def make(name, quantity, lat, lon, unit_id=None):
            body = {"name": name, "kind": "FUEL_POINT", "lat": lat, "lon": lon,
                    "items": [{"commodityId": commodity_id, "quantity": quantity}],
                    "reason": "E2E WP-17 local tests: Send supplies (removed after the test)"}
            if unit_id is not None:
                body["unitId"] = unit_id
            reply = self.local_api_request("POST", "/operations/supply-points", body)
            if reply["status"] not in (200, 201) or not isinstance(reply["json"], dict):
                raise AssertionError(f"Adding supply point {name!r} failed ({reply['status']}): {reply['text'][:400]}")
            return reply["json"]

        logger.console(f"\n[local] Adding two fuel points ({self._SEND_POINT_PREFIX} {stamp}) for Send supplies...")
        source = make(f"{self._SEND_POINT_PREFIX} {stamp} A", from_quantity, 33.3012, -117.3548)
        unit_id = source.get("unitId")
        children = self.local_api_request("GET", f"/units/tree/children?parentId={unit_id}&page=0&size=5")
        rows = (children["json"] or {}).get("results") if isinstance(children["json"], dict) else children["json"]
        others = [u.get("id") for u in (rows or []) if isinstance(u, dict) and u.get("id") not in (None, unit_id)]
        try:
            target = make(f"{self._SEND_POINT_PREFIX} {stamp} B", to_quantity, 33.2731, -117.4012,
                          others[0] if others else None)
        except AssertionError:
            self.remove_local_supply_points([source["id"]])
            raise
        if not others:
            logger.warn(f"Unit {unit_id} has no unit below it: the receiving fuel point is another place of the same unit.")
        return {"from": source, "to": target, "stamp": stamp}

    @keyword("Remove Local Supply Points")
    def remove_local_supply_points(self, ids) -> None:
        """Removes each supply point of ``ids`` (the app's Remove, with a reason). Never fails: a point it cannot
        remove is logged as a warning, with its id, for removal by hand on the Operations map."""
        for point_id in ids or []:
            reply = self.local_api_request(
                "DELETE", f"/operations/supply-points/{int(point_id)}?reason=E2E%20WP-17%20test%20cleanup")
            if reply["status"] in (200, 204, 404):
                logger.info(f"Cleanup: supply point {point_id} removed ({reply['status']}).")
            else:
                logger.warn(f"Cleanup: supply point {point_id} was not removed ({reply['status']}): {reply['text'][:200]}")

    def _remove_stale_send_points(self) -> None:
        listed = self.local_api_request("GET", "/operations/supply-points")
        if listed["status"] != 200 or not isinstance(listed["json"], list):
            return
        now_ms = int(self._selenium().driver.execute_script("return Date.now()"))
        stale = []
        for point in listed["json"]:
            if not isinstance(point, dict) or not str(point.get("name") or "").startswith(self._SEND_POINT_PREFIX):
                continue
            made = self._selenium().driver.execute_script(
                "return Date.parse(arguments[0]) || 0;", point.get("createdAt") or "")
            if now_ms - int(made) > 3_600_000:
                stale.append(point["id"])
        if stale:
            logger.console(f"\n[local] Removing {len(stale)} leftover E2E WP-17 fuel point(s)...")
            self.remove_local_supply_points(stale)
