"""Find and close GLADM pop-ups in one browser call.

The pop-up checks used to call Wait Until Element Is Visible once per pop-up. When a pop-up
was absent, each check waited for the implicit wait (5s) instead of its own short timeout
and took a failure screenshot. Here every check runs inside the page: no Selenium lookup
fails, so nothing waits on the implicit wait and no screenshot is taken.
"""

import time

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn
from robot.utils import timestr_to_secs
from selenium.common.exceptions import WebDriverException

_VISIBLE = (
    "const visible = el => !!el && el.isConnected && el.getClientRects().length > 0"
    " && getComputedStyle(el).visibility !== 'hidden';"
)

_CLICK_FIRST_VISIBLE = _VISIBLE + r"""
const [xpaths, waitMs, goneMs, done] = arguments;
const find = () => {
  for (const xp of xpaths) {
    const r = document.evaluate(xp, document, null, XPathResult.ORDERED_NODE_SNAPSHOT_TYPE, null);
    for (let i = 0; i < r.snapshotLength; i++) {
      if (visible(r.snapshotItem(i))) return r.snapshotItem(i);
    }
  }
  return null;
};
const start = Date.now();
(function poll() {
  const el = find();
  if (el) {
    const label = (el.textContent || '').trim() || el.getAttribute('aria-label') || el.tagName;
    el.click();
    const clicked = Date.now();
    (function gone() {
      if (!visible(el) || Date.now() - clicked >= goneMs) return done(label);
      setTimeout(gone, 100);
    })();
    return;
  }
  if (Date.now() - start >= waitMs) return done(null);
  setTimeout(poll, 100);
})();
"""

_ANY_VISIBLE = _VISIBLE + r"""
const [kind, query] = arguments;
if (kind === 'css') return [...document.querySelectorAll(query)].some(visible);
const r = document.evaluate(query, document, null, XPathResult.ORDERED_NODE_SNAPSHOT_TYPE, null);
for (let i = 0; i < r.snapshotLength; i++) if (visible(r.snapshotItem(i))) return true;
return false;
"""


def _xpath(locator: str) -> str:
    for prefix in ("xpath:", "xpath="):
        if locator.startswith(prefix):
            return locator[len(prefix):].strip()
    if locator.startswith(("/", "(")):
        return locator
    raise ValueError(f"Only XPath locators are supported, got: {locator}")


@library(scope="GLOBAL")
class Popups:

    @property
    def _driver(self):
        return BuiltIn().get_library_instance("SeleniumLibrary").driver

    @keyword("Click First Visible Popup Button")
    def click_first_visible_popup_button(self, *locators: str, wait: str = "0s", gone_timeout: str = "3s"):
        """Clicks the first visible element matching ``locators`` (XPath, in priority order).

        Waits up to ``wait`` for one to appear, then up to ``gone_timeout`` for the clicked
        element to disappear. Returns the clicked element's text, or ``None`` when none showed.
        """
        wait_ms = int(timestr_to_secs(wait) * 1000)
        gone_ms = int(timestr_to_secs(gone_timeout) * 1000)
        label = self._driver.execute_async_script(
            _CLICK_FIRST_VISIBLE, [_xpath(loc) for loc in locators], wait_ms, gone_ms
        )
        if label:
            logger.info(f"Closed pop-up with '{label}'.")
        return label

    @keyword("Any Element Is Visible")
    def any_element_is_visible(self, locator: str) -> bool:
        """Returns at once whether any element matching ``locator`` is visible.

        ``locator`` is ``css:...``, ``xpath:...``, ``id:...`` or a bare CSS selector. Unlike Get Element Count
        or Element Should Be Visible, it never waits on the implicit wait.
        """
        if locator.startswith(("xpath:", "xpath=")) or locator.startswith(("/", "(")):
            return bool(self._driver.execute_script(_ANY_VISIBLE, "xpath", _xpath(locator)))
        for prefix in ("id:", "id="):
            if locator.startswith(prefix):
                element_id = locator[len(prefix):].strip().replace("\\", "\\\\").replace('"', '\\"')
                locator = f'[id="{element_id}"]'
        for prefix in ("css:", "css="):
            if locator.startswith(prefix):
                locator = locator[len(prefix):].strip()
        return bool(self._driver.execute_script(_ANY_VISIBLE, "css", locator))

    @keyword("Wait For First Visible Element")
    def wait_for_first_visible_element(self, *locators: str, timeout: str = "15s"):
        """Waits up to ``timeout`` for any of ``locators`` to be visible, checking inside the page.

        Returns the first locator that is visible, or ``None`` when none showed in time. It never
        fails, so a page that does not appear leaves no failure row or screenshot in the log.
        """
        deadline = time.monotonic() + timestr_to_secs(timeout)
        while True:
            for locator in locators:
                try:
                    if self.any_element_is_visible(locator):
                        return locator
                except WebDriverException:
                    pass  # the page is still navigating; check again
            if time.monotonic() >= deadline:
                return None
            time.sleep(0.2)
