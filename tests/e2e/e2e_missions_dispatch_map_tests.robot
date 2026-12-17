*** Settings ***
Documentation     Phase 1 Critical E2E Suite — Plan Moves, Mission Flow, Mission Workspace, Dispatch Graduation, Driver Brief & Map (Desktop 1440x900).
...               Ported from Playwright critical specs:
...               - plan-moves.spec.ts
...               - mission-flow.spec.ts
...               - missions-workspace.spec.ts
...               - dispatch-graduate.spec.ts
...               - driver-brief.spec.ts
...               - map.spec.ts
...               WP-03 missions, dispatch, routes and tracking (E2E Test Port Tracker, tag wp-03):
...               - dispatch-log-drivers-override, mission-confirms, mission-forms-wp117, mission-page-polish,
...                 mission-status-chips, missions-active-vs-road, missions-created-by-me, missions-graduate,
...                 missions-new-why, trip-tickets-preview, wheres-my-truck-all-link, self-support
...               - distance-threat-tabs, network-routes, route-map-legend, route-planner-header-1272, threat-routing,
...                 tracks, plan-weather, plan-playback, plan-the-move, flight-schedule
...               - tracking, practice-convoys, route-chunk-boundary
...               WP-03 cases are not e2e_critical. On live they are read-only: forms and dialogs are opened, walked and
...               cancelled, and stopped before any button that saves (Pick today's route, View trip tickets, Save symbol
...               are writes too); specs that create, save, draw, hand over or switch the mock's roles run in mock mode only.
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Test Teardown     Run Keywords    Delete Created Records As Their Maker    AND    Close E2E Browser
Test Tags         e2e    e2e_critical    e2e_missions_dispatch

*** Variables ***
${MASTERLOG_REVIEW_ROLES}    ["MASTERLOGREVIEW"]
${DENIED_HEADING_JS}         /is not available to you|can't open this page|You need the .* role to/i

# WP-03
${LINKED_TRIP}               protected/route-planner?from=33.23%2C%20-117.41&to=32.7%2C%20-117.17
${DISPATCHER_ROLES}          ["GENERALUSER","DISPATCHER"]
${DISPATCHER_WATCH_ROLES}    ["GENERALUSER","DISPATCHER","WATCHOFFICER"]
${GENERAL_USER_ROLES}        ["GENERALUSER"]
${SYSTEM_SUPPORT_ROLES}      ["SystemSupportPersonnel"]
${CITATION_ROLES}            ["CITATIONMANAGER"]
${FF_OFFICER}                ["GENERALUSER","SQUADRONSCHEDULESOFFICER"]
${FF_VIEWER}                 ["GENERALUSER","SQUADRONVIEWER"]
${FF_OFFICER_FSSE}           ["GENERALUSER","SQUADRONSCHEDULESOFFICER","FSSE"]
@{NOT_MOVING_STATUSES}       10    230    240
@{MORE_FILTERS_TEXTBOXES}    Mission #    Convoy #    Mission commander    Assistant commander    MSR (main supply route)
...                          ASR (alternate supply route)    Destination    Report to    Requested by
${MISSION_WRITES}            /missions/\\d+
${HAS_MORE_ACTIONS_JS}       return [...document.querySelectorAll('main button')].some((b) => /^More actions for /.test(b.getAttribute('aria-label') || ''));
${HAS_ADD_TMRS_JS}           return /Add TMRs/.test(document.querySelector('main').innerText) && !!document.querySelector('main [role="combobox"]');
${HAS_EDIT_DETAILS_JS}       return [...document.querySelectorAll('main button')].some((b) => /Edit details/.test(b.textContent || b.getAttribute('aria-label') || ''));
${HAS_ADD_A_LOAD_JS}         return [...document.querySelectorAll('main button')].some((b) => (b.textContent || '').trim() === 'Add a load' || b.getAttribute('aria-label') === 'Add a load');
${HAS_CARGO_ON_LOAD_JS}      return [...document.querySelectorAll('main button')].some((b) => /^Cargo on load /.test(b.getAttribute('aria-label') || (b.textContent || '').trim()));
${HAS_NEXT_CHIPS_JS}         const c = document.querySelector('main [data-testid="mission-status-chips"]'); const l = c && c.querySelector('[aria-label="Can go next"]'); return !!l && l.querySelectorAll('li, [role="listitem"]').length > 0;
${HAS_ROUTE_KEY_JS}          return /Segment details and battlespaces/.test(document.querySelector('main').innerText) && /Segment \\d/.test(document.querySelector('main').innerText);
${HAS_ROUTE_MAP_ENDS_JS}     return !!document.querySelector('main [data-slot="gladm-map-surface"], main [data-slot="gladm-map-canvas"]');
${FF_MOCK_REASON}            Signs in as a schedules officer through the mock's role seed (gladm.mock.roles) and builds, adds, publishes and saves on the mock Flight Forge engine (writes).
${NETWORK_MOCK_REASON}       Needs the mock's seeded network "Pendleton supply" (Pendleton airfield, Miramar) and adds a stay-out area (a write).
${PLAYBACK_MOCK_REASON}      The plan playback preview is a dev and mock build page (/protected/dev/plan-playback) with a made-up practice plan.
${PLAN_MOVE_MOCK_REASON}     Needs the mock's practice Steel Atoll move plans (9101 to 9103) and its planMove read seed.
${CONVOYS_MOCK_REASON}       Loads, starts, stops and removes the practice convoys scenario (writes) as System Support through gladm.mock.extraRoles.
${CRASH_PROBE_MOCK_REASON}   The crash probe (MockCrashProbe) is in mock builds only.
${SELF_SUPPORT_MOCK_REASON}  Edits and submits a draft TMR (a write); the live site is read-only.
${THREAT_MOCK_REASON}        Needs the mock's High threat area "Coast road ambush site" across the coast road, and picks today's route (a write).
${TRACKS_MOCK_REASON}        Draws, saves and removes a track (writes) beside the mock's demo track ASR Gold.

*** Test Cases ***
# ==============================================================================
# Dual-mode navigation, route forwards, and map surface checks
# ==============================================================================
Dispatch Graduation Desktop Rail Links And Legacy Master Log Route Forwards Work
    [Documentation]    Port of dispatch-graduate.spec.ts (desktop): Transport flyout (classic) or Missions section tabs
    ...                (simplified) exposes Master Log, Trip tickets, Dispatch a mission, and Daily Master Log,
    ...                and legacy Master Log URLs forward cleanly to the new Dispatch pages.
    [Tags]             spec:dispatch-graduate
    Open E2E Desktop Browser    navigate_to=protected/today
    ${simplified}=    Is Simplified Navigation
    IF    ${simplified}
        Click Role Element    button    Missions    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
        Wait Until Element Is Visible    css:[data-slot="section-tabs"]    timeout=10s
        ${scope}=    Set Variable    [data-slot="section-tabs"]
    ELSE
        Open Desktop Rail Flyout    Transport
        Expand All Flyout Groups
        ${scope}=    Set Variable    [data-slot="nav-flyout"]
    END
    ${search_href}=    Get Role Element Attribute    link    /^(Search )?Master Log$/    href    within=${scope}
    Should Match Regexp    ${search_href}    /protected/dispatch/log$
    ${trips_href}=     Get Role Element Attribute    link    Trip tickets    href    within=${scope}
    Should Match Regexp    ${trips_href}    /protected/dispatch/trip-tickets$
    ${disp_href}=      Get Role Element Attribute    link    Dispatch a mission    href    within=${scope}
    Should Match Regexp    ${disp_href}    /protected/dispatch\\?open=mission$
    Click Role Element    link    Daily Master Log    exact=${True}    within=${scope}
    Wait For Url Pattern    /protected/dispatch$
    Verify Role Element Visible    heading    Daily Master Log    level=1    within=main

    # Legacy Master Log bookmark forwards
    Verify Forward Route And Heading    protected/masterLog                                        /protected/dispatch$                                         Daily Master Log
    Verify Forward Route And Heading    protected/masterLog/search                                 /protected/dispatch/log$                                     Master log
    Verify Forward Route And Heading    protected/masterLog/history                                /protected/dispatch/log\\?tab=history$                       Master log
    Verify Forward Route And Heading    protected/masterLog/trips                                  /protected/dispatch/trip-tickets$                            Trip tickets
    Verify Forward Route And Heading    protected/transportation/reports/masterLogReviewReport     /protected/dispatch/log\\?tab=review$                        Master log

Operations Map Renders Non-Collapsed MapLibre Canvas Surface
    [Documentation]    Dual-mode regression check inspired by map.spec.ts: verifies the MapLibre
    ...                map surface on /protected/map does not collapse to 0px and renders an active canvas.
    [Tags]             spec:map
    Open E2E Desktop Browser    navigate_to=protected/map
    ${box}=    Verify Map Canvas Rendered    min_width=200    min_height=100    timeout=30
    Log    Map surface rendered at ${box}[width]x${box}[height] (canvas ${box}[canvasW]x${box}[canvasH])

# ==============================================================================
# plan-moves.spec.ts (Mock-only: deterministic TMR 6001, 6003, 6016 & planner)
# ==============================================================================
Plan Moves Ticks TMRs Plans Reads Plan Accepts And Creates Missions
    [Documentation]    Port of plan-moves.spec.ts (desktop 1440): ticks TMRs 0001 and 0003 on Requests,
    ...                opens Plan moves, runs planner, verifies summary/trips/WCAG, accepts plan, and checks 2 missions created.
    [Tags]             mock_only    spec:plan-moves
    Require Mock Mode    Runs the planner and accepts the plan, which creates missions (a write), on the mock's TMRs 0001 and 0003.
    Open E2E Desktop Browser    reduced_motion=${True}    navigate_to=protected/requests?bin=all
    Verify Role Element Visible    checkbox    /^Select T\\d{6}-0001$/
    ${plan_btns}=    Count Role Elements    button    Plan these moves
    Should Be Equal As Integers    ${plan_btns}    0

    Click Role Element    checkbox    /^Select T\\d{6}-0001$/
    Click Role Element    checkbox    /^Select T\\d{6}-0003$/
    Click Role Element    link    Plan these moves

    # Step 1: Choose
    Verify Role Element Visible    heading    Plan moves    level=1
    ${moves_list}=       Wait For Role Element    list    Moves in the plan
    ${moves_count}=      Count Role Elements    listitem    within=${moves_list}
    Should Be Equal As Integers    ${moves_count}    2
    ${veh_list}=         Wait For Role Element    list    Vehicles in the plan
    ${veh_count}=        Count Role Elements    listitem    within=${veh_list}
    Should Be Equal As Integers    ${veh_count}    5
    Run Accessibility Audit
    Click Role Element    button    Plan    exact=${True}

    # Step 2 & 3: Your plan
    Verify Role Element Visible    heading    Your plan    level=1    timeout=25
    Verify Element Contains Text    [data-slot="plan-summary"]    2 of 2 moves planned · 2 vehicles · 4 drivers
    ${trip_count}=    Execute Javascript    return document.querySelectorAll('[data-slot="plan-trip"]').length;
    Should Be Equal As Integers    ${trip_count}    2
    Verify Role Element Visible    button    Download planner inputs
    Run Accessibility Audit

    # Accept plan
    Click Role Element    button    Accept plan
    Verify Role Element Visible    alertdialog    Accept this plan?
    Verify Element Contains Text    [role="alertdialog"]    This creates 2 missions
    Click Role Element    button    Create 2 missions    within=[role="alertdialog"]
    Verify Element Contains Text    body    2 missions created. Crews and loads are on them.
    ${created_list}=    Wait For Role Element    list    Missions created
    ${created_links}=   Count Role Elements    link    within=${created_list}
    Should Be Equal As Integers    ${created_links}    2

Plan Moves Select All Shown Discards With Maker Info Reuses Ready Plan Adds Move And Explains Unplanned
    [Documentation]    Port of remaining desktop cases in plan-moves.spec.ts:
    ...                (1) Select all shown & Clear; (2) Discard confirms maker & unit + Recent plans;
    ...                (3) Plan made earlier banner & duplicate-plan dialog; (4) Acknowledged TMR 6016;
    ...                (5) Add a move combobox (#1356); (6) This week's moves Couldn't plan reason & fix link.
    [Tags]             mock_only    spec:plan-moves
    Require Mock Mode    Saves and discards plans (writes) and checks the mock's TMRs 6001/6016, plan makers and unplanned-move fixtures.
    Open E2E Desktop Browser    reduced_motion=${True}    navigate_to=protected/requests?type=TMR&bin=all
    Verify Role Element Visible    checkbox    /^Select T\\d{6}-0001$/
    ${shown}=    Count Role Elements    checkbox    /^Select T\\d{6}-\\d{4}$/
    Click Role Element    checkbox    Select all shown (${shown})
    Verify Role Element Visible    button    Clear (${shown})
    Verify Role Element Visible    checkbox    /^Select T\\d{6}-0001$/    checked=${True}
    Click Role Element    checkbox    Select all shown (${shown})
    Verify Role Element Visible    checkbox    /^Select T\\d{6}-0001$/    checked=${False}

    # Acknowledged TMR 6016 can be planned
    Click Role Element    checkbox    /^Select T\\d{6}-0016$/
    ${plan_href}=    Get Role Element Attribute    link    Plan these moves    href
    Should Match Regexp    ${plan_href}    /protected/plans/new\\?requests=(%22)?6016(%22)?$

    # Discard confirms maker & unit, then Recent plans shows Alvarez
    Goto E2E App    protected/plans/new?requests=6001
    Click Role Element    button    Plan    exact=${True}
    Verify Role Element Visible    heading    Your plan    level=1    timeout=25
    Verify Element Contains Text    [data-slot="plan-made-by"]    Made by Sgt Alex Mock for CLB-1
    Click Role Element    button    Discard
    Verify Role Element Visible    alertdialog    Discard this plan?
    Verify Element Contains Text    [role="alertdialog"]    Made by Sgt Alex Mock for CLB-1.
    Verify Element Contains Text    [role="alertdialog"]    It leaves Recent plans for everyone in CLB-1.
    Run Accessibility Audit
    Click Role Element    button    Discard    within=[role="alertdialog"]
    Wait For Url Pattern    /protected/requests

    Goto E2E App    protected/plans/
    ${recent}=    Wait For Role Element    list    Recent plans
    Verify Element Contains Text    main    Made by SSgt Alvarez for CLB-1
    Verify Element Contains Text    main    only the plan's own unit or the person who made it can discard it

    # Add a move combobox (#1356)
    Goto E2E App    protected/plans/new?requests=6001
    Fill Role Element    combobox    Add a move    -0003
    Click Role Element    option    /-0003/
    ${moves_list}=    Wait For Role Element    list    Moves in the plan
    ${moves_after}=   Count Role Elements    listitem    within=${moves_list}
    Should Be Equal As Integers    ${moves_after}    2
    Fill Role Element    combobox    Add a move    no such move
    Verify Element Contains Text    main    No open TMR your unit supports matches. Only TMRs that can be planned now (not on a mission) are listed.
    Verify No Horizontal Overflow

    # This week's moves: Couldn't plan leads with reason and licences fix link
    Goto E2E App    protected/plans/new?week=1
    Click Role Element    button    Plan    exact=${True}
    Verify Role Element Visible    heading    Your plan    level=1    timeout=25
    ${unplanned}=    Wait For Role Element    region    Couldn't plan (1)
    Verify Element Contains Text    main    No driver licensed to carry ammunition (HAZMAT)
    ${fix_href}=    Get Role Element Attribute    link    /^Add a licensed driver for /    href    within=${unplanned}
    Should Match Regexp    ${fix_href}    /protected/records/licences$

Plan Moves Recent Plans Says No Trips Planned For A Plan That Made No Trips
    [Documentation]    plan-moves.spec.ts (dev fb #23, Dec 2026): a plan that made no trips says No trips planned on
    ...                Recent plans, not Ready to accept. Mock 6004 is the move no driver may carry; a re-plan with -0003
    ...                makes a plan with one trip (and reads the list again: the mocks send no live "plan is done").
    [Tags]             mock_only    spec:plan-moves    wp-17
    Require Mock Mode    Runs the planner (the MIP solver, which the local stack lacks) and saves plans (writes) for the mock's TMR 6004.
    Open E2E Desktop Browser    reduced_motion=${True}    navigate_to=protected/plans/new?requests=6004
    Click Role Element    button    Plan    exact=${True}
    Verify Role Element Visible    heading    Your plan    level=1    timeout=25
    Verify Element Contains Text    main    (?m)^No trips could be planned\.    is_regex=${True}
    ${id}=    Execute Javascript    return location.pathname.split('/').pop();

    Click Role Element    link    Change and re-plan
    Verify Role Element Visible    heading    Plan moves    level=1
    Fill Role Element    combobox    Add a move    -0003
    Click Role Element    option    /-0003/
    Click Role Element    button    Plan    exact=${True}
    Verify Role Element Visible    heading    Your plan    level=1    timeout=25
    Wait Until Keyword Succeeds    25s    500ms    Css Count Should Be    [data-slot="plan-trip"]    1

    Click Role Element    link    Recent plans    index=0
    ${recent}=    Wait For Role Element    list    Recent plans
    ${row}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('li')].find((li) => [...li.querySelectorAll('a')].some((a) => a.textContent.trim() === arguments[1])) || null;
    ...    ARGUMENTS    ${recent}    Plan ${id}
    Should Not Be Equal    ${row}    ${None}    Recent plans has no row for Plan ${id}.
    Element Should Contain    ${row}    No trips planned
    Element Should Not Contain    ${row}    Ready to accept
    Run Accessibility Audit

# ==============================================================================
# mission-flow.spec.ts (Mock-only: end-to-end 1-truck mission from TMR 6003)
# ==============================================================================
Mission Flow Creates One-Truck Mission Assigns Crew Approves Plans Route And Opens Dispatch
    [Documentation]    Port of mission-flow.spec.ts (desktop 1440): creates mission from TMR 6003,
    ...                adds fitting truck, assigns driver & A-driver, sends for approval, approves,
    ...                plans route via route-planner, verifies Planned route tab, and opens dispatch board.
    [Tags]             mock_only    spec:mission-flow
    Check Mission Flow Creates One-Truck Mission Assigns Crew Approves Plans Route And Opens Dispatch    1440    900

Mission Flow Creates One-Truck Mission Assigns Crew Approves Plans Route And Opens Dispatch At 390x844
    [Tags]             spec:mission-flow    mock_only
    Check Mission Flow Creates One-Truck Mission Assigns Crew Approves Plans Route And Opens Dispatch    390    844

Mission Flow Creates One-Truck Mission Assigns Crew Approves Plans Route And Opens Dispatch At 768x900
    [Tags]             spec:mission-flow    mock_only
    Check Mission Flow Creates One-Truck Mission Assigns Crew Approves Plans Route And Opens Dispatch    768    900

# ==============================================================================
# missions-workspace.spec.ts (mock: M-1001 7001, Canceled 7009, M-1004 7004; live: first mission)
# ==============================================================================
Mission Workspace Shows Every Tab Section Legacy Forwards Canceled State And Unaddable TMR Explanation
    [Documentation]    Port of missions-workspace.spec.ts:
    ...                (1) Mission 7001 (M-1001) renders header facts & every tab section without "Couldn't load";
    ...                (2) Legacy missionDetails / createmultipleloads / massdriverassignments URLs forward cleanly;
    ...                (3) Canceled mission 7009 stops at Canceled with date and no dispatch link;
    ...                (4) Mission 7004 Add TMRs disables T261014-0105 with explanation + Open it link to 6015.
    ...                Live mode opens the first mission the mission list shows and checks its header, every tab
    ...                without "Couldn't load", and the legacy forwards for that id; parts (3) and (4) need the mock's
    ...                Canceled mission 7009 and M-1004/T261014-0105 fixtures, so they run in mock mode only.
    [Tags]             spec:missions-workspace
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Check Fixture Mission Workspace
    ELSE
        Check First Live Mission Workspace
    END

# ==============================================================================
# dispatch-graduate.spec.ts (Mock-only: board parity, fuel-in 8009, Review undo)
# ==============================================================================
Dispatch Board Parity Dispatches Out Steps Days Handles Fuel-In And Master Log Review Undo
    [Documentation]    Port of mock-data tests in dispatch-graduate.spec.ts (desktop 1440):
    ...                (1) Mission dispatch bookmark M-1006; (2) Lanes, count badges, dispatch out, day menu, prev day;
    ...                (3) Trip 8009 fuel-in Use it (75%) -> 1/2 tank -> Dispatch in;
    ...                (4) Master log Review tab (with MASTERLOGREVIEW role): still-out guard, Undo review, Mark reviewed.
    [Tags]             mock_only    spec:dispatch-graduate
    Require Mock Mode    Dispatches loads out and in and marks/undoes master log reviews (writes), and needs the mock's MASTERLOGREVIEW role seed, M-1006 and trip 8009.
    # 1. Mission dispatch bookmark opens modal on M-1006
    Open E2E Desktop Browser    extra_roles=${MASTERLOG_REVIEW_ROLES}    navigate_to=protected/masterLog/missionDispatch?mission=M-1006
    Wait For Url Pattern    /protected/dispatch\\?mission=M-1006$
    Verify Role Element Visible    dialog    Dispatch a mission
    ${m_val}=    Get Role Element Attribute    combobox    Mission    value    exact=${True}    within=[role="dialog"]
    Should Be Equal    ${m_val}    M-1006
    Verify Role Element Visible    group    Loads to send out    within=[role="dialog"]

    # 2. Board parity: lanes, log type count badges, dispatch out, This day menu, previous day
    Goto E2E App    protected/dispatch
    Verify Role Element Visible    radio    /^Garrison Tactical/    checked=${True}    within=main
    Verify Role Element Visible    region    /^Planned/    within=main
    Verify Role Element Visible    region    /^Dispatched out/    within=main
    Verify Role Element Visible    region    /^Dispatched in/    within=main
    Wait Until Element Is Visible    css:[data-slot="type-count"]    timeout=15s

    ${planned}=    Wait For Role Element    region    /^Planned/    within=main
    ${first_card}=    Wait For Role Element    article    ${NONE}    within=${planned}    index=0
    Click Role Element    checkbox    ${NONE}    within=${first_card}
    Click Role Element    button    Dispatch out    within=main
    Verify Role Element Visible    dialog    Dispatch out
    Verify Role Element Visible    combobox    Mission status once out    within=[role="dialog"]
    Click Role Element    button    /^Dispatch (1 )?out$/    within=[role="dialog"]
    Verify Role Element Hidden    dialog    Dispatch out

    Click Role Element    button    This day    within=main
    Verify Role Element Visible    menuitem    Export to Excel
    Verify Role Element Visible    menuitem    Print
    Click Role Element    menuitem    Review this week's logs
    Wait For Url Pattern    /protected/dispatch/log\\?tab=review&runit=\\d+&rfrom=[\\d-]+&rto=[\\d-]+$
    Verify Role Element Visible    tab    Review    selected=${True}    within=main

    # 3. Fuel level on trip 8009
    Goto E2E App    protected/dispatch/8009
    ${form}=    Wait For Role Element    form    Dispatch in
    Verify Element Contains Text    main    Last reading: 3/4 tank at dispatch out
    Click Role Element    button    /^Use it/    within=${form}
    ${pct}=    Get Role Element Attribute    textbox    Percent of tank, fuel in    value    within=${form}
    Should Be Equal    ${pct}    75
    Click Role Element    radio    1/2 tank    within=${form}
    Fill Role Element    textbox    /^Odometer in/    44250    within=${form}
    Fill Role Element    textbox    /^Fuel used/    3    within=${form}
    Fill Role Element    textbox    /^Oil used/    0    within=${form}
    Fill Role Element    textbox    /^Cargo weight/    0    within=${form}
    Click Role Element    button    Dispatch in    within=${form}
    Click Role Element    button    Dispatch in    within=[role="alertdialog"]
    Verify Element Contains Text    main    1/2 tank (
    Verify Element Contains Text    main    3/4 tank (

    # 4. Master log Review tab: still-out guard, undo review, mark reviewed with reason
    Goto E2E App    protected/dispatch/log?tab=review&rstatus=waiting
    Verify Element Contains Text    main    Review when all are back in \\(\\d+ (is|are) still out\\)    is_regex=${True}
    ${mark_btns}=    Count Role Elements    button    /^Mark reviewed:/    within=main
    Should Be Equal As Integers    ${mark_btns}    0

    ${show_select}=    Wait For Role Element    combobox    Show    within=main
    Select From List By Label    ${show_select}    Reviewed
    ${undo_label}=    Get Role Element Attribute    button    /^Undo the review of/    aria-label    within=main
    ${what}=          Evaluate    $undo_label.replace('Undo the review of ', '', 1)
    Click Role Element    button    /^Undo the review of/    within=main
    Fill Role Element    textbox    /Reason/    Mileage on trip 2 is wrong    within=[role="alertdialog"]
    Click Role Element    button    Undo review    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog
    Verify Element Contains Text    [data-sonner-toast]    Review of ${what} undone.
    Dismiss Sonner Notifications

    ${show_select}=    Wait For Role Element    combobox    Show    within=main
    Select From List By Label    ${show_select}    Waiting for review
    Click Role Element    button    Mark reviewed: ${what}    within=main
    Verify Element Contains Text    [role="alertdialog"]    → Reviewed by you
    ${mr_disabled}=    Get Role Element Attribute    button    Mark reviewed    disabled    within=[role="alertdialog"]
    Should Not Be Equal    ${mr_disabled}    ${NONE}
    Fill Role Element    textbox    /Reason/    Checked against the trip tickets    within=[role="alertdialog"]
    Click Role Element    button    Mark reviewed    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog

# ==============================================================================
# driver-brief.spec.ts (Mock-only: GET /me/trips & driver tour)
# ==============================================================================
Driver Brief Shows Next Trip Licenses Trip Lifecycle Buttons And Driver Tour
    [Documentation]    Port of driver-brief.spec.ts (desktop 1440):
    ...                (1) Driver brief shows Camp Wilson trip, 3 licenses, 44px controls, WCAG clean;
    ...                (2) Rolling -> Undo Rolling -> Rolling (52000) -> Arrived -> Back in (52030, 1/2 tank) -> Parked here;
    ...                (3) Driver first-hour tour walks all 7 driver stops and records tour='driver'.
    [Tags]             mock_only    spec:driver-brief
    Require Mock Mode    Needs the mock's driver job seed (gladm.today.job) and next-trip fixture, and presses Rolling/Arrived/Back in/Parked here (writes).
    Open E2E Desktop Browser    navigate_to=protected/today?job=driver
    Set Browser Geolocation    33.3    -117.35
    Verify Role Element Visible    heading    /Your next trip is below\\./    level=1
    Verify Element Contains Text    [data-slot="driver-next-trip"]    Camp Wilson, LSA 2
    Verify Element Contains Text    [data-slot="driver-next-trip"]    SSgt Diaz, dispatch window, Bldg 2201
    Verify Element Contains Text    [data-slot="driver-next-trip"]    You drive; LCpl Ana Ruiz is your A-driver.
    ${loc_links}=    Count Role Elements    link    Report my location
    Should Be Equal As Integers    ${loc_links}    1
    ${lic_list}=     Wait For Role Element    list    Your licenses
    ${lic_count}=    Count Role Elements    listitem    within=${lic_list}
    Should Be Equal As Integers    ${lic_count}    3
    Verify Element Contains Text    main    1 license has ended.
    Verify No Horizontal Overflow
    Run Accessibility Audit

    # Trip buttons: Rolling -> Undo -> Rolling w/ odometer -> Arrived -> Back in -> Parked here
    Click Role Element    button    Rolling    within=[data-slot="driver-next-trip"]
    Verify Role Element Visible    button    Arrived    within=[data-slot="driver-next-trip"]
    Verify Element Contains Text    [data-slot="driver-next-trip"]    On the road
    Verify Element Contains Text    [data-slot="driver-next-trip"]    Tapped by mistake? Undo works for 15 minutes.
    Click Role Element    button    Undo Rolling    within=[data-slot="driver-next-trip"]
    Verify Role Element Visible    button    Rolling    within=[data-slot="driver-next-trip"]

    Fill Role Element    textbox    Odometer out (optional)    52000    within=[data-slot="driver-next-trip"]
    Click Role Element    button    Rolling    within=[data-slot="driver-next-trip"]
    Verify Element Contains Text    [data-slot="driver-next-trip"]    Odometer out 52,000.

    Click Role Element    button    Arrived    within=[data-slot="driver-next-trip"]
    Verify Role Element Visible    button    Undo Arrived    within=[data-slot="driver-next-trip"]
    Fill Role Element    textbox    Odometer in (optional)    52030    within=[data-slot="driver-next-trip"]
    Click Role Element    radio    1/2 tank    within=[data-slot="driver-next-trip"]
    Click Role Element    button    Back in    within=[data-slot="driver-next-trip"]

    Verify Element Contains Text    [data-slot="driver-back-in"]    You are back in. Now say where you left the vehicle.
    Verify Element Contains Text    [data-slot="driver-back-in"]    Odometer out 52,000, in 52,030 (30 miles). Fuel in: 1/2 tank.
    Verify Element Contains Text    [data-slot="driver-next-trip"]    M-26-0034
    Click Element    css:[data-slot="driver-back-in"] [data-slot="driver-parked-here"]
    Verify Element Contains Text    body    Parked. The map shows

    # Driver first-hour tour (7 stops)
    Close E2E Browser
    Open E2E Desktop Browser    first_hour_tour_offered=${False}    today_job=driver    fixed_map_tiles=${True}    navigate_to=protected/today
    Verify Role Element Visible    dialog    New to GLADM?
    Click Role Element    button    Take the tour    within=[role="dialog"]
    @{driver_stops}=    Create List    sign-in    my-trip    check-in    map    my-licences    notifications    help
    FOR    ${index}    ${stop_id}    IN ENUMERATE    @{driver_stops}
        Wait Until Element Is Visible    css:[data-slot="tour-card"][data-tour-step="${stop_id}"]    timeout=15s
        Wait Until Element Is Visible    css:[data-slot="tour-ring"]    timeout=15s
        Verify No Horizontal Overflow
        IF    ${index} < 6
            Click Role Element    button    Next    within=[data-slot="tour-card"]
        ELSE
            Click Role Element    button    Finish    within=[data-slot="tour-card"]
        END
    END
    Wait Until Element Is Not Visible    css:[data-slot="tour-card"]    timeout=10s
    ${saved}=    Get LocalStorage Item    ${FIRST_HOUR_TOUR_KEY}
    Should Contain    ${saved}    "tour":"driver"
    Should Contain    ${saved}    "status":"finished"

# ==============================================================================
# map.spec.ts (mock: TMR 6002; live: first TMR) Route & dates tab map surface + Pickup marker
# ==============================================================================
Route Map On TMR 6002 Draws Non-Collapsed Map Surface And Pickup Marker
    [Documentation]    Port of map.spec.ts (desktop 1440): opens TMR 6002 Route & dates tab,
    ...                verifies MapLibre surface height > 100px with rendered WebGL canvas and visible Pickup marker.
    ...                Live mode opens the Route & dates tab of the first TMR the Requests list shows.
    [Tags]             spec:map
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    fixed_map_tiles=${True}    navigate_to=protected/requests/6002?tab=route
    ELSE
        Open E2E Desktop Browser
        ${request_id}=    First Live Row Id    protected/requests?type=TMR&bin=all    main a[data-request-link], main a[href*="/protected/requests/"]
        ...    /protected/requests/    Requests list (TMRs)
        Goto E2E App    protected/requests/${request_id}?tab=route
    END
    ${box}=    Verify Map Canvas Rendered    min_width=200    min_height=100    timeout=30    surface_selector=[data-slot="gladm-map-surface"]
    Should Be True    ${box}[height] > 100
    IF    ${is_mock}
        Verify Role Element Visible    button    /^Pickup/
    ELSE
        ${has_pickup}=    Run Keyword And Return Status    Verify Role Element Visible    button    /^Pickup/    timeout=10
        IF    not ${has_pickup}
            Skip    The map drew, but the first live TMR (${request_id}) has no pickup grid the map can place, so there is no Pickup marker to check.
        END
    END

Legacy Unit Override Opens Waiting Reviews
    [Tags]    spec:dispatch-graduate
    Legacy Dispatch Bookmark Opens Expected Page    protected/admin/system/unitMasterLogOverride    /protected/dispatch/log[?]tab=review&rstatus=waiting&rbelow=true$    Master log

Legacy Trip Detail Opens The Trip Page
    [Documentation]    Mock mode uses trip 8001; live mode uses the first entry the Master log search page lists.
    [Tags]    spec:dispatch-graduate
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Legacy Dispatch Bookmark Opens Expected Page    protected/masterLog/masterLogDetails/8001    /protected/dispatch/8001$    /^Trip [0-9]+ · USMC/
    ELSE
        Open E2E Desktop Browser
        ${entry_id}=    First Live Row Id    protected/dispatch/log    main a[href*="/protected/dispatch/"]    /protected/dispatch/    Master log
        Verify Forward Route And Heading    protected/masterLog/masterLogDetails/${entry_id}    /protected/dispatch/${entry_id}$    /^(Trip [0-9]+|No trip number)/
    END

Legacy Master Log Preserves Selected Unit
    [Documentation]    Mock mode uses unit 4 (GDC); live mode uses a unit id from the Daily Master Log's Unit picker.
    [Tags]    spec:dispatch-graduate
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Legacy Dispatch Bookmark Opens Expected Page    protected/masterLog?unitId=4&unitName=GDC    /protected/dispatch[?]unit=4$    Daily Master Log
    ELSE
        Open E2E Desktop Browser
        Goto Live Page Or Skip    protected/dispatch    The Daily Master Log
        ${has_units}=    Run Keyword And Return Status    Wait For Role Element    combobox    Unit    exact=${True}    within=main    timeout=15
        IF    not ${has_units}
            Skip    The live account's Daily Master Log has no Unit picker (one unit only), so there is no unit id to carry over.
        END
        ${picker}=    Wait For Role Element    combobox    Unit    exact=${True}    within=main
        ${unit_id}=    Execute Javascript
        ...    return Array.from(arguments[0].options).map(o => o.value).find(v => /^[0-9]+$/.test(v)) || '';
        ...    ARGUMENTS    ${picker}
        IF    $unit_id == ''
            Skip    The live Unit picker lists no unit ids.
        END
        Verify Forward Route And Heading    protected/masterLog?unitId=${unit_id}    /protected/dispatch[?]unit=${unit_id}$    Daily Master Log
    END

Phone Log Type Labels Stay Inside Their Tabs
    [Tags]    spec:dispatch-graduate
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    width=390    height=844    navigate_to=protected/dispatch
    IF    not ${is_mock}
        Wait Until Keyword Succeeds    20s    250ms    Page Heading Or Denial Should Be Shown
        Skip If Access Denied    The Daily Master Log
        ${no_unit}=    Run Keyword And Return Status    Wait Until Page Contains    Your account has no unit    timeout=3s
        IF    ${no_unit}
            Skip    The live account has no unit, so the Daily Master Log shows no log types.
        END
    END
    ${group}=    Wait For Role Element    radiogroup    Log type    within=main
    Verify Role Element Visible    radio    within=${group}
    ${overflow}=    Execute Javascript
    ...    return Array.from(arguments[0].querySelectorAll('[role="radio"]')).filter(el => Array.from(el.querySelectorAll('span')).some(s => s.getBoundingClientRect().right > el.getBoundingClientRect().right + 1)).map(el => el.textContent);
    ...    ARGUMENTS    ${group}
    Should Be Empty    ${overflow}

# ==============================================================================
# WP-03 Missions, dispatch, routes and tracking (E2E Test Port Tracker)
# Each case: wp-03, spec:<name>, and not e2e_critical (the suite's tag for the critical ports above).
# ==============================================================================
# dispatch-log-drivers-override.spec.ts
# ==============================================================================
A TCPT-Only Dispatcher's Brief Has Leaving Today And No Watch Log
    [Documentation]    #685.
    [Tags]    wp-03    -e2e_critical    spec:dispatch-log-drivers-override
    Require Mock Or Local    Signs in as a TCPT-only dispatcher (the mock's role seed; local: demo.dispatcher, General user and Dispatcher); the live account's roles are its own.
    Check Dispatcher Brief Watch Log    ${DISPATCHER_ROLES}    ${False}    local_user=demo.dispatcher

With The Watch Floor The Dispatcher Brief Keeps Its Watch Log
    [Documentation]    #685.
    [Tags]    wp-03    -e2e_critical    spec:dispatch-log-drivers-override    mock_only
    Require Mock Mode    Signs in as a dispatcher with the Watch floor through the mock's role seed (gladm.mock.roles).
    Check Dispatcher Brief Watch Log    ${DISPATCHER_WATCH_ROLES}    ${True}

The Master Log Search Shows The A-Driver Beside The Driver
    [Documentation]    #690. Live: the Master log as it opens; skips when no entry on it has an A-driver.
    [Tags]    wp-03    -e2e_critical    spec:dispatch-log-drivers-override
    Check Master Log Search Shows The A-Driver

The Trip Page Shows An A-Driver Picked On The Load After Approval
    [Documentation]    #690. Mock: trip 8004. Live: the first trip the Master log lists; skips when it has no A-driver fact.
    [Tags]    wp-03    -e2e_critical    spec:dispatch-log-drivers-override
    Check Trip Page Shows The A-Driver

Master Log Override Says So And Clear Goes Back To The Plain Review
    [Documentation]    #693. Live: skips when the account cannot open the Master log review.
    [Tags]    wp-03    -e2e_critical    spec:dispatch-log-drivers-override
    Check Master Log Override Line Clears

# ==============================================================================
# distance-threat-tabs.spec.ts (desktop Chromium)
# ==============================================================================
Distance Keeps The Trip Across Threats And The Route Choice Goes Round A New Threat Area
    [Tags]    wp-03    -e2e_critical    spec:distance-threat-tabs    mock_only
    Require Mock Mode    Saves two threat areas (server-side writes) beside the mock's coast-road threat area and checks the mock's area counts.
    Check Distance Keeps The Trip Across Threats

Distance Map Clicks Move Nothing Until Pick On Map Is Pressed
    [Documentation]    #48 #94. Live: the same linked trip; skips when the live route planner gives it no answer.
    [Tags]    wp-03    -e2e_critical    spec:distance-threat-tabs
    Check Distance Map Clicks And Pick On Map

Distance Pick On Map Does Not Move Or Remake The Map
    [Documentation]    #779.
    [Tags]    wp-03    -e2e_critical    spec:distance-threat-tabs
    Check Pick On Map Keeps The Map

Distance New Route Clears From And To And Keeps The Map View At 1440
    [Documentation]    distance-threat-tabs.spec.ts (#1446, Dec 2026): after a trip, New route empties From, To and the
    ...                answer and leaves the map where the user put it; Run and New route are wholly in view. Read-only (the
    ...                trip is only answered). Live and local: skip when the route planner gives the linked trip no answer.
    [Tags]    wp-17    spec:distance-threat-tabs
    Check Distance New Route Keeps The Map    1440    900

Distance New Route Clears From And To And Keeps The Map View At 768
    [Documentation]    distance-threat-tabs.spec.ts (#1446, Dec 2026): after a trip, New route empties From, To and the
    ...                answer and leaves the map where the user put it; Run and New route are wholly in view. Read-only (the
    ...                trip is only answered). Live and local: skip when the route planner gives the linked trip no answer.
    [Tags]    wp-17    spec:distance-threat-tabs
    Check Distance New Route Keeps The Map    768    1024

Distance New Route Clears From And To And Keeps The Map View At 390
    [Documentation]    distance-threat-tabs.spec.ts (#1446, Dec 2026): after a trip, New route empties From, To and the
    ...                answer and leaves the map where the user put it; Run and New route are wholly in view. Read-only (the
    ...                trip is only answered). Live and local: skip when the route planner gives the linked trip no answer.
    [Tags]    wp-17    spec:distance-threat-tabs
    Check Distance New Route Keeps The Map    390    844

Distance Places Reorder By Dragging Their Letter Or With The Arrow Keys And Rows Ring Their Pins
    [Documentation]    #782 #792.
    [Tags]    wp-03    -e2e_critical    spec:distance-threat-tabs
    Check Distance Places Reorder

Distance Linked Trip Keeps From To And Run In View With A Readable Map Credit At 1440
    [Tags]    wp-03    -e2e_critical    spec:distance-threat-tabs
    Check Linked Trip Form In View    1440    900

Distance Linked Trip Keeps From To And Run In View With A Readable Map Credit At 390
    [Documentation]    The spec's mobile WebKit run (iPhone 14 viewport), here Chromium with touch.
    [Tags]    wp-03    -e2e_critical    spec:distance-threat-tabs
    Check Linked Trip Form In View    390    664

Distance On A Phone On Its Side Keeps From To And Run In View And Hides The Panel At 844
    [Tags]    wp-03    -e2e_critical    spec:distance-threat-tabs
    Check Distance Phone On Its Side

# ==============================================================================
# flight-schedule.spec.ts (mock: Flight Forge's practice squadron and mock engine)
# ==============================================================================
A Schedules Officer Builds The Week Reads What Could Not Fly And Publishes At 1440
    [Tags]    wp-03    -e2e_critical    spec:flight-schedule    mock_only
    Require Mock Mode    ${FF_MOCK_REASON}
    Check Flight Schedule Build And Publish    1440    900

A Schedules Officer Builds The Week Reads What Could Not Fly And Publishes At 390
    [Tags]    wp-03    -e2e_critical    spec:flight-schedule    mock_only
    Require Mock Mode    ${FF_MOCK_REASON}
    Check Flight Schedule Build And Publish    390    844

Sorties Fill From The Mission Type And A New Week Starts From Last Week At 1440
    [Tags]    wp-03    -e2e_critical    spec:flight-schedule    mock_only
    Require Mock Mode    ${FF_MOCK_REASON}
    Check Flight Schedule Sorties Aircrew And Aircraft    1440    900

Sorties Fill From The Mission Type And A New Week Starts From Last Week At 390
    [Tags]    wp-03    -e2e_critical    spec:flight-schedule    mock_only
    Require Mock Mode    ${FF_MOCK_REASON}
    Check Flight Schedule Sorties Aircrew And Aircraft    390    844

Saved Flight Schedules Compare And Print At 1440
    [Tags]    wp-03    -e2e_critical    spec:flight-schedule    mock_only
    Require Mock Mode    ${FF_MOCK_REASON}
    Check Saved Flight Schedules Compare And Print    1440    900

Saved Flight Schedules Compare And Print At 390
    [Tags]    wp-03    -e2e_critical    spec:flight-schedule    mock_only
    Require Mock Mode    ${FF_MOCK_REASON}
    Check Saved Flight Schedules Compare And Print    390    844

A Squadron Viewer Reads The Week But Cannot Build Or Add
    [Tags]    wp-03    -e2e_critical    spec:flight-schedule    mock_only
    Require Mock Mode    Signs in as a squadron viewer through the mock's role seed (gladm.mock.roles).
    Check Flight Schedule Viewer Reads Only

With The Flight Schedule App Off There Is No Tile And No Page
    [Tags]    wp-03    -e2e_critical    spec:flight-schedule    mock_only
    Require Mock Mode    Turns the app off with the mock's site seed (gladm.mock.flightForge.site) and signs in through gladm.mock.roles.
    Check Flight Schedule App Off

# ==============================================================================
# mission-confirms.spec.ts
# ==============================================================================
Send For Approval Confirms In The Primary Color Not Red At 1440
    [Documentation]    #642, #1275.
    [Tags]    wp-03    -e2e_critical    spec:mission-confirms
    Require Mock Or Local    Creates a mission from a TMR and adds and crews a load (writes); the live site is read-only.
    Check Send For Approval Confirm Color    1440    900

Send For Approval Confirms In The Primary Color Not Red At 390
    [Tags]    wp-03    -e2e_critical    spec:mission-confirms
    Require Mock Or Local    Creates a mission from a TMR and adds and crews a load (writes); the live site is read-only.
    Check Send For Approval Confirm Color    390    844

Override Status Lists The Statuses By Stage A To Z At 1440
    [Documentation]    #636. Live: the first mission whose menu offers Override status…; the dialog is only read and
    ...                cancelled. Skips when the account's menus have no Override status… (System Support only).
    [Tags]    wp-03    -e2e_critical    spec:mission-confirms
    Check Override Status Groups    1440    900

Override Status Lists The Statuses By Stage A To Z At 390
    [Tags]    wp-03    -e2e_critical    spec:mission-confirms
    Check Override Status Groups    390    844

Delete Loads Says Plainly That A Load Already Out Is Not Deleted
    [Documentation]    #916.
    [Tags]    wp-03    -e2e_critical    spec:mission-confirms
    Require Mock Or Local    Creates a mission from a TMR and adds two loads (writes); the live site is read-only.
    Check Delete Loads Confirm Words

# ==============================================================================
# mission-forms-wp117.spec.ts
# ==============================================================================
Add TMRs Opens Its List Again On A Click After A Pick At 1440
    [Documentation]    #895. Live: the first mission with an Add TMRs box; the pick is never added (Add … to … not pressed).
    [Tags]    wp-03    -e2e_critical    spec:mission-forms-wp117
    Check Add TMRs Opens Again After A Pick    1440    900

Add TMRs Opens Its List Again On A Click After A Pick At 768
    [Tags]    wp-03    -e2e_critical    spec:mission-forms-wp117
    Check Add TMRs Opens Again After A Pick    768    1024

Add TMRs Opens Its List Again On A Click After A Pick At 390
    [Tags]    wp-03    -e2e_critical    spec:mission-forms-wp117
    Check Add TMRs Opens Again After A Pick    390    844

New Mission Step 2 Takes Hours Lines Up With Leaves At 1440
    [Documentation]    #892. Live: New mission for the first TMR the missions Inbox offers to plan (nothing is created).
    [Tags]    wp-03    -e2e_critical    spec:mission-forms-wp117
    Check New Mission Takes Lines Up With Leaves    1440    900

New Mission Step 2 Takes Hours Lines Up With Leaves At 768
    [Tags]    wp-03    -e2e_critical    spec:mission-forms-wp117
    Check New Mission Takes Lines Up With Leaves    768    1024

New Mission Step 2 Takes Hours Lines Up With Leaves At 390
    [Tags]    wp-03    -e2e_critical    spec:mission-forms-wp117
    Check New Mission Takes Lines Up With Leaves    390    844

Edit Details Ring Is Not Clipped And The Header Says The Priority At 1440
    [Documentation]    #893 #894. Live: the first mission with Edit details; the sheet is closed without saving.
    [Tags]    wp-03    -e2e_critical    spec:mission-forms-wp117
    Check Edit Details Focus Ring And Priority    1440    900

Edit Details Ring Is Not Clipped And The Header Says The Priority At 768
    [Tags]    wp-03    -e2e_critical    spec:mission-forms-wp117
    Check Edit Details Focus Ring And Priority    768    1024

Edit Details Ring Is Not Clipped And The Header Says The Priority At 390
    [Tags]    wp-03    -e2e_critical    spec:mission-forms-wp117
    Check Edit Details Focus Ring And Priority    390    844

Cargo On Load All Lines Is A Header Row At 1440
    [Documentation]    #899. Mock adds the quadcon TMR to M-1004 first (a write). Live: the first mission with a Cargo on load
    ...                button; skips when its cargo has one line (no All lines row).
    [Tags]    wp-03    -e2e_critical    spec:mission-forms-wp117
    Check Cargo On Load All Lines Header    1440    900

Cargo On Load All Lines Is A Header Row At 768
    [Tags]    wp-03    -e2e_critical    spec:mission-forms-wp117
    Check Cargo On Load All Lines Header    768    1024

Cargo On Load All Lines Is A Header Row At 390
    [Tags]    wp-03    -e2e_critical    spec:mission-forms-wp117
    Check Cargo On Load All Lines Header    390    844

# ==============================================================================
# mission-page-polish.spec.ts
# ==============================================================================
The Mission Menu With Delete Mission Is In Its Header At 1440
    [Documentation]    #203. Live: the first mission with a More actions menu; Delete mission… is only opened and cancelled.
    [Tags]    wp-03    -e2e_critical    spec:mission-page-polish
    Check Mission Menu In Header    1440    900

The Mission Menu With Delete Mission Is In Its Header At 768
    [Tags]    wp-03    -e2e_critical    spec:mission-page-polish
    Check Mission Menu In Header    768    1024

The Mission Menu With Delete Mission Is In Its Header At 390
    [Tags]    wp-03    -e2e_critical    spec:mission-page-polish
    Check Mission Menu In Header    390    844

Add A Load Lists The Vehicle Combinations Of The Trucks Below The Unit At 1440
    [Documentation]    #201. Live: the first mission with Add a load; the dialog is closed without adding.
    [Tags]    wp-03    -e2e_critical    spec:mission-page-polish
    Check Add A Load Lists Vehicle Combinations    1440    900

Add A Load Lists The Vehicle Combinations Of The Trucks Below The Unit At 768
    [Tags]    wp-03    -e2e_critical    spec:mission-page-polish
    Check Add A Load Lists Vehicle Combinations    768    1024

Add A Load Lists The Vehicle Combinations Of The Trucks Below The Unit At 390
    [Tags]    wp-03    -e2e_critical    spec:mission-page-polish
    Check Add A Load Lists Vehicle Combinations    390    844

# ==============================================================================
# mission-status-chips.spec.ts
# ==============================================================================
The Status Now And Where It Can Go Next Show As Chips At 1440
    [Documentation]    #224. Live: the first mission whose Status & steps tab lists where it can go next.
    [Tags]    wp-03    -e2e_critical    spec:mission-status-chips
    Check Mission Status Chips    1440    900

The Status Now And Where It Can Go Next Show As Chips At 768
    [Tags]    wp-03    -e2e_critical    spec:mission-status-chips
    Check Mission Status Chips    768    1024

The Status Now And Where It Can Go Next Show As Chips At 390
    [Tags]    wp-03    -e2e_critical    spec:mission-status-chips
    Check Mission Status Chips    390    844

# ==============================================================================
# missions-active-vs-road.spec.ts
# ==============================================================================
On The Road Reads Only Moving Missions And Active Keeps Planned Ones At 1440
    [Documentation]    #1337. The status ids asked for are the app's own, so live checks them as they are.
    [Tags]    wp-03    -e2e_critical    spec:missions-active-vs-road
    Check On The Road And Active Status Asks    1440    900

On The Road Reads Only Moving Missions And Active Keeps Planned Ones At 768
    [Tags]    wp-03    -e2e_critical    spec:missions-active-vs-road
    Check On The Road And Active Status Asks    768    1024

On The Road Reads Only Moving Missions And Active Keeps Planned Ones At 390
    [Tags]    wp-03    -e2e_critical    spec:missions-active-vs-road
    Check On The Road And Active Status Asks    390    844

# ==============================================================================
# missions-created-by-me.spec.ts
# ==============================================================================
Created By Me Lists Only My Missions And Is Kept In The Link At 1440
    [Documentation]    #920. Mock: the mock user made M-1001 to M-1003. Live: the list narrows (never grows) and the link
    ...                keeps it across a reload.
    [Tags]    wp-03    -e2e_critical    spec:missions-created-by-me
    Check Created By Me    1440    900    ${False}

Created By Me Lists Only My Missions And Is Kept In The Link At 390
    [Tags]    wp-03    -e2e_critical    spec:missions-created-by-me
    Check Created By Me    390    844    ${True}

# ==============================================================================
# missions-graduate.spec.ts
# ==============================================================================
The Menu Opens The New Missions List On The Inbox And Search Missions On All
    [Documentation]    Live: skips when the account's rail has no Transport › Search missions.
    [Tags]    wp-03    -e2e_critical    spec:missions-graduate
    Check Missions Menu Opens The New List

The Old Mission Address Forwards To The New List
    [Tags]    wp-03    -e2e_critical    spec:missions-graduate
    Check Old Missions Address Forwards    protected/mission    /protected/missions$

The Old Mission Search Address Forwards To The New List
    [Tags]    wp-03    -e2e_critical    spec:missions-graduate
    Check Old Missions Address Forwards    protected/mission/search    /protected/missions$

The Old Mission Manager Address Forwards To The Inbox
    [Tags]    wp-03    -e2e_critical    spec:missions-graduate
    Check Old Missions Address Forwards    protected/mission/manager    /protected/missions\\?bin=1$

The Old Mission Manager Bin And Filter Forward With The List
    [Tags]    wp-03    -e2e_critical    spec:missions-graduate
    Check Old Missions Address Forwards    protected/mission/manager?filterBy=Bin&binId=3&filter=M-26
    ...    /protected/missions\\?(bin=3&q=M-26|q=M-26&bin=3)$

The Missions List Has Bins Status Search Sort Export And Every Search Criterion At 1440
    [Documentation]    Parity with the old Mission Manager and Search Missions (UI audit slice 12).
    [Tags]    wp-03    -e2e_critical    spec:missions-graduate
    Check Missions List Parity    1440    900    ${False}

The Missions List Has Bins Status Search Sort Export And Every Search Criterion At 390
    [Tags]    wp-03    -e2e_critical    spec:missions-graduate
    Check Missions List Parity    390    844    ${True}

The Missions Inbox Lists The TMRs To Plan Each With Plan A Mission
    [Tags]    wp-03    -e2e_critical    spec:missions-graduate
    Check Missions Inbox Parity

# ==============================================================================
# missions-new-why.spec.ts
# ==============================================================================
New Mission Grays A Submitted TMR Of Another Supporting Unit With The Reason And A Link
    [Tags]    wp-03    -e2e_critical    spec:missions-new-why    mock_only
    Require Mock Mode    Needs the mock's TMR T261014-0105 (Submitted, supported by 1st MLG outside the mock user's battalion).
    Check New Mission Explains An Unaddable TMR

# ==============================================================================
# network-routes.spec.ts
# ==============================================================================
Network Routes Pick Pair And Live Recalculation At 1440
    [Tags]    wp-03    -e2e_critical    spec:network-routes    mock_only
    Require Mock Mode    ${NETWORK_MOCK_REASON}
    Check Network Routes Walk    1440    900    ${False}

Network Routes Pick Pair And Live Recalculation At 768
    [Tags]    wp-03    -e2e_critical    spec:network-routes    mock_only
    Require Mock Mode    ${NETWORK_MOCK_REASON}
    Check Network Routes Walk    768    1024    ${False}

Network Routes Pick Pair And Live Recalculation At 390
    [Tags]    wp-03    -e2e_critical    spec:network-routes    mock_only
    Require Mock Mode    ${NETWORK_MOCK_REASON}
    Check Network Routes Walk    390    844    ${False}

Network Routes Pick Pair And Live Recalculation At 844
    [Tags]    wp-03    -e2e_critical    spec:network-routes    mock_only
    Require Mock Mode    ${NETWORK_MOCK_REASON}
    Check Network Routes Walk    844    390    ${False}

Network Routes Pick Pair And Live Recalculation On An iPhone At 390
    [Documentation]    The spec's mobile WebKit (iPhone) walk, here Chromium with touch at the iPhone 14 viewport.
    [Tags]    wp-03    -e2e_critical    spec:network-routes    mock_only    needs-review
    Require Mock Mode    ${NETWORK_MOCK_REASON}
    Check Network Routes Walk    390    664    ${True}

Plan Network Has One-Line Tabs Worded Status Headings Fixes As Buttons And Markers Apart At 1440
    [Documentation]    Live: the tabs, the markers apart and axe on the account's own network; the Fix these / Check these
    ...                headings when shown; the seeded network's fixes only in mock mode.
    [Tags]    wp-03    -e2e_critical    spec:network-routes
    Check Plan Network UX    1440    900

Plan Network Has One-Line Tabs Worded Status Headings Fixes As Buttons And Markers Apart At 390
    [Tags]    wp-03    -e2e_critical    spec:network-routes
    Check Plan Network UX    390    664

# ==============================================================================
# plan-playback.spec.ts (dev and mock builds only)
# ==============================================================================
Plan Playback Plays Pauses Scrubs Steps And Picks A Unit On The Map At 1440
    [Tags]    wp-03    -e2e_critical    spec:plan-playback    mock_only
    Require Mock Mode    ${PLAYBACK_MOCK_REASON}
    Check Plan Playback    1440    900

Plan Playback Plays Pauses Scrubs Steps And Picks A Unit On The Map At 768
    [Tags]    wp-03    -e2e_critical    spec:plan-playback    mock_only
    Require Mock Mode    ${PLAYBACK_MOCK_REASON}
    Check Plan Playback    768    1024

Plan Playback Plays Pauses Scrubs Steps And Picks A Unit On The Map At 390
    [Tags]    wp-03    -e2e_critical    spec:plan-playback    mock_only
    Require Mock Mode    ${PLAYBACK_MOCK_REASON}
    Check Plan Playback    390    844

# ==============================================================================
# plan-the-move.spec.ts (mock: the practice Steel Atoll plans; the screenshot-only tests are not ported)
# ==============================================================================
Plan The Move Plans Build Working Out Check Tabs And Compare At 1440
    [Tags]    wp-03    -e2e_critical    spec:plan-the-move    mock_only
    Require Mock Mode    Makes a new move plan (a write) and reads the mock's practice Steel Atoll plans 9101 to 9103.
    Check Plan The Move Flow

Plan The Move Weak Spot Opens Its Why And Fix And Show Me Goes To Its Tab At 1440
    [Tags]    wp-03    -e2e_critical    spec:plan-the-move    mock_only
    Require Mock Mode    ${PLAN_MOVE_MOCK_REASON}
    Check Plan The Move Weak Spot

Plan The Move Cannot Be Done As Set Up And Planned With HiGHS At 1440
    [Tags]    wp-03    -e2e_critical    spec:plan-the-move    mock_only
    Require Mock Mode    ${PLAN_MOVE_MOCK_REASON}
    Check Plan The Move Failure And Fallback

Make This The Plan We Run Shows What Goes And Stays And Hands Over At 1440
    [Tags]    wp-03    -e2e_critical    spec:plan-the-move    mock_only
    Require Mock Mode    Hands the mock's plan 9101 over (a write) and checks its moves.
    Check Make This The Plan We Run    1440    900

Make This The Plan We Run Shows What Goes And Stays At 768
    [Tags]    wp-03    -e2e_critical    spec:plan-the-move    mock_only
    Require Mock Mode    ${PLAN_MOVE_MOCK_REASON}
    Check Make This The Plan We Run    768    1024

Make This The Plan We Run Shows What Goes And Stays At 390
    [Tags]    wp-03    -e2e_critical    spec:plan-the-move    mock_only
    Require Mock Mode    ${PLAN_MOVE_MOCK_REASON}
    Check Make This The Plan We Run    390    844

Plan The Move On A Phone Has Build Check And Compare In One Column At 390
    [Tags]    wp-03    -e2e_critical    spec:plan-the-move    mock_only
    Require Mock Mode    ${PLAN_MOVE_MOCK_REASON}
    Check Plan The Move On A Phone

# ==============================================================================
# plan-weather.spec.ts
# ==============================================================================
Plan Map Has Smooth Weather With The Operations Map Key And Grid Squares At 1440
    [Tags]    wp-03    -e2e_critical    spec:plan-weather    mock_only
    Require Mock Mode    Runs the planner on This week's moves, which saves a plan (a write) from the mock's TMRs.
    Check Plan Map Weather    1440    900    ${False}

Plan Map Has Smooth Weather With The Operations Map Key And Grid Squares At 390
    [Tags]    wp-03    -e2e_critical    spec:plan-weather    mock_only
    Require Mock Mode    Runs the planner on This week's moves, which saves a plan (a write) from the mock's TMRs.
    Check Plan Map Weather    390    844    ${True}

Route Planner Weather And Key Fit At 1440
    [Documentation]    Live: the weather source line (NOAA GFS) is checked in mock mode only.
    [Tags]    wp-03    -e2e_critical    spec:plan-weather
    Check Route Planner Weather Fits    1440    900    ${False}    ${True}

Route Planner Weather And Key Fit At 768
    [Tags]    wp-03    -e2e_critical    spec:plan-weather
    Check Route Planner Weather Fits    768    1024    ${False}    ${True}

Route Planner Weather And Key Fit At 390
    [Tags]    wp-03    -e2e_critical    spec:plan-weather
    Check Route Planner Weather Fits    390    844    ${False}    ${True}

Route Planner Weather And Key Fit At 844
    [Tags]    wp-03    -e2e_critical    spec:plan-weather
    Check Route Planner Weather Fits    844    390    ${False}    ${True}

Route Planner Weather On A Phone At 390
    [Documentation]    The spec's mobile WebKit run (iPhone 14 viewport), here Chromium with touch.
    [Tags]    wp-03    -e2e_critical    spec:plan-weather
    Check Route Planner Weather Fits    390    664    ${True}    ${False}

Route Planner Weather With No Route Says What It Covers And To Plan A Route
    [Documentation]    Friction 87.
    [Tags]    wp-03    -e2e_critical    spec:plan-weather
    Check Route Planner Weather With No Route

# ==============================================================================
# practice-convoys.spec.ts
# ==============================================================================
Practice Convoys Load Start Watch Lose Contact Stop And Remove At 1440
    [Tags]    wp-03    -e2e_critical    spec:practice-convoys    mock_only
    Require Mock Mode    ${CONVOYS_MOCK_REASON}
    Check Practice Convoys Walk    1440    900

Practice Convoys Load Start Watch Lose Contact Stop And Remove At 390
    [Tags]    wp-03    -e2e_critical    spec:practice-convoys    mock_only
    Require Mock Mode    ${CONVOYS_MOCK_REASON}
    Check Practice Convoys Walk    390    844

Practice Convoys Strip Is On The Map Only For System Support
    [Tags]    wp-03    -e2e_critical    spec:practice-convoys    mock_only
    Require Mock Mode    Takes System Support away through the mock's role seed (gladm.mock.extraRoles).
    Check No Practice Convoy Strip Without System Support

# ==============================================================================
# route-chunk-boundary.spec.ts
# ==============================================================================
The Old Citation Recovery Address Lands With A Slow Page Chunk And No Crash At 1440
    [Documentation]    Live: skips when the account may not open citations. The spec holds only the page chunks; here every
    ...                network request is slowed by 1.5 s (Chrome network emulation) while the forward is followed.
    [Tags]    wp-03    -e2e_critical    spec:route-chunk-boundary    needs-review
    Check Old Address Lands With A Slow Chunk    1440    900    /protected/citation/recovery    /protected/safety/citations\\?archived=true

The Old Citation Recovery Address Lands With A Slow Page Chunk And No Crash At 390
    [Tags]    wp-03    -e2e_critical    spec:route-chunk-boundary    needs-review
    Check Old Address Lands With A Slow Chunk    390    844    /protected/citation/recovery    /protected/safety/citations\\?archived=true

The Old Mission Manager Address Lands With A Slow Page Chunk And No Crash At 1440
    [Tags]    wp-03    -e2e_critical    spec:route-chunk-boundary    needs-review
    Check Old Address Lands With A Slow Chunk    1440    900    /protected/mission/manager    /protected/missions

The Old Mission Manager Address Lands With A Slow Page Chunk And No Crash At 390
    [Tags]    wp-03    -e2e_critical    spec:route-chunk-boundary    needs-review
    Check Old Address Lands With A Slow Chunk    390    844    /protected/mission/manager    /protected/missions

On A Busy Machine Pages Open With No Stale-Route Crash At 1440
    [Documentation]    Live: a page the account may not open (citations) only has to open with no crash.
    [Tags]    wp-03    -e2e_critical    spec:route-chunk-boundary
    Check Busy Machine Opens Pages Without Crash    1440    900

On A Busy Machine Pages Open With No Stale-Route Crash At 390
    [Tags]    wp-03    -e2e_critical    spec:route-chunk-boundary
    Check Busy Machine Opens Pages Without Crash    390    844

A Render That Throws Undefined Gets The Crash Screen And Try Again Brings The App Back At 1440
    [Tags]    wp-03    -e2e_critical    spec:route-chunk-boundary    mock_only
    Require Mock Mode    ${CRASH_PROBE_MOCK_REASON}
    Check Crash Screen For A Thrown Undefined    1440    900

A Render That Throws Undefined Gets The Crash Screen And Try Again Brings The App Back At 390
    [Tags]    wp-03    -e2e_critical    spec:route-chunk-boundary    mock_only
    Require Mock Mode    ${CRASH_PROBE_MOCK_REASON}
    Check Crash Screen For A Thrown Undefined    390    844

A Chunk Failure Thrown As A Bare Message Gets The Reload Prompt At 1440
    [Tags]    wp-03    -e2e_critical    spec:route-chunk-boundary    mock_only
    Require Mock Mode    ${CRASH_PROBE_MOCK_REASON}
    Check Reload Prompt For A Chunk Failure    1440    900

A Chunk Failure Thrown As A Bare Message Gets The Reload Prompt At 390
    [Tags]    wp-03    -e2e_critical    spec:route-chunk-boundary    mock_only
    Require Mock Mode    ${CRASH_PROBE_MOCK_REASON}
    Check Reload Prompt For A Chunk Failure    390    844

# ==============================================================================
# route-map-legend.spec.ts (mock: GTR 7004, TMR 6002, LSR 7101 with plain map tiles; live: the first of each with a route map)
# ==============================================================================
A GTR Has One Route Section A Color Per Segment Distance And Time And A Hover Link At 1440
    [Tags]    wp-03    -e2e_critical    spec:route-map-legend
    Check GTR Route Key    1440    900

A GTR Has One Route Section A Color Per Segment Distance And Time And A Hover Link At 390
    [Tags]    wp-03    -e2e_critical    spec:route-map-legend
    Check GTR Route Key    390    844

A TMR Route Map Draws The Pickup As A Circle And The Delivery As A Pin At 1440
    [Tags]    wp-03    -e2e_critical    spec:route-map-legend
    Check Request Route Map Ends    TMR    1440    900

A TMR Route Map Draws The Pickup As A Circle And The Delivery As A Pin At 390
    [Tags]    wp-03    -e2e_critical    spec:route-map-legend
    Check Request Route Map Ends    TMR    390    844

An LSR Route Map Tells The Pickup And Delivery Apart At 1440
    [Tags]    wp-03    -e2e_critical    spec:route-map-legend
    Check Request Route Map Ends    LSR    1440    900

An LSR Route Map Tells The Pickup And Delivery Apart At 390
    [Tags]    wp-03    -e2e_critical    spec:route-map-legend
    Check Request Route Map Ends    LSR    390    844

# ==============================================================================
# route-planner-header-1272.spec.ts
# ==============================================================================
From A Request The Planner Tabs Fit In The Panel At 1440
    [Documentation]    #1272. Mock: request 709. Live: the first TMR the account can see.
    [Tags]    wp-03    -e2e_critical    spec:route-planner-header-1272
    Check Planner Tabs Fit From A Request    1440    900

From A Request The Planner Tabs Fit In The Panel At 768
    [Tags]    wp-03    -e2e_critical    spec:route-planner-header-1272
    Check Planner Tabs Fit From A Request    768    1024

From A Request The Planner Tabs Fit In The Panel At 844
    [Tags]    wp-03    -e2e_critical    spec:route-planner-header-1272
    Check Planner Tabs Fit From A Request    844    390

From A Request The Planner Tabs Fit In The Panel At 390
    [Tags]    wp-03    -e2e_critical    spec:route-planner-header-1272
    Check Planner Tabs Fit From A Request    390    844

From A Request The Planner Tabs Fit In The Panel At 360
    [Tags]    wp-03    -e2e_critical    spec:route-planner-header-1272
    Check Planner Tabs Fit From A Request    360    740

# ==============================================================================
# self-support.spec.ts
# ==============================================================================
A TMR Supported By Its Own Unit Skips Acknowledge At 1440
    [Documentation]    #231.
    [Tags]    wp-03    -e2e_critical    spec:self-support
    Require Mock Or Local    ${SELF_SUPPORT_MOCK_REASON}
    Check Self Support Skips Acknowledge    1440    900

A TMR Supported By Its Own Unit Skips Acknowledge At 768
    [Tags]    wp-03    -e2e_critical    spec:self-support
    Require Mock Or Local    ${SELF_SUPPORT_MOCK_REASON}
    Check Self Support Skips Acknowledge    768    1024

A TMR Supported By Its Own Unit Skips Acknowledge At 390
    [Tags]    wp-03    -e2e_critical    spec:self-support
    Require Mock Or Local    ${SELF_SUPPORT_MOCK_REASON}
    Check Self Support Skips Acknowledge    390    844

# ==============================================================================
# threat-routing.spec.ts
# ==============================================================================
Threat Areas And Route Choice Fit At 1440
    [Tags]    wp-03    -e2e_critical    spec:threat-routing    mock_only
    Require Mock Mode    ${THREAT_MOCK_REASON}
    Check Threat Areas And Route Choice Fit    1440    900

Threat Areas And Route Choice Fit At 768
    [Tags]    wp-03    -e2e_critical    spec:threat-routing    mock_only
    Require Mock Mode    ${THREAT_MOCK_REASON}
    Check Threat Areas And Route Choice Fit    768    1024

Threat Areas And Route Choice Fit At 390
    [Tags]    wp-03    -e2e_critical    spec:threat-routing    mock_only
    Require Mock Mode    ${THREAT_MOCK_REASON}
    Check Threat Areas And Route Choice Fit    390    844

Request Wizard Route Choice Fits At 1440
    [Documentation]    TacRoute slice 7. Live: a new TMR walked to Where and when (nothing saved); stops before Pick today's
    ...                route (it records the pick, a write); skips when the live trip offers no route choice.
    [Tags]    wp-03    -e2e_critical    spec:threat-routing
    Check Request Wizard Route Choice    1440    900

Request Wizard Route Choice Fits At 768
    [Tags]    wp-03    -e2e_critical    spec:threat-routing
    Check Request Wizard Route Choice    768    1024

Request Wizard Route Choice Fits At 390
    [Tags]    wp-03    -e2e_critical    spec:threat-routing
    Check Request Wizard Route Choice    390    844

Threats Level Pill And Remove Set Apart And Asked First At 1440
    [Documentation]    Live: the first active threat area; Remove is only asked and answered Keep it. Skips when there is none.
    [Tags]    wp-03    -e2e_critical    spec:threat-routing
    Check Threat Level Pill And Remove Asked First    1440    900

Threats Level Pill And Remove Set Apart And Asked First At 390
    [Documentation]    The spec's mobile WebKit run (iPhone 14 viewport), here Chromium with touch.
    [Tags]    wp-03    -e2e_critical    spec:threat-routing
    Check Threat Level Pill And Remove Asked First    390    664

# ==============================================================================
# tracking.spec.ts
# ==============================================================================
Tracked Assets Panel Shows A Stale SITREP And A Row Opens The Card At 1440
    [Documentation]    Live: the account's own tracked assets; skips when it has none.
    [Tags]    wp-03    -e2e_critical    spec:tracking
    Check Tracked Assets Panel    1440    900    ${False}

Tracked Assets Panel Shows A Stale SITREP And A Row Opens The Card At 390
    [Tags]    wp-03    -e2e_critical    spec:tracking
    Check Tracked Assets Panel    390    844    ${True}

A Vehicle Card Says Who Drives The Mission And The Cargo With Its TMR At 1440
    [Tags]    wp-03    -e2e_critical    spec:tracking    mock_only
    Require Mock Mode    Needs the mock's MTVR (asset 501) with its crew, mission and cargo.
    Check Vehicle Card Crew And Cargo    1440    900

A Vehicle Card Says Who Drives The Mission And The Cargo With Its TMR At 390
    [Tags]    wp-03    -e2e_critical    spec:tracking    mock_only
    Require Mock Mode    Needs the mock's MTVR (asset 501) with its crew, mission and cargo.
    Check Vehicle Card Crew And Cargo    390    844

Add Position And Paste SITREP On A Tracked Craft At 1440
    [Tags]    wp-03    -e2e_critical    spec:tracking    mock_only
    Require Mock Mode    Saves a position and a SITREP report (writes) on the mock's SSC 302.
    Check Add Position And Paste SITREP    1440    900

Add Position And Paste SITREP On A Tracked Craft At 390
    [Tags]    wp-03    -e2e_critical    spec:tracking    mock_only
    Require Mock Mode    Saves a position and a SITREP report (writes) on the mock's SSC 302.
    Check Add Position And Paste SITREP    390    844

Add A Craft And A Taken TAK Tracker Is Refused In Plain Words At 1440
    [Tags]    wp-03    -e2e_critical    spec:tracking    mock_only
    Require Mock Mode    Adds a craft (a write) and needs the mock's taken tracker TAK-MTVR-512.
    Check Add Craft Refuses A Taken Tracker    1440    900

Add A Craft And A Taken TAK Tracker Is Refused In Plain Words At 390
    [Tags]    wp-03    -e2e_critical    spec:tracking    mock_only
    Require Mock Mode    Adds a craft (a write) and needs the mock's taken tracker TAK-MTVR-512.
    Check Add Craft Refuses A Taken Tracker    390    844

Change A Craft's Map Symbol By Picking Names With A Preview At 1440
    [Documentation]    #751. Live: the first tracked asset with Change symbol; stops before Save symbol (a write).
    [Tags]    wp-03    -e2e_critical    spec:tracking
    Check Change Craft Symbol    1440    900    ${False}

Change A Craft's Map Symbol By Picking Names With A Preview At 390
    [Tags]    wp-03    -e2e_critical    spec:tracking
    Check Change Craft Symbol    390    844    ${True}

# ==============================================================================
# tracks.spec.ts
# ==============================================================================
Draw A Track And Distance Uses It At 1440
    [Tags]    wp-03    -e2e_critical    spec:tracks    mock_only
    Require Mock Mode    ${TRACKS_MOCK_REASON}
    Check Draw A Track And Distance Uses It    1440    900    desktop

Draw A Track And Distance Uses It At 768
    [Tags]    wp-03    -e2e_critical    spec:tracks    mock_only
    Require Mock Mode    ${TRACKS_MOCK_REASON}
    Check Draw A Track And Distance Uses It    768    1024    tablet

Draw A Track And Distance Uses It At 390
    [Tags]    wp-03    -e2e_critical    spec:tracks    mock_only
    Require Mock Mode    ${TRACKS_MOCK_REASON}
    Check Draw A Track And Distance Uses It    390    844    phone

# ==============================================================================
# trip-tickets-preview.spec.ts
# ==============================================================================
Trip Tickets View Shows The Tickets In A Panel On The Page With Download
    [Documentation]    #382. Live: the trip tickets of the first mission listed; stops before View, which records the
    ...                export in the audit log (a write).
    [Tags]    wp-03    -e2e_critical    spec:trip-tickets-preview
    Check Trip Tickets Preview Panel

# ==============================================================================
# wheres-my-truck-all-link.spec.ts
# ==============================================================================
All Open Requests Under Where's My Truck Opens Those Requests At 1440
    [Documentation]    Walk 29 Nov W4. Live: the account's own requester brief; skips when it has no All N open requests link.
    [Tags]    wp-03    -e2e_critical    spec:wheres-my-truck-all-link
    Check Wheres My Truck All Link    1440    900

All Open Requests Under Where's My Truck Opens Those Requests At 390
    [Tags]    wp-03    -e2e_critical    spec:wheres-my-truck-all-link
    Check Wheres My Truck All Link    390    844

*** Keywords ***
Verify Forward Route And Heading
    [Documentation]    Navigates to a legacy route, verifies the redirected URL regex and H1 heading inside main.
    ...                In live mode a redirect to GLADM's access denied page skips the test instead.
    [Arguments]        ${legacy_path}    ${expected_url_regex}    ${expected_heading}
    Goto E2E App       ${legacy_path}
    ${is_mock}=        Is Mock Mode
    IF    ${is_mock}
        Wait For Url Pattern    ${expected_url_regex}
    ELSE
        Wait Until Keyword Succeeds    20s    250ms    Url Should Match Or Be Denied    ${expected_url_regex}
        Skip If Access Denied    ${legacy_path} (forwarded page)
    END
    Verify Role Element Visible    heading    ${expected_heading}    level=1    within=main    timeout=20

Verify Mission Tab Section
    [Documentation]    Clicks a tab on the Mission workspace and checks that the expected region renders without errors.
    [Arguments]        ${tab_regex}    ${region_regex}
    Click Role Element    tab    ${tab_regex}    within=main
    Verify Role Element Visible    region    ${region_regex}    within=main    timeout=15
    Verify Element Does Not Contain Text    main    Couldn't load    timeout=5

Check Mission Flow Creates One-Truck Mission Assigns Crew Approves Plans Route And Opens Dispatch
    [Arguments]    ${width}    ${height}
    Require Mock Mode    Creates a mission from the mock's TMR 6003, assigns crews, sends for approval, approves and plans its route (all writes).
    Open E2E Desktop Browser    width=${width}    height=${height}    fixed_map_tiles=${True}    navigate_to=protected/missions/new?tmr=6003
    FOR    ${i}    IN RANGE    4
        ${create_count}=    Count Role Elements    button    Create mission    within=main
        IF    ${create_count} > 0    BREAK
        ${hours_count}=    Count Role Elements    spinbutton    /Takes \\(hours\\)/    within=main
        IF    ${hours_count} > 0
            ${hval}=    Get Role Element Attribute    spinbutton    /Takes \\(hours\\)/    value    within=main
            IF    $hval == ''
                Fill Role Element    spinbutton    /Takes \\(hours\\)/    4    within=main
            END
        END
        ${dest_count}=    Count Role Elements    combobox    /^Destination/    within=main
        IF    ${dest_count} > 0
            ${dval}=    Get Role Element Attribute    combobox    /^Destination/    value    within=main
            IF    $dval == ''
                Fill Role Element    combobox    /^Destination/    Camp Wilson    within=main
                Press Key Combo    Escape
            END
        END
        Click Role Element    button    Next    within=main
    END
    Click Role Element    button    Create mission    within=main
    Wait For Url Pattern    /protected/missions/\\d+$
    ${next_region}=    Wait For Role Element    region    Next action    within=main

    # 1. Add trucks (fits cargo first, no Select all, no forklifts by default)
    Click Role Element    button    Add trucks    within=main
    ${trucks_dlg}=    Wait For Role Element    dialog    Add trucks
    ${fits_list}=     Wait For Role Element    list    Fits this cargo    within=${trucks_dlg}
    ${sel_all}=       Count Role Elements    checkbox    /Select all/    within=${trucks_dlg}
    Should Be Equal As Integers    ${sel_all}    0
    ${no_cargo}=      Count Role Elements    list    Vehicles that carry no cargo    within=${trucks_dlg}
    Should Be Equal As Integers    ${no_cargo}    0
    Click Role Element    checkbox    ${NONE}    within=${fits_list}    index=0
    Click Role Element    button    Add 1 load    within=${trucks_dlg}
    Verify Role Element Hidden    dialog    Add trucks
    Verify Element Contains Text    [data-sonner-toast]    All cargo is on load

    # 2. Assign drivers
    Click Role Element    button    Assign drivers    within=main
    ${crews_dlg}=    Wait For Role Element    dialog    Assign drivers
    Click Role Element    combobox    /^Driver of/    within=${crews_dlg}
    Click Role Element    option    ${NONE}    index=0
    Click Role Element    combobox    /^A-driver of/    within=${crews_dlg}
    Click Role Element    option    ${NONE}    index=0
    Click Role Element    button    /^Save crews on 1 load$/    within=${crews_dlg}
    ${warn_count}=    Count Role Elements    button    Assign anyway    within=${crews_dlg}
    IF    ${warn_count} > 0
        Click Role Element    button    Assign anyway    within=${crews_dlg}
    END
    Verify Role Element Hidden    dialog    Assign drivers

    # 3. Send for approval
    Verify Role Element Visible    heading    Send for approval    within=${next_region}
    Click Role Element    button    Send for approval    within=${next_region}
    ${confirm}=    Wait For Role Element    alertdialog
    ${mc_val}=     Get Role Element Attribute    combobox    /^Mission commander/    value    within=${confirm}
    IF    $mc_val == ''
        Fill Role Element    combobox    /^Mission commander/    1stLt Berger    within=${confirm}
    END
    ${amc_val}=    Get Role Element Attribute    combobox    /^Assistant mission commander/    value    within=${confirm}
    IF    $amc_val == ''
        Fill Role Element    combobox    /^Assistant mission commander/    SSgt Ballard    within=${confirm}
    END
    Click Role Element    button    Send for approval    within=${confirm}
    Verify Role Element Hidden    alertdialog

    # 4. Approve mission
    Verify Role Element Visible    heading    Approve the mission    within=${next_region}
    Click Role Element    button    Approve mission    within=${next_region}
    ${approving}=    Wait For Role Element    alertdialog
    ${amc_after}=    Get Role Element Attribute    combobox    /^Assistant mission commander/    value    within=${approving}
    Should Not Be Empty    ${amc_after}
    Click Role Element    button    Approve mission    within=${approving}
    Verify Role Element Hidden    alertdialog

    # 5. Plan the route
    Verify Role Element Visible    heading    Plan the route    within=${next_region}
    Click Role Element    link    Plan the route    within=${next_region}
    Wait For Url Pattern    /protected/route-planner\\?.*mission\=
    Click Role Element    button    /^Use this route for /    timeout=30
    Wait For Url Pattern    /protected/missions/
    Click Role Element    tab    /^Cargo & route/    within=main
    Verify Role Element Visible    group    Planned route    within=main
    Verify Element Contains Text    main    →

    # 6. Dispatch the loads out
    ${next_region}=    Wait For Role Element    region    Next action    within=main
    Verify Role Element Visible    heading    Dispatch the loads out    within=${next_region}
    Click Role Element    link    Open the dispatch board    within=${next_region}
    Wait For Url Pattern    /protected/dispatch\\?mission\=

Legacy Dispatch Bookmark Opens Expected Page
    [Arguments]    ${old}    ${new}    ${title}
    Open E2E Desktop Browser
    Verify Forward Route And Heading    ${old}    ${new}    ${title}

Check Fixture Mission Workspace
    [Documentation]    Mock-mode body of the missions-workspace port (fixture missions 7001, 7009 and 7004).
    Open E2E Desktop Browser    navigate_to=protected/missions/7001
    Verify Role Element Visible    heading    /M-1001/    level=1    within=main
    Wait Until Element Is Visible    css:[data-testid="mission-status"]    timeout=15s
    Click Role Element    tab    /^Details/    within=main
    Verify Element Contains Text    main    Sgt E. Walsh

    Verify Mission Tab Section    /^TMRs/                 /^TMRs \\(\\d+\\)$/
    Verify Mission Tab Section    /^Cargo & route/        /^Cargo \\(\\d+\\)$/
    Verify Mission Tab Section    /^Cargo & route/        /^Route segments$/
    Verify Mission Tab Section    /^Loads/                /^Loads \\(\\d+\\)$/
    Verify Mission Tab Section    /^Loads/                /^What the loads can carry$/
    Verify Mission Tab Section    /^Loads/                /^Supporting units \\(\\d+\\)$/
    Verify Mission Tab Section    /^Dispatch/             /^Dispatch \\(\\d+\\)$/
    Verify Mission Tab Section    /^Comments & history/   /^Status history$/
    Verify Mission Tab Section    /^Files/                /^Files \\(\\d+\\)$/
    Verify Mission Tab Section    /^Comments & history/   /^Comments \\(\\d+\\)$/
    ${add_load}=    Count Role Elements    button    Add a load    within=main
    Should Be Equal As Integers    ${add_load}    0

    # Legacy forwards
    Verify Forward Route And Heading    protected/mission/missionDetails/7001                             /protected/missions/7001$            /M-1001/
    Verify Forward Route And Heading    protected/mission/missionDetails/7001?tab=comments&commentId=5    /protected/missions/7001\\?comment=5$    /M-1001/
    Verify Forward Route And Heading    protected/mission/createmultipleloads/7001                        /protected/missions/7001$            /M-1001/
    Verify Forward Route And Heading    protected/mission/massdriverassignments/7001                      /protected/missions/7001$            /M-1001/

    # Canceled mission 7009
    Goto E2E App    protected/missions/7009?tab=steps
    Verify Element Contains Text    [data-testid="mission-status"]    Canceled
    Verify Role Element Visible    list    Mission journey    within=main
    Verify Element Contains Text    [data-testid="mission-status-now"]    Canceled
    Verify Element Contains Text    [data-testid="mission-status-chips"]    It goes no further from here.
    Verify Element Contains Text    [data-testid="mission-ended"]    ^Canceled \\d{2} \\w{3} \\d{4}    is_regex=${True}
    ${disp_links}=    Count Role Elements    link    Dispatch its loads    within=main
    Should Be Equal As Integers    ${disp_links}    0

    # Add TMRs explains why T261014-0105 cannot go on M-1004 (7004)
    Goto E2E App    protected/missions/7004?tab=tmrs
    ${tmrs_region}=    Wait For Role Element    region    /^TMRs/
    Fill Role Element    combobox    /Add TMRs/    T261014-0105    within=${tmrs_region}
    ${opt_disabled}=    Get Role Element Attribute    option    /T261014-0105/    aria-disabled
    Should Be Equal    ${opt_disabled}    true
    Press Key Combo    Escape
    Verify Element Contains Text    main    T261014-0105 is Submitted. It needs to be reviewed by 1st MLG before it can go on a mission.
    Run Accessibility Audit    include_selector=main
    Click Role Element    link    Open it (T261014-0105)    within=${tmrs_region}
    Wait For Url Pattern    /protected/requests/6015$

Check First Live Mission Workspace
    [Documentation]    Live-mode body of the missions-workspace port: the first mission the mission list shows, every
    ...                tab without "Couldn't load", and the legacy Mission Details / loads / drivers forwards for its id.
    Open E2E Desktop Browser
    ${mission_id}=    First Live Row Id    protected/missions    main a[data-mission-link], main a[href*="/protected/missions/"]
    ...    /protected/missions/    Mission list
    Goto E2E App    protected/missions/${mission_id}
    ${heading}=    Wait For Role Element    heading    ${NONE}    level=1    within=main
    Wait Until Element Is Visible    css:[data-testid="mission-status"]    timeout=15s
    ${number}=    Get Text    ${heading}
    Should Not Be Empty    ${number}
    FOR    ${tab}    IN    /^Loads/    /^TMRs/    /^Cargo & route/    /^Status & steps/    /^Dispatch/    /^Comments & history/    /^Files/    /^Details/
        Click Role Element    tab    ${tab}    within=main
        Verify Role Element Visible    tab    ${tab}    selected=${True}    within=main
        Wait Until Element Is Visible    css:main [role="tabpanel"]:not([hidden])    timeout=15s
        Verify Element Does Not Contain Text    main    Couldn't load    timeout=5
    END

    # Legacy forwards for the same mission
    Verify Forward Route And Heading    protected/mission/missionDetails/${mission_id}                             /protected/missions/${mission_id}$            ${number}
    Verify Forward Route And Heading    protected/mission/missionDetails/${mission_id}?tab=comments&commentId=5    /protected/missions/${mission_id}\\?comment=5$    ${number}
    Verify Forward Route And Heading    protected/mission/createmultipleloads/${mission_id}                        /protected/missions/${mission_id}$            ${number}
    Verify Forward Route And Heading    protected/mission/massdriverassignments/${mission_id}                      /protected/missions/${mission_id}$            ${number}

First Live Row Id
    [Documentation]    Opens a list page on the live site and returns the numeric id of the first row link whose path
    ...                continues ${path_prefix}; skips when the page is refused or shows its empty state.
    [Arguments]    ${list_path}    ${link_css}    ${path_prefix}    ${page_name}
    Goto Live Page Or Skip    ${list_path}    The ${page_name}
    ${state}=    Wait Until Keyword Succeeds    30s    500ms    Live Row Id Should Be Shown    ${link_css}    ${path_prefix}
    IF    $state == 'EMPTY'
        Skip    The live ${page_name} is empty for this account, so there is no row to open.
    END
    RETURN    ${state}

Live Row Id Should Be Shown
    [Arguments]    ${link_css}    ${path_prefix}
    ${state}=    Execute Javascript
    ...    const prefix = arguments[1];
    ...    for (const a of document.querySelectorAll(arguments[0])) { const path = new URL(a.getAttribute('href'), location.href).pathname; const at = path.indexOf(prefix); if (at < 0) continue; const rest = path.slice(at + prefix.length); if (/^[0-9]+$/.test(rest)) return rest; }
    ...    if (document.querySelector('main [data-slot="empty-state"]')) return 'EMPTY';
    ...    return null;
    ...    ARGUMENTS    ${link_css}    ${path_prefix}
    Should Be True    $state is not None    The list has not shown a row or its empty state yet.
    RETURN    ${state}

Goto Live Page Or Skip
    [Arguments]    ${path}    ${page_name}
    Goto E2E App    ${path}
    Wait Until Keyword Succeeds    20s    250ms    Page Heading Or Denial Should Be Shown
    Skip If Access Denied    ${page_name}

Page Heading Or Denial Should Be Shown
    ${ready}=    Execute Javascript
    ...    return location.pathname.toLowerCase().includes('/accessdenied') || !!document.querySelector('h1');
    Should Be True    ${ready}

Url Should Match Or Be Denied
    [Arguments]    ${pattern}
    ${url}=    Get Location
    ${ok}=    Evaluate    '/accessdenied' in $url.lower() or re.search($pattern, $url) is not None    modules=re
    Should Be True    ${ok}    URL ${url} does not match ${pattern} yet.

Skip If Access Denied
    [Arguments]    ${page_name}
    ${denied}=    Execute Javascript
    ...    const h = document.querySelector('h1');
    ...    return location.pathname.toLowerCase().includes('/accessdenied') || (!!h && ${DENIED_HEADING_JS}.test(h.textContent || ''));
    IF    ${denied}
        Skip    ${page_name} is not available to the live account (GLADM shows its access denied page).
    END

# ==============================================================================
# WP-03 keywords
# ==============================================================================
Pick Select Option
    [Documentation]    Picks a select's option by its label, else by its value (as Playwright's selectOption).
    [Arguments]    ${select}    ${option}
    ${by_label}=    Run Keyword And Return Status    Select From List By Label    ${select}    ${option}
    IF    not ${by_label}    Select From List By Value    ${select}    ${option}

Accessible Description Should Match
    [Arguments]    ${element}    ${pattern}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Accessible Description Matches    ${element}    ${pattern}

Accessible Description Matches
    [Arguments]    ${element}    ${pattern}
    ${description}=    Execute Javascript
    ...    const ids = (arguments[0].getAttribute('aria-describedby') || '').split(/\\s+/).filter(Boolean);
    ...    const own = ids.map((id) => { const n = document.getElementById(id); return n ? n.textContent : ''; }).join(' ');
    ...    return (own + ' ' + (arguments[0].getAttribute('aria-description') || '')).replace(/\\s+/g, ' ').trim();
    ...    ARGUMENTS    ${element}
    Should Match Regexp    ${description}    ${pattern}

Close With Cancel Or Escape
    [Documentation]    Closes a dialog without doing anything: its Cancel, else Escape.
    [Arguments]    ${dialog}
    ${cancel}=    Count Role Elements    button    Cancel    exact=${True}    within=${dialog}
    IF    ${cancel} > 0
        Click Role Element    button    Cancel    exact=${True}    within=${dialog}
    ELSE
        Press Key Combo    Escape
    END

# ------------------------------------------------------------------------------
# dispatch-log-drivers-override
# ------------------------------------------------------------------------------
Check Dispatcher Brief Watch Log
    [Arguments]    ${roles}    ${has_watch_log}    ${local_user}=${NONE}
    Open E2E Desktop Browser    roles=${roles}    local_user=${local_user}    navigate_to=protected/today?job=dispatcher
    IF    ${has_watch_log}
        Verify Role Element Visible    heading    Watch log    exact=${True}    level=2    timeout=20
    ELSE
        Verify Role Element Visible    heading    Leaving today    exact=${True}    level=2    timeout=20
        ${n}=    Count Role Elements    heading    Watch log    exact=${True}    level=2
        Should Be Equal As Integers    ${n}    0
        Page Should Not Contain Element    css:[data-section="watch-log"]
    END

Check Master Log Search Shows The A-Driver
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    navigate_to=protected/dispatch/log?person=3013&personName=Cpl%20Price%2C%20Sofia
        Main Text Should Match Line    ^LCpl Kim, Grace · A: Cpl Price, Sofia    timeout=20s
    ELSE
        Open E2E Desktop Browser    navigate_to=protected/dispatch/log
        Skip If Live Page Denied    the Master log
        ${both}=    Run Keyword And Return Status    Main Text Should Match Line    ^\\S.* · A: \\S    timeout=30s
        Skip If    not ${both}    No entry the live Master log shows has an A-driver beside its driver.
    END
    Verify Role Element Visible    columnheader    Drivers    exact=${True}

Check Trip Page Shows The A-Driver
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser
    IF    ${is_mock}
        ${trip}=    Set Variable    8004
    ELSE
        ${trip}=    First Live Row Id    protected/dispatch/log    main a[href*="/protected/dispatch/"]    /protected/dispatch/    Master log
    END
    Goto E2E App    protected/dispatch/${trip}
    ${fact}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    20s    500ms    A-Driver Fact
    Skip If    not ${is_mock} and not ${fact}    The live trip ${trip} has no A-driver fact.
    ${driver}=    A-Driver Fact
    IF    ${is_mock}
        Should Be Equal    ${driver}    LCpl Hayes, Isaac
    ELSE
        Should Not Be Empty    ${driver}    Trip ${trip} shows an A-driver fact with no name.
    END

A-Driver Fact
    [Documentation]    The text of the dd after main's "A-driver" dt; fails while there is none.
    ${text}=    Execute Javascript
    ...    const dt = [...document.querySelectorAll('main dt')].find((d) => /^A-driver$/.test(d.textContent.trim()) && d.getClientRects().length > 0);
    ...    if (!dt) return null;
    ...    let dd = dt.nextElementSibling; while (dd && dd.tagName !== 'DD') dd = dd.nextElementSibling;
    ...    return dd ? dd.textContent.trim() : '';
    Should Not Be Equal    ${text}    ${None}    No A-driver fact yet.
    RETURN    ${text}

Check Master Log Override Line Clears
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    navigate_to=protected/dispatch/log?tab=review&rstatus=waiting&rbelow=true
    Skip If Live Page Denied    the Master log review
    ${shown}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="review-override"]    timeout=20s
    Skip If    not ${is_mock} and not ${shown}    The live account's Master log has no Review tab (it needs the review role).
    Css Text Should Match    [data-slot="review-override"]    Override: days waiting for review in your unit and its sub-units\\.
    Click Role Element    button    Clear the override filter    within=[data-slot="review-override"]
    Wait Until Page Does Not Contain Element    css:[data-slot="review-override"]    timeout=10s
    ${url}=    Get Location
    Should Not Contain    ${url}    rstatus\=
    ${show}=    Wait For Role Element    combobox    Show    exact=${True}    within=main
    Field Value Should Be    ${show}    ${EMPTY}

# ------------------------------------------------------------------------------
# distance-threat-tabs
# ------------------------------------------------------------------------------
Choose Route Place
    [Arguments]    ${label}    ${typed}    ${option}
    Fill Role Element    combobox    ${label}    ${typed}    exact=${True}
    Click Role Element    option    ${option}

Route Box
    [Documentation]    The From, Stop or To box of the route planner (exact name).
    [Arguments]    ${label}
    ${box}=    Wait For Role Element    combobox    ${label}    exact=${True}
    RETURN    ${box}

Linked Trip Should Be Answered
    [Documentation]    The linked trip's answer (its Ground mode). Live: skips when the live route planner gives none.
    [Arguments]    ${attached}=${False}
    ${is_mock}=    Is Mock Mode
    IF    ${attached}
        ${ok}=    Run Keyword And Return Status    Verify Role Element Attached    radio    /Ground/    timeout=60
    ELSE
        ${ok}=    Run Keyword And Return Status    Verify Role Element Visible    radio    /Ground/    timeout=60
    END
    Skip If    not ${is_mock} and not ${ok}    The live route planner gave the linked trip (Camp Pendleton to San Diego) no answer.
    Should Be True    ${ok}    The linked trip got no answer (no Ground mode shown).

Map Canvas Box
    ${box}=    Element Box    canvas.maplibregl-canvas
    RETURN    ${box}

Click Map Share
    [Documentation]    Clicks the map canvas at a share of its width and height (0..1).
    [Arguments]    ${canvas}    ${fx}    ${fy}
    ${x}=    Evaluate    $canvas['x'] + $canvas['width'] * float(${fx})
    ${y}=    Evaluate    $canvas['y'] + $canvas['height'] * float(${fy})
    Mouse Click At Point    ${x}    ${y}

Draw Around
    [Documentation]    Clicks four corners 35 px round a point (a threat area's outline).
    [Arguments]    ${x}    ${y}
    FOR    ${dx}    ${dy}    IN    -35    -35    35    -35    35    35    -35    35
        ${px}=    Evaluate    float($x) + ${dx}
        ${py}=    Evaluate    float($y) + ${dy}
        Mouse Click At Point    ${px}    ${py}
    END

Trip Middle
    [Documentation]    A point 22% of the way from the A pin to the B pin on screen (clear of the mock's seeded area).
    ${a_pin}=    Wait For Role Element    button    /^A: /
    ${b_pin}=    Wait For Role Element    button    /^B: /
    ${a}=    Element Box    ${a_pin}
    ${b}=    Element Box    ${b_pin}
    ${ax}=    Evaluate    $a['x'] + $a['width'] / 2
    ${ay}=    Evaluate    $a['y'] + $a['height']
    ${bx}=    Evaluate    $b['x'] + $b['width'] / 2
    ${by}=    Evaluate    $b['y'] + $b['height']
    ${x}=    Evaluate    ${ax} + (${bx} - ${ax}) * 0.22
    ${y}=    Evaluate    ${ay} + (${by} - ${ay}) * 0.22
    RETURN    ${x}    ${y}

Finish Threat Area Drawing
    ${bar}=    Wait For Role Element    group    Drawing a threat area
    Click Role Element    button    Finish    exact=${True}    within=${bar}
    ${form}=    Wait For Role Element    form    New threat area
    RETURN    ${form}

Check Distance Keeps The Trip Across Threats
    Open E2E Desktop Browser    navigate_to=protected/route-planner
    Choose Route Place    From    del m    /Del Mar Beach/
    Choose Route Place    To    port of    /Port of San Diego/
    Click Role Element    button    Run    exact=${True}
    Verify Role Element Visible    radiogroup    /Route choice · 1 threat area nearby/    timeout=60
    ${x}    ${y}=    Trip Middle
    Click Role Element    tab    Threats    exact=${True}
    Click Role Element    button    Draw threat area
    Draw Around    ${x}    ${y}
    ${form}=    Finish Threat Area Drawing
    Click Role Element    radio    High    exact=${True}    within=${form}
    Click Role Element    button    Add threat area    within=${form}
    Verify Role Element Visible    list    Active threat areas

    Click Role Element    tab    Distance    exact=${True}
    ${from}=    Route Box    From
    ${to}=    Route Box    To
    Field Value Should Match    ${from}    Del Mar Beach
    Field Value Should Match    ${to}    Port of San Diego
    ${choice}=    Wait For Role Element    radiogroup    /Route choice · 2 threat areas nearby/    timeout=30
    Verify Role Element Visible    radio    Safer    exact=${True}    within=${choice}    checked=${True}
    Verify Element Contains Text    [data-slot="route-choice-safer"]    Safer chosen: goes round|Avoids    is_regex=${True}
    Verify Role Element Visible    button    /^A: Del Mar Beach/    timeout=10

    # Without leaving Distance: Add threat area draws on this map, by the road in the upper part of the map.
    Click Role Element    button    Add threat area    exact=${True}
    ${canvas}=    Map Canvas Box
    ${nx}=    Evaluate    $canvas['x'] + $canvas['width'] * 0.6
    ${ny}=    Evaluate    $canvas['y'] + $canvas['height'] * 0.32
    Draw Around    ${nx}    ${ny}
    ${here}=    Finish Threat Area Drawing
    Click Role Element    button    Add threat area    within=${here}
    Verify Role Element Visible    tab    Distance    exact=${True}    selected=${True}
    ${from}=    Route Box    From
    Field Value Should Match    ${from}    Del Mar Beach
    Verify Role Element Visible    radiogroup    /Route choice · 3 threat areas nearby/    timeout=30

Check Distance Map Clicks And Pick On Map
    Open E2E Desktop Browser    navigate_to=${LINKED_TRIP}
    Skip If Live Page Denied    the route planner
    Linked Trip Should Be Answered
    ${from}=    Route Box    From
    ${to}=    Route Box    To
    ${first_from}=    Field Value    ${from}
    ${first_to}=    Field Value    ${to}
    ${canvas}=    Map Canvas Box

    # A stray click: nothing moves, and the panel says how to move a place.
    Click Map Share    ${canvas}    0.75    0.25
    Verify Element Contains Text    [data-slot="route-click-hint"]    a click on the map moves nothing
    Field Value Should Be    ${from}    ${first_from}
    Field Value Should Be    ${to}    ${first_to}

    # Pick From on the map, then click: From moves (To stays).
    ${pick_from}=    Wait For Role Element    button    Pick From on the map
    Click Element    ${pick_from}
    Attribute Should Become    ${pick_from}    aria-pressed    true
    Verify Element Contains Text    [data-slot="route-picking"]    Click the map to set From.
    Click Map Share    ${canvas}    0.7    0.3
    Wait Until Keyword Succeeds    15s    250ms    Field Value Should Differ    ${from}    ${first_from}
    Field Value Should Be    ${to}    ${first_to}
    Attribute Should Become    ${pick_from}    aria-pressed    false
    Run Accessibility Audit    include_selector=[data-slot="route-panel"]

Field Value Should Differ
    [Arguments]    ${element}    ${old}
    ${value}=    Field Value    ${element}
    Should Not Be Equal    ${value}    ${old}

Map View
    [Documentation]    The maps made since the page set window.__gladmMaps, and the last one's centre and zoom.
    ${view}=    Execute Javascript
    ...    const maps = window.__gladmMaps || []; const map = maps[maps.length - 1];
    ...    return {maps: maps.length, lng: map ? map.getCenter().lng : 0, lat: map ? map.getCenter().lat : 0, zoom: map ? map.getZoom() : 0};
    RETURN    ${view}

Check Distance New Route Keeps The Map
    [Arguments]    ${width}    ${height}
    ${phone}=    Evaluate    int($width) < 768
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${phone}
    Add CDP Init Script    window.__gladmMaps = [];
    Goto E2E App    ${LINKED_TRIP}
    Skip If Live Page Denied    the route planner
    Linked Trip Should Be Answered    attached=${True}
    Sleep    0.8s
    ${new_route}=    Wait For Role Element    button    New route    exact=${True}
    Element Should Be Wholly In View    ${new_route}
    ${run}=    Wait For Role Element    button    Run    exact=${True}
    Element Should Be Wholly In View    ${run}
    ${before}=    Map View
    Should Be True    ${before}[maps] > 0    The page made no map it could follow (window.__gladmMaps stayed empty).
    Click Element    ${new_route}
    FOR    ${box}    IN    From    To
        ${field}=    Wait For Role Element    combobox    ${box}    exact=${True}
        Field Value Should Be    ${field}    ${EMPTY}    timeout=10s
    END
    Wait Until Keyword Succeeds    10s    250ms    No Role Element    radio    /Ground/
    Wait Until Keyword Succeeds    10s    250ms    No Role Element    button    New route
    ${url}=    Get Location
    Should Not Match Regexp    ${url}    [?&](from|to)=    New route left From or To in the address: ${url}
    Sleep    0.8s
    ${after}=    Map View
    Should Be True    abs(${after}[zoom] - ${before}[zoom]) < 0.0005    The zoom moved from ${before}[zoom] to ${after}[zoom].
    Should Be True    abs(${after}[lng] - ${before}[lng]) < 0.000005    The map moved (longitude).
    Should Be True    abs(${after}[lat] - ${before}[lat]) < 0.000005    The map moved (latitude).

No Role Element
    [Arguments]    ${role}    ${name}
    ${n}=    Count Role Elements    ${role}    ${name}    exact=${{ not $name.startswith('/') }}
    Should Be Equal As Integers    ${n}    0    ${n} ${role} "${name}" still shown.

Element Should Be Wholly In View
    [Documentation]    toBeInViewport({ratio: 1}): the element's box is inside the window.
    [Arguments]    ${element}
    ${inside}=    Execute Javascript
    ...    const b = arguments[0].getBoundingClientRect();
    ...    return b.width > 0 && b.height > 0 && b.left >= 0 && b.top >= 0 && b.right <= window.innerWidth && b.bottom <= window.innerHeight;
    ...    ARGUMENTS    ${element}
    Should Be True    ${inside}    "${element.text}" is not wholly in view.

Check Pick On Map Keeps The Map
    Open E2E Desktop Browser
    Add CDP Init Script    window.__gladmMaps = [];
    Goto E2E App    ${LINKED_TRIP}
    Skip If Live Page Denied    the route planner
    Linked Trip Should Be Answered
    Sleep    0.8s
    # Zoom in on one part of the trip, so the rest of it is off screen.
    ${canvas}=    Map Canvas Box
    ${offset}=    Evaluate    int($canvas['width'] * 0.25)
    FOR    ${i}    IN RANGE    6
        Wheel Scroll Over Element    canvas.maplibregl-canvas    delta_y=-400    x_offset=${offset}
        Sleep    0.15s
    END
    Sleep    0.8s
    ${before}=    Map View
    Should Be True    ${before}[maps] > 0    The page made no map it could follow (window.__gladmMaps stayed empty).
    ${pick_to}=    Wait For Role Element    button    Pick To on the map
    Click Element    ${pick_to}
    Attribute Should Become    ${pick_to}    aria-pressed    true
    Sleep    0.8s
    ${after}=    Map View
    Should Be Equal As Integers    ${after}[maps]    ${before}[maps]    The map was made again.
    Should Be True    abs(${after}[zoom] - ${before}[zoom]) < 0.0005    The zoom moved from ${before}[zoom] to ${after}[zoom].
    Should Be True    abs(${after}[lng] - ${before}[lng]) < 0.000005    The map moved (longitude).
    Should Be True    abs(${after}[lat] - ${before}[lat]) < 0.000005    The map moved (latitude).
    Attribute Should Match    css:canvas.maplibregl-canvas    aria-label    Click to set To

Check Distance Places Reorder
    Open E2E Desktop Browser    navigate_to=${LINKED_TRIP}&stops=%5B%2233.05%2C%20-117.3%22%5D
    Skip If Live Page Denied    the route planner
    ${is_mock}=    Is Mock Mode
    ${legs}=    Run Keyword And Return Status    Verify Role Element Visible    list    Legs    timeout=60
    Skip If    not ${is_mock} and not ${legs}    The live route planner gave the three-place trip no legs.
    Should Be True    ${legs}    The three-place trip shows no legs.
    ${from}=    Route Box    From
    ${stop}=    Route Box    Stop 1
    ${to}=    Route Box    To
    ${a}=    Field Value    ${from}
    ${b}=    Field Value    ${stop}
    ${c}=    Field Value    ${to}

    # Pointing at the Stop 1 row rings its pin (B); a leg rings both its ends.
    Mouse Over    ${stop}
    Css Count Should Be    [data-slot="gladm-map-pin"][data-highlighted="true"]    1
    ${pin_b}=    Wait For Role Element    button    /^B: /
    Attribute Should Become    ${pin_b}    data-highlighted    true
    ${legs_list}=    Wait For Role Element    list    Legs
    ${leg}=    Wait For Role Element    listitem    within=${legs_list}    index=1
    Mouse Over    ${leg}
    Css Count Should Be    [data-slot="gladm-map-pin"][data-highlighted="true"]    2

    # Drag To's letter to the top: it becomes From, the others move down.
    ${handle}=    Wait For Role Element    button    Move To    exact=${True}
    Element Attribute Value Should Be    ${handle}    title    Drag to reorder
    ${hb}=    Element Box    ${handle}
    ${fb}=    Element Box    ${from}
    ${hx}=    Evaluate    $hb['x'] + $hb['width'] / 2
    ${hy}=    Evaluate    $hb['y'] + $hb['height'] / 2
    ${ty}=    Evaluate    $fb['y'] + 4
    Mouse Down At Point    ${hx}    ${hy}
    Mouse Move To Point    ${hx}    ${ty}    steps=8    pressed=${True}
    Css Count Should Be    [data-stop-key][data-drag="over"]    1
    Mouse Up At Point    ${hx}    ${ty}
    Field Value Should Be    ${from}    ${c}
    Field Value Should Be    ${stop}    ${a}
    Field Value Should Be    ${to}    ${b}

    # The keyboard: Down on From's handle moves it to Stop, and the handle keeps the focus.
    ${move_from}=    Wait For Role Element    button    Move From    exact=${True}
    Focus Element By Script    ${move_from}
    Press Key Combo    ArrowDown
    Field Value Should Be    ${from}    ${a}
    Field Value Should Be    ${stop}    ${c}
    ${move_stop}=    Wait For Role Element    button    Move Stop 1    exact=${True}
    Element Should Be Focused    ${move_stop}
    Run Accessibility Audit    include_selector=[data-slot="route-panel"]

Check Linked Trip Form In View
    [Arguments]    ${width}    ${height}
    Open Sized    ${LINKED_TRIP}    ${width}    ${height}
    Skip If Live Page Denied    the route planner
    Linked Trip Should Be Answered
    Sleep    0.8s
    Skip If Road Routing Notice Crowds The Form    ${height}
    ${from}=    Route Box    From
    ${to}=    Route Box    To
    ${run}=    Wait For Role Element    button    Run    exact=${True}
    Inside The Panel Body    ${from}    From    ${height}
    Inside The Panel Body    ${to}    To    ${height}
    Inside The Panel Body    ${run}    Run    ${height}
    # Run is right under To and ends at the boxes' right edge.
    ${tb}=    Element Box    ${to}
    ${rb}=    Element Box    ${run}
    Should Be True    ${rb}[y] - ${tb}[bottom] < 24    Run is not right under To.
    Should Be True    abs(${rb}[right] - ${tb}[right]) < 4    Run does not end at the boxes' right edge.
    # The map credit: on the theme's surface, its text the theme's text colour.
    Wait Until Element Is Visible    css:.maplibregl-ctrl-attrib    timeout=30s
    ${colours}=    Execute Javascript
    ...    const s = getComputedStyle(document.querySelector('.maplibregl-ctrl-attrib'));
    ...    const body = getComputedStyle(document.querySelector('[data-slot="route-panel"]'));
    ...    return {text: s.color, fg: body.color};
    Should Be Equal    ${colours}[text]    ${colours}[fg]    The map credit's text is not the theme's text colour.
    Run Accessibility Audit    include_selector=[data-slot="route-panel"]

Skip If Road Routing Notice Crowds The Form
    [Documentation]    A site without road routing (the local dev stack without its "routing" profile) opens the route
    ...                planner with a "Road routing isn't set up on this site" notice above the form; on a short screen it
    ...                pushes Run below the fold. These layout checks are for a site with road routing: they skip there
    ...                when the screen is shorter than the desktop's.
    [Arguments]    ${height}
    ${notice}=    Execute Javascript    return /Road routing isn't set up on this site/.test((document.querySelector('[role="tabpanel"]') || document.body).innerText);
    Skip If    ${notice} and int(${height}) < 900    No road routing on this stack: its notice above the form takes the room these in-view checks measure.

Inside The Panel Body
    [Documentation]    The element is inside the visible part of the panel's scrolling body (the tab panel) and the screen.
    [Arguments]    ${element}    ${name}    ${height}
    ${b}=    Element Box    ${element}
    ${p}=    Element Box    [role="tabpanel"]
    Should Be True    ${b}[y] >= ${p}[y] - 1    ${name} is scrolled away above the panel.
    Should Be True    ${b}[bottom] <= min(${p}[bottom], int(${height})) + 1    ${name} is below the panel's visible part.

Check Distance Phone On Its Side
    Open E2E Desktop Browser    width=844    height=390    navigate_to=${LINKED_TRIP}
    Skip If Live Page Denied    the route planner
    Linked Trip Should Be Answered    attached=${True}
    Sleep    0.8s
    Skip If Road Routing Notice Crowds The Form    390
    FOR    ${name}    IN    From    To
        ${box}=    Route Box    ${name}
        Element Should Be In Viewport    ${box}    ${name}
    END
    ${run}=    Wait For Role Element    button    Run    exact=${True}
    Element Should Be In Viewport    ${run}    Run
    # Hide panel is a worded tab on the panel's edge, clear of the panel's fields, with its arrow drawn.
    ${hide}=    Wait For Role Element    button    Hide panel
    Element Text Should Be    ${hide}    Hide panel
    Element Should Be In Viewport    ${hide}    Hide panel
    ${arrow}=    Execute Javascript
    ...    const svg = arguments[0].querySelector('svg'); return svg ? svg.getBoundingClientRect().width : 0;
    ...    ARGUMENTS    ${hide}
    Should Be True    ${arrow} > 10    The Hide panel arrow is not drawn (${arrow}px wide).
    ${hb}=    Element Box    ${hide}
    ${pb}=    Element Box    [data-slot="route-panel"]
    Should Be True    ${hb}[x] >= ${pb}[right]    Hide panel lies over the panel.
    Run Accessibility Audit    include_selector=[data-slot="route-panel"]
    Click Element    ${hide}
    Verify Role Element Hidden    combobox    From    exact=${True}
    Click Role Element    button    Show panel
    Verify Role Element Visible    combobox    From    exact=${True}

# ------------------------------------------------------------------------------
# flight-schedule (mock only)
# ------------------------------------------------------------------------------
Flight Page Checked
    [Documentation]    axe (WCAG 2.1 AA) on main and no sideways scrolling.
    Run Accessibility Audit    include_selector=main
    Page Should Not Scroll Sideways

Check Flight Schedule Build And Publish
    [Arguments]    ${width}    ${height}
    Open Sized    protected/apps    ${width}    ${height}    touch=${False}    roles=${FF_OFFICER}
    Wait Until Element Is Visible    css:[data-slot=apps-page]    timeout=45s
    Verify Element Contains Text    [data-slot=app-tile][data-app=flightforge]    Flight schedule
    Click Element    css:[data-slot=app-tile][data-app=flightforge] a
    # The week board, before a schedule: what is asked for, and Build schedule.
    Verify Role Element Visible    heading    Week board    exact=${True}    level=1    timeout=30
    Wait Until Page Contains    No schedule for this week yet
    Flight Page Checked
    Click Element    css:[data-slot=ff-build]
    # While it builds: an honest status, then the board.
    Wait Until Element Is Visible    css:[data-slot=ff-building]    timeout=10s
    Verify Element Contains Text    [data-slot=ff-metrics]    17 of 22
    Verify Element Contains Text    [data-slot=ff-metrics]    Must-fly sorties
    Verify Element Contains Text    [data-slot=ff-plan-line]    Draft
    Verify Element Contains Text    [data-slot=ff-plan-line]    Gurobi
    # Couldn't fly: one card each, in plain words, with what would fix it.
    Css Count Should Be    [data-slot=ff-couldnt-card]    5
    Verify Element Contains Text    [data-slot=ff-couldnt-card][data-category=CREW_SHORTAGE]    Not enough qualified crew
    Verify Element Contains Text    [data-slot=ff-couldnt-card][data-category=CREW_SHORTAGE]    What would fix it
    Verify Element Contains Text    [data-slot=ff-couldnt-card][data-category=RESOURCE_UNAVAILABLE]    Range or airspace closed
    Verify Element Contains Text    [data-slot=ff-couldnt-card][data-category=AIRCRAFT_SHORTAGE]    Must fly
    Flight Page Checked
    # The timeline: by aircraft, then by aircrew; a flight's crew.
    Scroll Element Into View    css:[data-slot=ff-timeline]
    IF    int(${width}) >= 768
        Wait Until Element Is Visible    css:[data-slot=ff-gantt] [data-slot=ff-bar]    timeout=10s
        Wait Until Element Is Visible    css:[data-slot=ff-gantt] [data-kind=must]    timeout=10s
        ${first}=    Set Variable    css:[data-slot=ff-gantt] [data-slot=ff-bar]
    ELSE
        Wait Until Element Is Visible    css:[data-slot=ff-agenda]    timeout=10s
        Css Should Not Be Shown    [data-slot=ff-gantt]
        ${first}=    Set Variable    css:[data-slot=ff-agenda] button
    END
    Click Role Element    radio    By aircrew    within=[data-slot=ff-timeline]
    Verify Element Contains Text    [data-slot=ff-timeline]    Ashford (TEST)
    Click Element    ${first}
    Verify Element Contains Text    [data-slot=ff-flight]    Aircraft
    Verify Element Contains Text    [data-slot=ff-flight]    AC|CP    is_regex=${True}
    Click Role Element    button    Close    within=[data-slot=ff-flight]
    # Publish.
    Click Element    css:[data-slot=ff-publish]
    Click Role Element    button    Publish    exact=${True}    index=-1
    Verify Element Contains Text    [data-slot=ff-plan-line]    Published
    Flight Page Checked

Check Flight Schedule Sorties Aircrew And Aircraft
    [Arguments]    ${width}    ${height}
    Open Sized    protected/flight-schedule/sorties    ${width}    ${height}    touch=${False}    roles=${FF_OFFICER}
    Verify Role Element Visible    heading    Sorties    exact=${True}    level=1    timeout=45
    Verify Element Contains Text    [data-slot=ff-sorties]    Troop lift to LZ Hawk
    Flight Page Checked
    # Add a sortie: type the mission, the rest fills in.
    Click Element    css:[data-slot=ff-add-sortie]
    ${form}=    Set Variable    [data-slot=ff-sortie-form]
    Wait Until Element Is Visible    css:${form}    timeout=10s
    Fill Role Element    combobox    /Mission type/    heavy    within=${form}
    Click Role Element    option    /Heavy lift logistics run \\(HLL\\)/
    ${hours}=    Labelled Control    ${form}    Flies for (hours)
    Field Value Should Be    ${hours}    3
    ${cc}=    Labelled Control    ${form}    Crew chief (CC)
    Field Value Should Be    ${cc}    1
    ${ao}=    Labelled Control    ${form}    Aerial observer / gunner (AO)
    Field Value Should Be    ${ao}    1
    ${title}=    Labelled Control    ${form}    Title
    Field Value Should Be    ${title}    Heavy lift logistics run
    Verify Element Contains Text    ${form}    From the mission type HLL
    ${takeoff}=    Labelled Control    ${form}    Takeoff (24-hour)
    Input Text    ${takeoff}    1500
    Click Element    css:[data-slot=ff-save-sortie]
    Wait Until Page Contains    Sortie added.
    # Next week has none yet: start from last week.
    Click Role Element    button    Week after
    Verify Element Contains Text    [data-slot=ff-copy-last-week]    Start from last week (23 sorties)
    Click Element    css:[data-slot=ff-copy-last-week]
    Verify Element Contains Text    [data-slot=ff-sorties]    Troop lift to LZ Hawk
    # Aircrew: what runs out soon and what has expired; add a SNIV.
    Click Role Element    link    Aircrew    exact=${True}
    Verify Role Element Visible    heading    Aircrew    exact=${True}    level=1
    Click Role Element    button    This week
    Verify Element Contains Text    [data-slot=ff-currency-summary]    1 currencies run out
    Verify Element Contains Text    [data-slot=ff-currency-summary]    1 expired
    Verify Element Contains Text    [data-slot=ff-qual][data-state=expired]    NVD
    Flight Page Checked
    Click Element    css:[data-slot=ff-add-sniv]
    ${sniv}=    Set Variable    [data-slot=ff-sniv-form]
    Fill Role Element    combobox    /Marine/    Kendr    within=${sniv}
    Click Role Element    option    /Kendrick/
    ${why}=    Labelled Control    ${sniv}    Why
    Pick Select Option    ${why}    SCHOOL
    Click Element    css:[data-slot=ff-save-sniv]
    Wait Until Page Contains    The next schedule you build leaves them off
    # Aircraft: up or down.
    Click Role Element    link    Aircraft    exact=${True}
    Verify Element Contains Text    [data-slot=ff-fleet-summary]    7 of 9 aircraft up
    Flight Page Checked
    ${first}=    Get WebElement    css:[data-slot=ff-fleet] li
    Click Role Element    button    Mark down    within=${first}
    Verify Element Contains Text    [data-slot=ff-fleet-summary]    6 of 9 aircraft up

Check Saved Flight Schedules Compare And Print
    [Arguments]    ${width}    ${height}
    Open Sized    protected/flight-schedule    ${width}    ${height}    touch=${False}    roles=${FF_OFFICER}
    Wait Until Element Is Visible    css:[data-slot=ff-build]    timeout=45s
    Click Element    css:[data-slot=ff-build]
    Wait Until Element Is Visible    css:[data-slot=ff-metrics]    timeout=15s
    Click Role Element    link    Saved schedules
    Css Count Should Be    [data-slot=ff-schedules] > li    2
    ${rows}=    Get WebElements    css:[data-slot=ff-schedules] > li
    Click Role Element    checkbox    within=${rows}[0]
    Click Role Element    checkbox    within=${rows}[1]
    Click Element    css:[data-slot=ff-compare]
    Verify Element Contains Text    [data-slot=ff-comparison]    Sorties flown
    Verify Element Contains Text    [data-slot=ff-comparison]    Flies only in
    Flight Page Checked
    Click Role Element    link    Daily flight schedule    within=${rows}[0]
    Verify Element Contains Text    [data-slot=ff-daily-schedule]    Daily flight schedule
    Verify Element Contains Text    [data-slot=ff-print-state]    DRAFT
    # A card per flight on a phone, the table from 768 up.
    IF    int(${width}) >= 768
        Wait Until Element Is Visible    css:[data-slot=ff-daily-schedule] tbody tr    timeout=10s
    ELSE
        Wait Until Element Is Visible    css:[data-slot=ff-daily-schedule] [data-slot=ff-daily-cards] li    timeout=10s
    END
    Flight Page Checked

Check Flight Schedule Viewer Reads Only
    Open E2E Desktop Browser    roles=${FF_VIEWER}    navigate_to=protected/flight-schedule
    Verify Role Element Visible    heading    Week board    exact=${True}    level=1    timeout=45
    Wait Until Page Contains    Your schedules officer builds it.
    Page Should Not Contain Element    css:[data-slot=ff-build]
    Click Role Element    link    Sorties    exact=${True}
    Wait Until Element Is Visible    css:[data-slot=ff-sorties]    timeout=15s
    Page Should Not Contain Element    css:[data-slot=ff-add-sortie]

Check Flight Schedule App Off
    Open E2E Desktop Browser    roles=${FF_OFFICER_FSSE}
    Set LocalStorage On Init    gladm.mock.flightForge.site    off
    Goto E2E App    protected/apps
    Wait Until Element Is Visible    css:[data-slot=apps-page]    timeout=45s
    Wait Until Element Is Visible    css:[data-slot=app-tile][data-app=fops]    timeout=15s
    Page Should Not Contain Element    css:[data-slot=app-tile][data-app=flightforge]
    # The page itself: the shell's "isn't on this site" page (Choose apps, 11 Dec 2026), nothing of the flight schedule.
    Goto E2E App    protected/flight-schedule
    App Off Heading Should Show    Flight schedule
    Page Should Not Contain Element    css:[data-slot=ff-frame]

# ------------------------------------------------------------------------------
# mission-confirms
# ------------------------------------------------------------------------------
Open New Mission For A TMR Of This Test
    [Documentation]    Mock: New mission from fixture TMR 6003. Local (writes allowed): demo.all's own TMR (its 1st
    ...                Platoon's, supported by its company), submitted and acknowledged, so its company may plan it; then
    ...                New mission from it.
    [Arguments]    &{open}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    navigate_to=protected/missions/new?tmr=6003    &{open}
        RETURN
    END
    Require Writable Target
    Open E2E Desktop Browser    &{open}
    Goto E2E App    ${EMPTY}
    ${platoon}=    Set Variable    {"id": ${LOCAL_MY_PLATOON_ID}}
    ${tmr}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${platoon}    originatingUnit=${platoon}
    ...    createdByUnit=${platoon}    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}
    Take Request Steps    ${tmr}    SUBMIT    ACKNOWLEDGE
    Goto E2E App    protected/missions/new?tmr\=${tmr}

Create Mock Mission From TMR 6003
    [Documentation]    Walks New mission from its TMR (hours and destination when empty) and creates it. Local: the
    ...                mission goes to the teardown's cleanup.
    FOR    ${i}    IN RANGE    4
        ${create}=    Count Role Elements    button    Create mission    within=main
        IF    ${create} > 0    BREAK
        Fill Empty Mission Contact Fields
        ${hours}=    Count Role Elements    spinbutton    /Takes \\(hours\\)/    within=main
        IF    ${hours} > 0
            ${value}=    Get Role Element Attribute    spinbutton    /Takes \\(hours\\)/    value    within=main
            IF    $value == ''    Fill Role Element    spinbutton    /Takes \\(hours\\)/    4    within=main
        END
        ${where}=    Count Role Elements    combobox    /^Destination/    within=main
        IF    ${where} > 0
            ${value}=    Get Role Element Attribute    combobox    /^Destination/    value    within=main
            IF    $value == ''
                Fill Role Element    combobox    /^Destination/    Camp Wilson    within=main
                Press Key Combo    Escape
            END
        END
        Click Role Element    button    Next    exact=${True}    within=main
    END
    Click Role Element    button    Create mission    within=main
    Wait For Url Pattern    /protected/missions/\\d+$    timeout=30
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Remember Created Record    mission

Add Fitting Loads
    [Documentation]    Add trucks: ticks the first ${count} trucks that fit the cargo and adds them as loads.
    [Arguments]    ${count}
    Click Role Element    button    Add trucks    within=main
    ${dialog}=    Wait For Role Element    dialog    Add trucks
    ${fits}=    Wait For Role Element    list    Fits this cargo    within=${dialog}
    FOR    ${i}    IN RANGE    ${count}
        Click Role Element    checkbox    within=${fits}    index=${i}
    END
    ${label}=    Set Variable If    ${count} == 1    Add 1 load    Add ${count} loads
    Click Role Element    button    ${label}    exact=${True}    within=${dialog}
    Verify Role Element Hidden    dialog    Add trucks

Crew The One Load
    Click Role Element    button    Assign drivers    within=main
    ${crews}=    Wait For Role Element    dialog    Assign drivers
    FOR    ${box}    IN    /^Driver of/    /^A-driver of/
        Click Role Element    combobox    ${box}    within=${crews}
        Click Role Element    option    index=0
    END
    Click Role Element    button    /^Save crews on 1 load$/    within=${crews}
    ${anyway}=    Run Keyword And Return Status    Verify Role Element Visible    button    Assign anyway    within=${crews}    timeout=3
    IF    ${anyway}    Click Role Element    button    Assign anyway    within=${crews}
    Verify Role Element Hidden    dialog    Assign drivers

Tab From Open Suggestions Lands On
    [Documentation]    #1275: with a box's suggestions open, Tab goes to the next field (not to the list or the dialog).
    [Arguments]    ${box}    ${next}    ${dialog}
    Press Keys    ${box}    CTRL+a    BACKSPACE
    Press Keys    ${box}    Sgt
    Verify Role Element Visible    option    within=${dialog}
    Press Keys    ${box}    TAB
    Element Should Be Focused    ${next}

Check Send For Approval Confirm Color
    [Arguments]    ${width}    ${height}
    Open New Mission For A TMR Of This Test    width=${width}    height=${height}    touch=${{int($width) < 768}}
    Create Mock Mission From TMR 6003
    ${next}=    Wait For Role Element    region    Next action    within=main
    Add Fitting Loads    1
    Crew The One Load
    Click Role Element    button    Send for approval    within=${next}
    # While it reads the unit's last commanders it says "Getting the commanders…"; then the dialog is drawn again.
    Wait For Role Element    alertdialog    /^Send .* for approval\\?$/
    Wait Until Keyword Succeeds    20s    250ms    Page Should Not Contain    Getting the commanders
    ${confirm}=    Wait For Role Element    alertdialog    /^Send .* for approval\\?$/
    ${send}=    Wait For Role Element    button    Send for approval    within=${confirm}
    ${c}=    Execute Javascript
    ...    const el = arguments[0];
    ...    const probe = (cls) => { const p = document.createElement('span'); p.className = cls; el.parentElement.appendChild(p); const c = getComputedStyle(p).backgroundColor; p.remove(); return c; };
    ...    return {fill: getComputedStyle(el).backgroundColor, red: probe('gl:bg-status-problem'), primary: probe('gl:bg-primary')};
    ...    ARGUMENTS    ${send}
    Should Be Equal    ${c}[fill]    ${c}[primary]    Send for approval is not the primary color.
    Should Not Be Equal    ${c}[fill]    ${c}[red]    Send for approval is the problem red.
    ${commander}=    Wait For Role Element    combobox    /^Mission commander/    within=${confirm}
    ${assistant}=    Wait For Role Element    combobox    /^Assistant mission commander/    within=${confirm}
    FOR    ${box}    ${who}    IN    ${commander}    1stLt Berger    ${assistant}    SSgt Ballard
        ${value}=    Field Value    ${box}
        IF    $value == ''
            Input Text    ${box}    ${who}
            # Close its suggestions by clicking the dialog's title: Escape closes the whole dialog (GLADM bug, local
            # feedback #9).
            ${open}=    Run Keyword And Return Status    Verify Role Element Visible    option    within=${confirm}    timeout=2
            IF    ${open}    Click Role Element    heading    /^Send .* for approval\\?$/    within=${confirm}
        END
    END
    # Filling can draw the dialog again: its parts are found afresh.
    ${confirm}=    Wait For Role Element    alertdialog    /^Send .* for approval\\?$/
    ${commander}=    Wait For Role Element    combobox    /^Mission commander/    within=${confirm}
    ${assistant}=    Wait For Role Element    combobox    /^Assistant mission commander/    within=${confirm}
    ${send}=    Wait For Role Element    button    Send for approval    within=${confirm}
    Tab From Open Suggestions Lands On    ${commander}    ${assistant}    ${confirm}
    Tab From Open Suggestions Lands On    ${assistant}    ${send}    ${confirm}
    Dialog Should Fit The Screen    ${confirm}    ${width}

Check Override Status Groups
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    protected/missions/7004    ${width}    ${height}    extra_roles=${SYSTEM_SUPPORT_ROLES}
    ELSE
        Open Sized    protected/missions    ${width}    ${height}
        Open First Listed Mission Where    ${HAS_MORE_ACTIONS_JS}    a mission menu (More actions)
        Live Should Not Write    ${MISSION_WRITES}
    END
    Click Role Element    button    /^More actions for /    within=main
    ${offered}=    Run Keyword And Return Status    Verify Role Element Visible    menuitem    Override status…    timeout=5
    Skip If    not ${is_mock} and not ${offered}    The live account's mission menu has no Override status… (System Support only).
    Click Role Element    menuitem    Override status…
    ${dialog}=    Wait For Role Element    alertdialog
    ${select}=    Labelled Control    ${dialog}    New status
    Wait Until Element Is Visible    ${select}
    ${groups}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('optgroup')].map((g) => ({label: g.getAttribute('label') || '', options: [...g.querySelectorAll('option')].map((o) => o.textContent || '')}));
    ...    ARGUMENTS    ${select}
    ${count}=    Get Length    ${groups}
    Should Be True    ${count} > 1    Override status has ${count} status group(s).
    ${labels}=    Evaluate    (lambda gs: [g['label'] for g in gs])($groups)
    ${expected}=    Evaluate    (lambda ls: [o for o in ['New and planning', 'Approval', 'On the road', 'Closed'] if o in ls])($labels)
    Should Be Equal    ${labels}    ${expected}    The groups are not in workflow order.
    FOR    ${group}    IN    @{groups}
        ${sorted}=    Evaluate    sorted($group['options'], key=lambda o: o.casefold())
        Should Be Equal    ${group}[options]    ${sorted}    ${group}[label] is not A to Z.
    END
    Dialog Should Fit The Screen    ${dialog}    ${width}
    Close With Cancel Or Escape    ${dialog}

Check Delete Loads Confirm Words
    Open New Mission For A TMR Of This Test
    Create Mock Mission From TMR 6003
    Add Fitting Loads    2
    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    checkbox    /^Select /    2    main
    Click Role Element    checkbox    /^Select /    within=main    index=0
    Click Role Element    button    /^Delete load /    within=main
    ${confirm}=    Wait For Role Element    alertdialog    /^Delete load /
    Verify Element Contains Text    [role="alertdialog"]    Its truck and crew are free again and its cargo goes back to the TMRs. A load that has already been dispatched out can't be deleted.
    Click Role Element    button    Cancel    exact=${True}    within=${confirm}
    Verify Role Element Hidden    alertdialog
    Click Role Element    checkbox    /^Select /    within=main    index=1
    Click Role Element    button    Delete 2 loads    within=main
    Verify Role Element Visible    alertdialog    Delete 2 loads?
    Verify Element Contains Text    [role="alertdialog"]    A load that has already been dispatched out can't be deleted: if one of these has, none of them is deleted.
    Verify Element Does Not Contain Text    [role="alertdialog"]    then nothing is

# ------------------------------------------------------------------------------
# mission-forms-wp117
# ------------------------------------------------------------------------------
Check Add TMRs Opens Again After A Pick
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    protected/missions/7004?tab=tmrs    ${width}    ${height}
    ELSE
        Open Sized    protected/missions    ${width}    ${height}
        Open First Listed Mission Where    ${HAS_ADD_TMRS_JS}    an Add TMRs box    query=?tab=tmrs
        Live Should Not Write    ${MISSION_WRITES}
    END
    ${tmrs}=    Wait For Role Element    region    /^TMRs/    timeout=20
    ${add}=    Wait For Role Element    combobox    /Add TMRs/    within=${tmrs}
    Click Element    ${add}
    ${listbox}=    Wait For Role Element    listbox    /Add TMRs/
    ${first}=    Wait Until Keyword Succeeds    15s    250ms    First Enabled Option    ${listbox}
    Skip If    not ${is_mock} and $first is None    The live Add TMRs list offers no TMR that can be added.
    Should Not Be Equal    ${first}    ${None}    Add TMRs offers no TMR that can be added.
    ${name}=    Execute Javascript
    ...    const s = arguments[0].querySelector('span'); return ((s || arguments[0]).textContent || '').trim();
    ...    ARGUMENTS    ${first}
    Click Element    ${first}
    ${to_add}=    Wait For Role Element    list    TMRs to add    within=${tmrs}
    Wait Until Element Contains    ${to_add}    ${name}
    Attribute Should Become    ${add}    aria-expanded    false
    Element Should Be Focused    ${add}
    Click Element    ${add}
    Attribute Should Become    ${add}    aria-expanded    true
    ${listbox}=    Wait For Role Element    listbox    /Add TMRs/
    Verify Role Element Visible    option    within=${listbox}
    # The picked TMR is not offered again.
    ${again}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('[role="option"]')].filter((o) => (o.textContent || '').includes(arguments[1])).length;
    ...    ARGUMENTS    ${listbox}    ${name}
    Should Be Equal As Integers    ${again}    0    ${name} is offered again after it was picked.

First Enabled Option
    [Documentation]    The first option in the list that is not aria-disabled; None when the list has only disabled ones.
    [Arguments]    ${listbox}
    ${state}=    Execute Javascript
    ...    const all = [...arguments[0].querySelectorAll('[role="option"]')];
    ...    if (all.length === 0) return 'WAIT';
    ...    return all.find((o) => o.getAttribute('aria-disabled') !== 'true') || null;
    ...    ARGUMENTS    ${listbox}
    Should Not Be Equal    ${state}    WAIT    The list has no options yet.
    RETURN    ${state}

Check New Mission Takes Lines Up With Leaves
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    protected/missions/new?tmr=6003    ${width}    ${height}
    ELSE
        Open Sized    protected/missions?bin=1    ${width}    ${height}
        Skip If Live Page Denied    Missions
        ${plan}=    Run Keyword And Return Status    Wait For Role Element    link    /^Plan a mission for /    within=main    timeout=30
        Skip If    not ${plan}    The live missions Inbox has no TMR to plan.
        ${href}=    Get Role Element Attribute    link    /^Plan a mission for /    href    within=main
        ${path}=    Evaluate    re.search(r'protected/missions/new\\?tmr=\\d+', $href).group(0)    modules=re
        Goto E2E App    ${path}
    END
    ${hours}=    Set Variable    ${NONE}
    FOR    ${i}    IN RANGE    3
        ${shown}=    Run Keyword And Return Status    Verify Role Element Visible    spinbutton    /Takes \\(hours\\)/    within=main    timeout=3
        IF    ${shown}    BREAK
        Click Role Element    button    Next    exact=${True}    within=main
    END
    ${hours}=    Verify Role Element Visible    spinbutton    /Takes \\(hours\\)/    within=main
    ${date}=    Wait For Role Element    textbox    /^Leaves.*date/    within=main
    Takes Should Line Up With Leaves    ${hours}    ${date}    ${True}

Takes Should Line Up With Leaves
    [Documentation]    Side by side: the same top (and height); one column: Takes under Leaves.
    [Arguments]    ${hours}    ${date}    ${same_height}
    ${h}=    Element Box    ${hours}
    ${d}=    Element Box    ${date}
    IF    ${h}[x] > ${d}[right]
        Should Be True    abs(${h}[y] - ${d}[y]) <= 1    Takes (hours) does not line up with Leaves (top ${h}[y] vs ${d}[y]).
        IF    ${same_height}
            Should Be True    abs(${h}[height] - ${d}[height]) <= 1    Takes (hours) and Leaves differ in height.
        END
    ELSE
        Should Be True    ${h}[y] > ${d}[bottom]    In one column Takes (hours) is not under Leaves.
    END

Check Edit Details Focus Ring And Priority
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    protected/missions/7008    ${width}    ${height}
    ELSE
        Open Sized    protected/missions    ${width}    ${height}
        Open First Listed Mission Where    ${HAS_EDIT_DETAILS_JS}    Edit details
        Live Should Not Write    ${MISSION_WRITES}
    END
    ${priority}=    Execute Javascript
    ...    const h = [...document.querySelectorAll('main header')].find((x) => x.querySelector('h1'));
    ...    return !!h && /Priority /.test(h.innerText);
    Should Be True    ${priority}    The mission's header line does not say its priority.
    Click Role Element    button    Edit details
    ${sheet}=    Wait For Role Element    dialog    /Edit details of/
    Settle Animations
    ${form}=    Wait For Role Element    form    Mission details    within=${sheet}
    ${date}=    Wait For Role Element    textbox    /^Leaves.*date/    within=${sheet}
    Focus Element By Script    ${date}
    Press Key Combo    Shift+Tab
    Press Key Combo    Tab
    Element Should Be Focused    ${date}
    ${f}=    Element Box    ${form}
    ${d}=    Element Box    ${date}
    Should Be True    ${d}[x] - ${f}[x] >= 4    The focused field's ring is cut off on the left (${d}[x] - ${f}[x] px of room).
    ${hours}=    Wait For Role Element    spinbutton    /Takes \\(hours\\)/    within=${sheet}
    ${h}=    Element Box    ${hours}
    IF    ${h}[x] > ${d}[right]
        Should Be True    abs(${h}[y] - ${d}[y]) <= 1    Takes (hours) does not line up with Leaves in Edit details.
    END
    Press Key Combo    Escape

Check Cargo On Load All Lines Header
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        # M-1004 (In planning) with a second TMR of two cargo lines (mock T6002: ISO container, quadcons).
        Open Sized    protected/missions/7004?tab=tmrs    ${width}    ${height}
        ${tmrs}=    Wait For Role Element    region    /^TMRs/
        Fill Role Element    combobox    /Add TMRs/    Quadcon    within=${tmrs}
        Click Role Element    option    /Quadcon/    index=0
        Click Role Element    button    /^Add .* to M-1004$/    within=${tmrs}
        Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    list    TMRs to add    0    ${tmrs}
        Click Role Element    tab    /^Loads/
    ELSE
        Open Sized    protected/missions    ${width}    ${height}
        Open First Listed Mission Where    ${HAS_CARGO_ON_LOAD_JS}    a load with Cargo on load    query=?tab=loads
        Live Should Not Write    ${MISSION_WRITES}
    END
    Click Role Element    button    /^Cargo on load /    index=0
    ${dialog}=    Wait For Role Element    dialog    /^Cargo on load /
    ${all}=    Run Keyword And Return Status    Verify Role Element Visible    checkbox
    ...    /^All lines \\(\\d+\\), all that is left of each$/    within=${dialog}    timeout=10
    Skip If    not ${is_mock} and not ${all}    The first live load's cargo has one line, so Cargo on load has no All lines row.
    Should Be True    ${all}    Cargo on load has no All lines row.
    ${sizes}=    Execute Javascript
    ...    const d = arguments[0]; const row = d.querySelector('[data-testid="cargo-all-lines"]');
    ...    const line = [...d.querySelectorAll('input[type="checkbox"], [role="checkbox"]')].find((c) => !row.contains(c));
    ...    return {all: parseFloat(getComputedStyle(row.querySelector('label')).fontSize), line: line ? parseFloat(getComputedStyle(line.parentElement).fontSize) : null, border: getComputedStyle(row).borderBottomWidth};
    ...    ARGUMENTS    ${dialog}
    Should Not Be Equal    ${sizes}[line]    ${None}    Cargo on load lists no cargo line under All lines.
    Should Be True    ${sizes}[all] < ${sizes}[line]    All lines (${sizes}[all]px) is not smaller than a line (${sizes}[line]px).
    Should Be Equal    ${sizes}[border]    1px    All lines has no divider under it.
    Press Key Combo    Escape

# ------------------------------------------------------------------------------
# mission-page-polish, mission-status-chips
# ------------------------------------------------------------------------------
Mission Header
    ${header}=    Execute Javascript
    ...    return [...document.querySelectorAll('main header')].find((h) => h.querySelector('h1')) || null;
    Should Not Be Equal    ${header}    ${None}    The mission page has no header with its heading.
    RETURN    ${header}

Check Mission Menu In Header
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    protected/missions/7009    ${width}    ${height}
        Verify Role Element Visible    heading    /M-1009/    level=1    within=main
        ${number}=    Set Variable    M-1009
    ELSE
        Open Sized    protected/missions    ${width}    ${height}
        Open First Listed Mission Where    ${HAS_MORE_ACTIONS_JS}    a mission menu (More actions)
        Live Should Not Write    ${MISSION_WRITES}
        ${label}=    Get Role Element Attribute    button    /^More actions for /    aria-label    within=main
        ${number}=    Evaluate    $label.replace('More actions for ', '', 1)
    END
    ${header}=    Mission Header
    ${more}=    Wait For Role Element    button    More actions for ${number}    exact=${True}    within=${header}
    # One menu for the mission: none on the workflow bar above the TMRs.
    Role Count Should Be    button    More actions for ${number}    1    main
    Element Should End Inside Width    ${more}    ${width}    The menu button
    Click Element    ${more}
    ${offered}=    Run Keyword And Return Status    Verify Role Element Visible    menuitem    Delete mission…    timeout=5
    IF    not ${is_mock} and not ${offered}
        Log    Live: ${number}'s menu has no Delete mission… (the server offers it for some missions only); the menu's place is checked.    WARN
        Press Key Combo    Escape
        RETURN
    END
    Click Role Element    menuitem    Delete mission…
    ${dialog}=    Wait For Role Element    alertdialog
    Verify Element Contains Text    [role="alertdialog"]    Delete mission ${number}?
    Verify Element Contains Text    [role="alertdialog"]    its TMRs go back to be planned again (they are not deleted)
    ${disabled}=    Get Role Element Attribute    button    Delete mission    disabled    exact=${True}    within=${dialog}
    Should Not Be Equal    ${disabled}    ${None}    Delete mission is not disabled before a reason is given.
    Click Role Element    button    Cancel    exact=${True}    within=${dialog}
    Verify Role Element Hidden    alertdialog

Check Add A Load Lists Vehicle Combinations
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    protected/missions/7004    ${width}    ${height}
    ELSE
        Open Sized    protected/missions    ${width}    ${height}
        Open First Listed Mission Where    ${HAS_ADD_A_LOAD_JS}    Add a load
        Live Should Not Write    ${MISSION_WRITES}
    END
    Click Role Element    button    Add a load    exact=${True}    within=main    index=0
    ${dialog}=    Wait For Role Element    dialog
    Click Role Element    combobox    /Vehicle combination/    within=${dialog}
    ${listed}=    Run Keyword And Return Status    Verify Role Element Visible    option    timeout=10
    IF    not ${is_mock} and not ${listed}
        ${none}=    Run Keyword And Return Status    Verify Element Contains Text    [role="dialog"]    Your unit has no combination that matches.    timeout=2
        Skip If    ${none}    The live account's unit (and the units below it) hold no vehicle combination, so there is nothing to list.
    END
    Should Be True    ${listed}    Add a load lists no vehicle combination.
    Verify Element Does Not Contain Text    [role="dialog"]    Your unit has no combination that matches.    timeout=2
    Press Key Combo    Escape
    Close With Cancel Or Escape    ${dialog}

Check Mission Status Chips
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    protected/missions/7004?tab=steps    ${width}    ${height}
    ELSE
        Open Sized    protected/missions    ${width}    ${height}
        Open First Listed Mission Where    ${HAS_NEXT_CHIPS_JS}    a status that can go further    query=?tab=steps
    END
    ${chips}=    Get WebElement    css:main [data-testid="mission-status-chips"]
    Scroll Element Into View    ${chips}
    ${now}=    Get WebElement    css:main [data-testid="mission-status-chips"] [data-testid="mission-status-now"]
    Wait Until Element Is Visible    ${now}
    Element Attribute Value Should Be    ${now}    aria-current    step
    ${next}=    Wait For Role Element    list    Can go next    within=${chips}
    ${rights}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('li, [role="listitem"]')].map((c) => c.getBoundingClientRect().right);
    ...    ARGUMENTS    ${next}
    ${count}=    Get Length    ${rights}
    Should Be True    ${count} > 0    Can go next lists no status.
    FOR    ${right}    IN    @{rights}
        Should Be True    ${right} <= int(${width})    A chip ends at ${right}px, past the ${width}px screen.
    END
    ${steps}=    Execute Javascript    return /Step \\d+ of \\d+/.test(document.querySelector('main').innerText);
    Should Not Be True    ${steps}    The mission page still says "Step N of N".
    Role Count Should Be    list    Mission steps    0    main
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 0    The page scrolls sideways by ${over}px.

# ------------------------------------------------------------------------------
# missions-active-vs-road, missions-created-by-me, missions-graduate, missions-new-why
# ------------------------------------------------------------------------------
Last Missions Status Ask
    [Documentation]    The statusId values of the last GET …/missions that asked by status (captured by the fetch monitor).
    ${ask}=    Execute Javascript
    ...    const asks = ((window.__gladmE2E && window.__gladmE2E.fetches) || []).filter((f) => f.method === 'GET')
    ...      .map((f) => new URL(f.url, location.href)).filter((u) => /\\/missions$/.test(u.pathname) && u.searchParams.has('statusId'))
    ...      .map((u) => u.searchParams.getAll('statusId').flatMap((v) => v.split(',')));
    ...    return asks.length ? asks[asks.length - 1] : null;
    Should Not Be Equal    ${ask}    ${None}    The Missions list has not asked for missions by status yet.
    RETURN    ${ask}

Check On The Road And Active Status Asks
    [Arguments]    ${width}    ${height}
    Open Sized    protected/missions?road=true    ${width}    ${height}    runtime_monitors=${True}
    Skip If Live Page Denied    Missions
    Verify Role Element Visible    heading    Missions    exact=${True}    level=1    timeout=30
    ${road}=    Wait Until Keyword Succeeds    20s    500ms    Last Missions Status Ask
    FOR    ${id}    IN    250    370
        Should Contain    ${road}    ${id}    On the road does not ask for status ${id}.
    END
    FOR    ${id}    IN    @{NOT_MOVING_STATUSES}
        Should Not Contain    ${road}    ${id}    On the road asks for status ${id}, which is not moving.
    END
    Goto E2E App    protected/missions?active=true
    ${active}=    Wait Until Keyword Succeeds    20s    500ms    Last Missions Status Ask
    FOR    ${id}    IN    @{NOT_MOVING_STATUSES}    250    370
        Should Contain    ${active}    ${id}    Active does not ask for status ${id}.
    END

Check Created By Me
    [Arguments]    ${width}    ${height}    ${mobile}
    ${is_mock}=    Is Mock Mode
    Open Sized    protected/missions    ${width}    ${height}
    Skip If Live Page Denied    Missions
    ${listed}=    Run Keyword And Return Status    Main Text Should Match Line    ^\\d+–\\d+ of \\d+    timeout=30s
    Skip If    not ${is_mock} and not ${listed}    The live Missions list shows no missions.
    ${range}=    Main Text Matching    ^\\d+–\\d+ of \\d+
    ${total}=    Evaluate    int(re.search(r'of (\\d+)', $range).group(1))    modules=re
    IF    ${mobile}
        Click Role Element    button    /^Filters/    within=main
        ${filters}=    Wait For Role Element    dialog    Filters
        Click Role Element    button    Created by me    within=${filters}
        Click Role Element    button    /^Show|^Done$/    within=${filters}
    ELSE
        Click Role Element    button    Created by me    within=main
        ${mine}=    Wait For Role Element    button    Created by me    within=main
        Attribute Should Become    ${mine}    aria-pressed    true
    END
    Wait For Url Pattern    [?&]mine=true
    IF    ${is_mock}
        Main Text Should Match Line    ^1–3 of 3
        Should Be True    ${total} > 3    The whole list (${total}) is not more than the 3 the mock user made.
        Verify Role Element Visible    link    M-1001    exact=${True}    within=main
        Role Count Should Be    link    M-1004    0    main
    ELSE
        ${narrowed}=    Run Keyword And Return Status    Main Text Should Match Line    ^\\d+–\\d+ of \\d+    timeout=15s
        IF    ${narrowed}
            ${range}=    Main Text Matching    ^\\d+–\\d+ of \\d+
            ${mine_total}=    Evaluate    int(re.search(r'of (\\d+)', $range).group(1))    modules=re
            Should Be True    ${mine_total} <= ${total}    Created by me lists more (${mine_total}) than the whole list (${total}).
        ELSE
            Log    Live: the account made none of the missions it can see.    WARN
        END
    END
    # A reload keeps it (the link holds it).
    Reload Page
    Wait For App Shell
    Wait For Url Pattern    [?&]mine=true
    IF    ${is_mock}    Main Text Should Match Line    ^1–3 of 3    timeout=20s

Check Missions Menu Opens The New List
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    navigate_to=protected/today
    ${simplified}=    Is Simplified Navigation
    IF    ${simplified}
        Click Role Element    button    Missions    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
        Wait Until Element Is Visible    css:[data-slot="section-tabs"]    timeout=10s
        ${scope}=    Set Variable    [data-slot="section-tabs"]
    ELSE
        ${rail}=    Run Keyword And Return Status    Verify Role Element Visible    button    Transport    exact=${True}
        ...    within=nav[aria-label="Main"] [data-slot="rail"]    timeout=10
        Skip If    not ${is_mock} and not ${rail}    The live account's rail has no Transport.
        Open Desktop Rail Flyout    Transport
        Expand All Flyout Groups
        ${scope}=    Set Variable    [data-slot="nav-flyout"]
    END
    ${search}=    Run Keyword And Return Status    Verify Role Element Visible    link    Search missions    within=${scope}    timeout=5
    Skip If    not ${is_mock} and not ${search}    The live account's menu has no Search missions.
    ${href}=    Get Role Element Attribute    link    Search missions    href    within=${scope}
    Should Match Regexp    ${href}    /protected/missions$
    Click Role Element    link    Missions    exact=${True}    within=${scope}
    Wait For Url Pattern    /protected/missions\\?bin=1$
    Verify Role Element Visible    heading    Missions    exact=${True}    level=1    within=main    timeout=30
    Main Text Should Match Line    of \\d+ TMRs to plan|No TMRs are waiting    timeout=30s

Check Old Missions Address Forwards
    [Arguments]    ${old}    ${next}
    Open E2E Desktop Browser
    Goto E2E App    ${old}
    Skip If Live Page Denied    Missions
    Wait For Url Pattern    ${next}
    Verify Role Element Visible    heading    Missions    exact=${True}    level=1    within=main    timeout=30

Check Missions List Parity
    [Arguments]    ${width}    ${height}    ${mobile}
    Open Sized    protected/missions    ${width}    ${height}
    Skip If Live Page Denied    Missions
    # Bins with counts, status and text search. Phones: the bins are one drop-down; status waits behind Filters.
    IF    ${mobile}
        ${bin}=    Wait For Role Element    combobox    Bin    exact=${True}    within=main    timeout=30
        ${options}=    Execute Javascript    return [...arguments[0].querySelectorAll('option')].map((o) => o.textContent.trim());    ARGUMENTS    ${bin}
        ${all}=    Evaluate    (lambda os, re=re: any(re.match(r'^All \\(\\d+\\)$', o) for o in os))($options)    modules=re
        Should Be True    ${all}    The Bin drop-down has no "All (N)": ${options}
        ${inbox}=    Evaluate    (lambda os: any(o.startswith('Inbox') for o in os))($options)
        Should Be True    ${inbox}    The Bin drop-down has no Inbox: ${options}
    ELSE
        Verify Role Element Visible    radio    /^All \\(\\d+\\)$/    within=main    timeout=30
        Verify Role Element Visible    radio    /^Inbox/    within=main
        Verify Role Element Visible    combobox    Status    exact=${True}    within=main
    END
    Verify Role Element Visible    searchbox    /Search/    within=main
    # Sort and Export to Excel, CSV and PDF.
    Verify Role Element Visible    combobox    Sort by    exact=${True}    within=main
    ${menu}=    Set Variable If    ${mobile}    More actions    Export
    Click Role Element    button    ${menu}    exact=${True}    within=main
    Verify Role Element Visible    menuitem    /Excel.*\\(\\.xlsx\\)/
    Verify Role Element Visible    menuitem    /CSV.*\\(\\.csv\\)/
    Verify Role Element Visible    menuitem    /PDF.*\\(\\.pdf\\)/
    Press Key Combo    Escape
    # Every Search Missions criterion is in More filters (#1114: Include sub-units beside Status).
    IF    ${mobile}
        Click Role Element    button    /^Filters/    within=main
        ${filters}=    Wait For Role Element    dialog    Filters
        Verify Role Element Visible    combobox    Status    exact=${True}    within=${filters}
        Verify Role Element Visible    checkbox    Include sub-units    within=${filters}
        Click Role Element    button    /^More filters/    within=${filters}
    ELSE
        Verify Role Element Visible    checkbox    Include sub-units    within=main
        Click Role Element    button    /^More filters/    within=main
    END
    ${sheet}=    Wait For Role Element    dialog    More filters
    FOR    ${name}    IN    @{MORE_FILTERS_TEXTBOXES}
        Verify Role Element Visible    textbox    ${name}    within=${sheet}
    END
    FOR    ${name}    IN    Tracking type    Priority    Files
        Verify Role Element Visible    combobox    ${name}    within=${sheet}
    END
    Role Count Should Be    checkbox    Include sub-units    0    ${sheet}
    ${from}=    Labelled Control    ${sheet}    Departure from (Z)
    Wait Until Element Is Visible    ${from}
    ${to}=    Labelled Control    ${sheet}    Arrival to (Z)
    Wait Until Element Is Visible    ${to}
    Press Key Combo    Escape
    IF    not ${mobile}
        # The old tables' column chooser and density: Table settings.
        Click Role Element    button    Table settings    within=main
        ${settings}=    Wait For Role Element    dialog    Table settings
        Verify Role Element Visible    checkbox    Destination    within=${settings}
        Verify Role Element Visible    radio    Compact    within=${settings}
        Press Key Combo    Escape
        Verify Role Element Visible    table    /missions$/    within=main
    END

Check Missions Inbox Parity
    Open E2E Desktop Browser    navigate_to=protected/missions?bin=1
    Skip If Live Page Denied    Missions
    Main Text Should Match Line    of \\d+ TMRs to plan|No TMRs are waiting    timeout=30s
    Verify Role Element Visible    searchbox    /Search/    within=main
    ${sort}=    Wait For Role Element    combobox    Sort by    exact=${True}    within=main
    ${options}=    Execute Javascript    return [...arguments[0].querySelectorAll('option')].map((o) => o.textContent.trim());    ARGUMENTS    ${sort}
    FOR    ${option}    IN    Priority, most urgent first    Pickup soonest first    Delivery soonest first    TMR #
        Should Contain    ${options}    ${option}    Sort by has no "${option}".
    END
    # The TMR number opens the request page; Plan a mission opens the new-mission page.
    ${tmrs}=    Count Role Elements    link    /^T\\d{6}-\\d{4}$/    within=main
    IF    ${tmrs} > 0
        ${href}=    Get Role Element Attribute    link    /^T\\d{6}-\\d{4}$/    href    within=main
        Should Match Regexp    ${href}    /protected/requests/\\d+$
    END
    ${plans}=    Count Role Elements    link    /^Plan a mission for /    within=main
    IF    ${plans} > 0
        ${href}=    Get Role Element Attribute    link    /^Plan a mission for /    href    within=main
        Should Match Regexp    ${href}    /protected/missions/new\\?tmr=\\d+$
    END

Check New Mission Explains An Unaddable TMR
    Open E2E Desktop Browser    navigate_to=protected/missions/new
    ${add}=    Wait For Role Element    combobox    /Add a TMR/    within=main    timeout=30
    Click Element    ${add}
    Fill Role Element    combobox    /Add a TMR/    T261014-0105    within=main
    ${option}=    Wait For Role Element    option    /T261014-0105/    within=main
    Attribute Should Become    ${option}    aria-disabled    true
    # The number once in the option (then a short reason), once in the note; the link says "Open it".
    ${text}=    Get Text    ${option}
    Should Match Regexp    ${text}    ^\\s*T261014-0105\\s*Submitted · needs review by 1st MLG first\\s*$
    Press Keys    ${add}    ESCAPE
    Verify Role Element Visible    heading    TMRs on this mission (0)    within=main
    ${note}=    Wait For Role Element    list    TMRs that can't go on this mission    within=main
    Wait Until Element Contains    ${note}    T261014-0105 is Submitted. It needs to be reviewed by 1st MLG before it can go on a mission.
    ${link}=    Wait For Role Element    link    within=${note}
    ${link_text}=    Get Text    ${link}
    Should Match Regexp    ${link_text}    ^\\s*Open it\\s*\\(T261014-0105\\)\\s*$
    Run Accessibility Audit    include_selector=main
    Click Role Element    link    Open it (T261014-0105)    within=${note}
    Wait For Url Pattern    /protected/requests/6015$

# ------------------------------------------------------------------------------
# network-routes
# ------------------------------------------------------------------------------
Draw Network Box
    [Documentation]    Clicks four corners on a clear part of the map: halfway between Pendleton airfield and Miramar when both
    ...                have their own markers, else the first band down the middle whose corners all hit the map.
    ${corners}=    Execute Javascript
    ...    const named = (re) => [...document.querySelectorAll('button')].find((b) => re.test(b.getAttribute('aria-label') || b.textContent || ''));
    ...    const p = named(/^5: Pendleton airfield/), m = named(/^6: Miramar/);
    ...    let at = null;
    ...    if (p && m) { const a = p.getBoundingClientRect(), b = m.getBoundingClientRect(); at = {x: (a.x + b.x) / 2 + 10, y: (a.y + b.y) / 2 + 10}; }
    ...    const el = document.querySelector('canvas.maplibregl-canvas'); const r = el.getBoundingClientRect(); const d = Math.min(50, r.width / 6);
    ...    const tries = [...(at ? [at] : []), ...Array.from({length: 12}, (_, i) => ({x: r.left + r.width / 2, y: r.top + r.height * (0.25 + i * 0.05)}))];
    ...    for (const t of tries) { const pts = [[t.x - d, t.y - d], [t.x + d, t.y - d], [t.x + d, t.y + d], [t.x - d, t.y + d]]; if (pts.every(([x, y]) => document.elementFromPoint(x, y) === el)) return pts; }
    ...    return null;
    Should Not Be Equal    ${corners}    ${None}    No clear part of the map to draw on.
    FOR    ${corner}    IN    @{corners}
        Mouse Click At Point    ${corner}[0]    ${corner}[1]
    END

Check Network Routes Walk
    [Arguments]    ${width}    ${height}    ${touch}
    Open Sized    protected/route-planner?tab=network    ${width}    ${height}    touch=${touch}
    ${routes}=    Verify Role Element Attached    region    Routes    exact=${True}    timeout=60
    Scroll Element Into View    ${routes}
    ${colors}=    Wait For Role Element    list    Route colors    within=${routes}
    Wait Until Element Contains    ${colors}    Ground (roads)
    # One place: its routes, listed and drawn.
    ${from}=    Wait For Role Element    combobox    From    exact=${True}    within=${routes}
    Select From List By Label    ${from}    Pendleton airfield
    Verify Role Element Visible    heading    From Pendleton airfield    within=${routes}    timeout=30
    Verify Element Contains Text    [data-slot="routes-list"] button    km
    Verify Element Contains Text    [data-slot="routes-none"]    inside stay-out area
    Page Should Not Scroll Sideways
    # A second place: one route.
    ${to}=    Wait For Role Element    combobox    To    exact=${True}    within=${routes}
    Select From List By Label    ${to}    Miramar
    Verify Element Contains Text    [data-slot="routes-pair"]    Pendleton airfield to Miramar
    Verify Element Contains Text    [data-slot="routes-pair"]    Ground.*km    is_regex=${True}
    Run Accessibility Audit    include_selector=[data-slot="network-routes"]
    Click Role Element    button    Hide routes    within=${routes}
    ${all}=    Wait For Role Element    checkbox    Show all routes    within=${routes}
    ${checked}=    Execute Javascript    return arguments[0].checked === true || arguments[0].getAttribute('aria-checked') === 'true';    ARGUMENTS    ${all}
    IF    not ${checked}    Click Element    ${all}
    # Zoomed out, the places show as count markers (#864): tap one to zoom in until both have their own markers.
    FOR    ${i}    IN RANGE    4
        ${p}=    Count Role Elements    button    /^5: Pendleton airfield/
        ${m}=    Count Role Elements    button    /^6: Miramar/
        IF    ${p} > 0 and ${m} > 0    BREAK
        ${count}=    Execute Javascript
        ...    return [...document.querySelectorAll('[data-slot="gladm-map-node-count"]')].find((el) => el.getClientRects().length > 0 && getComputedStyle(el).visibility !== 'hidden') || null;
        IF    $count is None    BREAK
        Click Element    ${count}
        Sleep    1s
    END
    # Draw a stay-out area: the routes it would change stand out as it is drawn.
    Click Role Element    button    Draw area
    ${bar}=    Wait For Role Element    group    Drawing a stay-out area
    Draw Network Box
    Css Text Should Match    [data-slot="draw-preview"]    ^(Would change \\d+ of \\d+ routes|Changes none of the \\d+ routes)\\.$
    Click Role Element    button    Finish    exact=${True}    within=${bar}
    Verify Element Contains Text    [data-slot="network-note"]    Area added.
    # Worked out again while you watch.
    Verify Element Contains Text    [data-slot="routes-progress"]    Recalculating
    Verify Element Contains Text    [data-slot="routes-changed"]    route.? changed    timeout=30    is_regex=${True}
    Click Role Element    button    /Keep new routes|Done/    within=[data-slot="routes-changed"]
    Wait Until Page Does Not Contain Element    css:[data-slot="routes-changed"]    timeout=10s
    Page Should Not Scroll Sideways
    # Undo takes the area away (and the routes are worked out again).
    Click Role Element    button    Undo    within=[data-slot="network-note"]
    Verify Element Contains Text    [data-slot="network-note"]    Removed Stay-out area

Check Plan Network UX
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Sized    protected/route-planner?tab=network    ${width}    ${height}
    Skip If Live Page Denied    the route planner
    ${needs}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="needs-you"]    timeout=60s
    Should Be True    ${is_mock} == False or ${needs}    Ready to plan? (needs-you) is not shown.
    FOR    ${name}    IN    Distance    Plan network    Threats
        ${tab}=    Wait For Role Element    tab    ${name}    exact=${True}
        ${lines}=    Execute Javascript
        ...    const el = arguments[0]; const line = parseFloat(getComputedStyle(el).lineHeight) || 20; return el.scrollHeight / line;
        ...    ARGUMENTS    ${tab}
        Should Be True    ${lines} < 2.5    The ${name} tab runs over one line (${lines} lines).
    END
    IF    ${needs}
        Verify Role Element Visible    heading    Fix these    exact=${True}    within=[data-slot="needs-you"]
        Verify Role Element Attached    heading    /Check these/    within=[data-slot="needs-you"]
    END
    IF    ${is_mock}
        ${fixes}=    Wait For Role Element    list    Fix these    within=[data-slot="needs-you"]
        Verify Role Element Visible    button    Set its grid    within=${fixes}
        Verify Role Element Visible    button    Remove area "Impact area"    within=${fixes}
        Verify Element Contains Text    [data-slot="place-chips-note"]    Numbers match the map markers.
        Verify Role Element Attached    button    /Unit 1\\/5/
    ELSE IF    ${needs}
        # Every fix is a button (no colour-only or text-only fixes).
        ${fixes}=    Wait For Role Element    list    Fix these    within=[data-slot="needs-you"]
        Verify Role Element Visible    button    within=${fixes}
    END
    # Markers never overlap; places too close at this zoom are one count marker (#864).
    ${shown}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    60s    500ms    Execute Javascript
    ...    if (![...document.querySelectorAll('[data-slot="gladm-map-node"], [data-slot="gladm-map-node-count"]')].some((el) => el.getClientRects().length > 0)) throw new Error('no marker yet');
    Skip If    not ${is_mock} and not ${shown}    The live account's network shows no places on the map.
    Should Be True    ${shown}    The network's places are not on the map.
    Sleep    0.5s
    ${markers}=    Execute Javascript
    ...    const els = [...document.querySelectorAll('[data-slot="gladm-map-node"], [data-slot="gladm-map-node-count"]')];
    ...    const shown = els.filter((el) => getComputedStyle(el).visibility !== 'hidden');
    ...    const counts = shown.filter((el) => el.dataset.slot === 'gladm-map-node-count');
    ...    const boxes = shown.map((el) => { const r = el.getBoundingClientRect(); return {x: r.x, y: r.y, w: r.width, h: r.height + (counts.includes(el) ? 0 : 10)}; });
    ...    const overlaps = [];
    ...    for (let i = 0; i < boxes.length; i++) for (let j = i + 1; j < boxes.length; j++) { const a = boxes[i], b = boxes[j]; if (!(a.x + a.w <= b.x + 2 || b.x + b.w <= a.x + 2 || a.y + a.h <= b.y + 2 || b.y + b.h <= a.y + 2)) overlaps.push((i + 1) + ' and ' + (j + 1)); }
    ...    return {places: els.length - counts.length, shownFor: shown.length - counts.length + counts.reduce((s, el) => s + Number(el.textContent), 0), overlaps: overlaps};
    IF    ${is_mock}
        Should Be True    ${markers}[places] > 1    The network shows ${markers}[places] place(s) on the map.
    END
    Should Be Equal As Integers    ${markers}[shownFor]    ${markers}[places]    Not every place is shown by its own marker or in a count.
    Should Be Empty    ${markers}[overlaps]    Map markers overlap.
    Run Accessibility Audit    include_selector=[data-slot="route-panel"]

# ------------------------------------------------------------------------------
# plan-playback (mock only)
# ------------------------------------------------------------------------------
Playback Row
    [Arguments]    ${id}
    RETURN    [data-slot="plan-unit-row"][data-entity="${id}"]

Playback Symbol
    [Arguments]    ${id}
    RETURN    [data-slot="pp-unit"][data-entity="${id}"]

Check Plan Playback
    [Arguments]    ${width}    ${height}
    Open Sized    protected/dev/plan-playback    ${width}    ${height}    touch=${False}    theme=light
    Verify Role Element Visible    heading    Plan playback    exact=${True}    level=1    timeout=30
    # The map: four units placed (the fifth has no position and says so in the list).
    Wait Until Element Is Visible    css:[data-slot="plan-map"] canvas.maplibregl-canvas    timeout=30s
    Wait Until Page Contains Element    css:[data-slot="plan-map"] [data-playback-units="4"]    timeout=30s
    Css Count Should Be    [data-slot="plan-map"] [data-slot="pp-unit"]    4
    ${aav}=    Playback Row    aav
    Verify Element Contains Text    ${aav}    no position in the plan
    Css Text Should Be    [data-slot="plan-dtg"]    200600Z NOV 26
    Css Text Should Be    [data-slot="plan-phase"]    Phase I: Assemble, D-1
    # Play: time moves; Pause: it holds.
    ${timeline}=    Set Variable    [data-slot="plan-timeline"]
    Click Role Element    button    Play    exact=${True}    within=${timeline}
    Attribute Should Become    css:${timeline}    data-playing    forward
    Wait Until Keyword Succeeds    10s    250ms    Element Text Should Not Be    css:[data-slot="plan-dtg"]    200600Z NOV 26
    Click Role Element    button    Pause    exact=${True}    within=${timeline}
    Attribute Should Become    css:${timeline}    data-playing    stopped
    ${held}=    Get Text    css:[data-slot="plan-dtg"]
    Sleep    0.7s
    Element Text Should Be    css:[data-slot="plan-dtg"]    ${held}
    # Scrub to half way through 1/7's road march: it moves on the map and the list says so.
    ${slider}=    Wait For Role Element    slider    Plan view time
    ${at}=    Evaluate    int(datetime.datetime(2026, 11, 20, 6, tzinfo=datetime.timezone.utc).timestamp() * 1000) + 23 * 3600000    modules=datetime
    Set Slider Value    ${slider}    ${at}
    Css Text Should Be    [data-slot="plan-dtg"]    210500Z NOV 26
    Css Text Should Be    [data-slot="plan-phase"]    Phase II: Move, D-Day
    ${inf}=    Playback Row    inf
    Verify Element Contains Text    ${inf}    1/7: moving, Road march to AA DOG (50% done)
    ${inf_symbol}=    Playback Symbol    inf
    Attribute Should Become    css:${inf_symbol}    data-whereabouts    moving
    # Page Down: the next event (CLB-7 starts its push at 210600Z).
    Focus Element By Script    ${slider}
    Press Keys    ${slider}    PAGE_DOWN
    Css Text Should Be    [data-slot="plan-dtg"]    210600Z NOV 26
    ${clb}=    Playback Row    clb
    Verify Element Contains Text    ${clb}    CLB-7: moving, Push to LRP 1
    # Local clock: the same moment in PST (U).
    Click Role Element    radio    /^Local/
    Css Text Should Be    [data-slot="plan-dtg"]    202200U NOV 26
    # Map -> list and timeline: choose CLB-7's symbol.
    ${clb_symbol}=    Playback Symbol    clb
    Click Element    css:${clb_symbol}
    Attribute Should Become    css:${clb_symbol}    aria-pressed    true
    Attribute Should Become    css:${clb}    data-selected    true
    Css Count Should Be    [data-slot="plan-event-mark"][data-selected="true"]    3
    Run Accessibility Audit    include_selector=main    exclude_selector=.maplibregl-canvas-container, .maplibregl-ctrl
    Main Should Not Scroll Sideways

# ------------------------------------------------------------------------------
# plan-the-move (mock only)
# ------------------------------------------------------------------------------
Open Plan The Move
    [Documentation]    Light theme, a new plan worked out in 3 reads of the mock, then the page at a size.
    [Arguments]    ${path}    ${width}=1440    ${height}=900
    Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    theme=light
    Set LocalStorage On Init    gladm.mock.planMove.reads    3
    Goto E2E App    ${path}

Plan Move Checked
    Run Accessibility Audit    include_selector=main

Check Plan The Move Flow
    Open Plan The Move    protected/plans/move
    Verify Role Element Visible    heading    Plans    exact=${True}    level=1    timeout=30
    Css Count Should Be    [data-slot="move-plans"] tbody tr    4
    Plan Move Checked
    Click Role Element    link    Plan the move    exact=${True}
    Css Count Should Be    [data-slot="build-lines"] > li    5
    Verify Role Element Visible    region    Ready to plan?
    ${steps}=    Wait For Role Element    navigation    Steps    exact=${True}
    ${step}=    Execute Javascript    const s = arguments[0].querySelector('[aria-current="step"]'); return s ? s.textContent : '';    ARGUMENTS    ${steps}
    Should Contain    ${step}    Build
    Plan Move Checked
    Fill Role Element    textbox    Plan name    Steel Atoll resupply
    Click Role Element    button    Make the plan
    Verify Role Element Visible    heading    Working out the plan
    Verify Element Contains Text    [data-slot="move-elapsed"]    of up to 5 min
    Plan Move Checked
    Css Text Should Be    [data-slot="move-sentence"]    This plan gets 46% of what is needed there, and 23% on time.    timeout=30s
    Css Count Should Be    [data-slot="move-tiles"] > div    4
    Verify Role Element Visible    heading    GLADM found 8 weak spots
    Main Should Not Scroll Sideways
    Plan Move Checked
    Click Role Element    tab    Map    exact=${True}
    Verify Role Element Visible    region    Places    exact=${True}
    Plan Move Checked
    Click Role Element    tab    Lift    exact=${True}
    Verify Role Element Visible    heading    How busy each kind of lift is
    Wait Until Element Is Visible    css:[data-slot="lift-days"]    timeout=15s
    Plan Move Checked
    Click Role Element    tab    Table    exact=${True}
    Verify Role Element Visible    heading    Every need (4)
    Plan Move Checked
    Click Role Element    link    Compare versions
    Verify Element Contains Text    [data-slot="compare-headline"]    on time goes from 39% to 23%
    Wait Until Element Is Visible    css:[data-slot="compare-measures"]    timeout=15s
    Main Should Not Scroll Sideways
    Plan Move Checked

Check Plan The Move Weak Spot
    Open Plan The Move    protected/plans/move/9101
    Wait Until Element Is Visible    css:[data-slot="weak-spots"] li    timeout=30s
    ${spots}=    Get WebElement    css:[data-slot="weak-spots"]
    ${first}=    Get WebElement    css:[data-slot="weak-spots"] li
    Click Role Element    button    within=${first}
    Scope Text Should Match    ${spots}    What would help:
    Plan Move Checked
    Click Role Element    button    Show all 8
    ${items}=    Get WebElements    css:[data-slot="weak-spots"] li
    ${last}=    Set Variable    ${items}[-1]
    Click Role Element    button    within=${last}
    Click Role Element    button    Show me    within=${last}
    Wait For Url Pattern    tab\=lift
    Verify Role Element Visible    heading    How busy each kind of lift is

Check Plan The Move Failure And Fallback
    Open Plan The Move    protected/plans/move/9103
    Verify Element Contains Text    [data-slot="move-failure"]    couldn’t make this plan as it is set up    timeout=30
    Plan Move Checked
    Goto E2E App    protected/plans/move/9102
    Wait Until Element Is Visible    css:[data-note="fallback"]    timeout=30s
    Plan Move Checked

Check Make This The Plan We Run
    [Arguments]    ${width}    ${height}
    Open Plan The Move    protected/plans/move/9101    ${width}    ${height}
    ${card}=    Wait For Role Element    region    Make this the plan we run    timeout=30
    Click Role Element    button    Make this the plan we run    within=${card}
    Wait Until Element Contains    ${card}    Hands 2 requests and 2 supply moves
    Verify Element Contains Text    [data-slot="run-plan-headline"]    Hands 2 requests and 2 supply moves
    ${stays}=    Wait For Role Element    list    Stays in this plan    within=${card}
    ${n}=    Execute Javascript    return arguments[0].querySelectorAll('li').length;    ARGUMENTS    ${stays}
    Should Be Equal As Integers    ${n}    2
    Main Should Not Scroll Sideways
    Plan Move Checked
    IF    int(${width}) == 1440
        Click Role Element    button    Hand over 4 moves    within=${card}
        Wait Until Element Is Visible    css:[data-slot="run-plan-made"]    timeout=15s
        Verify Element Contains Text    [data-slot="run-plan-made"]    ready to check    timeout=20
        Plan Move Checked
        Click Role Element    link    /^Open plan \\d+$/    within=[data-slot="run-plan-made"]
        Verify Element Contains Text    [data-slot="plan-source"]    From the move plan Steel Atoll resupply    timeout=20
        Plan Move Checked
    END

Check Plan The Move On A Phone
    Open Plan The Move    protected/plans/move/new    390    844
    Css Count Should Be    [data-slot="build-lines"] > li    5    timeout=30s
    Verify Role Element Visible    button    /^Step 1 of 7 · Build/
    ${make}=    Wait For Role Element    button    Make the plan
    Element Should Be In Viewport    ${make}    Make the plan    full=${False}
    Main Should Not Scroll Sideways
    Plan Move Checked
    Goto E2E App    protected/plans/move/9101
    Wait Until Element Is Visible    css:[data-slot="move-sentence"]    timeout=30s
    Main Should Not Scroll Sideways
    Plan Move Checked
    FOR    ${tab}    IN    Map    Lift    Table
        Click Role Element    tab    ${tab}    exact=${True}
        Settle Animations
        Main Should Not Scroll Sideways
        Plan Move Checked
    END
    Goto E2E App    protected/plans/move/compare?runs=9101,9102
    Wait Until Element Is Visible    css:[data-slot="compare-headline"]    timeout=30s
    Main Should Not Scroll Sideways
    Plan Move Checked

# ------------------------------------------------------------------------------
# plan-weather
# ------------------------------------------------------------------------------
Weather On
    [Documentation]    Switches the weather on in ${scope_css} and checks the shared key: blended rain and wind (and the
    ...                weather source line in mock mode). Returns the key.
    [Arguments]    ${scope_css}
    ${is_mock}=    Is Mock Mode
    ${scope}=    Get WebElement    css:${scope_css}
    ${toggle}=    Wait For Role Element    switch    /Weather on the map/    within=${scope}
    Scroll Element Into View    ${toggle}
    ${on}=    Get Element Attribute    ${toggle}    aria-checked
    IF    $on != 'true'    Click Element    ${toggle}
    IF    ${is_mock}    Scope Text Should Match    ${scope}    ^NOAA GFS 0\\.25°,    timeout=30s
    ${key}=    Wait For Role Element    group    Weather colors    within=${scope}    timeout=30
    ${fold}=    Wait For Role Element    button    /^Weather key/    within=${key}
    ${expanded}=    Get Element Attribute    ${fold}    aria-expanded
    IF    $expanded == 'false'    Click Element    ${fold}
    Verify Role Element Visible    region    /^Rain and snow \\(forecast points ~\\d+ mi apart, blended/    within=${key}
    Verify Role Element Visible    region    /^Wind \\(arrows point the way it blows/    within=${key}
    RETURN    ${key}

Check Plan Map Weather
    [Arguments]    ${width}    ${height}    ${phone}
    Open Sized    protected/plans/new?week=1    ${width}    ${height}
    Click Role Element    button    Plan    exact=${True}
    Verify Role Element Visible    heading    Your plan    exact=${True}    level=1    timeout=60
    IF    ${phone}    Click Role Element    button    Show map
    ${key}=    Weather On    [data-slot="weather-overlay"]
    Click Role Element    switch    Grid squares    within=${key}
    Verify Role Element Visible    region    /^Rain and snow \\(per ~\\d+ mi square/    within=${key}
    Main Should Not Scroll Sideways
    Run Accessibility Audit    include_selector=[data-slot="weather-overlay"]

Check Route Planner Weather Fits
    [Arguments]    ${width}    ${height}    ${touch}    ${area_note}
    ${is_mock}=    Is Mock Mode
    Open Sized    ${LINKED_TRIP}    ${width}    ${height}    touch=${touch}
    Skip If Live Page Denied    the route planner
    # The linked trip adds its result and route choices above the weather switch: wait for that layout first.
    ${choice}=    Run Keyword And Return Status    Verify Role Element Attached    radiogroup    Route choice    timeout=30
    Skip If    not ${is_mock} and not ${choice}    The live route planner gave the linked trip no route choice.
    Should Be True    ${choice}    The linked trip shows no route choice.
    Weather On    [data-slot="route-weather"]
    IF    ${area_note}
        # With a route on the map, the area note has no hint to plan one.
        Css Text Should Match    [data-slot="route-weather"] [data-testid="weather-area"]
        ...    ^Weather shows up to about \\d+ (km|mi|nm) around what is on this map\\.$
    END
    Main Should Not Scroll Sideways
    Run Accessibility Audit    include_selector=[data-slot="route-weather"]

Check Route Planner Weather With No Route
    Open E2E Desktop Browser    navigate_to=protected/route-planner
    Skip If Live Page Denied    the route planner
    ${scope}=    Get WebElement    css:[data-slot="route-weather"]
    ${toggle}=    Wait For Role Element    switch    /Weather on the map/    within=${scope}    timeout=30
    Scroll Element Into View    ${toggle}
    ${on}=    Get Element Attribute    ${toggle}    aria-checked
    IF    $on != 'true'    Click Element    ${toggle}
    Css Text Should Match    [data-slot="route-weather"] [data-testid="weather-area"]
    ...    ^Weather shows (up to about \\d+ (km|mi|nm) around what is on this map|around what is on this map, and nothing is on it yet)\\. Plan a route to see the weather along it\\.$
    Main Should Not Scroll Sideways
    Run Accessibility Audit    include_selector=[data-slot="route-weather"]

# ------------------------------------------------------------------------------
# practice-convoys (mock only)
# ------------------------------------------------------------------------------
Open Tracked Panel
    [Documentation]    The Tracked assets of the Operations map: the details panel's section (desktop) or the sheet's Tracked tab.
    [Arguments]    ${mobile}
    IF    ${mobile}
        Open Map Panel
        Click Map Sheet Tab    Tracked
    ELSE
        Open Map Panel    Tracked assets
    END

Check Practice Convoys Walk
    [Arguments]    ${width}    ${height}
    ${mobile}=    Evaluate    int($width) < 768
    Open Sized    protected/admin/system/testData    ${width}    ${height}    extra_roles=${SYSTEM_SUPPORT_ROLES}
    ${card}=    Wait For Role Element    region    Moving convoys (practice)    timeout=30
    Scroll Element Into View    ${card}
    Click Role Element    button    Load    exact=${True}    within=${card}
    Wait Until Keyword Succeeds    15s    250ms    Page Should Contain Element    css:[data-scenario-status="loaded"]
    # The row carries the buttons; "What's in it" lists the convoys.
    ${controls}=    Set Variable    [data-slot="practice-convoy-controls"]
    Wait Until Element Is Visible    css:${controls}    timeout=15s
    Click Role Element    button    What's in it    within=${card}
    Verify Element Contains Text    [data-slot="practice-convoy-list"]    Practice convoy 1
    Verify Element Contains Text    [data-slot="practice-convoy-list"]    M-PRAC-0003
    Verify Element Contains Text    [data-slot="practice-convoy-list"]    Once started they keep driving
    Click Role Element    radio    ×20    within=${controls}
    Click Role Element    button    /Start/    within=${controls}
    Verify Role Element Visible    button    /Pause/    within=${controls}
    # Start keeps them going until Stop: there is no Loop switch.
    Role Count Should Be    switch    /Loop/    0    body
    Run Accessibility Audit    include_selector=${controls}

    # The Operations map: the strip at the top of the Tracked assets panel (phone: the Tracked tab).
    Goto E2E App    protected/map
    Open Tracked Panel    ${mobile}
    ${strip}=    Set Variable    [data-slot="practice-convoy-strip"]
    Wait Until Element Is Visible    css:${strip}    timeout=20s
    Verify Element Contains Text    ${strip}    Moving
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 1    The page scrolls sideways by ${over}px.
    Execute Javascript    document.querySelector('[data-slot="practice-convoy-strip"]').scrollIntoView({block: 'center'});
    Click Role Element    button    Lose contact with convoy 3    within=${strip}
    Click Role Element    button    Restore contact with convoy 3    within=${strip}
    Click Role Element    button    /Pause/    within=${strip}
    Click Role Element    button    /Stop/    within=${strip}
    Verify Element Contains Text    ${strip}    At the start
    # Stopped stays stopped: nothing starts again by itself (the strip is polled every few seconds).
    Sleep    6s
    Verify Element Contains Text    ${strip}    At the start
    Verify Role Element Visible    button    /^Start/    within=${strip}

    # Remove: the strip goes away with the scenario.
    Goto E2E App    protected/admin/system/testData
    ${again}=    Wait For Role Element    region    Moving convoys (practice)    timeout=30
    Click Role Element    button    Remove…    within=${again}
    ${dialog}=    Execute Javascript
    ...    return document.querySelector('[role="alertdialog"]') || document.querySelector('[role="dialog"]');
    Fill Role Element    textbox    Type moving-convoys to confirm    moving-convoys    within=${dialog}
    Click Role Element    button    Remove    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    15s    250ms    Page Should Contain Element    css:[data-scenario-status="removed"]
    Page Should Not Contain Element    css:${controls}

Check No Practice Convoy Strip Without System Support
    Open E2E Desktop Browser    extra_roles=[]    navigate_to=protected/map
    Wait Until Element Is Visible    css:[data-slot="ops-map"]    timeout=30s
    Page Should Not Contain Element    css:[data-slot="practice-convoy-strip"]

# ------------------------------------------------------------------------------
# route-chunk-boundary
# ------------------------------------------------------------------------------
Page Crashes
    [Documentation]    Uncaught errors and the error boundaries' / error pages' console lines since the page loaded.
    ${crashes}=    Execute Javascript
    ...    const g = window.__gladmE2E || {pageErrors: [], consoleErrors: []};
    ...    return [...g.pageErrors.map((e) => 'uncaught ' + e), ...g.consoleErrors.filter((t) => /ErrorBoundary|Error reference/.test(t) || t === 'undefined').map((t) => t.split('\\n')[0])];
    RETURN    ${crashes}

Open For Crash Checks
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${roles}=    Set Variable If    ${is_mock}    ${CITATION_ROLES}    ${NONE}
    Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    extra_roles=${roles}    runtime_monitors=${True}
    Goto E2E App

Check Old Address Lands With A Slow Chunk
    [Arguments]    ${width}    ${height}    ${old}    ${next}
    ${is_mock}=    Is Mock Mode
    Open For Crash Checks    ${width}    ${height}
    &{slow}=    Create Dictionary    offline=${False}    latency=${1500}    downloadThroughput=${-1}    uploadThroughput=${-1}
    &{normal}=    Create Dictionary    offline=${False}    latency=${0}    downloadThroughput=${-1}    uploadThroughput=${-1}
    Execute CDP Command    Network.enable
    Execute CDP Command    Network.emulateNetworkConditions    ${slow}
    Follow In App    ${old}
    Wait Until Keyword Succeeds    20s    250ms    Url Should Match Or Be Denied    ${next}
    Execute CDP Command    Network.emulateNetworkConditions    ${normal}
    IF    not ${is_mock}    Skip If Access Denied    ${old} (forwarded page)
    Wait Until Element Is Visible    css:main#main-content h1    timeout=20s
    Page Should Not Contain    Something went wrong
    ${crashes}=    Page Crashes
    Should Be Empty    ${crashes}

Check Busy Machine Opens Pages Without Crash
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open For Crash Checks    ${width}    ${height}
    &{busy}=    Create Dictionary    rate=${4}
    &{idle}=    Create Dictionary    rate=${1}
    Execute CDP Command    Emulation.setCPUThrottlingRate    ${busy}
    @{all}=    Create List
    FOR    ${path}    IN    protected/citation/recovery    protected/mission/manager
        Goto E2E App    ${path}
        ${opened}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:main#main-content h1    timeout=30s
        IF    not ${is_mock} and not ${opened}
            ${denied}=    Execute Javascript    return location.pathname.toLowerCase().includes('/accessdenied') || !!document.querySelector('h1');
            Should Be True    ${denied}    ${path} opened neither its page nor the access denied page.
            Log    Live: ${path} is not open to the account; it only has to open with no crash.    WARN
        ELSE
            Should Be True    ${opened}    ${path} shows no heading.
        END
        ${crashes}=    Page Crashes
        Append To List    ${all}    @{crashes}
    END
    Execute CDP Command    Emulation.setCPUThrottlingRate    ${idle}
    Page Should Not Contain    Something went wrong
    Should Be Empty    ${all}

Mock Crash With
    [Documentation]    Makes the next render inside the root error boundary throw (MockCrashProbe); None throws undefined.
    [Arguments]    ${value}
    Execute Javascript
    ...    window.dispatchEvent(new CustomEvent('gladm:mock-crash', {detail: {value: arguments[0] === null ? undefined : arguments[0]}}));
    ...    ARGUMENTS    ${value}

Check Crash Screen For A Thrown Undefined
    [Arguments]    ${width}    ${height}
    Open For Crash Checks    ${width}    ${height}
    Mock Crash With    ${NONE}
    Verify Role Element Visible    heading    Something went wrong
    # The crashed app is not drawn again under or instead of the crash screen.
    Wait Until Page Does Not Contain Element    css:main#main-content    timeout=10s
    Click Role Element    button    Try again
    Wait Until Element Is Visible    css:main#main-content    timeout=15s
    Verify Role Element Hidden    heading    Something went wrong

Check Reload Prompt For A Chunk Failure
    [Arguments]    ${width}    ${height}
    Open For Crash Checks    ${width}    ${height}
    Mock Crash With    Failed to fetch dynamically imported module: /sgen-tcp/assets/CitationListPage.js
    Verify Role Element Visible    heading    GLADM was updated.
    Verify Role Element Visible    button    Reload    exact=${True}
    Role Count Should Be    heading    Something went wrong    0    body

# ------------------------------------------------------------------------------
# route-map-legend
# ------------------------------------------------------------------------------
Open Request Route
    [Documentation]    Mock: the fixture request's Route tab (plain map tiles). Live: the first request of the type whose Route
    ...                tab passes the check. Returns nothing; the page is open.
    [Arguments]    ${type}    ${mock_id}    ${check_js}    ${what}    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    protected/requests/${mock_id}?tab=route    ${width}    ${height}    touch=${False}    fixed_map_tiles=${True}
    ELSE
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}
        Open First Listed Request Where    ${type}    ${check_js}    ${what}    query=?tab=route
    END

Key Row
    [Documentation]    The row of the route key table whose first cell's text is ${name} (exact) or starts with ${prefix}.
    [Arguments]    ${key}    ${name}=${NONE}    ${prefix}=${NONE}    ${index}=0
    ${row}=    Execute Javascript
    ...    const rows = [...arguments[0].querySelectorAll('tr')].filter((r) => { const c = [...r.querySelectorAll('td, th')].map((x) => x.textContent.trim()); return arguments[1] !== null ? c.includes(arguments[1]) : c.some((t) => t.startsWith(arguments[2])); });
    ...    return rows[arguments[3]] || null;
    ...    ARGUMENTS    ${key}    ${name}    ${prefix}    ${index}
    Should Not Be Equal    ${row}    ${None}    The route key has no row ${name}${prefix}.
    RETURN    ${row}

Check GTR Route Key
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Request Route    GTR    7004    ${HAS_ROUTE_KEY_JS}    a route with segments    ${width}    ${height}
    ${route}=    Wait For Role Element    region    Route    exact=${True}    timeout=30
    Role Count Should Be    region    Route segments and battlespaces    0    body
    ${key}=    Wait For Role Element    table    /^Route of /    within=${route}
    IF    ${is_mock}
        @{segments}=    Create List    Segment 1: MSR Tampa    Segment 2: ASR Mobile    Segment 3: MSR Michigan
        FOR    ${name}    IN    @{segments}
            ${row}=    Key Row    ${key}    name=${name}
            ${text}=    Get Text    ${row}
            Should Match Regexp    ${text}    by road, about (\\d+ h )?\\d+ min
            Should Not Contain    ${text}    11S MS
        END
        ${count}=    Set Variable    3
    ELSE
        ${rows}=    Execute Javascript
        ...    return [...arguments[0].querySelectorAll('tr')].filter((r) => /^\\s*Segment \\d+/.test(r.innerText));
        ...    ARGUMENTS    ${key}
        ${count}=    Get Length    ${rows}
        Should Be True    ${count} > 0    The live GTR's route key lists no segment.
        FOR    ${row}    IN    @{rows}
            Road Text Should Match    ${row}    by road, about (\\d+ h )?\\d+ min
            ${text}=    Get Text    ${row}
            Should Not Match Regexp    ${text}    \\b\\d{1,2}[C-X] [A-Z]{2} \\d{3,}
        END
    END
    ${colours}=    Execute Javascript
    ...    return new Set([...arguments[0].querySelectorAll('[data-slot="gladm-map-key"][data-color]')].map((e) => e.getAttribute('data-color'))).size;
    ...    ARGUMENTS    ${key}
    Should Be Equal As Integers    ${colours}    ${count}    Each segment does not have its own colour.
    ${whole}=    Get WebElement    css:[data-testid="whole-route"]
    IF    ${is_mock}
        Wait Until Element Contains    ${whole}    Whole route, 3 segments:
    ELSE
        Wait Until Keyword Succeeds    10s    250ms    Element Text Should Match    ${whole}    Whole route, \\d+ segments?:
    END
    Verify Role Element Visible    heading    Segment details and battlespaces    within=${route}
    Wait Until Element Is Visible    css:[data-slot="segment-swatch"]    timeout=10s
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 0    The page scrolls sideways by ${over}px.
    # Pointing at a row lights it; pointing at a marker lights its row.
    Wait Until Element Is Visible    css:[data-slot="gladm-map-surface"]    timeout=30s
    ${origin}=    Wait For Role Element    button    /^Origin/    within=${route}    timeout=30
    IF    ${is_mock}
        ${segment}=    Key Row    ${key}    name=Segment 2: ASR Mobile
    ELSE
        ${segment}=    Key Row    ${key}    prefix=Segment    index=${{min(1, ${count} - 1)}}
    END
    Mouse Over    ${segment}
    Attribute Should Become    ${segment}    data-highlighted    true
    Scroll Element Into View    css:[data-slot="gladm-map-surface"]
    Mouse Over    ${origin}
    IF    ${is_mock}
        ${origin_row}=    Key Row    ${key}    name=Origin: Camp Horno
    ELSE
        ${origin_row}=    Key Row    ${key}    prefix=Origin
    END
    Attribute Should Become    ${origin_row}    data-highlighted    true
    ${lit}=    Get Element Attribute    ${segment}    data-highlighted
    Should Not Be Equal    ${lit}    true    The segment row stayed lit after the pointer moved to the origin.

Check Request Route Map Ends
    [Arguments]    ${type}    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${mock_id}=    Set Variable If    '${type}' == 'TMR'    6002    7101
    Open Request Route    ${type}    ${mock_id}    ${HAS_ROUTE_MAP_ENDS_JS}    a route map with its pickup and delivery    ${width}    ${height}
    ${region}=    Wait For Role Element    region    Route map    exact=${True}    timeout=30
    ${pickup}=    Wait For Role Element    button    /^Pickup/    within=${region}    timeout=30
    ${delivery}=    Wait For Role Element    button    /^Delivery/    within=${region}
    Attribute Should Become    ${pickup}    data-end    start    timeout=30s
    Attribute Should Become    ${delivery}    data-end    finish
    IF    '${type}' == 'TMR'
        ${key}=    Wait For Role Element    table    /^Route of /    within=${region}
        ${row}=    Key Row    ${key}    prefix=Pickup to delivery
        Road Text Should Match    ${row}    by road, about .* \\(the line is straight:
        Role Count Should Be    columnheader    On map    0    ${key}
    END
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 0    The page scrolls sideways by ${over}px.

# ------------------------------------------------------------------------------
# route-planner-header-1272
# ------------------------------------------------------------------------------
Check Planner Tabs Fit From A Request
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Sized    ${NONE}    ${width}    ${height}    touch=${False}
    IF    ${is_mock}
        ${request}=    Set Variable    709
    ELSE
        ${request}=    First Live Row Id    protected/requests?type=TMR&bin=all    main a[data-request-link], main a[href*="/protected/requests/"]
        ...    /protected/requests/    Requests list (TMRs)
    END
    Goto E2E App    protected/route-planner?request=${request}
    Skip If Live Page Denied    the route planner
    ${back}=    Wait For Role Element    link    Back to the request    timeout=30
    Wait Until Element Is Visible    ${back}
    ${href}=    Get Element Attribute    ${back}    href
    Should Match Regexp    ${href}    /protected/requests/${request}$
    ${hides}=    Count Role Elements    button    Hide panel
    ${hide}=    Set Variable    ${NONE}
    IF    ${hides} > 0
        ${hide}=    Wait For Role Element    button    Hide panel
    END
    ${list}=    Wait For Role Element    tablist    Route planner
    ${distance}=    Wait For Role Element    tab    Distance    exact=${True}
    ${result}=    Execute Javascript
    ...    const [list, hide, back, first] = [arguments[0], arguments[1], arguments[2], arguments[3]];
    ...    const panel = document.querySelector('[data-slot="route-panel"]').getBoundingClientRect();
    ...    const right = panel.x + panel.width; const lb = list.getBoundingClientRect(); const hb = hide ? hide.getBoundingClientRect() : null;
    ...    const tabs = [...list.querySelectorAll('[role="tab"]')]; const problems = [];
    ...    for (const one of tabs) { const t = one.getBoundingClientRect(); const name = one.textContent.trim();
    ...      if (t.x + t.width > right + 0.5) problems.push(name + ' ends past the panel');
    ...      if (t.x + t.width > lb.x + lb.width + 0.5) problems.push(name + ' is scrolled out of the tab row');
    ...      if (hb && t.x < hb.x + hb.width && hb.x < t.x + t.width && t.y < hb.y + hb.height && hb.y < t.y + t.height) problems.push(name + ' lies under Hide panel'); }
    ...    const b = back.getBoundingClientRect(); const f = first.getBoundingClientRect();
    ...    if (!(b.x + b.width <= f.x + 0.5 || f.x + f.width <= b.x + 0.5 || b.y + b.height <= f.y + 0.5)) problems.push('the back link overlaps the tabs');
    ...    return {tabs: tabs.length, problems: problems};
    ...    ARGUMENTS    ${list}    ${hide}    ${back}    ${distance}
    Should Be True    ${result}[tabs] >= 3    The planner shows ${result}[tabs] tabs.
    Should Be Empty    ${result}[problems]

# ------------------------------------------------------------------------------
# self-support (mock only)
# ------------------------------------------------------------------------------
Check Self Support Skips Acknowledge
    [Documentation]    Mock: fixture draft TMR 6013, whose unit has a support section. Local: demo.all's company gets a
    ...                support section for the test, and a draft TMR of its own.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    protected/requests/6013/edit?step=review    ${width}    ${height}
        ${id}=    Set Variable    6013
    ELSE
        Require Writable Target
        ${id}=    Open Draft TMR For This Test    edit?step\=review    width=${width}    height=${height}    touch=${{int($width) < 768}}
        Turn On Support Section For This Test
        Reload Page
        Wait For App Shell
    END
    # The forwarding unit is not asked (Forward sets it, #1045): go to Step 1 for the supporting unit.
    Click Role Element    button    Change what
    ${field}=    Wait For Role Element    combobox    /Supporting unit/
    # On a phone the box can start under the wizard's fixed footer: brought to the middle first, as a thumb scroll.
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${field}
    Click Element    ${field}
    ${suggestions}=    Wait For Role Element    listbox    Supporting unit suggestions    exact=${True}
    ${own}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('[role="option"]')].filter((o) => (o.textContent || '').includes('Your own unit does the move'));
    ...    ARGUMENTS    ${suggestions}
    Length Should Be    ${own}    1
    Click Element    ${own}[0]
    Accessible Description Should Match    ${field}    it does the move itself, so the TMR skips Acknowledge
    FOR    ${i}    IN RANGE    6
        ${heading}=    Get Text    ${WIZARD_HEADING}
        IF    $heading == 'Check and save'    BREAK
        Click Role Element    button    Next    exact=${True}
    END
    Wizard Heading Should Be    Check and save
    Click Role Element    button    /^(Save and submit|Submit)$/
    ${dialog}=    Wait For Role Element    alertdialog    /^Submit (T\\d{6}-\\d{4}|TMR-[A-Z]-\\d{6})\\?$/
    ${unit}=    Wait For Role Element    combobox    /Supporting unit/    within=${dialog}
    Accessible Description Should Match    ${unit}    skips Acknowledge
    Click Role Element    button    Submit    exact=${True}    within=${dialog}
    Wait For Url Pattern    /protected/requests/${id}$
    Wait Until Keyword Succeeds    15s    250ms    Exact Text Shown    Acknowledged
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 0    The page scrolls sideways by ${over}px.

Exact Text Shown
    [Arguments]    ${text}
    ${hit}=    Execute Javascript
    ...    return [...document.querySelectorAll('body *')].some((el) => el.getClientRects().length > 0 && [...el.childNodes].some((n) => n.nodeType === 3 && n.textContent.trim() === arguments[0]));
    ...    ARGUMENTS    ${text}
    Should Be True    ${hit}    Nothing shows exactly "${text}".

# ------------------------------------------------------------------------------
# threat-routing
# ------------------------------------------------------------------------------
Check Threat Areas And Route Choice Fit
    [Arguments]    ${width}    ${height}
    Open Sized    protected/route-planner?tab=threats    ${width}    ${height}    touch=${False}
    ${list}=    Wait For Role Element    list    Active threat areas    timeout=60
    Wait Until Element Contains    ${list}    Coast road ambush site    timeout=60s
    Wait Until Element Contains    ${list}    High
    # The intro says what Safer does with an area (#692).
    Wait Until Page Contains    Safer counts each minute inside one as several minutes
    Verify Role Element Visible    button    Draw threat area

    Goto E2E App    ${LINKED_TRIP}
    ${choice}=    Wait For Role Element    radiogroup    /Route choice/    timeout=60
    # Fastest drives through the area and Safer goes round it: Safer is chosen, says what it costs (#684).
    Verify Role Element Visible    radio    Safer    exact=${True}    within=${choice}    checked=${True}
    ${chosen}=    Set Variable    [data-slot="safer-chosen"]
    Verify Element Contains Text    ${chosen}    Safer chosen: goes round Coast road ambush site, \\+\\d+ min    is_regex=${True}
    Verify Element Contains Text    ${chosen}    Fastest \\(.*\\) drives through Coast road ambush site\\.    is_regex=${True}
    Execute Javascript    document.querySelector('[data-slot="safer-chosen"]').scrollIntoView({block: 'center'});
    ${use_fastest}=    Wait For Role Element    button    Use Fastest    within=${chosen}
    Element Should End Inside Width    ${use_fastest}    ${width}    Use Fastest
    Click Element    ${use_fastest}
    # Fastest, by the user's choice: the crossing as a warning, with Use Safer beside it.
    Verify Role Element Visible    radio    Fastest    exact=${True}    within=${choice}    checked=${True}
    Verify Element Contains Text    [data-slot="fastest-crosses"]    Crosses 1 threat area
    Verify Element Contains Text    [data-slot="fastest-crosses"]    Safer keeps out of it: .*\\+\\d+ min\\.    is_regex=${True}
    Execute Javascript    document.querySelector('[data-slot="fastest-crosses"]').scrollIntoView({block: 'center'});
    ${use_safer}=    Wait For Role Element    button    Use Safer    within=[data-slot="fastest-crosses"]
    Element Should End Inside Width    ${use_safer}    ${width}    Use Safer
    Click Element    ${use_safer}
    Verify Role Element Visible    radio    Safer    exact=${True}    within=${choice}    checked=${True}
    Verify Element Contains Text    [data-slot="route-choice-safer"]    Avoids 1 threat area
    Click Role Element    radio    Unpredictable    exact=${True}    within=${choice}
    ${routes}=    Wait For Role Element    list    Routes to vary between
    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    listitem    ${NONE}    3    ${routes}
    ${pick}=    Wait For Role Element    button    Pick today's route
    Scroll Element Into View    ${pick}
    Click Element    ${pick}
    Verify Element Contains Text    [data-slot="picked-route"]    Today's route:
    Main Should Not Scroll Sideways
    FOR    ${name}    IN    Pick again    Run
        ${button}=    Wait For Role Element    button    ${name}    exact=${True}
        Element Should End Inside Width    ${button}    ${width}    ${name}
    END

Check Request Wizard Route Choice
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Sized    protected/requests/new?type=TMR    ${width}    ${height}    touch=${False}
    Skip If Live Page Denied    the new TMR form
    Live Should Not Write    /route-choices/\\d+/pick
    # Step 1 asks only for the requesting unit's phone in the mock (the rest is filled from the profile).
    ${phone}=    Wait For Role Element    textbox    /^Phone/    timeout=60
    IF    ${is_mock}
        Fill Role Element    textbox    /^Phone/    760-555-0100
    ELSE
        Fill Phone If Empty
    END
    Click Role Element    button    Next    exact=${True}
    ${where}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-testid="wizard-step-where"]    timeout=60s
    Skip If    not ${is_mock} and not ${where}    The live new TMR asks for more than its phone on step 1, so Where and when was not reached.
    Should Be True    ${where}    Next did not reach Where and when.
    ${step}=    Get WebElement    css:[data-testid="wizard-step-where"]
    Wait Until Element Contains    ${step}    Add both coordinates to check the trip for threat areas.
    Fill Role Element    textbox    /^Pickup\\/Departure Coordinate/    33.23, -117.41    within=${step}
    Fill Role Element    textbox    /^Delivery\\/Destination Coordinate/    32.7, -117.17    within=${step}
    ${offered}=    Run Keyword And Return Status    Verify Role Element Visible    radiogroup    /Route choice/    within=${step}    timeout=60
    Skip If    not ${is_mock} and not ${offered}    The live trip offers no route choice (no threat area near it).
    Should Be True    ${offered}    The wizard offers no route choice for the trip.
    ${choice}=    Wait For Role Element    radiogroup    /Route choice/    within=${step}
    Verify Role Element Visible    radio    Fastest    exact=${True}    within=${choice}    checked=${True}
    Click Role Element    radio    Unpredictable    exact=${True}    within=${choice}
    ${routes}=    Wait For Role Element    list    Routes to vary between    within=${step}
    IF    ${is_mock}
        Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    listitem    ${NONE}    3    ${routes}
    ELSE
        Verify Role Element Visible    listitem    within=${routes}
    END
    ${pick}=    Wait For Role Element    button    Pick today's route    within=${step}
    Scroll Element Into View    ${pick}
    IF    not ${is_mock}
        Element Should End Inside Width    ${pick}    ${width}    Pick today's route
        Page Should Not Scroll Sideways
        Log    Live: stops before Pick today's route (it records the pick, a server-side write).
        RETURN
    END
    Click Element    ${pick}
    Verify Element Contains Text    [data-testid="wizard-step-where"] [data-slot="picked-route"]    Today's route:
    Page Should Not Scroll Sideways
    ${again}=    Wait For Role Element    button    Pick again    within=${step}
    Element Should End Inside Width    ${again}    ${width}    Pick again

Check Threat Level Pill And Remove Asked First
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Sized    protected/route-planner?tab=threats    ${width}    ${height}
    Skip If Live Page Denied    the route planner
    ${has}=    Run Keyword And Return Status    Verify Role Element Visible    list    Active threat areas    timeout=60
    Skip If    not ${is_mock} and not ${has}    The live account has no active threat area.
    ${list}=    Wait For Role Element    list    Active threat areas
    IF    ${is_mock}    Wait Until Element Contains    ${list}    Coast road ambush site    timeout=60s
    ${item}=    Wait For Role Element    listitem    within=${list}
    ${removable}=    Run Keyword And Return Status    Verify Role Element Visible    button    /^Remove /    within=${item}    timeout=5
    Skip If    not ${is_mock} and not ${removable}    The live account may not remove threat areas (no Remove button).
    Live Should Not Write    /routing/threat-areas
    ${label}=    Get Role Element Attribute    button    /^Remove /    aria-label    within=${item}
    ${label}=    Set Variable If    $label is None    ${EMPTY}    ${label}
    ${pill}=    Execute Javascript    const p = arguments[0].querySelector('[data-slot="status-pill"]'); return p ? p.textContent.trim() : '';    ARGUMENTS    ${item}
    IF    ${is_mock}
        ${name}=    Set Variable    Coast road ambush site
        Should Be Equal    ${pill}    High
    ELSE
        ${remove_text}=    Get Role Elements Text    button    /^Remove /    within=${item}
        ${name}=    Evaluate    ($label or $remove_text[0]).replace('Remove ', '', 1).strip()
        Should Not Be Empty    ${pill}    The threat area has no level pill.
    END
    ${remove}=    Wait For Role Element    button    Remove ${name}    exact=${True}    within=${item}
    ${end}=    Wait For Role Element    button    End now    within=${item}
    ${r}=    Element Box    ${remove}
    ${e}=    Element Box    ${end}
    Should Be True    ${r}[x] - ${e}[right] > 24 or ${r}[y] > ${e}[y] + 4    Remove is not set apart from Change and End now.
    Click Element    ${remove}
    ${dialog}=    Wait For Role Element    alertdialog    Remove ${name}?    exact=${True}
    Run Accessibility Audit
    Click Role Element    button    Keep it    exact=${True}    within=${dialog}
    Verify Role Element Hidden    alertdialog
    Wait Until Element Contains    ${list}    ${name}

# ------------------------------------------------------------------------------
# tracking
# ------------------------------------------------------------------------------
Check Tracked Assets Panel
    [Arguments]    ${width}    ${height}    ${mobile}
    ${is_mock}=    Is Mock Mode
    Open Sized    protected/map    ${width}    ${height}
    Skip If Live Page Denied    the Operations map
    Open Tracked Panel    ${mobile}
    Wait Until Element Is Visible    css:[data-slot="tracking-panel"]    timeout=20s
    ${panel}=    Get WebElement    css:[data-slot="tracking-panel"]
    IF    not ${is_mock}    Show Every Tracked Asset    ${panel}
    ${list}=    Wait For Role Element    list    Tracked assets    within=${panel}
    IF    ${is_mock}
        Wait Until Element Contains    ${list}    LCAC 91
        ${ssc}=    Wait For Role Element    button    /SSC 302/    within=${list}
        Wait Until Element Contains    ${ssc}    Stale
        # No position yet: listed once "Has a position" (on at first) is turned off.
        Role Count Should Be    button    /USS Somerset/    0    ${list}
        Click Role Element    checkbox    /Has a position/    within=${panel}
        ${somerset}=    Wait For Role Element    button    /USS Somerset/    within=${list}
        Wait Until Element Contains    ${somerset}    No position
    ELSE
        ${any}=    Run Keyword And Return Status    Verify Role Element Visible    button    within=${list}    timeout=15
        Skip If    not ${any}    The live account has no tracked asset with a position.
    END
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 1    The page scrolls sideways by ${over}px.
    Run Accessibility Audit    include_selector=[data-slot="tracking-panel"]
    IF    ${is_mock}
        Click Role Element    button    /LCAC 91/    within=${list}
        Wait For Url Pattern    focus\=tracked(%3A|:)trackable(%3A|:)7
        Open Full Map Card    /LCAC 91/    Landing craft or boat: LCAC 91
        Verify Element Contains Text    [data-slot="track-fields"]    Fuel
    ELSE
        Click Role Element    button    within=${list}    index=0
        Wait For Url Pattern    focus\=
        ${quick}=    Wait For Role Element    dialog    timeout=30
        Click Role Element    button    More details    within=${quick}
        Wait Until Page Contains Element    css:[data-slot="track-details"], [data-slot="track-fields"], [data-slot="ops-aboard"]    timeout=20s
    END

Check Vehicle Card Crew And Cargo
    [Arguments]    ${width}    ${height}
    Open Sized    protected/map?focus=asset%3A501    ${width}    ${height}
    ${card}=    Open Full Map Card    /MTVR 7-ton \\(serial 512\\)/    /MTVR 7-ton \\(serial 512\\)/
    ${aboard}=    Get WebElement    css:[data-slot="ops-aboard"]
    Verify Role Element Visible    link    LCpl Ortiz, Daniel    within=${aboard}
    Verify Role Element Visible    link    PFC Nguyen, Linh    within=${aboard}
    Wait Until Element Contains    ${aboard}    Camp Horno
    Verify Role Element Visible    link    TMR TMR-26-0329    within=${aboard}
    Wait Until Element Contains    ${aboard}    Special handling
    Wait Until Element Is Visible    css:[data-slot="track-details"]    timeout=10s

Check Add Position And Paste SITREP
    [Arguments]    ${width}    ${height}
    Open Sized    protected/map?focus=tracked%3Atrackable%3A8    ${width}    ${height}
    ${card}=    Open Full Map Card    /SSC 302/    Landing craft or boat: SSC 302
    Click Role Element    tab    Add position    within=${card}
    ${where}=    Labelled Control    ${card}    Where (grid or lat, lon)
    Input Text    ${where}    11S MS 50000 70000
    ${source}=    Labelled Control    ${card}    Where this came from
    Input Text    ${source}    Radio call from the crew
    Click Role Element    button    Save position    within=${card}
    Wait Until Page Contains    Position saved.
    Click Role Element    tab    Paste SITREP    within=${card}
    ${sitrep}=    Labelled Control    ${card}    SITREP text    exact=${True}
    Input Text    ${sitrep}    VEHICLE: SSC 302\nGRID: 11S MS 55555 66666\nFUEL: 1/2\n\nGRID: 11S MS 1 2
    Click Role Element    button    Check what it says    within=${card}
    ${preview}=    Wait For Role Element    region    What the SITREP says    within=${card}
    Wait Until Element Contains    ${preview}    Report 2 (will be skipped)
    Click Role Element    button    Save 1 report    within=${card}
    Wait Until Page Contains    1 report saved.

Check Add Craft Refuses A Taken Tracker
    [Arguments]    ${width}    ${height}
    ${mobile}=    Evaluate    int($width) < 768
    Open Sized    protected/map    ${width}    ${height}
    Open Tracked Panel    ${mobile}
    Wait Until Element Is Visible    css:[data-slot="tracking-panel"]    timeout=20s
    Click Role Element    button    Add craft or aircraft    within=[data-slot="tracking-panel"]
    ${dialog}=    Wait For Role Element    dialog
    ${name}=    Labelled Control    ${dialog}    Name
    Input Text    ${name}    LCU 1666
    ${type}=    Labelled Control    ${dialog}    Type
    Input Text    ${type}    LCU 1700
    ${kind}=    Labelled Control    ${dialog}    Kind    exact=${True}
    Field Value Should Be    ${kind}    CRAFT
    ${tracker}=    Labelled Control    ${dialog}    TAK or Lattice tracker id
    Input Text    ${tracker}    TAK-MTVR-512
    Click Role Element    button    Add    exact=${True}    within=${dialog}
    Wait Until Element Contains    ${dialog}    Link this track to that vehicle instead.
    Press Keys    ${tracker}    CTRL+a    BACKSPACE
    Click Role Element    button    Add    exact=${True}    within=${dialog}
    Wait Until Page Contains    LCU 1666 added. It shows on the map once it reports.

Show Every Tracked Asset
    [Documentation]    "Has a position" is on at first; with no tracked asset placed yet (the seeded local stack) the panel
    ...                has no list until it is turned off. Skips when there is neither a list nor that filter.
    [Arguments]    ${panel}
    ${listed}=    Run Keyword And Return Status    Wait For Role Element    list    Tracked assets    within=${panel}    timeout=10
    IF    ${listed}    RETURN
    ${filter}=    Run Keyword And Return Status    Click Role Element    checkbox    /Has a position/    within=${panel}    timeout=5
    Skip If    not ${filter}    This account has no tracked asset with a position, and no "Has a position" filter to turn off.

Check Change Craft Symbol
    [Arguments]    ${width}    ${height}    ${mobile}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    protected/map?focus=tracked%3Atrackable%3A7    ${width}    ${height}
        ${card}=    Open Full Map Card    /LCAC 91/    Landing craft or boat: LCAC 91
        Click Role Element    button    Change symbol    within=${card}
        ${dialog}=    Wait For Role Element    dialog    Map symbol for LCAC 91    exact=${True}
        ${kind}=    Labelled Control    ${dialog}    Kind of symbol
        Field Value Should Be    ${kind}    Sea surface
        Wait Until Element Contains    ${dialog}    Code 130330000012030800000000000840
    ELSE
        Open Sized    protected/map    ${width}    ${height}
        Skip If Live Page Denied    the Operations map
        Open Tracked Panel    ${mobile}
        Wait Until Element Is Visible    css:[data-slot="tracking-panel"]    timeout=20s
        Show Every Tracked Asset    [data-slot="tracking-panel"]
        ${list}=    Wait For Role Element    list    Tracked assets    within=[data-slot="tracking-panel"]
        ${any}=    Run Keyword And Return Status    Verify Role Element Visible    button    within=${list}    timeout=15
        Skip If    not ${any}    The account has no tracked asset.
        Click Role Element    button    within=${list}    index=0
        ${quick}=    Wait For Role Element    dialog    timeout=30
        Click Role Element    button    More details    within=${quick}
        ${change}=    Run Keyword And Return Status    Verify Role Element Visible    button    Change symbol    timeout=15
        Skip If    not ${change}    The first tracked asset has no Change symbol: only craft have one (the account may have only vehicles, or may not change it).
        Click Role Element    button    Change symbol
        ${dialog}=    Wait For Role Element    dialog    /^Map symbol for /
        ${kind}=    Labelled Control    ${dialog}    Kind of symbol
        ${kind_value}=    Field Value    ${kind}
        Should Not Be Empty    ${kind_value}    Kind of symbol is empty.
        Wait Until Keyword Succeeds    10s    250ms    Element Text Should Match    ${dialog}    Code \\d{20,}
    END
    ${before}=    Get Text    ${dialog}
    ${affiliation}=    Labelled Control    ${dialog}    Affiliation
    Pick Select Option    ${affiliation}    Hostile/Faker
    IF    ${is_mock}
        ${symbol}=    Labelled Control    ${dialog}    Symbol    exact=${True}
        Pick Select Option    ${symbol}    Military Combatant / Amphibious Warfare Ship
        Wait Until Element Contains    ${dialog}    Code 130630000012030000000000000840
    END
    Verify Role Element Visible    img    /Symbol: Hostile/    within=${dialog}
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 1    The page scrolls sideways by ${over}px.
    Run Accessibility Audit    include_selector=[data-slot="track-symbol-dialog"]
    IF    not ${is_mock}
        Verify Role Element Visible    button    Save symbol    within=${dialog}
        Log    Live: stops before Save symbol (a server-side write).
        Close With Cancel Or Escape    ${dialog}
        RETURN
    END
    Click Role Element    button    Save symbol    within=${dialog}
    Wait Until Page Contains    LCAC 91: symbol changed.

# ------------------------------------------------------------------------------
# tracks (mock only)
# ------------------------------------------------------------------------------
Draw Track Line
    [Documentation]    Three points across a clear band of the map (nothing laid over them), left to right.
    ${points}=    Execute Javascript
    ...    const el = document.querySelector('canvas.maplibregl-canvas'); const r = el.getBoundingClientRect();
    ...    for (const d of [Math.min(240, r.width / 3), r.width / 5, r.width / 8]) for (const share of [0.5, 0.62, 0.7]) for (let i = 0; i < 14; i++) {
    ...      const cy = r.top + r.height * (0.2 + i * 0.05); const cx = r.left + r.width * share;
    ...      const pts = [[cx - d, cy], [cx, cy - d / 4], [cx + d, cy]];
    ...      if (pts.every(([x, y]) => document.elementFromPoint(x, y) === el)) return pts; }
    ...    return null;
    Should Not Be Equal    ${points}    ${None}    No clear part of the map to draw on.
    FOR    ${point}    IN    @{points}
        Mouse Click At Point    ${point}[0]    ${point}[1]
    END

Check Draw A Track And Distance Uses It
    [Arguments]    ${width}    ${height}    ${size}
    ${name}=    Set Variable    MSR Blue ${size}
    Open Sized    protected/route-planner?tab=tracks    ${width}    ${height}    touch=${False}
    ${open}=    Wait For Role Element    list    Open tracks    timeout=60
    Wait Until Element Contains    ${open}    ASR Gold    timeout=60s
    Click Role Element    button    Draw a track
    ${bar}=    Wait For Role Element    group    Drawing a track
    Wait Until Element Is Visible    css:canvas.maplibregl-canvas    timeout=30s
    Draw Track Line
    Wait Until Element Contains    ${bar}    3 points
    Click Role Element    button    Finish    exact=${True}    within=${bar}
    ${form}=    Wait For Role Element    form    New track
    Fill Role Element    textbox    /Name/    ${name}    within=${form}
    Click Role Element    radio    MSR    exact=${True}    within=${form}
    Fill Role Element    spinbutton    /Speed/    90    within=${form}
    Click Role Element    button    Add track    within=${form}
    ${item}=    Wait Until Keyword Succeeds    15s    250ms    Open Track Item    ${name}
    Wait Until Element Contains    ${item}    90 km/h
    Run Accessibility Audit    include_selector=[data-slot="route-panel"]
    Page Should Not Scroll Sideways

    # Distance from a little beyond its first point to a little beyond its last: road on, along the track, road off.
    ${tracks}=    Api Call    GET    /routing/tracks
    ${track}=    Evaluate    (lambda ts, n: [t for t in ts if t.get('name') == n][0])($tracks['body']['tracks'], $name)
    ${from_at}    ${to_at}=    Track Run Ends    ${track}[geometry][coordinates]
    Click Role Element    tab    Distance    exact=${True}
    FOR    ${box}    ${at}    IN    From    ${from_at}    To    ${to_at}
        ${input}=    Route Box    ${box}
        Fill Role Element    combobox    ${box}    ${at}    exact=${True}
        # Close its suggestions, which can lie over Run.
        Press Keys    ${input}    ESCAPE
    END
    Click Role Element    button    Run    exact=${True}
    ${used}=    Wait For Role Element    list    Tracks used    timeout=60
    Wait Until Keyword Succeeds    60s    500ms    Element Text Should Match    ${used}    Via ${name}, saves \\d+ min
    Verify Element Contains Text    [data-slot="route-summary"]    along ${name}
    Page Should Not Scroll Sideways
    # Options: which vehicle, and roads only.
    Click Role Element    button    Options
    Scroll Element Into View    css:[data-slot="track-options"]
    Click Role Element    checkbox    Use my unit's tracks when faster    within=[data-slot="track-options"]
    Click Role Element    button    Run    exact=${True}
    Verify Role Element Hidden    list    Tracks used    timeout=30
    # Remove needs a reason.
    Click Role Element    tab    Tracks    exact=${True}
    ${mine}=    Wait Until Keyword Succeeds    15s    250ms    Open Track Item    ${name}
    Click Role Element    button    Remove ${name}    within=${mine}
    ${dialog}=    Wait For Role Element    alertdialog
    ${disabled}=    Get Role Element Attribute    button    Remove    disabled    exact=${True}    within=${dialog}
    Should Not Be Equal    ${disabled}    ${None}    Remove is not disabled before a reason is given.
    Fill Role Element    textbox    /Reason/    Drawn for the e2e check    within=${dialog}
    Click Role Element    button    Remove    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    15s    250ms    Open Track Item Should Be Gone    ${name}

Track Run Ends
    [Documentation]    From and To 0.004 degrees beyond the track's first and last points along its line, as "lat, lon".
    [Arguments]    ${points}
    ${a}=    Set Variable    ${points}[0]
    ${z}=    Set Variable    ${points}[-1]
    ${len}=    Evaluate    math.hypot($z[0] - $a[0], $z[1] - $a[1]) or 1    modules=math
    ${from_at}=    Evaluate    '%.5f, %.5f' % ($a[1] - 0.004 * ($z[1] - $a[1]) / $len, $a[0] - 0.004 * ($z[0] - $a[0]) / $len)
    ${to_at}=    Evaluate    '%.5f, %.5f' % ($z[1] + 0.004 * ($z[1] - $a[1]) / $len, $z[0] + 0.004 * ($z[0] - $a[0]) / $len)
    RETURN    ${from_at}    ${to_at}

Open Track Item
    [Arguments]    ${name}
    ${item}=    Execute Javascript
    ...    const list = [...document.querySelectorAll('[role="list"], ul, ol')].find((l) => (l.getAttribute('aria-label') || '') === 'Open tracks');
    ...    return list ? [...list.querySelectorAll('li')].find((li) => li.textContent.includes(arguments[0])) || null : null;
    ...    ARGUMENTS    ${name}
    Should Not Be Equal    ${item}    ${None}    Open tracks does not list ${name}.
    RETURN    ${item}

Open Track Item Should Be Gone
    [Arguments]    ${name}
    ${gone}=    Run Keyword And Return Status    Open Track Item    ${name}
    Should Not Be True    ${gone}    Open tracks still lists ${name}.

# ------------------------------------------------------------------------------
# trip-tickets-preview, wheres-my-truck-all-link
# ------------------------------------------------------------------------------
Check Trip Tickets Preview Panel
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    navigate_to=protected/dispatch/trip-tickets?mission=M-1006
        ${mission}=    Set Variable    M-1006
    ELSE
        Open E2E Desktop Browser
        ${id}=    First Live Row Id    protected/missions    main a[data-mission-link], main a[href*="/protected/missions/"]
        ...    /protected/missions/    Mission list
        Goto E2E App    protected/missions/${id}
        ${heading}=    Wait For Role Element    heading    level=1    within=main    timeout=30
        ${title}=    Get Text    ${heading}
        ${mission}=    Evaluate    (re.search(r'M-[\\w-]+', $title) or re.search(r'\\S+', $title)).group(0)    modules=re
        Goto E2E App    protected/dispatch/trip-tickets?mission=${mission}
        Skip If Live Page Denied    Trip tickets
    END
    Verify Role Element Visible    heading    Trip tickets    exact=${True}    level=1    within=main    timeout=20
    ${view}=    Run Keyword And Return Status    Verify Role Element Visible    button    /^View (first|NAVMC 10627)$/    within=main    timeout=20
    Skip If    not ${is_mock} and not ${view}    The live mission ${mission} has no NAVMC 10627 trip ticket to view.
    Should Be True    ${view}    Trip tickets has no View button.
    IF    not ${is_mock}
        Log    Live: stops before View (it records the export in the audit log, a server-side write).
        RETURN
    END
    ${windows}=    Get Window Handles
    Capture Next Download
    Click Role Element    button    /^View (first|NAVMC 10627)$/    within=main
    ${sheet}=    Wait For Role Element    dialog    /^NAVMC 10627 for M-1006$/
    Wait Until Keyword Succeeds    15s    250ms    Element Text Should Match    ${sheet}    as (it|they) will print
    # Headless browsers draw no PDF viewer: the frame holding the made PDF is what is checked.
    Attribute Should Match    css:iframe[title^="Preview of NAVMC 10627"]    src    ^blob:
    Click Role Element    button    Download    exact=${True}    within=${sheet}
    ${file}=    Get Captured Download
    Should Match Regexp    ${file}[name]    ^NAVMC 10627 M-1006.*\\.pdf$
    ${after}=    Get Window Handles
    Length Should Be    ${after}    ${{len($windows)}}
    Click Role Element    button    Close    exact=${True}    within=${sheet}
    Verify Role Element Hidden    dialog    /^NAVMC 10627 for M-1006$/

Check Wheres My Truck All Link
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${roles}=    Set Variable If    ${is_mock}    ${GENERAL_USER_ROLES}    ${NONE}
    Open Sized    protected/today?job=requester    ${width}    ${height}    roles=${roles}
    Run Keyword And Ignore Error    Dismiss Sonner Notifications
    ${truck}=    Run Keyword And Return Status    Wait For Role Element    region    Where’s my truck    within=main    timeout=30
    Skip If    not ${is_mock} and not ${truck}    The live requester brief has no Where's my truck.
    ${region}=    Wait For Role Element    region    Where’s my truck    within=main
    ${has}=    Run Keyword And Return Status    Verify Role Element Visible    link    /^All \\d+ open requests$/    within=${region}    timeout=15
    Skip If    not ${is_mock} and not ${has}    The live account has too few open requests for an All N open requests link.
    ${all}=    Wait For Role Element    link    /^All \\d+ open requests$/    within=${region}
    ${text}=    Get Text    ${all}
    ${promised}=    Evaluate    int(re.search(r'All (\\d+)', $text).group(1))    modules=re
    Should Be True    ${promised} > 5    The link promises ${promised} requests (more than the 5 soonest shown).
    Dismiss Sonner Notifications
    Click Element    ${all}
    Wait For Url Pattern    /protected/requests\\?.*open=true
    Main Text Should Match Line    ^Open requests: sent and not yet finished or declined    timeout=30s
    Main Text Should Match Line    ^\\d+–\\d+ of ${promised}\\b    timeout=30s
    # The one the walk looked for (TMR 6005, Submitted, not among the 5 soonest) is on the list, without a search.
    IF    ${is_mock}    Verify Role Element Visible    link    /^T\\d{6}-0005$/    within=main
