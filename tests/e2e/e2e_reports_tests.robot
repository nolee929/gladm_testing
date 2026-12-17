*** Settings ***
Documentation     WP-09 Availability, capacity and reports (E2E Test Port Tracker, tag wp-09). Ported from gladm/ui/e2e:
...               - availability-chart-zulu-days, availability-days-shown, availability-export-model,
...                 availability-licensed-for-replace, availability-list-back-restores, availability-manager-clear,
...                 availability-managers-include-sub-units, availability-managers-wp115, availability-personnel-list,
...                 availability-phone-start-date, availability-phone-start-date-personnel, availability-phone-status-width,
...                 availability-start-date-typing, capacity-allocation, capacity-availability, capacity-board,
...                 capacity-tamcn, export-audit-930, licences-due-notices, licences-filters, report-email,
...                 reports-equipment-availability-phone, reports-expired-licences-cards, reports-graduate, reports-wp75,
...                 sitrep, today-headline-link, today-resource-tasking, trackers-graduate, wp101-reports-today
...               One test per Playwright test per size: the spec's sizes when it sets them (a spec that walks its sizes
...               in one test gets a test per size), else 1440, and 390 too when the test has a phone branch (isMobile,
...               isPhoneSize or the Board settings sheet). The steps the tests share are in
...               resources/e2e_reports_steps.resource. The journeys J06 (capacity board), J07 (availability) and J09
...               (reports) only open these pages and check their headings and tabs; these tests check what the specs
...               check and do not repeat the journeys' steps (J83, trucks and drivers ready, has no Robot journey yet).
...               Live mode is read-only: lists, reports, boards, filters, menus, sheets and dialogs are opened, walked and
...               left with Cancel or Escape before their write. Nothing is saved, sent, subscribed, exported (an export
...               POSTs its audit record: the Export menu is opened and closed), acknowledged, applied or paired; a day
...               of availability is changed only in the page (its dialog is cancelled before Save goes through). Every
...               live test blocks the writes of these pages as a backstop (${REPORTS_WRITES}, non-GET only) and ends by
...               checking that the page tried none (Reports Writes Should Not Have Been Tried). Live runs with the
...               account's own roles and data (its first listed vehicle, model, mission or unit); a test skips when the
...               account cannot open the page or has no suitable record. Fixture values (MKR18, Walsh, Nguyen, X90101,
...               M-2026-0101, 11S MS 61799 76860, ...) are checked in mock mode only. POSTs let through on live because
...               they save nothing: the capacity allocation (and its /jobs), a calculation that "creates no bookings";
...               POST /sitreps/preview, which only reads pasted text into the SITREP form; and the Today brief's reads
...               (POST /transportation-requests/search, /mission-status-history/missions).
...               Mock-only (tag mock_only): tests whose point is a server write (a day changed in the grid, a GTR
...               acknowledged, a download recorded in the Audit Log as System Support).
...               Not ported: the journey pictures (JOURNEY_SHOT, CAPACITY_JOURNEY_SHOTS, SITREP_JOURNEY_SHOTS, WP101_SHOTS,
...               J09_WP75_SHOTS, JOURNEY_SHOTS) and the screenshot-only steps (availability-managers-wp115's pictures at
...               1440, 768 and 390; capacity-allocation's full-page shots).
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_records_steps.resource
Resource          ../../resources/e2e_reports_steps.resource
Test Teardown     Run Keywords    Delete Created Records As Their Maker    AND    Close E2E Browser
Test Tags         e2e    e2e_reports    wp-09

*** Variables ***
${LA_ZONE}               America/Los_Angeles
# page.clock.setFixedTime(new Date('2026-11-25T15:00:00Z')) (mock only): Date.now() and new Date() read that moment.
${NOV25_JS}              (function () { const fixed = Date.parse('2026-11-25T15:00:00Z'); const Real = Date;
...                      class Fixed extends Real { constructor() { if (arguments.length === 0) { super(fixed); } else { super(...arguments); } }
...                      static now() { return fixed; } } Fixed.parse = Real.parse; Fixed.UTC = Real.UTC; window.Date = Fixed; })();
# capacity-allocation: the allocation answers 408 (in the page, before any request) until __capacityFailure.fail is off.
${ALLOCATION_FAILS_JS}   (function () { const state = { fail: true }; window.__capacityFailure = state; const read = window.fetch.bind(window);
...                      window.fetch = async function (input, init) { const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
...                      const method = (init && init.method) || (input instanceof Request ? input.method : 'GET');
...                      if (method === 'POST' && new URL(url, location.href).pathname.endsWith('/capacity-breakdown/allocation') && state.fail) {
...                      return Response.json({ error: 'Capacity allocation took too long. Try a smaller unit scope.' }, { status: 408 }); }
...                      return read(input, init); }; })();
# The legacy availability managers' form buttons (by their words: the type-ahead boxes have their own "Clear" icon).
${FORM_SEARCH}           xpath://main//button[normalize-space(.)='Search']
${FORM_CLEAR}            xpath://main//button[normalize-space(.)='Clear']
${MUI_ROOT}              div[contains(@class,"MuiInputBase-root")]
${SLIDERS}               main#main-content input[type=range], main#main-content [role=slider]
${TRACKER_MAP}           \\/protected\\/map\\?layers=missions%2Ctrips%2Ctmrs
${ACTIVE_MISSIONS}       \\/protected\\/missions\\?active=true$
${PERSONNEL_LIST}        protected/availability/personnel/list
${EQUIPMENT_LIST}        protected/availability/equipment/list
${PERSONNEL_CHART}       protected/availability/personnel/chart
${EQUIPMENT_CHART}       protected/availability/equipment/chart
${PERSONNEL_MANAGER}     protected/availability/personnel/unit
${EQUIPMENT_MANAGER}     protected/availability/equipment/unit
${AVAILABILITY_GRID}     protected/capacity?view=availability&sub=true
${UNIT_CARGO_1000}       protected/reports/unit-cargo-fuel-mileage?range=custom&from=1000-03-07&to=2026-11-06
${UNIT_CARGO_OCT}        protected/reports/unit-cargo-fuel-mileage?range=custom&from=2026-10-01&to=2026-10-05
${CARGO_CLASS_OCT}       protected/reports/cargo-by-class?range=custom&from=2026-10-01&to=2026-10-05&kind=requested
# reports-graduate: the report library's links and where they go (name, href).
@{LIBRARY_LINKS}         /Driver log/    \\/protected\\/reports\\/driver-log$
...                      /Equipment availability/    \\/protected\\/reports\\/equipment-availability$
...                      /Cargo by class of supply/    \\/protected\\/reports\\/cargo-by-class$
...                      /GCSS operational status/    \\/protected\\/reports\\/gcss$
...                      /Equipment utilization/    \\/protected\\/reports\\/equipment-utilization$
...                      /Comptroller report/    \\/protected\\/reports\\/comptroller$
...                      /Run roster/    \\/protected\\/reports\\/run-roster$
...                      /Master Log dispatch/    \\/protected\\/reports\\/master-log-dispatch$
...                      /Vehicle cargo, fuel and mileage/    \\/protected\\/reports\\/vehicle-cargo-fuel-mileage$
...                      /GCSS operational time code/    \\/protected\\/reports\\/gcss\\?tab=time-codes$

${RECENT_REASON}         Changes a vehicle's day in the grid: the change is saved at once (POST /equipment/availability/batch).
${AUDIT_REASON}          Downloads the Audit Log as System Support (the mock's extra role): the export POSTs its audit record (a write).
${ACK_REASON}            Acknowledges the mock's GTR 7005 (local: a submitted GTR of the test's own) as the reviewing unit (a server-side workflow step).

*** Test Cases ***
# ==============================================================================
# availability-chart-zulu-days.spec.ts (#1371)
# ==============================================================================
The Chart Groups By Zulu Day In Local Time And Its Export Names The Zone At 1440
    [Documentation]    Browser at Los Angeles time. Live: the CSV item of the Export menu is shown and the menu closed (the
    ...                export POSTs its audit record); the file's stretches are read in mock mode only.
    [Tags]    spec:availability-chart-zulu-days
    Check Chart Groups By Zulu Day

# ==============================================================================
# availability-days-shown.spec.ts (#1396)
# ==============================================================================
Equipment Availability List Labels The Day Count Box Days Shown At 1440
    [Tags]    spec:availability-days-shown
    Check Days Shown Label    ${EQUIPMENT_LIST}    the Equipment Availability List

Personnel Availability List Labels The Day Count Box Days Shown At 1440
    [Tags]    spec:availability-days-shown
    Check Days Shown Label    ${PERSONNEL_LIST}    the Personnel Availability List

Personnel Availability Chart Labels The Day Count Box Days Shown At 1440
    [Tags]    spec:availability-days-shown
    Check Days Shown Label    ${PERSONNEL_CHART}    the Personnel Availability Chart

# ==============================================================================
# availability-export-model.spec.ts (#1394)
# ==============================================================================
Personnel Availability List CSV Names The Licensed For Model At 1440
    [Documentation]    Live: the first model offered for "M" is picked; the Export menu is opened and closed (no file).
    [Tags]    spec:availability-export-model
    Check Export Names Licensed For Model

# ==============================================================================
# availability-licensed-for-replace.spec.ts (#1392)
# ==============================================================================
Licensed For Keeps A Code Pasted Or Typed Over A Picked Model At 1440
    [Documentation]    Live: the first model offered for "M"; Enter on the pasted NSN picks MK23 in mock mode only (the
    ...                fixture's NSN).
    [Tags]    spec:availability-licensed-for-replace
    Check Licensed For Keeps Typed Code

# ==============================================================================
# availability-list-back-restores.spec.ts (#1393)
# ==============================================================================
Back From A Record Restores The Personnel Availability List Filters At 1440
    [Documentation]    Live: the first model offered for "M" and the first person listed (skips when nobody is).
    [Tags]    spec:availability-list-back-restores
    Check Back Restores Personnel List Filters

# ==============================================================================
# availability-manager-clear.spec.ts (#310, #311, #507)
# ==============================================================================
Personnel Unit Availability Manager Clear Empties The Status Box At 1440
    [Tags]    spec:availability-manager-clear
    Check Manager Clear Empties Status    ${PERSONNEL_MANAGER}    the Personnel Unit Availability Manager

Equipment Unit Availability Manager Clear Empties The Status Box At 1440
    [Tags]    spec:availability-manager-clear
    Check Manager Clear Empties Status    ${EQUIPMENT_MANAGER}    the Equipment Unit Availability Manager

Equipment Availability List Refuses A Start Day More Than 365 Days Ahead At 1440
    [Tags]    spec:availability-manager-clear
    Check Start Day Beyond A Year Refused    ${EQUIPMENT_LIST}    the Equipment Availability List

Personnel Availability List Refuses A Start Day More Than 365 Days Ahead At 1440
    [Tags]    spec:availability-manager-clear
    Check Start Day Beyond A Year Refused    ${PERSONNEL_LIST}    the Personnel Availability List

# ==============================================================================
# availability-managers-include-sub-units.spec.ts (#1225)
# ==============================================================================
Personnel Unit Availability Manager Uses The Shared Include Sub Units Box At 1440
    [Documentation]    Search is a GET of the people (nothing saved).
    [Tags]    spec:availability-managers-include-sub-units
    Check Manager Include Sub Units Box    ${PERSONNEL_MANAGER}    /personnel\\?
    ...    the Personnel Unit Availability Manager

Equipment Unit Availability Manager Uses The Shared Include Sub Units Box At 1440
    [Tags]    spec:availability-managers-include-sub-units
    Check Manager Include Sub Units Box    ${EQUIPMENT_MANAGER}    /equipment
    ...    the Equipment Unit Availability Manager

# ==============================================================================
# availability-managers-wp115.spec.ts (#879-#884)
# ==============================================================================
Personnel Unit Availability Manager Search Refresh And Who Is Being Updated At 1440
    [Documentation]    Live: the first person listed; a row is ticked (in the page) and nothing is updated. The spec's
    ...                pictures at 1440, 768 and 390 are not ported.
    [Tags]    spec:availability-managers-wp115
    Check Personnel Manager Search And Refresh

Equipment Availability List Row Icons Have Names And Tooltips At 1440
    [Tags]    spec:availability-managers-wp115
    Check Equipment List Row Icons

# ==============================================================================
# availability-personnel-list.spec.ts (F80, #670)
# ==============================================================================
The Personnel Availability List Shows The Leave Of A Person In A Sub Unit At 1440
    [Documentation]    Mock: PFC Nguyen's annual leave. Live: the status chips' colours and icons (skips with no chip).
    [Tags]    spec:availability-personnel-list
    Check Personnel List Shows Sub Unit Leave

# ==============================================================================
# availability-phone-start-date.spec.ts (#1206, #1207)
# ==============================================================================
Equipment Availability List Start Date Is As Wide As The Range Box At 390
    [Tags]    spec:availability-phone-start-date
    Check Start Date As Wide As Range    ${EQUIPMENT_LIST}    the Equipment Availability List

Equipment Availability Chart Start Date Is As Wide As The Range Box At 390
    [Tags]    spec:availability-phone-start-date
    Check Start Date As Wide As Range    ${EQUIPMENT_CHART}    the Equipment Availability Chart

# ==============================================================================
# availability-phone-start-date-personnel.spec.ts (#1215)
# ==============================================================================
Personnel Availability Chart Start Date Is As Wide As The Range Box At 390
    [Tags]    spec:availability-phone-start-date-personnel
    Check Start Date As Wide As Range    ${PERSONNEL_CHART}    the Personnel Availability Chart

Personnel Availability List Start Date Is As Wide As The Range Box At 390
    [Tags]    spec:availability-phone-start-date-personnel
    Check Start Date As Wide As Range    ${PERSONNEL_LIST}    the Personnel Availability List

# ==============================================================================
# availability-phone-status-width.spec.ts (#1221)
# ==============================================================================
Personnel Unit Availability Manager Status Is As Wide As The Other Fields At 390
    [Tags]    spec:availability-phone-status-width
    Check Status As Wide As Other Fields    ${PERSONNEL_MANAGER}    Last Name
    ...    the Personnel Unit Availability Manager

Equipment Unit Availability Manager Status Is As Wide As The Other Fields At 390
    [Tags]    spec:availability-phone-status-width
    Check Status As Wide As Other Fields    ${EQUIPMENT_MANAGER}    Comma-separate multiple serial numbers
    ...    the Equipment Unit Availability Manager

# ==============================================================================
# availability-start-date-typing.spec.ts (#1384)
# ==============================================================================
Equipment Availability List Keeps Its Range While A Refused Start Day Is Typed At 1440
    [Documentation]    Mock: today pinned to 25 Nov 2026 1500Z. Live: today, its last allowed day a year on and the day
    ...                after it typed key by key (skips when that day is the last of its month).
    [Tags]    spec:availability-start-date-typing    needs-review
    Check Refused Start Day Keeps Range    ${EQUIPMENT_LIST}    the Equipment Availability List

Personnel Availability List Keeps Its Range While A Refused Start Day Is Typed At 1440
    [Tags]    spec:availability-start-date-typing    needs-review
    Check Refused Start Day Keeps Range    ${PERSONNEL_LIST}    the Personnel Availability List

# ==============================================================================
# capacity-allocation.spec.ts
# ==============================================================================
Failed Allocation Cards Explain The Error And Recover After Retry At 1440
    [Documentation]    The failure is made in the page (the allocation fetch answers 408 until Retry); the allocation
    ...                itself is a calculation and runs on live too.
    [Tags]    spec:capacity-allocation
    Check Failed Allocation Cards

Sub Units Default Off And Need Confirming Before The Allocation Widens At 1440
    [Tags]    spec:capacity-allocation
    Check Sub Units Need Confirmation    1440    900

Sub Units Default Off And Need Confirming Before The Allocation Widens At 390
    [Tags]    spec:capacity-allocation
    Check Sub Units Need Confirmation    390    844

Capacity Sliders Allocate Whole Vehicles Keep Days And Balance Back At 1440
    [Documentation]    Live: skips when the cargo slider is already at its most (nothing to move).
    [Tags]    spec:capacity-allocation
    Check Sliders Allocate Whole Vehicles    1440    900

Capacity Sliders Allocate Whole Vehicles Keep Days And Balance Back At 390
    [Tags]    spec:capacity-allocation
    Check Sliders Allocate Whole Vehicles    390    844

Clicking Just Left Of The Last Truck Marker Picks The Lower Truck Count At 1440
    [Tags]    spec:capacity-allocation
    Check Click Left Of Last Marker

Zero Fuel Stays Through Sliders Priorities And Days Until Balance At 1440
    [Tags]    spec:capacity-allocation
    Check Zero Fuel Stays    1440    900

Zero Fuel Stays Through Sliders Priorities And Days Until Balance At 390
    [Tags]    spec:capacity-allocation
    Check Zero Fuel Stays    390    844

A Capacity Load Asks For Each Day Once With No 429 At 1440
    [Documentation]    The spec walks 1440 then 390 in one test. Robot reads the page's fetches and console errors (not the
    ...                browser's own "Failed to load resource" lines).
    [Tags]    spec:capacity-allocation
    Check Each Day Asked Once    1440

A Capacity Load Asks For Each Day Once With No 429 At 390
    [Tags]    spec:capacity-allocation
    Check Each Day Asked Once    390

# ==============================================================================
# capacity-availability.spec.ts (S31-S34, #568, #1149, #1317, #337, #338, #666, #677)
# ==============================================================================
Capacity Availability Fits At 1440
    [Tags]    spec:capacity-availability
    Check Capacity Availability Fits    1440    900

Capacity Availability Fits At 768
    [Tags]    spec:capacity-availability
    Check Capacity Availability Fits    768    1024

Capacity Availability Fits At 390
    [Tags]    spec:capacity-availability
    Check Capacity Availability Fits    390    844

Capacity Availability Over 14 Days Fits At 1440
    [Tags]    spec:capacity-availability
    Check Capacity Availability 14 Days Fits    1440    900

Capacity Availability Over 14 Days Fits At 768
    [Tags]    spec:capacity-availability
    Check Capacity Availability 14 Days Fits    768    1024

Capacity Availability Over 14 Days Fits At 390
    [Tags]    spec:capacity-availability
    Check Capacity Availability 14 Days Fits    390    844

One Day Set To A Deadline In The Grid Asks What Is Wrong With The Vehicle At 1440
    [Documentation]    Live: a deadline is picked in a day box (the box does not save; its dialog opens), Save without a cause
    ...                is refused in the page, and the dialog is cancelled. Mock: the cause is picked and the day saved.
    [Tags]    spec:capacity-availability
    Check Deadline In Grid Asks Cause

The Phone Day Dialog Asks What Is Wrong With The Vehicle And Other Needs Words At 390
    [Documentation]    Live: the first day the account may change; Save with Other and no words is refused in the page, and
    ...                the dialog is cancelled. Mock: the words are typed and the day saved.
    [Tags]    spec:capacity-availability
    Check Phone Day Dialog Asks Cause

Day Pickers Look Editable Not Grayed Out At 1440
    [Tags]    spec:capacity-availability
    Check Day Pickers Look Editable

Recent Changes Name The Vehicle And Follow The Trucks Or Drivers View At 1440
    [Tags]    spec:capacity-availability
    Require Mock Or Local    ${RECENT_REASON}
    Check Recent Changes Follow View

Mission Days Are The Mission A Link Skipped By The Bulk Bar At 1440
    [Documentation]    Live: the first mission day shown (skips when none); the bulk bar is filled in, Apply is not pressed.
    [Tags]    spec:capacity-availability
    Check Mission Days Skipped By Bulk Bar

Mission Days Are The Mission On A Phone Too At 390
    [Tags]    spec:capacity-availability
    Check Mission Day Link On A Phone

# ==============================================================================
# capacity-board.spec.ts (#347, #357, #551, #563, #617, #618, #664, #1167)
# ==============================================================================
One Day Zulu Control And The Card Strips Only Read And Follow It At 1440
    [Tags]    spec:capacity-board
    Check Day Strips Follow The Day

The Whole Summary Tile Opens Its Records At 1440
    [Tags]    spec:capacity-board
    Check Summary Tile Opens Records

The Scope Row Stays In View While The Board Scrolls At 1440
    [Tags]    spec:capacity-board
    Check Scope Row Stays In View    1440    900

The Scope Row Stays In View While The Board Scrolls At 390
    [Tags]    spec:capacity-board
    Check Scope Row Stays In View    390    844

By Company Narrows The Truck List To That Company At 1440
    [Tags]    spec:capacity-board
    Check By Company Narrows Trucks

Pair Vehicles Offers A Trailer Or A Module A Truck Carries At 1440
    [Documentation]    Live: the sheet is opened and cancelled (skips when the account may not pair vehicles).
    [Tags]    spec:capacity-board
    Check Pair Vehicles Offers A Module

The Unit Is Found By Typing Part Of Its Name At 1440
    [Documentation]    Live: the second unit offered (skips when only one is). The board's unit is a filter, not the
    ...                user's unit.
    [Tags]    spec:capacity-board
    Check Unit Found By Typing

Lift Asked For Over 14 Days Fits At 1440
    [Tags]    spec:capacity-board
    Check Lift Asked For Fits    1440    900

Lift Asked For Over 14 Days Fits At 768
    [Tags]    spec:capacity-board
    Check Lift Asked For Fits    768    1024

Lift Asked For Over 14 Days Fits At 390
    [Tags]    spec:capacity-board
    Check Lift Asked For Fits    390    844

# ==============================================================================
# capacity-tamcn.spec.ts (B6, B7): the spec walks its four sizes in each test
# ==============================================================================
Trucks By Type Totals The Headline Sorts And Opens A Type At 1440
    [Tags]    spec:capacity-tamcn
    Check Trucks By Type    1440    900

Trucks By Type Totals The Headline And Fits At 768
    [Tags]    spec:capacity-tamcn
    Check Trucks By Type    768    1024

Trucks By Type Totals The Headline And Fits At 390
    [Tags]    spec:capacity-tamcn
    Check Trucks By Type    390    844

Trucks By Type Totals The Headline And Fits At 844 Landscape
    [Tags]    spec:capacity-tamcn
    Check Trucks By Type    844    390

Thresholds Shows The Four Bands At 1440
    [Tags]    spec:capacity-tamcn
    Check Thresholds Bands    1440    900

Thresholds Shows The Four Bands At 768
    [Tags]    spec:capacity-tamcn
    Check Thresholds Bands    768    1024

Thresholds Shows The Four Bands At 390
    [Tags]    spec:capacity-tamcn
    Check Thresholds Bands    390    844

Thresholds Shows The Four Bands At 844 Landscape
    [Tags]    spec:capacity-tamcn
    Check Thresholds Bands    844    390

# ==============================================================================
# export-audit-930.spec.ts (#930)
# ==============================================================================
A Download Is Recorded First Then Saved And The Audit Log Has Exports At 1440
    [Tags]    spec:export-audit-930
    Require Mock Or Local    ${AUDIT_REASON}
    Check Download Recorded First    1440    900

A Download Is Recorded First Then Saved And The Audit Log Has Exports At 390
    [Tags]    spec:export-audit-930
    Require Mock Or Local    ${AUDIT_REASON}
    Check Download Recorded First    390    844

# ==============================================================================
# licences-due-notices.spec.ts (R113, R116, R152, R100)
# ==============================================================================
Expired Licenses Lists Certifications Due From The Counts At The Top At 1440
    [Tags]    spec:licences-due-notices
    Check Expired Licenses Certifications    1440    900

Expired Licenses Lists Certifications Due From The Counts At The Top At 768
    [Tags]    spec:licences-due-notices
    Check Expired Licenses Certifications    768    1024

Expired Licenses Lists Certifications Due From The Counts At The Top At 390
    [Tags]    spec:licences-due-notices
    Check Expired Licenses Certifications    390    844

Unit License Report Says Who May Drive Each Family Of Vehicles At 1440
    [Tags]    spec:licences-due-notices
    Check Unit License Families    1440    900

Unit License Report Says Who May Drive Each Family Of Vehicles At 768
    [Tags]    spec:licences-due-notices
    Check Unit License Families    768    1024

Unit License Report Says Who May Drive Each Family Of Vehicles At 390
    [Tags]    spec:licences-due-notices
    Check Unit License Families    390    844

Unit License Report Fits With The Chart Numbers Open Dark At 1440
    [Tags]    spec:licences-due-notices
    Check Unit License Chart Numbers    1440    900    dark

Unit License Report Fits With The Chart Numbers Open Light At 1440
    [Tags]    spec:licences-due-notices
    Check Unit License Chart Numbers    1440    900    light

Unit License Report Fits With The Chart Numbers Open Dark At 768
    [Tags]    spec:licences-due-notices
    Check Unit License Chart Numbers    768    1024    dark

Unit License Report Fits With The Chart Numbers Open Light At 768
    [Tags]    spec:licences-due-notices
    Check Unit License Chart Numbers    768    1024    light

Unit License Report Fits With The Chart Numbers Open Dark At 390
    [Tags]    spec:licences-due-notices
    Check Unit License Chart Numbers    390    844    dark

Unit License Report Fits With The Chart Numbers Open Light At 390
    [Tags]    spec:licences-due-notices
    Check Unit License Chart Numbers    390    844    light

Expired Licenses Fits Dark At 1440
    [Tags]    spec:licences-due-notices
    Check Expired Licenses Fits    1440    900    dark

Expired Licenses Fits Light At 1440
    [Tags]    spec:licences-due-notices
    Check Expired Licenses Fits    1440    900    light

Expired Licenses Fits Dark At 768
    [Tags]    spec:licences-due-notices
    Check Expired Licenses Fits    768    1024    dark

Expired Licenses Fits Light At 768
    [Tags]    spec:licences-due-notices
    Check Expired Licenses Fits    768    1024    light

Expired Licenses Fits Dark At 390
    [Tags]    spec:licences-due-notices
    Check Expired Licenses Fits    390    844    dark

Expired Licenses Fits Light At 390
    [Tags]    spec:licences-due-notices
    Check Expired Licenses Fits    390    844    light

Who Gets Notices Lets GTR And Transfer Notices Go To Others At 1440
    [Documentation]    Live: a box is ticked in the page and the form is left unsaved (skips when the account may not change
    ...                it). Mock: the choice is saved.
    [Tags]    spec:licences-due-notices
    Check Who Gets Notices    1440    900

Who Gets Notices Lets GTR And Transfer Notices Go To Others At 768
    [Tags]    spec:licences-due-notices
    Check Who Gets Notices    768    1024

Who Gets Notices Lets GTR And Transfer Notices Go To Others At 390
    [Tags]    spec:licences-due-notices
    Check Who Gets Notices    390    844

The Reviewing Unit Acknowledges A GTR Then Can Change Or Reject It At 1440
    [Tags]    spec:licences-due-notices
    Require Mock Or Local    ${ACK_REASON}
    Check Reviewer Acknowledges GTR    1440    900

The Reviewing Unit Acknowledges A GTR Then Can Change Or Reject It At 768
    [Tags]    spec:licences-due-notices
    Require Mock Or Local    ${ACK_REASON}
    Check Reviewer Acknowledges GTR    768    1024

The Reviewing Unit Acknowledges A GTR Then Can Change Or Reject It At 390
    [Tags]    spec:licences-due-notices
    Require Mock Or Local    ${ACK_REASON}
    Check Reviewer Acknowledges GTR    390    844

# ==============================================================================
# licences-filters.spec.ts (#985)
# ==============================================================================
Licenses Search Unit And Include Sub Units Sit On One Level At 1440
    [Tags]    spec:licences-filters
    Check Licence Filters Line Up

# ==============================================================================
# report-email.spec.ts (R176, V9105)
# ==============================================================================
E-mail Me This Report Subscribes Lists Pauses And Deletes At 1440
    [Documentation]    Live: the dialog is filled in and cancelled (nothing subscribed or e-mailed; skips when the site does
    ...                not offer e-mailed reports). Mock: subscribed, listed in Settings, paused and deleted.
    [Tags]    spec:report-email
    Check E-mail Me This Report    1440    900

E-mail Me This Report Subscribes Lists Pauses And Deletes At 390
    [Tags]    spec:report-email
    Check E-mail Me This Report    390    844

# ==============================================================================
# reports-equipment-availability-phone.spec.ts (#1230)
# ==============================================================================
Equipment Availability On A Phone Is One Card Per Unit With Types Folded At 390
    [Documentation]    Live: skips when the account's report has one unit (its types start open).
    [Tags]    spec:reports-equipment-availability-phone
    Check Equipment Availability Phone Cards

# ==============================================================================
# reports-expired-licences-cards.spec.ts (#1301)
# ==============================================================================
Expired Licenses Lists Driver License Cards Due With Their Own Export At 1440
    [Documentation]    The export menu is opened and closed with Escape (nothing exported), as in the spec.
    [Tags]    spec:reports-expired-licences-cards
    Check Expired Licence Cards    1440    900

Expired Licenses Lists Driver License Cards Due With Their Own Export At 390
    [Tags]    spec:reports-expired-licences-cards
    Check Expired Licence Cards    390    844

# ==============================================================================
# reports-graduate.spec.ts (old-pages lane 3)
# ==============================================================================
The Old Driver Availability Report Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/personnel/driverAvailabilityReport
    ...    \\/protected\\/reports\\/driver-availability(\\?.*)?$    Driver availability

The Old Expired Licenses Report Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/personnel/expiredLicensesReport
    ...    \\/protected\\/reports\\/expired-licenses(\\?.*)?$    Expired licenses

The Old License Report Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/personnel/licenseReport
    ...    \\/protected\\/reports\\/personnel-license(\\?.*)?$    Personnel license report

The Old Individual Rollup Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/personnel/individualRollup
    ...    \\/protected\\/reports\\/individual-rollup(\\?.*)?$    Individual operator rollup

The Old Individual Operator Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/personnel/individualOperator
    ...    \\/protected\\/reports\\/individual-operator(\\?.*)?$    Individual operator report

The Old Unit License Report Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/personnel/unitLicenseReport
    ...    \\/protected\\/reports\\/unit-license(\\?.*)?$    Unit license report

The Old Driver Log Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/personnel/driverLog
    ...    \\/protected\\/reports\\/driver-log(\\?.*)?$    Driver log

The Old Total Equipment Availability Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/equipment/reports/totalEquipmentAvailability
    ...    \\/protected\\/reports\\/equipment-availability(\\?.*)?$    Equipment availability

The Old Cargo Report Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/transportation/reports/cargoReport
    ...    \\/protected\\/reports\\/cargo-by-class(\\?.*)?$    Cargo by class of supply

The Old GCSS Equipment Status Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/equipment/gcssEquipmentStatus
    ...    \\/protected\\/reports\\/gcss(\\?(?!.*tab=).*)?$    GCSS report

The Old GCSS Operational Time Code Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/equipment/gcssEquipmentOperationalTimeCode
    ...    \\/protected\\/reports\\/gcss\\?tab=time-codes(&.*)?$    GCSS report

The Old Total Equipment Utilization Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/equipment/totalEquipmentUtilization
    ...    \\/protected\\/reports\\/equipment-utilization(\\?.*)?$    Equipment utilization

The Old Individual Cargo Fuel Mileage Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/equipment/reports/individualTotalCargoFuelMileage
    ...    \\/protected\\/reports\\/vehicle-cargo-fuel-mileage(\\?.*)?$    Vehicle cargo, fuel and mileage

The Old Comptroller Report Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/transportation/reports/ComptrollerReport
    ...    \\/protected\\/reports\\/comptroller(\\?.*)?$    Comptroller report

The Old Run Roster Report Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/transportation/reports/runRosterReport
    ...    \\/protected\\/reports\\/run-roster(\\?.*)?$    Run roster

The Old Master Log Dispatcher Report Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/transportation/reports/masterLogDispatcherReport
    ...    \\/protected\\/reports\\/master-log-dispatch(\\?.*)?$    Master Log dispatch report

The Old Data Summary Address Forwards At 1440
    [Tags]    spec:reports-graduate
    Check Report Address Forwards    protected/admin/system/dataSummary
    ...    \\/protected\\/reports\\/data-summary(\\?.*)?$    Data summary

The Report Library Opens The New Runners At 1440
    [Documentation]    Live: the library lists only the reports the account may run; each link shown is checked (at least one).
    [Tags]    spec:reports-graduate
    Check Report Library Links

The Report Library Finds The Old Capacity Reports And Opens The Breakdown Tab At 1440
    [Tags]    spec:reports-graduate
    Check Report Library Capacity

Cargo By Class Of Supply Shows The Totals For The Default Unit And Dates At 1440
    [Tags]    spec:reports-graduate
    Check Cargo By Class Totals    1440    900

Cargo By Class Of Supply Shows The Totals For The Default Unit And Dates At 390
    [Tags]    spec:reports-graduate
    Check Cargo By Class Totals    390    844

GCSS Report Shows The Match Counts And The Time Codes Tab After A TAMCN At 1440
    [Documentation]    Live: the first TAMCN offered.
    [Tags]    spec:reports-graduate
    Check GCSS Report    1440    900

GCSS Report Shows The Match Counts And The Time Codes Tab After A TAMCN At 390
    [Tags]    spec:reports-graduate
    Check GCSS Report    390    844

Equipment Utilization Shows Every Vehicle With Totals And Narrows To A TAMCN At 1440
    [Tags]    spec:reports-graduate
    Check Equipment Utilization    1440    900

Equipment Utilization Shows Every Vehicle With Totals And Narrows To A TAMCN At 390
    [Tags]    spec:reports-graduate
    Check Equipment Utilization    390    844

Vehicle Cargo Fuel And Mileage Picks A Vehicle By Serial And Shows Its Trips At 1440
    [Documentation]    Live: the first vehicle the picker offers for "D" (a TAMCN letter).
    [Tags]    spec:reports-graduate
    Check Vehicle Report Picks A Vehicle    1440    900

Vehicle Cargo Fuel And Mileage Picks A Vehicle By Serial And Shows Its Trips At 390
    [Tags]    spec:reports-graduate
    Check Vehicle Report Picks A Vehicle    390    844

Comptroller Report Shows Costs And Totals And Narrows To One Status At 1440
    [Tags]    spec:reports-graduate
    Check Comptroller Narrows To A Status    1440    900

Comptroller Report Shows Costs And Totals And Narrows To One Status At 390
    [Tags]    spec:reports-graduate
    Check Comptroller Narrows To A Status    390    844

Run Roster Shows Missions Opens One To Its Loads And Lists Unassigned TMRs At 1440
    [Documentation]    Live: the first mission listed (skips when none); Unassigned TMRs is checked in mock mode only.
    [Tags]    spec:reports-graduate
    Check Run Roster    1440    900

Run Roster Shows Missions Opens One To Its Loads And Lists Unassigned TMRs At 390
    [Tags]    spec:reports-graduate
    Check Run Roster    390    844

Run Roster Exports An Excel Workbook At 1440
    [Documentation]    Live: the Export menu is opened and closed (the export POSTs its audit record).
    [Tags]    spec:reports-graduate
    Check Run Roster Export

Driver Availability Pressing The Ticked Tomorrow Again Replaces A Bad Typed Date At 1440
    [Tags]    spec:reports-graduate
    Check Driver Availability Tomorrow    1440    900

Driver Availability Pressing The Ticked Tomorrow Again Replaces A Bad Typed Date At 390
    [Tags]    spec:reports-graduate
    Check Driver Availability Tomorrow    390    844

Master Log Dispatch Report Shows Trips With Totals And Narrows To One Dispatcher At 1440
    [Documentation]    Live: the first dispatcher offered.
    [Tags]    spec:reports-graduate
    Check Master Log Narrows To A Dispatcher    1440    900

Master Log Dispatch Report Shows Trips With Totals And Narrows To One Dispatcher At 390
    [Tags]    spec:reports-graduate
    Check Master Log Narrows To A Dispatcher    390    844

Data Summary Shows The Unit Profile Record Counts And Missions At 1440
    [Tags]    spec:reports-graduate
    Check Data Summary

A Report That Needs A Vehicle Opens Its Filters With The Picker At 1440
    [Tags]    spec:reports-graduate
    Check Vehicle Report Opens Its Filters    1440    900

A Report That Needs A Vehicle Opens Its Filters With The Picker At 390
    [Tags]    spec:reports-graduate
    Check Vehicle Report Opens Its Filters    390    844

GCSS Time Codes Open The Filters For The TAMCN At 1440
    [Tags]    spec:reports-graduate
    Check GCSS Time Codes Open Filters    1440    900

GCSS Time Codes Open The Filters For The TAMCN At 390
    [Tags]    spec:reports-graduate
    Check GCSS Time Codes Open Filters    390    844

# ==============================================================================
# reports-wp75.spec.ts (#721, #722, #723, #724, #770)
# ==============================================================================
The Calendar Stops At The Year 1000 And The Longest Period Is Said At The Dates At 1440
    [Tags]    spec:reports-wp75
    Check Calendar Stops At Year 1000    1440    900

The Calendar Stops At The Year 1000 And The Longest Period Is Said At The Dates At 390
    [Tags]    spec:reports-wp75
    Check Calendar Stops At Year 1000    390    844

Columns Has Show All At 1440
    [Tags]    spec:reports-wp75
    Check Columns Show All    1440    900

Columns Has Show All At 390
    [Tags]    spec:reports-wp75
    Check Columns Show All    390    844

The Line Above Cargo By Class Names The Scope Only At 1440
    [Tags]    spec:reports-wp75
    Check Cargo By Class Line    1440    900

The Line Above Cargo By Class Names The Scope Only At 390
    [Tags]    spec:reports-wp75
    Check Cargo By Class Line    390    844

The Vehicle Report Has All Dates At 1440
    [Documentation]    Mock: vehicle 5001 (X90101). Live: the first vehicle the picker offers for "D".
    [Tags]    spec:reports-wp75
    Check Vehicle Report All Dates    1440    900

The Vehicle Report Has All Dates At 390
    [Tags]    spec:reports-wp75
    Check Vehicle Report All Dates    390    844

# ==============================================================================
# sitrep.spec.ts (V797): sizes set on desktop Chromium (no touch)
# ==============================================================================
Send A SITREP From The Watch Log Is Filled From GLADM And Goes As Urgent At 1440
    [Documentation]    Live: the form is filled in and cancelled before Send (nothing sent).
    [Tags]    spec:sitrep
    Check Send A SITREP    1440    900

Send A SITREP From The Watch Log Is Filled From GLADM And Goes As Urgent At 768
    [Tags]    spec:sitrep
    Check Send A SITREP    768    1024

Send A SITREP From The Watch Log Is Filled From GLADM And Goes As Urgent At 390
    [Tags]    spec:sitrep
    Check Send A SITREP    390    844

Send A SITREP From The Watch Log Is Filled From GLADM And Goes As Urgent At 844 Landscape
    [Tags]    spec:sitrep
    Check Send A SITREP    844    390

A Pasted SITREP Is Read Into The Form With Guesses Marked And Nothing Sent At 1440
    [Documentation]    POST /sitreps/preview (reads the text, saves nothing) runs on live too; the dialog is cancelled.
    [Tags]    spec:sitrep
    Check Paste A SITREP    1440    900

A Pasted SITREP Is Read Into The Form With Guesses Marked And Nothing Sent At 768
    [Tags]    spec:sitrep
    Check Paste A SITREP    768    1024

A Pasted SITREP Is Read Into The Form With Guesses Marked And Nothing Sent At 390
    [Tags]    spec:sitrep
    Check Paste A SITREP    390    844

A Pasted SITREP Is Read Into The Form With Guesses Marked And Nothing Sent At 844 Landscape
    [Tags]    spec:sitrep
    Check Paste A SITREP    844    390

A Mission's Comments And History Tab Lists Its SITREPs And Sends One At 1440
    [Documentation]    Mock: mission 7001. Live: the first listed mission with a SITREP panel; the form is cancelled before
    ...                Send.
    [Tags]    spec:sitrep
    Check Mission SITREPs    1440    900

A Mission's Comments And History Tab Lists Its SITREPs And Sends One At 768
    [Tags]    spec:sitrep
    Check Mission SITREPs    768    1024

A Mission's Comments And History Tab Lists Its SITREPs And Sends One At 390
    [Tags]    spec:sitrep
    Check Mission SITREPs    390    844

A Mission's Comments And History Tab Lists Its SITREPs And Sends One At 844 Landscape
    [Tags]    spec:sitrep
    Check Mission SITREPs    844    390

# ==============================================================================
# today-headline-link.spec.ts (#1263)
# ==============================================================================
The Record The Headline Names First Opens Its Page At 1440
    [Documentation]    Live: skips when the account's S-4 brief names no record.
    [Tags]    spec:today-headline-link    needs-review
    Check Headline Names First Record    1440    900

The Record The Headline Names First Opens Its Page At 390
    [Tags]    spec:today-headline-link    needs-review
    Check Headline Names First Record    390    844

# ==============================================================================
# today-resource-tasking.spec.ts (#1265)
# ==============================================================================
The Dispatcher Sees The Missions The Unit Is Asked To Resource At 1440
    [Documentation]    Mock: unit 113 without sub-units. Live: the account's own unit (skips when none is asked for).
    [Tags]    spec:today-resource-tasking    needs-review
    Check Dispatcher Missions To Resource    1440    900

The Dispatcher Sees The Missions The Unit Is Asked To Resource At 390
    [Tags]    spec:today-resource-tasking    needs-review
    Check Dispatcher Missions To Resource    390    844

# ==============================================================================
# trackers-graduate.spec.ts
# ==============================================================================
The Old Graphic Mission Tracker Address Forwards To The Operations Map At 1440
    [Tags]    spec:trackers-graduate
    Check Tracker Address Forwards To Map    protected/mission/tracker

The Old Convoy Tracker Address Forwards To The Operations Map At 1440
    [Tags]    spec:trackers-graduate
    Check Tracker Address Forwards To Map    protected/mission/convoyTracker

The Old Convoys Address Forwards To The Operations Map At 1440
    [Tags]    spec:trackers-graduate
    Check Tracker Address Forwards To Map    protected/missions/convoys

An Old Tracker Address With A Mission Opens The Map Focused On It At 1440
    [Tags]    spec:trackers-graduate
    Open Reports Page    protected/mission/tracker?missionId=35    what=the Operations map
    Location Should Match    \\/protected\\/map\\?.*focus=mission(%3A|:)35
    Reports Writes Should Not Have Been Tried

The Old Mission Tracker List Address Forwards To Active Missions At 1440
    [Tags]    spec:trackers-graduate
    Check Tracker List Forwards To Active    protected/mission/trackerList    1440    900

The Old Mission Tracker List Address Forwards To Active Missions At 390
    [Tags]    spec:trackers-graduate
    Check Tracker List Forwards To Active    protected/mission/trackerList    390    844

The Old Missions Tracker List View Address Forwards To Active Missions At 1440
    [Tags]    spec:trackers-graduate
    Check Tracker List Forwards To Active    protected/missions/tracker?view=list    1440    900

The Old Missions Tracker List View Address Forwards To Active Missions At 390
    [Tags]    spec:trackers-graduate
    Check Tracker List Forwards To Active    protected/missions/tracker?view=list    390    844

The Menu Has No Tracker Entries And Active Missions Opens The View At 1440
    [Tags]    spec:trackers-graduate
    Check Menu Has No Trackers

A Row On The Active List Shows Its Mission On The Map At 1440
    [Documentation]    Live: the first listed active mission (skips when none).
    [Tags]    spec:trackers-graduate
    Check Row Shows Mission On Map

# ==============================================================================
# wp101-reports-today.spec.ts (#499, #527, #560)
# ==============================================================================
The Breakdown Tab Lists Every Cargo Type With The Legacy Columns At 1440
    [Tags]    spec:wp101-reports-today
    Check Breakdown Tab Columns    1440    900

The Breakdown Tab Lists Every Cargo Type With The Legacy Columns At 390
    [Tags]    spec:wp101-reports-today
    Check Breakdown Tab Columns    390    844

The Comptroller Report Lists Funded TMRs Only Unless Asked At 1440
    [Documentation]    Live: skips when the account's report has no TMR without funding.
    [Tags]    spec:wp101-reports-today
    Check Comptroller Unfunded    1440    900

The Comptroller Report Lists Funded TMRs Only Unless Asked At 390
    [Tags]    spec:wp101-reports-today
    Check Comptroller Unfunded    390    844

The Request List Paging Bar Stays At The Foot Of The Window At 1440
    [Documentation]    Live: skips when the account's list has no paging bar or too few rows to scroll.
    [Tags]    spec:wp101-reports-today
    Check Paging Bar Stays Docked    1440    900

The Request List Paging Bar Stays At The Foot Of The Window At 390
    [Tags]    spec:wp101-reports-today
    Check Paging Bar Stays Docked    390    844

*** Keywords ***
# ==============================================================================
# availability-chart-zulu-days (#1371)
# ==============================================================================
Check Chart Groups By Zulu Day
    ${is_mock}=    Is Mock Mode
    Open Reports Page    ${EQUIPMENT_CHART}    timezone=${LA_ZONE}    what=the Equipment Availability Chart
    # The note can be hidden for good by the user (a saved setting), so it is looked for in mock mode only.
    IF    ${is_mock}    Node Text Should Be Shown    ${NONE}    ZULU Calendar Day    timeout=30s
    Tick Role Box    checkbox    Include sub-units
    ${chart}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="hour-dots-chart"]
    ...    timeout=30s
    Skip Live If    not ${chart}    The live chart shows no hour dots (no part-day entry in the next five days).
    Should Be True    ${chart}    No hour-dots chart shows.
    ${csv}=    Open Export Menu Item    CSV (.csv)
    IF    not ${is_mock}
        # The export POSTs its audit record (a write): the menu is only opened and closed.
        Press Escape
        Reports Writes Should Not Have Been Tried
        RETURN
    END
    ${result}=    Record And Download    ${csv}
    ${rows}=    Downloaded CSV Rows    ${result}[file]
    # Today's Zulu 00:00 on a Los Angeles clock: where every part-day stretch starts.
    ${local_start}=    Evaluate
    ...    datetime.datetime.combine(datetime.datetime.now(datetime.timezone.utc).date(), datetime.time(0), tzinfo=datetime.timezone.utc).astimezone(zoneinfo.ZoneInfo($LA_ZONE)).strftime('%H%M')
    ...    modules=datetime,zoneinfo
    Should Not Be Equal    ${local_start}    0000
    # A marking line may come first and last: the table starts at its header row.
    ${start}=    Evaluate    next((i for i, r in enumerate($rows) if 'TAMCN' in r), -1)
    Should Be True    ${start} >= 0    The CSV has no TAMCN header row.
    ${width}=    Evaluate    len($rows[${start}])
    Should Be True    ${width} > 5    The header has ${width} columns, not the five days and more.
    # The last five columns are the five Zulu days.
    ${stretches}=    Evaluate
    ...    (lambda rows, s, w: [p for r in rows[s + 1:] if len(r) == w for c in r[w - 5:] for p in c.split('; ') if re.search(r'\\d{4}-\\d{4}', p)])($rows, ${start}, ${width})
    ...    modules=re
    Should Not Be Empty    ${stretches}    No vehicle is out for part of a day in the next five.
    FOR    ${stretch}    IN    @{stretches}
        # "Maintenance Deadlined 1600-1459 local": the Zulu day's hours on the local clock, the zone named.
        Should Match Regexp    ${stretch}    ${SPACE}${local_start}-\\d{4} local$
    END

# ==============================================================================
# availability-days-shown (#1396)
# ==============================================================================
Check Days Shown Label
    [Arguments]    ${path}    ${what}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    ${path}    what=${what}
    ${days}=    Wait For Role Element    combobox    Days shown    exact=${True}    timeout=30
    IF    ${is_mock}
        Element Text Should Become    ${days}    5 days
    ELSE
        Element Text Should Match Now    ${days}    ^\\d+ days?$
    END
    Focus Element By Script    ${days}
    ${legend}=    Execute Javascript
    ...    const root = arguments[0].closest('div[class*="MuiInputBase-root"]'); const l = root && root.querySelector('fieldset legend');
    ...    return l ? l.textContent.replace(/[\\s\\u200b]+/g, ' ').trim() : null;
    ...    ARGUMENTS    ${days}
    Should Be Equal    ${legend}    Days shown
    ${label_shown}=    Execute Javascript
    ...    const root = arguments[0].closest('div[class*="MuiInputBase-root"]'); let p = root && root.previousElementSibling;
    ...    while (p && p.tagName !== 'LABEL') p = p.previousElementSibling;
    ...    return !!p && p.getClientRects().length > 0 && getComputedStyle(p).visibility !== 'hidden';
    ...    ARGUMENTS    ${days}
    Should Be True    ${label_shown}    The Days shown box has no label shown before it.
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# availability-export-model (#1394), availability-licensed-for-replace (#1392)
# ==============================================================================
Check Export Names Licensed For Model
    ${is_mock}=    Is Mock Mode
    Open Reports Page    ${PERSONNEL_LIST}    what=the Personnel Availability List
    Node Text Should Be Shown    ${NONE}    Free days    timeout=20s
    Pick Licensed For Model
    IF    ${is_mock}    Node Text Should Be Shown    ${NONE}    Walsh, Ethan
    # On screen the model is the Picked line, not a column.
    Role Count Should Reach    columnheader    Licensed for    0    exact=${True}
    ${csv}=    Open Export Menu Item    CSV (.csv)
    IF    not ${is_mock}
        Press Escape
        Reports Writes Should Not Have Been Tried
        RETURN
    END
    ${result}=    Record And Download    ${csv}
    Should Be Equal    ${result}[file][name]    availability-List-D0198-MKR18.csv
    ${text}=    Downloaded Text    ${result}[file]
    ${lines}=    Evaluate    $text.lstrip('\\ufeff').strip().splitlines()
    Should Contain    ${lines}[0]    Licensed for
    ${rows}=    Evaluate    $lines[1:]
    Should Not Be Empty    ${rows}
    FOR    ${row}    IN    @{rows}
        Should Contain    ${row}    D0198 MKR18
    END

Check Licensed For Keeps Typed Code
    ${is_mock}=    Is Mock Mode
    Open Reports Page    ${PERSONNEL_LIST}    what=the Personnel Availability List
    Node Text Should Be Shown    ${NONE}    Free days    timeout=20s
    Pick Licensed For Model
    ${picker}=    Wait For Role Element    combobox    /^Licensed for/
    # Paste the NSN over the whole pick: the box keeps it and the pick is gone.
    Select Text Of Field    ${picker}
    Paste Text    2320999001011
    Field Value Should Be    ${picker}    2320999001011
    Node Text Count Should Be    ${NONE}    /Picked:/    0
    IF    ${is_mock}
        # Enter: MK23 (NSN 2320-99-900-1011) is picked, as when the box starts empty.
        Press Keys    ${NONE}    ENTER
        Main Text Should Match Line    Picked: .*MK23\\b
    END
    # Type a model over the pick key by key: every key stays.
    Select Text Of Field    ${picker}
    Press Keys    ${NONE}    M    K    R    1    8
    Field Value Should Be    ${picker}    MKR18
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# availability-list-back-restores (#1393)
# ==============================================================================
Check Back Restores Personnel List Filters
    ${is_mock}=    Is Mock Mode
    Open Reports Page    ${PERSONNEL_LIST}    what=the Personnel Availability List
    Node Text Should Be Shown    ${NONE}    Free days    timeout=20s
    Tick Role Box    checkbox    Include sub-units
    Click Role Element    combobox    Days shown    exact=${True}
    Click Role Element    option    3 days    exact=${True}
    ${label}=    Pick Licensed For Model
    Tick Role Box    switch    Fully available on every day
    Location Should Match    [?&]free\=true
    Location Should Match    [?&]days\=3
    IF    ${is_mock}
        ${row}=    Row With Text    main    Walsh    timeout=20s
        ${open}=    Wait For Role Element    button    /Open the record/    within=${row}
    ELSE
        ${any}=    Role Shown Within    button    /Open the record/    within=main
        Skip If    not ${any}    Nobody on the live list holds ${label} and is free on every day.
        ${open}=    Wait For Role Element    button    /Open the record/    within=main
    END
    Click Element    ${open}
    Location Should Match    \\/personnel\\/\\d+
    Go Back
    Node Text Should Be Shown    ${NONE}    Free days    timeout=20s
    ${sub}=    Wait For Role Element    checkbox    Include sub-units    exact=${True}
    Element Checked Should Be    ${sub}    ${True}
    ${days}=    Wait For Role Element    combobox    Days shown    exact=${True}
    Element Text Should Become    ${days}    3 days
    ${picker}=    Wait For Role Element    combobox    /^Licensed for/
    IF    ${is_mock}
        Field Value Should Be    ${picker}    D0198 MKR18
        Main Text Should Match Line    Picked: .*MKR18
    ELSE
        Field Value Should Match    ${picker}    .+
        Main Text Should Match Line    Picked:
    END
    ${fully}=    Wait For Role Element    switch    Fully available on every day    exact=${True}
    Element Checked Should Be    ${fully}    ${True}
    IF    ${is_mock}
        Row With Text    main    Walsh    timeout=20s
        Item With Text Count Should Be    main    tr, [role=row]    Patel, Ryan    0
    END
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# availability-manager-clear (#310, #311, #507)
# ==============================================================================
Check Manager Clear Empties Status
    [Arguments]    ${path}    ${what}
    Open Reports Page    ${path}    what=${what}
    ${status}=    Wait For Role Element    combobox    Status    exact=${True}    timeout=20
    Element Should Be Enabled Now    ${status}
    Click Element    ${status}
    ${first}=    Wait For Role Element    option    timeout=20
    ${picked}=    Execute Javascript    return arguments[0].textContent || '';    ARGUMENTS    ${first}
    Click Element    ${first}
    Field Value Should Be    ${status}    ${picked}
    Click Element    ${FORM_CLEAR}
    Field Value Should Be    ${status}    ${EMPTY}
    Reports Writes Should Not Have Been Tried

First Date Column Text
    [Documentation]    The first column heading in main that reads as a day ("25 Nov 2026").
    ${text}=    Execute Javascript
    ...    const th = [...document.querySelectorAll('main th')].find((t) => /^\\d{2} \\w{3} \\d{4}$/.test((t.textContent || '').replace(/\\s+/g, ' ').trim()));
    ...    return th ? th.textContent.replace(/\\s+/g, ' ').trim() : null;
    Should Not Be Equal    ${text}    ${None}    No day column heading shows.
    RETURN    ${text}

First Date Column Is Start Date
    [Arguments]    ${start}
    ${value}=    Get Value    ${start}
    First Date Column Is    ${value}

First Date Column Should Be
    [Arguments]    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    First Date Column Is    ${expected}

First Date Column Is
    [Arguments]    ${expected}
    ${text}=    First Date Column Text
    Should Be Equal    ${text}    ${expected}

Check Start Day Beyond A Year Refused
    [Arguments]    ${path}    ${what}
    Open Reports Page    ${path}    what=${what}
    ${start}=    Wait For Role Element    textbox    Start Date    exact=${True}    timeout=30
    # Read once the page has settled: its first day column is the Start Date's day.
    Wait Until Keyword Succeeds    20s    250ms    First Date Column Is Start Date    ${start}
    ${before}=    First Date Column Text
    Fill Field    ${start}    29 Oct 2035
    Press Keys    ${NONE}    TAB
    Scope Text Should Match    body    Pick a start day up to 365 days ahead
    First Date Column Should Be    ${before}
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# availability-managers-include-sub-units (#1225), availability-managers-wp115 (#879-#884)
# ==============================================================================
Check Manager Include Sub Units Box
    [Arguments]    ${path}    ${request}    ${what}
    Open Reports Page    ${path}    what=${what}
    ${sub}=    Wait For Role Element    checkbox    Include sub-units    exact=${True}    timeout=20
    Element Checked Should Be    ${sub}    ${True}    20s
    Role Count Should Reach    switch    ${NONE}    0
    Click Element    ${sub}
    Element Checked Should Be    ${sub}    ${False}
    ${before}=    Fetch Count
    Click Element    ${FORM_SEARCH}
    ${search}=    New Fetch Should Be Sent    ${before}    ^(?=.*owningUnitId=).*${request}
    ${subordinate}=    Url Query Param    ${search}[url]    includeSubordinateUnits
    Should Be Equal    ${subordinate}    ${None}
    ${owned}=    Url Query Param    ${search}[url]    includeOwnedSubUnits
    Should Be Equal    ${owned}    ${None}
    Reports Writes Should Not Have Been Tried

Every Row Should Contain
    [Arguments]    ${css}    ${text}
    ${texts}=    Execute Javascript    return [...document.querySelectorAll(arguments[0])].map((r) => (r.textContent || '').toLowerCase());
    ...    ARGUMENTS    ${css}
    Should Not Be Empty    ${texts}
    ${want}=    Evaluate    $text.lower()
    FOR    ${t}    IN    @{texts}
        Should Contain    ${t}    ${want}
    END

Check Personnel Manager Search And Refresh
    Open Reports Page    ${PERSONNEL_MANAGER}    what=the Personnel Unit Availability Manager
    ${status}=    Wait For Role Element    combobox    Status    exact=${True}    timeout=20
    Element Should Be Enabled Now    ${status}
    # Status goes as a number, never "[object Object]" (#879).
    Click Element    ${status}
    Click Role Element    option
    ${before}=    Fetch Count
    Click Element    ${FORM_SEARCH}
    ${search}=    New Fetch Should Be Sent    ${before}    /personnel\\?(.*&)?status\=
    ${value}=    Url Query Param    ${search}[url]    status
    Should Match Regexp    ${value}    ^\\d+$
    # Clear, then a name search filters the grid to that name.
    Click Element    ${FORM_CLEAR}
    Click Element    ${FORM_SEARCH}
    ${listed}=    Run Keyword And Return Status    Node Should Be Shown    main tbody tr    timeout=20s
    Skip Live If    not ${listed}    The live manager lists nobody for the account's unit.
    ${first}=    Node Element    main tbody tr
    # The Name column reads "LCpl Delgado, Nina": the last name is the word before the comma.
    ${name}=    Execute Javascript    const td = arguments[0].querySelectorAll('td')[1]; return td ? td.textContent.trim() : '';
    ...    ARGUMENTS    ${first}
    ${last}=    Evaluate    ($name.split(',')[0].split() or [''])[-1]
    Should Not Be Empty    ${last}
    ${field}=    Wait For Role Element    textbox    Last Name    exact=${True}
    Fill Field    ${field}    ${last}
    Click Element    ${FORM_SEARCH}
    Node Should Contain    main tbody tr    ${last}
    Wait Until Keyword Succeeds    15s    250ms    Every Row Should Contain    main tbody tr    ${last}
    # Refresh asks the server for the people again and says so (#882, #881).
    ${before}=    Fetch Count
    Click Role Element    button    /Data loaded/
    New Fetch Should Be Sent    ${before}    /personnel\\?.*lastName\=
    Item With Text    ${NONE}    [role=status], output    /Updated just now/
    # The Update section names who is selected (#880): a row ticked in the page, nothing updated.
    ${row}=    Node Element    main tbody tr
    ${box}=    Wait For Role Element    checkbox    within=${row}
    ${on}=    Is Element Checked    ${box}
    IF    not ${on}    Click Element    ${box}
    ${chosen}=    Wait For Role Element    region    Selected for this update    exact=${True}
    Element Text Should Contain Now    ${chosen}    Updating 1 person
    Element Text Should Contain Now    ${chosen}    ${last}
    Reports Writes Should Not Have Been Tried

Check Equipment List Row Icons
    Open Reports Page    ${EQUIPMENT_LIST}    what=the Equipment Availability List
    ${any}=    Role Shown Within    button    /^Quick look/    timeout=30
    Skip Live If    not ${any}    The live Equipment Availability List lists no vehicle.
    ${quick}=    Wait For Role Element    button    /^Quick look/
    Verify Role Element Visible    button    /^Open the record/
    Mouse Over    ${quick}
    Verify Role Element Visible    tooltip    Quick look    exact=${True}
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# availability-personnel-list (F80, #670)
# ==============================================================================
Check Personnel List Shows Sub Unit Leave
    ${is_mock}=    Is Mock Mode
    Open Reports Page    ${PERSONNEL_LIST}    what=the Personnel Availability List
    IF    ${is_mock}    Row With Text    main    Nguyen    timeout=30s
    Tick Role Box    checkbox    Include sub-units
    IF    ${is_mock}
        ${row}=    Row With Text    main    Nguyen    timeout=20s
        Node Text Should Be Shown    ${row}    Leave (Annual)    timeout=20s
        # #670: statuses are coloured chips (leave gray, Available green), each with an icon.
        ${leave}=    Item With Text    ${row}    [data-slot="status-pill"]    Leave (Annual)
        ${status}=    Get Element Attribute    ${leave}    data-status
        Should Be Equal    ${status}    draft
        ${icons}=    Execute Javascript    return arguments[0].querySelectorAll('svg').length;    ARGUMENTS    ${leave}
        Should Be Equal As Integers    ${icons}    1
        Item With Text    main    tr [data-slot="status-pill"][data-status="done"], [role=row] [data-slot="status-pill"][data-status="done"]
        ...    Available
    ELSE
        ${any}=    Run Keyword And Return Status    Node Should Be Shown    [data-slot="status-pill"]    main    20s
        Skip If    not ${any}    The live list shows no status chip.
        ${bad}=    Execute Javascript
        ...    return [...document.querySelectorAll('main [data-slot="status-pill"]')].filter((p) => p.querySelectorAll('svg').length !== 1
        ...      || (/^Available$/.test((p.textContent || '').trim()) && p.getAttribute('data-status') !== 'done')).length;
        Should Be Equal As Integers    ${bad}    0    ${bad} status chips lack their one icon or an Available chip is not green.
    END
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# availability-phone-start-date (#1206, #1207, #1215), availability-phone-status-width (#1221)
# ==============================================================================
Check Start Date As Wide As Range
    [Arguments]    ${path}    ${what}
    Open Reports Page    ${path}    390    844    what=${what}
    ${start}=    Wait For Role Element    textbox    Start Date    exact=${True}    timeout=30
    ${range}=    Item With Text    ${NONE}    [role=combobox]    /\\d+ days/
    # The design-system date field (#1384): its box is the input with the calendar button inside it.
    ${start_box}=    Outline Box    ${start}    div[@data-slot\="date-input"]
    ${range_box}=    Outline Box    ${range}    ${MUI_ROOT}
    Should Be True    abs(${start_box}[width] - ${range_box}[width]) <= 2
    ...    Start Date is ${start_box}[width]px wide, the Range box ${range_box}[width]px.
    Should Be True    abs(${start_box}[x] - ${range_box}[x]) <= 2
    ...    Start Date starts at ${start_box}[x]px, the Range box at ${range_box}[x]px.
    Reports Writes Should Not Have Been Tried

Check Status As Wide As Other Fields
    [Arguments]    ${path}    ${other}    ${what}
    Open Reports Page    ${path}    390    844    what=${what}
    ${status}=    Wait For Role Element    combobox    Status    exact=${True}    timeout=20
    Element Should Be Enabled Now    ${status}
    ${field}=    Wait For Role Element    textbox    ${other}    exact=${True}
    ${status_box}=    Outline Box    ${status}    ${MUI_ROOT}
    ${other_box}=    Outline Box    ${field}    ${MUI_ROOT}
    Should Be True    abs(${status_box}[width] - ${other_box}[width]) <= 2
    ...    Status is ${status_box}[width]px wide, ${other} ${other_box}[width]px.
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# availability-start-date-typing (#1384)
# ==============================================================================
Check Refused Start Day Keeps Range
    [Arguments]    ${path}    ${what}
    ${is_mock}=    Is Mock Mode
    # Mock: today is pinned to 25 Nov 2026 (its last allowed start day 25 Nov 2027); live: today in Zulu, as the lists
    # count their days (the machine's own date can be a day behind).
    ${today}=    Evaluate    datetime.date(2026, 11, 25) if $is_mock else datetime.datetime.utcnow().date()    modules=datetime
    ${last}=    Evaluate    $today + datetime.timedelta(days=365)    modules=datetime
    ${month_end}=    Evaluate    calendar.monthrange($last.year, $last.month)[1]    modules=calendar
    Skip Live If    ${last.day} >= ${month_end}
    ...    The last allowed start day (${last}) ends its month: the next day can't be typed over its day alone.
    ${today_text}=    Evaluate    $today.strftime('%d %b %Y')
    ${last_text}=    Evaluate    $last.strftime('%d %b %Y')
    ${typed}=    Evaluate    '%02d' % ($last.day + 1)
    Open Reports Page    ${path}    seeds=${NOV25_JS}    what=${what}
    ${start}=    Wait For Role Element    textbox    Start Date    exact=${True}    timeout=30
    First Date Column Should Be    ${today_text}    20s
    Fill Field    ${start}    ${last_text}
    Press Keys    ${NONE}    TAB
    First Date Column Should Be    ${last_text}
    Field Value Should Be    ${start}    ${last_text}
    # Replace the day with the next one, one key at a time, then leave the field.
    Click Element    ${start}
    Press Keys    ${NONE}    HOME    SHIFT+ARROW_RIGHT    SHIFT+ARROW_RIGHT
    Press Keys    ${NONE}    ${typed[0]}    ${typed[1]}    TAB
    Node Text Should Be Shown    ${NONE}    Pick a start day up to 365 days ahead (by ${last_text}).
    First Date Column Should Be    ${last_text}
    # Not even after the pause that applies a typed date.
    Sleep    1.5s
    First Date Column Is    ${last_text}
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# capacity-allocation
# ==============================================================================
Capacity Slider
    [Documentation]    The board's allocation slider named ${name} (a range input; waits up to 30 s).
    [Arguments]    ${name}
    ${slider}=    Wait Until Keyword Succeeds    30s    500ms    Labelled Control    ${CAPACITY_MAIN}    ${name}    ${True}
    RETURN    ${slider}

Allocation Should Settle
    Node Text Count Should Be    ${CAPACITY_MAIN}    Calculating allocation…    0    timeout=30s

Select Capacity Day
    [Documentation]    selectDay: the Day (Zulu) radio ${day} (0-4); on a phone through the Board settings sheet.
    [Arguments]    ${day}
    ${settings}=    Count Role Elements    button    /^Board settings:/    within=${CAPACITY_MAIN}
    IF    ${settings} > 0
        Click Role Element    button    /^Board settings:/    within=${CAPACITY_MAIN}
        ${sheet}=    Wait For Role Element    dialog    Board settings    exact=${True}
        ${group}=    Wait For Role Element    radiogroup    Day (Zulu)    exact=${True}    within=${sheet}
        Click Role Element    radio    within=${group}    index=${day}
        Click Role Element    button    Show figures    exact=${True}    within=${sheet}
        Wait Until Keyword Succeeds    10s    250ms    Element Gone Or Detached    ${sheet}
    ELSE
        ${group}=    Wait For Role Element    radiogroup    Day (Zulu)    exact=${True}    within=${CAPACITY_MAIN}
        Click Role Element    radio    within=${group}    index=${day}
    END
    Location Should Match    [?&]day\=${day}(&|$)

Allocation Posts
    [Documentation]    The allocation requests the page sent (POST .../capacity-breakdown/allocation, its /jobs too when
    ...                ${jobs}), with their JSON bodies.
    [Arguments]    ${jobs}=${False}
    ${pattern}=    Set Variable If    ${jobs}    /capacity-breakdown/allocation    /capacity-breakdown/allocation(\\?|$)
    ${posts}=    Fetches Since    0    ${pattern}    POST
    ${bodies}=    Evaluate    [json.loads(f['body']) for f in $posts if f.get('body')]    modules=json
    RETURN    ${bodies}

Allocation Scopes Should Be Sent
    ${bodies}=    Allocation Posts
    Should Not Be Empty    ${bodies}    No allocation was asked for yet.
    ${scopes}=    Evaluate    [b.get('includeSubUnits') for b in $bodies]
    RETURN    ${scopes}

Allocation Scope Should Include
    [Arguments]    ${scope}
    ${scopes}=    Allocation Scopes Should Be Sent
    Should Contain    ${scopes}    ${scope}

Sub Units Toggle
    ${toggle}=    Wait For Role Element    checkbox    Include sub-units    exact=${True}    timeout=20
    RETURN    ${toggle}

Check Failed Allocation Cards
    Open Reports Page    protected/capacity?sub\=true    scripts=${ALLOCATION_FAILS_JS}    what=the Capacity board
    Verify Role Element Visible    button    Retry allocation    exact=${True}    within=${CAPACITY_MAIN}    timeout=30
    FOR    ${id}    IN    cargo    pax    fuel    water
        ${card}=    Node Element    ${CAPACITY_MAIN} [data-category="${id}"]
        Node Text Should Be Shown    ${card}    Unable to calculate    exact=${True}
        Node Should Be Shown    [data-slot="allocation-error"] svg    ${card}
        Node Text Count Should Be    ${card}    Allocation figures pending    0    exact=${True}
        Node Text Count Should Be    ${card}    Calculating capacity…    0    exact=${True}
    END
    Run Accessibility Audit    include_selector=[data-slot="trucks-view"]
    Execute Javascript    window.__capacityFailure.fail = false;
    Click Role Element    button    Retry allocation    exact=${True}    within=${CAPACITY_MAIN}
    Capacity Slider    Allocate cargo
    Css Count Should Be    ${CAPACITY_MAIN} [data-slot="allocation-error"]    0    timeout=30s
    Role Count Should Reach    button    Retry allocation    0    within=${CAPACITY_MAIN}    exact=${True}
    Reports Writes Should Not Have Been Tried

Check Sub Units Need Confirmation
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/capacity    ${width}    ${height}    what=the Capacity board
    IF    ${width} < 768
        Click Role Element    button    /^Board settings:/    timeout=20
    END
    ${toggle}=    Sub Units Toggle
    Element Checked Should Be    ${toggle}    ${False}
    ${scopes}=    Wait Until Keyword Succeeds    30s    500ms    Allocation Scopes Should Be Sent
    Should Not Contain    ${scopes}    ${True}    An allocation took in the sub-units before they were asked for.
    Click Element    ${toggle}
    ${dialog}=    Wait For Role Element    alertdialog    Include sub-units?    exact=${True}
    Element Text Should Contain Now    ${dialog}    may take a long time to complete
    Run Accessibility Audit    include_selector=[role="alertdialog"]
    Location Should Not Match    sub\=true
    Click Role Element    button    Cancel    exact=${True}    within=${dialog}
    Role Count Should Reach    alertdialog    ${NONE}    0
    ${toggle}=    Sub Units Toggle
    Element Checked Should Be    ${toggle}    ${False}
    Click Element    ${toggle}
    ${dialog}=    Wait For Role Element    alertdialog    Include sub-units?    exact=${True}
    Click Role Element    button    Include sub-units    exact=${True}    within=${dialog}
    Role Count Should Reach    alertdialog    ${NONE}    0
    ${toggle}=    Sub Units Toggle
    Element Checked Should Be    ${toggle}    ${True}
    Wait Until Keyword Succeeds    30s    500ms    Allocation Scope Should Include    ${True}
    Click Element    ${toggle}
    ${toggle}=    Sub Units Toggle
    Element Checked Should Be    ${toggle}    ${False}
    Role Count Should Reach    alertdialog    ${NONE}    0
    Reports Writes Should Not Have Been Tried

Check Sliders Allocate Whole Vehicles
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/capacity?sub\=true    ${width}    ${height}    what=the Capacity board
    ${cargo}=    Capacity Slider    Allocate cargo
    Css Count Should Be    ${SLIDERS}    4
    Allocation Should Settle
    ${balanced}=    Field Value    ${cargo}
    ${maximum}=    Get Element Attribute    ${cargo}    max
    Skip Live If    int(${maximum}) <= int(${balanced})    The live cargo slider is already at its most (${balanced} of ${maximum}).
    Should Be True    int(${maximum}) > int(${balanced})
    Focus Element By Script    ${cargo}
    Press Keys    ${NONE}    END
    Field Value Should Be    ${cargo}    ${maximum}
    Allocation Should Settle
    Node Should Contain    [data-category=cargo]    assets allocated    ${CAPACITY_MAIN}
    Role Count Should Reach    alert    ${NONE}    0    within=${CAPACITY_MAIN}
    Select Capacity Day    1
    Allocation Should Settle
    Select Capacity Day    0
    ${cargo}=    Capacity Slider    Allocate cargo
    Field Value Should Be    ${cargo}    ${maximum}
    Click Role Element    button    Balance    exact=${True}    within=${CAPACITY_MAIN}
    Field Value Should Be    ${cargo}    ${balanced}
    Settle Animations
    Page Overflow Should Be At Most    0
    Run Accessibility Audit    include_selector=${CAPACITY_MAIN}
    Reports Writes Should Not Have Been Tried

Slider Value Should Be Below
    [Arguments]    ${slider}    ${limit}
    ${value}=    Field Value    ${slider}
    Should Be True    int(${value}) < int(${limit})    The slider is at ${value}, not below ${limit}.

Check Click Left Of Last Marker
    Open Reports Page    protected/capacity?sub\=true    what=the Capacity board
    ${slider}=    Capacity Slider    Allocate cargo
    ${maximum}=    Get Element Attribute    ${slider}    max
    Skip Live If    int(${maximum}) < 1    The live cargo slider has no truck to allocate.
    Focus Element By Script    ${slider}
    Press Keys    ${NONE}    END
    Field Value Should Be    ${slider}    ${maximum}
    Node Text Count Should Be    ${CAPACITY_MAIN}    Updating truck steps…    0
    # Start away from the endpoint thumb so this is a click on the track, not on the thumb.
    Press Keys    ${NONE}    HOME
    Field Value Should Be    ${slider}    0
    Node Text Count Should Be    ${CAPACITY_MAIN}    Updating truck steps…    0
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${slider}
    ${box}=    Element Box    ${slider}
    ${x}=    Evaluate    ${box}[x] + ${box}[width] - 8.5
    ${y}=    Evaluate    ${box}[y] + ${box}[height] / 2
    Mouse Click At Point    ${x}    ${y}
    Wait Until Keyword Succeeds    10s    250ms    Slider Value Should Be Below    ${slider}    ${maximum}
    Role Count Should Reach    group    Cargo truck steps    0    within=${CAPACITY_MAIN}    exact=${True}
    Role Count Should Reach    alert    ${NONE}    0    within=${CAPACITY_MAIN}
    Reports Writes Should Not Have Been Tried

Check Zero Fuel Stays
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/capacity?sub\=true    ${width}    ${height}    what=the Capacity board
    ${fuel}=    Capacity Slider    Allocate fuel
    Allocation Should Settle
    Focus Element By Script    ${fuel}
    Press Keys    ${NONE}    HOME
    Verify Role Element Visible    button    Fuel: 0 gallons allocated. Open breakdown    exact=${True}    within=${CAPACITY_MAIN}
    Verify Role Element Visible    button    Use automatic fuel    exact=${True}    within=${CAPACITY_MAIN}
    ${priority}=    Wait For Role Element    combobox    Fuel priority    exact=${True}    within=${CAPACITY_MAIN}
    Select From List By Value    ${priority}    1
    IF    ${is_mock}
        ${passengers}=    Wait For Role Element    combobox    Passengers priority    exact=${True}    within=${CAPACITY_MAIN}
        Field Value Should Be    ${passengers}    4
    END
    ${cargo}=    Capacity Slider    Allocate cargo
    Focus Element By Script    ${cargo}
    Press Keys    ${NONE}    END
    Allocation Should Settle
    Field Value Should Be    ${fuel}    0
    Select Capacity Day    1
    Allocation Should Settle
    ${fuel}=    Capacity Slider    Allocate fuel
    Field Value Should Be    ${fuel}    0
    Click Role Element    button    Use automatic fuel    exact=${True}    within=${CAPACITY_MAIN}
    Role Count Should Reach    button    Use automatic fuel    0    within=${CAPACITY_MAIN}    exact=${True}
    Field Value Should Be    ${fuel}    0
    Click Role Element    button    Balance    exact=${True}    within=${CAPACITY_MAIN}
    Allocation Should Settle
    ${priority}=    Wait For Role Element    combobox    Fuel priority    exact=${True}    within=${CAPACITY_MAIN}
    Field Value Should Be    ${priority}    1
    Settle Animations
    Page Overflow Should Be At Most    0
    Reports Writes Should Not Have Been Tried

Allocation Days Should Be
    [Arguments]    ${count}
    ${bodies}=    Allocation Posts    jobs=${True}
    ${days}=    Evaluate    [b.get('date') for b in $bodies]
    ${unique}=    Evaluate    len(set($days))
    Should Be Equal As Integers    ${unique}    ${count}    The page asked for ${unique} days, not ${count}: ${days}
    RETURN    ${days}

Check Each Day Asked Once
    [Arguments]    ${width}
    Open Reports Page    protected/capacity?sub\=true    ${width}    900    what=the Capacity board
    Capacity Slider    Allocate cargo
    Allocation Should Settle
    Wait Until Keyword Succeeds    30s    500ms    Allocation Days Should Be    5
    # Any late duplicate would land within this.
    Sleep    1.5s
    ${days}=    Allocation Days Should Be    5
    Length Should Be    ${days}    5    Allocation requests at ${width}: ${days}
    ${all}=    Get Captured Fetch Requests
    ${limited}=    Evaluate    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if f.get('status') == 429]
    Should Be Empty    ${limited}    The page was answered 429: ${limited}
    ${errors}=    Get Runtime Errors
    ${hits}=    Evaluate    [e for e in $errors if re.search(r'\\b429\\b|Failed to load resource', e)]    modules=re
    Should Be Empty    ${hits}
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# capacity-availability
# ==============================================================================
Check Capacity Availability Fits
    [Arguments]    ${width}    ${height}
    Open Reports Page    ${AVAILABILITY_GRID}    ${width}    ${height}    what=Capacity
    Verify Role Element Visible    heading    /availability · next 5 days$/    within=${CAPACITY_MAIN}    timeout=20
    IF    ${width} >= 1024
        Verify Role Element Visible    table    /availability, next 5 days$/    within=${CAPACITY_MAIN}    timeout=20
    ELSE
        Verify Role Element Visible    list    /availability, next 5 days$/    within=${CAPACITY_MAIN}    timeout=20
        Role Count Should Reach    table    /availability, next 5 days$/    0    within=${CAPACITY_MAIN}
    END
    Main Or Page Should Not Scroll Sideways
    Reports Writes Should Not Have Been Tried

Check Capacity Availability 14 Days Fits
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/capacity?view\=availability&kind=drivers&span=14&sub=true    ${width}    ${height}
    ...    what=Capacity
    Verify Role Element Visible    heading    /availability · next 14 days$/    within=${CAPACITY_MAIN}    timeout=20
    Verify Role Element Visible    list    What the day codes mean    exact=${True}    within=${CAPACITY_MAIN}    timeout=20
    ${fourteen}=    Wait For Role Element    radio    14 days    exact=${True}    within=${CAPACITY_MAIN}
    Element Checked Should Be    ${fourteen}    ${True}
    Main Or Page Should Not Scroll Sideways
    Click Role Element    radio    5 days    exact=${True}    within=${CAPACITY_MAIN}
    Verify Role Element Visible    heading    /availability · next 5 days$/    within=${CAPACITY_MAIN}
    Reports Writes Should Not Have Been Tried

Day Box Label
    [Documentation]    The label of a day box ("<vehicle>, <day> (Zulu)").
    [Arguments]    ${cell}
    ${name}=    Execute Javascript
    ...    const el = arguments[0]; const l = el.labels && el.labels[0];
    ...    return ((l ? l.textContent : el.getAttribute('aria-label')) || '').replace(/\\s+/g, ' ').trim();
    ...    ARGUMENTS    ${cell}
    RETURN    ${name}

Pick Vehicle Cause
    [Documentation]    pickCause: types ${label} into "What is wrong with the vehicle?" in ${scope} and picks the first option
    ...                that starts with it (in the list the box controls).
    [Arguments]    ${scope}    ${label}
    ${box}=    Wait For Role Element    combobox    /What is wrong with the vehicle/    within=${scope}
    Fill Field    ${box}    ${label}
    ${list}=    Get Element Attribute    ${box}    aria-controls
    ${option}=    Wait For Role Element    option    /^${label}/    within=[id="${list}"]
    Click Element    ${option}

Should Be A Whole Number
    [Arguments]    ${value}
    ${whole}=    Evaluate    isinstance($value, int) and not isinstance($value, bool)
    Should Be True    ${whole}    ${value} is not a whole number.

Check Deadline In Grid Asks Cause
    ${is_mock}=    Is Mock Mode
    Open Reports Page    ${AVAILABILITY_GRID}    what=Capacity
    ${table}=    Wait For Role Element    table    Vehicle availability, next 5 days    exact=${True}
    ...    within=${CAPACITY_MAIN}    timeout=20
    Verify Role Element Visible    combobox    /\\(Zulu\\)$/    within=${table}    timeout=20
    # A day that is not a deadline yet (Maintenance, Safety, Admin: 4, 5, 10), so Maintenance Deadlined is a change.
    ${cell}=    Execute Javascript
    ...    const name = (el) => ((el.labels && el.labels[0] ? el.labels[0].textContent : el.getAttribute('aria-label')) || '').trim();
    ...    const cells = [...arguments[0].querySelectorAll('select')].filter((s) => /\\(Zulu\\)$/.test(name(s)));
    ...    return cells.slice(0, 10).find((c) => !['4', '5', '10'].includes(c.value) && !c.disabled) || null;
    ...    ARGUMENTS    ${table}
    ${skip_live}=    Evaluate    $cell is None
    Skip Live If    ${skip_live}    The live account may not change any of the first ten days (or all are deadlines).
    Should Not Be Equal    ${cell}    ${None}    No day box may be changed.
    ${name}=    Day Box Label    ${cell}
    Select From List By Value    ${cell}    4
    # The box does not save yet: the day dialog opens with the deadline picked and asks for the cause.
    ${dialog}=    Wait For Role Element    dialog    ${name}
    ${status}=    Wait For Role Element    combobox    Status    exact=${True}    within=${dialog}
    Field Value Should Be    ${status}    4
    ${cause}=    Wait For Role Element    combobox    /What is wrong with the vehicle/    within=${dialog}
    Attribute Should Become    ${cause}    aria-required    true
    Click Role Element    button    Save    within=${dialog}
    Node Text Should Be Shown    ${dialog}    Pick what is wrong with the vehicle.
    IF    not ${is_mock}
        Leave Report Dialog Unsaved    ${dialog}
        Reports Writes Should Not Have Been Tried
        RETURN
    END
    Pick Vehicle Cause    ${dialog}    Brakes
    ${before}=    Fetch Count
    Click Role Element    button    Save    within=${dialog}
    ${sent}=    New Fetch Should Be Sent    ${before}    /equipment/availability/batch$    POST
    ${items}=    Fetch Body    ${sent}
    Length Should Be    ${items}    1
    Should Be Equal As Integers    ${items}[0][status][id]    4
    ${reason}=    Evaluate    $items[0].get('reasonCodeId')
    Should Be A Whole Number    ${reason}
    Wait Until Keyword Succeeds    10s    250ms    Element Gone Or Detached    ${dialog}
    Node Text Should Be Shown    ${CAPACITY_MAIN}    Recent changes (1)    timeout=20s

Check Phone Day Dialog Asks Cause
    ${is_mock}=    Is Mock Mode
    Open Reports Page    ${AVAILABILITY_GRID}    390    844    what=Capacity
    ${cards}=    Wait For Role Element    list    Vehicle availability, next 5 days    exact=${True}
    ...    within=${CAPACITY_MAIN}    timeout=20
    # A day chip of a vehicle card: "<vehicle>, <day> (Zulu): <status>. Change".
    ${any}=    Role Shown Within    button    /^[^,]+, .*: .*\\. Change$/    within=${cards}
    Skip Live If    not ${any}    The live account may not change any day (no day chip to press).
    ${chip}=    Wait For Role Element    button    /^[^,]+, .*: .*\\. Change$/    within=${cards}
    ${chip_name}=    Get Element Attribute    ${chip}    aria-label
    ${dialog_name}=    Evaluate    $chip_name[:$chip_name.index(': ')]
    Click Element    ${chip}
    ${dialog}=    Wait For Role Element    dialog    ${dialog_name}
    ${status}=    Wait For Role Element    combobox    Status    exact=${True}    within=${dialog}
    Select From List By Value    ${status}    4
    ${cause}=    Wait For Role Element    combobox    /What is wrong with the vehicle/    within=${dialog}
    Attribute Should Become    ${cause}    aria-required    true
    Pick Vehicle Cause    ${dialog}    Other
    # Other: the note loses "(optional)", and Save says what is missing.
    Role Count Should Reach    textbox    Note (optional)    0    within=${dialog}    exact=${True}
    ${note}=    Wait For Role Element    textbox    /^Note/    within=${dialog}
    Fill Field    ${note}    ${EMPTY}
    Click Role Element    button    Save    within=${dialog}
    Node Text Should Be Shown    ${dialog}    Say what is wrong with the vehicle (you picked Other).
    IF    not ${is_mock}
        Leave Report Dialog Unsaved    ${dialog}
        Reports Writes Should Not Have Been Tried
        RETURN
    END
    Fill Field    ${note}    Cracked windshield
    ${before}=    Fetch Count
    Click Role Element    button    Save    within=${dialog}
    ${sent}=    New Fetch Should Be Sent    ${before}    /equipment/availability/batch$    POST
    ${items}=    Fetch Body    ${sent}
    Should Be Equal As Integers    ${items}[0][status][id]    4
    Should Be Equal    ${items}[0][notes]    Cracked windshield
    ${reason}=    Evaluate    $items[0].get('reasonCodeId')
    Should Be A Whole Number    ${reason}
    Wait Until Keyword Succeeds    10s    250ms    Element Gone Or Detached    ${dialog}

Check Day Pickers Look Editable
    Open Reports Page    ${AVAILABILITY_GRID}    what=Capacity
    ${table}=    Wait For Role Element    table    Vehicle availability, next 5 days    exact=${True}
    ...    within=${CAPACITY_MAIN}    timeout=20
    ${cell}=    Wait For Role Element    combobox    /\\(Zulu\\)$/    within=${table}    timeout=20
    ${enabled}=    Run Keyword And Return Status    Element Should Be Enabled Now    ${cell}
    Skip Live If    not ${enabled}    The live account may not change days (the day boxes are disabled).
    Element Should Be Enabled Now    ${cell}
    # The status list holds options set elsewhere (disabled); they must not dim the whole picker.
    ${disabled_options}=    Execute Javascript    return arguments[0].querySelectorAll('option[disabled]').length;
    ...    ARGUMENTS    ${cell}
    Should Be True    ${disabled_options} > 0    The day box has no option set elsewhere (disabled).
    ${opacity}=    Execute Javascript
    ...    const f = arguments[0].closest('[data-slot="select-field"]'); return f ? getComputedStyle(f).opacity : null;
    ...    ARGUMENTS    ${cell}
    Should Be Equal    ${opacity}    1
    Reports Writes Should Not Have Been Tried

Check Recent Changes Follow View
    Open Reports Page    ${AVAILABILITY_GRID}    what=Capacity    local_writes=${True}
    ${table}=    Wait For Role Element    table    Vehicle availability, next 5 days    exact=${True}
    ...    within=${CAPACITY_MAIN}    timeout=20
    ${cell}=    Wait For Role Element    combobox    /\\(Zulu\\)$/    within=${table}    timeout=20
    ${name}=    Day Box Label    ${cell}
    ${vehicle}=    Evaluate    $name.split(',')[0]
    # Not a deadline: a deadline opens the day dialog for its cause (#1149, tested above).
    ${next}=    Execute Javascript
    ...    const cur = arguments[0].value;
    ...    const o = [...arguments[0].querySelectorAll('option:not([disabled])')].find((x) => x.value !== cur && x.value !== '' && !['4', '5', '10'].includes(x.value));
    ...    return o ? o.value : null;
    ...    ARGUMENTS    ${cell}
    Should Not Be Equal    ${next}    ${None}    No other status to choose.
    ${was}=    Get Selected List Value    ${cell}
    Select From List By Value    ${cell}    ${next}
    Node Text Should Be Shown    ${CAPACITY_MAIN}    Recent changes (1)    timeout=20s
    Click Node Text    ${CAPACITY_MAIN}    Recent changes (1)
    ${what}=    Wait For Role Element    list    What changed: Updated 1 day for 1 truck    exact=${True}
    ...    within=${CAPACITY_MAIN}
    Role Count Should Reach    listitem    ${NONE}    1    within=${what}
    ${item}=    Wait For Role Element    listitem    within=${what}
    Element Text Should Contain Now    ${item}    ${vehicle}${SPACE}·${SPACE}
    Element Text Should Contain Now    ${item}    ${SPACE}to${SPACE}
    Click Role Element    radio    Drivers    exact=${True}
    Verify Role Element Visible    heading    Driver availability · next 5 days    exact=${True}    within=${CAPACITY_MAIN}
    ...    timeout=20
    Node Text Count Should Be    ${CAPACITY_MAIN}    /^Recent changes \\(/    0
    Click Role Element    radio    Trucks    exact=${True}
    Node Text Should Be Shown    ${CAPACITY_MAIN}    Recent changes (1)    timeout=20s
    # Local: the day goes back to what it was (the change is saved at once).
    IF    $TARGET == 'local'
        ${cell}=    Wait For Role Element    combobox    ${name}    exact=${True}    within=${CAPACITY_MAIN}    timeout=20
        Select From List By Value    ${cell}    ${was}
        Node Text Should Be Shown    ${CAPACITY_MAIN}    Recent changes (2)    timeout=20s
    END

Check Mission Days Skipped By Bulk Bar
    Open Reports Page    ${AVAILABILITY_GRID}    what=Capacity
    ${table}=    Wait For Role Element    table    Vehicle availability, next 5 days    exact=${True}
    ...    within=${CAPACITY_MAIN}    timeout=20
    ${any}=    Role Shown Within    link    /: change the load to free this day$/    within=${table}
    Skip Live If    not ${any}    No live vehicle has a mission day in the next five days.
    ${link}=    Wait For Role Element    link    /: change the load to free this day$/    within=${table}
    Attribute Should Match    ${link}    href    \\/protected\\/missions\\/\\d+$
    # "<vehicle>, <day>: Mission committed (MC). On mission M-…": that day has no status box.
    ${name}=    Get Element Attribute    ${link}    aria-label
    ${head}=    Evaluate    $name.split(':')[0]
    ${vehicle}=    Evaluate    $head[:$head.index(', ')]
    ${day}=    Evaluate    $head[$head.index(', ') + 2:]
    Role Count Should Reach    combobox    ${vehicle}, ${day}    0    within=${table}    exact=${True}
    # Tick that vehicle, pick its mission day and another status: the bar says the day is skipped (Apply not pressed).
    ${can}=    Role Shown Within    checkbox    Select ${vehicle}    within=${table}    exact=${True}    timeout=5
    Skip Live If    not ${can}    The live account may not change days (no row to tick).
    Click Role Element    checkbox    Select ${vehicle}    exact=${True}    within=${table}
    ${bar}=    Wait For Role Element    region    Change the ticked rows    exact=${True}    within=${CAPACITY_MAIN}
    ${set_to}=    Wait For Role Element    combobox    Set to    exact=${True}    within=${bar}
    Select From List By Label    ${set_to}    Maintenance Deadlined (MD)
    # The bar names its days short: "Fri 11" ("Fri 11 Dec (Zulu)" in the grid), today's as "Today".
    ${short}=    Evaluate    (lambda d: 'Today' if re.sub(r' \\w{3} \\(Zulu\\)$', '', d) == datetime.datetime.utcnow().strftime('%a %d').replace(' 0', ' ') else re.sub(r' \\w{3} \\(Zulu\\)$', '', d))($day)    modules=re,datetime
    ${day_box}=    Wait For Role Element    checkbox    /^(${day}|${short})$/    within=${bar}
    ${on}=    Is Element Checked    ${day_box}
    IF    not ${on}    Click Element    ${day_box}
    Node Text Should Be Shown    ${bar}    /^\\d+ days? skipped: on a mission\\. Change the load to free (it|them)\\.$/
    # Add the last day too (the mock's mission runs at most two days): it is changed, the mission days are not.
    ${group}=    Wait For Role Element    group    On these days (Zulu)    exact=${True}    within=${bar}
    ${last}=    Wait For Role Element    checkbox    within=${group}    index=-1
    ${on}=    Is Element Checked    ${last}
    IF    not ${on}    Click Element    ${last}
    ${apply}=    Wait For Role Element    button    Apply    within=${bar}
    Element Should Be Enabled Now    ${apply}    20s
    Reports Writes Should Not Have Been Tried

Check Mission Day Link On A Phone
    Open Reports Page    ${AVAILABILITY_GRID}    390    844    what=Capacity
    Verify Role Element Visible    list    Vehicle availability, next 5 days    exact=${True}    within=${CAPACITY_MAIN}
    ...    timeout=20
    ${any}=    Role Shown Within    link    /: change the load to free this day$/    within=${CAPACITY_MAIN}
    Skip Live If    not ${any}    No live vehicle has a mission day in the next five days.
    ${link}=    Wait For Role Element    link    /: change the load to free this day$/    within=${CAPACITY_MAIN}
    ${box}=    Element Box    ${link}
    Should Be True    ${box}[height] >= 44    The mission day link is ${box}[height]px tall, under 44.
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# capacity-board
# ==============================================================================
Strip Cells
    [Documentation]    The day cells of the Cargo card's five-day strip.
    ${cells}=    Execute Javascript
    ...    const l = [...document.querySelectorAll('main#main-content ul, main#main-content ol, main#main-content [role=list]')].find((x) => x.getAttribute('aria-label') === 'Cargo, next 5 days (Zulu)');
    ...    return l ? [...l.querySelectorAll('li, [role=listitem]')] : [];
    RETURN    ${cells}

Strip Cell Current Is
    [Arguments]    ${index}    ${current}
    ${cells}=    Strip Cells
    ${value}=    Get Element Attribute    ${cells}[${index}]    aria-current
    IF    ${current}
        Should Be Equal    ${value}    date
    ELSE
        Should Not Be Equal    ${value}    date
    END

Check Day Strips Follow The Day
    Open Reports Page    protected/capacity    what=the Capacity board
    ${strip}=    Wait For Role Element    list    Cargo, next 5 days (Zulu)    exact=${True}    within=${CAPACITY_MAIN}    timeout=20
    Role Count Should Reach    listitem    ${NONE}    5    within=${strip}    timeout=20s
    # Read-only: no buttons in any card's strip.
    Css Count Should Be    ${CAPACITY_MAIN} [data-slot=day-strip] button[aria-pressed]    0
    Role Count Should Reach    button    ${NONE}    0    within=${strip}
    Wait Until Keyword Succeeds    15s    250ms    Strip Cell Current Is    0    ${True}
    ${days}=    Wait For Role Element    radiogroup    Day (Zulu)    exact=${True}    within=${CAPACITY_MAIN}
    Click Role Element    radio    within=${days}    index=3
    Location Should Match    day\=3
    Wait Until Keyword Succeeds    15s    250ms    Strip Cell Current Is    3    ${True}
    Strip Cell Current Is    0    ${False}
    ${same}=    Execute Javascript
    ...    const m = document.querySelector('main#main-content');
    ...    return m.querySelectorAll('[data-slot=day-strip] [aria-current=date]').length === m.querySelectorAll('[data-slot=day-strip]').length;
    Should Be True    ${same}    Not every card's strip marks the picked day.
    # The picked day is bold and the others are not (not colour alone).
    ${cells}=    Strip Cells
    ${weights}=    Execute Javascript    return arguments[0].map((el) => Number(getComputedStyle(el).fontWeight));    ARGUMENTS    ${cells}
    Should Be True    ${weights}[3] >= 600    The picked day's weight is ${weights}[3].
    Should Be True    ${weights}[0] < 600    Another day's weight is ${weights}[0].
    # #617: plain text, no box: no cell has a border, so none reads as a button.
    ${borders}=    Execute Javascript
    ...    return [...new Set([...document.querySelectorAll('main#main-content [data-slot=day-strip] [data-slot=day-cell]')].map((el) => getComputedStyle(el).borderTopWidth))];
    ${want}=    Create List    0px
    Should Be Equal    ${borders}    ${want}
    Settle Animations
    Run Accessibility Audit    include_selector=${CAPACITY_MAIN}
    Reports Writes Should Not Have Been Tried

Check Summary Tile Opens Records
    Open Reports Page    protected/capacity    what=the Capacity board
    ${tile}=    Node Element    ${CAPACITY_MAIN} [data-slot=stat-tile][data-tile=maintenance]    timeout=20s
    Verify Role Element Visible    button    /^Down for maintenance: .*Show the trucks$/    within=${tile}    timeout=20
    # The bottom-left corner of the tile, on the note under the figure and away from the arrow (#618).
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${tile}
    ${box}=    Element Box    ${tile}
    ${x}=    Evaluate    ${box}[x] + 12
    ${y}=    Evaluate    ${box}[y] + ${box}[height] - 12
    Mouse Click At Point    ${x}    ${y}
    Location Should Match    open\=trucks(%3A|:)maintenance
    Reports Writes Should Not Have Been Tried

Main Scroll Top Should Exceed
    [Arguments]    ${limit}
    ${top}=    Execute Javascript    return document.querySelector('main#main-content').scrollTop;
    Should Be True    ${top} > ${limit}    main is scrolled by ${top}px.

Check Scope Row Stays In View
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/capacity    ${width}    ${height}    what=the Capacity board
    Node Should Be Shown    [data-slot=category-card]    ${CAPACITY_MAIN}    20s
    ${room}=    Execute Javascript    const m = document.querySelector('main#main-content'); return m.scrollHeight - m.clientHeight;
    ${skip_live}=    Evaluate    ${room} <= 200
    Skip Live If    ${skip_live}    The live board is too short to scroll ${room}px.
    Execute Javascript    const m = document.querySelector('main#main-content'); m.scrollTop = m.scrollHeight;
    Wait Until Keyword Succeeds    10s    250ms    Main Scroll Top Should Exceed    200
    ${main_box}=    Element Box    ${CAPACITY_MAIN}
    ${bar}=    Element Box    ${CAPACITY_MAIN} [data-slot=scope-bar]
    # Stuck to the top of the scrolling area, not scrolled away.
    Should Be True    abs(${bar}[y] - ${main_box}[y]) <= 2    The scope row is at ${bar}[y]px, main at ${main_box}[y]px.
    IF    ${width} > 500
        ${days}=    Wait For Role Element    radiogroup    Day (Zulu)    exact=${True}    within=${CAPACITY_MAIN}
        Should Be In View    ${days}    Day (Zulu)
    ELSE
        ${chip}=    Node Element    ${CAPACITY_MAIN} [data-slot=scope-chip]
        Should Be In View    ${chip}    The scope chip
    END
    Reports Writes Should Not Have Been Tried

Truck List Count
    ${dialog}=    Wait For Role Element    dialog    Cargo trucks    exact=${True}
    ${trucks}=    Wait For Role Element    list    Trucks    exact=${True}    within=${dialog}
    ${n}=    Count Role Elements    listitem    within=${trucks}
    RETURN    ${n}

Truck List Count Should Be
    [Arguments]    ${count}
    ${n}=    Truck List Count
    Should Be Equal As Integers    ${n}    ${count}

Check By Company Narrows Trucks
    Open Reports Page    protected/capacity?sub\=true    what=the Capacity board
    # The mock battalion's trucks belong to its companies: this needs the whole subtree.
    Click Node    [data-cat="cargo"]    timeout=30s
    ${dialog}=    Wait For Role Element    dialog    Cargo trucks    exact=${True}
    ${table}=    Wait For Role Element    region    By company, table    exact=${True}    within=${dialog}
    ${any}=    Role Shown Within    button    /: show its trucks$/    within=${table}
    Skip Live If    not ${any}    The live cargo trucks have no company to narrow to.
    ${company}=    Wait For Role Element    button    /: show its trucks$/    within=${table}
    ${trucks}=    Wait For Role Element    list    Trucks    exact=${True}    within=${dialog}
    Verify Role Element Visible    listitem    within=${trucks}    timeout=20
    ${all}=    Truck List Count
    # The mocks, like the server, name the company by its short name here and by its full name in the list.
    ${name}=    Element Text    ${company}
    Click Element    ${company}
    Node Text Should Be Shown    ${dialog}    Showing ${name} only.
    ${trucks}=    Wait For Role Element    list    Trucks    exact=${True}    within=${dialog}
    Verify Role Element Visible    listitem    within=${trucks}
    ${none}=    Run Keyword And Return Status    Node Text Shown Now    ${dialog}    No trucks match. Pick another filter to see more.
    Should Not Be True    ${none}    No truck matches the company.
    ${narrowed}=    Truck List Count
    Should Be True    ${narrowed} <= ${all}
    Click Role Element    button    Show every company    within=${dialog}
    Wait Until Keyword Succeeds    15s    250ms    Truck List Count Should Be    ${all}
    Reports Writes Should Not Have Been Tried

Check Pair Vehicles Offers A Module
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/records/pairings    what=Permanent pairings
    Verify Role Element Visible    heading    Permanent pairings    exact=${True}    timeout=20
    Node Text Should Be Shown    ${NONE}    /or the module \\(a fuel or water SIXCON, for example\\) it carries/
    ${can}=    Role Shown Within    button    Pair vehicles    timeout=10
    Skip Live If    not ${can}    The live account may not pair vehicles (no Pair vehicles button).
    Click Role Element    button    Pair vehicles
    ${sheet}=    Wait For Role Element    dialog    Pair vehicles
    Verify Role Element Visible    combobox    /Trailer or module/    within=${sheet}
    Element Text Should Contain Now    ${sheet}    Capacity counts a module or trailer only once a truck moves it.
    IF    not ${is_mock}    Leave Report Dialog Unsaved    ${sheet}
    Reports Writes Should Not Have Been Tried

Unit Options At Least
    [Arguments]    ${count}
    ${list}=    Wait For Role Element    listbox    Unit suggestions    exact=${True}
    ${n}=    Count Role Elements    option    within=${list}
    Should Be True    ${n} >= ${count}

Check Unit Found By Typing
    Open Reports Page    protected/capacity    what=the Capacity board
    ${box}=    Wait For Role Element    combobox    Unit    exact=${True}    within=main    timeout=20
    Field Value Should Match    ${box}    .+
    ${was}=    Field Value    ${box}
    Click Element    ${box}
    ${two}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    15s    250ms    Unit Options At Least    2
    Skip Live If    not ${two}    The live account is offered only one unit.
    ${list}=    Wait For Role Element    listbox    Unit suggestions    exact=${True}
    ${second}=    Wait For Role Element    option    within=${list}    index=1
    ${name}=    Execute Javascript
    ...    const s = arguments[0].querySelector('span'); return (s ? s.textContent : '').replace(/^[\\s\\u00a0–]+/, '');
    ...    ARGUMENTS    ${second}
    Should Not Be Empty    ${name}
    ${typed}=    Evaluate    $name[:max(4, len($name) - 2)]
    Press Keys    ${NONE}    ${typed}
    ${list}=    Wait For Role Element    listbox    Unit suggestions    exact=${True}
    ${hit}=    Item With Text    ${list}    [role=option], option    ${name}
    Should Be In View    ${hit}    The unit option
    Click Element    ${hit}
    Field Value Should Be    ${box}    ${name}
    ${now}=    Field Value    ${box}
    Should Not Be Equal    ${now}    ${was}
    Location Should Match    [?&]unit\=\\d+
    Reports Writes Should Not Have Been Tried

Check Lift Asked For Fits
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/capacity    ${width}    ${height}    what=the Capacity board
    Verify Role Element Visible    heading    Lift asked for · next 14 days    exact=${True}    within=${CAPACITY_MAIN}    timeout=20
    ${table}=    Wait For Role Element    table    Lift asked for and free, by day    exact=${True}    within=${CAPACITY_MAIN}
    Role Count Should Reach    row    ${NONE}    15    within=${table}    timeout=20s
    Main Or Page Should Not Scroll Sideways
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# capacity-tamcn
# ==============================================================================
Check Trucks By Type
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/capacity?view\=tamcn&sub=true    ${width}    ${height}    what=the Capacity board
    Node Should Be Shown    [data-slot=tamcn-totals]    timeout=20s
    # The headline's "Today N of M trucks are ready with a driver" and the table's totals are one read.
    ${totals}=    Node Text    [data-slot=tamcn-totals]
    ${match}=    Evaluate    re.search(r'(\\d+) of (\\d+)', $totals)    modules=re
    Should Not Be Equal    ${match}    ${None}    The totals line reads "${totals}".
    ${n_of_m}=    Evaluate    $match.group(1) + ' of ' + $match.group(2) + ' trucks'
    Node Should Contain    [data-slot=capacity-headline]    ${n_of_m}
    IF    ${width} >= 1024
        Verify Role Element Visible    table    within=${CAPACITY_MAIN}
    ELSE
        Verify Role Element Visible    list    Truck types    exact=${True}    within=${CAPACITY_MAIN}
        Role Count Should Reach    table    ${NONE}    0    within=${CAPACITY_MAIN}
    END
    Fits And Audit
    IF    ${width} == 1440
        ${header}=    Wait For Role Element    columnheader    /Ready with a driver/    within=${CAPACITY_MAIN}
        Click Role Element    button    within=${header}
        Attribute Should Become    ${header}    aria-sort    descending
        Location Should Match    sort\=withDriver\\.desc
        ${rows}=    Run Keyword And Return Status    Node Should Be Shown    [data-tamcn-row]    ${CAPACITY_MAIN}    10s
        Skip Live If    not ${rows}    The live board lists no truck type.
        Click Node    [data-tamcn-row]    ${CAPACITY_MAIN}
        ${sheet}=    Wait For Role Element    dialog    /^Trucks · /
        ${trucks}=    Wait For Role Element    list    Trucks    exact=${True}    within=${sheet}
        Verify Role Element Visible    listitem    within=${trucks}
        Press Escape
        Role Count Should Reach    dialog    /^Trucks · /    0
    END
    Reports Writes Should Not Have Been Tried

Check Thresholds Bands
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/capacity?view\=thresholds    ${width}    ${height}    what=the Capacity board
    ${bands}=    Wait For Role Element    list    The four colors    exact=${True}    timeout=20
    Role Count Should Reach    listitem    ${NONE}    4    within=${bands}    timeout=20s
    Fits And Audit
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# export-audit-930 (mock only)
# ==============================================================================
Check Download Recorded First
    [Arguments]    ${width}    ${height}
    # Local: demo.all holds System Support; the export's audit record is written (local writes allowed).
    Open Reports Page    protected/admin/user/auditLog    ${width}    ${height}    extra_roles=${SSP_EXTRA}    what=the Audit Log
    ...    local_writes=${True}
    Node Text Should Be Shown    ${NONE}    /every download \\(Exports\\) are here too/    timeout=20s
    Verify Role Element Visible    button    /^Exports/
    ${button}=    Wait For Role Element    button    Export CSV    exact=${True}
    ${result}=    Record And Download    ${button}
    Should Match Regexp    ${result}[file][name]    \\.csv$
    ${body}=    Set Variable    ${result}[record]
    Should Be Equal    ${body}[fileName]    ${result}[file][name]
    ${what_text}=    Evaluate    isinstance($body.get('what'), str)
    Should Be True    ${what_text}    The record's "what" is not words.
    ${rows}=    Evaluate    $body.get('rows')
    Should Be A Whole Number    ${rows}
    Should Contain    ${body}[page]    /admin/user/auditLog
    # Only a description of the file goes to the server, never its rows.
    FOR    ${key}    IN    fileName    page    rows    what
        Dictionary Should Contain Key    ${body}    ${key}
    END
    ${extra}=    Evaluate    [k for k in $body if k not in ('what', 'fileName', 'format', 'rows', 'page', 'filters')]
    Should Be Empty    ${extra}    The record holds more than a description: ${extra}
    # A count over 999 is written with commas (Exported 2,077 events.); past the export cap the newest are exported
    # (Exported the newest 10,000 of 12,345 events. Narrow the filters for the rest.).
    Node Text Should Be Shown    ${NONE}    /^Exported (the newest [\\d,]+ of )?[\\d,]+ events?\\./

# ==============================================================================
# licences-due-notices
# ==============================================================================
Licence Page Checks
    [Documentation]    checks(): axe (WCAG 2.1 A/AA) clean on main and nothing wider than the page.
    Settle Animations
    Run Accessibility Audit    include_selector=main
    ${sideways}=    Execute Javascript    return document.documentElement.scrollWidth > document.documentElement.clientWidth;
    Should Not Be True    ${sideways}    The page scrolls sideways.

Tables Should Fit The Phone
    [Documentation]    fits(): on a phone no table in main is wider than the screen, not even one behind a closed "Show ...".
    [Arguments]    ${width}
    IF    ${width} >= 768    RETURN
    ${wide}=    Execute Javascript
    ...    return [...document.querySelectorAll('main table')].map((t) => t.getBoundingClientRect().width).filter((w) => w > arguments[0] + 1);
    ...    ARGUMENTS    ${width}
    Should Be Empty    ${wide}    Tables wider than the ${width}px screen: ${wide}

Section Rows
    [Documentation]    The section's results: list items on a phone (below 768), else the rows holding a link.
    [Arguments]    ${section}    ${width}
    ${rows}=    Execute Javascript
    ...    const s = arguments[0]; const shown = (el) => el.getClientRects().length > 0;
    ...    if (arguments[1] < 768) return [...s.querySelectorAll('li, [role=listitem]')].filter(shown);
    ...    return [...s.querySelectorAll('tr, [role=row]')].filter((r) => shown(r) && r.querySelector('a[href]'));
    ...    ARGUMENTS    ${section}    ${width}
    RETURN    ${rows}

Section Rows Across Pages Should Be
    [Arguments]    ${section}    ${width}    ${count}
    Wait Until Keyword Succeeds    15s    250ms    Section Has Rows    ${section}    ${width}
    ${total}=    Set Variable    ${0}
    FOR    ${page}    IN RANGE    20
        ${rows}=    Section Rows    ${section}    ${width}
        ${total}=    Evaluate    ${total} + len($rows)
        ${next}=    Execute Javascript
        ...    const b = [...arguments[0].querySelectorAll('button')].find((x) => x.innerText.trim() === 'Next'); return b && !b.disabled && b.getAttribute('aria-disabled') !== 'true' ? b : null;
        ...    ARGUMENTS    ${section}
        IF    $next is None    BREAK
        ${first}=    Evaluate    $rows[0].text
        Click Element    ${next}
        Wait Until Keyword Succeeds    15s    250ms    Section First Row Changed    ${section}    ${width}    ${first}
    END
    Should Be Equal As Integers    ${total}    ${count}    The pages list ${total} rows, not ${count}.

Section Has Rows
    [Arguments]    ${section}    ${width}
    ${rows}=    Section Rows    ${section}    ${width}
    Should Not Be Empty    ${rows}

Section First Row Changed
    [Arguments]    ${section}    ${width}    ${first}
    ${rows}=    Section Rows    ${section}    ${width}
    Should Not Be Empty    ${rows}
    Should Not Be Equal    ${rows}[0].text    ${first}

Section Row Count Should Be
    [Arguments]    ${section}    ${width}    ${count}
    ${rows}=    Section Rows    ${section}    ${width}
    Length Should Be    ${rows}    ${count}

Check Expired Licenses Certifications
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/reports/expired-licenses?days\=30    ${width}    ${height}    what=Expired licenses
    ${counts}=    Wait For Role Element    list    Needs renewing: expired or due    exact=${True}    within=main    timeout=20
    IF    ${is_mock}
        ${button}=    Wait For Role Element    button    Certifications: 3    exact=${True}    within=${counts}
    ELSE
        ${button}=    Wait For Role Element    button    /^Certifications: \\d+$/    within=${counts}
    END
    ${label}=    Execute Javascript    return (arguments[0].getAttribute('aria-label') || arguments[0].innerText || '').replace(/\\s+/g, ' ');
    ...    ARGUMENTS    ${button}
    ${due}=    Evaluate    int(re.findall(r'\\d+', $label)[-1])    modules=re
    Click Element    ${button}
    ${heading}=    Wait For Role Element    heading    Certifications    exact=${True}    level=2    within=main
    Element Should Be Focused    ${heading}
    Should Be In View    ${heading}    The Certifications heading
    ${section}=    Wait For Role Element    region    Certifications    exact=${True}    within=main
    IF    ${is_mock}    Node Text Should Be Shown    ${section}    1 already expired
    IF    ${is_mock}
        Wait Until Keyword Succeeds    15s    250ms    Section Row Count Should Be    ${section}    ${width}    ${due}
    ELSE
        # Live and local can hold more than one page (25 a page): the rows of every page add up to the count.
        Section Rows Across Pages Should Be    ${section}    ${width}    ${due}
    END
    IF    ${is_mock}
        ${rows}=    Section Rows    ${section}    ${width}
        Element Text Should Contain Now    ${rows}[0]    Hazardous materials
        Element Text Should Match Now    ${rows}[0]    Expired \\d+ days ago
    END
    Licence Page Checks
    Reports Writes Should Not Have Been Tried

Check Unit License Families
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/reports/unit-license    ${width}    ${height}    what=the Unit license report
    ${section}=    Wait For Role Element    region    Who may drive each family of vehicles    timeout=20
    IF    ${is_mock}
        IF    ${width} < 768
            ${mtvr}=    Item With Text    ${section}    li, [role=listitem]    MTVR    timeout=20s
        ELSE
            ${mtvr}=    Row With Header    ${section}    /^MTVR$/    timeout=20s
        END
        Element Text Should Contain Now    ${mtvr}    D0003 MK23    20s
    END
    Licence Page Checks
    Reports Writes Should Not Have Been Tried

Check Unit License Chart Numbers
    [Arguments]    ${width}    ${height}    ${theme}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/reports/unit-license    ${width}    ${height}    theme=${theme}    what=the Unit license report
    Click Node Text    main    /^Show the chart as (a table|numbers)$/    timeout=20s
    ${families}=    Wait For Role Element    region    Who may drive each family of vehicles    within=main
    IF    ${is_mock}
        FOR    ${name}    IN    HIMARS WITH RESUPPLY TRAILERS    No family set
            Node Text Should Be Shown    ${families}    ${name}
        END
    END
    ${chart}=    Item With Text    main    figure    Licenses held, by type and unit
    Node Text Should Be Shown    ${chart}    Total
    Tables Should Fit The Phone    ${width}
    Licence Page Checks
    Reports Writes Should Not Have Been Tried

Check Expired Licenses Fits
    [Arguments]    ${width}    ${height}    ${theme}
    Open Reports Page    protected/reports/expired-licenses?days\=90    ${width}    ${height}    theme=${theme}
    ...    what=Expired licenses
    ${section}=    Wait For Role Element    region    Certifications    exact=${True}    within=main    timeout=20
    ${any}=    Role Shown Within    link    within=${section}
    Skip Live If    not ${any}    No live certification is expired or due within 90 days.
    Verify Role Element Visible    link    within=${section}    timeout=20
    Tables Should Fit The Phone    ${width}
    Licence Page Checks
    Reports Writes Should Not Have Been Tried

Check Who Gets Notices
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/records/unit/settings    ${width}    ${height}    what=Unit settings
    ${form}=    Wait For Role Element    form    Who gets notices    exact=${True}    timeout=20
    ${gtr}=    Wait For Role Element    group    A GTR waits for the unit's next step    exact=${True}    within=${form}
    Element Text Should Contain Now    ${gtr}    each for the steps they take    20s
    ${offered}=    Wait For Role Element    group    A person or vehicle is offered to the unit    exact=${True}    within=${form}
    ${dispatchers}=    Wait For Role Element    checkbox    Dispatchers    exact=${True}    within=${offered}
    ${enabled}=    Run Keyword And Return Status    Element Should Be Enabled Now    ${dispatchers}    3s
    Skip Live If    not ${enabled}    The live account may not change who gets notices.
    Click Element    ${dispatchers}
    IF    ${is_mock}
        Element Text Should Contain Now    ${offered}    Your choice: Dispatchers and Unit supervisors.
        Click Role Element    button    Save    within=${form}
        Node Text Should Be Shown    ${NONE}    Who gets notices saved
    ELSE
        # Live: the choice is only made in the page; the form is never saved.
        Element Text Should Contain Now    ${offered}    Your choice:
    END
    Reports Writes Should Not Have Been Tried

Main H1 Should Match
    [Arguments]    ${pattern}
    ${heading}=    Wait For Role Element    heading    level=1    within=main    timeout=2
    ${text}=    Get Text    ${heading}
    Should Match Regexp    ${text}    ${pattern}

Check Reviewer Acknowledges GTR
    [Arguments]    ${width}    ${height}
    IF    $TARGET == 'local'
        # A submitted GTR of the test's own, copied from the seed GTR whose supporting (reviewing) unit is demo.all's.
        Open Reports Page    ${NONE}    ${width}    ${height}    local_writes=${True}
        Goto E2E App    ${EMPTY}
        ${id}=    Create Local Request    ${LOCAL_GTR_TEMPLATE_ID}
        # Local workflow: Submit goes to Supervisor Review; Submit to higher sends it to the supporting unit.
        Take Request Steps    ${id}    SUBMIT    SUBMIT_TO_HIGHER
        Goto E2E App    protected/requests/${id}
    ELSE
        Open Reports Page    protected/requests/7005    ${width}    ${height}    what=GTR 7005
    END
    ${bar}=    Wait For Role Element    region    Workflow    timeout=20
    Click Role Element    button    Acknowledge and start review    within=${bar}
    ${dialog}=    Wait For Role Element    alertdialog
    Click Role Element    button    Acknowledge and start review    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Gone Or Detached    ${dialog}
    Node Should Contain    main header    In Review
    Verify Role Element Visible    button    Reject    within=${bar}
    Click Role Element    link    Edit    exact=${True}    within=main
    # The edit page renders its heading anew once loaded: found again on each try.
    Wait Until Keyword Succeeds    15s    250ms    Main H1 Should Match    Edit G

# ==============================================================================
# licences-filters (#985)
# ==============================================================================
Check Licence Filters Line Up
    Open Reports Page    protected/records/licences    what=Licenses
    ${search}=    Wait For Role Element    searchbox    Search    exact=${True}    within=main    timeout=20
    ${unit}=    Wait For Role Element    combobox    Unit    exact=${True}    within=main
    ${tick}=    Wait For Role Element    checkbox    /Include sub-units/    within=main
    ${s}=    Element Box    ${search}
    ${u}=    Element Box    ${unit}
    ${t}=    Element Box    ${tick}
    Should Be True    abs(${s}[y] - ${u}[y]) <= 1    Search is at ${s}[y]px, Unit at ${u}[y]px.
    Should Be True    abs(${s}[height] - ${u}[height]) <= 1    Search is ${s}[height]px tall, Unit ${u}[height]px.
    Should Be True    abs(${t}[y] + ${t}[height] / 2 - (${s}[y] + ${s}[height] / 2)) <= 2
    ...    The tick box's middle is not level with the Search box's.
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# report-email (R176, V9105)
# ==============================================================================
E-mailed Report Row Should Show
    [Arguments]    ${pattern}
    ${section}=    Wait For Role Element    region    E-mailed reports    exact=${True}
    ${row}=    Item With Text Now    ${section}    li, [role=listitem]    Comptroller report
    Element Text Matches Now    ${row}    ${pattern}

Check E-mail Me This Report
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/reports/comptroller    ${width}    ${height}    what=the Comptroller report
    Verify Role Element Visible    heading    Comptroller report    exact=${True}    level=1    timeout=20
    ${offered}=    Role Shown Within    button    E-mail me this report    exact=${True}    timeout=15
    Skip Live If    not ${offered}    The live site does not offer e-mailed reports to this account.
    Click Role Element    button    E-mail me this report    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    E-mail me “Comptroller report”
    Element Text Should Contain Now    ${dialog}    stays in GLADM
    ${at}=    Wait For Role Element    combobox    At    exact=${True}    within=${dialog}
    Select By Value Or Label    ${at}    06:00
    IF    not ${is_mock}
        # Live: nothing is subscribed or e-mailed; the dialog is cancelled.
        Leave Report Dialog Unsaved    ${dialog}
        Reports Writes Should Not Have Been Tried
        RETURN
    END
    ${before}=    Fetch Count
    Click Role Element    button    E-mail me this report    exact=${True}    within=${dialog}
    ${posted}=    New Fetch Should Be Sent    ${before}    /me/report-subscriptions$    POST
    ${body}=    Fetch Body    ${posted}
    Should Be Equal    ${body}[reportId]    report.transportation.comptroller
    Should Be Equal    ${body}[frequency]    DAILY
    Should Be Equal    ${body}[time]    06:00
    Wait Until Keyword Succeeds    10s    250ms    Element Gone Or Detached    ${dialog}
    # In the app (the mock keeps the subscription until the page reloads): the toast's follow-up opens Settings.
    Click Role Element    button    See your e-mailed reports
    Verify Role Element Visible    heading    Notifications    exact=${True}    level=1    timeout=20
    Wait Until Keyword Succeeds    15s    250ms    E-mailed Report Row Should Show    Daily at 1[01]00Z
    Wait Until Keyword Succeeds    15s    250ms    E-mailed Report Row Should Show    Next:
    ${section}=    Wait For Role Element    region    E-mailed reports    exact=${True}
    ${row}=    Item With Text    ${section}    li, [role=listitem]    Comptroller report
    Click Role Element    button    Pause    within=${row}
    Wait Until Keyword Succeeds    15s    250ms    E-mailed Report Row Should Show    Paused by you
    ${row}=    Item With Text    ${section}    li, [role=listitem]    Comptroller report
    Click Role Element    button    Delete    within=${row}
    Click Role Element    button    Delete    within=[role="alertdialog"]
    Element Text Should Contain Now    ${section}    None yet.
    Dismiss Sonner Notifications

# ==============================================================================
# reports-equipment-availability-phone (#1230), reports-expired-licences-cards (#1301)
# ==============================================================================
Check Equipment Availability Phone Cards
    Open Reports Page    protected/reports/equipment-availability    390    844    what=Equipment availability
    ${list}=    Wait For Role Element    list    Vehicles by unit and type    exact=${True}    within=main    timeout=20
    ${folded}=    Role Shown Within    button    /^Show \\d+ vehicle types?$/    within=${list}    timeout=10
    Skip Live If    not ${folded}    The live report has one unit (its types start open), none folded.
    ${show}=    Wait For Role Element    button    /^Show \\d+ vehicle types?$/    within=${list}
    ${n}=    Count Role Elements    button    /^Show \\d+ vehicle types?$/    within=${list}
    ${skip_live}=    Evaluate    ${n} <= 1
    Skip Live If    ${skip_live}    The live report has one unit to fold.
    Should Be True    ${n} > 1    Only ${n} unit card folds its types.
    Attribute Should Become    ${show}    aria-expanded    false
    # Folded: no vehicle type cards yet, only the unit cards and the total.
    Role Count Should Reach    list    / vehicle types$/    0    within=${list}
    Click Element    ${show}
    ${hide}=    Wait For Role Element    button    /^Hide \\d+ vehicle types?$/    within=${list}
    Attribute Should Become    ${hide}    aria-expanded    true
    ${types}=    Wait For Role Element    list    / vehicle types$/    within=${list}
    ${first}=    Wait For Role Element    listitem    within=${types}
    Element Text Should Contain Now    ${first}    on hand
    # The page does not scroll sideways on a 390 px phone.
    Page Overflow Should Be At Most    0
    Click Element    ${hide}
    Role Count Should Reach    list    / vehicle types$/    0    within=${list}
    Reports Writes Should Not Have Been Tried

Check Expired Licence Cards
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/reports/expired-licenses?days\=90    ${width}    ${height}    what=Expired licenses
    Verify Role Element Visible    heading    Vehicle licenses    exact=${True}    level=2    within=main    timeout=20
    ${cards}=    Wait For Role Element    region    Driver license cards    exact=${True}    within=main
    Verify Role Element Visible    heading    Driver license cards    exact=${True}    level=2    within=${cards}
    Node Text Should Be Shown    ${cards}    /whose\\s+driver license card has run out or is due by/
    ${rows}=    Execute Javascript
    ...    const sel = arguments[1] < 768 ? 'li, [role=listitem]' : 'tr, [role=row]';
    ...    return [...arguments[0].querySelectorAll(sel)].filter((r) => r.getClientRects().length > 0);
    ...    ARGUMENTS    ${cards}    ${width}
    ${n}=    Get Length    ${rows}
    ${skip_live}=    Evaluate    ${n} < 2
    Skip Live If    ${skip_live}    No live driver license card has run out or is due within 90 days.
    Should Be True    ${n} > 0    The cards section lists nothing.
    Element Text Should Match Now    ${rows}[-1]    Expired|Expires|In \\d+ days
    ${export}=    Wait For Role Element    button    Export cards    exact=${True}    within=${cards}
    Element Should Be Enabled Now    ${export}
    Click Element    ${export}
    Verify Role Element Visible    menuitem    Excel workbook (.xlsx)    exact=${True}
    Press Escape
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# reports-graduate
# ==============================================================================
Totals Row Should Show
    [Documentation]    totalsRow: the totals card (a list item) on a phone, else the row named ${pattern}.
    ...                Live and local: skips when the report has nothing for its filters (no totals then).
    [Arguments]    ${width}    ${pattern}    ${timeout}=20s
    ${state}=    Wait Until Keyword Succeeds    ${timeout}    500ms    Report Totals Or Empty    ${pattern}
    ${empty}=    Evaluate    $state == 'empty'
    Skip Live If    ${empty}    The report has nothing for its filters here, so it shows no "${pattern}" totals.
    IF    ${width} < 768
        Item With Text    main    li, [role=listitem]    /${pattern}/    timeout=${timeout}
    ELSE
        Verify Role Element Visible    row    /${pattern}/    within=main    timeout=20
    END

Trip Count Should Show
    [Documentation]    Live and local: the report's "N trips" line; skips when it has nothing for its filters (no trips).
    ${state}=    Wait Until Keyword Succeeds    20s    500ms    Report Totals Or Empty    (^|\\n)[\\d,]+ trips?(\\n|$)
    ${empty}=    Evaluate    $state == 'empty'
    Skip Live If    ${empty}    The report has no trips for its filters here.
    Node Text Should Be Shown    main    /^[\\d,]+ trips?$/    timeout=20s

Report Totals Or Empty
    [Documentation]    'totals' once main shows ${pattern}, 'empty' once it says "Nothing for these filters"; fails until either.
    [Arguments]    ${pattern}
    ${state}=    Execute Javascript
    ...    const t = (document.querySelector('main') || document.body).innerText;
    ...    return new RegExp(arguments[0]).test(t) ? 'totals' : (/Nothing for these filters/.test(t) ? 'empty' : null);
    ...    ARGUMENTS    ${pattern}
    Should Not Be Equal    ${state}    ${None}    The report shows neither its totals nor "Nothing for these filters" yet.
    RETURN    ${state}

Column Should Show
    [Documentation]    column: the matching label (term) on each phone card, else the column header.
    [Arguments]    ${width}    ${pattern}
    IF    ${width} < 768
        Item With Text    main    dt, [role=term]    /${pattern}/    timeout=20s
    ELSE
        Verify Role Element Visible    columnheader    /${pattern}/    within=main    timeout=20
    END

Select First Real Option
    [Documentation]    selectOption on the first option with a value (live: the account's own first TAMCN, dispatcher...).
    [Arguments]    ${select}    ${what}
    ${value}=    Execute Javascript
    ...    const o = [...arguments[0].options].find((x) => x.value && !x.disabled); return o ? o.value : null;
    ...    ARGUMENTS    ${select}
    Skip If    $value is None    The live ${what} list offers nothing to pick.
    Select From List By Value    ${select}    ${value}
    RETURN    ${value}

Pick Report Vehicle
    [Documentation]    The report's Vehicle picker: mock X90101 (vehicle 5001); live the first vehicle offered for "D".
    ${is_mock}=    Is Mock Mode
    ${picker}=    Wait For Role Element    combobox    /Vehicle/    within=main    timeout=20
    IF    ${is_mock}
        Fill Field    ${picker}    X9010
        Click Role Element    option    /X90101/    timeout=20
        Location Should Match    vehicle\=5001
    ELSE
        Fill Field    ${picker}    D
        ${any}=    Role Shown Within    option    timeout=15
        Skip If    not ${any}    The live vehicle picker offers no vehicle for "D".
        Click Role Element    option
        Location Should Match    vehicle\=\\d+
    END

Check Report Address Forwards
    [Arguments]    ${old}    ${url_regex}    ${title}
    Open Reports Page    ${old}    what=${old}
    Location Should Match    ${url_regex}
    Skip If Live Page Denied    the page ${old} forwards to
    Main Heading Should Be    ${title}    timeout=20
    Role Count Should Reach    link    /Previous page/    0
    Reports Writes Should Not Have Been Tried

Check Report Library Links
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/reports    what=the Report library
    Verify Role Element Visible    link    within=main    timeout=20
    ${checked}=    Set Variable    ${0}
    FOR    ${name}    ${href}    IN    @{LIBRARY_LINKS}
        ${shown}=    Role Shown Within    link    ${name}    within=main    timeout=3
        IF    not ${is_mock} and not ${shown}    CONTINUE
        ${link}=    Wait For Role Element    link    ${name}    within=main
        Attribute Should Match    ${link}    href    ${href}
        ${checked}=    Evaluate    ${checked} + 1
    END
    Should Be True    ${checked} > 0    The library lists none of the new runners.
    Reports Writes Should Not Have Been Tried

Check Report Library Capacity
    Open Reports Page    protected/reports?q\=capacity    what=the Report library
    ${snapshot}=    Wait For Role Element    link    /Unit capacity snapshot/    within=main    timeout=20
    Attribute Should Match    ${snapshot}    href    \\/protected\\/capacity$
    Click Role Element    link    /Unit capacity breakdown/    within=main
    Location Should Match    \\/protected\\/capacity\\?view\=breakdown(&|$)
    ${tab}=    Wait For Role Element    tab    /Breakdown/    timeout=20
    Attribute Should Become    ${tab}    aria-selected    true
    Reports Writes Should Not Have Been Tried

Check Cargo By Class Totals
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/reports/cargo-by-class    ${width}    ${height}    what=Cargo by class of supply
    Main Heading Should Be    Cargo by class of supply    timeout=20
    Totals Row Should Show    ${width}    All cargo
    Reports Writes Should Not Have Been Tried

Check GCSS Report
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/reports/gcss    ${width}    ${height}    what=the GCSS report
    Main Heading Should Be    GCSS report    timeout=20
    Node Text Should Be Shown    main    /with no GCSS record/    timeout=20s
    Click Role Element    radio    Operational time codes    within=main
    Node Text Should Be Shown    main    /Choose a vehicle TAMCN above/
    ${tamcn}=    Labelled Control    main    Vehicle TAMCN
    Wait Until Element Is Visible    ${tamcn}
    IF    ${is_mock}
        Select From List By Value    ${tamcn}    D1062
        Column Should Show    ${width}    CBM\\+ EOTC
    ELSE
        Select First Real Option    ${tamcn}    Vehicle TAMCN
        Node Text Count Should Be    main    /Choose a vehicle TAMCN above/    0    timeout=20s
    END
    Reports Writes Should Not Have Been Tried

Check Equipment Utilization
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/reports/equipment-utilization    ${width}    ${height}    what=Equipment utilization
    Main Heading Should Be    Equipment utilization    timeout=20
    Totals Row Should Show    ${width}    All vehicles
    Show Report Filters
    ${tamcn}=    Labelled Control    main    Vehicle TAMCN
    IF    ${is_mock}
        Select From List By Value    ${tamcn}    D1062
        Node Text Should Be Shown    main    /2 vehicles/    timeout=20s
    ELSE
        Select First Real Option    ${tamcn}    Vehicle TAMCN
        Node Text Should Be Shown    main    /\\d+ vehicles?/    timeout=20s
    END
    Reports Writes Should Not Have Been Tried

Check Vehicle Report Picks A Vehicle
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/reports/vehicle-cargo-fuel-mileage    ${width}    ${height}
    ...    what=Vehicle cargo, fuel and mileage
    Main Heading Should Be    Vehicle cargo, fuel and mileage    timeout=20
    Node Text Should Be Shown    main    /Choose a vehicle above to see its trips/
    # On a phone the filters fold away; with no vehicle picked they open by themselves, so the picker is on screen.
    Verify Role Element Visible    combobox    /Vehicle/    within=main
    Pick Report Vehicle
    Totals Row Should Show    ${width}    All trips
    Column Should Show    ${width}    Time Disp
    Reports Writes Should Not Have Been Tried

Check Comptroller Narrows To A Status
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/reports/comptroller    ${width}    ${height}    what=the Comptroller report
    Main Heading Should Be    Comptroller report    timeout=20
    Totals Row Should Show    ${width}    All requests
    Column Should Show    ${width}    Estimated Cost
    Show Report Filters
    ${status}=    Labelled Control    main    TMR status
    Select From List By Label    ${status}    Completed
    Location Should Match    status\=\\d+
    Totals Row Should Show    ${width}    All requests
    Reports Writes Should Not Have Been Tried

Check Run Roster
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    # Local: a mission of the test's own leaves today with a TMR and a load (a fresh database has none in range).
    Have A Mission Leaving Today On Local
    Open Reports Page    protected/reports/run-roster    ${width}    ${height}    what=the Run roster
    Main Heading Should Be    Run roster    timeout=20
    IF    ${width} < 768
        # Phones: each mission is a card whose "Show TMRs and loads" opens a list of the loads.
        Node Text Should Be Shown    main    /^Missions \\(\\d+ missions?\\)/    timeout=20s
        ${none}=    Execute Javascript    return /Missions \\(0 missions\\)/.test(document.querySelector('main').innerText);
        Skip Live If    ${none}    The run roster lists no mission in these days.
        ${missions}=    Wait For Role Element    list    Missions    exact=${True}    within=main    timeout=20
        ${any}=    Role Shown Within    button    Show TMRs and loads    within=${missions}
        Skip Live If    not ${any}    The live run roster lists no mission with loads.
        Click Role Element    button    Show TMRs and loads    within=${missions}    timeout=20
        ${loads}=    Set Variable If    ${is_mock}    /Loads of TMR-0101/    /^Loads of /
        Verify Role Element Visible    list    ${loads}    within=${missions}
    ELSE
        ${show}=    Set Variable If    ${is_mock}    /Show the TMRs of M-2026-0101/    /^Show the TMRs of /
        ${any}=    Role Shown Within    button    ${show}    within=main
        Skip Live If    not ${any}    The live run roster lists no mission with TMRs.
        Click Role Element    button    ${show}    within=main    timeout=20
        ${loads}=    Set Variable If    ${is_mock}    /Loads of TMR-0101/    /^Loads of /
        Verify Role Element Visible    region    ${loads}    within=main
    END
    IF    ${is_mock}
        ${unassigned}=    Wait For Role Element    region    Unassigned TMRs    exact=${True}    within=main
        Verify Role Element Visible    link    TMR-0110    within=${unassigned}
    END
    Show Report Filters
    ${range}=    Labelled Control    main    Range
    Select By Value Or Label    ${range}    14
    Location Should Match    days\=14
    Reports Writes Should Not Have Been Tried

Check Run Roster Export
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/reports/run-roster    what=the Run roster
    Main Heading Should Be    Run roster    timeout=20
    ${export}=    Wait For Role Element    button    Export    exact=${True}    within=main
    Element Should Be Enabled Now    ${export}    20s
    ${xlsx}=    Open Export Menu Item    Excel workbook (.xlsx)
    IF    not ${is_mock}
        # The export POSTs its audit record (a write): the menu is only opened and closed.
        Press Escape
        Reports Writes Should Not Have Been Tried
        RETURN
    END
    # ExcelJS loads only when the export runs; the workbook still downloads under its old name.
    ${result}=    Record And Download    ${xlsx}
    Should Match Regexp    ${result}[file][name]    ^RUNROSTER_\\d{4}-\\d{2}-\\d{2}\\.xlsx$

Check Driver Availability Tomorrow
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/reports/driver-availability    ${width}    ${height}    what=Driver availability
    Main Heading Should Be    Driver availability    timeout=20
    Show Report Filters
    ${tomorrow}=    Wait For Role Element    button    Tomorrow    within=main
    Click Element    ${tomorrow}
    Attribute Should Become    ${tomorrow}    aria-pressed    true
    ${day}=    Wait For Role Element    textbox    /Day \\(Zulu\\)/    within=main
    ${picked}=    Field Value    ${day}
    Fill Field    ${day}    31 Feb 2027
    Execute Javascript    arguments[0].blur();    ARGUMENTS    ${day}
    Node Text Should Be Shown    main    /February 2027 has no day 31/
    Click Element    ${tomorrow}
    ${day}=    Wait For Role Element    textbox    /Day \\(Zulu\\)/    within=main
    Field Value Should Be    ${day}    ${picked}
    Node Text Count Should Be    main    /has no day 31/    0
    Attribute Should Become    ${tomorrow}    aria-pressed    true
    Reports Writes Should Not Have Been Tried

Check Master Log Narrows To A Dispatcher
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/reports/master-log-dispatch    ${width}    ${height}    what=the Master Log dispatch report
    Main Heading Should Be    Master Log dispatch report    timeout=20
    Totals Row Should Show    ${width}    All dispatchers
    Column Should Show    ${width}    \# Dispatched Out
    Show Report Filters
    ${dispatcher}=    Labelled Control    main    Dispatcher    ${True}
    IF    ${is_mock}
        Select From List By Label    ${dispatcher}    adams.k (1st DSB)
        Location Should Match    user\=9101
        Totals Row Should Show    ${width}    All dispatchers \\(1 dispatcher\\)
    ELSE
        Select First Real Option    ${dispatcher}    Dispatcher
        Location Should Match    user\=\\d+
        Totals Row Should Show    ${width}    All dispatchers
    END
    Reports Writes Should Not Have Been Tried

Check Data Summary
    Open Reports Page    protected/reports/data-summary    what=the Data summary
    Main Heading Should Be    Data summary    timeout=20
    Verify Role Element Visible    region    Profile    within=main    timeout=20
    ${general}=    Wait For Role Element    region    General    within=main
    Node Text Should Be Shown    ${general}    Users
    Verify Role Element Visible    region    Missions    exact=${True}    within=main
    Reports Writes Should Not Have Been Tried

Check Vehicle Report Opens Its Filters
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/reports/vehicle-cargo-fuel-mileage    ${width}    ${height}
    ...    what=Vehicle cargo, fuel and mileage
    Node Text Should Be Shown    main    /Choose a vehicle above to see its trips/    timeout=20s
    IF    ${width} < 768
        ${filters}=    Wait For Role Element    button    /^Filters:/    within=main
        Attribute Should Become    ${filters}    aria-expanded    true
    END
    Pick Report Vehicle
    Node Text Count Should Be    main    /Choose a vehicle above/    0    timeout=20s
    Reports Writes Should Not Have Been Tried

Check GCSS Time Codes Open Filters
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    protected/reports/gcss?tab\=time-codes    ${width}    ${height}    what=the GCSS report
    Node Text Should Be Shown    main    /Choose a vehicle TAMCN above/    timeout=20s
    IF    ${width} < 768
        ${filters}=    Wait For Role Element    button    /^Filters:/    within=main
        Attribute Should Become    ${filters}    aria-expanded    true
    END
    ${tamcn}=    Labelled Control    main    Vehicle TAMCN
    IF    ${is_mock}
        Select From List By Value    ${tamcn}    D1062
    ELSE
        Select First Real Option    ${tamcn}    Vehicle TAMCN
    END
    Node Text Count Should Be    main    /Choose a vehicle TAMCN above/    0    timeout=20s
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# reports-wp75
# ==============================================================================
Check Calendar Stops At Year 1000
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    ${UNIT_CARGO_1000}    ${width}    ${height}    what=Unit cargo, fuel and mileage
    Show Report Filters
    ${to}=    Wait For Role Element    textbox    To (Zulu)    exact=${True}    within=main    timeout=20
    Node Text Should Be Shown    main    Up to 366 days (a leap year).
    Node Text Should Be Shown    main    /This report covers up to 366 days at a time\\./
    Node Text Should Be Shown    main    Fix the dates above to see the trips.
    Attribute Should Become    ${to}    aria-invalid    true
    # The reporter's steps: From is in the year 1000; the calendar's year list can't go to 999.
    Click Role Element    button    /^Choose date, \\w+ 7 March 1000$/    within=main
    ${calendar}=    Wait For Role Element    dialog    index=-1
    Click Role Element    button    1000, choose a year    exact=${True}    within=${calendar}
    ${y999}=    Wait For Role Element    button    999    exact=${True}    within=${calendar}
    Element Should Be Disabled Now    ${y999}
    Click Role Element    button    1000    exact=${True}    within=${calendar}
    ${previous}=    Wait For Role Element    button    Previous year    exact=${True}    within=${calendar}
    Element Should Be Disabled Now    ${previous}
    # Back to January's days (the day takes focus), then a year back by keyboard stops at 1 January 1000.
    Click Role Element    button    Jan    exact=${True}    within=${calendar}
    Press Keys    ${NONE}    SHIFT+PAGE_UP
    ${first_day}=    Wait For Role Element    button    /^\\w+ 1 January 1000$/    within=${calendar}
    Element Should Be Focused    ${first_day}
    Verify Role Element Visible    grid    January 1000    exact=${True}    within=${calendar}
    Press Escape
    Verify Role Element Visible    heading    Unit cargo, fuel and mileage    exact=${True}    level=1
    ${errors}=    Page Errors
    Should Be Empty    ${errors}    The page threw: ${errors}
    # A period inside the longest one runs the report.
    ${from}=    Wait For Role Element    textbox    From (Zulu)    exact=${True}    within=main
    Fill Field    ${from}    1 Oct 2026
    Press Keys    ${NONE}    ENTER
    Fill Field    ${to}    5 Oct 2026
    Press Keys    ${NONE}    ENTER
    IF    ${is_mock}
        Node Text Should Be Shown    main    2 trips    exact=${True}    timeout=20s
    ELSE
        Trip Count Should Show
    END
    IF    ${width} >= 768
        Fill Field    ${to}    6 Nov 2026
        Press Keys    ${NONE}    ENTER
        Fill Field    ${from}    1 Jan 2025
        Press Keys    ${NONE}    ENTER
        Node Text Should Be Shown    main    /That is 675 days\\./
    END
    Reports Writes Should Not Have Been Tried

Check Columns Show All
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    ${UNIT_CARGO_OCT}    ${width}    ${height}    what=Unit cargo, fuel and mileage
    IF    ${is_mock}
        Node Text Should Be Shown    main    2 trips    exact=${True}    timeout=20s
    ELSE
        Trip Count Should Show
    END
    Click Role Element    button    Columns    within=main
    ${dialog}=    Wait For Role Element    dialog    Columns
    ${show_all}=    Wait For Role Element    button    Show all    within=${dialog}
    Element Should Be Enabled Now    ${show_all}
    Click Element    ${show_all}
    Element Should Be Disabled Now    ${show_all}
    ${unticked}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('input[type=checkbox], [role=checkbox]')].filter((b) => !(b.checked === true || b.getAttribute('aria-checked') === 'true')).length;
    ...    ARGUMENTS    ${dialog}
    Should Be Equal As Integers    ${unticked}    0    ${unticked} columns are still off after Show all.
    Click Role Element    button    Reset to default    within=${dialog}
    Element Should Be Enabled Now    ${show_all}
    Reports Writes Should Not Have Been Tried

Check Cargo By Class Line
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    ${CARGO_CLASS_OCT}    ${width}    ${height}    what=Cargo by class of supply
    # The line counts the cargo items: none in these dates, no line (live and local skip then).
    ${state}=    Wait Until Keyword Succeeds    20s    500ms    Report Totals Or Empty    cargo items? requested by
    ${empty}=    Evaluate    $state == 'empty'
    Skip Live If    ${empty}    Cargo by class has no cargo for these dates here, so there is no line above it.
    ${line}=    Item With Text    main    p[aria-live="polite"]    /cargo items? requested by/    timeout=20s
    ${text}=    Element Text    ${line}
    Should Not Contain    ${text}    in all
    Should Match Regexp    ${text}    \\(Zulu\\)\\.$
    IF    ${width} < 768
        IF    ${is_mock}
            ${items}=    Wait For Role Element    list    Cargo items    exact=${True}    within=main
            ${last}=    Wait For Role Element    listitem    within=${items}    index=-1
            Element Text Should Match Now    ${last}    Class${SPACE}
        END
    ELSE
        Verify Role Element Visible    row    /All cargo/    within=main
    END
    Reports Writes Should Not Have Been Tried

Check Vehicle Report All Dates
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Reports Page    protected/reports/vehicle-cargo-fuel-mileage?vehicle\=5001    ${width}    ${height}
        # R335: X90101's trips of every unit by default: its own three in 30 days and one its parent unit logged.
        Node Text Should Be Shown    main    /^4 trips$/    timeout=20s
    ELSE
        Open Reports Page    protected/reports/vehicle-cargo-fuel-mileage    ${width}    ${height}
        ...    what=Vehicle cargo, fuel and mileage
        Pick Report Vehicle
        Trip Count Should Show
    END
    Show Report Filters
    Click Role Element    radio    All dates    within=main
    Location Should Match    range\=all
    IF    ${is_mock}    Node Text Should Be Shown    main    /^5 trips$/    timeout=20s
    Node Text Should Be Shown    main    /over all dates:/    timeout=20s
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# sitrep (V797)
# ==============================================================================
Open SITREP Form From The Watch Log
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/watchlog/view    ${width}    ${height}    touch=${False}    reduced_motion=${True}
    ...    what=the watch log
    ${any}=    Role Shown Within    button    Send a SITREP    exact=${True}
    Skip Live If    not ${any}    The live watch log offers this account no Send a SITREP.
    Click Role Element    button    Send a SITREP    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    /^SITREP: /
    RETURN    ${dialog}

SITREP Fits And Audit
    Page Overflow Should Be At Most    1
    Dismiss Sonner Notifications
    Run Accessibility Audit    include_selector=[data-slot="sitrep-dialog"]

Check Send A SITREP
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${dialog}=    Open SITREP Form From The Watch Log    ${width}    ${height}
    ${where}=    Wait For Role Element    textbox    Where    exact=${True}    within=${dialog}
    ${vehicles}=    Wait For Role Element    textbox    Vehicles    exact=${True}    within=${dialog}
    IF    ${is_mock}
        Field Value Should Be    ${where}    11S MS 61799 76860
        Element Text Should Contain Now    ${dialog}    Newest vehicle position
        Field Value Should Be    ${vehicles}    24
    END
    SITREP Fits And Audit
    Click Role Element    radio    /Needs help/    within=${dialog}
    ${problems}=    Wait For Role Element    textbox    Problems or help needed    exact=${True}    within=${dialog}
    Fill Field    ${problems}    Rollover at the ford, need a wrecker
    ${send}=    Wait For Role Element    button    Send SITREP: Needs help    exact=${True}    within=${dialog}
    IF    not ${is_mock}
        # Live: nothing is sent; the form is cancelled.
        Leave Report Dialog Unsaved    ${dialog}
        Reports Writes Should Not Have Been Tried
        RETURN
    END
    Click Element    ${send}
    Node Text Should Be Shown    ${NONE}    SITREP sent: Needs help. It is on the watch log as Urgent.
    Wait Until Keyword Succeeds    10s    250ms    Element Gone Or Detached    ${dialog}

Check Paste A SITREP
    [Arguments]    ${width}    ${height}
    ${dialog}=    Open SITREP Form From The Watch Log    ${width}    ${height}
    Click Role Element    radio    Paste text    exact=${True}    within=${dialog}
    ${box}=    Wait For Role Element    textbox    SITREP text    exact=${True}    within=${dialog}
    Input Text    ${box}    LOCATION: 11S MS 61799 76860\nOWN SITUATION: Convoy halted at the ford <script>x</script>\nPAX: 14\nNEXT: Cross at 1500Z
    # POST /sitreps/preview reads the text into the form (saves nothing).
    Click Role Element    button    Read it into the form    exact=${True}    within=${dialog}
    ${status}=    Wait For Role Element    status    within=${dialog}
    Element Text Should Match Now    ${status}    Read from your text: \\d+ found, 1 to check
    Element Text Should Contain Now    ${dialog}    looked like web code was taken out
    ${halted}=    Wait For Role Element    radio    /Halted/    within=${dialog}
    Element Checked Should Be    ${halted}    ${True}
    Element Text Should Contain Now    ${dialog}    Check this:
    SITREP Fits And Audit
    Click Role Element    button    Cancel    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Gone Or Detached    ${dialog}
    Reports Writes Should Not Have Been Tried

Check Mission SITREPs
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Reports Page    ${NONE}    ${width}    ${height}    touch=${False}    reduced_motion=${True}
    IF    ${is_mock}
        Goto E2E App    protected/missions/7001?tab=activity
    ELSE
        Open First Listed Mission Where
        ...    return [...document.querySelectorAll('[data-slot="sitrep-panel"] button')].some((b) => (b.innerText || '').trim() === 'Send a SITREP');
        ...    a SITREP panel with Send a SITREP    query=?tab=activity
    END
    Click Role Element    button    Send a SITREP    within=[data-slot="sitrep-panel"]    timeout=20
    ${dialog}=    Wait For Role Element    dialog    /^SITREP: Mission/
    ${where}=    Wait For Role Element    textbox    Where    exact=${True}    within=${dialog}
    IF    ${is_mock}    Field Value Should Be    ${where}    11S MS 61799 76860
    Click Role Element    radio    /Delayed/    within=${dialog}
    ${send}=    Wait For Role Element    button    Send SITREP: Delayed    exact=${True}    within=${dialog}
    IF    not ${is_mock}
        # Live: nothing is sent; the form is cancelled.
        Page Overflow Should Be At Most    1
        Leave Report Dialog Unsaved    ${dialog}
        Reports Writes Should Not Have Been Tried
        RETURN
    END
    Click Element    ${send}
    Wait Until Keyword Succeeds    10s    250ms    Element Gone Or Detached    ${dialog}
    Node Should Contain    [data-slot="sitrep-entry"]    Delayed    [data-slot="sitrep-panel"]
    Page Overflow Should Be At Most    1
    Dismiss Sonner Notifications

# ==============================================================================
# today-headline-link (#1263), today-resource-tasking (#1265)
# ==============================================================================
Check Headline Names First Record
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/today?job\=s4&view=today    ${width}    ${height}    what=the S-4 brief
    ${named}=    Run Keyword And Return Status    Node Should Match    [data-slot=today-headline-next]    ^First up:
    ...    timeout=20s
    Skip Live If    not ${named}    The live S-4 brief names no first record (nothing waits for the account).
    Should Be True    ${named}    The headline names no first record.
    ${link}=    Node Element    [data-slot=today-headline-next] [data-slot=today-headline-first]
    ${name}=    Element Text    ${link}
    Should Not Be Empty    ${name}
    ${href}=    Execute Javascript    return arguments[0].getAttribute('href');    ARGUMENTS    ${link}
    # The same record's Needs you row opens the same page.
    ${pattern}=    Evaluate    '/' + re.escape($name) + '$/'    modules=re
    ${row}=    Wait For Role Element    link    ${pattern}    within=[data-section=needs-you]
    ${row_href}=    Execute Javascript    return arguments[0].getAttribute('href');    ARGUMENTS    ${row}
    Should Be Equal    ${row_href}    ${href}
    Click Element    ${link}
    # The mock S-4 approves missions too, so the first record may be a mission to approve or a request to review.
    Location Should Match    \\/protected\\/(requests|missions)\\/\\d+$
    Reports Writes Should Not Have Been Tried

Check Dispatcher Missions To Resource
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    # Mock unit 113: the unit the mock's missions in planning ask for trucks and drivers.
    ${path}=    Set Variable If    ${is_mock}    protected/today?job=dispatcher&view=today&unit=113&sub=false
    ...    protected/today?job=dispatcher&view=today
    Open Reports Page    ${path}    ${width}    ${height}    what=the Dispatcher brief
    ${rows}=    Run Keyword And Return Status    Node Should Be Shown
    ...    [data-section=needs-you] [data-kind=mission-to-resource]    timeout=20s
    Skip Live If    not ${rows}    No live mission asks the account's unit for trucks and drivers.
    Should Be True    ${rows}    No mission to resource is listed.
    ${heading}=    Wait For Role Element    heading    level=1
    Element Text Should Match Now    ${heading}    asks? your unit for trucks and drivers
    ${row}=    Node Element    [data-section=needs-you] [data-kind=mission-to-resource]
    Click Role Element    link    /^Resource it, /    within=${row}
    Location Should Match    \\/protected\\/missions\\/\\d+$
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# trackers-graduate
# ==============================================================================
Check Tracker Address Forwards To Map
    [Arguments]    ${old}
    Open Reports Page    ${old}    what=${old}
    Location Should Match    ${TRACKER_MAP}
    Skip If Live Page Denied    the Operations map
    Main Heading Should Be    Operations map    timeout=20
    Reports Writes Should Not Have Been Tried

Check Tracker List Forwards To Active
    [Arguments]    ${old}    ${width}    ${height}
    Open Reports Page    ${old}    ${width}    ${height}    what=${old}
    Location Should Match    ${ACTIVE_MISSIONS}
    Main Heading Should Be    Missions    exact=${True}    timeout=20
    IF    ${width} < 768
        # Phones: Status waits behind "Filters", which counts it as on.
        Click Role Element    button    Filters, 1 on    exact=${True}    within=main
        ${scope}=    Wait For Role Element    dialog    Filters    exact=${True}
    ELSE
        ${scope}=    Set Variable    main
    END
    ${status}=    Wait For Role Element    combobox    Status    exact=${True}    within=${scope}
    Field Value Should Be    ${status}    active
    Reports Writes Should Not Have Been Tried

Check Menu Has No Trackers
    Open Reports Page    ${LANDING_PATH}    what=Home
    Open Desktop Rail Flyout    Transport
    Expand All Flyout Groups
    Role Count Should Reach    link    Graphic Mission Tracker    0    within=[data-slot="nav-flyout"]
    Role Count Should Reach    link    Convoy Tracker    0    within=[data-slot="nav-flyout"]
    Click Role Element    link    Active missions    within=[data-slot="nav-flyout"]
    Location Should Match    ${ACTIVE_MISSIONS}
    Reports Writes Should Not Have Been Tried

Check Row Shows Mission On Map
    Open Reports Page    protected/missions?active\=true    what=Missions
    ${any}=    Role Shown Within    button    /^Actions for /    within=main
    Skip Live If    not ${any}    The live account has no active mission listed.
    Click Role Element    button    /^Actions for /    within=main
    Click Role Element    menuitem    Show on the map
    Location Should Match    \\/protected\\/map\\?.*focus\=mission(%3A|:)\\d+
    Reports Writes Should Not Have Been Tried

# ==============================================================================
# wp101-reports-today (#499, #527, #560)
# ==============================================================================
Check Breakdown Tab Columns
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/capacity?view\=breakdown&sub=true    ${width}    ${height}    what=the Capacity board
    Verify Role Element Visible    heading    /^Capacity breakdown, /    within=${CAPACITY_MAIN}    timeout=20
    IF    ${width} < 768
        ${cards}=    Wait For Role Element    list    /Capacity breakdown/    within=${CAPACITY_MAIN}
        Verify Role Element Visible    listitem    within=${cards}
        Node Text Should Be Shown    ${cards}    Available drivers
    ELSE
        ${table}=    Wait For Role Element    table    within=${CAPACITY_MAIN}
        Verify Role Element Visible    columnheader    Available drivers    within=${table}
        Verify Role Element Visible    columnheader    % available    within=${table}
        ${rows}=    Count Role Elements    row    within=${table}
        Should Be True    ${rows} > 1    The breakdown table has no cargo type row.
    END
    Fits And Audit
    Reports Writes Should Not Have Been Tried

Check Comptroller Unfunded
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/reports/comptroller    ${width}    ${height}    what=the Comptroller report
    ${hidden}=    Run Keyword And Return Status    Node Text Should Be Shown    main    /with no funding data not shown/
    ...    timeout=20s
    Skip Live If    not ${hidden}    Every live TMR in the account's report has funding (nothing is left out).
    Should Be True    ${hidden}    The report does not say TMRs with no funding are left out.
    Show Report Filters
    Click Role Element    checkbox    Include TMRs with no funding    exact=${True}    within=main
    Location Should Match    unfunded\=true
    Node Text Count Should Be    main    /with no funding data not shown/    0
    Fits And Audit
    Reports Writes Should Not Have Been Tried

Check Paging Bar Stays Docked
    [Arguments]    ${width}    ${height}
    Open Reports Page    protected/requests?bin\=all    ${width}    ${height}    what=Requests
    ${bar}=    Role Shown Within    navigation    Pages    exact=${True}
    Skip Live If    not ${bar}    The live request list has no paging bar (one page of requests).
    ${room}=    Execute Javascript    const m = document.querySelector('main#main-content'); return m.scrollHeight - m.clientHeight;
    ${skip_live}=    Evaluate    ${room} < 300
    Skip Live If    ${skip_live}    The live request list is too short to scroll.
    # #1374: the bar sticks once the headings and the first row are clear of it, so scroll the list up a little.
    Execute Javascript    window.scrollTo(0, 0); document.querySelector('main#main-content').scrollTo(0, 300);
    ${pages}=    Wait For Role Element    navigation    Pages    exact=${True}
    Attribute Should Become    ${pages}    data-docked    ${EMPTY}
    ${box}=    Element Box    ${pages}
    ${window}=    Execute Javascript    return window.innerHeight;
    # Stuck to the foot of the window (above any bottom bar), not below the last row off screen.
    Should Be True    ${box}[bottom] <= ${window}    The paging bar ends at ${box}[bottom]px, below the ${window}px window.
    Fits And Audit
    Reports Writes Should Not Have Been Tried
