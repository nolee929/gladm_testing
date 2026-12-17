"""Shared Selenium + Chrome CDP helper library for ported Playwright E2E tests.

Provides:
- Chrome CDP init scripts (`Page.addScriptToEvaluateOnNewDocument`) and emulation
  (viewport size, timezone override, prefers-reduced-motion)
- Accessible ARIA role queries mirroring Playwright's `getByRole(role, {name, exact, level})`
- Animation settling, hit-testing (`isOnTop`), computed background & lightness checks
- Layout & banner centering checks (horizontal overflow, classification banner Range centering)
- WCAG 2.1/2.2 AA accessibility audits (axe-core, shipped in resources/vendor) and
  WCAG 2.5.8 target-size measurements
- Console/pageerror/fetch runtime monitors and fake clock fast-forwarding (for idle-timeout)
- Desktop navigation link collector and area walker (matching `navlinks-walk.ts`)
- Map canvas pixel/size verification and solid-color PNG tile generation
"""

from __future__ import annotations

import json
import os
import re
import struct
import time
import zlib
from pathlib import Path
from typing import Any

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn
from selenium.common.exceptions import StaleElementReferenceException, WebDriverException
from selenium.webdriver.common.action_chains import ActionChains
from selenium.webdriver.common.keys import Keys

NOT_FOUND_TEXT = "We couldn't find that page"

LEGACY_CONSOLE_NOISE_PATTERNS = [
    r"^Failed to load resource: the server responded with a status of 501",
    r"^React does not recognize the `%s` prop on a DOM element",
    r"^Received `%s` for a non-boolean attribute `%s`",
    r"^Each child in a list should have a unique \"key\" prop",
    r"^Cannot update a component \(`%s`\) while rendering a different component",
    r"^Unknown event handler property `%s`",
    r"^MUI: The `children` component of the Tooltip is not forwarding its props correctly",
]

MOCK_HANDLER_CRASH_RE = re.compile(r"Uncaught exception in the request handler")

AREA_SEGMENTS: dict[str, list[str]] = {
    "transport": [
        "today",
        "home",
        "apps",
        "map",
        "notifications",
        "requests",
        "tmr",
        "gtr",
        "usr",
        "transportation",
        "missions",
        "mission",
        "dispatch",
        "masterLog",
        "capacity",
        "route-planner",
        "plans",
        "naval",
        "areas",
        "resources",
        "tak",
        "lattice",
        "x",
    ],
    "records": [
        "records",
        "equipment",
        "personnel",
        "units",
        "availability",
        "license",
        "motor-pool",
        "files",
    ],
    "supply-reports": [
        "reports",
        "logstat",
        "fuel",
        "ammunition",
        "utilities",
        "utilitiessupport",
        "logc2",
        "itemeyes",
    ],
}

ADMIN_ONLY_NAV_LINKS = [
    {"href": "/sgen-tcp/protected/admin/sessions", "heading": "Active sessions"},
    {"href": "/sgen-tcp/protected/admin/system/ai", "heading": "AI assistant"},
    {"href": "/sgen-tcp/protected/admin/system/health", "heading": "System health"},
    {"href": "/sgen-tcp/protected/admin/system/testData", "heading": "Test data"},
    {"href": "/sgen-tcp/protected/admin/account-requests", "heading": "New account requests"},
    {"href": "/sgen-tcp/protected/admin/password-resets", "heading": "Forgot password"},
    {"href": "/sgen-tcp/protected/admin/users", "heading": "Users"},
]

_JS_FIND_ROLE_ELEMENTS = r"""
const role = arguments[0];
const nameFilter = arguments[1];
const exact = Boolean(arguments[2]);
const level = arguments[3];
const within = arguments[4];
const includeHidden = Boolean(arguments[5]);
const expandedFilter = arguments[6];
const checkedFilter = arguments[7];
const selectedFilter = arguments[8];

const root = !within
  ? document
  : (typeof within === 'string' ? document.querySelector(within) : within);
if (!root) return [];

const ROLE_SELECTORS = {
  banner: 'header, [role="banner"]',
  main: 'main, [role="main"]',
  navigation: 'nav, [role="navigation"]',
  heading: 'h1, h2, h3, h4, h5, h6, [role="heading"]',
  button: 'button, input[type="button"], input[type="submit"], input[type="reset"], summary, [role="button"]',
  link: 'a[href], [role="link"]',
  dialog: 'dialog[open], [role="dialog"]',
  alertdialog: '[role="alertdialog"]',
  alert: '[role="alert"]',
  status: 'output, [role="status"]',
  menu: '[role="menu"]',
  menuitem: '[role="menuitem"]',
  menuitemradio: '[role="menuitemradio"]',
  menuitemcheckbox: '[role="menuitemcheckbox"]',
  combobox: 'select:not([multiple]), [role="combobox"]',
  listbox: 'select[multiple], [role="listbox"]',
  option: 'option, [role="option"]',
  textbox: 'input:not([type]), input[type="text"], input[type="email"], input[type="tel"], input[type="search"], input[type="url"], input[type="password"], textarea, [role="textbox"]',
  spinbutton: 'input[type="number"], [role="spinbutton"]',
  slider: 'input[type="range"], [role="slider"]',
  checkbox: 'input[type="checkbox"], [role="checkbox"]',
  radio: 'input[type="radio"], [role="radio"]',
  switch: '[role="switch"]',
  tab: '[role="tab"]',
  tablist: '[role="tablist"]',
  tabpanel: '[role="tabpanel"]',
  list: 'ul, ol, [role="list"]',
  listitem: 'li, [role="listitem"]',
  region: 'section[aria-label], section[aria-labelledby], [role="region"]',
  group: 'fieldset, [role="group"]',
  table: 'table, [role="table"]',
  row: 'tr, [role="row"]',
  cell: 'td, [role="cell"]',
  columnheader: 'th, [role="columnheader"]',
  rowheader: 'th, [role="rowheader"]',
  img: 'img, [role="img"]',
  searchbox: 'input[type="search"], [role="searchbox"]',
  form: 'form[aria-label], form[aria-labelledby], [role="form"]',
  article: 'article, [role="article"]',
  radiogroup: '[role="radiogroup"]',
  definition: 'dd, [role="definition"]',
  complementary: 'aside, [role="complementary"]',
};

const sel = ROLE_SELECTORS[role] || `[role="${role}"]`;
const norm = (s) => (s || '').replace(/\s+/g, ' ').trim();

function isHidden(el) {
  if (el.closest('[aria-hidden="true"]')) return true;
  if (el.tagName === 'OPTION') {
    const selParent = el.closest('select');
    return selParent ? isHidden(selParent) : false;
  }
  // Inside a closed <details> only its own <summary> shows (Chrome hides the rest with content-visibility, which
  // neither display nor the element's box reports).
  for (let d = el.parentElement && el.parentElement.closest('details:not([open])'); d; d = d.parentElement && d.parentElement.closest('details:not([open])')) {
    const s = el.closest('summary');
    if (!s || s.parentElement !== d) return true;
  }
  const st = getComputedStyle(el);
  if (st.display === 'none' || st.visibility === 'hidden') return true;
  const r = el.getBoundingClientRect();
  if (r.width === 0 && r.height === 0) return true;
  return false;
}

function effectiveRole(el) {
  const explicit = el.getAttribute('role');
  if (explicit) return explicit.trim().toLowerCase();
  const tag = el.tagName.toLowerCase();
  if (tag === 'header') {
    if (el.closest('article, aside, main, nav, section')) return '';
    return 'banner';
  }
  if (tag === 'main') return 'main';
  if (tag === 'nav') return 'navigation';
  if (tag === 'aside') {
    // HTML-AAM: complementary when named, or when not inside other sectioning content.
    if (el.hasAttribute('aria-label') || el.hasAttribute('aria-labelledby')) return 'complementary';
    return el.parentElement && el.parentElement.closest('article, aside, main, nav, section') ? '' : 'complementary';
  }
  if (/^h[1-6]$/.test(tag)) return 'heading';
  if (tag === 'button' || tag === 'summary') return 'button';
  if (tag === 'a' && el.hasAttribute('href')) return 'link';
  if (tag === 'dialog') return 'dialog';
  if (tag === 'output') return 'status';
  if (tag === 'select') return el.multiple ? 'listbox' : 'combobox';
  if (tag === 'option') return 'option';
  if (tag === 'textarea') return 'textbox';
  if (tag === 'input') {
    const t = (el.getAttribute('type') || 'text').toLowerCase();
    if (t === 'button' || t === 'submit' || t === 'reset') return 'button';
    if (t === 'checkbox') return 'checkbox';
    if (t === 'radio') return 'radio';
    if (t === 'number') return 'spinbutton';
    if (t === 'search') return 'searchbox';
    if (t === 'range') return 'slider';
    return 'textbox';
  }
  if (tag === 'ul' || tag === 'ol') return 'list';
  if (tag === 'li') return 'listitem';
  if (tag === 'section' && (el.hasAttribute('aria-label') || el.hasAttribute('aria-labelledby'))) return 'region';
  if (tag === 'fieldset') return 'group';
  if (tag === 'table') return 'table';
  if (tag === 'tr') return 'row';
  if (tag === 'td') return 'cell';
  if (tag === 'th') {
    // As browsers: scope="row", or a header cell in a body row beside data cells, is a row header.
    const scope = (el.getAttribute('scope') || '').toLowerCase();
    if (scope === 'row' || scope === 'rowgroup') return 'rowheader';
    if (scope === 'col' || scope === 'colgroup' || el.closest('thead')) return 'columnheader';
    const tr = el.closest('tr');
    return tr && tr.querySelector(':scope > td') ? 'rowheader' : 'columnheader';
  }
  if (tag === 'img') return 'img';
  if (tag === 'form' && (el.hasAttribute('aria-label') || el.hasAttribute('aria-labelledby'))) return 'form';
  if (tag === 'article') return 'article';
  if (tag === 'dd') return 'definition';
  return '';
}

function accessibleName(el) {
  const labelledBy = el.getAttribute('aria-labelledby');
  if (labelledBy) {
    const parts = labelledBy.trim().split(/\s+/).map((id) => {
      const target = document.getElementById(id);
      return target ? norm(target.textContent) : '';
    }).filter(Boolean);
    if (parts.length) return norm(parts.join(' '));
  }
  const ariaLabel = el.getAttribute('aria-label');
  if (ariaLabel) return norm(ariaLabel);
  const tag = el.tagName.toLowerCase();
  const erole = effectiveRole(el);
  const isLabelable =
    tag === 'input' ||
    tag === 'textarea' ||
    tag === 'select' ||
    (tag === 'button' && ['checkbox', 'switch', 'radio', 'combobox'].includes(erole)) ||
    ['checkbox', 'switch', 'radio', 'combobox'].includes(erole);
  if (isLabelable) {
    if (el.id) {
      const lbl = document.querySelector(`label[for="${CSS.escape(el.id)}"]`);
      if (lbl) return norm(lbl.textContent);
    }
    const parentLabel = el.closest('label');
    if (parentLabel) {
      const clone = parentLabel.cloneNode(true);
      clone.querySelectorAll('input, select, textarea, button').forEach((n) => n.remove());
      const txt = norm(clone.textContent);
      if (txt) return txt;
    }
    if (tag === 'input' && ['button', 'submit', 'reset'].includes((el.type || '').toLowerCase()) && el.value) {
      return norm(el.value);
    }
    if (el.placeholder) return norm(el.placeholder);
    if (el.title) return norm(el.title);
    if (tag === 'input' || tag === 'textarea' || tag === 'select') return '';
  }
  if (tag === 'button' && el.id) {
    const lbl = document.querySelector(`label[for="${CSS.escape(el.id)}"]`);
    if (lbl) return norm(lbl.textContent);
  }
  if (tag === 'fieldset') {
    const legend = el.querySelector(':scope > legend');
    if (legend) return norm(legend.textContent);
  }
  if (tag === 'table') {
    const caption = el.querySelector(':scope > caption');
    if (caption) return norm(caption.textContent);
  }
  if (tag === 'img') {
    return norm(el.getAttribute('alt') || '');
  }
  const text = norm(includeHidden ? el.textContent : contentText(el));
  if (text) return text;
  if (el.title) return norm(el.title);
  return '';
}

// The name from content leaves out aria-hidden parts (a step's number badge), as the browser's and Playwright's do:
// they are hidden for this one synchronous read and put back.
function contentText(el) {
  const hidden = [...el.querySelectorAll('[aria-hidden="true"]')];
  if (!hidden.length) return el.innerText || el.textContent;
  const was = hidden.map((h) => h.style.display);
  hidden.forEach((h) => { h.style.display = 'none'; });
  try {
    return el.innerText || el.textContent;
  } finally {
    hidden.forEach((h, i) => { h.style.display = was[i]; });
  }
}

let regex = null;
if (typeof nameFilter === 'string' && nameFilter.length >= 2 && nameFilter.startsWith('/')) {
  const lastSlash = nameFilter.lastIndexOf('/');
  if (lastSlash > 0) {
    const body = nameFilter.slice(1, lastSlash);
    const flags = nameFilter.slice(lastSlash + 1);
    if (/^[gimsuy]*$/.test(flags)) {
      regex = new RegExp(body, flags);
    }
  }
}

const candidates = Array.from(root.querySelectorAll(sel));
const matches = [];
for (const el of candidates) {
  const eff = effectiveRole(el);
  if (role === 'textbox' && eff === 'searchbox') {
    // Allow searchbox when querying textbox (Playwright treats input[type=search] as searchbox, but some specs query textbox)
  } else if (eff !== role) {
    continue;
  }
  if (!includeHidden && isHidden(el)) continue;
  if (level !== null && level !== undefined) {
    const hLevel = el.hasAttribute('aria-level')
      ? Number(el.getAttribute('aria-level'))
      : (/^H([1-6])$/.test(el.tagName) ? Number(el.tagName[1]) : null);
    if (hLevel !== Number(level)) continue;
  }
  if (expandedFilter !== null && expandedFilter !== undefined) {
    const exp = el.getAttribute('aria-expanded') === 'true';
    if (exp !== Boolean(expandedFilter)) continue;
  }
  if (checkedFilter !== null && checkedFilter !== undefined) {
    const chk = el.type === 'checkbox' || el.type === 'radio'
      ? Boolean(el.checked)
      : el.getAttribute('aria-checked') === 'true';
    if (chk !== Boolean(checkedFilter)) continue;
  }
  if (selectedFilter !== null && selectedFilter !== undefined) {
    const selState = el.tagName === 'OPTION'
      ? Boolean(el.selected)
      : el.getAttribute('aria-selected') === 'true';
    if (selState !== Boolean(selectedFilter)) continue;
  }
  if (nameFilter !== null && nameFilter !== undefined && nameFilter !== '') {
    const actual = accessibleName(el);
    if (regex) {
      if (!regex.test(actual)) continue;
    } else if (exact) {
      if (actual !== norm(String(nameFilter))) continue;
    } else {
      if (!actual.toLowerCase().includes(norm(String(nameFilter)).toLowerCase())) continue;
    }
  }
  matches.push(el);
}
return matches;
"""

_JS_INSTALL_RUNTIME_MONITORS = r"""
(() => {
  if (window.__gladmE2EInstalled) return;
  window.__gladmE2EInstalled = true;
  window.__gladmE2E = {
    pageErrors: [],
    consoleErrors: [],
    consoleWarnings: [],
    fetches: [],
    beforeUnloadTriggered: false,
  };
  window.addEventListener('error', (event) => {
    window.__gladmE2E.pageErrors.push(String(event.message || event.error || 'Unknown error'));
  });
  window.addEventListener('unhandledrejection', (event) => {
    const reason = event.reason;
    window.__gladmE2E.pageErrors.push(String(reason && reason.message ? reason.message : reason));
  });
  const formatArgs = (args) => Array.from(args).map((a) => {
    if (typeof a === 'string') return a;
    if (a instanceof Error) return a.message;
    try { return JSON.stringify(a); } catch { return String(a); }
  }).join(' ');
  const origError = console.error.bind(console);
  console.error = (...args) => {
    try { window.__gladmE2E.consoleErrors.push(formatArgs(args)); } catch {}
    return origError(...args);
  };
  const origWarn = console.warn.bind(console);
  console.warn = (...args) => {
    try { window.__gladmE2E.consoleWarnings.push(formatArgs(args)); } catch {}
    return origWarn(...args);
  };
  const origFetch = window.fetch ? window.fetch.bind(window) : null;
  if (origFetch) {
    window.fetch = async (input, init) => {
      const url = typeof input === 'string' ? input : (input && input.url ? input.url : String(input));
      const method = (init && init.method) || (typeof input !== 'string' && input && input.method) || 'GET';
      const entry = { method: String(method).toUpperCase(), url: String(url), status: null, body: null };
      if (init && typeof init.body === 'string') {
        entry.body = init.body;
      } else if (typeof input !== 'string' && input && typeof input.clone === 'function' && !['GET', 'HEAD'].includes(entry.method)) {
        // openapi-fetch sends a Request object: read its body from a copy (the original is sent untouched).
        try { entry.body = await input.clone().text(); } catch (e) {}
      }
      window.__gladmE2E.fetches.push(entry);
      const block = window.__gladmE2EBlockWrites;
      if (block && !['GET', 'HEAD', 'OPTIONS'].includes(entry.method) && new RegExp(block).test(entry.url)) {
        // Block App Writes: recorded (so a test can see the attempt) but never sent.
        entry.status = -2;
        entry.error = 'BlockedByTest';
        throw new TypeError('Blocked by the e2e test: this write is not sent to the live site');
      }
      try {
        const res = await origFetch(input, init);
        entry.status = res.status;
        return res;
      } catch (err) {
        entry.status = -1;
        entry.error = (err && err.name) || String(err);
        throw err;
      }
    };
  }
  const origAddEvent = window.addEventListener.bind(window);
  window.addEventListener = function(type, listener, options) {
    if (type === 'beforeunload' && typeof listener === 'function') {
      const wrapped = function(e) {
        const ret = listener.call(this, e);
        if (e.defaultPrevented || (e.returnValue !== undefined && e.returnValue !== '' && e.returnValue !== false) || ret !== undefined) {
          window.__gladmE2E.beforeUnloadTriggered = true;
        }
        return ret;
      };
      return origAddEvent(type, wrapped, options);
    }
    return origAddEvent(type, listener, options);
  };
})();
"""

_JS_INSTALL_FAKE_CLOCK = r"""
(() => {
  if (window.__gladmFakeClock) return;
  const RealDate = window.Date;
  const origSetTimeout = window.setTimeout.bind(window);
  const origClearTimeout = window.clearTimeout.bind(window);
  const origSetInterval = window.setInterval.bind(window);
  const origClearInterval = window.clearInterval.bind(window);
  const origPerfNow = performance.now.bind(performance);

  let virtualOffset = 0;
  let nextId = 100000;
  const timers = new Map();

  function currentNow() {
    return RealDate.now() + virtualOffset;
  }

  class FakeDate extends RealDate {
    constructor(...args) {
      if (args.length === 0) {
        super(currentNow());
      } else {
        super(...args);
      }
    }
    static now() {
      return currentNow();
    }
  }
  FakeDate.parse = RealDate.parse;
  FakeDate.UTC = RealDate.UTC;
  window.Date = FakeDate;

  performance.now = () => origPerfNow() + virtualOffset;

  window.setTimeout = function(fn, delay, ...args) {
    const ms = Math.max(0, Number(delay) || 0);
    // Keep short React / UI / MSW timers on real clock so rendering & fetches never stall.
    if (ms < 5000) {
      return origSetTimeout(fn, ms, ...args);
    }
    const id = nextId++;
    timers.set(id, {
      id,
      fn: typeof fn === 'function' ? () => fn(...args) : () => eval(String(fn)),
      fireAt: currentNow() + ms,
      interval: null,
    });
    return id;
  };

  window.clearTimeout = function(id) {
    if (timers.has(id)) {
      timers.delete(id);
      return;
    }
    return origClearTimeout(id);
  };

  window.setInterval = function(fn, delay, ...args) {
    const ms = Math.max(0, Number(delay) || 0);
    if (ms < 5000) {
      return origSetInterval(fn, ms, ...args);
    }
    const id = nextId++;
    timers.set(id, {
      id,
      fn: typeof fn === 'function' ? () => fn(...args) : () => eval(String(fn)),
      fireAt: currentNow() + ms,
      interval: ms,
    });
    return id;
  };

  window.clearInterval = function(id) {
    if (timers.has(id)) {
      timers.delete(id);
      return;
    }
    return origClearInterval(id);
  };

  window.__gladmFakeClock = {
    fastForward(ms) {
      const target = currentNow() + Number(ms);
      let safety = 0;
      while (safety < 1000) {
        safety++;
        let earliest = null;
        for (const t of timers.values()) {
          if (t.fireAt <= target && (!earliest || t.fireAt < earliest.fireAt)) {
            earliest = t;
          }
        }
        if (!earliest) break;
        virtualOffset += Math.max(0, earliest.fireAt - currentNow());
        if (earliest.interval !== null) {
          earliest.fireAt += earliest.interval;
        } else {
          timers.delete(earliest.id);
        }
        try { earliest.fn(); } catch (err) { console.error(err); }
      }
      if (currentNow() < target) {
        virtualOffset += target - currentNow();
      }
      return currentNow();
    },
    now: currentNow,
  };
})();
"""


def _area_of(href: str) -> str:
    match = re.match(r"^/sgen-tcp/protected/([^/?#]+)", href or "")
    segment = match.group(1) if match else ""
    for area, segments in AREA_SEGMENTS.items():
        if segment in segments:
            return area
    return "admin-help"


def _build_solid_png(rgb: tuple[int, int, int], size: int = 256) -> bytes:
    """Build a minimal valid 256x256 RGB PNG of a single color (no external image deps)."""
    r, g, b = rgb
    row = bytes([0] + [r, g, b] * size)
    raw = row * size
    compressed = zlib.compress(raw)

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", compressed) + chunk(b"IEND", b"")


@library(scope="GLOBAL", auto_keywords=False)
class E2EHelper:
    """Selenium + CDP E2E helper library for Robot Framework."""

    def __init__(self) -> None:
        self._init_script_ids: list[str] = []
        self._nav_links_cache: dict[str, list[dict[str, str]]] = {}

    @property
    def _driver(self):
        sl = BuiltIn().get_library_instance("SeleniumLibrary")
        return sl.driver

    # ------------------------------------------------------------------
    # CDP init scripts & emulation
    # ------------------------------------------------------------------

    @property
    def _chromium(self) -> bool:
        """Chrome or Edge (CDP); False for Firefox, which gets the WebDriver BiDi equivalents (WP-18 step 10)."""
        name = str((self._driver.capabilities or {}).get("browserName", "")).lower()
        return name in ("chrome", "chromium", "msedge", "microsoftedge", "edge", "headless chrome")

    def _not_in_this_browser(self, what: str) -> None:
        name = (self._driver.capabilities or {}).get("browserName", "this browser")
        logger.warn(f"{what} needs Chrome DevTools: not done in {name}.")

    def _need_cdp(self, what: str) -> None:
        if not self._chromium:
            name = (self._driver.capabilities or {}).get("browserName", "this browser")
            raise AssertionError(f"{what} needs Chrome DevTools (Chrome or Edge); {name} cannot do it.")

    @keyword("Add CDP Init Script")
    def add_cdp_init_script(self, script: str) -> str:
        """Registers a JS snippet to run before every new document load (like Playwright addInitScript). In Firefox
        a WebDriver BiDi preload script (the browser must be opened with BiDi on); it fails rather than skip, since
        some of these scripts are safety nets (Block App Writes)."""
        if not self._chromium:
            script_id = self._driver.script._add_preload_script(f"() => {{\n{script}\n}}")
            self._init_script_ids.append(f"bidi:{script_id}")
            return str(script_id)
        result = self._driver.execute_cdp_cmd(
            "Page.addScriptToEvaluateOnNewDocument", {"source": script}
        )
        script_id = result.get("identifier", "")
        if script_id:
            self._init_script_ids.append(script_id)
        return script_id

    @keyword("Remove All CDP Init Scripts")
    def remove_all_cdp_init_scripts(self) -> None:
        """Removes all previously registered CDP init scripts on the active browser."""
        for script_id in list(self._init_script_ids):
            try:
                if script_id.startswith("bidi:"):
                    self._driver.script._remove_preload_script(script_id[5:])
                    continue
                self._driver.execute_cdp_cmd(
                    "Page.removeScriptToEvaluateOnNewDocument", {"identifier": script_id}
                )
            except WebDriverException:
                pass
        self._init_script_ids.clear()

    @keyword("Seed LocalStorage If Missing On Init")
    def seed_local_storage_if_missing_on_init(self, key: str, value: str) -> None:
        """Sets localStorage[key] = value before page scripts run, only if not already set."""
        script = (
            f"try {{ if (localStorage.getItem({json.dumps(key)}) === null) "
            f"{{ localStorage.setItem({json.dumps(key)}, {json.dumps(value)}); }} }} catch (e) {{}}"
        )
        self.add_cdp_init_script(script)

    @keyword("Wheel Scroll Over Element")
    def wheel_scroll_over_element(self, element: Any, delta_y: int = 200, x_offset: int = 0, y_offset: int = 0) -> None:
        """Turns the mouse wheel over an element (a real wheel event, as a person scrolls), offset from its centre."""
        from selenium.webdriver.common.action_chains import ActionChains
        from selenium.webdriver.common.actions.wheel_input import ScrollOrigin

        if isinstance(element, str):
            css = element[4:] if element.startswith("css:") else element
            element = self._driver.find_element("css selector", css)
        origin = ScrollOrigin.from_element(element, int(x_offset), int(y_offset))
        ActionChains(self._driver).scroll_from_origin(origin, 0, int(delta_y)).perform()

    @keyword("Execute CDP Command")
    def execute_cdp_command(self, method: str, params: dict | None = None) -> Any:
        """Sends one Chrome DevTools command (e.g. Emulation.setCPUThrottlingRate) and returns its result."""
        self._need_cdp(f"Execute CDP Command {method}")
        return self._driver.execute_cdp_cmd(method, dict(params or {}))

    def _mouse_event(self, kind: str, x: float, y: float, pressed: bool) -> None:
        params: dict[str, Any] = {"type": kind, "x": float(x), "y": float(y), "buttons": 1 if pressed else 0}
        self._need_cdp("A mouse event at a point")
        if kind in ("mousePressed", "mouseReleased"):
            params.update(button="left", clickCount=1)
        elif pressed:
            # A move during a drag names the held button too (as Playwright's mouse.move): pointer handlers read it.
            params.update(button="left")
        self._driver.execute_cdp_cmd("Input.dispatchMouseEvent", params)
        self._mouse_at = (float(x), float(y))

    @keyword("Mouse Click At Point")
    def mouse_click_at_point(self, x: float, y: float) -> None:
        """Clicks at a viewport point in CSS pixels (as Playwright's page.mouse.click), e.g. on a map canvas."""
        self._mouse_event("mouseMoved", x, y, False)
        self._mouse_event("mousePressed", x, y, True)
        self._mouse_event("mouseReleased", x, y, False)

    @keyword("Mouse Move To Point")
    def mouse_move_to_point(self, x: float, y: float, steps: int = 1, pressed: bool = False) -> None:
        """Moves the mouse to a viewport point in ``steps`` moves from where it was (pressed: a drag in progress)."""
        x0, y0 = getattr(self, "_mouse_at", (float(x), float(y)))
        n = max(1, int(steps))
        for i in range(1, n + 1):
            self._mouse_event("mouseMoved", x0 + (float(x) - x0) * i / n, y0 + (float(y) - y0) * i / n, bool(pressed))

    @keyword("Mouse Down At Point")
    def mouse_down_at_point(self, x: float, y: float) -> None:
        """Moves to a viewport point and presses the left button (the start of a drag)."""
        self._mouse_event("mouseMoved", x, y, False)
        self._mouse_event("mousePressed", x, y, True)

    @keyword("Mouse Up At Point")
    def mouse_up_at_point(self, x: float, y: float) -> None:
        """Releases the left button at a viewport point (the end of a drag)."""
        self._mouse_event("mouseReleased", x, y, False)

    @keyword("Navigate With Referrer")
    def navigate_with_referrer(self, url: str, referrer: str) -> None:
        """Opens url as if from a link on referrer's page (CDP Page.navigate), so document.referrer is that page."""
        self._need_cdp("Navigate With Referrer")
        self._driver.execute_cdp_cmd("Page.navigate", {"url": url, "referrer": referrer})
        self.wait_for_loader_dismissed(timeout=40.0)

    @keyword("Set LocalStorage On Init")
    def set_local_storage_on_init(self, key: str, value: str) -> None:
        """Unconditionally sets localStorage[key] = value before every page load."""
        script = f"try {{ localStorage.setItem({json.dumps(key)}, {json.dumps(value)}); }} catch (e) {{}}"
        self.add_cdp_init_script(script)

    @keyword("Set LocalStorage Item")
    def set_local_storage_item(self, key: str, value: str) -> None:
        """Sets localStorage[key] = value on the current page."""
        self._driver.execute_script(
            "localStorage.setItem(arguments[0], arguments[1]);", key, value
        )

    @keyword("Get LocalStorage Item")
    def get_local_storage_item(self, key: str) -> Any:
        """Gets localStorage[key] from the current page."""
        return self._driver.execute_script("return localStorage.getItem(arguments[0]);", key)

    @keyword("Remove LocalStorage Item")
    def remove_local_storage_item(self, key: str) -> None:
        """Removes localStorage[key] from the current page."""
        self._driver.execute_script("localStorage.removeItem(arguments[0]);", key)

    @keyword("Suppress Ambient Live Dialogs")
    def suppress_ambient_live_dialogs(self) -> None:
        """Stubs ambient site-announcement & feedback-reply prompts on live without mutating server state."""
        script = r"""
        (() => {
          if (window.__gladmAmbientSuppressed) return;
          window.__gladmAmbientSuppressed = true;
          const origFetch = window.fetch ? window.fetch.bind(window) : null;
          if (!origFetch) return;
          window.fetch = (input, init) => {
            const url = typeof input === 'string' ? input : (input && input.url ? input.url : '');
            const method = String((init && init.method) || (typeof input !== 'string' && input && input.method) || 'GET').toUpperCase();
            if (method === 'GET' && (url.includes('/system/announcements/active') || url.includes('/feedback/mine/answers'))) {
              return Promise.resolve(new Response('[]', { status: 200, headers: { 'Content-Type': 'application/json' } }));
            }
            return origFetch(input, init);
          };
        })();
        """
        self.add_cdp_init_script(script)
        try:
            self._driver.execute_script(script)
        except WebDriverException:
            pass

    @keyword("Is Simplified Navigation")
    def is_simplified_navigation(self, settle_seconds: float = 0.4) -> bool:
        """Returns True when enableSimplifiedNavigation is active (<html data-simplified-ui> or [data-slot='section-tabs'])."""
        deadline = time.monotonic() + float(settle_seconds)
        while True:
            is_simp = bool(
                self._driver.execute_script(
                    "return document.documentElement.hasAttribute('data-simplified-ui') "
                    "|| Boolean(document.querySelector('[data-slot=\"section-tabs\"]'));"
                )
            )
            if is_simp or time.monotonic() >= deadline:
                return is_simp
            time.sleep(0.1)

    @keyword("Set Viewport Size")
    def set_viewport_size(self, width: int, height: int) -> None:
        """Sets exact CSS viewport dimensions via Chrome CDP Emulation.setDeviceMetricsOverride."""
        w = int(width)
        h = int(height)
        if not self._chromium:
            # Firefox: the BiDi viewport (exact CSS size), else the window.
            try:
                self._driver.browsing_context.set_viewport(
                    context=self._driver.current_window_handle, viewport={"width": w, "height": h})
            except Exception as error:  # noqa: BLE001
                logger.info(f"BiDi viewport not set ({error}); sizing the window instead.")
                self._driver.set_window_size(w, h)
            return
        try:
            self._driver.execute_cdp_cmd(
                "Emulation.setDeviceMetricsOverride",
                {"width": w, "height": h, "deviceScaleFactor": 1, "mobile": False},
            )
        except WebDriverException:
            self._driver.set_window_size(w, h)

    @keyword("Set Touch Viewport")
    def set_touch_viewport(self, width: int, height: int, mobile: bool = True) -> None:
        if not self._chromium:
            self._not_in_this_browser("Touch emulation")
            self.set_viewport_size(width, height)
            return
        self._driver.execute_cdp_cmd("Emulation.setDeviceMetricsOverride", {
            "width": width, "height": height, "deviceScaleFactor": 1, "mobile": mobile
        })
        self._driver.execute_cdp_cmd("Emulation.setTouchEmulationEnabled", {"enabled": True})

    @keyword("Set Browser Timezone")
    def set_browser_timezone(self, timezone_id: str) -> None:
        """Overrides the browser's IANA timezone via Chrome CDP (e.g. America/Los_Angeles); BiDi in Firefox."""
        if not self._chromium:
            self._driver.emulation.set_timezone_override(
                timezone=timezone_id, contexts=[self._driver.current_window_handle])
            return
        self._driver.execute_cdp_cmd(
            "Emulation.setTimezoneOverride", {"timezoneId": timezone_id}
        )

    @keyword("Set Reduced Motion")
    def set_reduced_motion(self, reduce: bool = True) -> None:
        """Emulates prefers-reduced-motion media feature via Chrome CDP."""
        val = "reduce" if reduce else "no-preference"
        if not self._chromium:
            self._not_in_this_browser("prefers-reduced-motion emulation")
            return
        self._driver.execute_cdp_cmd(
            "Emulation.setEmulatedMedia",
            {"features": [{"name": "prefers-reduced-motion", "value": val}]},
        )

    @keyword("Set Browser Geolocation")
    def set_browser_geolocation(self, latitude: float, longitude: float, accuracy: float = 50.0) -> None:
        """Grants geolocation permission and overrides browser coordinates via Chrome CDP."""
        if not self._chromium:
            self._not_in_this_browser("Geolocation override")
            return
        try:
            self._driver.execute_cdp_cmd(
                "Browser.grantPermissions",
                {"permissions": ["geolocation"]},
            )
        except WebDriverException:
            pass
        self._driver.execute_cdp_cmd(
            "Emulation.setGeolocationOverride",
            {
                "latitude": float(latitude),
                "longitude": float(longitude),
                "accuracy": float(accuracy),
            },
        )

    # ------------------------------------------------------------------
    # Shell & Loader Waits
    # ------------------------------------------------------------------

    @keyword("Wait For Loader Dismissed")
    def wait_for_loader_dismissed(self, timeout: float = 30.0) -> None:
        """Waits until #initial-loader is removed or marked aria-hidden=true."""
        deadline = time.monotonic() + float(timeout)
        while time.monotonic() < deadline:
            try:
                count = self._driver.execute_script(
                    "return document.querySelectorAll('#initial-loader:not([aria-hidden=\"true\"])').length;"
                )
                if count == 0:
                    return
            except WebDriverException:
                pass
            time.sleep(0.15)
        raise AssertionError(f"Initial loader did not dismiss within {timeout}s")

    @keyword("Wait For App Shell")
    def wait_for_app_shell(self, timeout: float = 30.0) -> None:
        """Waits for loader dismissal, visible banner landmark, and visible main#main-content."""
        self.wait_for_loader_dismissed(timeout=timeout)
        deadline = time.monotonic() + float(timeout)
        while time.monotonic() < deadline:
            try:
                ready = self._driver.execute_script(
                    """
                    const banner = document.querySelector('header, [role="banner"]');
                    const main = document.querySelector('main#main-content') || document.querySelector('main');
                    const vis = (el) => {
                      if (!el) return false;
                      const s = getComputedStyle(el);
                      const r = el.getBoundingClientRect();
                      return s.display !== 'none' && s.visibility !== 'hidden' && (r.width > 0 || r.height > 0);
                    };
                    return vis(banner) && vis(main);
                    """
                )
                if ready:
                    return
            except WebDriverException:
                pass
            time.sleep(0.2)
        raise AssertionError(
            f"App shell (banner + main#main-content) not visible within {timeout}s; URL={self._driver.current_url}"
        )

    @keyword("Wait For Url Pattern")
    def wait_for_url_pattern(self, pattern: str, timeout: float = 20.0) -> str:
        """Polls window.location.href until it matches regex pattern."""
        regex = re.compile(pattern)
        deadline = time.monotonic() + float(timeout)
        last_url = ""
        while time.monotonic() < deadline:
            last_url = self._driver.current_url
            if regex.search(last_url):
                return last_url
            time.sleep(0.15)
        raise AssertionError(f"URL did not match /{pattern}/ within {timeout}s (actual: {last_url})")

    # ------------------------------------------------------------------
    # Accessible Role Queries (Playwright getByRole parity)
    # ------------------------------------------------------------------

    def _query_role(
        self,
        role: str,
        name: str | None = None,
        exact: bool = False,
        level: int | None = None,
        within: Any = None,
        include_hidden: bool = False,
        expanded: bool | None = None,
        checked: bool | None = None,
        selected: bool | None = None,
    ) -> list[Any]:
        return self._driver.execute_script(
            _JS_FIND_ROLE_ELEMENTS,
            role,
            name,
            exact,
            int(level) if level is not None else None,
            within,
            include_hidden,
            expanded,
            checked,
            selected,
        )

    @keyword("Wait For Role Element")
    def wait_for_role_element(
        self,
        role: str,
        name: str | None = None,
        exact: bool = False,
        level: int | None = None,
        within: Any = None,
        timeout: float = 15.0,
        index: int = 0,
        include_hidden: bool = False,
        expanded: bool | None = None,
        checked: bool | None = None,
        selected: bool | None = None,
    ) -> Any:
        """Waits until an element matching ARIA role & accessible name exists and returns it."""
        deadline = time.monotonic() + float(timeout)
        idx = int(index)
        while time.monotonic() < deadline:
            try:
                els = self._query_role(
                    role,
                    name=name,
                    exact=exact,
                    level=level,
                    within=within,
                    include_hidden=include_hidden,
                    expanded=expanded,
                    checked=checked,
                    selected=selected,
                )
                if els and (-len(els) <= idx < len(els)):
                    return els[idx]
            except WebDriverException:
                pass
            time.sleep(0.15)
        raise AssertionError(
            f"Role element not found within {timeout}s: role={role!r}, name={name!r}, exact={exact}, "
            f"level={level}, within={within!r}, url={self._driver.current_url}"
        )

    @keyword("Verify Role Element Visible")
    def verify_role_element_visible(
        self,
        role: str,
        name: str | None = None,
        exact: bool = False,
        level: int | None = None,
        within: Any = None,
        timeout: float = 15.0,
        expanded: bool | None = None,
        checked: bool | None = None,
        selected: bool | None = None,
    ) -> Any:
        """Asserts that at least one visible element matches role/name within timeout."""
        return self.wait_for_role_element(
            role=role,
            name=name,
            exact=exact,
            level=level,
            within=within,
            timeout=timeout,
            include_hidden=False,
            expanded=expanded,
            checked=checked,
            selected=selected,
        )

    @keyword("Verify Role Element Attached")
    def verify_role_element_attached(
        self,
        role: str,
        name: str | None = None,
        exact: bool = False,
        level: int | None = None,
        within: Any = None,
        timeout: float = 15.0,
    ) -> Any:
        """Asserts that a matching role element is attached in DOM (even if sr-only / offscreen)."""
        return self.wait_for_role_element(
            role=role,
            name=name,
            exact=exact,
            level=level,
            within=within,
            timeout=timeout,
            include_hidden=True,
        )

    @keyword("Verify Role Element Hidden")
    def verify_role_element_hidden(
        self,
        role: str,
        name: str | None = None,
        exact: bool = False,
        level: int | None = None,
        within: Any = None,
        timeout: float = 15.0,
    ) -> None:
        """Asserts that no visible element matches role/name within timeout."""
        deadline = time.monotonic() + float(timeout)
        while time.monotonic() < deadline:
            try:
                els = self._query_role(
                    role, name=name, exact=exact, level=level, within=within, include_hidden=False
                )
                if len(els) == 0:
                    return
            except WebDriverException:
                return
            time.sleep(0.15)
        raise AssertionError(
            f"Expected role={role!r} name={name!r} to be hidden within {timeout}s, but it remained visible"
        )

    @keyword("Count Role Elements")
    def count_role_elements(
        self,
        role: str,
        name: str | None = None,
        exact: bool = False,
        level: int | None = None,
        within: Any = None,
        include_hidden: bool = False,
    ) -> int:
        """Returns the count of elements matching role/name."""
        return len(
            self._query_role(
                role,
                name=name,
                exact=exact,
                level=level,
                within=within,
                include_hidden=include_hidden,
            )
        )

    @keyword("Get Role Elements Text")
    def get_role_elements_text(
        self,
        role: str,
        name: str | None = None,
        exact: bool = False,
        level: int | None = None,
        within: Any = None,
    ) -> list[str]:
        """Returns normalized innerText of all visible matching role elements."""
        els = self._query_role(role, name=name, exact=exact, level=level, within=within)
        out: list[str] = []
        for el in els:
            txt = self._driver.execute_script(
                "return (arguments[0].innerText || arguments[0].textContent || '').replace(/\\s+/g, ' ').trim();",
                el,
            )
            out.append(txt)
        return out

    def _wait_until_settled(self, el, timeout: float = 3.0) -> None:
        """Waits until ``el`` stops moving and is on screen (scrolling it back into view if a slide moved it away).

        A sheet that is still sliding open, or a list re-laying out, moves its rows between finding one and clicking
        it, so the click lands on empty space or the next row (the phone menu once Start here filled its top).
        """
        script = (
            "const r = arguments[0].getBoundingClientRect();"
            "return [Math.round(r.top), Math.round(r.left), r.bottom > 0 && r.top < innerHeight];"
        )
        deadline = time.monotonic() + timeout
        last = None
        while time.monotonic() < deadline:
            top, left, on_screen = self._driver.execute_script(script, el)
            if not on_screen:
                self._driver.execute_script(
                    "arguments[0].scrollIntoView({block: 'center', inline: 'nearest', behavior: 'instant'});", el
                )
            elif last == (top, left):
                return
            last = (top, left) if on_screen else None
            time.sleep(0.1)

    @keyword("Click Role Element")
    def click_role_element(
        self,
        role: str,
        name: str | None = None,
        exact: bool = False,
        level: int | None = None,
        within: Any = None,
        timeout: float = 15.0,
        index: int = 0,
        expanded: bool | None = None,
    ) -> None:
        """Scrolls into view and clicks the matching role element (with stale-element retry)."""
        deadline = time.monotonic() + float(timeout)
        last_err: Exception | None = None
        while time.monotonic() < deadline:
            try:
                el = self.wait_for_role_element(
                    role=role,
                    name=name,
                    exact=exact,
                    level=level,
                    within=within,
                    timeout=max(1.0, deadline - time.monotonic()),
                    index=index,
                    expanded=expanded,
                )
                # behavior 'instant': a page or sheet with smooth scrolling would still be moving the element when
                # the click lands, so the click would hit whatever row has slid under that point (seen in the phone
                # menu once Start here pushed the sections below the fold).
                self._driver.execute_script(
                    "arguments[0].scrollIntoView({block: 'center', inline: 'nearest', behavior: 'instant'});", el
                )
                self._wait_until_settled(el)
                el.click()
                return
            except (StaleElementReferenceException, WebDriverException) as err:
                last_err = err
                time.sleep(0.2)
        raise AssertionError(
            f"Failed to click role={role!r} name={name!r} within {timeout}s: {last_err}"
        )

    @keyword("Fill Role Element")
    def fill_role_element(
        self,
        role: str,
        name: str | None,
        text: str,
        exact: bool = False,
        within: Any = None,
        timeout: float = 15.0,
        index: int = 0,
    ) -> None:
        """Clears and types text into an input/textbox/combobox matching role & name."""
        el = self.wait_for_role_element(
            role=role,
            name=name,
            exact=exact,
            within=within,
            timeout=timeout,
            index=index,
        )
        self._driver.execute_script(
            "arguments[0].scrollIntoView({block: 'center', inline: 'nearest', behavior: 'instant'});", el
        )
        el.click()
        el.send_keys(Keys.CONTROL, "a")
        el.send_keys(Keys.BACKSPACE)
        if text:
            el.send_keys(text)

    @keyword("Get Role Element Attribute")
    def get_role_element_attribute(
        self,
        role: str,
        name: str | None,
        attribute: str,
        exact: bool = False,
        level: int | None = None,
        within: Any = None,
        timeout: float = 15.0,
        index: int = 0,
    ) -> Any:
        """Returns the requested HTML attribute from the matching role element."""
        el = self.wait_for_role_element(
            role=role,
            name=name,
            exact=exact,
            level=level,
            within=within,
            timeout=timeout,
            index=index,
        )
        return el.get_attribute(attribute)

    @keyword("Verify Role Element Focused")
    def verify_role_element_focused(
        self,
        role: str,
        name: str | None = None,
        exact: bool = False,
        within: Any = None,
        timeout: float = 10.0,
    ) -> None:
        """Asserts that the matching role element currently holds document.activeElement focus."""
        deadline = time.monotonic() + float(timeout)
        while time.monotonic() < deadline:
            els = self._query_role(role, name=name, exact=exact, within=within)
            for el in els:
                focused = self._driver.execute_script(
                    "return document.activeElement === arguments[0];", el
                )
                if focused:
                    return
            time.sleep(0.15)
        active = self._driver.execute_script(
            "const a = document.activeElement; return a ? `${a.tagName}#${a.id}.${a.className}` : 'null';"
        )
        raise AssertionError(
            f"Expected role={role!r} name={name!r} to be focused within {timeout}s (activeElement={active})"
        )

    @keyword("Verify Element Contains Text")
    def verify_element_contains_text(
        self, selector: str, expected: str, timeout: float = 15.0, is_regex: bool = False
    ) -> None:
        """Polls until any element matching CSS selector contains expected text or regex."""
        regex = re.compile(expected) if is_regex else None
        deadline = time.monotonic() + float(timeout)
        last_texts: list[str] = []
        while time.monotonic() < deadline:
            try:
                last_texts = self._driver.execute_script(
                    "return Array.from(document.querySelectorAll(arguments[0])).map(el => el.innerText || el.textContent || '');",
                    selector,
                ) or []
                for txt in last_texts:
                    if regex:
                        if regex.search(txt):
                            return
                    elif expected in txt:
                        return
            except WebDriverException:
                pass
            time.sleep(0.2)
        sample = " | ".join(t[:120] for t in last_texts[:4])
        raise AssertionError(
            f"Element '{selector}' did not contain {expected!r} within {timeout}s. Sample: {sample[:300]!r}"
        )

    @keyword("Verify Element Does Not Contain Text")
    def verify_element_does_not_contain_text(
        self, selector: str, unexpected: str, timeout: float = 10.0
    ) -> None:
        """Polls until no element matching CSS selector contains unexpected text."""
        deadline = time.monotonic() + float(timeout)
        while time.monotonic() < deadline:
            try:
                texts = self._driver.execute_script(
                    "return Array.from(document.querySelectorAll(arguments[0])).map(el => el.innerText || el.textContent || '');",
                    selector,
                ) or []
                if all(unexpected not in t for t in texts):
                    return
            except WebDriverException:
                return
            time.sleep(0.15)
        raise AssertionError(f"Element '{selector}' still contained {unexpected!r} after {timeout}s")

    @keyword("Press Key Combo")
    def press_key_combo(self, combo: str) -> None:
        """Sends keyboard shortcuts like Control+K, Meta+K, Escape, Enter, ArrowDown, Tab."""
        key_map = {
            "control": Keys.CONTROL,
            "ctrl": Keys.CONTROL,
            "meta": Keys.META,
            "alt": Keys.ALT,
            "shift": Keys.SHIFT,
            "escape": Keys.ESCAPE,
            "esc": Keys.ESCAPE,
            "enter": Keys.ENTER,
            "return": Keys.RETURN,
            "tab": Keys.TAB,
            "arrowdown": Keys.ARROW_DOWN,
            "arrowup": Keys.ARROW_UP,
            "arrowleft": Keys.ARROW_LEFT,
            "arrowright": Keys.ARROW_RIGHT,
            "space": Keys.SPACE,
            "backspace": Keys.BACKSPACE,
        }
        parts = [p.strip() for p in combo.split("+")]
        actions = ActionChains(self._driver)
        modifiers = []
        for p in parts[:-1]:
            k = key_map.get(p.lower())
            if not k:
                raise ValueError(f"Unsupported modifier key: {p}")
            modifiers.append(k)
            actions.key_down(k)
        final_key = key_map.get(parts[-1].lower(), parts[-1].lower())
        actions.send_keys(final_key)
        for k in reversed(modifiers):
            actions.key_up(k)
        actions.perform()

    # ------------------------------------------------------------------
    # Animations, Hit Testing, Background & Layout
    # ------------------------------------------------------------------

    @keyword("Settle Animations")
    def settle_animations(self) -> None:
        """Waits for all running finite Web Animations on the document to finish."""
        self._driver.execute_async_script(
            """
            const done = arguments[arguments.length - 1];
            const anims = (document.getAnimations ? document.getAnimations() : []).filter((a) => {
              try { return a.effect && a.effect.getComputedTiming().iterations !== Infinity; }
              catch { return false; }
            });
            Promise.all(anims.map((a) => a.finished.catch(() => undefined))).then(() => done(true));
            """
        )

    @keyword("Is Element On Top")
    def is_element_on_top(self, css_selector: str) -> bool:
        """True when nothing is painted over the center of the element (port of fixtures.ts isOnTop)."""
        return bool(
            self._driver.execute_script(
                """
                const element = document.querySelector(arguments[0]);
                if (!element) return false;
                const style = document.createElement('style');
                style.textContent = '[data-e2e-hit-test], [data-e2e-hit-test] * { pointer-events: auto !important; }';
                document.head.append(style);
                element.setAttribute('data-e2e-hit-test', '');
                try {
                  const box = element.getBoundingClientRect();
                  const hit = document.elementFromPoint(box.left + box.width / 2, box.top + box.height / 2);
                  return hit !== null && element.contains(hit);
                } finally {
                  element.removeAttribute('data-e2e-hit-test');
                  style.remove();
                }
                """,
                css_selector,
            )
        )

    @keyword("Get Effective Background")
    def get_effective_background(self, css_selector: str) -> str:
        """Returns the opaque computed background color of element or nearest painted ancestor."""
        return str(
            self._driver.execute_script(
                """
                let node = document.querySelector(arguments[0]);
                while (node) {
                  const color = getComputedStyle(node).backgroundColor;
                  if (color && color !== 'transparent' && !/rgba\\(.*,\\s*0\\)$/.test(color)) {
                    return color;
                  }
                  node = node.parentElement;
                }
                return getComputedStyle(document.documentElement).backgroundColor;
                """,
                css_selector,
            )
        )

    @keyword("Color Lightness")
    def color_lightness(self, color: str) -> float:
        """Computes perceived lightness (0 dark .. 255 light) of an rgb()/rgba() CSS color string."""
        nums = [float(x) for x in re.findall(r"[\d.]+", color)]
        r = nums[0] if len(nums) > 0 else 0.0
        g = nums[1] if len(nums) > 1 else 0.0
        b = nums[2] if len(nums) > 2 else 0.0
        return 0.2126 * r + 0.7152 * g + 0.0722 * b

    @keyword("Verify No Horizontal Overflow")
    def verify_no_horizontal_overflow(self) -> None:
        """Fails if the document scrolls horizontally beyond the viewport width."""
        metrics = self._driver.execute_script(
            "return { scrollWidth: document.documentElement.scrollWidth, innerWidth: window.innerWidth };"
        )
        if metrics["scrollWidth"] > metrics["innerWidth"] + 1:
            raise AssertionError(
                f"Horizontal overflow detected: scrollWidth={metrics['scrollWidth']} > innerWidth={metrics['innerWidth']}"
            )

    @keyword("Verify Element Top In Viewport")
    def verify_element_top_in_viewport(self, element_or_css: Any, timeout: float = 5.0) -> None:
        """Verifies the element's top edge lies inside [0, window.innerHeight) after smooth scroll."""
        deadline = time.monotonic() + float(timeout)
        last_rect = None
        while time.monotonic() < deadline:
            res = self._driver.execute_script(
                """
                const el = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : arguments[0];
                if (!el) return null;
                const r = el.getBoundingClientRect();
                return { top: r.top, vh: window.innerHeight };
                """,
                element_or_css,
            )
            last_rect = res
            if res and 0 <= res["top"] < res["vh"]:
                return
            time.sleep(0.15)
        raise AssertionError(f"Element top not inside viewport: {last_rect}")

    @keyword("Verify Classification Banners Centered")
    def verify_classification_banners_centered(self, expect_mock_text: bool = False) -> None:
        """Exact port of banner-center.spec.ts: checks 2 classification banners span width and center text within 2px."""
        measures = self._driver.execute_script(
            """
            const viewport = document.documentElement.clientWidth;
            const badge = [...document.querySelectorAll('body > [role=status]')].find((el) =>
              /^MOCK/.test(el.textContent || '')
            );
            const badgeBox = badge ? badge.getBoundingClientRect() : null;
            return [...document.querySelectorAll('[data-testid=classification-banner]')].map((el) => {
              const range = document.createRange();
              range.selectNodeContents(el);
              const text = range.getBoundingClientRect();
              const bar = el.getBoundingClientRect();
              const overlap =
                !!badgeBox &&
                badgeBox.right > text.left &&
                badgeBox.left < text.right &&
                badgeBox.bottom > text.top &&
                badgeBox.top < text.bottom;
              return {
                text: (el.textContent || '').trim(),
                offset: (text.left + text.right) / 2 - viewport / 2,
                barLeft: bar.left,
                barWidth: bar.width,
                viewport,
                overlap,
              };
            });
            """
        )
        if len(measures) != 2:
            raise AssertionError(f"Expected 2 classification banners, found {len(measures)}: {measures}")
        if expect_mock_text:
            if measures[0]["text"] != "UNCLASSIFIED // MOCK DATA":
                raise AssertionError(
                    f"Expected mock banner text 'UNCLASSIFIED // MOCK DATA', got {measures[0]['text']!r}"
                )
        else:
            if "UNCLASSIFIED" not in measures[0]["text"].upper():
                raise AssertionError(f"Expected banner to contain UNCLASSIFIED, got {measures[0]['text']!r}")
        for b in measures:
            if abs(b["barLeft"]) > 1:
                raise AssertionError(f"Banner barLeft expected 0, got {b['barLeft']}")
            if abs(b["barWidth"] - b["viewport"]) > 1:
                raise AssertionError(
                    f"Banner width {b['barWidth']} does not match viewport {b['viewport']}"
                )
            if abs(b["offset"]) > 2:
                raise AssertionError(f'Banner "{b["text"]}" is {b["offset"]:.2f}px off center (>2px)')
            if b["overlap"]:
                raise AssertionError("MOCK DATA badge overlaps the classification banner marking")

    # ------------------------------------------------------------------
    # Accessibility (axe-core + WCAG 2.5.8 target size)
    # ------------------------------------------------------------------

    AXE_VERSION = "4.13.0"  # resources/vendor/axe.min.js; update both together

    def _find_axe_source(self) -> Path:
        """The axe-core bundle: $AXE_CORE_PATH when set, else the copy shipped in resources/vendor."""
        override = os.environ.get("AXE_CORE_PATH", "").strip()
        path = Path(override).expanduser() if override else Path(__file__).resolve().parent / "vendor" / "axe.min.js"
        if not path.is_file():
            raise AssertionError(
                f"axe-core bundle not found at {path}. It ships with the plugin as resources/vendor/axe.min.js "
                f"(axe-core {self.AXE_VERSION}); restore it from git, or point AXE_CORE_PATH at an axe.min.js."
            )
        return path

    @keyword("Run Accessibility Audit")
    def run_accessibility_audit(
        self,
        include_selector: str | None = None,
        exclude_selector: str | None = None,
        tags: str = "wcag2a,wcag2aa,wcag21a,wcag21aa",
    ) -> None:
        """Runs an axe-core WCAG audit, with the axe.min.js shipped in resources/vendor (or $AXE_CORE_PATH)."""
        self.settle_animations()
        axe_path = self._find_axe_source()
        if not self._driver.execute_script("return typeof window.axe !== 'undefined';"):
            self._driver.execute_script(axe_path.read_text(encoding="utf-8"))
        version = self._driver.execute_script("return window.axe && window.axe.version;")
        logger.info(f"axe-core {version} from {axe_path}")
        tag_list = [t.strip() for t in tags.split(",") if t.strip()]
        context: Any = {}
        if include_selector:
            context["include"] = [[include_selector]]
        if exclude_selector:
            context["exclude"] = [[exclude_selector]]
        violations = self._driver.execute_async_script(
            """
            const context = arguments[0];
            const tagList = arguments[1];
            const done = arguments[arguments.length - 1];
            const ctx = Object.keys(context).length ? context : document;
            window.axe.run(ctx, { runOnly: { type: 'tag', values: tagList } })
              .then((res) => done(res.violations.map((v) =>
                `${v.id} [${v.impact}] ${v.help}: ${v.nodes.map((n) => n.target.join(' ')).join(', ')}`
              )))
              .catch((err) => done([`axe-error: ${err.message || err}`]));
            """,
            context,
            tag_list,
        )
        if violations:
            raise AssertionError(f"WCAG axe-core {version} violations:\n" + "\n".join(violations))
        logger.info(f"axe-core audit passed cleanly ({tags})")

    @keyword("Verify WCAG Target Sizes")
    def verify_wcag_target_sizes(self, min_px: int = 24, exclude_main: bool = True, within_selector: str | None = None) -> None:
        """Port of a11y.spec.ts WCAG 2.2 SC 2.5.8 target size + spacing check."""
        self.settle_animations()
        small = self._driver.execute_script(
            """
            const min = Number(arguments[0]);
            const excludeMain = Boolean(arguments[1]);
            const withinSel = arguments[2];
            const selector =
              'a[href], button, input:not([type=hidden]), select, textarea, summary, [role=button], [role=link], [role=tab], [role=checkbox], [role=radio], [role=switch], [role=combobox], [role=menuitem], [role=menuitemradio], [role=menuitemcheckbox], [role=option]';
            const root = withinSel ? document.querySelector(withinSel) : document;
            if (!root) return [`scope selector not found: ${withinSel}`];
            const main = excludeMain ? document.querySelector('main#main-content') : null;
            const vw = window.innerWidth;
            const vh = window.innerHeight;
            const targets = [];
            for (const el of root.querySelectorAll(selector)) {
              if (el.parentElement && el.parentElement.closest(selector)) continue;
              if (main && main.contains(el)) continue;
              const style = getComputedStyle(el);
              const r = el.getBoundingClientRect();
              if (style.visibility === 'hidden' || r.width === 0 || r.height === 0) continue;
              if (r.bottom <= 0 || r.top >= vh || r.right <= 0 || r.left >= vw || el.closest('[aria-hidden=true], [inert]')) continue;
              if (el.tagName === 'A' && style.display === 'inline') continue;
              targets.push({ el, r });
            }
            const centre = (r) => ({ x: r.left + r.width / 2, y: r.top + r.height / 2 });
            const circleHitsRect = (c, r) => {
              const dx = Math.max(r.left - c.x, 0, c.x - r.right);
              const dy = Math.max(r.top - c.y, 0, c.y - r.bottom);
              return dx * dx + dy * dy < (min / 2) ** 2;
            };
            const isSmall = (r) => r.width < min - 0.5 || r.height < min - 0.5;
            const describe = (el) => {
              const name = (el.getAttribute('aria-label') || el.textContent || '').trim().replace(/\\s+/g, ' ').slice(0, 40);
              const slotEl = el.closest('[data-slot]');
              const slot = slotEl ? slotEl.getAttribute('data-slot') : '';
              return `${el.tagName.toLowerCase()}${slot ? ` in [data-slot=${slot}]` : ''} "${name}"`;
            };
            const out = [];
            for (const t of targets) {
              if (!isSmall(t.r)) continue;
              const c = centre(t.r);
              const crowded = targets.some((o) => {
                if (o === t || o.el.contains(t.el) || t.el.contains(o.el)) return false;
                if (circleHitsRect(c, o.r)) return true;
                const oc = centre(o.r);
                return isSmall(o.r) && Math.hypot(oc.x - c.x, oc.y - c.y) < min;
              });
              if (crowded) {
                out.push(`${describe(t.el)} ${Math.round(t.r.width)}x${Math.round(t.r.height)}`);
              }
            }
            return out;
            """,
            int(min_px),
            exclude_main,
            within_selector,
        )
        if small:
            raise AssertionError(
                f"Controls under {min_px}x{min_px} CSS px with insufficient spacing:\n" + "\n".join(small)
            )

    # ------------------------------------------------------------------
    # Runtime Error & Fetch Monitors + Fake Clock
    # ------------------------------------------------------------------

    @keyword("Install Runtime Error Monitors")
    def install_runtime_error_monitors(self) -> None:
        """Installs pageerror, console.error/warn, beforeunload, and fetch interceptors on init + current doc."""
        self.add_cdp_init_script(_JS_INSTALL_RUNTIME_MONITORS)
        try:
            self._driver.execute_script(_JS_INSTALL_RUNTIME_MONITORS)
        except WebDriverException:
            pass

    @keyword("Block App Writes")
    def block_app_writes(self, url_regex: str) -> None:
        """Live safety net: any non-GET fetch whose URL matches the JS regex is recorded (status -2, error
        'BlockedByTest') and never sent, on this page and every page after. Installs the fetch monitor if needed.
        Name the write endpoint precisely: some GLADM reads are POSTs (e.g. /transportation-requests/search)."""
        import json as _json
        script = f"window.__gladmE2EBlockWrites = {_json.dumps(url_regex)};"
        self.add_cdp_init_script(script)
        self.install_runtime_error_monitors()
        self._driver.execute_script(script)

    @keyword("Clear Runtime Monitors")
    def clear_runtime_monitors(self) -> None:
        """Clears captured page errors, console errors/warnings, and fetches."""
        self._driver.execute_script(
            """
            if (window.__gladmE2E) {
              window.__gladmE2E.pageErrors = [];
              window.__gladmE2E.consoleErrors = [];
              window.__gladmE2E.consoleWarnings = [];
              window.__gladmE2E.fetches = [];
              window.__gladmE2E.beforeUnloadTriggered = false;
            }
            """
        )

    @keyword("Get Runtime Errors")
    def get_runtime_errors(self, ignore_legacy_noise: bool = True) -> list[str]:
        """Returns captured uncaught errors, console errors (minus legacy noise), and MSW handler crashes."""
        data = self._driver.execute_script(
            "return window.__gladmE2E || {pageErrors:[], consoleErrors:[], consoleWarnings:[]};"
        )
        noise = [re.compile(p) for p in LEGACY_CONSOLE_NOISE_PATTERNS] if ignore_legacy_noise else []
        problems: list[str] = []
        for err in data.get("pageErrors", []):
            problems.append(f"uncaught: {err}")
        for warn in data.get("consoleWarnings", []):
            if MOCK_HANDLER_CRASH_RE.search(warn):
                problems.append(f"mock handler threw: {warn.splitlines()[0]}")
        for ce in data.get("consoleErrors", []):
            if any(p.search(ce) for p in noise):
                continue
            problems.append(f"console error: {ce.splitlines()[0]}")
        return problems

    @keyword("Get Captured Fetch Requests")
    def get_captured_fetch_requests(
        self, url_substring: str = "", method: str = ""
    ) -> list[dict[str, Any]]:
        """Returns captured fetch calls filtered by optional URL substring and HTTP method."""
        fetches = self._driver.execute_script(
            "return (window.__gladmE2E && window.__gladmE2E.fetches) || [];"
        )
        out = []
        for f in fetches:
            if url_substring and url_substring not in f.get("url", ""):
                continue
            if method and f.get("method", "").upper() != method.upper():
                continue
            out.append(f)
        return out

    @keyword("Was BeforeUnload Prompt Triggered")
    def was_before_unload_prompt_triggered(self) -> bool:
        """Returns True if a beforeunload listener requested the native 'Leave site?' browser prompt."""
        return bool(
            self._driver.execute_script(
                "return Boolean(window.__gladmE2E && window.__gladmE2E.beforeUnloadTriggered);"
            )
        )

    @keyword("Install Fake Clock")
    def install_fake_clock(self, persist_on_reload: bool = False) -> None:
        """Installs a controllable virtual clock on the current document (Playwright page.clock.install parity)."""
        if persist_on_reload:
            self.add_cdp_init_script(_JS_INSTALL_FAKE_CLOCK)
        try:
            self._driver.execute_script(_JS_INSTALL_FAKE_CLOCK)
        except WebDriverException:
            pass

    @keyword("Fast Forward Clock")
    def fast_forward_clock(self, milliseconds: int) -> None:
        """Advances the installed fake clock by the given number of milliseconds."""
        self._driver.execute_script(
            "if (!window.__gladmFakeClock) throw new Error('Fake clock not installed'); "
            "return window.__gladmFakeClock.fastForward(arguments[0]);",
            int(milliseconds),
        )

    # ------------------------------------------------------------------
    # Desktop Navlinks Collector & Area Walker (navlinks-walk.ts parity)
    # ------------------------------------------------------------------

    @keyword("Expand All Disclosure Groups")
    def expand_all_disclosure_groups(
        self, scope_css: str = '[data-slot="nav-flyout"]', timeout: float = 10.0
    ) -> None:
        """Expands every collapsed button[aria-expanded] inside scope_css one at a time (Playwright expandAllGroups parity)."""
        scope = self._wait_for_css(scope_css, timeout=timeout)
        count = int(
            self._driver.execute_script(
                "return arguments[0].querySelectorAll('button[aria-expanded]').length;",
                scope,
            )
            or 0
        )
        for idx in range(count):
            btn = self._driver.execute_script(
                "const s = document.querySelector(arguments[0]); "
                "if (!s) return null; "
                "return s.querySelectorAll('button[aria-expanded]')[arguments[1]] || null;",
                scope_css,
                idx,
            )
            if btn is None:
                continue
            if btn.get_attribute("aria-expanded") != "true":
                self._driver.execute_script(
                    "arguments[0].scrollIntoView({block: 'center', inline: 'nearest', behavior: 'instant'});", btn
                )
                btn.click()
                deadline = time.monotonic() + 5.0
                while time.monotonic() < deadline:
                    cur = self._driver.execute_script(
                        "const s = document.querySelector(arguments[0]); "
                        "if (!s) return null; "
                        "const b = s.querySelectorAll('button[aria-expanded]')[arguments[1]]; "
                        "return b ? b.getAttribute('aria-expanded') : null;",
                        scope_css,
                        idx,
                    )
                    if cur == "true":
                        break
                    time.sleep(0.05)

    def _collect_rail_links_current_app(self) -> list[dict[str, str]]:
        """Collects all links from every rail section (classic flyout or simplified section-tabs) + account menu."""
        links: list[dict[str, str]] = []
        simplified = self.is_simplified_navigation(settle_seconds=0.5)
        sections = self._driver.execute_script(
            """
            const nav = document.querySelector('nav[aria-label="Main"]');
            if (!nav) return [];
            return Array.from(nav.querySelectorAll('[data-slot="rail"] button[data-section]'))
              .map((b) => (b.innerText || b.getAttribute('aria-label') || '').trim())
              .filter(Boolean);
            """
        )
        if not sections:
            raise AssertionError("No desktop rail sections found in nav[aria-label='Main']")
        for short in sections:
            self.click_role_element("button", name=short, exact=True, within='nav[aria-label="Main"] [data-slot="rail"]')
            if simplified:
                # Simplified nav: rail button navigates directly to section and renders [data-slot="section-tabs"]
                deadline = time.monotonic() + 10.0
                while time.monotonic() < deadline:
                    ready = self._driver.execute_script(
                        """
                        const short = arguments[0];
                        const btn = Array.from(document.querySelectorAll('nav[aria-label="Main"] [data-slot="rail"] button[data-section]'))
                          .find((b) => (b.innerText || b.getAttribute('aria-label') || '').trim() === short);
                        const tabs = document.querySelector('[data-slot="section-tabs"]');
                        return Boolean(btn && btn.getAttribute('aria-current') === 'true' && tabs && tabs.offsetParent !== null);
                        """,
                        short,
                    )
                    if ready:
                        break
                    time.sleep(0.1)
                tabs = self._wait_for_css('[data-slot="section-tabs"]', timeout=10.0)
                direct_links = self._driver.execute_script(
                    """
                    const tabs = arguments[0];
                    return Array.from(tabs.querySelectorAll('a[href]'))
                      .filter((a) => a.offsetParent !== null)
                      .map((a) => ({
                        label: (a.innerText || a.textContent || '').trim(),
                        href: a.getAttribute('href') || ''
                      }));
                    """,
                    tabs,
                )
                links.extend(direct_links)
                # Also open each visible dropdown group button inside section-tabs to collect its menu links
                dropdown_labels = self._driver.execute_script(
                    """
                    const tabs = arguments[0];
                    return Array.from(tabs.querySelectorAll('button[aria-haspopup="menu"]'))
                      .filter((b) => b.offsetParent !== null)
                      .map((b) => (b.innerText || b.getAttribute('aria-label') || '').trim())
                      .filter(Boolean);
                    """,
                    tabs,
                )
                for grp in dropdown_labels:
                    self.click_role_element("button", name=grp, exact=True, within='[data-slot="section-tabs"]')
                    self.verify_role_element_visible("menu", timeout=10.0)
                    grp_links = self._driver.execute_script(
                        """
                        const menu = document.querySelector('[role="menu"]');
                        if (!menu) return [];
                        return Array.from(menu.querySelectorAll('a[href]')).map((a) => ({
                          label: (a.innerText || a.textContent || '').trim(),
                          href: a.getAttribute('href') || ''
                        }));
                        """
                    )
                    links.extend(grp_links)
                    self.press_key_combo("Escape")
                    time.sleep(0.1)
            else:
                flyout = self._wait_for_css('[data-slot="nav-flyout"]', timeout=10.0)
                # Expand every closed group disclosure in the flyout one by one
                self.expand_all_disclosure_groups('[data-slot="nav-flyout"]', timeout=10.0)
                found = self._driver.execute_script(
                    """
                    const flyout = arguments[0];
                    return Array.from(flyout.querySelectorAll('a[href]')).map((a) => ({
                      label: (a.innerText || a.textContent || '').trim(),
                      href: a.getAttribute('href') || ''
                    }));
                    """,
                    flyout,
                )
                links.extend(found)
                self.press_key_combo("Escape")
                time.sleep(0.1)

        # Account menu help links
        self.click_role_element("button", name="/^Account menu/")
        self.verify_role_element_visible("menu", timeout=10.0)
        menu_links = self._driver.execute_script(
            """
            const menu = document.querySelector('[role="menu"]');
            if (!menu) return [];
            return Array.from(menu.querySelectorAll('[role="menuitem"][href], a[role="menuitem"][href]')).map((a) => ({
              label: (a.innerText || a.textContent || '').trim(),
              href: a.getAttribute('href') || ''
            }));
            """
        )
        links.extend(menu_links)
        self.press_key_combo("Escape")
        return links

    def _collect_sheet_links_current_app(self) -> list[dict[str, str]]:
        sheet = '[data-slot="nav-sheet"]'
        sections = r"/^Menu, [0-9]+ sections$/"
        groups = r"/menu, [0-9]+ groups?$/"
        pages = r"/, [0-9]+ pages?$/"

        def list_at(level):
            return self.wait_for_role_element("list", name=level, within=sheet)

        def links_in(scope):
            return self._driver.execute_script(
                "return Array.from(arguments[0].querySelectorAll('a[href]'), "
                "a => ({label: a.innerText.trim(), href: a.getAttribute('href')}));", scope
            )

        def rows(level):
            labels = self._driver.execute_script(
                "return Array.from(arguments[0].querySelectorAll('button'), "
                "b => b.querySelector('span')?.innerText.trim());", list_at(level)
            )
            if not labels or not all(labels):
                raise AssertionError(f"Empty or unnamed rows in phone menu {level}: {labels}")
            return labels

        def drill(level, index, label):
            self.click_role_element("button", within=list_at(level), index=index)
            try:
                self.wait_for_role_element("heading", name=label, exact=True, within=sheet, timeout=5.0)
            except AssertionError:
                # A tap during the sheet's slide can be lost (seen on live): tap the row once more if it is still there.
                if self.count_role_elements("list", name=level, within=sheet):
                    self.click_role_element("button", within=list_at(level), index=index)
                self.wait_for_role_element("heading", name=label, exact=True, within=sheet)

        self.click_role_element("button", name="More", exact=True, within='nav[aria-label="Main"]')
        self.wait_for_role_element("dialog", name="Menu", exact=True)
        help_region = self.wait_for_role_element("region", name="Help and settings", within=sheet)
        links = links_in(help_region)
        for index, section in enumerate(rows(sections)):
            drill(sections, index, section)
            if self.count_role_elements("list", name=groups, within=sheet):
                for overview in self._query_role("list", name=r"/ overview, [0-9]+ pages?$/", within=sheet):
                    links.extend(links_in(overview))
                for group_index, group in enumerate(rows(groups)):
                    drill(groups, group_index, group)
                    page_list = list_at(pages)
                    self.wait_for_role_element("link", within=page_list)
                    links.extend(links_in(page_list))
                    self.click_role_element("button", name=f"Back to {section}", exact=True, within=sheet)
                    list_at(groups)
            else:
                links.extend(links_in(list_at(pages)))
            self.click_role_element("button", name="Back to all sections", exact=True, within=sheet)
            list_at(sections)
        self.press_key_combo("Escape")
        self.verify_role_element_hidden("dialog", name="Menu", exact=True)
        return links

    def _wait_for_css(self, selector: str, timeout: float = 15.0) -> Any:
        deadline = time.monotonic() + float(timeout)
        while time.monotonic() < deadline:
            el = self._driver.execute_script(
                "const el = document.querySelector(arguments[0]); return el && el.offsetParent !== null ? el : null;",
                selector,
            )
            if el is not None:
                return el
            time.sleep(0.15)
        raise AssertionError(f"Element matching '{selector}' not visible within {timeout}s")

    @keyword("Collect Desktop Nav Links")
    def collect_desktop_nav_links(
        self,
        app_base_url: str,
        only_apps: list[str] | None = None,
        use_cache: bool = False,
    ) -> list[dict[str, str]]:
        """Collects unique internal desktop nav links across every app in the switcher (port of navlinks-walk.ts)."""
        return self._collect_nav_links(app_base_url, only_apps, use_cache, phone=False)

    def _collect_nav_links(self, app_base_url, only_apps=None, use_cache=False, *, phone):
        collect = self._collect_sheet_links_current_app if phone else self._collect_rail_links_current_app
        base = app_base_url.rstrip("/")
        if use_cache and not only_apps and base in self._nav_links_cache:
            return [dict(item) for item in self._nav_links_cache[base]]

        apps: list[str | None] = [None]
        switcher = self._driver.execute_script(
            "return document.querySelector('header [data-slot=\"app-switcher\"], [role=\"banner\"] [data-slot=\"app-switcher\"]');"
        )
        if switcher is not None:
            switcher.click()
            self._wait_for_css('[data-slot="app-switcher-item"]', timeout=10.0)
            apps = self._driver.execute_script(
                "return Array.from(document.querySelectorAll('[data-slot=\"app-switcher-item\"]')).map((i) => i.getAttribute('data-app'));"
            )
            self.press_key_combo("Escape")
            time.sleep(0.1)

        if only_apps:
            for req in only_apps:
                if req not in apps:
                    raise AssertionError(f"Expected app '{req}' in switcher apps {apps}")
            apps = list(only_apps)

        seen: set[str] = set()
        unique_links: list[dict[str, str]] = []
        for app in apps:
            if app:
                self._driver.get(f"{base}/protected/apps/{app}")
                self.wait_for_app_shell(timeout=30.0)
                self.wait_for_url_pattern(r"/protected/(today|future-ops|itemeyes|war-reserve)", timeout=20.0)
            for item in collect():
                href = item.get("href", "")
                if not href or "/docs/" in href or href.startswith("/login/") or re.match(r"^https?://", href):
                    continue
                if href not in seen:
                    seen.add(href)
                    item["area"] = _area_of(href)
                    unique_links.append(item)
        if use_cache and not only_apps:
            self._nav_links_cache[base] = [dict(item) for item in unique_links]
        return unique_links

    @keyword("Walk Desktop Nav Area")
    def walk_desktop_nav_area(
        self,
        area: str,
        app_base_url: str,
        expected_total: int = 0,
        max_links: int = 0,
        use_cache: bool = False,
    ) -> dict[str, Any]:
        """Collects desktop nav links, checks total count (when expected_total > 0), and walks every link in area."""
        self.install_runtime_error_monitors()
        links = self.collect_desktop_nav_links(app_base_url, use_cache=use_cache)
        return self._walk_nav_area(area, app_base_url, links, expected_total, max_links)

    @keyword("Walk Phone Nav Area")
    def walk_phone_nav_area(self, area: str, app_base_url: str, expected_total: int) -> dict[str, Any]:
        self.install_runtime_error_monitors()
        links = self._collect_nav_links(app_base_url, phone=True)
        return self._walk_nav_area(area, app_base_url, links, expected_total)

    def _walk_nav_area(self, area, app_base_url, all_links, expected_total, max_links=0):
        if int(expected_total) > 0 and len(all_links) != int(expected_total):
            raise AssertionError(
                f"Expected {expected_total} unique nav links, collected {len(all_links)}"
            )
        in_area = [lnk for lnk in all_links if lnk["area"] == area]
        if not in_area:
            raise AssertionError(f"No nav links found for area '{area}' (total collected={len(all_links)})")
        if int(max_links) > 0:
            in_area = in_area[: int(max_links)]

        origin = re.match(r"^(https?://[^/]+)", app_base_url).group(1)  # type: ignore[union-attr]
        problems: list[str] = []
        visited = 0
        for lnk in in_area:
            label = lnk["label"]
            href = lnk["href"]
            current = f"{label} -> {href}"
            if not href.startswith("/sgen-tcp/protected/"):
                problems.append(f"{current}: unexpected href")
                continue
            self._driver.get(f"{origin}{href}")
            self.wait_for_loader_dismissed(timeout=30.0)
            # Check shell vs error boundary
            outcome = self._wait_for_settle_shell_or_boundary(timeout=20.0)
            if outcome == "error-boundary":
                h1 = self._driver.execute_script(
                    "const h = document.querySelector('h1'); return h ? h.innerText : '';"
                )
                problems.append(f'{current}: error boundary "{h1}"')
                continue
            if outcome == "timeout":
                problems.append(f"{current}: shell did not render")
                continue
            has_404 = self._driver.execute_script(
                "const m = document.querySelector('main'); return Boolean(m && m.innerText.includes(arguments[0]));",
                NOT_FOUND_TEXT,
            )
            if has_404:
                problems.append(f"{current}: 404 page")
            for err in self.get_runtime_errors(ignore_legacy_noise=True):
                problems.append(f"{current}: {err}")
            visited += 1

        if problems:
            deduped = list(dict.fromkeys(problems))
            raise AssertionError(
                f"Nav walk ({area}) found {len(deduped)} broken link(s) across {visited} visited:\n"
                + "\n".join(deduped)
            )
        logger.info(f"Nav walk ({area}): {visited}/{len(in_area)} links clean (total nav={len(all_links)})")
        return {"area": area, "visited": visited, "in_area": len(in_area), "total": len(all_links)}

    def _wait_for_settle_shell_or_boundary(self, timeout: float = 20.0) -> str:
        deadline = time.monotonic() + float(timeout)
        while time.monotonic() < deadline:
            state = self._driver.execute_script(
                """
                const hasBanner = Boolean(document.querySelector('header, [role="banner"]'));
                const hasMain = Boolean(document.querySelector('main#main-content, main'));
                if (hasBanner && hasMain) return 'shell';
                const body = document.body ? document.body.innerText : '';
                if (/something went wrong|unexpected error/i.test(body)) return 'error-boundary';
                return 'loading';
                """
            )
            if state in ("shell", "error-boundary"):
                time.sleep(0.25)
                return state
            time.sleep(0.15)
        return "timeout"

    @keyword("Verify Admin Only Desktop Nav Links")
    def verify_admin_only_desktop_nav_links(self, app_base_url: str) -> None:
        """Port of checkAdminOnlyNavLinks in navlinks-walk.ts for desktop System Support user."""
        links = self.collect_desktop_nav_links(app_base_url, only_apps=["admin"])
        self._verify_admin_pages(app_base_url, links)

    @keyword("Verify Admin Only Phone Nav Links")
    def verify_admin_only_phone_nav_links(self, app_base_url: str) -> None:
        links = self._collect_nav_links(app_base_url, only_apps=["admin"], phone=True)
        self._verify_admin_pages(app_base_url, links)

    def _verify_admin_pages(self, app_base_url, links):
        hrefs = {lnk["href"] for lnk in links}
        origin = re.match(r"^(https?://[^/]+)", app_base_url).group(1)  # type: ignore[union-attr]
        for item in ADMIN_ONLY_NAV_LINKS:
            href = item["href"]
            heading = item["heading"]
            if href not in hrefs:
                raise AssertionError(f"Expected admin-only link '{heading}' ({href}) in Admin navigation; got {sorted(hrefs)}")
            self._driver.get(f"{origin}{href}")
            self.wait_for_app_shell(timeout=30.0)
            self.verify_role_element_visible("heading", name=heading, level=1, within="main", timeout=15.0)
            self.verify_element_does_not_contain_text("main", NOT_FOUND_TEXT, timeout=5.0)
            alerts = self.count_role_elements("alert", within="main")
            if alerts > 0:
                raise AssertionError(f"Unexpected alert in main on admin page '{heading}' ({href})")

    # ------------------------------------------------------------------
    # Map Canvas Helpers (map.spec.ts)
    # ------------------------------------------------------------------

    @keyword("Verify Map Canvas Rendered")
    def verify_map_canvas_rendered(
        self,
        min_width: int = 200,
        min_height: int = 100,
        timeout: float = 30.0,
        surface_selector: str = '[data-slot="gladm-map-surface"], canvas.maplibregl-canvas, canvas',
    ) -> dict[str, Any]:
        """Verifies a MapLibre surface/canvas is visible with non-collapsed dimensions."""
        deadline = time.monotonic() + float(timeout)
        last_box = None
        while time.monotonic() < deadline:
            box = self._driver.execute_script(
                """
                const el = document.querySelector(arguments[0]);
                if (!el) return null;
                const r = el.getBoundingClientRect();
                const canvas = el.tagName === 'CANVAS' ? el : el.querySelector('canvas');
                return {
                  width: r.width,
                  height: r.height,
                  hasCanvas: Boolean(canvas),
                  canvasW: canvas ? canvas.width : 0,
                  canvasH: canvas ? canvas.height : 0,
                };
                """,
                surface_selector,
            )
            last_box = box
            if (
                box
                and box["width"] >= int(min_width)
                and box["height"] >= int(min_height)
                and box["hasCanvas"]
                and box["canvasW"] > 0
                and box["canvasH"] > 0
            ):
                return box
            time.sleep(0.25)
        raise AssertionError(
            f"Map surface ({surface_selector}) did not reach {min_width}x{min_height}px with canvas within {timeout}s (last={last_box})"
        )

    @keyword("Build Solid PNG Base64")
    def build_solid_png_base64(self, r: int = 255, g: int = 0, b: int = 255, size: int = 256) -> str:
        """Returns base64-encoded solid RGB PNG (e.g. magenta tile for map.spec.ts)."""
        import base64

        return base64.b64encode(_build_solid_png((int(r), int(g), int(b)), size=int(size))).decode("ascii")
