#!/usr/bin/env python3
"""Builds resources/testdata/permission_catalog.json: every GLADM server endpoint with the permission it declares.

The WP-18 permission matrix (tests/e2e/e2e_wp18_permission_matrix_tests.robot) calls each endpoint as each role and
compares the answer with what the role's Casbin rules allow. This script reads the server's Kotlin source (no build
needed) for each method's verb, path and ``@EnforcePermissions`` (entity -> its ``@Table`` name, or a role), placing
sub-resource methods through their locators, and lists the published routes that declare no permission at all
(they guard themselves in code, or are open to every signed-in user).

With ``--check`` (default when the local stack runs) it compares the routes with the server's own OpenAPI list from
the gladm-dev-server container and fails when fewer than 99% match, so a parser gap can't silently drop endpoints.

    python3 scripts/build_permission_catalog.py [--server-src ~/gladm/server] [--no-check]

Re-run it when the server changes (its commit is written into the file); the matrix warns when they differ.
"""
from __future__ import annotations

import argparse
import collections
import json
import re
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
OUT = HERE / "resources" / "testdata" / "permission_catalog.json"
VERBS = r"@(GET|POST|PUT|DELETE|PATCH)\b"
CLASS_RE = re.compile(r"(?:(?:open|abstract|internal|data)\s+)*class\s+(\w+)")
FUN_RE = re.compile(r"  (?:(?:override|open|suspend|internal)\s+)*fun\s+(\w+)")


def balanced(s: str, i: int) -> int:
    """With s[i] == '(', the index just after its matching ')'; strings are skipped."""
    depth, j, n = 0, i, len(s)
    while j < n:
        c = s[j]
        if c == '"':
            if s.startswith('"""', j):
                j = s.index('"""', j + 3) + 3
                continue
            j += 1
            while s[j] != '"':
                j += 2 if s[j] == "\\" else 1
        elif c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
            if depth == 0:
                return j + 1
        j += 1
    return n


def ann_block(lines: list[str], i: int, indent: int) -> str:
    """The annotation lines right above declaration line i (at `indent`); comments inside are skipped."""
    j, out = i - 1, []
    while j >= 0:
        line = lines[j]
        ind, t = len(line) - len(line.lstrip()), line.strip()
        if not t or ind < indent:
            break
        if t.startswith(("*", "/*")) or (ind == indent and t in ("}", "{")):
            break
        if t.startswith("//"):
            j -= 1
            continue
        if ind == indent and not t.startswith(("@", ")", "]")):
            break
        out.append(line)
        j -= 1
    return "\n".join(reversed(out))


def join(*parts: str) -> str:
    return "/" + "/".join(p for p in "/".join(parts).split("/") if p)


class Source:
    def __init__(self, root: Path):
        self.files = {f: f.read_text(errors="ignore") for f in sorted(root.rglob("*.kt"))}
        self.root = root
        self.consts: dict[str, str] = {}
        for f, s in self.files.items():
            owners = [(o.start(), o.group(1)) for o in re.finditer(r"\b(?:class|object|interface)\s+(\w+)", s)]
            for m in re.finditer(r'const val (\w+)\s*=\s*"([^"]+)"', s):
                named = [n for pos, n in owners if pos < m.start()]
                above = [n for n in named if n != "Companion"]
                if above:
                    self.consts[f"{above[-1]}.{m.group(1)}"] = m.group(2)
                for n in named[-3:]:
                    self.consts.setdefault(f"{n}.{m.group(1)}", m.group(2))
                self.consts.setdefault(f"{f.stem}.{m.group(1)}", m.group(2))
                self.consts.setdefault(m.group(1), m.group(2))
        self.tables: dict[str, str] = {}
        for s in self.files.values():
            for m in re.finditer(r"@Table\(", s):
                end = balanced(s, m.end() - 1)
                name = re.search(r'name\s*=\s*(?:"([^"]+)"|([\w.]+))', s[m.end() - 1:end])
                cls = re.search(r"class\s+(\w+)", s[end:end + 600])
                if name and cls:
                    self.tables[cls.group(1)] = name.group(1) or self.consts.get(name.group(2), "?" + name.group(2))

    def strval(self, expr: str, owner: str | None) -> str:
        """A @Path argument: a literal, a constant, or a "${CONST}" template."""
        expr = expr.strip()
        if expr.startswith('"'):
            return re.sub(r"\$\{?([\w.]+)\}?",
                          lambda m: self.consts.get(f"{owner}.{m.group(1)}") or self.consts.get(m.group(1)) or m.group(0),
                          expr[1:-1])
        return self.consts.get(f"{owner}.{expr}") or self.consts.get(expr) or "?" + expr

    def perms(self, block: str) -> list[dict]:
        k = block.index("@EnforcePermissions(") + len("@EnforcePermissions(")
        text = block[k:balanced(block, k - 1) - 1]
        out = []
        for pa in re.finditer(r"PermissionActions\(", text):
            body = text[pa.end():balanced(text, pa.end() - 1) - 1]
            ent = re.search(r"(\w+)::class", body)
            role = re.search(r"PermissionRole\.(\w+)", body)
            out.append({"table": (self.tables.get(ent.group(1)) or "?" + ent.group(1)) if ent else None,
                        "role": role.group(1) if role else None,
                        "actions": [a.lower() for a in re.findall(r"Action\.(\w+)", body)]})
        return out

    def scan(self):
        """Yields ('class', name, path-or-None, fields) and ('fun', cls, name, block, signature) in file order."""
        for f, s in self.files.items():
            lines = s.split("\n")
            fields = dict(re.findall(r"(?:val|var)\s+(\w+)\s*:\s*(?:[\w.]+\.)?(\w+)", s))
            cls = None
            for i, line in enumerate(lines):
                cm = CLASS_RE.match(line)
                if cm:
                    cls = cm.group(1)
                    pm = re.search(r"@Path\((.*?)\)\s*$", ann_block(lines, i, 0), re.M)
                    yield ("class", f, cls, self.strval(pm.group(1), cls) if pm else None, fields)
                    continue
                fm = FUN_RE.match(line)
                if fm and cls:
                    yield ("fun", f, cls, fm.group(1), ann_block(lines, i, 2), " ".join(x.strip() for x in lines[i:i + 12]))


def build(root: Path) -> tuple[list[dict], dict]:
    src = Source(root)
    class_path: dict[str, str] = {}
    edges = []          # (parent class, locator path, child class)
    methods = []
    fields_of: dict[str, dict] = {}
    for item in src.scan():
        if item[0] == "class":
            _, f, cls, path, fields = item
            fields_of[cls] = fields
            if path is not None:
                class_path[cls] = path
            continue
        _, f, cls, fn, block, sig = item
        pm = re.search(r"^\s*@Path\((.*?)\)\s*$", block, re.M)
        mpath = src.strval(pm.group(1), cls) if pm else ""
        verb = re.search(VERBS, block)
        if verb and "@EnforcePermissions(" in block:
            methods.append({"verb": verb.group(1), "class": cls, "mpath": mpath, "fn": fn,
                            "perms": src.perms(block), "file": str(f.relative_to(root))})
        elif not verb and pm:
            rt = re.search(r"\)\s*:\s*(?:[\w.]+\.)?([A-Z]\w+)", sig)
            child = rt.group(1) if rt else None
            if not child:
                fr = re.search(r"\)\s*=\s*(\w+)", sig)
                child = fields_of.get(cls, {}).get(fr.group(1)) if fr else None
            if child:
                edges.append((cls, mpath, child))
    prefix = {c: {join(p)} for c, p in class_path.items()}
    for _ in range(6):
        for parent, mp, child in edges:
            for pp in list(prefix.get(parent, ())):
                prefix.setdefault(child, set()).add(join(pp, mp))
    endpoints, unplaced = [], []
    for m in methods:
        pres = sorted(prefix.get(m["class"], ()))
        if not pres:
            unplaced.append(f"{m['class']}.{m['fn']}")
        for pre in pres:
            endpoints.append({"verb": m["verb"], "path": join(pre, m["mpath"]), "perms": m["perms"],
                              "fn": f"{m['class']}.{m['fn']}", "file": m["file"]})
    endpoints.sort(key=lambda e: (e["path"], e["verb"]))
    return endpoints, {"unplaced": unplaced,
                       "unresolved": sorted({p["table"] for e in endpoints for p in e["perms"] if (p["table"] or "").startswith("?")})}


def norm(path: str) -> str:
    return re.sub(r"\{[^}]+\}", "{}", join(re.sub(r"^/sgen-tcp-api", "", path)))


def openapi_routes() -> set[tuple[str, str]] | None:
    try:
        text = subprocess.run(["docker", "exec", "gladm-dev-server", "sh", "-c",
                               "curl -s -H 'Accept: application/json' http://localhost:9090/sgen-tcp-api/openapi"],
                              capture_output=True, text=True, timeout=60).stdout
        doc = json.loads(text)
    except (OSError, subprocess.SubprocessError, ValueError):
        return None
    return {(m.upper(), norm(p)) for p, ops in doc["paths"].items() for m in ops
            if m in ("get", "post", "put", "delete", "patch")}


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--server-src", default=str(Path.home() / "gladm" / "server"))
    ap.add_argument("--no-check", action="store_true", help="skip the comparison with the running server's OpenAPI")
    args = ap.parse_args()
    server = Path(args.server_src).expanduser()
    endpoints, problems = build(server / "src" / "main" / "kotlin")
    if problems["unresolved"] or problems["unplaced"]:
        print("Not resolved:", problems, file=sys.stderr)
        return 1
    commit = subprocess.run(["git", "-C", str(server), "rev-parse", "--short", "HEAD"], capture_output=True,
                            text=True).stdout.strip() or "unknown"
    unannotated: list[str] = []
    if not args.no_check:
        api = openapi_routes()
        if api is None:
            print("The local server's OpenAPI list could not be read; run with --no-check to skip it.", file=sys.stderr)
            return 1
        mine = {(e["verb"], norm(e["path"])) for e in endpoints}
        matched = len(api & mine)
        print(f"{len(endpoints)} endpoints ({len(mine)} routes); {matched} of them in the server's OpenAPI list "
              f"({len(mine - api)} not published there: {sorted(mine - api)[:6]})")
        if matched < 0.99 * len(mine):
            print("Fewer than 99% of the routes match the server's own list: the parser needs a look.", file=sys.stderr)
            return 1
        unannotated = sorted(f"{v} {p}" for v, p in api - mine)
        print(f"{len(unannotated)} published routes declare no @EnforcePermissions (they guard themselves in code)")
    OUT.write_text(json.dumps({
        "_about": "Built by scripts/build_permission_catalog.py from the GLADM server source; read by "
                  "resources/PermissionMatrix.py. Each endpoint: verb, path, its @EnforcePermissions (table or role, "
                  "actions; all must pass), the method. unannotated: published routes with no @EnforcePermissions.",
        "serverCommit": commit,
        "counts": dict(collections.Counter(e["verb"] for e in endpoints)),
        "endpoints": endpoints,
        "unannotated": unannotated,
    }, indent=1) + "\n")
    print(f"Wrote {OUT.relative_to(HERE)} (server {commit})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
