*** Settings ***
Documentation     Request wizard contact field behavior across desktop, tablet, and phone layouts.
Resource          ../../resources/e2e_fixtures.resource
Test Tags         e2e    e2e_requests    mock_only    spec:request-other-contact
Test Setup        Require Mock Mode
Test Teardown     Close E2E Browser

*** Variables ***
${OTHER_CONTACT}    /^Other ways to reach them/
${STEP_HEADING}     css:[data-testid="wizard-heading"]

*** Test Cases ***
Alternate Contact Accepts Free Text On Desktop
    Check Alternate Contact    1440    900

Alternate Contact Accepts Free Text On Tablet
    Check Alternate Contact    768    1024

Alternate Contact Accepts Free Text On Phone
    Check Alternate Contact    390    844

Requester Can Continue Without An Alternate Contact
    Open Request Contact Step    1440    900
    Fill Role Element    textbox    ${OTHER_CONTACT}    ${EMPTY}
    Continue To Where And When

*** Keywords ***
Open Request Contact Step
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    reduced_motion=${True}
    Set Viewport Size    ${width}    ${height}
    Goto E2E App    protected/requests/new?type=TMR
    Wait Until Keyword Succeeds    10s    200ms    Element Text Should Be    ${STEP_HEADING}    What
    ${phone}=    Get Role Element Attribute    textbox    /^Phone/    value
    IF    $phone == ''
        Fill Role Element    textbox    /^Phone/    760-555-0123
    END

Check Alternate Contact
    [Arguments]    ${width}    ${height}
    Open Request Contact Step    ${width}    ${height}
    ${field}=    Wait For Role Element    textbox    ${OTHER_CONTACT}
    ${hint}=    Execute Javascript
    ...    return (arguments[0].getAttribute('aria-describedby') || '').split(/\\s+/)
    ...    .map(id => document.getElementById(id)?.textContent || '').join(' ');
    ...    ARGUMENTS    ${field}
    Should Contain    ${hint}    radio net or call sign
    ${contact}=    Set Variable    Net 3 / call sign Raven 6, raven6@example.mil
    Fill Role Element    textbox    ${OTHER_CONTACT}    ${contact}
    Textfield Value Should Be    ${field}    ${contact}
    Verify No Horizontal Overflow
    ${limit}=    Evaluate    'x' * 120
    Fill Role Element    textbox    ${OTHER_CONTACT}    ${limit}0123456789
    Textfield Value Should Be    ${field}    ${limit}
    Fill Role Element    textbox    ${OTHER_CONTACT}    ${contact}
    Continue To Where And When

Continue To Where And When
    Click Role Element    button    Next    exact=${True}
    Wait Until Keyword Succeeds    10s    200ms    Element Text Should Be    ${STEP_HEADING}    Where and when
