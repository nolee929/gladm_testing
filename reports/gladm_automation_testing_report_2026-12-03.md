# GLADM Automated Testing Report

**Date:** December 3, 2026
**Branch:** `e2e-tests` (HEAD `72e6eaf`, plus uncommitted changes to `resources/E2EHelper.py`, `variables/config.resource`, and four new E2E suites)
**Tooling:** Robot Framework 7.5.1 (Python 3.14.4), SeleniumLibrary, headless Chrome

| Run | Scope | Tests | Passed | Failed | Skipped | Result |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| E2E, mock mode | 12 suites in `tests/e2e/` against the GLADM mock UI on `localhost:5190` | 117 | 108 | 9 | 0 | **FAIL (92.3%)** |
| Dry run | All 39 suites in `tests/`: syntax, imports, and keyword resolution only | 238 | 238 | 0 | 0 | **PASS** |
| Live site | `https://gladm.defconai.dev` | — | — | — | — | **Not run** (see section 1) |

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
| Declined Column Opens From A Narrow Strip And Folds Again | `requests-board-header` | **Test defect** | `String '${strip}' used with invalid index 'data-collapsed=""'` |
| Saved Views Restore Flag Type And Sort Across Navigation And Reload | `requests-saved-views` | Needs triage | `Element Attribute Value Should Be` failed after retrying for 5 s: `Element with locator 'true' not found` |

- **Declined column:** lines 66 and 72 contain `css:${strip}[data-collapsed=""]`. Robot reads `[...]` right after a variable as item access. Escape the bracket (`css:${strip}\[data-collapsed=""]`) or define the full selector as a separate variable.
- **Saved views:** the keyword received the string `true` where it expected a locator. That points at how arguments reach `Element Attribute Value Should Be` (around lines 181, 249, and 262), not at the page. The test log in `results/full_mock_e2e_2026-12-03/log.html` shows which call failed.

### 4.4 GTR review queue (`e2e_requests_tmr_gtr_lsr_tests.robot`): 1 failure, needs triage

| Test | Spec | Message |
| :--- | :--- | :--- |
| Requests J05 Battlespace Review Queue Sorted By Departure Rejects With Reason And Tracks Status | `requests-j05` | `'[]' should not be empty.` |

A collection the test expected to contain items (probably the review-queue rows) was empty. Check whether the mock fixtures in this build include GTRs that are waiting for battlespace review.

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
- To run the journey suites and the E2E suites against the live site again, the framework needs a way to reuse one login across browsers without the proxy, or a fresh OTP for each browser.

---

## 7. Recommended Follow-Ups

1. Fix the Robot syntax defect in `Declined Column Opens From A Narrow Strip And Folds Again`, then rerun `--include spec:requests-board-header`.
2. Rebuild the mock UI from the reference revision (`39a5a323c`) and rerun the failing specs:
   `--variable MOCK_MODE:True --include spec:navlinks-phone-records --include spec:navlinks-phone-supply-reports --include spec:navlinks-phone-admin-help --include spec:phone --include spec:mobile-layout --include spec:requests-saved-views --include spec:requests-j05`
3. Triage `requests-saved-views` (wrong argument passed as a locator) and `requests-j05` (empty review queue) using `log.html`.
4. If the touch-target and rail-label failures remain on the reference build, report them as UI accessibility defects.
5. Set up a way to sign in once for a whole live run without the proxy, then run all 39 suites live.
