#!/usr/bin/env python3
"""Adds a demo login on the local GLADM stack for every role that has none, and puts their passwords in .env.

The seed makes one ``demo.<role>`` login per role it knows; GLADM has since gained roles the seed does not list
(TESTER, SUPPLYOFFICER, TAG_MMCC...). This script reads every role from the stack's own roles table and, for each
role without a ``demo.<slug>`` login, creates one in the stack's Keycloak shaped like the seed's (realm roles
tcp-users and gladm-2fa-exempt, home unit 1st DSB GDC):

- groups: the role plus GENERALUSER, the base role every seeded role login has; the narrow service-login roles
  (SITEANNOUNCER, SCENARIOLOADER, FEEDBACKRESPONDER, which GLADM defines without GENERALUSER) get their role alone;
- a random password, written to this plugin's .env as LOCAL_PASSWORD_DEMO_<SLUG> in its own marked block (the
  demo-account import keeps it), so tests sign in with ``Sign In To GLADM As    demo.<slug>``.

Local stack only (it talks to the gladm-dev containers with ``docker exec``, so it runs wherever ``docker ps`` lists
them: in WSL or Linux, or from Windows when the stack runs in Docker Desktop). Safe to re-run: existing logins are kept, and one whose
password is missing from .env gets a new one. Run it again after ``dev/gladm-dev.sh clean`` (which rebuilds
Keycloak); ``reset-db`` keeps the logins.

    python3 scripts/add_local_role_accounts.py [--seed ~/gladm/seed] [--env-file .env] [--dry-run]
"""

from __future__ import annotations

import argparse
import json
import os
import re
import secrets
import subprocess
import sys
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "resources"))
from EnvCredentials import _env_key  # noqa: E402

KC = "gladm-dev-keycloak"
DB = "gladm-dev-db"
KCADM = "/opt/keycloak/bin/kcadm.sh"
CONFIG = "/tmp/taf-kcadm.config"
REALM = "vitl"
HOME_UNIT = "900000025"  # Group Distribution Company, 1st DSB (demo.dispatcher's)
RETIRED = {"SYSTEMOVERRIDE"}  # server V749; the seed dropped demo.systemoverride on purpose
SERVICE_ONLY = {"SITEANNOUNCER", "SCENARIOLOADER", "FEEDBACKRESPONDER"}
BASE_ROLE = "GENERALUSER"
REALM_ROLES = ["tcp-users", "gladm-2fa-exempt"]
BLOCK_START = "# >>> GLADM local stack extra role accounts (scripts/add_local_role_accounts.py)"
BLOCK_END = "# <<< GLADM local stack extra role accounts <<<"


def slug(role: str) -> str:
    """The seed's demoSlug: lower-cased, without a parenthesised suffix, alphanumerics only."""
    return re.sub(r"[^a-z0-9]", "", re.sub(r"\(.*\)", "", role).lower())


def require_stack() -> None:
    """Stops with a clear message when Docker can't be reached from here or the stack's containers aren't running."""
    where = ("If your stack runs in WSL, run this script from WSL (python3 scripts/add_local_role_accounts.py "
             "--seed ~/gladm/seed); otherwise start Docker Desktop." if os.name == "nt" else
             "Start Docker, then the stack (dev/gladm-dev.sh up in the seed folder).")
    try:
        done = subprocess.run(["docker", "ps", "--format", "{{.Names}}"], capture_output=True, text=True, timeout=30)
    except FileNotFoundError:
        raise SystemExit(f"No docker command here. {where}")
    except subprocess.TimeoutExpired:
        raise SystemExit(f"docker ps did not answer in 30 seconds. {where}")
    if done.returncode != 0:
        first = (done.stderr.strip().splitlines() or ["no output"])[0][:200]
        raise SystemExit(f"Docker isn't reachable from here ({first}). {where}")
    missing = [name for name in (DB, KC) if name not in done.stdout.split()]
    if missing:
        raise SystemExit(f"The local stack isn't running here: no {' or '.join(missing)} in docker ps. {where}")


def kcadm(*args: str, env: dict | None = None, check: bool = True) -> str:
    extra = []
    for key, value in (env or {}).items():
        extra += ["-e", f"{key}={value}"]
    cmd = ["docker", "exec", *extra, KC, "sh", "-c", " ".join([KCADM, *args, "--config", CONFIG])]
    done = subprocess.run(cmd, capture_output=True, text=True)
    if check and done.returncode != 0:
        raise SystemExit(f"kcadm {args[0]} failed: {done.stderr.strip()[:400]}")
    return done.stdout


def q(value: str) -> str:
    return "'" + value.replace("'", "'\"'\"'") + "'"


def read_roles() -> list[str]:
    """Every role in the stack's roles table, read straight from the database container: no bash or compose.sh, so
    it runs the same from Linux, WSL and Windows."""
    done = subprocess.run(["docker", "exec", DB, "psql", "-U", "postgres", "-d", "tcp", "-Atc",
                           "select name from tcp.roles order by name"], capture_output=True, text=True)
    if done.returncode != 0:
        raise SystemExit(f"Reading the roles from {DB} failed: {done.stderr.strip()[:300]}")
    return [role for role in done.stdout.split() if role not in RETIRED]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--seed", default=os.environ.get("GLADM_SEED_DIR", str(Path.home() / "gladm" / "seed")))
    parser.add_argument("--env-file", default=str(HERE / ".env"))
    parser.add_argument("--dry-run", action="store_true", help="only list what would be created")
    opts = parser.parse_args()
    seed = Path(opts.seed).expanduser().resolve()
    if not (seed / "demo" / ".secrets" / "accounts.txt").is_file():
        raise SystemExit(f"No demo/.secrets/accounts.txt in {seed}. Pass --seed <your gladm/seed folder> or set "
                         "GLADM_SEED_DIR (from Windows, a seed inside WSL is \\\\wsl$\\<distro>\\home\\<you>\\gladm\\seed).")
    require_stack()
    roles = read_roles()

    admin = next((line.split()[1] for line in (seed / "demo/.secrets/accounts.txt").read_text().splitlines()
                  if line.split()[:1] == ["admin"]), None)
    if not admin:
        raise SystemExit("No admin row in demo/.secrets/accounts.txt.")
    kcadm("config", "credentials", "--server", "http://localhost:8080/vitl-keycloak", "--realm", "master", "--user", "admin",
          "--password", '"$KP"', env={"KP": admin})

    users = {u["username"] for u in json.loads(kcadm("get", "users", "-r", REALM, "-q", "max=2000",
                                                     "--fields", "username"))}
    groups = {g["name"]: g["id"] for g in json.loads(kcadm("get", "groups", "-r", REALM, "-q", "max=500",
                                                           "--fields", "id,name"))}

    # Every role login the seed did not make (accounts.txt lists the seed's) that is missing, or that this script
    # has no password for in .env (a run that stopped part way): those get a fresh password.
    seeded = {line.split()[0] for line in (seed / "demo/.secrets/accounts.txt").read_text().splitlines()
              if line.strip() and not line.startswith("#")}
    known = _ours_passwords(opts.env_file)
    todo = [(r, f"demo.{slug(r)}") for r in roles
            if f"demo.{slug(r)}" not in seeded and (f"demo.{slug(r)}" not in users or f"demo.{slug(r)}" not in known)]
    if not todo:
        print("Every role already has a demo login.")
        return 0
    for role, user in todo:
        with_base = role not in SERVICE_ONLY and role != BASE_ROLE
        print(f"  {user:34} {role}{' + ' + BASE_ROLE if with_base else ''}{'  (exists: new password)' if user in users else ''}")
    if opts.dry_run:
        return 0

    passwords = _ours_passwords(opts.env_file)
    for role, user in todo:
        for name in [role] + ([BASE_ROLE] if role not in SERVICE_ONLY and role != BASE_ROLE else []):
            if name not in groups:
                kcadm("create", "groups", "-r", REALM, "-s", f"name={q(name)}")
                groups.update({g["name"]: g["id"] for g in json.loads(kcadm("get", "groups", "-r", REALM, "-q",
                                                                            "max=500", "--fields", "id,name"))})
                print(f"  group {name} created")
        if user not in users:
            kcadm("create", "users", "-r", REALM, "-s", f"username={q(user)}", "-s", "firstName=Demo",
                  "-s", f"lastName={q(slug(role))}", "-s", f"email={q(user + '@example.mil')}",
                  "-s", "emailVerified=true", "-s", "enabled=true", "-s", f"'attributes.unitId=[\"{HOME_UNIT}\"]'")
        uid = kcadm("get", "users", "-r", REALM, "-q", f"username={q(user)}", "-q", "exact=true", "--fields", "id",
                    "--format", "csv", "--noquotes").strip()
        for realm_role in REALM_ROLES:
            kcadm("add-roles", "-r", REALM, "--uid", uid, "--rolename", realm_role)
        for name in [role] + ([BASE_ROLE] if role not in SERVICE_ONLY and role != BASE_ROLE else []):
            kcadm("update", f"users/{uid}/groups/{groups[name]}", "-r", REALM, "-s", f"realm={REALM}",
                  "-s", f"userId={uid}", "-s", f"groupId={groups[name]}", "-n")
        password = _new_password()
        kcadm("set-password", "-r", REALM, "--userid", uid, "--new-password", '"$NP"', env={"NP": password})
        passwords[user] = password
        _write_block(opts.env_file, passwords)  # after each login, so a stop part way loses nothing
        print(f"  {user} ready")

    print(f"\n{len(todo)} login(s) ready; passwords in {opts.env_file} ({_env_key(todo[0][1])}=..., etc.).")
    return 0


def _new_password() -> str:
    """24 characters meeting the realm policy (upper, lower, digit, special), safe in .env and a shell variable."""
    alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"
    special = "!@%^*-_+"
    chars = [secrets.choice("ABCDEFGHJKLMNPQRSTUVWXYZ"), secrets.choice("abcdefghijkmnopqrstuvwxyz"),
             secrets.choice("23456789"), secrets.choice(special)]
    chars += [secrets.choice(alphabet + special) for _ in range(20)]
    secrets.SystemRandom().shuffle(chars)
    # A leading "-" makes kcadm read the password as an option ("Expected parameter for option '--new-password'").
    while chars[0] == "-":
        secrets.SystemRandom().shuffle(chars)
    return "".join(chars)


def _ours_passwords(env_file: str) -> dict[str, str]:
    """The logins and passwords in this script's own .env block."""
    path = Path(env_file)
    if not path.exists():
        return {}
    found, inside, user = {}, False, None
    for line in path.read_text().splitlines():
        if line.startswith(BLOCK_START):
            inside = True
        elif line.startswith(BLOCK_END):
            inside = False
        elif inside and line.startswith("# login "):
            user = line[len("# login "):].strip()
        elif inside and user and "=" in line:
            found[user] = line.split("=", 1)[1]
            user = None
    return found


def _write_block(env_file: str, passwords: dict[str, str]) -> None:
    path = Path(env_file)
    kept, inside = [], False
    for line in (path.read_text().splitlines() if path.exists() else []):
        if line.startswith(BLOCK_START):
            inside = True
        elif line.startswith(BLOCK_END):
            inside = False
        elif not inside:
            kept.append(line)
    while kept and not kept[-1].strip():
        kept.pop()
    block = [f"{BLOCK_START} (updated {datetime.now():%Y-%m-%d %H:%M}) >>>"]
    for user in sorted(passwords):
        block += [f"# login {user}", f"{_env_key(user)}={passwords[user]}"]
    block.append(BLOCK_END)
    text = "\n".join(kept + [""] + block) + "\n"
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as handle:
        handle.write(text)
    os.chmod(path, 0o600)


if __name__ == "__main__":
    sys.exit(main())
