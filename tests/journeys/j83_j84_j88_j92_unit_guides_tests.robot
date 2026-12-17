*** Settings ***
Documentation     Role-based unit guides (J83, J84, J88, J92): truck master, supervisor, safety manager and System
...               Support paths through Personnel, Capacity, Missions, the Master log, Unit settings, Safety and Admin.
...               Read-only smoke checks: nothing is approved, reviewed, saved, imported or archived, and no fixture
...               records are used. Account disabling and locking (J92 Steps 28-46) is deliberately not tested.
...               Pages the account has no role for are skipped with the reason, not passed.
Resource          ../../resources/common.resource
Resource          ../../resources/pages/login_page.resource
Resource          ../../resources/pages/navigation_page.resource
Resource          ../../resources/pages/personnel_page.resource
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
J83-01 Verify Person Availability Tab Loads
    [Documentation]    J83 Steps 1-2 (Find the person, open the Availability tab): the first person in the live roster
    ...                shows the Availability tab and its Zulu-day note. Nothing is edited.
    [Tags]    J83    personnel    availability    role_guides    requires_login
    Navigate To Personnel List
    Open First Person From Personnel List
    Click Element    ${RG_PERSON_TAB_AVAILABILITY}
    Wait Until Element Is Visible    ${RG_PERSON_AVAILABILITY_NOTE}    timeout=${SELENIUM_TIMEOUT}

J83-02 Verify Drivers Five Day Outlook On Capacity
    [Documentation]    J83 Step 13 (Drivers for the next 5 days): Capacity's Availability view for drivers.
    [Tags]    J83    capacity    drivers    role_guides    requires_login
    Open Guide Page    capacity?view=availability&kind=drivers    ${RG_DRIVER_AVAILABILITY_HEADING}    Capacity driver availability

J83-03 Verify Personnel Availability List Driver Filters
    [Documentation]    J83 Step 20 (Personnel availability list): the list offers Licensed for and Fully available on every day.
    [Tags]    J83    availability    drivers    role_guides    requires_login
    Open Guide Page    availability/personnel/list    ${RG_PERSONNEL_AVAIL_LIST_H1}    Personnel availability list
    Page Should Contain Element    ${RG_LICENSED_FOR}
    Page Should Contain Element    ${RG_FULLY_AVAILABLE}

J83-04 Verify Expired Licenses Report Windows
    [Documentation]    J83 Step 25 (Scan the unit for expired and expiring licenses): the Look ahead windows, and
    ...                either the Vehicle licenses results or "Nothing for these filters", depending on the data.
    [Tags]    J83    reports    licenses    role_guides    requires_login
    Open Guide Page    reports/expired-licenses    ${RG_EXPIRED_LICENSES_H1}    Expired licenses
    Element Should Be Visible    ${RG_EXPIRED_ALREADY}
    Element Should Be Visible    ${RG_EXPIRED_90_DAYS}
    Wait Until Element Is Visible    ${RG_EXPIRED_RESULT}    timeout=${SELENIUM_TIMEOUT}

J84-01 Verify Missions List And Awaiting Approval Bin
    [Documentation]    J84 Step 1 (Approve the mission): the Missions list. Records whether the Awaiting approval bin shows
    ...                (bin names come from the server). Nothing is approved.
    [Tags]    J84    missions    supervisor    role_guides    requires_login
    Open Guide Page    missions    ${RG_MISSIONS_H1}    Missions
    Note If Visible    ${RG_MISSIONS_BIN_AWAITING}    Awaiting approval bin

J84-02 Verify Master Log Review Tab
    [Documentation]    J84 Step 5 (Review the master log days): the Review tab is selected and its Show filter offers
    ...                "Waiting for review". Mark reviewed is not used.
    [Tags]    J84    dispatch    master_log    supervisor    role_guides    requires_login
    Open Guide Page    dispatch/log?tab=review    ${RG_MASTER_LOG_H1}    Master log
    Element Should Be Visible    ${RG_MASTER_LOG_REVIEW_SELECTED}
    Page Should Contain Element    ${RG_REVIEW_SHOW_WAITING}

J84-03 Verify Capacity Headline And Tiles
    [Documentation]    J84 Steps 9-11 (Open Capacity, read the headline, read the tiles): the headline and the tile
    ...                labels. The numbers depend on the data and are not checked.
    [Tags]    J84    capacity    supervisor    role_guides    requires_login
    Open Guide Page    capacity    ${RG_CAPACITY_VIEWS}    Capacity
    Wait Until Element Is Visible    ${RG_CAPACITY_HEADLINE}    timeout=${SELENIUM_TIMEOUT}
    Wait Until Element Is Visible    ${RG_CAPACITY_TRUCKS_AVAILABLE}    timeout=${SELENIUM_TIMEOUT}
    Element Should Be Visible    ${RG_CAPACITY_DOWN_FOR_MAINT}
    Element Should Be Visible    ${RG_CAPACITY_NO_DRIVER}

J84-04 Verify Unit Settings Sections
    [Documentation]    J84 Steps 36 and 38 (Unit settings: Profile, Time zone and TMR policies; read only).
    [Tags]    J84    unit_settings    supervisor    role_guides    requires_login
    Open Guide Page    records/unit/settings    ${RG_UNIT_SETTINGS_H1}    Unit settings
    Element Should Be Visible    ${RG_UNIT_SETTINGS_PROFILE}
    Page Should Contain Element    ${RG_UNIT_TIME_ZONE_FORM}
    Page Should Contain Element    ${RG_UNIT_TMR_POLICIES}

J84-05 Verify Unit Users Loads
    [Documentation]    J84 Step 44 (Unit Users): the unit's sign-in accounts page.
    [Tags]    J84    unit_users    supervisor    role_guides    requires_login
    Open Guide Page    records/unit/users    ${RG_UNIT_USERS_H1}    Unit users

J88-01 Verify Mishaps List Loads
    [Documentation]    J88 Steps 1-2 (Open Mishaps, find a report): the Mishaps list and its introduction.
    ...                Needs a safety role; skipped without one. Nothing is exported or archived.
    [Tags]    J88    safety    mishaps    role_guides    requires_login
    Open Guide Page    safety/mishaps    ${RG_MISHAPS_H1}    Mishaps
    Element Should Be Visible    ${RG_MISHAPS_INTRO}

J88-02 Verify Citations Current And Archived Views
    [Documentation]    J88 Steps 14 and 18 (Open Citations, Archived; view only): the current list, then the archived one.
    ...                Needs a safety role; skipped without one.
    [Tags]    J88    safety    citations    role_guides    requires_login
    Open Guide Page    safety/citations    ${RG_CITATIONS_H1}    Citations
    Element Should Be Visible    ${RG_CITATIONS_WHICH}
    Open Guide Page    safety/citations?archived=true    ${RG_ARCHIVED_CITATIONS_H1}    Archived citations
    Element Should Be Visible    ${RG_CITATIONS_ARCHIVED_SELECTED}

J92-01 Verify Unit Structure Page
    [Documentation]    J92 Step 1 (Unit structure): the units above, Find a unit, and either the T/O&E views or
    ...                "No T/O&E for ... yet", depending on the data.
    [Tags]    J92    units    structure    role_guides    requires_login
    Open Guide Page    records/units    ${RG_UNITS_ABOVE_NAV}    Unit structure
    Page Should Contain Element    ${RG_FIND_A_UNIT}
    Wait Until Element Is Visible    ${RG_TOE_VIEWS_OR_NONE}    timeout=${SELENIUM_TIMEOUT}

J92-02 Verify All Units Tree
    [Documentation]    J92 Step 8 (All units as a list or a tree): the tree view with Open all.
    [Tags]    J92    units    directory    role_guides    requires_login
    Open Guide Page    units/directory?view=tree    ${RG_ALL_UNITS_H1}    All units
    Element Should Be Visible    ${RG_TREE_VIEW_CHECKED}
    Wait Until Element Is Visible    ${RG_OPEN_ALL_BUTTON}    timeout=${SELENIUM_TIMEOUT}

J92-03 Verify Import Personnel Page
    [Documentation]    J92 Steps 47-48 (Open Import; the template): the personnel import page. Nothing is uploaded.
    [Tags]    J92    records    import    role_guides    requires_login
    Open Guide Page    records/import?kind=personnel    ${RG_IMPORT_PERSONNEL_H1}    Import personnel
    Element Should Be Visible    ${RG_IMPORT_TEMPLATE_H2}

J92-04 Verify Admin Users Page
    [Documentation]    J92 Step 16 (Admin > Users). Needs System Support; skipped without it. No account is changed.
    [Tags]    J92    admin    users    role_guides    requires_login
    Open Guide Page    admin/users    ${RG_ADMIN_USERS_H1}    Admin users

J92-05 Verify Admin Units Page
    [Documentation]    J92 Step 7 (Admin > Units): the Units page with its Merge units tab. Needs System Support;
    ...                skipped without it. Nothing is merged.
    [Tags]    J92    admin    units    role_guides    requires_login
    Open Guide Page    admin/units    ${RG_ADMIN_UNITS_H1}    Admin units
    Element Should Be Visible    ${RG_MERGE_UNITS_TAB}

J92-06 Verify Feedback Triage Page
    [Documentation]    J92 Step 68 (Admin > People > Feedback). Needs a feedback triage role; skipped without it.
    [Tags]    J92    admin    feedback    role_guides    requires_login
    Open Guide Page    admin/feedback    ${RG_TRIAGE_FEEDBACK_H1}    Feedback triage
