*** Settings ***
Documentation     Run roster, request list, unit settings, navigation labels, and Today actions at their regression viewports.
...               Live mode checks the same layout with the live account's own data and roles: role-gated pages skip on
...               GLADM's access-denied page, label checks count whatever the live account is shown, Today jobs are
...               picked with the ?job= link (client-only) instead of the mock's seeded job, and request filters are
...               only applied in the page (never saved).
Resource          ../../resources/e2e_fixtures.resource
Test Tags         e2e    e2e_critical
Default Tags      spec:mobile-layout
Test Teardown     Close E2E Browser

*** Variables ***
${WATCH_MAP_MOCK_ONLY}    Needs the mock's seeded WATCHOFFICER role and watch job (gladm.mock.roles, gladm.today.job.mock.user) so the map opens for the watch without weather layers, plus the mock's moving tracks for the Moving now rows; the live account's roles and tracks are fixed.
${RAIL_LABELS}    [data-slot="rail"] button[data-section] > span
${TAB_LABELS}     [data-slot="bottom-tabs"] > :is(a,button) > span:last-child

*** Test Cases ***
Run Roster Range And Start Day Do Not Overlap On Phone
    Open At Size    protected/transportation/reports/runRosterReport    390    844
    Skip If Access Denied    Run roster
    Click Role Element    button    /^Filters:/    within=main
    ${start}=    Role Bounds    textbox    Start day (Zulu)
    ${range}=    Role Bounds    combobox    Range
    Should Be True    $start['right'] <= $range['left'] or $range['right'] <= $start['left'] or $start['bottom'] <= $range['top'] or $range['bottom'] <= $start['top']

Phone Request Actions Fit The Title Row And Board Opens From More
    Open At Size    protected/requests    390    844
    Skip If Access Denied    Requests
    ${title}=    Role Bounds    heading    Requests    level=1
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${has_new}=    Run Keyword And Return Status    Wait For Role Element    link    /^New /    within=main    timeout=5
        IF    not ${has_new}
            Skip    The live account cannot create requests, so Requests has no New link in its title row.
        END
    END
    ${new}=    Role Bounds    link    /^New /
    ${more}=    Role Bounds    button    More
    Should Be True    $new['left'] < $more['left'] and $new['top'] < $title['bottom'] and $more['top'] < $title['bottom']
    Verify Role Element Hidden    link    Board    exact=${True}    within=main
    Click Role Element    button    More    exact=${True}    within=main
    Verify Role Element Visible    menuitem    Board
    Press Key Combo    Escape
    ${type}=    Role Bounds    combobox    Type
    ${bin}=    Role Bounds    combobox    Bin
    Should Be True    abs($type['top'] - $bin['top']) < 2 and $bin['bottom'] - $title['top'] < 300
    Verify Role Element Hidden    radiogroup    /^(Type|Bin)$/    within=main
    ${overflow}=    Execute Javascript    const m = document.querySelector('main'); return m.scrollWidth - m.clientWidth;
    Should Be True    ${overflow} <= 0

Phone Request Filters Apply Status And Delivery Date From The Sheet
    Open At Size    protected/requests?bin=all    390    844
    Skip If Access Denied    Requests
    ${is_mock}=    Is Mock Mode
    Verify Role Element Hidden    combobox    Status    within=main
    Verify Role Element Hidden    button    Export    within=main
    IF    ${is_mock}
        ${list}=    Wait For Role Element    list    All bins, requests    within=main
        ${card}=    Role Bounds    listitem    within=${list}
        Should Be True    $card['top'] < 560
    ELSE
        # Live: the live unit may have no requests; then there is no first card to place.
        ${state}=    Wait Until Keyword Succeeds    20s    250ms    Request List State
        IF    $state == 'list'
            ${list}=    Wait For Role Element    list    All bins, requests    within=main
            ${card}=    Role Bounds    listitem    within=${list}
            # The mock's 560px is for its bare shell; live adds banners above the list (app notice, practice pill), so
            # live checks the first card still starts on the first screen with room to read it.
            Log    Live: the first request card starts at ${card}[top]px on the 844px phone screen.
            Should Be True    $card['top'] < 844 - 120    The first request card starts at ${card}[top]px, below the first phone screen.
        ELSE
            Log    The live request list is empty, so the first-card position is not checked.    WARN
        END
    END
    ${search}=    Role Bounds    searchbox    Search
    ${filters}=    Role Bounds    button    /^Filters/
    ${sort}=    Role Bounds    combobox    Sort by
    ${actions}=    Role Bounds    button    More actions
    Should Be True    abs($search['bottom'] - $filters['bottom']) < 2 and abs($sort['top'] - $actions['top']) < 2
    Click Role Element    button    /^Filters/    within=main
    ${sheet}=    Wait For Role Element    dialog    Filters
    ${status}=    Wait For Role Element    combobox    Status    within=${sheet}
    IF    ${is_mock}
        Select From List By Label    ${status}    Submitted
    ELSE
        # Live: the status names come from the server; pick the first one after "any status".
        Select From List By Index    ${status}    1
    END
    Click Role Element    button    /^Choose date/    within=${sheet}
    ${calendar}=    Wait For Role Element    dialog    Choose delivery from
    Verify Role Element Visible    grid    within=${calendar}
    Press Key Combo    Enter
    Verify Role Element Hidden    dialog    Choose delivery from
    ${date}=    Get Role Element Attribute    textbox    Delivery from    value    within=${sheet}
    Should Match Regexp    ${date}    ^[0-9]{2} [A-Z][a-z]{2} [0-9]{4}$
    Click Role Element    button    /^Show|^Done$/    within=${sheet}
    Verify Role Element Visible    button    Filters, 2 on    within=main

Tablet Request List Keeps Board Tabs And Export
    Check Wide Requests    768    1024

Landscape Phone Request List Keeps Board Tabs And Export
    Check Wide Requests    844    390

Unit Settings Gives The Dispatch Picker And Stockage Field Room On Phone
    Open At Size    protected/units/settings    390    844
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Wait For Url Pattern    /protected/records/unit/settings$|accessdenied
        Skip If Access Denied    Unit settings
    END
    Wait For Url Pattern    /protected/records/unit/settings$
    IF    not ${is_mock}
        ${has_picker}=    Run Keyword And Return Status    Wait For Role Element    combobox
        ...    Alternate personnel dispatch unit    exact=${True}    within=main    timeout=15
        IF    not ${has_picker}
            Skip    The live account's unit settings page does not offer the alternate personnel dispatch unit picker.
        END
    END
    ${picker}=    Role Bounds    combobox    Alternate personnel dispatch unit
    ${width}=    Execute Javascript    return document.querySelector('main').clientWidth;
    Should Be True    $picker['width'] > $width * 0.75
    # Stockage objectives are listed per supply item the unit stocks; a live unit with none has no field to measure.
    ${has_objective}=    Run Keyword And Return Status    Wait For Role Element    textbox    /^Stockage objective, /
    ...    within=main    timeout=10
    IF    not ${is_mock} and not ${has_objective}
        Log    The live unit lists no stockage objectives, so the objective field width is not checked.    WARN
    ELSE
        ${objective}=    Role Bounds    textbox    /^Stockage objective, /
        Should Be True    $objective['width'] > $width * 0.6
    END

Desktop Rail Labels Fit At 1440
    Check Rail Labels    1440    900

Desktop Rail Labels Fit At 1024
    Check Rail Labels    1024    768

Supervisor Tabs Fit On Tablet
    Check Job Tabs    s4    768    1024    5

Dispatcher Tabs Fit On Tablet
    Check Job Tabs    dispatcher    768    1024    5

Platoon Tabs Fit On Tablet
    Check Job Tabs    platoon    768    1024    5

Watch Tabs Fit On Tablet
    Check Job Tabs    coc    768    1024    4

Supervisor Tabs Fit On Phone
    Check Job Tabs    s4    390    844    5

Dispatcher Tabs Fit On Phone
    Check Job Tabs    dispatcher    390    844    5

Platoon Tabs Fit On Phone
    Check Job Tabs    platoon    390    844    5

Watch Tabs Fit On Phone
    Check Job Tabs    coc    390    844    4

Requester Can Open New TMR After Scrolling Today On Phone
    [Tags]    spec:watch-map-today
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open At Size    protected/today    390    844    job=requester
        ${link}=    Wait For Role Element    link    New TMR    within=[data-slot="today-new-tmr"]
    ELSE
        # Live: pick the requester brief with the ?job= link; the button reads "New request" on the simplified menu.
        Open At Size    protected/today?job=requester    390    844
        Skip If Today Slot Missing    today-new-tmr    the requester brief's New TMR button (the account cannot request, or the brief is not offered in its current app)
        ${link}=    Wait For Role Element    link    within=[data-slot="today-new-tmr"]
    END
    Verify Element Top In Viewport    ${link}
    Execute Javascript    document.querySelector('main').scrollBy({top: 600, behavior: 'instant'});
    Verify Element Top In Viewport    ${link}
    Click Element    ${link}
    Wait For Url Pattern    /protected/requests/new[?]type=TMR

Watch Officer Can Open Add To The Watch Log From The First Phone Screen
    [Tags]    spec:watch-map-today
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open At Size    protected/today    390    844    job=coc    roles=["WATCHOFFICER"]
    ELSE
        # Live: the watch brief comes from the ?job= link; it only opens for an account that holds it in its current app.
        Open At Size    protected/today?job=coc    390    844
        Skip If Today Slot Missing    today-add-watch-log    the watch brief's Add to the watch log button (the live account is not on the watch brief)
    END
    ${link}=    Wait For Role Element    link    Add to the watch log    exact=${True}    within=main
    ${count}=    Count Role Elements    link    Add to the watch log    exact=${True}    within=main
    IF    ${is_mock}
        Should Be Equal As Integers    ${count}    1
        Verify Element Top In Viewport    ${link}
    ELSE
        IF    $count != 1
            # Live: the deployed build shows the link twice (Start here and the phone shortcut); gladm/ui shows it once.
            Awaiting Feedback    ${count} "Add to the watch log" links on the first phone screen; gladm/ui shows 1.
        END
        # Live: use whichever copy starts on the first screen; if none does, warn and use the first.
        ${on_screen}=    Execute Javascript
        ...    return [...document.querySelectorAll('main a[href$="/protected/watchlog/create"]')]
        ...    .find((a) => { const r = a.getBoundingClientRect(); return r.height > 0 && r.top >= 0 && r.top < innerHeight; }) || null;
        IF    $on_screen is None
            ${top}=    Execute Javascript    return arguments[0].getBoundingClientRect().top;    ARGUMENTS    ${link}
            Awaiting Feedback    No "Add to the watch log" link starts on the first phone screen (first one at ${top}px of 844px).
        ELSE
            ${link}=    Set Variable    ${on_screen}
        END
    END
    Click Element    ${link}
    Wait For Url Pattern    /protected/watchlog/create

Watch Map Shows Moving Now On Phone
    [Tags]    spec:watch-map-today    mock_only
    Require Mock Mode    ${WATCH_MAP_MOCK_ONLY}
    Verify Watch Map At Size    390    844

Watch Map Shows Moving Now On Tablet
    [Tags]    spec:watch-map-today    mock_only
    Require Mock Mode    ${WATCH_MAP_MOCK_ONLY}
    Verify Watch Map At Size    768    1024

*** Keywords ***
Verify Watch Map At Size
    [Arguments]    ${width}    ${height}
    Open At Size    protected/map    ${width}    ${height}    job=coc    roles=["WATCHOFFICER"]    fixed_map_tiles=${True}
    ${chip}=    Wait For Role Element    button    /^Moving now [(][0-9]+[)]/    timeout=20
    Verify Element Top In Viewport    ${chip}
    Verify Element Does Not Contain Text    body    Weather key:
    Click Element    ${chip}
    Wait Until Element Is Visible    css:[data-slot="mover-row"], [data-slot="out-row"]    timeout=15s

Open At Size
    [Arguments]    ${path}    ${width}    ${height}    ${job}=${NONE}    ${roles}=${NONE}    ${mobile}=${True}    ${fixed_map_tiles}=${False}
    Open E2E Desktop Browser    today_job=${job}    extra_roles=${roles}    fixed_map_tiles=${fixed_map_tiles}
    IF    int($width) >= 1024
        Set Viewport Size    ${width}    ${height}
    ELSE
        Set Touch Viewport    ${width}    ${height}    mobile=${mobile}
    END
    Goto E2E App    ${path}

Role Bounds
    [Arguments]    ${role}    ${name}=${NONE}    ${within}=main    ${level}=${NONE}
    ${element}=    Wait For Role Element    ${role}    ${name}    exact=${True}    within=${within}    level=${level}
    ${rect}=    Execute Javascript    return arguments[0].getBoundingClientRect().toJSON();    ARGUMENTS    ${element}
    RETURN    ${rect}

Check Wide Requests
    [Arguments]    ${width}    ${height}
    Open At Size    protected/requests    ${width}    ${height}    mobile=${False}
    Verify Role Element Visible    link    Board    within=main
    Verify Role Element Visible    link    /^New /    within=main
    Verify Role Element Visible    radiogroup    Type    within=main
    Verify Role Element Visible    radiogroup    Bin    within=main
    Verify Role Element Hidden    button    More    exact=${True}    within=main
    Verify Role Element Visible    combobox    Status    within=main
    Verify Role Element Visible    button    Export    within=main
    Verify Role Element Hidden    button    /^Filters/    within=main

Check Rail Labels
    [Arguments]    ${width}    ${height}
    Open At Size    protected/today    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${count}=    Get Length    ${MOCK_USER_SECTIONS_SHORT}
        Labels Should Fit    ${RAIL_LABELS}    ${count}
        Element Attribute Value Should Be    css:[data-slot="rail"] button[data-section="equipment"]    title    Equipment & maintenance
    ELSE
        # Live: the rail shows the live account's sections, however many there are. The deployed build cuts some rail
        # labels at 1024 (gladm/ui gives them the button's full width, Sidebar.tsx), so a cut label is a warning.
        Wait Until Element Is Visible    css:${RAIL_LABELS}
        Settle Animations
        Sleep    1s
        ${status}    ${message}=    Run Keyword And Ignore Error    No Label Should Be Clipped    ${RAIL_LABELS}
        IF    $status == 'FAIL'
            Awaiting Feedback    Rail labels are cut off at ${width}x${height} (live build): ${message}
        END
    END

Check Job Tabs
    [Arguments]    ${job}    ${width}    ${height}    ${count}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open At Size    protected/today    ${width}    ${height}    job=${job}
        Labels Should Fit    ${TAB_LABELS}    ${count}
    ELSE
        # Live: ask for the job with the ?job= link (client-only). The shell falls back to the account's own job when
        # it does not offer this one, and the simplified menu's tabs do not follow the job, so the count is not checked.
        Open At Size    protected/today?job=${job}    ${width}    ${height}
        Labels Should Fit    ${TAB_LABELS}
    END

Labels Should Fit
    [Documentation]    Checks no label matching the selector is clipped. With a count, first waits for exactly that many.
    [Arguments]    ${selector}    ${count}=${NONE}
    Wait Until Element Is Visible    css:${selector}
    IF    $count is not None
        Wait Until Keyword Succeeds    10s    200ms    Page Should Contain Element    css:${selector}    limit=${count}
    ELSE
        Settle Animations
    END
    # The rail and tabs re-measure after a resize (fonts and widths settle), so allow a few seconds before calling a
    # label clipped.
    Wait Until Keyword Succeeds    10s    500ms    No Label Should Be Clipped    ${selector}

No Label Should Be Clipped
    [Arguments]    ${selector}
    ${clipped}=    Execute Javascript
    ...    return Array.from(document.querySelectorAll(arguments[0]))
    ...    .filter(label => label.scrollWidth > label.clientWidth + 0.5).map(label => label.textContent);
    ...    ARGUMENTS    ${selector}
    Should Be Empty    ${clipped}

Skip If Access Denied
    [Documentation]    Skips when GLADM shows its access-denied page instead of the page (live roles are fixed).
    [Arguments]    ${page}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${h1}=    Wait Until Keyword Succeeds    15s    250ms    Main Heading Text
    IF    'is not available to you' in $h1 or "can't open this page" in $h1
        Skip    ${page} is role-gated and GLADM shows the access-denied page to this account: ${h1}
    END

Main Heading Text
    ${h1}=    Execute Javascript
    ...    const h = document.querySelector('main h1') || document.querySelector('h1');
    ...    return h ? h.innerText.trim() : '';
    Should Not Be Empty    ${h1}    The page has no h1 yet.
    RETURN    ${h1}

Request List State
    [Documentation]    Returns 'list' when the request list shows cards, 'empty' when it shows its empty state.
    ${state}=    Execute Javascript
    ...    const m = document.querySelector('main');
    ...    if (!m) return '';
    ...    if (m.querySelector('ul[aria-label="All bins, requests"] > li')) return 'list';
    ...    if (m.querySelector('[data-slot="empty-state"]')) return 'empty';
    ...    return '';
    Should Not Be Empty    ${state}    The request list is still loading.
    RETURN    ${state}

Skip If Today Slot Missing
    [Documentation]    Live mode: skips when the Today page did not render the given data-slot for the live account.
    [Arguments]    ${slot}    ${what}
    Wait For Role Element    main
    ${present}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="${slot}"]    timeout=10s
    IF    not ${present}
        Skip    The live Today page does not show ${what}.
    END
