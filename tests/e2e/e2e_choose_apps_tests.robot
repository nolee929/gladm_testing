*** Settings ***
Documentation     WP-17: gladm/ui e2e/choose-apps.spec.ts (Choose apps on the All apps page, owner 11 Dec 2026), at 1440,
...               768 and 390:
...               - System Support (the System admin role) presses Choose apps, sees every app with a switch (TCPT and
...                 Admin locked on), switches MEU/ARG off (asked first: who used it lately), the MEU/ARG tile goes and its
...                 pages say "MEU/ARG isn't on this site" with no Request access; switching it back on brings the tile back;
...               - a Unit supervisor sees no Choose apps button.
...               Mock: the spec's roles (gladm.mock.roles) and its "9 people used MEU/ARG ..., including Capt Reyes".
...               Local: demo.all (System admin) switches MEU/ARG off for the whole site and on again (PUT /system/apps/meu);
...               the teardown puts it back on if the test stopped half way. The confirm's numbers are the site's own, so
...               its wording is checked, not the mock's count. The Unit supervisor is demo.unitsupervisor. The suite is
...               tagged no_split (scripts/run_parallel.sh runs it whole, in one slot), at the owner's request.
...               Note for parallel runs: while MEU/ARG is off (some seconds per size), a MEU/ARG page another slot opens
...               says it isn't on this site.
...               Live: read-only. Switching an app off is a site-wide write, so that test is mock and local only; the Unit
...               supervisor test runs as the .env account and skips when it is System Support.
...               Not ported: the JOURNEY_SHOT pictures (screenshots only).
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_local_data.resource
Resource          ../../resources/e2e_supply_steps.resource
Resource          ../../resources/e2e_accounts_admin_steps.resource
Resource          ../../resources/e2e_reports_steps.resource
Test Teardown     Run Keywords    Put MEU Back On If Switched Off    AND    Close E2E Browser
Test Tags         e2e    e2e_choose_apps    wp-17    spec:choose-apps    no_split

*** Variables ***
${SSP_ROLES}      ["GENERALUSER", "SystemSupportPersonnel", "UNITSUPERVISOR"]
${S4_ROLES}       ["GENERALUSER", "UNITSUPERVISOR"]
${MEU_OFF_BY_TEST}    ${False}

*** Test Cases ***
System Support Switches MEU/ARG Off For The Site And Back On At 1440
    Check Switch MEU Off And On    1440    900

System Support Switches MEU/ARG Off For The Site And Back On At 768
    Check Switch MEU Off And On    768    1024

System Support Switches MEU/ARG Off For The Site And Back On At 390
    Check Switch MEU Off And On    390    844

A Unit Supervisor Sees No Choose Apps Button At 1440
    Check No Choose Apps Button    1440    900

A Unit Supervisor Sees No Choose Apps Button At 768
    Check No Choose Apps Button    768    1024

A Unit Supervisor Sees No Choose Apps Button At 390
    Check No Choose Apps Button    390    844

*** Keywords ***
Open Apps Page As
    [Arguments]    ${width}    ${height}    ${mock_roles}    ${local_user}=${NONE}
    ${phone}=    Evaluate    int($width) < 768
    ${is_mock}=    Is Mock Mode
    ${roles}=    Set Variable If    ${is_mock}    ${mock_roles}    ${NONE}
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${phone}    roles=${roles}
    ...    local_user=${local_user}
    Goto E2E App    protected/apps
    Wait For App Shell

Choose Apps Row
    [Arguments]    ${app}
    RETURN    css:[data-testid="choose-apps"] [data-slot=choose-app][data-app=${app}]

Check Switch MEU Off And On
    [Arguments]    ${width}    ${height}
    Require Mock Or Local    Switches MEU/ARG off for the whole site (PUT /system/apps/meu); the live site is read-only.
    ${is_mock}=    Is Mock Mode
    Open Apps Page As    ${width}    ${height}    ${SSP_ROLES}
    IF    not ${is_mock}    Make Sure MEU Is On For The Site
    Wait Until Element Is Visible    css:[data-slot=app-tile][data-app=meu]    timeout=30s
    ${open}=    Wait For Role Element    button    Choose apps    exact=${True}    timeout=30
    Click Element    ${open}
    ${sheet}=    Set Variable    css:[data-testid="choose-apps"]
    Verify Role Element Visible    heading    Choose apps for this site    exact=${True}    within=[data-testid="choose-apps"]
    IF    ${is_mock}
        Css Count Should Be    [data-testid="choose-apps"] [data-slot=choose-app]    12
    ELSE
        # The site's own list: every app of the registry, installed or not (12 on the mock's site).
        ${n}=    Get Element Count    css:[data-testid="choose-apps"] [data-slot=choose-app]
        Should Be True    ${n} >= 10    Choose apps lists only ${n} apps.
    END
    FOR    ${app}    IN    tcpt    admin
        ${row}=    Choose Apps Row    ${app}
        Element Attribute Value Should Be    ${row} [role=switch]    aria-disabled    true
    END
    Page And Main Should Not Scroll Sideways
    Axe Clean Page

    ${meu}=    Choose Apps Row    meu
    Click Element    ${meu} [role=switch]
    ${confirm}=    Wait For Role Element    alertdialog    /^Switch MEU\\/ARG off for everyone\\?/
    Element Should Contain    ${confirm}    Switch MEU/ARG off for everyone?
    IF    ${is_mock}
        Element Should Contain    ${confirm}    9 people used MEU/ARG in the last 30 days, including Capt Reyes
    ELSE
        ${words}=    Get Text    ${confirm}
        Should Match Regexp    ${words}    (1 person|\\d+ people) used MEU/ARG in the last \\d+ days
    END
    Click Role Element    button    Switch off    exact=${True}    within=${confirm}
    Set Test Variable    ${MEU_OFF_BY_TEST}    ${True}
    Wait Until Element Attribute Is    ${meu}    data-shown    false
    Element Should Contain    ${meu}    Off for everyone
    Press Keys    None    ESCAPE
    Wait Until Page Does Not Contain Element    css:[data-slot=app-tile][data-app=meu]    timeout=15s
    Wait Until Element Is Visible    css:[data-slot=app-tile][data-app=logc2]    timeout=15s

    # Its pages: not on this site (no roles named, no Request access).
    Goto E2E App    protected/naval
    Wait For App Shell
    Verify Role Element Visible    heading    MEU/ARG isn't on this site    level=1    exact=${True}    timeout=30
    Role Count Should Reach    link    Request access    0    exact=${True}

    # Back on: no question, the tile is back.
    Goto E2E App    protected/apps
    Wait For App Shell
    Click Role Element    button    Choose apps    exact=${True}    timeout=30
    # The sheet is pressed once it is open (on a phone it slides up from the bottom).
    Verify Role Element Visible    heading    Choose apps for this site    exact=${True}    within=[data-testid="choose-apps"]
    Settle Animations
    Click Element    ${meu} [role=switch]
    Wait Until Element Attribute Is    ${meu}    data-shown    true
    Role Count Should Reach    alertdialog    ${NONE}    0
    Set Test Variable    ${MEU_OFF_BY_TEST}    ${False}
    Press Keys    None    ESCAPE
    Wait Until Element Is Visible    css:[data-slot=app-tile][data-app=meu]    timeout=15s

Check No Choose Apps Button
    [Arguments]    ${width}    ${height}
    ${is_live}=    Is Live Mode
    Open Apps Page As    ${width}    ${height}    ${S4_ROLES}    local_user=demo.unitsupervisor
    IF    ${is_live}
        ${roles}=    Api Call    GET    /roles
        ${names}=    Evaluate    str($roles['body'])
        Skip If    'SystemSupportPersonnel' in $names    The live account is System Support, so it sees Choose apps.
    END
    Wait Until Element Is Visible    css:[data-slot=app-tile]    timeout=30s
    Role Count Should Reach    button    Choose apps    0    exact=${True}

Wait Until Element Attribute Is
    [Arguments]    ${locator}    ${name}    ${value}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Element Attribute Value Should Be    ${locator}    ${name}    ${value}

Make Sure MEU Is On For The Site
    [Documentation]    Local: a run that stopped half way may have left MEU/ARG off; switch it on first. Skips when this
    ...                site does not install MEU/ARG (it cannot be switched on then).
    ${apps}=    Api Call    GET    /system/apps
    Should Be Equal As Integers    ${apps}[status]    200    GET /system/apps answered ${apps}[status]: ${apps}[body]
    ${meu}=    Evaluate    next((a for a in $apps['body']['apps'] if a['app'] == 'meu'), None)
    Should Not Be Equal    ${meu}    ${None}    GET /system/apps has no MEU/ARG: ${apps}[body]
    Skip If    not $meu['installed']    This site does not install MEU/ARG, so it cannot be switched off and on.
    IF    not $meu['offered']
        ${on}=    Api Call    PUT    /system/apps/meu    ${{ {'offered': True} }}
        Should Be Equal As Integers    ${on}[status]    200    Could not switch MEU/ARG back on: ${on}[body]
        Reload Page
        Wait For App Shell
    END

Put MEU Back On If Switched Off
    [Documentation]    Teardown, local: MEU/ARG back on when the test switched it off and stopped before switching it on.
    IF    not ${MEU_OFF_BY_TEST}    RETURN
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${on}=    Api Call    PUT    /system/apps/meu    ${{ {'offered': True} }}
    IF    $on['status'] != 200    Log    Could not switch MEU/ARG back on (${on}[status]): switch it on in Choose apps.    WARN
