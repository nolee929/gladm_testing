*** Settings ***
Documentation     Role-based transport guides (J79, J80, J82, J85, J86): requester, convoy, dispatcher and manager paths
...               through Requests, Missions, Dispatch, Capacity and Reports. Read-only smoke checks: each test opens
...               the pages a guide walks through and checks what the guide says is there. Nothing is submitted, saved,
...               approved or dispatched, and no fixture records are used. Steps that change data are left out.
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
J79-01 Verify Requests List Opens On TMR Tab
    [Documentation]    J79 Steps 1-4 (Open Requests, the bins): the Requests list on the TMR type shows its search
    ...                and the Inbox and All bins.
    [Tags]    J79    requests    tmr    role_guides    requires_login
    Open Guide Page    requests?type=TMR    ${RG_REQUESTS_H1}    Requests
    Type Should Be Selected    TMR
    Search Form Should Be Visible    TMR
    Element Should Be Visible    ${RG_BIN_INBOX}
    Element Should Be Visible    ${RG_BIN_ALL}

J79-02 Verify Made By Me View Loads
    [Documentation]    J79 Step 40 (Can't find a TMR you sent? Made by me): the Made by me view is selected.
    [Tags]    J79    requests    tmr    role_guides    requires_login
    Open Guide Page    requests?bin=mine    ${RG_REQUESTS_H1}    Requests
    Wait Until Element Is Visible    ${RG_BIN_MADE_BY_ME_SELECTED}    timeout=${SELENIUM_TIMEOUT}

J79-03 Verify New TMR Wizard Opens On What Step
    [Documentation]    J79 Steps 12-13 (Start a new TMR, fill in the form one step at a time): the wizard opens on its
    ...                What step with the Steps bar. Nothing is entered or saved; the test leaves the page untouched.
    [Tags]    J79    requests    tmr    wizard    role_guides    requires_login
    Open Guide Page    requests/new?type=TMR    ${RG_NEW_REQUEST_H1}    New TMR
    Element Should Be Visible    ${RG_WIZARD_STEPS_NAV}
    Element Text Should Be    ${RG_WIZARD_HEADING}    What

J79-04 Verify Request Board Loads
    [Documentation]    J79 Step 43 (The Request board): the board shows its List link and the 30 days window.
    [Tags]    J79    requests    board    role_guides    requires_login
    Open Guide Page    requests/board    ${RG_REQUEST_BOARD_H1}    Request board
    Element Should Be Visible    ${RG_BOARD_LIST_LINK}
    Element Should Be Visible    ${RG_BOARD_WINDOW_30_DAYS}

J80-01 Verify GTR Tab Shows Include GTOs And Review Link
    [Documentation]    J80 Step 1 (Start a new GTR): the GTR type shows the Include GTOs switch and the open GTR review link.
    [Tags]    J80    requests    gtr    role_guides    requires_login
    Open Guide Page    requests?type=GTR    ${RG_REQUESTS_H1}    Requests
    Type Should Be Selected    GTR
    Element Should Be Visible    ${RG_INCLUDE_GTOS_SWITCH}
    Element Should Be Visible    ${RG_OPEN_GTR_REVIEW_LINK}

J80-02 Verify New GTR Wizard Shows Convoy And Route Steps
    [Documentation]    J80 Steps 1-5: the GTR wizard opens on What, and its Steps bar includes Convoy and Route.
    ...                Nothing is entered or saved.
    [Tags]    J80    requests    gtr    wizard    role_guides    requires_login
    Open Guide Page    requests/new?type=GTR    ${RG_NEW_REQUEST_H1}    New GTR
    Element Text Should Be    ${RG_WIZARD_HEADING}    What
    Element Should Be Visible    ${RG_WIZARD_STEP_CONVOY}
    Element Should Be Visible    ${RG_WIZARD_STEP_ROUTE}

J80-03 Verify GTR Tracker Loads
    [Documentation]    J80 Step 11 (GTR tracker): the tracker shows Refresh and either its GTR list or "No GTRs here".
    [Tags]    J80    requests    gtr    tracker    role_guides    requires_login
    Open Guide Page    requests/tracker    ${RG_GTR_TRACKER_H1}    GTR tracker
    Element Should Be Visible    ${RG_GTR_TRACKER_REFRESH}
    Wait Until Element Is Visible    ${RG_GTR_TRACKER_LIST_OR_EMPTY}    timeout=${SELENIUM_TIMEOUT}

J80-04 Verify GTR Notices Load
    [Documentation]    J80 Step 12 (GTR notices): the notices page shows its search. Post a notice is not used.
    [Tags]    J80    gtr    notices    role_guides    requires_login
    Open Guide Page    gtr/notices    ${RG_GTR_NOTICES_H1}    GTR notices
    Element Should Be Visible    ${RG_GTR_NOTICES_SEARCH}

J82-01 Verify TMR Inbox And Supporting Bins
    [Documentation]    J82 Step 1 (Find new requests in the Inbox): the TMR list shows the Inbox and Supporting bins.
    [Tags]    J82    requests    tmr    dispatcher    role_guides    requires_login
    Open Guide Page    requests?type=TMR    ${RG_REQUESTS_H1}    Requests
    Element Should Be Visible    ${RG_BIN_INBOX}
    Element Should Be Visible    ${RG_BIN_SUPPORTING}

J82-02 Verify Missions Inbox Loads
    [Documentation]    J82 Steps 23-24 (Open Missions on the Inbox): the Inbox explains that it counts reviewed TMRs
    ...                waiting for a mission.
    [Tags]    J82    missions    dispatcher    role_guides    requires_login
    Open Guide Page    missions?bin=1    ${RG_MISSIONS_H1}    Missions
    Wait Until Element Is Visible    ${RG_MISSIONS_INBOX_NOTE}    timeout=${SELENIUM_TIMEOUT}

J82-03 Verify Daily Master Log Loads
    [Documentation]    J82 Steps 45-46 (Where dispatch and review live): the Daily Master Log shows its Log date.
    ...                Dispatch a mission is not used.
    [Tags]    J82    dispatch    dispatcher    role_guides    requires_login
    Open Guide Page    dispatch    ${RG_DAILY_MASTER_LOG_H1}    Daily Master Log
    Element Should Be Visible    ${RG_DISPATCH_DAY_INPUT}

J82-04 Verify Missions On The Road View
    [Documentation]    J82 Step 68 (Missions on the road): the Status filter reads "On the road (moving)".
    [Tags]    J82    missions    dispatcher    role_guides    requires_login
    Open Guide Page    missions?road=true    ${RG_MISSIONS_H1}    Missions
    List Selection Should Be    ${RG_MISSION_STATUS_SELECT}    On the road (moving)

J85-01 Verify LSR Inbox Loads
    [Documentation]    J85 Step 1 (Find it in the Inbox): the LSR list shows its search and Inbox. Records whether
    ...                "Waiting for my review" shows (unit supervisors only).
    [Tags]    J85    requests    lsr    role_guides    requires_login
    Open Guide Page    requests?type=LSR    ${RG_REQUESTS_H1}    Requests
    Type Should Be Selected    LSR
    Search Form Should Be Visible    LSR
    Element Should Be Visible    ${RG_BIN_INBOX}
    Note If Visible    ${RG_BIN_WAITING_FOR_MY_REVIEW}    Waiting for my review bin

J85-02 Verify LSR Search By Item
    [Documentation]    J85 Step 1 (search by item and class): typing an item in the LSR search puts it in the address.
    ...                Filtering only; the results depend on the site's data.
    [Tags]    J85    requests    lsr    search    role_guides    requires_login
    Open Guide Page    requests?type=LSR    ${RG_REQUESTS_H1}    Requests
    Input Text    ${RG_LSR_SEARCH_INPUT}    Water
    Wait Until Location Contains    q=Water    timeout=${SELENIUM_TIMEOUT}

J86-01 Verify GTR Review Queue Stages
    [Documentation]    J86 Steps 1-3: GTR review shows its Review stage choice. Nothing is approved.
    [Tags]    J86    requests    gtr    review    manager    role_guides    requires_login
    Open Guide Page    requests/review    ${RG_GTR_REVIEW_H1}    GTR review
    Element Should Be Visible    ${RG_REVIEW_STAGES}

J86-02 Verify GTR And GTO List With Include GTOs On
    [Documentation]    J86 Steps 4 and 6: type=GTR-GTO lists GTRs and GTOs together, with Include GTOs on and its note.
    [Tags]    J86    requests    gtr    manager    role_guides    requires_login
    Open Guide Page    requests?type=GTR-GTO    ${RG_REQUESTS_H1}    Requests
    Type Should Be Selected    GTR
    Element Should Be Visible    ${RG_INCLUDE_GTOS_ON}
    Element Should Be Visible    ${RG_INCLUDE_GTOS_NOTE}

J86-03 Verify Capacity Board Views
    [Documentation]    J86 Steps 12 and 19-20: the Capacity board shows its views. Sliders and Balance are not used.
    [Tags]    J86    capacity    manager    role_guides    requires_login
    Open Guide Page    capacity    ${RG_CAPACITY_VIEWS}    Capacity
    Element Should Be Visible    ${RG_CAPACITY_SCOPE_BAR}

J86-04 Verify Report Library And Data Summary
    [Documentation]    J86 Steps 22-23 and 42: the Report library introduces itself, and Data summary opens.
    [Tags]    J86    reports    manager    role_guides    requires_login
    Open Guide Page    reports    ${RG_REPORT_LIBRARY_H1}    Report library
    Element Should Be Visible    ${RG_REPORT_LIBRARY_INTRO}
    Open Guide Page    reports/data-summary    ${RG_DATA_SUMMARY_H1}    Data summary
