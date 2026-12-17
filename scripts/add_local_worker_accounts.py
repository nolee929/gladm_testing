#!/usr/bin/env python3
"""Makes the per-slot copies of the demo accounts that parallel local runs sign in with (scripts/run_parallel.sh).

GLADM keeps some state per user on the server, not per browser: "Test as" allows one open session per user and moves
that user to a practice unit while it is open; notices, settings and sign-outs are per user too. Two runs signed in as
the same account would change each other's view mid-test. So slot k of a parallel run signs in as ``<account>.w<k>``
(demo.all.w1, demo.tester.w2...), which Robot does by itself when run with ``--variable LOCAL_ACCOUNT_SUFFIX:.w<k>``.

Each copy is made in the local stack's Keycloak like its account: the same first and last name, attributes (home unit),
groups (GLADM roles) and realm roles, and a random password written to this plugin's .env in its own marked block.
GLADM adds the user's own row on the first sign-in, so a database reset (reset-db) needs no rerun; ``clean`` does.

The accounts copied are, by default, every ``demo.<name>`` the tests and resources mention, plus demo.all (LOCAL_USER),
so an account a new test starts using is picked up on the next run. Accounts that are not in Keycloak (mock-only
names) are skipped with a note. Safe to re-run: existing copies keep their password, and their groups and attributes
are brought back in line with their account's.

Local stack only; needs Docker (the gladm-dev containers), like scripts/add_local_role_accounts.py.

    python3 scripts/add_local_worker_accounts.py --workers 4 [--accounts demo.all,demo.tester] [--dry-run]
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "scripts"))
sys.path.insert(0, str(HERE / "resources"))
import add_local_role_accounts as roles  # noqa: E402  (its Keycloak helpers and password rules)
from EnvCredentials import _env_key  # noqa: E402

BLOCK_START = "# >>> GLADM local stack parallel worker accounts (scripts/add_local_worker_accounts.py)"
BLOCK_END = "# <<< GLADM local stack parallel worker accounts <<<"
ACCOUNT = re.compile(r"\bdemo\.[a-z0-9]+\b(?!\.w\d)")
WORKER = re.compile(r"\.w\d+$")
DEFAULT_ACCOUNT = "demo.all"  # LOCAL_USER in variables/config.resource


TRANSIENT = ("Failed to get lock", "Failed to refresh access token")


def kc(*args: str, env: dict | None = None) -> str:
    """roles.kcadm with retries: calls made side by side share kcadm's token file, and one may find it locked."""
    for attempt in range(8):
        extra = []
        for key, value in (env or {}).items():
            extra += ["-e", f"{key}={value}"]
        cmd = ["docker", "exec", *extra, roles.KC, "sh", "-c",
               " ".join([roles.KCADM, *args, "--config", roles.CONFIG])]
        done = subprocess.run(cmd, capture_output=True, text=True)
        if done.returncode == 0:
            return done.stdout
        if not any(t in done.stderr for t in TRANSIENT):
            break
        time.sleep(1 + attempt)
    raise SystemExit(f"kcadm {args[0]} failed: {done.stderr.strip()[:400]}")


def suffix(slot: int) -> str:
    return f".w{slot}"


def discover_accounts(accounts_file: Path | None = None, env_file: str | None = None) -> list[str]:
    """Every login a test can sign in as: the seed's demo.* logins (accounts.txt), the extra role logins
    (scripts/add_local_role_accounts.py's .env block), and every demo.<name> the tests and resources mention. Tests
    that build the name from a role (demo.eventmanager from EVENTMANAGER) are covered by the first two."""
    found = {DEFAULT_ACCOUNT}
    if accounts_file and accounts_file.is_file():
        found.update(line.split()[0] for line in accounts_file.read_text().splitlines()
                     if line.split()[:1] and line.split()[0].startswith("demo."))
    if env_file:
        found.update(roles._ours_passwords(env_file))
    for folder in ("tests", "resources", "variables"):
        for path in (HERE / folder).rglob("*"):
            if path.suffix in (".robot", ".resource", ".py") and path.is_file():
                found.update(m for m in ACCOUNT.findall(path.read_text(encoding="utf-8", errors="replace"))
                             if not WORKER.search(m))
    return sorted(found)


def kc_json(*args: str):
    return json.loads(kc(*args) or "null")


def kc_create_user(body: dict) -> None:
    """kcadm create users with a JSON body on stdin (attributes are nested, which -s cannot express safely)."""
    cmd = ["docker", "exec", "-i", roles.KC, "sh", "-c",
           " ".join([roles.KCADM, "create", "users", "-r", roles.REALM, "-f", "-", "--config", roles.CONFIG])]
    done = subprocess.run(cmd, input=json.dumps(body), capture_output=True, text=True)
    if done.returncode != 0:
        raise SystemExit(f"Creating {body['username']} failed: {done.stderr.strip()[:400]}")


def find_user(username: str) -> dict | None:
    users = kc_json("get", "users", "-r", roles.REALM, "-q", f"username={roles.q(username)}", "-q", "exact=true")
    return users[0] if users else None


def user_groups(uid: str) -> dict[str, str]:
    return {g["name"]: g["id"] for g in kc_json("get", f"users/{uid}/groups", "-r", roles.REALM)}


def user_realm_roles(uid: str) -> set[str]:
    return {r["name"] for r in kc_json("get", f"users/{uid}/role-mappings/realm", "-r", roles.REALM)}


def copy_email(base: dict, slot: int) -> str:
    email = base.get("email") or f"{base['username']}@example.mil"
    local, _, domain = email.partition("@")
    return f"{local}+w{slot}@{domain or 'example.mil'}"


def sync_copy(base: dict, base_groups: dict, base_roles: set, copy_name: str, slot: int, copy: dict | None,
              known: dict, dry_run: bool, lock=None, reset_password: bool = False) -> str:
    """Creates or updates one copy; returns what was done. A copy made here, or every copy with ``reset_password``,
    gets the password .env holds for it (left from an earlier stack, say), or a new one; a reset copy is also
    unlocked (Keycloak's brute-force lockout after failed sign-ins)."""
    attributes = base.get("attributes") or {}
    if copy is None:
        if dry_run:
            return "would create"
        kc_create_user({
            "username": copy_name, "enabled": True, "emailVerified": True,
            "firstName": base.get("firstName") or "Demo", "lastName": base.get("lastName") or copy_name,
            "email": copy_email(base, slot), "attributes": attributes,
        })
        copy = find_user(copy_name)
        action = "created"
        if copy_name in known:
            # A new Keycloak user has no password: give it the one .env already holds for it.
            kc("set-password", "-r", roles.REALM, "--userid", copy["id"], "--new-password", '"$NP"',
               env={"NP": known[copy_name]})
            action += ", password from .env"
    else:
        action = "kept"
        if (copy.get("attributes") or {}) != attributes or copy.get("firstName") != base.get("firstName") \
                or copy.get("lastName") != base.get("lastName"):
            if dry_run:
                return "would update names/attributes"
            body = {**copy, "attributes": attributes, "firstName": base.get("firstName"),
                    "lastName": base.get("lastName")}
            cmd = ["docker", "exec", "-i", roles.KC, "sh", "-c",
                   " ".join([roles.KCADM, "update", f"users/{copy['id']}", "-r", roles.REALM, "-f", "-",
                             "--config", roles.CONFIG])]
            done = subprocess.run(cmd, input=json.dumps(body), capture_output=True, text=True)
            if done.returncode != 0:
                raise SystemExit(f"Updating {copy_name} failed: {done.stderr.strip()[:400]}")
            action = "updated"
    uid = copy["id"]

    have_groups = user_groups(uid)
    for name, gid in base_groups.items():
        if name not in have_groups:
            if dry_run:
                return f"would add group {name}"
            kc("update", f"users/{uid}/groups/{gid}", "-r", roles.REALM, "-s", f"realm={roles.REALM}",
                        "-s", f"userId={uid}", "-s", f"groupId={gid}", "-n")
            action = "updated" if action == "kept" else action
    for name, gid in have_groups.items():
        if name not in base_groups:
            if dry_run:
                return f"would remove group {name}"
            kc("delete", f"users/{uid}/groups/{gid}", "-r", roles.REALM)
            action = "updated" if action == "kept" else action
    missing_roles = base_roles - user_realm_roles(uid)
    for role in sorted(missing_roles):
        if dry_run:
            return f"would add realm role {role}"
        kc("add-roles", "-r", roles.REALM, "--uid", uid, "--rolename", role)
        action = "updated" if action == "kept" else action

    if reset_password and copy_name in known and action in ("kept", "updated"):
        if dry_run:
            return "would reset the password and unlock"
        kc("set-password", "-r", roles.REALM, "--userid", uid, "--new-password", '"$NP"', env={"NP": known[copy_name]})
        kc("update", f"users/{uid}", "-r", roles.REALM, "-s", "enabled=true")
        kc("delete", f"attack-detection/brute-force/users/{uid}", "-r", roles.REALM)
        action = "password from .env, unlocked"
    if copy_name not in known:
        if dry_run:
            return "would set a password"
        password = roles._new_password()
        kc("set-password", "-r", roles.REALM, "--userid", uid, "--new-password", '"$NP"',
                    env={"NP": password})
        if lock:
            with lock:
                known[copy_name] = password
        else:
            known[copy_name] = password
        action += ", new password"
    return action


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--workers", type=int, required=True, help="number of parallel slots (copies .w1 .. .wN)")
    parser.add_argument("--accounts", default="", help="comma-separated accounts to copy (default: discovered)")
    parser.add_argument("--seed", default=os.environ.get("GLADM_SEED_DIR", str(Path.home() / "gladm" / "seed")))
    parser.add_argument("--env-file", default=str(HERE / ".env"))
    parser.add_argument("--dry-run", action="store_true", help="only list what would change")
    parser.add_argument("--reset-passwords", action="store_true",
                        help="set every copy's password to the one in .env again and unlock it (after a stack rebuild)")
    opts = parser.parse_args()
    if opts.workers < 1:
        raise SystemExit("--workers must be 1 or more.")
    seed = Path(opts.seed).expanduser().resolve()
    accounts_file = seed / "demo" / ".secrets" / "accounts.txt"
    if not accounts_file.is_file():
        raise SystemExit(f"No demo/.secrets/accounts.txt in {seed}. Pass --seed <your gladm/seed folder>.")
    roles.require_stack()
    admin = next((line.split()[1] for line in accounts_file.read_text().splitlines()
                  if line.split()[:1] == ["admin"]), None)
    if not admin:
        raise SystemExit("No admin row in demo/.secrets/accounts.txt.")
    kc("config", "credentials", "--server", "http://localhost:8080/vitl-keycloak", "--realm", "master",
                "--user", "admin", "--password", '"$KP"', env={"KP": admin})

    accounts = ([a.strip() for a in opts.accounts.split(",") if a.strip()]
                or discover_accounts(accounts_file, opts.env_file))
    accounts = [a for a in accounts if not WORKER.search(a)]
    known = read_block(opts.env_file)
    # Every Keycloak call starts a JVM (a few seconds), so read all users at once, and fully check an account's copies
    # only when its groups or realm roles differ from the last sync (kept in .auth/.worker_accounts.json) or a copy
    # is missing, has no password in .env, or differs in names or attributes.
    everyone = {u["username"]: u for u in kc_json("get", "users", "-r", roles.REALM, "-q", "max=10000")}
    cache = read_cache()
    lock = threading.Lock()
    results = []

    def one_account(account: str) -> None:
        base = everyone.get(account)
        if base is None:
            with lock:
                print(f"  {account:28} not in Keycloak: skipped (mock-only, or not made yet)", flush=True)
            return
        base_groups = user_groups(base["id"])
        base_roles = user_realm_roles(base["id"])
        fingerprint = {"groups": sorted(base_groups), "roles": sorted(base_roles)}
        copies = [account + suffix(slot) for slot in range(1, opts.workers + 1)]
        if not opts.reset_passwords and cache.get(account) == fingerprint and all(
                name in everyone and name in known and _same_profile(base, everyone[name]) for name in copies):
            return
        for slot, copy_name in enumerate(copies, 1):
            action = sync_copy(base, base_groups, base_roles, copy_name, slot, everyone.get(copy_name), known,
                               opts.dry_run, lock, opts.reset_passwords)
            with lock:
                if action != "kept":
                    print(f"  {copy_name:28} {action}", flush=True)
                if "password" in action and not opts.dry_run:
                    write_block(opts.env_file, known)  # after each copy, so a stop part way loses nothing
                results.append(action != "kept")
        if not opts.dry_run:
            with lock:
                cache[account] = fingerprint
                write_cache(cache)

    # Each Keycloak call is a separate JVM, so several accounts at once make the first setup minutes, not an hour.
    with ThreadPoolExecutor(max_workers=6) as pool:
        for future in [pool.submit(one_account, a) for a in accounts]:
            future.result()
    changed = any(results)
    if not changed:
        print(f"Worker accounts for {opts.workers} slot(s) are up to date.")
    return 0


CACHE = HERE / ".auth" / ".worker_accounts.json"


def _same_profile(base: dict, copy: dict) -> bool:
    return ((copy.get("attributes") or {}) == (base.get("attributes") or {})
            and copy.get("firstName") == base.get("firstName") and copy.get("lastName") == base.get("lastName"))


def read_cache() -> dict:
    try:
        return json.loads(CACHE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def write_cache(cache: dict) -> None:
    CACHE.parent.mkdir(parents=True, exist_ok=True)
    CACHE.write_text(json.dumps(cache, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def read_block(env_file: str) -> dict[str, str]:
    path = Path(env_file)
    if not path.exists():
        return {}
    found, inside, user = {}, False, None
    for line in path.read_text(encoding="utf-8-sig").splitlines():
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


def write_block(env_file: str, passwords: dict[str, str]) -> None:
    path = Path(env_file)
    kept, inside = [], False
    for line in (path.read_text(encoding="utf-8-sig").splitlines() if path.exists() else []):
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
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as handle:
        handle.write("\n".join(kept + [""] + block) + "\n")
    os.chmod(path, 0o600)


if __name__ == "__main__":
    sys.exit(main())
