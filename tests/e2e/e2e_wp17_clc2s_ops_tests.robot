*** Settings ***
Documentation     WP-17: CLC2S operations, reports, requests and unit records. Ported from gladm/ui e2e (HEAD 7fed08c4f):
...               - clc2s-equip-reports: Reports › Equipment status report: by commodity and MARES-reportable only
...                 (C097, C101); ownership and the records to fix (C004); a lent-out record's Start transfer and Ask for
...                 it back (walk D7 F11, F12); a borrowed record's Return (1440 and 390, Return also at 768).
...               - clc2s-fops-equipment: native Future ops › Problem framing › Build the force › Equipment for this
...                 plan (C214, C271, C312, C313) at 1440, 768 and 390.
...               - clc2s-operations: LogC2 › Orders › Operation (C196-C198, C229-C232) at 1440, 768 and 390, and the
...                 other LogC2 pages leading to it for a reader.
...               - clc2s-requests: master requests (C163, C164), attached requests (C443) and a TMR line unassigned
...                 from its loads (C010), at 1440 and 390.
...               - clc2s-toe-by-hand: a T/E line changed by hand and put back (C317, C324, C326) at 1440, 768 and 390,
...                 and a T/O billet line added at 1440.
...               - fops-mip-validate: Kip's planner's slow input check, Run and Stop, at 1440.
...               - magtf-element: Unit settings › MAGTF element set by hand and cleared, at 1440, 768 and 390.
...               Mock: the spec's MSW fixtures and numbers. Local (https://localhost:8443, writes allowed): the same
...               steps on the local site's own data, read from the page where the mock's numbers do not apply, with
...               the records a test needs made first and undone in the teardown:
...               - Operations: a copy of the logc2-clb test scenario's Operation STONE ANVIL (the mock's operation)
...                 made for each test (POST /logc2/operations/{id}/copy), with its start moved a day before its first
...                 phase so the date check has something to fix; the teardown removes it and any operation the test
...                 started from it (DELETE /logc2/operations/{id}, a soft delete: GLADM keeps removed operations).
...                 The reader is demo.generaluser, on the fops-1dsb-test scenario's Operation IRON TIDE (TEST).
...               - Future ops equipment: a native plan of demo.all's unit made for the test and linked to Operation
...                 IRON TIDE (TEST) (fops-1dsb-test); the teardown archives it (GLADM has no plan delete).
...               - T/O and T/E: Group Distribution Company, 1st DSB (demo.all's unit) with the fops-1dsb-test practice
...                 T/E (D0003: 6); the teardown puts back any line the test left changed (POST .../lines/put-back).
...               - MAGTF element: demo.all's unit; a value set by hand before the test is cleared first and put back in
...                 the teardown.
...               - Master requests: two TMRs of the test's own (copies of a seeded TMR, requested by demo.all's unit),
...                 picked by number; the group is closed by the test (GLADM has no delete for a group: the closed group
...                 stays) and the teardown takes the requests out of it and deletes them.
...               - C010: a TMR of the test's own, a New mission with it, and a load carrying its cargo line (POST and
...                 PUT /missions/{id}/loads); deleted in the teardown with the mission.
...               - Equipment ownership: 1st DSB GDC's own lent-out and borrowed vehicles. Ask for it back is sent (it
...                 only tells the holder's supervisors); Return would move the vehicle to its owner for good, so on
...                 local (and live) its confirm step is read and left with Cancel.
...               The suite is tagged no_split (scripts/run_parallel.sh runs it whole, in one slot): its sizes change the
...               same operation, unit lines and unit setting one after another.
...               Live: read-only. The pages are read and dialogs opened and left; GLADM writes of these pages are
...               blocked as a backstop. Tests that must write (operations, T/O&E, MAGTF, master request, C010) are mock
...               and local only.
...               Mock only (tag mock_only): fops-mip-validate (FOPS's input check bridge, apps/fops/api/mipval: there is
...               no FOPS back end on local).
...               Not ported: the JOURNEY_SHOTS / J71_SHOTS pictures (screenshots only).
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_local_data.resource
Resource          ../../resources/e2e_reports_steps.resource
Resource          ../../resources/e2e_future_ops_steps.resource
Test Setup        Reset CLC2S Cleanup
Test Teardown     CLC2S Teardown
Test Tags         e2e    e2e_wp17_clc2s_ops    wp-17    no_split

*** Variables ***
# Live backstop (non-GET only): what these pages write.
${CLC2S_WRITES}           /equipment/transfer/|/logc2/|/master-requests|/transportation-requests/\\d+/line-assignments|/units/\\d+/(structure/lines|magtf-element)|/fops/
# Test scenarios on local: logc2-clb (Operation STONE ANVIL, the mock's operation) and fops-1dsb-test (Operation IRON
# TIDE (TEST) of 1st DSB, its practice T/O&E and planning inputs).
${LOGC2_SCENARIO}         logc2-clb
${STONE_ANVIL_ID}         961000001
${FOPS_1DSB_SCENARIO}     fops-1dsb-test
# Local: a login that opens LogC2 and reads the operations without changing them (a General user no longer opens LogC2).
${LOCAL_LOGC2_READER}     demo.eventmanager
${IRON_TIDE_ID}           965000001
${CLEANUP_REASON}         E2E test cleanup (WP-17 CLC2S)
${OPERATION_CARD}         [data-slot="phase-card"]
${MIPVAL_SLOW_SEED}       localStorage.setItem('gladm.mock.fops.logmip', 'unchecked'); localStorage.setItem('gladm.mock.fops.mipval', 'slow');
${LOGC2_VIEWER_SEED}      localStorage.setItem('gladm.mock.logc2.access', 'viewer');
${MIPVAL_REASON}          Needs FOPS's input check bridge (apps/fops/api/mipval) and the mock's slow check (gladm.mock.fops.mipval = slow); the local stack has no FOPS back end.
${WRITES_REASON}          Changes records (the live site is read-only).

# Cleanup, per test (local)
@{OPS_MADE}
${PLAN_MADE}              ${NONE}
@{LINES_TO_PUT_BACK}
${MAGTF_UNIT}             ${NONE}
${MAGTF_RESTORE}          ${NONE}
@{MASTER_MEMBERS}

*** Test Cases ***
# ==============================================================================
# clc2s-equip-reports.spec.ts (C097, C101, C004; walk D7 F11, F12)
# ==============================================================================
C097 C101 By Commodity And MARES-Reportable Only At 1440
    [Documentation]    Mock: unit 110; only the motor transport TAMCNs are MARES-reportable, so Engineer goes. Local:
    ...                1st DSB GDC: the switch narrows the count (or says no type is MARES-reportable yet). Live: the
    ...                account's own unit (skips when the report needs a unit picked first).
    [Tags]    spec:clc2s-equip-reports
    Check By Commodity And MARES Only    1440    900

C097 C101 By Commodity And MARES-Reportable Only At 390
    [Tags]    spec:clc2s-equip-reports
    Check By Commodity And MARES Only    390    844

C004 Ownership Compared Per TAMCN And The Records To Fix At 1440
    [Documentation]    Mock: the Status differs filter (GCSS-MC: Deadlined). Local and live: the reasons the unit's own
    ...                records have (Status differs when there is one), each record left has the reason picked.
    [Tags]    spec:clc2s-equip-reports
    Check Ownership And Records To Fix    1440    900

C004 Ownership Compared Per TAMCN And The Records To Fix At 390
    [Tags]    spec:clc2s-equip-reports
    Check Ownership And Records To Fix    390    844

A Lent-Out Record Starts A Transfer Or Asks For It Back At 1440
    [Documentation]    Walk D7 F11, F12. Local: 1st DSB GDC's vehicle held by CLB-13 MT; Ask for it back is sent (a notice
    ...                to the holder's supervisors). Live: the dialog is filled and left (Cancel); skips without a lent-out
    ...                record or the right to transfer.
    [Tags]    spec:clc2s-equip-reports
    Check Lent Out Record    1440    900

A Lent-Out Record Starts A Transfer Or Asks For It Back At 390
    [Tags]    spec:clc2s-equip-reports
    Check Lent Out Record    390    844

A Borrowed Record Is Returned To Its Owner After A Step That Says Where It Goes At 1440
    [Documentation]    Mock: returned (2 people told). Local and live: the confirm step names the owner and says where it
    ...                goes, the reason is typed, nothing scrolls sideways, and it is left with Cancel (a return moves the
    ...                vehicle for good).
    [Tags]    spec:clc2s-equip-reports
    Check Return Borrowed    1440    900

A Borrowed Record Is Returned To Its Owner After A Step That Says Where It Goes At 390
    [Tags]    spec:clc2s-equip-reports
    Check Return Borrowed    390    844

A Borrowed Record Is Returned To Its Owner After A Step That Says Where It Goes At 768
    [Tags]    spec:clc2s-equip-reports
    Check Return Borrowed    768    1024

# ==============================================================================
# clc2s-fops-equipment.spec.ts (C214, C271, C312, C313; journey J71 step 7b)
# ==============================================================================
An S-4 Adds Equipment With No Unit Changes A T/E Line For The Plan And Takes A Line Out At 1440
    [Documentation]    Mock: plan 501 (CLB-92). Local: a plan of demo.all's unit made for the test on Operation IRON TIDE
    ...                (TEST), archived afterwards. Both: 4 MTVRs (D0003) with no unit lift the cargo by 4, 2 fewer D0198
    ...                in Phase I only (−2 in the table), the first line taken out; no unit, T/E or equipment write.
    ...                Live: the first plan's force board is read (lift, axe); nothing is added.
    [Tags]    spec:clc2s-fops-equipment
    Check Fops Equipment For The Plan    1440    900

An S-4 Adds Equipment With No Unit Changes A T/E Line For The Plan And Takes A Line Out At 768
    [Tags]    spec:clc2s-fops-equipment
    Check Fops Equipment For The Plan    768    1024

An S-4 Adds Equipment With No Unit Changes A T/E Line For The Plan And Takes A Line Out At 390
    [Tags]    spec:clc2s-fops-equipment
    Check Fops Equipment For The Plan    390    844

# ==============================================================================
# clc2s-operations.spec.ts (C196-C198, C229-C232; J62 steps 22 to 26)
# ==============================================================================
The Operation Its Dates Checked A Phase And Its Days Added At 1440
    [Documentation]    Mock: the practice STONE ANVIL. Local: a copy of it made for the test (removed afterwards), its
    ...                start a day before its first phase. Phase II with its tasks; Use the phases’ dates; Day 1 and Day 2
    ...                added to Phase III.
    [Tags]    spec:clc2s-operations
    Check Operation Dates And Periods    1440    900

The Operation Its Dates Checked A Phase And Its Days Added At 768
    [Tags]    spec:clc2s-operations
    Check Operation Dates And Periods    768    1024

The Operation Its Dates Checked A Phase And Its Days Added At 390
    [Tags]    spec:clc2s-operations
    Check Operation Dates And Periods    390    844

A New Operation Starts From The Old One At 1440
    [Documentation]    Mock: Operation IRON TIDE from STONE ANVIL. Local: a uniquely named operation started from the
    ...                test's copy (both removed afterwards). 3 phases come over.
    [Tags]    spec:clc2s-operations
    Check Start From The Old Operation    1440    900

A New Operation Starts From The Old One At 768
    [Tags]    spec:clc2s-operations
    Check Start From The Old Operation    768    1024

A New Operation Starts From The Old One At 390
    [Tags]    spec:clc2s-operations
    Check Start From The Old Operation    390    844

A Phase Then The Operation Removed With A Reason And Put Back At 1440
    [Documentation]    Mock: STONE ANVIL (4 orders on it). Local: the test's copy (no orders come over, so the count is
    ...                not checked); after it is removed GLADM shows another operation or none.
    [Tags]    spec:clc2s-operations
    Check Remove And Put Back    1440    900

A Phase Then The Operation Removed With A Reason And Put Back At 768
    [Tags]    spec:clc2s-operations
    Check Remove And Put Back    768    1024

A Phase Then The Operation Removed With A Reason And Put Back At 390
    [Tags]    spec:clc2s-operations
    Check Remove And Put Back    390    844

The Other Pages Of The Operation Lead To It And A Reader Changes Nothing There
    [Documentation]    Mock: gladm.mock.logc2.access = viewer. Local: demo.eventmanager (Event manager, 1st MLG), who
    ...                reads Operation IRON TIDE (TEST) but may not change it. Live: the account's own operation; the no-buttons
    ...                check only when the page says the account can only read it.
    [Tags]    spec:clc2s-operations
    Check Reader Reaches The Operation

# ==============================================================================
# clc2s-requests.spec.ts (C163, C164, C443, C010)
# ==============================================================================
C163 C164 A Master Request Groups Requests And Closes Without Closing Them At 1440
    [Documentation]    Local: two TMRs of the test's own, picked by number. Live: the New master request dialog is
    ...                filled and two requests picked, then left (Cancel).
    [Tags]    spec:clc2s-requests
    Check Master Request Group    1440    900

C163 C164 A Master Request Groups Requests And Closes Without Closing Them At 390
    [Tags]    spec:clc2s-requests
    Check Master Request Group    390    844

C443 Attached Requests By Service And Date At 1440
    [Documentation]    All targets: the unit's attached requests from today on (no drafts), past and closed ones a switch
    ...                away, TMRs only (filters are part of the address; nothing is saved).
    [Tags]    spec:clc2s-requests
    Check Attached Requests    1440    900

C443 Attached Requests By Service And Date At 390
    [Tags]    spec:clc2s-requests
    Check Attached Requests    390    844

C010 A Planner Unassigns A TMR Line From Its Loads At 1440
    [Documentation]    Mock: TMR 6007 (In-Planning). Local: a TMR of the test's own on a load of a New mission, both
    ...                deleted afterwards.
    [Tags]    spec:clc2s-requests    needs-review
    Check Unassign Line From Loads    1440    900

C010 A Planner Unassigns A TMR Line From Its Loads At 390
    [Tags]    spec:clc2s-requests    needs-review
    Check Unassign Line From Loads    390    844

# ==============================================================================
# clc2s-toe-by-hand.spec.ts (C317, C324, C326)
# ==============================================================================
Change A TAMCN On The T/E See It Count And Put It Back At 1440
    [Documentation]    Mock: HQ Co, 1st DSB (D0003: 6). Local: 1st DSB GDC with the fops-1dsb-test practice T/E; the
    ...                numbers are read from the page (now N, then N + 2, then back to N).
    [Tags]    spec:clc2s-toe-by-hand
    Check Change T/E By Hand    1440    900

Change A TAMCN On The T/E See It Count And Put It Back At 768
    [Tags]    spec:clc2s-toe-by-hand
    Check Change T/E By Hand    768    1024

Change A TAMCN On The T/E See It Count And Put It Back At 390
    [Tags]    spec:clc2s-toe-by-hand
    Check Change T/E By Hand    390    844

Add A Billet Line With Its Grade And MOS At 1440
    [Documentation]    Local: 3533-02 added to 1st DSB GDC's T/O and taken off again in the teardown.
    [Tags]    spec:clc2s-toe-by-hand
    Check Add Billet Line

# ==============================================================================
# fops-mip-validate.spec.ts (What's new -516)
# ==============================================================================
A Slow Input Check The Default Scenario Goes Validate Run Results And Stop Cancels The Check At 1440
    [Tags]    spec:fops-mip-validate    mock_only
    Require Mock Mode    ${MIPVAL_REASON}
    Check Slow Input Check

# ==============================================================================
# magtf-element.spec.ts (queue 553; J18 step 12b)
# ==============================================================================
Set By Hand Over The Feed's Value Both Shown Then Cleared With None At 1440
    [Documentation]    Mock: LCE from a data feed, GCE by hand. Local: demo.all's unit; the element in use before is read
    ...                from the page and must come back after None.
    [Tags]    spec:magtf-element
    Check MAGTF Element    1440    900

Set By Hand Over The Feed's Value Both Shown Then Cleared With None At 768
    [Tags]    spec:magtf-element
    Check MAGTF Element    768    1024

Set By Hand Over The Feed's Value Both Shown Then Cleared With None At 390
    [Tags]    spec:magtf-element
    Check MAGTF Element    390    844

*** Keywords ***
# ==============================================================================
# Shared
# ==============================================================================
Open CLC2S Page
    [Documentation]    Opens the browser at a size (touch below 768, as the phone project) with the runtime monitors, blocks
    ...                this suite's writes on live, and goes to ${path} (none: stays on the landing). ${roles}: the mock's
    ...                role seed (mock only). ${seeds}: scripts run before each load (mock only). ${local_user}: the
    ...                local demo login (local only). Live: skips when GLADM refuses the page.
    [Arguments]    ${path}    ${width}    ${height}    ${roles}=${NONE}    ${seeds}=${NONE}    ${local_user}=${NONE}
    ...    ${touch}=${NONE}    ${what}=this page
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    IF    $touch is None
        ${touch}=    Evaluate    int($width) < 768
    END
    ${mock_roles}=    Set Variable If    ${is_mock}    ${roles}    ${NONE}
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${mock_roles}
    ...    runtime_monitors=${True}    local_user=${local_user}
    IF    ${is_live}    Block App Writes    ${CLC2S_WRITES}
    IF    ${is_mock} and $seeds is not None    Add CDP Init Script    ${seeds}
    IF    $path is not None
        Goto E2E App    ${path}
        Skip If Live Page Denied    ${what}
    END

Page Text Should Match
    [Documentation]    Something shown on the page (a toast too) has text matching the regex (waits).
    [Arguments]    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Page Has Text Matching    ${pattern}

Page Text Should Show
    [Documentation]    getByText('…') on the page: something shown has the words (waits).
    [Arguments]    ${words}    ${timeout}=15s
    ${pattern}=    Regexp Escape    ${words}
    Page Text Should Match    ${pattern}    ${timeout}

Element Should Not Scroll Sideways
    [Documentation]    expectDialogFits: the element's scrollWidth is not more than its clientWidth.
    [Arguments]    ${element}    ${what}=The dialog
    ${over}=    Execute Javascript    return arguments[0].scrollWidth - arguments[0].clientWidth;    ARGUMENTS    ${element}
    Should Be True    ${over} <= 0    ${what} scrolls sideways by ${over}px.

First List Item
    [Documentation]    list.locator(':scope > li').first(): the list's first own item (waits).
    [Arguments]    ${list}    ${timeout}=20s
    ${item}=    Wait Until Keyword Succeeds    ${timeout}    250ms    First List Item Now    ${list}
    RETURN    ${item}

First List Item Now
    [Arguments]    ${list}
    ${item}=    Execute Javascript    return arguments[0].querySelector(':scope > li');    ARGUMENTS    ${list}
    Should Not Be Equal    ${item}    ${None}    The list has no item yet.
    RETURN    ${item}

Own List Items Count
    [Arguments]    ${list}
    ${n}=    Execute Javascript    return arguments[0].querySelectorAll(':scope > li').length;    ARGUMENTS    ${list}
    RETURN    ${n}

Api Call Should Pass
    [Documentation]    Api Call that must answer 2xx; returns its body.
    [Arguments]    ${method}    ${path}    ${body}=${NONE}    ${what}=${method} ${path}
    ${reply}=    Api Call    ${method}    ${path}    ${body}
    Should Be True    200 <= ${reply}[status] < 300    ${what} answered ${reply}[status]: ${reply}[body]
    RETURN    ${reply}[body]

Local Scenario Loaded
    [Documentation]    Local only: the test scenario is loaded (Admin > System > Test data), as the default login.
    [Arguments]    ${key}
    Ensure Local Test Scenario Loaded    ${key}

Reset CLC2S Cleanup
    [Documentation]    Each test starts with nothing to undo.
    @{nothing}=    Create List
    Set Test Variable    @{OPS_MADE}    @{nothing}
    @{nothing}=    Create List
    Set Test Variable    @{LINES_TO_PUT_BACK}    @{nothing}
    @{nothing}=    Create List
    Set Test Variable    @{MASTER_MEMBERS}    @{nothing}
    Set Test Variable    ${PLAN_MADE}    ${NONE}
    Set Test Variable    ${MAGTF_UNIT}    ${NONE}
    Set Test Variable    ${MAGTF_RESTORE}    ${NONE}

CLC2S Teardown
    [Documentation]    Local: undoes what the test made or changed (operations removed, the plan archived, unit lines put
    ...                back, the MAGTF element restored, master request members let go, requests and missions deleted), as
    ...                demo.all; then closes the browser. Each step warns instead of failing.
    ${is_local}=    Evaluate    $TARGET == 'local'
    ${todo}=    Evaluate    bool($OPS_MADE or $PLAN_MADE or $LINES_TO_PUT_BACK or $MAGTF_RESTORE or $MASTER_MEMBERS)
    IF    ${is_local} and ${todo}
        Run Keyword And Ignore Error    Undo CLC2S Changes
    END
    Run Keyword And Ignore Error    Delete Created Records As Their Maker
    Close E2E Browser

Undo CLC2S Changes
    ${switched}=    Get Variable Value    ${E2E_LOGIN_SWITCHED}    ${False}
    IF    ${switched}
        Close E2E Browser
        Open E2E Desktop Browser
        Set Test Variable    ${E2E_LOGIN_SWITCHED}    ${False}
    END
    FOR    ${id}    IN    @{OPS_MADE}
        ${gone}=    Api Call    DELETE    /logc2/operations/${id}?reason=${CLEANUP_REASON}
        IF    $gone['status'] not in (200, 204, 404)
            Log    Test cleanup: operation ${id} was not removed (${gone}[status]); remove it on LogC2 › Orders › Operation.    WARN
        END
    END
    IF    $PLAN_MADE is not None
        ${archived}=    Api Call    POST    /fops/plans/${PLAN_MADE}/archive    ${{ {} }}
        IF    $archived['status'] not in (200, 204)
            Log    Test cleanup: Future ops plan ${PLAN_MADE} was not archived (${archived}[status]).    WARN
        END
    END
    FOR    ${line}    IN    @{LINES_TO_PUT_BACK}
        ${back}=    Api Call    POST    /units/${line}[unit]/structure/lines/put-back
        ...    ${{ {'kind': $line['kind'], 'key': $line['key'], 'reason': $CLEANUP_REASON} }}
        IF    $back['status'] not in (200, 204, 404, 409)
            Log    Test cleanup: ${line}[key] on unit ${line}[unit] was not put back (${back}[status]): ${back}[body]    WARN
        END
    END
    IF    $MAGTF_RESTORE is not None
        ${set}=    Api Call    PUT    /units/${MAGTF_UNIT}/magtf-element    ${{ {'element': $MAGTF_RESTORE} }}
        IF    $set['status'] != 200
            Log    Test cleanup: unit ${MAGTF_UNIT}'s MAGTF element was not set back to ${MAGTF_RESTORE} (${set}[status]).    WARN
        END
    END
    FOR    ${request}    IN    @{MASTER_MEMBERS}
        Api Call    DELETE    /master-requests/of-request/${request}
    END

# ==============================================================================
# clc2s-equip-reports
# ==============================================================================
Equip Report Unit
    [Documentation]    The report's unit: the mock's ${mock_unit}, 1st DSB GDC on local, the account's own on live (none).
    [Arguments]    ${mock_unit}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    unit=${mock_unit}&
    IF    $TARGET == 'local'    RETURN    unit=${LOCAL_MY_UNIT_ID}&
    RETURN    ${EMPTY}

Open Equip Report
    [Arguments]    ${query}    ${width}    ${height}
    ${path}=    Set Variable    protected/reports/equipment-status?${query}
    ${path}=    Evaluate    $path.rstrip('&?')
    Open CLC2S Page    ${path}    ${width}    ${height}    what=the equipment status report
    ${shown}=    Run Keyword And Return Status    Wait Until Page Contains Element
    ...    css:[data-testid="equipment-status-chart"], [data-testid="ownership-summary"]    timeout=30s
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock} and not ${shown}
        Skip    The equipment status report shows no unit's figures for this account (a unit must be picked first).
    END
    Should Be True    ${shown}    The equipment status report did not show.

Caption Text
    ${text}=    Execute Javascript
    ...    const c = document.querySelector('[data-testid="equipment-status-chart"] figcaption'); return c ? c.innerText.trim() : '';
    RETURN    ${text}

Caption Text Now
    ${text}=    Caption Text
    Should Not Be Empty    ${text}    The chart has no caption yet.
    RETURN    ${text}

MARES Only Took Effect
    [Documentation]    The chart's caption changed, or (local) the report says no type is MARES-reportable yet, or every
    ...                type left is marked MARES-reportable (the count stays the same).
    [Arguments]    ${before}    ${role}    ${strict}
    ${now}=    Caption Text
    IF    $now != $before    RETURN
    Should Not Be True    ${strict}    The chart's caption did not change: ${now}
    ${none_shown}=    Run Keyword And Return Status    Main Has Text Matching    is MARES-reportable yet
    IF    ${none_shown}    RETURN
    ${types}=    Wait For Role Element    ${role}    Equipment status by vehicle type    timeout=2
    Element Text Contains    ${types}    MARES-reportable

Check By Commodity And MARES Only
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${role}=    Set Variable If    ${width} < 768    list    table
    ${unit}=    Equip Report Unit    110
    Open Equip Report    ${unit}    ${width}    ${height}
    ${all}=    Wait Until Keyword Succeeds    20s    250ms    Caption Text Now
    ${commodities}=    Wait For Role Element    ${role}    Equipment status by commodity    timeout=20
    IF    ${is_mock}
        Element Text Should Contain Now    ${commodities}    Motor Transport
    ELSE
        ${rows}=    Element Text    ${commodities}
        Should Not Be Empty    ${rows}
    END
    Page Overflow Should Be At Most    0
    # On a phone the report's own filters sit behind Filters.
    IF    ${width} < 768    Show Report Filters
    Click Role Element    switch    MARES-reportable only    exact=${True}
    Wait For Url Pattern    mares=true
    Wait Until Keyword Succeeds    15s    250ms    MARES Only Took Effect    ${all}    ${role}    ${is_mock}
    IF    ${is_mock}
        # Mock data: only the motor transport (D) TAMCNs are marked, so every type left is MARES-reportable.
        ${types}=    Wait For Role Element    ${role}    Equipment status by vehicle type
        Element Text Should Contain Now    ${types}    MARES-reportable
        ${commodities}=    Wait For Role Element    ${role}    Equipment status by commodity
        Wait Until Keyword Succeeds    10s    250ms    Element Should Not Have Text    ${commodities}    Engineer
    END
    Page Overflow Should Be At Most    0
    Reports Writes Should Not Have Been Tried

Element Should Not Have Text
    [Arguments]    ${element}    ${text}
    ${now}=    Element Text    ${element}
    Should Not Contain    ${now}    ${text}

Check Ownership And Records To Fix
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${role}=    Set Variable If    ${width} < 768    list    table
    ${unit}=    Equip Report Unit    110
    Open Equip Report    ${unit}    ${width}    ${height}
    Click Role Element    radio    Ownership and records to fix    exact=${True}    timeout=20
    Wait For Url Pattern    view=ownership
    ${summary}=    Set Variable    css:[data-testid="ownership-summary"]
    Wait Until Keyword Succeeds    20s    250ms    Element Text Should Match    ${summary}    \\d+ authorized · \\d+ owned · \\d+ held
    Wait Until Keyword Succeeds    15s    250ms    Element Text Should Match    ${summary}    (\\d+ records? to fix\\.|Every record agrees: nothing to fix\\.)
    ${comparison}=    Wait For Role Element    ${role}    Ownership by vehicle type    timeout=20
    Verify Role Element Visible    link    within=${comparison}
    Page Overflow Should Be At Most    0
    ${none_shown}=    Run Keyword And Return Status    Element Text Should Match    ${summary}    Every record agrees
    IF    ${none_shown} and not ${is_mock}
        Log    This unit has no record to fix: the Records to fix filters are not checked.    WARN
        RETURN
    END
    ${fixes}=    Wait For Role Element    list    Records to fix    exact=${True}    timeout=20
    IF    ${is_mock}    Element Text Should Contain Now    ${fixes}    Lent out
    # A reason with records: Status differs on the mock (and when the site has one), else the first reason offered.
    ${differs}=    Count Role Elements    radio    /^Status differs \\(\\d+\\)$/
    IF    ${is_mock} or ${differs} > 0
        Click Role Element    radio    /^Status differs \\(\\d+\\)$/
        Wait For Url Pattern    why=STATUS_DIFFERS
        IF    ${is_mock}    Element Text Should Contain Now    ${fixes}    GCSS-MC: Deadlined
        ${reason}=    Set Variable    Status differs
    ELSE
        ${label}=    Execute Javascript
        ...    const r = [...document.querySelectorAll('[role=radio], input[type=radio]')].map((e) => (e.getAttribute('aria-label') || e.labels?.[0]?.textContent || e.textContent || '').trim()).find((t) => /^(?!All)[A-Z].* \\(\\d+\\)$/.test(t));
        ...    return r || null;
        Skip If    $label is None    This unit's records to fix offer no reason to filter on.
        Click Role Element    radio    ${label}    exact=${True}
        Wait For Url Pattern    why=
        ${reason}=    Evaluate    re.sub(r' \\(\\d+\\)$', '', $label)    modules=re
    END
    # Every record left has this reason (a record may have another one too).
    ${fixes}=    Wait For Role Element    list    Records to fix    exact=${True}
    ${first}=    First List Item    ${fixes}
    Wait Until Keyword Succeeds    10s    250ms    Every Fix Has Reason    ${fixes}    ${reason}
    Page Overflow Should Be At Most    0
    # A record opens the vehicle's page, where it is fixed.
    Click Role Element    link    within=${fixes}
    Wait For Url Pattern    records/equipment/\\d+
    Reports Writes Should Not Have Been Tried

Every Fix Has Reason
    [Arguments]    ${fixes}    ${reason}
    ${cards}=    Own List Items Count    ${fixes}
    ${with}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('ul[aria-label="Why it is listed"]')].filter((u) => u.textContent.includes(arguments[1])).length;
    ...    ARGUMENTS    ${fixes}    ${reason}
    Should Be Equal As Integers    ${with}    ${cards}    ${with} of ${cards} records to fix have ${reason}.

Open Fix Filter
    [Documentation]    Opens the ownership view filtered on one reason (${why}) and returns its first record to fix; on
    ...                local and live skips when the unit has none.
    [Arguments]    ${query}    ${width}    ${height}    ${reason_words}
    ${is_mock}=    Is Mock Mode
    Open Equip Report    ${query}    ${width}    ${height}
    Wait Until Keyword Succeeds    20s    250ms    Element Text Should Match    css:[data-testid="ownership-summary"]    \\d+ authorized
    ${has}=    Run Keyword And Return Status    Wait For Role Element    list    Records to fix    exact=${True}    timeout=10
    IF    not ${is_mock}    Skip If    not ${has}    This unit has no ${reason_words} record on this site.
    ${fixes}=    Wait For Role Element    list    Records to fix    exact=${True}
    ${first}=    First List Item    ${fixes}
    Element Text Should Contain Now    ${first}    ${reason_words}    timeout=20s
    RETURN    ${first}

Check Lent Out Record
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${role}=    Set Variable If    ${width} < 768    list    table
    ${unit}=    Equip Report Unit    110
    ${first}=    Open Fix Filter    ${unit}view=ownership&why=LENT_OUT    ${width}    ${height}    Lent out
    IF    ${is_mock}
        ${comparison}=    Wait For Role Element    ${role}    Ownership by vehicle type
        Element Text Should Contain Now    ${comparison}    no T/E line
    END
    ${text}=    Element Text    ${first}
    Should Not Contain    ${text}    Operational - Degraded
    ${can}=    Count Role Elements    button    Ask for it back    exact=${True}    within=${first}
    IF    not ${is_mock}    Skip If    ${can} == 0    This account may not transfer equipment (no Ask for it back).
    ${href}=    Get Role Element Attribute    link    Start transfer    href    exact=${True}    within=${first}
    Should Match Regexp    ${href}    /protected/equipment/transferOutbox/full\\?equipment=\\d+&from=\\d+&to=\\d+
    Click Role Element    button    Ask for it back    exact=${True}    within=${first}
    ${dialog}=    Wait For Role Element    alertdialog
    Fill Role Element    textbox    /Why/    Needed for the exercise on Monday.    within=${dialog}
    Page Overflow Should Be At Most    0
    IF    $TARGET == 'live'
        # Read-only: the request is not sent.
        Click Role Element    button    Cancel    exact=${True}    within=${dialog}
        Verify Role Element Hidden    alertdialog
        Reports Writes Should Not Have Been Tried
        RETURN
    END
    Click Role Element    button    Ask for it back    exact=${True}    within=${dialog}
    Verify Role Element Hidden    alertdialog
    IF    ${is_mock}
        Page Text Should Match    Asked CLB-11 \\(mock\\) to give .* back
    ELSE
        Page Text Should Match    Asked .+ to give .* back
    END

Check Return Borrowed
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${unit}=    Equip Report Unit    112
    ${first}=    Open Fix Filter    ${unit}sub=false&view=ownership&why=BORROWED    ${width}    ${height}    Borrowed
    Role Count Should Reach    button    Ask for it back    0    within=${first}    exact=${True}
    ${can}=    Count Role Elements    button    Return    exact=${True}    within=${first}
    IF    not ${is_mock}    Skip If    ${can} == 0    This account may not transfer equipment (no Return).
    Click Role Element    button    Return    exact=${True}    within=${first}
    ${dialog}=    Wait For Role Element    alertdialog
    Element Text Should Match Now    ${dialog}    Return .* to .*\\?
    Element Text Should Contain Now    ${dialog}    It goes back to
    Fill Role Element    textbox    /Why/    Exercise over.    within=${dialog}
    Page Overflow Should Be At Most    0
    IF    not ${is_mock}
        # A return moves the vehicle to its owner for good: the step is read and left (local and live).
        Verify Role Element Visible    button    /^Return to /    within=${dialog}
        Click Role Element    button    Cancel    exact=${True}    within=${dialog}
        Verify Role Element Hidden    alertdialog
        Reports Writes Should Not Have Been Tried
        RETURN
    END
    Click Role Element    button    /^Return to /    within=${dialog}
    Verify Role Element Hidden    alertdialog
    Page Text Should Match    Returned .* to .* \\(2 people told

# ==============================================================================
# clc2s-fops-equipment
# ==============================================================================
Make Local Plan On Iron Tide
    [Documentation]    Local: a native Future ops plan of demo.all's unit on Operation IRON TIDE (TEST) (fops-1dsb-test),
    ...                as Start planning makes one (POST /fops/plans, then its operation). Archived in the teardown.
    ${suffix}=    Evaluate    random.randint(10000, 99999)    modules=random
    ${plan}=    Api Call Should Pass    POST    /fops/plans
    ...    ${{ {'name': 'E2E CLC2S equipment ' + str($suffix), 'body': {'schema': 'gladm_fops_plan/v1'}} }}
    Set Test Variable    ${PLAN_MADE}    ${plan}[id]
    Api Call Should Pass    PUT    /fops/plans/${plan}[id]/workflow    ${{ {'operationId': int($IRON_TIDE_ID)} }}
    RETURN    ${plan}[id]

Cargo Lift Of Force
    [Documentation]    liftOf: the number in the force totals' "Cargo lift N available" (None while there is none).
    ${n}=    Execute Javascript
    ...    const t = document.querySelector('[data-slot=fops-force] [data-slot=fops-force-totals]');
    ...    const m = /Cargo lift(\\d+) available/.exec(t ? t.textContent : ''); return m ? Number(m[1]) : null;
    RETURN    ${n}

Cargo Lift Should Be
    [Arguments]    ${expected}
    ${n}=    Cargo Lift Of Force
    Should Be Equal As Integers    ${n}    ${expected}

Force Has Read Its Units
    ${state}=    Execute Javascript
    ...    const f = document.querySelector('[data-slot=fops-force]'); if (!f) return 'none';
    ...    if (!f.querySelector('[data-unit]')) return 'no unit yet';
    ...    return f.textContent.includes('Reading…') ? 'reading' : 'ok';
    Should Be Equal    ${state}    ok    The force has not read its units yet (${state}).

Unit Writes Of The Page
    [Documentation]    The page's non-GET fetches to /units, /equipment or /tamcns (the unit records): none may be sent.
    ${all}=    Get Captured Fetch Requests
    ${hits}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if f.get('method', 'GET').upper() != 'GET' and re.search(r'/(units|equipment|tamcns)\\b', f.get('url', '').split('?')[0])]
    ...    modules=re
    RETURN    ${hits}

Check Fops Equipment For The Plan
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    $TARGET == 'local'
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    runtime_monitors=${True}
        Local Scenario Loaded    ${FOPS_1DSB_SCENARIO}
        ${id}=    Make Local Plan On Iron Tide
        Goto E2E App    protected/future-ops/${id}/problem-framing
        Native Future Ops Should Show    2    Problem framing    timeout=45s
    ELSE
        # Mock: plan 501 as an S-4. Live: the account's first plan, read-only (Future ops writes blocked).
        Open Native Plan Step    ${width}    ${height}    problem-framing    Problem framing    runtime_monitors=${True}
    END
    ${force}=    Set Variable    [data-slot=fops-force]
    Fops Text Should Match    ${force} [data-slot=fops-force-totals]    Cargo lift\\d+ available    timeout=45s
    # The totals are on the page before the units' figures: until each unit is read they count 0 trucks.
    Wait Until Keyword Succeeds    45s    500ms    Force Has Read Its Units
    ${before}=    Cargo Lift Of Force
    Should Be True    ${before} > 0    The force has no cargo lift (${before}).
    IF    $TARGET == 'live'
        Fops Page Checked
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END

    # 4 MTVRs from the MPF pool: with no unit, Phase I on.
    ${section}=    Set Variable    ${force} [data-slot=fops-force-equipment-assumptions]
    ${form}=    Set Variable    ${section} [data-slot=fops-force-eq-form]
    Fops Click    ${section} [data-slot=fops-force-eq-add]
    ${tamcn}=    Labelled Control    ${form}    TAMCN    exact=${True}
    e2e_future_ops_steps.Fill Field    ${tamcn}    D0003
    Click Role Element    option    /D0003/
    ${many}=    Labelled Control    ${form}    How many    exact=${True}
    e2e_future_ops_steps.Fill Field    ${many}    4
    ${why}=    Labelled Control    ${form}    Why    exact=${True}
    e2e_future_ops_steps.Fill Field    ${why}    MPF offload: 4 MTVRs from the pool
    Fops Page Checked
    Fops Click    ${form} [data-slot=fops-force-eq-save]
    Fops Text Should Contain    ${section} [data-equipment=eq-1]    4 more D0003
    Fops Text Should Contain    ${section} [data-equipment=eq-1]    with no unit, from Phase I on
    ${after}=    Evaluate    int($before) + 4
    Wait Until Keyword Succeeds    15s    250ms    Cargo Lift Should Be    ${after}
    Fops Page Checked

    # C271: the T/E for analysis, from the equipment table.
    ${table}=    Set Variable    ${force} [data-slot=fops-force-equipment]
    Fops Click    ${table} summary
    Click Role Element    button    Change D0198 for this plan    exact=${True}    within=${table}
    ${fewer}=    Wait For Role Element    radio    /Fewer/    within=${form}
    Click Element    ${fewer}
    ${many}=    Labelled Control    ${form}    How many    exact=${True}
    e2e_future_ops_steps.Fill Field    ${many}    2
    ${until}=    Labelled Control    ${form}    To the end of    exact=${True}
    Select From List By Value    ${until}    1
    Fops Click    ${form} [data-slot=fops-force-eq-save]
    Fops Text Should Contain    ${section} [data-equipment=eq-2]    2 fewer D0198
    Fops Text Should Contain    ${section} [data-equipment=eq-2]    in Phase I
    Fops Text Should Contain    ${table}    −2
    Fops Page Checked

    # Take the first line out again (the plan keeps it in its revisions).
    Click Role Element    button    /^Remove: 4 more D0003/    within=${section}
    Fops Count Should Be    ${section} [data-equipment=eq-1]    0
    ${writes}=    Unit Writes Of The Page
    Should Be Empty    ${writes}    The page wrote to the unit records: ${writes}

# ==============================================================================
# clc2s-operations
# ==============================================================================
Operation Card
    [Arguments]    ${phase}
    RETURN    ${OPERATION_CARD}\[data-phase="${phase}"]

Make Local Operation Copy
    [Documentation]    Local: a copy of the logc2-clb scenario's Operation STONE ANVIL (with its phases and tasks) for this
    ...                test, in demo.all's unit, starting tomorrow; its own start then moved to a day before its first
    ...                phase, so the date check offers "Use the phases’ dates". Removed in the teardown. Returns its id.
    Local Scenario Loaded    ${LOGC2_SCENARIO}
    ${suffix}=    Evaluate    random.randint(10000, 99999)    modules=random
    ${name}=    Set Variable    E2E CLC2S operation ${suffix}
    ${start}=    Evaluate    (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(days=1)).replace(microsecond=0).isoformat().replace('+00:00', 'Z')    modules=datetime
    ${made}=    Api Call Should Pass    POST    /logc2/operations/${STONE_ANVIL_ID}/copy
    ...    ${{ {'name': $name, 'startsAt': $start, 'withTasks': True} }}    what=Copying Operation STONE ANVIL
    ${id}=    Set Variable    ${made}[operation][operation][id]
    Append To List    ${OPS_MADE}    ${id}
    ${detail}=    Api Call Should Pass    GET    /logc2/operations/${id}
    ${first}=    Evaluate    min(p['startsAt'] for p in $detail['phases'] if p.get('startsAt'))
    ${last}=    Evaluate    max((p.get('endsAt') or p['startsAt']) for p in $detail['phases'] if p.get('startsAt'))
    ${early}=    Evaluate    (datetime.datetime.fromisoformat($first.replace('Z', '+00:00')) - datetime.timedelta(days=1)).isoformat()    modules=datetime
    Api Call Should Pass    PUT    /logc2/operations/${id}
    ...    ${{ {'startsAt': $early, 'endsAt': $last, 'expectedVersion': $detail['operation']['version']} }}
    ...    what=Moving the copy's start before its first phase
    RETURN    ${id}

Open Operation View
    [Documentation]    LogC2 › Orders › Operation. Mock: the practice operation. Local: the test's own copy of it (made
    ...                here). Returns the operation's id on local (None on mock).
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open CLC2S Page    ${NONE}    ${width}    ${height}
    IF    ${is_mock}
        Goto E2E App    protected/logc2/orders?view=operation
        RETURN    ${NONE}
    END
    ${id}=    Make Local Operation Copy
    Goto E2E App    protected/logc2/orders?op=${id}&view=operation
    RETURN    ${id}

Check Operation Dates And Periods
    [Arguments]    ${width}    ${height}
    Require Mock Or Local    ${WRITES_REASON}
    ${is_mock}=    Is Mock Mode
    Open CLC2S Page    ${NONE}    ${width}    ${height}
    IF    ${is_mock}
        Goto E2E App    protected/logc2/orders
        Click Role Element    radio    Operation    exact=${True}    timeout=20
    ELSE
        ${id}=    Make Local Operation Copy
        Goto E2E App    protected/logc2/orders?op=${id}
        Click Role Element    radio    Operation    exact=${True}    timeout=20
    END
    ${card2}=    Operation Card    2
    Wait Until Keyword Succeeds    20s    250ms    Element Should Contain    css:${card2}    Phase II
    Verify Role Element Visible    list    Tasks, Phase II    exact=${True}    within=${card2}
    Page Overflow Should Be At Most    0
    Axe Clean Main
    ${warnings}=    Set Variable    [data-slot="date-warnings"]
    Click Role Element    button    Use the phases’ dates    exact=${True}    within=${warnings}
    IF    not ${is_mock}
        # The site's copy may have more dates to fix than the mock's one: each is fixed in turn.
        Wait Until Keyword Succeeds    20s    1s    Dates Fixed Or Fix The Next
    END
    Wait Until Element Is Visible    css:[data-slot="dates-ok"]    timeout=15s

    Click Role Element    button    Add a time period, Phase III    exact=${True}
    ${form}=    Wait For Role Element    dialog
    ${name}=    Wait For Role Element    textbox    /^Name/    within=${form}
    Field Value Should Be    ${name}    Day 1
    Element Should Not Scroll Sideways    ${form}
    Click Role Element    button    Add it, then the next    exact=${True}    within=${form}
    Field Value Should Be    ${name}    Day 2
    Click Role Element    button    Add it    exact=${True}    within=${form}
    Verify Role Element Hidden    dialog
    ${card3}=    Operation Card    3
    Css Count Should Be    ${card3} [data-slot="period-row"]    2
    Page Overflow Should Be At Most    0

Dates Fixed Or Fix The Next
    ${ok}=    Run Keyword And Return Status    Page Should Contain Element    css:[data-slot="dates-ok"]
    IF    ${ok}    RETURN
    ${fix}=    Execute Javascript
    ...    const b = document.querySelector('[data-slot="date-warnings"] [data-action="fix-date"]:not([disabled])'); if (b) { b.click(); return true; } return false;
    Fail    Dates still to fix (pressed the next fix: ${fix}).

Axe Clean Main
    [Documentation]    axeClean: notices dismissed, axe (WCAG 2.1 A/AA) clean on main.
    Dismiss Sonner Notifications
    Run Accessibility Audit    include_selector=main

Check Start From The Old Operation
    [Arguments]    ${width}    ${height}
    Require Mock Or Local    ${WRITES_REASON}
    ${is_mock}=    Is Mock Mode
    Open Operation View    ${width}    ${height}
    Click Role Element    button    Start another from this    exact=${True}    timeout=20
    ${form}=    Wait For Role Element    dialog
    Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    css:[data-slot="copy-words"]    Comes over: 3 phases and
    IF    ${is_mock}
        ${name}=    Set Variable    Operation IRON TIDE
    ELSE
        ${suffix}=    Evaluate    random.randint(10000, 99999)    modules=random
        ${name}=    Set Variable    Operation E2E COPY ${suffix}
    END
    Fill Role Element    textbox    /^Name/    ${name}    within=${form}
    Element Should Not Scroll Sideways    ${form}
    Click Role Element    button    Start the operation    exact=${True}    within=${form}
    IF    not ${is_mock}
        ${url}=    Wait For Url Pattern    [?&]op=(?!${OPS_MADE}[0]\\b)\\d+
        ${new}=    Evaluate    re.search(r'[?&]op=(\\d+)', $url).group(1)    modules=re
        Append To List    ${OPS_MADE}    ${new}
    END
    Verify Role Element Visible    heading    ${name}    exact=${True}    level=2    timeout=20
    ${card3}=    Operation Card    3
    Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    css:${card3}    Phase III
    Page Overflow Should Be At Most    0

Check Remove And Put Back
    [Arguments]    ${width}    ${height}
    Require Mock Or Local    ${WRITES_REASON}
    ${is_mock}=    Is Mock Mode
    ${id}=    Open Operation View    ${width}    ${height}
    ${card1}=    Operation Card    1
    Click Role Element    button    Remove Phase I    exact=${True}    timeout=20
    ${form}=    Wait For Role Element    dialog
    Fill Role Element    textbox    /^Why/    Done in garrison    within=${form}
    Click Role Element    button    Remove    exact=${True}    within=${form}
    Css Count Should Be    ${card1}    0
    Click Element    css:[data-slot="removed-parts"] summary
    Click Role Element    button    /^Put “Phase (1|I)\\b/
    Wait Until Element Is Visible    css:${card1}    timeout=15s

    Click Element    css:[data-action="remove-operation"]
    ${form}=    Wait For Role Element    dialog
    IF    ${is_mock}
        Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    css:[data-slot="remove-effects"]    Orders (4 issued or received)
    ELSE
        Wait Until Element Is Visible    css:[data-slot="remove-effects"]    timeout=15s
    END
    Fill Role Element    textbox    /^Why/    Made by mistake    within=${form}
    Element Should Not Scroll Sideways    ${form}
    Click Role Element    button    Remove the operation    exact=${True}    within=${form}
    IF    ${is_mock}
        Page Text Should Show    No operation yet
        ${back}=    Set Variable    /^Put Operation STONE ANVIL back/
    ELSE
        # demo.all sees every operation: once this one is gone, GLADM shows another one or none.
        Wait Until Keyword Succeeds    20s    250ms    Operation Not Shown    ${id}
        ${detail}=    Api Call    GET    /logc2/operations?deleted=true
        ${name}=    Evaluate    next(re.sub(r'\\s*\\(practice\\)$', '', o['name']) for ops, i in [($detail['body']['operations'], str($id))] for o in ops if str(o['id']) == i)    modules=re
        ${back}=    Set Variable    Put ${name} back
    END
    # On a phone the page is now so short that the removed operations and Put ... back sit at the foot, under the
    # removals' toasts: clear them first.
    Dismiss Sonner Notifications
    Execute Javascript    document.querySelector('[data-slot="removed-operations"] summary').scrollIntoView({block: 'center'});
    ${opened}=    Run Keyword And Return Status    Click Element    css:[data-slot="removed-operations"] summary
    IF    not ${opened}
        # A toast without a close button still covers it: wait for the toasts to go.
        Wait Until Keyword Succeeds    15s    500ms    Click Element    css:[data-slot="removed-operations"] summary
    END
    Dismiss Sonner Notifications
    Click Role Element    button    ${back}
    Wait Until Element Is Visible    css:${card1}    timeout=20s
    Page Overflow Should Be At Most    0

Operation Not Shown
    [Arguments]    ${id}
    ${shown}=    Execute Javascript
    ...    const v = document.querySelector('[data-slot="operation-view"]'); return v ? v.getAttribute('data-op') : null;
    Should Not Be Equal As Strings    ${shown}    ${id}    Operation ${id} is still shown.

Check Reader Reaches The Operation
    ${is_mock}=    Is Mock Mode
    IF    $TARGET == 'local'
        # A General user no longer opens LogC2 (ROLE_APPS: tcpt, motorpool). demo.eventmanager (Event manager, 1st MLG)
        # opens it and reads Operation IRON TIDE (TEST) without changing it (canEdit false).
        Open CLC2S Page    ${NONE}    1440    900
        Local Scenario Loaded    ${FOPS_1DSB_SCENARIO}
        Close E2E Browser
        Open CLC2S Page    protected/logc2/task-org    1440    900    local_user=${LOCAL_LOGC2_READER}
        Skip If Live Page Denied    LogC2
    ELSE
        Open CLC2S Page    protected/logc2/task-org    1440    900    seeds=${LOGC2_VIEWER_SEED}    what=LogC2
    END
    ${link}=    Run Keyword And Return Status    Wait For Role Element    link    Dates, phases and tasks    exact=${True}    timeout=20
    IF    not ${is_mock}    Skip If    not ${link}    This account has no operation in LogC2 (no Dates, phases and tasks link).
    Click Role Element    link    Dates, phases and tasks    exact=${True}
    Wait For Url Pattern    logc2/orders\\?.*view=operation
    ${card2}=    Operation Card    2
    Wait Until Keyword Succeeds    20s    250ms    Element Should Contain    css:${card2}    Phase II
    ${reader}=    Run Keyword And Return Status    Page Should Contain Element    css:[data-slot="viewer-note"]
    IF    ${is_mock} or $TARGET == 'local'
        Should Be True    ${reader}    The page does not say the reader can only read the operation.
    END
    IF    ${reader}
        Role Count Should Reach    button    ${NONE}    0    within=[data-slot="operation-view"]
    ELSE
        Log    The live account may change this operation: the no-buttons check is left out.    WARN
    END

# ==============================================================================
# clc2s-requests
# ==============================================================================
Make Local Group Requests
    [Documentation]    Local: two TMRs of the test's own requested by demo.all's unit (submitted, open, in no group),
    ...                supported by 1st DSB (a unit may not support its own TMR without a support section,
    ...                REQUEST_NO_SUPPORT_SECTION). Returns their numbers.
    ${mine}=    Set Variable    {"id": ${LOCAL_MY_UNIT_ID}}
    ${support}=    Set Variable    {"id": ${LOCAL_BATTALION_ID}}
    @{numbers}=    Create List
    FOR    ${i}    IN RANGE    2
        ${id}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    30    Submitted    requestingUnit=${mine}    originatingUnit=${mine}
        ...    supportingUnit=${support}
        Append To List    ${MASTER_MEMBERS}    ${id}
        ${number}=    Request Field    ${id}    requestNumber
        Append To List    ${numbers}    ${number}
    END
    RETURN    ${numbers}

Pick Request In Picker
    [Documentation]    Finds a request by its number in the picker and ticks it.
    [Arguments]    ${dialog}    ${number}
    Fill Role Element    searchbox    Find requests    ${number}    within=${dialog}
    Click Role Element    checkbox    /^${number}/    within=${dialog}    timeout=20

Check Master Request Group
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    Open CLC2S Page    protected/requests/master    ${width}    ${height}    what=Master requests
    ${numbers}=    Create List
    IF    $TARGET == 'local'
        ${numbers}=    Make Local Group Requests
    END
    Click Role Element    button    New master request    exact=${True}    timeout=20
    ${dialog}=    Wait For Role Element    alertdialog
    Fill Role Element    textbox    /Name/    Range week    within=${dialog}
    ${picker}=    Set Variable    [data-testid="master-picker"]
    IF    $TARGET == 'local'
        FOR    ${number}    IN    @{numbers}
            Pick Request In Picker    ${dialog}    ${number}
        END
    ELSE
        Verify Role Element Visible    checkbox    within=${picker}    timeout=20
        IF    ${is_live}
            ${n}=    Count Role Elements    checkbox    within=${picker}
            Skip If    ${n} < 2    The live account has fewer than two open requests to group.
        END
        Click Role Element    checkbox    within=${picker}    index=0
        Click Role Element    checkbox    within=${picker}    index=1
    END
    Page Text Should Show    2 picked.
    IF    ${is_live}
        # Read-only: no group is made.
        Click Role Element    button    Cancel    exact=${True}    within=${dialog}
        Verify Role Element Hidden    alertdialog
        Reports Writes Should Not Have Been Tried
        RETURN
    END
    Click Role Element    button    Create group    exact=${True}    within=${dialog}
    ${detail}=    Set Variable    css:[data-testid="master-detail"]
    Wait Until Keyword Succeeds    20s    250ms    Element Should Contain    ${detail}    Range week
    Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    ${detail}    2 requests, 2 still open
    Page Overflow Should Be At Most    0
    Click Role Element    button    Close group    exact=${True}    within=[data-testid="master-detail"]
    ${confirm}=    Wait For Role Element    alertdialog
    Click Role Element    button    Close group    exact=${True}    within=${confirm}
    Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    ${detail}    Its requests kept their own status
    Click Role Element    link    within=[data-testid="master-detail"]
    Wait For Url Pattern    protected/requests/\\d+
    IF    ${is_mock}
        Wait Until Keyword Succeeds    20s    250ms    Element Should Contain    css:[data-testid="master-note"]    In master request MR-0001
    ELSE
        Wait Until Keyword Succeeds    20s    250ms    Element Text Should Match    css:[data-testid="master-note"]    In master request MR-\\d+
    END

Check Attached Requests
    [Arguments]    ${width}    ${height}
    Open CLC2S Page    protected/requests/attached?sub=true    ${width}    ${height}    what=Attached requests
    ${rows}=    Set Variable    css:[data-testid="attached-rows"]
    # Walk D7 F01, F02: from today on, no drafts, each row true to where it stands.
    Wait Until Keyword Succeeds    20s    250ms    Element Text Should Match    ${rows}    \\d+ requests? from today on, soonest first
    Element Should Not Contain    ${rows}    Draft
    ${is_mock}=    Is Mock Mode
    ${none_shown}=    Run Keyword And Return Status    Element Text Should Match    ${rows}    (^|\\D)0 requests from today on
    IF    ${is_mock} or not ${none_shown}
        Element Text Should Match    ${rows}    Sent to your unit, not accepted yet|Your unit supports it
    END
    Page Overflow Should Be At Most    0
    IF    ${width} < 768
        # The filters fold into one bar, so the first request is on the first screen.
        ${bar}=    Wait For Role Element    button    /^Filters: .* · from today/
        ${top}=    Execute Javascript    return document.querySelector('[data-testid="attached-rows"]').getBoundingClientRect().y;
        Should Be True    ${top} < ${height}    The requests start below the first screen (${top}px).
        Click Element    ${bar}
    END
    Click Role Element    switch    Past requests too    exact=${True}
    Wait For Url Pattern    past=true
    Wait Until Keyword Succeeds    15s    250ms    Element Text Should Match    ${rows}    \\d+ requests?, soonest first
    Click Role Element    checkbox    /^Transport \\(TMR\\)/
    Wait For Url Pattern    services=
    Click Role Element    switch    Closed requests too    exact=${True}
    Wait For Url Pattern    closed=true
    Reports Writes Should Not Have Been Tried

Put Local TMR On A Load
    [Documentation]    Local: a TMR of the test's own (submitted, supported by demo.all's unit), a New mission with it
    ...                (Create Local Mission For TMR), and a load of that mission carrying all of the TMR's first cargo
    ...                line (POST /missions/{id}/loads, then PUT .../loads/{loadId} with loadTmrCargo, as the load form
    ...                does). The mission (and its load) and the TMR are deleted in the teardown. Returns the TMR's id.
    ${mine}=    Set Variable    {"id": ${LOCAL_MY_UNIT_ID}}
    ${tmr}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    30    Submitted    supportingUnit=${mine}
    ${mission}=    Create Local Mission For TMR    ${tmr}
    ${request}=    Api Call Should Pass    GET    /transportation-requests/${tmr}
    ${line}=    Evaluate    ($request.get('cargo') or [None])[0]
    Should Not Be Equal    ${line}    ${None}    TMR ${tmr} has no cargo line.
    ${load}=    Api Call Should Pass    POST    /missions/${mission}/loads
    ...    ${{ {'organizationId': int($LOCAL_MY_UNIT_ID), 'missionId': int($mission), 'driverId': None, 'aDriverId': None, 'vmcId': None, 'trailerId': None, 'tandemId': None, 'statusId': None, 'dispatchStatusId': None, 'dispatchStatusDate': None, 'destination': None, 'reportTo': None, 'requestedBy': None, 'comments': 'E2E test load', 'primeMoverId': None} }}
    ...    what=Adding a load to mission ${mission}
    ${body}=    Evaluate
    ...    {'organizationId': int($LOCAL_MY_UNIT_ID), 'missionId': int($mission), 'statusId': None, 'vmcId': None, 'trailerId': None, 'tandemId': None, 'requestedBy': None, 'destination': None, 'reportTo': None, 'roundRobin': None, 'driverId': None, 'aDriverId': None, 'comments': 'E2E test load', 'dispatchStatusId': None, 'dispatchStatusDate': None, 'primeMoverId': None, 'cargoItems': None, 'loadContainers': None, 'loadTmrCargo': [{'cargoItemId': $line['id'], 'quantity': int($line.get('cargoQuantity') or 1)}], 'expectedVersion': $load.get('version')}
    Api Call Should Pass    PUT    /missions/${mission}/loads/${load}[id]    ${body}    what=Putting TMR ${tmr}'s cargo on load ${load}[id]
    ${on}=    Api Call Should Pass    GET    /transportation-requests/${tmr}/line-assignments
    ${carried}=    Evaluate    any((l.get('onLoads') or 0) > 0 for l in $on.get('lines', []))
    Should Be True    ${carried}    TMR ${tmr}'s cargo is on no load after the load was saved: ${on}
    RETURN    ${tmr}

Check Unassign Line From Loads
    [Arguments]    ${width}    ${height}
    Require Mock Or Local    ${WRITES_REASON} It needs a TMR on a load still being planned.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open CLC2S Page    protected/requests/6007    ${width}    ${height}
    ELSE
        Open CLC2S Page    ${NONE}    ${width}    ${height}
        ${tmr}=    Put Local TMR On A Load
        Goto E2E App    protected/requests/${tmr}
    END
    ${panel}=    Set Variable    css:[data-testid="line-assignments"]
    Wait Until Keyword Succeeds    20s    250ms    Element Should Contain    ${panel}    On loads
    IF    ${is_mock}
        Element Should Contain    ${panel}    In-Planning
    ELSE
        Element Text Should Match    ${panel}    on load .*\\(mission .*\\)
    END
    Page Overflow Should Be At Most    0
    Click Role Element    button    Unassign    exact=${True}    within=[data-testid="line-assignments"]
    ${dialog}=    Wait For Role Element    alertdialog
    Fill Role Element    textbox    /Why/    Truck down, moving it to tomorrow    within=${dialog}
    Click Role Element    button    Unassign    exact=${True}    within=${dialog}
    Wait Until Page Does Not Contain Element    ${panel}    timeout=15s

# ==============================================================================
# clc2s-toe-by-hand
# ==============================================================================
TOE Unit
    [Documentation]    The unit whose T/O&E is changed: HQ Co, 1st DSB (111) on the mock; 1st DSB GDC on local, with the
    ...                fops-1dsb-test practice T/O&E loaded. Returns its id and heading.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    111    Headquarters Company, 1st DSB
    Local Scenario Loaded    ${FOPS_1DSB_SCENARIO}
    RETURN    ${LOCAL_MY_UNIT_ID}    Group Distribution Company, 1st DSB

Put Line Back For Cleanup
    [Documentation]    Local: remembers a unit line the teardown puts back (when the test left it changed), and puts back a
    ...                change left by an earlier run now (refusals ignored: nothing to put back).
    [Arguments]    ${unit}    ${kind}    ${key}
    ${line}=    Create Dictionary    unit=${unit}    kind=${kind}    key=${key}
    Append To List    ${LINES_TO_PUT_BACK}    ${line}
    Api Call    POST    /units/${unit}/structure/lines/put-back    ${{ {'kind': $kind, 'key': $key, 'reason': $CLEANUP_REASON} }}

T/E Line Element
    [Documentation]    D0003's line: a list item of "T/E equipment" on a phone, else the table row with its "show the
    ...                vehicles" link.
    [Arguments]    ${tamcn}    ${phone}
    ${el}=    Execute Javascript
    ...    const [tamcn, phone] = [arguments[0], arguments[1]];
    ...    if (phone) { const l = document.querySelector('ul[aria-label="T/E equipment"], ol[aria-label="T/E equipment"], [role=list][aria-label="T/E equipment"]'); return l ? ([...l.querySelectorAll('li, [role=listitem]')].find((li) => li.textContent.includes(tamcn)) || null) : null; }
    ...    const a = [...document.querySelectorAll('a')].find((x) => (x.getAttribute('aria-label') || x.textContent).trim() === tamcn + ': show the vehicles'); return a ? a.closest('tr, [role=row]') : null;
    ...    ARGUMENTS    ${tamcn}    ${phone}
    Should Not Be Equal    ${el}    ${None}    No ${tamcn} line on the T/E yet.
    RETURN    ${el}

T/E Line Should Contain
    [Arguments]    ${tamcn}    ${phone}    ${text}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    T/E Line Contains Now    ${tamcn}    ${phone}    ${text}

T/E Line Contains Now
    [Arguments]    ${tamcn}    ${phone}    ${text}
    ${el}=    T/E Line Element    ${tamcn}    ${phone}
    Element Text Contains    ${el}    ${text}

Check Change T/E By Hand
    [Arguments]    ${width}    ${height}
    Require Mock Or Local    ${WRITES_REASON}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 640
    Open CLC2S Page    ${NONE}    ${width}    ${height}
    ${unit}    ${heading}=    TOE Unit
    IF    not ${is_mock}    Put Line Back For Cleanup    ${unit}    EQUIPMENT    D0003
    Goto E2E App    protected/records/units/${unit}?tab=te&sub=0
    Verify Role Element Visible    heading    ${heading}    exact=${True}    level=1    timeout=20

    Click Role Element    button    Change the T/E    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    /^Change the T\\/E of /
    Fill Role Element    combobox    /Equipment \\(TAMCN\\)/    D0003    within=${dialog}
    Click Role Element    option    /D0003/    within=${dialog}
    ${now}=    Set Variable    css:[role="dialog"] [data-testid="line-now"]
    IF    ${is_mock}
        Wait Until Keyword Succeeds    15s    250ms    Element Text Should Be    ${now}    D0003 now: 6 authorized (practice T/O&E).
        ${n}=    Set Variable    6
    ELSE
        Wait Until Keyword Succeeds    15s    250ms    Element Text Should Match    ${now}    ^D0003 now: \\d+ authorized
        ${words}=    Get Text    ${now}
        ${n}=    Evaluate    re.match(r'D0003 now: (\\d+)', $words).group(1)    modules=re
    END
    ${more}=    Evaluate    str(int($n) + 2)
    T/E Line Should Contain    D0003    ${phone}    ${n}
    Fill Role Element    spinbutton    /Authorized/    ${more}    within=${dialog}
    Fill Role Element    textbox    /Why/    MCBul 3000 adds two    within=${dialog}
    Run Accessibility Audit    include_selector=[role="dialog"]
    Page Overflow Should Be At Most    0
    Click Role Element    button    Save the change    exact=${True}    within=${dialog}
    Page Text Should Match    D0003 on .+'s T/E: now ${more} \\(was ${n}\\)\\.
    Verify Role Element Hidden    dialog    /^Change the T\\/E of /
    T/E Line Should Contain    D0003    ${phone}    ${more}
    ${note}=    Wait For Role Element    note    Practice T/O&E    exact=${True}
    IF    ${is_mock}
        Element Text Should Contain Now    ${note}    1 line was changed by hand here.
    ELSE
        Element Text Should Match Now    ${note}    \\d+ lines? (was|were) changed by hand here\\.
    END

    Click Role Element    button    Change the T/E    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    /^Change the T\\/E of /
    ${changes}=    Wait For Role Element    region    /^Changed by hand \\(\\d+\\)$/    within=${dialog}
    IF    ${is_mock}    Verify Role Element Visible    region    Changed by hand (1)    exact=${True}    within=${dialog}
    Element Text Should Contain Now    ${changes}    ${more} authorized, changed by hand from ${n} (practice T/O&E)
    Click Role Element    button    Put back D0003    exact=${True}    within=${changes}
    Fill Role Element    textbox    Why put back D0003    Bulletin withdrawn    exact=${True}    within=${changes}
    Page Overflow Should Be At Most    0
    Click Role Element    button    Back to ${n}    exact=${True}    within=${changes}
    Page Text Should Match    D0003 on .+'s T/E: back to ${n}\\.
    Click Role Element    button    Done    exact=${True}    within=${dialog}
    T/E Line Should Contain    D0003    ${phone}    ${n}
    IF    ${is_mock}
        Wait Until Keyword Succeeds    10s    250ms    Element Should Not Have Text    ${note}    changed by hand
    END

Check Add Billet Line
    Require Mock Or Local    ${WRITES_REASON}
    ${is_mock}=    Is Mock Mode
    Open CLC2S Page    ${NONE}    1440    900
    ${unit}    ${heading}=    TOE Unit
    IF    not ${is_mock}    Put Line Back For Cleanup    ${unit}    BILLET    3533-02
    Goto E2E App    protected/records/units/${unit}?tab=to&sub=0
    Click Role Element    button    Change the T/O    exact=${True}    timeout=20
    ${dialog}=    Wait For Role Element    dialog    /^Change the T\\/O of /
    Click Role Element    radio    Add a billet line    exact=${True}    within=${dialog}
    Fill Role Element    textbox    /Billet code/    3533-02    within=${dialog}
    Fill Role Element    textbox    /Billet title/    LVS operator    within=${dialog}
    ${grade}=    Wait For Role Element    combobox    Grade    exact=${True}    within=${dialog}
    Select From List By Value    ${grade}    E3
    Fill Role Element    combobox    /MOS/    3533    within=${dialog}
    Click Role Element    option    /3533 Logistics Vehicle System Operator/    within=${dialog}
    Wait Until Keyword Succeeds    15s    250ms    Element Text Should Match    css:[role="dialog"] [data-testid="line-now"]    ^3533-02 is not on .+'s T/O yet: saving adds it\\.$
    IF    ${is_mock}
        Element Text Should Be    css:[role="dialog"] [data-testid="line-now"]    3533-02 is not on HQ Co's T/O yet: saving adds it.
    END
    Fill Role Element    spinbutton    /Authorized/    2    within=${dialog}
    Fill Role Element    textbox    /Why/    Attached LVS section    within=${dialog}
    Run Accessibility Audit    include_selector=[role="dialog"]
    Click Role Element    button    Save the change    exact=${True}    within=${dialog}
    Page Text Should Match    3533-02 added to .+'s T/O: 2 authorized\\.
    ${row}=    Wait Until Keyword Succeeds    15s    250ms    Item With Text Now    main    tr, [role=row]    3533-02
    Element Text Should Contain Now    ${row}    LVS operator
    IF    ${is_mock}    Element Text Should Contain Now    ${row}    2 short

# ==============================================================================
# fops-mip-validate
# ==============================================================================
Mipval Cancels Sent
    ${hits}=    Fops Captured Writes    POST    /apps/fops/api/mipval/check/[0-9a-f]{16}/cancel$
    Should Not Be Empty    ${hits}    No cancel of the check was sent yet.

Check Slow Input Check
    Open Future Ops    1440    900    path=protected/future-ops    seed_js=${MIPVAL_SLOW_SEED}    step=gunny
    ...    runtime_monitors=${True}
    ${progress}=    Set Variable    ${FOPS_PANEL} [data-testid="fops-solve-progress"]
    # Validate checks the input by itself: it says it is checking (and that a large plan takes minutes), then answers.
    Open Fops Step    validate
    Fops Text Should Contain    ${FOPS_PANEL} [data-slot="fops-validate-busy"]    A large plan can take several minutes
    Fops Text Should Contain    ${FOPS_PANEL}    READY TO SOLVE    timeout=60s
    # Run: the check again (read until done, shown as a stage), then the solve through GLADM, then Results.
    Open Fops Step    run
    Exact Text Should Be Shown    ${FOPS_PANEL}    valid
    Click Role Element    button    Plan the deliveries for COA 1    exact=${True}    within=${FOPS_PANEL}
    Fops Text Should Contain    ${progress}    Checking the input
    Wait Until Keyword Succeeds    120s    1s    Scope Shows Text    ${FOPS_PANEL}    ^Solved COA 1 in [\\d.]+ s with    ${True}
    Fops Text Should Not Contain    ${FOPS_PANEL}    Something failed
    Fops Text Should Not Contain    ${FOPS_PANEL}    wasn't solved
    Open Fops Step    results
    Fops Text Should Contain    ${FOPS_PANEL} [data-testid="run-provenance"]    From this session's run
    # Stop while it checks: the check is cancelled on the bridge, the step says so in words and offers Try again.
    Open Fops Step    run
    Click Role Element    button    Plan the deliveries for COA 1    exact=${True}    within=${FOPS_PANEL}
    Fops Text Should Contain    ${progress}    Checking the input
    Fops Click    ${progress} [data-testid="fops-solve-stop"]
    Fops Text Should Contain    ${FOPS_PANEL}    Stopped. Your plan is unchanged
    Verify Role Element Visible    button    Try again    exact=${True}    within=${FOPS_PANEL}
    Wait Until Keyword Succeeds    15s    500ms    Mipval Cancels Sent
    # Never the one long request Front Door cut at 120 s.
    ${one}=    Get Captured Fetch Requests    url_substring=/apps/fops/api/mipval/validate
    Should Be Empty    ${one}    The page asked for the input check in one request: ${one}
    Scope Should Not Show Text    body    Something went wrong

# ==============================================================================
# magtf-element
# ==============================================================================
MAGTF Words
    [Documentation]    "GCE (Ground combat element)".
    [Arguments]    ${element}
    ${names}=    Create Dictionary    CE=Command element    GCE=Ground combat element    ACE=Aviation combat element
    ...    LCE=Logistics combat element
    RETURN    ${element} (${names}[${element}])

Prepare Local MAGTF Element
    [Documentation]    Local: the signed-in unit's MAGTF element with nothing set by hand (a value set by hand is cleared
    ...                now and put back in the teardown). Returns the element to set by hand (GCE unless the value
    ...                underneath is GCE, then ACE) and the value underneath (None when there is none).
    ${me}=    Api Call Should Pass    GET    /user
    ${unit}=    Set Variable    ${me}[unit][id]
    Set Test Variable    ${MAGTF_UNIT}    ${unit}
    ${now}=    Api Call Should Pass    GET    /units/${unit}/magtf-element
    Should Be True    ${now}[canChange]    This login may not change unit ${unit}'s MAGTF element: ${now}
    IF    $now.get('hand')
        Set Test Variable    ${MAGTF_RESTORE}    ${now}[hand][element]
        Api Call Should Pass    PUT    /units/${unit}/magtf-element    ${{ {'element': 'NONE'} }}
    ELSE
        Set Test Variable    ${MAGTF_RESTORE}    NONE
    END
    ${under}=    Evaluate    ($now.get('feed') or $now.get('test') or {}).get('element')
    ${pick}=    Set Variable If    $under == 'GCE'    ACE    GCE
    RETURN    ${pick}    ${under}    ${now}

Check MAGTF Element
    [Arguments]    ${width}    ${height}
    Require Mock Or Local    ${WRITES_REASON}
    ${is_mock}=    Is Mock Mode
    Open CLC2S Page    ${NONE}    ${width}    ${height}
    IF    ${is_mock}
        ${pick}=    Set Variable    GCE
    ELSE
        ${pick}    ${under}    ${start}=    Prepare Local MAGTF Element
    END
    Goto E2E App    protected/records/unit/settings
    ${form}=    Wait For Role Element    form    MAGTF element    exact=${True}    timeout=20
    ${in_use}=    Set Variable    css:form[aria-label="MAGTF element"] [data-slot="magtf-in-use"]
    IF    ${is_mock}
        Element Text Should Contain Now    ${form}    In use: LCE (Logistics combat element), from a data feed
    END
    Wait Until Element Is Visible    ${in_use}    timeout=15s
    ${before}=    Get Text    ${in_use}
    ${picker}=    Wait For Role Element    radiogroup    Set by hand    exact=${True}    within=${form}
    ${words}=    MAGTF Words    ${pick}
    ${aria}=    Evaluate    $words.replace(' (', ', ').rstrip(')')
    Click Role Element    radio    ${aria}    exact=${True}    within=${picker}
    Click Role Element    button    Save    exact=${True}    within=${form}
    Page Text Should Show    MAGTF element set to ${pick}
    Element Text Should Contain Now    ${form}    In use: ${words}, set by hand on Unit settings
    IF    ${is_mock}
        Element Text Should Contain Now    ${form}    Set by hand; the data feed says LCE. Clear it
    ELSE IF    $under is not None
        Element Text Should Match Now    ${form}    Set by hand; the (data feed|test data) says ${under}\\. Clear it
    END
    Page Overflow Should Be At Most    0

    Click Role Element    radio    None, use the data feed's value    exact=${True}    within=${picker}
    Click Role Element    button    Save    exact=${True}    within=${form}
    Page Text Should Show    MAGTF element set by hand cleared
    IF    ${is_mock}
        Element Text Should Contain Now    ${form}    In use: LCE (Logistics combat element), from a data feed
    ELSE
        Wait Until Keyword Succeeds    15s    250ms    Element Text Should Be    ${in_use}    ${before}
    END
