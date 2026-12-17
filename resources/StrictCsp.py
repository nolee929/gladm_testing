"""The production Content-Security-Policy without 'unsafe-eval', added to the page's own document responses.

Port of gladm/ui e2e/csp-strict.spec.ts's strictCsp(): Playwright's page.route('**/*') answered each document with its
own body and a content-security-policy header (inline scripts allowed by their SHA-256, as gladm-seed demo/csp.mjs
uiCsp does). Selenium cannot route, so this library opens a second DevTools connection to the open page (Chrome allows
several) and uses the Fetch domain: every Document response is paused, its body read, and it is fulfilled with the same
status, headers and body plus the policy. Nothing is sent to the server that the page did not send itself.

Violations are seen by the page's own securitypolicyviolation listener (an init script, window.__cspViolations), and
uncaught errors (EvalError) by the runtime monitors (Install Runtime Error Monitors).
"""

from __future__ import annotations

import base64
import hashlib
import json
import re
import threading
from typing import Any
from urllib.request import urlopen

import websocket
from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn

MAP_HOSTS = "https://tile.openstreetmap.org https://server.arcgisonline.com"
_SCRIPT_RE = re.compile(r"<script\b([^>]*)>([\s\S]*?)</script\s*>", re.IGNORECASE)
_SRC_RE = re.compile(r"\bsrc\s*=", re.IGNORECASE)

VIOLATION_LISTENER = (
    "window.__cspViolations = window.__cspViolations || [];"
    "document.addEventListener('securitypolicyviolation', (e) =>"
    " window.__cspViolations.push(e.effectiveDirective + ' ' + e.blockedURI));"
)


def policy(script_hashes: list[str]) -> str:
    return "; ".join(
        [
            "default-src 'self'",
            f"script-src 'self' {' '.join(script_hashes)}".strip(),
            "style-src 'self' 'unsafe-inline'",
            f"img-src 'self' data: blob: {MAP_HOSTS}",
            "font-src 'self' data:",
            f"connect-src 'self' {MAP_HOSTS}",
            "worker-src 'self' blob:",
            "frame-src 'self' blob:",
            "object-src 'none'",
            "base-uri 'self'",
            "form-action 'self'",
            "frame-ancestors 'none'",
        ]
    )


def inline_hashes(html: str) -> list[str]:
    out = []
    for attrs, body in _SCRIPT_RE.findall(html):
        if _SRC_RE.search(attrs or ""):
            continue
        digest = base64.b64encode(hashlib.sha256((body or "").encode("utf-8")).digest()).decode("ascii")
        out.append(f"'sha256-{digest}'")
    return out


@library(scope="GLOBAL")
class StrictCsp:
    def __init__(self) -> None:
        self._ws: websocket.WebSocket | None = None
        self._thread: threading.Thread | None = None
        self._stop = threading.Event()
        self._next_id = 1000
        self._lock = threading.Lock()
        self.documents: list[str] = []
        self.problems: list[str] = []

    def _driver(self):
        return BuiltIn().get_library_instance("SeleniumLibrary").driver

    def _send(self, method: str, params: dict[str, Any] | None = None, session: str | None = None) -> int:
        with self._lock:
            self._next_id += 1
            msg_id = self._next_id
            msg: dict[str, Any] = {"id": msg_id, "method": method, "params": params or {}}
            if session:
                msg["sessionId"] = session
            self._ws.send(json.dumps(msg))
        return msg_id

    @keyword("Start Strict CSP")
    def start_strict_csp(self) -> None:
        """From now on every document this tab loads carries the strict policy (no 'unsafe-eval')."""
        self.stop_strict_csp()
        driver = self._driver()
        address = driver.capabilities.get("goog:chromeOptions", {}).get("debuggerAddress")
        if not address:
            raise AssertionError("Chrome gave no DevTools address (goog:chromeOptions.debuggerAddress).")
        handle = driver.current_window_handle
        targets = json.loads(urlopen(f"http://{address}/json/list", timeout=10).read().decode("utf-8"))
        pages = [t for t in targets if t.get("type") == "page"]
        target = next((t for t in pages if t.get("id") == handle), None) or (pages[0] if pages else None)
        if not target:
            raise AssertionError(f"No page target at {address}.")
        self._ws = websocket.create_connection(target["webSocketDebuggerUrl"], timeout=30, suppress_origin=True)
        self._stop.clear()
        self.documents = []
        self.problems = []
        # The page's own violation listener, before any page script.
        driver.execute_cdp_cmd("Page.addScriptToEvaluateOnNewDocument", {"source": VIOLATION_LISTENER})
        enable = self._send("Fetch.enable", {"patterns": [{"urlPattern": "*", "resourceType": "Document", "requestStage": "Response"}]})
        # Wait for the answer before any navigation, so the next document is already paused.
        while True:
            reply = json.loads(self._ws.recv())
            if reply.get("id") == enable:
                if "error" in reply:
                    raise AssertionError(f"Fetch.enable failed: {reply['error']}")
                break
        self._ws.settimeout(1)
        self._thread = threading.Thread(target=self._pump, name="strict-csp", daemon=True)
        self._thread.start()
        logger.info(f"Strict CSP on for page target {target.get('id')}.")

    def _pump(self) -> None:
        pending: dict[int, dict[str, Any]] = {}
        while not self._stop.is_set():
            try:
                raw = self._ws.recv()
            except websocket.WebSocketTimeoutException:
                continue
            except Exception as exc:  # the browser went away
                if not self._stop.is_set():
                    self.problems.append(f"DevTools connection closed: {exc}")
                return
            try:
                msg = json.loads(raw)
            except ValueError:
                continue
            if msg.get("method") == "Fetch.requestPaused":
                params = msg["params"]
                body_id = self._send("Fetch.getResponseBody", {"requestId": params["requestId"]})
                pending[body_id] = params
            elif msg.get("id") in pending:
                params = pending.pop(msg["id"])
                self._fulfill(params, msg)

    def _fulfill(self, params: dict[str, Any], reply: dict[str, Any]) -> None:
        request_id = params["requestId"]
        if "error" in reply:
            # A redirect or an empty answer has no body: let it through as it is.
            self._send("Fetch.continueResponse", {"requestId": request_id})
            return
        result = reply.get("result", {})
        raw = base64.b64decode(result.get("body", "")) if result.get("base64Encoded") else result.get("body", "").encode("utf-8")
        text = raw.decode("utf-8", errors="replace")
        headers = [h for h in params.get("responseHeaders", []) if h.get("name", "").lower() != "content-security-policy"]
        headers.append({"name": "Content-Security-Policy", "value": policy(inline_hashes(text))})
        self.documents.append(params.get("request", {}).get("url", ""))
        self._send(
            "Fetch.fulfillRequest",
            {
                "requestId": request_id,
                "responseCode": params.get("responseStatusCode", 200),
                "responseHeaders": headers,
                "body": base64.b64encode(raw).decode("ascii"),
            },
        )

    @keyword("Stop Strict CSP")
    def stop_strict_csp(self) -> None:
        """Ends the interception (the teardown calls it; safe when it was never started)."""
        self._stop.set()
        if self._thread:
            self._thread.join(timeout=5)
            self._thread = None
        if self._ws:
            try:
                self._ws.close()
            except Exception:
                pass
            self._ws = None

    @keyword("Strict CSP Documents")
    def strict_csp_documents(self) -> list[str]:
        """The documents that were served with the policy (their URLs)."""
        if self.problems:
            logger.warn("; ".join(self.problems))
        return list(self.documents)

    @keyword("CSP Violations")
    def csp_violations(self) -> list[str]:
        """'<directive> <blocked URI>' for every violation the page reported."""
        return list(self._driver().execute_script("return window.__cspViolations || [];") or [])

    @keyword("Inline Script Is Blocked")
    def inline_script_is_blocked(self) -> bool:
        """Whether the policy is in force: an inline script added to the page must not run (Selenium's own scripts run
        through DevTools, which CSP does not apply to, so they cannot be the control)."""
        return bool(
            self._driver().execute_script(
                "const el = document.createElement('script'); el.textContent = 'window.__cspProbe = 1';"
                "document.head.append(el); el.remove(); return window.__cspProbe === undefined;"
            )
        )
