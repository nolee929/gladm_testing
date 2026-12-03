*** Settings ***
Documentation     Desktop request board, submitted row actions, and list preferences.
Resource          ../../resources/e2e_fixtures.resource
Test Tags         e2e    e2e_requests    phase2
Test Teardown     Close E2E Browser

*** Variables ***
${BOARD}          protected/requests/board?window=all
${SUBMITTED}      protected/requests?type=TMR&bin=submitted
${ROW_NUMBER}     /^T[0-9]{6}-0005$/
${ROW_MENU}       /^TMR T[0-9]{6}-0005$/
${FLAGGED}        css:main [data-slot="flagged-toggle"]

*** Test Cases ***
Board Controls Align And Route Search Narrows The Flagged Board
    [Tags]    spec:requests-board-header    mock_only
    Require Mock Mode
    Open E2E Desktop Browser    navigate_to=${BOARD}
    ${show}=    Wait For Role Element    radiogroup    Show
    ${window}=    Wait For Role Element    radiogroup    Window
    ${search}=    Wait For Role Element    searchbox
    ${tops}=    Execute Javascript
    ...    return Array.from(arguments, el => Math.round(el.getBoundingClientRect().top));
    ...    ARGUMENTS    ${show}    ${window}    ${search}
    Should Be Equal    ${tops}[0]    ${tops}[1]
    Should Be Equal    ${tops}[0]    ${tops}[2]
    Verify Role Element Visible    button    Flagged (1)
    Wait Until Element Is Visible    xpath://main//p[@aria-live='polite'][starts-with(normalize-space(.), '17 requests on ')]
    Fill Role Element    searchbox    ${NONE}    farp echo
    Wait Until Element Is Visible    xpath://main//p[@aria-live='polite'][starts-with(normalize-space(.), '2 requests on ')]
    Verify Page Fits Desktop Width
    ${overflow}=    Execute Javascript    const m = document.querySelector('main#main-content'); return m.scrollWidth - m.clientWidth;
    Should Be True    ${overflow} <= 1

Board Fits First Screen And Column Titles Stay Still While Cards Scroll
    [Tags]    spec:requests-board-header
    Open E2E Desktop Browser    navigate_to=${BOARD}
    ${board_region}=    Wait For Role Element    region    Board columns
    Wait Until Keyword Succeeds    5s    200ms    Element Attribute Value Should Be    ${board_region}    data-fit    ${EMPTY}
    ${bounds}=    Execute Javascript
    ...    const board = arguments[0], box = board.getBoundingClientRect();
    ...    const cols = Array.from(board.querySelectorAll('section[data-column]:not([data-collapsed])'));
    ...    return {bottom: box.bottom, height: box.height, columns: cols.map(c => c.getBoundingClientRect().height)};
    ...    ARGUMENTS    ${board_region}
    Should Be True    ${bounds}[bottom] <= ${E2E_DESKTOP_HEIGHT} + 1
    FOR    ${height}    IN    @{bounds}[columns]
        Should Be True    ${height} <= ${bounds}[height] + 1
    END
    ${scroll}=    Execute Javascript
    ...    const list = Array.from(arguments[0].querySelectorAll('[data-column-cards]')).find(l => l.scrollHeight > l.clientHeight + 4);
    ...    if (!list) return null;
    ...    const title = list.closest('section').querySelector('h2'), before = title.getBoundingClientRect().top;
    ...    list.scrollTop = list.scrollHeight;
    ...    return {moved: list.scrollTop > 0, drift: Math.abs(title.getBoundingClientRect().top - before)};
    ...    ARGUMENTS    ${board_region}
    IF    $scroll is not None
        Should Be True    ${scroll}[moved]
        Should Be True    ${scroll}[drift] <= 1
    END

Declined Column Opens From A Narrow Strip And Folds Again
    [Tags]    spec:requests-board-header    mock_only
    Require Mock Mode
    Open E2E Desktop Browser    navigate_to=${BOARD}
    ${strip}=    Set Variable    [data-column="Declined"]
    Wait Until Element Is Visible    css:${strip}\[data-collapsed=""]
    ${width}=    Execute Javascript    return document.querySelector(arguments[0]).getBoundingClientRect().width;    ARGUMENTS    ${strip}
    Should Be True    ${width} <= 56
    Click Role Element    button    Show Declined    within=${strip}
    Wait Until Element Is Visible    css:${strip}:not([data-collapsed])
    Click Role Element    button    Hide Declined    within=${strip}
    Wait Until Element Is Visible    css:${strip}\[data-collapsed=""]

Acknowledge A Submitted Request From Its Row
    [Tags]    spec:requests-row-actions    mock_only
    Open Submitted Row Menu
    Verify Role Element Visible    menuitem    Duplicate as new TMR    within=[role="menu"]
    Click Role Element    menuitem    Acknowledge…    within=[role="menu"]
    ${dialog}=    Wait For Role Element    alertdialog    /^Acknowledge T[0-9]{6}-0005[?]$/
    Fill Role Element    textbox    ${NONE}    Received, planning now    within=${dialog}
    Click Role Element    button    Acknowledge    within=${dialog}
    Verify Role Element Hidden    alertdialog
    Wait For Url Pattern    /protected/requests[?]
    Wait Until Page Contains    -0005 is now Acknowledged.
    Verify Page Fits Desktop Width

Request Number Opens Quick Look After Closing Its Object Menu
    [Tags]    spec:requests-row-actions    mock_only
    Open Submitted Row Menu
    FOR    ${item}    IN    Duplicate as new TMR    Open    Add comment…
        Verify Role Element Visible    menuitem    ${item}    exact=${True}    within=[role="menu"]
    END
    ${count}=    Count Role Elements    menuitem    Acknowledge…    within=[role="menu"]
    Should Be Equal As Integers    ${count}    1
    Press Key Combo    Escape
    Wait Until Page Does Not Contain Element    css:[role="menu"]
    Click Role Element    link    ${ROW_NUMBER}    within=main
    Verify Role Element Visible    dialog    /T[0-9]{6}-0005/
    Verify Page Fits Desktop Width

Short Row Menu Explains Unavailable Actions
    [Tags]    spec:requests-row-actions    mock_only
    Open Submitted Row Menu
    Verify Role Element Visible    menuitem    Why can't I …?    within=[role="menu"]
    ${items}=    Get Role Elements Text    menuitem    within=[role="menu"]
    Should Be True    len($items) <= 10
    Should Be Equal    ${items}[0]    Duplicate as new TMR
    Page Should Not Contain Element    css:[role="menu"] [role="menuitem"][aria-disabled="true"]
    Click Role Element    menuitem    Why can't I …?    within=[role="menu"]
    ${dialog}=    Wait For Role Element    dialog    Why can't I …?
    Verify Element Contains Text    [role="dialog"]    What you can't do on T[0-9]{6}-0005 now, and why[.]    is_regex=${True}
    Verify Role Element Visible    listitem    within=${dialog}
    Verify Page Fits Desktop Width
    Click Role Element    button    Close    within=${dialog}
    Verify Role Element Hidden    dialog    Why can't I …?

Right Click Opens The Same Row Menu And Suppresses The Browser Menu
    [Tags]    spec:requests-row-actions    mock_only
    Open Submitted Row Menu
    Execute Javascript    window.nativeMenus = []; window.addEventListener('contextmenu', e => window.nativeMenus.push(!e.defaultPrevented));
    ${expected}=    Read Row Menu Labels
    Press Key Combo    Escape
    Wait Until Page Does Not Contain Element    css:[role="menu"]
    ${link}=    Wait For Role Element    link    ${ROW_NUMBER}    within=main
    ${point}=    Execute Javascript
    ...    const r = arguments[0].getBoundingClientRect(); return [Math.floor(r.x + 4), Math.floor(r.y + 4)];
    ...    ARGUMENTS    ${link}
    Open Context Menu    ${link}
    ${actual}=    Read Row Menu Labels
    Should Be Equal    ${actual}    ${expected}
    ${sl}=    Get Library Instance    SeleniumLibrary
    ${actions}=    Evaluate    selenium.webdriver.common.actions.action_builder.ActionBuilder($sl.driver)    modules=selenium.webdriver.common.actions.action_builder
    Call Method    ${actions.pointer_action}    move_to_location    @{point}
    Call Method    ${actions.pointer_action}    click    button=${2}
    Call Method    ${actions}    perform
    ${events}=    Execute Javascript    return window.nativeMenus;
    Should Be True    len($events) >= 2 and not any($events)

Recall From The Submitted Row Requires A Reason And Returns To The List
    [Tags]    spec:requests-row-actions    mock_only
    Open Submitted Row Menu
    Click Role Element    menuitem    Recall to draft…    within=[role="menu"]
    ${dialog}=    Wait For Role Element    alertdialog    /^Recall to draft T[0-9]{6}-0005[?]$/
    ${confirm}=    Wait For Role Element    button    Recall to draft    within=${dialog}
    Element Should Be Disabled    ${confirm}
    Fill Role Element    textbox    ${NONE}    Wrong pickup day    within=${dialog}
    Click Element    ${confirm}
    Verify Role Element Hidden    alertdialog
    Wait Until Page Contains    -0005 is now Draft.
    Wait For Url Pattern    /protected/requests[?]

Duplicate From A Row Starts A Wizard From Its Request
    [Tags]    spec:requests-row-actions    mock_only
    Open Submitted Row Menu
    Click Role Element    menuitem    Duplicate as new TMR    within=[role="menu"]
    Wait For Url Pattern    copyFrom=6005

Funding Action Opens The Edit Step And Funding Bookmark Keeps Focus
    [Tags]    spec:requests-row-actions    mock_only
    Open Submitted Row Menu
    ${count}=    Count Role Elements    menuitem    See funding data    within=[role="menu"]
    Should Be Equal As Integers    ${count}    0
    Click Role Element    menuitem    Edit funding data    within=[role="menu"]
    Wait For Url Pattern    /protected/requests/6005/edit[?]step=funding
    Verify Role Element Visible    textbox    Funding comments    exact=${True}
    Goto E2E App    protected/requests/6005#funding
    ${heading}=    Wait For Role Element    heading    Funding    exact=${True}
    Verify Element Top In Viewport    ${heading}
    Verify Role Element Focused    heading    Funding    exact=${True}
    Verify Element Does Not Contain Text    [data-testid="request-overview"]    Working it out…
    ${next}=    Wait For Role Element    region    Next
    Verify Role Element Visible    button    within=${next}
    Verify Element Top In Viewport    ${heading}

Saved Views Restore Flag Type And Sort Across Navigation And Reload
    [Tags]    spec:requests-saved-views    mock_only
    Require Mock Mode
    Open E2E Desktop Browser    navigate_to=protected/requests
    Click Role Element    radio    All types    within=main
    Click Element    ${FLAGGED}
    Element Attribute Value Should Be    ${FLAGGED}    aria-pressed    true
    ${first_sort}=    Get Role Element Attribute    combobox    Sort by    value    within=main
    Save Request View    Flagged all
    Click Element    ${FLAGGED}
    Click Role Element    radio    GTR    exact=${True}    within=main
    Sort By Pickup
    Save Request View    GTR by pickup
    Saved View Should Be Pressed    Flagged all    false
    Click Role Element    button    Flagged all    within=main
    Verify Request Filters    true    All types    ${first_sort}
    Saved View Should Be Pressed    Flagged all    true
    Goto E2E App    protected/requests
    Click Role Element    button    Flagged all    within=main
    Verify Request Filters    true    All types    ${first_sort}
    Reload Page
    Wait For App Shell
    Verify Request Filters    true    All types    ${first_sort}
    Saved View Should Be Pressed    Flagged all    true
    Click Role Element    button    GTR by pickup    within=main
    Verify Request Filters    false    GTR    pickup:asc

Request Sort Persists After Quick Look Detail And A Fresh List Visit
    [Tags]    spec:requests-sort-return
    Open E2E Desktop Browser    navigate_to=${SUBMITTED}
    Sort By Pickup
    Wait For Url Pattern    sort=pickup
    ${table}=    Wait For Role Element    table    /, TMRs$/    within=main
    Open Request From Quick Look    ${NONE}    within=${table}
    Wait For Url Pattern    /protected/requests/[0-9]+
    Click Role Element    link    Requests    exact=${True}    within=main
    Wait For Url Pattern    /protected/requests[?]
    Wait For Url Pattern    bin=submitted
    Request Sort Should Be    pickup:asc
    Goto E2E App    protected/requests
    Request Sort Should Be    pickup:asc

*** Keywords ***
Verify Page Fits Desktop Width
    ${width}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${width} <= ${E2E_DESKTOP_WIDTH}

Open Submitted Row Menu
    Require Mock Mode
    Open E2E Desktop Browser    navigate_to=${SUBMITTED}
    Click Role Element    button    /^Actions for T[0-9]{6}-0005$/    within=main
    ${menu}=    Wait For Role Element    menu    ${ROW_MENU}
    Verify Role Element Visible    menuitem    Acknowledge…    within=${menu}

Read Row Menu Labels
    ${menu}=    Wait For Role Element    menu    ${ROW_MENU}
    Verify Role Element Visible    menuitem    Acknowledge…    within=${menu}
    ${labels}=    Execute Javascript
    ...    return Array.from(arguments[0].querySelectorAll('[role="menuitem"]'), el => el.innerText.split(String.fromCharCode(10))[0].trim());
    ...    ARGUMENTS    ${menu}
    RETURN    ${labels}

Save Request View
    [Arguments]    ${name}
    Click Role Element    button    Save this view…    within=main
    ${dialog}=    Wait For Role Element    dialog    Save this view
    Fill Role Element    textbox    /Name/    ${name}    within=${dialog}
    Click Role Element    button    Save view    within=${dialog}
    Verify Role Element Hidden    dialog    Save this view
    Saved View Should Be Pressed    ${name}    true

Saved View Should Be Pressed
    [Arguments]    ${name}    ${pressed}
    ${button}=    Wait For Role Element    button    ${name}    exact=${True}    within=main
    Wait Until Keyword Succeeds    5s    200ms    Element Attribute Value Should Be    ${button}    aria-pressed    ${pressed}

Sort By Pickup
    ${sort}=    Wait For Role Element    combobox    Sort by    within=main
    Select From List By Label    ${sort}    Pickup soonest first

Request Sort Should Be
    [Arguments]    ${value}
    ${sort}=    Wait For Role Element    combobox    Sort by    within=main
    Wait Until Keyword Succeeds    5s    200ms    List Selection Should Be    ${sort}    ${value}

Verify Request Filters
    [Arguments]    ${flagged_state}    ${type}    ${sort}
    Wait Until Keyword Succeeds    5s    200ms    Element Attribute Value Should Be    ${FLAGGED}    aria-pressed    ${flagged_state}
    Verify Role Element Visible    radio    ${type}    exact=${True}    checked=${True}    within=main
    Request Sort Should Be    ${sort}
