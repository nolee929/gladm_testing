*** Settings ***
Documentation     WP-17: layout, print and admin specs of gladm/ui e2e (current HEAD), one test per Playwright test per size:
...               - print-whole-page: Ctrl+P prints every row of Capacity › Availability and of the equipment and
...                 personnel availability charts (1440, 768, 390; set on desktop Chromium, no touch), and 14 days of
...                 Capacity availability and 10 days of the equipment chart fit across a landscape Letter sheet (1440).
...               - picker-outside: a Unit box over "your unit and the units below it" names CLR-1 as outside (Morning
...                 report's tree picker, Unit alerts' unit picker), at 1440, 768 and 390.
...               - system-details: R325 (System settings' Server block, shown on System instances as plain text) and
...                 R321 (System tools' TMR service check and large data check), at 1440, 768 and 390.
...               - audit-log-site-filter: TCPT R376, the Audit Log's Site filter, at 1440, 768 and 390.
...               - cac-reassociation: TCPT R313/R457, New CAC for an existing account and Remove… on the account's CAC
...                 sign-in, at 1440, 768 and 390.
...               - todd-licence-export: Personnel › Records › Licenses › Export offers PDF, and the CSV's columns
...                 (desktop, tablet and phone).
...               - walk-fix-numbers: the LAN walk of 4 Dec 2026, vehicle numbers that agree, a truck out and late, a
...                 Dispatcher opening Supply items (1440 and 390).
...               - offload-reports: Transport › Amphibious › Offload reports (1440 and 390).
...               - j71-guide: the J71 Future ops guide walk (1440 and 390), its checks without the pictures.
...               mobile-layout is not ported again here: every one of its tests (Run roster at 390, the Requests list
...               chrome at 390, 768x1024 and 844x390, Unit settings at 390, rail labels at 1440 and 1024, the tab labels of
...               s4, dispatcher, platoon and coc at 768 and 390) is already in tests/e2e/e2e_responsive_layout_tests.robot
...               (tag spec:mobile-layout), which runs on mock, local and live.
...               Mock: the specs' roles, seeds and numbers. Local (https://localhost:8443): demo.all (every role) unless a
...               test names another demo login; numbers and names are the site's own, read from the page or its API.
...               - System settings (R325) is saved on local with the spec's name (markup as text), description, location and
...                 type, checked on System instances, then put back as it was (in the test, and by the teardown when the
...                 test stopped half way). The TMR service check (R321) is the server's own self-test (it saves a test TMR
...                 and undoes it); it runs on mock and local.
...               - CAC re-association: the local Keycloak has no CAC sign-in service (Tactical ID), and the server moves
...                 only a CAC sign-in, so no CAC is moved or removed on local. The test opens New CAC for an existing
...                 account on the first person waiting for access (when anyone is), checks its questions and leaves with
...                 Cancel, and reads that demo.dispatcher has no CAC sign-in (GET .../sign-in-links). No account changes.
...               - Offload reports: as demo.mefg4manager, on a temporary copy of a landing plan the test makes (POST
...                 /naval/landing-plans) and soft-deletes in the teardown (reason "E2E test cleanup"): a wave recorded, a
...                 serial saved, a report saved under the login's name (deleted in the teardown), an import file checked
...                 (not brought in). The data feeds are site-wide switches, so local lists them and leaves them as they are.
...               Live: STRICTLY READ-ONLY. Every live test blocks the writes of its pages (${WP17_WRITES}) and ends by checking
...               none was tried. System settings are filled and left unsaved; the TMR service check (a write) is not run;
...               the CAC dialog is left with Cancel; the licence export is not made (it records an export first); the
...               offload report is read (no wave, serial, report, import or feed). Tests skip when the live account lacks
...               the role or the data.
...               Mock only (tag mock_only): j71-guide (it saves a plan and runs the optimizer; the local stack has no
...               FOPS back end or MIP solver).
...               Not ported: the JOURNEY_SHOT / JOURNEY_SHOTS / J71_GUIDE_SHOTS pictures (screenshots only); j71-guide's
...               .txt files of the side panel's words.
Library           OperatingSystem
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_local_data.resource
Resource          ../../resources/e2e_future_ops_steps.resource
Test Teardown     Wp17 Teardown
Test Tags         e2e    e2e_wp17_layout_admin    wp-17

*** Variables ***
# Live backstop (non-GET only): system settings and tools, admin (accounts, sign-in links), the Audit Log, the
# offload and landing plans, data feeds, the export audit record and the user's own saved settings.
${WP17_WRITES}          /system/|/system-tools/|/admin/|/activity-log|/naval/|/feeds/|/exports/record|/user/\\d+/settings
${SSP_ROLES}            ["GENERALUSER", "SystemSupportPersonnel"]
${SSP_EXTRA}            ["SystemSupportPersonnel"]
${SIMPLIFIED_SEED}      localStorage.setItem('gladm.mock.features', JSON.stringify({enableSimplifiedNavigation: true}));
# Local and live: the site's switch enableSimplifiedNavigation answered as on in the page (GET /system/features), as
# Simplified Ui Scripts does: the spec's pages are the simplified menu's; with the switch off the legacy pages show.
# A client-side stand-in: nothing is saved.
${SIMPLIFIED_SITE_JS}    (function () { const real = window.fetch.bind(window); window.fetch = async function (input, init) {
...                      const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
...                      const res = await real(input, init);
...                      if (!/\\/system\\/features(\\?|$)/.test(url) || !res.ok) return res;
...                      let flags = []; try { flags = await res.clone().json(); } catch (e) { return res; }
...                      if (!Array.isArray(flags)) return res;
...                      const out = flags.filter((f) => f.name !== 'enableSimplifiedNavigation').concat([{ id: 0, name: 'enableSimplifiedNavigation', enabled: true }]);
...                      return new Response(JSON.stringify(out), { status: 200, headers: { 'Content-Type': 'application/json' } }); }; })();

# print-whole-page: a row of Capacity › Availability or of an availability chart.
${PRINT_ROWS}           main tbody tr, main ul[aria-label*="availability, next"] > li
${HOUR_DOTS}            [data-slot="hour-dots-chart"]
# The inside of a landscape Letter sheet with the browser's usual margins, in CSS px.
${SHEET}                980

# picker-outside
${OUTSIDE}              CLR-1 is not your unit or a unit below it.
# A login at a unit below 1st DSB (Group Distribution Company), so CLR-1 is outside its tree as it is outside 1st DSB's.
${LOCAL_UNIT_USER}      demo.dispatcher

# system-details
${XSS_NAME}             <img src=x onerror="document.title='broken'"> GLADM "Training"
${MOCK_SYSTEM_UUID}     0af399a1-5c1e-4c8e-9f0e-6d1b2a7c3e10
@{HELP_DESK_KEYS}       helpDeskName    helpDeskPhone    helpDeskDsn    helpDeskEmail    helpDeskHours    helpDeskUrl    helpDeskNote
${SETTINGS_TO_PUT_BACK}    ${NONE}

# audit-log-site-filter
${BOX_ID}               33333333-3333-4333-8333-333333333377
${BOX_NAME}             Camp Box (T07)

# cac-reassociation
${CAC_RESET_JS}         for (const k of ['gladm.mock.newCac', 'gladm.mock.accessGiven', 'gladm.mock.signInLinks']) localStorage.removeItem(k);

# walk-fix-numbers
${MOCK_UNIT}            110

# offload-reports
${LOCAL_NAVAL_USER}     demo.mefg4manager
${TEMP_LANDING_PLAN_ID}    ${NONE}
${OFFLOAD_REPORT_NAME}    ${NONE}

# j71-guide: Kip's steps by id, with their MCPP phase (j71-guide.spec.ts PHASE).
&{J71_PHASE}            plan=1    orders=1    org=1    red=1    maneuver=1    coa=2    validate=2    run=2    results=2
...                     decide=4    products=5    transition=6
${J71_MOCK_ONLY}        Saves a plan and runs COA 2 through the optimizer (Gurobi); the local stack has no FOPS back end or MIP solver, and live is read-only.

*** Test Cases ***
# ==============================================================================
# print-whole-page.spec.ts (perf-availability, 4 Dec 2026)
# ==============================================================================
Capacity Availability Prints Every Row At 1440
    [Documentation]    Mock: more than 50 rows, all printed. Local and live: the site's rows (at least one), all printed.
    [Tags]    spec:print-whole-page
    Check Capacity Availability Prints Every Row    1440    900

Capacity Availability Prints Every Row At 768
    [Tags]    spec:print-whole-page
    Check Capacity Availability Prints Every Row    768    1024

Capacity Availability Prints Every Row At 390
    [Tags]    spec:print-whole-page
    Check Capacity Availability Prints Every Row    390    844

The Equipment Availability Chart Prints Every Row At 1440
    [Documentation]    Mock: 25 rows (125 day charts), all printed. Local and live: the page's rows, 5 day charts each.
    [Tags]    spec:print-whole-page
    Check Availability Chart Prints Every Row    equipment    1440    900

The Equipment Availability Chart Prints Every Row At 768
    [Tags]    spec:print-whole-page
    Check Availability Chart Prints Every Row    equipment    768    1024

The Equipment Availability Chart Prints Every Row At 390
    [Tags]    spec:print-whole-page
    Check Availability Chart Prints Every Row    equipment    390    844

The Personnel Availability Chart Prints Every Row At 1440
    [Tags]    spec:print-whole-page
    Check Availability Chart Prints Every Row    personnel    1440    900

The Personnel Availability Chart Prints Every Row At 768
    [Tags]    spec:print-whole-page
    Check Availability Chart Prints Every Row    personnel    768    1024

The Personnel Availability Chart Prints Every Row At 390
    [Tags]    spec:print-whole-page
    Check Availability Chart Prints Every Row    personnel    390    844

Fourteen Days Of Capacity Availability Fit Across A Sheet Of Paper At 1440
    [Documentation]    Every mode: the sixth row has a cell per day and its last cell ends inside the sheet.
    [Tags]    spec:print-whole-page
    Check Days Fit Across A Sheet    protected/capacity?view=availability&span=14&sub=true    14    ${False}

Ten Days Of The Equipment Chart Fit Across A Sheet Of Paper At 1440
    [Tags]    spec:print-whole-page
    Check Days Fit Across A Sheet    protected/availability/equipment/chart    10    ${True}

# ==============================================================================
# picker-outside.spec.ts (walk D7 F14, What's new -427)
# ==============================================================================
Morning Report The Tree Picker Names The Outside Unit At 1440
    [Documentation]    Mock: as 1st DSB. Local: as ${LOCAL_UNIT_USER} (below 1st DSB). Live: the account's own unit; skips
    ...                when CLR-1 is in its tree (or not on the site).
    [Tags]    spec:picker-outside
    Check Tree Picker Names The Outside Unit    1440    900

Morning Report The Tree Picker Names The Outside Unit At 768
    [Tags]    spec:picker-outside
    Check Tree Picker Names The Outside Unit    768    1024

Morning Report The Tree Picker Names The Outside Unit At 390
    [Tags]    spec:picker-outside
    Check Tree Picker Names The Outside Unit    390    844

Unit Alerts The Unit Picker Names The Outside Unit At 1440
    [Tags]    spec:picker-outside
    Check Unit Picker Names The Outside Unit    1440    900

Unit Alerts The Unit Picker Names The Outside Unit At 768
    [Tags]    spec:picker-outside
    Check Unit Picker Names The Outside Unit    768    1024

Unit Alerts The Unit Picker Names The Outside Unit At 390
    [Tags]    spec:picker-outside
    Check Unit Picker Names The Outside Unit    390    844

# ==============================================================================
# system-details.spec.ts (R325, R321)
# ==============================================================================
This Server's Name And Details Are Set In One Place As Plain Text At 1440
    [Documentation]    Mock: saved (the mock keeps it until a reload) and shown on System instances. Local: saved, shown
    ...                on System instances with the site's own UUID, then put back. Live: filled and left unsaved.
    [Tags]    spec:system-details
    Check Server Name And Details    1440

This Server's Name And Details Are Set In One Place As Plain Text At 768
    [Tags]    spec:system-details
    Check Server Name And Details    768

This Server's Name And Details Are Set In One Place As Plain Text At 390
    [Tags]    spec:system-details
    Check Server Name And Details    390

System Tools Checks The TMR Service And The Largest Sets Of Records At 1440
    [Documentation]    Mock: the mock's words. Local: the server's own result (a summary and its steps). Live: the large data
    ...                check only (a read); the TMR service check saves a test TMR, so it is not run.
    [Tags]    spec:system-details
    Check System Tools Checks    1440

System Tools Checks The TMR Service And The Largest Sets Of Records At 768
    [Tags]    spec:system-details
    Check System Tools Checks    768

System Tools Checks The TMR Service And The Largest Sets Of Records At 390
    [Tags]    spec:system-details
    Check System Tools Checks    390

# ==============================================================================
# audit-log-site-filter.spec.ts (TCPT R376)
# ==============================================================================
The Audit Log Shows One Tactical Box's Events Or This Site's Own At 1440
    [Documentation]    Mock: this site syncs with two boxes (gladm.mock.syncSites). Local and live: the site's own sync
    ...                sites (GET /activity-log/audit/sites); with none, no Site box shows, and a shared ?site=this link
    ...                shows it with This site until it is cleared.
    [Tags]    spec:audit-log-site-filter
    Check Audit Log Site Filter    1440    900

The Audit Log Shows One Tactical Box's Events Or This Site's Own At 768
    [Tags]    spec:audit-log-site-filter
    Check Audit Log Site Filter    768    1024

The Audit Log Shows One Tactical Box's Events Or This Site's Own At 390
    [Tags]    spec:audit-log-site-filter
    Check Audit Log Site Filter    390    844

# ==============================================================================
# cac-reassociation.spec.ts (TCPT R313, R457)
# ==============================================================================
A New CAC Moves Onto The Marine's Existing Account And A Lost One Is Removed At 1440
    [Documentation]    Mock: the whole move and removal (gladm.mock.newCac). Local and live: no CAC moves (see the suite's
    ...                notes): the dialog's questions are checked and it is left with Cancel.
    [Tags]    spec:cac-reassociation
    Check New CAC Moves And Lost One Is Removed    1440    900

A New CAC Moves Onto The Marine's Existing Account And A Lost One Is Removed At 768
    [Tags]    spec:cac-reassociation
    Check New CAC Moves And Lost One Is Removed    768    1024

A New CAC Moves Onto The Marine's Existing Account And A Lost One Is Removed At 390
    [Tags]    spec:cac-reassociation
    Check New CAC Moves And Lost One Is Removed    390    844

# ==============================================================================
# todd-licence-export.spec.ts (Todd's formal testing 2.3)
# ==============================================================================
Licenses Export Offers PDF And The CSV Has The Class Nomenclature And Status Today At 1440
    [Documentation]    Mock and local: the CSV is made and its heading row read. Live: the Export menu is opened and closed
    ...                (an export records itself on the server first).
    [Tags]    spec:todd-licence-export
    Check Licences Export    1440    900

Licenses Export Offers PDF And The CSV Has The Class Nomenclature And Status Today At 768
    [Tags]    spec:todd-licence-export
    Check Licences Export    768    1024

Licenses Export Offers PDF And The CSV Has The Class Nomenclature And Status Today At 390
    [Tags]    spec:todd-licence-export
    Check Licences Export    390    844

# ==============================================================================
# walk-fix-numbers.spec.ts (LAN walk 4 Dec 2026)
# ==============================================================================
Status Report Availability And The List Say The Same And A Number Opens What It Counted At 1440
    [Documentation]    Mock: unit 110 (1st DSB) and its one inactive vehicle. Local: the demo unit ${LOCAL_MY_UNIT_ID};
    ...                live: the account's unit; the numbers are read from the status report.
    [Tags]    spec:walk-fix-numbers
    Check Vehicle Numbers Agree    1440    900

Status Report Availability And The List Say The Same And A Number Opens What It Counted At 390
    [Tags]    spec:walk-fix-numbers
    Check Vehicle Numbers Agree    390    844

A Truck Out And 13 Days Late Says So And Is Not Under Available At 1440
    [Documentation]    Mock: the one truck 13 days late. Local and live: any late truck says when it left and was due
    ...                back; the Available list shows no truck out, late or inactive.
    [Tags]    spec:walk-fix-numbers
    Check Truck Out And Late    1440    900

A Truck Out And 13 Days Late Says So And Is Not Under Available At 390
    [Tags]    spec:walk-fix-numbers
    Check Truck Out And Late    390    844

A Dispatcher Opens Supply Items At 1440
    [Documentation]    Mock: the Dispatcher role seed. Local: demo.dispatcher. Live: the account's own roles.
    [Tags]    spec:walk-fix-numbers
    Check Dispatcher Opens Supply Items    1440    900

A Dispatcher Opens Supply Items At 390
    [Tags]    spec:walk-fix-numbers
    Check Dispatcher Opens Supply Items    390    844

# ==============================================================================
# offload-reports.spec.ts (CLC2S C070-C072, C081, C103-C108)
# ==============================================================================
Offload Reports At 1440
    [Documentation]    Mock: the practice landing plan. Local: a temporary copy of a landing plan (removed in the teardown).
    ...                Live: read-only, on the account's first landing plan.
    [Tags]    spec:offload-reports
    Check Offload Reports    1440    900

Offload Reports At 390
    [Tags]    spec:offload-reports
    Check Offload Reports    390    844

# ==============================================================================
# j71-guide.spec.ts (J71: plan an operation from start to finish)
# ==============================================================================
J71 Guide Walk At 1440
    [Documentation]    The guide's walk on the mock bundle, with its checks and without its pictures.
    [Tags]    spec:j71-guide    mock_only
    Require Mock Mode    ${J71_MOCK_ONLY}
    Check J71 Guide Walk    1440    900

J71 Guide Walk At 390
    [Tags]    spec:j71-guide    mock_only
    Require Mock Mode    ${J71_MOCK_ONLY}
    Check J71 Guide Walk    390    844

*** Keywords ***
# ==============================================================================
# Opening a page, live backstop, teardown
# ==============================================================================
Open Wp17 Page
    [Documentation]    Opens the browser at a size with the runtime monitors (touch below 768 unless told), blocks
    ...                ${writes} on live (only: local takes the writes), adds the mock seeds (a script, mock only) and goes
    ...                to ${path} (none: stays on the landing page). Mock roles are left out off the mock. ${local_user}: on
    ...                the local stack, sign in as this demo login instead of demo.all. Live: skips when GLADM refuses the page.
    [Arguments]    ${path}    ${width}    ${height}    ${touch}=${NONE}    ${roles}=${NONE}    ${extra_roles}=${NONE}
    ...    ${seeds}=${NONE}    ${local_user}=${NONE}    ${what}=this page    ${writes}=${WP17_WRITES}
    ...    ${reduced_motion}=${False}
    ${is_mock}=    Is Mock Mode
    IF    $touch is None
        ${touch}=    Evaluate    int($width) < 768
    END
    IF    not ${is_mock}
        ${roles}=    Set Variable    ${NONE}
        ${extra_roles}=    Set Variable    ${NONE}
    END
    ${user}=    Set Variable If    $TARGET == 'local' and not ${is_mock}    ${local_user}    ${NONE}
    # A sign-in at a narrow size cannot press the DoD notice's button (the classification banner lies over it): the
    # login's saved session is made at 1440 first.
    IF    $user is not None and int($width) < 1024
        ${have}=    Run Keyword And Return Status    File Should Exist    ${AUTH_DIR}/local_${user}.json
        IF    not ${have}
            Open E2E Desktop Browser    width=1440    height=900    local_user=${user}
            Close E2E Browser
        END
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${roles}
    ...    extra_roles=${extra_roles}    reduced_motion=${reduced_motion}    runtime_monitors=${True}    local_user=${user}
    ${is_live}=    Is Live Mode
    IF    ${is_live} and $writes is not None    Block App Writes    ${writes}
    IF    ${is_mock} and $seeds is not None    Add CDP Init Script    ${seeds}
    IF    $path is not None
        Goto E2E App    ${path}
        Skip If Live Page Denied    ${what}
    END

Wp17 Writes Should Not Have Been Tried
    [Documentation]    Live: the page tried no write (each one was stopped by the test's backstop).
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    ${all}=    Get Captured Fetch Requests
    ${tried}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if f.get('status') == -2 or f.get('error') == 'BlockedByTest']
    Should Be Empty    ${tried}    The page tried to write on the live site (stopped by the test's backstop): ${tried}

Live Stops Before
    [Documentation]    Live: what follows writes. Checks no write was tried and ends the test as passed. Mock and local carry on.
    [Arguments]    ${what}
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    Wp17 Writes Should Not Have Been Tried
    Pass Execution    Live stops before ${what} (a server write); the rest runs on the local stack and in mock mode.

Skip Live Without Role
    [Documentation]    Live: skips unless the account holds ${role}.
    [Arguments]    ${role}    ${what}
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    ${me}=    Api Call    GET    /me/access
    ${roles}=    Evaluate    ($me['body'] or {}).get('roles', []) if isinstance($me['body'], dict) else []
    Skip If    $role not in $roles    The live account does not hold ${role}, which ${what} needs.

Wp17 Teardown
    [Documentation]    Puts back what a local test changed, with the browser still signed in, then closes the browser.
    Run Keyword And Ignore Error    Put Back System Settings
    Run Keyword And Ignore Error    Remove Offload Report Of The Test
    Run Keyword And Ignore Error    Remove Temporary Landing Plan
    Close E2E Browser

Page Should Fit Exactly
    [Documentation]    noSideScroll: documentElement.scrollWidth - clientWidth is at most 0.
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - document.documentElement.clientWidth;
    Should Be True    ${over} <= 0    The page scrolls sideways by ${over}px.

Location Should Not Match
    [Arguments]    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Location Lacks    ${pattern}

Location Lacks
    [Arguments]    ${pattern}
    ${url}=    Get Location
    Should Not Match Regexp    ${url}    ${pattern}

Css Count At Least
    [Arguments]    ${css}    ${least}
    ${n}=    Get Element Count    css:${css}
    Should Be True    ${n} >= ${least}    Only ${n} of ${css} (wanted ${least} or more).
    RETURN    ${n}

Css Count Settled
    [Documentation]    The count of ${css} once it stays the same for a second (a list still filling grows).
    [Arguments]    ${css}
    ${last}=    Get Element Count    css:${css}
    FOR    ${i}    IN RANGE    20
        Sleep    1s
        ${n}=    Get Element Count    css:${css}
        IF    ${n} == ${last}    RETURN    ${n}
        ${last}=    Set Variable    ${n}
    END
    RETURN    ${last}

Shown Text Should Match
    [Documentation]    Something shown in ${scope} (CSS or element) has text matching ${pattern} (getByText(/…/)).
    [Arguments]    ${scope}    ${pattern}    ${timeout}=15s
    Scope Text Should Match    ${scope}    ${pattern}    ${timeout}

Shown Text Count
    [Documentation]    How many shown innermost elements in ${scope} have text matching ${pattern} (options left out).
    [Arguments]    ${scope}    ${pattern}
    ${n}=    Execute Javascript
    ...    const root = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : arguments[0];
    ...    const re = new RegExp(arguments[1]);
    ...    if (!root) return 0;
    ...    return [...root.querySelectorAll('*')].filter((el) => el.tagName !== 'OPTION' && el.getClientRects().length > 0 &&
    ...      ![...el.children].some((c) => re.test(c.textContent || '')) && re.test((el.textContent || '').replace(/\\s+/g, ' '))).length;
    ...    ARGUMENTS    ${scope}    ${pattern}
    RETURN    ${n}

# ==============================================================================
# print-whole-page
# ==============================================================================
Printed Rows
    [Documentation]    printedRows: the page's rows and how many the print layout shows whole (a row counts when no box
    ...                around it cuts it off), the menus (header, nav) and the CUI markings shown in print.
    Execute Javascript    window.dispatchEvent(new Event('beforeprint'));
    Execute CDP Command    Emulation.setEmulatedMedia    ${{ {'media': 'print'} }}
    ${counted}=    Execute Javascript
    ...    const selector = arguments[0];
    ...    const shown = (el) => { const box = el.getBoundingClientRect(); if (box.height < 10 || box.width < 10) { return false; }
    ...      for (let up = el.parentElement; up && up !== document.documentElement; up = up.parentElement) {
    ...        const clip = up.getBoundingClientRect();
    ...        if (getComputedStyle(up).overflowY !== 'visible' && (box.bottom > clip.bottom + 1 || box.top < clip.top - 1)) { return false; }
    ...      }
    ...      return true; };
    ...    const rows = [...document.querySelectorAll(selector)];
    ...    const count = (s) => [...document.querySelectorAll(s)].filter(shown).length;
    ...    return {rows: rows.length, printed: rows.filter(shown).length, menus: count('header[data-gladm], nav'), marking: count('[data-slot="cui-banner"]')};
    ...    ARGUMENTS    ${PRINT_ROWS}
    Execute CDP Command    Emulation.setEmulatedMedia    ${{ {'media': 'screen'} }}
    Execute Javascript    window.dispatchEvent(new Event('afterprint'));
    RETURN    ${counted}

Rows Should All Print
    [Arguments]    ${counted}
    Should Be Equal As Integers    ${counted}[printed]    ${counted}[rows]    Only ${counted}[printed] of ${counted}[rows] rows print whole.
    Should Be Equal As Integers    ${counted}[menus]    0    The menus print (${counted}[menus] shown).
    Should Be True    ${counted}[marking] > 0    The CUI marking does not print.

Wait For Page Rows
    [Documentation]    Mock: the 21st row is there. Local and live: the page's rows, once they stop growing; skips when the
    ...                site's page has none.
    [Arguments]    ${what}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Wait Until Keyword Succeeds    20s    250ms    Css Count At Least    ${PRINT_ROWS}    21
        RETURN
    END
    ${has}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    30s    500ms    Css Count At Least    ${PRINT_ROWS}    1
    Skip If    not ${has}    ${what} shows no rows on this site.
    Css Count Settled    ${PRINT_ROWS}

Check Capacity Availability Prints Every Row
    [Arguments]    ${width}    ${height}
    Open Wp17 Page    protected/capacity?view=availability&sub=true    ${width}    ${height}    touch=${False}
    ...    what=Capacity › Availability    writes=${NONE}
    Wait For Page Rows    Capacity › Availability
    ${counted}=    Printed Rows
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Should Be True    ${counted}[rows] > 50    Only ${counted}[rows] rows.
    ELSE
        Should Be True    ${counted}[rows] > 0    No rows.
    END
    Rows Should All Print    ${counted}

Check Include Sub Units
    ${box}=    Wait For Role Element    checkbox    Include sub-units    exact=${True}    timeout=20
    ${on}=    Execute Javascript    return arguments[0].checked === true || arguments[0].getAttribute('aria-checked') === 'true';
    ...    ARGUMENTS    ${box}
    IF    not ${on}    Click Role Element    checkbox    Include sub-units    exact=${True}

Hour Dots Should Be
    [Documentation]    The day charts: ${days} per row of the page (mock: ${mock_count}).
    [Arguments]    ${days}    ${mock_count}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Css Count Should Be    ${HOUR_DOTS}    ${mock_count}    timeout=20s
    ELSE
        Wait Until Keyword Succeeds    20s    500ms    Hour Dots Per Row    ${days}
    END

Hour Dots Per Row
    [Arguments]    ${days}
    ${rows}=    Get Element Count    css:${PRINT_ROWS}
    ${dots}=    Get Element Count    css:${HOUR_DOTS}
    Should Be True    ${rows} > 0 and ${dots} == ${rows} * ${days}    ${dots} day charts for ${rows} rows (wanted ${days} a row).

Check Availability Chart Prints Every Row
    [Arguments]    ${kind}    ${width}    ${height}
    Open Wp17 Page    protected/availability/${kind}/chart    ${width}    ${height}    touch=${False}
    ...    what=the ${kind} availability chart    writes=${NONE}
    Check Include Sub Units
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${has}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    30s    500ms    Css Count At Least    ${HOUR_DOTS}    1
        Skip If    not ${has}    The ${kind} availability chart shows no rows on this site.
        Css Count Settled    ${HOUR_DOTS}
    END
    Hour Dots Should Be    5    125
    ${counted}=    Printed Rows
    IF    ${is_mock}
        Should Be Equal As Integers    ${counted}[rows]    25
    ELSE
        Should Be True    ${counted}[rows] > 0    No rows.
    END
    Rows Should All Print    ${counted}

Check Days Fit Across A Sheet
    [Arguments]    ${path}    ${days}    ${chart}
    Open Wp17 Page    ${path}    1440    900    touch=${False}    writes=${NONE}
    ${is_mock}=    Is Mock Mode
    IF    ${chart}
        Check Include Sub Units
        Click Element    xpath=(//main//*[normalize-space(text())='5 days'])[1]
        Click Role Element    option    10 days    exact=${True}
        IF    not ${is_mock}
            ${has}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    30s    500ms    Css Count At Least    ${HOUR_DOTS}    1
            Skip If    not ${has}    The equipment availability chart shows no rows on this site.
            Css Count Settled    ${HOUR_DOTS}
        END
        Hour Dots Should Be    10    250
    END
    Wait For Page Rows    the page
    ${rows}=    Get Element Count    css:${PRINT_ROWS}
    Skip If    ${rows} < 6    The page has ${rows} rows on this site; the check measures the sixth.
    Execute Javascript    window.dispatchEvent(new Event('beforeprint'));
    Execute CDP Command    Emulation.setEmulatedMedia    ${{ {'media': 'print'} }}
    Set Viewport Size    ${SHEET}    760
    ${cells}=    Execute Javascript    return document.querySelectorAll(arguments[0])[5].querySelectorAll('td').length;
    ...    ARGUMENTS    ${PRINT_ROWS}
    Should Be True    ${cells} >= ${days}    The sixth row has ${cells} cells for ${days} days.
    Wait Until Keyword Succeeds    15s    250ms    Last Cell Ends Inside The Sheet

Last Cell Ends Inside The Sheet
    ${right}=    Execute Javascript
    ...    const tds = document.querySelectorAll(arguments[0])[5].querySelectorAll('td');
    ...    return Math.round(tds[tds.length - 1].getBoundingClientRect().right);
    ...    ARGUMENTS    ${PRINT_ROWS}
    Should Be True    ${right} <= ${SHEET}    The last day ends at ${right}px, past the ${SHEET}px sheet.

# ==============================================================================
# picker-outside
# ==============================================================================
Outside Unit Should Be Named
    [Documentation]    Mock: "CLR-1 is not your unit or a unit below it." Local: the site's name for CLR-1 in the same words.
    ...                Live: skips when nothing says so (CLR-1 is in the account's tree, or not on the site).
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    IF    ${is_mock}
        Wait Until Keyword Succeeds    15s    250ms    Exact Text Count Should Be Shown    ${OUTSIDE}
    ELSE
        ${said}=    Run Keyword And Return Status    Shown Text Should Match    body    ^\\S.* is not your unit or a unit below it\\.$
        IF    ${is_live} and not ${said}
            Skip    The live account's Unit box does not call CLR-1 outside (it is in the account's tree, or not on the site).
        END
        Should Be True    ${said}    The Unit box does not say CLR-1 is outside the login's unit and the units below it.
    END

Exact Text Count Should Be Shown
    [Arguments]    ${text}
    ${re}=    Evaluate    '^' + re.escape($text) + '$'    modules=re
    ${n}=    Shown Text Count    body    ${re}
    Should Be True    ${n} > 0    "${text}" is not shown.

Check Tree Picker Names The Outside Unit
    [Arguments]    ${width}    ${height}
    Open Wp17 Page    protected/morning-report    ${width}    ${height}    touch=${False}    local_user=${LOCAL_UNIT_USER}
    ...    what=Morning report    writes=${NONE}
    Wait Until Element Is Visible    css:[aria-label="Totals"]    timeout=20s
    # Phones: the report's filters fold into one bar.
    ${folded}=    Count Role Elements    button    /^Filters: /
    IF    ${folded} > 0    Click Role Element    button    /^Filters: /
    ${box}=    Wait For Role Element    combobox    Unit    exact=${True}
    Click Element    ${box}
    Fill Role Element    combobox    Unit    CLR-1    exact=${True}
    Outside Unit Should Be Named
    Page Should Fit Exactly
    Fill Role Element    combobox    Unit    ZZZ nowhere    exact=${True}
    Shown Text Should Match    body    ^No unit matches “ZZZ nowhere”\\. Check the name or UIC\\.

Check Unit Picker Names The Outside Unit
    [Arguments]    ${width}    ${height}
    Open Wp17 Page    protected/alerts    ${width}    ${height}    touch=${False}    local_user=${LOCAL_UNIT_USER}
    ...    what=Unit alerts    writes=${NONE}
    ${box}=    Wait For Role Element    combobox    Unit    exact=${True}    timeout=20
    # The box takes the login's own unit once the units load; cleared before that, "CLR-1" landed after the name.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Field Value Should Be    ${box}    1st Distribution Support Battalion    timeout=20s
    ELSE
        Field Value Should Match    ${box}    \\S    timeout=20s
    END
    Fill Role Element    combobox    Unit    CLR-1    exact=${True}
    Outside Unit Should Be Named
    Page Should Fit Exactly

# ==============================================================================
# system-details
# ==============================================================================
Open System Details Page
    [Arguments]    ${width}    ${path}    ${what}
    ${height}=    Set Variable If    ${width} == 390    844    900
    Open Wp17 Page    ${NONE}    ${width}    ${height}    touch=${False}    roles=${SSP_ROLES}    seeds=${SIMPLIFIED_SEED}
    ...    reduced_motion=${True}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Add CDP Init Script    ${SIMPLIFIED_SITE_JS}
    Skip Live Without Role    SystemSupportPersonnel    ${what}
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${what}

Remember System Settings
    [Documentation]    Local: the system settings as they are, for Put Back System Settings.
    ${now}=    Api Call    GET    /system/settings
    Should Be Equal As Integers    ${now}[status]    200    GET /system/settings answered ${now}[status]: ${now}[body]
    Set Test Variable    ${SETTINGS_TO_PUT_BACK}    ${now}[body]
    RETURN    ${now}[body]

Put Back System Settings
    [Documentation]    Local: the system settings as they were (PUT /system/settings, the fields the page saves).
    ${was}=    Get Variable Value    ${SETTINGS_TO_PUT_BACK}    ${NONE}
    IF    $was is None    RETURN
    ${body}=    Evaluate
    ...    dict({'versionName': $was.get('versionName') or '', 'systemDescription': ($was.get('systemDescription') or '').strip(), 'systemLocation': ($was.get('systemLocation') or '').strip(), 'blackThreshold': $was.get('blackThreshold'), 'redThreshold': $was.get('redThreshold'), 'yellowThreshold': $was.get('yellowThreshold'), 'greenThreshold': 100}, **({'systemTypeId': $was['systemTypeId']} if $was.get('systemTypeId') is not None else {}), **dict((k, (w.get(k) or '').strip()) for w, keys in [($was, $HELP_DESK_KEYS)] for k in keys))
    ${put}=    Api Call    PUT    /system/settings    ${body}
    IF    $put['status'] >= 300
        Log    Could not put the system settings back (${put}[status]): ${put}[body]. Set them in Admin › System › System settings: ${was}    WARN
        RETURN
    END
    Set Test Variable    ${SETTINGS_TO_PUT_BACK}    ${NONE}

This System Row
    ${row}=    Execute Javascript
    ...    return [...document.querySelectorAll('main tr, main [role="row"]')].find((r) => (r.textContent || '').includes('This system')) || null;
    Should Not Be Equal    ${row}    ${None}    System instances has no "This system" row yet.
    RETURN    ${row}

Check Server Name And Details
    [Arguments]    ${width}
    Open System Details Page    ${width}    protected/admin/system/settings    System settings
    ${is_mock}=    Is Mock Mode
    ${was}=    Set Variable    ${NONE}
    IF    $TARGET == 'local' and not ${is_mock}
        ${was}=    Remember System Settings
    END
    ${server}=    Wait For Role Element    region    Server    exact=${True}    within=main    timeout=20
    Fill Role Element    textbox    System name    ${XSS_NAME}    exact=${True}    within=${server}
    Fill Role Element    textbox    Description    Practice server.\nReset every Friday.    exact=${True}    within=${server}
    Fill Role Element    textbox    Location    Camp Lejeune    exact=${True}    within=${server}
    ${type}=    Wait For Role Element    combobox    System type    exact=${True}    within=${server}
    Select From List By Value    ${type}    99
    Page Should Fit Exactly
    Live Stops Before    Save (System settings are site-wide)
    Click Role Element    button    Save    exact=${True}
    Shown Text Should Match    body    ^System settings saved\\.$
    Dismiss Sonner Notifications
    # Within the app (the mock keeps the edit only until the page reloads).
    Click Role Element    link    System instances    exact=${True}    within=main
    ${listed}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    20s    500ms    This System Row
    IF    not ${listed} and not ${is_mock}
        Skip    System instances on this site does not list the server itself ("This system"); the settings are put back.
    END
    ${row}=    This System Row
    ${text}=    Get Text    ${row}
    Should Contain    ${text}    ${XSS_NAME}
    Should Contain    ${text}    Camp Lejeune
    Should Contain    ${text}    TCPT
    ${uuid}=    Set Variable If    ${is_mock}    ${MOCK_SYSTEM_UUID}    ${{ ($was or {}).get('systemUuid') or '' }}
    IF    $uuid    Should Contain    ${text}    ${uuid}
    ${images}=    Execute Javascript    return arguments[0].querySelectorAll('img').length;    ARGUMENTS    ${row}
    Should Be Equal As Integers    ${images}    0    The System name became markup (an image) on System instances.
    ${title}=    Get Title
    Should Not Contain    ${title}    broken
    Page Should Fit Exactly
    IF    not ${is_mock}    Put Back System Settings

Tool Result Should Show
    [Documentation]    The result region of ${title}: mock, ${words} on screen; local and live, the server's summary and steps
    ...                (whatever they say), on screen.
    [Arguments]    ${title}    ${words}
    ${result}=    Wait For Role Element    region    ${title}    exact=${True}    timeout=60
    ${steps}=    Wait For Role Element    list    Steps    exact=${True}    within=${result}    timeout=60
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Wait Until Keyword Succeeds    10s    250ms    Words In View    ${result}    ${words}
    ELSE
        # The summary sits above the steps: the result's top part has come into view by itself.
        Wait Until Keyword Succeeds    10s    250ms    Element Should Be In Viewport    ${steps}    ${title}'s steps    full=${False}
    END

Words In View
    [Arguments]    ${scope}    ${words}
    ${in}=    Execute Javascript
    ...    const hit = [...arguments[0].querySelectorAll('*')].find((el) => (el.textContent || '').trim() === arguments[1] && el.children.length === 0);
    ...    if (!hit) { return false; }
    ...    const r = hit.getBoundingClientRect();
    ...    return r.bottom > 0 && r.right > 0 && r.top < innerHeight && r.left < innerWidth;
    ...    ARGUMENTS    ${scope}    ${words}
    Should Be True    ${in}    "${words}" is not on screen.

Check System Tools Checks
    [Arguments]    ${width}
    Open System Details Page    ${width}    protected/admin/system/systemTools    System tools
    ${is_live}=    Is Live Mode
    IF    not ${is_live}
        Click Role Element    button    Run the TMR service check    exact=${True}
        Tool Result Should Show    TMR service check    The TMR service works.
        Page Should Fit Exactly
    ELSE
        Log    Live: the TMR service check saves and changes a test TMR, so it is not run.
    END
    Click Role Element    button    Run the large data check    exact=${True}
    Tool Result Should Show    Large data check    Slow to read: Position history.
    Page Should Fit Exactly
    Wp17 Writes Should Not Have Been Tried

# ==============================================================================
# audit-log-site-filter
# ==============================================================================
Log Sites
    ${texts}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-slot="log-site"]')].map((e) => (e.textContent || '').trim());
    RETURN    ${texts}

Log Sites Should All Be
    [Arguments]    ${name}
    ${texts}=    Log Sites
    Should Not Be Empty    ${texts}    No event shows its site.
    FOR    ${t}    IN    @{texts}
        Should Be Equal    ${t}    ${name}
    END

No Log Site Should Be
    [Arguments]    ${name}
    ${texts}=    Log Sites
    Should Not Contain    ${texts}    ${name}

Site Box Fits And Toolbar Is Clean
    [Arguments]    ${width}
    ${site}=    Wait For Role Element    combobox    Site    exact=${True}
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${site}
    Element Should End Inside Width    ${site}    ${width}    The Site box
    Settle Animations
    Run Accessibility Audit    include_selector=[data-slot="logs-toolbar"]

Pick Site
    [Arguments]    ${typed}    ${option}
    ${site}=    Wait For Role Element    combobox    Site    exact=${True}    timeout=20
    Click Element    ${site}
    Fill Role Element    combobox    Site    ${typed}    exact=${True}
    Click Role Element    option    ${option}

Clear Site Box
    Fill Role Element    combobox    Site    ${EMPTY}    exact=${True}
    Location Should Not Match    [?&]site=

Check Audit Log Site Filter
    [Arguments]    ${width}    ${height}
    Open Wp17 Page    ${NONE}    ${width}    ${height}    extra_roles=${SSP_EXTRA}
    ...    seeds=localStorage.setItem('gladm.mock.syncSites', '1');
    Skip Live Without Role    SystemSupportPersonnel    the Audit Log
    Goto E2E App    protected/admin/user/auditLog
    Skip If Live Page Denied    the Audit Log
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Verify Role Element Visible    combobox    Site    exact=${True}    timeout=20
        # Pick the box from the type-ahead.
        Pick Site    camp    /Camp Box \\(T07\\)/
        Wait For Url Pattern    site=${BOX_ID}
        ${site}=    Wait For Role Element    combobox    Site    exact=${True}
        Field Value Should Be    ${site}    ${BOX_NAME}
        Shown Text Should Match    main    Changed the roles of demo\\.dispatcher
        # Only what the box sent: every event names it as its site.
        Wait Until Keyword Succeeds    15s    250ms    Log Sites Should All Be    ${BOX_NAME}
        Site Box Fits And Toolbar Is Clean    ${width}
        # This site only: the box's events drop out.
        Clear Site Box
        Pick Site    ${EMPTY}    /This site/
        Wait For Url Pattern    site=this
        Wait Until Element Is Visible    css:[data-slot="log-site"]    timeout=15s
        Wait Until Keyword Succeeds    15s    250ms    No Log Site Should Be    ${BOX_NAME}
        # Cleared: every site again.
        Clear Site Box
        Wait Until Keyword Succeeds    15s    250ms    Log Site Shown    ${BOX_NAME}
    ELSE
        Check Own Sites Filter    ${width}
    END
    Wp17 Writes Should Not Have Been Tried

Log Site Shown
    [Arguments]    ${name}
    ${texts}=    Log Sites
    Should Contain    ${texts}    ${name}

Check Own Sites Filter
    [Documentation]    Local and live: the site's own sync sites. With one or more, the first is picked as the mock's box is;
    ...                with none (sync off), no Site box shows, and a shared ?site=this link shows it until it is cleared.
    [Arguments]    ${width}
    ${list}=    Api Call    GET    /activity-log/audit/sites
    Should Be Equal As Integers    ${list}[status]    200    GET /activity-log/audit/sites answered ${list}[status]: ${list}[body]
    ${sites}=    Evaluate    ($list['body'] or {}).get('sites') or [] if isinstance($list['body'], dict) else []
    IF    $sites
        ${name}=    Set Variable    ${sites}[0][name]
        ${re}=    Evaluate    re.escape($name)    modules=re
        Pick Site    ${name}    /^${re}/
        ${id}=    Evaluate    re.escape(str($sites[0]['id']))    modules=re
        Wait For Url Pattern    site=${id}
        ${site}=    Wait For Role Element    combobox    Site    exact=${True}
        Field Value Should Be    ${site}    ${name}
        Sleep    2s
        ${texts}=    Log Sites
        IF    $texts
            Log Sites Should All Be    ${name}
        ELSE
            Log    ${name} has no events in the Audit Log: the rows are not checked.    WARN
        END
        Site Box Fits And Toolbar Is Clean    ${width}
        Clear Site Box
        Pick Site    ${EMPTY}    /This site/
        Wait For Url Pattern    site=this
        Sleep    2s
        No Log Site Should Be    ${name}
        Clear Site Box
    ELSE
        Wait Until Element Is Visible    css:[data-slot="logs-toolbar"]    timeout=20s
        Role Count Should Be    combobox    Site    0    main
        Log    This site syncs with no other site: the Site box shows only from a shared ?site=this link.
        Goto E2E App    protected/admin/user/auditLog?site=this
        ${site}=    Wait For Role Element    combobox    Site    exact=${True}    timeout=20
        Field Value Should Be    ${site}    This site
        Site Box Fits And Toolbar Is Clean    ${width}
        Clear Site Box
        Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    combobox    Site    0    main
    END

# ==============================================================================
# cac-reassociation
# ==============================================================================
Cac Axe Dialog
    Settle Animations
    Run Accessibility Audit    include_selector=[role="dialog"]

Check New CAC Moves And Lost One Is Removed
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Wp17 Page    ${NONE}    ${width}    ${height}    touch=${False}    extra_roles=${SSP_EXTRA}
    Skip Live Without Role    SystemSupportPersonnel    Admin › Users
    IF    ${is_mock}
        Goto E2E App    protected/admin/users
        Execute Javascript
        ...    localStorage.setItem('gladm.mock.extraRoles', JSON.stringify(['SystemSupportPersonnel']));
        ...    localStorage.setItem('gladm.mock.newCac', '1');
        ...    localStorage.removeItem('gladm.mock.accessGiven'); localStorage.removeItem('gladm.mock.signInLinks');
        Check Mock CAC Move    ${width}
        Execute Javascript    ${CAC_RESET_JS}
    ELSE
        Check CAC Dialog Without A Move    ${width}
    END

Check Mock CAC Move
    [Arguments]    ${width}
    # 1. The new card waits for access; the row offers "New CAC for an existing account".
    Goto E2E App    protected/admin/users?state=waiting
    ${waiting}=    Set Variable    css:[data-testid="waiting-for-access"]
    Wait Until Element Is Visible    ${waiting}    timeout=20s
    Shown Text Should Match    [data-testid="waiting-for-access"]    Steven Katzman
    Verify Role Element Visible    button    New CAC for an existing account    exact=${True}    within=[data-testid="waiting-for-access"]
    Page Should Fit Exactly
    Click Role Element    button    New CAC for an existing account    exact=${True}    within=[data-testid="waiting-for-access"]
    # 2. Pick the existing account by name, confirm the identity check, move.
    ${dialog}=    Wait For Role Element    dialog    New CAC for an existing account    exact=${True}
    Click Role Element    button    Move the CAC    exact=${True}    within=${dialog}
    ${alert}=    Wait For Role Element    alert    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Text Should Be    ${alert}    Pick their existing account.
    Fill Role Element    combobox    /Their existing account/    dispatcher    within=${dialog}
    Click Role Element    option    /demo\\.dispatcher/
    Click Role Element    checkbox    /I checked who they are/    within=${dialog}
    Cac Axe Dialog
    Page Should Fit Exactly
    Click Role Element    button    Move the CAC    exact=${True}    within=${dialog}
    ${status}=    Wait For Role Element    status    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Contain    ${status}    demo.dispatcher signs in with the new CAC from now on.
    Click Element    xpath=//*[@role='dialog']//*[normalize-space(text())='Close']
    # The empty account leaves the list.
    Shown Text Should Match    main    No one is waiting for access
    # 3. The account's box shows the new card, with Remove… for when it is lost.
    Goto E2E App    protected/admin/users/11
    Click Role Element    button    Account of demo.dispatcher    exact=${True}    timeout=20
    ${section}=    Set Variable    css:[data-testid="cac-sign-in"]
    Wait Until Element Is Visible    ${section}    timeout=15s
    Wait Until Keyword Succeeds    10s    250ms    Element Should Contain    ${section}    NEW.CAC.1234567890
    Page Should Fit Exactly
    Click Role Element    button    Remove…    exact=${True}    within=[data-testid="cac-sign-in"]
    ${confirm}=    Wait For Role Element    dialog    Remove this CAC from demo.dispatcher?    exact=${True}
    Cac Axe Dialog
    Click Role Element    button    Remove the CAC    exact=${True}    within=${confirm}
    ${done}=    Wait For Role Element    status    within=${confirm}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Contain    ${done}    That CAC no longer signs in as demo.dispatcher.
    Click Role Element    button    Close    exact=${True}    within=${confirm}
    Wait Until Keyword Succeeds    10s    250ms    Css Count Is    [data-testid="cac-sign-in"]    0

Check CAC Dialog Without A Move
    [Documentation]    Local and live: the first person waiting for access (when anyone is) gets the dialog's questions
    ...                checked, and the dialog is left with Cancel (no CAC moves: see the suite's notes). Local also reads
    ...                that demo.dispatcher has no CAC sign-in (its account box then has no CAC sign-in part).
    [Arguments]    ${width}
    Goto E2E App    protected/admin/users?state=waiting
    Skip If Live Page Denied    Admin › Users
    Wait Until Keyword Succeeds    20s    500ms    Waiting List Or Empty
    ${count}=    Get Element Count    css:[data-testid="waiting-for-access"]
    IF    ${count} == 0
        Shown Text Should Match    main    No one is waiting for access
        Log    No one is waiting for access on this site, so New CAC for an existing account cannot be opened.    WARN
    ELSE
        Verify Role Element Visible    button    New CAC for an existing account    exact=${True}    within=[data-testid="waiting-for-access"]
        Page Should Fit Exactly
        Click Role Element    button    New CAC for an existing account    exact=${True}    within=[data-testid="waiting-for-access"]
        ${dialog}=    Wait For Role Element    dialog    New CAC for an existing account    exact=${True}
        # Asked first: whose account, then the identity check (both answered in the page: nothing is sent).
        Click Role Element    button    Move the CAC    exact=${True}    within=${dialog}
        ${alert}=    Wait For Role Element    alert    within=${dialog}
        Wait Until Keyword Succeeds    10s    250ms    Element Text Should Be    ${alert}    Pick their existing account.
        Fill Role Element    combobox    /Their existing account/    dispatcher    within=${dialog}
        ${picked}=    Run Keyword And Return Status    Click Role Element    option    /dispatcher/    timeout=10
        IF    ${picked}
            Click Role Element    button    Move the CAC    exact=${True}    within=${dialog}
            Wait Until Keyword Succeeds    10s    250ms    Element Text Should Be    ${alert}    First check who they are, then tick the box.
        ELSE
            Log    No account matches "dispatcher" on this site: the account is not picked.    WARN
        END
        Click Role Element    checkbox    /I checked who they are/    within=${dialog}
        Cac Axe Dialog
        Page Should Fit Exactly
        Click Role Element    button    Cancel    exact=${True}    within=${dialog}
        Verify Role Element Hidden    dialog    New CAC for an existing account    exact=${True}
    END
    ${moves}=    Get Captured Fetch Requests    sign-in-links/
    ${posts}=    Evaluate    [f for f in $moves if f.get('method', 'GET') != 'GET']
    Should Be Empty    ${posts}    A CAC move or removal was sent: ${posts}
    IF    $TARGET == 'local'
        ${links}=    Api Call    GET    /admin/accounts/demo.dispatcher/sign-in-links
        Should Be Equal As Integers    ${links}[status]    200    Reading demo.dispatcher's sign-in links answered ${links}[status]: ${links}[body]
        ${cards}=    Evaluate    ($links['body'] or {}).get('links') or []
        Should Be Empty    ${cards}    demo.dispatcher signs in with a CAC on the local stack: ${cards}
    END
    Wp17 Writes Should Not Have Been Tried

Waiting List Or Empty
    ${n}=    Execute Javascript
    ...    return document.querySelector('[data-testid="waiting-for-access"]') ? 1 : (/No one is waiting for access/.test(document.querySelector('main') ? document.querySelector('main').innerText : '') ? 0 : -1);
    Should Be True    ${n} >= 0    Admin › Users › Waiting for access has not loaded yet.

# ==============================================================================
# todd-licence-export
# ==============================================================================
Check Licences Export
    [Arguments]    ${width}    ${height}
    Open Wp17 Page    protected/records/licences    ${width}    ${height}    what=Personnel › Records › Licenses
    Click Role Element    button    Export    exact=${True}    within=main    timeout=20
    Verify Role Element Visible    menuitem    PDF (.pdf)    exact=${True}
    Verify Role Element Visible    menuitem    Excel workbook (.xlsx)    exact=${True}
    ${is_live}=    Is Live Mode
    IF    ${is_live}
        Verify Role Element Visible    menuitem    CSV file (.csv)    exact=${True}
        Press Keys    None    ESCAPE
        Live Stops Before    the CSV export (it records the export on the server first)
    END
    Capture Next Download
    Click Role Element    menuitem    CSV file (.csv)    exact=${True}
    ${file}=    Get Captured Download
    Should Match Regexp    ${file}[name]    \\.csv$
    ${lines}=    Evaluate
    ...    base64.b64decode($file['base64']).decode('utf-8').lstrip('\\ufeff').split('\\r\\n')    modules=base64
    ${header}=    Evaluate    next((l for l in $lines if l.startswith('Last Name,')), '')
    FOR    ${h}    IN    License Class    Nomenclature    License Status    Status Today    Issue Date    Issuing Authority
        Should Contain    ${header}    ${h}    The CSV's heading row has no ${h}: ${header}
    END

# ==============================================================================
# walk-fix-numbers
# ==============================================================================
Listed
    [Documentation]    "1–25 of 61": how many the list holds.
    ${n}=    Execute Javascript
    ...    const el = [...document.querySelectorAll('main *')].find((e) => e.getClientRects().length > 0 && /^1–\\d+ of \\d+/.test((e.innerText || '').trim()));
    ...    if (!el) { return null; }
    ...    return Number(/of (\\d+)/.exec(el.innerText)[1]);
    Should Not Be Equal    ${n}    ${None}    The list shows no "1–n of m" yet.
    RETURN    ${n}

Listed Should Be
    [Arguments]    ${expected}    ${timeout}=20s
    Wait Until Keyword Succeeds    ${timeout}    500ms    Listed Is    ${expected}

Listed Is
    [Arguments]    ${expected}
    ${n}=    Listed
    Should Be Equal As Integers    ${n}    ${expected}

Walk Unit
    [Documentation]    The unit the numbers are of: mock 110 (1st DSB), local the demo unit; live none (the report opens on
    ...                the account's own unit). Returns the query (unit=…) or an empty string.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    unit=${MOCK_UNIT}
    IF    $TARGET == 'local'    RETURN    unit=${LOCAL_MY_UNIT_ID}
    RETURN    ${EMPTY}

Check Vehicle Numbers Agree
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${unit}=    Walk Unit
    Open Wp17 Page    protected/reports/equipment-status?${unit}    ${width}    ${height}    touch=${False}
    ...    what=the equipment status report    writes=${NONE}
    ${chart}=    Set Variable    css:[data-testid="equipment-status-chart"]
    Wait Until Keyword Succeeds    20s    500ms    Element Should Contain    ${chart}    vehicles not deadlined
    ${words}=    Get Text    ${chart}
    ${on_hand}=    Evaluate    int(re.search(r'of (\\d+) vehicles', $words).group(1))    modules=re
    ${available}=    Evaluate    int(re.search(r'Available\\s*(\\d+)', $words).group(1))    modules=re
    Skip If    ${on_hand} == 0 and not ${is_mock}    The unit has no vehicles on hand on this site.
    ${counted}=    Get Text    css:[data-testid="equipment-status-counted"]
    ${inactive}=    Evaluate    int(m.group(1)) if (m := re.search(r'(\\d+) inactive vehicles?', $counted)) else 0    modules=re
    IF    ${is_mock}    Should Be Equal As Integers    ${inactive}    1
    # The unit the report is of (live: the account's own), for the list below: from the report's own links.
    ${unit_id}=    Execute Javascript
    ...    const a = [...document.querySelectorAll('main a[href*="records/equipment?"]')][0];
    ...    return a ? new URL(a.href).searchParams.get('unit') : null;
    IF    ${inactive} > 0
        Click Role Element    link    /^Show (it|them)$/    within=[data-testid="equipment-status-counted"]
        Wait Until Keyword Succeeds    20s    500ms    Element Should Contain    css:[data-testid="equipment-counted"]
        ...    inactive: the ones the report counted.
        Listed Should Be    ${inactive}
    ELSE
        Log    The unit has no inactive vehicle: "Show it" is not checked.    WARN
    END

    Goto E2E App    protected/reports/equipment-availability?${unit}
    Wait Until Keyword Succeeds    20s    500ms    Exact Text Count Should Be Shown    ${available} of ${on_hand} vehicles
    IF    ${inactive} > 0
        Shown Text Should Match    main    \\d+ inactive vehicles? (is|are) not on hand
    END

    IF    $unit_id is None
        Log    The report links to no list (no unit to open), so the list's numbers are not checked.    WARN
        RETURN
    END
    ${name}=    Set Variable If    ${is_mock}    1st+DSB    ${EMPTY}
    Goto E2E App    protected/records/equipment?unit=${unit_id}&unitName=${name}&counted=onHand
    Wait Until Element Is Visible    css:[data-testid="equipment-counted"]    timeout=20s
    Listed Should Be    ${on_hand}
    # Every vehicle again: the inactive one too.
    Click Role Element    button    Show every vehicle    exact=${True}
    IF    ${is_mock}
        Listed Should Be    ${on_hand + 1}
    ELSE
        ${every}=    Evaluate    ${on_hand} + ${inactive}
        Wait Until Keyword Succeeds    20s    500ms    Listed At Least    ${every}
    END
    Page Should Fit Exactly

Listed At Least
    [Arguments]    ${least}
    ${n}=    Listed
    Should Be True    ${n} >= ${least}    The list holds ${n} (wanted ${least} or more).

Check Truck Out And Late
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${unit}=    Walk Unit
    ${phone}=    Evaluate    int($width) < 640
    ${role}=    Set Variable If    ${phone}    listitem    row
    Open Wp17 Page    protected/records/equipment?${unit}&state=mission    ${width}    ${height}    touch=${False}
    ...    what=Equipment    writes=${NONE}
    IF    ${is_mock}
        Wait Until Keyword Succeeds    20s    500ms    Late Rows Should Number    ${role}    Out, 13 days late    1
        ${late}=    Late Rows    ${role}    Out, 13 days late
        Should Match Regexp    ${late}[0]    Out since .*, due back
    ELSE
        Wait Until Keyword Succeeds    20s    500ms    Equipment List Loaded
        ${late}=    Late Rows    ${role}    days? late
        IF    $late
            FOR    ${text}    IN    @{late}
                Should Match Regexp    ${text}    Out since .*, due back    A late truck does not say when it left and was due back: ${text}
            END
        ELSE
            Log    No truck of the unit is out and late on this site: the late row is not checked.    WARN
        END
    END
    Goto E2E App    protected/records/equipment?${unit}&state=ready
    Wait Until Keyword Succeeds    20s    500ms    Equipment List Loaded
    ${out}=    Shown Text Count    main    Out on the road|days late|Inactive
    Should Be Equal As Integers    ${out}    0    The Available list shows a truck out, late or inactive.

Late Rows
    [Documentation]    The texts of the list's rows (table rows, or the phone's list items) matching ${pattern}.
    [Arguments]    ${role}    ${pattern}
    ${sel}=    Set Variable If    $role == 'row'    main tr, main [role="row"]    main li
    ${texts}=    Execute Javascript
    ...    const re = new RegExp(arguments[1]);
    ...    return [...document.querySelectorAll(arguments[0])].filter((r) => r.getClientRects().length > 0).map((r) => (r.innerText || '').replace(/\\s+/g, ' ').trim()).filter((t) => re.test(t));
    ...    ARGUMENTS    ${sel}    ${pattern}
    RETURN    ${texts}

Late Rows Should Number
    [Arguments]    ${role}    ${pattern}    ${count}
    ${texts}=    Late Rows    ${role}    ${pattern}
    Length Should Be    ${texts}    ${count}

Equipment List Loaded
    ${state}=    Execute Javascript
    ...    const m = document.querySelector('main'); if (!m || m.querySelector('[aria-busy="true"]')) { return ''; }
    ...    if ([...m.querySelectorAll('*')].some((e) => /^1–\\d+ of \\d+/.test((e.innerText || '').trim()))) { return 'list'; }
    ...    if (m.querySelector('[data-slot="empty-state"]')) { return 'empty'; }
    ...    return '';
    Should Not Be Empty    ${state}    The equipment list is still loading.

Check Dispatcher Opens Supply Items
    [Arguments]    ${width}    ${height}
    Open Wp17 Page    protected/logstat/supply-items    ${width}    ${height}    touch=${False}
    ...    roles=["GENERALUSER", "DISPATCHER"]    local_user=demo.dispatcher    what=Supply items    writes=${NONE}
    Wait Until Element Is Visible    css:[data-testid="supply-items"]    timeout=20s
    ${denied}=    Shown Text Count    body    not available to you
    Should Be Equal As Integers    ${denied}    0

# ==============================================================================
# offload-reports
# ==============================================================================
Create Temporary Landing Plan
    [Documentation]    Local: copies the first landing plan the login can see (the practice one first: its serials, force,
    ...                weather and H-hour) into a new plan named as a test. Its id goes in ${TEMP_LANDING_PLAN_ID}, which the
    ...                teardown removes (soft delete). Returns the new plan.
    ${list}=    Api Call    GET    /naval/landing-plans?includeSubunits=true&deleted=false
    Should Be Equal As Integers    ${list}[status]    200    Could not list landing plans: ${list}[body]
    ${plans}=    Set Variable    ${list}[body][plans]
    Skip If    not $plans    ${LOCAL_NAVAL_USER} sees no landing plan: load the arg-meu-workup test scenario (Admin › System › Test data).
    ${source_id}=    Evaluate    next((p['id'] for p in $plans if p.get('practice')), $plans[0]['id'])
    ${source}=    Api Call    GET    /naval/landing-plans/${source_id}
    Should Be Equal As Integers    ${source}[status]    200    Could not read landing plan ${source_id}: ${source}[body]
    Skip If    not ($source['body'].get('serials') or [])    Landing plan ${source_id} has no serials to report on.
    ${stamp}=    Get Time    format=%Y-%m-%d %H:%M:%S
    ${body}=    Evaluate    {'name': 'E2E test ' + $stamp + ', delete me', 'note': 'Temporary plan made by the taf-gladm offload reports e2e test; it removes the plan when it ends.', 'argId': $source['body'].get('argId'), 'landingTime': $source['body'].get('landingTime'), 'serials': $source['body'].get('serials') or [], 'force': $source['body'].get('force'), 'weather': $source['body'].get('weather'), 'practice': False}
    ${made}=    Api Call    POST    /naval/landing-plans    ${body}
    Should Be True    ${made}[status] in (200, 201)    Could not make the temporary landing plan: ${made}[status] ${made}[body]
    Set Test Variable    ${TEMP_LANDING_PLAN_ID}    ${made}[body][id]
    Log    Made temporary landing plan ${made}[body][id] ("${made}[body][name]") from plan ${source_id}.
    RETURN    ${made}[body]

Remove Temporary Landing Plan
    [Documentation]    Teardown: removes the test's temporary landing plan (soft delete with a reason; its wave plans go with it).
    ${id}=    Get Variable Value    ${TEMP_LANDING_PLAN_ID}    ${NONE}
    IF    $id is None    RETURN
    ${status}    ${result}=    Run Keyword And Ignore Error    Api Call    DELETE    /naval/landing-plans/${id}?reason=E2E%20test%20cleanup
    IF    $status == 'PASS' and $result['status'] in (200, 204)
        Log    Removed temporary landing plan ${id}.
        Set Test Variable    ${TEMP_LANDING_PLAN_ID}    ${NONE}
    ELSE
        Log    Could not remove temporary landing plan ${id} (${result}); remove it in Transport › Amphibious › landing plans.    WARN
    END

Remove Offload Report Of The Test
    [Documentation]    Teardown (local): deletes the report the test saved under the login's name, found by its name.
    ${name}=    Get Variable Value    ${OFFLOAD_REPORT_NAME}    ${NONE}
    IF    $name is None    RETURN
    ${mine}=    Api Call    GET    /naval/offload/my-reports
    ${list}=    Evaluate    $mine['body'] if isinstance($mine['body'], list) else (($mine['body'] or {}).get('reports') or []) if isinstance($mine['body'], dict) else []
    FOR    ${r}    IN    @{list}
        IF    $r.get('name') == $name
            ${gone}=    Api Call    DELETE    /naval/offload/my-reports/${r}[key]
            Log    Removed the saved offload report "${name}" (${gone}[status]).
        END
    END
    Set Test Variable    ${OFFLOAD_REPORT_NAME}    ${NONE}

Check Offload Reports
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    ${is_local}=    Evaluate    $TARGET == 'local' and not ${is_mock}
    ${wide}=    Evaluate    int($width) >= 768
    Open Wp17 Page    ${NONE}    ${width}    ${height}    touch=${False}    local_user=${LOCAL_NAVAL_USER}
    ${plan}=    Set Variable    ${NONE}
    IF    ${is_local}
        ${plan}=    Create Temporary Landing Plan
    END
    Goto E2E App    protected/naval/offload-reports
    Skip If Live Page Denied    Transport › Amphibious › Offload reports
    Verify Role Element Visible    heading    Offload reports    exact=${True}    level=1    timeout=30
    IF    ${is_live}
        ${none_shown}=    Run Keyword And Return Status    Shown Text Should Match    main    No landing plan for your unit yet    timeout=10s
        Skip If    ${none_shown}    The live account has no landing plan.
    END
    IF    ${is_local}
        ${pick}=    Wait For Role Element    combobox    Landing plan    exact=${True}    timeout=30
        Select From List By Value    ${pick}    ${plan}[id]
    END
    ${figures}=    Wait For Role Element    region    Offload so far    exact=${True}    timeout=30
    Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    ${figures}    Serials landed
    ${status}=    Wait For Role Element    region    Offload status    exact=${True}
    IF    ${is_mock}
        Shown Text Should Match    ${status}    ^Wave 1: \\d+ of \\d+ landed$
    ELSE
        Shown Text Should Match    ${status}    ^(Wave \\d+|On call): \\d+ of \\d+ landed$
    END
    ${tables}=    Count Role Elements    table    within=${status}
    IF    ${wide}
        Should Be True    ${tables} > 0    The offload status is not a table at ${width}.
    ELSE
        Should Be Equal As Integers    ${tables}    0    The offload status is a table on the phone (cards expected).
    END
    Page Should Fit Exactly
    Settle Animations
    Run Accessibility Audit    include_selector=main

    # A whole wave at once (mock: wave 2 is landed). No status is chosen for you (walk D7 F20).
    IF    not ${is_live}    Record A Whole Wave    ${is_mock}

    # The named reports: the landing table and PCVT, each with Export.
    Click Role Element    tab    Landing table    exact=${True}
    ${table}=    Wait For Role Element    region    Assault support landing table    exact=${True}
    Verify Role Element Visible    button    Export    exact=${True}    within=${table}
    Click Role Element    tab    PCVT    exact=${True}
    ${pcvt}=    Wait For Role Element    region    Personnel, cargo and vehicle totals (PCVT)    exact=${True}
    Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    ${pcvt}    By landing point

    # A serial's drill-down: record it and link the craft that tracks it.
    Click Role Element    tab    Status    exact=${True}
    ${status}=    Wait For Role Element    region    Offload status    exact=${True}
    IF    ${is_mock}
        ${open}=    Set Variable If    ${wide}    S001    Open S001
        Click Role Element    button    ${open}    exact=${True}    within=${status}
    ELSE
        ${first}=    Execute Javascript    return arguments[0].querySelector('[data-serial] button');    ARGUMENTS    ${status}
        Should Not Be Equal    ${first}    ${None}    No serial to open in the offload status.
        Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${first}
        Click Element    ${first}
    END
    ${sheet}=    Wait For Role Element    dialog    timeout=15
    ${form}=    Wait For Role Element    form    /^Record /    within=${sheet}
    IF    ${is_live}
        Press Keys    None    ESCAPE
        Wp17 Writes Should Not Have Been Tried
        Pass Execution    Live is read-only: the serial, my reports, the import and the feeds (writes) run on mock and local.
    END
    Pick Tracked By    ${form}    ${is_mock}
    Click Role Element    button    Save    exact=${True}    within=${form}
    ${said}=    Wait Until Keyword Succeeds    15s    250ms    Serial Save Answer
    Should Be Equal    ${said}    Saved.    Recording the serial did not save: ${said}
    Press Keys    None    ESCAPE

    # My reports: build one, save it.
    ${name}=    Set Variable If    ${is_mock}    Still aboard by ship    E2E still aboard by ship
    Click Role Element    tab    My reports    exact=${True}
    IF    ${is_local}    Set Test Variable    ${OFFLOAD_REPORT_NAME}    ${name}
    Fill Role Element    textbox    Name    ${name}    exact=${True}
    Click Role Element    checkbox    Waiting aboard    exact=${True}
    ${group}=    Wait For Role Element    combobox    Group by    exact=${True}
    Select From List By Value    ${group}    ship
    Click Role Element    button    Save as my report    exact=${True}
    Shown Text Should Match    main    Saved under your name\\.
    Verify Role Element Visible    region    ${name}    exact=${True}

    # Bring in a file: checked first (not brought in).
    ${import}=    Wait For Role Element    region    Bring in an embarkation or landing plan    exact=${True}
    ${serial}=    Set Variable If    ${is_mock}    S011    ${{ $plan['serials'][0]['id'] if $plan else 'S011' }}
    ${csv}=    Set Variable    ${OUTPUT DIR}${/}embark-${width}.csv
    Create File    ${csv}    Serial,Status\n${serial},Loading\n
    ${file}=    Labelled Control    ${import}    File    exact=${True}
    Choose File    ${file}    ${csv}
    IF    ${is_mock}
        Shown Text Should Match    ${import}    1 new serial, 1 changed
    ELSE
        Shown Text Should Match    ${import}    \\d+ new serials?, \\d+ changed
    END

    # Feeds: switch one on (mock). Local: the site's feeds are listed and left as they are (site-wide switches).
    ${feeds}=    Wait For Role Element    region    Data feeds for this report    exact=${True}
    IF    ${is_mock}
        Click Role Element    switch    /Boxer well deck tracker/    within=${feeds}
        ${on}=    Get Role Element Attribute    switch    /Boxer well deck tracker/    aria-checked    within=${feeds}
        Should Be Equal    ${on}    true
    ELSE
        ${switches}=    Count Role Elements    switch    within=${feeds}
        Log    The site lists ${switches} data feed switch(es) for the offload; they are site-wide, so none is switched.
    END

Record A Whole Wave
    [Documentation]    Mock: wave 2 marked Landed. Local: the first wave of the temporary plan. The button waits for a
    ...                status, then says what it will do; the wave then reads "n of n landed".
    [Arguments]    ${is_mock}
    ${wave}=    Wait For Role Element    region    A whole wave at once    exact=${True}    timeout=20
    ${list}=    Wait For Role Element    combobox    Wave    exact=${True}    within=${wave}
    IF    ${is_mock}    Select From List By Value    ${list}    2
    ${label}=    Get Selected List Label    ${list}
    Verify Role Element Visible    button    Choose a status first    exact=${True}    within=${wave}
    ${first}=    Wait For Role Element    button    Choose a status first    exact=${True}    within=${wave}
    Element Should Be Disabled    ${first}
    ${is_now}=    Wait For Role Element    combobox    Is now    exact=${True}    within=${wave}
    Select From List By Value    ${is_now}    LANDED
    ${words}=    Set Variable If    $label == 'On call'    the on-call serials    ${label.lower()}
    ${count}=    Count Role Elements    button    /^Mark ${words} Landed \\(\\d+\\)$/    within=${wave}
    IF    ${count} == 0 and not ${is_mock}
        Verify Role Element Visible    button    Nothing to change    exact=${True}    within=${wave}
        Log    ${label} of the temporary plan has landed already: nothing to record.    WARN
        RETURN
    END
    Click Role Element    button    /^Mark ${words} Landed \\(\\d+\\)$/    within=${wave}
    ${done}=    Wait For Role Element    status    within=${wave}
    Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    ${done}    Recorded
    ${status}=    Wait For Role Element    region    Offload status    exact=${True}
    Shown Text Should Match    ${status}    ^${label}: (\\d+) of \\1 landed$

Pick Tracked By
    [Documentation]    Tracked by lists the plan's craft and aircraft as soon as you click into it (walk D7 F03), grouped.
    ...                Mock: LCAC 52. Local: the first craft offered (none on the plan: left empty).
    [Arguments]    ${form}    ${is_mock}
    ${tracked}=    Wait For Role Element    combobox    Tracked by    exact=${True}    within=${form}
    Fill Role Element    combobox    Tracked by    ${EMPTY}    exact=${True}    within=${form}
    Click Element    ${tracked}
    IF    ${is_mock}
        Verify Role Element Visible    group    /^Landing craft/    within=${form}
        Click Role Element    option    /LCAC 52/
        Field Value Should Be    ${tracked}    LCAC-52
    ELSE
        # The combobox's own list (aria-controls): the page has other options (the Landing plan select's).
        ${offered}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    5s    250ms    Tracked By Option    ${tracked}
        IF    ${offered}
            ${option}=    Tracked By Option    ${tracked}
            Click Element    ${option}
            Field Value Should Match    ${tracked}    \\S
        ELSE
            Log    The temporary plan has no craft or aircraft to track a serial by: Tracked by is left empty.    WARN
        END
    END

Serial Save Answer
    [Documentation]    What the serial's form says after Save: its status ("Saved.") or its alert ("Not saved: ..."); fails
    ...                while it says neither. The form is found afresh each time (saving draws it again).
    ${said}=    Execute Javascript
    ...    const f = [...document.querySelectorAll('[role="dialog"] form')].find((x) => x.querySelector('[role="status"], [role="alert"]'));
    ...    const s = f ? f.querySelector('[role="status"], [role="alert"]') : null;
    ...    return s ? s.textContent.trim() : null;
    Should Not Be Equal    ${said}    ${None}    The serial's form says nothing yet after Save.
    RETURN    ${said}

Tracked By Option
    [Documentation]    The first option of the Tracked by combobox's own list (the listbox its aria-controls names).
    [Arguments]    ${combobox}
    ${option}=    Execute Javascript
    ...    const id = arguments[0].getAttribute('aria-controls'); const list = id ? document.getElementById(id) : null;
    ...    return list ? list.querySelector('[role="option"]') : null;
    ...    ARGUMENTS    ${combobox}
    Should Not Be Equal    ${option}    ${None}    Tracked by offers no option yet.
    RETURN    ${option}

# ==============================================================================
# j71-guide (mock only)
# ==============================================================================
J71 Open Step
    [Documentation]    openStep: the step bar's phase and step (from 1024 px) or its Phase and Step lists, retried until
    ...                the side panel is on the step.
    [Arguments]    ${step}
    ${phase}=    Get From Dictionary    ${J71_PHASE}    ${step}
    Wait Until Keyword Succeeds    60s    1s    Try Fops Step    ${step}    ${phase}
    Sleep    0.6s

Check J71 Guide Walk
    [Arguments]    ${width}    ${height}
    Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    roles=${FOPS_S4}
    Add CDP Init Script    ${FOPS_SWITCH_ON_JS}
    # 1 Apps page
    Goto E2E App    protected/apps
    Wait Until Element Is Visible    css:[data-slot=apps-page]    timeout=45s
    Wait Until Element Is Visible    css:[data-slot=app-tile][data-app=fops]    timeout=15s
    # 2 open: Gunny's draft
    Goto E2E App    ${FOPS_TEST_SCENARIO}
    Wait For Fops Step
    Sleep    2.5s
    # 3 Start a new plan
    Fops Start New Plan    JOURNEY 28 Nov
    Wait Until Keyword Succeeds    15s    250ms    Scope Lacks Text    body    Saved as JOURNEY 28 Nov    ${False}
    # 4 scenario, section, Guided
    ${tools}=    Fops Plan Tools
    Verify Role Element Visible    combobox    Scenario    within=${tools}
    Close Fops Plan Tools
    # 5 Plan: the steps in order
    J71 Open Step    plan
    # 6 Orders, Looks good -> Next
    J71 Open Step    orders
    Fops Should Be Shown    ${FOPS_PANEL} [data-slot="fops-next"]
    # 7 Blue: task organization
    J71 Open Step    org
    # 8-9 Red: as G-2, add an infantry battalion
    J71 Open Step    red
    Click Role Element    button    Switch to G-2    within=${FOPS_PANEL}
    ${form}=    Fops Add Enemy Form
    Fops Pick Enemy Type    ${form}    infantry battalion    /^Infantry/
    ${battalion}=    Wait For Role Element    radio    Battalion    exact=${True}    within=${form}
    Attribute Should Become    ${battalion}    aria-checked    true
    Fill Role Element    textbox    Enemy grid    5.30, 95.95    within=${form}
    Click Role Element    button    Place    exact=${True}    within=${form}
    Fops Should Be Shown    ${FOPS_PANEL} [data-slot="fops-enemy-editor"]
    Fops Should Be Shown    ${FOPS_PANEL} .redrow
    Fops Should Be Shown    ${FOPS_MAP}
    # 11 Maneuver: phases
    J71 Open Step    maneuver
    Scope Should Show Text    ${FOPS_PANEL}    Phases
    # 12 COAs: create COA 2
    J71 Open Step    coa
    ${card}=    Fops Element    coa:2
    Click Role Element    button    Create from active    within=${card}
    ${nm}=    Wait For Role Element    textbox    Name of COA 2 (optional)    exact=${True}    within=${FOPS_PANEL}
    Fill Field    ${nm}    Battalion 1/1 forward to Langsa
    Press Keys    ${nm}    ENTER
    # 13 move with DTG (COA 2)
    J71 Open Step    maneuver
    ${mv}=    Fops Fill Move
    ${when}=    Wait For Role Element    textbox    /^When \\(Zulu\\)/    within=${mv}
    Fill Field    ${when}    162000z nov 26
    Press Keys    ${when}    ENTER
    Click Role Element    button    Add move    within=${mv}
    Fops Should Be Shown    ${FOPS_PANEL} [data-slot="fops-add-move"] [data-slot="fops-add-move-done"]
    Fops Should Be Shown    ${FOPS_PANEL} [data-slot="fops-add-move"] [data-slot="fops-planned-moves"]
    # 15 timeline event
    Click Role Element    button    Add an event at the plan-view time    within=${FOPS_TIMELINE}
    ${ev}=    Wait For Role Element    dialog    Add event    exact=${True}
    Click Role Element    button    Decision point    exact=${True}    within=${ev}
    Fill Role Element    textbox    Title    DP 1: commit the reserve    exact=${True}    within=${ev}
    ${t}=    Wait For Role Element    textbox    /^Time \\(Zulu\\)/    within=${ev}
    Fill Field    ${t}    170600z nov 26
    Press Keys    ${t}    TAB
    Click Role Element    button    Add    exact=${True}    within=${ev}
    Verify Role Element Hidden    dialog    Add event    exact=${True}
    # 16 COA card shows the change
    J71 Open Step    coa
    Fops Should Be Shown    coa:2
    # 17 Validate
    J71 Open Step    validate
    # 18 Run with Gurobi
    J71 Open Step    run
    Fops Should Be Shown    ${FOPS_PANEL} [data-slot="fops-run-solve"]
    Fops Run COA    2
    Wait Until Keyword Succeeds    120s    1s    Scope Shows Text    ${FOPS_PANEL}    ^Solved COA 2 in    ${True}
    # 20 Results
    J71 Open Step    results
    Wait Until Element Is Visible    css:${FOPS_PANEL} [data-testid="fops-verdict"]    timeout=30s
    # 21 Downloads
    Verify Role Element Visible    button    /results \\(CSV\\)/    within=${FOPS_PANEL} [data-slot="fops-results-export"]    timeout=30
    # 22 Compare: Decide
    J71 Open Step    decide
    Fops Should Be Shown    ${FOPS_PANEL} .cmp
    Fill Role Element    textbox    /Rationale/    COA 2 keeps Battalion 1/1 supplied forward at Langsa.    within=${FOPS_PANEL}
    Click Role Element    button    Record the decision    exact=${True}    within=${FOPS_PANEL}
    Scope Should Show Text    ${FOPS_PANEL}    The decision in GLADM
    # 24 Save + revisions
    ${tools2}=    Fops Plan Tools
    Click Role Element    button    Save    exact=${True}    within=${tools2}
    Fops Should Be Shown    ${tools2} [data-slot="fops-save-state"]
    Click Role Element    button    Revisions    exact=${True}    within=${tools2}
    Verify Role Element Visible    dialog    Revisions    exact=${True}
    Press Keys    None    ESCAPE
    Verify Role Element Hidden    dialog    Revisions    exact=${True}
    Close Fops Plan Tools
    ${tools3}=    Fops Plan Tools
    Fops Click    ${tools3} [data-slot="fops-plans"]
    Verify Role Element Visible    dialog    Your plans    exact=${True}
    Press Keys    None    ESCAPE
    Verify Role Element Hidden    dialog    Your plans    exact=${True}
    Close Fops Plan Tools
    # 26 Products
    J71 Open Step    products
    Verify Role Element Visible    button    Download .txt    exact=${True}    within=${FOPS_PANEL}
    # 27 Transition
    J71 Open Step    transition
    Scope Should Show Text    ${FOPS_PANEL}    Commander's decision recorded
