*** Settings ***
Documentation     Records, personnel, equipment and tags steps for the WP-08 suite (tests/e2e/e2e_records_tests.robot):
...               opening a records page at a size (mock seeds and roles in mock mode only; the live write backstop on
...               live), finding the live account's own records in the lists, old addresses that forward, file choosing
...               for the import pages, and reading the Excel workbook a download holds.
...               Reuses the page-reading steps of e2e_fleet_steps.resource (Node..., Row With Text, Toast Should Show,
...               Location Should Match, Search Param, Fill Field, Audit).
...               Live mode: the account's own roles; every write the records pages make is blocked (Block App Writes on
...               ${RECORDS_WRITES}) and a test ends with Records Writes Should Not Have Been Tried.
Library           OperatingSystem
Library           ./ExportFiles.py
Resource          e2e_fixtures.resource
Resource          e2e_shared_steps.resource
Resource          e2e_fleet_steps.resource

*** Variables ***
# Live backstop (non-GET only): vehicles (and their capabilities, availability, transfers, archive), a unit's vehicles,
# models and settings, units (add, change), people (and licences, MOS, transfers, archive), TAMCNs, models, valid model
# combinations, unit posture and assessment, the user's unit and account, admin accounts (a newcomer's unit), the
# export audit record, check-in and positions, tags, the catalogue's planning item (a LOGSTAT pick), availability,
# system settings, data feeds, plans and LOGSTAT saves, and the user's own saved settings. The POST searches
# (/logstat/definitions/search and /match, /transportation-requests/.../search) are reads and are not matched.
${RECORDS_WRITES}       /equipment(/|\\?|$)|/units/\\d+/(equipment|models|unitsettings|capacity-thresholds|tamcn-priority|notice-recipients|support-section|unit-clocks)|/units/\\d+(\\?|$)|/units/\\d+/\\d+(\\?|$)|/personnel|/licenses|/tamcns|/tamcn-models|/model-family|/model-type|/unit-command/|/user/\\d+/(unit|account|permission|settings)|/admin/accounts|/exports/record|/operations/assets/|/tags(/|\\?|$)|/catalogue/items/planning-item|/availability|/system/settings|/feeds|/plans(/|\\?|$)|/logstat(/update|/upload|\\?|$)|/transportation-requests(\\?|$)|/missions/\\d+(\\?|$)
${SSP_EXTRA}            ["SystemSupportPersonnel"]
${CHANGE_UNIT_EXTRA}    ["ChangeUnit"]
${IMPORT_FILES_DIR}     ${OUTPUT DIR}${/}e2e-records-files

*** Keywords ***
# ==============================================================================
# Opening a page
# ==============================================================================
Open Records Page
    [Documentation]    Opens the browser at a size with the runtime monitors (the page's fetches are read), blocks the
    ...                records writes on live, adds the mock seeds (a script, mock only) and goes to ${path} (none: stays
    ...                on about:blank). Mock roles and seeds are left out on live. Live: skips when GLADM refuses the page.
    ...                as_role_login: on the local stack, sign in as the demo login of ${roles} (Local Login For Roles).
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${extra_roles}=${NONE}    ${roles}=${NONE}
    ...    ${seeds}=${NONE}    ${what}=this page    ${touch}=${NONE}    ${theme}=${NONE}    ${reduced_motion}=${False}
    ...    ${writes}=${RECORDS_WRITES}    ${as_role_login}=${False}
    ${is_mock}=    Is Mock Mode
    ${role_login}=    Evaluate    $as_role_login and $TARGET == 'local' and $roles is not None
    IF    not ${is_mock} and not ${role_login}
        ${extra_roles}=    Set Variable    ${NONE}
        ${roles}=    Set Variable    ${NONE}
    END
    Open Sized    ${NONE}    ${width}    ${height}    touch=${touch}    roles=${roles}    extra_roles=${extra_roles}
    ...    theme=${theme}    runtime_monitors=${True}    as_role_login=${role_login}
    Live Should Not Write    ${writes}
    IF    ${is_mock} and $seeds is not None    Add CDP Init Script    ${seeds}
    IF    ${reduced_motion}    Set Reduced Motion    ${True}
    IF    $path is not None
        Goto E2E App    ${path}
        Skip If Live Page Denied    ${what}
    END

Records Writes Should Not Have Been Tried
    [Documentation]    Live: the page tried no write that the backstop stopped (what the test did stayed in the page). The
    ...                user's own saved settings (/user/{id}/settings) are blocked too but not counted.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${all}=    Get Captured Fetch Requests
    ${tried}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if (f.get('status') == -2 or f.get('error') == 'BlockedByTest') and not re.search(r'/user/\\d+/settings', f.get('url', ''))]
    ...    modules=re
    Should Be Empty    ${tried}    The page tried to write on the live site (stopped by the test's backstop): ${tried}

Main Heading Should Be
    [Documentation]    page.getByRole('main').getByRole('heading', {level: 1, name}) is visible (/regex/ or contains).
    [Arguments]    ${name}    ${timeout}=20    ${exact}=${False}
    Verify Role Element Visible    heading    ${name}    exact=${exact}    level=1    within=main    timeout=${timeout}

Old Address Should Forward
    [Documentation]    gotoApp(old): the address becomes ${url_regex} and main's level-1 heading is ${title}.
    [Arguments]    ${old}    ${url_regex}    ${title}    ${width}=1440    ${height}=900    ${extra_roles}=${NONE}
    Open Records Page    ${old}    ${width}    ${height}    extra_roles=${extra_roles}    what=${old}
    Location Should Match    ${url_regex}
    Skip If Live Page Denied    the page ${old} forwards to
    Main Heading Should Be    ${title}
    Records Writes Should Not Have Been Tried

# ==============================================================================
# The live account's own records
# ==============================================================================
Own Unit
    [Documentation]    The signed-in user's unit from GET /user: {id, name, shortName} only (nothing else of the account is
    ...                read into the log). None when the account has no unit.
    ${unit}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    fetch(base + '/user', {credentials: 'include'}).then((r) => r.json()).then((u) => { const n = u && u.unit; done(n ? {id: n.id, name: n.name, shortName: n.shortName} : null); }).catch(() => done(null));
    RETURN    ${unit}

Listed Record Ids
    [Documentation]    The ids of the records main links to under ${base} (e.g. protected/records/equipment), in page order,
    ...                at most ${limit}; waits up to 30 s for the first.
    [Arguments]    ${base}    ${limit}=10
    Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main a[href*="/${base}/"]    timeout=30s
    ${ids}=    Execute Javascript
    ...    const re = new RegExp('/' + arguments[0] + '/(\\\\d+)$'); const seen = [];
    ...    for (const a of document.querySelectorAll('main a[href]')) { const m = new URL(a.href).pathname.match(re); if (m && !seen.includes(m[1])) seen.push(m[1]); }
    ...    return seen.slice(0, arguments[1]);
    ...    ARGUMENTS    ${base}    ${limit}
    RETURN    ${ids}

First Listed Record Id
    [Documentation]    The first record ${list_path} links to under ${base}; skips (live) or fails (mock) when there is none.
    [Arguments]    ${list_path}    ${base}    ${what}
    Goto E2E App    ${list_path}
    Skip If Live Page Denied    ${what}
    ${ids}=    Listed Record Ids    ${base}    1
    ${is_mock}=    Is Mock Mode
    ${n}=    Get Length    ${ids}
    IF    ${n} == 0 and not ${is_mock}    Skip    The live ${what} lists no record.
    Should Not Be Empty    ${ids}    ${what} lists no record.
    RETURN    ${ids}[0]

Open First Listed Record Where
    [Documentation]    Live: opens the records ${list_path} links to under ${base} one by one (up to ${limit}, with ${query}
    ...                added) and stops at the first for which the JS check returns true; skips when none does. Read-only.
    [Arguments]    ${list_path}    ${base}    ${check_js}    ${what}    ${limit}=10    ${query}=${EMPTY}
    Goto E2E App    ${list_path}
    Skip If Live Page Denied    ${list_path}
    ${ids}=    Listed Record Ids    ${base}    ${limit}
    FOR    ${id}    IN    @{ids}
        Goto E2E App    ${base}/${id}${query}
        Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main h1    timeout=15s
        ${hit}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    6s    500ms    Mission Check Should Pass    ${check_js}
        IF    ${hit}    RETURN    ${id}
    END
    Skip    None of the first ${limit} live records under ${base} has ${what}.

# ==============================================================================
# Reading the page
# ==============================================================================
Main Exact Text Count
    [Documentation]    getByRole('main').getByText(text, {exact: true}).and(':not(option)'): shown elements, options left out.
    [Arguments]    ${text}
    ${n}=    Execute Javascript
    ...    const m = document.querySelector('main'); if (!m) return 0;
    ...    const norm = (el) => (el.textContent || '').replace(/\\s+/g, ' ').trim();
    ...    const hit = (el) => norm(el) === arguments[0];
    ...    return [...m.querySelectorAll('*')].filter((el) => el.tagName !== 'OPTION' && !el.closest('option') && hit(el) && ![...el.children].some(hit) && el.getClientRects().length > 0).length;
    ...    ARGUMENTS    ${text}
    RETURN    ${n}

Main Exact Text Count Should Be
    [Arguments]    ${text}    ${count}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Main Exact Text Count Is    ${text}    ${count}

Main Exact Text Count Is
    [Arguments]    ${text}    ${count}
    ${n}=    Main Exact Text Count    ${text}
    Should Be Equal As Integers    ${n}    ${count}    ${n} shown elements in main read "${text}", not ${count}.

Accessible Description
    [Documentation]    The element's accessible description: the text of its aria-describedby elements, spaces collapsed.
    [Arguments]    ${element}
    ${text}=    Execute Javascript
    ...    const ids = (arguments[0].getAttribute('aria-describedby') || '').split(/\\s+/).filter(Boolean);
    ...    return ids.map((id) => { const n = document.getElementById(id); return n ? n.textContent : ''; }).join(' ').replace(/\\s+/g, ' ').trim();
    ...    ARGUMENTS    ${element}
    RETURN    ${text}

Accessible Description Should Match
    [Arguments]    ${element}    ${pattern}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Accessible Description Matches    ${element}    ${pattern}

Accessible Description Matches
    [Arguments]    ${element}    ${pattern}
    ${text}=    Accessible Description    ${element}
    Should Match Regexp    ${text}    ${pattern}

Inner Overflow Of Main
    [Documentation]    The widest sideways overflow of any box on the page or in main, in px (sr-only boxes left out).
    ${over}=    Execute Javascript
    ...    return Math.max(0, ...[document.documentElement, ...document.querySelectorAll('main, main *')]
    ...      .filter((e) => e === document.documentElement || e.getBoundingClientRect().width > 1)
    ...      .map((e) => e.scrollWidth - e.clientWidth));
    RETURN    ${over}

Inner Overflow Of Main Should Be Zero
    ${over}=    Inner Overflow Of Main
    Should Be True    ${over} <= 0    Something in main is ${over}px wider than its box.

Element Overflow Height
    [Documentation]    scrollHeight - clientHeight of the element (what it would scroll by itself).
    [Arguments]    ${element}
    ${over}=    Execute Javascript    return arguments[0].scrollHeight - arguments[0].clientHeight;    ARGUMENTS    ${element}
    RETURN    ${over}

Press Escape
    Press Key Combo    Escape

Close Dialog With Cancel Or Escape
    [Documentation]    Live: leaves a dialog without its write (Cancel when it has one, else Escape) and waits for it to go.
    [Arguments]    ${dialog}
    ${cancel}=    Count Role Elements    button    Cancel    exact=${True}    within=${dialog}
    IF    ${cancel} > 0
        Click Role Element    button    Cancel    exact=${True}    within=${dialog}
    ELSE
        Press Escape
    END
    # A sheet with typed changes may ask first: leave it without saving (Discard / Leave), never Save.
    ${ask}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    2s    250ms    Discard Question Shown
    IF    ${ask}
        Click Role Element    button    /^(Discard|Leave|Close without saving|Don't save)/    within=[role="alertdialog"]
    END
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}

Discard Question Shown
    ${n}=    Count Role Elements    button    /^(Discard|Leave|Close without saving|Don't save)/    within=[role="alertdialog"]
    Should Be True    ${n} > 0

Element Should Be Gone
    [Documentation]    toBeHidden / toHaveCount(0) for an element found earlier: detached or not shown.
    [Arguments]    ${element}
    # A removed element cannot even be handed to the page (stale): that is gone too.
    TRY
        ${shown}=    Execute Javascript
        ...    const el = arguments[0]; return !!el && el.isConnected && el.getClientRects().length > 0;
        ...    ARGUMENTS    ${element}
    EXCEPT    *StaleElementReference*    type=GLOB
        RETURN
    END
    Should Not Be True    ${shown}    The element is still shown.

# ==============================================================================
# Files
# ==============================================================================
Choose Import File
    [Documentation]    setInputFiles: writes ${content} to a file named ${name} (a folder per test) and chooses it in the file
    ...                field labelled ${label}. \\n in ${content} is a new line.
    [Arguments]    ${label}    ${name}    ${content}
    ${dir}=    Set Variable    ${IMPORT_FILES_DIR}${/}${TEST NAME}
    Create Directory    ${dir}
    ${text}=    Evaluate    $content.replace('\\\\n', '\\n')
    Create File    ${dir}${/}${name}    ${text}
    ${input}=    Labelled Control    main    ${label}
    Choose File    ${input}    ${dir}${/}${name}

Choose Binary Import File
    [Documentation]    As Choose Import File, for bytes (e.g. "PK", a stand-in spreadsheet the mock reads by its name).
    [Arguments]    ${label}    ${name}    ${content}
    ${dir}=    Set Variable    ${IMPORT_FILES_DIR}${/}${TEST NAME}
    Create Directory    ${dir}
    Create Binary File    ${dir}${/}${name}    ${content}
    ${input}=    Labelled Control    main    ${label}
    Choose File    ${input}    ${dir}${/}${name}
