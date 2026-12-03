*** Settings ***
Documentation     Run roster, request list, unit settings, navigation labels, and Today actions at their regression viewports.
Resource          ../../resources/e2e_fixtures.resource
Test Tags         e2e    e2e_critical    mock_only
Default Tags      spec:mobile-layout
Test Setup        Require Mock Mode
Test Teardown     Close E2E Browser

*** Variables ***
${RAIL_LABELS}    [data-slot="rail"] button[data-section] > span
${TAB_LABELS}     [data-slot="bottom-tabs"] > :is(a,button) > span:last-child

*** Test Cases ***
Run Roster Range And Start Day Do Not Overlap On Phone
    Open At Size    protected/transportation/reports/runRosterReport    390    844
    Click Role Element    button    /^Filters:/    within=main
    ${start}=    Role Bounds    textbox    Start day (Zulu)
    ${range}=    Role Bounds    combobox    Range
    Should Be True    $start['right'] <= $range['left'] or $range['right'] <= $start['left'] or $start['bottom'] <= $range['top'] or $range['bottom'] <= $start['top']

Phone Request Actions Fit The Title Row And Board Opens From More
    Open At Size    protected/requests    390    844
    ${title}=    Role Bounds    heading    Requests    level=1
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
    Verify Role Element Hidden    combobox    Status    within=main
    Verify Role Element Hidden    button    Export    within=main
    ${list}=    Wait For Role Element    list    All bins, requests    within=main
    ${card}=    Role Bounds    listitem    within=${list}
    Should Be True    $card['top'] < 560
    ${search}=    Role Bounds    searchbox    Search
    ${filters}=    Role Bounds    button    /^Filters/
    ${sort}=    Role Bounds    combobox    Sort by
    ${actions}=    Role Bounds    button    More actions
    Should Be True    abs($search['bottom'] - $filters['bottom']) < 2 and abs($sort['top'] - $actions['top']) < 2
    Click Role Element    button    /^Filters/    within=main
    ${sheet}=    Wait For Role Element    dialog    Filters
    ${status}=    Wait For Role Element    combobox    Status    within=${sheet}
    Select From List By Label    ${status}    Submitted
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
    Wait For Url Pattern    /protected/records/unit/settings$
    ${picker}=    Role Bounds    combobox    Alternate personnel dispatch unit
    ${objective}=    Role Bounds    textbox    /^Stockage objective, /
    ${width}=    Execute Javascript    return document.querySelector('main').clientWidth;
    Should Be True    $picker['width'] > $width * 0.75 and $objective['width'] > $width * 0.6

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
    Open At Size    protected/today    390    844    job=requester
    ${link}=    Wait For Role Element    link    New TMR    within=[data-slot="today-new-tmr"]
    Verify Element Top In Viewport    ${link}
    Execute Javascript    document.querySelector('main').scrollBy({top: 600, behavior: 'instant'});
    Verify Element Top In Viewport    ${link}
    Click Element    ${link}
    Wait For Url Pattern    /protected/requests/new[?]type=TMR

Watch Officer Can Open Add To The Watch Log From The First Phone Screen
    [Tags]    spec:watch-map-today
    Open At Size    protected/today    390    844    job=coc    roles=["WATCHOFFICER"]
    ${link}=    Wait For Role Element    link    Add to the watch log    exact=${True}    within=main
    ${count}=    Count Role Elements    link    Add to the watch log    exact=${True}    within=main
    Should Be Equal As Integers    ${count}    1
    Verify Element Top In Viewport    ${link}
    Click Element    ${link}
    Wait For Url Pattern    /protected/watchlog/create

Watch Map Shows Moving Now On Phone
    [Tags]    spec:watch-map-today
    Verify Watch Map At Size    390    844

Watch Map Shows Moving Now On Tablet
    [Tags]    spec:watch-map-today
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
    ${count}=    Get Length    ${MOCK_USER_SECTIONS_SHORT}
    Labels Should Fit    ${RAIL_LABELS}    ${count}
    Element Attribute Value Should Be    css:[data-slot="rail"] button[data-section="equipment"]    title    Equipment & maintenance

Check Job Tabs
    [Arguments]    ${job}    ${width}    ${height}    ${count}
    Open At Size    protected/today    ${width}    ${height}    job=${job}
    Labels Should Fit    ${TAB_LABELS}    ${count}

Labels Should Fit
    [Arguments]    ${selector}    ${count}
    Wait Until Element Is Visible    css:${selector}
    Wait Until Keyword Succeeds    10s    200ms    Page Should Contain Element    css:${selector}    limit=${count}
    ${clipped}=    Execute Javascript
    ...    return Array.from(document.querySelectorAll(arguments[0]))
    ...    .filter(label => label.scrollWidth > label.clientWidth + 0.5).map(label => label.textContent);
    ...    ARGUMENTS    ${selector}
    Should Be Empty    ${clipped}
