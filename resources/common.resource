*** Settings ***
Documentation     Shared keywords for browser lifecycle and common UI interactions.
Library           SeleniumLibrary
Library           BrowserOptions.py
Resource          ../variables/config.resource

*** Keywords ***
Open Test Browser
    [Documentation]    Opens the configured browser at the requested URL.
    ...                When MOCK_MODE is True, skips --proxy-server and maps BASE_URL to MOCK_BASE_URL.
    [Arguments]        ${start_url}=${BASE_URL}    ${window_size}=1920,1080
    ${is_mock}=        Convert To Boolean    ${MOCK_MODE}
    IF    ${is_mock} and $start_url == $BASE_URL
        ${start_url}=    Set Variable    ${MOCK_APP_URL}
    END
    # Firefox and Edge (WP-18 step 10): their own options; Chrome's below are unchanged.
    ${other}=    Is Other Browser    ${BROWSER}
    IF    ${other}
        ${proxy}=    Get Variable Value    ${PROXY_SERVER}    ${EMPTY}
        IF    ${is_mock}
            ${proxy}=    Set Variable    ${EMPTY}
        END
        ${options}=    Browser Options For    ${BROWSER}    ${{ bool($HEADLESS) and str($HEADLESS).lower() != 'false' }}
        ...    ${IGNORE_CERT_ERRORS}    ${proxy}    ${window_size}
        ${name}=    Browser Name For Selenium    ${BROWSER}
        Open Browser    ${start_url}    ${name}    options=${options}
        Set Selenium Implicit Wait    ${IMPLICIT_WAIT}
        Set Selenium Timeout          ${SELENIUM_TIMEOUT}
        IF    not ${is_mock}
            Suppress Onboarding Prompts
        END
        RETURN
    END
    ${options}=        Evaluate              sys.modules['selenium.webdriver'].ChromeOptions()    sys, selenium.webdriver
    ${is_headless}=    Convert To Boolean    ${HEADLESS}
    IF    ${is_headless}
        Call Method    ${options}    add_argument    --headless\=new
    END
    Call Method    ${options}    add_argument    --no-sandbox
    Call Method    ${options}    add_argument    --disable-dev-shm-usage
    # WebGL (the MapLibre maps) by software when there is no usable GPU (WSL, CI, headless): Chrome 159 stopped
    # falling back to SwiftShader on its own, so the map canvas never appeared.
    Call Method    ${options}    add_argument    --enable-unsafe-swiftshader
    IF    ${IGNORE_CERT_ERRORS}
        Call Method    ${options}    add_argument    --ignore-certificate-errors
    END
    ${use_proxy}=    Get Variable Value    ${PROXY_SERVER}    ${EMPTY}
    IF    not ${is_mock} and '${use_proxy}' != '${EMPTY}'
        Call Method    ${options}    add_argument    --proxy-server\=${use_proxy}
    END
    Call Method    ${options}    add_argument    --window-size\=${window_size}
    Open Browser    ${start_url}    ${BROWSER}    options=${options}
    Set Selenium Implicit Wait    ${IMPLICIT_WAIT}
    Set Selenium Timeout          ${SELENIUM_TIMEOUT}
    IF    not ${is_mock}
        Suppress Onboarding Prompts
    END

Suppress Onboarding Prompts
    [Documentation]    Sets per-user browser preferences for the target's default account: the .env USERNAME on the
    ...                live site, ${LOCAL_USER} on the local stack.
    IF    $TARGET == 'local'
        Suppress Onboarding Prompts For User    ${LOCAL_USER}${LOCAL_ACCOUNT_SUFFIX}
        RETURN
    END
    ${env_path}=    Evaluate    pathlib.Path($ENV_FILE)    modules=pathlib
    IF    not $env_path.is_file()    RETURN
    ${usernames}=    Evaluate
    ...    re.findall(r'^[ \\t]*USERNAME[ \\t]*=(.*)$', $env_path.read_text(encoding='utf-8-sig'), re.MULTILINE)
    ...    modules=re
    IF    not $usernames    RETURN
    ${username}=    Evaluate    $usernames[-1].strip()
    IF    not $username    RETURN
    Suppress Onboarding Prompts For User    ${username}

Suppress Onboarding Prompts For User
    [Documentation]    Switches off the tour, What's new and feedback prompts for ${username} in this browser.
    [Arguments]    ${username}
    Execute Javascript
    ...    try {
    ...        const username = arguments[0];
    ...        localStorage.setItem('gladm.whatsNew.auto.' + username, 'off');
    ...        localStorage.setItem('gladm.firstHourTour.' + username, JSON.stringify({status:'ended',tour:'general',step:0,at:new Date().toISOString()}));
    ...        localStorage.setItem('gladm.utilitiesTourOffered.' + username, new Date().toISOString());
    ...        sessionStorage.setItem('gladm.feedback.answersPrompt.' + username, '1');
    ...    } catch(e) {}
    ...    ARGUMENTS    ${username}

Close Test Browser
    [Documentation]    Closes all open browsers at the end of a test or suite.
    Close All Browsers
