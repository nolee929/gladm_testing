*** Settings ***
Documentation     Desktop copy and tab interactions on request detail pages.
...               Mock mode opens the fixture requests (6005 TMR, 7004 GTR). Live mode opens the first request the
...               Requests list shows for the needed type and skips when the list is empty. Nothing here writes:
...               the clipboard is replaced by a page-local stub and only tabs are switched.
Resource          ../../resources/e2e_fixtures.resource
Test Tags         e2e    e2e_requests
Test Teardown     Close E2E Browser

*** Variables ***
${DENIED_HEADING_JS}    /is not available to you|can't open this page|You need the .* role to/i

*** Test Cases ***
Copy TMR Number Writes The Header Number And Confirms It
    [Tags]    spec:request-copy-number
    Check Copy TMR Number Writes The Header Number And Confirms It    1440    900

Copy TMR Number Writes The Header Number And Confirms It At 390x844
    [Tags]    spec:request-copy-number
    Check Copy TMR Number Writes The Header Number And Confirms It    390    844

Each Request Tab Starts Twenty Pixels Below The Tab List
    [Tags]    spec:request-tabs-gap
    Open E2E Desktop Browser
    ${request_id}=    Resolve Request Id    6005    TMR
    FOR    ${tab}    IN    cargo    route    steps    related    units    files    activity    details
        Goto E2E App    protected/requests/${request_id}?tab=${tab}
        Wait Until Element Is Visible    css:main [role="tabpanel"]:not([hidden]) > :first-child
        ${gap}=    Execute Javascript
        ...    const list = document.querySelector('main [role="tablist"]');
        ...    const first = document.querySelector('main [role="tabpanel"]:not([hidden]) > :first-child');
        ...    return Math.round(first.getBoundingClientRect().top - list.getBoundingClientRect().bottom);
        Should Be Equal As Integers    ${gap}    20    Unexpected tab gap on ${tab}: ${gap}px
    END

Mouse Wheel Leaves TMR Tab Row At Its Vertical Origin
    [Tags]    spec:request-tabs-scroll
    Verify Tab Row After Wheel Scroll    6005    TMR

Mouse Wheel Leaves GTR Tab Row At Its Vertical Origin
    [Tags]    spec:request-tabs-scroll
    Verify Tab Row After Wheel Scroll    7004    GTR

*** Keywords ***
Resolve Request Id
    [Documentation]    Mock mode: returns the fixture id. Live mode: opens the Requests list filtered to the type and
    ...                returns the id of the first request it shows; skips when the list is empty.
    [Arguments]    ${mock_id}    ${request_type}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        RETURN    ${mock_id}
    END
    Goto E2E App    protected/requests?type=${request_type}&bin=all
    Wait Until Keyword Succeeds    20s    250ms    Page Heading Or Denial Should Be Shown
    Skip If Access Denied    The Requests list
    ${state}=    Wait Until Keyword Succeeds    30s    500ms    First Request Link Id Should Be Shown
    IF    $state == 'EMPTY'
        Skip    The live Requests list (all bins) shows no ${request_type}, so there is no ${request_type} page to open.
    END
    RETURN    ${state}

First Request Link Id Should Be Shown
    [Documentation]    Returns the id of the first request link on the list, or EMPTY when the list shows its empty state.
    ${state}=    Execute Javascript
    ...    const links = Array.from(document.querySelectorAll('main a[data-request-link], main a[href*="/protected/requests/"]'));
    ...    for (const a of links) { const path = new URL(a.getAttribute('href'), location.href).pathname; const at = path.indexOf('/protected/requests/'); const rest = path.slice(at + '/protected/requests/'.length); if (/^[0-9]+$/.test(rest)) return rest; }
    ...    if (document.querySelector('main [data-slot="empty-state"]')) return 'EMPTY';
    ...    return null;
    Should Be True    $state is not None    The Requests list has not shown a request or its empty state yet.
    RETURN    ${state}

Page Heading Or Denial Should Be Shown
    ${ready}=    Execute Javascript
    ...    return location.pathname.toLowerCase().includes('/accessdenied') || !!document.querySelector('h1');
    Should Be True    ${ready}

Skip If Access Denied
    [Arguments]    ${page_name}
    ${denied}=    Execute Javascript
    ...    const h = document.querySelector('h1');
    ...    return location.pathname.toLowerCase().includes('/accessdenied') || (!!h && ${DENIED_HEADING_JS}.test(h.textContent || ''));
    IF    ${denied}
        Skip    ${page_name} is not available to the live account (GLADM shows its access denied page).
    END

Verify Tab Row After Wheel Scroll
    [Arguments]    ${mock_id}    ${request_type}
    Open E2E Desktop Browser
    ${request_id}=    Resolve Request Id    ${mock_id}    ${request_type}
    Goto E2E App    protected/requests/${request_id}
    ${tabs}=    Wait For Role Element    tablist    within=main
    ${overflow}=    Execute Javascript    return getComputedStyle(arguments[0]).overflowY;    ARGUMENTS    ${tabs}
    Should Be Equal    ${overflow}    hidden
    Mouse Over    ${tabs}
    ${library}=    Get Library Instance    SeleniumLibrary
    ${origin}=    Evaluate    selenium.webdriver.common.actions.wheel_input.ScrollOrigin.from_element($tabs)    modules=selenium.webdriver.common.actions.wheel_input
    ${actions}=    Evaluate    selenium.webdriver.ActionChains($library.driver)    modules=selenium.webdriver
    Call Method    ${actions}    scroll_from_origin    ${origin}    ${0}    ${100}
    Call Method    ${actions}    perform
    Wait Until Keyword Succeeds    1s    100ms    Tab Row Should Be At Top    ${tabs}
    Sleep    300ms    Allow delayed wheel scrolling to settle.
    Tab Row Should Be At Top    ${tabs}

Tab Row Should Be At Top
    [Arguments]    ${tabs}
    ${offset}=    Execute Javascript    return arguments[0].scrollTop;    ARGUMENTS    ${tabs}
    Should Be Equal As Integers    ${offset}    0

Check Copy TMR Number Writes The Header Number And Confirms It
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    width=${width}    height=${height}
    ${is_mock}=    Is Mock Mode
    ${request_id}=    Resolve Request Id    6005    TMR
    ${clipboard}=    Catenate    SEPARATOR=\n
    ...    window.copiedNumbers = [];
    ...    Object.defineProperty(navigator, 'clipboard', {configurable: true,
    ...    value: {writeText: async text => { window.copiedNumbers.push(text); }}});
    Add CDP Init Script    ${clipboard}
    Goto E2E App    protected/requests/${request_id}
    IF    ${is_mock}
        ${heading}=    Wait For Role Element    heading    /^T[0-9]{6}-0005$/    level=1    within=main
    ELSE
        ${heading}=    Wait For Role Element    heading    ${NONE}    level=1    within=main
        ${has_copy}=    Run Keyword And Return Status    Wait For Role Element    button    Copy TMR number    within=main
        IF    not ${has_copy}
            Skip    The first live TMR (${request_id}) shows no Copy TMR number button: it has no request number yet, or the live build predates the header copy button (29 Nov 2026).
        END
    END
    ${number}=    Get Text    ${heading}
    ${copy}=    Wait For Role Element    button    Copy TMR number    within=main
    ${distance}=    Execute Javascript
    ...    const centers = Array.from(arguments, el => { const r = el.getBoundingClientRect(); return r.y + r.height / 2; });
    ...    return Math.abs(centers[0] - centers[1]);
    ...    ARGUMENTS    ${heading}    ${copy}
    Should Be True    ${distance} < 24
    Click Element    ${copy}
    Wait Until Element Is Visible    xpath://*[normalize-space(text())='Copied ${number}.']
    ${writes}=    Execute Javascript    return window.copiedNumbers;
    ${expected}=    Create List    ${number}
    Should Be Equal    ${writes}    ${expected}
