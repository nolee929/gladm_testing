"""A keyboard-only walk through a page, checking every focus stop (port of gladm/ui e2e/keyboard.spec.ts's checker).

At each stop, in the page (no screenshots), for the WCAG 2.2 criteria axe cannot see:
- 2.4.7 / 2.4.13 Focus visible and its appearance: a ring (an outline, or a box-shadow ring) at least 2 CSS px thick
  whose colour has a contrast of 3:1 or more against what is behind it;
- 2.4.11 Focus Not Obscured (Minimum): the focused element is not entirely hidden by something over it.
Problems are collected, so one walk lists all of them; a test ends with ``Walk Problems Should Be Empty``.

Keys go to the focused element through Selenium's ActionChains (never a click first), and the walk waits two animation
frames after each one, as the spec's ``press`` does.

Targets (``Walk Tab To``, ``Walk Has Focus``, dialogs and openers) are a WebElement, a CSS locator (``css:...``,
the first shown match) or a role spec (a dict: role, name, exact, level, within, as E2EHelper's role queries; the first
shown match). CSS and role specs are found again at each check, so an element the page redrew is not a stale one.
"""

from __future__ import annotations

import re
import time
from typing import Any

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn
from selenium.common.exceptions import StaleElementReferenceException, WebDriverException
from selenium.webdriver.common.action_chains import ActionChains
from selenium.webdriver.common.keys import Keys
from selenium.webdriver.remote.webelement import WebElement

RING_MIN_WIDTH = 2
RING_MIN_CONTRAST = 3

# Stage 1 (async): once the dialog or sheet holding the focus has finished sliding in, and a smooth scroll bringing it
# into view has stopped. Stage 2 (sync): the report. Both copied from the spec's focusReport.
_JS_REPORT = r"""
const done = arguments[arguments.length - 1];
(async () => {
  const el0 = document.activeElement;
  const ownColourFade = (a) => typeof CSSTransition !== 'undefined' && a instanceof CSSTransition && a.effect && a.effect.target === el0 && /(^|-)color$|^(fill|stroke)$/.test(a.transitionProperty);
  const running = el0 ? document.getAnimations().filter((a) => {
    const target = a.effect && a.effect.target;
    return !ownColourFade(a) && target instanceof Element && target.contains(el0) && a.effect.getComputedTiming().iterations !== Infinity;
  }) : [];
  await Promise.race([Promise.all(running.map((a) => a.finished.catch(() => undefined))), new Promise((r) => setTimeout(r, 1000))]);
  const frame = () => new Promise((r) => requestAnimationFrame(() => r(undefined)));
  let last = '';
  for (let i = 0; i < 30 && el0; i++) {
    const r = el0.getBoundingClientRect();
    const now = Math.round(r.top) + ',' + Math.round(r.left);
    if (now === last) break;
    last = now;
    await frame();
  }

  const el = document.activeElement;
  if (!el || el === document.body || el === document.documentElement) {
    return {what: 'body', focused: false, ring: {kind: 'none', width: 0, contrast: 0}, covered: 0, coveredBy: ''};
  }
  const control = 'a[href], button, input, select, textarea, summary, [contenteditable=true], [role=button], [role=link], [role=tab], [role=checkbox], [role=radio], [role=switch], [role=combobox], [role=menuitem], [role=menuitemradio], [role=menuitemcheckbox], [role=option], [role=slider], [role=treeitem], [role=gridcell], [role=row]';
  if (el.getAttribute('tabindex') === '-1' && !el.matches(control)) {
    return {what: 'place', focused: true, ring: {kind: 'outline', width: 99, contrast: 99}, covered: 0, coveredBy: ''};
  }
  const describe = (e) => {
    const name = (e.getAttribute('aria-label') ?? e.textContent ?? '').trim().replace(/\s+/g, ' ').slice(0, 40);
    const role = e.getAttribute('role');
    const slotEl = e.closest('[data-slot]');
    const slot = slotEl ? slotEl.getAttribute('data-slot') : null;
    return e.tagName.toLowerCase() + (role ? '[role=' + role + ']' : '') + (slot ? '{' + slot + '}' : '') + ' "' + name + '"';
  };
  const canvas = document.createElement('canvas');
  canvas.width = 1; canvas.height = 1;
  const ctx = canvas.getContext('2d', {willReadFrequently: true});
  const parse = (c) => {
    if (!c || c === 'transparent') return null;
    const m = c.match(/rgba?\(\s*([\d.]+)[,\s]+([\d.]+)[,\s]+([\d.]+)(?:\s*[,/]\s*([\d.]+%?))?\s*\)/);
    if (m) {
      const a = m[4] === undefined ? 1 : m[4].endsWith('%') ? parseFloat(m[4]) / 100 : Number(m[4]);
      return [Number(m[1]), Number(m[2]), Number(m[3]), a];
    }
    if (!ctx) return null;
    ctx.clearRect(0, 0, 1, 1); ctx.fillStyle = '#000'; ctx.fillStyle = c; ctx.fillRect(0, 0, 1, 1);
    const d = ctx.getImageData(0, 0, 1, 1).data;
    return [d[0], d[1], d[2], d[3] / 255];
  };
  const over = (top, under) => { const a = top[3]; return [top[0] * a + under[0] * (1 - a), top[1] * a + under[1] * (1 - a), top[2] * a + under[2] * (1 - a), 1]; };
  const backgroundOf = (e) => {
    const layers = [];
    for (let n = e; n; n = n.parentElement) {
      const bg = parse(getComputedStyle(n).backgroundColor);
      if (bg && bg[3] > 0) { layers.push(bg); if (bg[3] >= 1) break; }
    }
    let colour = [255, 255, 255, 1];
    for (const layer of layers.reverse()) colour = over(layer, colour);
    return colour;
  };
  const lum = (c) => { const ch = (v) => { const s = v / 255; return s <= 0.03928 ? s / 12.92 : ((s + 0.055) / 1.055) ** 2.4; }; return 0.2126 * ch(c[0]) + 0.7152 * ch(c[1]) + 0.0722 * ch(c[2]); };
  const contrast = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
  const ringOf = (target) => {
    const style = getComputedStyle(target);
    let ring = {kind: 'none', width: 0, contrast: 0};
    const outlineWidth = parseFloat(style.outlineWidth) || 0;
    if (style.outlineStyle !== 'none' && outlineWidth > 0) {
      const colour = parse(style.outlineColor);
      const offset = parseFloat(style.outlineOffset) || 0;
      const behind = offset < 0 ? backgroundOf(target) : backgroundOf(target.parentElement);
      ring = {kind: 'outline', width: outlineWidth, contrast: colour && colour[3] > 0 ? contrast(over(colour, behind), behind) : 0};
    }
    if (ring.kind === 'none' && style.boxShadow && style.boxShadow !== 'none') {
      const shadows = []; let depth = 0; let cur = '';
      for (const ch of style.boxShadow) {
        if (ch === '(') depth++;
        if (ch === ')') depth--;
        if (ch === ',' && depth === 0) { shadows.push(cur.trim()); cur = ''; } else cur += ch;
      }
      shadows.push(cur.trim());
      const behind = backgroundOf(target.parentElement);
      for (const s of shadows) {
        const cm = s.match(/^(rgba?\([^)]*\)|color\([^)]*\)|oklch\([^)]*\)|oklab\([^)]*\))/);
        const colourText = cm ? cm[0] : null;
        const nums = s.replace(colourText || '', '').trim().split(/\s+/).filter((t) => t !== 'inset').map((t) => parseFloat(t));
        const [x = 0, y = 0, blur = 0, spread = 0] = nums;
        if (blur > 0.5 || x !== 0 || y !== 0 || spread <= 0) continue;
        const colour = colourText ? parse(colourText) : null;
        if (!colour || colour[3] === 0) continue;
        const c = contrast(over(colour, behind), behind);
        if (c >= ring.contrast || spread > ring.width) ring = {kind: 'shadow', width: Math.max(spread, ring.width), contrast: Math.max(c, ring.contrast)};
      }
    }
    return ring;
  };
  const transition = el.style.transition;
  el.style.transition = 'none';
  let ring = ringOf(el);
  el.style.transition = transition;
  for (let n = el.parentElement, up = 0; ring.kind === 'none' && n && up < 4; n = n.parentElement, up++) ring = ringOf(n);
  const r = el.getBoundingClientRect();
  let covered = 0; let total = 0; let coveredBy = '';
  const vw = window.innerWidth; const vh = window.innerHeight;
  for (let i = 1; i <= 5; i++) {
    for (let j = 1; j <= 5; j++) {
      const x = r.left + (r.width * i) / 6; const y = r.top + (r.height * j) / 6;
      total++;
      if (x < 0 || y < 0 || x >= vw || y >= vh) { covered++; coveredBy = coveredBy || ('off screen (' + Math.round(r.top) + '..' + Math.round(r.bottom) + ' of ' + vh + ')'); continue; }
      const top = document.elementFromPoint(x, y);
      if (!top || top === el || el.contains(top) || top.contains(el)) continue;
      const label = el.closest('label');
      if (label && label.contains(top)) continue;
      covered++;
      coveredBy = coveredBy || describe(top);
    }
  }
  const st = getComputedStyle(el);
  const why = 'focus-visible ' + el.matches(':focus-visible') + ', outline ' + st.outlineStyle + ' ' + st.outlineWidth;
  return {what: describe(el), focused: true, ring, covered: total ? covered / total : 0, coveredBy, why};
})().then(done, (e) => done({what: 'error ' + e, focused: true, ring: {kind: 'outline', width: 99, contrast: 99}, covered: 0, coveredBy: ''}));
"""

_JS_HAS_FOCUS = r"""
const el = arguments[0];
const a = document.activeElement;
return el === a || (el.contains(a) && el.matches('[role=radiogroup], [role=tablist], [role=listbox], [role=grid], [role=toolbar]'));
"""

_JS_FRAMES = "const done = arguments[arguments.length - 1]; requestAnimationFrame(() => requestAnimationFrame(() => done(true)));"

_JS_SHOWN = "const e = arguments[0]; return e.getClientRects().length > 0 && getComputedStyle(e).visibility !== 'hidden';"

_KEYS = {
    "tab": Keys.TAB, "enter": Keys.ENTER, "space": Keys.SPACE, " ": Keys.SPACE, "escape": Keys.ESCAPE,
    "arrowdown": Keys.ARROW_DOWN, "arrowup": Keys.ARROW_UP, "arrowleft": Keys.ARROW_LEFT,
    "arrowright": Keys.ARROW_RIGHT, "home": Keys.HOME, "end": Keys.END, "backspace": Keys.BACKSPACE,
    "shift": Keys.SHIFT, "control": Keys.CONTROL, "alt": Keys.ALT, "meta": Keys.META,
}


def focus_problems(r: dict) -> list[str]:
    """What fails on the focused element now (the spec's focusProblems)."""
    if not r.get("focused"):
        return ["nothing has focus"]
    out = []
    ring = r.get("ring") or {}
    if ring.get("kind") == "none" or float(ring.get("width", 0)) < RING_MIN_WIDTH - 0.01:
        out.append(f"{r['what']}: no focus ring of {RING_MIN_WIDTH} px ({ring.get('kind')} {ring.get('width')} px; "
                   f"{r.get('why', '')}) [2.4.7/2.4.13]")
    elif float(ring.get("contrast", 0)) < RING_MIN_CONTRAST:
        out.append(f"{r['what']}: focus ring contrast {float(ring['contrast']):.2f}:1 under {RING_MIN_CONTRAST}:1 [2.4.13]")
    if float(r.get("covered", 0)) >= 1:
        out.append(f"{r['what']}: hidden under {r.get('coveredBy')} [2.4.11]")
    return out


@library(scope="GLOBAL", auto_keywords=False)
class KeyboardWalk:
    """Keyboard-only walks with a focus check at every stop (see the module's documentation)."""

    def __init__(self) -> None:
        self.problems: list[str] = []
        self.stops = 0
        self.step = "start"
        self.last_key = ""

    @property
    def _driver(self):
        return BuiltIn().get_library_instance("SeleniumLibrary").driver

    # ------------------------------------------------------------------ targets
    def _find_all(self, target: Any) -> list[WebElement]:
        if isinstance(target, WebElement):
            return [target]
        if isinstance(target, str):
            css = target[4:] if target.startswith("css:") else target
            els = self._driver.find_elements("css selector", css)
            return [e for e in els if self._shown(e)]
        if isinstance(target, dict):
            helper = BuiltIn().get_library_instance("E2EHelper")
            spec = dict(target)
            return list(helper._query_role(
                spec.get("role"), name=spec.get("name"), exact=bool(spec.get("exact", False)),
                level=spec.get("level"), within=spec.get("within"), include_hidden=False,
            ) or [])
        raise ValueError(f"Not a walk target: {target!r}")

    def _shown(self, el: WebElement) -> bool:
        try:
            return bool(self._driver.execute_script(_JS_SHOWN, el))
        except (StaleElementReferenceException, WebDriverException):
            return False

    def _first(self, target: Any) -> WebElement | None:
        try:
            els = self._find_all(target)
        except (StaleElementReferenceException, WebDriverException):
            return None
        return els[0] if els else None

    def _wait_shown(self, target: Any, timeout: float = 15.0) -> WebElement:
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            el = self._first(target)
            if el is not None and self._shown(el):
                return el
            time.sleep(0.15)
        raise AssertionError(f"{self.step}: {target!r} is not shown")

    @keyword("Walk Has Focus")
    def has_focus(self, target: Any) -> bool:
        """Whether ``target`` has focus now (or holds it, for a composite: radiogroup, tablist, listbox, grid, toolbar)."""
        el = self._first(target)
        if el is None:
            return False
        try:
            return bool(self._driver.execute_script(_JS_HAS_FOCUS, el))
        except (StaleElementReferenceException, WebDriverException):
            return False

    @keyword("Walk Is Shown")
    def is_shown(self, target: Any) -> bool:
        el = self._first(target)
        return el is not None and self._shown(el)

    # ------------------------------------------------------------------ the walk
    @keyword("Start Keyboard Walk")
    def start(self) -> None:
        """A new walk: no problems, no stops."""
        self.problems, self.stops, self.step, self.last_key = [], 0, "start", ""

    @keyword("Walk At")
    def at(self, step: str) -> None:
        """Names the step the next problems belong to."""
        self.step = step

    @keyword("Focus Report")
    def focus_report(self) -> dict:
        """The focused element now: what, focused, ring {kind, width, contrast}, covered (0..1), coveredBy."""
        try:
            return self._driver.execute_async_script(_JS_REPORT)
        except WebDriverException as err:  # a page in the middle of loading
            logger.info(f"Focus report failed ({err}); read again.")
            time.sleep(0.3)
            return self._driver.execute_async_script(_JS_REPORT)

    @keyword("Walk Check")
    def check(self, passing_body: bool = False) -> dict:
        """Checks the focused element now. passing_body: <body> after the page's last control is not a problem."""
        r = self.focus_report()
        self.stops += 1
        if passing_body and not r.get("focused"):
            return r
        for _ in range(12):
            if r.get("focused"):
                break
            time.sleep(0.1)
            r = self.focus_report()
        if float(r.get("covered", 0)) >= 1:
            time.sleep(0.4)
            r = self.focus_report()
        for p in focus_problems(r):
            line = f"{self.step} (after {self.last_key}): {p}"
            if line not in self.problems:
                self.problems.append(line)
                logger.info(f"Focus problem: {line}")
        return r

    def _send(self, key: str) -> None:
        parts = [p.strip() for p in key.split("+")] if key != "+" else ["+"]
        actions = ActionChains(self._driver)
        mods = []
        for p in parts[:-1]:
            mods.append(_KEYS[p.lower()])
            actions.key_down(_KEYS[p.lower()])
        last = parts[-1]
        actions.send_keys(_KEYS.get(last.lower(), last) if len(last) > 1 or last == " " else last)
        for m in reversed(mods):
            actions.key_up(m)
        actions.perform()

    def _frames(self) -> None:
        try:
            self._driver.execute_async_script(_JS_FRAMES)
        except WebDriverException:
            pass

    @keyword("Walk Press")
    def press(self, key: str, passing_body: bool = False) -> dict:
        """Presses a key (Tab, Shift+Tab, Enter, Space, Escape, ArrowDown...) on the focused element, waits two frames
        and checks where focus went."""
        self.last_key = key
        self._send(key)
        self._frames()
        return self.check(passing_body=passing_body)

    @keyword("Walk Press Only")
    def press_only(self, key: str) -> None:
        """Presses a key without checking focus (the spec's page.keyboard.press)."""
        self.last_key = key
        self._send(key)
        self._frames()

    @keyword("Walk Go")
    def go(self, key: str, url_regex: str, timeout: float = 30.0) -> dict:
        """Presses a key that opens another page, waits for its address, then checks focus once the page has put it
        somewhere (up to 4 s: <body> while the page loads is not a problem)."""
        self.last_key = key
        self._send(key)
        deadline = time.monotonic() + float(timeout)
        while not re.search(url_regex, self._driver.current_url):
            if time.monotonic() > deadline:
                raise AssertionError(f"{self.step}: {key} did not open {url_regex} (at {self._driver.current_url})")
            time.sleep(0.15)
        for _ in range(40):
            if self.focus_report().get("focused"):
                break
            time.sleep(0.1)
        return self.check()

    @keyword("Walk Type")
    def type(self, text: str) -> None:
        """Types text into the focused field, key by key."""
        for ch in text:
            ActionChains(self._driver).send_keys(ch).perform()
            time.sleep(0.01)

    @keyword("Walk Tab To")
    def tab_to(self, target: Any, back: bool = False, max: int = 80) -> int:
        """Tabs (Shift+Tabs with back) until ``target`` has focus, checking every stop; when it is not reached in
        ``max`` presses, goes the other way (2 x max). Fails when neither reaches it. Returns the presses."""
        self._wait_shown(target)
        presses = 0
        first, second = ("Shift+Tab", "Tab") if back else ("Tab", "Shift+Tab")
        for key, limit in ((first, int(max)), (second, 2 * int(max))):
            for _ in range(limit):
                presses += 1
                self.press(key, passing_body=True)
                if self.has_focus(target):
                    return presses
        now = self.focus_report().get("what")
        raise AssertionError(f"{self.step}: Tab and Shift+Tab did not reach {target!r} (at {now})")

    @keyword("Walk Expect Trapped")
    def expect_trapped(self, dialog: Any, presses: int = 12) -> None:
        """2.1.2 / 2.4.3: Tab and Shift+Tab cycle inside the open dialog, every stop checked."""
        stops = set()
        for key in ("Tab", "Shift+Tab"):
            for _ in range(int(presses)):
                r = self.press(key)
                stops.add(r.get("what"))
                el = self._first(dialog)
                inside = False
                if el is not None:
                    try:
                        inside = bool(self._driver.execute_script("return arguments[0].contains(document.activeElement);", el))
                    except (StaleElementReferenceException, WebDriverException):
                        inside = False
                if not inside:
                    self.problems.append(f"{self.step}: {key} left the open dialog for {r.get('what')} [2.1.2/2.4.3]")
                    break
        if int(presses) > 0 and len(stops) < 2:
            self.problems.append(f"{self.step}: Tab stays on one control in the open dialog ({','.join(map(str, stops))}) [2.1.2]")

    @keyword("Walk Expect Modal Cycle")
    def expect_modal_cycle(self, dialog: Any, opener: Any = None, presses: int = 12) -> None:
        """Walk Expect Trapped, then Escape closes the dialog (up to three presses: the first may close a list in it)
        and focus goes back to ``opener`` (2.4.3)."""
        self.expect_trapped(dialog, presses=presses)
        for _ in range(3):
            if not self.is_shown(dialog):
                break
            self._send("Escape")
            time.sleep(0.15)
        deadline = time.monotonic() + 15
        while self.is_shown(dialog):
            if time.monotonic() > deadline:
                raise AssertionError(f"{self.step}: Escape did not close the dialog")
            time.sleep(0.15)
        if opener is not None and not self._wait_focus(opener, 2.0):
            r = self.focus_report()
            self.problems.append(f"{self.step}: Escape closed the dialog but focus went to {r.get('what')}, not back to its opener [2.4.3]")

    def _wait_focus(self, target: Any, timeout: float) -> bool:
        deadline = time.monotonic() + timeout
        while True:
            if self.has_focus(target):
                return True
            if time.monotonic() > deadline:
                return False
            time.sleep(0.1)

    @keyword("Walk Focus Should Be On")
    def focus_should_be_on(self, target: Any, timeout: float = 10.0) -> None:
        if not self._wait_focus(target, float(timeout)):
            raise AssertionError(f"{self.step}: focus is on {self.focus_report().get('what')}, not on {target!r}")

    @keyword("Focus On Page")
    def focus_on_page(self) -> str:
        """'body' when focus fell to <body>, else a short name of the focused element (2.4.3)."""
        return self._driver.execute_script(
            "const el = document.activeElement; return !el || el === document.body ? 'body' : "
            "(el.getAttribute('aria-label') || el.textContent || el.tagName).trim().slice(0, 40);"
        )

    @keyword("Walk Pick")
    def pick(self, box: Any, text: str, option: str, filled: bool = True) -> None:
        """Picks in a type-ahead box by keyboard: Tab to it, type (or nothing: the suggestions), ArrowDown until an
        option is active, Enter. ``option``: the option's name (a /regex/). filled: the box then holds the pick."""
        helper = BuiltIn().get_library_instance("E2EHelper")
        self.tab_to(box)
        if text:
            self.type(text)
        helper.wait_for_role_element("option", option, timeout=20)
        for _ in range(3):
            el = self._first(box)
            if el is not None and el.get_attribute("aria-activedescendant"):
                break
            self.press("ArrowDown")
        el = self._first(box)
        if el is None or not el.get_attribute("aria-activedescendant"):
            raise AssertionError(f"{self.step}: no option is active in {box!r} after ArrowDown")
        self.press("Enter")
        if filled:
            pattern = re.compile(re.escape(text), re.I) if text else re.compile(".+")
            deadline = time.monotonic() + 10
            while True:
                el = self._first(box)
                value = el.get_attribute("value") if el is not None else ""
                if pattern.search(value or ""):
                    break
                if time.monotonic() > deadline:
                    raise AssertionError(f"{self.step}: {box!r} holds {value!r}, not the pick ({text!r})")
                time.sleep(0.15)

    @keyword("Walk Next")
    def next(self) -> None:
        """The wizard's Next, by keyboard; waits for the step heading to change."""
        heading = "css:[data-testid='wizard-heading']"
        before = (self._wait_shown(heading).text or "").strip()
        self.tab_to({"role": "button", "name": "Next", "exact": True})
        self.press("Enter")
        deadline = time.monotonic() + 20
        while True:
            el = self._first(heading)
            now = (el.text or "").strip() if el is not None else before
            if now != before:
                return
            if time.monotonic() > deadline:
                raise AssertionError(f"{self.step}: Next did not change the step ({before})")
            time.sleep(0.15)

    @keyword("Walk Problems Should Be Empty")
    def problems_should_be_empty(self, label: str = "") -> None:
        logger.info(f"Keyboard walk: {self.stops} focus stops checked.")
        if self.problems:
            raise AssertionError(f"Keyboard walk {label} found {len(self.problems)} focus problems:\n" + "\n".join(self.problems))
