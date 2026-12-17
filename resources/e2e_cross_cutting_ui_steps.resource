*** Settings ***
Documentation     Cross-cutting UI steps for the WP-15 suite (tests/e2e/e2e_cross_cutting_ui_tests.robot): opening a page
...               at a size (mock seeds in mock mode only; client-side stand-ins for the site's switches where the spec
...               turns on a mock switch; the live write backstop on live), the layout sweep (resources/LayoutSweep.py
...               with resources/testdata/layout_sweep.json), boxes and scroll boxes measured in the page, the maps the
...               page makes (window.__gladmMaps) and the account's own records found in its lists.
...               Live mode: the account's own roles and data; every write these pages make is blocked (Block App Writes
...               on ${UI_WRITES}) and a test ends with Ui Writes Should Not Have Been Tried.
Library           OperatingSystem
Library           ./LayoutSweep.py
Resource          e2e_fixtures.resource
Resource          e2e_shared_steps.resource
Resource          e2e_local_data.resource

*** Variables ***
# Live backstop (non-GET only): requests and their actions, missions, plans (Plan the move, the trip planner), feedback,
# the export audit record, user settings and accounts, routing (threat areas, networks), LOGSTAT, unit writes, admin and
# system writes, watch logs, naval and RA writes. The searches these pages read with a POST (/transportation-requests/search,
# /missions/search) are not matched.
${UI_WRITES}            /transportation-requests(/\\d+|/bulk|\\?|$)|/missions(/\\d+|/bulk|\\?|$)|/plans(/|\\?|$)|/feedback|/exports/record|/user/\\d+/|/admin/|/routing/(threat-areas|threat-settings|route-choices/\\d+/pick)|/route-networks/|/logstat|/units/\\d+/|/system/(settings|features|instances)|/watchlogs|/naval/|/ra(/|\\?|$)|/me/
${SWEEP_DATA}           ${CURDIR}/testdata/layout_sweep.json
# LAYOUT_SWEEP=full sweeps every viewport; quick sweeps the phone only (the width that breaks most), as the spec's
# LAYOUT_SWEEP. Live defaults to quick: a full sweep is some 2,000 page visits on the account's gateway limit.
${LAYOUT_SWEEP}         ${{ 'quick' if $TARGET == 'live' else 'full' }}
# LAYOUT_SWEEP_ROUTES=<regex>: sweep only the matching routes (as the spec's).
${LAYOUT_SWEEP_ROUTES}    ${EMPTY}
# Seconds between pages on live (the gateway's per-account limit); none on local (demo.* is exempt) and mock.
${LAYOUT_SWEEP_PAUSE}     ${{ 1.0 if $TARGET == 'live' else 0 }}
# The site's switches as an admin would set them, answered in the page (a client-side stand-in; nothing is saved):
# GET /system/features with enableSimplifiedNavigation on. Mock mode uses the mock's own switch instead.
${SIMPLIFIED_UI_JS}     (function () { const real = window.fetch.bind(window); window.fetch = async function (input, init) {
...                     const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
...                     const res = await real(input, init);
...                     if (!/\\/system\\/features(\\?|$)/.test(url) || !res.ok) return res;
...                     let flags = []; try { flags = await res.clone().json(); } catch (e) { return res; }
...                     if (!Array.isArray(flags)) return res;
...                     const out = flags.filter((f) => f.name !== 'enableSimplifiedNavigation').concat([{ id: 0, name: 'enableSimplifiedNavigation', enabled: true }]);
...                     return new Response(JSON.stringify(out), { status: 200, headers: { 'Content-Type': 'application/json' } }); }; })();
${MOCK_SIMPLIFIED_SEED}    localStorage.setItem('gladm.mock.features', JSON.stringify({ enableSimplifiedNavigation: true }));
# Each map the page makes is kept on the window (the app pushes its maps onto window.__gladmMaps when it is there).
${WATCH_MAPS_JS}        window.__gladmMaps = [];
${MOUSE_POINTER_JS}     (() => { const real = window.matchMedia.bind(window); const fine = /\\((any-)?(hover: hover|pointer: fine)\\)/;
...                     window.matchMedia = (q) => { const m = real(q); if (!fine.test(q) || /coarse|none/.test(q)) return m;
...                     return {matches: true, media: q, onchange: null, addListener() {}, removeListener() {}, addEventListener() {}, removeEventListener() {}, dispatchEvent() { return false; }}; }; })();

*** Keywords ***
# ==============================================================================
# Opening a page
# ==============================================================================
Open Ui Page
    [Documentation]    Opens the browser at a size with the runtime monitors (the page's fetches are read), blocks the
    ...                writes of ${UI_WRITES} on live, adds ${seeds} (mock only: mock seeds) and ${scripts} (every target:
    ...                client-side scripts such as Simplified Ui Script), and goes to ${path} (none: stays on the landing).
    ...                Mock roles and extra roles are left out on live and local (local: as_role_login signs in as the
    ...                demo login of ${roles}). ${touch}: none = below 768 (the phone project); the specs that set their
    ...                sizes on desktop Chromium pass ${False}. Live: skips when GLADM refuses the page. ${local_writes}: a
    ...                test that writes through the page on local (it stops before the write on live) is not blocked there.
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${touch}=${NONE}    ${theme}=${NONE}    ${roles}=${NONE}
    ...    ${extra_roles}=${NONE}    ${seeds}=${NONE}    ${scripts}=${NONE}    ${what}=this page    ${as_role_login}=${False}
    ...    ${reduced_motion}=${False}    ${today_job}=${NONE}    ${local_writes}=${False}
    ${is_mock}=    Is Mock Mode
    ${local_user}=    Set Variable    ${NONE}
    IF    ${as_role_login} and $TARGET == 'local' and $roles is not None
        ${local_user}=    Local Login For Roles    ${roles}
    END
    IF    not ${is_mock}
        ${roles}=    Set Variable    ${NONE}
        ${extra_roles}=    Set Variable    ${NONE}
        ${today_job}=    Set Variable    ${NONE}
    END
    IF    $touch is None
        ${touch}=    Evaluate    int($width) < 768
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${roles}
    ...    extra_roles=${extra_roles}    theme=${theme}    reduced_motion=${reduced_motion}    today_job=${today_job}
    ...    runtime_monitors=${True}    local_user=${local_user}
    IF    not (${local_writes} and $TARGET == 'local')    Live Should Not Write    ${UI_WRITES}
    IF    ${is_mock} and $seeds is not None    Add CDP Init Script    ${seeds}
    IF    $scripts is not None    Add CDP Init Script    ${scripts}
    IF    $path is not None    Go Ui Page    ${path}    ${what}

Go Ui Page
    [Documentation]    page.goto(path) + waitForLoaderDismissed in an open test. Live: skips when GLADM refuses the page.
    [Arguments]    ${path}    ${what}=this page
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${what}

Simplified Ui Scripts
    [Documentation]    The script that turns on the simplified UI (enableSimplifiedNavigation) for this browser: the mock's
    ...                switch in mock mode, the client-side stand-in for the site's switch elsewhere (nothing is saved).
    ${is_mock}=    Is Mock Mode
    ${script}=    Set Variable If    ${is_mock}    ${MOCK_SIMPLIFIED_SEED}    ${SIMPLIFIED_UI_JS}
    RETURN    ${script}

Ui Writes Should Not Have Been Tried
    [Documentation]    Live: the page tried no write that the backstop stopped. The user's own saved settings
    ...                (/user/{id}/settings) are blocked too but not counted.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${all}=    Get Captured Fetch Requests
    ${tried}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if (f.get('status') == -2 or f.get('error') == 'BlockedByTest') and not re.search(r'/user/\\d+/settings', f.get('url', ''))]
    ...    modules=re
    Should Be Empty    ${tried}    The page tried to write on the live site (stopped by the test's backstop): ${tried}

Ui Live Stops Here
    [Documentation]    Live: what follows writes. Checks that no write was tried and ends the test as passed. Mock and
    ...                local: carry on.
    [Arguments]    ${what}
    ${live}=    Is Live Mode
    IF    not ${live}    RETURN
    Ui Writes Should Not Have Been Tried
    Pass Execution    Live stops before ${what} (a server write); the rest runs on local and mock.

Is Phone Width
    [Arguments]    ${width}
    ${phone}=    Evaluate    int($width) < 640
    RETURN    ${phone}

No Side Scroll
    [Documentation]    document.documentElement.scrollWidth - innerWidth <= 0 (the specs' noSideScroll).
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 0    The page scrolls sideways by ${over}px.

# ==============================================================================
# The layout sweep
# ==============================================================================
Sweep Layout
    [Documentation]    layout-sweep.spec.ts: one part (${part} of the viewport's parts) of the sweep at ${viewport}. Opens the
    ...                browser at the viewport (touch for tablet and phone, as the spec's isMobile contexts), signed in,
    ...                with the runtime monitors (console errors) and the live write backstop, and sweeps the part's routes
    ...                (Sweep Layout Part). Fails on findings the allowlist does not cover, and in mock mode on allowlist
    ...                entries that no longer match.
    [Arguments]    ${viewport}    ${part}
    IF    $LAYOUT_SWEEP == 'quick' and $viewport != 'phone'
        Skip    LAYOUT_SWEEP=quick sweeps the phone only (the default on live, for the gateway's limit; --variable LAYOUT_SWEEP:full sweeps every viewport).
    END
    ${data}=    Evaluate    json.load(open($SWEEP_DATA, encoding='utf-8'))    modules=json
    ${width}    ${height}    ${mobile}=    Set Variable    @{data}[viewports][${viewport}]
    ${routes}=    Layout Sweep Routes    ${SWEEP_DATA}    ${viewport}    ${part}    ${TARGET}    ${LAYOUT_SWEEP_ROUTES}
    Skip If    not $routes    No route of this part matches LAYOUT_SWEEP_ROUTES (${LAYOUT_SWEEP_ROUTES}).
    # Mock: the map tiles are answered with a plain tile (the spec's stubMapTiles); local and live load their own.
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${mobile}    runtime_monitors=${True}
    ...    fixed_map_tiles=${True}
    Live Should Not Write    ${UI_WRITES}
    Goto E2E App    protected/today
    ${result}=    Sweep Layout Part    ${SWEEP_DATA}    ${viewport}    ${part}    ${TARGET}    only=${LAYOUT_SWEEP_ROUTES}
    ...    pause=${LAYOUT_SWEEP_PAUSE}    output_dir=${OUTPUT DIR}${/}layout-sweep
    ${n}=    Get Length    ${result}[visits]
    Log    ${n} page checks in part ${part} at ${viewport}.
    Ui Writes Should Not Have Been Tried
    Should Be Empty    ${result}[unexpected]    Layout findings not in the allowlist (resources/testdata/layout_sweep.json): ${result}[unexpected]
    Should Be Empty    ${result}[stale]    Allowlist entries that no longer fail (the fix landed: delete them): ${result}[stale]

# ==============================================================================
# Shared checks
# ==============================================================================
Account Roles
    [Documentation]    The signed-in account's role names (GET /roles).
    ${reply}=    Api Call    GET    /roles
    Should Be Equal As Integers    ${reply}[status]    200    GET /roles: ${reply}[body]
    ${names}=    Evaluate    [r.get('name') or r.get('roleName') or '' for r in $reply['body']]
    RETURN    ${names}

Skip Unless Account Has Roles
    [Documentation]    Local and live: skips unless the account has every role in @{roles} (a "|" in one means any of
    ...                them). Mock: the test's role seed gives them.
    [Arguments]    @{roles}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${mine}=    Account Roles
    FOR    ${role}    IN    @{roles}
        ${any}=    Evaluate    bool(set($role.split('|')) & set($mine))
        Skip If    not ${any}    The ${TARGET} account does not have the role ${role}, which this check is about.
    END

Unit Settings Zone Script
    [Documentation]    A script for the page (before it loads) that answers the unit's settings (GET /units/{id}/unitsettings)
    ...                with ${zone} as the unit's time zone (null: none), as Unit settings would give it; nothing is saved.
    [Arguments]    ${zone}
    ${value}=    Evaluate    json.dumps($zone)    modules=json
    ${js}=    Catenate    SEPARATOR=\n
    ...    (function () { const real = window.fetch.bind(window); window.fetch = async function (input, init) {
    ...    const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
    ...    const method = ((init && init.method) || (input && input.method) || 'GET').toUpperCase();
    ...    const res = await real(input, init);
    ...    if (method !== 'GET' || !/\\/units\\/\\d+\\/unitsettings(\\?|$)/.test(url) || !res.ok) return res;
    ...    let body; try { body = await res.clone().json(); } catch (e) { return res; }
    ...    body = { ...body, settings: { ...(body.settings || {}), timeZone: ${value} } };
    ...    return new Response(JSON.stringify(body), { status: 200, headers: { 'Content-Type': 'application/json' } }); }; })();
    RETURN    ${js}

Box Of
    [Documentation]    The element's getBoundingClientRect (x, y, width, height, right, bottom), or None when it has no box.
    [Arguments]    ${element}
    ${box}=    Execute Javascript
    ...    const r = arguments[0].getBoundingClientRect(); return r.width || r.height ? {x: r.x, y: r.y, width: r.width, height: r.height, right: r.right, bottom: r.bottom} : null;
    ...    ARGUMENTS    ${element}
    RETURN    ${box}

Is Shown
    [Documentation]    Playwright's isVisible: the element has a box and is not visibility: hidden.
    [Arguments]    ${element}
    ${shown}=    Execute Javascript
    ...    const el = arguments[0]; return !!el && el.isConnected && el.getClientRects().length > 0 && getComputedStyle(el).visibility !== 'hidden';
    ...    ARGUMENTS    ${element}
    RETURN    ${shown}

First Shown
    [Documentation]    The first shown element matching ${css} (waits up to ${timeout}), or None.
    [Arguments]    ${css}    ${timeout}=15s
    ${status}    ${el}=    Run Keyword And Ignore Error    Wait Until Keyword Succeeds    ${timeout}    250ms    Find First Shown    ${css}
    IF    $status != 'PASS'    RETURN    ${NONE}
    RETURN    ${el}

Find First Shown
    [Arguments]    ${css}
    ${el}=    Execute Javascript
    ...    return [...document.querySelectorAll(arguments[0])].find((e) => e.getClientRects().length > 0 && getComputedStyle(e).visibility !== 'hidden') || null;
    ...    ARGUMENTS    ${css}
    Should Not Be Equal    ${el}    ${None}
    RETURN    ${el}

Element Should Become Hidden
    [Documentation]    toBeHidden: gone from the page or without a box (a stale element counts as gone).
    [Arguments]    ${element}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Element Is Hidden Now    ${element}

Element Is Hidden Now
    [Arguments]    ${element}
    ${status}    ${shown}=    Run Keyword And Ignore Error    Is Shown    ${element}
    IF    $status != 'PASS'    RETURN
    Should Not Be True    ${shown}    The element is still shown.

Url Query Param
    [Arguments]    ${name}
    ${value}=    Execute Javascript    return new URL(location.href).searchParams.get(arguments[0]);    ARGUMENTS    ${name}
    RETURN    ${value}

Location Should Match
    [Arguments]    ${pattern}    ${timeout}=20
    Wait For Url Pattern    ${pattern}    timeout=${timeout}

Key Down
    [Documentation]    keyboard.down: one keydown of a letter key (held until Key Up), to the focused element.
    [Arguments]    ${letter}
    ${code}=    Evaluate    ord($letter.upper())
    Execute CDP Command    Input.dispatchKeyEvent    ${{ {'type': 'keyDown', 'key': $letter, 'code': 'Key' + $letter.upper(), 'text': $letter, 'unmodifiedText': $letter, 'windowsVirtualKeyCode': $code} }}

Key Up
    [Arguments]    ${letter}
    ${code}=    Evaluate    ord($letter.upper())
    Execute CDP Command    Input.dispatchKeyEvent    ${{ {'type': 'keyUp', 'key': $letter, 'code': 'Key' + $letter.upper(), 'windowsVirtualKeyCode': $code} }}

Press Letter
    [Documentation]    keyboard.press of one letter key (down and up) to the focused element.
    [Arguments]    ${letter}
    Key Down    ${letter}
    Key Up    ${letter}

Open Today View
    [Documentation]    Home on its Today view (the mock user's seeded home view; a real account may land on All areas).
    Go Ui Page    protected/today?view=today    Today
    ${areas}=    Count Role Elements    radio    Today    exact=${True}    within=main
    IF    ${areas} > 0
        ${checked}=    Get Role Element Attribute    radio    Today    aria-checked    exact=${True}    within=main
        IF    $checked != 'true'    Click Role Element    radio    Today    exact=${True}    within=main
    END

# ==============================================================================
# b59-friction
# ==============================================================================
Check Watch Officer G4 Map
    [Documentation]    A watch officer who is also a G-4 starts with the weather off; a pick in Moving now closes the list.
    ...                Local and live: the account needs the watch officer role and a G-4 role, and a vehicle moving now.
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/map    ${width}    ${height}    extra_roles=["WATCHOFFICER", "MEFG4MANAGER"]
    ...    seeds=localStorage.removeItem('gladm.today.job.mock.user');    what=the Operations map
    Skip Unless Account Has Roles    WATCHOFFICER    MEFG4MANAGER|MSCG4MANAGER
    ${chip}=    Wait For Role Element    button    /^Moving now \\(\\d+\\)/    timeout=20
    Verify Element Does Not Contain Text    body    Weather key:
    Click Element    ${chip}
    ${row}=    First Shown    [data-slot=mover-row], [data-slot=out-row]
    ${is_mock}=    Is Mock Mode
    IF    $row is None and not ${is_mock}
        Ui Writes Should Not Have Been Tried
        Skip    No vehicle is moving now on the ${TARGET} site (Moving now lists none), so there is nothing to pick.
    END
    Should Not Be Equal    ${row}    ${None}    Moving now lists nothing.
    Click Element    ${row}
    Attribute Should Become    ${chip}    aria-expanded    false
    Element Should Become Hidden    ${row}
    Ui Writes Should Not Have Been Tried

Check Bell Mark All Read Clear Of Sheet Buttons
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/today    ${width}    ${height}
    Click Role Element    button    /^Notifications/
    ${is_mock}=    Is Mock Mode
    ${has}=    Run Keyword And Return Status    Verify Role Element Visible    button    Mark all read    exact=${True}    timeout=10
    IF    not ${has} and not ${is_mock}
        Skip    The ${TARGET} account has no unread notification, so the bell shows no Mark all read.
    END
    ${mark}=    Wait For Role Element    button    Mark all read    exact=${True}
    ${expand}=    Count Role Elements    button    Expand    exact=${True}
    IF    ${expand} > 0
        ${a}=    Box Of    ${mark}
        ${e}=    Wait For Role Element    button    Expand    exact=${True}
        ${b}=    Box Of    ${e}
        Should Be True    $a and $b and $a['right'] <= $b['x']    Mark all read ${a} under Expand ${b}
    END
    Ui Writes Should Not Have Been Tried

# ==============================================================================
# clear-filters-button
# ==============================================================================
Check Clear Filters Button
    [Documentation]    A search that matches nothing turns a filter on; every shown Clear filters is the bordered button
    ...                (or the phone's icon-only X, named Clear filters), 44 px tall; the first clears the search.
    [Arguments]    ${path}    ${what}    ${width}    ${height}
    Open Ui Page    ${path}?q=zzqqxx    ${width}    ${height}    what=${what}
    Wait Until Keyword Succeeds    20s    250ms    Clear Filters With Words Shown
    ${buttons}=    Clear Filters Buttons
    ${with_text}=    Set Variable    ${0}
    FOR    ${b}    IN    @{buttons}
        IF    not ${b}[shown]    CONTINUE
        IF    $b['text'] == 'Clear filters'
            ${with_text}=    Evaluate    ${with_text} + 1
            Should Be True    ${b}[border] > 0    ${what}: a worded Clear filters has no border (${b}).
        ELSE
            Should Be Equal    ${b}[text]    ${EMPTY}    ${what}: a Clear filters button with other words: ${b}
            Should Be Equal    ${b}[aria]    Clear filters
        END
        Should Be True    ${b}[height] >= 43    ${what}: a Clear filters ${b}[height]px tall (under 44).
    END
    Should Be True    ${with_text} > 0
    ${q}=    Url Query Param    q
    Should Be Equal    ${q}    zzqqxx
    Click Role Element    button    Clear filters    exact=${True}    within=main
    Wait Until Keyword Succeeds    10s    250ms    Query Param Should Be Gone    q
    Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    button    Clear filters    0    main
    Ui Writes Should Not Have Been Tried

Clear Filters Buttons
    ${buttons}=    Execute Javascript
    ...    return [...document.querySelectorAll('main button')].filter((b) => ((b.getAttribute('aria-label') || b.innerText || '').replace(/\\s+/g, ' ').trim()) === 'Clear filters').map((b) => ({shown: b.getClientRects().length > 0 && getComputedStyle(b).visibility !== 'hidden', text: (b.innerText || '').trim(), aria: b.getAttribute('aria-label'), border: parseFloat(getComputedStyle(b).borderTopWidth), height: b.getBoundingClientRect().height}));
    RETURN    ${buttons}

Clear Filters With Words Shown
    ${buttons}=    Clear Filters Buttons
    ${worded}=    Evaluate    [b for b in $buttons if b['shown'] and b['text'] == 'Clear filters']
    Should Not Be Empty    ${worded}    No worded Clear filters is shown yet.

Query Param Should Be Gone
    [Arguments]    ${name}
    ${v}=    Url Query Param    ${name}
    Should Be Equal    ${v}    ${None}

# ==============================================================================
# date-picker-jump
# ==============================================================================
Check Date Picker Jump
    [Documentation]    The calendar's year and month are buttons that open a list to jump to (feedback #36), on Add
    ...                personnel's Date of birth. Nothing is saved.
    Open Ui Page    protected/records/personnel/new    roles=["GENERALUSER", "UNITSUPERVISOR"]    what=Add personnel
    ${box}=    Wait For Role Element    textbox    Date of birth    exact=${True}    timeout=20
    Fill Role Element    textbox    Date of birth    10 Oct 2026    exact=${True}
    Press Keys    ${NONE}    TAB
    Click Role Element    button    /^Choose date, Saturday 10 October 2026/
    ${calendar}=    Set Variable    css:[data-slot=date-field-calendar]
    Verify Role Element Visible    grid    October 2026    exact=${True}    within=[data-slot=date-field-calendar]
    Click Role Element    button    2026, choose a year    exact=${True}    within=[data-slot=date-field-calendar]
    Verify Role Element Visible    group    Years    exact=${True}    within=[data-slot=date-field-calendar]
    Click Role Element    button    2031    exact=${True}    within=[data-slot=date-field-calendar]
    Verify Role Element Visible    group    Months of 2031    exact=${True}    within=[data-slot=date-field-calendar]
    Click Role Element    button    Mar    exact=${True}    within=[data-slot=date-field-calendar]
    Click Role Element    button    Monday 10 March 2031    exact=${True}    within=[data-slot=date-field-calendar]
    Field Value Should Be    ${box}    10 Mar 2031
    Ui Writes Should Not Have Been Tried

# ==============================================================================
# double-scroll
# ==============================================================================
Dialog Scrollers
    [Documentation]    Every box in the open dialog that scrolls (content taller than the box): tag[role or aria-label].
    ${s}=    Execute Javascript
    ...    return Array.from(document.querySelectorAll('[role=dialog], [role=dialog] *')).filter((el) => /(auto|scroll)/.test(getComputedStyle(el).overflowY) && el.scrollHeight > el.clientHeight + 1).map((el) => `\${el.tagName.toLowerCase()}[\${el.getAttribute('role') ?? el.getAttribute('aria-label') ?? ''}]`);
    RETURN    ${s}

Dialog Sideways Scrollers
    ${s}=    Execute Javascript
    ...    return Array.from(document.querySelectorAll('[role=dialog], [role=dialog] *')).filter((el) => /(auto|scroll)/.test(getComputedStyle(el).overflowX) && el.scrollWidth > el.clientWidth + 1).map((el) => `\${el.tagName.toLowerCase()}[\${el.getAttribute('role') ?? ''}] +\${el.scrollWidth - el.clientWidth}px`);
    RETURN    ${s}

Open Book Values
    [Documentation]    Model capabilities, models where the unit differs: Change your unit's values for MK25 (mock), or for
    ...                the first listed model (local and live: where the unit differs, else any). Returns the dialog.
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/records/catalog/capabilities?differs=true    ${width}    ${height}    what=Model capabilities
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Click Role Element    button    Change your unit's values for MK25    exact=${True}    within=main
        ${dialog}=    Wait For Role Element    dialog    Book values for MK25    exact=${True}
        Settle Animations
        RETURN    ${dialog}
    END
    ${has}=    Run Keyword And Return Status    Verify Role Element Visible    button    /^Change your unit's values for /    within=main    timeout=15
    IF    not ${has}
        Go Ui Page    protected/records/catalog/capabilities    Model capabilities
        ${has}=    Run Keyword And Return Status    Verify Role Element Visible    button    /^Change your unit's values for /    within=main    timeout=15
        Skip If    not ${has}    The ${TARGET} account may not change its unit's book values (no Change your unit's values button).
    END
    Click Role Element    button    /^Change your unit's values for /    within=main
    ${dialog}=    Wait For Role Element    dialog    /^Book values for /
    Settle Animations
    RETURN    ${dialog}

Check Book Values Only The Form Scrolls
    [Arguments]    ${width}    ${height}
    Open Book Values    ${width}    ${height}
    ${s}=    Dialog Scrollers
    Should Be Equal    ${s}    ${{ ['form[]'] }}
    Ui Writes Should Not Have Been Tried

Check Book Values Nothing Sideways
    [Arguments]    ${width}    ${height}
    Open Book Values    ${width}    ${height}
    ${s}=    Dialog Sideways Scrollers
    Should Be Empty    ${s}    Boxes in the dialog scroll sideways: ${s}
    Ui Writes Should Not Have Been Tried

Check Pair Vehicles Sheet Does Not Scroll
    [Documentation]    Half the screen's height: the form scrolls, the side sheet around it never does (#1188). Nothing is
    ...                saved.
    [Arguments]    ${width}    ${height}
    ${half}=    Evaluate    round(int($height) / 2)
    Open Ui Page    protected/records/pairings    ${width}    ${half}    touch=${False}    what=Pairings
    ${can}=    Run Keyword And Return Status    Verify Role Element Visible    button    Pair vehicles    exact=${True}    timeout=15
    ${is_mock}=    Is Mock Mode
    IF    not ${can} and not ${is_mock}    Skip    The ${TARGET} account may not pair vehicles (no Pair vehicles button).
    Click Role Element    button    Pair vehicles    exact=${True}
    ${sheet}=    Wait For Role Element    dialog    Pair vehicles    exact=${True}
    Verify Role Element Visible    combobox    /Trailer or module/    within=${sheet}
    Settle Animations
    ${s}=    Dialog Scrollers
    ${others}=    Evaluate    [x for x in $s if not x.startswith('form')]
    Should Be Empty    ${others}    Boxes other than the form scroll: ${s}
    Ui Writes Should Not Have Been Tried

Check Assign Drivers Only The List Scrolls
    [Documentation]    New mission from a TMR, Create mission, one load, Assign drivers: only the suggestion list scrolls,
    ...                and it stays inside the dialog (#1146). Local: a TMR and mission of the test's own, deleted after.
    [Arguments]    ${width}    ${height}
    Ui Open New Mission For Own TMR    ${width}    ${height}
    Ui Create Mission From The Wizard
    Click Role Element    button    Add trucks    within=main
    ${trucks}=    Wait For Role Element    dialog    Add trucks    exact=${True}
    ${fits}=    Wait For Role Element    list    Fits this cargo    exact=${True}    within=${trucks}    timeout=20
    Click Role Element    checkbox    within=${fits}
    Click Role Element    button    Add 1 load    exact=${True}    within=${trucks}
    Verify Role Element Hidden    dialog    Add trucks    exact=${True}
    Click Role Element    button    Assign drivers    exact=${True}    within=main
    ${crews}=    Wait For Role Element    dialog    Assign drivers    exact=${True}
    Click Role Element    combobox    /^A-driver of/    within=${crews}
    ${list}=    Wait For Role Element    listbox    within=${crews}
    Verify Role Element Visible    option    within=${list}
    Settle Animations
    ${s}=    Dialog Scrollers
    Should Be Equal    ${s}    ${{ ['ul[listbox]'] }}
    ${box}=    Box Of    ${list}
    ${dialog}=    Box Of    ${crews}
    Should Be True    $box['y'] >= $dialog['y'] and $box['bottom'] <= $dialog['bottom'] + 1    The suggestion list (${box}) is not inside the dialog (${dialog}).

Ui Open New Mission For Own TMR
    [Documentation]    Mock: New mission from fixture TMR 6003. Local (writes allowed): demo.all's own TMR (its 1st
    ...                Platoon's, supported by its company), submitted and acknowledged, so its company may plan it; then
    ...                New mission from it (as WP-03's Open New Mission For A TMR Of This Test).
    [Arguments]    ${width}=1440    ${height}=900
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Ui Page    protected/missions/new?tmr=6003    ${width}    ${height}
        RETURN
    END
    Require Mock Or Local    Builds a mission on one of the account's own TMRs (creates the mission, a load and its crew); live has no TMR of the test's own to plan.
    Require Writable Target
    Open Ui Page    ${NONE}    ${width}    ${height}    local_writes=${True}
    ${platoon}=    Set Variable    {"id": ${LOCAL_MY_PLATOON_ID}}
    ${tmr}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${platoon}    originatingUnit=${platoon}
    ...    createdByUnit=${platoon}    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}
    Take Request Steps    ${tmr}    SUBMIT    ACKNOWLEDGE
    Goto E2E App    protected/missions/new?tmr\=${tmr}

Ui Create Mission From The Wizard
    [Documentation]    Walks New mission (hours and destination when empty) and creates it; local: the mission goes to
    ...                the teardown's cleanup.
    FOR    ${i}    IN RANGE    4
        ${create}=    Count Role Elements    button    Create mission    within=main
        IF    ${create} > 0    BREAK
        ${hours}=    Count Role Elements    spinbutton    /Takes \\(hours\\)/    within=main
        IF    ${hours} > 0
            ${value}=    Get Role Element Attribute    spinbutton    /Takes \\(hours\\)/    value    within=main
            IF    $value == ''    Fill Role Element    spinbutton    /Takes \\(hours\\)/    4    within=main
        END
        Fill Empty Mission Contact Fields
        ${where}=    Count Role Elements    combobox    /^Destination/    within=main
        IF    ${where} > 0
            ${value}=    Get Role Element Attribute    combobox    /^Destination/    value    within=main
            IF    $value == ''
                Fill Role Element    combobox    /^Destination/    Camp Wilson    within=main
                Press Keys    ${NONE}    ESCAPE
            END
        END
        Click Role Element    button    Next    exact=${True}    within=main
    END
    Click Role Element    button    Create mission    within=main
    Wait For Url Pattern    /protected/missions/\\d+$    timeout=30
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Remember Created Record    mission

# ==============================================================================
# goto-keys
# ==============================================================================
Go To Keys
    [Documentation]    G then a letter, to the focused element (the page).
    [Arguments]    ${letter}
    Press Letter    g
    Press Letter    ${letter}

Open Goto Keys Page
    Open Ui Page    protected/today    roles=["GENERALUSER", "DISPATCHER", "UNITSUPERVISOR"]

Check G Keys Keep Working
    Open Goto Keys Page
    FOR    ${letter}    ${path}    IN    p    /protected/records/personnel$    e    /protected/records/equipment$    o    /protected/map
        Go To Keys    ${letter}
        Location Should Match    ${path}
        Wait Until Element Is Visible    css:main    timeout=15s
        Go To Keys    h
        Location Should Match    /protected/today
    END
    Ui Writes Should Not Have Been Tried

Check Holding G Keeps The Hint
    Open Goto Keys Page
    Key Down    g
    ${hint}=    Wait For Role Element    status    /Go to…/
    Element Should Contain    ${hint}    Personnel
    Sleep    3.5s
    ${shown}=    Is Shown    ${hint}
    Should Be True    ${shown}    The Go to… hint went away while G was held.
    Press Letter    t
    Key Up    g
    Location Should Match    type=TMR
    Ui Writes Should Not Have Been Tried

Check Map Back Returns
    Open Goto Keys Page
    Go To Keys    p
    Location Should Match    /protected/records/personnel$
    Go To Keys    o
    Location Should Match    /protected/map
    Css Count Should Be Shown    [data-slot=ops-back]    1
    ${back}=    First Shown    [data-slot=ops-back]
    Click Element    ${back}
    Location Should Match    /protected/records/personnel$
    Ui Writes Should Not Have Been Tried

Css Count Should Be Shown
    [Documentation]    locator.filter({visible: true}) toHaveCount.
    [Arguments]    ${css}    ${count}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Shown Count Is    ${css}    ${count}

Shown Count Is
    [Arguments]    ${css}    ${count}
    ${n}=    Execute Javascript
    ...    return [...document.querySelectorAll(arguments[0])].filter((e) => e.getClientRects().length > 0 && getComputedStyle(e).visibility !== 'hidden').length;
    ...    ARGUMENTS    ${css}
    Should Be Equal As Integers    ${n}    ${count}

# ==============================================================================
# quick-look-who-next
# ==============================================================================
My Unit Id
    [Documentation]    The signed-in account's unit id (GET /user).
    ${me}=    Api Call    GET    /user
    Should Be Equal As Integers    ${me}[status]    200    GET /user: ${me}[body]
    RETURN    ${me}[body][unit][id]

First Listed Request Number With Status
    [Documentation]    The number of the first request on the list whose status pill reads ${status}, or None.
    [Arguments]    ${status}
    Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main [data-slot=status-pill]    timeout=20s
    ${number}=    Execute Javascript
    ...    const re = new RegExp('^' + arguments[1] + '$');
    ...    for (const pill of document.querySelectorAll('main [data-slot=status-pill]')) {
    ...      if (!re.test((pill.innerText || '').trim()) || pill.getClientRects().length === 0) continue;
    ...      const row = pill.closest('tr, [role=row], li, article') || pill.parentElement;
    ...      const link = row && [...row.querySelectorAll('a[href]')].find((a) => /\\/requests\\/\\d+/.test(a.getAttribute('href')) && new RegExp(arguments[0]).test(a.innerText.trim()));
    ...      if (link) return link.innerText.trim();
    ...    }
    ...    return null;
    ...    ARGUMENTS    ^${REQUEST_NUMBER_RE}$    ${status}
    RETURN    ${number}

Check Quick Look Who Next
    [Documentation]    A request's Quick look says who has it and what happens next, as At a glance on its page does
    ...                (U9). Mock: TMR 6005 (Submitted). Local and live: the first Submitted request on the All bins list.
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/requests?bin=all    ${width}    ${height}    what=Requests
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${number}=    Request Field    6005    requestNumber
    ELSE
        ${number}=    First Listed Request Number With Status    Submitted
        Skip If    $number is None    The ${TARGET} account's All bins list has no Submitted request.
    END
    ${search}=    Wait For Role Element    searchbox    Search    exact=${True}    within=main
    Fill Role Element    searchbox    Search    ${number}    exact=${True}    within=main
    Press Keys    ${NONE}    ENTER
    Click Role Element    link    ${number}    exact=${True}    within=main
    ${peek}=    Wait For Role Element    dialog    timeout=20
    ${header}=    Wait For Role Element    banner    within=${peek}
    Scope Text Should Match    ${header}    ^Submitted$
    ${line}=    Wait For Css In    ${peek}    [data-testid=peek-holder]
    Wait Until Keyword Succeeds    15s    250ms    Element Text Should Match    ${line}    ^With .+ · Next: .+\\.$
    ${said}=    Get Text    ${line}
    Click Role Element    button    Open    exact=${True}    within=${peek}
    Verify Role Element Visible    heading    ${number}    exact=${True}    level=1    within=main    timeout=20
    ${unit}=    Evaluate    (re.match(r'^With (.+?)(?: for .+?)? · ', $said.strip()) or [None, ''])[1]    modules=re
    ${next}=    Evaluate    (re.search(r'· (Next: .+)$', $said.strip()) or [None, ''])[1]    modules=re
    Should Not Be Empty    ${unit}
    ${overview}=    Wait For Css In    main    [data-testid=request-overview]
    Element Text Should Contain Now    ${overview}    ${unit}
    Element Text Should Contain Now    ${overview}    ${next}
    Ui Writes Should Not Have Been Tried

Wait For Css In
    [Documentation]    The first element matching ${css} inside ${scope} (an element or CSS), waited for.
    [Arguments]    ${scope}    ${css}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Find Css In    ${scope}    ${css}
    RETURN    ${el}

Find Css In
    [Arguments]    ${scope}    ${css}
    ${el}=    Execute Javascript
    ...    const root = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : arguments[0];
    ...    return root ? root.querySelector(arguments[1]) : null;
    ...    ARGUMENTS    ${scope}    ${css}
    Should Not Be Equal    ${el}    ${None}    No ${css} in ${scope}.
    RETURN    ${el}

Element Text Should Contain Now
    [Arguments]    ${element}    ${text}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Element Should Contain    ${element}    ${text}

# ==============================================================================
# start-here-chooser
# ==============================================================================
Open Choose Whats Here
    [Documentation]    Start here's Choose what's here: on the tiles from 768 up; on a phone from the More sheet.
    [Arguments]    ${width}
    IF    int($width) >= 768
        Click Role Element    button    Choose what's here    exact=${True}    within=[data-slot=start-here-tiles]
    ELSE
        Click Role Element    button    More    exact=${True}    within=nav[aria-label="Main"]
        Verify Role Element Visible    dialog    Menu
        Click Role Element    button    Choose what's here    exact=${True}    within=[data-slot=nav-sheet]
    END
    ${dialog}=    Wait For Role Element    dialog    Choose what's here    exact=${True}
    Settle Animations
    RETURN    ${dialog}

Check Choose Whats Here Lines Up
    [Arguments]    ${width}    ${height}
    Open Ui Page    ${NONE}    ${width}    ${height}    touch=${False}    theme=light    today_job=dispatcher
    Open Today View
    ${dialog}=    Open Choose Whats Here    ${width}
    ${boxes}=    Count Role Elements    checkbox    within=${dialog}    include_hidden=${True}
    Should Be True    ${boxes} > 8    Only ${boxes} check boxes.
    ${geometry}=    Execute Javascript
    ...    const rows = [...arguments[0].querySelectorAll('[data-slot=start-here-option]')].slice(0, 12);
    ...    return rows.map((row) => { const box = row.querySelector('[data-slot=checkbox]'); const b = box ? box.getBoundingClientRect() : null; const r = row.getBoundingClientRect(); return {rowLeft: r.left, rowWidth: r.width, rowHeight: r.height, boxLeft: b ? b.left : null, boxWidth: b ? b.width : null}; });
    ...    ARGUMENTS    ${dialog}
    ${n}=    Get Length    ${geometry}
    Should Be True    ${n} > 8
    ${first}=    Set Variable    ${geometry}[0]
    FOR    ${g}    IN    @{geometry}
        Should Be True    $g['boxWidth'] == 20    A box is ${g}[boxWidth]px wide, not 20.
        Should Be True    abs($g['boxLeft'] - $first['boxLeft']) < 0.5    The boxes are not in one column: ${g} vs ${first}.
        Should Be True    abs($g['rowWidth'] - $first['rowWidth']) < 0.5    The rows are not the same width: ${g} vs ${first}.
        Should Be True    $g['rowHeight'] >= 44    A row is ${g}[rowHeight]px tall (under 44).
    END
    ${scroller}=    Execute Javascript
    ...    const el = arguments[0].querySelector('[data-slot=start-here-options]'); return {scrolls: getComputedStyle(el).overflowY === 'auto', height: el.clientHeight};
    ...    ARGUMENTS    ${dialog}
    IF    ${scroller}[scrolls]
        Should Be True    ${scroller}[height] >= 150    The list scrolls in a box only ${scroller}[height]px tall.
    END
    ${box}=    Wait For Role Element    checkbox    within=${dialog}    include_hidden=${True}
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${box}
    Element Should Be In Viewport    ${box}    The first check box    full=${False}
    Verify Role Element Visible    heading    On Start here    exact=${True}    within=${dialog}
    ${done}=    Wait For Role Element    button    Done    exact=${True}    within=${dialog}
    Element Should Be In Viewport    ${done}    Done    full=${False}
    ${overflow}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${overflow} <= 0    The page is ${overflow}px wider than the screen.
    Ui Writes Should Not Have Been Tried

# ==============================================================================
# status-pill-fit
# ==============================================================================
Status Pill Misfits
    [Documentation]    Every shown status pill whose words spill out of it, or that crosses its cell or container edge.
    ${out}=    Execute Javascript
    ...    const out = [];
    ...    for (const pill of document.querySelectorAll('[data-slot="status-pill"]')) {
    ...      const box = pill.getBoundingClientRect();
    ...      if (box.width === 0 || box.height === 0 || pill.closest('[aria-hidden="true"], .gl\\\\:sr-only')) continue;
    ...      const label = (pill.innerText || '').trim();
    ...      if (pill.scrollWidth > pill.clientWidth + 1) out.push({label, why: `words spill out (\${pill.scrollWidth} > \${pill.clientWidth} px)`});
    ...      let place = pill.closest('td, th');
    ...      if (!place) { place = pill.parentElement; while (place && getComputedStyle(place).display === 'inline') place = place.parentElement; }
    ...      if (place) {
    ...        const p = place.getBoundingClientRect(); const s = getComputedStyle(place);
    ...        const padR = place.matches('td, th') ? parseFloat(s.paddingRight) : 0;
    ...        if (box.right > p.right - padR + 1 || box.left < p.left - 1) out.push({label, why: `crosses its \${place.tagName.toLowerCase()} (pill \${Math.round(box.left)}-\${Math.round(box.right)}, place \${Math.round(p.left)}-\${Math.round(p.right - padR)})`});
    ...      }
    ...    }
    ...    return out;
    RETURN    ${out}

Make Waiting Requests Delivery Passed
    [Documentation]    Mock only: every listed request still waiting for a decision gets a pickup two days ago and a delivery
    ...                yesterday (through the mock API), and Refresh shows Delivery passed (#1136). The real sites have
    ...                past deliveries of their own; nothing is changed there.
    Wait Until Element Is Visible    css:main [data-slot="status-pill"]    timeout=20s
    ${moved}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const waiting = [30, 31, 35, 36, 37, 40, 120, 230, 400, 410, 420];
    ...    const ids = [...new Set([...document.querySelectorAll('main a[href]')].map((a) => (/\\/requests\\/(\\d+)(?:[?#]|$)/.exec(new URL(a.href).pathname) || [])[1]).filter(Boolean))];
    ...    const api = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, ''); const day = 864e5;
    ...    (async () => { let n = 0; for (const id of ids) { const url = `\${api}/transportation-requests/\${id}`; const read = await fetch(url, {credentials: 'include'}); if (!read.ok) continue; const tmr = await read.json(); const s = (tmr.status || {}).id;
    ...      if (!waiting.includes(s)) continue;
    ...      const saved = await fetch(url, {method: 'PUT', credentials: 'include', headers: {'Content-Type': 'application/json'}, body: JSON.stringify({...tmr, pickupDateTime: new Date(Date.now() - 2 * day).toISOString(), deliveryDateTime: new Date(Date.now() - day).toISOString()})});
    ...      const after = saved.ok ? await saved.json() : null; if (after && (after.status || {}).id === s) n++; } return n; })().then(done, () => done(0));
    Should Be True    ${moved} > 0    No waiting request was given past times.
    Click Role Element    button    Refresh    exact=${True}    within=main
    Css Text Should Be    main [data-past-due]    Delivery passed

Check Status Pills Fit
    [Documentation]    Status pills fit their place (#1139, #1136) on the testing cards (long guide titles put in the page),
    ...                the Requests inbox and all bins, Missions, Utilities operations and the Dispatch log. Local and live:
    ...                the account's own lists; a page it may not open, or that lists nothing, is left out (logged).
    [Arguments]    ${width}    ${height}
    Open Ui Page    ${NONE}    ${width}    ${height}    touch=${False}    extra_roles=["TESTER"]
    ${is_mock}=    Is Mock Mode
    ${seen}=    Set Variable    ${0}
    ${problems}=    Create List
    FOR    ${name}    ${path}    IN
    ...    testing    protected/testing    requests-inbox    protected/requests?bin=inbox
    ...    requests-all    protected/requests?bin=all    missions    protected/missions
    ...    utilities-operations    protected/utilities/operations    dispatch-log    protected/dispatch/log
        Goto E2E App    ${path}
        ${denied}=    Run Keyword And Return Status    Verify Role Element Visible    heading
        ...    /is not available to you|can't open this page/    level=1    timeout=3
        IF    ${denied} and not ${is_mock}
            Log    ${name}: the ${TARGET} account may not open it; left out.    WARN
            CONTINUE
        END
        Wait Until Element Is Visible    css:main h1    timeout=20s
        Settle Animations
        IF    $name == 'testing' and not ${is_mock}
            ${guides}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="testing-guide"]    timeout=10s
            IF    not ${guides}
                Log    testing: the ${TARGET} site has no testing guides (no cards); left out.    WARN
                CONTINUE
            END
        END
        IF    $name == 'testing'
            Wait Until Element Is Visible    css:[data-slot="testing-guide"]    timeout=20s
            Execute Javascript
            ...    const long = ['J11: Sign-in, DoD notice, session timeout, lockout and account registration', 'J01: TMR lifecycle, from request to delivery (create, submit, forward, support, approve, close)', 'J02: Missions and resource assignment (build a mission from finalized TMRs, assign loads, approve, track)'];
            ...    document.querySelectorAll('[data-slot="testing-guide"] > span:first-child > span:first-child').forEach((el, i) => { el.textContent = long[i % long.length]; });
        ELSE IF    $name.startswith('requests') and ${is_mock}
            Make Waiting Requests Delivery Passed
        END
        Settle Animations
        ${has}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="status-pill"]    timeout=15s
        IF    not ${has} and not ${is_mock}
            Log    ${name}: the ${TARGET} account's list shows no status pill; left out.    WARN
            CONTINUE
        END
        Should Be True    ${has}    No status pill on ${name}.
        ${n}=    Get Element Count    css:[data-slot="status-pill"]
        ${seen}=    Evaluate    ${seen} + ${n}
        ${bad}=    Status Pill Misfits
        IF    $bad    Append To List    ${problems}    ${name} at ${width}: ${bad}
    END
    Should Be True    ${seen} > 0    No status pill on any page.
    Should Be Empty    ${problems}    Status pills that do not fit: ${problems}
    Ui Writes Should Not Have Been Tried

# ==============================================================================
# table-sideways-scroll
# ==============================================================================
Shift Wheel Over
    [Documentation]    Shift + mouse wheel over ${element} (its middle, at most 80 px down), as a person scrolls sideways.
    [Arguments]    ${element}    ${dy}    ${shift}=${True}    ${x_offset}=${NONE}    ${y_offset}=${NONE}
    ${box}=    Box Of    ${element}
    ${x}=    Evaluate    $box['x'] + ($box['width'] / 2 if $x_offset is None else float($x_offset))
    ${y}=    Evaluate    $box['y'] + (min(80, $box['height'] / 2) if $y_offset is None else float($y_offset))
    Mouse Move To Point    ${x}    ${y}
    ${mods}=    Set Variable If    ${shift}    ${8}    ${0}
    Execute CDP Command    Input.dispatchMouseEvent    ${{ {'type': 'mouseWheel', 'x': $x, 'y': $y, 'deltaX': 0, 'deltaY': int($dy), 'modifiers': $mods} }}

Scroll Left Of
    [Arguments]    ${element}
    ${left}=    Execute Javascript    return arguments[0].scrollLeft;    ARGUMENTS    ${element}
    RETURN    ${left}

Scroll Left Should Be
    [Arguments]    ${element}    ${expected}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    200ms    Scroll Left Is    ${element}    ${expected}

Scroll Left Is
    [Arguments]    ${element}    ${expected}
    ${left}=    Scroll Left Of    ${element}
    Should Be True    ${expected}    scrollLeft is ${left}.

Check Requests Table Scrolls Sideways
    [Documentation]    #319 at 1440: a pinned copy of the table's scrollbar at the bottom of the screen (lined up with the
    ...                table, just above the paging bar) and Shift + wheel scroll the Requests table sideways. The bar is for a
    ...                mouse only; headless Chrome reports none, so a mouse is answered in the page (${MOUSE_POINTER_JS}).
    Open Ui Page    protected/requests    1440    900    scripts=${MOUSE_POINTER_JS}    what=Requests
    Click Role Element    radio    /^All bins/
    ${region}=    Wait For Role Element    region    All bins, requests    exact=${True}    timeout=20
    Wait Until Keyword Succeeds    20s    250ms    Region Has Rows    ${region}    6
    ${sizes}=    Execute Javascript    return {scroll: arguments[0].scrollWidth, client: arguments[0].clientWidth};    ARGUMENTS    ${region}
    Should Be True    ${sizes}[scroll] > ${sizes}[client]    The table fits (${sizes}), nothing to scroll sideways.
    ${bar}=    Set Variable    css:[data-slot="table-scrollbar"]
    Wait Until Element Is Visible    ${bar}    timeout=10s
    ${bar_el}=    Get WebElement    ${bar}
    ${main}=    Get WebElement    css:main#main-content
    ${bar_box}=    Box Of    ${bar_el}
    ${region_box}=    Box Of    ${region}
    ${main_box}=    Box Of    ${main}
    Should Be Equal As Integers    ${{ round($bar_box['x']) }}    ${{ round($region_box['x']) }}
    Should Be Equal As Integers    ${{ round($bar_box['width']) }}    ${{ round($region_box['width']) }}
    ${pages}=    Wait For Role Element    navigation    Pages    exact=${True}
    ${pages_box}=    Box Of    ${pages}
    Should Be Equal As Integers    ${{ round($pages_box['bottom']) }}    ${{ round($main_box['bottom']) }}    The paging bar is not at the bottom of the page area.
    Should Be Equal As Integers    ${{ round($bar_box['bottom']) }}    ${{ round($pages_box['y']) }}    The pinned bar is not just above the paging bar.
    Execute Javascript    arguments[0].scrollLeft = 40;    ARGUMENTS    ${bar_el}
    Scroll Left Should Be    ${region}    $left == 40
    ${main_top}=    Execute Javascript    return arguments[0].scrollTop;    ARGUMENTS    ${main}
    Shift Wheel Over    ${region}    -100
    Scroll Left Should Be    ${region}    $left == 0
    Shift Wheel Over    ${region}    60
    Scroll Left Should Be    ${region}    $left > 0
    ${top}=    Execute Javascript    return arguments[0].scrollTop;    ARGUMENTS    ${main}
    Should Be Equal As Numbers    ${top}    ${main_top}    Shift + wheel scrolled the page up or down.
    ${left}=    Scroll Left Of    ${region}
    Scroll Left Should Be    ${bar_el}    $left == ${left}
    ${before}=    Scroll Left Of    ${region}
    Shift Wheel Over    ${bar_el}    -30    shift=${False}    x_offset=200    y_offset=${{ $bar_box['height'] / 2 }}
    Scroll Left Should Be    ${region}    $left < ${before}
    Execute Javascript    arguments[0].scrollTop = arguments[0].scrollHeight;    ARGUMENTS    ${main}
    Wait Until Element Is Not Visible    ${bar}    timeout=10s
    Execute Javascript    arguments[0].scrollTop = 0;    ARGUMENTS    ${main}
    ${left}=    Scroll Left Of    ${region}
    Shift Wheel Over    ${region}    200    shift=${False}    x_offset=300    y_offset=60
    Wait Until Keyword Succeeds    10s    200ms    Main Scrolled Down    ${main}
    ${after}=    Scroll Left Of    ${region}
    Should Be Equal As Numbers    ${after}    ${left}    A plain wheel turn scrolled the table sideways.
    Ui Writes Should Not Have Been Tried

Region Has Rows
    [Arguments]    ${region}    ${count}
    ${n}=    Execute Javascript    return [...arguments[0].querySelectorAll('[role=row], tr')].filter((r) => r.getClientRects().length > 0).length;    ARGUMENTS    ${region}
    Should Be True    ${n} >= int(${count})    The table shows ${n} rows.

Main Scrolled Down
    [Arguments]    ${main}
    ${top}=    Execute Javascript    return arguments[0].scrollTop;    ARGUMENTS    ${main}
    Should Be True    ${top} > 0

Check Report Table Scrolls Sideways On A Tablet
    [Documentation]    768 with a mouse: Shift + wheel scrolls a wide report table (Run roster's Missions table); no pinned
    ...                copy while its own scrollbar is on screen; the page never scrolls sideways. Local: a mission of the
    ...                test's own leaves today, so the Missions table has a row.
    Have A Mission Leaving Today On Local
    Open Ui Page    protected/reports/run-roster    768    1024    touch=${False}    scripts=${MOUSE_POINTER_JS}    what=Run roster
    ${is_mock}=    Is Mock Mode
    ${has}=    Run Keyword And Return Status    Verify Role Element Visible    region    Missions, table    exact=${True}    timeout=20
    IF    not ${has} and not ${is_mock}
        Skip    The ${TARGET} account's Run roster shows no Missions table (no mission in its range).
    END
    ${region}=    Wait For Role Element    region    Missions, table    exact=${True}
    ${sizes}=    Execute Javascript    return {scroll: arguments[0].scrollWidth, client: arguments[0].clientWidth};    ARGUMENTS    ${region}
    Should Be True    ${sizes}[scroll] > ${sizes}[client]    The table fits (${sizes}).
    Shift Wheel Over    ${region}    50
    Scroll Left Should Be    ${region}    $left > 0
    Css Count Should Be    [data-slot="table-scrollbar"]:not([hidden])    0
    ${w}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${w} <= 768    The page is ${w}px wide.
    Ui Writes Should Not Have Been Tried

Check Requests Cards On A Phone
    Open Ui Page    protected/requests    390    844    what=Requests
    Main Text Should Match Line    ^\\d+–\\d+ of \\d+    timeout=20s
    Css Count Should Be    [data-slot="table-scrollbar"]    0
    ${w}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${w} <= 390    The page is ${w}px wide.
    Ui Writes Should Not Have Been Tried

# ==============================================================================
# time-switch-no-remount, unit-clocks, world-clocks
# ==============================================================================
Bottom Bar Scripts
    [Documentation]    The simplified UI on (the bottom bar's Local | Zulu switch and unit clocks), and on local and live the
    ...                unit's time zone as Unit settings would give it: ${zone} (none: as it is). Mock: the mock's own
    ...                switches (gladm.mock.features; ${mock_seed}).
    [Arguments]    ${zone}=keep    ${mock_seed}=${EMPTY}
    ${is_mock}=    Is Mock Mode
    ${simplified}=    Simplified Ui Scripts
    IF    ${is_mock}    RETURN    ${simplified}\n${mock_seed}
    IF    $zone == 'keep'    RETURN    ${simplified}
    ${zone_js}=    Unit Settings Zone Script    ${zone}
    RETURN    ${simplified}\n${zone_js}

Check Local Zulu Without Redrawing
    [Documentation]    Local | Zulu on the bottom bar changes the times; the page is not drawn again (its main stays the
    ...                same element). Local and live: the unit's zone answered as America/Los_Angeles in the page.
    ${scripts}=    Bottom Bar Scripts    America/Los_Angeles
    # #1454 (7 Dec 2026): the clock names the unit's zone (PST or PDT here), not "local"; live may still run an older
    # build that says "local".
    ${local_clock}=    Set Variable If    $TARGET == 'live'    (P[SD]T|local)    P[SD]T
    Open Ui Page    protected/today    1440    900    scripts=${scripts}
    Css Text Should Match    [data-slot=bottom-bar-clock]    \\d{4} ${local_clock} \\(
    ${main}=    Get WebElement    css:main
    ${group}=    Wait For Role Element    group    Show and type times first in    exact=${True}
    Click Role Element    button    Zulu    exact=${True}    within=${group}
    Css Text Should Match    [data-slot=bottom-bar-clock]    \\d{4}Z \\(
    ${on}=    Execute Javascript    return arguments[0].isConnected;    ARGUMENTS    ${main}
    Should Be True    ${on}    The page was drawn again (main left the document).
    Click Role Element    button    Local    exact=${True}    within=${group}
    Css Text Should Match    [data-slot=bottom-bar-clock]    \\d{4} ${local_clock} \\(
    ${on}=    Execute Javascript    return arguments[0].isConnected;    ARGUMENTS    ${main}
    Should Be True    ${on}    The page was drawn again (main left the document).
    Ui Writes Should Not Have Been Tried

Check No Unit Zone Means Zulu Only
    [Documentation]    A unit with no time zone: no Local | Zulu switch, the clock in Zulu and the note. Local and live: the
    ...                unit's settings answered with no time zone in the page (mock: gladm.mock.noUnitZone).
    [Arguments]    ${width}    ${height}
    ${scripts}=    Bottom Bar Scripts    ${NONE}    localStorage.setItem('gladm.mock.noUnitZone', '1');
    ${phone}=    Is Phone Width    ${width}
    IF    ${phone}
        Open Ui Page    protected/settings/display    ${width}    ${height}    scripts=${scripts}
        ${clock}=    Wait For Css In    body    [data-slot=display-clock]    20s
        Element Text Should Contain Now    ${clock}    not set for your unit yet, so times show in Zulu only
        Scope Text Should Match    ${clock}    ^Now:.*\\d{4}Z$
        Verify Element Does Not Contain Text    body    Type times in
    ELSE
        Open Ui Page    protected/today    ${width}    ${height}    scripts=${scripts}
        Css Text Should Match    [data-slot=unit-zone-notice]    Times in Zulu only    timeout=20s
        Css Text Should Match    [data-slot=bottom-bar-clock]    \\d{4}Z
    END
    Role Count Should Be    group    Show and type times first in    0    body
    Ui Writes Should Not Have Been Tried

Set Local Unit Clocks For This Test
    [Documentation]    Local: picks three other units' clocks for demo.all's unit (PUT /units/{id}/unit-clocks) for this
    ...                test; the teardown puts back what it had (they show only with the simplified UI, off on the site).
    [Arguments]    ${unit}    @{others}
    ${was}=    Api Call    GET    /units/${unit}/unit-clocks
    Should Be Equal As Integers    ${was}[status]    200    Unit clocks of unit ${unit}: ${was}[body]
    ${ids}=    Evaluate    [c['unitId'] for c in $was['body']['clocks']]
    Set Test Variable    ${UI_UNIT_CLOCKS_TO_RESTORE}    ${{ {'unit': $unit, 'ids': $ids} }}
    ${set}=    Local Api Write    PUT    /units/${unit}/unit-clocks    ${{ {'unitIds': [int(u) for u in $others]} }}
    Should Be True    200 <= ${set}[status] < 300    Setting unit ${unit}'s clocks was refused (${set}[status]): ${set}[body]

Restore Unit Clocks
    ${was}=    Get Variable Value    ${UI_UNIT_CLOCKS_TO_RESTORE}    ${NONE}
    IF    $was is None    RETURN
    ${back}=    Local Api Write    PUT    /units/${was}[unit]/unit-clocks    ${{ {'unitIds': $was['ids']} }}
    IF    not 200 <= ${back}[status] < 300
        Log    Test cleanup: unit ${was}[unit]'s other units' clocks were not put back to ${was}[ids] (${back}[status]); set them on its Unit settings page.    WARN
    END

Check Unit Clocks
    [Documentation]    MR 13: the bottom bar shows two of the units the unit picked and "+N more"; any of them opens World
    ...                clocks, which lists them all. Mock: LDC (Japan), Spt Co (Bahrain), CLR-1. Local: three other units
    ...                picked for demo.all's unit for this test (put back after). Live: the units the account's unit
    ...                picked (skips when none).
    ${scripts}=    Bottom Bar Scripts
    Open Ui Page    ${NONE}    1440    900    scripts=${scripts}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${unit}=    My Unit Id
        IF    $TARGET == 'local'
            Require Writable Target
            Set Local Unit Clocks For This Test    ${unit}    ${LOCAL_OTHER_UNIT_ID}    ${LOCAL_BATTALION_ID}    ${LOCAL_GENERAL_USER_UNIT_ID}
        END
        ${now}=    Api Call    GET    /units/${unit}/unit-clocks
        Skip If    ${now}[status] != 200 or not $now['body']['clocks']    The ${TARGET} account's unit has picked no other units' clocks.
        ${clocks}=    Set Variable    ${now}[body][clocks]
    END
    Goto E2E App    protected/today
    IF    ${is_mock}
        Css Count Should Be    [data-slot=bottom-bar-unit-clock]    2
        ${chip}=    Get WebElement    css:[data-slot=bottom-bar-unit-clock]
        Accessible Name Should Match    ${chip}    ^Littoral Distribution Company, 1st DSB: \\d{4} local \\(Japan
        Verify Role Element Visible    button    +1 more    exact=${True}
        @{expect}=    Create List    LDC (Japan)    Spt Co (Bahrain)    CLR-1 (Pacific Time (US))
    ELSE
        ${n}=    Get Length    ${clocks}
        ${chips}=    Evaluate    min(2, ${n})
        Css Count Should Be    [data-slot=bottom-bar-unit-clock]    ${chips}
        ${chip}=    Get WebElement    css:[data-slot=bottom-bar-unit-clock]
        Accessible Name Should Match    ${chip}    ^${{ re.escape($clocks[0]['name'] or $clocks[0]['shortName'] or '') }}: \\d{4}
        IF    ${n} > 2    Verify Role Element Visible    button    +${{ ${n} - 2 }} more    exact=${True}
        ${expect}=    Evaluate    [c['shortName'] or c['name'] for c in $clocks]
    END
    Click Element    ${chip}
    ${dialog}=    Wait For Role Element    dialog    World clocks    exact=${True}
    ${list}=    Wait For Role Element    list    Clocks    exact=${True}    within=${dialog}
    FOR    ${name}    IN    @{expect}
        Element Text Should Contain Now    ${list}    ${name}
    END
    ${remove}=    Count Role Elements    button    /^Remove ${{ re.escape($expect[0].split(' (')[0]) }}/    within=${list}
    Should Be Equal As Integers    ${remove}    0    The unit's clocks can be removed from the user's own list.
    Ui Writes Should Not Have Been Tried

Accessible Name Should Match
    [Arguments]    ${element}    ${pattern}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Accessible Name Matches    ${element}    ${pattern}

Accessible Name Matches
    [Arguments]    ${element}    ${pattern}
    ${name}=    Execute Javascript
    ...    const el = arguments[0]; const lb = el.getAttribute('aria-labelledby');
    ...    const t = el.getAttribute('aria-label') || (lb ? lb.split(/\\s+/).map((id) => (document.getElementById(id) || {}).textContent || '').join(' ') : el.textContent) || '';
    ...    return t.replace(/\\s+/g, ' ').trim();
    ...    ARGUMENTS    ${element}
    Should Match Regexp    ${name}    ${pattern}

Open World Clocks
    [Documentation]    The bottom bar's clock, or (no bottom bar: a phone) the account menu's World clocks. Returns the list.
    ${clock}=    First Shown    [data-slot=bottom-bar-clock]    5s
    IF    $clock is not None
        Click Element    ${clock}
    ELSE
        Click Role Element    button    /^Account menu/
        Click Role Element    menuitem    World clocks    exact=${True}
    END
    ${dialog}=    Wait For Role Element    dialog    World clocks    exact=${True}
    ${list}=    Wait For Role Element    list    Clocks    exact=${True}    within=${dialog}
    RETURN    ${list}

Check World Clocks
    [Documentation]    #446: the bottom bar clock opens Zulu, the unit's time and the user's own zones; an added clock stays
    ...                after a reload and × removes it (the user's clocks are kept in this browser).
    Open Ui Page    protected/today    1440    900
    ${clock}=    First Shown    [data-slot=bottom-bar-clock]
    Should Not Be Equal    ${clock}    ${None}    No bottom bar clock.
    ${list}=    Open World Clocks
    ${first}=    Wait For Role Element    listitem    within=${list}
    Element Text Should Contain Now    ${first}    Zulu
    ${dialog}=    Wait For Role Element    dialog    World clocks    exact=${True}
    ${add}=    Wait For Role Element    combobox    Add a clock    exact=${True}    within=${dialog}
    Select From List By Value    ${add}    Asia/Tokyo
    Click Role Element    button    Add    exact=${True}    within=${dialog}
    Element Text Should Contain Now    ${list}    Japan
    Reload Page
    Wait For App Shell
    ${list}=    Open World Clocks
    Element Text Should Contain Now    ${list}    Japan
    Click Role Element    button    Remove Japan    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Not Contain    ${list}    Japan
    Ui Writes Should Not Have Been Tried

# ==============================================================================
# walk-fixes-1015
# ==============================================================================
Choose Place
    [Arguments]    ${label}    ${text}    ${option}
    Fill Role Element    combobox    ${label}    ${text}    exact=${True}
    Click Role Element    option    ${option}    timeout=30

Route Summary Big Time
    ${t}=    Execute Javascript    const p = document.querySelector('[data-slot="route-summary"] p'); return p ? p.textContent : '';
    RETURN    ${t}

Check Route Planner Keeps Places
    [Documentation]    #3: picked places stay in the address (by id) and a reload gives the same trip; #12: the large time is
    ...                the chosen route's (Safer, then Fastest). A stack without road routing (local, or live while NIMPT is
    ...                off) answers no route: the address part is checked, then the test skips.
    Open Ui Page    protected/route-planner    1440    900    what=the route planner
    # Del Mar Beach is a place of the optional FOPS IRON TIDE scenario; Del Mar Boat Basin is in the base data.
    Choose Place    From    del mar b    /Del Mar (Beach|Boat Basin)/
    Choose Place    To    port of    /Port of San Diego/
    Location Should Match    from=place(%3A|:)\\d+
    ${url}=    Get Location
    Should Not Contain    ${url}    null
    ${from}=    Url Query Param    fromName
    Should Match Regexp    ${from}    Del Mar (Beach|Boat Basin)
    Click Role Element    button    Run    exact=${True}
    ${ran}=    Run Keyword And Return Status    Verify Role Element Visible    radiogroup    /Route choice/    timeout=60
    ${is_mock}=    Is Mock Mode
    IF    not ${ran} and not ${is_mock}
        Ui Writes Should Not Have Been Tried
        Skip    The ${TARGET} stack answered no road route (no NIMPT road routing): the route choice and the reload are not checked.
    END
    ${choice}=    Wait For Role Element    radiogroup    /Route choice/
    Verify Role Element Visible    radio    Safer    exact=${True}    within=${choice}    checked=${True}
    Css Text Should Match    [data-slot="route-summary"]    Safer route by road
    ${safer}=    Route Summary Big Time
    Click Role Element    radio    Fastest    exact=${True}    within=${choice}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Not Contain    css:[data-slot="route-summary"]    Safer route by road
    Wait Until Keyword Succeeds    10s    250ms    Big Time Should Not Be    ${safer}
    Click Role Element    radio    Safer    exact=${True}    within=${choice}
    Css Text Should Match    [data-slot="route-summary"]    Safer route by road
    Wait Until Keyword Succeeds    10s    250ms    Big Time Should Be    ${safer}
    Reload Page
    Wait For Loader Dismissed
    ${from_box}=    Wait For Role Element    combobox    From    exact=${True}    timeout=20
    Field Value Should Match    ${from_box}    Del Mar (Beach|Boat Basin)
    ${to_box}=    Wait For Role Element    combobox    To    exact=${True}
    Field Value Should Match    ${to_box}    Port of San Diego
    Wait Until Element Is Visible    css:[data-slot="route-summary"]    timeout=60s
    Verify Element Does Not Contain Text    body    No place matches
    Ui Writes Should Not Have Been Tried

Big Time Should Be
    [Arguments]    ${expected}
    ${t}=    Route Summary Big Time
    Should Be Equal    ${t}    ${expected}

Big Time Should Not Be
    [Arguments]    ${unexpected}
    ${t}=    Route Summary Big Time
    Should Not Be Equal    ${t}    ${unexpected}

# ==============================================================================
# wide-layout
# ==============================================================================
App Grid Columns
    ${n}=    Execute Javascript
    ...    const l = [...document.querySelectorAll('[role=list]')].find((x) => x.getAttribute('aria-label') === 'Your apps');
    ...    return l ? getComputedStyle(l).gridTemplateColumns.split(' ').filter(Boolean).length : -1;
    RETURN    ${n}

App Grid Columns Should Be
    [Arguments]    ${expression}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    App Grid Columns Are    ${expression}

App Grid Columns Are
    [Arguments]    ${expression}
    ${columns}=    App Grid Columns
    Should Be True    ${expression}    All apps lays out ${columns} columns.

Sideways Overflow
    ${over}=    Execute Javascript
    ...    const main = document.getElementById('main-content');
    ...    return Math.max(document.documentElement.scrollWidth - document.documentElement.clientWidth, main ? main.scrollWidth - main.clientWidth : 0);
    RETURN    ${over}

Nothing Should Scroll Sideways
    ${over}=    Sideways Overflow
    Should Be True    ${over} <= 0    The page or main scrolls sideways by ${over}px.

Check All Apps Uses Wide Screens
    [Documentation]    All apps lays out more columns at 2560 than at 1440 (the frame over 2000 px wide), 2 or 3 at 768 and
    ...                one list at 390; nothing scrolls sideways.
    Open Ui Page    protected/apps    1440    900    touch=${False}    roles=["GENERALUSER", "SystemSupportPersonnel", "MEFG4MANAGER", "UNITSUPERVISOR"]    what=All apps
    Wait Until Element Is Visible    css:[data-slot=app-tile]    timeout=20s
    ${laptop}=    App Grid Columns
    Should Be True    ${laptop} >= 3    All apps lays out ${laptop} columns at 1440.
    Nothing Should Scroll Sideways
    Set Viewport Size    2560    1440
    App Grid Columns Should Be    $columns > ${laptop}
    Nothing Should Scroll Sideways
    ${frame}=    Element Box    [data-slot=apps-page]
    Should Be True    ${frame}[width] > 2000    The All apps frame is ${frame}[width]px wide at 2560.
    Set Viewport Size    768    1024
    App Grid Columns Should Be    $columns >= 2
    ${tablet}=    App Grid Columns
    Should Be True    ${tablet} <= 3
    Set Viewport Size    390    844
    App Grid Columns Should Be    $columns == 1
    Nothing Should Scroll Sideways
    Ui Writes Should Not Have Been Tried

Root Font Size
    ${size}=    Execute Javascript    return getComputedStyle(document.documentElement).fontSize;
    RETURN    ${size}

Density Radio
    [Arguments]    ${name}
    ${region}=    Wait For Role Element    region    Density    exact=${True}
    ${radio}=    Wait For Role Element    radio    ${name}    exact=${True}    within=${region}
    RETURN    ${radio}

Check Compact Density
    [Documentation]    Settings › Display › Density: Compact applies at once and survives a reload; a phone keeps its type
    ...                size; Comfortable puts it back (kept in this browser).
    Open Ui Page    protected/settings/display    1440    900    touch=${False}    what=Display settings
    ${comfortable}=    Density Radio    Comfortable
    Radio Should Be Checked    ${comfortable}
    ${size}=    Root Font Size
    Should Be Equal    ${size}    16px
    ${compact}=    Density Radio    Compact
    Click Element    ${compact}
    Attribute Should Become    css:html    data-density    compact
    ${size}=    Root Font Size
    Should Be Equal    ${size}    14px
    Reload Page
    Wait Until Element Is Visible    css:main#main-content    timeout=20s
    Attribute Should Become    css:html    data-density    compact
    ${compact}=    Density Radio    Compact
    Radio Should Be Checked    ${compact}
    ${size}=    Root Font Size
    Should Be Equal    ${size}    14px
    Set Viewport Size    390    844
    Wait Until Keyword Succeeds    5s    250ms    Root Font Size Should Be    16px
    Attribute Should Become    css:html    data-density    compact
    Nothing Should Scroll Sideways
    Set Viewport Size    1440    900
    ${comfortable}=    Density Radio    Comfortable
    Click Element    ${comfortable}
    Wait Until Keyword Succeeds    5s    250ms    Html Has No Density
    ${size}=    Root Font Size
    Should Be Equal    ${size}    16px
    Ui Writes Should Not Have Been Tried

Radio Should Be Checked
    [Documentation]    A radio (native or role=radio) is checked.
    [Arguments]    ${radio}
    ${on}=    Execute Javascript    const r = arguments[0]; return r.checked === true || r.getAttribute('aria-checked') === 'true' || r.getAttribute('data-state') === 'checked';    ARGUMENTS    ${radio}
    Should Be True    ${on}    The radio is not checked.

Root Font Size Should Be
    [Arguments]    ${expected}
    ${size}=    Root Font Size
    Should Be Equal    ${size}    ${expected}

Html Has No Density
    ${has}=    Execute Javascript    return document.documentElement.hasAttribute('data-density');
    Should Not Be True    ${has}    <html> still has data-density.

# ==============================================================================
# Maps (wp108-maps, wp96-maps)
# ==============================================================================
Open Map Page
    [Documentation]    The spec's open(): each map the page makes is kept on the window (window.__gladmMaps), then the page
    ...                is loaded and the app shown. Mock: the map tiles are the mock's plain tiles.
    [Arguments]    ${path}    ${width}    ${height}    ${what}=this page
    Open Ui Page    ${NONE}    ${width}    ${height}    scripts=${WATCH_MAPS_JS}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    Set LocalStorage On Init    ${FIXED_MAP_TILES_KEY}    1
    IF    $path is not None    Go Ui Page    ${path}    ${what}

Map Zoom
    ${z}=    Execute Javascript    const m = (window.__gladmMaps || []).slice(-1)[0]; return m ? m.getZoom() : -1;
    RETURN    ${z}

Map Zoom Should Be
    [Arguments]    ${expression}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Map Zoom Is    ${expression}

Map Zoom Is
    [Arguments]    ${expression}
    ${zoom}=    Map Zoom
    Should Be True    ${expression}    The map's zoom is ${zoom}.

Zoom The Map Out
    [Documentation]    Zooms the newest map right out (the western US, centred south of San Diego) once its first fit is done.
    Map Zoom Should Be    $zoom > 3.5    30s
    Sleep    1.5s
    Execute Javascript    const m = (window.__gladmMaps || []).slice(-1)[0]; if (m) m.jumpTo({center: [-117.3, 22], zoom: 3});
    Map Zoom Should Be    $zoom < 3.5

Create Local Threat Area For This Test
    [Documentation]    Local (writes allowed): a High threat area of the test's own by the coast road at Camp Pendleton
    ...                (POST /routing/threat-areas); the teardown removes it (soft, with a reason). Returns its label.
    Require Writable Target
    ${label}=    Set Variable    E2E WP-15 threat area ${{ __import__('time').strftime('%H%M%S') }}
    ${geometry}=    Evaluate    {'type': 'Polygon', 'coordinates': [[[-117.42, 33.25], [-117.38, 33.25], [-117.38, 33.28], [-117.42, 33.28], [-117.42, 33.25]]]}
    ${made}=    Local Api Write    POST    /routing/threat-areas    ${{ {'label': $label, 'level': 'HIGH', 'note': 'E2E test (WP-15); removed after the test', 'geometry': $geometry} }}
    Should Be True    200 <= ${made}[status] < 300    Saving a threat area was refused (${made}[status]): ${made}[body]
    ${ids}=    Get Variable Value    ${UI_THREAT_AREAS}    ${{ [] }}
    Append To List    ${ids}    ${made}[body][id]
    Set Test Variable    ${UI_THREAT_AREAS}    ${ids}
    RETURN    ${label}

Remove Threat Areas Of This Test
    ${ids}=    Get Variable Value    ${UI_THREAT_AREAS}    ${{ [] }}
    FOR    ${id}    IN    @{ids}
        ${gone}=    Local Api Write    DELETE    /routing/threat-areas/${id}?reason=E2E%20test%20cleanup
        IF    not 200 <= ${gone}[status] < 300
            Log    Test cleanup: threat area ${id} was not removed (${gone}[status]); remove it on the Threats tab.    WARN
        END
    END
    Set Test Variable    ${UI_THREAT_AREAS}    ${{ [] }}

Threat Area Item
    [Documentation]    The Threats tab's list item of ${label} (none: the first), waited for; live: skips when there is none.
    [Arguments]    ${label}=${NONE}
    ${css}=    Set Variable    [data-slot="threat-area"]
    ${item}=    Run Keyword And Ignore Error    Wait Until Keyword Succeeds    60s    500ms    Find Threat Item    ${label}
    ${is_mock}=    Is Mock Mode
    IF    $item[0] != 'PASS' and not ${is_mock}
        Skip    The ${TARGET} account sees no threat area on the Threats tab.
    END
    Should Be Equal    ${item}[0]    PASS    No threat area ${label}.
    RETURN    ${item}[1]

Find Threat Item
    [Arguments]    ${label}
    ${el}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-slot="threat-area"]')].find((e) => e.getClientRects().length > 0 && (!arguments[0] || e.textContent.includes(arguments[0]))) || null;
    ...    ARGUMENTS    ${label}
    Should Not Be Equal    ${el}    ${None}
    RETURN    ${el}

Threat Area For This Test
    [Documentation]    Mock: the mock's ${mock_label} (none: the first area). Local: a threat area of the test's own. Live:
    ...                the account's first area. Returns the label to find (None: the first listed).
    [Arguments]    ${mock_label}=${NONE}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    ${mock_label}
    IF    $TARGET == 'local'
        ${label}=    Create Local Threat Area For This Test
        RETURN    ${label}
    END
    RETURN    ${NONE}

Check Threat Area Zooms In
    [Documentation]    #850: a threat area from the list, and its card's Zoom to, zoom in from a zoomed-out map.
    [Arguments]    ${width}    ${height}
    Open Map Page    ${NONE}    ${width}    ${height}
    ${label}=    Threat Area For This Test
    Go Ui Page    protected/route-planner?tab=threats    the route planner
    ${item}=    Threat Area Item    ${label}
    Zoom The Map Out
    ${show}=    Wait For Role Element    button    /show on the map$/    within=${item}
    Click Element    ${show}
    Map Zoom Should Be    $zoom > 7
    ${card}=    Wait Until Keyword Succeeds    10s    250ms    Find Card With Zoom To
    No Side Scroll
    Zoom The Map Out
    Click Role Element    button    Zoom to    exact=${True}    within=${card}
    Map Zoom Should Be    $zoom > 7
    Ui Writes Should Not Have Been Tried

Find Card With Zoom To
    ${el}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-slot="area-card"], [role="region"]')].find((e) => e.getClientRects().length > 0 && e.textContent.includes('Zoom to')) || null;
    Should Not Be Equal    ${el}    ${None}    No card with Zoom to.
    RETURN    ${el}

Check Network Places Zoom In
    [Documentation]    #861 #867 #864 on Plan network: zoomed out, close places are one count marker that zooms in; a
    ...                place from the list zooms in with its marker ringed; a stay-out area's pin zooms in. Local and
    ...                live: the account's own network (skips when it has none with places).
    [Arguments]    ${width}    ${height}
    Open Map Page    protected/route-planner?tab=network    ${width}    ${height}    the route planner
    ${has}=    Run Keyword And Return Status    Verify Role Element Visible    list    Places in network    exact=${True}    timeout=60
    ${is_mock}=    Is Mock Mode
    IF    not ${has} and not ${is_mock}    Skip    The ${TARGET} account has no route network with places on Plan network.
    ${places}=    Wait For Role Element    list    Places in network    exact=${True}
    Wait Until Page Contains Element    css:[data-slot="gladm-map-node"]    timeout=30s
    Zoom The Map Out
    ${count}=    First Shown    [data-slot="gladm-map-node-count"]    10s
    Should Not Be Equal    ${count}    ${None}    No count marker when zoomed out.
    Accessible Name Should Match    ${count}    ^\\d+ places here\\. Zoom in to see them\\.$
    No Side Scroll
    Click Element    ${count}
    Map Zoom Should Be    $zoom > 5
    Zoom The Map Out
    Click Role Element    button    within=${places}
    Map Zoom Should Be    $zoom >= 11.9
    Css Count Should Be    [data-slot="gladm-map-node"][data-highlighted="true"]    1
    Press Keys    ${NONE}    ESCAPE
    Zoom The Map Out
    ${pin}=    Run Keyword And Ignore Error    Get WebElement    css:[data-slot="stay-out-open"]
    IF    $pin[0] != 'PASS' and not ${is_mock}
        Ui Writes Should Not Have Been Tried
        Skip    The ${TARGET} account's network has no stay-out area (the places and the count marker were checked).
    END
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${pin}[1]
    Click Element    ${pin}[1]
    Map Zoom Should Be    $zoom > 7
    No Side Scroll
    Ui Writes Should Not Have Been Tried

Check Grid Squares In Layers Weather
    [Documentation]    #858: Grid squares sits in Layers › Weather (switched on and off again; a map layer choice).
    [Arguments]    ${width}    ${height}
    Open Map Page    protected/map?layers=weather.precip    ${width}    ${height}    the Operations map
    Open Map Layers Panel
    ${weather}=    Count Role Elements    button    Open Weather    exact=${True}
    IF    ${weather} > 0    Click Role Element    button    Open Weather    exact=${True}
    ${squares}=    Wait For Role Element    switch    Grid squares    exact=${True}    within=[data-slot="ops-weather-squares"]    timeout=30
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${squares}
    Element Attribute Value Should Be    ${squares}    aria-checked    false
    Click Element    ${squares}
    Attribute Should Become    ${squares}    aria-checked    true
    No Side Scroll
    Click Element    ${squares}
    Attribute Should Become    ${squares}    aria-checked    false
    Ui Writes Should Not Have Been Tried

Check Mission Route Map
    [Documentation]    #469: a mission's Cargo & route tab shows its places and route on a map. Local and live: the first
    ...                listed mission whose Cargo & route has the map.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Map Page    protected/missions/7001?tab=cargo    ${width}    ${height}
    ELSE
        Open Map Page    ${NONE}    ${width}    ${height}
        Open First Listed Mission Where
        ...    return [...document.querySelectorAll('[role=region]')].some((r) => r.getAttribute('aria-label') === 'Route segments' && r.querySelector('[data-slot="gladm-map-canvas"]'));
        ...    a route map on Cargo & route    query=?tab=cargo
    END
    ${route}=    Wait For Role Element    region    Route segments    exact=${True}    timeout=30
    Wait Until Keyword Succeeds    30s    500ms    Find Css In    ${route}    [data-slot="gladm-map-canvas"]
    Verify Role Element Visible    table    /^(Places|Planned route) of /    within=${route}
    No Side Scroll
    Ui Writes Should Not Have Been Tried

Check Trip From A Link Zooms In
    [Documentation]    #467: a trip opened from a link (a mission's Plan the route) zooms in to A and B.
    [Arguments]    ${width}    ${height}
    ${q}=    Evaluate    urllib.parse.urlencode({'from': '11S MS 62426 76310', 'fromName': 'Camp Del Mar (21 Area), MCB Camp Pendleton', 'to': '11S MS 91301 36437', 'toName': 'MCAS Miramar'})    modules=urllib.parse
    Open Map Page    protected/route-planner?${q}    ${width}    ${height}    the route planner
    Verify Role Element Visible    radiogroup    Connector    exact=${True}    timeout=60
    ${a}=    Wait For Role Element    button    /^A: Camp Del Mar/    timeout=30
    ${b}=    Wait For Role Element    button    /^B: MCAS Miramar/
    ${pa}=    Box Of    ${a}
    ${pb}=    Box Of    ${b}
    ${d}=    Evaluate    math.hypot($pa['x'] - $pb['x'], $pa['y'] - $pb['y'])    modules=math
    Should Be True    ${d} > 60    A and B are only ${d}px apart (not zoomed in to the trip).
    No Side Scroll
    Ui Writes Should Not Have Been Tried

Check Air Route Over The Pacific
    [Documentation]    #471: an air route across the date line goes over the Pacific (Kadena drawn left of Camp Pendleton).
    ...                Mock: the practice airfields place:108 and place:117. Local and live: the same two airfields by
    ...                latitude and longitude (MCAS Camp Pendleton and Kadena Air Base).
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${q}=    Evaluate    urllib.parse.urlencode({'from': 'place:108', 'fromName': 'MCAS Camp Pendleton airfield', 'to': 'place:117', 'toName': 'Kadena Air Base, Okinawa', 'mode': 'air'})    modules=urllib.parse
    ELSE
        ${q}=    Evaluate    urllib.parse.urlencode({'from': '33.30170, -117.35530', 'fromName': 'MCAS Camp Pendleton airfield', 'to': '26.35560, 127.76750', 'toName': 'Kadena Air Base, Okinawa', 'mode': 'air'})    modules=urllib.parse
    END
    Open Map Page    protected/route-planner?${q}    ${width}    ${height}    the route planner
    ${air}=    Wait For Role Element    radio    /Air/    timeout=60
    ${air_text}=    Get Text    ${air}
    IF    not ${is_mock} and 'Not possible' in $air_text
        Ui Writes Should Not Have Been Tried
        Skip    The ${TARGET} site says Air is Not possible between these two airfields (no air leg it can plan).
    END
    Attribute Should Become    ${air}    aria-checked    true    timeout=60s
    ${a}=    Wait For Role Element    button    /^A: /    timeout=60
    ${b}=    Wait For Role Element    button    /^B: /
    ${pa}=    Box Of    ${a}
    ${pb}=    Box Of    ${b}
    Should Be True    ${pb}[x] < ${pa}[x]    Kadena (B, x=${pb}[x]) is drawn right of Camp Pendleton (A, x=${pa}[x]): the route goes round the world.
    No Side Scroll
    Ui Writes Should Not Have Been Tried

Check Place Card And Sticky Titles
    [Documentation]    #508: a place on the Operations map opens its card by its marker (mock: focus=place:5; local and
    ...                live: the first place the map lists around Camp Pendleton, GET /operations/map, with its spot).
    ...                #562: Find and lists keeps On the map's title just under the panel's header while the panel scrolls
    ...                (skips when it is too short to scroll).
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Map Page    protected/map?focus=place%3A5    1440    900    the Operations map
    ELSE
        Open Map Page    ${NONE}    1440    900
        ${map}=    Api Call    GET    /operations/map?bbox=-117.75,33,-117.25,33.5
        ${body}=    Set Variable If    $map['status'] == 200 and isinstance($map['body'], dict)    ${map}[body]    ${{ {} }}
        ${places}=    Evaluate    [p for p in ($body.get('places') or []) if p.get('lat') is not None and p.get('lon') is not None]
        Skip If    not $places    The ${TARGET} Operations map lists no place around Camp Pendleton.
        ${p}=    Set Variable    ${places}[0]
        Go Ui Page    protected/map?focus=place%3A${p}[id]&at=${p}[lat]%2C${p}[lon]    the Operations map
    END
    ${card}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="ops-point-card"]    timeout=60s
    IF    not ${card} and not ${is_mock}
        Ui Writes Should Not Have Been Tried
        Skip    The ${TARGET} Operations map has no place 5 to open by its marker.
    END
    Should Be True    ${card}    No place card.
    Verify Role Element Visible    heading    level=2    within=[data-slot="ops-point-card"]
    Css Count Should Be    [data-slot="ops-panel-right"] [data-slot="ops-selected"]    0
    Press Keys    ${NONE}    ESCAPE
    Css Count Should Be    [data-slot="ops-point-card"]    0
    Open Map Panel
    ${panel}=    Wait For Css In    body    [data-slot="ops-panel-right"]
    ${title}=    Wait For Role Element    heading    /^On the map/    level=2    within=${panel}
    ${toggle}=    Wait For Role Element    button    within=${title}
    ${open}=    Get Element Attribute    ${toggle}    aria-expanded
    IF    $open != 'true'    Click Element    ${toggle}
    ${scrolled}=    Execute Javascript    arguments[0].scrollTop = arguments[0].scrollHeight; return arguments[0].scrollTop;    ARGUMENTS    ${panel}
    IF    ${scrolled} == 0
        Ui Writes Should Not Have Been Tried
        Skip    The panel is short enough not to scroll here (the place card was checked).
    END
    ${head}=    Element Box    [data-slot="ops-panel-right"] [data-slot="ops-panel-tools"]
    ${at}=    Box Of    ${title}
    Should Be True    abs(${at}[y] - (${head}[y] + ${head}[height])) < 10    On the map's title is at ${at}[y], not under the panel header (${head}).
    Ui Writes Should Not Have Been Tried

Check Plan Trips Map Symbols
    [Documentation]    #545: a plan's Trips map shows each place with its military symbol (mock: planned from TMR 6001).
    [Arguments]    ${width}    ${height}
    Open Map Page    protected/plans/new?requests=6001    ${width}    ${height}    the planner
    Click Role Element    button    Plan    exact=${True}
    Verify Role Element Visible    heading    Your plan    exact=${True}    level=1    timeout=60
    ${phone}=    Is Phone Width    ${width}
    IF    ${phone}    Click Role Element    button    Show map
    ${map}=    Wait For Css In    body    [data-slot="gladm-map-canvas"]    30s
    Wait Until Keyword Succeeds    30s    500ms    Find Css In    ${map}    img[src^="data:image/svg"]
    No Side Scroll

Check Hide Threat Area For Me
    [Documentation]    #566: a threat area's card has Hide for me; the area leaves the user's Distance map ("Hidden on your
    ...                maps.") and Show on my map brings it back (kept in this browser). Mock: Coast road ambush site.
    ...                Local: a threat area of the test's own. Live: the account's first area (skips when none).
    [Arguments]    ${width}    ${height}
    Open Map Page    ${NONE}    ${width}    ${height}
    ${label}=    Threat Area For This Test    Coast road ambush site
    Go Ui Page    protected/route-planner?tab=threats    the route planner
    ${item}=    Threat Area Item    ${label}
    IF    $label is None
        ${label}=    Execute Javascript    const h = arguments[0].querySelector('button[aria-label$="show on the map"]'); return h ? h.getAttribute('aria-label').replace(/: show on the map$/, '') : '';    ARGUMENTS    ${item}
    END
    ${show}=    Wait For Role Element    button    /show on the map$/    within=${item}
    Click Element    ${show}
    ${card}=    Wait For Role Element    region    ${label}    exact=${True}
    ${hide}=    Wait For Role Element    button    Hide for me    exact=${True}    within=${card}
    Click Element    ${hide}
    Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    region    ${label}    0    body
    ${item}=    Threat Area Item    ${label}
    Element Text Should Contain Now    ${item}    Hidden on your maps.
    No Side Scroll
    Click Role Element    button    Show on my map    exact=${True}    within=${item}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Not Contain    ${item}    Hidden on your maps.
    Ui Writes Should Not Have Been Tried

# ==============================================================================
# wp109-small-ui
# ==============================================================================
No Daily Use Script
    [Documentation]    The LOGSTAT report read with one item's days of supply unknown (no daily use in the window), in the
    ...                page: Fuel Oil, Diesel, or (a site without it) the first item. Nothing is saved.
    ${js}=    Catenate    SEPARATOR=\n
    ...    (() => { const original = window.fetch.bind(window);
    ...      window.fetch = async (input, init) => { const response = await original(input, init);
    ...        const url = typeof input === 'string' ? input : input instanceof URL ? input.href : input.url;
    ...        if (!/\\/logstats\\/report\\b/.test(url) || !response.ok) return response;
    ...        const rows = await response.clone().json(); if (!Array.isArray(rows) || !rows.length) return response;
    ...        const pick = rows.some((r) => r.commodityName === 'Fuel Oil, Diesel') ? 'Fuel Oil, Diesel' : rows[0].commodityName;
    ...        const out = rows.map((r) => r.commodityName === pick ? {...r, dosStatus: 'NA', daysOfSupply: null} : r);
    ...        return new Response(JSON.stringify(out), {status: 200, headers: {'Content-Type': 'application/json'}}); }; })();
    RETURN    ${js}

Check Days Of Supply No Daily Use
    [Documentation]    #854: Days of supply says No daily use yet, and the key explains it. Local and live: the account's own
    ...                LOGSTAT report with one item's daily use answered as none in the page (skips when it lists nothing).
    [Arguments]    ${width}    ${height}
    ${js}=    No Daily Use Script
    Open Ui Page    protected/logstat?tab=supply&measure=days    ${width}    ${height}    scripts=${js}    what=LOGSTAT
    ${is_mock}=    Is Mock Mode
    ${has}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    30s    500ms    Shown Text Count Should Be Above    No daily use yet    0
    IF    not ${has} and not ${is_mock}
        ${empty}=    Run Keyword And Return Status    Page Should Not Contain Element    css:[data-slot=logstat-days-key]
        Skip If    ${empty}    The ${TARGET} account's LOGSTAT report lists no items.
    END
    Should Be True    ${has}    No "No daily use yet" on Days of supply.
    Css Text Should Match    [data-slot=logstat-days-key]    No daily use yet: the item needs two
    Ui Writes Should Not Have Been Tried

Shown Text Count Should Be Above
    [Arguments]    ${text}    ${count}
    ${n}=    Execute Javascript
    ...    const out = []; const w = document.createTreeWalker(document.body, NodeFilter.SHOW_ELEMENT);
    ...    while (w.nextNode()) { const el = w.currentNode; if (el.children.length === 0 && el.textContent.trim() === arguments[0] && el.getClientRects().length) out.push(el); }
    ...    return out.length;
    ...    ARGUMENTS    ${text}
    Should Be True    ${n} > int(${count})

Check World Clocks Zone Marks
    [Documentation]    #849: world clocks mark every time with its zone (Zulu nnnnZ; Japan nnnnI).
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/today    ${width}    ${height}
    ${list}=    Open World Clocks
    ${first}=    Wait For Role Element    listitem    within=${list}
    Wait Until Keyword Succeeds    15s    250ms    Element Text Should Match    ${first}    \\d{4}Z
    ${dialog}=    Wait For Role Element    dialog    World clocks    exact=${True}
    ${add}=    Wait For Role Element    combobox    Add a clock    exact=${True}    within=${dialog}
    Select From List By Value    ${add}    Asia/Tokyo
    Click Role Element    button    Add    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    15s    250ms    Element Text Should Match    ${list}    \\d{4}I
    Ui Writes Should Not Have Been Tried

Check Start Here Tiles Even
    [Documentation]    #856: the Start here tiles on Today are all the same height (the ones on screen; a phone shows 3).
    [Arguments]    ${width}    ${height}
    Open Ui Page    ${NONE}    ${width}    ${height}    today_job=dispatcher
    Open Today View
    Wait Until Element Is Visible    css:[data-slot=start-here-tiles] [data-start-tile]    timeout=20s
    Settle Animations
    ${heights}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-slot=start-here-tiles] [data-start-tile]')].filter((el) => el.getClientRects().length && getComputedStyle(el).visibility !== 'hidden').map((el) => Math.round(el.getBoundingClientRect().height));
    ${kinds}=    Evaluate    len(set($heights))
    Should Be Equal As Integers    ${kinds}    1    The Start here tiles are not all one height: ${heights}
    Ui Writes Should Not Have Been Tried

Check My Feedback Sent From Link
    [Documentation]    #815: My feedback links to the page an item was sent from, in a new tab. Mock: "Where do I change my
    ...                unit?" (sent from Today). Local and live: the first of the account's items sent from a GLADM page
    ...                (skips when none is).
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/feedback/mine    ${width}    ${height}    what=My feedback
    Have A Feedback Item Of My Own On Local
    ${is_mock}=    Is Mock Mode
    ${link}=    Open My Feedback Item With A Sent From Link
    Element Attribute Value Should Be    ${link}    target    _blank
    ${href}=    Get Element Attribute    ${link}    href
    IF    ${is_mock}
        Should Match Regexp    ${href}    /protected/today$
    ELSE
        Should Match Regexp    ${href}    /protected/
    END
    Ui Writes Should Not Have Been Tried

Open My Feedback Item With A Sent From Link
    [Documentation]    Opens My feedback's items one by one (up to 10; mock: "Where do I change my unit?") until one shows
    ...                Open the page it was sent from; returns that link. Skips (local, live) when none does.
    ${is_mock}=    Is Mock Mode
    Wait Until Page Contains Element    css:main button[aria-expanded]    timeout=20s
    ${n}=    Get Element Count    css:main button[aria-expanded]
    ${n}=    Evaluate    min(${n}, 10)
    FOR    ${i}    IN RANGE    ${n}
        ${buttons}=    Get WebElements    css:main button[aria-expanded]
        ${button}=    Set Variable    ${buttons}[${i}]
        ${name}=    Get Text    ${button}
        IF    ${is_mock} and 'Where do I change my unit?' not in $name    CONTINUE
        ${open}=    Get Element Attribute    ${button}    aria-expanded
        IF    $open != 'true'    Click Element    ${button}
        ${link}=    First Shown    [data-slot=feedback-sent-from]    3s
        IF    $link is not None    RETURN    ${link}
    END
    Skip If    not ${is_mock}    None of the ${TARGET} account's first ${n} feedback items was sent from a GLADM page.
    Fail    No item shows Open the page it was sent from.

Check Missions Inbox Forwarding Unit
    [Documentation]    #822: the missions Inbox shows Forwarding unit (a table that fits its box; a phone shows cards).
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/missions?bin=1    ${width}    ${height}    what=Missions
    Wait Until Keyword Succeeds    20s    250ms    Inbox Table Or Cards
    ${tables}=    Count Role Elements    table    Inbox, TMRs to plan    exact=${True}
    IF    ${tables} > 0
        ${table}=    Wait For Role Element    table    Inbox, TMRs to plan    exact=${True}
        Verify Role Element Visible    columnheader    Forwarding unit    exact=${True}    within=${table}
        ${overflow}=    Execute Javascript    const box = arguments[0].parentElement; return box.scrollWidth - box.clientWidth;    ARGUMENTS    ${table}
        Should Be True    ${overflow} <= 1    The Inbox table scrolls sideways in its box by ${overflow}px.
    END
    Ui Writes Should Not Have Been Tried

Inbox Table Or Cards
    ${t}=    Count Role Elements    table    Inbox, TMRs to plan    exact=${True}
    ${l}=    Count Role Elements    list    Inbox, TMRs to plan    exact=${True}
    Should Be True    ${t} + ${l} > 0

Check Missions All Bin Forwarding Unit
    [Documentation]    #822: the All bin (every other Mission manager bin's missions) shows Forwarding unit; the page does
    ...                not scroll sideways.
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/missions?bin=8    ${width}    ${height}    what=Missions
    Wait Until Keyword Succeeds    20s    250ms    All Table Or Cards
    ${tables}=    Count Role Elements    table    within=main
    IF    ${tables} > 0
        ${table}=    Wait For Role Element    table    within=main
        Verify Role Element Visible    columnheader    Forwarding unit    exact=${True}    within=${table}
        ${overflow}=    Execute Javascript    return document.documentElement.scrollWidth - document.documentElement.clientWidth;
        Should Be True    ${overflow} <= 1    The page scrolls sideways by ${overflow}px.
    END
    Ui Writes Should Not Have Been Tried

All Table Or Cards
    ${t}=    Count Role Elements    table    within=main
    ${l}=    Count Role Elements    list    /missions$/    within=main
    Should Be True    ${t} + ${l} > 0

# ==============================================================================
# wp121-long-forms
# ==============================================================================
Ui Pick Place
    [Documentation]    Types into a place box and picks ${option}; local and live: the first place offered when the site
    ...                has no such place (skips when none is). Copied from WP-02's Pick Place.
    [Arguments]    ${combobox}    ${typed}    ${option}
    Fill Role Element    combobox    ${combobox}    ${typed}
    ${named}=    Run Keyword And Return Status    Verify Role Element Visible    option    ${option}    timeout=10
    IF    ${named}
        Click Role Element    option    ${option}
        RETURN
    END
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    Fail    No ${option} place.
    ${any}=    Run Keyword And Return Status    Verify Role Element Visible    option    timeout=5
    Skip If    not ${any}    The ${TARGET} places list offers nothing for "${typed}".
    Click Role Element    option

Ui Add Line Item
    [Arguments]    ${typed}    ${option}    ${count}
    Fill Role Element    combobox    /^Find an item to add/    ${typed}
    ${found}=    Run Keyword And Return Status    Verify Role Element Visible    option    ${option}    timeout=15
    ${is_mock}=    Is Mock Mode
    Skip If    not ${is_mock} and not ${found}    The ${TARGET} catalogue offers no ${option} item for "${typed}".
    Click Role Element    option    ${option}
    Wait Until Keyword Succeeds    10s    250ms    Css Count Should Be    [data-testid="line-item"]    ${count}

In Main View
    [Arguments]    ${element}
    ${in}=    Execute Javascript
    ...    const r = arguments[0].getBoundingClientRect(); const main = (document.getElementById('main-content') || document.documentElement).getBoundingClientRect();
    ...    return r.bottom > main.top && r.top < main.bottom;
    ...    ARGUMENTS    ${element}
    Should Be True    ${in}    Not in view of the main area.

Long Form Checks
    Settle Animations
    Run Accessibility Audit    include_selector=main
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth > document.documentElement.clientWidth;
    Should Not Be True    ${over}    The page scrolls sideways.

Check Long LSR Lines
    [Documentation]    #909 #910: eleven LSR lines (ten rations, one 5.56 mm); Top / Bottom only on the long form and they
    ...                reach the ends; Collapse all, Showing 10 of 11, the find box (Enter does not press Next), Show all
    ...                and Expand item 4; Next reaches Check and save. Nothing is saved (the form is left there). Local:
    ...                its 5.56 mm item is found by "5.56" (no DODIC A059 in its catalogue).
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/requests/new?type=LSR    ${width}    ${height}    theme=dark    what=New LSR
    ${heading}=    Set Variable    css:[data-testid="wizard-heading"]
    Css Text Should Be    [data-testid="wizard-heading"]    What    timeout=30s
    ${phone}=    Wait For Role Element    textbox    /^Phone/
    ${value}=    Get Value    ${phone}
    IF    $value == ''    Input Text    ${phone}    760-555-0123
    Click Role Element    button    Next    exact=${True}
    Css Text Should Be    [data-testid="wizard-heading"]    Where and when
    Ui Pick Place    /^Pickup\\/Departure Location/    Horno    /Camp Horno/
    Ui Pick Place    /^Delivery\\/Destination Location/    Twentynine    /MCAGCC Twentynine Palms/
    Click Role Element    button    Next    exact=${True}
    Css Text Should Be    [data-testid="wizard-heading"]    Line items
    Role Count Should Be    group    The form    0    body
    ${ammo}=    Set Variable If    $TARGET == 'local'    5.56    A059
    FOR    ${n}    IN RANGE    1    12
        IF    ${n} == 11
            Ui Add Line Item    ${ammo}    /5\\.56/    ${n}
        ELSE
            Ui Add Line Item    Meal    /Meal, Ready-to-Eat/    ${n}
        END
        ${items}=    Get WebElements    css:[data-testid="line-item"]
        ${qty}=    Wait For Role Element    spinbutton    /^Supply Quantity/    within=${items}[${{ ${n} - 1 }}]
        Wait Until Keyword Succeeds    5s    200ms    Element Should Be Focused    ${qty}
        Input Text    ${qty}    ${{ ${n} * 10 }}
    END
    ${items}=    Get WebElements    css:[data-testid="line-item"]
    Fill Role Element    textbox    /^Comments/    Range week    within=${items}[10]
    ${jump}=    Wait For Role Element    group    The form    exact=${True}
    Click Role Element    button    Bottom of the form    exact=${True}    within=${jump}
    ${save}=    Wait For Role Element    button    Save draft    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    In Main View    ${save}
    Click Role Element    button    Top of the form    exact=${True}    within=${jump}
    ${title}=    Wait For Role Element    heading    level=1
    Wait Until Keyword Succeeds    10s    250ms    In Main View    ${title}
    Wait Until Keyword Succeeds    5s    200ms    Element Should Be Focused    ${title}
    Long Form Checks
    Click Role Element    button    Collapse all    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Css Count Should Be    [data-testid="line-item"][data-collapsed]    10
    ${items}=    Get WebElements    css:[data-testid="line-item"]
    ${summary}=    Wait For Css In    ${items}[2]    [data-testid="line-item-summary"]
    Element Text Should Contain Now    ${summary}    30
    Css Text Should Be    [data-testid="line-items-list-count"]    Showing 10 of 11 line items
    ${box}=    Wait For Role Element    searchbox    Find line items    exact=${True}
    ${find}=    Set Variable If    $TARGET == 'local'    5.56    a059
    Input Text    ${box}    ${find}
    Press Keys    ${box}    ENTER
    Css Text Should Be    [data-testid="wizard-heading"]    Line items
    Wait Until Keyword Succeeds    10s    250ms    Css Count Should Be    [data-testid="line-item"]    1
    Css Text Should Match    [data-testid="line-item"]    Item 11: Supply · Class V
    Press Keys    ${box}    CTRL+a    BACKSPACE
    Wait Until Keyword Succeeds    5s    200ms    Field Value Matches    ${box}    ^$
    Click Role Element    button    Show all 11    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Css Count Should Be    [data-testid="line-item"]    11
    ${items}=    Get WebElements    css:[data-testid="line-item"]
    Click Role Element    button    Expand item 4    exact=${True}    within=${items}[3]
    ${qty}=    Wait For Role Element    spinbutton    /^Supply Quantity/    within=${items}[3]
    Field Value Should Match    ${qty}    ^40$
    Long Form Checks
    Click Role Element    button    Next    exact=${True}
    Css Text Should Be    [data-testid="wizard-heading"]    Check and save    timeout=20s
    Ui Writes Should Not Have Been Tried

Check My Feedback Total
    [Documentation]    #898: My feedback shows the total at the top, above the list and in view. Local and live: the
    ...                account's own feedback (skips when it has sent none).
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/feedback/mine    ${width}    ${height}    theme=light    what=My feedback
    ${is_mock}=    Is Mock Mode
    ${has}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="feedback-mine-total"]    timeout=20s
    Skip If    not ${has} and not ${is_mock}    The ${TARGET} account has sent no feedback (no total shown).
    Css Text Should Match    [data-slot="feedback-mine-total"]    ^\\d+ reports?$
    ${total}=    Get WebElement    css:[data-slot="feedback-mine-total"]
    ${first}=    Wait For Role Element    button    /#\\d+ · /
    ${t}=    Box Of    ${total}
    ${f}=    Box Of    ${first}
    Should Be True    ${t}[y] < ${f}[y]    The total is not above the list.
    Wait Until Keyword Succeeds    10s    250ms    In Main View    ${total}
    Long Form Checks
    Ui Writes Should Not Have Been Tried

# ==============================================================================
# wp95-wording-menus
# ==============================================================================
Check Policies Wording
    [Documentation]    #376: the password notice says Department of War; the DoD warning keeps its heading and text.
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/help/policies    ${width}    ${height}    reduced_motion=${True}    what=Notices and policies
    Verify Role Element Visible    heading    US Department of Defense warning statement    within=main    timeout=20
    Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    css:main    This is a Department of Defense Computer System
    ${war}=    Execute Javascript    return document.querySelector('main').textContent.includes('Passwords protect this Department of War information system');
    Should Be True    ${war}    The password notice does not say Department of War.
    No Side Scroll
    Ui Writes Should Not Have Been Tried

Check Couldnt Plan Wording
    [Documentation]    #565 (mock): six TMRs planned with some left out; Couldn't plan says they stay requests and Accept
    ...                names the planned trips (Accept is only asked, not answered).
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/plans/new?requests=6001,6002,6003,6004,6005,6006    ${width}    ${height}    reduced_motion=${True}
    Click Role Element    button    Plan    exact=${True}
    Verify Role Element Visible    heading    Your plan    level=1    timeout=60
    ${unplanned}=    Wait For Role Element    region    /Couldn't plan/
    Element Text Should Contain Now    ${unplanned}    Accepting takes only the planned trips below. These stay requests
    ${accept}=    Wait For Role Element    button    /^Accept the (planned trip|\\d+ planned trips)$/
    Role Count Should Be    button    Accept plan    0    body
    No Side Scroll
    Click Element    ${accept}
    ${ask}=    Wait For Role Element    alertdialog    Accept this plan?
    Element Text Should Contain Now    ${ask}    stays open

Check System Instances This System
    [Documentation]    #704: the site's own instance is "This system", with no approval status.
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/admin/system/systemInstances    ${width}    ${height}    reduced_motion=${True}
    ...    roles=["GENERALUSER", "SystemSupportPersonnel"]    what=System instances
    Main Text Should Match Line    ^This system · 
    Verify Element Does Not Contain Text    main    Denied System Instance
    ${auth}=    Wait For Role Element    textbox    Authorization    exact=${True}    within=main
    Field Value Should Match    ${auth}    ^Not needed \\(this system\\)$
    No Side Scroll
    Ui Writes Should Not Have Been Tried

Check Exercise Report In Palette
    [Documentation]    #526: on Exercises (the LogC2 app), Ctrl K "exercise" offers the Exercise events report, which opens.
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/admin/exercises    ${width}    ${height}    reduced_motion=${True}    roles=["GENERALUSER", "EVENTMANAGER"]    what=Exercises
    Verify Role Element Visible    heading    Exercises    exact=${True}    level=1    timeout=20
    Click Role Element    button    Search and create    exact=${True}    within=header
    ${dialog}=    Wait For Role Element    dialog    Search    exact=${True}
    ${box}=    Wait For Role Element    combobox    within=${dialog}
    Input Text    ${box}    exercise
    Click Role Element    option    /Exercise events report/    within=${dialog}    timeout=20
    Wait For Url Pattern    /protected/admin/exercises/report
    Verify Role Element Visible    heading    Exercise events report    exact=${True}    level=1    timeout=20
    Ui Writes Should Not Have Been Tried

Check Users Not Used 35 Days
    [Documentation]    #493: Admin › Users with Sign-in "Not used for 35 days (or never)" lists accounts. Mock:
    ...                demo.newcomer. Local and live: any listed account (skips on live when none is).
    [Arguments]    ${width}    ${height}
    Open Ui Page    protected/admin/users?signIn=not-used-35    ${width}    ${height}    reduced_motion=${True}
    ...    roles=["GENERALUSER", "SystemSupportPersonnel"]    what=Admin users
    IF    int($width) >= 768
        ${select}=    Wait For Role Element    combobox    Sign-in    exact=${True}    within=main    timeout=20
        Field Value Should Match    ${select}    ^not-used-35$
    END
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Verify Role Element Visible    link    demo.newcomer    exact=${True}    within=main    timeout=20
    ELSE
        ${any}=    Run Keyword And Return Status    Wait Until Page Contains Element    css:main a[href*="/protected/admin/user"]    timeout=20s
        Skip If    not ${any} and $TARGET == 'live'    No live account is unused for 35 days.
        Should Be True    ${any}    No account listed.
    END
    No Side Scroll
    Ui Writes Should Not Have Been Tried

Check Send Feedback Moves Aside
    [Documentation]    #489 (computer): Send feedback's Move to the side moves it right (still on screen), and dragging
    ...                its top bar moves it by the drag. Nothing is sent (the dialog is left open).
    Open Ui Page    protected/help/policies    1440    900    reduced_motion=${True}    what=Notices and policies
    Click Role Element    button    Feedback    exact=${True}    within=header
    ${dialog}=    Wait For Role Element    dialog    Send feedback    exact=${True}
    Settle Animations
    ${before}=    Box Of    ${dialog}
    Click Role Element    button    Move to the side    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Attribute Value Should Be    ${dialog}    data-moved    ${EMPTY}
    Settle Animations
    ${after}=    Box Of    ${dialog}
    Should Be True    ${after}[x] - ${before}[x] > 200    Move to the side moved it only ${{ $after['x'] - $before['x'] }}px.
    Should Be True    ${after}[x] + ${after}[width] <= 1440    It is off the screen.
    Verify Role Element Visible    button    Back to the middle    exact=${True}    within=${dialog}
    ${bar}=    Wait For Css In    ${dialog}    [data-slot="feedback-drag"]
    ${b}=    Box Of    ${bar}
    ${x}=    Evaluate    $b['x'] + 20
    ${y}=    Evaluate    $b['y'] + 5
    Mouse Move To Point    ${x}    ${y}
    Mouse Down At Point    ${x}    ${y}
    Mouse Move To Point    ${{ $x - 200 }}    ${{ $y + 100 }}    steps=5    pressed=${True}
    Mouse Up At Point    ${{ $x - 200 }}    ${{ $y + 100 }}
    ${dragged}=    Box Of    ${dialog}
    Should Be Equal As Integers    ${{ round($after['x'] - $dragged['x']) }}    200
    Should Be Equal As Integers    ${{ round($dragged['y'] - $after['y']) }}    100
    Ui Writes Should Not Have Been Tried

Check Admin Feedback Sent Dates
    [Documentation]    #494: Admin › Feedback filters by Sent from / Sent to (this year), with the table.
    [Arguments]    ${width}    ${height}
    ${year}=    Evaluate    __import__('datetime').date.today().year
    Open Ui Page    protected/admin/feedback?from=${year}-01-01&to=${year}-12-31    ${width}    ${height}    reduced_motion=${True}
    ...    what=Admin feedback
    Have A Feedback Item Of My Own On Local
    Verify Role Element Visible    textbox    Sent from    exact=${True}    within=main    timeout=20
    Verify Role Element Visible    textbox    Sent to    exact=${True}    within=main
    Verify Role Element Visible    table    within=main    timeout=20
    No Side Scroll
    Ui Writes Should Not Have Been Tried

Have A Feedback Item Of My Own On Local
    [Documentation]    Local: when the signed-in account has sent no feedback (a fresh database, or a parallel slot's own
    ...                copy of the account), sends one item from the Requests page and reloads; Close Feedback Items Of
    ...                This Test (teardown) closes it as Won't do. Live and mock: nothing.
    ${is_mock}=    Is Mock Mode
    IF    $TARGET != 'local' or ${is_mock}    RETURN
    ${mine}=    Api Call    GET    /feedback/mine?page=0&size=1
    Should Be Equal As Integers    ${mine}[status]    200    Listing my feedback: ${mine}[body]
    IF    ${mine}[body][results]    RETURN
    ${body}=    Create Dictionary    type=question    title=E2E test item (cross-cutting UI, closed after the test): sent from Requests
    ...    description=Made by the taf-gladm e2e test "${TEST NAME}". Not a real finding.    pageUrl=/protected/requests
    ...    context=${{ {'roles': [], 'viewport': '1440x900', 'recentErrors': []} }}
    ${r}=    Local Api Write    POST    /feedback    ${body}
    Should Be True    ${r}[status] in (200, 201)    Sending the test's feedback item was refused (${r}[status]): ${r}[body]
    Set Test Variable    ${UI_FEEDBACK_TO_CLOSE}    ${r}[body][id]
    Reload Page
    Wait For Loader Dismissed

Close Feedback Items Of This Test
    [Documentation]    Teardown: the item Have A Feedback Item Of My Own On Local sent, closed as Won't do.
    ${id}=    Get Variable Value    ${UI_FEEDBACK_TO_CLOSE}    ${NONE}
    IF    $id is None    RETURN
    ${r}=    Local Api Write    PATCH    /feedback/${id}    ${{ {'status': 'wont_do'} }}
    Should Be Equal As Integers    ${r}[status]    200    Closing feedback item \#${id}: ${r}[body]

Local Api Write
    [Documentation]    Local only (Require Writable Target): a test's own setup or cleanup write through the API, let past
    ...                the page's write backstop for this one call (the page's own writes stay blocked).
    [Arguments]    ${method}    ${path}    ${body}=${NONE}
    Require Writable Target
    ${was}=    Execute Javascript    const b = window.__gladmE2EBlockWrites; window.__gladmE2EBlockWrites = null; return b || null;
    TRY
        ${result}=    Api Call    ${method}    ${path}    ${body}
    FINALLY
        Execute Javascript    window.__gladmE2EBlockWrites = arguments[0];    ARGUMENTS    ${was}
    END
    RETURN    ${result}
