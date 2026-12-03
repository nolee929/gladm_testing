*** Settings ***
Documentation     Phase 1 Critical E2E Suite — Desktop Navigation Link Walks (All 4 Areas + Admin-Only Pages).
...               Ported from Playwright critical specs:
...               - navlinks-desktop-transport.spec.ts
...               - navlinks-desktop-records.spec.ts
...               - navlinks-desktop-supply-reports.spec.ts
...               - navlinks-desktop-admin-help.spec.ts
...               Visits every visible desktop rail & account-menu link in each area across every app in the switcher,
...               verifying no 404, no error boundary, no uncaught exception, and no non-legacy console errors.
Resource          ../../resources/e2e_fixtures.resource
Test Teardown     Close E2E Browser
Test Tags         e2e    e2e_critical    e2e_navlinks

*** Variables ***
${EXPECTED_MOCK_DESKTOP_LINKS}    116
${ADMIN_EXTRA_ROLES}              ["SystemSupportPersonnel"]

*** Test Cases ***
Desktop Navlinks Transport Area Renders Every Link Inside Shell Without Errors
    [Documentation]    Port of navlinks-desktop-transport.spec.ts: walks every transport-area link across all apps.
    [Tags]             spec:navlinks-desktop-transport
    Walk Area For Active Mode    transport

Desktop Navlinks Records Area Renders Every Link Inside Shell Without Errors
    [Documentation]    Port of navlinks-desktop-records.spec.ts: walks every records-area link across all apps.
    [Tags]             spec:navlinks-desktop-records
    Walk Area For Active Mode    records

Desktop Navlinks Supply And Reports Area Renders Every Link Inside Shell Without Errors
    [Documentation]    Port of navlinks-desktop-supply-reports.spec.ts: walks every supply-reports link across all apps.
    [Tags]             spec:navlinks-desktop-supply-reports
    Walk Area For Active Mode    supply-reports

Desktop Navlinks Admin And Help Area Renders Every Link Inside Shell Without Errors
    [Documentation]    Port of navlinks-desktop-admin-help.spec.ts: walks every admin-help link across all apps.
    [Tags]             spec:navlinks-desktop-admin-help
    Walk Area For Active Mode    admin-help

Desktop Navlinks Admin-Only Pages Render Cleanly For System Support Personnel
    [Documentation]    Port of navlinks-desktop-admin-help.spec.ts (checkAdminOnlyNavLinks):
    ...                As SystemSupportPersonnel in mock mode, verifies all 7 admin-only pages exist in the
    ...                Admin app navigation and render inside the shell with their expected H1 and no alerts.
    [Tags]             mock_only    spec:navlinks-desktop-admin-help
    Require Mock Mode
    Open E2E Desktop Browser    extra_roles=${ADMIN_EXTRA_ROLES}    fixed_map_tiles=${True}    navigate_to=protected/today
    ${app_base}=    Get Active App Base URL
    Verify Admin Only Desktop Nav Links    ${app_base}

*** Keywords ***
Walk Area For Active Mode
    [Documentation]    Opens desktop browser with map tiles stubbed (in mock mode) and walks all links in the named area.
    [Arguments]        ${area}
    ${is_mock}=        Is Mock Mode
    ${expected}=       Set Variable If    ${is_mock}    ${EXPECTED_MOCK_DESKTOP_LINKS}    0
    Open E2E Desktop Browser    fixed_map_tiles=${is_mock}    runtime_monitors=${True}    navigate_to=protected/today
    ${app_base}=       Get Active App Base URL
    ${summary}=        Walk Desktop Nav Area    ${area}    ${app_base}    expected_total=${expected}    use_cache=${True}
    Log                Walked ${summary}[visited] of ${summary}[in_area] links in '${area}' (total collected: ${summary}[total])
