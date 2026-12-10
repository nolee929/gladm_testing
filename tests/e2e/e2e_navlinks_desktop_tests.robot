*** Settings ***
Documentation     Phase 1 Critical E2E Suite — Desktop Navigation Link Walks (All 4 Areas + Admin-Only Pages).
...               Ported from Playwright critical specs:
...               - navlinks-desktop-transport.spec.ts
...               - navlinks-desktop-records.spec.ts
...               - navlinks-desktop-supply-reports.spec.ts
...               - navlinks-desktop-admin-help.spec.ts
...               Visits every visible desktop rail & account-menu link in each area across every app in the switcher,
...               verifying no 404, no error boundary, no uncaught exception, and no non-legacy console errors.
...               Mock mode also checks the exact link total for the mock user's roles. Live mode checks only that no
...               link is broken, since the link set follows the live account's roles. The walk only opens menus to
...               read their links and then goes to each href; it never presses a button on a page.
Resource          ../../resources/e2e_fixtures.resource
Test Teardown     Close E2E Browser
Test Tags         e2e    e2e_critical    e2e_navlinks

*** Variables ***
${EXPECTED_MOCK_DESKTOP_LINKS}    121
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
    ...                As SystemSupportPersonnel, verifies all 7 admin-only pages exist in the Admin app navigation
    ...                and render inside the shell with their expected H1 and no alerts. Mock mode adds the role
    ...                through gladm.mock.extraRoles; live mode relies on the live account's own System Support
    ...                role and skips when the Admin app is not in its switcher.
    [Tags]             spec:navlinks-desktop-admin-help
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    extra_roles=${ADMIN_EXTRA_ROLES}    fixed_map_tiles=${True}    navigate_to=protected/today
        ${app_base}=    Get Active App Base URL
        Verify Admin Only Desktop Nav Links    ${app_base}
    ELSE
        Open E2E Desktop Browser    navigate_to=protected/today
        ${app_base}=    Get Active App Base URL
        Run Admin Only Check Or Skip    Verify Admin Only Desktop Nav Links    ${app_base}
    END

*** Keywords ***
Walk Area For Active Mode
    [Documentation]    Opens desktop browser with map tiles stubbed (in mock mode) and walks all links in the named area.
    ...                Mock mode checks the mock user's exact link total. Live mode skips an area that has no
    ...                links for the live account's roles, and otherwise only fails on broken links.
    [Arguments]        ${area}
    ${is_mock}=        Is Mock Mode
    ${expected}=       Set Variable If    ${is_mock}    ${EXPECTED_MOCK_DESKTOP_LINKS}    0
    Open E2E Desktop Browser    fixed_map_tiles=${is_mock}    runtime_monitors=${True}    navigate_to=protected/today
    ${app_base}=       Get Active App Base URL
    IF    not ${is_mock}
        ${links}=      Collect Desktop Nav Links    ${app_base}    use_cache=${True}
        ${in_area}=    Evaluate    list(filter(lambda link, a=$area: link['area'] == a, $links))
        ${total}=      Get Length    ${links}
        IF    not $in_area
            Skip    The live account's roles show no desktop nav links in the '${area}' area (${total} links in all).
        END
    END
    ${summary}=        Walk Desktop Nav Area    ${area}    ${app_base}    expected_total=${expected}    use_cache=${True}
    Log                Walked ${summary}[visited] of ${summary}[in_area] links in '${area}' (total collected: ${summary}[total])

Run Admin Only Check Or Skip
    [Documentation]    Live mode: runs an admin-only nav check, skipping when the live account has no Admin app.
    [Arguments]        ${check}    ${app_base}
    ${status}    ${message}=    Run Keyword And Ignore Error    ${check}    ${app_base}
    IF    $status == 'FAIL' and $message.startswith("Expected app 'admin' in switcher apps")
        Skip    The live account has no Admin app in its switcher, so the admin-only pages cannot be reached: ${message}
    ELSE IF    $status == 'FAIL'
        Fail    ${message}
    END
