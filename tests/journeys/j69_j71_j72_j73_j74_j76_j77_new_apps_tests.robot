*** Settings ***
Documentation     New Feature Apps & Consolidated MVCR1 Guides Test Suite
...               (Journeys J69, J71, J72, J73, J74, J76, J77, and MVCR1 J78–J95):
...               Verifies the 88-guide User Manuals index & MVCR1 pack, Future ops (J71),
...               ItemEyes CMR (J72), War Reserve planner (J73), Data home (J74),
...               Flight schedule / Flight Forge (J76), and GCSS-MC beside GLADM (J77).
Resource          ../../resources/common.resource
Resource          ../../resources/pages/login_page.resource
Resource          ../../resources/pages/navigation_page.resource
Resource          ../../resources/pages/new_apps_page.resource

Suite Setup       Open Authenticated New Apps Session
Suite Teardown    Close Test Browser
Test Setup        Close Site Announcement If Open

*** Keywords ***
Open Authenticated New Apps Session
    [Documentation]    Opens the browser, logs in once, and dismisses post-login popups.
    Open Test Browser
    Sign In To GLADM With Env Credentials
    Dismiss Post Login Popups If Present

*** Test Cases ***
J69 To J95: Verify User Manuals Index Lists 88 Guides And MVCR1 Pack
    [Documentation]    Verifies that /sgen-tcp/docs/index.html displays all 88 guides, the MVCR1 – TCPT / CLC2S
    ...                consolidated role pack (J78–J95), and the new feature guides (J69, J71–J77).
    [Tags]    J69    J78    J95    manuals    mvcr1    requires_login
    Verify Updated User Manuals Index With 88 Guides And MVCR1 Pack

J71: Verify Future Ops Planner App Loads
    [Documentation]    J71 Steps 1-5: Open Apps hub and navigate to Future ops (/protected/future-ops),
    ...                verifying the Future ops planner or site/role state renders cleanly.
    [Tags]    J71    future_ops    apps    requires_login
    Open Apps Hub And Verify App Tiles
    Open Future Ops App And Verify View Or Site Availability

J72: Verify ItemEyes CMR App And Role Gate
    [Documentation]    J72 Steps 1-5: Navigate to ItemEyes (/protected/itemeyes) and report whether the account gets the
    ...                Consolidated Memorandum Receipt (CMR) view, "ItemEyes needs its own role" (step 5) or "not available".
    ...                Pass -v ITEMEYES_EXPECTED:cmr_view (or needs_role, not_available) to require one.
    [Tags]    J72    itemeyes    cmr    requires_login
    Open ItemEyes App And Verify CMR Or Role Gate

J73: Verify War Reserve Planner Assessments View Or Site Gate
    [Documentation]    J73 Steps 1-4: Navigate to War Reserve (/protected/war-reserve) and verify either
    ...                the Assessments list and 8-step bar or the site availability notice renders.
    [Tags]    J73    war_reserve    assessments    requires_login
    Open War Reserve Planner And Verify Assessments Or Site Gate

J74: Verify Data Home Categories And Search
    [Documentation]    J74 Steps 1-3: Navigate to Admin › Data › Data home (/protected/admin/data) and
    ...                verify Data home categories and Find data search.
    [Tags]    J74    data_home    admin    requires_login
    Open Data Home And Verify Data Categories

J76: Verify Flight Schedule App Week Board Or Squadron Role Gate
    [Documentation]    J76 Steps 1-4: Navigate to Flight schedule (/protected/flight-schedule) and verify
    ...                either the Flight Forge Week board or the squadron role/site availability gate.
    [Tags]    J76    flight_schedule    flight_forge    requires_login
    Open Flight Schedule App And Verify Week Board Or Role Gate

J77: Verify GCSS-MC Unit Details And Service Requests Beside GLADM
    [Documentation]    J77 Steps 1-3 & J87: Navigate to Records › My unit › All units (/protected/units/directory),
    ...                open a unit, and verify unit details and GCSS-MC service requests panel or site notice.
    [Tags]    J77    J87    gcss    units    service_requests    requires_login
    Open Unit Directory And Verify GCSS Service Requests Section
