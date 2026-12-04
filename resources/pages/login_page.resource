*** Settings ***
Documentation     Page Object for the GLADM DoD Notice and Consent wrapper and Keycloak OIDC Sign-In (J11).
Library           SeleniumLibrary
Library           OperatingSystem
Library           String
Library           ../SessionCookies.py
Library           ../TerminalInput.py
Resource          ../../variables/config.resource

*** Variables ***
# Step 1: DoD Notice and Consent (/login)
${CLASSIFICATION_BANNER}        css:[data-testid="classification-banner"]
${DOD_CONSENT_HEADING}          xpath://main/h1[contains(text(), 'DoD Notice and Consent')]
${DOD_AGREE_BUTTON}             css:button[name="consent"][value="agree"]
${REQUEST_ACCOUNT_NOTICE_LINK}  css:a[href="/request-account"]

# Step 2: Keycloak Username & Password (login.ftl)
${KC_PAGE_TITLE}                id:kc-page-title
${KC_USERNAME_INPUT}            id:username
${KC_PASSWORD_INPUT}            id:password
${KC_PASSWORD_TOGGLE}           id:password-show-password
${KC_SIGN_IN_BUTTON}            id:kc-login
${KC_FORGOT_PASSWORD_LINK}      id:gladm-forgot-password-link
${KC_REQUEST_ACCESS_LINK}       id:gladm-request-access-link

# Step 2b: Keycloak One-Time Code (login-otp.ftl)
${KC_OTP_INPUT}                 id:otp

# Public Request Account & Forgot Password Pages (J11 Steps 18-20)
${REQUEST_ACCOUNT_URL}          ${BASE_URL}/request-account
${FORGOT_PASSWORD_URL}          ${BASE_URL}/forgot-password
${REQUEST_ACCOUNT_HEADING}      xpath://h1[contains(text(), 'Request an account') or contains(text(), 'Ask for a GLADM account')]
${FORGOT_PASSWORD_HEADING}      xpath://h1[contains(text(), 'Forgot your password?')]
${LOST_AUTHENTICATOR_CHECKBOX}  css:input[name="lostAuthenticator"], [data-slot="lost-authenticator"]
${SEND_REQUEST_BUTTON}          xpath://button[contains(., 'Send request')]
${BACK_TO_SIGNIN_LINK}          xpath://a[contains(text(), 'Back to sign in')]

*** Keywords ***
Verify Request Account Page Accessible
    [Documentation]    Verifies that the Request Account page loads and displays registration fields (J11 Steps 18-19 / R462).
    Go To                            ${REQUEST_ACCOUNT_URL}
    ${has_consent}=                  Run Keyword And Return Status    Wait Until Element Is Visible    ${DOD_AGREE_BUTTON}    timeout=5s
    IF    ${has_consent}
        Click Button                 ${DOD_AGREE_BUTTON}
    END
    ${has_step1}=                    Run Keyword And Return Status    Wait Until Element Is Visible    xpath://button[contains(., 'Military')]    timeout=10s
    IF    ${has_step1}
        Click Element                xpath://button[contains(., 'Military')]
    END
    Wait Until Page Contains Element    ${SEND_REQUEST_BUTTON}
    Element Should Be Visible        ${BACK_TO_SIGNIN_LINK}

Verify Forgot Password Page Accessible
    [Documentation]    Verifies that Forgot Password loads with the 'lost authenticator' option (J11 Step 20 / R458).
    Go To                            ${FORGOT_PASSWORD_URL}
    ${has_consent}=                  Run Keyword And Return Status    Wait Until Element Is Visible    ${DOD_AGREE_BUTTON}    timeout=5s
    IF    ${has_consent}
        Click Button                 ${DOD_AGREE_BUTTON}
    END
    Wait Until Page Contains Element    ${SEND_REQUEST_BUTTON}
    Page Should Contain              I also lost my authenticator app
    Element Should Be Visible        ${BACK_TO_SIGNIN_LINK}

Verify Classification Banners Present
    [Documentation]    Verifies that the top and bottom UNCLASSIFIED banners are visible (J11).
    Wait Until Element Is Visible    ${CLASSIFICATION_BANNER}
    Element Should Contain           ${CLASSIFICATION_BANNER}    UNCLASSIFIED

Verify DoD Notice And Consent Page
    [Documentation]    Verifies the DoD Notice and Consent wrapper is displayed (J11 Step 1 / R315).
    Wait Until Element Is Visible    ${DOD_CONSENT_HEADING}
    Title Should Be                  GLADM: DoD Notice and Consent
    Verify Classification Banners Present
    Element Should Be Visible        ${DOD_AGREE_BUTTON}
    Element Should Be Visible        ${REQUEST_ACCOUNT_NOTICE_LINK}

Accept DoD Notice And Consent
    [Documentation]    Clicks 'I agree' on the DoD Notice and Consent wrapper (J11 Step 1).
    Verify DoD Notice And Consent Page
    Click Button                     ${DOD_AGREE_BUTTON}

Load Credentials From Env File
    [Documentation]    Loads USERNAME, PASSWORD, and optional OTP from the local .env file.
    File Should Exist                ${ENV_FILE}    msg=Please create a .env file with USERNAME and PASSWORD.
    ${content}=                      Get File       ${ENV_FILE}
    @{lines}=                        Split To Lines    ${content}
    ${user}=                         Set Variable    ${EMPTY}
    ${pass}=                         Set Variable    ${EMPTY}
    ${otp}=                          Set Variable    ${EMPTY}
    FOR    ${line}    IN    @{lines}
        ${stripped}=    Strip String    ${line}
        IF    $stripped != '' and not $stripped.startswith('#')
            @{parts}=    Split String    ${stripped}    separator==    max_split=1
            ${key}=      Strip String    ${parts}[0]
            ${val}=      Strip String    ${parts}[1]
            IF    $key == 'USERNAME'
                ${user}=    Set Variable    ${val}
            ELSE IF    $key == 'PASSWORD'
                ${pass}=    Set Variable    ${val}
            ELSE IF    $key == 'OTP'
                ${otp}=     Set Variable    ${val}
            END
        END
    END
    Should Not Be Empty    ${user}    msg=USERNAME is missing in .env
    Should Not Be Empty    ${pass}    msg=PASSWORD is missing in .env
    RETURN    ${user}    ${pass}    ${otp}

Submit Keycloak Username And Password
    [Documentation]    Submits username and password on the Sign in to GLADM page (J11 Step 2 / R458).
    [Arguments]    ${username}    ${password}
    Wait Until Element Is Visible    ${KC_USERNAME_INPUT}
    Title Should Be                  Sign in to GLADM
    Input Text                       ${KC_USERNAME_INPUT}    ${username}
    Input Password                   ${KC_PASSWORD_INPUT}    ${password}
    Click Button                     ${KC_SIGN_IN_BUTTON}

Prompt For OTP In Terminal
    [Documentation]    Prompts for the 6-digit OTP code in the terminal when running headless.
    ...                Works on Linux, macOS and Windows (see resources/TerminalInput.py), and fails at once
    ...                with a clear message when there is no terminal to type in.
    [Arguments]    ${timeout}=${OTP_TIMEOUT}
    ${has_terminal}=    Terminal Input Is Available
    IF    not ${has_terminal}
        Fail    No OTP code is set and there is no terminal to type it in. Run with --variable HEADLESS:False to enter it in the browser, or pass --variable OTP:123456.
    END
    Log To Console    \n[OTP REQUIRED - HEADLESS] Enter the 6-digit OTP code in the terminal and press Enter (waiting up to ${timeout}):${SPACE}    no_newline=True
    ${entered_otp}=    Read Terminal Line    ${timeout}
    Should Not Be Empty    ${entered_otp}    msg=No OTP code was entered in the terminal within ${timeout}. Pass -v OTP:123456, set OTP in .env, or enter the code when prompted.
    RETURN    ${entered_otp}

Wait For OTP In Browser Or Terminal
    [Documentation]    In headed mode, waits up to ${timeout} for the user to either submit the OTP in the open browser window or type it in the terminal.
    ...                Terminal input works on Linux, macOS and Windows; without a terminal, only the browser is watched.
    [Arguments]    ${timeout}=${OTP_TIMEOUT}
    ${has_terminal}=    Terminal Input Is Available
    IF    ${has_terminal}
        Log To Console    \n[OTP REQUIRED] Enter the 6-digit code in the browser window and click Sign In, or type it in the terminal and press Enter (waiting up to ${timeout})...
    ELSE
        Log To Console    \n[OTP REQUIRED] Enter the 6-digit code in the browser window and click Sign In (waiting up to ${timeout})...
    END
    ${timeout_secs}=    Evaluate    int(__import__('robot.utils').utils.timestr_to_secs('${timeout}'))
    ${deadline}=        Evaluate    __import__('time').time() + ${timeout_secs}
    Set Selenium Implicit Wait    0s
    TRY
        WHILE    True    limit=10000
            ${browser_done}=    Run Keyword And Return Status    Element Should Not Be Visible    ${KC_OTP_INPUT}
            IF    ${browser_done}
                RETURN
            END
            IF    ${has_terminal}
                TRY
                    ${terminal_otp}=    Read Terminal Line    0.5s
                EXCEPT
                    # Standard input ended: keep watching the browser only.
                    ${has_terminal}=    Set Variable    ${False}
                    ${terminal_otp}=    Set Variable    ${EMPTY}
                END
                IF    $terminal_otp != ''
                    Input Text      ${KC_OTP_INPUT}    ${terminal_otp}
                    Click Button    ${KC_SIGN_IN_BUTTON}
                    Set Selenium Implicit Wait    ${IMPLICIT_WAIT}
                    Wait Until Element Is Not Visible    ${KC_OTP_INPUT}    timeout=${SELENIUM_TIMEOUT}
                    RETURN
                END
            ELSE
                Sleep    0.5s
            END
            ${expired}=    Evaluate    __import__('time').time() >= ${deadline}
            IF    ${expired}
                Fail    Timed out after ${timeout} waiting for OTP submission in the browser window or terminal.
            END
        END
    FINALLY
        Set Selenium Implicit Wait    ${IMPLICIT_WAIT}
    END

Submit One Time Code
    [Documentation]    Submits the 6-digit authenticator code automatically if provided, prompts in the terminal if headless, or waits for browser/terminal input if headed (J11 Step 2b).
    [Arguments]    ${otp_code}=${EMPTY}
    Wait Until Element Is Visible    ${KC_OTP_INPUT}
    ${is_headless}=    Convert To Boolean    ${HEADLESS}
    IF    $otp_code != ''
        Input Text      ${KC_OTP_INPUT}    ${otp_code}
        Click Button    ${KC_SIGN_IN_BUTTON}
        Wait Until Element Is Not Visible    ${KC_OTP_INPUT}    timeout=${SELENIUM_TIMEOUT}    error=OTP code was rejected or expired. Please provide a fresh 6-digit authenticator code.
    ELSE IF    ${is_headless}
        ${entered_otp}=    Prompt For OTP In Terminal    ${OTP_TIMEOUT}
        Input Text         ${KC_OTP_INPUT}    ${entered_otp}
        Click Button       ${KC_SIGN_IN_BUTTON}
        Wait Until Element Is Not Visible    ${KC_OTP_INPUT}    timeout=${OTP_TIMEOUT}
    ELSE
        Wait For OTP In Browser Or Terminal    ${OTP_TIMEOUT}
    END

Sign In To GLADM With Env Credentials
    [Documentation]    Completes the full J11 sign-in flow (DoD Consent -> Username/Password -> 6-digit OTP),
    ...                or reuses the session saved in ${AUTH_SESSION_FILE} by an earlier sign-in in this
    ...                or another browser. The saved cookies are refreshed after every successful sign-in or reuse.
    [Arguments]    ${otp_override}=${EMPTY}
    ${restored}=    Restore Session Cookies    ${AUTH_SESSION_FILE}    ${BASE_URL}/robots.txt
    IF    ${restored} > 0
        Go To    ${APP_URL}/protected/today
        ${already_in}=    Run Keyword And Return Status    Wait For Protected App Shell
        IF    ${already_in}
            Save Session Cookies    ${AUTH_SESSION_FILE}
            RETURN
        END
        Log    Saved session was not accepted; signing in again.    console=True
    END
    ${location}=    Get Location
    IF    $location.endswith('/robots.txt')
        Go To    ${BASE_URL}
    END
    ${user}    ${pass}    ${env_otp}=    Load Credentials From Env File
    ${cli_otp}=    Get Variable Value    ${OTP}    ${EMPTY}
    ${otp_to_use}=    Set Variable If
    ...    $otp_override != ''    ${otp_override}
    ...    $cli_otp != ''         ${cli_otp}
    ...    ${env_otp}
    Accept DoD Notice And Consent
    Submit Keycloak Username And Password    ${user}    ${pass}
    Submit One Time Code                     ${otp_to_use}
    Wait Until Location Contains             /sgen-tcp/protected    timeout=${SELENIUM_TIMEOUT}
    Save Session Cookies                     ${AUTH_SESSION_FILE}

Wait For Protected App Shell
    [Documentation]    Passes only when the browser is inside the signed-in app, not on the DoD notice or Keycloak.
    Wait Until Location Contains     /sgen-tcp/protected/    timeout=8s
    Wait Until Element Is Visible    xpath://header | //main | //*[@data-slot="app-shell"]    timeout=${SELENIUM_TIMEOUT}
    Location Should Contain          /sgen-tcp/protected/
    Page Should Not Contain Element    ${DOD_AGREE_BUTTON}
