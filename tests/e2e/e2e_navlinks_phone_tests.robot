*** Settings ***
Documentation     Walk links found in each app's phone menu sheet at 390 by 844.
...               Mock mode also checks the exact link total for the mock user's roles. Live mode checks only that no
...               link is broken, since the link set follows the live account's roles. The walk only opens the menu to
...               read its links and then goes to each href; it never presses a button on a page.
Resource          ../../resources/e2e_fixtures.resource
Test Tags         e2e    e2e_critical    e2e_navlinks    e2e_phone
Test Teardown     Close E2E Browser

*** Variables ***
${EXPECTED_MOCK_PHONE_LINKS}    117

*** Test Cases ***
Transport Links Render From The Phone Menu
    [Tags]    spec:navlinks-phone-transport
    Walk Phone Menu Area    transport

Records Links Render From The Phone Menu
    [Tags]    spec:navlinks-phone-records
    Walk Phone Menu Area    records

Supply And Reports Links Render From The Phone Menu
    [Tags]    spec:navlinks-phone-supply-reports
    Walk Phone Menu Area    supply-reports

Admin And Help Links Render From The Phone Menu
    [Tags]    spec:navlinks-phone-admin-help
    Walk Phone Menu Area    admin-help

System Support Can Open Each Admin Only Page From Phone Navigation
    [Documentation]    Mock mode adds System Support through gladm.mock.extraRoles; live mode relies on the live
    ...                account's own System Support role and skips when the Admin app is not in its switcher.
    [Tags]    spec:navlinks-phone-admin-help
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${base}=    Open Phone Navigation    ["SystemSupportPersonnel"]
        Verify Admin Only Phone Nav Links    ${base}
    ELSE
        ${base}=    Open Phone Navigation
        ${status}    ${message}=    Run Keyword And Ignore Error    Verify Admin Only Phone Nav Links    ${base}
        IF    $status == 'FAIL' and $message.startswith("Expected app 'admin' in switcher apps")
            Skip    The live account has no Admin app in its switcher, so the admin-only pages cannot be reached: ${message}
        ELSE IF    $status == 'FAIL'
            Fail    ${message}
        END
    END

*** Keywords ***
Open Phone Navigation
    [Arguments]    ${extra_roles}=${NONE}
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    extra_roles=${extra_roles}    fixed_map_tiles=${is_mock}
    Set Touch Viewport    390    844
    Goto E2E App    protected/today
    ${base}=    Get Active App Base URL
    RETURN    ${base}

Walk Phone Menu Area
    [Arguments]    ${area}
    ${is_mock}=    Is Mock Mode
    ${base}=    Open Phone Navigation
    IF    ${is_mock}
        Walk Phone Nav Area    ${area}    ${base}    expected_total=${EXPECTED_MOCK_PHONE_LINKS}
    ELSE
        ${status}    ${message}=    Run Keyword And Ignore Error    Walk Phone Nav Area    ${area}    ${base}    expected_total=0
        IF    $status == 'FAIL' and $message.startswith('No nav links found for area')
            Skip    The live account's roles show no phone menu links in the '${area}' area: ${message}
        ELSE IF    $status == 'FAIL'
            Fail    ${message}
        END
    END
