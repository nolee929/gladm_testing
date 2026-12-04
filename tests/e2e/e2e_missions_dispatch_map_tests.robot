*** Settings ***
Documentation     Phase 1 Critical E2E Suite — Plan Moves, Mission Flow, Mission Workspace, Dispatch Graduation, Driver Brief & Map (Desktop 1440x900).
...               Ported from Playwright critical specs:
...               - plan-moves.spec.ts
...               - mission-flow.spec.ts
...               - missions-workspace.spec.ts
...               - dispatch-graduate.spec.ts
...               - driver-brief.spec.ts
...               - map.spec.ts
Resource          ../../resources/e2e_fixtures.resource
Test Teardown     Close E2E Browser
Test Tags         e2e    e2e_critical    e2e_missions_dispatch

*** Variables ***
${MASTERLOG_REVIEW_ROLES}    ["MASTERLOGREVIEW"]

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
    Require Mock Mode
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
    Require Mock Mode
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
# missions-workspace.spec.ts (Mock-only: M-1001 7001, Canceled 7009, M-1004 7004)
# ==============================================================================
Mission Workspace Shows Every Tab Section Legacy Forwards Canceled State And Unaddable TMR Explanation
    [Documentation]    Port of missions-workspace.spec.ts:
    ...                (1) Mission 7001 (M-1001) renders header facts & every tab section without "Couldn't load";
    ...                (2) Legacy missionDetails / createmultipleloads / massdriverassignments URLs forward cleanly;
    ...                (3) Canceled mission 7009 stops at Canceled with date and no dispatch link;
    ...                (4) Mission 7004 Add TMRs disables T261014-0105 with explanation + Open it link to 6015.
    [Tags]             mock_only    spec:missions-workspace
    Require Mock Mode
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

# ==============================================================================
# dispatch-graduate.spec.ts (Mock-only: board parity, fuel-in 8009, Review undo)
# ==============================================================================
Dispatch Board Parity Dispatches Out Steps Days Handles Fuel-In And Master Log Review Undo
    [Documentation]    Port of mock-data tests in dispatch-graduate.spec.ts (desktop 1440):
    ...                (1) Mission dispatch bookmark M-1006; (2) Lanes, count badges, dispatch out, day menu, prev day;
    ...                (3) Trip 8009 fuel-in Use it (75%) -> 1/2 tank -> Dispatch in;
    ...                (4) Master log Review tab (with MASTERLOGREVIEW role): still-out guard, Undo review, Mark reviewed.
    [Tags]             mock_only    spec:dispatch-graduate
    Require Mock Mode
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
    Require Mock Mode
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
# map.spec.ts (Mock-only: TMR 6002 Route & dates tab map surface + Pickup marker)
# ==============================================================================
Route Map On TMR 6002 Draws Non-Collapsed Map Surface And Pickup Marker
    [Documentation]    Port of map.spec.ts (desktop 1440): opens TMR 6002 Route & dates tab,
    ...                verifies MapLibre surface height > 100px with rendered WebGL canvas and visible Pickup marker.
    [Tags]             mock_only    spec:map
    Require Mock Mode
    Open E2E Desktop Browser    fixed_map_tiles=${True}    navigate_to=protected/requests/6002?tab=route
    ${box}=    Verify Map Canvas Rendered    min_width=200    min_height=100    timeout=30    surface_selector=[data-slot="gladm-map-surface"]
    Should Be True    ${box}[height] > 100
    Verify Role Element Visible    button    /^Pickup/

Legacy Unit Override Opens Waiting Reviews
    [Tags]    mock_only    spec:dispatch-graduate
    Require Mock Mode
    Legacy Dispatch Bookmark Opens Expected Page    protected/admin/system/unitMasterLogOverride    /protected/dispatch/log[?]tab=review&rstatus=waiting&rbelow=true$    Master log

Legacy Trip Detail Opens The Trip Page
    [Tags]    mock_only    spec:dispatch-graduate
    Require Mock Mode
    Legacy Dispatch Bookmark Opens Expected Page    protected/masterLog/masterLogDetails/8001    /protected/dispatch/8001$    /^Trip [0-9]+ · USMC/

Legacy Master Log Preserves Selected Unit
    [Tags]    mock_only    spec:dispatch-graduate
    Require Mock Mode
    Legacy Dispatch Bookmark Opens Expected Page    protected/masterLog?unitId=4&unitName=GDC    /protected/dispatch[?]unit=4$    Daily Master Log

Phone Log Type Labels Stay Inside Their Tabs
    [Tags]    mock_only    spec:dispatch-graduate
    Require Mock Mode
    Open E2E Desktop Browser    width=390    height=844    navigate_to=protected/dispatch
    ${group}=    Wait For Role Element    radiogroup    Log type    within=main
    Verify Role Element Visible    radio    within=${group}
    ${overflow}=    Execute Javascript
    ...    return Array.from(arguments[0].querySelectorAll('[role="radio"]')).filter(el => Array.from(el.querySelectorAll('span')).some(s => s.getBoundingClientRect().right > el.getBoundingClientRect().right + 1)).map(el => el.textContent);
    ...    ARGUMENTS    ${group}
    Should Be Empty    ${overflow}

*** Keywords ***
Verify Forward Route And Heading
    [Documentation]    Navigates to a legacy route, verifies the redirected URL regex and H1 heading inside main.
    [Arguments]        ${legacy_path}    ${expected_url_regex}    ${expected_heading}
    Goto E2E App       ${legacy_path}
    Wait For Url Pattern    ${expected_url_regex}
    Verify Role Element Visible    heading    ${expected_heading}    level=1    within=main    timeout=20

Verify Mission Tab Section
    [Documentation]    Clicks a tab on the Mission workspace and checks that the expected region renders without errors.
    [Arguments]        ${tab_regex}    ${region_regex}
    Click Role Element    tab    ${tab_regex}    within=main
    Verify Role Element Visible    region    ${region_regex}    within=main    timeout=15
    Verify Element Does Not Contain Text    main    Couldn't load    timeout=5

Check Mission Flow Creates One-Truck Mission Assigns Crew Approves Plans Route And Opens Dispatch
    [Arguments]    ${width}    ${height}
    Require Mock Mode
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
