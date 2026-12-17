*** Settings ***
Documentation     Admin, System Tools, Bulk Imports, Feedback, Data Feeds, Sessions, Time in GLADM,
...               Practice Units, Test a Guide & Site Announcements Test Suite
...               (Journeys J12, J13, J17, J22, J23, J25, J27, J58, J59, J60, and J65).
Resource          ../../resources/common.resource
Resource          ../../resources/pages/login_page.resource
Resource          ../../resources/pages/navigation_page.resource
Resource          ../../resources/pages/admin_testing_page.resource
Suite Setup       Open Authenticated Admin Session
Suite Teardown    Close Test Browser
Test Setup        Close Site Announcement If Open

*** Keywords ***
Open Authenticated Admin Session
    [Documentation]    Opens the browser, logs in once, and dismisses post-login popups.
    Open Test Browser
    Sign In To GLADM With Env Credentials
    # Local stack only (no-op elsewhere): the test data these tests read.
    Prepare Local Test Data    practice_unit=${True}
    Dismiss Post Login Popups If Present

*** Test Cases ***
J12-01 And J25-01 Verify Unit Settings Unit Users And Account Management Pages
    [Documentation]    Switches to Unit supervisor (S-4) to verify Unit settings (/protected/records/unit/settings)
    ...                and Unit users (/protected/records/unit/users), and checks Admin Users, Role requests,
    ...                Account requests, and Forgot password pages (J12, J25).
    [Tags]    j12    j25    admin    units    accounts    requires_login
    Start Test As Position    Unit supervisor (S-4)
    Open Unit Settings Page
    Open Unit Users Page
    Stop Test As Position
    Open Admin Or System Page And Verify Access Or Refusal    ${ADMIN_USERS_URL}               Users
    Open Admin Or System Page And Verify Access Or Refusal    ${ADMIN_ROLE_REQUESTS_URL}       Role
    Open Admin Or System Page And Verify Access Or Refusal    ${ADMIN_ACCOUNT_REQUESTS_URL}    Account requests
    Open Admin Or System Page And Verify Access Or Refusal    ${ADMIN_FORGOT_PASSWORD_URL}     Forgot password

J13-01 Verify System Health Tools Settings Data Browser And Exercises Pages
    [Documentation]    Navigates to System health, System tools, System settings, Test data, Data browser,
    ...                Retired records, and Exercises pages and verifies either System Support access or
    ...                the expected role refusal view (J13).
    [Tags]    j13    admin    system_tools    exercises    requires_login
    Open Admin Or System Page And Verify Access Or Refusal    ${SYSTEM_HEALTH_URL}       System health
    Open Admin Or System Page And Verify Access Or Refusal    ${SYSTEM_TOOLS_URL}        Diagnostics
    Open Admin Or System Page And Verify Access Or Refusal    ${SYSTEM_SETTINGS_URL}     System settings
    Open Admin Or System Page And Verify Access Or Refusal    ${TEST_DATA_URL}           Test data
    Open Admin Or System Page And Verify Access Or Refusal    ${DATA_BROWSER_URL}        Data browser
    Open Admin Or System Page And Verify Access Or Refusal    ${RETIRED_RECORDS_URL}     Retired records
    Open Admin Or System Page And Verify Access Or Refusal    ${EXERCISES_URL}           Exercises

J17-01 And J27-01 Verify Bulk Imports My Feedback And Data Feeds Pages
    [Documentation]    Verifies the spreadsheet Import page (/protected/records/import?kind=personnel),
    ...                My feedback (/protected/feedback/mine), and Data feeds (/protected/admin/feeds) (J17, J27).
    [Tags]    j17    j27    imports    feedback    data_feeds    requires_login
    Start Test As Position    Unit supervisor (S-4)
    Open Records Import Page
    Stop Test As Position
    Open My Feedback Page
    Open Admin Or System Page And Verify Access Or Refusal    ${DATA_FEEDS_URL}      Data feeds
    Open Admin Or System Page And Verify Access Or Refusal    ${DATA_SOURCES_URL}    Data sources
    Open Admin Or System Page And Verify Access Or Refusal    ${DATA_HOME_URL}       Data home

J22-01 And J23-01 Verify Active Sessions And Time In GLADM Pages
    [Documentation]    Verifies Active sessions (/protected/admin/sessions) and Time in GLADM
    ...                (/protected/admin/time-in-gladm) (J22, J23).
    [Tags]    j22    j23    sessions    time_in_gladm    requires_login
    Open Admin Or System Page And Verify Access Or Refusal    ${ACTIVE_SESSIONS_URL}    Active sessions
    Open Admin Or System Page And Verify Access Or Refusal    ${TIME_IN_GLADM_URL}      Time in GLADM

J58-01 And J59-01 And J60-01 Verify Test As Position Practice Units And My Testing Pages
    [Documentation]    Verifies Test as a position switching (J58), Practice units & Test sessions (J59),
    ...                and My testing & Test lead dashboard (J60).
    [Tags]    j58    j59    j60    testing    practice_units    requires_login
    Start Test As Position    Dispatcher    force=${True}
    Stop Test As Position
    Open My Testing Page
    Open Admin Or System Page And Verify Access Or Refusal    ${PRACTICE_UNITS_URL}    Practice units
    Open Admin Or System Page And Verify Access Or Refusal    ${TEST_SESSIONS_URL}     Test sessions
    Open Admin Or System Page And Verify Access Or Refusal    ${TESTING_LEAD_URL}      Lead dashboard

J65-01 Verify System Notices And Site Announcements Page Loads
    [Documentation]    Navigates to System notices (/protected/notifications/system) and verifies the
    ...                notices and site announcements page loads (J65).
    [Tags]    j65    site_announcements    notifications    requires_login
    Open System Notices Page

J12-28f Simulate Marines And Vehicles Day By Day Changes Nothing
    [Documentation]    J12 Step 28f (13 Dec, CLC2S C148, C151): Unit readiness › Show › Simulate offers Days ahead and
    ...                says nothing is saved. Picking 30 days runs a simulation (a read). Read only.
    [Tags]    J12    wp-17    readiness    simulate    requires_login
    Go To                            ${BASE_URL}/sgen-tcp/protected/readiness?view=simulate
    Wait Until Element Is Visible    xpath://main//h2[starts-with(normalize-space(), 'Simulate ')]    timeout=30s
    Page Should Contain              Nothing is saved.
    Page Should Contain              Days ahead
    Click Element                    xpath://main//*[@aria-label='30 days']
    Wait Until Page Contains Element    xpath://main//*[@aria-label='30 days'][@aria-checked='true' or @aria-pressed='true' or @data-state='on' or @aria-selected='true']    timeout=10s

J13-2e Sync Waits Shows Each Site And Field CA Against Its Cap
    [Documentation]    J13 Step 2e (6 Dec): on System health, Show sync waits reads the waits (GET only) and shows the
    ...                summary line, Waiting by site, and Check again (or, with sync off, "Sync is off on this server"). Skips when the account is not a System
    ...                administrator (local demo.all is one).
    [Tags]    J13    wp-17    system_health    sync    requires_login
    Go To                            ${BASE_URL}/sgen-tcp/protected/admin/system/health
    ${ok}=    Run Keyword And Return Status    Wait Until Element Is Visible    xpath://main//button[normalize-space()='Show sync waits']    timeout=20s
    IF    not ${ok} and $TARGET == 'local'    Fail    System health has no Show sync waits for demo.all.
    Skip If    not ${ok}    This account cannot open System health's Sync waits.
    Click Element                    xpath://main//button[normalize-space()='Show sync waits']
    # A server with sync off (the local stack) says so in place of the report.
    Wait Until Element Is Visible
    ...    xpath://main//button[normalize-space()='Check again'] | //main//*[@data-slot='sync-waits-off']    timeout=20s
    ${off}=    Run Keyword And Return Status    Element Should Be Visible    xpath://main//*[@data-slot='sync-waits-off']
    IF    ${off}
        Element Should Contain    xpath://main//*[@data-slot='sync-waits-off']    Sync is off on this server
    ELSE
        Element Should Be Visible    xpath://main//*[@data-slot='sync-waits-answer']
        Page Should Contain    Waiting by site
    END
