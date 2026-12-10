"""Read GLADM credentials without logging the password.

Robot Framework logs keyword arguments, return values and FOR loop variables,
and Selenium logs the body of every request at DEBUG level, so a password that
passes through Robot variables or a plain Input Password ends up in output.xml
and log.html. Here the password stays inside Python: it is read from its file
and typed into the field directly, with Selenium's request logging switched off
while it is typed.

Two sources:
- the live site: USERNAME and PASSWORD in the plugin's .env file;
- the local stack (TARGET:local): by default the LOCAL_PASSWORD_<ACCOUNT>
  lines in .env, copied there by import-local-accounts (below) from the demo
  accounts file the gladm/seed stack writes, demo/.secrets/accounts.txt (one
  "username password role" per line); with LOCAL_PASSWORD_SOURCE:accounts,
  that accounts file directly.

Import the demo accounts into .env (keeps every other line of the file):

    python3 resources/EnvCredentials.py import-local-accounts [--accounts PATH] [--env-file PATH]
"""

import argparse
import datetime
import logging
import os
import re
import sys
from pathlib import Path

try:
    from robot.api.deco import keyword, library
    from robot.libraries.BuiltIn import BuiltIn
except ImportError:  # run as a command (import-local-accounts) by a Python without Robot Framework
    def keyword(*_args, **_kwargs):
        return lambda func: func

    library = keyword
    BuiltIn = None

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


def _read_accounts(path: str) -> dict:
    accounts_file = Path(path)
    if not accounts_file.is_file():
        raise AssertionError(
            f"The local stack's accounts file was not found at {path}. Start the stack with "
            "dev/gladm-dev.sh up in the gladm/seed checkout, or point GLADM_SEED_DIR at that checkout."
        )
    accounts = {}
    for line in accounts_file.read_text(encoding="utf-8-sig").splitlines():
        fields = line.split()
        if len(fields) < 2 or fields[0].startswith("#") or fields[0] == "username":
            continue
        accounts[fields[0]] = fields[1]
    return accounts


_BLOCK_START = "# >>> GLADM local stack demo accounts"
_BLOCK_END = "# <<< GLADM local stack demo accounts <<<"


def _env_key(username: str) -> str:
    """demo.all -> LOCAL_PASSWORD_DEMO_ALL"""
    return "LOCAL_PASSWORD_" + re.sub(r"[^A-Za-z0-9]", "_", username).upper()


def _local_password(username: str, source: str, accounts_file: str, env_file: str) -> str:
    if source == "accounts":
        password = _read_accounts(accounts_file).get(username)
        if not password:
            raise AssertionError(
                f"{username} is not in {accounts_file}. The seed makes logins only for the roles it knows; for the "
                "others (demo.tester, demo.supplyofficer...) run scripts/add_role_logins.sh <ROLE> and use "
                "the default LOCAL_PASSWORD_SOURCE:env, since their passwords are kept in .env only."
            )
        return password
    if source == "env":
        if not Path(env_file).is_file():
            raise AssertionError(
                f"{env_file} was not found. Import the demo accounts with: "
                "python3 resources/EnvCredentials.py import-local-accounts"
            )
        password = _read_env(env_file).get(_env_key(username))
        if not password:
            raise AssertionError(
                f"{_env_key(username)} is missing in {env_file}. Import the seeded demo accounts with: "
                "python3 resources/EnvCredentials.py import-local-accounts. A login the seed does not make "
                "(demo.tester, demo.supplyofficer...) comes from: scripts/add_role_logins.sh <ROLE> (no Docker; on "
                "Windows run tasks/add_role_logins.robot), or python3 scripts/add_local_role_accounts.py "
                f"--env-file {env_file}"
            )
        return password
    raise AssertionError(f"LOCAL_PASSWORD_SOURCE must be accounts or env, not {source!r}.")


def import_local_accounts(accounts_file: str, env_file: str) -> list:
    """Writes every demo.* account's password from ``accounts_file`` into ``env_file`` as LOCAL_PASSWORD_<ACCOUNT>.

    The lines go in one marked block that a later import replaces; every other line of the file (the live
    USERNAME and PASSWORD included) is kept. The file is made readable by its owner only. Returns the usernames.
    """
    # demo.* only: the file also holds the Keycloak master-realm admin, which is not a GLADM sign-in.
    accounts = {user: pw for user, pw in _read_accounts(accounts_file).items() if user.startswith("demo.")}
    if not accounts:
        raise AssertionError(f"No demo.* accounts found in {accounts_file}.")
    env_path = Path(env_file)
    kept = []
    if env_path.is_file():
        inside = False
        for line in env_path.read_text(encoding="utf-8-sig").splitlines():
            if line.startswith(_BLOCK_START):
                inside = True
            elif line.startswith(_BLOCK_END):
                inside = False
            elif not inside:
                kept.append(line)
        while kept and not kept[-1].strip():
            kept.pop()
    stamp = datetime.date.today().isoformat()
    block = [
        f"{_BLOCK_START} (imported {stamp} from {accounts_file}) >>>",
        "# Used with --variable TARGET:local (the default LOCAL_PASSWORD_SOURCE:env). Import again after the stack's",
        "# passwords change (ROTATE=1, or dev/gladm-dev.sh clean then up): this copy is not updated by itself.",
    ]
    block += [f"{_env_key(user)}={password}" for user, password in accounts.items()]
    block.append(_BLOCK_END)
    text = "\n".join(kept + ([""] if kept else []) + block) + "\n"
    env_path.parent.mkdir(parents=True, exist_ok=True)
    fd = os.open(env_path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as handle:
        handle.write(text)
    os.chmod(env_path, 0o600)
    return list(accounts)


def _type_secret(locator: str, secret: str):
    element = BuiltIn().get_library_instance("SeleniumLibrary").find_element(locator)
    loggers = [logging.getLogger(name) for name in _SELENIUM_LOGGERS]
    levels = [log.level for log in loggers]
    try:
        for log in loggers:
            log.setLevel(logging.WARNING)
        element.clear()
        element.send_keys(secret)
    finally:
        for log, level in zip(loggers, levels):
            log.setLevel(level)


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
        _type_secret(locator, password)

    @keyword("Local Account Should Exist")
    def local_account_should_exist(self, username: str, source: str, accounts_file: str, env_file: str):
        """Fails unless ``username`` has a password in ``source`` (``accounts`` or ``env``). Never returns it."""
        _local_password(username, source, accounts_file, env_file)

    @keyword("Input Local Account Password")
    def input_local_account_password(self, locator: str, username: str, source: str, accounts_file: str,
                                     env_file: str):
        """Types ``username``'s password from ``source`` into the field at ``locator``. Nothing logs it."""
        _type_secret(locator, _local_password(username, source, accounts_file, env_file))


def _default_accounts_file() -> str:
    seed = os.environ.get("GLADM_SEED_DIR") or str(Path.home() / "gladm" / "seed")
    return str(Path(seed) / "demo" / ".secrets" / "accounts.txt")


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description="GLADM test credentials helper.")
    sub = parser.add_subparsers(dest="command", required=True)
    imp = sub.add_parser(
        "import-local-accounts",
        help="Copy the local stack's demo usernames and passwords into a .env file.",
    )
    imp.add_argument("--accounts", default=_default_accounts_file(),
                     help="the seed's accounts file (default: $GLADM_SEED_DIR or ~/gladm/seed, demo/.secrets/accounts.txt)")
    imp.add_argument("--env-file", default=str(Path(__file__).resolve().parent.parent / ".env"),
                     help="the .env file to write (default: this plugin's .env)")
    args = parser.parse_args(argv)
    try:
        users = import_local_accounts(args.accounts, args.env_file)
    except AssertionError as error:
        print(f"error: {error}", file=sys.stderr)
        return 1
    print(f"Imported {len(users)} demo account(s) into {args.env_file}: {', '.join(users)}")
    print("Run with --variable TARGET:local to sign in with them.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
