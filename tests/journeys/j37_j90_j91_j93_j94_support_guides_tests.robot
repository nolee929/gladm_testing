*** Settings ***
Documentation     Live tracking, utilities, System Support and testing guides (J37 demo, J90, J91, J93, J94).
...               Read-only smoke checks: practice convoys are never loaded, started or stopped, no utilities request
...               is drafted (Next is never pressed), and Refresh, Export CSV and End session are never pressed. J94-05
...               starts Test as at a practice unit and stops it again; that start and stop are in the activity log. Pages the account has no role for (System Support, Test lead) are skipped with the
...               reason, not passed.
Resource          ../../resources/common.resource
Resource          ../../resources/pages/login_page.resource
Resource          ../../resources/pages/navigation_page.resource
Resource          ../../resources/pages/role_guides_page.resource
Suite Setup       Open Authenticated Guides Session
Suite Teardown    Close Test Browser
Test Setup        Close Site Announcement If Open

*** Keywords ***
Open Authenticated Guides Session
    [Documentation]    Opens the browser, logs in once, and dismisses post-login popups.
    Open Test Browser
    Sign In To GLADM With Env Credentials
    Dismiss Post Login Popups If Present

*** Test Cases ***
J37-01 Verify Test Data Page Offers Moving Convoys
    [Documentation]    J37 demo Steps 1-2 (Load the practice convoys): Test data shows the moving convoys scenario, or
    ...                says test data is off for this site. Needs System Support; skipped without it. Nothing is loaded.
    [Tags]    J37    live_tracking    test_data    role_guides    requires_login
    Open Guide Page    admin/system/testData    ${RG_TEST_DATA_H1}    Test data
    Wait Until Element Is Visible    ${RG_MOVING_CONVOYS_OR_OFF}    timeout=${SELENIUM_TIMEOUT}

J37-02 Verify Operations Map Moving Now And Tracked Assets
    [Documentation]    J37 demo Steps 4 and 9 (Watch them on the Operations map, find what is moving): the map's
    ...                Moving now control and Tracked assets panel. The count depends on what is moving.
    [Tags]    J37    live_tracking    map    role_guides    requires_login
    Open Guide Page    map    ${RG_MOVING_NOW}    Operations map
    Page Should Contain Element    ${RG_TRACKED_ASSETS}

J90-01 Verify Utilities Requests Bins And Ask Link
    [Documentation]    J90 Steps 1 and 3 (your unit's utilities requests; Ask for utilities support): the bins, with
    ...                Needs me first, and the Ask link.
    [Tags]    J90    utilities    requests    role_guides    requires_login
    Open Guide Page    utilities/requests    ${RG_UT_REQUEST_BINS}    Utilities requests
    Element Should Be Visible    ${RG_UT_NEEDS_ME_FIRST}
    Element Should Be Visible    ${RG_UT_ASK_LINK}

J90-02 Verify Find A Request And Made By Me
    [Documentation]    J90 Step 11 (Made by me): the request search and the Made by me switch. Neither is changed.
    [Tags]    J90    utilities    requests    role_guides    requires_login
    Open Guide Page    utilities/requests    ${RG_UT_REQUEST_BINS}    Utilities requests
    Element Should Be Visible    ${RG_UT_REQUEST_FIND}
    Page Should Contain Element    ${RG_UT_MADE_BY_ME}

J90-03 Verify Ask Form Opens At When And Where
    [Documentation]    J90 Steps 3-4 (Check step 1: it is already filled in): the Ask form opens on When and where.
    ...                "Next: what you need" is only checked, never pressed: pressing it creates a draft.
    [Tags]    J90    utilities    ask    role_guides    requires_login
    Open Guide Page    utilities/requests/new    ${RG_UT_ASK_H1}    Ask for utilities support
    Element Should Be Visible    ${RG_UT_WHEN_WHERE}
    Element Should Be Visible    ${RG_UT_NEXT_WHAT_YOU_NEED}

J91-01 Verify Utilities Home Summary Find And Ask
    [Documentation]    J91 Steps 1-2 (Open the Utilities home, read the line under the title): the summary line,
    ...                Find a request, the Ask link and the Plan ahead section.
    [Tags]    J91    utilities    home    role_guides    requires_login
    Open Guide Page    utilities    ${RG_UT_HOME_SUMMARY}    Utilities home
    Element Should Be Visible    ${RG_UT_HOME_FIND}
    Element Should Be Visible    ${RG_UT_ASK_LINK}
    Page Should Contain Element    ${RG_UT_HOME_CALCULATORS}

J91-02 Verify Utilities Chief Sections
    [Documentation]    J91 Steps 3-4 (act on the request waiting on you; the license watch): License watch and Open the
    ...                board show only to the Utilities chief, so the test records whether they show.
    [Tags]    J91    utilities    home    chief    role_guides    requires_login
    Open Guide Page    utilities    ${RG_UT_HOME_SUMMARY}    Utilities home
    Note If Visible    ${RG_UT_HOME_LICENCE_WATCH}    License watch (Utilities chief)
    Note If Visible    ${RG_UT_HOME_BOARD}    Open the board (Utilities chief)

J91-03 Verify Utilities Posture Report Loads
    [Documentation]    J91 Step 64 (Read the utilities posture): the report shows Whose posture, or says it is for the
    ...                Utilities Chief and the S-4. Print is not used.
    [Tags]    J91    utilities    reports    role_guides    requires_login
    Open Guide Page    reports/utilities-posture    ${RG_UT_POSTURE_H1}    Utilities posture
    Wait Until Element Is Visible    ${RG_UT_POSTURE_SCOPE_OR_NOTE}    timeout=${SELENIUM_TIMEOUT}

J93-01 Verify System Health Status And Section
    [Documentation]    J93 Steps 2-3 (Open Admin > System; System health): the overall status (All good or Needs
    ...                attention), with Admin > System marked current (the rail's System button, or the Health tab when
    ...                the site's simplified menu is on). Needs System Support; skipped without it.
    [Tags]    J93    admin    system_health    role_guides    requires_login
    Open Guide Page    admin/system/health    ${RG_SYSTEM_HEALTH_H1}    System health
    Element Should Be Visible    ${RG_SYSTEM_HEALTH_OVERALL}
    Element Should Be Visible    ${RG_SYSTEM_TABS_HEALTH}

J93-02 Verify System Health Background Jobs
    [Documentation]    J93 Step 4 (Background jobs). Needs System Support; skipped without it.
    [Tags]    J93    admin    system_health    role_guides    requires_login
    Open Guide Page    admin/system/health    ${RG_SYSTEM_HEALTH_H1}    System health
    Page Should Contain Element    ${RG_SYSTEM_HEALTH_JOBS}

J93-03 Verify Audit Log Loads
    [Documentation]    J93 Step 39 (Administrators: open the Audit log): its toolbar and Export CSV, which is not pressed.
    ...                Needs System Support; skipped without it.
    [Tags]    J93    admin    audit_log    role_guides    requires_login
    Open Guide Page    admin/user/auditLog    ${RG_AUDIT_LOG_H1}    Audit log
    Element Should Be Visible    ${RG_LOGS_TOOLBAR}
    Element Should Be Visible    ${RG_EXPORT_CSV_BUTTON}

J93-04 Verify System Events Loads
    [Documentation]    J93 Step 43 (System event log). Needs System Support; skipped without it.
    [Tags]    J93    admin    system_events    role_guides    requires_login
    Open Guide Page    admin/system/systemEvents    ${RG_SYSTEM_EVENTS_HEADING}    System events

J94-01 Verify Account Menu Offers Test As
    [Documentation]    J94 Step 1 (Open Account menu > Test as...): the menu entry. It shows only to accounts with the
    ...                Tester role on a site with Test as on, so the test is skipped otherwise.
    [Tags]    J94    testing    test_as    role_guides    requires_login
    Go To    ${RG_APP}/today
    Open Account Menu
    # The menu animates open: wait for the entry rather than checking the instant it is clicked.
    ${shown}=    Wait For First Visible Element    ${RG_TEST_AS_MENU_ENTRY}    timeout=${SELENIUM_TIMEOUT}
    Press Keys    None    ESC
    Skip If    $shown is None    This account is not offered Test as (it needs the Tester role, and the site must have Test as on).

J94-02 Verify Test Sessions Page Loads
    [Documentation]    J94 Step 6 (Test sessions). Needs Test lead or System Support; skipped without it.
    ...                End session is not pressed.
    [Tags]    J94    testing    admin    role_guides    requires_login
    Open Guide Page    admin/testing/sessions    ${RG_TEST_SESSIONS_H1}    Test sessions

J94-03 Verify My Testing Loads
    [Documentation]    J94 Step 10 (My testing).
    [Tags]    J94    testing    role_guides    requires_login
    Open Guide Page    testing    ${RG_MY_TESTING_H1}    My testing

J94-04 Verify Lead Dashboard Loads
    [Documentation]    J94 Step 15 (Lead dashboard). Needs Test lead or System Support; skipped without it.
    ...                Start a round is not pressed.
    [Tags]    J94    testing    lead    role_guides    requires_login
    Open Guide Page    testing/lead    ${RG_LEAD_DASHBOARD_H1}    Lead dashboard

J94-05 Verify Test As Dispatcher Starts And Stops
    [Documentation]    J94 Steps 2-5 (Pick Dispatcher at a practice unit, Start, admin pages are closed, Stop): starts Test
    ...                as Dispatcher at the first practice unit the sheet offers (every position but General user needs
    ...                one, so no real records can change), checks the bar and that Admin answers "Not available while
    ...                you are using Test as", then stops. Nothing is edited while testing. Skipped without Test as.
    [Tags]    J94    testing    test_as    role_guides    requires_login
    [Teardown]    Run Keyword And Ignore Error    Stop Test As Position
    Go To    ${RG_APP}/today
    Open Account Menu
    ${shown}=    Wait For First Visible Element    ${RG_TEST_AS_MENU_ENTRY}    timeout=${SELENIUM_TIMEOUT}
    Press Keys    None    ESC
    Skip If    $shown is None    This account is not offered Test as (it needs the Tester role, and the site must have Test as on).
    Start Test As Position    Dispatcher    force=${True}
    Element Should Contain    ${RG_TEST_AS_BANNER}    Dispatcher
    Go To    ${RG_APP}/admin/system/health
    Wait Until Page Contains    Not available while you are using Test as    timeout=${SELENIUM_TIMEOUT}
    Stop Test As Position
    Element Should Not Be Visible    ${RG_TEST_AS_BANNER}
