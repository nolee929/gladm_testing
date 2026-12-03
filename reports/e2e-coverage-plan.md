# GLADM Robot E2E coverage plan

## Starting point

The reference is the GLADM UI checkout at revision `39a5a323c` on 2026-12-03. Its `e2e/` directory contains 400 Playwright spec files, including 45 named in `e2e/critical.txt`. Robot cases reference 53 distinct specs, including all 45 critical specs. The remaining 347 untagged specs are outside the upstream critical set. A tag establishes traceability to a source file. A spec can still have unported cases, browser variants, or assertions.

## Work queue

| Order | Scope | First deliverable and completion check |
| --- | --- | --- |
| 1. Phone shell | Seven cases in `phone.spec.ts` | Implemented in [the phone shell suite](../tests/e2e/e2e_phone_shell_tests.robot). Check 44 × 44 CSS pixel targets in five surfaces, then verify Close remains reachable after actual scrolling in the menu and palette at 390 × 520. Robot dry run passed. Mock browser run pending. |
| 2. Critical phone navigation | `navlinks-phone-transport`, `navlinks-phone-records`, `navlinks-phone-supply-reports`, and `navlinks-phone-admin-help` | Implemented in [the phone navigation suite](../tests/e2e/e2e_navlinks_phone_tests.robot). Each area discovers links through the phone sheet across apps, checks the expected 112 distinct internal links, and visits its destinations. A separate System Support case checks seven admin pages. Browser validation pending. |
| 3. Critical responsive layouts | `mobile-layout` and the phone cases in already-tagged critical specs | Implemented the 16 mobile-layout cases and four additional watch-map-today cases in [the responsive layout suite](../tests/e2e/e2e_responsive_layout_tests.robot), including both Today actions and phone/tablet map checks. Browser validation and the case-by-case audit of other tagged critical specs remain open. |
| 4. Request forms and lists | Request creation, detail, review, search and list behavior | Start with `request-wizard-time-validation`. Check all three invalid-time/correction cases, the rejected draft with no create request, and the corrected value in both review and the mock save payload. Follow with `requests-list-shift` and `requests-tile-to-review`. Compare with the existing J01/J05/J16 and E2E suites before adding cases. |
| 5. Accounts, settings and records | Public forms, session UX, admin pages, settings, personnel, equipment, availability and reports | Start with `request-account-type`, `unit-settings-save-all`, and `records-vehicle-stale-edit`. Cover role-specific fields, cancellation, persistence, and stale-edit recovery wherever specified. Compare the journey suites for existing assertions. |
| 6. Remaining application screens | Remaining source specs for app navigation, lists, forms, dashboards, imports, exports and reports | Work one app family at a time, beginning with utilities and data pages. Use the inventory below for every remaining spec, including names such as `wp121-long-forms` that span multiple screens. For downloads and imports, check the expected content or validation result in the mock workflow. |
| 7. Reconcile and run | All 400 source specs, including the 53 that already have tags | Compare each source case, parameter row, viewport and role with the actual Robot assertions. Record the Robot case name, any equivalent journey case, and any remaining Playwright-only coverage. Run affected suites against the mock app, then the complete E2E set. Record browser, viewport, pass/fail/skip totals and outstanding gaps. |

The Robot phone cases run at phone widths in Chromium. The upstream suite also uses mobile WebKit. Keep WebKit results visible separately for touch, scrolling, and browser-specific behavior.

## Reproduce the outstanding inventory

Run this from the Robot repository. It reads effective tags from Robot's parsed suites, including suite-level tags, and prints every untagged spec by name with the critical gaps first. Adjust the UI checkout path if needed.

```bash
.venv/bin/python - <<'PY'
from pathlib import Path
from robot.api import TestSuite

source = Path("../gladm/ui/e2e")
specs = {p.relative_to(source).as_posix().removesuffix(".spec.ts")
         for p in source.rglob("*.spec.ts")}
critical = {line.removeprefix("e2e/").removesuffix(".spec.ts")
            for line in (source / "critical.txt").read_text().splitlines()
            if line.startswith("e2e/")}
suite = TestSuite.from_file_system("tests/e2e")
tagged = {str(tag).removeprefix("spec:") for test in suite.all_tests
          for tag in test.tags if str(tag).startswith("spec:")}
for label, pending in [("Critical", critical - tagged),
                       ("Other", specs - critical - tagged)]:
    print(f"{label} ({len(pending)})")
    print(*sorted(pending), sep="\n")
PY
```

## Verify each batch

1. Compare each source assertion with existing Robot cases and add the missing checks under the matching `spec:<name>` tag. Use mock fixtures for deterministic data and state changes.
2. Dry-run discovery and keyword resolution with `./run_all_tests.sh --dryrun`.
3. With the GLADM mock UI on port 5190, run the batch by tag, for example `./run_all_tests.sh --variable MOCK_MODE:True --include spec:phone`. Record browser results separately from dry runs. Re-run failures individually to distinguish application defects from setup or selector issues.
