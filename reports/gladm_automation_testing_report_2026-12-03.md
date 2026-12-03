# GLADM Automated Testing Report

**Date:** December 3, 2026
**Branch:** `e2e-tests` (HEAD `72e6eaf`, plus uncommitted changes to `resources/E2EHelper.py`, `variables/config.resource`, and four new E2E suites)
**Tooling:** Robot Framework 7.5.1 (Python 3.14.4), SeleniumLibrary, headless Chrome

| Run | Scope | Tests | Passed | Failed | Skipped | Result |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| E2E, mock mode | 12 suites in `tests/e2e/` against the GLADM mock UI on `localhost:5190` | 117 | 108 | 9 | 0 | **FAIL (92.3%)** |
| E2E rerun after fixes, mock mode | 4 affected suites (see section 8) | 36 | 34 | 2 | 0 | **FAIL (94.4%)** |
| Dry run | All 39 suites in `tests/`: syntax, imports, and keyword resolution only | 238 | 238 | 0 | 0 | **PASS** |
| Live site | `https://gladm.defconai.dev` | — | — | — | — | **Not run** (see section 1) |

**Update:** after the full run, commit `60bcbb2` fixed the Robot syntax errors behind two of the nine failures. A third failure, `requests-j05`, passed on the rerun with no change to its test. With those three resolved, **6 failures remain** in the full E2E set (see section 8).

---

## 1. Summary

- **E2E suites, mock mode:** 108 of 117 tests passed. The 9 failures are in five suites. Four of those suites are new or were changed in this branch (`e2e_navlinks_phone_tests.robot`, `e2e_phone_shell_tests.robot`, and `e2e_responsive_layout_tests.robot` are uncommitted, and `e2e_requests_board_list_tests.robot` was added in `82fdea4`).
- **All suites, dry run:** all 238 tests parse, every keyword resolves, and all imports load. This covers the 121 tests in the 27 journey suites (`J01`–`J95` and form validation) and the 117 E2E tests.
- **Live site:** not run today. The saved login session had expired. Each E2E test and each journey suite opens a new browser. Now that `PROXY_SERVER` is empty in `variables/config.resource`, every new browser has to sign in with a fresh 6-digit code. A full live run would need more than 100 codes. One live test passed before the run was stopped (`Shell Loads Today With One Banner One Main Landmark And GLADM Branding`). The last complete live run of the journey suites passed 121 of 121 on 2026-11-30 (see `gladm_automation_testing_report_2026-11-30.md`).

---

## 2. Environment

| Item | Value |
| :--- | :--- |
| Mock UI | `vite preview` of `/tmp/opencode/gladm-ui/dist-e2e`, built 2026-12-02 16:05, `version.json` commit `2487d74` |
| Mock flags | `--variable MOCK_MODE:True` |
| E2E mock run | 11:23:06 – 11:39:09 (16 min 3 s) |
| Dry run | `./run_all_tests.sh --dryrun` (7 s) |
| Results | `results/full_mock_e2e_2026-12-03/` and `results/dryrun_2026-12-03/` (`report.html`, `log.html`, `output.xml`) |

> **Note:** `reports/e2e-coverage-plan.md` uses GLADM UI revision `39a5a323c` as its reference, but the mock build tested here reports commit `2487d74`. If the phone-menu and touch-target specs were ported from a newer UI than this build, some failures below may come from the version mismatch rather than the tests. To rule that out, rebuild `dist-e2e` from the reference revision (`npm run build:e2e`) and run the five failing suites again.

---

## 3. E2E Results by Suite (Mock Mode)

| # | Suite | Tests | Passed | Failed | Time | Status |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| 1 | `e2e_apps_shell_tests.robot` | 19 | 19 | 0 | 122 s | **PASS** |
| 2 | `e2e_auth_session_tests.robot` | 13 | 13 | 0 | 64 s | **PASS** |
| 3 | `e2e_missions_dispatch_map_tests.robot` | 9 | 9 | 0 | 72 s | **PASS** |
| 4 | `e2e_navlinks_desktop_tests.robot` | 5 | 5 | 0 | 162 s | **PASS** |
| 5 | `e2e_navlinks_phone_tests.robot` *(new)* | 5 | 2 | 3 | 166 s | **FAIL** |
| 6 | `e2e_palette_notices_tests.robot` | 11 | 11 | 0 | 101 s | **PASS** |
| 7 | `e2e_phone_shell_tests.robot` *(new)* | 7 | 5 | 2 | 27 s | **FAIL** |
| 8 | `e2e_request_contact_tests.robot` *(new)* | 4 | 4 | 0 | 20 s | **PASS** |
| 9 | `e2e_request_detail_tests.robot` | 4 | 4 | 0 | 25 s | **PASS** |
| 10 | `e2e_requests_board_list_tests.robot` | 12 | 10 | 2 | 76 s | **FAIL** |
| 11 | `e2e_requests_tmr_gtr_lsr_tests.robot` | 8 | 7 | 1 | 57 s | **FAIL** |
| 12 | `e2e_responsive_layout_tests.robot` *(new)* | 20 | 19 | 1 | 70 s | **FAIL** |
| | **Total** | **117** | **108** | **9** | **16 min** | **92.3%** |

---

## 4. Failures

Each failure is assigned to one of three categories:
- **Test defect:** the failure comes from the Robot code itself.
- **Possible app or build mismatch:** the assertion ran correctly, and the page differed from what the spec expects.
- **Needs triage:** the cause isn't clear from the failure message.

### 4.1 Phone navigation (`e2e_navlinks_phone_tests.robot`): 3 failures, possible app or build mismatch

| Test | Spec | Message |
| :--- | :--- | :--- |
| Records Links Render From The Phone Menu | `navlinks-phone-records` | Role element not found within 15.0 s: `heading` named `Home` in `[data-slot="nav-sheet"]` at `/protected/today` |
| Supply And Reports Links Render From The Phone Menu | `navlinks-phone-supply-reports` | Same as above at `/protected/today` |
| Admin And Help Links Render From The Phone Menu | `navlinks-phone-admin-help` | Same as above at `/protected/itemeyes` |

All three fail in the same place. The new `drill()` step in `E2EHelper._collect_sheet_links_current_app` opens a section of the phone menu and waits for a heading that matches the row's label (`Home`). In this build, the sheet showed no such heading within 15 s. The other two tests in this suite passed, `Transport Links Render From The Phone Menu` and `System Support Can Open Each Admin Only Page From Phone Navigation`, so the sheet itself opens.

### 4.2 Phone touch targets (`e2e_phone_shell_tests.robot`, spec `phone`): 2 failures, possible app or build mismatch

| Test | Message |
| :--- | :--- |
| Menu Targets Fit At Section Group And Page Levels | `Dismiss tip` button is 32 × 32 px, below the 44 × 44 px minimum |
| Account Menu Has Phone Sized Targets | Every account-menu item (`Your roles`, `System`, `Light`, `Dark`, `Take the 5-minute tour`, and so on) is 263 × 32 px, below the 44 px minimum height |

These are real measurements, taken at a 390 px wide viewport. Either this build doesn't have the phone sizing the spec expects, or the account menu and the tip button really are too small on phones. Either way, these are worth reporting as accessibility findings.

### 4.3 Request board (`e2e_requests_board_list_tests.robot`): 2 failures

| Test | Spec | Category | Message |
| :--- | :--- | :--- | :--- |
| Declined Column Opens From A Narrow Strip And Folds Again | `requests-board-header` | **Test defect, fixed in `60bcbb2`** | `String '${strip}' used with invalid index 'data-collapsed=""'` |
| Saved Views Restore Flag Type And Sort Across Navigation And Reload | `requests-saved-views` | **Test defect, fixed in `60bcbb2`** | `Element Attribute Value Should Be` failed after retrying for 5 s: `Element with locator 'true' not found` |

- **Declined column:** lines 66 and 72 contained `css:${strip}[data-collapsed=""]`. Robot reads `[...]` right after a variable as item access. The bracket is now escaped (`css:${strip}\[data-collapsed=""]`).
- **Saved views:** Robot variable names ignore case. In `Verify Request Filters`, the argument `${flagged}` (value `true`) hid the suite variable `${FLAGGED}`, which holds the locator, so the keyword looked for an element named `true`. The argument is now `${flagged_state}`.

Both tests passed on the rerun (section 8).

### 4.4 GTR review queue (`e2e_requests_tmr_gtr_lsr_tests.robot`): 1 failure, intermittent (passed on rerun)

| Test | Spec | Message |
| :--- | :--- | :--- |
| Requests J05 Battlespace Review Queue Sorted By Departure Rejects With Reason And Tracks Status | `requests-j05` | `'[]' should not be empty.` |

A collection the test expected to contain items (probably the review-queue rows) was empty. The test passed on the rerun with no change to it, so the failure is intermittent. The cause hasn't been confirmed. One possibility is that the test reads the queue before its rows have loaded; if so, waiting for the first row before reading the queue would fix it.

### 4.5 Desktop rail at 1024 px (`e2e_responsive_layout_tests.robot`): 1 failure, possible app or build mismatch

| Test | Spec | Message |
| :--- | :--- | :--- |
| Desktop Rail Labels Fit At 1024 | `mobile-layout` | Labels that overflow the rail: `Requests`, `Transport`, `Equipment`, `Personnel` |

At a 1024 px viewport, four desktop rail labels are wider than the rail. The other 19 responsive-layout tests passed.

---

## 5. Dry Run (All 39 Suites)

`./run_all_tests.sh --dryrun` passed **238 of 238** tests. Every suite parses and every keyword and import resolves, including the four uncommitted E2E suites and the new keywords in `resources/E2EHelper.py`: `Set Touch Viewport`, `Walk Phone Nav Area`, and `Verify Admin Only Phone Nav Links`.

| Group | Suites | Tests |
| :--- | :---: | :---: |
| Journey suites (`tests/j*.robot`) and form validation | 27 | 121 |
| E2E suites (`tests/e2e/`) | 12 | 117 |
| **Total** | **39** | **238** |

A dry run doesn't open a browser, so it doesn't show whether the 121 journey tests still pass against the live site.

---

## 6. Live-Site Run: Status and Next Steps

- The live run reached Keycloak and signed in once with an OTP. The second test then asked for a new code because the new browser had no session.
- The earlier way of sharing one login across browsers, `/tmp/opencode/gladm_proxy.py` on port 8899, has been turned off in `variables/config.resource`. It wasn't turned back on for this run.
- **Since this run:** commit `7c9b42a` adds `resources/SessionCookies.py`. After one sign-in, the session cookies are saved with all their attributes, and each new browser restores them, so a live run needs one OTP and no proxy. GLADM's own sign-out and idle timeout still apply. This has been tested locally in Chrome but not yet against the live site.

---

## 7. Recommended Follow-Ups

1. ~~Fix the Robot syntax defects in the board suite.~~ Done in `60bcbb2` (section 8).
2. Rebuild the mock UI from the reference revision (`39a5a323c`) and rerun the remaining failing specs:
   `--variable MOCK_MODE:True --include spec:navlinks-phone-records --include spec:navlinks-phone-supply-reports --include spec:navlinks-phone-admin-help --include spec:phone --include spec:mobile-layout`
3. Watch `requests-j05` in future runs. If it fails again, check whether the test reads the review queue before its rows load.
4. If the touch-target and rail-label failures remain on the reference build, report them as UI accessibility defects.
5. ~~Set up a way to sign in once for a whole live run without the proxy.~~ Done in `7c9b42a`. Next, run all 39 suites against the live site with one OTP.

---

## 8. Syntax Fixes and Rerun (Commit `60bcbb2`)

After the full run, every Robot file was checked for errors that a dry run can't catch: syntax that parses but fails or misbehaves when the test runs. Robocop 9.5.0 was used along with a scan for variables whose names collide.

### 8.1 Fixes

| Problem | Where | Effect before the fix |
| :--- | :--- | :--- |
| Literal `[` right after a variable, read as item access | `e2e_requests_board_list_tests.robot:66, 72` | `Declined Column Opens From A Narrow Strip And Folds Again` failed |
| Argument `${flagged}` hid the `${FLAGGED}` locator | `e2e_requests_board_list_tests.robot`, `Verify Request Filters` | `Saved Views Restore Flag Type And Sort Across Navigation And Reload` failed |
| `'${var}'` inside an `IF` or `Set Variable If` condition | 16 conditions in `resources/common.resource`, `resources/e2e_fixtures.resource`, `resources/pages/login_page.resource`, `resources/pages/navigation_page.resource`, and two E2E suites | A value containing a quote or a line break made the condition invalid Python. Confirmed for `.env` parsing: a password containing `'` stopped sign-in with `Invalid IF condition ... unterminated string literal`. |
| Deprecated `Force Tags` | 6 E2E suites | Deprecation warnings, and the setting will stop working in a future Robot release |
| Deprecated `Exit For Loop If` | `e2e_missions_dispatch_map_tests.robot`, `e2e_requests_tmr_gtr_lsr_tests.robot` | Same as above. Replaced with `IF ... BREAK`. |
| Local variables named like suite variables (`${board}`, `${sheet}`) | Board suite and phone shell suite | No failures yet, but the suite variable was replaced for the rest of the test. Renamed. |
| Trailing `=` in URL pattern arguments | `e2e_missions_dispatch_map_tests.robot:255, 266` | No failures yet, but Robot could read the value as a named argument. Now escaped as `\=`. |

About 790 Robocop findings were style only (line length, blank lines, documentation, suggestions to use `VAR`) and were left alone. The dry run still passes 238 of 238.

### 8.2 Rerun of the Affected Suites (Mock Mode)

| Suite | Tests | Passed | Failed | Before the fixes |
| :--- | :---: | :---: | :---: | :---: |
| `e2e_requests_board_list_tests.robot` | 12 | 12 | 0 | 10 / 12 |
| `e2e_phone_shell_tests.robot` | 7 | 5 | 2 | 5 / 7 |
| `e2e_missions_dispatch_map_tests.robot` | 9 | 9 | 0 | 9 / 9 |
| `e2e_requests_tmr_gtr_lsr_tests.robot` | 8 | 8 | 0 | 7 / 8 |
| **Total** | **36** | **34** | **2** | **31 / 36** |

The two phone-shell failures are the touch-target measurements in section 4.2, not syntax errors. `requests-j05` passed with no change to its test (section 4.4).

### 8.3 Remaining Failures in the Full E2E Set

| Spec | Section | Category |
| :--- | :--- | :--- |
| `navlinks-phone-records`, `navlinks-phone-supply-reports`, `navlinks-phone-admin-help` | 4.1 | Possible app or build mismatch |
| `phone` (2 tests) | 4.2 | Possible app or build mismatch, or UI accessibility defect |
| `mobile-layout` (`Desktop Rail Labels Fit At 1024`) | 4.5 | Possible app or build mismatch |
