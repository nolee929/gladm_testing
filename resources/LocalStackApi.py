"""Test data on the local GLADM developer stack (TARGET:local), through the signed-in browser.

The calls are the ones the app's own pages make (Admin > System > Test data, Admin > Testing > Practice units), sent
with fetch() from the open GLADM page, so they carry the browser's session like a click would. Every keyword refuses
to run unless TARGET is local and the page is on a localhost origin: nothing here can write to the live site.
"""

from __future__ import annotations

import importlib.util
import json
import logging
from pathlib import Path
from urllib.parse import urlparse

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn
from robot.utils import timestr_to_secs

_API = "/sgen-tcp-api"
# Selenium logs each command's response at DEBUG; a generated password comes back in one, so these stay quiet then.
_SELENIUM_LOGGERS = ("selenium.webdriver.remote.remote_connection", "urllib3.connectionpool")
_HOME_UNIT = 900000025  # Group Distribution Company, 1st DSB: demo.dispatcher's, as scripts/add_local_role_accounts.py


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
