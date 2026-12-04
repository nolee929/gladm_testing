*** Settings ***
Documentation     Desktop copy and tab interactions on request detail pages.
Resource          ../../resources/e2e_fixtures.resource
Test Tags         e2e    e2e_requests    mock_only
Test Setup        Require Mock Mode
Test Teardown     Close E2E Browser

*** Test Cases ***
Copy TMR Number Writes The Header Number And Confirms It
    [Tags]    spec:request-copy-number
    Check Copy TMR Number Writes The Header Number And Confirms It    1440    900

Copy TMR Number Writes The Header Number And Confirms It At 390x844
    [Tags]    spec:request-copy-number    mock_only
    Require Mock Mode
    Check Copy TMR Number Writes The Header Number And Confirms It    390    844

Each Request Tab Starts Twenty Pixels Below The Tab List
    [Tags]    spec:request-tabs-gap
    Open E2E Desktop Browser
    FOR    ${tab}    IN    cargo    route    steps    related    units    files    activity    details
        Goto E2E App    protected/requests/6005?tab=${tab}
        Wait Until Element Is Visible    css:main [role="tabpanel"]:not([hidden]) > :first-child
        ${gap}=    Execute Javascript
        ...    const list = document.querySelector('main [role="tablist"]');
        ...    const first = document.querySelector('main [role="tabpanel"]:not([hidden]) > :first-child');
        ...    return Math.round(first.getBoundingClientRect().top - list.getBoundingClientRect().bottom);
        Should Be Equal As Integers    ${gap}    20    Unexpected tab gap on ${tab}: ${gap}px
    END

Mouse Wheel Leaves TMR Tab Row At Its Vertical Origin
    [Tags]    spec:request-tabs-scroll
    Verify Tab Row After Wheel Scroll    6005

Mouse Wheel Leaves GTR Tab Row At Its Vertical Origin
    [Tags]    spec:request-tabs-scroll
    Verify Tab Row After Wheel Scroll    7004

*** Keywords ***
Verify Tab Row After Wheel Scroll
    [Arguments]    ${request_id}
    Open E2E Desktop Browser    navigate_to=protected/requests/${request_id}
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
    ${clipboard}=    Catenate    SEPARATOR=\n
    ...    window.copiedNumbers = [];
    ...    Object.defineProperty(navigator, 'clipboard', {configurable: true,
    ...    value: {writeText: async text => { window.copiedNumbers.push(text); }}});
    Add CDP Init Script    ${clipboard}
    Goto E2E App    protected/requests/6005
    ${heading}=    Wait For Role Element    heading    /^T[0-9]{6}-0005$/    level=1    within=main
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
