# GLADM Weekly Testing Report | November 25–December 3, 2026

Hi all,

Since the November 24 update, I expanded GLADM’s automated coverage from **63 to 88 user guides** and from **111 to 121 test cases**. The November 30 live run recorded **121 of 121 passing tests across 27 suites**. I also added a single command for running the full suite and committed **65 additional end-to-end test cases** on the `e2e-tests` branch. [November 24 baseline](https://github.com/nolee929/gladm_testing/blob/main/reports/weekly/gladm_automation_testing_report_2026-11-24.md) · [November 30 live report](https://github.com/nolee929/gladm_testing/blob/main/reports/test_runs/gladm_automation_testing_report_2026-11-30.md) · [End-to-end branch changes](https://github.com/nolee929/gladm_testing/compare/main...e2e-tests)

## Guide alignment and live execution

- **Expanded coverage.** I added a Page Object and a 10-case suite covering 25 newly published guides. It covers Sustainment, Movement Control, Reception (RSOI), Maritime / Force Flow, Engineering & Health, Command Dashboard, Personal Tasks, and Data Sync / Conflicts. I also aligned existing tests with updates to the Capacity Board, navigation, first sign-in, and **Test as a position**. [Guide coverage and suite changes](https://github.com/nolee929/gladm_testing/blob/main/reports/test_runs/gladm_automation_testing_report_2026-11-30.md)
- **Aligned tests with the deployed UI.** I updated Page Objects and form checks for differences found during live execution, including required convoy branch and mission priority selections, request submit and recall confirmations, Capacity Board empty states, and the Dispatch Master Log’s revised search and review controls. All 27 suites passed in Chrome against GLADM release `2026.11.30-T1`, including authenticated workflows and form validation. [Live results and UI findings](https://github.com/nolee929/gladm_testing/blob/main/reports/test_runs/gladm_automation_testing_report_2026-11-30.md)

## Test runner and sign-in

- **Consolidated execution and reporting.** PR #1 merged `./run_all_tests.sh` into `main`. It discovers the Robot suites, accepts filters, prints individual test results, and writes a combined HTML report, detailed log, and XML output. Chrome now defaults to headless mode, with a visible-browser override and terminal entry for one-time codes when needed. The PR records a **121-case dry run** and verification of the visible-browser override. [PR #1](https://github.com/nolee929/gladm_testing/pull/1) · [Headless OTP handling](https://github.com/nolee929/gladm_testing/commit/0dc56e66bf4ca687736e863ee841047d4d7fd3ab)
- **Updated the J11 consent checks.** The DoD notice and Keycloak redirect tests now start at the login page. Shared browser setup accepts a starting URL and applies onboarding preferences for the configured test account. `codex/j11-login-endpoint` and `main` point to the same commit. [J11 change](https://github.com/nolee929/gladm_testing/commit/8d6f09c877c051ab1cd97bd62d2e6b90f87e563c)

## End-to-end expansion in progress

I added **65 test cases across six Robot suites** on `e2e-tests`. They cover the app shell and accessibility, sign-in and session behavior, missions and dispatch, maps, desktop navigation, command search and notices, and TMR, GTR, and LSR workflows. The branch also adds shared fixtures for local mock and live modes, browser helpers, and TAF configuration. This work is pending merge, and I found no recorded run for the branch commit. The **121/121 live result** applies to the November 30 suite. [December 3 end-to-end commit](https://github.com/nolee929/gladm_testing/commit/54ca02cbd5909b6fadaf098fe3e9b6a8c2f90381)

*Reporting scope includes all four current GitHub branches. Shared changes across `main`, `e2e-tests`, `codex/j11-login-endpoint`, and `codex/single-test-runner` are counted once.* [Repository branches](https://github.com/nolee929/gladm_testing/branches)
