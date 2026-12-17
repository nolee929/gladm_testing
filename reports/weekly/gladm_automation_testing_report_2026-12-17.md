# GLADM Weekly Testing Report | December 11–17, 2026

## December 11–17 at a glance

Since the [December 10 report](https://github.com/nolee929/gladm_testing/blob/main/reports/weekly/gladm_automation_testing_report_2026-12-10.md), the end-to-end suite grew from **1,633 to 2,609 Robot test cases**. Seven more work packages (WP-12 to WP-18) add **989 tests**: the 976 new e2e tests and 13 journey tests. With the journeys and form checks, `tests/` now holds **2,799 tests**. For the first time, every test that can run on the local stack ran in one pass: **2,278 tests (the 2,799 less the 521 that run only on the mock) in about three hours on four parallel slots**, with the results posted to Grafana. Every failure from that run has been fixed or explained. The tests also surfaced **20 more findings (15 bugs or flaws and 5 questions)**, and all 20 were forwarded to GLADM feedback on live (#1587–#1606).

- **Coverage:**
  - Work packages WP-12 to WP-18 cover feedback and help; accounts and admin; data and feeds; cross-cutting UI and keyboard; fix specs; the UI changes since last sync; and the role permission matrix and cross-unit checks.
- **Running the tests:**
  - A parallel runner gives each slot its own copy of every demo login and posts one merged result to Grafana.
  - The local stack now creates the test data that a fresh database lacks.
- **Reliability:** tests no longer depend on data left over from earlier runs, and they pass when run in parallel.
- **Still to do:**
  - 521 tests still run only on the mock: the 452 from last week and 69 in the new work packages.
  - Road routing (NIMPT) is still missing locally, and the work packages have not run on live.

## New work packages

WP-12 to WP-16 were written on December 10, WP-17 on December 15, and WP-18 from December 15 to 16, one step at a time. Each work package has its own run script (`scripts/run_wpNN_tests.sh`) and test set (`[wpNN_tests]`), and runs on mock, local and live (read-only).

| WP | Area | Tests | Still mock-only |
| --- | --- | --- | --- |
| 12 | Feedback, the AI assistant, Gunny and help | 102 | 31 |
| 13 | Accounts, sessions, admin and settings | 122 | 4 |
| 14 | Data, feeds and testing tools | 111 | 17 |
| 15 | Cross-cutting UI and keyboard use | 163 | 4 |
| 16 | Fix specs (bugs fixed in GLADM, held fixed) | 64 | 3 |
| 17 | UI changes since the last sync, choose apps, the walk smoke test, and the remaining older specs (CLC2S, LOGSTAT, requests, layout) | 324 | 10 |
| 18 | Roles and units (see below) | 103 | 0 |
| | **Total** | **989** | **69** |

WP-17's 324 includes 39 tests added to older files: 26 in the older e2e suites and 13 in the journeys. WP-18 takes the role and unit checks further, in ten steps:

1. **Permission matrix.** Every API endpoint, called as every demo login.
2. **Cross-unit edits.** Another unit can't change or add a unit's records. It can view them when its role allows.
3. **Real hand-offs between roles.** A TMR, an ADLOG GTR, a mission, a mishap report and an LSR, each passed between the roles that really handle it.
4. **Failed saves.** The TMR wizard and mishap report when a save fails, is slow, loses its answer, or the session ends.
5. **Consistent counts.** A unit's vehicles, people and supply are counted the same on every page.
6. **Exports.** The reports' Excel, CSV and PDF files are checked against the screen.
7. **Hostile text.** Hostile and unusual text, and length limits, in watch log entries, notices and TMR comments.
8. **Broken imports.** Records > Import given broken files: blank cells, repeats, wrong headings, short rows, wrong encodings, over 25 MB.
9. **Time edges.** Daylight-saving change days, the Zulu date rollover, a unit across the date line.
10. **Other browsers.** The walk smoke test and layout sweep in Firefox and Edge.

## The first full run

On December 16, I ran every suite on the local stack in parallel, starting from a freshly reset database:

- **Scale:** 2,278 tests in 80 suite files (all of `tests/` except the 521 mock-only tests), on 4 slots, from 13:04 to 16:09.
- **Result:** **1,834 passed, 78 failed, 366 skipped**, posted to Grafana.
- **Fixes:** I investigated the 78 failures and fixed them. Rerunning the 78 gave 55 passes, 10 skips with a stated reason and 13 failures. Those 13 passed after a second round of fixes.

Nearly all of the failures were problems in the tests, not GLADM bugs:

- **Leftover data.** Tests relied on data left by earlier runs, which a reset database no longer has. They now create what they need and remove it afterwards.
- **Parallel runs.** Slots shared logins or session limits. Each slot now uses its own copy of every login.
- **App wording.** GLADM changed some wording:
  - The consent page now says *DoW Notice and Consent*.
  - "Mark reviewed" became *Reviewed for Approval*.
  - The audit export reports a capped count.

Since the run, **21 of the 366 skipped tests now pass on local**, because the tests create the data the database was missing:

- **Missions under way:** Run Roster and Shift Wheel now get a mission that is under way.
- **GTO publish:** these tests now sign in as the MMCC, and cleanup cancels the published GTO.
- **Federal catalogue (PUB LOG):** turned on locally, with a five-item test edition. That covers LOGSTAT, the Federal Catalogue screen, the LSR line items and the Utilities catalogue tent.

Two of the Tent tests had bugs of their own:

- **Wrong list:** they searched a hidden list.
- **Search box not cleared:** the search box was never really cleared.

The catalogue tent test now sends its request on local, and cleanup takes the request back and deletes it.

## Framework and tooling

- **Parallel runner.** `scripts/run_parallel.sh -j N` spreads the suites across slots. Each slot gets its own copies of the demo accounts (`demo.<role>.wN`), and the merged result is posted to Grafana. It splits large suites, can reset the database first, and shows progress as the run goes.
- **Standalone work-package branches.** The `codex/wp-NN-*-core` branches (WP-01 to WP-16) reuse TAF Core's Selenium clicks and still run without a TAF installation.
- **Local test data.** On a fresh database, the tests now create:
  - a mission under way;
  - a LOGSTAT history and water target for 1st DSB;
  - the IRON TIDE Future ops scenario;
  - the federal catalogue items.

  Cleanup also handles records that can't simply be deleted: published GTOs, missions past approval, and sent Utilities requests.
- **gladm_testing.** `sync-regression-tests-2026-12-17` brings this repo up to date with all of the above (a dry run of its 2,795 tests, which are the 2,799 less TAF's 4 template tests, passes with 0 failures). It adds the local account scripts and the feedback forwarding script, both run with the repo's `.venv`.

## GLADM findings

The tests found 20 more issues. Each was confirmed on the local stack and filed there as feedback, with steps to recreate it and a screenshot. After review, all 20 were forwarded to GLADM feedback on live. Tests these findings block skip with the feedback number and are tagged `app-bug` and `needs-review`.

| Live # | Finding | Area | Type |
| --- | --- | --- | --- |
| 1587 | On a tablet or phone, the Map legends button covers the Layers tab | Map | Bug |
| 1588 | On a tablet, the Time chip covers the last event in "Events in this time range" | Map | Bug |
| 1589 | Report PDFs garble any line with a character the PDF font can't write (e.g. "−") | Reports | Bug |
| 1590 | The morning report's Excel, CSV and PDF show a raw timestamp in "As of" instead of "16 Dec 2026 1753Z" | Reports | Other |
| 1591 | The Equipment availability PDF is 161 pages for 76 rows: 39 columns squeezed onto one page width | Reports | Bug |
| 1592 | A watch log entry with a subject over 125 characters, or comments over 4,000, answers 500 instead of saying what is too long | Watch log | Bug |
| 1593 | The notice board's Subject box accepts 255 characters, but a notice over 250 is refused when posted | Notices | Other |
| 1594 | Records imports don't check a CSV's headings, and refuse a short row in the parser's own words | Imports | Bug |
| 1595 | A CSV saved by Excel (Windows-1252) loses its accented letters: "Renée" is saved as "Ren�e" | Imports | Bug |
| 1596 | An equipment file listing a serial twice saves the vehicle, then overwrites it, and reports "1 added, 1 changed" | Imports | Bug |
| 1597 | In an Excel import, an empty heading cell shifts every value after it one column to the left | Imports | Bug |
| 1598 | The personnel import drops a billet GLADM doesn't list without saying so, and reports "All rows saved" | Imports | Other |
| 1599 | With local time entry on, a time the spring change skips moves an hour back, and the fall change's second 01:30 can't be typed | Time entry | Bug |
| 1600 | Should "today" typed in a Zulu day box be the Zulu day? It is the browser's date, so it can differ from the box's Today button | Time entry | Question |
| 1601 | Should the Daily Master Log's local time be the unit's time, as everywhere else? It is the browser's | Dispatch | Question |
| 1602 | Citation and safety managers can delete whole traffic citations through the API (only System Support should) | Safety API | Bug |
| 1603 | Who may put an approved LSR on a TMR: the supporting unit only, or the requester too? | Requests | Question |
| 1604 | Who sends an ADLOG GTR to MMCC review after the battlespace reviews, and which demo login does it? | Requests | Question |
| 1605 | A save whose answer never arrives is saved twice when the user presses Save again (TMR wizard, mishap report) | Requests, Safety | Bug |
| 1606 | On Unit readiness, should a unit on its own be measured against the whole T/O when its sub-units have none? | Readiness | Question |

With last week's ten (live #1494 and #1520–#1527), 30 findings have now been forwarded.

## Not yet covered on the local stack

Of the 2,609 e2e tests, 521 still run only on the mock: 452 in WP-01 to WP-11 and the base suites (415 and 37, as last week) and 69 in WP-12 to WP-18. Of the 2,278 that run locally, the full run skipped 366 with a stated reason, and 21 of those now pass.

- **Missing services:**
  - Road routing (NIMPT) is still missing. Setting it up needs the NIMPT source, the team's map and terrain bundle, and about 10 GB of memory for the first graph build.
  - Also missing are the MIP solver, the Future ops back end and the AI assistant.
- **Missing data:** an imported fleet schedule, the Amphib scheduler and JIGSAW links, a GCSS-MC extract, ammunition requirements and Utilities records.
- **Mock-only by design:** tests that depend on mock personas, practice data, presets, or writes the local stack can't clean up. WP-11 (93), WP-08 (70) and WP-10 (68) still have the most.

## Next steps

- [x] Push the WP-12 to WP-17 branches and WP-18 through step 10.
- [ ] Push the last seven WP-18 commits (the full-run fixes and local test data) and `sync-regression-tests-2026-12-17`.
- [x] Forward the reviewed findings to GLADM feedback on live (#1587–#1606).
- [ ] Follow the 30 forwarded findings on live, and turn each skipped test back on once its bug is fixed or its question is answered.
- [ ] Run each work package on live with `scripts/run_wpNN_tests.sh live`. Live stays read-only, except the approved offload landing plan.
- [ ] Get the NIMPT source and map bundle so the Route Planner tests can run locally.
- [ ] Make the full parallel run a regular check, posted to Grafana.

*Scope: all automated regression testing branches, from the December 10 report (committed 10:26 PT) through December 17.*
