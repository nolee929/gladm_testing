*** Settings ***
Documentation     J10: GLADM Navigation, Today Brief, Menu Rail, and Search Tests.
...               Requires an authenticated session.
Resource          ../../resources/common.resource
Resource          ../../resources/pages/login_page.resource
Resource          ../../resources/pages/navigation_page.resource

Suite Setup       Open Authenticated Test Session
Suite Teardown    Close Test Browser
Test Setup        Close Site Announcement If Open

*** Keywords ***
Open Authenticated Test Session
    [Documentation]    Starts the browser, logs in once, and dismisses initial popups.
    Open Test Browser
    Sign In To GLADM With Env Credentials
    # Local stack only (no-op elsewhere): the test data these tests read.
    Prepare Local Test Data    practice_unit=${True}
    Dismiss Post Login Popups If Present

*** Test Cases ***
Step 1: Land On Today And Verify Shell Layout
    [Documentation]    J10 Step 1 (R163, R164): Verify user lands on Today with left rail, top bar, and bottom bar.
    [Tags]    J10    R163    R164    navigation    requires_login
    Wait Until Element Is Visible    ${LEFT_RAIL}
    Wait Until Page Contains Element    xpath://*[@data-slot="bottom-bar"]
    Page Should Contain              Today

Step 4 To 5: Sidebar Toggle And Group Expansion
    [Documentation]    J10 Steps 4-5 (R163, R167): Verify TCPT section tabs in simplified UI mode and verify
    ...                opening the persistent sidebar panel (the rail opens sections as tabs, not flyout groups).
    [Tags]    J10    R163    R167    navigation    requires_login
    Wait Until Element Is Visible    xpath://*[@data-slot="section-tabs" or @data-slot="rail-sidebar"]
    Go To                            ${BASE_URL}/sgen-tcp/protected/admin/users
    Wait Until Element Is Visible    ${SIDEBAR_BUTTON}
    Click Element                    ${SIDEBAR_BUTTON}
    Wait Until Element Is Visible    xpath://*[@data-slot="nav-panel"]
    # Toggle sidebar back closed
    Click Element                    ${SIDEBAR_BUTTON}
    Wait Until Element Is Not Visible    xpath://*[@data-slot="nav-panel"]
    Go To                            ${TODAY_URL}
    Wait Until Element Is Visible    ${LEFT_RAIL}

Step 11: Open Notices Bell
    [Documentation]    J10 Step 11 (R449, R393): Verify clicking the notifications bell opens the notifications panel.
    [Tags]    J10    R449    R393    navigation    requires_login
    Open Notifications Bell
    Page Should Contain              System notices
    Press Keys                       None    ESCAPE

Step 27: Open Display Settings From Account Menu
    [Documentation]    J10 Step 27: Verify opening Display settings from the account menu opens the side drawer.
    [Tags]    J10    navigation    settings    requires_login
    Open Display Settings
    Wait Until Page Contains         Grid format    timeout=15s
    # Close quick settings drawer
    Click Element                    xpath://*[@data-slot="quick-settings"]//button[contains(@aria-label, 'Close') or contains(., 'Close')]
    Wait Until Element Is Not Visible    ${QUICK_SETTINGS_DRAWER}

Step 58: Test As Position Switching
    [Documentation]    J58 Steps 1-5: Verify tester can initiate 'Test as...' and observe the persistent testing banner.
    [Tags]    J58    navigation    roles    requires_login
    Start Test As Position           Dispatcher    force=${True}
    Page Should Contain              Testing as Dispatcher
    Stop Test As Position
    Page Should Not Contain          Testing as Dispatcher

Step 40 To 41: Urgency Rules Page And Today Open Requests Brief
    [Documentation]    J10 Steps 40-41 & J81: Verify the Urgency rules page (/protected/help/urgency) and
    ...                the Requester Today brief ('Where’s my truck' / open requests).
    [Tags]    J10    J81    navigation    urgency    today    requires_login
    Open Urgency Rules Page
    Verify Today Open Requests And Urgency Panel

Step 37a: Choose Apps Lists Every App With TCPT And Admin Locked On
    [Documentation]    J10 Step 37a (11 Dec, What's new 2026-12-11-556): System Support (the System admin role) has Choose
    ...                apps on All apps. Its panel, "Choose apps for this site", lists every app with a switch; TCPT and
    ...                Admin are locked on. Read only here: the panel is closed with Escape and nothing is switched
    ...                (switching MEU/ARG off and on is e2e_choose_apps_tests.robot, local only). Skips when the
    ...                signed-in account has no Choose apps button (not System Support).
    [Tags]    J10    wp-17    navigation    apps    requires_login
    Go To                            ${BASE_URL}/sgen-tcp/protected/apps
    Wait Until Element Is Visible    xpath://main//h1    timeout=20s
    ${button}=    Set Variable       xpath://main//button[normalize-space()='Choose apps']
    ${has}=    Run Keyword And Return Status    Wait Until Element Is Visible    ${button}    timeout=10s
    IF    not ${has} and $TARGET == 'local'    Fail    demo.all (System admin on local) has no Choose apps button.
    Skip If    not ${has}    This account is not System Support, so All apps has no Choose apps button.
    Click Element                    ${button}
    Wait Until Element Is Visible    xpath://*[@role='dialog']//*[normalize-space()='Choose apps for this site']    timeout=10s
    Wait Until Element Is Visible    xpath://ul[@aria-label='Apps on this site']/li[@data-app='tcpt']    timeout=20s
    FOR    ${app}    IN    tcpt    admin
        ${switch}=    Set Variable    xpath://ul[@aria-label='Apps on this site']/li[@data-app='${app}']//*[@role='switch']
        Element Attribute Value Should Be    ${switch}    aria-checked    true
        ${off}=    Execute Javascript
        ...    const s = document.querySelector('ul[aria-label="Apps on this site"] li[data-app="${app}"] [role=switch]');
        ...    return s.disabled || s.getAttribute('aria-disabled') === 'true';
        Should Be True    ${off}    The ${app} switch can be switched off; it must be locked on.
    END
    ${count}=    Get Element Count    xpath://ul[@aria-label='Apps on this site']/li[@data-slot='choose-app']
    Should Be True    ${count} > 2    Choose apps lists only ${count} apps.
    Press Keys                       NONE    ESCAPE
    Wait Until Page Does Not Contain Element    xpath://*[@role='dialog']//*[normalize-space()='Choose apps for this site']    timeout=10s
