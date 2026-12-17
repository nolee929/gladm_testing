#!/usr/bin/env python3
"""Adds the unit-scope logins of the WP-18 cross-unit tests, and the role-flow login GLADM's seed lacks, to the local
stack's Keycloak.

They hold the same roles, so a refusal between them can only come from the unit check:

- demo.scope.inside   1st DSB GDC (900000025), where the local seed's records are;
- demo.scope.outside  CLB-1 (16), a sibling branch under CLR-1: outside GDC's unit tree;
- demo.scope.above    1-DSB (19), GDC's parent: inside its tree as higher headquarters (GLADM lets a unit act on
                      the units below it).

And for the role flows (tests/e2e/e2e_wp18_role_flows_tests.robot):

- demo.flow.mefsupervisor  I MEF (2): General user and Unit supervisor only. An ADLOG GTR at Battlespace Reviews
                           Complete is sent to the MMCC by a Unit supervisor of its supporting unit (I MEF); no seeded
                           login is one (journey J05 step 10, "blocked": nobody is offered the step).

The scope logins' roles are demo.all's, less the ones that step around the unit check or the session: SystemSupportPersonnel (every
unit), ChangeUnit and AnySubordinateUnit (move or widen the acting unit), TESTER, TESTLEAD and DEMOVIEWER (Test as and
demo screens). Passwords go to this plugin's .env in their own marked block (LOCAL_PASSWORD_DEMO_SCOPE_INSIDE...).
Local stack only (docker exec into the gladm-dev containers), like scripts/add_local_role_accounts.py, whose Keycloak
helpers it uses. Safe to re-run: existing logins keep their password; their groups and unit are put back in line.

    python3 scripts/add_local_scope_accounts.py [--env-file .env] [--dry-run]
"""
from __future__ import annotations

import argparse
import json
import os
import sys
from datetime import datetime
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "scripts"))
import add_local_role_accounts as kc  # noqa: E402  (kcadm, REALM, REALM_ROLES, password rules)

ACCOUNTS = {"demo.scope.inside": 900000025, "demo.scope.outside": 16, "demo.scope.above": 19,
            "demo.flow.mefsupervisor": 2}
ONLY = {"demo.flow.mefsupervisor": {"GENERALUSER", "UNITSUPERVISOR"}}  # a login's roles, when not the scope set
TEMPLATE = "demo.all"
LEFT_OUT = {"SystemSupportPersonnel", "ChangeUnit", "AnySubordinateUnit", "TESTER", "TESTLEAD", "DEMOVIEWER"}
BLOCK_START = "# >>> GLADM local stack unit-scope accounts (scripts/add_local_scope_accounts.py)"
BLOCK_END = "# <<< GLADM local stack unit-scope accounts"


def env_key(user: str) -> str:
    return "LOCAL_PASSWORD_" + "".join(c if c.isalnum() else "_" for c in user).upper()


def read_block(env_file: Path) -> dict[str, str]:
    found, inside, user = {}, False, None
    for line in (env_file.read_text().splitlines() if env_file.exists() else []):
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


def write_block(env_file: Path, passwords: dict[str, str]) -> None:
    kept, inside = [], False
    for line in (env_file.read_text().splitlines() if env_file.exists() else []):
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
        block += [f"# login {user}", f"{env_key(user)}={passwords[user]}"]
    block.append(BLOCK_END)
    fd = os.open(env_file, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as handle:
        handle.write("\n".join(kept + [""] + block) + "\n")
    os.chmod(env_file, 0o600)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--env-file", default=str(HERE / ".env"))
    ap.add_argument("--seed", default=str(Path.home() / "gladm" / "seed"))
    ap.add_argument("--dry-run", action="store_true")
    opts = ap.parse_args()
    env_file = Path(opts.env_file)
    kc.require_stack()
    admin = next((line.split()[1] for line in (Path(opts.seed) / "demo/.secrets/accounts.txt").read_text().splitlines()
                  if line.split()[:1] == ["admin"]), None)
    if not admin:
        raise SystemExit("No admin row in the seed's demo/.secrets/accounts.txt.")
    kc.kcadm("config", "credentials", "--server", "http://localhost:8080/vitl-keycloak", "--realm", "master",
             "--user", "admin", "--password", '"$KP"', env={"KP": admin})

    def uid_of(user: str) -> str:
        return kc.kcadm("get", "users", "-r", kc.REALM, "-q", f"username={kc.q(user)}", "-q", "exact=true",
                        "--fields", "id", "--format", "csv", "--noquotes").strip()

    template = uid_of(TEMPLATE)
    if not template:
        raise SystemExit(f"{TEMPLATE} is not in the local Keycloak: the seed's accounts are missing.")
    groups = {g["name"]: g["id"] for g in json.loads(kc.kcadm("get", f"users/{template}/groups", "-r", kc.REALM,
                                                               "--fields", "id,name"))}
    roles = {n: i for n, i in groups.items() if n not in LEFT_OUT}
    print(f"Roles ({len(roles)}): {' '.join(sorted(roles))}")
    passwords = read_block(env_file)
    for user, unit in ACCOUNTS.items():
        wanted = {n: i for n, i in groups.items() if n in ONLY[user]} if user in ONLY else roles
        uid = uid_of(user)
        print(f"  {user:20} unit {unit}{'' if uid else '  (new)'}")
        if opts.dry_run:
            continue
        if not uid:
            kc.kcadm("create", "users", "-r", kc.REALM, "-s", f"username={kc.q(user)}", "-s", f"firstName={'Flow' if user in ONLY else 'Scope'}",
                     "-s", f"lastName={kc.q(user.rsplit('.', 1)[1].title())}", "-s", f"email={kc.q(user + '@example.mil')}",
                     "-s", "emailVerified=true", "-s", "enabled=true", "-s", f"'attributes.unitId=[\"{unit}\"]'")
            uid = uid_of(user)
        else:
            kc.kcadm("update", f"users/{uid}", "-r", kc.REALM, "-s", f"'attributes.unitId=[\"{unit}\"]'")
        for realm_role in kc.REALM_ROLES:
            kc.kcadm("add-roles", "-r", kc.REALM, "--uid", uid, "--rolename", realm_role)
        have = {g["name"]: g["id"] for g in json.loads(kc.kcadm("get", f"users/{uid}/groups", "-r", kc.REALM,
                                                                 "--fields", "id,name"))}
        for name, gid in wanted.items():
            if name not in have:
                kc.kcadm("update", f"users/{uid}/groups/{gid}", "-r", kc.REALM, "-s", f"realm={kc.REALM}",
                         "-s", f"userId={uid}", "-s", f"groupId={gid}", "-n")
        for name, gid in have.items():
            if name not in wanted:
                kc.kcadm("delete", f"users/{uid}/groups/{gid}", "-r", kc.REALM)
        if user not in passwords:
            password = kc._new_password()
            kc.kcadm("set-password", "-r", kc.REALM, "--userid", uid, "--new-password", '"$NP"', env={"NP": password})
            passwords[user] = password
            write_block(env_file, passwords)
    if not opts.dry_run:
        print(f"Ready; passwords in {env_file} ({env_key('demo.scope.inside')}=..., etc.).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
