# GLADM Web Testing Framework

Comprehensive **Robot Framework + SeleniumLibrary** end-to-end testing suite for **GLADM** (`https://gladm.defconai.dev`), structured using the **Page Object Model (POM)** and mapped across all **63 GLADM User Journeys (`J01`–`J70`)** and the Requirements Traceability Matrix (`R001`–`R483`).

---

## Project Structure

```text
├── .env                                            # Local credentials (USERNAME, PASSWORD) — gitignored
├── .env.example                                    # Template for .env
├── requirements.txt                                # Python dependencies (robotframework, seleniumlibrary)
├── docs/                                           # Offline mirror of all 63 GLADM user manuals & RTM (gitignored)
├── variables/
│   └── config.resource                             # Base URL, browser, timeout, and .env loader configuration
├── resources/
│   ├── common.resource                             # Browser lifecycle (Open Test Browser / Close Test Browser)
│   └── pages/                                      # 23 Page Object resource files
│       ├── form_validation_page.resource           # Form field type, maxLength, ARIA & invalid-input validation
│       ├── login_page.resource                     # J11: DoD Notice & Consent, Keycloak OIDC + TOTP, Public flows
│       ├── navigation_page.resource                # J10, J58: App shell, Today brief, Sidebar, Notices, Test As
│       ├── requests_page.resource                  # J01, J05, J16, J20: Requests list & TMR / GTR / LSR wizards
│       ├── missions_page.resource                  # J02: Missions list (8 bins), Create Mission, Overview & Tabs
│       ├── equipment_page.resource                 # J03: Equipment list, Vehicle profile (7 tabs), TAMCNs & Models
│       ├── personnel_page.resource                 # J04: Personnel roster, Person profile (7 tabs), Licenses
│       ├── capacity_page.resource                  # J06: Transportation Capacity Board (Trucks & Drivers views)
│       ├── availability_page.resource              # J07: 5-day Availability grid, Managers, Driver Availability
│       ├── dispatch_page.resource                  # J08: Daily Master Log, Trip Tickets (NAVMC 10627), Search Log
│       ├── reports_page.resource                   # J09: Report library, Comptroller, Cargo, GCSS, Operator Rollup
│       ├── admin_testing_page.resource             # J12, J13, J17, J22, J23, J25, J27, J59, J60, J65: Admin & System
│       ├── safety_page.resource                    # J14: Safety Mishaps & Citations lists and creation forms
│       ├── watchlog_page.resource                  # J15, J24: 24-Hour Watch Log, 9-Line MEDEVAC, Activity Log, Help
│       ├── supply_page.resource                    # J18, J38, J39, J70: LOGSTAT, Bulk Fuel, Ammunition, Calculators
│       ├── map_page.resource                       # J21, J26, J28, J31, J36: Route Planner, Operations Map, Tracks
│       ├── planning_page.resource                  # J29, J33, J64: Plan Moves, Solver Compare, Plan the Move
│       ├── gunny_chat_page.resource                # J30, J34, J35: Gunny AI Assistant, Gunny to Map, Team Chat
│       ├── settings_page.resource                  # J32, J47: Display Settings & Notification Settings
│       ├── motor_pool_page.resource                # J40: Motor Pool & Parking Lot Board and Lot Editor
│       ├── naval_page.resource                     # J41, J43, J44, J45, J66: ARG Presence, Offload, MEU, Fleet
│       ├── utilities_page.resource                 # J48–J57: Utilities Home, Ask, Handle/Plan/Lock, Ops, Board
│       └── logc2_page.resource                     # J61, J62, J63: Ground Troops, Orders In, Task Organization
├── run_all_tests.sh                                # Single entry point for all Robot suites
└── tests/                                          # Robot Framework test suites
    ├── e2e/                                        # End-to-end suites (most need the mock UI, MOCK_MODE=True)
    ├── form_field_validation_tests.robot
    └── journeys/                                   # User journey suites (J01–J95)
        ├── j01_tmr_lifecycle_tests.robot
        ├── j02_missions_tests.robot
        ├── j03_equipment_tests.robot
        ├── j04_personnel_tests.robot
        ├── j05_gtr_lifecycle_tests.robot
        ├── j06_capacity_tests.robot
        ├── j07_availability_tests.robot
        ├── j08_dispatch_tests.robot
        ├── j09_reports_tests.robot
        ├── j10_navigation_tests.robot
        ├── j11_signin_tests.robot
        ├── j12_j13_j17_j22_j23_j25_j27_j59_j60_j65_admin_tests.robot
        ├── j14_safety_tests.robot
        ├── j15_watchlog_activity_tests.robot
        ├── j16_lsr_lifecycle_tests.robot
        ├── j18_j38_j39_j70_supply_tests.robot
        ├── j20_requests_tests.robot
        ├── j21_j31_route_map_tests.robot
        ├── j29_j33_j64_planning_tests.robot
        ├── j30_j34_j35_gunny_chat_tests.robot
        ├── j32_j47_settings_tests.robot
        ├── j40_motor_pool_tests.robot
        ├── j41_j66_naval_tests.robot
        ├── j48_j57_utilities_tests.robot
        ├── j61_j63_logc2_tests.robot
        └── j69_j71_j72_j73_j74_j76_j77_new_apps_tests.robot
```

---

## Setup

1. **Install Python dependencies** (Python 3.10 or later, and Google Chrome):
   ```bash
   python3 -m venv .venv
   .venv/bin/pip install -r requirements.txt
   ```
   On Windows, use `.venv\Scripts\pip` and `.venv\Scripts\robot`. The first run downloads a matching ChromeDriver, so it needs internet access.

2. **Add your credentials.** Copy `.env.example` to `.env` and fill in your own GLADM account:
   ```dotenv
   USERNAME=your.username
   PASSWORD=your_password
   ```
   `USERNAME` must be your GLADM sign-in name exactly. The tests also use it to switch off the tour, What's new and feedback popups for your account, so a wrong value leaves popups that block clicks.

3. **Sign in once.** The first authenticated run stops at the 6-digit OTP step and waits up to 2 minutes for you to type the code in the terminal. After a successful sign-in, the session is saved to `.auth/auth_session.json` (gitignored) and reused until it expires. Delete that file to force a fresh sign-in.

4. **Check your account's positions.** Several suites switch position with **Test as**. Your account needs Test as access to **Unit supervisor (S-4)**, **Dispatcher**, **Mishap manager (SNCO and CO)** and **Citation manager**, or those tests fail.

5. **Proxy (only if your network needs one).** No proxy is used by default. Pass one with `--variable PROXY_SERVER:http://host:port`.

If tests pass for one person and not another, compare these first: the `.env` username, the account's positions, and whether a proxy is needed.

---

## Running Tests

### 1. Dry-Run Validation (Syntax, Imports & Keyword Resolution)
Verify all test suites without opening a browser.

```bash
./run_all_tests.sh --dryrun
```

### 2. Run Unauthenticated (`safe`) Tests Only
Runs tests that verify the DoD Notice and Consent banner, Keycloak redirect, Request an Account, Forgot Password, and public form field validations without submitting a password (zero risk of account lockout):
```bash
.venv/bin/robot --include safe --outputdir results tests/journeys/j11_signin_tests.robot tests/form_field_validation_tests.robot
```

### 3. Run an Authenticated Test Suite
Each authenticated suite logs in **once** during `Suite Setup`. Tests run in **headless mode by default**. Set `--variable HEADLESS:False` to open a visible Chrome window. You can supply the 6-digit OTP via `--variable OTP:123456`, `.env`, or interactively when prompted.

- **Headless mode (default).** If no OTP is configured, the test prompts in the terminal.
  ```bash
  .venv/bin/robot --outputdir results tests/journeys/j01_tmr_lifecycle_tests.robot
  ```
- **Headed mode.** Enter the OTP in the browser or terminal, or supply it with `-v OTP`.
  ```bash
  .venv/bin/robot --variable HEADLESS:False --outputdir results tests/journeys/j01_tmr_lifecycle_tests.robot
  ```
- **Command-line OTP.** This works in either mode.
  ```bash
  .venv/bin/robot --variable OTP:123456 --outputdir results tests/journeys/j01_tmr_lifecycle_tests.robot
  ```

### 4. Run Every Test Suite

```bash
./run_all_tests.sh
```

Robot Framework prints the name and status of each test in the terminal and summarizes the run. The command exits with Robot Framework's status, so a failed test makes the command fail.

Pass Robot Framework options to filter the run or change its configuration.

```bash
./run_all_tests.sh --include safe
./run_all_tests.sh --suite 'J11 Signin Tests'
./run_all_tests.sh --variable HEADLESS:False
```

### Viewing Results by Test

- `results/combined/report.html` shows totals by suite and tag. Select **All Tests** under **Test Details** to see each test's status, elapsed time, and failure message.
- `results/combined/log.html` shows each test's setup, keyword steps, and teardown. Select a test in the report to jump to its log entry.
- `results/combined/output.xml` contains the same results for automated processing.
