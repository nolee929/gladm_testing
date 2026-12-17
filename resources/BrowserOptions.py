"""Options for the browsers other than Chrome (WP-18 step 10): Edge (Chromium, the same switches as Chrome) and
Firefox (WebDriver BiDi on, so E2EHelper's init scripts, viewport and time zone work there). Chrome's own options stay
in common.resource's Open Test Browser, unchanged.

The browsers and drivers come from Selenium Manager (~/.cache/selenium), as Chrome's do.
"""
from __future__ import annotations

from robot.api.deco import keyword, library
from selenium import webdriver

FIREFOX = ("firefox", "ff", "headlessfirefox", "gecko")
EDGE = ("edge", "msedge", "microsoftedge", "headlessedge")


@library(scope="GLOBAL")
class BrowserOptions:
    @keyword("Is Other Browser")
    def is_other(self, browser: str) -> bool:
        return str(browser).lower().replace(" ", "") in FIREFOX + EDGE

    @keyword("Browser Name For Selenium")
    def selenium_name(self, browser: str) -> str:
        return "firefox" if str(browser).lower().replace(" ", "") in FIREFOX else "edge"

    @keyword("Browser Options For")
    def options_for(self, browser: str, headless: bool, ignore_cert_errors: bool, proxy: str = "",
                    window_size: str = "1920,1080"):
        name = str(browser).lower().replace(" ", "")
        width, height = (int(v) for v in str(window_size).split(","))
        if name in FIREFOX:
            options = webdriver.FirefoxOptions()
            if headless:
                options.add_argument("-headless")
            options.add_argument(f"--width={width}")
            options.add_argument(f"--height={height}")
            options.accept_insecure_certs = bool(ignore_cert_errors)
            options.enable_bidi = True
            # No first-run pages or telemetry prompts in a test profile.
            options.set_preference("browser.shell.checkDefaultBrowser", False)
            options.set_preference("datareporting.policy.dataSubmissionEnabled", False)
            options.set_preference("browser.download.folderList", 2)
            if proxy:
                host, _, port = proxy.replace("http://", "").replace("https://", "").partition(":")
                options.set_preference("network.proxy.type", 1)
                for kind in ("http", "ssl"):
                    options.set_preference(f"network.proxy.{kind}", host)
                    options.set_preference(f"network.proxy.{kind}_port", int(port or 80))
            return options
        if name in EDGE:
            options = webdriver.EdgeOptions()
            if headless:
                options.add_argument("--headless=new")
            for arg in ("--no-sandbox", "--disable-dev-shm-usage", "--enable-unsafe-swiftshader",
                        f"--window-size={width},{height}"):
                options.add_argument(arg)
            if ignore_cert_errors:
                options.add_argument("--ignore-certificate-errors")
            if proxy:
                options.add_argument(f"--proxy-server={proxy}")
            return options
        raise ValueError(f"No options here for browser {browser!r} (Chrome's are in Open Test Browser).")
