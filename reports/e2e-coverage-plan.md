# GLADM Robot E2E coverage plan

## Starting point

The reference is the GLADM UI checkout at revision `39a5a323c` on 2026-12-03. Its `e2e/` directory contains 400 Playwright spec files, including 45 named in `e2e/critical.txt`. Robot cases reference 53 distinct specs, including all 45 critical specs. The remaining 347 untagged specs are outside the upstream critical set. A tag establishes traceability to a source file. A spec can still have unported cases, browser variants, or assertions.

## Case inventory as of December 4, 2026

The GLADM Playwright configuration points to `gladm/ui/e2e`. Playwright lists **1,975 distinct test cases in 400 spec files** at UI revision `39a5a323c`. The Robot directory `gladm_testing/tests/e2e` contains **123 test cases in 12 suites** at revision `52fdf57`. Robot references 53 of the 400 source specs (13.25%), including all 45 critical specs.

The [case inventory and porting backlog](e2e-case-inventory.csv) contains one row per upstream case. It gives the source filename, line, full test title including parameter values, and the corresponding Robot case and location where identified. Filter **Port status** to select the work below. **Priority** puts critical cases first and cases with a numbered journey identifier in the spec name or case title last. The comparison counts only Robot tests inside `tests/e2e`.

| Port status | Upstream cases | Interpretation |
| --- | ---: | --- |
| Mapped | 203 | An existing Robot case exercises the named scenario. Several source cases can map to one Robot test. |
| Extend | 18 | A Robot case exercises part of the scenario. The last column identifies a specific missing check. |
| Port gap | 118 | The spec has a Robot tag, but the comparison found no port for this scenario or explicit parameter combination. |
| Create or trace | 1,631 | These cases come from 347 specs with no matching Robot spec tag. Check for equivalent assertions in the E2E suites before creating a port. |
| Source skip | 4 | The tagged source specs explicitly skip these board or row-menu combinations for the listed viewport or input. |
| Optional | 1 | The What's New screenshot collection runs on request. |
| **Total** | **1,975** | |

### Critical cases to port first

Of 304 cases in the 45 critical specs, 184 have a scenario mapping, 18 have a known assertion gap, 101 have a port gap, and one is optional. With numbered journeys deferred, the first batch has **94 port gaps and 4 cases to extend**. Examples from that queue include:

- **App navigation** — Check that the top-bar buttons remain on screen at 360 and 390 pixels across all four source routes. Cover the tablet and phone routes back to Your apps for both multi-app and TCPT-only users.
- **Account recovery and sign-in** — Port the public recovery request, suggested-account selection and System Support reset at tablet, portrait-phone and landscape-phone sizes. The three two-step sign-in scenarios have the same missing viewport combinations.
- **Session and onboarding** — Restore a dirty LOGSTAT after idle sign-out and verify the Dispatcher and Watch first-hour tours.
- **Existing tests to extend** — Add the missing viewport checks to the two Driver brief scenarios, verify the route-map tile request's origin-only Referer, and verify identity and keyboard focus in the shell account menu.

### Counting and interpreting coverage

Playwright discovery (`playwright test --list --reporter=json`) expands parameterized cases. Each case is counted once across projects. Including project repetitions produces 3,928 entries (1,953 desktop Chromium, 1,953 mobile WebKit, 22 layout sweep). Discovery includes conditional and opt-in tests. Review source skip conditions when working through untagged specs.

Robot Framework's parsed suite model supplies the 123 test names and their effective `spec:` tags. The case mapping compares source scenarios and explicit parameter combinations with Robot test bodies. For example, four Robot banner tests exercise eight upstream combinations of viewport and sign-in state. The 203 mapped scenarios measure implementation coverage at that level. Browser-engine parity, every individual assertion, and browser pass rates require separate verification.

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
