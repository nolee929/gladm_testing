*** Settings ***
Documentation     Keyboard-only walk steps for the WP-15 keyboard suite (tests/e2e/e2e_keyboard_tests.robot): opening a
...               page at 1440 or 390 (no touch: the spec's walks run in desktop Chromium at both widths), the live write
...               backstop and its final check, Live Stops Here, a client-side stand-in for the site's menu flag
...               (enableSimplifiedNavigation), the map registry the map walks read (window.__gladmMaps), the file chooser
...               taken over by CDP, and the records the local runs make for themselves (an LSR submitted to 1st DSB, a
...               TMR submitted to demo.all's company, a mission from a TMR of the test's own; copies of the WP-02 and WP-03
...               keywords under new names). The walk itself is resources/KeyboardWalk.py.
Library           OperatingSystem
Library           ./KeyboardWalk.py
Resource          e2e_fixtures.resource
Resource          e2e_shared_steps.resource
Resource          e2e_local_data.resource

*** Variables ***
# Live backstop (non-GET only): every write the walked flows could make: requests (save, submit, approve, acknowledge,
# forward) and their files, missions and loads and crews, watch log entries and MEDEVACs, LOGSTAT reports, ammunition
# requirements, War Reserve runs, Future ops plans and COAs, LogC2 orders, naval plans, user roles and units, data
# feeds, exports, feedback, plans, the user's own settings. Request searches (POST .../search) are reads, not matched.
${KB_WRITES}            /transportation-requests(?!/search)|/transportationRequestFiles/|/missions|/ra(/|\\?|$)|/watchlogs|/logstat|/ammo/|/war-reserve|/fops/|/apps/fops/api/(?!mipval/validate)|/permissions|/user/\\d+|/admin/|/feeds|/logc2/|/naval/|/exports/record|/feedback|/plans(/|\\?|$)|/master-logs
# window.__gladmMaps: each map the page makes is kept there (GladmMap pushes into it), so a test reads its centre.
${KB_WATCH_MAPS}        window.__gladmMaps = [];
${KB_MAP_VIEW_JS}       const maps = window.__gladmMaps || []; const map = maps[maps.length - 1];
...                     if (!map) return null; const c = map.getCenter(); return {lng: c.lng, lat: c.lat, styled: map.isStyleLoaded() === true};
# The site's menu flag as the page reads it: GET /system/features answered with enableSimplifiedNavigation __ON__ (a
# script in the page around fetch; the server's own flag is not changed). __ON__ is replaced by true or false.
${KB_FEATURES_JS}       (function () { const real = window.fetch.bind(window); window.fetch = async function (input, init) {
...                     const res = await real(input, init); const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
...                     if (!/[/]system[/]features([?]|$)/.test(url) || !res.ok) return res;
...                     let list = []; try { list = await res.clone().json(); } catch (e) { return res; }
...                     if (!Array.isArray(list)) return res;
...                     const out = list.filter((f) => f.name !== 'enableSimplifiedNavigation').concat([{ id: 9999, name: 'enableSimplifiedNavigation', enabled: __ON__ }]);
...                     return new Response(JSON.stringify(out), { status: 200, headers: { 'Content-Type': 'application/json' } }); }; })();
&{KB_ACCOUNT}           role=button    name=/^Account menu/    within=header, [role="banner"]
&{KB_GUNNY}             role=button    name=Gunny (AI assistant)    within=header, [role="banner"]
&{KB_SEARCH}            role=button    name=Search and create    within=header, [role="banner"]
&{KB_NEXT}              role=button    name=Next    exact=${True}    within=main
${KB_NO_GUNNY}          Gunny (the AI assistant) is off on this site (GET /ai/status absent, as on the local stack), so there is no help entry to walk to.
${KB_NO_FOPS}           The local stack has no Future ops back end (its plans, COAs and hand-off do not load there).

*** Keywords ***
# ==============================================================================
# Opening a page
# ==============================================================================
Open Kb Page
    [Documentation]    Opens the browser at ${width} (844 high at 390, else 900; no touch: the spec's walks run in desktop
    ...                Chromium at both widths) with the live write backstop, the map registry and, when ${simplified} is
    ...                given, the site's menu flag as the page reads it (a script in the page answers GET /system/features
    ...                with enableSimplifiedNavigation on or off; nothing is sent). Mock roles and extra roles are mock
    ...                seeds only (the local and live accounts keep their own). Goes to ${path} (none: stays on the landing).
    ...                local_user: sign in as that demo login on the local stack.
    [Arguments]    ${path}    ${width}=1440    ${simplified}=${NONE}    ${roles}=${NONE}    ${extra_roles}=${NONE}
    ...    ${local_user}=${NONE}
    ${height}=    Set Variable If    int($width) == 390    844    900
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${roles}=    Set Variable    ${NONE}
        ${extra_roles}=    Set Variable    ${NONE}
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${False}    roles=${roles}
    ...    extra_roles=${extra_roles}    local_user=${local_user}
    # Live only (Live Should Not Write blocks on the local stack too, where these walks write).
    ${is_live}=    Is Live Mode
    IF    ${is_live}    Block App Writes    ${KB_WRITES}
    Add CDP Init Script    ${KB_WATCH_MAPS}
    IF    $simplified is not None
        ${on}=    Evaluate    'true' if ${simplified} else 'false'
        IF    ${is_mock}
            Set LocalStorage On Init    gladm.mock.features    {"enableSimplifiedNavigation": ${on}}
        ELSE
            Add CDP Init Script    ${{ $KB_FEATURES_JS.replace('__ON__', $on) }}
        END
    END
    Start Keyboard Walk
    IF    $path is not None    Goto E2E App    ${path}

Kb Goto
    [Documentation]    gotoApp(path) in a walk that is already open (the walk keeps its problems).
    [Arguments]    ${path}    ${what}=this page
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${what}

Kb Writes Should Not Have Been Tried
    [Documentation]    Live: the page tried no write that the backstop stopped. The user's own saved settings
    ...                (/user/{id}/settings) are blocked too but not counted.
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    ${all}=    Get Captured Fetch Requests
    ${tried}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if (f.get('status') == -2 or f.get('error') == 'BlockedByTest') and not re.search(r'/user/\\d+/settings', f.get('url', ''))]
    ...    modules=re
    Should Be Empty    ${tried}    The page tried to write on the live site (stopped by the test's backstop): ${tried}

Kb Live Stops Here
    [Documentation]    Live: what follows writes. Checks the walk so far and that no write was tried, then ends the test
    ...                as passed. Local and mock: carry on.
    [Arguments]    ${what}
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    Walk Problems Should Be Empty
    Kb Writes Should Not Have Been Tried
    Pass Execution    Live stops before ${what} (a server write); the rest runs on the local stack and in mock mode.

Kb Done
    [Documentation]    The end of a walk: no focus problems, and (live) no write tried.
    [Arguments]    ${label}=${EMPTY}
    Walk Problems Should Be Empty    ${label}
    Kb Writes Should Not Have Been Tried

Skip Unless Gunny
    [Documentation]    Skips when the top bar has no Gunny (the AI assistant is off on this site). At 390 the help entry is the
    ...                account menu's Gunny item, so the account menu is looked into.
    [Arguments]    ${width}=1440
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    IF    int($width) == 390
        ${account}=    Wait For Role Element    button    /^Account menu/    within=header, [role="banner"]
        Focus Element By Script    ${account}
        Walk Press Only    Enter
        ${has}=    Run Keyword And Return Status    Verify Role Element Visible    menuitem    Gunny (AI assistant)    timeout=5
        Walk Press Only    Escape
        Verify Role Element Hidden    menu
    ELSE
        ${has}=    Run Keyword And Return Status    Verify Role Element Visible    button    Gunny (AI assistant)
        ...    within=header, [role="banner"]    timeout=8
    END
    Skip If    not ${has}    ${KB_NO_GUNNY}

Kb Element
    [Documentation]    The first shown element of a role spec (dict) or CSS locator.
    [Arguments]    ${target}    ${timeout}=15
    IF    isinstance($target, dict)
        ${el}=    Wait For Role Element    ${target}[role]    ${target.get('name')}    exact=${target.get('exact', False)}
        ...    within=${target.get('within')}    timeout=${timeout}
    ELSE
        Wait Until Element Is Visible    ${target}    timeout=${timeout}s
        ${el}=    Get WebElement    ${target}
    END
    RETURN    ${el}

Map View
    ${view}=    Execute Javascript    ${KB_MAP_VIEW_JS}
    RETURN    ${view}

Map Should Be Styled
    ${view}=    Map View
    Should Not Be Equal    ${view}    ${None}    No map was made on this page.
    Should Be True    ${view}[styled]    The map has not loaded its style yet.

Map Should Have Moved
    [Arguments]    ${before}    ${direction}
    ${after}=    Map View
    IF    $direction == 'Move right'
        Should Be True    ${after}[lng] > ${before}[lng] + 1e-6
    ELSE IF    $direction == 'Move left'
        Should Be True    ${after}[lng] < ${before}[lng] - 1e-6
    ELSE IF    $direction == 'Move up'
        Should Be True    ${after}[lat] > ${before}[lat] + 1e-6
    ELSE
        Should Be True    ${after}[lat] < ${before}[lat] - 1e-6
    END

Move Map By Buttons
    [Documentation]    Opens "Move the map" by keyboard (in ${scope}, CSS) and moves the view each way with its buttons.
    [Arguments]    ${scope}
    ${toggle}=    Create Dictionary    role=button    name=Move the map    exact=${True}    within=${scope}
    Walk Tab To    ${toggle}    max=200
    ${el}=    Kb Element    ${toggle}
    Attribute Should Become    ${el}    aria-expanded    false
    Walk Press    Enter
    Attribute Should Become    ${el}    aria-expanded    true
    ${pad}=    Wait For Role Element    group    Move the map    exact=${True}    within=${scope}
    FOR    ${name}    IN    Move right    Move up    Move left    Move down
        ${button}=    Create Dictionary    role=button    name=${name}    exact=${True}    within=${pad}
        Walk Tab To    ${button}    max=8
        ${before}=    Map View
        Should Not Be Equal    ${before}    ${None}
        Walk Press    Enter
        Wait Until Keyword Succeeds    5s    200ms    Map Should Have Moved    ${before}    ${name}
    END

Map Controls Should Wear The Theme
    [Documentation]    The map's button groups wear the theme's surface (in the dark theme, no white block).
    [Arguments]    ${scope}
    ${r}=    Execute Javascript
    ...    const theme = document.documentElement.getAttribute('data-theme');
    ...    const colours = [...document.querySelectorAll(arguments[0] + ' [data-slot="gladm-map-surface"] .maplibregl-ctrl-group')].map((g) => getComputedStyle(g).backgroundColor);
    ...    return {theme, colours};
    ...    ARGUMENTS    ${scope}
    Should Not Be Empty    ${r}[colours]    No map button groups in ${scope}.
    ${want}=    Set Variable If    $r['theme'] == 'dark'    rgb(23, 24, 27)    rgb(255, 255, 255)
    FOR    ${c}    IN    @{r}[colours]
        Should Be Equal    ${c}    ${want}
    END

Wait For Map Styled
    Wait Until Element Is Visible    css:.maplibregl-canvas    timeout=30s
    Wait Until Keyword Succeeds    30s    500ms    Map Should Be Styled

# ==============================================================================
# The TCPT wizard and records of the test's own
# ==============================================================================
Kb Fill Phone If Empty
    [Arguments]    ${back}=${False}
    ${phone}=    Wait For Role Element    textbox    /^Phone/
    ${value}=    Get Element Attribute    ${phone}    value
    IF    $value == ''
        Walk Tab To    ${phone}    back=${back}
        Walk Type    760-555-0123
    END

Kb Pick Places
    [Documentation]    Where and when: Camp Horno to MCAGCC Twentynine Palms, by keyboard.
    ${from}=    Create Dictionary    role=combobox    name=/^Pickup\\/Departure Location/
    ${to}=    Create Dictionary    role=combobox    name=/^Delivery\\/Destination Location/
    Walk Pick    ${from}    Horno    /Camp Horno/
    Walk Pick    ${to}    Twentynine    /MCAGCC Twentynine Palms/

Kb Next Until Check And Save
    [Arguments]    ${label}    ${times}=6
    FOR    ${i}    IN RANGE    ${times}
        ${now}=    Get Text    css:[data-testid="wizard-heading"]
        IF    $now == 'Check and save'    BREAK
        Walk At    ${label}: ${now}
        Walk Next
    END
    Wizard Heading Should Be    Check and save

Kb Open Submitted LSR
    [Documentation]    Copy of WP-02's Open Submitted LSR For This Test. Mock: fixture LSR 7101. Local (writes allowed):
    ...                demo.all makes an LSR of the test's own from its company with one MRE line, supported by 1st DSB, and
    ...                submits it; the browser then signs in as demo.unitsupervisor (offered Approve, as the mock user is).
    ...                Returns the LSR's id.
    [Arguments]    ${width}=1440
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Kb Page    protected/requests/7101    ${width}
        RETURN    7101
    END
    Open Kb Page    ${NONE}    ${width}
    ${mine}=    Set Variable    {"id": ${LOCAL_MY_UNIT_ID}}
    ${id}=    Create Local Request    ${LOCAL_LSR_TEMPLATE_ID}    30    Submitted    requestingUnit=${mine}    originatingUnit=${mine}
    ...    createdByUnit=${mine}    supportingUnit={"id": ${LOCAL_BATTALION_ID}}    lineItems=${LOCAL_MRE_LSR_LINES}
    Close E2E Browser
    Open Kb Page    protected/requests/${id}    ${width}    local_user=${LOCAL_SUPERVISOR_LOGIN}
    Note Login Switched For Cleanup
    RETURN    ${id}

Kb Make Submitted TMR
    [Documentation]    Local: a TMR of the test's own from demo.all's 1st Platoon, supported by its company and submitted,
    ...                so demo.all is offered Acknowledge (as the mock user is for TMR 6005). Needs a signed-in page.
    ${platoon}=    Set Variable    {"id": ${LOCAL_MY_PLATOON_ID}}
    ${tmr}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${platoon}    originatingUnit=${platoon}
    ...    createdByUnit=${platoon}    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}
    Take Request Steps    ${tmr}    SUBMIT
    RETURN    ${tmr}

Kb Open New Mission
    [Documentation]    Copy of WP-03's Open New Mission For A TMR Of This Test. Mock: New mission from fixture TMR 6003.
    ...                Local (writes allowed): demo.all's own TMR (its 1st Platoon's, supported by its company), submitted
    ...                and acknowledged, then New mission from it. Live: the first listed request the account may plan
    ...                (skips when none), up to Create mission (the test stops there).
    [Arguments]    ${width}=1440
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Kb Page    protected/missions/new?tmr=6003    ${width}
        RETURN
    END
    Open Kb Page    ${EMPTY}    ${width}
    IF    $TARGET != 'local'
        Goto E2E App    protected/missions?bin=1
        Skip If Live Page Denied    Missions
        ${tmr}=    Execute Javascript
        ...    const a = [...document.querySelectorAll('main a[href]')].map((x) => new URL(x.href).pathname.match(/\\/protected\\/requests\\/(\\d+)$/)).find(Boolean);
        ...    return a ? a[1] : null;
        Skip If    $tmr is None    The live account's Mission manager Inbox has no TMR to plan.
        Goto E2E App    protected/missions/new?tmr=${tmr}
        RETURN
    END
    ${platoon}=    Set Variable    {"id": ${LOCAL_MY_PLATOON_ID}}
    ${tmr}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${platoon}    originatingUnit=${platoon}
    ...    createdByUnit=${platoon}    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}
    Take Request Steps    ${tmr}    SUBMIT    ACKNOWLEDGE
    Goto E2E App    protected/missions/new?tmr=${tmr}

Kb Walk New Mission To Create
    [Documentation]    The New mission wizard by keyboard: Next until Create mission, filling the hours and destination
    ...                when empty. Live stops before Create mission.
    Walk At    New mission
    FOR    ${i}    IN RANGE    4
        ${create}=    Count Role Elements    button    Create mission    within=main
        IF    ${create} > 0    BREAK
        ${hours}=    Count Role Elements    spinbutton    /Takes \\(hours\\)/    within=main
        IF    ${hours} > 0
            ${box}=    Wait For Role Element    spinbutton    /Takes \\(hours\\)/    within=main
            ${value}=    Get Element Attribute    ${box}    value
            IF    $value == ''
                Walk Tab To    ${box}
                Walk Type    4
            END
        END
        ${where}=    Count Role Elements    combobox    /^Destination/    within=main
        IF    ${where} > 0
            ${box}=    Wait For Role Element    combobox    /^Destination/    within=main
            ${value}=    Get Element Attribute    ${box}    value
            IF    $value == ''
                Walk Tab To    ${box}
                Walk Type    Camp Wilson
                Walk Press    Escape
            END
        END
        Walk Tab To    ${KB_NEXT}
        Walk Press    Enter
        Sleep    0.5s
    END
    ${create}=    Create Dictionary    role=button    name=Create mission    within=main
    Walk Tab To    ${create}
    Kb Live Stops Here    Create mission (POST /missions)
    Walk Go    Enter    /protected/missions/\\d+$
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Remember Created Record    mission

Kb Add One Load
    [Documentation]    Add trucks by keyboard: the first truck that fits (or, once the cargo is on a load, any free truck),
    ...                Add 1 load. ${back}: Add trucks is above the focus.
    [Arguments]    ${back}=${False}
    ${add}=    Create Dictionary    role=button    name=Add trucks    within=main
    Walk Tab To    ${add}    back=${back}
    Walk Press    Enter
    ${trucks}=    Wait For Role Element    dialog    Add trucks
    ${fits}=    Wait For Role Element    list    /^(Fits this cargo|Trucks)$/    within=${trucks}
    ${box}=    Wait For Role Element    checkbox    within=${fits}
    Walk Tab To    ${box}
    Walk Press    Space
    ${load}=    Create Dictionary    role=button    name=/^Add 1 load/    within=${trucks}
    Walk Tab To    ${load}
    Walk Press    Enter
    Verify Role Element Hidden    dialog    Add trucks    timeout=20

Kb Crew The Load
    [Documentation]    Assign drivers by keyboard: a Driver and an A-driver from the suggestions, Save crews on 1 load (and
    ...                Assign anyway when asked). ${check_change}: after each pick focus is on its Change button.
    [Arguments]    ${check_change}=${True}    ${trap}=${True}
    ${assign}=    Create Dictionary    role=button    name=Assign drivers    within=main
    Walk Tab To    ${assign}    back=${True}
    Walk Press    Enter
    ${crews}=    Wait For Role Element    dialog    Assign drivers
    FOR    ${name}    ${change}    IN    /^Driver of/    /^Change driver of/    /^A-driver of/    /^Change a-driver of/
        ${box}=    Create Dictionary    role=combobox    name=${name}    within=${crews}
        Walk Pick    ${box}    ${EMPTY}    /./    filled=${False}
        IF    ${check_change}
            ${changed}=    Create Dictionary    role=button    name=${change}    within=${crews}
            Walk Focus Should Be On    ${changed}
        END
    END
    IF    ${trap}    Walk Expect Trapped    ${crews}
    ${save}=    Create Dictionary    role=button    name=/^Save crews on 1 load$/    within=${crews}
    Walk Tab To    ${save}
    Walk Press    Enter
    ${anyway}=    Run Keyword And Return Status    Verify Role Element Visible    button    Assign anyway    within=${crews}    timeout=3
    IF    ${anyway}
        ${btn}=    Create Dictionary    role=button    name=Assign anyway    within=${crews}
        Walk Tab To    ${btn}
        Walk Press    Enter
    END
    Verify Role Element Hidden    dialog    Assign drivers    timeout=20

Choose Walk File
    [Documentation]    The page's file input gets ${file}: the chooser the keyboard opened is taken over by CDP
    ...                (Page.setInterceptFileChooserDialog), so no native window opens.
    [Arguments]    ${scope}    ${file}
    ${path}=    Normalize Path    ${file}
    Choose File    css:${scope} input[type="file"]    ${path}

# ==============================================================================
# Local clean-up
# ==============================================================================
Kb Teardown
    [Documentation]    Deletes what a local run made (requests, missions, ammunition requirements, a role given) and closes.
    Run Keyword And Ignore Error    Delete Kb Ammunition Requirements
    Run Keyword And Ignore Error    Take Back Kb Role
    Delete Created Records As Their Maker
    Close E2E Browser

Delete Kb Ammunition Requirements
    ${name}=    Get Variable Value    ${KB_AMMO_NAME}    ${NONE}
    IF    $name is None    RETURN
    ${list}=    Api Call    GET    /ammo/requirements
    ${rows}=    Evaluate    (lambda b: b if isinstance(b, list) else (b.get('content') or b.get('items') or []))($list['body'])
    FOR    ${row}    IN    @{rows}
        IF    $row.get('name') == $name
            ${d}=    Api Call    DELETE    /ammo/requirements/${row}[id]?reason=E2E%20test%20cleanup
            Log    Deleted ammunition requirement ${row}[id] (${d}[status]).
        END
    END

Take Back Kb Role
    [Documentation]    Local: takes back the role the Admin walk gave (POST /permissions/bulk with the reason).
    ${user}=    Get Variable Value    ${KB_ROLE_USER}    ${NONE}
    IF    $user is None    RETURN
    ${perms}=    Api Call    GET    /user/${user}/permission
    ${given}=    Evaluate    [p for p in $perms['body'] if re.search(r'safety ?manager', json.dumps(p), re.I)]    modules=re,json
    IF    not $given    RETURN
    ${body}=    Evaluate    {'userId': int($user), 'add': [], 'delete': $given, 'reason': 'E2E test cleanup: taking back the role the keyboard walk gave'}
    ${r}=    Api Call    POST    /permissions/bulk    ${body}
    IF    not 200 <= ${r}[status] < 300
        Log    Test cleanup: user ${user} keeps Safety manager (${r}[status] ${r}[body]); take it back on Admin > Users.    WARN
    END
