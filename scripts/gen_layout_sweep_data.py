"""Builds resources/testdata/layout_sweep.json (the WP-15 layout sweep's routes and allowlist) from a gladm/ui checkout.

Usage: python3 scripts/gen_layout_sweep_data.py <gladm/ui folder> [resources/testdata/layout_sweep.json]
Reads e2e/layout-sweep.spec.ts, e2e/layout-sweep.allowlist.ts and src/routeTree.gen.ts. The file's siteAllowlist (known
findings of the local and live sites' own data, kept by hand) is carried over.
"""
import json, os, re, subprocess, sys
ui = sys.argv[1]
dest = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), '..', 'resources', 'testdata', 'layout_sweep.json')
site = json.load(open(dest)).get('siteAllowlist', []) if os.path.exists(dest) else []
spec = open(ui + '/e2e/layout-sweep.spec.ts').read()
tree = open(ui + '/src/routeTree.gen.ts').read()
commit = subprocess.run(['git', '-C', ui, 'log', '-1', '--format=%h'], capture_output=True, text=True).stdout.strip()
by = re.search(r'export interface FileRoutesByTo \{([\s\S]*?)\n\}', tree).group(1)
def arr(name):
    body = re.search(r'const ' + name + r'(?:: [^=]+)? = \[([\s\S]*?)\n\]', spec).group(1)
    return re.findall(r"^\s*'([^']+)',", body, re.M)
skipped = dict(re.findall(r"^\s*'([^']+)': '([^']+)',", re.search(r'const SKIPPED_ROUTES[^{]*\{([\s\S]*?)\n\}', spec).group(1), re.M))
static = []
for m in re.finditer(r"^\s*'([^']+)': typeof (\w+)", by, re.M):
    p, t = m.groups()
    if t.endswith('RouteRouteWithChildren'):
        continue
    p = re.sub(r'/\{-\$[^}]+\}', '', p)
    if p and '$' not in p and p not in skipped:
        static.append(p)
detail = arr('DETAIL_ROUTES')
# A detail route names a mock record (a number in its path or query, or mock-only data such as STONE ANVIL views):
# swept in mock mode only.
def mock_ids(r):
    return bool(re.search(r'/\d+(?=[/?]|$)|=\d|runs=|unit=9|inventory=|focus=', r))
al = open(ui + '/e2e/layout-sweep.allowlist.ts').read()
legacy = re.search(r"const LEGACY_TABLES = '([^']+)'", al).group(1)
entries = []
for block in re.findall(r'\n  \{\n([\s\S]*?)\n  \},', al):
    e = {}
    e['check'] = re.search(r"check: '([^']+)'", block).group(1)
    rm = re.search(r"routes: (\[[\s\S]*?\]|'\*')", block).group(1)
    e['routes'] = '*' if rm == "'*'" else re.findall(r"'([^']+)'", rm)
    vm = re.search(r"viewports: \[([^\]]*)\]", block)
    if vm: e['viewports'] = re.findall(r"'([^']+)'", vm.group(1))
    pm = re.search(r"persona: '([^']+)'", block)
    if pm: e['persona'] = pm.group(1)
    mm = re.search(r"match: /(.*)/[a-z]*,", block)
    if mm: e['match'] = mm.group(1)
    reason = re.search(r"reason:\s*([\s\S]*?),\n\s*fixBranch", block).group(1)
    e['reason'] = ''.join(re.findall(r"'((?:[^'\\]|\\.)*)'", reason))
    fb = re.search(r"fixBranch: ([^\n]+),", block).group(1).strip()
    e['fixBranch'] = legacy if fb == 'LEGACY_TABLES' else fb.strip("'")
    if re.search(r'flaky: true', block): e['flaky'] = True
    entries.append(e)
out = {
  '_about': 'Data for the WP-15 layout sweep (tests/e2e/e2e_cross_cutting_ui_tests.robot), ported from gladm/ui e2e/layout-sweep.spec.ts and e2e/layout-sweep.allowlist.ts at commit %s. staticRoutes: every static route of src/routeTree.gen.ts (FileRoutesByTo, optional segments dropped, layout routes and skippedRoutes left out). detailRoutes: the spec DETAIL_ROUTES; mockIds marks the ones that name mock records or mock-only data (swept in mock mode only). allowlist: known failures (check, routes or *, viewports, persona user|ssp, match regex, reason, fixBranch, flaky). siteAllowlist: findings of the local and live sites\' own data (entries name their targets), kept by hand. Regenerate with scripts/gen_layout_sweep_data.py when the route tree or the allowlist changes.' % commit,
  'viewports': {'desktop': [1440, 900, False], 'tablet': [768, 1024, True], 'phone': [390, 844, True], 'phone-landscape': [844, 390, True], 'monitor': [1920, 1080, False], 'monitor-2560': [2560, 1440, False]},
  'chunks': 6, 'bigScreenChunks': 2, 'tapTargetMin': 40,
  'bigScreenRoutes': arr('BIG_SCREEN_ROUTES'),
  'landscapeRoutes': arr('LANDSCAPE_ROUTES'),
  'skippedRoutes': skipped,
  'waitForTable': {'/protected/availability/equipment/chart': '^TAMCN\\b', '/protected/availability/personnel/chart': '^Name\\b'},
  'staticRoutes': static,
  'detailRoutes': [{'route': r, 'mockIds': mock_ids(r)} for r in detail],
  'allowlist': entries,
  'siteAllowlist': site,
}
json.dump(out, open(dest, 'w'), indent=1)
print(len(static), len(detail), sum(1 for d in detail if not mock_ids(d)), [d for d in detail if not mock_ids(d)], len(entries))
