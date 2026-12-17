"""The layout sweep of gladm/ui e2e/layout-sweep.spec.ts for Robot Framework (WP-15, E2E Test Port Tracker).

Visits every route of one part of the sweep in the open browser (signed in, at the viewport the test set), measures each
page as the spec does (measure(): sideways scroll, controls cut off by the screen's edge, primary buttons under a fixed
or sticky bar, phone tables wider than the phone, more than one visible h1; console errors and nothing rendered) and
holds the findings against the allowlist (resources/testdata/layout_sweep.json, ported from layout-sweep.allowlist.ts).

Routes are opened in the app (the router's navigate(), by way of /accessdenied, as the spec does: no page reload per
route); a page that rendered nothing is loaded once more from scratch before it counts. On a phone, pages with a map
(and the spec's LANDSCAPE_ROUTES) are measured again at phone landscape (844 x 390).

Targets: mock sweeps every static route and every detail route as the mock user, and a route that sends it to
/accessdenied as System Support Personnel (the mock's extra role seed). Local and live sweep the static routes and the
detail routes that name no mock record, as the signed-in account; a route it may not open is a warning, not swept.
The allowlist describes the mock data: an entry that matched nothing is a failure in mock mode (the fix landed), a
warning on local and live. Entries with "targets" (the data's siteAllowlist) apply on those targets only (findings of that site's own data).
"""

from __future__ import annotations

import json
import os
import re
import time
from typing import Any

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn
from selenium.common.exceptions import JavascriptException, TimeoutException, WebDriverException

_MEASURE_JS = r"""
const minTarget = arguments[0], tables = arguments[1];
const vw = window.innerWidth;
const vh = window.innerHeight;
const describe = (el) => {
  const name = (el.getAttribute('aria-label') || el.getAttribute('title') || el.innerText || el.getAttribute('placeholder') || el.getAttribute('name') || '').replace(/\s+/g, ' ').trim().slice(0, 40);
  const slot = el.getAttribute('data-slot') || el.getAttribute('data-testid');
  return `${el.tagName.toLowerCase()}${slot ? `[${slot}]` : ''} "${name}"`;
};
const hidden = (el) => { const s = getComputedStyle(el); return s.visibility === 'hidden' || s.display === 'none' || Number(s.opacity) === 0; };
const visibleRect = (el) => {
  const rect = el.getBoundingClientRect();
  if (rect.width < 1 || rect.height < 1 || hidden(el) || el.closest('[aria-hidden=true], [inert]')) return null;
  const shown = {left: rect.left, right: rect.right, top: rect.top, bottom: rect.bottom};
  const reach = {...shown};
  for (let node = el.parentElement; node && node !== document.documentElement; node = node.parentElement) {
    const style = getComputedStyle(node);
    if (style.position === 'fixed') break;
    const box = node.getBoundingClientRect();
    for (const [axis, overflow] of [['x', style.overflowX], ['y', style.overflowY]]) {
      if (overflow === 'visible') continue;
      const [lo, hi] = axis === 'x' ? ['left', 'right'] : ['top', 'bottom'];
      shown[lo] = Math.max(shown[lo], box[lo]);
      shown[hi] = Math.min(shown[hi], box[hi]);
      if (overflow === 'auto' || overflow === 'scroll') {
        reach[lo] = Math.max(reach[lo], box[lo]);
        reach[hi] = Math.min(reach[hi], box[hi]);
      }
    }
    if (shown.right - shown.left < 1 || shown.bottom - shown.top < 1) return null;
  }
  return {shown, reach};
};
const hScroll = [];
const root = document.scrollingElement || document.documentElement;
if (root.scrollWidth > vw + 1) hScroll.push(`document ${root.scrollWidth} > ${vw}`);
const main = document.querySelector('main#main-content');
if (main && main.scrollWidth > main.clientWidth + 1) hScroll.push(`main ${main.scrollWidth} > ${main.clientWidth}`);
const interactive = document.querySelectorAll('a[href], button, input:not([type=hidden]), select, textarea, summary, [role=button], [role=link], [role=tab], [role=checkbox], [role=radio], [role=switch], [role=combobox], [role=menuitem], [role=option], [tabindex]:not([tabindex="-1"])');
const offscreen = [];
const smallTargets = [];
for (const el of interactive) {
  const seen = visibleRect(el);
  if (!seen || seen.shown.bottom <= 0 || seen.shown.top >= vh) continue;
  const {shown, reach} = seen;
  if ((shown.left < vw - 1 && reach.right > vw + 1) || (shown.right > 1 && reach.left < -1)) {
    offscreen.push(`${describe(el)} spans x ${Math.round(reach.left)}..${Math.round(reach.right)} of ${vw}`);
  }
  const rect = el.getBoundingClientRect();
  const inlineLink = el.tagName === 'A' && getComputedStyle(el).display === 'inline';
  if (!inlineLink && (rect.width < minTarget || rect.height < minTarget)) smallTargets.push(`${describe(el)} ${Math.round(rect.width)}x${Math.round(rect.height)}`);
}
const wideTables = [];
if (tables) {
  for (const table of document.querySelectorAll('main table, main [role=grid], main [role=table]')) {
    const rect = table.getBoundingClientRect();
    if (rect.width > vw + 1 && !hidden(table) && !(table.parentElement && table.parentElement.closest('table, [role=grid], [role=table]'))) {
      const heads = [...table.querySelectorAll('th, [role=columnheader]')].slice(0, 3).map((th) => th.innerText.replace(/\s+/g, ' ').trim()).join(' | ');
      wideTables.push(`table ${Math.round(rect.width)} px wide (${heads})`);
    }
  }
}
const covered = [];
const primaries = [...document.querySelectorAll('main [class~="gl:bg-primary"], main .MuiButton-containedPrimary, main button[type=submit]')].filter((el) => visibleRect(el) !== null);
for (const button of primaries.slice(0, 3)) {
  button.scrollIntoView({block: 'center', inline: 'nearest'});
  const rect = button.getBoundingClientRect();
  const x = rect.left + rect.width / 2;
  const y = rect.top + rect.height / 2;
  if (x < 0 || x > vw || y < 0 || y > vh) continue;
  const hit = document.elementFromPoint(x, y);
  if (!hit || button.contains(hit) || hit.contains(button)) continue;
  for (let node = hit; node; node = node.parentElement) {
    const position = getComputedStyle(node).position;
    if (position === 'fixed' || position === 'sticky') {
      if (!node.contains(button)) covered.push(`${describe(button)} under ${position} ${describe(node).slice(0, 60)}`);
      break;
    }
  }
}
(document.scrollingElement || document.documentElement).scrollTo(0, 0);
if (main) main.scrollTo(0, 0);
const h1s = [...document.querySelectorAll('h1')].filter((h) => h.closest('[role=dialog]') === null && h.getClientRects().length > 0);
const extraH1 = h1s.length > 1 ? [`${h1s.length} h1: ${h1s.map((h) => describe(h)).join(', ')}`] : [];
return {hScroll, offscreen, covered, wideTables, smallTargets, extraH1, hasMap: document.querySelector('[data-slot=gladm-map]') !== null};
"""

# The router's navigate() to the route by way of /accessdenied (a page outside the shell, so the route gets a new shell
# and <main>): false when there is no router or the shell did not go (the route is then loaded from scratch).
_NAVIGATE_JS = r"""
const done = arguments[arguments.length - 1];
const to = arguments[0];
const router = window.__TSR_ROUTER__;
if (!router) { done(false); return; }
(async () => {
  await router.navigate({to: '/accessdenied'});
  if (document.querySelector('main#main-content')) return false;
  await router.navigate({to});
  return true;
})().then(done, () => done(false));
"""

_RENDERED_JS = r"""
const inShell = arguments[0], isDeniedPage = arguments[1];
return document.querySelector('main#main-content > *') !== null
  || (!inShell && document.querySelector('h1, h2, h3, h4') !== null)
  || (!isDeniedPage && window.location.pathname.endsWith('/accessdenied'));
"""

_SETTLE_JS = r"""
const done = arguments[arguments.length - 1];
const anims = (document.getAnimations ? document.getAnimations() : []).filter((a) => {
  try { return a.effect && a.effect.getComputedTiming().iterations !== Infinity; } catch (e) { return false; }
});
Promise.race([Promise.all(anims.map((a) => a.finished.catch(() => undefined))), new Promise((r) => setTimeout(r, 2000))]).then(() => done(true));
"""

CHECK_IDS = ("h-scroll", "offscreen", "covered-button", "table-overflow", "console", "render", "two-h1")


def _app_base(url: str) -> str:
    match = re.match(r"(https?://[^/]+/[^/]+)/", url)
    if not match:
        raise AssertionError(f"Cannot tell the app's address from {url}")
    return match.group(1)


@library(scope="GLOBAL", auto_keywords=False)
class LayoutSweep:
    """Keywords of the WP-15 layout sweep. See the module documentation."""

    def __init__(self) -> None:
        self._data: dict[str, Any] | None = None
        self._booted = False
        self._base = ""

    @property
    def _driver(self):
        return BuiltIn().get_library_instance("SeleniumLibrary").driver

    @property
    def _helper(self):
        return BuiltIn().get_library_instance("E2EHelper")

    def _load(self, data_file: str) -> dict[str, Any]:
        if self._data is None:
            with open(data_file, encoding="utf-8") as fh:
                self._data = json.load(fh)
        return self._data

    # ------------------------------------------------------------------
    # Which routes
    # ------------------------------------------------------------------
    @keyword("Layout Sweep Routes")
    def layout_sweep_routes(self, data_file: str, viewport: str, chunk: int, target: str, only: str = "") -> list[str]:
        """The routes of part ``chunk`` (1-based) of ``viewport``'s sweep on ``target`` (mock: every route; local and
        live: the static routes and the detail routes that name no mock record). ``only``: a regex, as the spec's
        LAYOUT_SWEEP_ROUTES (sweeps matching routes only)."""
        data = self._load(data_file)
        detail = [d["route"] for d in data["detailRoutes"] if target == "mock" or not d["mockIds"]]
        routes = sorted(set(data["staticRoutes"]) | set(detail))
        if only:
            routes = [r for r in routes if re.search(only, r)]
        big = viewport in ("monitor", "monitor-2560")
        if big:
            routes = [r for r in routes if r in data["bigScreenRoutes"]]
        chunks = int(data["bigScreenChunks"] if big else data["chunks"])
        index = int(chunk) - 1
        return [r for i, r in enumerate(routes) if i % chunks == index]

    # ------------------------------------------------------------------
    # Visiting and measuring
    # ------------------------------------------------------------------
    def _path(self) -> str:
        return self._driver.execute_script("return location.pathname;") or ""

    def _denied_now(self, route: str) -> bool:
        return self._path().endswith("/accessdenied") and route != "/accessdenied"

    def _load_page(self, route: str) -> None:
        self._driver.get(self._base + route)
        self._booted = True
        try:
            self._helper.wait_for_loader_dismissed(timeout=30.0)
        except AssertionError:
            pass  # not fatal: a page outside the shell may keep the loader (the spec's catch)

    def _visit(self, route: str, fresh: bool = False) -> str:
        """Opens a route and waits for it to settle: 'ok', 'denied' (sent to /accessdenied) or 'blank'."""
        in_shell = route.startswith("/protected")
        navigated = False
        if self._booted and in_shell and not fresh:
            try:
                self._driver.set_script_timeout(30)
                navigated = bool(self._driver.execute_async_script(_NAVIGATE_JS, route))
            except (TimeoutException, WebDriverException):
                navigated = False
        if not navigated:
            self._load_page(route)
        if navigated and self._denied_now(route):
            return "denied"
        rendered = False
        deadline = time.monotonic() + 20.0
        while time.monotonic() < deadline:
            try:
                if self._driver.execute_script(_RENDERED_JS, in_shell, route == "/accessdenied"):
                    rendered = True
                    break
            except WebDriverException:
                pass
            time.sleep(0.25)
        if self._denied_now(route):
            return "denied"
        if not rendered and self._not_found():
            return "missing"
        if not rendered:
            return "blank"
        # First requests and lazy chunks: up to 3 s for main to stop being busy (pages that poll never go idle).
        busy_until = time.monotonic() + 3.0
        while time.monotonic() < busy_until:
            try:
                if not self._driver.execute_script(
                    "return document.querySelectorAll('main [aria-busy=true], main [role=progressbar]').length;"
                ):
                    break
            except WebDriverException:
                break
            time.sleep(0.2)
        header = (self._data or {}).get("waitForTable", {}).get(route)
        if header:
            self._wait_for_column_header(header)
        try:
            self._driver.set_script_timeout(10)
            self._driver.execute_async_script(_SETTLE_JS)
        except WebDriverException:
            pass
        return "denied" if self._denied_now(route) else "ok"

    def _not_found(self) -> bool:
        """GLADM's not-found page: the route is not in this build (the dev pages are in dev builds only)."""
        try:
            return bool(self._driver.execute_script(
                "return [...document.querySelectorAll('h1')].some((h) => /couldn't find that page/.test(h.innerText));"
            ))
        except WebDriverException:
            return False

    def _wait_for_column_header(self, pattern: str) -> None:
        deadline = time.monotonic() + 20.0
        while time.monotonic() < deadline:
            try:
                if self._driver.execute_script(
                    "const re = new RegExp(arguments[0]); return [...document.querySelectorAll('th, [role=columnheader]')]"
                    ".some((h) => h.getClientRects().length > 0 && re.test((h.innerText || '').trim()));",
                    pattern,
                ):
                    return
            except WebDriverException:
                pass
            time.sleep(0.3)

    def _measure(self, viewport: str) -> dict[str, Any]:
        options = (int((self._data or {}).get("tapTargetMin", 40)), viewport == "phone")
        try:
            return self._driver.execute_script(_MEASURE_JS, *options)
        except (JavascriptException, WebDriverException):
            # The page navigated away mid-measure (a late redirect): once more.
            time.sleep(1.0)
            return self._driver.execute_script(_MEASURE_JS, *options)

    def _set_persona(self, persona: str) -> None:
        """Mock only: the System Support persona is the mock's extra role seed, read when the page loads."""
        if persona == "ssp":
            self._driver.execute_script(
                "localStorage.setItem('gladm.mock.extraRoles', JSON.stringify(['SystemSupportPersonnel']));"
            )
        else:
            self._driver.execute_script("localStorage.removeItem('gladm.mock.extraRoles');")
        self._booted = False

    def _set_viewport(self, viewport: str) -> None:
        width, height, mobile = (self._data or {})["viewports"][viewport]
        if mobile:
            self._helper.set_touch_viewport(width, height)
        else:
            self._helper.set_viewport_size(width, height)

    # ------------------------------------------------------------------
    # The sweep
    # ------------------------------------------------------------------
    @keyword("Sweep Layout Part")
    def sweep_layout_part(
        self,
        data_file: str,
        viewport: str,
        chunk: int,
        target: str,
        only: str = "",
        pause: float = 0.0,
        output_dir: str = "",
    ) -> dict[str, Any]:
        """Sweeps part ``chunk`` of ``viewport`` in the open browser (signed in, already at that viewport) and returns
        {visits, findings, warnings, unexpected, stale}: ``unexpected`` holds the findings the allowlist does not cover,
        ``stale`` the allowlist entries that matched nothing where they apply (mock only; a warning elsewhere).
        ``pause``: seconds to wait between pages (live, to stay well under the gateway's limit). Writes findings.json
        (visits, findings, warnings) to ``output_dir`` when given."""
        data = self._load(data_file)
        routes = self.layout_sweep_routes(data_file, viewport, chunk, target, only)
        mock = target == "mock"
        persona_now = "user"
        self._booted = True  # the test has already opened the app (Open E2E Desktop Browser)
        # The app's address, read once: a page outside the app (e.g. /contactsupport) may leave its prefix behind.
        self._base = _app_base(self._driver.current_url)
        findings: list[dict[str, str]] = []
        warnings: list[dict[str, str]] = []
        visits: list[dict[str, Any]] = []
        landscape = set(data["landscapeRoutes"])

        def check(route: str, vp: str) -> dict[str, Any] | None:
            nonlocal persona_now
            started = time.monotonic()
            persona = "user"
            if persona_now != "user":
                self._set_persona("user")
                persona_now = "user"

            def open_route() -> str:
                self._helper.clear_runtime_monitors()
                outcome = self._visit(route)
                return self._visit(route, fresh=True) if outcome in ("blank", "missing") else outcome

            outcome = open_route()
            if outcome == "missing" and not mock:
                warnings.append({"route": route, "viewport": vp, "persona": persona,
                                 "detail": "not in this build (GLADM's not-found page): not swept"})
                return None
            if outcome == "missing":
                outcome = "blank"
            if outcome == "denied":
                if not mock:
                    warnings.append({"route": route, "viewport": vp, "persona": persona,
                                     "detail": "access denied for this account: not swept"})
                    return None
                persona = "ssp"
                self._set_persona("ssp")
                persona_now = "ssp"
                outcome = open_route()
                if outcome == "denied":
                    warnings.append({"route": route, "viewport": vp, "persona": persona,
                                     "detail": "access denied for System Support too: not swept"})
                    return None
            if outcome == "blank":
                visits.append({"route": route, "viewport": vp, "persona": persona})
                findings.append({"route": route, "viewport": vp, "persona": persona, "check": "render",
                                 "detail": "nothing rendered within 20 s"})
                return None
            measured = self._measure(vp)
            errors = list(dict.fromkeys(self._helper.get_runtime_errors()))
            visits.append({"route": route, "viewport": vp, "persona": persona,
                           "ms": int((time.monotonic() - started) * 1000)})

            def add(check_id: str, details: list[str]) -> None:
                for detail in dict.fromkeys(details):
                    findings.append({"route": route, "viewport": vp, "persona": persona, "check": check_id,
                                     "detail": detail})

            add("h-scroll", measured["hScroll"])
            add("offscreen", measured["offscreen"])
            add("covered-button", measured["covered"])
            add("table-overflow", measured["wideTables"])
            add("console", [re.sub(r"^console error: ", "console error ", re.sub(r"^uncaught: ", "uncaught ", e))[:220]
                            for e in errors])
            add("two-h1", measured["extraH1"])
            small = measured["smallTargets"]
            if small:
                warnings.append({"route": route, "viewport": vp, "persona": persona,
                                 "detail": f"{len(small)} tap targets under {data['tapTargetMin']} px, e.g. "
                                           + "; ".join(small[:3])})
            if pause:
                time.sleep(float(pause))
            return {"persona": persona, "hasMap": bool(measured["hasMap"])}

        for route in routes:
            result = check(route, viewport)
            if viewport == "phone" and result and (result["hasMap"] or route in landscape):
                self._set_viewport("phone-landscape")
                try:
                    check(route, "phone-landscape")
                finally:
                    self._set_viewport("phone")
        if persona_now != "user":
            self._set_persona("user")

        allow = [e for e in data["allowlist"] + data.get("siteAllowlist", []) if not e.get("targets") or target in e["targets"]]

        def applies(entry: dict[str, Any], route: str, vp: str, persona: str) -> bool:
            return ((entry["routes"] == "*" or route in entry["routes"])
                    and (not entry.get("viewports") or vp in entry["viewports"])
                    and (not entry.get("persona") or entry["persona"] == persona))

        def matches(entry: dict[str, Any], f: dict[str, str]) -> bool:
            return (entry["check"] == f["check"] and applies(entry, f["route"], f["viewport"], f["persona"])
                    and (not entry.get("match") or re.search(entry["match"], f["detail"]) is not None))

        unexpected = [f for f in findings if not any(matches(e, f) for e in allow)]
        stale: list[str] = []
        big = viewport in ("monitor", "monitor-2560")
        for entry in allow:
            if big and viewport not in (entry.get("viewports") or []):
                continue
            covered = [v for v in visits if applies(entry, v["route"], v["viewport"], v["persona"])]
            matched_on = lambda v: any(  # noqa: E731
                f["route"] == v["route"] and f["viewport"] == v["viewport"] and matches(entry, f) for f in findings
            )
            label = f"{entry['check']} {entry['reason'][:70]} ({entry['fixBranch']})"
            where = []
            if entry["routes"] == "*":
                if covered and not any(matched_on(v) for v in covered):
                    where.append((f"all {len(covered)} pages @ {covered[0]['viewport']}", covered[0]))
            else:
                where = [(f"{v['route']} @ {v['viewport']} ({v['persona']})", v) for v in covered if not matched_on(v)]
            for text, v in where:
                line = f"{text}: allowlisted {label} now passes"
                if entry.get("flaky") or not mock:
                    warnings.append({"route": v["route"], "viewport": v["viewport"], "persona": v["persona"],
                                     "detail": line + ("" if mock else " (the allowlist describes the mock data)")})
                else:
                    stale.append(line + "; remove it from the allowlist (resources/testdata/layout_sweep.json)")

        if output_dir:
            os.makedirs(output_dir, exist_ok=True)
            name = os.path.join(output_dir, f"layout-sweep-{viewport}-part{chunk}-findings.json")
            with open(name, "w", encoding="utf-8") as fh:
                json.dump({"visits": visits, "findings": findings, "warnings": warnings}, fh, indent=2)
            logger.info(f"Findings: {name}")
        taps = [w for w in warnings if "tap targets" in w["detail"]]
        logger.info(f"{len(visits)} page checks, {len(findings) - len(unexpected)} allowlisted findings, "
                    f"{len(taps)} pages with small tap targets")
        for w in warnings:
            if "tap targets" not in w["detail"]:
                logger.warn(f"{w['route']} @ {w['viewport']}: {w['detail']}")
        return {
            "visits": visits,
            "findings": findings,
            "warnings": warnings,
            "unexpected": [f"{f['route']} @ {f['viewport']} ({f['persona']}) {f['check']}: {f['detail']}"
                           for f in unexpected],
            "stale": stale,
        }

    # ------------------------------------------------------------------
    # The walk smoke (the seed repo's dev/walk.mjs)
    # ------------------------------------------------------------------
    @keyword("Walk Smoke Routes")
    def walk_smoke_routes(self, data_file: str, part: int, parts: int, only: str = "") -> list[str]:
        """dev/walk.mjs's pages: every static /protected route of the route tree (the data's staticRoutes), sorted,
        ``only`` a regex (as WALK_ONLY). Part ``part`` (1-based) of ``parts``, every parts-th route."""
        data = self._load(data_file)
        routes = sorted(r for r in set(data["staticRoutes"]) if r.startswith("/protected/") and "$" not in r)
        if only:
            routes = [r for r in routes if re.search(only, r)]
        index = int(part) - 1
        return [r for i, r in enumerate(routes) if i % int(parts) == index]

    def _signed_out(self) -> bool:
        path = self._path()
        return "/vitl-keycloak/" in path or path.rstrip("/").endswith("/login")

    def _wait_for_fetches(self, seconds: float) -> None:
        """walk.mjs's networkidle, roughly: until no fetch the monitors saw is still waiting for its answer."""
        deadline = time.monotonic() + seconds
        while time.monotonic() < deadline:
            try:
                waiting = self._driver.execute_script(
                    "return ((window.__gladmE2E && window.__gladmE2E.fetches) || []).filter((f) => f.status === null).length;"
                )
            except WebDriverException:
                return
            if not waiting:
                return
            time.sleep(0.25)

    @keyword("Walk Smoke Part")
    def walk_smoke_part(
        self, data_file: str, part: int, parts: int, only: str = "", pause: float = 0.0, output_dir: str = ""
    ) -> dict[str, Any]:
        """dev/walk.mjs in the open browser (signed in, with the runtime monitors): loads each page of the part from
        scratch, as walk.mjs's page.goto, and returns {pages, failed, warnings, console_errors, api_4xx}.

        A page FAILS on (as walk.mjs): an uncaught error in the page, an API answer >= 500, the app's "Something went
        wrong" screen, or being signed out; and on nothing rendered within 20 s (twice), as the layout sweep's render
        check. Console errors and API 4xx answers are counted and reported, not failed. A page the account may not
        open, or one not in this site's build, is a warning. ``pause``: seconds between pages (live, for the gateway's
        limit). Writes walk-smoke-part<part>.json to ``output_dir`` and a screenshot of each failed page."""
        routes = self.walk_smoke_routes(data_file, part, parts, only)
        self._base = _app_base(self._driver.current_url)
        self._booted = True
        results: list[dict[str, Any]] = []
        warnings: list[str] = []
        for route in routes:
            started = time.monotonic()
            r: dict[str, Any] = {"route": route, "problems": [], "console_errors": 0, "console_samples": [],
                                 "api_calls": 0, "api_4xx": 0, "ms": 0}
            self._helper.clear_runtime_monitors()
            try:
                outcome = self._visit(route, fresh=True)
                if outcome in ("blank", "missing") and not self._signed_out():
                    self._helper.clear_runtime_monitors()
                    outcome = self._visit(route, fresh=True)
            except WebDriverException as err:
                outcome = "error"
                r["problems"].append(f"navigation: {str(err).splitlines()[0][:200]}")
            self._wait_for_fetches(30.0)
            if self._signed_out():
                r["problems"].append("signed out")
            elif outcome == "denied":
                warnings.append(f"{route}: access denied for this account (not walked)")
            elif outcome == "missing":
                warnings.append(f"{route}: not in this site's build (GLADM's not-found page)")
            elif outcome == "blank":
                r["problems"].append("nothing rendered within 20 s")
            try:
                data = self._driver.execute_script(
                    "return window.__gladmE2E || {pageErrors: [], consoleErrors: [], fetches: []};"
                ) or {}
                wrong = self._driver.execute_script(
                    "return [...document.querySelectorAll('body *')].some((e) => e.children.length === 0"
                    " && /Something went wrong/i.test(e.textContent || '') && e.getClientRects().length > 0);"
                )
            except WebDriverException:
                data, wrong = {}, False
            for err in dict.fromkeys(data.get("pageErrors") or []):
                r["problems"].append(f"page error: {str(err)[:200]}")
            for f in data.get("fetches") or []:
                status, url = f.get("status"), str(f.get("url", ""))
                if "/sgen-tcp-api/" not in url or not isinstance(status, int):
                    continue
                path = re.sub(r"^https?://[^/]+", "", url).split("?")[0]
                r["api_calls"] += 1
                if status >= 500:
                    r["problems"].append(f"API {status} {f.get('method', 'GET')} {path}")
                elif status >= 400:
                    r["api_4xx"] += 1
            if wrong:
                r["problems"].append('"Something went wrong" screen')
            console = data.get("consoleErrors") or []
            r["console_errors"] = len(console)
            r["console_samples"] = [str(c).splitlines()[0][:200] for c in console[:3]]
            r["ms"] = int((time.monotonic() - started) * 1000)
            r["problems"] = list(dict.fromkeys(r["problems"]))
            if r["problems"]:
                logger.warn(f"FAIL  {route}  " + "; ".join(r["problems"]))
                if output_dir:
                    os.makedirs(output_dir, exist_ok=True)
                    name = re.sub(r"[^a-z0-9]+", "_", route, flags=re.I).strip("_") or "root"
                    try:
                        self._driver.save_screenshot(os.path.join(output_dir, f"{name}.png"))
                    except WebDriverException:
                        pass
            results.append(r)
            if pause:
                time.sleep(float(pause))
        failed = [f"{r['route']}: " + "; ".join(r["problems"]) for r in results if r["problems"]]
        console_total = sum(r["console_errors"] for r in results)
        api_4xx = sum(r["api_4xx"] for r in results)
        api_calls = sum(r["api_calls"] for r in results)
        if results and not api_calls:
            failed.append("no page made an API call the runtime monitors saw: the walk cannot check API answers")
        slow = sorted(results, key=lambda r: -r["ms"])[:3]
        logger.info(
            f"walk: {len(results) - len(failed)}/{len(results)} pages passed; {api_calls} API calls, {console_total} console errors, "
            f"{api_4xx} API 4xx answers (reported, not failed); slowest "
            + ", ".join(f"{r['route']} {r['ms']} ms" for r in slow)
        )
        for w in warnings:
            logger.warn(w)
        if output_dir:
            os.makedirs(output_dir, exist_ok=True)
            report = os.path.join(output_dir, f"walk-smoke-part{part}.json")
            with open(report, "w", encoding="utf-8") as fh:
                json.dump({"results": results, "warnings": warnings}, fh, indent=2)
            logger.info(f"Report: {report}")
        return {"pages": len(results), "failed": failed, "warnings": warnings,
                "console_errors": console_total, "api_4xx": api_4xx}
