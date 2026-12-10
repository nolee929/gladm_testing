*** Settings ***
Documentation     Request wizard contact field behavior across desktop, tablet, and phone layouts.
...               Live mode only types into the new TMR form and moves between its steps on the client; it never
...               saves or submits (the wizard keeps unsaved work in sessionStorage only).
Resource          ../../resources/e2e_fixtures.resource
Test Tags         e2e    e2e_requests    spec:request-other-contact
Test Teardown     Close E2E Browser

*** Variables ***
${OTHER_CONTACT}    /^Other ways to reach them/
${STEP_HEADING}     css:[data-testid="wizard-heading"]
${DENIED_HEADING_JS}    /is not available to you|can't open this page|You need the .* role to/i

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
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Wait Until Keyword Succeeds    20s    250ms    Wizard Or Denial Should Be Shown
        Skip If Access Denied    The new TMR form
    END
    Wait Until Keyword Succeeds    10s    200ms    Element Text Should Be    ${STEP_HEADING}    What
    IF    not ${is_mock}
        ${has_field}=    Run Keyword And Return Status    Wait For Role Element    textbox    ${OTHER_CONTACT}
        IF    not ${has_field}
            Skip    The live build's What step has no "Other ways to reach them" field (added 26 Nov 2026, fb #810).
        END
    END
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
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Wait Until Keyword Succeeds    10s    200ms    Element Text Should Be    ${STEP_HEADING}    Where and when
        RETURN
    END
    ${moved}=    Run Keyword And Return Status
    ...    Wait Until Keyword Succeeds    10s    200ms    Element Text Should Be    ${STEP_HEADING}    Where and when
    IF    not ${moved}
        ${invalid}=    Get Role Element Attribute    textbox    ${OTHER_CONTACT}    aria-invalid
        Should Not Be Equal    ${invalid}    true    Other ways to reach them was flagged as a problem on the What step.
        Skip    The live account's What step still needs fields this read-only test does not pick (requesting or supporting unit, POC), so Next stays on What. The alternate contact itself was accepted.
    END

Wizard Or Denial Should Be Shown
    ${ready}=    Execute Javascript
    ...    return location.pathname.toLowerCase().includes('/accessdenied') || !!document.querySelector('[data-testid="wizard-heading"]') || !!document.querySelector('h1');
    Should Be True    ${ready}

Skip If Access Denied
    [Arguments]    ${page_name}
    ${denied}=    Execute Javascript
    ...    const h = document.querySelector('h1');
    ...    return location.pathname.toLowerCase().includes('/accessdenied') || (!!h && ${DENIED_HEADING_JS}.test(h.textContent || ''));
    IF    ${denied}
        Skip    ${page_name} is not available to the live account (GLADM shows its access denied page).
    END
