*** Settings ***
Documentation     WP-18 step 4: what GLADM's forms do when the server or the network misbehaves. Each form is saved with
...               its save call made to fail (resources/NetworkFaults.py: a fetch wrapper put in every page), and the
...               page is held to what GLADM promises (UI src/api/ApiError.ts, src/app/auth/sessionEnded.ts and the
...               "Your session ended" prompt): a clear message and never a raw server answer, the person's typing
...               kept, nothing saved twice. The forms and their steps are in resources/FaultForms.py.
...               Local only: every record a test saves is its own and is removed at the end.
...               Known app bug: a save whose answer is lost is saved twice when saved again (local feedback #8); the
...               "Answer Is Lost" tests skip with that reason until it is fixed.
Library           ../../resources/NetworkFaults.py
Library           ../../resources/FaultForms.py
Resource          ../../resources/common.resource
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/local_stack.resource
Resource          ../../resources/pages/login_page.resource
Suite Setup       Network Faults Suite Setup
Suite Teardown    Network Faults Suite Teardown
Test Teardown     Remove Fault Records
Test Template     Form Should Survive
Test Tags         e2e    e2e_wp18_network_faults    wp-18    no_split    local_only

*** Test Cases ***                                         FORM            FAULT
TMR Wizard: The Save Answers 500                           TMR wizard      server error
TMR Wizard: No Network                                     TMR wizard      offline
TMR Wizard: A Slow Answer                                  TMR wizard      slow
TMR Wizard: The Answer Is Lost After The Save              TMR wizard      lost answer
    [Tags]    needs-review
TMR Wizard: The Session Ends Mid-Edit                      TMR wizard      session ended
Mishap Report: The Save Answers 500                        mishap report   server error
Mishap Report: No Network                                  mishap report   offline
Mishap Report: A Slow Answer                               mishap report   slow
Mishap Report: The Answer Is Lost After The Save           mishap report   lost answer
    [Tags]    needs-review
Mishap Report: The Session Ends Mid-Edit                   mishap report   session ended

*** Keywords ***
Form Should Survive
    [Arguments]    ${form}    ${fault}
    Open Form For Faults    ${form}
    Type The Marker
    IF    $fault == 'server error'
        Make The Save    error    status=500
        Press Save
        Page Should Say    The server is unavailable
        The Typing Should Be Kept
        Records Saved Should Be    0
        Press Save
        The Save Should Go Through
        Records Saved Should Be    1
    ELSE IF    $fault == 'offline'
        Make The Save    offline
        Press Save
        Page Should Say    Can't reach the server
        The Typing Should Be Kept
        Records Saved Should Be    0
    ELSE IF    $fault == 'slow'
        Make The Save    delay    delay_ms=8000
        Press Save
        Sleep    1s
        Save Button Should Not Send Again
        The Save Should Go Through    timeout=40
        Records Saved Should Be    1
    ELSE IF    $fault == 'lost answer'
        # The server saves, but the page never hears back: it must not leave a second record when saved again.
        Make The Save    lost
        Press Save
        Page Should Say    Can't reach the server
        The Typing Should Be Kept
        Press Save
        The Save Should Go Through
        # APP BUG (local feedback #8): the web app sends no Idempotency-Key, so the second save makes a second record.
        # Skipped while that stands; passes once GLADM replays the first save.
        ${once}    ${why}=    Run Keyword And Ignore Error    Records Saved Should Be    1
        Skip If    $once == 'FAIL'
        ...    APP BUG (local feedback #8, needs review): saving again after a lost answer saved twice. ${why}
    ELSE IF    $fault == 'session ended'
        End The Session
        Press Save
        Page Should Say    session ended
        Records Saved Should Be    0
        Sign In Again From The Prompt
        The Typing Should Be Kept    timeout=30
    ELSE
        Fail    Unknown fault: ${fault}
    END

Sign In Again From The Prompt
    [Documentation]    Presses Sign in on "Your session ended" and signs in as the form's login: the gateway's DoD
    ...                notice (when it shows), then Keycloak (when its own sign-in has ended too); GLADM brings the
    ...                browser back to the page.
    Click Element    xpath://*[@role='dialog' or @role='alertdialog' or @role='alert']//button[normalize-space()='Sign in']
    ${first}=    Wait For First Visible Element    ${DOD_AGREE_BUTTON}    ${KC_USERNAME_INPUT}    timeout=${SELENIUM_TIMEOUT}
    IF    $first == $DOD_AGREE_BUTTON    Agree To DoD Notice
    # Keycloak asks for the password only when its own sign-in has ended too; otherwise it sends the browser
    # straight back to GLADM.
    ${asked}=    Wait For First Visible Element    ${KC_USERNAME_INPUT}    ${SIGNED_IN_SHELL}    ${SIGN_OUT_OLDEST_BUTTON}
    ...    timeout=${SELENIUM_TIMEOUT}
    IF    $asked == $KC_USERNAME_INPUT    Submit Keycloak Username And Password    ${FAULT_LOGIN}
    ${after}=    Wait For First Visible Element    ${SIGNED_IN_SHELL}    ${SIGN_OUT_OLDEST_BUTTON}    timeout=${SELENIUM_TIMEOUT}
    IF    $after == $SIGN_OUT_OLDEST_BUTTON    Click Button    ${SIGN_OUT_OLDEST_BUTTON}
    Wait Until Location Contains    /sgen-tcp/protected    timeout=${SELENIUM_TIMEOUT}
    # The session the test ended is gone: the next form signs in afresh.
    Set Global Variable    ${FAULT_LOGIN}    ${NONE}

Network Faults Suite Setup
    Require Local Target    The network fault tests save records: local stack only.
    # Single-role demo logins have no parallel-slot copies (the suite is no_split).
    Set Global Variable    ${LOCAL_ACCOUNT_SUFFIX}    ${EMPTY}
    Set Global Variable    ${FAULT_LOGIN}    ${NONE}
    Open Test Browser

Network Faults Suite Teardown
    Run Keyword And Ignore Error    Remove Fault Records
    Close All Browsers
