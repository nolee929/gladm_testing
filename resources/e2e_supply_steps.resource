*** Settings ***
Documentation     Supply, LOGSTAT, LogC2 and MEU steps for the WP-10 suite (tests/e2e/e2e_supply_tests.robot): opening a page
...               at a size (mock seeds, mock roles and a pinned clock in mock mode only; the live write backstop on live),
...               local storage seeds and a pinned clock as scripts that run before the page, the shared "unit found by
...               typing" walk of LOGSTAT and Ammunition, and the Supply calculators' first steps.
...               Reuses the page-reading steps of e2e_fleet_steps.resource (Node..., Row With Text, Toast Should Show,
...               Location Should Match, Search Param, Fill Field, Audit), e2e_records_steps.resource (Main Heading Should
...               Be, Close Dialog With Cancel Or Escape, Element Should Be Gone, Own Unit, Choose Import File) and
...               e2e_reports_steps.resource (Fetch Count, New Fetch Should Be Sent, Element Text..., Item With Text,
...               Role Count Should Reach, Page Overflow Should Be At Most, Skip Live If, Role Shown Within).
...               Live mode: the account's own roles; every write these pages make is blocked (Block App Writes on
...               ${SUPPLY_WRITES}) and a test ends with Supply Writes Should Not Have Been Tried.
Library           OperatingSystem
Resource          e2e_fixtures.resource
Resource          e2e_shared_steps.resource
Resource          e2e_fleet_steps.resource
Resource          e2e_records_steps.resource
Resource          e2e_reports_steps.resource

*** Variables ***
# Live backstop (non-GET only): ammunition (requirements, boards, drafts, priority lists, approvals), supply points
# (a fuel count, Update count), LOGSTAT saves (upload, update, delete, a unit's upload, utilities source, resupply links
# between an LSR and its lines), class thresholds and the commodity list, unit settings (LOGSTAT targets), the catalogue's
# planning item, every LogC2 write (operations, orders and their analyses and products, the order file read, task
# organization, phases, overlays, readiness, TEEP, training), MEU/ARG naval writes (resupply plans, sustainment factors),
# saved supply estimates and packaging factors, ItemEyes, the data feeds pipeline, a new or changed request (an LSR or a
# TMR saved), watch log entries, dispatch and master log changes, the export audit record and the user's own saved
# settings. Let through (they save nothing): POST /supply/cos/class3 and /supply/cos/class5 (the calculators' sums and the
# storage plan), /logstat/definitions/search and /match, /logstat/resupply/suggestion (the LSR LOGSTAT suggests),
# /transportation-requests/search and the other POST searches.
${SUPPLY_WRITES}        /ammo/|/operations/supply-points|/logstat(/upload|/update|/\\d+|/definitions/\\d+|/utilities-source|/resupply/links|\\?|$)|/units/\\d+/(logstats/upload|unitsettings|watchlogs)|/commodity-capacity/(\\d+/class-thresholds|list)|/catalogue/items/planning-item|/logc2/|/naval/|/supply/(estimates|cos/factors|cos/demand)|/itemeyes/|/feeds|/transportation-requests(\\?|$)|/transportation-requests/\\d+|/transportationRequestFiles/|/master-logs|/me/trips/|/missions/\\d+|/exports/record|/user/\\d+/settings
${SUPPLY_SSP_EXTRA}     ["SystemSupportPersonnel"]
${CALCULATORS}          protected/utilities/calculators

*** Keywords ***
# ==============================================================================
# Opening a page
# ==============================================================================
Open Supply Page
    [Documentation]    Opens the browser at a size with the runtime monitors (the page's fetches are read), blocks the
    ...                writes of ${SUPPLY_WRITES} on live, adds the mock seeds (a script run before the page, mock only),
    ...                pins the page clock to ${clock} (mock only; with ${clock_runs} it starts there and runs on, as
    ...                page.clock.install) and goes to ${path} (none: stays on about:blank). Mock roles, seeds and the
    ...                clock are left out on live. ${scripts} run before every page in both modes (client-side stubs
    ...                only). Live: skips when GLADM refuses the page. as_role_login: on the local stack, sign in as the
    ...                demo login of ${roles} (Local Login For Roles), as the mock's role seed does. logstat_data: on
    ...                the local stack, prepare the unit's LOGSTAT history first (default: when ${path} is a LOGSTAT page).
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${extra_roles}=${NONE}    ${roles}=${NONE}
    ...    ${seeds}=${NONE}    ${what}=this page    ${touch}=${NONE}    ${theme}=${NONE}    ${timezone}=${NONE}
    ...    ${scripts}=${NONE}    ${clock}=${NONE}    ${clock_runs}=${False}    ${as_role_login}=${False}
    ...    ${logstat_data}=${NONE}
    ${is_mock}=    Is Mock Mode
    ${local_user}=    Set Variable    ${NONE}
    IF    ${as_role_login} and $TARGET == 'local'
        ${local_user}=    Local Login For Roles    ${roles}
    END
    IF    not ${is_mock}
        ${extra_roles}=    Set Variable    ${NONE}
        ${roles}=    Set Variable    ${NONE}
    END
    IF    $touch is None
        ${touch}=    Evaluate    int($width) < 768
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${roles}
    ...    extra_roles=${extra_roles}    theme=${theme}    timezone_id=${timezone}    runtime_monitors=${True}
    ...    local_user=${local_user}
    # Local: a LOGSTAT page (or logstat_data=${True}) gets 1st DSB GDC's LOGSTAT history and water target first, before
    # the write blocker below is on (a fresh database has no LOGSTAT at all, so the pages would show nothing).
    IF    $logstat_data is None
        ${logstat_data}=    Evaluate    $path is not None and 'logstat' in $path
    END
    IF    ${logstat_data} and $TARGET == 'local'
        Goto E2E App    protected/apps
        Prepare Local Test Data    logstat_history=${True}
    END
    Live Should Not Write    ${SUPPLY_WRITES}
    IF    ${is_mock} and $seeds is not None    Add CDP Init Script    ${seeds}
    IF    ${is_mock} and $clock is not None
        ${pin}=    Clock Script    ${clock}    ${clock_runs}
        Add CDP Init Script    ${pin}
    END
    IF    $scripts is not None    Add CDP Init Script    ${scripts}
    IF    $path is not None
        Goto E2E App    ${path}
        # A local role login opened to be refused (as_role_login) must not skip on the access-denied page.
        IF    $local_user is None    Skip If Live Page Denied    ${what}
    END

Go Supply Page
    [Documentation]    page.goto(path) in a test that is already open (a reload: a mock server's store starts over).
    [Arguments]    ${path}    ${what}=this page
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${what}

Supply Writes Should Not Have Been Tried
    [Documentation]    Live: the page tried no write that the backstop stopped (what the test did stayed in the page). The
    ...                user's own saved settings (/user/{id}/settings) are blocked too but not counted.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${all}=    Get Captured Fetch Requests
    ${tried}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if (f.get('status') == -2 or f.get('error') == 'BlockedByTest') and not re.search(r'/user/\\d+/settings', f.get('url', ''))]
    ...    modules=re
    Should Be Empty    ${tried}    The page tried to write on the live site (stopped by the test's backstop): ${tried}

Seed Script
    [Documentation]    A script that sets local storage keys before the page (e.g. gladm.mock.logc2=placed). Values are
    ...                stored as given (a JSON list is passed as its text).
    [Arguments]    &{items}
    ${js}=    Evaluate    ''.join('localStorage.setItem(%s, %s);' % (json.dumps(k), json.dumps(v)) for k, v in $items.items())
    ...    modules=json
    RETURN    ${js}

Clock Script
    [Documentation]    page.clock.setFixedTime(${iso}) (Date.now() and new Date() read that moment; timers run), or with
    ...                ${runs} page.clock.install({time}): the clock starts at ${iso} and runs on.
    [Arguments]    ${iso}    ${runs}=${False}
    ${flag}=    Set Variable If    ${runs}    true    false
    ${js}=    Catenate
    ...    (function () { const fixed = Date.parse('${iso}'); const Real = Date; const start = Real.now(); const runs = ${flag};
    ...    const now = function () { return runs ? fixed + (Real.now() - start) : fixed; };
    ...    class Pinned extends Real { constructor() { if (arguments.length === 0) { super(now()); } else { super(...arguments); } }
    ...    static now() { return now(); } } Pinned.parse = Real.parse; Pinned.UTC = Real.UTC; window.Date = Pinned; })();
    RETURN    ${js}

# ==============================================================================
# Checks the specs share
# ==============================================================================
Axe Clean In
    [Documentation]    AxeBuilder.include(${scope}) with WCAG 2.1 A/AA, after the notices are dismissed and animations settle.
    [Arguments]    ${scope}=main
    Dismiss Sonner Notifications
    Run Accessibility Audit    include_selector=${scope}

Axe Clean Page
    [Documentation]    The whole page (the toaster left out), after the notices are dismissed.
    Dismiss Sonner Notifications
    Run Accessibility Audit    exclude_selector=[data-sonner-toaster]

Document Should Not Scroll Sideways
    [Documentation]    scrollWidth > clientWidth is false on the document (no tolerance).
    ${wide}=    Execute Javascript    return document.documentElement.scrollWidth > document.documentElement.clientWidth;
    Should Not Be True    ${wide}    The page scrolls sideways.

Page And Main Should Not Scroll Sideways
    [Documentation]    noSideways of the LogC2 and GCSS specs: the document (no tolerance) nor main (1 px) scrolls sideways.
    ${wide}=    Execute Javascript
    ...    const m = document.querySelector('main');
    ...    return document.documentElement.scrollWidth > document.documentElement.clientWidth || (m ? m.scrollWidth > m.clientWidth + 1 : false);
    Should Not Be True    ${wide}    The page or main scrolls sideways.

Css Should Have Count
    [Documentation]    toHaveCount on a CSS locator in ${within} (waits).
    [Arguments]    ${css}    ${count}    ${within}=${NONE}    ${timeout}=15s
    Node Count Should Be    ${css}    ${count}    ${within}    ${timeout}

# ==============================================================================
# The unit picker of LOGSTAT and Ammunition (#959, #963, #1167)
# ==============================================================================
Pick Second Unit By Typing
    [Documentation]    The Unit box is filled; its list's second unit is found by typing part of its name, and picked. The
    ...                box then reads that name. Returns {was, name}. ${within}: where the box is (main or the page).
    [Arguments]    ${within}=${NONE}
    # A required box's label reads "Unit *(required)".
    ${box}=    Wait For Role Element    combobox    /^Unit( \\*.*)?$/    within=${within}    timeout=30
    Field Value Should Match    ${box}    .+    30s
    ${was}=    Field Value    ${box}
    Click Element    ${box}
    ${list}=    Wait For Role Element    listbox    Unit suggestions    exact=${True}    timeout=15
    ${second}=    Wait For Role Element    option    within=${list}    index=1    timeout=15
    ${name}=    Execute Javascript
    ...    const s = arguments[0].querySelector('span'); return ((s ? s.textContent : arguments[0].textContent) || '').replace(/^[\\s\\u00a0–]+/, '');
    ...    ARGUMENTS    ${second}
    ${typed}=    Evaluate    $name[:max(4, len($name) - 2)]
    Press Keys    ${NONE}    ${typed}
    ${list}=    Wait For Role Element    listbox    Unit suggestions    exact=${True}    timeout=15
    ${hit}=    Item With Text    ${list}    [role="option"]    ${name}
    Should Be In View    ${hit}    The unit ${name}
    Click Element    ${hit}
    # The report form draws the box anew once a unit is picked: found again.
    ${box}=    Wait For Role Element    combobox    /^Unit( \\*.*)?$/    within=${within}    timeout=30
    Field Value Should Be    ${box}    ${name}
    ${both}=    Create Dictionary    was=${was}    name=${name}
    RETURN    ${both}

# ==============================================================================
# Supply calculators
# ==============================================================================
Open Calculators At
    [Documentation]    prepare + page.goto: nothing remembered from an earlier visit (gladm.supplyCalculators.v2 removed
    ...                before the page, in both modes: it is the browser's own memory of the form), at a size set on
    ...                desktop Chromium (no touch). ${path}: Utilities home or the calculators.
    [Arguments]    ${path}    ${width}    ${height}    ${roles}=${NONE}
    Open Supply Page    ${path}    ${width}    ${height}    touch=${False}    roles=${roles}    what=${path}
    ...    scripts=localStorage.removeItem('gladm.supplyCalculators.v2');

Fifteen Hot Days
    [Documentation]    The head count filled in from the unit (mock: 412; live: any number), 15 days in a hot, dry climate.
    Verify Role Element Visible    heading    Supply calculators    exact=${True}    level=1    timeout=30
    ${people}=    Wait For Role Element    textbox    People    exact=${True}    timeout=20
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Field Value Should Be    ${people}    412    20s
    ELSE
        ${filled}=    Run Keyword And Return Status    Field Value Should Match    ${people}    ^[1-9][0-9,]*$    20s
        Skip If    not ${filled}    The live calculators fill in no head count for this account's unit.
    END
    Fill Role Element    textbox    Days    15    exact=${True}
    ${climate}=    Wait For Role Element    combobox    Climate    exact=${True}
    Select From List By Value    ${climate}    hot-arid

# =======================================================================

# Shared with the WP-11 suite (moved from tests/e2e/e2e_supply_tests.robot)
# ==============================================================================
Element Should Be Gone Within
    [Arguments]    ${element}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Element Should Be Gone    ${element}

Go Back Until Location Matches
    [Documentation]    goBackTo: history back until the address matches (at most ${max} steps).
    [Arguments]    ${pattern}    ${max}=15
    FOR    ${i}    IN RANGE    ${max}
        ${url}=    Get Location
        ${hit}=    Run Keyword And Return Status    Should Match Regexp    ${url}    ${pattern}
        IF    ${hit}    RETURN
        Go Back
        Sleep    0.3s
    END
    Location Should Match    ${pattern}

Open Naval Page
    [Documentation]    A naval page at a size set on desktop Chromium (no touch), light theme. Live: skips when the account
    ...                is sent away (no MEU/ARG naval role) or the page is refused.
    [Arguments]    ${path}    ${width}    ${height}    ${clock}=${NONE}    ${clock_runs}=${False}
    Open Supply Page    ${path}    ${width}    ${height}    touch=${False}    theme=light    clock=${clock}
    ...    clock_runs=${clock_runs}    what=${path}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${url}=    Get Location
        ${away}=    Evaluate    '/protected/naval' not in $url
        Skip If    ${away}    The live account is sent away from ${path} (no MEU/ARG naval role).
    END

Logstat Has No Usage
    [Documentation]    True on live or local when LOGSTAT's window note says no item has two counts in the window (so no daily
    ...                use, days of supply, run-out estimate or burn-down can be drawn); always False on the mock.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    ${False}
    ${none}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    10s    500ms    Execute Javascript
    ...    const n = document.querySelector('[data-slot="logstat-window-note"]'); if (!n || !/No item has two counts/.test(n.textContent)) throw new Error('no note'); return true;
    RETURN    ${none}

Skip If Logstat Has No Usage
    [Documentation]    Skips (live or local) when no item of the account's unit has two counts in LOGSTAT's window.
    [Arguments]    ${what}
    ${none}=    Logstat Has No Usage
    Skip If    ${none}    No item of this account's unit has two LOGSTAT counts in the window, so there is no ${what}.

Skip If Site Has No Gcss Data
    [Documentation]    Live or local: skips when the site holds no GCSS-MC extract of the kind ${what} reads (GET /gcss/summary
    ...                for units and service requests; GET /gcss/items/differences for items). Never on the mock.
    [Arguments]    ${what}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    IF    $what == 'items'
        ${r}=    Api Call    GET    /gcss/items/differences?offset=0&limit=1
        ${none}=    Evaluate    200 <= $r['status'] < 300 and isinstance($r.get('body'), dict) and not $r['body'].get('held')
    ELSE
        ${r}=    Api Call    GET    /gcss/summary
        ${none}=    Evaluate    200 <= $r['status'] < 300 and isinstance($r.get('body'), dict) and not $r['body'].get('customers') and not $r['body'].get('serviceRequests')
    END
    Skip If    ${none}    This site holds no GCSS-MC ${what} (no GCSS-MC extract connected in Data feeds).

