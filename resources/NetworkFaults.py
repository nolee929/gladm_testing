"""WP-18 step 4: what GLADM's pages do when the server or the network misbehaves.

A ``fetch`` wrapper is put into every page this browser opens (Chrome DevTools ``Page.addScriptToEvaluateOnNewDocument``,
so it is there before the app's first call and survives reloads). The app's API calls all go through ``fetch``
(openapi-fetch), so a test can make chosen calls misbehave:

- ``error``: answer at once with a 5xx (or any status) and a body; the call never reaches the server;
- ``delay``: hold the call for N ms, then send it;
- ``offline``: fail it as fetch does with no network (a TypeError); the call never reaches the server;
- ``lost``: send it (the server does the work), then fail it as if the answer never came back.

A rule matches a method and a path regex (on the URL's path and query) and applies ``times`` times (0: until cleared).
Every call the page makes is counted per ``METHOD path``, with how many really went out, so a test can tell that a
save was sent once. The rules live in the tab's sessionStorage, so they survive the reload a sign-in causes.

``End The Session`` deletes the browser's cookies for the app (the gateway's session), as an idle sign-out or a
sign-out in another tab does from the server's side: the next API call answers 401.
"""
from __future__ import annotations

import json

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn

_KEY = "taf.faults"

_WRAPPER = r"""
(() => {
  if (window.__tafFaults) return;
  const KEY = 'taf.faults';
  const real = window.fetch.bind(window);
  const read = () => { try { return JSON.parse(sessionStorage.getItem(KEY) || '{"rules":[],"log":[]}'); }
                       catch (e) { return {rules: [], log: []}; } };
  const write = (s) => { try { sessionStorage.setItem(KEY, JSON.stringify(s)); } catch (e) {} };
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  window.__tafFaults = {read, write};
  window.fetch = async function (input, init) {
    const url = new URL(typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url),
                        location.href);
    const method = ((init && init.method) || (input && typeof input === 'object' && input.method) || 'GET').toUpperCase();
    const where = url.pathname + url.search;
    const state = read();
    const rule = state.rules.find((r) => (r.method === '*' || r.method === method) && new RegExp(r.path).test(where)
                                          && (r.times === 0 || r.used < r.times));
    const entry = {method, path: where, at: Date.now(), sent: true, mode: rule ? rule.mode : null, status: null};
    if (rule) rule.used += 1;
    state.log.push(entry);
    if (state.log.length > 400) state.log.splice(0, state.log.length - 400);
    write(state);
    const done = (patch) => { const s = read(); const e = s.log.find((x) => x.at === entry.at && x.path === where
                                                                    && x.method === method);
                              if (e) Object.assign(e, patch); write(s); };
    if (rule && rule.mode === 'error') {
      done({sent: false, status: rule.status});
      return new Response(rule.body, {status: rule.status, headers: {'Content-Type': rule.contentType}});
    }
    if (rule && rule.mode === 'offline') {
      done({sent: false, status: 0});
      throw new TypeError('Failed to fetch');
    }
    if (rule && rule.mode === 'delay') await sleep(rule.delayMs);
    const answer = await real(input, init);
    let made = null;
    if (method !== 'GET' && answer.ok) {
      try { const b = await answer.clone().json(); made = b && typeof b === 'object' && !Array.isArray(b) ? (b.id ?? null) : null; }
      catch (e) {}
      if (made === null) { const loc = answer.headers.get('Location'); const m = loc && loc.match(/\/(\d+)\/?$/); if (m) made = Number(m[1]); }
    }
    done({status: answer.status, id: made});
    if (rule && rule.mode === 'lost') throw new TypeError('Failed to fetch');
    return answer;
  };
})();
"""


@library(scope="GLOBAL")
class NetworkFaults:
    def __init__(self):
        self._installed_for: set[str] = set()

    def _sl(self):
        return BuiltIn().get_library_instance("SeleniumLibrary")

    def _driver(self):
        return self._sl().driver

    @keyword("Install Network Faults")
    def install(self):
        """Puts the fetch wrapper into every page this browser opens from now on, and into the open page."""
        driver = self._driver()
        sid = driver.session_id
        if sid not in self._installed_for:
            driver.execute_cdp_cmd("Page.addScriptToEvaluateOnNewDocument", {"source": _WRAPPER})
            self._installed_for.add(sid)
        driver.execute_script(_WRAPPER)

    @keyword("Make Calls Fail")
    def make_calls_fail(self, method: str, path: str, mode: str = "error", status: int = 500, times: int = 1,
                        delay_ms: int = 10000, body: str | None = None):
        """The next ``times`` calls of ``method`` (or ``*``) whose path and query match the regex ``path`` misbehave as
        ``mode`` (error, delay, offline or lost; see the module). ``error`` answers ``status`` with ``body`` (default:
        the server's plain error body for a crash, ``{"error": "Internal Server Error"}``)."""
        if mode not in ("error", "delay", "offline", "lost"):
            raise AssertionError(f"mode must be error, delay, offline or lost, not {mode!r}")
        rule = {"method": method.upper(), "path": path, "mode": mode, "status": int(status), "times": int(times),
                "used": 0, "delayMs": int(delay_ms), "contentType": "application/json",
                "body": body if body is not None else json.dumps({"error": "Internal Server Error"})}
        self._driver().execute_script(
            "const s = window.__tafFaults.read(); s.rules.push(arguments[0]); window.__tafFaults.write(s);", rule)
        logger.info(f"Calls {method} {path}: {mode} x{times or 'always'}")

    @keyword("Clear Network Faults")
    def clear(self, keep_log: bool = False):
        """No call misbehaves any more (and the call log starts again, unless ``keep_log``)."""
        self._driver().execute_script(
            "const s = window.__tafFaults ? window.__tafFaults.read() : {rules: [], log: []}; s.rules = [];"
            "if (!arguments[0]) s.log = []; sessionStorage.setItem('taf.faults', JSON.stringify(s));", bool(keep_log))

    @keyword("Calls Made")
    def calls(self, method: str, path: str, sent_only: bool = True) -> list[dict]:
        """The calls of ``method`` whose path matches ``path`` since the log started (only those that reached the
        server, unless ``sent_only`` is false), oldest first."""
        log = self._driver().execute_script(
            "return JSON.parse(sessionStorage.getItem('taf.faults') || '{\"log\":[]}').log;") or []
        import re
        found = [e for e in log if e.get("method") == method.upper() and re.search(path, e.get("path") or "")
                 and (e.get("sent") or not sent_only)]
        logger.info(f"{method} {path}: {found}")
        return found

    @keyword("Calls Sent Should Be")
    def calls_sent_should_be(self, method: str, path: str, expected: int):
        """Exactly ``expected`` calls of ``method`` ``path`` reached the server."""
        found = self.calls(method, path)
        if len(found) != int(expected):
            raise AssertionError(f"{len(found)} {method} {path} call(s) reached the server, expected {expected}: "
                                 f"{found}")

    @keyword("Records Made By")
    def records_made(self, method: str, path: str) -> list:
        """The ids the server answered 2xx calls of ``method`` ``path`` with (each one a record it made, whether or
        not the page saw the answer)."""
        return [e.get("id") for e in self.calls(method, path) if 200 <= (e.get("status") or 0) < 300]

    @keyword("End The Session")
    def end_the_session(self):
        """Deletes the app's cookies (the gateway session): from now on the server answers this tab's calls 401."""
        before = [c["name"] for c in self._driver().get_cookies()]
        self._driver().delete_all_cookies()
        logger.info(f"Deleted the cookies {before}: the session is over for this browser.")

    @keyword("Go Offline")
    def go_offline(self, offline: bool = True):
        """The browser's network off (Chrome DevTools network emulation): every request fails as with no network."""
        driver = self._driver()
        driver.execute_cdp_cmd("Network.enable", {})
        driver.execute_cdp_cmd("Network.emulateNetworkConditions", {"offline": bool(offline), "latency": 0,
                                                                    "downloadThroughput": -1, "uploadThroughput": -1})
