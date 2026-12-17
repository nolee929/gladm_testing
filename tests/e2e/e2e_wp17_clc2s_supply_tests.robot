*** Settings ***
Documentation     WP-17: the CLC2S supply, readiness and threshold specs of gladm/ui e2e (4-5 Dec 2026), at the sizes each spec
...               walks (1440, 768 and 390; 1440 and 390 for clc2s-morning-thresholds):
...               - clc2s-batch-6: Unit readiness, each unit side by side, a later day and what it rests on, find, filter by
...                 color, Choose what's here, and the Supplies list as Excel;
...               - clc2s-batch-8: a watch log entry keeps the section picked from its subject (search and Unit readiness
...                 list one section); Admin > Users finds a person by the EDIPI on their CAC and by personnel record;
...               - clc2s-batch-9: Unit settings > Stockage levels > Days of supply by class (preview, GCE units, Set);
...               - clc2s-batch-10: the Maintenance Production Report (by unit, a company's own report, the SR in full, 7
...                 days, print and Excel);
...               - clc2s-batch-13: LOGSTAT pounds of supply by class and a class's items, stockage levels' requirement
...                 classes, Print this page in an Export menu;
...               - clc2s-logstat-templates-whatif: LOGSTAT what if (nothing saved) and tracked item templates;
...               - clc2s-morning-thresholds: the Morning report, a count opening its Marines, rejecting a threshold change,
...                 Propose instead, and Propose with the site switch on.
...               Mock: the spec's fixtures, roles and exact numbers. Local (writable, demo logins): the same steps on the
...               seeded data (1st DSB and its Group Distribution Company, GDC, mirror the mock's), with the numbers read
...               from the page; LOGSTAT pages get GDC's LOGSTAT history first (Prepare Local Test Data), the MPR loads the
...               logc2-clb and gcss-r001-practice test scenarios (PRAC-SR-0001.. on CLB-92) and reads them as
...               demo.mscg4manager (1st MLG, whose tree holds CLB-92). What a local test writes is put back by the
...               teardown (Clc2s Undo Local Changes): the watch log entry is deleted, Class I water days of supply are
...               set back, the unit's critical items are restored and the template removed, and a threshold change
...               still waiting is withdrawn or rejected. Local runs of the same spec at several sizes in parallel slots
...               work on different units (templates, threshold rejects) or wait for each other (Propose on GDC).
...               Switch on (local): the site switch (requireThresholdApproval) is not changed for the whole site; the
...               page's GET /threshold-changes answer is stubbed to approvalRequired true, as the mock's switch does.
...               Live: read-only. Pages, menus and dialogs are opened and left; nothing is added, saved, proposed,
...               rejected or exported (an export records an audit entry); writes are blocked as a backstop and each
...               test ends checking none was tried. The write tests (templates, threshold changes, Propose) skip there.
...               Not ported: the JOURNEY_SHOTS / J18_SHOTS pictures (screenshots only).
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_local_data.resource
Resource          ../../resources/e2e_supply_steps.resource
Test Teardown     Run Keywords    Clc2s Undo Local Changes    AND    Close E2E Browser
Test Tags         e2e    e2e_wp17_clc2s_supply    wp-17

*** Variables ***
${S4_ROLES}                 ["GENERALUSER", "UNITSUPERVISOR"]
${READINESS}                protected/readiness
${CLASS_DAYS_PAGE}          protected/records/unit/settings#stockage-levels
${CAPACITY_COLORS_PAGE}     protected/records/unit/settings#capacity-colors
${MPR_PAGE}                 protected/reports/maintenance-production
${LOGSTAT}                  protected/logstat
# Local: the login whose unit tree (1st MLG) holds the logc2-clb practice units, and CLB-92 (prac), the battalion whose
# companies hold the gcss-r001-practice service requests.
${LOCAL_MPR_LOGIN}          demo.mscg4manager
${LOCAL_MPR_UNIT_ID}        961000005
# 2d Platoon, 1st DSB GDC: a second unit below demo.all's (the first is ${LOCAL_MY_PLATOON_ID}).
${LOCAL_MY_PLATOON2_ID}     900000148
# The note a local test puts on a threshold change it proposes (found again by its cleanup).
${E2E_NOTE}                 E2E test:
${PRINT_COUNT_JS}           window.printed = 0; window.print = function () { window.printed += 1; };
# Local Switch on: GET /threshold-changes answers approvalRequired true, as the mock's gladm.mock.thresholdApproval.
${APPROVAL_ON_JS}           (function () { const original = window.fetch.bind(window); window.fetch = async function (input, init) {
...                         const response = await original(input, init); const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
...                         const method = ((init && init.method) || (input && typeof input === 'object' && input.method) || 'GET').toUpperCase();
...                         if (method !== 'GET' || !/\\/threshold-changes(\\?|$)/.test(url) || !response.ok) { return response; }
...                         const body = await response.clone().json();
...                         return new Response(JSON.stringify(Object.assign({}, body, { approvalRequired: true })), { status: 200, headers: { 'Content-Type': 'application/json' } }); }; })();

*** Test Cases ***
# ==============================================================================
# clc2s-batch-6: Unit readiness
# ==============================================================================
Unit Readiness Shows Each Unit Side By Side At 1440
    [Documentation]    Mock: 1st DSB's total and commander's rating, GDC listed, Black 50% or less, GDC's own levels by Capt
    ...                Ramos, equipment status of unit 112. Local: the same as demo.unitsupervisor (1st DSB), the levels'
    ...                words read from the page. Live: the account's unit, its first unit below (skips with none).
    [Tags]    spec:clc2s-batch-6
    Check Readiness Side By Side    1440    900

Unit Readiness Shows Each Unit Side By Side At 768
    [Documentation]    As at 1440, at tablet size.
    [Tags]    spec:clc2s-batch-6
    Check Readiness Side By Side    768    1024

Unit Readiness Shows Each Unit Side By Side At 390
    [Documentation]    As at 1440, on a phone (the units as cards).
    [Tags]    spec:clc2s-batch-6
    Check Readiness Side By Side    390    844

Unit Readiness Says What A Later Day Rests On At 1440
    [Documentation]    Tomorrow: the basis says supplies are counted as if nothing is delivered; Supplies lists the
    ...                expected amount (mock "About 200"; local, GDC's LOGSTAT history: "About <n>"). Live skips when its
    ...                account is not shown supplies.
    [Tags]    spec:clc2s-batch-6
    Check Readiness Later Day    1440    900

Unit Readiness Says What A Later Day Rests On At 768
    [Documentation]    As at 1440, at tablet size.
    [Tags]    spec:clc2s-batch-6
    Check Readiness Later Day    768    1024

Unit Readiness Says What A Later Day Rests On At 390
    [Documentation]    As at 1440, on a phone (the day is in the Filters sheet).
    [Tags]    spec:clc2s-batch-6
    Check Readiness Later Day    390    844

Unit Readiness Finds, Filters By Color And Chooses What Shows At 1440
    [Documentation]    Vehicles: Amber or worse (show=BLACK.RED.AMBER, no Green line). People: Find "operator" (mock 3531
    ...                not 8999; local GDC 3531 not 0411; live every line is an operator's). Choose what's here hides the
    ...                Watch log panel (kept on this device only, so it runs on live too).
    [Tags]    spec:clc2s-batch-6
    Check Readiness Find Filter Choose    1440    900

Unit Readiness Finds, Filters By Color And Chooses What Shows At 768
    [Documentation]    As at 1440, at tablet size.
    [Tags]    spec:clc2s-batch-6
    Check Readiness Find Filter Choose    768    1024

Unit Readiness Finds, Filters By Color And Chooses What Shows At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:clc2s-batch-6
    Check Readiness Find Filter Choose    390    844

Unit Readiness Exports The Supplies List As Excel
    [Documentation]    Mock and local: Export > Excel saves "Supply readiness report ... .xlsx". Live: the menu is opened
    ...                and left (an export records an audit entry).
    [Tags]    spec:clc2s-batch-6
    Check Readiness Supplies Export

# ==============================================================================
# clc2s-batch-8: watch log sections, Admin > Users by EDIPI
# ==============================================================================
A Watch Log Entry Keeps Its Section At 1440
    [Documentation]    The section is picked from the subject (Communications). Mock and local: the entry is added (local:
    ...                deleted by the teardown) and shows its section; Search by section lists only Communications
    ...                entries (mock: Radio net outage, not Convoy M-1001 SP; local: the new entry). Unit readiness's
    ...                Choose what's here keeps one section (Operations). Live: not added; the rest is read-only.
    [Tags]    spec:clc2s-batch-8
    Check Watch Log Section    1440    900

A Watch Log Entry Keeps Its Section At 768
    [Documentation]    As at 1440, at tablet size.
    [Tags]    spec:clc2s-batch-8
    Check Watch Log Section    768    1024

A Watch Log Entry Keeps Its Section At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:clc2s-batch-8
    Check Watch Log Section    390    844

Admin Users Finds A Person By EDIPI And Personnel Record At 1440
    [Documentation]    Mock: EDIPI 1234567890 finds demo.dispatcher, not demo.supervisor; No personnel record lists
    ...                demo.supervisor. Local and live: an account's EDIPI read from its personnel record (local:
    ...                demo.dispatcher's), and an account with no record (local: demo.all). Live skips without System
    ...                Support.
    [Tags]    spec:clc2s-batch-8
    Check Admin Users By Edipi    1440    900

Admin Users Finds A Person By EDIPI And Personnel Record At 768
    [Documentation]    As at 1440, at tablet size.
    [Tags]    spec:clc2s-batch-8
    Check Admin Users By Edipi    768    1024

Admin Users Finds A Person By EDIPI And Personnel Record At 390
    [Documentation]    As at 1440, on a phone (the record filter is in the Filters sheet).
    [Tags]    spec:clc2s-batch-8
    Check Admin Users By Edipi    390    844

# ==============================================================================
# clc2s-batch-9: days of supply by class
# ==============================================================================
Days Of Supply By Class Previews And Sets A Class For The Command At 1440
    [Documentation]    Mock: Class III to 7 days for All units (1 line in 1 unit, JP-8 3 -> 7 days), GCE units has none
    ...                (Spt Co left out), Set 1 line. Local: Class I water (GDC's LOGSTAT history sets a water target) to 7
    ...                days, the preview's words read from the page; the teardown sets the lines back. Live: preview and
    ...                GCE units only, the dialog is left without Set.
    [Tags]    spec:clc2s-batch-9
    Check Class Days Of Supply    1440    900    7

Days Of Supply By Class Previews And Sets A Class For The Command At 768
    [Documentation]    As at 1440, at tablet size (local: 6 days, so parallel sizes never find their lines already set).
    [Tags]    spec:clc2s-batch-9
    Check Class Days Of Supply    768    1024    6

Days Of Supply By Class Previews And Sets A Class For The Command At 390
    [Documentation]    As at 1440, on a phone (local: 5 days).
    [Tags]    spec:clc2s-batch-9
    Check Class Days Of Supply    390    844    5

# ==============================================================================
# clc2s-batch-10: Maintenance Production Report
# ==============================================================================
Maintenance Production Report Drills Into A Company And Opens An SR At 1440
    [Documentation]    Mock: 1st DSB (110), GDC opens its own report (unit 112) with PRAC-SR-0001, Back, 7 days, the SR in
    ...                full. Local: CLB-92 (prac) as demo.mscg4manager, its first company with an open practice SR. Live:
    ...                the account's unit; skips with no GCSS-MC data or no company with an open SR.
    [Tags]    spec:clc2s-batch-10
    Check Mpr Drill Down    1440    900

Maintenance Production Report Drills Into A Company And Opens An SR At 768
    [Documentation]    As at 1440, at tablet size.
    [Tags]    spec:clc2s-batch-10
    Check Mpr Drill Down    768    1024

Maintenance Production Report Drills Into A Company And Opens An SR At 390
    [Documentation]    As at 1440, on a phone (lists, the period in the Filters sheet).
    [Tags]    spec:clc2s-batch-10
    Check Mpr Drill Down    390    844

Maintenance Production Report Prints Only The Report And Exports To Excel At 1440
    [Documentation]    Print media shows the report's title and "<unit> and its sub-units" and hides Print. Mock and local:
    ...                Export > Excel saves "Maintenance Production Report ... .xlsx". Live: the menu is left.
    [Tags]    spec:clc2s-batch-10
    Check Mpr Print And Export    1440    900

Maintenance Production Report Prints Only The Report And Exports To Excel At 768
    [Documentation]    As at 1440, at tablet size.
    [Tags]    spec:clc2s-batch-10
    Check Mpr Print And Export    768    1024

Maintenance Production Report Prints Only The Report And Exports To Excel At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:clc2s-batch-10
    Check Mpr Print And Export    390    844

# ==============================================================================
# clc2s-batch-13: pounds by class, requirement classes, Print this page
# ==============================================================================
Pounds Of Supply By Class Opens A Class's Items At 1440
    [Documentation]    Class III's pounds and All classes; its items and where each weight comes from (mock JP-8, local
    ...                GDC's diesel, both from the fuel densities); a class with no weight on record says so (mock Class V;
    ...                local and live when such a class is listed).
    [Tags]    spec:clc2s-batch-13
    Check Weight By Class    1440    900

Pounds Of Supply By Class Opens A Class's Items At 768
    [Documentation]    As at 1440, at tablet size.
    [Tags]    spec:clc2s-batch-13
    Check Weight By Class    768    1024

Pounds Of Supply By Class Opens A Class's Items At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:clc2s-batch-13
    Check Weight By Class    390    844

Stockage Levels Show Only The Requirement Classes At 1440
    [Documentation]    Show: the requirement classes lists the class I/III/VII/VIII/IX items (mock JP-8, local GDC's
    ...                water) and Add says so; class VIII lists none. Live: the filter is used on the account's list.
    [Tags]    spec:clc2s-batch-13
    Check Stockage Requirement Classes    1440    900

Stockage Levels Show Only The Requirement Classes At 768
    [Documentation]    As at 1440, at tablet size.
    [Tags]    spec:clc2s-batch-13
    Check Stockage Requirement Classes    768    1024

Stockage Levels Show Only The Requirement Classes At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:clc2s-batch-13
    Check Stockage Requirement Classes    390    844

Export Menus Offer Print This Page At 1440
    [Documentation]    LOGSTAT By class of supply: the first Export menu offers Print this page, which prints once (window.print
    ...                is counted, not run). Every target.
    [Tags]    spec:clc2s-batch-13
    Check Export Menu Prints    1440    900

Export Menus Offer Print This Page At 768
    [Documentation]    As at 1440, at tablet size.
    [Tags]    spec:clc2s-batch-13
    Check Export Menu Prints    768    1024

Export Menus Offer Print This Page At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:clc2s-batch-13
    Check Export Menu Prints    390    844

# ==============================================================================
# clc2s-logstat-templates-whatif
# ==============================================================================
LOGSTAT What If Shows Another Amount Side By Side At 1440
    [Documentation]    An item's drawer: What if > Double shows As counted beside What if, then a typed 1,000; nothing is
    ...                written (no non-GET /logstat). Mock JP-8; local GDC's diesel; live the account's first item. axe on
    ...                the drawer.
    [Tags]    spec:clc2s-logstat-templates-whatif
    Check Logstat What If    1440    900

LOGSTAT What If Shows Another Amount Side By Side At 768
    [Documentation]    As at 1440, at 768 (desktop Chromium, no touch, as the spec).
    [Tags]    spec:clc2s-logstat-templates-whatif
    Check Logstat What If    768    1024

LOGSTAT What If Shows Another Amount Side By Side At 390
    [Documentation]    As at 1440, at 390 (desktop Chromium, no touch, as the spec).
    [Tags]    spec:clc2s-logstat-templates-whatif
    Check Logstat What If    390    844

LOGSTAT Templates Save The Critical Items And Put Them Back At 1440
    [Documentation]    JP-8 as a critical item, saved as a template (mock "Battalion CCIR"), the list cleared and the
    ...                template used again. Local: GDC's critical items emptied first and restored by the teardown, which
    ...                also removes the template. Live: skipped (server writes).
    [Tags]    spec:clc2s-logstat-templates-whatif
    Check Logstat Templates    1440    900    ${LOCAL_MY_UNIT_ID}

LOGSTAT Templates Save The Critical Items And Put Them Back At 768
    [Documentation]    As at 1440 (local: on 1st Platoon, GDC, so parallel sizes never share a unit's critical items).
    [Tags]    spec:clc2s-logstat-templates-whatif
    Check Logstat Templates    768    1024    ${LOCAL_MY_PLATOON_ID}

LOGSTAT Templates Save The Critical Items And Put Them Back At 390
    [Documentation]    As at 1440 (local: on 2d Platoon, GDC).
    [Tags]    spec:clc2s-logstat-templates-whatif
    Check Logstat Templates    390    844    ${LOCAL_MY_PLATOON2_ID}

# ==============================================================================
# clc2s-morning-thresholds
# ==============================================================================
Morning Report Shows Each Unit By Duty Status At 1440
    [Documentation]    Totals (mock 244), each unit (GDC), what Other holds (mock Physical training (2)), the Old count
    ...                rule (count=all) and back. Local and live read their own numbers.
    [Tags]    spec:clc2s-morning-thresholds
    Check Morning Report    1440    900

Morning Report Shows Each Unit By Duty Status At 390
    [Documentation]    As at 1440, on a phone (the units as cards).
    [Tags]    spec:clc2s-morning-thresholds
    Check Morning Report    390    844

A Morning Report Count Opens The Marines It Counts At 1440
    [Documentation]    A Leave count (mock "Leave, GDC: 4 Marines"; local and live the first Leave count) opens Personnel
    ...                filtered to those Marines with their duty status, and Back to Morning report returns.
    [Tags]    spec:clc2s-morning-thresholds
    Check Morning Count Opens Marines    1440    900

A Morning Report Count Opens The Marines It Counts At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:clc2s-morning-thresholds
    Check Morning Count Opens Marines    390    844

Threshold Changes Reads And Rejects A Waiting Change At 1440
    [Documentation]    The waiting change shows the whole scale after (Black 0-45%, Red 46-72%, Yellow 73-85%, Green
    ...                86-100%) and is rejected with a reason. Local: demo.unitsupervisor proposes it for 1st Platoon, GDC
    ...                and demo.all (another approver) rejects it. Live: skipped (server write).
    [Tags]    spec:clc2s-morning-thresholds
    Check Threshold Reject    1440    900    ${LOCAL_MY_PLATOON_ID}

Threshold Changes Reads And Rejects A Waiting Change At 390
    [Documentation]    As at 1440, on a phone (local: for 2d Platoon, GDC).
    [Tags]    spec:clc2s-morning-thresholds
    Check Threshold Reject    390    844    ${LOCAL_MY_PLATOON2_ID}

Propose Instead Sends New Capacity Colors For Approval At 1440
    [Documentation]    Switch off: Save saves and Propose instead sends the change (Red 60, mock) with the scale after and a
    ...                reason; the form keeps the saved value and links to the change. Local: demo.all on GDC (a red value
    ...                read from the form), the proposal withdrawn after. Live: skipped (server write).
    [Tags]    spec:clc2s-morning-thresholds
    Check Propose Capacity Colors    1440    900    ${False}

Propose Instead Sends New Capacity Colors For Approval At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:clc2s-morning-thresholds
    Check Propose Capacity Colors    390    844    ${False}

With The Switch On Propose Opens The Same Dialog At 1440
    [Documentation]    Switch on: Save reads Propose (no Propose instead) and opens the same dialog. Mock:
    ...                gladm.mock.thresholdApproval. Local: the page's GET /threshold-changes stubbed to approvalRequired
    ...                (the site switch is not changed); the proposal is withdrawn after. Live: skipped (server write).
    [Tags]    spec:clc2s-morning-thresholds
    Check Propose Capacity Colors    1440    900    ${True}

With The Switch On Propose Opens The Same Dialog At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:clc2s-morning-thresholds
    Check Propose Capacity Colors    390    844    ${True}

*** Keywords ***
# ==============================================================================
# Opening a page
# ==============================================================================
Clc2s Open
    [Documentation]    Opens the browser at a size with the runtime monitors (touch below 768 unless told), the mock's role
    ...                seeds (mock only), the live write backstop, ${scripts} before every page, and goes to ${path} (none:
    ...                stays where the sign-in left it). local_user: the demo login on local. logstat_data: local, GDC's
    ...                LOGSTAT history and water target first (Prepare Local Test Data, as Open Supply Page).
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${roles}=${NONE}    ${extra_roles}=${NONE}
    ...    ${local_user}=${NONE}    ${logstat_data}=${False}    ${touch}=${NONE}    ${scripts}=${NONE}
    ...    ${reduced_motion}=${False}    ${what}=this page
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${roles}=    Set Variable    ${NONE}
        ${extra_roles}=    Set Variable    ${NONE}
    END
    ${local_user}=    Set Variable If    $TARGET == 'local'    ${local_user}    ${NONE}
    ${touch}=    Evaluate    int($width) < 768 if $touch is None else $touch
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${roles}
    ...    extra_roles=${extra_roles}    runtime_monitors=${True}    reduced_motion=${reduced_motion}    local_user=${local_user}
    IF    ${logstat_data} and $TARGET == 'local'
        Goto E2E App    protected/apps
        Prepare Local Test Data    logstat_history=${True}
    END
    ${writes}=    Catenate    SEPARATOR=    ${SUPPLY_WRITES}    |/threshold-changes|/logstat/tracked-item-templates|/system/features
    Live Should Not Write    ${writes}
    IF    $scripts is not None    Add CDP Init Script    ${scripts}
    IF    $path is not None
        Goto E2E App    ${path}
        Skip If Live Page Denied    ${what}
    END

Clc2s Allow Local Writes
    [Documentation]    Local: lets this page, until the next page load, send its writes past the live backstop (the test's
    ...                own writes and the cleanup's; everything is undone by the test or its teardown). Mock and live: nothing.
    IF    $TARGET == 'local'    Execute Javascript    window.__gladmE2EBlockWrites = null;

Is Phone Width
    [Documentation]    The specs' phone: a list of cards instead of a table (below 640).
    [Arguments]    ${width}
    ${phone}=    Evaluate    int($width) < 640
    RETURN    ${phone}

Local Stamp
    [Documentation]    A short mark that makes a local test's own record unique (time and a random number).
    ${stamp}=    Evaluate    time.strftime('%H%M%S') + '-' + str(random.randint(100, 999))    modules=time,random
    RETURN    ${stamp}

Download Name Should Match
    [Documentation]    Mock and local: the menu item saves a file whose name matches ${pattern}. Live: the menu is left (an
    ...                export records an audit entry first).
    [Arguments]    ${item_name}    ${pattern}
    ${is_live}=    Is Live Mode
    ${item}=    Wait For Role Element    menuitem    ${item_name}    timeout=15
    IF    ${is_live}
        Press Keys    None    ESCAPE
        RETURN
    END
    # An export is recorded first (POST /exports/record): no file without it.
    Clc2s Allow Local Writes
    Capture Next Download
    Click Element    ${item}
    ${file}=    Get Captured Download
    Should Match Regexp    ${file}[name]    ${pattern}

# ==============================================================================
# Unit readiness (clc2s-batch-6)
# ==============================================================================
Readiness Lines
    [Documentation]    A list of the page: a table from tablet up (named by its caption), cards on a phone (a named list).
    [Arguments]    ${name}    ${width}    ${timeout}=20
    ${phone}=    Is Phone Width    ${width}
    ${role}=    Set Variable If    ${phone}    list    table
    ${el}=    Wait For Role Element    ${role}    ${name}    exact=${True}    timeout=${timeout}
    RETURN    ${el}

Readiness Lines Text
    [Documentation]    The text of the list named ${name} now (table by caption or named list), '' when there is none.
    [Arguments]    ${name}
    ${text}=    Execute Javascript
    ...    const n = arguments[0];
    ...    const t = [...document.querySelectorAll('table')].find((x) => { const c = x.querySelector(':scope > caption'); return c && c.textContent.trim() === n; }) || [...document.querySelectorAll('ul[aria-label]')].find((x) => x.getAttribute('aria-label') === n);
    ...    return t ? t.textContent.replace(/\\s+/g, ' ').trim() : '';
    ...    ARGUMENTS    ${name}
    RETURN    ${text}

Readiness Lines Should Lack
    [Documentation]    not.toContainText on a list that may have gone (an empty filter shows "No ... like that" instead).
    [Arguments]    ${name}    ${unexpected}
    Wait Until Keyword Succeeds    15s    250ms    Readiness Lines Lack Now    ${name}    ${unexpected}

Readiness Lines Lack Now
    [Arguments]    ${name}    ${unexpected}
    ${text}=    Readiness Lines Text    ${name}
    Should Not Contain    ${text}    ${unexpected}

Readiness Total Should Show
    Wait Until Element Is Visible    css:[data-testid="readiness-total"]    timeout=30s

Check Readiness Side By Side
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    # Local: 1st DSB's supervisor, whose companies are listed as the mock user's are.
    Clc2s Open    ${READINESS}    ${width}    ${height}    local_user=${LOCAL_SUPERVISOR_LOGIN}    what=Unit readiness
    Readiness Total Should Show
    IF    not ${is_live}
        Node Should Contain    [data-testid="readiness-total"]    1st Distribution Support Battalion    timeout=20s
    END
    Node Should Contain    [data-testid="readiness-total"]    The commander’s own rating
    ${listed}=    Run Keyword And Return Status    Readiness Lines    Readiness by unit    ${width}    timeout=15
    IF    ${is_live} and not ${listed}
        Supply Writes Should Not Have Been Tried
        Skip    The live account's unit has no unit below it, so Unit readiness lists no units side by side.
    END
    ${units}=    Readiness Lines    Readiness by unit    ${width}
    IF    ${is_mock}
        Node Should Contain    [data-testid="readiness-legend"]    Black 50% or less
    ELSE
        Node Should Match    [data-testid="readiness-legend"]    Black \\d+% or less
    END
    Document Should Not Scroll Sideways
    IF    ${is_live}
        ${first}=    Wait For Role Element    link    within=${units}
        ${unit_name}=    Element Text    ${first}
    ELSE
        Node Should Contain    ${units}    Group Distribution Company
        ${unit_name}=    Set Variable    Group Distribution Company, 1st DSB
    END
    Click Role Element    link    ${unit_name}    exact=${True}    within=${units}
    IF    ${is_live}
        Node Should Contain    [data-testid="readiness-total"]    ${unit_name}    timeout=20s
    ELSE
        Node Should Contain    [data-testid="readiness-total"]    Group Distribution Company    timeout=20s
    END
    IF    ${is_mock}
        Node Should Contain    [data-testid="readiness-legend"]    set these (by Capt Ramos
    ELSE
        Node Should Match    [data-testid="readiness-legend"]    set these|has set no levels of its own
    END
    Click Role Element    link    See the equipment status report    exact=${True}    within=[data-testid="readiness-total"]
    IF    ${is_mock}
        Location Should Match    reports/equipment-status\\?unit\=112
    ELSE IF    $TARGET == 'local'
        Location Should Match    reports/equipment-status\\?unit\=${LOCAL_MY_UNIT_ID}
    ELSE
        Location Should Match    reports/equipment-status\\?unit\=\\d+
    END
    Supply Writes Should Not Have Been Tried

Check Readiness Later Day
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    ${phone}=    Is Phone Width    ${width}
    Clc2s Open    ${READINESS}    ${width}    ${height}    logstat_data=${True}    what=Unit readiness
    Readiness Total Should Show
    IF    ${phone}    Click Role Element    button    /^Filters:/
    Click Role Element    button    Tomorrow    exact=${True}
    Node Should Contain    [data-testid="readiness-basis"]    Expected on    timeout=20s
    ${basis}=    Node Text    [data-testid="readiness-basis"]
    IF    ${is_live} and 'as if nothing is delivered' not in $basis
        Supply Writes Should Not Have Been Tried
        Skip    The live account is not shown supplies (no LOGSTAT), so a later day says nothing about them.
    END
    Node Should Contain    [data-testid="readiness-basis"]    as if nothing is delivered
    Document Should Not Scroll Sideways
    Click Role Element    radio    Supplies    exact=${True}
    ${items}=    Readiness Lines    Supplies by item    ${width}
    IF    ${is_mock}
        Node Should Contain    ${items}    About 200
    ELSE IF    $TARGET == 'local'
        # GDC's LOGSTAT history: water and diesel fall every day, so each has an expected amount that day.
        Node Should Match    ${items}    About [\\d,.]+
    ELSE
        Node Should Match    ${items}    About [\\d,.]+|Not known
    END
    Document Should Not Scroll Sideways
    Supply Writes Should Not Have Been Tried

Check Readiness Find Filter Choose
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    Clc2s Open    ${READINESS}?view\=vehicles    ${width}    ${height}    what=Unit readiness
    ${types}=    Readiness Lines    Vehicles by type    ${width}    timeout=30
    IF    ${is_mock}    Node Should Contain    ${types}    D0003
    Click Role Element    button    Color: Any color    exact=${True}
    Click Role Element    menuitem    Amber or worse    exact=${True}
    Location Should Match    show\=BLACK\\.RED\\.AMBER
    Readiness Lines Should Lack    Vehicles by type    Green
    Document Should Not Scroll Sideways
    Click Role Element    radio    People    exact=${True}
    Click Role Element    button    Color: Amber or worse    exact=${True}
    Click Role Element    menuitem    Any color    exact=${True}
    Fill Role Element    textbox    Find    operator    exact=${True}
    IF    ${is_mock}
        ${people}=    Readiness Lines    People by MOS    ${width}
        Node Should Contain    ${people}    3531
        Readiness Lines Should Lack    People by MOS    8999
    ELSE IF    $TARGET == 'local'
        # 1st DSB GDC's Marines: 3531 (Motor Vehicle Operator) and 0411 (Maintenance Management Specialist) among them.
        ${people}=    Readiness Lines    People by MOS    ${width}
        Node Should Contain    ${people}    3531
        Readiness Lines Should Lack    People by MOS    0411
    ELSE
        Wait Until Keyword Succeeds    15s    500ms    Location Should Match    q\=operator
        ${lines}=    Execute Javascript
        ...    const t = [...document.querySelectorAll('table')].find((x) => { const c = x.querySelector(':scope > caption'); return c && c.textContent.trim() === 'People by MOS'; }) || document.querySelector('ul[aria-label="People by MOS"]');
        ...    if (!t) return [];
        ...    return [...t.querySelectorAll(t.tagName === 'TABLE' ? 'tbody tr' : ':scope > li')].map((r) => r.textContent.replace(/\\s+/g, ' ').trim());
        ${off}=    Evaluate    [l for l in $lines if 'operator' not in l.lower()]
        Should Be Empty    ${off}    Lines found by "operator" that are not an operator's: ${off}
    END
    Document Should Not Scroll Sideways
    Click Role Element    radio    Overview    exact=${True}
    Click Role Element    button    Choose what’s here    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Choose what’s here
    Click Role Element    checkbox    Watch log    exact=${True}    within=${dialog}
    Click Role Element    button    Save    exact=${True}    within=${dialog}
    Element Should Be Gone Within    ${dialog}
    Verify Role Element Visible    region    Open requests    exact=${True}    timeout=20
    Role Count Should Reach    region    Watch log    0    exact=${True}
    Document Should Not Scroll Sideways
    Supply Writes Should Not Have Been Tried

Check Readiness Supplies Export
    Clc2s Open    ${READINESS}?view\=supplies    logstat_data=${True}    what=Unit readiness
    Click Role Element    button    Export    exact=${True}    timeout=30
    Download Name Should Match    /Excel/    (?i)Supply.readiness.report.*\\.xlsx$
    Supply Writes Should Not Have Been Tried

# ==============================================================================
# Watch log sections and Admin > Users (clc2s-batch-8)
# ==============================================================================
Matching Entries Should All Be Of
    [Documentation]    Every entry the watch log search lists shows "Section ${label}" (or it lists none).
    [Arguments]    ${label}
    Wait Until Keyword Succeeds    20s    500ms    Matching Entries Are Of    ${label}

Matching Entries Are Of
    [Arguments]    ${label}
    ${bad}=    Execute Javascript
    ...    const list = document.querySelector('ul[aria-label="Matching entries"]');
    ...    if (!list) { if (/No entries match this search/.test(document.body.textContent)) return []; throw new Error('the search has not answered yet'); }
    ...    return [...list.querySelectorAll('article')].filter((a) => !a.textContent.replace(/\\s+/g, ' ').includes('Section ' + arguments[0])).map((a) => a.textContent.replace(/\\s+/g, ' ').trim().slice(0, 80));
    ...    ARGUMENTS    ${label}
    Should Be Empty    ${bad}    Entries of another section are listed: ${bad}

Check Watch Log Section
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    Clc2s Open    protected/watchlog/create    ${width}    ${height}    reduced_motion=${True}    what=the watch log
    ${form}=    Wait For Role Element    form    Add to the log    exact=${True}    timeout=30
    ${section}=    Wait For Role Element    combobox    Section    exact=${True}    within=${form}    timeout=20
    Field Value Should Be    ${section}    WATCH_OFFICER    20s
    ${subject}=    Set Variable    Comm check with Bn on TAC 1
    IF    not ${is_mock}
        # Local: the test's own entry, found again by its teardown.
        ${stamp}=    Local Stamp
        ${subject}=    Set Variable    ${subject} (E2E ${stamp})
    END
    Fill Role Element    textbox    /Subject/    ${subject}    within=${form}
    Field Value Should Be    ${section}    COMMUNICATIONS
    Node Text Should Be Shown    ${form}    Picked from the subject. Change it if it is wrong.
    Document Should Not Scroll Sideways
    Axe Clean Page
    IF    not ${is_live}
        Set Test Variable    ${CLC2S_WATCH_SUBJECT}    ${subject}
        Clc2s Allow Local Writes
        Click Role Element    button    Add to the log    exact=${True}    within=${form}
        Location Should Match    /protected/watchlog/view$
        ${card}=    Wait For Role Element    article    ${subject}    timeout=20
        # "Section" is for screen readers only; the card shows the section after the priority.
        Node Should Contain    ${card}    Section Communications
    END

    Goto E2E App    protected/watchlog/search
    ${search}=    Wait For Role Element    form    Search the watch log    exact=${True}    timeout=30
    ${pick}=    Wait For Role Element    combobox    Section    exact=${True}    within=${search}
    Select From List By Label    ${pick}    Communications
    Location Should Match    section\=COMMUNICATIONS
    IF    ${is_mock}
        # A new page load starts the mock data again: the fixture's radio entry is the Communications one.
        Verify Role Element Visible    article    Radio net outage    timeout=20
        Role Count Should Reach    article    Convoy M-1001 SP    0
    ELSE IF    not ${is_live}
        Verify Role Element Visible    article    ${subject}    timeout=20
    END
    Matching Entries Should All Be Of    Communications
    Document Should Not Scroll Sideways
    Axe Clean Page

    Goto E2E App    ${READINESS}
    Click Role Element    button    Choose what’s here    exact=${True}    timeout=30
    ${dialog}=    Wait For Role Element    dialog    Choose what’s here
    ${sections}=    Wait For Role Element    group    Watch log sections    exact=${True}    within=${dialog}
    Click Role Element    checkbox    Watch Officer    exact=${True}    within=${sections}
    Click Role Element    checkbox    Communications    exact=${True}    within=${sections}
    ${operations}=    Wait For Role Element    checkbox    Operations    exact=${True}    within=${sections}
    Element Should Be Disabled    ${operations}
    Axe Clean Page
    Click Role Element    button    Save    exact=${True}    within=${dialog}
    Element Should Be Gone Within    ${dialog}
    ${log}=    Wait For Role Element    region    Watch log    exact=${True}    timeout=20
    Node Should Contain    ${log}    of Operations
    ${open}=    Wait For Role Element    link    Open the watch log    exact=${True}    within=${log}
    Attribute Should Match    ${open}    href    section\=OPERATIONS
    Document Should Not Scroll Sideways
    Supply Writes Should Not Have Been Tried

Account With Edipi
    [Documentation]    Local and live: an account whose personnel record (the live record with its e-mail) has a 10-digit
    ...                EDIPI, read as Admin > Users reads them (GET /user/all, GET /personnel?email=): {username, edipi,
    ...                other (another account with a record), none (an account with no record)}; None when none is found.
    ...                ${filter}: the accounts to look at first (local: demo.dispatcher). Only a record whose e-mail is the
    ...                account's counts (GET /personnel?email= does not narrow the list on local; the server links by e-mail).
    [Arguments]    ${filter}=${EMPTY}
    ${found}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1]; const filter = arguments[0];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const get = (p) => fetch(base + p, {credentials: 'include', headers: {Accept: 'application/json'}}).then((r) => r.ok ? r.json() : null).catch(() => null);
    ...    const rows = (b) => Array.isArray(b) ? b : (b && (b.results || b.content || b.items)) || [];
    ...    (async () => {
    ...      const linked = rows(await get('/user/all?record=linked&page=0&size=25' + (filter ? '&filter=' + encodeURIComponent(filter) : '')));
    ...      let hit = null;
    ...      for (const u of linked.slice(0, 10)) {
    ...        if (!u.email || !u.username) continue;
    ...        const mail = u.email.toLowerCase();
    ...        const people = rows(await get('/personnel?email=' + encodeURIComponent(u.email) + '&page=0&size=5')).concat(rows(await get('/personnel?filter=' + encodeURIComponent(u.email) + '&page=0&size=5')));
    ...        const edipi = people.filter((p) => (p.email || '').toLowerCase() === mail).map((p) => p.edipi).find((e) => /^\\d{10}$/.test(e || ''));
    ...        if (edipi) { hit = {username: u.username, edipi: edipi}; break; }
    ...      }
    ...      if (!hit) return null;
    ...      const all = rows(await get('/user/all?record=linked&page=0&size=25')).map((u) => u.username);
    ...      const other = all.find((n) => n && !n.includes(hit.username) && !hit.username.includes(n)) || null;
    ...      const none = rows(await get('/user/all?record=none&page=0&size=5')).map((u) => u.username).find((n) => n && n !== 'system') || null;
    ...      return Object.assign(hit, {other: other, none: none});
    ...    })().then(done, () => done(null));
    ...    ARGUMENTS    ${filter}
    RETURN    ${found}

Users List Should Have Searched
    [Documentation]    Admin > Users: the list is no longer "Searching…" (it shows the last list until the new one comes).
    Node Should Not Contain    main    Searching…    timeout=30s

Users List Should Show
    [Documentation]    Admin > Users: some element in main reads exactly ${username} (${shown} True), or none does (False).
    [Arguments]    ${username}    ${shown}=${True}
    Wait Until Keyword Succeeds    20s    500ms    Users List Shows Now    ${username}    ${shown}

Users List Shows Now
    [Arguments]    ${username}    ${shown}
    ${now}=    Execute Javascript
    ...    const main = document.querySelector('main'); if (!main) return null;
    ...    return [...main.querySelectorAll('*')].some((el) => el.children.length === 0 && el.textContent.trim() === arguments[0]);
    ...    ARGUMENTS    ${username}
    Should Be Equal    ${now}    ${shown}    The Users list shows ${username}: ${now} (expected ${shown}).

Check Admin Users By Edipi
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Clc2s Open    protected/admin/users    ${width}    ${height}    extra_roles=${SUPPLY_SSP_EXTRA}    reduced_motion=${True}
    ...    what=Admin > Users
    ${box}=    Wait For Role Element    searchbox    Search    timeout=30
    Attribute Should Become    ${box}    placeholder    Name, user name, e-mail, unit or EDIPI (CAC)    20s
    IF    ${is_mock}
        ${who}=    Create Dictionary    username=demo.dispatcher    edipi=1234567890    other=demo.supervisor
        ...    none=demo.supervisor
    ELSE
        ${filter}=    Set Variable If    $TARGET == 'local'    ${LOCAL_ONE_APP_USER}    ${EMPTY}
        ${who}=    Account With Edipi    ${filter}
        IF    $who is None
            Supply Writes Should Not Have Been Tried
            Skip    No account on this site has a personnel record with an EDIPI this login may read.
        END
    END
    Fill Role Element    searchbox    Search    ${who}[edipi]
    # The address keeps it as text (a bare number would be read back as one).
    # A number with leading zeros is not JSON, so the router leaves it bare (0000086704); one without is quoted.
    Location Should Match    q\=(%22)?${who}[edipi](%22)?(&|$)
    IF    ${is_mock}
        Node Should Contain    main    ${who}[username]    timeout=20s
        IF    $who['other'] is not None    Node Should Not Contain    main    ${who}[other]
    ELSE
        # Local and live: the list the search answers (not the one shown while it searches), and whole user names
        # (worker copies such as demo.dispatcher.w1 hold the name as a part).
        Users List Should Have Searched
        Users List Should Show    ${who}[username]
        IF    $who['other'] is not None    Users List Should Show    ${who}[other]    ${False}
    END
    Document Should Not Scroll Sideways
    Fill Role Element    searchbox    Search    ${EMPTY}
    ${shown}=    Run Keyword And Return Status    Verify Role Element Visible    combobox    Personnel record    exact=${True}    timeout=3
    IF    not ${shown}    Click Role Element    button    /^Filters/
    ${record}=    Wait For Role Element    combobox    Personnel record    exact=${True}
    Select From List By Label    ${record}    No personnel record
    Location Should Match    record\=none
    Press Keys    None    ESCAPE
    IF    ${is_mock}
        IF    $who['none'] is not None    Node Should Contain    main    ${who}[none]    timeout=20s
        Node Should Not Contain    main    ${who}[username]
    ELSE
        Users List Should Have Searched
        IF    $who['none'] is not None    Users List Should Show    ${who}[none]
        Users List Should Show    ${who}[username]    ${False}
    END
    Document Should Not Scroll Sideways
    Axe Clean Page
    Supply Writes Should Not Have Been Tried

# ==============================================================================
# Days of supply by class (clc2s-batch-9)
# ==============================================================================
Class Days Preview Words
    [Documentation]    The preview's one sentence (the What changes region's status line).
    RETURN    section[aria-label="What changes"] p[role="status"]

Check Class Days Of Supply
    [Arguments]    ${width}    ${height}    ${local_days}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    ${days}=    Set Variable If    ${is_mock}    7    ${local_days}
    Clc2s Open    ${CLASS_DAYS_PAGE}    ${width}    ${height}    logstat_data=${True}    what=Unit settings
    Verify Role Element Visible    button    Days of supply by class    exact=${True}    timeout=30
    IF    ${is_mock}
        ${choice}=    Set Variable    3
        ${group}=    Set Variable    Class III
        ${item}=    Set Variable    Fuel, Turbine, Aviation (JP-8)
    ELSE
        # GDC's LOGSTAT history gives its water a stock target (and days of supply); no Class III line is listed there.
        ${choice}=    Set Variable    1:WATER
        ${group}=    Set Variable    Class I water
        ${item}=    Set Variable    Water, potable, bulk
    END
    IF    $TARGET == 'local'    Note Class Days To Put Back    ${days}
    Click Role Element    button    Days of supply by class    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Set days of supply for a class    exact=${True}
    ${class}=    Labelled Control    ${dialog}    Class of supply
    Select From List By Value    ${class}    ${choice}
    ${field}=    Labelled Control    ${dialog}    Minimum days of supply
    Fill Field    ${field}    ${days}
    Click Role Element    radio    All units    exact=${True}    within=${dialog}
    ${words}=    Class Days Preview Words
    IF    ${is_mock}
        Node Text Should Be    ${words}    1 line in 1 unit change to 7 days of Class III.    ${dialog}
        Node Should Contain    ${dialog}    Fuel, Turbine, Aviation (JP-8): 3 days → 7 days
        Node Should Contain    ${dialog}    4 units list no Class III item, so nothing changes there.
    ELSE IF    ${is_live}
        Node Should Match    ${words}    \\.    ${dialog}    timeout=20s
    ELSE
        Node Should Match    ${words}    ^\\d+ lines? in \\d+ units? change to ${days} days of ${group}\\.    ${dialog}    timeout=20s
        Node Should Match    ${dialog}    Water, potable, bulk: (not set|[\\d.]+ days?) → ${days} days
    END
    Document Should Not Scroll Sideways
    Click Role Element    radio    GCE units    exact=${True}    within=${dialog}
    IF    ${is_mock}
        Node Text Should Be    ${words}    No GCE units with a MAGTF element on record in this command.    ${dialog}
        Node Should Contain    ${dialog}    Left out: 1 unit with no MAGTF element on record (Spt Co)
        ${set}=    Wait For Role Element    button    Set days of supply    exact=${True}    within=${dialog}
        Element Should Be Disabled    ${set}
    ELSE
        Wait Until Keyword Succeeds    20s    250ms    Node Matches    ${words}    GCE    ${dialog}
        ${said}=    Node Text    ${words}    ${dialog}
        IF    $said.startswith('No GCE units')
            Node Should Match    ${dialog}    Left out: \\d+ units? with no MAGTF element on record
            ${set}=    Wait For Role Element    button    Set days of supply    exact=${True}    within=${dialog}
            Element Should Be Disabled    ${set}
        ELSE
            Log    This site's command has GCE units with a MAGTF element: "${said}".
        END
    END
    IF    ${is_live}
        Close Dialog With Cancel Or Escape    ${dialog}
        Supply Writes Should Not Have Been Tried
        RETURN
    END
    Click Role Element    radio    All units    exact=${True}    within=${dialog}
    IF    ${is_mock}
        Node Text Should Be    ${words}    1 line in 1 unit change to 7 days of Class III.    ${dialog}
        Click Role Element    button    Set 1 line    exact=${True}    within=${dialog}
    ELSE
        Node Should Match    ${words}    change to ${days} days of ${group}    ${dialog}    timeout=20s
        Click Role Element    button    /^Set \\d+ lines?$/    within=${dialog}
    END
    Element Should Be Gone Within    ${dialog}
    IF    ${is_mock}
        Node Text Should Be Shown    ${NONE}    Class III: 1 line set to 7 days
    ELSE
        Node Text Should Be Shown    ${NONE}    /^${group}: \\d+ lines? set to ${days} days$/
    END
    ${level}=    Labelled Control    main    Minimum days of supply, ${item}    exact=${True}
    Field Value Should Be    ${level}    ${days}

Note Class Days To Put Back
    [Documentation]    Local: the Class I water lines the test changes (GET of the preview: apply false) and their days now,
    ...                for the teardown to set back (Put Class Days Back).
    [Arguments]    ${days}
    ${preview}=    Api Call    POST    /commodity-capacity/${LOCAL_MY_UNIT_ID}/class-days-of-supply
    ...    ${{ {'supplyClass': 1, 'part': 'WATER', 'days': int($days), 'reach': 'ALL', 'apply': False} }}
    Should Be Equal As Integers    ${preview}[status]    200    The days of supply preview answered ${preview}[status]: ${preview}[body]
    ${lines}=    Evaluate    [[u['unitId'], l.get('before')] for u in $preview['body']['units'] for l in u['lines']]
    Set Test Variable    ${CLC2S_CLASS_DAYS_UNDO}    ${lines}

Put Class Days Back
    [Documentation]    Teardown, local: each unit's Class I water back to its days before the test (10, the LOGSTAT
    ...                history's target, when it was not set or held another size's test value).
    ${undo}=    Get Variable Value    ${CLC2S_CLASS_DAYS_UNDO}    ${NONE}
    IF    $undo is None    RETURN
    FOR    ${line}    IN    @{undo}
        ${unit}=    Set Variable    ${line}[0]
        ${days}=    Evaluate    10 if $line[1] is None or $line[1] in (5, 6, 7) else $line[1]
        ${body}=    Create Dictionary    supplyClass=${1}    part=WATER    days=${days}    reach=UNIT    apply=${False}
        ${preview}=    Api Call    POST    /commodity-capacity/${unit}/class-days-of-supply    ${body}
        IF    $preview['status'] != 200 or not $preview['body'].get('changing')    CONTINUE
        Set To Dictionary    ${body}    apply=${True}    stamp=${preview}[body][stamp]
        ${done}=    Api Call    POST    /commodity-capacity/${unit}/class-days-of-supply    ${body}
        IF    $done['status'] != 200
            Log    Test cleanup: unit ${unit}'s Class I water is not back at ${days} days (${done}[status]): set it in Unit settings.    WARN
        END
    END

# ==============================================================================
# Maintenance Production Report (clc2s-batch-10)
# ==============================================================================
Open Mpr
    [Documentation]    Opens the MPR of a unit with a company below it that has an open service request; returns {unit,
    ...                company, name, sr}. Mock: 1st DSB (110), GDC (112), PRAC-SR-0001. Local: the practice data loaded
    ...                as demo.all (logc2-clb, gcss-r001-practice), read as ${LOCAL_MPR_LOGIN} for CLB-92 (prac). Live:
    ...                the account's unit; skips with no GCSS-MC data or no company with an open SR.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Clc2s Open    ${MPR_PAGE}?unit\=110    ${width}    ${height}    what=the Maintenance Production Report
        ${mpr}=    Create Dictionary    unit=110    company=112    name=Group Distribution Company, 1st DSB    sr=PRAC-SR-0001
        RETURN    ${mpr}
    END
    IF    $TARGET == 'local'
        Clc2s Open    protected/apps    ${width}    ${height}
        Prepare Local Test Data    logc2-clb    gcss-r001-practice
        Close E2E Browser
        Clc2s Open    protected/apps    ${width}    ${height}    local_user=${LOCAL_MPR_LOGIN}
        ${unit}=    Set Variable    ${LOCAL_MPR_UNIT_ID}
    ELSE
        Clc2s Open    protected/apps    ${width}    ${height}
        Skip If Site Has No Gcss Data    units
        ${me}=    Api Call    GET    /user
        ${unit}=    Evaluate    (($me['body'] or {}).get('unit') or {}).get('id')
        Should Not Be Equal    ${unit}    ${None}    GET /user names no unit: ${me}[body]
    END
    ${read}=    Api Call    GET    /gcss/units/${unit}/maintenance-production?days\=30
    Skip If    $read['status'] != 200    The Maintenance Production Report of unit ${unit} answered ${read}[status]: ${read}[body]
    ${pick}=    Evaluate
    ...    next(({'company': r['underUnitId'], 'sr': r['sr']['srNumber'], 'name': next((u.get('name') for u in ctx[1]['units'] if u['unitId'] == r['underUnitId']), None)} for ctx in [(int($unit), $read['body'])] for r in ctx[1]['rows'] if r['sr'].get('open') and r['underUnitId'] != ctx[0]), None)
    Skip If    $pick is None or not $pick['name']    No company below unit ${unit} has an open GCSS-MC service request on this site.
    Set To Dictionary    ${pick}    unit=${unit}
    Goto E2E App    ${MPR_PAGE}?unit\=${unit}
    RETURN    ${pick}

Check Mpr Drill Down
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 640
    ${role}=    Set Variable If    ${phone}    list    table
    ${mpr}=    Open Mpr    ${width}    ${height}
    Node Should Match    [data-testid="mpr-summary"]    \\d+ in maintenance, \\d+ deadlined    timeout=30s
    Document Should Not Scroll Sideways
    ${units}=    Wait For Role Element    ${role}    Maintenance by unit    timeout=20
    Node Should Contain    ${units}    ${mpr}[name]
    ${shop}=    Wait For Role Element    ${role}    /^In maintenance now/
    Node Should Contain    ${shop}    ${mpr}[sr]

    # A company opens its own report; Back returns to the battalion's.
    Click Role Element    link    ${mpr}[name]: open its own report    exact=${True}    within=${units}
    Location Should Match    maintenance-production\\?.*unit\=${mpr}[company]
    IF    ${is_mock}
        Role Count Should Reach    ${role}    Maintenance by unit    0
    ELSE
        # The company's own By unit list shows only when units sit below it (local: CLB-92's companies have platoons).
        ${own_read}=    Api Call    GET    /gcss/units/${mpr}[company]/maintenance-production?days\=30
        ${below}=    Evaluate    len((($own_read['body'] or {}).get('units') or [])) > 1 if $own_read['status'] == 200 else False
        IF    ${below}
            Verify Role Element Visible    ${role}    Maintenance by unit    timeout=20
        ELSE
            Role Count Should Reach    ${role}    Maintenance by unit    0
        END
    END
    ${own}=    Wait For Role Element    ${role}    /^In maintenance now/    timeout=20
    Node Should Contain    ${own}    ${mpr}[sr]
    Go Back
    Verify Role Element Visible    ${role}    Maintenance by unit    timeout=20

    # The period: 7 days, kept in the link.
    IF    ${phone}    Click Role Element    button    /^Filters:/
    Click Role Element    radio    7 days    exact=${True}
    Location Should Match    days\=7
    IF    ${is_mock}
        Verify Role Element Visible    ${role}    /^Closed in the last 7 days/    timeout=20
    ELSE
        ${closed}=    Run Keyword And Return Status    Verify Role Element Visible    ${role}    /^Closed in the last 7 days/    timeout=10
        IF    not ${closed}    Log    No job of this unit closed in the last 7 days, so that list is not shown.
    END
    IF    ${phone}    Click Role Element    button    /^Filters:/

    # An SR opens in full: parts, tasks and history.
    ${shop}=    Wait For Role Element    ${role}    /^In maintenance now/    timeout=20
    IF    ${phone}
        Click Role Element    button    Service request ${mpr}[sr]    within=${shop}
    ELSE
        Click Role Element    button    Service request ${mpr}[sr]: open it    exact=${True}    within=${shop}
    END
    Verify Role Element Visible    dialog    ${mpr}[sr]    timeout=20
    Supply Writes Should Not Have Been Tried

Check Mpr Print And Export
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${mpr}=    Open Mpr    ${width}    ${height}
    Wait Until Element Is Visible    css:[data-testid="mpr-summary"]    timeout=30s
    Execute CDP Command    Emulation.setEmulatedMedia    ${{ {'media': 'print'} }}
    Node Text Should Be Shown    [data-testid="mpr-report"]    Maintenance Production Report    exact=${True}
    IF    ${is_mock}
        Node Text Should Be Shown    [data-testid="mpr-report"]    /1st Distribution Support Battalion and its sub-units/
    ELSE
        Node Text Should Be Shown    [data-testid="mpr-report"]    /and its sub-units/
    END
    Verify Role Element Hidden    button    Print    exact=${True}
    Execute CDP Command    Emulation.setEmulatedMedia    ${{ {'media': 'screen'} }}
    Click Role Element    button    Export    exact=${True}
    Download Name Should Match    /Excel/    (?i)Maintenance.Production.Report.*\\.xlsx$
    Supply Writes Should Not Have Been Tried

# ==============================================================================
# LOGSTAT pounds by class, stockage classes, Print this page (clc2s-batch-13)
# ==============================================================================
Check Weight By Class
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    Clc2s Open    ${LOGSTAT}?tab\=classes    ${width}    ${height}    logstat_data=${True}    what=LOGSTAT
    ${table}=    Wait For Role Element    table    Pounds of supply by class    exact=${True}    timeout=30
    ${has_fuel}=    Run Keyword And Return Status    Row With Header    ${table}    /Class III, Fuel and oil/    timeout=10s
    IF    ${is_live} and not ${has_fuel}
        Supply Writes Should Not Have Been Tried
        Skip    The live account's LOGSTAT lists no Class III item.
    END
    ${fuel}=    Row With Header    ${table}    /Class III, Fuel and oil/
    Node Should Match    ${fuel}    \\d[\\d,]* lb
    Verify Role Element Visible    rowheader    All classes    exact=${True}    within=${table}
    Document Should Not Scroll Sideways
    Click Role Element    button    /Class III, Fuel and oil/    within=${table}
    ${dialog}=    Wait For Role Element    dialog    /Class III, Fuel and oil: what it weighs/    timeout=15
    IF    ${is_mock}
        Node Text Should Be Shown    ${dialog}    Fuel, Turbine, Aviation (JP-8)
        Node Text Should Be Shown    ${dialog}    Fuel densities
    ELSE IF    not ${is_live}
        # GDC's diesel, weighed by the DF-2 fuel density.
        Node Text Should Be Shown    ${dialog}    Diesel fuel, bulk
        Node Text Should Be Shown    ${dialog}    fuel densities
    ELSE
        Node Text Should Be Shown    ${dialog}    / lb|No weight on record/
    END
    Press Keys    None    ESCAPE
    Element Should Be Gone Within    ${dialog}
    IF    ${is_mock}
        ${class}=    Set Variable    Class V, Ammunition
    ELSE
        # The first class this unit lists with no weight on record, if any.
        ${class}=    Execute Javascript
        ...    const row = [...arguments[0].querySelectorAll('tbody tr')].find((r) => /No weight on record/.test(r.textContent));
        ...    const b = row && row.querySelector('th button'); return b ? b.childNodes[0].textContent.trim() : null;
        ...    ARGUMENTS    ${table}
        IF    $class is None
            Log    Every class this unit lists has a weight, so "No weight on record" is not shown.
            Supply Writes Should Not Have Been Tried
            RETURN
        END
    END
    Click Role Element    button    ${class}    within=${table}
    ${weightless}=    Wait For Role Element    dialog    ${class}    timeout=15
    Node Text Should Be Shown    ${weightless}    No weight on record
    Supply Writes Should Not Have Been Tried

Check Stockage Requirement Classes
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    Clc2s Open    ${CLASS_DAYS_PAGE}    ${width}    ${height}    logstat_data=${True}    what=Unit settings
    ${show}=    Wait Until Keyword Succeeds    30s    500ms    Find Labelled Control    main    Show    ${True}
    Select From List By Value    ${show}    requirement
    ${form}=    Wait For Role Element    form    Stockage levels    exact=${True}
    IF    ${is_mock}
        Node Text Should Be Shown    ${form}    Fuel, Turbine, Aviation (JP-8)    exact=${True}
    ELSE IF    not ${is_live}
        Node Text Should Be Shown    ${form}    Water, potable, bulk    exact=${True}
    END
    IF    ${is_live}
        # The hint is shown to someone who may add items only.
        ${hint}=    Run Keyword And Return Status    Node Text Should Be Shown    ${form}    /Only items of classes I, III, VII, VIII and IX/    timeout=5s
        IF    not ${hint}    Log    The live account may not add stockage items, so Add's hint is not shown.
    ELSE
        Node Text Should Be Shown    ${form}    /Only items of classes I, III, VII, VIII and IX/
    END
    Document Should Not Scroll Sideways
    Select From List By Value    ${show}    8
    IF    ${is_live}
        ${empty}=    Run Keyword And Return Status    Node Text Should Be Shown    ${form}    No listed item is of class VIII.    timeout=5s
        IF    not ${empty}    Log    The live account's stock list has class VIII items.
    ELSE
        Node Text Should Be Shown    ${form}    No listed item is of class VIII.
    END
    Supply Writes Should Not Have Been Tried

Check Export Menu Prints
    [Arguments]    ${width}    ${height}
    Clc2s Open    ${LOGSTAT}?tab\=classes    ${width}    ${height}    logstat_data=${True}    scripts=${PRINT_COUNT_JS}
    ...    what=LOGSTAT
    Verify Role Element Visible    table    Status by class of supply    exact=${True}    timeout=30
    ${menu}=    Node Element    [data-export-menu]
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', behavior: 'instant'});    ARGUMENTS    ${menu}
    Click Element    ${menu}
    Verify Role Element Visible    menuitem    Print this page    exact=${True}
    Click Role Element    menuitem    Print this page    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Printed Once
    Supply Writes Should Not Have Been Tried

Printed Once
    ${printed}=    Execute Javascript    return window.printed;
    Should Be Equal As Integers    ${printed}    1

# ==============================================================================
# LOGSTAT what if and tracked item templates (clc2s-logstat-templates-whatif)
# ==============================================================================
Logstat Item Button
    [Documentation]    An item's button in LOGSTAT's stock (its name has ${name}); with no name, the first item card.
    [Arguments]    ${name}=${NONE}
    ${el}=    Wait Until Keyword Succeeds    30s    500ms    Logstat Item Button Now    ${name}
    RETURN    ${el}

Logstat Item Button Now
    [Arguments]    ${name}
    ${el}=    Execute Javascript
    ...    const want = arguments[0]; const shown = (b) => b.getClientRects().length > 0;
    ...    const hit = want
    ...      ? [...document.querySelectorAll('main#main-content button')].filter(shown).find((b) => ((b.getAttribute('aria-label') || '') + ' ' + b.textContent).includes(want))
    ...      : [...document.querySelectorAll('main#main-content [data-slot="logstat-stock"] button[aria-haspopup="dialog"]:not([data-slot])')].find(shown);
    ...    return hit || null;
    ...    ARGUMENTS    ${name}
    Should Not Be Equal    ${el}    ${None}    No LOGSTAT item button ${name}.
    RETURN    ${el}

Check Logstat What If
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    # Sizes are set once, on desktop Chromium (no touch), as the spec.
    Clc2s Open    ${LOGSTAT}    ${width}    ${height}    roles=${S4_ROLES}    touch=${False}    logstat_data=${True}
    ...    what=LOGSTAT
    IF    ${is_mock}
        ${item}=    Logstat Item Button    Fuel, Turbine, Aviation (JP-8)
    ELSE IF    not ${is_live}
        ${item}=    Logstat Item Button    Diesel fuel, bulk
    ELSE
        ${found}=    Run Keyword And Return Status    Logstat Item Button
        IF    not ${found}
            Supply Writes Should Not Have Been Tried
            Skip    The live account's LOGSTAT lists no item.
        END
        ${item}=    Logstat Item Button
    END
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', behavior: 'instant'});    ARGUMENTS    ${item}
    Click Element    ${item}
    ${what_if}=    Node Element    [data-slot="logstat-item-drawer"] [data-slot="logstat-what-if"]    timeout=20s
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', behavior: 'instant'});    ARGUMENTS    ${what_if}
    Click Role Element    button    /^Double/    within=${what_if}
    Node Should Contain    [data-slot="what-if-summary"]    Nothing is saved    ${what_if}    timeout=20s
    ${table}=    Wait For Role Element    table    within=${what_if}
    Node Should Contain    ${table}    As counted
    Node Should Contain    ${table}    What if
    # A typed amount: commas are fine.
    ${amount}=    Labelled Control    ${what_if}    Amount on hand to try
    Fill Field    ${amount}    1,000
    Click Role Element    button    Work it out    exact=${True}    within=${what_if}
    Node Should Contain    [data-slot="what-if-summary"]    with 1,000    ${what_if}    timeout=20s
    Axe Clean In    [data-slot="logstat-item-drawer"]
    ${all}=    Get Captured Fetch Requests
    ${writes}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if f.get('method', 'GET').upper() != 'GET' and '/logstat' in urllib.parse.urlparse(f.get('url', '')).path]
    ...    modules=urllib.parse
    Should Be Empty    ${writes}    What if wrote to the server: ${writes}
    Supply Writes Should Not Have Been Tried

Template Card
    [Documentation]    The template's card in the templates sheet (its text has ${name}).
    [Arguments]    ${name}
    ${card}=    Wait Until Keyword Succeeds    20s    250ms    Template Card Now    ${name}
    RETURN    ${card}

Template Card Now
    [Arguments]    ${name}
    ${card}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-slot="tracked-templates"] [data-slot="tracked-template"]')].find((c) => c.textContent.includes(arguments[0])) || null;
    ...    ARGUMENTS    ${name}
    Should Not Be Equal    ${card}    ${None}    No template card ${name}.
    RETURN    ${card}

Check Logstat Templates
    [Arguments]    ${width}    ${height}    ${local_unit}
    Require Mock Or Local    Saves the unit's critical items and a template (PUT /units/{id}/unitsettings, POST /logstat/tracked-item-templates): server writes.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${path}=    Set Variable    ${LOGSTAT}?tab\=supply
        ${name}=    Set Variable    Battalion CCIR
    ELSE
        ${path}=    Set Variable    ${LOGSTAT}?tab\=supply&unit\=${local_unit}
        ${stamp}=    Local Stamp
        ${name}=    Set Variable    Battalion CCIR E2E ${stamp}
    END
    Clc2s Open    ${NONE}    ${width}    ${height}    roles=${S4_ROLES}    touch=${False}    logstat_data=${True}
    IF    not ${is_mock}    Clear Local Critical Items    ${local_unit}    ${name}
    Goto E2E App    ${path}
    IF    not ${is_mock}    Clc2s Allow Local Writes
    Fill Role Element    textbox    Add a critical item    JP-8    exact=${True}    within=main#main-content    timeout=30
    Click Element    css:main#main-content [data-slot="critical-add"]
    Verify Role Element Visible    button    Remove JP-8 from the critical items    exact=${True}    within=main#main-content

    Click Element    css:main#main-content [data-slot="tracked-templates-open"]
    Wait Until Element Is Visible    css:[data-slot="tracked-templates"]    timeout=15s
    IF    ${is_mock}    Node Text Should Be Shown    [data-slot="tracked-templates"]    No templates yet
    Click Element    css:[data-slot="tracked-templates"] [data-slot="tracked-templates-save-current"]
    ${editor}=    Node Element    [data-slot="tracked-templates"] [data-slot="tracked-template-editor"]
    ${field}=    Labelled Control    ${editor}    Name
    Field Value Should Match    ${field}    critical items$
    ${items}=    Wait For Role Element    list    Items in the template    exact=${True}    within=${editor}
    Node Should Contain    ${items}    JP-8
    Fill Field    ${field}    ${name}
    Click Element    css:[data-slot="tracked-template-editor"] [data-slot="tracked-template-save"]
    ${card}=    Template Card    ${name}
    Node Should Contain    ${card}    in use here
    Axe Clean In    [data-slot="tracked-templates"]
    Document Should Not Scroll Sideways
    Press Keys    None    ESCAPE

    # Clear the list, then put the template back.
    Click Role Element    button    Remove JP-8 from the critical items    exact=${True}    within=main#main-content
    Node Text Should Be Shown    main#main-content    None set: every item is shown.
    Click Element    css:main#main-content [data-slot="tracked-templates-open"]
    ${card}=    Template Card    ${name}
    Click Role Element    button    Use ${name} as the critical items    within=${card}
    ${card}=    Template Card    ${name}
    Node Should Contain    ${card}    in use here
    Press Keys    None    ESCAPE
    Verify Role Element Visible    button    Remove JP-8 from the critical items    exact=${True}    within=main#main-content
    Document Should Not Scroll Sideways

Clear Local Critical Items
    [Documentation]    Local: the unit's critical items emptied for the test (the spec starts with none), and noted with the
    ...                template's name for the teardown (Put Critical Items Back).
    [Arguments]    ${unit}    ${template}
    Clc2s Allow Local Writes
    ${now}=    Api Call    GET    /units/${unit}/unitsettings
    Should Be Equal As Integers    ${now}[status]    200    Unit ${unit}'s settings answered ${now}[status]: ${now}[body]
    ${before}=    Evaluate    ((($now['body'] or {}).get('settings') or {}).get('criticalSupplies')) or []
    ${undo}=    Create Dictionary    unit=${unit}    before=${before}    template=${template}
    Set Test Variable    ${CLC2S_CRITICAL_UNDO}    ${undo}
    IF    $before
        ${body}=    Evaluate    {**($now['body'] or {}), 'settings': {**(($now['body'] or {}).get('settings') or {}), 'criticalSupplies': []}}
        ${put}=    Api Call    PUT    /units/${unit}/unitsettings    ${body}
        Should Be True    200 <= ${put}[status] < 300    Clearing unit ${unit}'s critical items was refused (${put}[status]): ${put}[body]
    END

Put Critical Items Back
    [Documentation]    Teardown, local: the unit's critical items as before the test, and the test's template removed.
    ${undo}=    Get Variable Value    ${CLC2S_CRITICAL_UNDO}    ${NONE}
    IF    $undo is None    RETURN
    Clc2s Allow Local Writes
    ${now}=    Api Call    GET    /units/${undo}[unit]/unitsettings
    IF    $now['status'] == 200
        ${body}=    Evaluate    {**($now['body'] or {}), 'settings': {**(($now['body'] or {}).get('settings') or {}), 'criticalSupplies': $undo['before']}}
        ${put}=    Api Call    PUT    /units/${undo}[unit]/unitsettings    ${body}
        IF    not 200 <= $put['status'] < 300
            Log    Test cleanup: unit ${undo}[unit]'s critical items are not back to ${undo}[before] (${put}[status]).    WARN
        END
    END
    ${list}=    Api Call    GET    /logstat/tracked-item-templates?unitId\=${undo}[unit]
    ${ids}=    Evaluate    [t['id'] for name, body in [($undo['template'], $list['body'])] for t in ((body or {}).get('templates') or []) if t.get('name') == name] if $list['status'] == 200 else []
    FOR    ${id}    IN    @{ids}
        ${gone}=    Api Call    DELETE    /logstat/tracked-item-templates/${id}
        IF    not 200 <= $gone['status'] < 300
            Log    Test cleanup: template ${undo}[template] (${id}) was not removed (${gone}[status]).    WARN
        END
    END

# ==============================================================================
# Morning report and threshold changes (clc2s-morning-thresholds)
# ==============================================================================
Check Morning Report
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    ${phone}=    Is Phone Width    ${width}
    ${role}=    Set Variable If    ${phone}    list    table
    Clc2s Open    protected/morning-report    ${width}    ${height}    what=the Morning report
    IF    ${is_mock}
        Node Should Contain    dl[aria-label="Totals"]    244    timeout=30s
    ELSE
        Node Should Match    dl[aria-label="Totals"]    Assigned\\s*[\\d,]+    timeout=30s
    END
    Document Should Not Scroll Sideways
    ${lines}=    Wait For Role Element    ${role}    Morning report by unit    exact=${True}    timeout=20
    # Local: demo.all's GDC and its platoons ("... 1st DSB GDC").
    IF    not ${is_live}    Node Should Contain    ${lines}    GDC
    IF    ${is_mock}
        Node Should Contain    [data-testid="other-holds"]    Physical training (2)
    ELSE
        Node Should Match    [data-testid="other-holds"]    ^Other:
    END
    Click Role Element    radio    Old count (everyone assigned)    exact=${True}
    Node Should Contain    [data-testid="counting-rule"]    Old count
    Location Should Match    count\=all
    Click Role Element    radio    By capability status    exact=${True}
    Supply Writes Should Not Have Been Tried

First Leave Count
    [Documentation]    The first shown Leave count of the Morning report ({name, count}), or None.
    ${link}=    Execute Javascript
    ...    const a = [...document.querySelectorAll('main a[aria-label]')].find((x) => x.getClientRects().length > 0 && /^Leave, .+: \\d+ Marines?$/.test(x.getAttribute('aria-label')));
    ...    return a ? {name: a.getAttribute('aria-label'), count: a.getAttribute('aria-label').match(/: (\\d+) Marines?$/)[1]} : null;
    RETURN    ${link}

Check Morning Count Opens Marines
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Clc2s Open    protected/morning-report    ${width}    ${height}    what=the Morning report
    Node Should Contain    dl[aria-label="Totals"]    Old count (everyone assigned)    timeout=30s
    IF    ${is_mock}
        # GDC's Leave: 3 on annual leave and 1 on emergency leave in the mock report.
        ${leave}=    Create Dictionary    name=Leave, GDC: 4 Marines    count=4
    ELSE
        ${leave}=    Wait Until Keyword Succeeds    10s    500ms    First Leave Count
        IF    $leave is None
            Supply Writes Should Not Have Been Tried
            Skip    Nobody of this account's unit is on leave today, so no Leave count opens Marines.
        END
    END
    Click Role Element    link    ${leave}[name]    exact=${True}
    Location Should Match    records/personnel\\?.*duty\=LEAVE
    Node Should Contain    [data-slot="personnel-duty-filter"]    Leave    timeout=20s
    Main Text Should Match Line    1–\\d+ of ${leave}[count]\\b    20s
    IF    ${is_mock}    Main Text Should Match Line    1–4 of 4
    Node Should Contain    [data-slot="duty-status"]    Leave
    Document Should Not Scroll Sideways
    Click Role Element    link    Back to Morning report    exact=${True}
    Location Should Match    morning-report
    Supply Writes Should Not Have Been Tried

Pending Capacity Changes
    [Documentation]    Local: the capacity color changes waiting for ${unit} itself (GET /threshold-changes).
    [Arguments]    ${unit}
    ${list}=    Api Call    GET    /threshold-changes?unitId\=${unit}&status\=PENDING&includeSubUnits\=false
    Should Be Equal As Integers    ${list}[status]    200    GET /threshold-changes answered ${list}[status]: ${list}[body]
    ${waiting}=    Evaluate    [c for unit, body in [(int($unit), $list['body'])] for c in ((body or {}).get('items') or []) if c.get('unitId') == unit and c.get('kind') == 'CAPACITY' and c.get('status') == 'PENDING']
    RETURN    ${waiting}

No Capacity Change Waits
    [Arguments]    ${unit}
    ${waiting}=    Pending Capacity Changes    ${unit}
    Should Be Empty    ${waiting}    A capacity color change of unit ${unit} is waiting: ${waiting}

Wait Until No Capacity Change Waits
    [Documentation]    Local: a unit has at most one waiting capacity change, and Propose is off while one waits. Another
    ...                size of these tests may be using ${unit} in a parallel slot: wait for it to finish. One this login
    ...                left by a test that stopped half way (its note starts "${E2E_NOTE}", proposed over 5 minutes ago)
    ...                is withdrawn.
    [Arguments]    ${unit}
    ${clear}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    180s    5s    No Capacity Change Waits    ${unit}
    IF    ${clear}    RETURN
    ${waiting}=    Pending Capacity Changes    ${unit}
    ${stale}=    Evaluate
    ...    [c['id'] for note, waiting in [($E2E_NOTE, $waiting)] for c in waiting if c.get('mine') and (c.get('note') or '').startswith(note) and (datetime.datetime.now(datetime.timezone.utc) - datetime.datetime.fromisoformat((c.get('proposedAt') or '1970-01-01T00:00:00+00:00').replace('Z', '+00:00'))).total_seconds() > 300]
    ...    modules=datetime
    Clc2s Allow Local Writes
    FOR    ${id}    IN    @{stale}
        Api Call    POST    /threshold-changes/${id}/withdraw
    END
    No Capacity Change Waits    ${unit}

Check Threshold Reject
    [Arguments]    ${width}    ${height}    ${local_unit}
    Require Mock Or Local    Rejects a waiting threshold change (POST /threshold-changes/{id}/reject): a server write.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${id}=    Set Variable    1
    ELSE
        # demo.unitsupervisor (1st DSB) proposes a change for a platoon of GDC; demo.all, another approver, rejects it.
        Clc2s Open    ${NONE}    ${width}    ${height}    local_user=${LOCAL_SUPERVISOR_LOGIN}
        Wait Until No Capacity Change Waits    ${local_unit}
        Clc2s Allow Local Writes
        ${made}=    Api Call    POST    /threshold-changes
        ...    ${{ {'unitId': int($local_unit), 'kind': 'CAPACITY', 'action': 'SET', 'black': 45, 'red': 72, 'yellow': 85, 'note': $E2E_NOTE + ' proposed to be rejected'} }}
        Should Be True    200 <= ${made}[status] < 300    Proposing a capacity change for unit ${local_unit} was refused (${made}[status]): ${made}[body]
        ${id}=    Set Variable    ${made}[body][id]
        Set Test Variable    ${CLC2S_CHANGE_TO_END}    ${id}
        Close E2E Browser
    END
    Clc2s Open    protected/capacity/threshold-changes?change\=${id}    ${width}    ${height}    what=Threshold changes
    IF    not ${is_mock}    Clc2s Allow Local Writes
    ${card}=    Set Variable    [data-testid="threshold-change-${id}"]
    IF    ${is_mock}
        Node Should Contain    ${card}    Capacity colors of GDC    timeout=30s
    ELSE
        Node Should Contain    ${card}    Capacity colors of    timeout=30s
    END
    Document Should Not Scroll Sideways
    # D7 walk F18: the whole scale now and after, so the approver sees what Accept recolors.
    Node Should Contain    ${card}    After: Black 0–45%, Red 46–72%, Yellow 73–85%, Green 86–100%
    Click Role Element    button    /^Reject/    within=${card}
    ${dialog}=    Wait For Role Element    dialog
    Fill Role Element    textbox    /Why/    Keep 65% until the new allowance lands.    within=${dialog}
    Click Role Element    button    Reject    exact=${True}    within=${dialog}
    Element Should Be Gone Within    ${dialog}
    Node Should Contain    ${card}    Why rejected: Keep 65%
    IF    ${is_mock}
        Node Should Contain    ${card}    Rejected by you
    ELSE
        Node Should Contain    ${card}    Rejected by
    END

Check Propose Capacity Colors
    [Documentation]    Propose instead (${switch_on} False) or Propose with the switch on (True), as demo.all on GDC locally.
    [Arguments]    ${width}    ${height}    ${switch_on}
    Require Mock Or Local    Sends capacity colors for approval (POST /threshold-changes): a server write.
    ${is_mock}=    Is Mock Mode
    ${scripts}=    Set Variable    ${NONE}
    IF    ${switch_on} and ${is_mock}
        ${scripts}=    Set Variable    localStorage.setItem('gladm.mock.thresholdApproval', 'on');
    ELSE IF    ${switch_on}
        ${scripts}=    Set Variable    ${APPROVAL_ON_JS}
    END
    Clc2s Open    ${NONE}    ${width}    ${height}    scripts=${scripts}
    IF    not ${is_mock}    Wait Until No Capacity Change Waits    ${LOCAL_MY_UNIT_ID}
    Goto E2E App    ${CAPACITY_COLORS_PAGE}
    IF    not ${is_mock}    Clc2s Allow Local Writes
    ${colors}=    Wait For Role Element    form    Capacity colors    exact=${True}    timeout=30
    ${red}=    Wait For Role Element    textbox    Red up to (%)    exact=${True}    within=${colors}    timeout=20
    ${black}=    Wait For Role Element    textbox    Black up to (%)    exact=${True}    within=${colors}
    IF    ${switch_on}
        Node Should Contain    [data-testid="threshold-approval-note"]    saving proposes it    ${colors}    timeout=20s
        Role Count Should Reach    button    Propose instead    0    within=${colors}    exact=${True}
    ELSE
        Node Should Contain    [data-testid="threshold-approval-note"]    Propose instead    ${colors}    timeout=20s
    END
    ${was}=    Field Value    ${red}
    ${low}=    Field Value    ${black}
    IF    ${is_mock}
        ${new}=    Set Variable    60
    ELSE
        # A red level above black that is not the saved one.
        ${new}=    Evaluate    str(int($low) + 1 if int($was) != int($low) + 1 else int($low) + 2)
    END
    Fill Field    ${red}    ${new}
    Document Should Not Scroll Sideways
    IF    ${switch_on}
        Click Role Element    button    Propose    exact=${True}    within=${colors}
    ELSE
        ${propose}=    Wait For Role Element    button    Propose instead    exact=${True}    within=${colors}
        Wait Until Element Is Enabled    ${propose}    10s
        Click Element    ${propose}
    END
    ${dialog}=    Wait For Role Element    dialog
    ${after}=    Evaluate    'After: Black 0–%d%%, Red %d–%d%%' % (int($low), int($low) + 1, int($new))
    Node Should Contain    ${dialog}    ${after}
    IF    ${is_mock} and ${switch_on}
        ${why}=    Set Variable    Exercise week.
    ELSE IF    ${is_mock}
        ${why}=    Set Variable    Range week: we want to see a shortfall earlier.
    ELSE
        ${why}=    Set Variable    ${E2E_NOTE} range week, a shortfall seen earlier.
    END
    Fill Role Element    textbox    /Why/    ${why}    within=${dialog}
    Document Should Not Scroll Sideways
    Click Role Element    button    Send for approval    exact=${True}    within=${dialog}
    Element Should Be Gone Within    ${dialog}
    ${link}=    Wait For Role Element    link    Open the change    exact=${True}    within=${colors}    timeout=20
    IF    not ${is_mock}
        ${href}=    Get Element Attribute    ${link}    href
        ${id}=    Evaluate    re.search(r'change=(\\d+)', $href).group(1)    modules=re
        Set Test Variable    ${CLC2S_CHANGE_TO_END}    ${id}
    END
    Field Value Should Be    ${red}    ${was}
    IF    ${is_mock}    Should Be Equal    ${was}    70

End Waiting Change
    [Documentation]    Teardown, local: the change the test proposed, if it still waits, ended by the login now signed in
    ...                (withdrawn by its proposer, else rejected by an approver).
    ${id}=    Get Variable Value    ${CLC2S_CHANGE_TO_END}    ${NONE}
    IF    $id is None    RETURN
    Clc2s Allow Local Writes
    ${gone}=    Api Call    POST    /threshold-changes/${id}/withdraw
    IF    200 <= $gone['status'] < 300    RETURN
    ${gone}=    Api Call    POST    /threshold-changes/${id}/reject    ${{ {'reason': 'E2E test cleanup'} }}
    IF    not 200 <= $gone['status'] < 300 and $gone['status'] != 409
        Log    Test cleanup: threshold change ${id} may still be waiting (${gone}[status]): withdraw or reject it in Threshold changes.    WARN
    END

# ==============================================================================
# Teardown
# ==============================================================================
Delete Local Watch Log Entry
    [Documentation]    Teardown, local: the watch log entry the test added (found by its subject) is deleted.
    ${subject}=    Get Variable Value    ${CLC2S_WATCH_SUBJECT}    ${NONE}
    IF    $subject is None    RETURN
    Clc2s Allow Local Writes
    ${term}=    Evaluate    urllib.parse.quote($subject)    modules=urllib.parse
    ${list}=    Api Call    GET    /units/${LOCAL_MY_UNIT_ID}/watchlogs?page\=0&pageSize\=50&term\=${term}
    ${ids}=    Evaluate    [e['id'] for subject, body in [($subject, $list['body'])] for e in ((body or {}).get('results') or []) if e.get('subject') == subject] if $list['status'] == 200 else []
    FOR    ${id}    IN    @{ids}
        ${gone}=    Api Call    DELETE    /units/${LOCAL_MY_UNIT_ID}/watchlogs/${id}?reason\=E2E%20test%20cleanup
        IF    not 200 <= $gone['status'] < 300
            Log    Test cleanup: watch log entry ${id} "${subject}" was not deleted (${gone}[status]).    WARN
        END
    END

Clc2s Undo Local Changes
    [Documentation]    Teardown, local only: puts back what the test changed (see each keyword). Never fails the test.
    IF    $TARGET != 'local'    RETURN
    ${open}=    Run Keyword And Return Status    Get Location
    IF    not ${open}    RETURN
    Run Keyword And Warn On Failure    Delete Local Watch Log Entry
    Run Keyword And Warn On Failure    Put Class Days Back
    Run Keyword And Warn On Failure    Put Critical Items Back
    Run Keyword And Warn On Failure    End Waiting Change
