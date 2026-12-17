*** Settings ***
Documentation     WP-16 CLC2S and 4 Dec fix specs, cross-area (E2E Test Port Tracker, tag wp-16). Ported from gladm/ui/e2e:
...               - clc2s-gaps-3, clc2s-partly-2, clc2s-partly-3, clc2s-partly-4, clc2s-partly-5, page-files,
...                 stale-edit-guard, todd-pers-lic, walk-fix-screens
...               One test per Playwright test per size: the spec's sizes when it sets them (1440 and 390; 1440, 768 and
...               390; the walk's 844 x 390 too), else 1440, and 390 too when the test has a phone branch. Each spec
...               checks fixes on several screens; the screens' own packages are done, so every WP-16 test stays in this
...               suite (tag wp-16) and opens those screens with the owning suites' steps (e2e_records_steps,
...               e2e_reports_steps, e2e_supply_steps) and its own in resources/e2e_fix_specs_steps.resource.
...               Overlaps, not repeated: the requests list's right-click copy menu (e2e_requests_board_list_tests, C083 on
...               the Requests table) is a different table than Today's Next 5 days checked here; R392's Phase list
...               (e2e_requests_forms_tests) picks a phase by click, the walk fix here is Enter on a typed name; the
...               notifications page's zone note in Los Angeles (e2e_palette_notices_tests) is the unit-zone case, the walk
...               fix here is the Zulu case in New York; the vehicle stale edit (e2e_records_tests) is the same guard on
...               Edit vehicle, here it is Edit person with two real sessions. No spec of this package was already ported
...               whole, so none is mapped to an existing test. The journeys (tests/journeys) only open these pages.
...               Local stack: demo.all by default; a test that needs one role signs in as demo.<role> (demo.dispatcher,
...               demo.unitsupervisor, demo.generaluser). A local test makes its own records through GLADM's API (rapid
...               requests, a mission, a person with a vehicle licence, ammunition requirements, unit alerts) and the
...               teardown deletes them; the packaging row a test changes (a site-wide factor) is put back as it was.
...               The stale-edit guard runs with two sessions at once: demo.all and demo.unitsupervisor edit the same
...               person of the test's own.
...               Live mode is read-only: pages, menus, sheets and dialogs are opened, filled and left with Cancel or
...               Escape before their write. Nothing is saved, extended, accepted, added, changed or deleted, and no file
...               is downloaded (an export records itself first, POST /exports/record). Every live test blocks the
...               writes of these pages as a backstop (${FIX_WRITES}, non-GET only) and ends by checking that the page
...               tried none. Live runs with the account's own roles, unit and records (its rapid requests, alerts,
...               requirements, licences, people); a test skips when the account cannot open the page, lacks the role or
...               has no suitable record, or when the live build has no such fix yet. Fixture values (unit 112, request
...               6017, A059, Steel Knight 26, MK25, alert 4, Cpl Lewis, person 3001, admin user 11) are checked in mock
...               mode only.
...               Mock-only (tag mock_only): ItemEyes' Supply Marine on the mock's inventory 963000005 (as WP-10's ItemEyes
...               tests: the local stack's practice CMRs are other units', and their packages are server writes).
...               Not ported: the journey pictures (JOURNEY_SHOTS, STALE_EDIT_SHOTS, JOURNEY_SHOT), screenshot steps only.
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_fleet_steps.resource
Resource          ../../resources/e2e_records_steps.resource
Resource          ../../resources/e2e_reports_steps.resource
Resource          ../../resources/e2e_supply_steps.resource
Resource          ../../resources/e2e_fix_specs_steps.resource
# C318's T/E and the MAL use 1st DSB's practice T/E from the IRON TIDE scenario (test scenario fops-1dsb-test).
Suite Setup       Load Local Test Scenarios For The Suite    fops-1dsb-test
Test Teardown     Run Keywords    Run Fix Cleanup    AND    Delete Created Records As Their Maker    AND    Close E2E Browser
Test Tags         e2e    e2e_fix_specs    wp-16

*** Variables ***
${ITEMEYES_REASON}      ItemEyes runs as the mock's ItemEyes roles (a Supply Marine) on the mock's inventory 963000005 at Supply review; the local stack's practice CMRs are other units' and their packages are server writes (as WP-10's ItemEyes tests).
${NO_GUNNY_REASON}      Gunny (the AI assistant) is off on this site (GET /ai/status: not available), so its panel cannot be opened.
${DISPATCHER_ROLES}     ["GENERALUSER","DISPATCHER"]
${SUPERVISOR_ROLES}     ["GENERALUSER","UNITSUPERVISOR"]
${SUPPLY_MARINE_ROLES}  ["GENERALUSER","SUPPLYMARINE"]
${GENERAL_USER_ROLES}   ["GENERALUSER"]
${SSP_EXTRA_ROLES}      ["SystemSupportPersonnel"]
# The page-files list a built bundle fetches (src/app/router/pageFiles.ts), refused in the page for "never arrives".
${PAGE_FILES_RE}        /assets/page-files-[\\w-]+\\.json$
${REFUSE_PAGE_FILES_JS}    (function () { const real = window.fetch.bind(window); window.fetch = function (input, init) {
...                     const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
...                     if (/\\/assets\\/page-files-[\\w-]+\\.json$/.test(url)) { localStorage.setItem('e2e.refused', String(Number(localStorage.getItem('e2e.refused') || 0) + 1)); return Promise.reject(new TypeError('Failed to fetch')); }
...                     return real(input, init); }; })();
# Gunny's answer never comes: the chat stream's fetch waits forever (nothing is sent).
${GUNNY_HANG_JS}        const real = window.fetch; window.fetch = (input, init) => String(input instanceof Request ? input.url : input).endsWith('/ai/chat/stream') ? new Promise(() => undefined) : real(input, init);

*** Test Cases ***
# ==============================================================================
# clc2s-gaps-3.spec.ts (3 Dec 2026): C318, C007, C442
# ==============================================================================
C318 The T/E Estimate By Personnel Fill Sits Beside The Real Figures At 1440
    [Documentation]    Live: the account's own unit (skips when its Equipment (T/E) tab has no estimate note).
    [Tags]    spec:clc2s-gaps-3
    Check TE Estimate    1440    900

C318 The T/E Estimate By Personnel Fill Sits Beside The Real Figures At 390
    [Tags]    spec:clc2s-gaps-3
    Check TE Estimate    390    844

C007 A New Request Marked Rapid Gets A Start And End Date And Says What Happens After At 1440
    [Documentation]    The wizard only: nothing is saved.
    [Tags]    spec:clc2s-gaps-3
    Check Rapid Wizard    1440    900

C007 A New Request Marked Rapid Gets A Start And End Date And Says What Happens After At 390
    [Tags]    spec:clc2s-gaps-3
    Check Rapid Wizard    390    844

C007 The Request Page Shows The Rapid Window And Extends The End Date Once At 1440
    [Documentation]    Local: a rapid request of the test's own, extended. Live: the account's first open rapid request that
    ...                is not extended; the Extend dialog is opened and cancelled.
    [Tags]    spec:clc2s-gaps-3
    Check Rapid Panel Extend    1440    900

C007 The Request Page Shows The Rapid Window And Extends The End Date Once At 390
    [Tags]    spec:clc2s-gaps-3
    Check Rapid Panel Extend    390    844

C442 Ammunition Packaging Is Changed On Its Own Panel With A Reason At 1440
    [Documentation]    Local: A059's box count is changed and put back in the teardown (a site-wide factor). Live: the dialog
    ...                is filled and cancelled (System Support only; skips without Change buttons).
    [Tags]    spec:clc2s-gaps-3
    Check Packaging Change    1440    900

C442 Ammunition Packaging Is Changed On Its Own Panel With A Reason At 390
    [Tags]    spec:clc2s-gaps-3
    Check Packaging Change    390    844

# ==============================================================================
# clc2s-partly-2.spec.ts (3 Dec 2026): C300, C096, C083, C170
# ==============================================================================
C300 Find Ammunition Requirements By Operation Name Lead Unit And Dates At 1440
    [Documentation]    Local: three requirements of the test's own (removed afterwards). Live: the account's own
    ...                requirements, searched by the first one's name (skips when it has none).
    [Tags]    spec:clc2s-partly-2
    Check Ammo Requirement Search    1440    900

C300 Find Ammunition Requirements By Operation Name Lead Unit And Dates At 390
    [Tags]    spec:clc2s-partly-2
    Check Ammo Requirement Search    390    844

C096 Equipment Availability Gives The ESR Readiness At 1440
    [Tags]    spec:clc2s-partly-2
    Check Availability Readiness    1440    900

C096 Equipment Availability Gives The ESR Readiness At 390
    [Tags]    spec:clc2s-partly-2
    Check Availability Readiness    390    844

C083 Right-Click A Table Cell To Copy The Cell The Row Or The Table At 1440
    [Documentation]    Today's Next 5 days table. The copy is checked by what the page hands the clipboard.
    [Tags]    spec:clc2s-partly-2
    Check Copy Menu On Today    1440    900

C083 Right-Click A Table Cell To Copy The Cell The Row Or The Table At 390
    [Tags]    spec:clc2s-partly-2
    Check Copy Menu On Today    390    844

C170 Accepting A Plan Posts A Mission Notice That It Was Approved At 1440
    [Documentation]    Mock: plans the two TMRs and accepts the plan. Local and live: the Mission notices already hold an
    ...                approved plan's notice (accepting a plan needs Plan moves' MIP solver, which the local stack lacks;
    ...                skips when there is none).
    [Tags]    spec:clc2s-partly-2
    Check Plan Approved Notice    1440    900

C170 Accepting A Plan Posts A Mission Notice That It Was Approved At 390
    [Tags]    spec:clc2s-partly-2
    Check Plan Approved Notice    390    844

# ==============================================================================
# clc2s-partly-3.spec.ts (3 Dec 2026): C330, C095, C074, C143, C382
# ==============================================================================
C330 C095 The Equipment Status Report Charts Every Status Rolls Up And Drills Down At 1440
    [Documentation]    Local: demo.all's company. Live: the account's own unit (the drill-down skips when it has no units
    ...                below).
    [Tags]    spec:clc2s-partly-3
    Check Equipment Status Report    1440    900

C330 C095 The Equipment Status Report Charts Every Status Rolls Up And Drills Down At 390
    [Tags]    spec:clc2s-partly-3
    Check Equipment Status Report    390    844

C074 C143 Rapid Requests By View And Date And The Closure Log At 1440
    [Documentation]    Local: three rapid requests of the test's own (past its end date, extended, held by a mission); the
    ...                daily job's reminders and closes are off on the local stack, so those log lines are checked in mock
    ...                mode only. Live: the account's own rapid requests.
    [Tags]    spec:clc2s-partly-3
    Check Rapid Requests List    1440    900

C074 C143 Rapid Requests By View And Date And The Closure Log At 390
    [Tags]    spec:clc2s-partly-3
    Check Rapid Requests List    390    844

C382 Anyone Looks Up A Supply Item By Name And Class At 1440
    [Tags]    spec:clc2s-partly-3
    Check Supply Items    1440    900

C382 Anyone Looks Up A Supply Item By Name And Class At 390
    [Tags]    spec:clc2s-partly-3
    Check Supply Items    390    844

# ==============================================================================
# clc2s-partly-4.spec.ts (3 Dec 2026): the Mechanized Allowance List
# ==============================================================================
MAL Totals By TAMCN With Their NSNs By Unit To The Vehicles And The Type At 1440
    [Documentation]    Local: Littoral Distribution Company (demo.all's company has nothing short). Live: the account's
    ...                own unit (the short checks skip when nothing is short).
    [Tags]    spec:clc2s-partly-4
    Check Allowance List    1440    900

MAL Totals By TAMCN With Their NSNs By Unit To The Vehicles And The Type At 768
    [Tags]    spec:clc2s-partly-4
    Check Allowance List    768    1024

MAL Totals By TAMCN With Their NSNs By Unit To The Vehicles And The Type At 390
    [Tags]    spec:clc2s-partly-4
    Check Allowance List    390    844

MAL Prints Only The List With Its Unit And Marking And Exports To Excel At 1440
    [Documentation]    Live: the print view only (the Excel download records the export first).
    [Tags]    spec:clc2s-partly-4
    Check Allowance Print And Export    1440    900

MAL Prints Only The List With Its Unit And Marking And Exports To Excel At 768
    [Tags]    spec:clc2s-partly-4
    Check Allowance Print And Export    768    1024

MAL Prints Only The List With Its Unit And Marking And Exports To Excel At 390
    [Tags]    spec:clc2s-partly-4
    Check Allowance Print And Export    390    844

# ==============================================================================
# clc2s-partly-5.spec.ts (4 Dec 2026): Unit alerts
# ==============================================================================
Unit Alerts Worst First With What It Means To The Stock Behind It At 1440
    [Documentation]    Local: a critical and a warning alert of the test's own on demo.all's company (deleted afterwards).
    ...                Live: the account's own alerts (skips when it has none).
    [Tags]    spec:clc2s-partly-5
    Check Unit Alerts Worst First    1440    900

Unit Alerts Worst First With What It Means To The Stock Behind It At 768
    [Tags]    spec:clc2s-partly-5
    Check Unit Alerts Worst First    768    1024

Unit Alerts Worst First With What It Means To The Stock Behind It At 390
    [Tags]    spec:clc2s-partly-5
    Check Unit Alerts Worst First    390    844

Unit Alerts Add One For A Supply Item At 1440
    [Documentation]    Local: added for diesel fuel and deleted afterwards. Live: the form is filled and cancelled.
    [Tags]    spec:clc2s-partly-5
    Check Add Unit Alert    1440    900

Unit Alerts Add One For A Supply Item At 768
    [Tags]    spec:clc2s-partly-5
    Check Add Unit Alert    768    1024

Unit Alerts Add One For A Supply Item At 390
    [Tags]    spec:clc2s-partly-5
    Check Add Unit Alert    390    844

LOGSTAT An Item's Panel Opens Add An Alert With The Item Chosen At 1440
    [Documentation]    Local: demo.all's company's diesel fuel LOGSTAT line. Live: the account's first LOGSTAT item. The
    ...                form is only opened.
    [Tags]    spec:clc2s-partly-5
    Check Logstat Add Alert Link

# ==============================================================================
# page-files.spec.ts (first-load-trim): once, at 1440
# ==============================================================================
The List Comes After Today Has Drawn And The First Page Opened Asks For Its Scripts At Once At 1440
    [Documentation]    Needs a built bundle (the local stack and live are built; the mock's development server has no list).
    [Tags]    spec:page-files
    Check Page Files List Comes After Today

Pages Still Open When The List Never Arrives At 1440
    [Documentation]    The list's fetch is refused in the page (a script; as the spec's route.abort).
    [Tags]    spec:page-files
    Check Pages Open Without The List

# ==============================================================================
# stale-edit-guard.spec.ts (Shea D3): two sessions edit one person
# ==============================================================================
Two Sessions Edit One Person The Later Save Shows What Changed And Asks Keep Mine Or Take Theirs At 1440
    [Documentation]    Local: demo.all and demo.unitsupervisor, each in its own browser, edit a person of the test's own
    ...                (deleted afterwards). Live: Edit person on the account's first person is filled and cancelled.
    [Tags]    spec:stale-edit-guard
    Check Stale Person Edit    1440    900    ${True}

Two Sessions Edit One Person The Later Save Shows What Changed And Asks Keep Mine Or Take Theirs At 768
    [Tags]    spec:stale-edit-guard
    Check Stale Person Edit    768    1024    ${False}

Two Sessions Edit One Person The Later Save Shows What Changed And Asks Keep Mine Or Take Theirs At 390
    [Tags]    spec:stale-edit-guard
    Check Stale Person Edit    390    844    ${True}

# ==============================================================================
# todd-pers-lic.spec.ts (formal testing fixes 2.2 and 2.3)
# ==============================================================================
A License Past Its Day Reads Expired On The Licenses List At 1440
    [Documentation]    Local: a person of the test's own with a vehicle licence saved as Licensed that ran out 30 days ago.
    ...                Live: the account's licences already past their day (skips when there is none).
    [Tags]    spec:todd-pers-lic
    Check Licence Past Its Day Reads Expired    1440    900

A License Past Its Day Reads Expired On The Licenses List At 390
    [Tags]    spec:todd-pers-lic
    Check Licence Past Its Day Reads Expired    390    844

A Dispatcher Sees The Pairs But Is Not Offered Pair Vehicles At 1440
    [Documentation]    Local: demo.dispatcher. Live: skips unless the account is one that may not pair.
    [Tags]    spec:todd-pers-lic
    Check Pairings Offer    ${DISPATCHER_ROLES}    ${False}

A Unit Supervisor Is Offered Pair Vehicles At 1440
    [Documentation]    Local: demo.unitsupervisor. Live: skips unless the account is a unit supervisor or System Support.
    [Tags]    spec:todd-pers-lic
    Check Pairings Offer    ${SUPERVISOR_ROLES}    ${True}

# ==============================================================================
# walk-fix-screens.spec.ts (LAN walk of 4 December 2026)
# ==============================================================================
Rapid Requests No Choice Runs Over The Next At 1440
    [Tags]    spec:walk-fix-screens
    Check Rapid Choices Fit    1440    900

Rapid Requests No Choice Runs Over The Next At 768
    [Tags]    spec:walk-fix-screens
    Check Rapid Choices Fit    768    1024

Rapid Requests No Choice Runs Over The Next At 390
    [Tags]    spec:walk-fix-screens
    Check Rapid Choices Fit    390    844

Rapid Requests No Choice Runs Over The Next At 844 By 390
    [Tags]    spec:walk-fix-screens
    Check Rapid Choices Fit    844    390

Phase Enter On A Name Typed In Full Picks It And Stays On The Step At 1440
    [Documentation]    The wizard only: nothing is saved. Live: skips when the site offers no Redeploy phase.
    [Tags]    spec:walk-fix-screens
    Check Phase Enter    1440    900

Phase Enter On A Name Typed In Full Picks It And Stays On The Step At 768
    [Tags]    spec:walk-fix-screens
    Check Phase Enter    768    1024

Phase Enter On A Name Typed In Full Picks It And Stays On The Step At 390
    [Tags]    spec:walk-fix-screens
    Check Phase Enter    390    844

Phase Enter On A Name Typed In Full Picks It And Stays On The Step At 844 By 390
    [Tags]    spec:walk-fix-screens
    Check Phase Enter    844    390

Copy Table Clean Headings And How Much Of The List It Is At 1440
    [Documentation]    Records › Equipment. The copy is checked by what the page hands the clipboard; Export is only opened.
    [Tags]    spec:walk-fix-screens
    Check Copy Table    1440    900

Gunny After A Minute It Says What Leaving Does And The Answer Waits At 1440
    [Documentation]    Skips where Gunny is off (the local stack has no AI assistant). The question is never sent.
    [Tags]    spec:walk-fix-screens
    Check Gunny Long Wait    1440    900

Gunny After A Minute It Says What Leaving Does And The Answer Waits At 390
    [Tags]    spec:walk-fix-screens
    Check Gunny Long Wait    390    844

The Account Box Says When Each Choice Takes Effect At 1440
    [Documentation]    Admin › Users › a user's sign-in account box, opened and closed (System Support). Local:
    ...                demo.dispatcher's. Live: the first listed user's (skips without System Support).
    [Tags]    spec:walk-fix-screens
    Check Account Box Times    1440    900

The Account Box Says When Each Choice Takes Effect At 768
    [Tags]    spec:walk-fix-screens
    Check Account Box Times    768    1024

The Account Box Says When Each Choice Takes Effect At 390
    [Tags]    spec:walk-fix-screens
    Check Account Box Times    390    844

ItemEyes A Supply Marine Reads Who Endorses Next At 1440
    [Tags]    spec:walk-fix-screens    mock_only
    Require Mock Mode    ${ITEMEYES_REASON}
    Check Itemeyes Marine Review    1440    900

ItemEyes A Supply Marine Reads Who Endorses Next At 768
    [Tags]    spec:walk-fix-screens    mock_only
    Require Mock Mode    ${ITEMEYES_REASON}
    Check Itemeyes Marine Review    768    1024

ItemEyes A Supply Marine Reads Who Endorses Next At 390
    [Tags]    spec:walk-fix-screens    mock_only
    Require Mock Mode    ${ITEMEYES_REASON}
    Check Itemeyes Marine Review    390    844

The Daily E-mail Names Its Zone And Its Saved Time Stays The Zulu One At 1440
    [Documentation]    In New York time. Local: demo.generaluser (its switch is put back as it was). Live: the zone words
    ...                and the Send at time only (the switch saves the account's settings).
    [Tags]    spec:walk-fix-screens
    Check Daily Email Zone    1440    900

The Daily E-mail Names Its Zone And Its Saved Time Stays The Zulu One At 768
    [Tags]    spec:walk-fix-screens
    Check Daily Email Zone    768    1024

The Daily E-mail Names Its Zone And Its Saved Time Stays The Zulu One At 390
    [Tags]    spec:walk-fix-screens
    Check Daily Email Zone    390    844

*** Keywords ***
# ==============================================================================
# clc2s-gaps-3
# ==============================================================================
Check TE Estimate
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Fix Page    ${NONE}    ${width}    ${height}
    IF    ${is_mock}
        ${unit}=    Set Variable    112
    ELSE IF    $TARGET == 'local'
        ${unit}=    Set Variable    ${LOCAL_MY_UNIT_ID}
    ELSE
        Goto E2E App    protected/today
        ${own}=    Own Unit
        Skip If    $own is None    The live account has no unit.
        ${unit}=    Set Variable    ${own}[id]
    END
    Go Fix Page    protected/records/units/${unit}    the unit structure
    Verify Role Element Visible    heading    level=1    within=main    timeout=20
    ${has_tab}=    Role Shown Within    tab    Equipment (T/E)    exact=${True}
    Skip On Live If    not ${has_tab}    The live unit page has no Equipment (T/E) tab.
    Click Role Element    tab    Equipment (T/E)    exact=${True}
    ${has_note}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="te-estimate-note"]    timeout=20s
    Skip On Live If    not ${has_note}    The live build has no T/E estimate by personnel fill yet (CLC2S C318), or the unit has no T/E.
    Node Should Contain    [data-testid="te-estimate-note"]    the T/E scaled to the unit's personnel fill
    Node Should Contain    [data-testid="te-estimate-note"]    An estimate only: Authorized and On hand are the real figures.
    ${desktop}=    Is Desktop Width    ${width}
    IF    ${desktop}
        ${table}=    Wait For Role Element    table    /T\\/E equipment/
        ${estimate}=    Wait For Role Element    columnheader    /Estimate/    within=${table}
        Element Text Should Contain Now    ${estimate}    personnel
        Verify Role Element Visible    columnheader    Authorized    exact=${True}    within=${table}
    ELSE
        ${list}=    Wait For Role Element    list    T/E equipment    exact=${True}
        Scope Text Should Match    ${list}    ^Estimate \\(
    END
    Fix Writes Should Not Have Been Tried

Check Rapid Wizard
    [Arguments]    ${width}    ${height}
    Open Fix Page    protected/requests/new?type=TMR    ${width}    ${height}    what=the new TMR form
    Wizard Heading Should Be    What
    Fill Phone If Empty
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Where and when
    ${has}=    Role Shown Within    checkbox    /^Rapid request/    timeout=10
    Skip On Live If    not ${has}    The live build has no Rapid request on Where and when yet (CLC2S C007).
    ${box}=    Wait For Role Element    checkbox    /^Rapid request/
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${box}
    Click Element    ${box}
    ${panel}=    Node Element    [data-testid="wizard-rapid"]
    ${end}=    Wait For Role Element    textbox    /^End date/    within=${panel}
    Field Value Should Match    ${end}    .+
    Node Should Contain    [data-testid="wizard-rapid-after"]    closes by itself (Canceled)
    Node Should Contain    [data-testid="wizard-rapid-after"]    once, by up to 30 days
    # Unticked: the dates go, nothing to check.
    ${box}=    Wait For Role Element    checkbox    /^Rapid request/
    Click Element    ${box}
    Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    textbox    /^End date/    0    ${panel}
    Fix Writes Should Not Have Been Tried

Check Rapid Panel Extend
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Fix Page    protected/requests/6017    ${width}    ${height}
    ELSE IF    $TARGET == 'local'
        Require Writable Target
        Open Fix Page    protected/today    ${width}    ${height}    local_writes=${True}
        ${id}=    Create Local Rapid Request    0    3
        Go Fix Page    protected/requests/${id}
    ELSE
        Open Fix Page    protected/today    ${width}    ${height}
        ${report}=    Api Call    GET    /rapid-requests?view=open
        Skip If    ${report}[status] != 200    The live build has no rapid requests yet (GET /rapid-requests: ${report}[status]).
        ${id}=    Evaluate    next((r['id'] for r in $report['body'].get('rows') or [] if r.get('closesOn') and not r.get('originalEndDate') and not r.get('closed')), None)
        Skip If    $id is None    The live account has no open rapid request that is not extended yet.
        Go Fix Page    protected/requests/${id}
    END
    ${panel}=    Node Element    [data-testid="rapid-panel"]    timeout=20s
    Node Should Contain    [data-testid="rapid-panel"]    closes by itself on
    ${can}=    Role Shown Within    button    Extend end date    within=${panel}    timeout=10
    Skip On Live If    not ${can}    The live account may not change this rapid request (no Extend end date).
    Click Role Element    button    Extend end date    within=${panel}
    ${dialog}=    Wait For Role Element    alertdialog    Extend the end date
    Element Text Should Contain Now    ${dialog}    once, up to 30 days
    ${day}=    Wait For Role Element    textbox    /^New end date/    within=${dialog}
    Field Value Should Match    ${day}    .+
    ${live}=    Is Live Mode
    IF    ${live}
        Close Dialog With Cancel Or Escape    ${dialog}
        Fix Live Stops Here    Extend (POST /transportation-requests/{id}/rapid/extend)
    END
    Click Role Element    button    Extend    exact=${True}    within=${dialog}
    Element Should Be Gone Within    ${dialog}    15s
    Node Should Contain    [data-testid="rapid-panel"]    End date extended once, from
    Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    button    Extend end date    0    [data-testid="rapid-panel"]

Check Packaging Change
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${local}=    Is Local Mode
    IF    ${local}    Require Writable Target
    Open Fix Page    protected/utilities/calculators    ${width}    ${height}    touch=${False}    local_writes=${True}
    ...    scripts=localStorage.removeItem('gladm.supplyCalculators.v2');    what=the supply calculators
    Click Role Element    tab    Ammunition    exact=${True}    timeout=20
    ${has}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="packaging-factors"]    timeout=20s
    Skip On Live If    not ${has}    The live build has no Ammunition packaging panel yet (CLC2S C442).
    Click Node Text    [data-testid="packaging-factors"]    /^Ammunition packaging \\(/
    ${list}=    Wait For Role Element    list    Ammunition packaging    exact=${True}    within=[data-testid="packaging-factors"]
    Wait For Role Element    listitem    within=${list}
    IF    ${is_mock} or ${local}
        ${dodic}=    Set Variable    A059
    ELSE
        ${change}=    Role Shown Within    button    /^Change /    within=${list}    timeout=10
        Skip If    not ${change}    The live account may not change the packaging (System Support only).
        ${first}=    Wait For Role Element    button    /^Change /    within=${list}
        ${name}=    Get Text    ${first}
        ${dodic}=    Evaluate    re.match(r'Change (\\S+)', $name.strip()).group(1)    modules=re
    END
    IF    ${local}
        ${table}=    Api Call    GET    /supply/cos/factors?table=class5.qryPkgLookup
        ${row}=    Evaluate    (lambda body: next((r for t in (body.get('tables') or []) for r in (t.get('rows') or []) if r.get('key', '').split('|')[0] == 'A059'), None))($table['body'])
        Should Not Be Equal    ${row}    ${None}    The local site has no A059 packaging row.
        Note Packaging Row To Restore    ${row}[id]    ${row}[data]
    END
    Click Role Element    button    /^Change ${dodic}/    within=${list}
    ${dialog}=    Wait For Role Element    alertdialog    /Change ${dodic} packaging/
    Fill Role Element    textbox    Items an outer pack (box)    1600    exact=${True}    within=${dialog}
    Fill Role Element    textbox    /^Why it changes/    New box count from the depot    within=${dialog}
    ${live}=    Is Live Mode
    IF    ${live}
        Close Dialog With Cancel Or Escape    ${dialog}
        Fix Live Stops Here    Save (PUT /supply/cos/factors/rows/{id})
    END
    Click Role Element    button    Save    exact=${True}    within=${dialog}
    Element Should Be Gone Within    ${dialog}    15s
    Wait Until Keyword Succeeds    15s    250ms    A059 Item Says    ${list}    1,600 a box

# ==============================================================================
# clc2s-partly-2
# ==============================================================================
Check Ammo Requirement Search
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${local}=    Is Local Mode
    IF    ${local}    Require Writable Target
    Open Fix Page    ${NONE}    ${width}    ${height}    local_writes=${True}
    IF    ${is_mock}
        ${iron}=    Set Variable    Iron Fist 25
        ${steel}=    Set Variable    Steel Knight 26
        ${search}=    Set Variable    iron
        ${lead}=    Set Variable    Group Distribution Company, 1st DSB
    ELSE IF    ${local}
        Goto E2E App    protected/today
        ${tag}=    Unique Tag
        ${iron}=    Set Variable    Iron Fist ${tag}
        ${steel}=    Set Variable    Steel Knight ${tag}
        ${search}=    Set Variable    iron fist ${tag}
        ${lead}=    Set Variable    Group Distribution Company, 1st DSB
        # Iron Fist: a platoon's, in October; Steel Knight and Native Fury: the company's, in November and January.
        Create Local Ammo Requirement    ${iron}    ${LOCAL_MY_PLATOON_ID}    2026-10-01    2026-10-31
        Create Local Ammo Requirement    ${steel}    ${LOCAL_MY_UNIT_ID}    2026-11-01    2026-11-30
        Create Local Ammo Requirement    Native Fury ${tag}    ${LOCAL_MY_UNIT_ID}    2027-01-05    2027-01-20
    END
    Go Fix Page    protected/ammunition?tab=requirements    ammunition
    ${tab}=    Node Element    [data-slot="ammo-requirements"]    timeout=30s
    ${find}=    Run Keyword And Return Status    Wait For Role Element    search    Find requirements    within=${tab}    timeout=10
    Skip On Live If    not ${find}    The live build has no requirements search yet (CLC2S C300).
    ${find}=    Wait For Role Element    search    Find requirements    within=${tab}
    IF    not ${is_mock} and not ${local}
        ${names}=    Execute Javascript
        ...    return [...document.querySelectorAll('[data-slot="ammo-requirements"] table tbody tr, [data-slot="ammo-requirements"] li')].map((r) => (r.innerText || '').split('\\n')[0].trim()).filter(Boolean);
        Skip If    not $names    The live account has no ammunition requirements to find.
        ${search}=    Set Variable    ${names}[0]
    END
    IF    ${local}    Node Text Should Be Shown    ${tab}    ${steel}    timeout=20s
    IF    ${is_mock}    Node Text Should Be Shown    ${tab}    ${steel}    timeout=20s
    Fill Role Element    searchbox    Operation or event    ${search}    exact=${True}    within=${find}
    ${count}=    Set Variable    [data-slot="ammo-req-search-count"]
    IF    not ${is_mock} and not ${local}
        Node Should Match    ${count}    \\d+ requirements? match
        Click Role Element    button    Clear filters    within=${find}
        Fix Writes Should Not Have Been Tried
        RETURN
    END
    Node Should Contain    ${count}    1 requirement matches
    Node Text Should Be Shown    ${tab}    ${iron}
    Node Text Count Should Be    ${tab}    ${steel}    0
    Click Role Element    button    Clear filters    within=${find}
    # Local: the test's own three only (the tag), so other requirements of the company do not count.
    IF    ${local}    Fill Role Element    searchbox    Operation or event    ${tag}    exact=${True}    within=${find}
    ${unit}=    Wait For Role Element    combobox    Lead unit    exact=${True}    within=${find}
    Select Unit Option    ${unit}    ${lead}    1st DSB GDC
    Node Should Contain    ${count}    2 requirements match
    ${from}=    Wait For Role Element    textbox    From    exact=${True}    within=${find}
    Type Date    ${from}    01 Nov 2026
    ${to}=    Wait For Role Element    textbox    To    exact=${True}    within=${find}
    Type Date    ${to}    30 Nov 2026
    Node Should Contain    ${count}    1 requirement matches
    Node Text Should Be Shown    ${tab}    ${steel}
    Node Text Count Should Be    ${tab}    ${iron}    0

Select Unit Option
    [Documentation]    selectOption: the option named the unit's full name, or its short name (a site may list either).
    [Arguments]    ${select}    @{names}
    ${label}=    Execute Javascript
    ...    const o = [...arguments[0].options].find((x) => arguments[1].includes(x.textContent.trim())); return o ? o.textContent.trim() : null;
    ...    ARGUMENTS    ${select}    ${names}
    Should Not Be Equal    ${label}    ${None}    No option is named ${names}.
    Select From List By Label    ${select}    ${label}

Create Local Ammo Requirement
    [Documentation]    Local: an Active exercise requirement of ${unit} from ${start} to ${end}; removed in the teardown.
    [Arguments]    ${name}    ${unit}    ${start}    ${end}
    ${made}=    Api Call    POST    /ammo/requirements    ${{ {'unitId': int($unit), 'name': $name, 'eventType': 'EXERCISE', 'periodStart': $start, 'periodEnd': $end, 'status': 'ACTIVE', 'lines': []} }}
    Should Be True    200 <= ${made}[status] < 300    Adding requirement ${name} was refused (${made}[status]): ${made}[body]
    Note Fix Cleanup    DELETE    /ammo/requirements/${made}[body][requirement][id]?reason=E2E%20test%20cleanup

Check Availability Readiness
    [Arguments]    ${width}    ${height}
    Open Fix Page    protected/reports/equipment-availability    ${width}    ${height}    what=Equipment availability
    ${has}=    Run Keyword And Return Status    Node Should Be Shown    [data-slot="availability-readiness"]    timeout=20s
    Skip On Live If    not ${has}    The live build has no ESR readiness on Equipment availability yet (CLC2S C096).
    Node Should Match    [data-slot="availability-readiness"]    ^Readiness \\d+%: \\d+ of \\d+ vehicles? not deadlined\\.$
    ${desktop}=    Is Desktop Width    ${width}
    IF    ${desktop}
        Scope Text Should Match    main table    % ready$
    ELSE
        Scope Text Should Match    main    % ready$
    END
    Fix Writes Should Not Have Been Tried

Check Copy Menu On Today
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${path}=    Set Variable If    ${is_mock}    protected/today    protected/today?view=today
    Open Fix Page    ${NONE}    ${width}    ${height}
    Install Page Clipboard
    Go Fix Page    ${path}    Today
    ${region}=    Wait For Role Element    region    Next 5 days, by category    exact=${True}    timeout=20
    ${cell}=    Execute Javascript
    ...    const row = arguments[0].querySelector('tbody tr'); return row ? row.querySelector('th, td') : null;
    ...    ARGUMENTS    ${region}
    Should Not Be Equal    ${cell}    ${None}    Next 5 days has no table row.
    Right Click Element    ${cell}
    ${menu}=    Run Keyword And Return Status    Wait For Role Element    menu    Copy from this table    exact=${True}    timeout=5
    Skip On Live If    not ${menu}    The live build has no copy menu on tables yet (CLC2S C083).
    ${menu}=    Wait For Role Element    menu    Copy from this table    exact=${True}
    ${items}=    Menu Item Texts    ${menu}
    ${want}=    Create List    Copy cell    Copy row    Copy row with headings    Copy table
    Lists Should Be Equal    ${items}    ${want}
    Click Role Element    menuitem    Copy row with headings    exact=${True}    within=${menu}
    Element Should Be Gone Within    ${menu}
    Node Text Should Be Shown    ${NONE}    Row with headings copied. Paste it into Excel, Word or an e-mail.
    ${text}=    Page Clipboard Should Not Be Empty
    ${lines}=    Split String    ${text}    \n
    Length Should Be    ${lines}    2
    Should Contain    ${lines}[0]    \t
    Fix Writes Should Not Have Been Tried

Check Plan Approved Notice
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        # The two TMRs by address (ticking them on Requests: plan-moves.spec.ts).
        Open Fix Page    protected/plans/new?requests=6001,6003    ${width}    ${height}
        Verify Role Element Visible    heading    Plan moves    exact=${True}    level=1    timeout=20
        Click Role Element    button    Plan    exact=${True}
        Verify Role Element Visible    heading    Your plan    exact=${True}    level=1    timeout=60
        Click Role Element    button    Accept plan
        ${dialog}=    Wait For Role Element    alertdialog    Accept this plan?    exact=${True}
        Click Role Element    button    Create 2 missions    within=${dialog}
        Node Text Should Be Shown    ${NONE}    2 missions created. Crews and loads are on them.    timeout=30s
        # The app's own navigation: a reload would reset the mock's plans and notices.
        Go In App    protected/mission/notices
        Node Text Should Be Shown    main    /^Plan \\d+ for CLB-1 approved$/    timeout=20s
        Node Text Should Be Shown    main    /approved by .*: 2 missions made \\(/
        RETURN
    END
    Open Fix Page    protected/mission/notices    ${width}    ${height}    what=Mission notices
    ${approved}=    Run Keyword And Return Status    Node Text Should Be Shown    main    /^Plan \\d+ for .+ approved$/    timeout=20s
    Skip If    not ${approved}    The site's Mission notices hold no approved plan's notice (accepting a plan, a server write, needs Plan moves' MIP solver; the local stack has none).
    Node Text Should Be Shown    main    /approved by .*: \\d+ missions? made \\(/
    Fix Writes Should Not Have Been Tried

# ==============================================================================
# clc2s-partly-3
# ==============================================================================
Check Equipment Status Report
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Is Phone Size    ${width}
    ${role}=    Set Variable If    ${phone}    list    table
    IF    ${is_mock}
        ${path}=    Set Variable    protected/reports/equipment-status?unit=110
    ELSE IF    $TARGET == 'local'
        ${path}=    Set Variable    protected/reports/equipment-status?unit=${LOCAL_MY_UNIT_ID}
    ELSE
        ${path}=    Set Variable    protected/reports/equipment-status
    END
    Open Fix Page    ${path}    ${width}    ${height}    what=the equipment status report
    ${has}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="equipment-status-chart"]    timeout=20s
    Skip On Live If    not ${has}    The live build has no equipment status chart yet (CLC2S C330).
    Node Should Match    [data-testid="equipment-status-chart"]    \\d+% ready: \\d+ of \\d+ vehicles not deadlined
    FOR    ${status}    IN    Available    Dispatched    Committed    Deadlined
        Node Text Should Be Shown    [data-testid="equipment-status-chart"]    ${status}    exact=${True}
    END
    Page Should Not Scroll Sideways
    # Inactive vehicles in their own number, and how on hand goes with the allowance list's (LAN walk 4 Dec 2026).
    IF    ${is_mock}
        Node Should Contain    [data-testid="equipment-status-counted"]    1 inactive vehicle is not on hand
    ELSE
        ${inactive}=    Run Keyword And Return Status    Node Should Match    [data-testid="equipment-status-counted"]    \\d+ inactive vehicles? (is|are) not on hand
        IF    not ${inactive}    Log    The unit has no inactive vehicle: that line is not checked.    WARN
    END
    Node Should Contain    [data-testid="equipment-status-counted"]    On hand counts the vehicles with the unit and in use
    ${start}=    Get Location
    ${units}=    Wait For Role Element    ${role}    /Equipment status by unit/
    ${links}=    Count Role Elements    link    within=${units}
    Skip On Live If    ${links} == 0    The live account's unit has no units below it to open.
    ${below}=    Wait For Role Element    link    within=${units}
    ${name}=    Get Text    ${below}
    ${name}=    Evaluate    $name.strip()
    Click Element    ${below}
    IF    ${is_mock}
        Location Should Match    equipment-status\\?.*unit=11[1-9]
    ELSE
        Wait Until Keyword Succeeds    20s    250ms    Location Should Have Changed From    ${start}
        Location Should Match    equipment-status\\?.*unit=\\d+
    END
    ${types}=    Wait For Role Element    ${role}    /Equipment status by vehicle type/    timeout=20
    Wait For Role Element    link    within=${types}    timeout=20
    # Back returns to the unit above.
    Go Back
    ${units}=    Wait For Role Element    ${role}    /Equipment status by unit/    timeout=20
    Verify Role Element Visible    link    ${name}    exact=${True}    within=${units}    timeout=20
    ${types}=    Wait For Role Element    ${role}    /Equipment status by vehicle type/
    ${type}=    Wait For Role Element    link    within=${types}
    Click Element    ${type}
    Location Should Match    records\\/equipment\\?
    Fix Writes Should Not Have Been Tried

Location Should Have Changed From
    [Arguments]    ${before}
    ${now}=    Get Location
    Should Not Be Equal    ${now}    ${before}

Check Rapid Requests List
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${local}=    Is Local Mode
    ${phone}=    Is Phone Size    ${width}
    IF    ${local}
        Require Writable Target
        Open Fix Page    protected/today    ${width}    ${height}    local_writes=${True}
        # Past its end date; extended once; past its end date and on a mission (held).
        Create Local Rapid Request    -10    -2
        ${extended}=    Create Local Rapid Request    -2    5
        ${to}=    Local Day    12
        ${ext}=    Api Call    POST    /transportation-requests/${extended}/rapid/extend    ${{ {'endDate': $to} }}
        Should Be True    200 <= ${ext}[status] < 300    Extending rapid request ${extended} was refused: ${ext}[body]
        ${held}=    Create Local Rapid Request    -10    -2    requesting=${LOCAL_MY_PLATOON_ID}    supporting=${LOCAL_MY_UNIT_ID}
        Create Local Mission For TMR    ${held}
        Go Fix Page    protected/requests/rapid    Rapid requests
    ELSE
        Open Fix Page    protected/requests/rapid    ${width}    ${height}    what=Rapid requests
    END
    ${has}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="rapid-log"]    timeout=20s
    Skip On Live If    not ${has}    The live build has no Rapid requests page yet (CLC2S C074).
    IF    ${is_mock} or ${local}
        Node Should Contain    [data-testid="rapid-rows"]    Past its end date, closes by itself on    timeout=20s
        Node Should Match    [data-testid="rapid-rows"]    Stays open: it is (assigned to a mission|on mission)
        Node Should Contain    [data-testid="rapid-rows"]    Extended once, from
    ELSE
        ${rows}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="rapid-rows"]    timeout=10s
        Skip If    not ${rows}    The live account has no open rapid requests.
        Node Should Match    [data-testid="rapid-rows"]    (If still open|Past its end date), closes by itself on|Stays open:
    END
    Page Should Not Scroll Sideways
    IF    ${is_mock}
        Node Should Contain    [data-testid="rapid-log"]    Reminder sent
        Node Should Contain    [data-testid="rapid-log"]    Closed by itself
    ELSE IF    ${local}
        Node Should Contain    [data-testid="rapid-log"]    End date extended
        Log    The daily job's reminders and closes are off on the local stack: Reminder sent and Closed by itself are checked in mock mode only.    WARN
    END
    Click Role Element    radio    /^Closed/
    IF    ${is_mock}
        Node Should Contain    [data-testid="rapid-rows"]    Closed by itself on
    ELSE
        Wait Until Keyword Succeeds    15s    250ms    Radio Should Be On    /^Closed/
        ${closed}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="rapid-rows"]    timeout=5s
        IF    not ${closed}
            Node Text Should Be Shown    main    No rapid request has closed yet.
            Click Role Element    radio    /^All/
        END
    END
    ${link}=    Wait Until Keyword Succeeds    20s    250ms    Node Element    [data-testid="rapid-rows"] a[href]
    Click Element    ${link}
    Location Should Match    protected\\/requests\\/\\d+
    Fix Writes Should Not Have Been Tried

Check Supply Items
    [Arguments]    ${width}    ${height}
    Open Fix Page    protected/logstat/supply-items    ${width}    ${height}    what=Supply items
    ${has}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="supply-items"]    timeout=20s
    Skip On Live If    not ${has}    The live build has no Supply items page yet (CLC2S C382).
    Node Should Match    [data-testid="supply-items"]    \\d+ items
    Page Should Not Scroll Sideways
    ${class}=    Wait For Role Element    combobox    Class of supply    exact=${True}
    Select From List By Value    ${class}    1
    Node Should Contain    [data-testid="supply-items"]    Class I, Food and water
    Wait Until Keyword Succeeds    15s    250ms    Node Lacks    [data-testid="supply-items"]    Class IX
    ${class}=    Wait For Role Element    combobox    Class of supply    exact=${True}
    Select From List By Value    ${class}    ${EMPTY}
    Fill Role Element    searchbox    Find an item    no such thing    exact=${True}
    Node Text Should Be Shown    main    No item matches
    Fix Writes Should Not Have Been Tried

# ==============================================================================
# clc2s-partly-4
# ==============================================================================
Allowance List Path
    [Documentation]    Mock: 1st DSB (110). Local: Littoral Distribution Company (demo.all's company has nothing short).
    ...                Live: the account's own unit.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    protected/reports/allowance-list?unit=110
    IF    $TARGET == 'local'    RETURN    protected/reports/allowance-list?unit=${LOCAL_OTHER_UNIT_ID}
    RETURN    protected/reports/allowance-list

Check Allowance List
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Is Phone Size    ${width}
    ${role}=    Set Variable If    ${phone}    list    table
    ${path}=    Allowance List Path
    Open Fix Page    ${path}    ${width}    ${height}    what=the Mechanized Allowance List
    ${list}=    Set Variable    [data-testid="allowance-list"]
    ${has}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="allowance-summary"]    timeout=20s
    Skip On Live If    not ${has}    The live build has no Mechanized Allowance List yet (CLC2S C109).
    Node Should Match    [data-testid="allowance-summary"]    \\d+ short(:| covered|,).* \\d+ authorized, \\d+ on hand
    ${short}=    Run Keyword And Return Status    Node Text Should Be Shown    ${list}    /^−\\d+ short$/    timeout=10s
    IF    not ${short}
        Skip On Live If    ${True}    Nothing is short in the live unit's allowance list.
        Fail    Nothing in the allowance list reads "−N short".
    END
    IF    ${is_mock}
        Verify Role Element Visible    link    /MK23: show the vehicles/    within=${list}
        Verify Role Element Visible    link    /MK25: show the vehicles/    within=${list}
        ${model}=    Set Variable    MK25
    ELSE
        ${nsn}=    Wait For Role Element    link    /^\\d+, .+: show the vehicles$/    within=${list}
        ${label}=    Accessible Name Of Element    ${nsn}
        ${model}=    Evaluate    re.match(r'^\\d+, (.+): show the vehicles$', $label).group(1)    modules=re
    END
    Page Should Not Scroll Sideways
    # Only what is short: every line left is short; the total says it is of what is shown.
    IF    ${phone}    Click Role Element    button    /^Filters:/
    Click Role Element    checkbox    /Only what is short/
    Location Should Match    short=true
    Wait Until Keyword Succeeds    15s    250ms    Node Text Count Is    ${list}    /^\\+\\d+ over$/    0
    Click Role Element    checkbox    /Only what is short/
    IF    ${phone}    Press Escape
    # A unit below opens its own list; Back returns. Local: demo.all's company, which has platoons below (Littoral
    # Distribution Company has none).
    IF    $TARGET == 'local'    Go Fix Page    protected/reports/allowance-list?unit=${LOCAL_MY_UNIT_ID}    the Mechanized Allowance List
    ${units}=    Wait For Role Element    ${role}    Allowance by unit    timeout=20
    ${links}=    Count Role Elements    link    within=${units}
    IF    ${links} > 0
        ${below}=    Wait For Role Element    link    within=${units}
        ${name}=    Get Text    ${below}
        ${name}=    Evaluate    $name.strip()
        Click Element    ${below}
        IF    ${is_mock}
            Location Should Match    allowance-list\\?.*unit=11[1-9]
        ELSE
            Location Should Match    allowance-list\\?.*unit=\\d+
        END
        Go Back
        ${units}=    Wait For Role Element    ${role}    Allowance by unit    timeout=20
        Verify Role Element Visible    link    ${name}    exact=${True}    within=${units}    timeout=20
    ELSE
        Skip On Live If    ${True}    The live account's unit has no units below it.
        Fail    The allowance list lists no unit below to open.
    END
    # An NSN opens only its own model's vehicles; the model its equipment type.
    IF    ${is_mock}
        Click Role Element    link    /MK25: show the vehicles/    within=${list}
        Location Should Match    records\\/equipment\\?.*mid=12
    ELSE
        Click Role Element    link    /^\\d+, .+: show the vehicles$/    within=${list}
        Location Should Match    records\\/equipment\\?.*mid=\\d+
    END
    Go Back
    Click Role Element    link    ${model}: open the equipment type    exact=${True}    within=${list}    timeout=20
    IF    ${is_mock}
        Location Should Match    records\\/catalog\\/models\\/12
    ELSE
        Location Should Match    records\\/catalog\\/models\\/\\d+
    END
    Fix Writes Should Not Have Been Tried

Accessible Name Of Element
    [Arguments]    ${element}
    ${name}=    Execute Javascript
    ...    const el = arguments[0]; return (el.getAttribute('aria-label') || el.textContent || '').replace(/\\s+/g, ' ').trim();
    ...    ARGUMENTS    ${element}
    RETURN    ${name}

Check Allowance Print And Export
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${path}=    Allowance List Path
    Open Fix Page    ${path}    ${width}    ${height}    local_writes=${True}    what=the Mechanized Allowance List
    ${list}=    Set Variable    [data-testid="allowance-list"]
    ${has}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="allowance-summary"]    timeout=20s
    Skip On Live If    not ${has}    The live build has no Mechanized Allowance List yet (CLC2S C109).
    IF    ${is_mock}
        Verify Role Element Visible    link    D0003: show the vehicles    exact=${True}    within=${list}    timeout=20
    ELSE
        Verify Role Element Visible    link    /: show the vehicles$/    within=${list}    timeout=20
    END
    ${short}=    Run Keyword And Return Status    Node Text Should Be Shown    ${list}    /^−\\d+ short$/    timeout=5s
    Emulate Media    print
    Node Text Should Be Shown    ${list}    Mechanized Allowance List    exact=${True}
    IF    ${is_mock}
        Node Text Should Be Shown    ${list}    /1st Distribution Support Battalion and its sub-units/
    ELSE
        Node Text Should Be Shown    ${list}    /and its sub-units|and the units under it/
    END
    Verify Role Element Hidden    button    Print    exact=${True}
    Node Should Be Hidden    [data-testid="allowance-summary"]
    IF    ${short} or ${is_mock}
        Node Text Should Be Shown    ${list}    /^−\\d+ short$/
    END
    Emulate Media    screen
    Fix Live Stops Here    the Excel download (it records the export first, POST /exports/record)
    Capture Next Download
    Click Role Element    button    Export    exact=${True}
    Click Role Element    menuitem    /Excel/
    ${file}=    Get Captured Download
    Should Match Regexp    ${file}[name]    (?i)Mechanized.Allowance.List.*\\.xlsx$

# ==============================================================================
# clc2s-partly-5
# ==============================================================================
Check Unit Alerts Worst First
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${local}=    Is Local Mode
    IF    ${local}
        Require Writable Target
        Open Fix Page    protected/today    ${width}    ${height}    local_writes=${True}
        Prepare Local Test Data    logstat=${True}
        ${diesel}=    Local Diesel Definition Id
        # Critical: less diesel than a huge number; warning: fewer vehicles available than 100%.
        Create Local Unit Alert    ${{ {'dataType': 'SUPPLY', 'measure': 'ON_HAND', 'commodityDefinitionId': int($diesel), 'name': 'E2E diesel', 'warnAt': 99999999, 'criticalAt': 99999998} }}
        Create Local Unit Alert    ${{ {'dataType': 'EQUIPMENT', 'measure': 'AVAILABLE_PCT', 'name': 'E2E vehicles', 'warnAt': 100, 'criticalAt': 1} }}
        Go Fix Page    protected/alerts    Unit alerts
    ELSE
        Open Fix Page    protected/alerts    ${width}    ${height}    what=Unit alerts
    END
    ${has}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="alerts-summary"]    timeout=20s
    Skip On Live If    not ${has}    The live account's unit has no alerts (or the live build has no Unit alerts yet).
    IF    ${is_mock}
        Wait Until Keyword Succeeds    20s    250ms    Node Text Is    [data-testid="alerts-summary"]    1 critical, 1 warning
    ELSE
        Node Should Match    [data-testid="alerts-summary"]    \\d+ critical|\\d+ warning|All right
    END
    ${first}=    First Alert Card
    ${critical}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    5s    250ms    Element Text Should Contain Now    ${first}    Critical
    IF    not ${critical}
        Skip On Live If    ${True}    The live unit has no critical alert (worst first is not checked).
        Fail    The first alert is not the critical one.
    END
    IF    ${is_mock}    Element Text Should Contain Now    ${first}    6 days
    Page Should Not Scroll Sideways
    # An alert of the unit above that names the reader: read only (mock alert 4).
    IF    ${is_mock}    Role Count Should Be    button    ${NONE}    0    [data-testid="alert-4"]
    ${stock}=    Role Shown Within    link    /See the stock/    within=${first}    timeout=5
    Skip On Live If    not ${stock}    The live unit's worst alert is not on a supply item.
    Click Role Element    link    /See the stock/    within=${first}
    IF    ${is_mock}
        Location Should Match    protected\\/logstat\\?.*q=Meal
        Verify Role Element Visible    button    /^Meal, Ready-to-Eat/    timeout=20
    ELSE IF    ${local}
        Location Should Match    protected\\/logstat\\?.*q=Diesel
        Verify Role Element Visible    button    /^Diesel fuel, bulk/    timeout=20
    ELSE
        Location Should Match    protected\\/logstat\\?.*q=
    END
    Fix Writes Should Not Have Been Tried

First Alert Card
    [Documentation]    page.getByTestId(/^alert-\\d+$/).first().
    ${card}=    Wait Until Keyword Succeeds    20s    250ms    First Alert Card Now
    RETURN    ${card}

First Alert Card Now
    ${card}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-testid^="alert-"]')].find((el) => /^alert-\\d+$/.test(el.getAttribute('data-testid'))) || null;
    Should Not Be Equal    ${card}    ${None}    No alert is listed.
    RETURN    ${card}

Local Diesel Definition Id
    ${found}=    Api Call    GET    /logstat/definitions/suggest?q=Diesel%20fuel%2C%20bulk&limit=5
    ${id}=    Evaluate    (lambda found, item: next((d['id'] for d in found if d.get('commodityName') == item), None))($found['body'], $LOCAL_LOGSTAT_ITEM)
    Should Not Be Equal    ${id}    ${None}    The local site has no "${LOCAL_LOGSTAT_ITEM}" item.
    RETURN    ${id}

Create Local Unit Alert
    [Documentation]    Local: an alert on demo.all's company and its sub-units, telling unit supervisors; deleted in the
    ...                teardown. Returns its id.
    [Arguments]    ${fields}
    ${body}=    Evaluate    {'unitId': int($LOCAL_MY_UNIT_ID), 'includeSubUnits': True, 'tellRoles': ['UNITSUPERVISOR'], 'tellUsernames': [], **$fields}
    ${made}=    Api Call    POST    /unit-alerts    ${body}
    Should Be True    200 <= ${made}[status] < 300    Adding alert ${fields} was refused (${made}[status]): ${made}[body]
    Note Fix Cleanup    DELETE    /unit-alerts/${made}[body][id]
    RETURN    ${made}[body][id]

Check Add Unit Alert
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${local}=    Is Local Mode
    IF    ${local}
        Require Writable Target
        Open Fix Page    protected/today    ${width}    ${height}    local_writes=${True}
        Prepare Local Test Data    logstat=${True}
        Go Fix Page    protected/alerts    Unit alerts
    ELSE
        Open Fix Page    protected/alerts    ${width}    ${height}    what=Unit alerts
    END
    ${can}=    Role Shown Within    button    Add an alert    exact=${True}    timeout=20
    Skip On Live If    not ${can}    The live account may not add unit alerts (or the live build has no Unit alerts yet).
    Click Role Element    button    Add an alert    exact=${True}
    ${form}=    Wait For Role Element    dialog
    IF    ${is_mock}
        Fill Role Element    combobox    /Supply item/    Water    within=${form}
        Click Role Element    option    /Bottled/    timeout=20
        Node Should Contain    [data-testid="alert-now"]    Right now: 10 days
    ELSE
        Fill Role Element    combobox    /Supply item/    Diesel    within=${form}
        ${option}=    Run Keyword And Return Status    Wait For Role Element    option    /^Diesel fuel, bulk/    timeout=20
        IF    not ${option}
            Skip On Live If    ${True}    The live site has no "Diesel fuel, bulk" supply item.
        END
        Click Role Element    option    /^Diesel fuel, bulk/
        # The number the alert would watch now (days of supply: none yet where the item has no daily use).
        Node Should Match    [data-testid="alert-now"]    Right now: |No number yet
    END
    ${told}=    Wait For Role Element    checkbox    Unit supervisors    exact=${True}    within=${form}
    Element Checked Should Be    ${told}    ${True}
    ${live}=    Is Live Mode
    IF    ${live}
        Close Dialog With Cancel Or Escape    ${form}
        Fix Live Stops Here    Add the alert (POST /unit-alerts)
    END
    ${before}=    Fetch Count
    Click Role Element    button    Add the alert    exact=${True}    within=${form}
    Element Should Be Gone Within    ${form}    15s
    IF    ${is_mock}
        ${made}=    Set Variable    alert-100
    ELSE
        ${post}=    New Fetch Should Be Sent    ${before}    /unit-alerts(\\?|$)    POST
        ${alerts}=    Api Call    GET    /unit-alerts?unitId=${LOCAL_MY_UNIT_ID}&includeSubUnits=true
        ${id}=    Evaluate    (lambda alerts, item: max([a['id'] for a in alerts if a.get('watches') == item] or [None]))($alerts['body']['alerts'], $LOCAL_LOGSTAT_ITEM)
        Should Not Be Equal    ${id}    ${None}    The added alert is not listed.
        Note Fix Cleanup    DELETE    /unit-alerts/${id}
        ${made}=    Set Variable    alert-${id}
    END
    Node Should Be Shown    [data-testid="${made}"]    timeout=20s
    IF    ${is_mock}
        Node Should Contain    [data-testid="${made}"]    All right
    ELSE
        Node Should Match    [data-testid="${made}"]    Critical|Warning|All right|No number yet
    END
    Page Should Not Scroll Sideways

Check Logstat Add Alert Link
    ${is_mock}=    Is Mock Mode
    ${local}=    Is Local Mode
    IF    ${is_mock}
        Open Fix Page    protected/logstat?unit=110&all=true&q=Meal    1440    900
        ${item}=    Set Variable    Meal, Ready-to-Eat
    ELSE IF    ${local}
        Require Writable Target
        Open Fix Page    protected/today    1440    900    local_writes=${True}
        Prepare Local Test Data    logstat=${True}
        Go Fix Page    protected/logstat?unit=${LOCAL_LOGSTAT_UNIT_ID}&all=true&q=Diesel    LOGSTAT
        ${item}=    Set Variable    ${LOCAL_LOGSTAT_ITEM}
    ELSE
        Open Fix Page    protected/logstat?all=true    1440    900    what=LOGSTAT
        ${item}=    Execute Javascript
        ...    const cell = document.querySelector('main table tbody tr th button, main table tbody tr td button');
        ...    return cell ? cell.innerText.split('\\n')[0].trim() : null;
        Skip If    $item is None    The live account's unit has no LOGSTAT item listed.
    END
    ${button}=    Wait For Role Element    button    /^${item}/    timeout=20
    Click Element    ${button}
    ${panel}=    Wait For Role Element    dialog
    ${link}=    Role Shown Within    link    Add an alert    exact=${True}    within=${panel}    timeout=10
    Skip On Live If    not ${link}    The live build has no Add an alert on a LOGSTAT item yet (CLC2S C121), or the account may not add alerts.
    Click Role Element    link    Add an alert    exact=${True}    within=${panel}
    ${form}=    Wait For Role Element    dialog    timeout=20
    ${picked}=    Wait For Role Element    combobox    /Supply item/    within=${form}
    Field Value Should Be    ${picked}    ${item}
    IF    ${is_mock}
        Node Should Contain    [data-testid="alert-now"]    Right now
    ELSE
        # Days of supply: no number yet where the item has no daily use (the local diesel line has one count).
        Node Should Match    [data-testid="alert-now"]    Right now|No number yet
    END
    Fix Writes Should Not Have Been Tried

# ==============================================================================
# page-files
# ==============================================================================
Page Files Loaded
    [Documentation]    The page-files list as the browser fetched it: {ok, n} (ok: an answer 200-299; n: how many times).
    ${got}=    Execute Javascript
    ...    const hits = performance.getEntriesByType('resource').filter((e) => /\\/assets\\/page-files-[\\w-]+\\.json$/.test(e.name));
    ...    return {n: hits.length, ok: hits.some((e) => !e.responseStatus || (e.responseStatus >= 200 && e.responseStatus < 300))};
    RETURN    ${got}

Page Files Should Be Loaded
    ${got}=    Page Files Loaded
    Should Be True    ${got}[n] > 0    The page-files list has not been fetched yet.
    RETURN    ${got}

Preloaded Count
    ${n}=    Get Element Count    css:head link[rel=modulepreload]
    RETURN    ${n}

Open Requests From Today
    [Documentation]    The Requests link on the landing page (the menu's when the page has none of its own: the local and
    ...                live landing may be Home, not Today), followed in the app; the Requests page's heading shows.
    ${own}=    Count Role Elements    link    Requests    exact=${True}    within=main#main-content
    IF    ${own} > 0
        Click Role Element    link    Requests    exact=${True}    within=main#main-content
    ELSE
        ${link}=    Execute Javascript
        ...    return [...document.querySelectorAll('a[href]')].find((a) => /\\/protected\\/requests\\/?$/.test(new URL(a.href).pathname) && a.getClientRects().length > 0) || null;
        IF    $link is None
            Go In App    protected/requests
        ELSE
            Click Element    ${link}
        END
    END
    Location Should Match    \\/protected\\/requests
    Verify Role Element Visible    heading    /request/i    level=1    timeout=20

Check Page Files List Comes After Today
    ${is_mock}=    Is Mock Mode
    Skip If    ${is_mock}    The mock's development server has no page-files list (only a built bundle has it).
    # Every resource the page fetches is timed (Today asks for a few hundred scripts, past the default 250 entries).
    Open Fix Page    ${LANDING_PATH}    1440    900    touch=${False}    scripts=performance.setResourceTimingBufferSize(100000);
    ${got}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    30s    500ms    Page Files Should Be Loaded
    Skip On Live If    not ${got}    The live build fetches no page-files list (first-load-trim is newer than the live build).
    Should Be True    ${got}    The page-files list was never fetched.
    ${list}=    Page Files Loaded
    Should Be True    ${list}[ok]    The page-files list was not answered.
    ${before}=    Preloaded Count
    Open Requests From Today
    ${after}=    Preloaded Count
    Should Be True    ${after} > ${before}    Opening Requests asked for no scripts (${before} preloads before, ${after} after).
    Fix Writes Should Not Have Been Tried

Check Pages Open Without The List
    ${is_mock}=    Is Mock Mode
    Skip If    ${is_mock}    The mock's development server has no page-files list (only a built bundle has it).
    Open Fix Page    ${NONE}    1440    900    touch=${False}    scripts=${REFUSE_PAGE_FILES_JS}
    Goto E2E App    ${LANDING_PATH}
    Open Requests From Today
    Go Fix Page    protected/missions    Missions
    Verify Role Element Visible    heading    /Missions/    level=1    timeout=20
    ${refused}=    Execute Javascript    return Number(localStorage.getItem('e2e.refused') || 0);
    Skip On Live If    ${refused} == 0    The live build fetches no page-files list (first-load-trim is newer than the live build).
    Should Be True    ${refused} > 0    The page never asked for the page-files list.
    ${errors}=    Page Errors
    Should Be Empty    ${errors}    The pages threw errors without the list: ${errors}
    Fix Writes Should Not Have Been Tried

# ==============================================================================
# stale-edit-guard
# ==============================================================================
Open Person Edit
    [Documentation]    The person's page, then Edit: the Edit sheet with Save changes. Returns the sheet.
    [Arguments]    ${id}
    Go Fix Page    protected/records/personnel/${id}    the person
    Click Role Element    button    Edit    exact=${True}    timeout=20
    ${sheet}=    Wait For Role Element    dialog    /^Edit /
    Verify Role Element Visible    button    Save changes    within=${sheet}
    RETURN    ${sheet}

Check Stale Person Edit
    [Arguments]    ${width}    ${height}    ${axe}
    ${is_mock}=    Is Mock Mode
    ${local}=    Is Local Mode
    ${mine}=    Set Variable    Mine ${width}
    ${theirs}=    Set Variable    Theirs ${width}
    ${their_mail}=    Set Variable    a${width}@example.mil
    IF    not ${is_mock} and not ${local}
        # Live: Edit person on the account's first person, filled and cancelled.
        Open Fix Page    ${NONE}    ${width}    ${height}    reduced_motion=${True}
        ${id}=    First Listed Record Id    protected/records/personnel    protected/records/personnel    Personnel
        ${sheet}=    Open Person Edit    ${id}
        ${note}=    Wait For Role Element    textbox    /Note/    within=${sheet}
        Fill Field    ${note}    ${mine}
        Close Dialog With Cancel Or Escape    ${sheet}
        Fix Live Stops Here    Save changes (PUT /personnel/{id}); the guard needs a second session saving the same person
    END
    IF    ${local}    Require Writable Target
    # Session B (the one that saves later): demo.all on the local stack.
    Open Fix Page    ${NONE}    ${width}    ${height}    reduced_motion=${True}    local_writes=${True}
    IF    ${is_mock}
        ${id}=    Set Variable    3001
    ELSE
        Goto E2E App    protected/today
        ${tag}=    Unique Tag
        ${person}=    Create Local Person    Stale    Guard${tag}
        ${id}=    Set Variable    ${person}[id]
    END
    ${browser_b}=    Get Browser Ids
    ${browser_b}=    Set Variable    ${browser_b}[-1]
    # Session A (saves first): demo.unitsupervisor on the local stack (another login that may edit the person); in
    # mock mode the same mock user in a second browser, as the spec's second tab.
    ${a_roles}=    Set Variable If    ${local}    ${SUPERVISOR_ROLES}    ${NONE}
    Open Fix Page    ${NONE}    ${width}    ${height}    reduced_motion=${True}    local_writes=${True}
    ...    roles=${a_roles}    as_role_login=${local}
    ${browser_a}=    Get Browser Ids
    ${browser_a}=    Set Variable    ${browser_a}[-1]
    # Both open Edit on the same person.
    Switch Browser    ${browser_b}
    ${sheet_b}=    Open Person Edit    ${id}
    Switch Browser    ${browser_a}
    ${sheet_a}=    Open Person Edit    ${id}
    Switch Browser    ${browser_b}
    ${note_b}=    Wait For Role Element    textbox    /Note/    within=${sheet_b}
    Fill Field    ${note_b}    ${mine}
    # A changes the note and the e-mail and saves first.
    Switch Browser    ${browser_a}
    ${note_a}=    Wait For Role Element    textbox    /Note/    within=${sheet_a}
    Fill Field    ${note_a}    ${theirs}
    ${mail_a}=    Wait For Role Element    textbox    /Email/    within=${sheet_a}
    Fill Field    ${mail_a}    ${their_mail}
    ${before}=    Fetch Count
    Click Role Element    button    Save changes    within=${sheet_a}
    Element Should Be Gone Within    ${sheet_a}    20s
    IF    ${is_mock}
        # In mock mode each browser has its own in-page server: what A's accepted reaches B's (the one shared server of
        # a real site), as the spec passes it on.
        ${put}=    New Fetch Should Be Sent    ${before}    /personnel/${id}$    PUT
        ${body}=    Fetch Body    ${put}
        ${accepted}=    Evaluate    {k: v for k, v in $body.items() if k != 'expected'}
        Switch Browser    ${browser_b}
        ${status}=    Api Call    PUT    /personnel/${id}    ${accepted}
        Should Be Equal As Integers    ${status}[status]    200
    END
    # B saves: nothing is saved, and the panel says what changed.
    Switch Browser    ${browser_b}
    Click Role Element    button    Save changes    within=${sheet_b}
    ${panel}=    Wait For Role Element    alert    Changed since you opened it    within=${sheet_b}    timeout=20
    ${items}=    Count Role Elements    listitem    within=${panel}
    Should Be Equal As Integers    ${items}    1
    ${item}=    Wait For Role Element    listitem    within=${panel}
    Element Text Should Contain Now    ${item}    Note
    ${text}=    Execute Javascript    return arguments[0].textContent.replace(/\\s+/g, ' ');    ARGUMENTS    ${item}
    Should Match Regexp    ${text}    Saved now(?: by .+?)? ?${theirs}
    Should Match Regexp    ${text}    Yours ?${mine}
    # Merged: A's e-mail, which B did not touch, is already in B's form.
    ${mail_b}=    Wait For Role Element    textbox    /Email/    within=${sheet_b}
    Field Value Should Be    ${mail_b}    ${their_mail}
    Page Should Not Scroll Sideways
    IF    ${axe}
        Settle Animations
        Run Accessibility Audit    include_selector=[role="dialog"]
    END
    # Keep mine: saved over theirs, on purpose; the e-mail from A stays.
    Click Role Element    button    Keep mine for Note    within=${panel}
    Element Should Be Gone Within    ${panel}
    Click Role Element    button    Save changes    within=${sheet_b}
    Element Should Be Gone Within    ${sheet_b}    20s
    ${saved}=    Api Call    GET    /personnel/${id}
    Should Be Equal    ${saved}[body][note]    ${mine}
    Should Be Equal    ${saved}[body][email]    ${their_mail}

# ==============================================================================
# todd-pers-lic
# ==============================================================================
Check Licence Past Its Day Reads Expired
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${local}=    Is Local Mode
    ${phone}=    Is Phone Size    ${width}
    IF    ${is_mock}
        Open Fix Page    protected/records/licences?q=lewis    ${width}    ${height}
        ${name}=    Set Variable    Lewis, Grace
    ELSE IF    ${local}
        Require Writable Target
        Open Fix Page    protected/today    ${width}    ${height}    local_writes=${True}
        ${tag}=    Unique Tag
        ${person}=    Create Local Person    Grace    Lewis${tag}
        ${statuses}=    Api Call    GET    /mishaps/licenseStatus
        ${licensed}=    Evaluate    next((s for s in $statuses['body'] if s.get('description') == 'Licensed'), None)
        Should Not Be Equal    ${licensed}    ${None}    The local site has no "Licensed" licence status.
        ${ran_out}=    Local Day    -30
        # A vehicle licence (AMK25A1) saved as Licensed that ran out 30 days ago.
        ${licence}=    Evaluate    [{'model': {'id': 12}, 'licenseNumber': 'E2E-' + $tag, 'issuingAuthority': '1-DSB', 'issueDate': '2022-01-01', 'expirationDate': $ran_out, 'status': $licensed}]
        ${added}=    Api Call    POST    /personnel/${person}[id]/license    ${licence}
        Should Be True    200 <= ${added}[status] < 300    Adding the licence was refused (${added}[status]): ${added}[body]
        Go Fix Page    protected/records/licences?q=Lewis${tag}    Licenses
        ${name}=    Set Variable    Lewis${tag}, Grace
    ELSE
        Open Fix Page    protected/records/licences    ${width}    ${height}    what=Licenses
        Check Live Licences Past Their Day    ${phone}
        RETURN
    END
    IF    ${phone}
        ${card}=    Item With Text    main    li    ${name}    20s
        Wait Until Keyword Succeeds    20s    250ms    Element Text Should Contain Now    ${card}    Expired
        Element Text Should Not Contain    ${card}    Licensed
    ELSE
        ${row}=    Wait For Role Element    row    /${name}/    within=main    timeout=20
        Verify Role Element Visible    cell    Expired    exact=${True}    within=${row}    timeout=20
        Element Text Should Not Contain    ${row}    Licensed
    END
    Fix Writes Should Not Have Been Tried

Element Text Should Not Contain
    [Arguments]    ${element}    ${text}
    ${now}=    Get Text    ${element}
    Should Not Contain    ${now}    ${text}

Check Live Licences Past Their Day
    [Documentation]    Live: every listed licence whose expiry day has passed reads Expired (skips when none has passed).
    [Arguments]    ${phone}
    Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main tbody tr, main li    timeout=30s
    ${rows}=    Execute Javascript
    ...    const months = {Jan: 0, Feb: 1, Mar: 2, Apr: 3, May: 4, Jun: 5, Jul: 6, Aug: 7, Sep: 8, Oct: 9, Nov: 10, Dec: 11};
    ...    const today = new Date(); today.setUTCHours(0, 0, 0, 0);
    ...    const rows = [...document.querySelectorAll(arguments[0] ? 'main li' : 'main tbody tr')];
    ...    return rows.map((r) => { const t = r.innerText.replace(/\\s+/g, ' '); const m = [...t.matchAll(/(\\d{2}) (Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec) (\\d{4})/g)].pop();
    ...      if (!m) return null; const day = Date.UTC(Number(m[3]), months[m[2]], Number(m[1])); return day < today.getTime() ? t : null; }).filter(Boolean).slice(0, 20);
    ...    ARGUMENTS    ${phone}
    Skip If    not $rows    No listed licence of the live account has passed its expiry day.
    FOR    ${row}    IN    @{rows}
        Should Contain    ${row}    Expired    A licence past its day does not read Expired: ${row}
    END
    Fix Writes Should Not Have Been Tried

A059 Item Says
    [Arguments]    ${list}    ${text}
    ${a059}=    Item With Text Now    ${list}    li    A059
    Element Text Should Contain Now    ${a059}    ${text}

Check Pairings Offer
    [Documentation]    ${offered}: the login may pair (unit supervisor) and is offered Pair vehicles; else (a dispatcher) it
    ...                sees the pairs only.
    [Arguments]    ${roles}    ${offered}
    ${is_mock}=    Is Mock Mode
    ${live}=    Is Live Mode
    Open Fix Page    protected/records/pairings    1440    900    roles=${roles}    as_role_login=${True}    what=Permanent pairings
    IF    ${live}
        ${may_pair}=    Account Has Any Role    UNITSUPERVISOR    SystemSupportPersonnel
        IF    ${offered}
            Skip If    not ${may_pair}    The live account is not a unit supervisor or System Support.
        ELSE
            Skip If    ${may_pair}    The live account may pair vehicles (a unit supervisor or System Support).
        END
    END
    Verify Role Element Visible    heading    /Permanent pairings/    level=1    timeout=20
    IF    ${offered}
        Verify Role Element Visible    button    /Pair vehicles/    timeout=20
    ELSE
        # The actions row: Export and Refresh, no Pair vehicles.
        Verify Role Element Visible    button    /Refresh/    timeout=20
        Role Count Should Be    button    /Pair vehicles/    0    ${NONE}
    END
    Fix Writes Should Not Have Been Tried

# ==============================================================================
# walk-fix-screens
# ==============================================================================
Check Rapid Choices Fit
    [Arguments]    ${width}    ${height}
    Open Fix Page    protected/requests/rapid    ${width}    ${height}    what=Rapid requests
    ${shown}=    Role Shown Within    radiogroup    Show    exact=${True}
    Skip On Live If    not ${shown}    The live build has no Rapid requests page yet (CLC2S C074).
    ${choices}=    Wait For Role Element    radiogroup    Show    exact=${True}
    Verify Role Element Visible    radio    /^Past end date \\(\\d+\\)$/    within=${choices}    timeout=20
    ${boxes}=    Words Inside Each Box    [role=radio]    ${choices}
    Length Should Be    ${boxes}    4
    FOR    ${inside}    IN    @{boxes}
        Should Be True    ${inside}[left] >= 0 and ${inside}[right] >= 0    A choice's words run over its box: ${boxes}
    END
    Page Should Not Scroll Sideways
    Fix Writes Should Not Have Been Tried

Check Phase Enter
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Fix Page    protected/requests/new?type=TMR    ${width}    ${height}    what=the new TMR form
    Wizard Heading Should Be    What
    Open More Details For    combobox    Phase
    ${box}=    Wait For Role Element    combobox    Phase    exact=${True}
    IF    not ${is_mock}
        Click Element    ${box}
        ${list}=    Wait For Role Element    listbox    Phase suggestions    exact=${True}
        ${options}=    Get Role Elements Text    option    within=${list}
        ${has}=    Evaluate    any(o.strip().startswith('Redeploy') for o in $options)
        Skip If    not ${has}    The site's Phase list offers no Redeploy (${options}).
        Press Keys    ${NONE}    ESCAPE
    END
    Clear Element Text    ${box}
    Press Keys    ${box}    r+e+d+e+p+l+o+y
    Press Keys    ${NONE}    ENTER
    Field Value Should Be    ${box}    Redeploy
    Verify Role Element Hidden    listbox    Phase suggestions    exact=${True}
    Wizard Heading Should Be    What
    Fix Writes Should Not Have Been Tried

Check Copy Table
    [Arguments]    ${width}    ${height}
    Open Fix Page    ${NONE}    ${width}    ${height}
    Install Page Clipboard
    Go Fix Page    protected/records/equipment    Equipment
    ${cell}=    Wait Until Keyword Succeeds    20s    250ms    Third Cell Of The First Table
    Right Click Element    ${cell}
    ${copy}=    Role Shown Within    menuitem    Copy table    exact=${True}    timeout=5
    Skip On Live If    not ${copy}    The live build has no copy menu on tables yet (CLC2S C083).
    Click Role Element    menuitem    Copy table    exact=${True}
    ${said}=    Node With Text    ${NONE}    /^\\d+ rows on this page copied, of \\d+\\.$/
    ${words}=    Get Text    ${said}
    ${numbers}=    Evaluate    re.findall(r'\\d+', $words)    modules=re
    ${text}=    Page Clipboard Should Not Be Empty
    ${lines}=    Split String    ${text}    \n
    ${n}=    Get Length    ${lines}
    Should Be Equal As Integers    ${n}    ${{ int($numbers[0]) + 1 }}
    Should Not Match Regexp    ${lines}[0]    Sort |Remove sort
    # Every row lines up with the headings.
    ${aligned}=    Evaluate    len({len(l.split('\\t')) for l in $lines}) == 1
    Should Be True    ${aligned}    The copied rows do not line up with the headings.
    # The rest of the list: the page's own Export, opened from the message.
    Click Role Element    button    Export all ${numbers}[1]    exact=${True}
    Verify Role Element Visible    menuitem    Excel workbook (.xlsx)    exact=${True}
    Press Escape
    Fix Writes Should Not Have Been Tried

Third Cell Of The First Table
    ${cell}=    Execute Javascript
    ...    const t = document.querySelector('main table'); const row = t && t.querySelector('tbody tr'); const cell = row && row.querySelectorAll('td')[2];
    ...    return cell && cell.getClientRects().length ? cell : null;
    Should Not Be Equal    ${cell}    ${None}    The equipment table has no third cell yet.
    RETURN    ${cell}

Check Gunny Long Wait
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Fix Page    ${NONE}    ${width}    ${height}    fake_clock=${True}
    IF    not ${is_mock}
        Goto E2E App    protected/today
        ${ai}=    Api Call    GET    /ai/status
        ${on}=    Evaluate    $ai['status'] == 200 and isinstance($ai['body'], dict) and bool($ai['body'].get('available'))
        Skip If    not ${on}    ${NO_GUNNY_REASON}
    END
    Go Fix Page    protected/today    Today
    IF    int(${width}) >= 1024
        Click Role Element    button    Gunny (AI assistant)    exact=${True}
    ELSE
        Click Role Element    button    /^Account menu for/
        Click Role Element    menuitem    Gunny (AI assistant)    exact=${True}
    END
    ${panel}=    Wait For Role Element    dialog    Gunny    exact=${True}    timeout=20
    ${skip}=    Count Role Elements    button    /^(Skip|Not now|Close the tour)/    within=${panel}
    IF    ${skip} > 0    Click Role Element    button    /^(Skip|Not now|Close the tour)/    within=${panel}
    Execute Javascript    ${GUNNY_HANG_JS}
    Fill Role Element    textbox    Your question    How many trucks are free tomorrow?    exact=${True}    within=${panel}
    Press Keys    ${NONE}    ENTER
    Node Text Should Be Shown    ${panel}    Thinking…
    Node Text Count Should Be    ${panel}    /^Still working/    0
    Fast Forward Clock    61000
    Node Should Contain    [data-slot="assistant-long-wait"]    Press Stop to end it.
    Node Should Contain    [data-slot="assistant-long-wait"]    You can close Gunny or open another GLADM page
    Page Should Not Scroll Sideways
    Fix Writes Should Not Have Been Tried

Check Account Box Times
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Fix Page    ${NONE}    ${width}    ${height}    extra_roles=${SSP_EXTRA_ROLES}
    IF    ${is_mock}
        ${id}=    Set Variable    11
        ${login}=    Set Variable    demo.dispatcher
    ELSE
        Goto E2E App    protected/today
        ${filter}=    Set Variable If    $TARGET == 'local'    demo.dispatcher    ${EMPTY}
        ${users}=    Api Call    GET    /user/all?filter=${filter}&page=0&size=5
        Skip If    ${users}[status] != 200    The live account may not list users (System Support only).
        ${first}=    Evaluate    next((u for u in $users['body'].get('results') or [] if any(p.get('user') for p in u.get('permissions') or [])), None)
        Skip If    $first is None    No user with a sign-in account is listed.
        ${id}=    Set Variable    ${first}[id]
        ${login}=    Evaluate    next(p['user'] for p in $first['permissions'] if p.get('user'))
    END
    Go Fix Page    protected/admin/users/${id}    the user
    ${login_re}=    Evaluate    re.escape($login)    modules=re
    Click Role Element    button    Account of ${login}    exact=${True}    timeout=20
    ${dialog}=    Wait For Role Element    dialog    /Sign-in account: ${login_re}/
    ${when}=    Wait For Role Element    region    When each choice takes effect    exact=${True}    within=${dialog}
    Element Text Should Contain Now    ${when}    Disable: at once. Their next click in GLADM is refused.
    Element Text Should Contain Now    ${when}    Acting as: from their next sign-in.
    Page Should Not Scroll Sideways
    Close Dialog With Cancel Or Escape    ${dialog}
    Fix Writes Should Not Have Been Tried

Check Itemeyes Marine Review
    [Arguments]    ${width}    ${height}
    Open Fix Page    protected/itemeyes/package?inventory=963000005    ${width}    ${height}    roles=${SUPPLY_MARINE_ROLES}
    Node Should Contain    [data-slot=itemeyes-package-review]    After you submit it, a Supply Officer reviews and endorses it.    timeout=20s
    Node Should Not Contain    [data-slot=itemeyes-package-review]    have a Supply Marine submit it

Check Daily Email Zone
    [Documentation]    The daily e-mail's time read in Zulu where the unit has no time zone (the mock's practice unit). Where
    ...                the unit has a zone (the local stack's and live units may), its own words are checked instead.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${live}=    Is Live Mode
    IF    not ${live}    Require Writable Target
    Open Fix Page    protected/settings/notifications    ${width}    ${height}    timezone=America/New_York
    ...    roles=${GENERAL_USER_ROLES}    as_role_login=${True}    local_writes=${True}    what=Notifications
    ${switch}=    Wait For Role Element    switch    E-mail me a daily summary    exact=${True}    timeout=20
    ${was_on}=    Is Element Checked    ${switch}
    IF    not ${live} and not ${was_on}
        Click Element    ${switch}
    END
    ${at}=    Wait For Role Element    combobox    Send at    exact=${True}
    ${section}=    Wait For Role Element    region    Daily e-mail    exact=${True}
    IF    not ${live}
        Wait Until Keyword Succeeds    10s    250ms    Element Should Be Enabled Now    ${at}
    END
    ${shown}=    Execute Javascript    const o = arguments[0].querySelector('option:checked'); return o ? o.textContent.trim() : '';    ARGUMENTS    ${at}
    ${value}=    Field Value    ${at}
    ${words}=    Get Text    ${section}
    ${zulu}=    Evaluate    'Times are Zulu.' in $words
    IF    ${is_mock} or ${zulu}
        IF    not ${is_mock}    Log    The unit has no time zone: the Zulu words are checked.
        Should Match Regexp    ${shown}    ^1[01]00Z$
        Should Match Regexp    ${value}    ^1[01]:00$
        Should Match Regexp    ${words}    Times are Zulu\\. The default, 1[01]00Z, is 0600 on this device\\.
    ELSE
        Log    The unit has its own time zone: its words are checked (the Zulu case is checked in mock mode).    WARN
        Should Match Regexp    ${words}    Local is \\S+, your unit’s time\\. Z is Zulu\\.
        Should Match Regexp    ${shown}    \\d{4}Z
    END
    Page Should Not Scroll Sideways
    IF    not ${live} and not ${was_on} and not ${is_mock}
        # Put the switch back as it was (the login's own setting).
        Click Element    ${switch}
        Wait Until Keyword Succeeds    10s    250ms    Element Checked Is    ${switch}    ${False}
    END
    Fix Writes Should Not Have Been Tried
