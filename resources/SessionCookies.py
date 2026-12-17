"""Save and restore the GLADM login session across Selenium browsers.

After one interactive sign-in, the session cookies are written to a local file.
Each new browser loads them back, so a test run needs only one OTP for as long
as the server keeps the session alive. Nothing is proxied or kept alive here:
the site's own sign-out and idle timeout still apply.
"""

import json
import os
import time
from urllib.parse import urlparse

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn

_ALLOWED_KEYS = ("name", "value", "path", "domain", "secure", "httpOnly", "expiry", "sameSite")


@library(scope="GLOBAL")
class SessionCookies:

    @property
    def _driver(self):
        return BuiltIn().get_library_instance("SeleniumLibrary").driver

    @keyword("Save Session Cookies")
    def save_session_cookies(self, path: str) -> int:
        """Writes the current browser's cookies, with all attributes, to ``path`` (mode 0600)."""
        cookies = self._driver.get_cookies()
        os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
        fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w") as handle:
            json.dump({"saved_at": int(time.time()), "cookies": cookies}, handle, indent=2)
        os.chmod(path, 0o600)
        logger.info(f"Saved {len(cookies)} session cookie(s).")
        return len(cookies)

    @keyword("Restore Session Cookies")
    def restore_session_cookies(self, path: str, origin_url: str) -> int:
        """Opens ``origin_url`` and adds the saved cookies that belong to its host.

        Returns the number of cookies added. Returns 0 when the file is missing,
        unreadable, in an old format, or holds only expired cookies.
        """
        try:
            with open(path) as handle:
                saved = json.load(handle).get("cookies")
        except (OSError, ValueError):
            return 0
        if not isinstance(saved, list):
            logger.info("Saved session uses an older format without cookie attributes; signing in again.")
            return 0

        host = urlparse(origin_url).hostname or ""
        now = time.time()
        usable = []
        for cookie in saved:
            if not isinstance(cookie, dict) or not cookie.get("name"):
                continue
            domain = (cookie.get("domain") or "").lstrip(".")
            if domain and not (host == domain or host.endswith("." + domain)):
                continue
            expiry = cookie.get("expiry")
            if expiry is not None and expiry <= now:
                continue
            usable.append(cookie)
        if not usable:
            return 0

        self._driver.get(origin_url)
        added = 0
        for cookie in usable:
            entry = {k: cookie[k] for k in _ALLOWED_KEYS if k in cookie}
            # Host-only cookies (including every __Host- cookie) must not carry a domain.
            if not str(entry.get("domain", "")).startswith("."):
                entry.pop("domain", None)
            if "expiry" in entry:
                entry["expiry"] = int(entry["expiry"])
            try:
                self._driver.add_cookie(entry)
                added += 1
            except Exception as error:  # one bad cookie should not block the rest
                logger.debug(f"Skipped cookie {entry.get('name')}: {error}")
        logger.info(f"Restored {added} of {len(usable)} saved session cookie(s).")
        return added

    @keyword("Clear All Browser Cookies")
    def clear_all_browser_cookies(self):
        """Deletes every cookie in the browser, whatever its path or domain (Chrome DevTools).

        Delete All Cookies only removes the cookies visible at the current URL, so Keycloak's sign-in cookies
        (path /vitl-keycloak/realms/...) survive it and sign the old account straight back in.
        """
        driver = self._driver
        name = str((driver.capabilities or {}).get("browserName", "")).lower()
        if name in ("chrome", "chromium", "msedge", "microsoftedge", "edge", "headless chrome"):
            driver.execute_cdp_cmd("Network.clearBrowserCookies", {})
            return
        # Firefox (WP-18 step 10): WebDriver BiDi deletes every cookie, of any domain or path.
        try:
            driver.storage.delete_cookies()
        except Exception:  # noqa: BLE001 - no BiDi: this page's cookies only
            driver.delete_all_cookies()
