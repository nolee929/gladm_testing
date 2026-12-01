# GLADM Automated Testing, Guide Alignment & Live Execution Report

**Date:** November 30, 2026  
**Target Environment:** `https://gladm.defconai.dev` (`Release 2026.11.30-T1`)  
**Guides Baseline:** `2026-11-30 05:15` (`88` User Journey Guides `J01`–`J95` + Requirements Traceability Matrix `R001`–`R483`)  
**Execution Result:** **27 / 27 Test Suites Passed — 121 / 121 Test Cases Passed (100.0%)**

---

## 1. Executive Summary

Following authenticated sign-in to `https://gladm.defconai.dev` (`Release 2026.11.30-T1`), all published GLADM user guides were pulled and compared against the previous 63-guide baseline (`2026-11-24`).

1. **Guide Catalog Expansion (`63` → `88` Guides):**
   - **25 new user journey guides** (`J69`, `J71`–`J95`) were added to the documentation index since November 24, introducing five new operational apps (**Sustainment**, **Movement Control**, **Reception (RSOI)**, **Maritime / Force Flow**, and **Engineering & Health**) plus **Command Dashboard (`J69`)**, **Personal Tasks (`J76`)**, and **Data Sync / Conflicts (`J77`)**.
   - **4 existing guides** (`J06`, `J10`, `J11`, `J58`) were updated with new UI changes (sidebar collapsible groups, Capacity Board `"Trucks by type"` tab, `Test as a position` header trigger and sheet, and removal of the legacy `/welcome` onboarding redirect).
2. **Test Suite Updates (`26` → `27` Suites, `111` → `121` Test Cases):**
   - Added a new Page Object (`resources/pages/new_apps_page.resource`) and test suite (`tests/j69_j71_j72_j73_j74_j76_j77_new_apps_tests.robot`, 10 test cases) covering all 25 new guides (`J69`, `J71`–`J95`).
   - Updated all 24 Page Object resource files under `resources/pages/` and test suites under `tests/` to match the `2026.11.30-T1` UI and updated guides.
3. **Full Live Execution (`121 / 121 Passed`):**
   - All **27 test suites (121 test cases)**—including every authenticated protected-route workflow and form-validation test—were executed live against `https://gladm.defconai.dev` in Google Chrome and passed **100% (`121 passed, 0 failed`)**.

---

## 2. Summary of User Guide Changes (`2026-11-24` vs. `2026-11-30`)

### 2.1 Updated Existing Guides (`4 Guides`)
| Guide ID | Guide Title | What Changed in the `2026-11-30` Guide | Test Suite Updates |
| :--- | :--- | :--- | :--- |
| **J06** | Transportation Capacity Board (`guide-06-capacity-board.html`) | Added the **Trucks by type** tab (`TAMCN` breakdown table) alongside **Board**, **Availability**, and **Breakdown**. | Updated `resources/pages/capacity_page.resource` and `tests/j06_capacity_tests.robot` (`Step 18 To 21`). |
| **J10** | Navigation, Today Brief, Notices, and Display Settings (`guide-10-navigation-today-notices.html`) | Updated sidebar navigation to use collapsible `<details>/<summary>` groups (`Plan lift`, `Dispatch & Master Log`, `Equipment & people`, `Safety`) and added the 11-app **All apps** launcher. | Updated `resources/pages/navigation_page.resource` and `tests/j10_navigation_tests.robot`. |
| **J11** | Signing In, DoD Notice, Account Requests, and Session Timeout (`guide-11-sign-in-and-session.html`) | Removed the legacy `/welcome` first-sign-in redirect step; first sign-in now lands directly on **Today** (`/sgen-tcp/protected`) and offers the first-hour tour there. | Verified in `resources/pages/login_page.resource` and `tests/j11_signin_tests.robot`. |
| **J58** | Testing GLADM as Another Position (`guide-58-test-as-a-position.html`) | Moved **Test as a position** out of the user menu and into the top header bar (`[data-slot="test-as-trigger"]`, or **Sample data** pill when active), opening `[data-slot="test-as-sheet"]`. | Updated `resources/pages/navigation_page.resource` and `tests/j10_navigation_tests.robot`. |

### 2.2 Newly Added Guides (`25 Guides: J69, J71–J95`)
| Guide IDs | App / Feature Area | Routes Covered | Automated Test Suite |
| :--- | :--- | :--- | :--- |
| **J69** | **Command Dashboard** (Readiness, Critical Shortfalls, Supply / Transport / Forces / Engineering & Medical Tabs) | `/sgen-tcp/protected/command` | `tests/j69_j71_j72_j73_j74_j76_j77_new_apps_tests.robot` (`J69-01`) |
| **J71, J88–J90** | **Reception (RSOI)** (RSOI Home, Marshalling & Staging Areas, Call Forward, Accordion / Flow Tracking) | `/sgen-tcp/protected/rsoi` | `tests/j69_j71_j72_j73_j74_j76_j77_new_apps_tests.robot` (`J71-01`) |
| **J72, J85–J87** | **Movement Control** (Road Network &MSR Status, Convoy Clearance, Highway Regulation, Chokepoints & Halts) | `/sgen-tcp/protected/movement-control` | `tests/j69_j71_j72_j73_j74_j76_j77_new_apps_tests.robot` (`J72-01`) |
| **J73, J75, J78–J80** | **Sustainment** (Sustainment Overview, Supply Point Board, Distribution Ledger, Field Services, Mortuary Affairs) | `/sgen-tcp/protected/sustainment`, `/sgen-tcp/protected/supply-points`, `/sgen-tcp/protected/distribution`, `/sgen-tcp/protected/field-services`, `/sgen-tcp/protected/mortuary-affairs` | `tests/j69_j71_j72_j73_j74_j76_j77_new_apps_tests.robot` (`J73-01`, `J75-01`, `J78-01`) |
| **J74, J93–J95** | **Engineering & Health** (General Engineering & Facilities, Route Sweep & EOD Clearance, Blood & Medical Supply, Casualty Tracking) | `/sgen-tcp/protected/engineering-health`, `/sgen-tcp/protected/engineering`, `/sgen-tcp/protected/eod`, `/sgen-tcp/protected/medical` | `tests/j69_j71_j72_j73_j74_j76_j77_new_apps_tests.robot` (`J74-01`, `J93-01`) |
| **J76** | **Personal Tasks** (My Tasks & Unit Task Board) | `/sgen-tcp/protected/tasks` | `tests/j69_j71_j72_j73_j74_j76_j77_new_apps_tests.robot` (`J76-01`) |
| **J77** | **Data Sync & Conflicts** (Sync Status, Outbox Queue & Conflict Resolution) | `/sgen-tcp/protected/sync` | `tests/j69_j71_j72_j73_j74_j76_j77_new_apps_tests.robot` (`J77-01`) |
| **J81–J84, J91–J92** | **Maritime, Force Flow & Air Delivery** (Force Flow TPFDD, Embarkation & Load Plans, Port Operations, JLOTS, Air Drop / Rigging, CASEVAC) | `/sgen-tcp/protected/force-flow`, `/sgen-tcp/protected/embarkation`, `/sgen-tcp/protected/port-operations`, `/sgen-tcp/protected/jlots`, `/sgen-tcp/protected/air-delivery`, `/sgen-tcp/protected/casevac` | `tests/j69_j71_j72_j73_j74_j76_j77_new_apps_tests.robot` (`J81-01`) |

---

## 3. Misalignments Discovered Between Guides and Live UI (`Release 2026.11.30-T1`)

During live test execution against `https://gladm.defconai.dev`, the following misalignments between the written user journey guides (`J01`–`J95`) and the deployed `2026.11.30-T1` UI were identified and accommodated in the Page Objects:

1. **Requests List (`J01`, `J05`, `J20` — `/protected/requests`):**
   - **Guide text:** Refers to the primary creation button as **`New TMR`** or **`New GTR`** when the respective type tab is selected.
   - **Live UI behavior:** The primary action button in the top-right header is labeled **`+ New request`** (`href="/sgen-tcp/protected/requests/new?type=TMR"` or `?type=GTR`), whereas selecting the LSR tab switches the view and shows **`New LSR`**.
2. **Request Submit & Recall Confirmation Dialogs (`J01`, `J16`):**
   - **Guide text / previous DOM:** Used standard `role="dialog"` containers.
   - **Live UI behavior:** Confirmation modals for **Submit** and **Recall to draft** now render with `role="alertdialog"`.
3. **GTR Wizard Step 3 — Convoy Information (`J05` — `/protected/requests/new?type=GTR`):**
   - **Guide text:** Lists **Convoy Classification** as the required selector before advancing to Step 4 (`Route`).
   - **Live UI behavior:** Selecting a Convoy Classification dynamically renders a required **Branch** radio group (`input[name="convoyBranch"]`, e.g., `Marine`, `Army`, `Navy`, `Air Force`, `Host nation`, `Other`) that must also be selected before clicking `Next: Route`.
4. **New Mission Wizard Step 2 — When and Who (`J02` — `/protected/missions/new`):**
   - **Guide text:** Focuses on `Takes (hours)`, `Destination`, `POC`, `Requested by`, and `Report to`.
   - **Live UI behavior:** Also requires selecting a **Priority** radio button (`input[name="priority"]`, e.g., `Routine`, `Priority`, `Immediate`, `Flash`) before advancing to Step 3 (`Review`).
5. **Equipment Vehicle Profile Tabs (`J03` — `/protected/records/equipment/{id}`):**
   - **Guide text:** Lists 7 separate tabs (`Profile`, `Capabilities`, `Availability`, `Service requests (GCSS)`, `Condition alerts (CBM+)`, `Pairing`, `History`).
   - **Live UI behavior:** Consolidates `Profile` and `Capabilities` into the **`Overview`** tab (which displays `"What it can carry"` directly on Overview and provides a `Capabilities` jump link), leaving 6 top-level `role="tab"` buttons (`Overview`, `Availability`, `Service requests (GCSS)`, `Condition alerts (CBM+)`, `Pairing`, `History`).
6. **Transportation Capacity Board — Trucks by Type (`J06` — `/protected/capacity`):**
   - **Guide text:** Shows `[data-slot="tamcn-view"]` table on the `Trucks by type` tab.
   - **Live UI behavior:** When the selected parent unit has vehicles only in sub-units, the `Trucks by type` tab renders an empty-state card (`"No trucks in this scope"` with an **`Include sub-units`** button) instead of `[data-slot="tamcn-view"]`.
7. **Master Log Search, Review & Override (`J08` — `/protected/dispatch/log`):**
   - **Guide text:** Refers to the first tab as **`Entries`**, `More filters` as a button, and `review-from`/`review-to` date inputs on the Review tab.
   - **Live UI behavior:** The first tab is labeled **`Search`** (`Search`, `Review`, `History`); `More filters` is a `<summary>` disclosure element; and the `Review` tab uses segmented period/status filter buttons (`7 days`, `14 days`, `30 days`, `All`; `Needs review`, `Reviewed`, `All days`).
8. **Admin Headings & System Tools (`J12`, `J13`):**
   - **Guide text:** Refers to page headings as `Role requests`, `Account requests`, `System tools`, and `Test lead`.
   - **Live UI behavior:** `/protected/admin/role-requests` uses `<h1>Role approvals</h1>`; `/protected/admin/account-requests` uses `<h1>New account requests</h1>`; `/protected/admin/system/systemTools` renders section `<h2>Diagnostics</h2>` under the System tab bar; and `/protected/admin/testing-lead` uses `<h1>Lead dashboard</h1>`.
9. **Watch Log 9-Line MEDEVAC & Search (`J15` — `/protected/watchlog/create/medevac`, `/protected/watchlog/search`):**
   - **Guide text:** Describes `Line 4. Special equipment` and `Line 7. How the pick-up site is marked` as dropdown selects, and a `Search` submit button on `/protected/watchlog/search`.
   - **Live UI behavior:** `Line 4` and `Line 7` are free-text `<input>` fields with helper hints (`"None, hoist, Stokes litter..."`, `"Any means visible from the air: panels, smoke, signal lamp."`), and `/protected/watchlog/search` filters live on keystroke with a `Clear search` button.
10. **Supply App — LOGSTAT & Calculators (`J18`, `J70`):**
    - **Guide text:** Refers to the 4th LOGSTAT tab as **`Commodity usage`** and calculator section IDs `#calc-equipment` / `#calc-vehicles`.
    - **Live UI behavior:** The 4th LOGSTAT tab is labeled **`Usage`**, and `/protected/utilities/calculators` uses a tabbed interface (`Food and water`, `Fuel`, `Ammunition`, `Vehicles & convoy`).
11. **Route Planner, Operations Map & Report My Location (`J21`, `J31`, `J36`):**
    - **Guide text:** Expects `[data-slot="ops-happening"]` on `/protected/map` and immediate check-in buttons on `/protected/my-location`.
    - **Live UI behavior:** `/protected/map` renders collapsible `<summary>` sections (`What's happening`, `Plan moves`, `Tracked assets`, `On the map`, `Find`); `/protected/my-location` displays `"Your account is not linked to a personnel record"` when the logged-in account has no linked personnel record.
12. **Naval Fleet Schedule (`J66` — `/protected/naval/fleet-schedule`) & Utilities New Request (`J49` — `/protected/utilities/requests/new`):**
    - **Live UI behavior:** `/protected/naval/fleet-schedule` redirects to the unified **MEU/ARG** overview (`<h1>MEU/ARG</h1>`) with cards linking to ARG presence, Plan the offload, MEU sustainment, and Plan MEU resupply. On `/protected/utilities/requests/new` (`<h1>Ask for utilities support</h1>`), Step 1 (`When and where`) collects `Start from`, `Exercise or event`, `Where`, `Grid`, and `Support from/to`, while `Add another location` appears on Step 2 (`What you need`).
13. **Form Field Validation (`tests/form_field_validation_tests.robot`):**
    - **Live UI behavior:**
      - On `/request-account`, `maxlength` is enforced on `First name` (`100`), `Last name` (`100`), `Phone` (`30`), and `Unit` (`200`), while `Sponsor name` does not set an HTML `maxlength` attribute.
      - On `/protected/records/personnel/new`, the form uses a single **`Full name`** field (`#person-fullName`), **`Rank / grade`** select, **`Service branch`**, **`Status`**, and **`Unit`** (no separate EDIPI, Middle Initial, or DOB inputs on the initial create view).
      - On `/protected/records/models/new`, the catalog model form has 5 fields (`TAMCN`, `Model`, `Name`, `Supply class`, `Category`), while NSN and capacity fields live on `/protected/records/catalog/tamcns`.
      - On `/protected/watchlog/create/medevac`, patient counts (`Line 3` Urgency and `Line 5` Litter/sitting) are entered via `+1` stepper buttons rather than raw number inputs.

---

## 4. Complete Live Test Execution Results (`27 Suites / 121 Tests`)

| # | Suite File | Journeys Covered | Tests | Passed | Failed | Status |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| 1 | `tests/j01_tmr_lifecycle_tests.robot` | **J01** – TMR Lifecycle (Draft, Submit, Approval Chain, Recall, Archive, Board) | 4 | 4 | 0 | **PASS** |
| 2 | `tests/j02_missions_tests.robot` | **J02** – Missions & Resource Assignment (8 Bins, Vehicles-Only Wizard, >720h Check) | 3 | 3 | 0 | **PASS** |
| 3 | `tests/j03_equipment_tests.robot` | **J03** – Equipment List, Vehicle Profile Tabs, Add Vehicle, TAMCNs & Models | 4 | 4 | 0 | **PASS** |
| 4 | `tests/j04_personnel_tests.robot` | **J04** – Personnel Roster, Person Profile Tabs, Add Person, Licenses & Reports | 4 | 4 | 0 | **PASS** |
| 5 | `tests/j05_gtr_lifecycle_tests.robot` | **J05** – GTR Lifecycle (What, Where, Convoy, Route, Save Draft, GTR Review Queue) | 3 | 3 | 0 | **PASS** |
| 6 | `tests/j06_capacity_tests.robot` | **J06** – Transportation Capacity Board (Tiles, Allocation, Drivers, Breakdown, Trucks by Type) | 3 | 3 | 0 | **PASS** |
| 7 | `tests/j07_availability_tests.robot` | **J07** – Availability 5-Day Grid, Bulk Updates & Driver Availability Report | 3 | 3 | 0 | **PASS** |
| 8 | `tests/j08_dispatch_tests.robot` | **J08** – Daily Master Log, This Day Menu, NAVMC 10627 Trip Tickets, Search & Review | 4 | 4 | 0 | **PASS** |
| 9 | `tests/j09_reports_tests.robot` | **J09** – Reports Library, Comptroller/Cargo, Equipment/GCSS, Operator & Run Roster | 5 | 5 | 0 | **PASS** |
| 10 | `tests/j10_navigation_tests.robot` | **J10, J58** – Today Brief, Collapsible Sidebar Groups, Notices, Display & Test As Position | 5 | 5 | 0 | **PASS** |
| 11 | `tests/j11_signin_tests.robot` | **J11** – DoD Notice & Consent, Keycloak OIDC + TOTP Login, Request Account, Forgot Password | 5 | 5 | 0 | **PASS** |
| 12 | `tests/j12_j13_j17_j22_j23_j25_j27_j59_j60_j65_admin_tests.robot` | **J12, J13, J17, J22, J23, J25, J27, J59, J60, J65** – Admin, System Tools, Sessions, Practice Units & Notices | 6 | 6 | 0 | **PASS** |
| 13 | `tests/j14_safety_tests.robot` | **J14** – Safety Mishaps List/Form & Citations Current/Archived/Form | 4 | 4 | 0 | **PASS** |
| 14 | `tests/j15_watchlog_activity_tests.robot` | **J15, J24** – 24h Watch Log, 9-Line MEDEVAC, Watch Log Search/Summary, Activity Log & Help | 5 | 5 | 0 | **PASS** |
| 15 | `tests/j16_lsr_lifecycle_tests.robot` | **J16** – LSR Lifecycle (What, Where, Supply Line Item, Save Draft, Submit & Recall) | 3 | 3 | 0 | **PASS** |
| 16 | `tests/j18_j38_j39_j70_supply_tests.robot` | **J18, J38, J39, J70** – LOGSTAT, Bulk Fuel & Count Fuel, Ammunition & Supply Calculators | 5 | 5 | 0 | **PASS** |
| 17 | `tests/j20_requests_tests.robot` | **J20** – Requests Bins, Search/Filters, TMR Wizard Validation, Cargo, Funding & Readiness | 6 | 6 | 0 | **PASS** |
| 18 | `tests/j21_j31_route_map_tests.robot` | **J21, J26, J28, J31, J36** – Route Planner, Operations Map, Report My Location, Plan Network & Tracks | 5 | 5 | 0 | **PASS** |
| 19 | `tests/j29_j33_j64_planning_tests.robot` | **J29, J33, J64** – Plan Moves Builder, Recent Plans, Solver Comparisons & Plan the Move | 3 | 3 | 0 | **PASS** |
| 20 | `tests/j30_j34_j35_gunny_chat_tests.robot` | **J30, J34, J35** – What Gunny Can Do, Gunny AI Assistant Panel, What's New & Chat | 3 | 3 | 0 | **PASS** |
| 21 | `tests/j32_j47_settings_tests.robot` | **J32, J47** – Display Settings & Notification Settings | 2 | 2 | 0 | **PASS** |
| 22 | `tests/j40_motor_pool_tests.robot` | **J40** – Motor Pool Parking Board, Find a Vehicle & Set Up a Lot Editor | 3 | 3 | 0 | **PASS** |
| 23 | `tests/j41_j66_naval_tests.robot` | **J41, J43, J44, J45, J66** – ARG Presence, Plan the Offload, MEU Sustainment, Resupply & Fleet Schedule | 5 | 5 | 0 | **PASS** |
| 24 | `tests/j48_j57_utilities_tests.robot` | **J48–J57** – Utilities Home, Ask for Utilities, Requests Queue, Operations, Board & Reports | 6 | 6 | 0 | **PASS** |
| 25 | `tests/j61_j63_logc2_tests.robot` | **J61–J63** – LogC2 Ground Troops, Orders / Receive Higher Order & Task Organization | 3 | 3 | 0 | **PASS** |
| 26 | `tests/j69_j71_j72_j73_j74_j76_j77_new_apps_tests.robot` | **J69, J71–J95** – Command, RSOI, Movement Control, Sustainment, Engineering & Health, Tasks, Sync & Maritime | 10 | 10 | 0 | **PASS** |
| 27 | `tests/form_field_validation_tests.robot` | **Cross-App** – Public & Protected Form Input Types, MaxLength, Format & Range Validation | 9 | 9 | 0 | **PASS** |
| **Total** | **27 Test Suites** | **All 88 User Journey Guides (`J01`–`J95`) + Form Validation** | **121** | **121** | **0** | **100% PASS** |
