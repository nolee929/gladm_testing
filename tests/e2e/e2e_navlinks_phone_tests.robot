*** Settings ***
Documentation     Walk links found in each app's phone menu sheet at 390 by 844.
Resource          ../../resources/e2e_fixtures.resource
Test Tags         e2e    e2e_critical    e2e_navlinks    e2e_phone    mock_only
Test Setup        Require Mock Mode
Test Teardown     Close E2E Browser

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
    [Tags]    spec:navlinks-phone-admin-help
    ${base}=    Open Phone Navigation    ["SystemSupportPersonnel"]
    Verify Admin Only Phone Nav Links    ${base}

*** Keywords ***
Open Phone Navigation
    [Arguments]    ${extra_roles}=${NONE}
    Open E2E Desktop Browser    extra_roles=${extra_roles}    fixed_map_tiles=${True}
    Set Touch Viewport    390    844
    Goto E2E App    protected/today
    ${base}=    Get Active App Base URL
    RETURN    ${base}

Walk Phone Menu Area
    [Arguments]    ${area}
    ${base}=    Open Phone Navigation
    Walk Phone Nav Area    ${area}    ${base}    expected_total=117
