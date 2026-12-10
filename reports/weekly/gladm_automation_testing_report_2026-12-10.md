# GLADM Weekly Testing Report | December 4–10, 2026

## December 4–10 at a glance

Since the [December 3 report](https://github.com/nolee929/gladm_testing/blob/main/reports/weekly/gladm_automation_testing_report_2026-12-03.md), the end-to-end suite grew from **65 to 1,633 Robot test cases**, organized into 11 work packages (WP-01 to WP-11). All 11 now run against a local GLADM developer stack as well as the mock, and a dry run of every suite passes with **0 failures**. Along the way the tests surfaced **10 GLADM bugs**. Nine were forwarded to GLADM feedback on live, and all 11 work-package branches are pushed.

- **Coverage:** a **118-case E2E port**, a full Playwright-to-Robot case inventory, and the 11 work-package suites.
- **Running the tests:** a GitLab CI pipeline, a local-stack target with demo logins for every role, and a workflow that turns confirmed findings into GLADM feedback.
- **Reliability:** sign-in, pop-up and announcement handling, Windows one-time codes, and the 4 Dec gladm/ui guide sync.
- **Still to do:** 415 work-package tests still run only on the mock, and the work packages have not yet run on live.

## Work packages on the local stack

I added 1,392 tests in 11 work packages on December 7. Each one builds on the previous WP's branch. From December 8 to 10, I got each package running on the local developer stack. I fixed every failure from each package's first local run, either in the test or by skipping the test with a stated reason when the local stack lacks the data or service it needs. Each WP has its own run script (`scripts/run_wpNN_tests.sh`) and test set (`[wpNN_tests]`).

| WP | Area | Tests | First-run failures fixed | Moved from mock-only to local | Still mock-only |
| --- | --- | --- | --- | --- | --- |
| 01 | Requests and request forms | 78 | all | all | 0 |
| 02 | TMR, GTR, LSR, split requests | 65 | all | 19 | 5 |
| 03 | Missions, dispatch, routes, tracking | 136 | 10 | 4 | 47 |
| 04 | Map | 108 | 7 | 15 | 31 |
| 05 | Future ops, part 1 | 39 | 7 | 0 | 16 |
| 06 | Future ops, part 2 | 92 | 8 | 3 | 38 |
| 07 | Fleet and War Reserve | 133 | 25 | 2 | 47 |
| 08 | Records, catalogue, units, tags | 222 | 36 | 2 | 70 |
| 09 | Availability, capacity, reports | 177 | 47 | 6 | 0 |
| 10 | Supply, LOGSTAT, LogC2, MEU | 167 | 34 | 4 | 68 |
| 11 | Utilities, motor pool, naval, safety, watch log | 175 | 25 | 1 | 93 |
| | **Total** | **1,392** | | | **415** |

The other 241 e2e tests (app shell, sign-in, palette, phone shell) carried over from the earlier end-to-end suite on December 4. Of those, 37 also remain mock-only. On WP-11's branch, which contains all the others, a dry run of every e2e suite passes: 1,633 tests, 0 failures.

## Framework and tooling

- **Sign-in.** Sign-in now starts at `/login` and accepts the DoD notice only when it appears, because GLADM skips it while an earlier consent is remembered. The password no longer appears in logs (PRs #11 and #13).
- **Pop-ups and announcements.** Announcements are acknowledged rather than snoozed, and pop-ups are checked inside the page, which is faster and logs no false failures (PRs #5, #6 and #9). Protected form tests sign in first, and their checks match the live app (PR #7).
- **Setup.** The saved session stays with the tests (PR #8). The one-time code can be typed on Windows too (PR #12), and popup settings use the `.env` username (PR #10). A setup check now verifies a new machine, and axe-core ships with the tests.
- **CI.** A GitLab CI pipeline runs every suite under `tests/`. The e2e suites run on live wherever that is read-only.
- **Local stack target.** The suites run against the GLADM developer stack, with prepared test data. Writes are gated by `ALLOW_WRITES` and cleaned up after each run.
- **Role logins.** There is a local demo login for each of 29 roles. Role-specific tests sign in as the matching role.
- **E2E coverage.** PR #14 ported **118 missing scenarios and viewport variants**. It also added a [case inventory](https://github.com/nolee929/gladm_testing/blob/main/reports/e2e-case-inventory.csv) that maps all 1,975 upstream Playwright cases to Robot: 321 mapped, 18 to extend and 1,631 still to create or trace.
- **Updates for the deployed UI.** `sync-ui-2026-12-04` updates the tests for the 4 Dec gladm/ui guides and specs. `fix-test-as-switch` waits for Test as to finish switching before the next step; this fixes a failure seen on live at 768×1024. Both branches are still open.
- **Shared fixes.** These helped every suite:
  - Accessible names leave out hidden parts.
  - An element the page has removed counts as gone.
  - Drags send the mouse button.
  - A covered control skips with its bug number instead of failing.
  - The “You're now in…” notice is closed before checking the page layout.
  - The maps work again in Chrome 159.

## GLADM bugs found

The tests found 10 GLADM bugs. Each was confirmed on the local stack and filed there as feedback with its steps to recreate it and, where the problem shows on screen, screenshots. After review, nine were forwarded to GLADM feedback on live; #10 was closed as Won't do. Tests these bugs block skip with the bug number and are tagged `app-bug` and `needs-review`.

| Local # | Live # | Bug | Area | Screenshots |
| --- | --- | --- | --- | --- |
| 4 | 1494 | On a 360 px phone, the account menu is pushed off the top bar while a service shows as down | Phone shell | 1 |
| 6 | 1524 | A mission saved with no organization or status can never be deleted (500) | Missions API | API only |
| 7 | 1525 | Posting a transportation request with no type answers 500, not 400 | Requests API | API only |
| 8 | 1526 | On phones and tablets, the Map legends button covers the map sheet's tabs | Map | 1 |
| 9 | 1527 | Escape in a commander box's suggestions closes the whole Send for approval dialog | Missions | 2 |
| 10 | — | Clearing the LOGSTAT grid box before typing empties Location | LOGSTAT | Won't do |
| 11 | 1520 | Fill shortfall focuses Add to plan under the sticky footer | Future ops | — |
| 12 | 1521 | The Base map picker covers the Future ops map's Layers button | Future ops | 1 |
| 13 | 1522 | The Capacity board can't calculate allocation for a unit with its sub-units (about 150 movers) | Capacity | 2 |
| 14 | 1523 | On a phone, the T/O's “Not on the T/O” card leaves out grade and MOS | Records | 2 |

#11 did not reproduce in a retry on December 10, at desktop or phone size, so it has no screenshot.

## Not yet covered on the local stack

Of the e2e tests, 452 still run only on the mock: 415 in the work packages and 37 in the base suites. Others run locally but skip with a stated reason. The causes fall into two groups.

- **Missing services:** road routing (NIMPT), the MIP solver, so Future ops COAs cannot be solved or exported. Also missing are the Future ops back end and the AI assistant.
- **Missing data:** an imported fleet schedule (the ONR scheduler files are not on the machine). Also missing are the Amphib scheduler and JIGSAW links, LOGSTAT usage history, a GCSS-MC extract, ammunition requirements and Utilities records.
- **Mock-only by design:** tests that depend on mock personas, practice data, presets, or writes the local stack cannot clean up. WP-11 (93), WP-08 (70) and WP-10 (68) have the most.

## Next steps

- [x] Push the 11 work-package branches (`e2e/wp-01-requests` to `e2e/wp-11-utilities`).
- [ ] Run each work package on live with `scripts/run_wpNN_tests.sh live`. Live stays read-only, except the approved offload landing plan.
- [x] Forward the reviewed bugs to GLADM feedback on live (live #1494 and #1520–#1527).
- [ ] Follow the forwarded bugs on live, and turn each skipped test back on once its bug is fixed.
- [ ] Decide whether to add road routing, the MIP solver, an ONR fleet schedule and the AI assistant to the local stack. Doing so would let more of the 452 mock-only tests run locally.

*Scope: all automated regression testing branches, from the December 3 report (committed 12:21 PT) through December 10.*
