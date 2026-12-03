*** Settings ***
Documentation     Shared keywords for browser lifecycle and common UI interactions.
Library           SeleniumLibrary
Resource          ../variables/config.resource

*** Keywords ***
Open Test Browser
    [Documentation]    Opens the configured browser at the requested URL.
    ...                When MOCK_MODE is True, skips --proxy-server and maps BASE_URL to MOCK_BASE_URL.
    [Arguments]        ${start_url}=${BASE_URL}    ${window_size}=1920,1080
    ${is_mock}=        Convert To Boolean    ${MOCK_MODE}
    IF    ${is_mock} and '${start_url}' == '${BASE_URL}'
        ${start_url}=    Set Variable    ${MOCK_APP_URL}
    END
    ${options}=        Evaluate              sys.modules['selenium.webdriver'].ChromeOptions()    sys, selenium.webdriver
    ${is_headless}=    Convert To Boolean    ${HEADLESS}
    IF    ${is_headless}
        Call Method    ${options}    add_argument    --headless\=new
    END
    Call Method    ${options}    add_argument    --no-sandbox
    Call Method    ${options}    add_argument    --disable-dev-shm-usage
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
    [Documentation]    Sets per-user browser preferences when .env supplies a USERNAME.
    ${env_path}=    Evaluate    pathlib.Path($ENV_FILE)    modules=pathlib
    IF    not $env_path.is_file()    RETURN
    ${usernames}=    Evaluate
    ...    re.findall(r'^[ \\t]*USERNAME[ \\t]*=(.*)$', $env_path.read_text(encoding='utf-8-sig'), re.MULTILINE)
    ...    modules=re
    IF    not $usernames    RETURN
    ${username}=    Evaluate    $usernames[-1].strip()
    IF    not $username    RETURN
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
