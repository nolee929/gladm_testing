"""Records a test run creates (draft requests, missions), and deleting them afterwards, on any target.

A writing test calls ``Remember Created Record`` right after it creates something; its suite teardown calls
``Delete Created Records``. The deletes are the ones the app's own Delete actions send (with a reason, which the
server keeps in its audit log), sent with fetch() from the signed-in GLADM page. Only records this run remembered
are touched. Cleanup never fails a test: anything it cannot delete (for example a request a failed step left
Submitted, which only Cancel can end) is reported as a warning with its address, for a person to finish.
"""

from __future__ import annotations

import json
import re
import time
from urllib.parse import quote, urlparse

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn

_API = "/sgen-tcp-api"
_REASON = "E2E test cleanup: removing a record the automated test created"
_PATHS = {"request": re.compile(r"/protected/requests/(\w[\w-]*)"), "mission": re.compile(r"/protected/missions/(\w[\w-]*)")}

_FETCH = r"""
const [method, path, body, done] = [arguments[0], arguments[1], arguments[2], arguments[arguments.length - 1]];
const init = {method, credentials: 'include', headers: {Accept: 'application/json'}};
if (body !== null) { init.headers['Content-Type'] = 'application/json'; init.body = body; }
fetch(path, init)
  .then(async r => done({status: r.status, text: await r.text()}))
  .catch(e => done({status: 0, text: String(e)}));
"""


@library(scope="GLOBAL")
class TestRecords:

    def __init__(self):
        self._records: list[tuple[str, str, str]] = []  # (kind, id, address)

    def _driver(self):
        return BuiltIn().get_library_instance("SeleniumLibrary").driver

    def _call(self, method: str, path: str, body=None) -> dict:
        result = self._driver().execute_async_script(_FETCH, method, _API + path, None if body is None else json.dumps(body))
        try:
            parsed = json.loads(result["text"]) if result["text"] else None
        except ValueError:
            parsed = None
        logger.info(f"{method} {path} -> {result['status']}")
        return {"status": result["status"], "json": parsed, "text": result["text"]}

    @keyword("Remember Created Record")
    def remember_created_record(self, kind: str, address: str | None = None):
        """Remembers the ``request`` or ``mission`` at ``address`` (default: the open page) for ``Delete Created Records``."""
        kind = kind.lower()
        address = address or self._driver().current_url
        match = _PATHS[kind].search(urlparse(address).path)
        if not match:
            logger.warn(f"Test cleanup: no {kind} id in {address}; it will not be deleted after the run.")
            return
        self._records.append((kind, match.group(1), address))
        logger.info(f"Remembered {kind} {match.group(1)} for cleanup.")

    @keyword("Remember Created Record From Link")
    def remember_created_record_from_link(self, kind: str, locator: str):
        """Remembers the ``request`` or ``mission`` a link on the page points at (its href)."""
        href = BuiltIn().get_library_instance("SeleniumLibrary").get_element_attribute(locator, "href")
        self.remember_created_record(kind, href)

    def _numeric_id(self, kind: str, ref: str, address: str) -> int | None:
        """The record's database id. A number address (T261208-0009, M-26-0101) is opened: the app then shows it at
        its id address, as its own by-number links do."""
        if ref.isdigit():
            return int(ref)
        driver = self._driver()
        driver.get(address)
        deadline = time.monotonic() + 20
        while time.monotonic() < deadline:
            match = _PATHS[kind].search(urlparse(driver.current_url).path)
            if match and match.group(1).isdigit():
                return int(match.group(1))
            time.sleep(0.5)
        return None

    def _actions(self, workflow: dict) -> list:
        return [a if isinstance(a, dict) else {"action": a} for a in workflow.get("actions") or []]

    def _take_step(self, rid: int, step: dict, extra: dict | None = None) -> dict:
        """Saves the request whole with the step's status, as the app's own status steps do."""
        fresh = self._call("GET", f"/transportation-requests/{rid}")
        if fresh["status"] != 200 or not isinstance(fresh["json"], dict):
            return fresh
        body = dict(fresh["json"])
        body["status"] = {**(body.get("status") or {}), "id": step.get("toStatusId", 0), "name": step.get("toStatusName") or "Draft"}
        body.update(extra or {})
        return self._call("PUT", f"/transportation-requests/{rid}", body)

    def _recall(self, rid: int, workflow: dict) -> dict:
        """A request the test made goes back to Draft first, by a step the server offers that leads there (Recall,
        Return to draft); returns the workflow read again."""
        actions = self._actions(workflow)
        step = next((a for a in actions if a.get("toStatusId") == 0), None)
        if step is None and any(a.get("action") == "RECALL" for a in actions):
            step = {"action": "RECALL", "toStatusId": 0, "toStatusName": "Draft"}
        if step is None:
            return {"status": 200, "json": workflow}
        # Recall asks for a reason (the request flow keeps it in the history); without one it is a 400.
        reply = self._take_step(rid, step, {"reason": _REASON})
        logger.info(f"Test cleanup: took request {rid} back to Draft ({step.get('action')}: {reply['status']}).")
        return self._call("GET", f"/transportation-requests/{rid}/workflow")

    def _cancel(self, rid: int, workflow: dict) -> bool:
        """When a request can no longer go back to Draft (GLADM deletes only drafts), it is canceled instead, with the
        cleanup's reason (and the first cancel reason code when the step asks for one). True when it was canceled."""
        step = next((a for a in self._actions(workflow) if a.get("action") == "CANCEL"), None)
        if step is None:
            return False
        extra = {"reason": _REASON, "comments": _REASON}
        if step.get("reasonKind"):
            codes = self._call("GET", "/reason-codes/requests")
            kind = step.get("reasonKind")
            code = next((c for c in (codes["json"] if isinstance(codes["json"], list) else []) if c.get("kind") == kind), None)
            if code is not None:
                extra["reasonCodeId"] = code.get("id")
        reply = self._take_step(rid, step, extra)
        return reply["status"] in (200, 204)

    def _delete_request(self, rid: int, depth: int = 0):
        """Deletes one request: back to Draft first when it can go there; a split parent's children first (GLADM
        refuses the parent while they exist); canceled when it can't be deleted. Returns the DELETE reply, or
        "canceled"; raises when neither works."""
        rules = self._call("GET", f"/transportation-requests/{rid}/workflow")
        if rules["status"] == 200 and isinstance(rules["json"], dict) and rules["json"].get("canDelete") is False:
            refusal = rules["json"].get("deleteRefusal")
            if isinstance(refusal, dict) and refusal.get("code") == "REQUEST_HAS_SPLIT_CHILDREN" and depth < 3:
                for child in (refusal.get("params") or {}).get("children") or []:
                    try:
                        reply = self._delete_request(int(child["id"]), depth + 1)
                        logger.info(f"Test cleanup: removed split child {child.get('requestNumber') or child['id']} of request {rid} ({reply if isinstance(reply, str) else reply['status']}).")
                    except Exception as error:
                        logger.warn(f"Test cleanup: split child {child.get('requestNumber') or child['id']} of request {rid} was not removed ({error}).")
                rules = self._call("GET", f"/transportation-requests/{rid}/workflow")
        if rules["status"] == 200 and isinstance(rules["json"], dict) and rules["json"].get("canDelete") is False:
            rules = self._recall(rid, rules["json"])
        if rules["status"] == 200 and isinstance(rules["json"], dict) and rules["json"].get("canDelete") is False:
            if self._cancel(rid, rules["json"]):
                return "canceled"
            if self._override_to_canceled(rid):
                return "canceled"
            raise AssertionError(f"the server will not delete it now ({rules['json'].get('deleteRefusal') or 'not a Draft'}) and offers no Cancel")
        return self._call("DELETE", f"/transportation-requests/{rid}?reason={quote(_REASON)}")

    def _override_to_canceled(self, rid: int) -> bool:
        """A closed request nobody deletes (a published GTO: owner decision 10 Nov 2026): System Support's Override
        status (the Admin > Override Status page's PUT, statusOverride with a reason) marks it Canceled. False when
        the login may not, or the request is already Canceled."""
        now = self._call("GET", f"/transportation-requests/{rid}")
        if now["status"] != 200 or not isinstance(now["json"], dict):
            return False
        if (now["json"].get("status") or {}).get("id") == 90:
            return True
        body = {**now["json"], "status": {"id": 90, "name": "Canceled"}, "statusOverride": True, "reason": _REASON}
        reply = self._call("PUT", f"/transportation-requests/{rid}", body)
        return 200 <= reply["status"] < 300

    @keyword("Delete Created Records")
    def delete_created_records(self):
        """Deletes every record remembered so far, newest first; warns about any it cannot delete. Never fails."""
        records, self._records = list(reversed(self._records)), []
        if not records:
            return
        try:
            driver = self._driver()
        except Exception as error:  # no browser: nothing can be deleted
            for kind, ref, address in records:
                logger.warn(f"Test cleanup: {kind} {ref} was not deleted (no browser: {error}). Remove it by hand: {address}")
            return
        # The test is over: its page's own write block (Block App Writes) must not stop the cleanup of its records.
        try:
            driver.execute_script("window.__gladmE2EBlockWrites = null;")
        except Exception:
            pass
        for kind, ref, address in records:
            try:
                rid = self._numeric_id(kind, ref, address)
                if rid is None:
                    raise AssertionError("its id could not be found")
                if kind == "request":
                    outcome = self._delete_request(rid)
                    if outcome == "canceled":
                        logger.info(f"Test cleanup: canceled {kind} {ref} (GLADM deletes only drafts, and it could not go back to one).")
                        continue
                    reply = outcome
                else:
                    reply = self._call("DELETE", f"/missions/{rid}?reason={quote(_REASON)}")
                    if reply["status"] in (400, 409):
                        # Past approval only a Canceled mission deletes: System Support overrides it to Canceled first.
                        moved = self._call("POST", f"/missions/{rid}/status-override",
                                           {"statusId": 90, "reason": _REASON})
                        if moved["status"] == 200:
                            reply = self._call("DELETE", f"/missions/{rid}?reason={quote(_REASON)}")
                if reply["status"] in (404, 410):
                    logger.info(f"Test cleanup: {kind} {ref} was already deleted.")
                    continue
                if reply["status"] not in (200, 202, 204):
                    raise AssertionError(f"delete answered {reply['status']}: {reply['text'][:200]}")
                logger.info(f"Test cleanup: deleted {kind} {ref}.")
            except Exception as error:
                logger.warn(f"Test cleanup: {kind} {ref} was not deleted ({error}). Remove it by hand: {address}")
