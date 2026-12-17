*** Settings ***
Documentation     WP-15 Cross-cutting UI (layout, keyboard, wording) (E2E Test Port Tracker, tag wp-15). Ported from
...               gladm/ui/e2e (commit ffdaa5837, the local stack's build):
...               - b59-friction, clear-filters-button, date-picker-jump, double-scroll, goto-keys, layout-sweep,
...                 quick-look-who-next, start-here-chooser, status-pill-fit, table-sideways-scroll, time-switch-no-remount,
...                 unit-clocks, walk-fixes-1015, wide-layout, world-clocks, wp108-maps, wp109-small-ui, wp121-long-forms,
...                 wp95-wording-menus, wp96-maps
...               keyboard.spec.ts (all of it) is in tests/e2e/e2e_keyboard_tests.robot, with the same tag.
...               One test per Playwright test per size and theme: the spec's sizes when it sets them (status-pill-fit:
...               Chromium only, Selenium has no WebKit). The steps are in resources/e2e_cross_cutting_ui_steps.resource.
...               Layout sweep: every route of the app's route tree at desktop, tablet, phone (with a phone-landscape
...               re-check of the map and landscape routes), 1920 and 2560, in parts as the spec chunks it. The routes and
...               the spec's allowlist are data (resources/testdata/layout_sweep.json, made by scripts/gen_layout_sweep_data.py
...               from the spec, its allowlist and src/routeTree.gen.ts); resources/LayoutSweep.py measures each page as the
...               spec's measure() does. Mock sweeps every route and the detail routes of mock records; local and live sweep
...               the static routes and the detail routes that name no mock record, as the signed-in account (a denied
...               route, or one not in the site's build, is a warning). The data's siteAllowlist holds the local and live
...               sites' own findings (REPORT #13 legacy tables, local feedback #19, tables in their own sideways region).
...               Live sweeps the phone only (LAYOUT_SWEEP=quick; full on request) with a pause between pages, for the
...               gateway's limit.
...               Live mode is read-only: pages, sheets, menus and dialogs are opened and left before their write. Nothing
...               is saved, sent, accepted or planned (the long LSR stops at Check and save; Send feedback is only moved).
...               Every test blocks the writes of these pages on live as a backstop (${UI_WRITES}, non-GET only) and ends
...               by checking the page tried none. Client-side stand-ins (a script in the page; nothing is saved): the
...               simplified UI (GET /system/features) for the bottom bar's Local | Zulu and unit clocks, the unit's time zone
...               (GET /units/{id}/unitsettings), and a LOGSTAT item with no daily use. Density, world clocks and Hide for
...               me are kept in the browser only. Live uses the account's own data (its unit, requests, missions,
...               feedback, threat areas, network) and skips when the account cannot open a page or has no suitable record.
...               Local writes (put back in the teardown): unit clocks for demo.all's unit (PUT /units/{id}/unit-clocks,
...               restored to what it had), a threat area of the test's own (POST /routing/threat-areas, removed).
...               Mock-only (tag mock_only): the planner tests (#545 Trips map, #565 Couldn't plan), which run the MIP
...               solver the local stack lacks and save a plan (${PLAN_MOCK_REASON}).
...               Mapped to other packages: none. The wp* specs' cases were checked against WP-01..11 (plan-weather's Grid
...               squares on the plan map key, network-routes' map node counts, apps-shell's Choose what's here pin, the
...               LSR cargo Collapse all); each checks something else, so all are ported here.
...               Not ported: the journey and guide pictures (start-here-chooser and wide-layout screenshot tests, the
...               *_SHOTS outlines), which are screenshot steps only.
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_local_data.resource
Resource          ../../resources/e2e_cross_cutting_ui_steps.resource
Test Teardown     Run Keywords    Restore Unit Clocks    AND    Remove Threat Areas Of This Test    AND    Delete Created Records As Their Maker
...               AND    Run Keyword And Ignore Error    Close Feedback Items Of This Test    AND    Close E2E Browser
Test Tags         e2e    e2e_cross_cutting_ui    wp-15

*** Variables ***
${PLAN_MOCK_REASON}       Runs the planner (the MIP solver, which the local stack lacks) on the mock's TMR 6001, and that saves a plan (a write live may not make).

*** Test Cases ***
# ==============================================================================
# b59-friction.spec.ts (b59 LAN walk #2, #12, #13)
# ==============================================================================
A Watch Officer Who Is Also A G-4 Starts With The Weather Off And Moving Now Closes On A Pick At 1440
    [Tags]    spec:b59-friction
    Check Watch Officer G4 Map    1440    900

A Watch Officer Who Is Also A G-4 Starts With The Weather Off And Moving Now Closes On A Pick At 768
    [Tags]    spec:b59-friction
    Check Watch Officer G4 Map    768    1024

A Watch Officer Who Is Also A G-4 Starts With The Weather Off And Moving Now Closes On A Pick At 390
    [Tags]    spec:b59-friction
    Check Watch Officer G4 Map    390    844

The Bell's Mark All Read Is Clear Of The Sheet Buttons At 1440
    [Tags]    spec:b59-friction
    Check Bell Mark All Read Clear Of Sheet Buttons    1440    900

The Bell's Mark All Read Is Clear Of The Sheet Buttons At 768
    [Tags]    spec:b59-friction
    Check Bell Mark All Read Clear Of Sheet Buttons    768    1024

The Bell's Mark All Read Is Clear Of The Sheet Buttons At 390
    [Tags]    spec:b59-friction
    Check Bell Mark All Read Clear Of Sheet Buttons    390    844

# ==============================================================================
# clear-filters-button.spec.ts (#1185)
# ==============================================================================
Personnel Clear Filters Is The Shared Bordered Button And Clears At 1440
    [Tags]    spec:clear-filters-button
    Check Clear Filters Button    protected/records/personnel    Personnel    1440    900

Licenses Clear Filters Is The Shared Bordered Button And Clears At 1440
    [Tags]    spec:clear-filters-button
    Check Clear Filters Button    protected/records/licences    Licenses    1440    900

Missions Clear Filters Is The Shared Bordered Button And Clears At 1440
    [Tags]    spec:clear-filters-button
    Check Clear Filters Button    protected/missions    Missions    1440    900

Personnel Clear Filters Is The Shared Bordered Button And Clears At 390
    [Tags]    spec:clear-filters-button
    Check Clear Filters Button    protected/records/personnel    Personnel    390    844

Licenses Clear Filters Is The Shared Bordered Button And Clears At 390
    [Tags]    spec:clear-filters-button
    Check Clear Filters Button    protected/records/licences    Licenses    390    844

Missions Clear Filters Is The Shared Bordered Button And Clears At 390
    [Tags]    spec:clear-filters-button
    Check Clear Filters Button    protected/missions    Missions    390    844

# ==============================================================================
# date-picker-jump.spec.ts (#36)
# ==============================================================================
Jump To A Year And A Month Then Pick The Day At 1440
    [Tags]    spec:date-picker-jump
    [Documentation]    Nothing is saved (Add personnel is only filled in).
    Check Date Picker Jump

# ==============================================================================
# double-scroll.spec.ts (#720, #1146, #1188)
# ==============================================================================
Book Values Only The Form Scrolls Not The Sheet At 1440 By 900
    [Tags]    spec:double-scroll
    [Documentation]    Local and live: the first model the unit's values can be changed for (mock: MK25); nothing is saved.
    Check Book Values Only The Form Scrolls    1440    900

Book Values Only The Form Scrolls Not The Sheet At 1298 By 685
    [Tags]    spec:double-scroll
    [Documentation]    Local and live: the first model the unit's values can be changed for (mock: MK25); nothing is saved.
    Check Book Values Only The Form Scrolls    1298    685

Book Values Only The Form Scrolls Not The Sheet At 768 By 900
    [Tags]    spec:double-scroll
    [Documentation]    Local and live: the first model the unit's values can be changed for (mock: MK25); nothing is saved.
    Check Book Values Only The Form Scrolls    768    900

Book Values Only The Form Scrolls Not The Sheet At 390 By 844
    [Tags]    spec:double-scroll
    [Documentation]    Local and live: the first model the unit's values can be changed for (mock: MK25); nothing is saved.
    Check Book Values Only The Form Scrolls    390    844

Book Values Nothing Scrolls Sideways At 1440 By 900
    [Tags]    spec:double-scroll
    Check Book Values Nothing Sideways    1440    900

Book Values Nothing Scrolls Sideways At 1298 By 685
    [Tags]    spec:double-scroll
    Check Book Values Nothing Sideways    1298    685

Book Values Nothing Scrolls Sideways At 768 By 900
    [Tags]    spec:double-scroll
    Check Book Values Nothing Sideways    768    900

Book Values Nothing Scrolls Sideways At 390 By 844
    [Tags]    spec:double-scroll
    Check Book Values Nothing Sideways    390    844

Pair Vehicles Only The Form Scrolls Not The Sheet At 1440 By 900
    [Tags]    spec:double-scroll
    [Documentation]    The desktop side sheet at half the screen height (the bug's condition). Nothing is saved.
    Check Pair Vehicles Sheet Does Not Scroll    1440    900

Pair Vehicles Only The Form Scrolls Not The Sheet At 1298 By 685
    [Tags]    spec:double-scroll
    [Documentation]    The desktop side sheet at half the screen height (the bug's condition). Nothing is saved.
    Check Pair Vehicles Sheet Does Not Scroll    1298    685

Assign Drivers Only The Suggestion List Scrolls At 1440 By 900
    [Tags]    spec:double-scroll
    [Documentation]    Local: a TMR, mission, load and crew of the test's own (deleted after). Live: skipped (no TMR of its own to plan).
    Check Assign Drivers Only The List Scrolls    1440    900

Assign Drivers Only The Suggestion List Scrolls At 1298 By 685
    [Tags]    spec:double-scroll
    [Documentation]    Local: a TMR, mission, load and crew of the test's own (deleted after). Live: skipped (no TMR of its own to plan).
    Check Assign Drivers Only The List Scrolls    1298    685

Assign Drivers Only The Suggestion List Scrolls At 768 By 900
    [Tags]    spec:double-scroll
    [Documentation]    Local: a TMR, mission, load and crew of the test's own (deleted after). Live: skipped (no TMR of its own to plan).
    Check Assign Drivers Only The List Scrolls    768    900

Assign Drivers Only The Suggestion List Scrolls At 390 By 844
    [Tags]    spec:double-scroll
    [Documentation]    Local: a TMR, mission, load and crew of the test's own (deleted after). Live: skipped (no TMR of its own to plan).
    Check Assign Drivers Only The List Scrolls    390    844

# ==============================================================================
# goto-keys.spec.ts (#237, #268; desktop only)
# ==============================================================================
G Keys Keep Working On Personnel Equipment And The Map At 1440
    [Tags]    spec:goto-keys
    Check G Keys Keep Working

Holding G Keeps The Hint Up And It Lists The Letters At 1440
    [Tags]    spec:goto-keys
    Check Holding G Keeps The Hint

Back On The Map Returns To The Page You Came From At 1440
    [Tags]    spec:goto-keys
    Check Map Back Returns

# ==============================================================================
# quick-look-who-next.spec.ts (UX walk U9; 1440 and the phone project's 390)
# ==============================================================================
Quick Look Says Who Has The Request And What Happens Next As At A Glance Does At 1440
    [Tags]    spec:quick-look-who-next
    [Documentation]    Local and live: the first Submitted request on the account's All bins list (mock: TMR 6005).
    Check Quick Look Who Next    1440    900

Quick Look Says Who Has The Request And What Happens Next As At A Glance Does At 390
    [Tags]    spec:quick-look-who-next
    [Documentation]    Local and live: the first Submitted request on the account's All bins list (mock: TMR 6005).
    Check Quick Look Who Next    390    844

# ==============================================================================
# start-here-chooser.spec.ts (owner 2026-10-19; the journey and screenshot tests are pictures only, not ported)
# ==============================================================================
Choose What's Here Rows And Boxes Line Up At 1440 By 900
    [Tags]    spec:start-here-chooser
    [Documentation]    Sizes set on desktop Chromium (no touch), as the spec. Nothing is saved (the chooser is only opened).
    Check Choose Whats Here Lines Up    1440    900

Choose What's Here Rows And Boxes Line Up At 768 By 1024
    [Tags]    spec:start-here-chooser
    [Documentation]    Sizes set on desktop Chromium (no touch), as the spec. Nothing is saved (the chooser is only opened).
    Check Choose Whats Here Lines Up    768    1024

Choose What's Here Rows And Boxes Line Up At 390 By 844
    [Tags]    spec:start-here-chooser
    [Documentation]    Sizes set on desktop Chromium (no touch), as the spec. Nothing is saved (the chooser is only opened).
    Check Choose Whats Here Lines Up    390    844

Choose What's Here Rows And Boxes Line Up At 844 By 390
    [Tags]    spec:start-here-chooser
    [Documentation]    Sizes set on desktop Chromium (no touch), as the spec. Nothing is saved (the chooser is only opened).
    Check Choose Whats Here Lines Up    844    390

# ==============================================================================
# status-pill-fit.spec.ts (#1139, #1136; Chromium only: Selenium has no WebKit)
# ==============================================================================
Status Pills Fit Their Place At 1440
    [Tags]    spec:status-pill-fit
    [Documentation]    Mock: waiting requests are given past times through the mock API so they say Delivery passed. Local and live: the lists as they are (nothing is changed).
    Check Status Pills Fit    1440    900

Status Pills Fit Their Place At 768
    [Tags]    spec:status-pill-fit
    [Documentation]    Mock: waiting requests are given past times through the mock API so they say Delivery passed. Local and live: the lists as they are (nothing is changed).
    Check Status Pills Fit    768    1024

Status Pills Fit Their Place At 390
    [Tags]    spec:status-pill-fit
    [Documentation]    Mock: waiting requests are given past times through the mock API so they say Delivery passed. Local and live: the lists as they are (nothing is changed).
    Check Status Pills Fit    390    844

# ==============================================================================
# table-sideways-scroll.spec.ts (#319)
# ==============================================================================
A Pinned Scrollbar And Shift Wheel Scroll The Requests Table Sideways At 1440
    [Tags]    spec:table-sideways-scroll
    Check Requests Table Scrolls Sideways

Shift Wheel Scrolls A Wide Report Table With No Pinned Copy At 768 With A Mouse
    [Tags]    spec:table-sideways-scroll
    Check Report Table Scrolls Sideways On A Tablet

Requests Shows Cards With No Pinned Scrollbar And No Sideways Page Scroll At 390
    [Tags]    spec:table-sideways-scroll
    Check Requests Cards On A Phone

# ==============================================================================
# time-switch-no-remount.spec.ts (owner 25 Nov 2026; MR 16)
# ==============================================================================
Local Zulu Changes The Times Without Redrawing The Page At 1440
    [Tags]    spec:time-switch-no-remount
    [Documentation]    The simplified UI and the unit's time zone are answered in the page on local and live (nothing is saved).
    Check Local Zulu Without Redrawing

No Unit Time Zone Means No Local Zulu Switch The Clock In Zulu And The Note At 1440
    [Tags]    spec:time-switch-no-remount
    [Documentation]    Local and live: the unit's settings are answered with no time zone in the page (nothing is saved).
    Check No Unit Zone Means Zulu Only    1440    900

No Unit Time Zone Means No Local Zulu Switch The Clock In Zulu And The Note At 390
    [Tags]    spec:time-switch-no-remount
    [Documentation]    Local and live: the unit's settings are answered with no time zone in the page (nothing is saved).
    Check No Unit Zone Means Zulu Only    390    844

# ==============================================================================
# unit-clocks.spec.ts (MR 13)
# ==============================================================================
The Bottom Bar Shows Two Other Units' Clocks And The Window Lists Them All At 1440
    [Tags]    spec:unit-clocks
    [Documentation]    Local: three other units' clocks are picked for demo.all's unit for this test and put back after (they show only with the simplified UI, which the site has off). Live: the account's unit's own picks (read only).
    Check Unit Clocks

# ==============================================================================
# walk-fixes-1015.spec.ts (15 Oct LAN walk #3, #12)
# ==============================================================================
Route Planner Picked Places Stay In The Address A Reload Gives The Same Trip And Safer Changes The Time At 1440
    [Tags]    spec:walk-fixes-1015
    Check Route Planner Keeps Places

# ==============================================================================
# wide-layout.spec.ts (owner 27 Nov 2026; the pictures test is screenshots only, not ported)
# ==============================================================================
All Apps Shows More Columns At 2560 Than At 1440 And Nothing Scrolls Sideways
    [Tags]    spec:wide-layout
    Check All Apps Uses Wide Screens

Compact Density Applies At Once And Is Still On After A Reload And Comfortable Puts It Back
    [Tags]    spec:wide-layout
    [Documentation]    Density is kept in this browser (localStorage), so it is changed on live too.
    Check Compact Density

# ==============================================================================
# world-clocks.spec.ts (#446)
# ==============================================================================
The Bottom Bar Clock Opens World Clocks And An Added Clock Stays After A Reload At 1440
    [Tags]    spec:world-clocks
    [Documentation]    The user's own clocks are kept in this browser (localStorage).
    Check World Clocks

# ==============================================================================
# wp108-maps.spec.ts (#850, #861 #867 #864, #858; 1440 and 390)
# ==============================================================================
A Threat Area From The List And Zoom To Zoom In From A Zoomed Out Map At 1440
    [Tags]    spec:wp108-maps
    [Documentation]    Local: a High threat area of the test's own is saved and removed after (soft). Live: the account's first area (skips when none).
    Check Threat Area Zooms In    1440    900

A Threat Area From The List And Zoom To Zoom In From A Zoomed Out Map At 390
    [Tags]    spec:wp108-maps
    [Documentation]    Local: a High threat area of the test's own is saved and removed after (soft). Live: the account's first area (skips when none).
    Check Threat Area Zooms In    390    844

Network Places And Stay Out Areas Zoom In And Close Places Are One Count Marker At 1440
    [Tags]    spec:wp108-maps
    [Documentation]    Local and live: the account's own network (skips when it has no places; the stay-out part skips when it has no stay-out area).
    Check Network Places Zoom In    1440    900

Network Places And Stay Out Areas Zoom In And Close Places Are One Count Marker At 390
    [Tags]    spec:wp108-maps
    [Documentation]    Local and live: the account's own network (skips when it has no places; the stay-out part skips when it has no stay-out area).
    Check Network Places Zoom In    390    844

Grid Squares Sits In Layers Weather At 1440
    [Tags]    spec:wp108-maps
    [Documentation]    WP-03's plan-weather tests switch Grid squares on the plan map's key; this is the Operations map's Layers panel (not a duplicate).
    Check Grid Squares In Layers Weather    1440    900

Grid Squares Sits In Layers Weather At 390
    [Tags]    spec:wp108-maps
    [Documentation]    WP-03's plan-weather tests switch Grid squares on the plan map's key; this is the Operations map's Layers panel (not a duplicate).
    Check Grid Squares In Layers Weather    390    844

# ==============================================================================
# wp96-maps.spec.ts (#469, #467, #471, #562 #508, #545, #566; 1440 and 390)
# ==============================================================================
A Mission's Cargo And Route Shows Its Places And Route On A Map At 1440
    [Tags]    spec:wp96-maps
    [Documentation]    Mock: mission 7001. Local and live: the first listed mission whose Cargo & route has the map.
    Check Mission Route Map    1440    900

A Mission's Cargo And Route Shows Its Places And Route On A Map At 390
    [Tags]    spec:wp96-maps
    [Documentation]    Mock: mission 7001. Local and live: the first listed mission whose Cargo & route has the map.
    Check Mission Route Map    390    844

A Trip From A Mission Link Zooms In To A And B At 1440
    [Tags]    spec:wp96-maps
    Check Trip From A Link Zooms In    1440    900

A Trip From A Mission Link Zooms In To A And B At 390
    [Tags]    spec:wp96-maps
    Check Trip From A Link Zooms In    390    844

An Air Route Across The Date Line Goes Over The Pacific At 1440
    [Tags]    spec:wp96-maps
    Check Air Route Over The Pacific    1440    900

An Air Route Across The Date Line Goes Over The Pacific At 390
    [Tags]    spec:wp96-maps
    Check Air Route Over The Pacific    390    844

Section Titles Stay In Sight And A Place Opens Its Card By Its Marker At 1440
    [Tags]    spec:wp96-maps
    [Documentation]    Desktop only, as the spec (the phone sheet has its own tabs).
    Check Place Card And Sticky Titles

A Plan's Trips Map Shows Each Place With Its Military Symbol At 1440
    [Tags]    spec:wp96-maps    mock_only
    Require Mock Mode    ${PLAN_MOCK_REASON}
    Check Plan Trips Map Symbols    1440    900

A Plan's Trips Map Shows Each Place With Its Military Symbol At 390
    [Tags]    spec:wp96-maps    mock_only
    Require Mock Mode    ${PLAN_MOCK_REASON}
    Check Plan Trips Map Symbols    390    844

Hide For Me Takes A Threat Area Off My Distance Map And Show On My Map Brings It Back At 1440
    [Tags]    spec:wp96-maps
    [Documentation]    Hide for me is kept in this browser. Local: a threat area of the test's own (removed after). Live: the account's first area.
    Check Hide Threat Area For Me    1440    900

Hide For Me Takes A Threat Area Off My Distance Map And Show On My Map Brings It Back At 390
    [Tags]    spec:wp96-maps
    [Documentation]    Hide for me is kept in this browser. Local: a threat area of the test's own (removed after). Live: the account's first area.
    Check Hide Threat Area For Me    390    844

# ==============================================================================
# wp109-small-ui.spec.ts (#854, #849, #856, #815, #822; 1440, 768 and 390)
# ==============================================================================
Days Of Supply Says No Daily Use Yet And The Key Explains It At 1440
    [Tags]    spec:wp109-small-ui
    [Documentation]    One item's daily use is answered as none in the page (nothing is saved).
    Check Days Of Supply No Daily Use    1440    900

World Clocks Mark Every Time With Its Zone At 1440
    [Tags]    spec:wp109-small-ui
    [Documentation]    The added clock is kept in this browser only.
    Check World Clocks Zone Marks    1440    900

The Start Here Tiles On Today Are All The Same Height At 1440
    [Tags]    spec:wp109-small-ui
    Check Start Here Tiles Even    1440    900

My Feedback Links To The Page An Item Was Sent From In A New Tab At 1440
    [Tags]    spec:wp109-small-ui
    Check My Feedback Sent From Link    1440    900

The Missions Inbox Shows Forwarding Unit At 1440
    [Tags]    spec:wp109-small-ui
    Check Missions Inbox Forwarding Unit    1440    900

Every Other Mission Manager Bin Shows Forwarding Unit Too At 1440
    [Tags]    spec:wp109-small-ui
    Check Missions All Bin Forwarding Unit    1440    900

Days Of Supply Says No Daily Use Yet And The Key Explains It At 768
    [Tags]    spec:wp109-small-ui
    [Documentation]    One item's daily use is answered as none in the page (nothing is saved).
    Check Days Of Supply No Daily Use    768    1024

World Clocks Mark Every Time With Its Zone At 768
    [Tags]    spec:wp109-small-ui
    [Documentation]    The added clock is kept in this browser only.
    Check World Clocks Zone Marks    768    1024

The Start Here Tiles On Today Are All The Same Height At 768
    [Tags]    spec:wp109-small-ui
    Check Start Here Tiles Even    768    1024

My Feedback Links To The Page An Item Was Sent From In A New Tab At 768
    [Tags]    spec:wp109-small-ui
    Check My Feedback Sent From Link    768    1024

The Missions Inbox Shows Forwarding Unit At 768
    [Tags]    spec:wp109-small-ui
    Check Missions Inbox Forwarding Unit    768    1024

Every Other Mission Manager Bin Shows Forwarding Unit Too At 768
    [Tags]    spec:wp109-small-ui
    Check Missions All Bin Forwarding Unit    768    1024

Days Of Supply Says No Daily Use Yet And The Key Explains It At 390
    [Tags]    spec:wp109-small-ui
    [Documentation]    One item's daily use is answered as none in the page (nothing is saved).
    Check Days Of Supply No Daily Use    390    844

World Clocks Mark Every Time With Its Zone At 390
    [Tags]    spec:wp109-small-ui
    [Documentation]    The added clock is kept in this browser only.
    Check World Clocks Zone Marks    390    844

The Start Here Tiles On Today Are All The Same Height At 390
    [Tags]    spec:wp109-small-ui
    Check Start Here Tiles Even    390    844

My Feedback Links To The Page An Item Was Sent From In A New Tab At 390
    [Tags]    spec:wp109-small-ui
    Check My Feedback Sent From Link    390    844

The Missions Inbox Shows Forwarding Unit At 390
    [Tags]    spec:wp109-small-ui
    Check Missions Inbox Forwarding Unit    390    844

Every Other Mission Manager Bin Shows Forwarding Unit Too At 390
    [Tags]    spec:wp109-small-ui
    Check Missions All Bin Forwarding Unit    390    844

# ==============================================================================
# wp121-long-forms.spec.ts (#909 #910 LSR at 1440, 768 and 390; #898 at 1440 and 390)
# ==============================================================================
A Long LSR's Line Items Collapse Can Be Found And Top Bottom Reach The Ends At 1440
    [Tags]    spec:wp121-long-forms
    [Documentation]    The LSR is never saved (the wizard is left at Check and save), so it runs on live too.
    Check Long LSR Lines    1440    900

A Long LSR's Line Items Collapse Can Be Found And Top Bottom Reach The Ends At 768
    [Tags]    spec:wp121-long-forms
    [Documentation]    The LSR is never saved (the wizard is left at Check and save), so it runs on live too.
    Check Long LSR Lines    768    1024

A Long LSR's Line Items Collapse Can Be Found And Top Bottom Reach The Ends At 390
    [Tags]    spec:wp121-long-forms
    [Documentation]    The LSR is never saved (the wizard is left at Check and save), so it runs on live too.
    Check Long LSR Lines    390    844

My Feedback Shows The Total At The Top At 1440
    [Tags]    spec:wp121-long-forms
    Check My Feedback Total    1440    900

My Feedback Shows The Total At The Top At 390
    [Tags]    spec:wp121-long-forms
    Check My Feedback Total    390    844

# ==============================================================================
# wp95-wording-menus.spec.ts (#376, #565, #704, #526, #493, #489, #494; 1440 and 390)
# ==============================================================================
The Password Notice Says Department Of War And The DoD Warning Keeps Its Words At 1440
    [Tags]    spec:wp95-wording-menus
    Check Policies Wording    1440    900

With Moves Left Out Accept Names The Planned Trips And Couldn't Plan Says They Stay Requests At 1440
    [Tags]    spec:wp95-wording-menus    mock_only
    Require Mock Mode    ${PLAN_MOCK_REASON}
    Check Couldnt Plan Wording    1440    900

The Site Itself Is This System With No Approval Status At 1440
    [Tags]    spec:wp95-wording-menus
    [Documentation]    Live: skips when the account may not open System instances.
    Check System Instances This System    1440    900

The Exercise Events Report Is In The Search Palette At 1440
    [Tags]    spec:wp95-wording-menus
    [Documentation]    Live: skips when the account may not open Exercises.
    Check Exercise Report In Palette    1440    900

Admin Users Lists The Accounts Not Used For 35 Days Or Never At 1440
    [Tags]    spec:wp95-wording-menus
    [Documentation]    Live: skips when the account may not open Admin users.
    Check Users Not Used 35 Days    1440    900

Send Feedback Moves To The Side On A Computer At 1440
    [Tags]    spec:wp95-wording-menus
    [Documentation]    Computer only, as the spec (a phone has the bottom sheet). Nothing is sent.
    Check Send Feedback Moves Aside

Admin Feedback Filters By The Days Items Were Sent At 1440
    [Tags]    spec:wp95-wording-menus
    [Documentation]    Live: skips when the account may not open Admin feedback.
    Check Admin Feedback Sent Dates    1440    900

The Password Notice Says Department Of War And The DoD Warning Keeps Its Words At 390
    [Tags]    spec:wp95-wording-menus
    Check Policies Wording    390    844

With Moves Left Out Accept Names The Planned Trips And Couldn't Plan Says They Stay Requests At 390
    [Tags]    spec:wp95-wording-menus    mock_only
    Require Mock Mode    ${PLAN_MOCK_REASON}
    Check Couldnt Plan Wording    390    844

The Site Itself Is This System With No Approval Status At 390
    [Tags]    spec:wp95-wording-menus
    [Documentation]    Live: skips when the account may not open System instances.
    Check System Instances This System    390    844

The Exercise Events Report Is In The Search Palette At 390
    [Tags]    spec:wp95-wording-menus
    [Documentation]    Live: skips when the account may not open Exercises.
    Check Exercise Report In Palette    390    844

Admin Users Lists The Accounts Not Used For 35 Days Or Never At 390
    [Tags]    spec:wp95-wording-menus
    [Documentation]    Live: skips when the account may not open Admin users.
    Check Users Not Used 35 Days    390    844

Admin Feedback Filters By The Days Items Were Sent At 390
    [Tags]    spec:wp95-wording-menus
    [Documentation]    Live: skips when the account may not open Admin feedback.
    Check Admin Feedback Sent Dates    390    844

# ==============================================================================
# layout-sweep.spec.ts (with layout-sweep.allowlist.ts as resources/testdata/layout_sweep.json)
# ==============================================================================
Layout Sweep Desktop 1440x900 Part 1 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    desktop    1

Layout Sweep Desktop 1440x900 Part 2 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    desktop    2

Layout Sweep Desktop 1440x900 Part 3 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    desktop    3

Layout Sweep Desktop 1440x900 Part 4 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    desktop    4

Layout Sweep Desktop 1440x900 Part 5 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    desktop    5

Layout Sweep Desktop 1440x900 Part 6 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    desktop    6

Layout Sweep Tablet 768x1024 Part 1 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    tablet    1

Layout Sweep Tablet 768x1024 Part 2 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    tablet    2

Layout Sweep Tablet 768x1024 Part 3 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    tablet    3

Layout Sweep Tablet 768x1024 Part 4 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    tablet    4

Layout Sweep Tablet 768x1024 Part 5 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    tablet    5

Layout Sweep Tablet 768x1024 Part 6 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    tablet    6

Layout Sweep Phone 390x844 Part 1 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    phone    1

Layout Sweep Phone 390x844 Part 2 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    phone    2

Layout Sweep Phone 390x844 Part 3 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    phone    3

Layout Sweep Phone 390x844 Part 4 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    phone    4

Layout Sweep Phone 390x844 Part 5 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    phone    5

Layout Sweep Phone 390x844 Part 6 Of 6
    [Tags]    spec:layout-sweep
    Sweep Layout    phone    6

Layout Sweep Monitor 1920x1080 Part 1 Of 2
    [Tags]    spec:layout-sweep
    Sweep Layout    monitor    1

Layout Sweep Monitor 1920x1080 Part 2 Of 2
    [Tags]    spec:layout-sweep
    Sweep Layout    monitor    2

Layout Sweep Monitor 2560 2560x1440 Part 1 Of 2
    [Tags]    spec:layout-sweep
    Sweep Layout    monitor-2560    1

Layout Sweep Monitor 2560 2560x1440 Part 2 Of 2
    [Tags]    spec:layout-sweep
    Sweep Layout    monitor-2560    2
