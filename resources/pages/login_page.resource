*** Settings ***
Documentation     Page Object for the GLADM DoD Notice and Consent wrapper and Keycloak OIDC Sign-In (J11).
Library           SeleniumLibrary
Library           OperatingSystem
Library           String
Library           ../SessionCookies.py
Library           ../EnvCredentials.py
Library           ../Popups.py
Library           ../TerminalInput.py
Resource          ../../variables/config.resource
Resource          ../common.resource
Resource          ../local_stack.resource

*** Variables ***
# Step 1: DoW Notice and Consent (/login; titled DoD before 12 Dec 2026, which live may still say)
${CLASSIFICATION_BANNER}        css:[data-testid="classification-banner"]
${DOD_CONSENT_HEADING}          xpath://main/h1[contains(text(), 'DoW Notice and Consent') or contains(text(), 'DoD Notice and Consent')]
# Since 12 Dec 2026 (GLADM Change Requests v1.1 change 2): the line above the notice after a real Sign out.
${SIGNED_OUT_LINE}              xpath://*[@role='status'][starts-with(normalize-space(), 'You have successfully logged out of GLADM.')]
${RETURN_TO_GLADM_LINK}         xpath://a[normalize-space()='Return to GLADM']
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

# Signed in: the app shell (AppShell.tsx) only renders inside /sgen-tcp/protected
${SIGNED_IN_SHELL}              css:[data-slot="app-shell"]

# "You're signed in on 3 devices": GLADM allows 3 sessions per account
${SIGN_OUT_OLDEST_BUTTON}       xpath://button[starts-with(normalize-space(.), 'Sign out the oldest') and contains(., 'and continue')]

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
        Agree To DoD Notice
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
        Agree To DoD Notice
    END
    Wait Until Page Contains Element    ${SEND_REQUEST_BUTTON}
    Page Should Contain              I also lost my authenticator app
    Element Should Be Visible        ${BACK_TO_SIGNIN_LINK}

Verify Classification Banners Present
    [Documentation]    Verifies that the top and bottom UNCLASSIFIED banners are visible (J11).
    Wait Until Element Is Visible    ${CLASSIFICATION_BANNER}
    Element Should Contain           ${CLASSIFICATION_BANNER}    UNCLASSIFIED

Verify DoD Notice And Consent Page
    [Documentation]    Verifies the DoW (before 12 Dec 2026: DoD) Notice and Consent wrapper is displayed (J11 Step 1 / R315).
    ...                Live may still run the gateway that says DoD; local and mock must say DoW.
    Wait Until Element Is Visible    ${DOD_CONSENT_HEADING}
    ${title}=    Get Title
    IF    $TARGET == 'live'
        Should Match Regexp    ${title}    ^GLADM: Do[DW] Notice and Consent$
    ELSE
        Should Be Equal    ${title}    GLADM: DoW Notice and Consent
    END
    Verify Classification Banners Present
    Element Should Be Visible        ${DOD_AGREE_BUTTON}
    Element Should Be Visible        ${REQUEST_ACCOUNT_NOTICE_LINK}

Accept DoD Notice And Consent
    [Documentation]    Clicks 'I agree' on the DoD Notice and Consent wrapper (J11 Step 1).
    Verify DoD Notice And Consent Page
    Agree To DoD Notice

Submit Keycloak Username And Password
    [Documentation]    Submits the username and password on the Sign in to GLADM page (J11 Step 2 / R458).
    ...                The password comes from .env: USERNAME/PASSWORD on live, the imported LOCAL_PASSWORD_<ACCOUNT>
    ...                lines on TARGET:local (or the seed's accounts file with LOCAL_PASSWORD_SOURCE:accounts). It is typed inside Python, so it never appears
    ...                in the logs.
    [Arguments]    ${username}
    Wait Until Element Is Visible    ${KC_USERNAME_INPUT}
    Title Should Be                  Sign in to GLADM
    Input Text                       ${KC_USERNAME_INPUT}    ${username}
    IF    $TARGET == 'local'
        Input Local Account Password    ${KC_PASSWORD_INPUT}    ${username}
        ...    ${LOCAL_PASSWORD_SOURCE}    ${LOCAL_ACCOUNTS_FILE}    ${ENV_FILE}
    ELSE
        Input Password From Env File     ${KC_PASSWORD_INPUT}    ${ENV_FILE}
    END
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
    [Documentation]    Signs in as the target's default account: the .env account on the live site (TARGET:live), or
    ...                ${LOCAL_USER} (default demo.all) on the local stack (TARGET:local). See Sign In To GLADM As.
    [Arguments]    ${otp_override}=${EMPTY}
    IF    $TARGET == 'local'
        Sign In To GLADM As    ${LOCAL_USER}
    ELSE
        Sign In To GLADM As    ${NONE}    otp_override=${otp_override}
    END

Agree To DoD Notice
    [Documentation]    Clicks Agree on the DoD notice. On a phone-sized window the button can sit under the fixed
    ...                classification banner at the bottom of the screen, so it is scrolled to the middle first, as a
    ...                user would scroll it up. If the page cannot scroll that far, the click still fails.
    ${button}=    Get WebElement    ${DOD_AGREE_BUTTON}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${button}
    Click Button    ${DOD_AGREE_BUTTON}

Sign In To GLADM As
    [Documentation]    Completes the full J11 sign-in flow (DoD Consent -> Username/Password -> 6-digit OTP when the
    ...                site asks for one), or reuses the session saved by an earlier sign-in in this or another browser.
    ...                The saved cookies are refreshed after every successful sign-in or reuse.
    ...                Live: ${username} must be ${NONE}; the .env account is used and its session is ${AUTH_SESSION_FILE}.
    ...                Local: signs in as the demo account ${username}, with its password from .env (imported with
    ...                import-local-accounts) or, with LOCAL_PASSWORD_SOURCE:accounts, from ${LOCAL_ACCOUNTS_FILE},
    ...                and keeps one saved session per account (.auth/local_<username>.json). Signing in as another
    ...                account first clears the browser's cookies, so the earlier account is signed out.
    ...                ${session_file}: local only, keep this sign-in's session in that file instead (a test that ends or
    ...                drops its session keeps it apart from the one the other tests share).
    [Arguments]    ${username}    ${otp_override}=${EMPTY}    ${session_file}=${NONE}
    ${is_local}=    Evaluate    $TARGET == 'local'
    # A parallel-run slot signs in as its own copy of the account (demo.all -> demo.all.w1): see LOCAL_ACCOUNT_SUFFIX.
    IF    ${is_local} and $LOCAL_ACCOUNT_SUFFIX and not $username.endswith($LOCAL_ACCOUNT_SUFFIX)
        ${username}=    Set Variable    ${username}${LOCAL_ACCOUNT_SUFFIX}
    END
    IF    ${is_local}
        Local Account Should Exist    ${username}    ${LOCAL_PASSWORD_SOURCE}    ${LOCAL_ACCOUNTS_FILE}    ${ENV_FILE}
        Reset Local Database Once Per Run If Requested
        IF    $session_file is None
            ${session_file}=    Set Variable    ${AUTH_DIR}/local_${username}.json
        END
        Go To    ${BASE_URL}/robots.txt
        Clear All Browser Cookies
    ELSE
        ${session_file}=    Set Variable    ${AUTH_SESSION_FILE}
    END
    # Whoever signs in now, a later save of this browser's session (e.g. after Test as) goes to their own file.
    Set Global Variable    ${CURRENT_SESSION_FILE}    ${session_file}
    ${restored}=    Restore Session Cookies    ${session_file}    ${BASE_URL}/robots.txt
    IF    ${restored} > 0
        Go To    ${APP_URL}/protected/today
        ${already_in}=    Run Keyword And Return Status    Wait For Protected App Shell
        IF    ${already_in}
            Save Session Cookies    ${session_file}
            IF    ${is_local}    Suppress Onboarding Prompts For User    ${username}
            RETURN
        END
        Log    Saved session was not accepted; signing in again.    console=True
        IF    ${is_local}    Clear All Browser Cookies
    END
    IF    ${is_local}
        ${user}=    Set Variable    ${username}
        ${otp_to_use}=    Set Variable    ${EMPTY}
    ELSE
        ${user}    ${env_otp}=    Load Credentials From Env File    ${ENV_FILE}
        ${cli_otp}=    Get Variable Value    ${OTP}    ${EMPTY}
        ${otp_to_use}=    Set Variable If
        ...    $otp_override != ''    ${otp_override}
        ...    $cli_otp != ''         ${cli_otp}
        ...    ${env_otp}
    END
    # Always start from the sign-in entry point: an earlier test may have left the browser on another
    # page, and Restore Session Cookies opens no page when there is no usable saved session.
    # GLADM skips the DoD notice while an earlier consent is remembered, so wait for either page and
    # agree only if the notice shows. The in-page wait logs no failure or screenshot.
    Go To    ${BASE_URL}/login
    ${first_page}=    Wait For First Visible Element    ${DOD_AGREE_BUTTON}    ${KC_USERNAME_INPUT}    timeout=${SELENIUM_TIMEOUT}
    IF    $first_page == $DOD_AGREE_BUTTON    Agree To DoD Notice
    Submit Keycloak Username And Password    ${user}
    # The live site always asks for a one-time code; the local stack (TWO_FACTOR=0) goes straight to the app.
    ${after_password}=    Wait For First Visible Element    ${KC_OTP_INPUT}    ${SIGNED_IN_SHELL}    ${SIGN_OUT_OLDEST_BUTTON}
    ...    timeout=${SELENIUM_TIMEOUT}
    IF    $after_password == $KC_OTP_INPUT
        Submit One Time Code    ${otp_to_use}
    END
    # Local test accounts pile up sessions (every fresh browser is another device), so the local stack signs out
    # the oldest one. On the live site that would sign out one of the user's own devices: left to the user.
    IF    $after_password == $SIGN_OUT_OLDEST_BUTTON and ${is_local}
        Log    ${username} was signed in on the maximum number of devices; signing out the oldest one.    console=True
        Click Button    ${SIGN_OUT_OLDEST_BUTTON}
    END
    Wait Until Location Contains             /sgen-tcp/protected    timeout=${SELENIUM_TIMEOUT}
    Save Session Cookies                     ${session_file}
    IF    ${is_local}    Suppress Onboarding Prompts For User    ${username}

Wait For Protected App Shell
    [Documentation]    Passes only when the browser is inside the signed-in app, not on the DoD notice or Keycloak.
    Wait Until Location Contains     /sgen-tcp/protected/    timeout=8s
    Wait Until Element Is Visible    xpath://header | //main | //*[@data-slot="app-shell"]    timeout=${SELENIUM_TIMEOUT}
    Location Should Contain          /sgen-tcp/protected/
    Page Should Not Contain Element    ${DOD_AGREE_BUTTON}
