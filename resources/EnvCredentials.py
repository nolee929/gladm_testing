"""Read GLADM credentials from the local .env file without logging the password.

Robot Framework logs keyword arguments, return values and FOR loop variables,
and Selenium logs the body of every request at DEBUG level, so a password that
passes through Robot variables or a plain Input Password ends up in output.xml
and log.html. Here the password stays inside Python: it is read from .env and
typed into the field directly, with Selenium's request logging switched off
while it is typed.
"""

import logging
from pathlib import Path

from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn

_SELENIUM_LOGGERS = ("selenium.webdriver.remote.remote_connection", "urllib3.connectionpool")


def _read_env(path: str) -> dict:
    env_file = Path(path)
    if not env_file.is_file():
        raise AssertionError("Please create a .env file with USERNAME and PASSWORD.")
    values = {}
    for line in env_file.read_text(encoding="utf-8-sig").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key.strip()] = value.strip()
    return values


@library(scope="GLOBAL")
class EnvCredentials:

    @keyword("Load Credentials From Env File")
    def load_credentials_from_env_file(self, path: str):
        """Returns USERNAME and the optional OTP from ``path``. Checks that PASSWORD is set, but never returns it."""
        values = _read_env(path)
        if not values.get("USERNAME"):
            raise AssertionError("USERNAME is missing in .env")
        if not values.get("PASSWORD"):
            raise AssertionError("PASSWORD is missing in .env")
        return values["USERNAME"], values.get("OTP", "")

    @keyword("Input Password From Env File")
    def input_password_from_env_file(self, locator: str, path: str):
        """Types PASSWORD from ``path`` into the field at ``locator``. Nothing logs the password."""
        password = _read_env(path).get("PASSWORD")
        if not password:
            raise AssertionError("PASSWORD is missing in .env")
        element = BuiltIn().get_library_instance("SeleniumLibrary").find_element(locator)
        loggers = [logging.getLogger(name) for name in _SELENIUM_LOGGERS]
        levels = [log.level for log in loggers]
        try:
            for log in loggers:
                log.setLevel(logging.WARNING)
            element.clear()
            element.send_keys(password)
        finally:
            for log, level in zip(loggers, levels):
                log.setLevel(level)
