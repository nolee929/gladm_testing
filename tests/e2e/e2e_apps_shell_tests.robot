*** Settings ***
Documentation     Phase 1 Critical E2E Suite — Apps, Shell, Start Here, Home Areas, Theme, 404, Page Titles, A11y & First-Hour Tour (Desktop 1440x900).
...               Ported from Playwright critical specs:
...               - apps.spec.ts
...               - apps-way-back.spec.ts
...               - shell.spec.ts
...               - start-here.spec.ts
...               - home-areas.spec.ts
...               - theme.spec.ts
...               - notfound.spec.ts
...               - page-titles.spec.ts
...               - a11y.spec.ts
...               - first-hour-tour.spec.ts
Resource          ../../resources/e2e_fixtures.resource
Test Teardown     Close E2E Browser
Test Tags         e2e    e2e_critical    e2e_shell

*** Variables ***
${DISPATCHER_ROLES}       ["GENERALUSER", "DISPATCHER"]
${ADMIN_STAFF_ROLES}      ["GENERALUSER", "UNITSUPERVISOR", "SystemSupportPersonnel", "MEFG4MANAGER"]
${LIVE_ROLES_FIXED}        the live account's roles are fixed (they include System Support, which opens every app).
${REASON_ONE_APP_DISPATCHER}    Needs the mock's seeded one-app dispatcher roles (gladm.mock.roles) and the refusals they get; ${LIVE_ROLES_FIXED}
${REASON_DISPATCHER_JOB}    Needs the mock's dispatcher job and roles (gladm.today.job.mock.user, gladm.mock.roles) for its exact Start here tiles; ${LIVE_ROLES_FIXED}
${REASON_S4_HOME}         Needs the mock's S-4 supervisor roles for All areas as the default Home view, the staff tile set with Coming tiles and the mock's waiting counts; ${LIVE_ROLES_FIXED}
${REASON_EVENT_MANAGER}    Needs the mock's seeded Event Manager-only roles (gladm.mock.roles) to check which apps they open; ${LIVE_ROLES_FIXED}
${REASON_WRITES_USR}      Submits a utilities support request (a server write); live runs are read-only.
${START_HERE_TIP}         Start here shows your most-used tasks. Change it with Choose what's here.

*** Test Cases ***
# ==============================================================================
# shell.spec.ts (Dual-mode + mock-specific role assertions)
# ==============================================================================
Shell Loads Today With One Banner One Main Landmark And GLADM Brand
    [Documentation]    Port of shell.spec.ts (desktop): verifies Today route, visible GLADM brand,
    ...                and exactly one banner + one main landmark.
    [Tags]             spec:shell
    Open E2E Desktop Browser    navigate_to=protected/today
    Wait For Url Pattern    /sgen-tcp/protected/today
    Verify Element Contains Text    header, [role="banner"]    GLADM
    ${banners}=    Count Role Elements    banner
    ${mains}=      Count Role Elements    main
    Should Be Equal As Integers    ${banners}    1
    Should Be Equal As Integers    ${mains}    1

Shell Root Lands On Apps Page For Multi-App User And Old Home Redirects To Notices
    [Documentation]    Port of shell.spec.ts: app root opens /protected/apps for multi-app mock user,
    ...                and /protected/home forwards to /protected/notifications/unit.
    ...                Live: the root lands on Your apps (two apps or more) or Today (one app), whichever the account has.
    [Tags]             spec:shell
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    navigate_to=${EMPTY}
    IF    ${is_mock}
        Wait For Url Pattern    /protected/apps$
    ELSE
        ${landed}=    Wait For Url Pattern    /protected/(apps|today)([?#]|$)
        ${switchers}=    Get Element Count    css:header [data-slot="app-switcher"]
        IF    ${switchers} > 0
            Should Match Regexp    ${landed}    /protected/apps([?#]|$)    A multi-app account should land on Your apps
        END
    END
    Goto E2E App    protected/home
    Wait For Url Pattern    /protected/notifications/unit$

Shell Skip Link Moves Focus To Main
    [Documentation]    Port of shell.spec.ts: focusing Skip to main content and pressing Enter focuses main.
    [Tags]             spec:shell
    Open E2E Desktop Browser    navigate_to=protected/today
    ${skip}=    Wait For Role Element    link    Skip to main content    include_hidden=${True}
    Execute Javascript    arguments[0].focus();    ARGUMENTS    ${skip}
    Verify Role Element Visible    link    Skip to main content
    Press Key Combo    Enter
    Verify Role Element Focused    main
    Wait For Url Pattern    /protected/today

Shell Desktop Rail Shows Mock Sections And Admin App Splits Admin Groups
    [Documentation]    Port of shell.spec.ts (feedback #926): desktop rail lists expected TCPT sections,
    ...                and Admin app exposes Home + People with Feedback & Admin home links.
    ...                Live: the rail is non-empty and led by Home; in the Admin app (skipped when the account can't open it)
    ...                Home is current, and in the classic menu Home's flyout links Admin home.
    [Tags]             spec:shell
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    navigate_to=protected/today
    IF    ${is_mock}
        Verify Mock Rail Sections And Admin App
    ELSE
        Verify Live Rail Sections And Admin App
    END

Shell Desktop Rail Flyout Opens Expands Group Navigates And Closes
    [Documentation]    Port of shell.spec.ts: in classic nav, clicking Personnel opens flyout with collapsed groups,
    ...                expanding a group and clicking its first link navigates and closes the flyout;
    ...                in simplified nav, clicking Personnel opens its section tabs and navigating a tab keeps Personnel active.
    [Tags]             spec:shell
    Open E2E Desktop Browser    navigate_to=protected/today
    ${simplified}=    Is Simplified Navigation
    IF    ${simplified}
        Click Role Element    button    Personnel    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
        Wait Until Element Is Visible    css:[data-slot="section-tabs"]    timeout=10s
        ${href}=    Get Role Element Attribute    link    Licenses    href    within=[data-slot="section-tabs"]
        Should Not Be Empty    ${href}
        Click Role Element    link    Licenses    within=[data-slot="section-tabs"]
        Wait For Url Pattern    ${href}$
        ${current}=    Get Role Element Attribute    button    Personnel    aria-current    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
        Should Be Equal    ${current}    true
    ELSE
        Open Desktop Rail Flyout    Personnel
        ${expanded_count}=    Execute Javascript
        ...    return document.querySelectorAll('[data-slot="nav-flyout"] button[aria-expanded="true"]').length;
        Should Be Equal As Integers    ${expanded_count}    0
        Execute Javascript    document.querySelector('[data-slot="nav-flyout"] button[aria-expanded]').click();
        Sleep    0.2s
        ${href}=    Get Role Element Attribute    link    ${NONE}    href    within=[data-slot="nav-flyout"]
        Should Not Be Empty    ${href}
        Click Role Element    link    ${NONE}    within=[data-slot="nav-flyout"]
        Wait Until Element Is Not Visible    css:[data-slot="nav-flyout"]    timeout=10s
        ${url}=    Get Location
        Should End With    ${url}    ${href}
        ${current}=    Get Role Element Attribute    button    Personnel    aria-current    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
        Should Be Equal    ${current}    true
    END

Shell Desktop Rail Keyboard Opens Flyout And Escape Returns Focus
    [Documentation]    Port of shell.spec.ts: ArrowDown + Enter on rail opens Requests flyout (classic)
    ...                with Escape returning focus, or navigates directly to Requests section tabs (simplified).
    [Tags]             spec:shell
    Open E2E Desktop Browser    navigate_to=protected/today
    ${simplified}=    Is Simplified Navigation
    ${home_btn}=    Wait For Role Element    button    Home    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
    Execute Javascript    arguments[0].focus();    ARGUMENTS    ${home_btn}
    Press Key Combo    ArrowDown
    Verify Role Element Focused    button    Requests    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
    Press Key Combo    Enter
    IF    ${simplified}
        Wait For Url Pattern    /protected/requests
        Wait Until Element Is Visible    css:[data-slot="section-tabs"]    timeout=10s
        ${current}=    Get Role Element Attribute    button    Requests    aria-current    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
        Should Be Equal    ${current}    true
    ELSE
        Wait Until Element Is Visible    css:[data-slot="nav-flyout"]    timeout=10s
        Press Key Combo    Escape
        Wait Until Element Is Not Visible    css:[data-slot="nav-flyout"]    timeout=10s
        Verify Role Element Focused    button    Requests    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
    END

Shell Pinning Sidebar Persists Across Reload And Keeps Spacing Between Two-Line Items
    [Documentation]    Port of shell.spec.ts (including feedback #269): in classic nav, pinning sidebar persists
    ...                after reload, follows section switches, and keeps >= 8px vertical gap between nav rows;
    ...                in simplified nav, verifies rail stays unpinned and section tabs follow section switches cleanly across reload.
    [Tags]             spec:shell
    Open E2E Desktop Browser    navigate_to=protected/today
    ${simplified}=    Is Simplified Navigation
    IF    ${simplified}
        ${pinned}=    Get Element Attribute    css:nav[aria-label="Main"]    data-pinned
        Should Be Equal    ${pinned}    false
        Click Role Element    button    Equipment    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
        Wait Until Element Is Visible    css:[data-slot="section-tabs"]    timeout=10s
        Verify Role Element Visible    link    Equipment    within=[data-slot="section-tabs"]
        Reload Page
        Wait For App Shell
        Wait Until Element Is Visible    css:[data-slot="section-tabs"]    timeout=10s
        ${current}=    Get Role Element Attribute    button    Equipment    aria-current    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
        Should Be Equal    ${current}    true
        Verify No Horizontal Overflow
    ELSE
        Open Desktop Rail Flyout    Transport
        Click Role Element    button    Keep the menu open as a sidebar    within=[data-slot="nav-flyout"]
        ${pinned}=    Get Element Attribute    css:nav[aria-label="Main"]    data-pinned
        Should Be Equal    ${pinned}    true
        Verify Role Element Visible    region    Distribution & transportation    within=nav[aria-label="Main"]

        Reload Page
        Wait For App Shell
        ${pinned_after}=    Get Element Attribute    css:nav[aria-label="Main"]    data-pinned
        Should Be Equal    ${pinned_after}    true
        Verify Role Element Visible    region    Home    within=nav[aria-label="Main"]
        Click Role Element    button    Equipment    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
        Verify Role Element Visible    region    Equipment & maintenance    within=nav[aria-label="Main"]
        Expand All Flyout Groups    nav[aria-label="Main"] [role="region"]

        ${gap_check}=    Execute Javascript
        ...    const panel = document.querySelector('nav[aria-label="Main"] [role="region"]');
        ...    const rows = Array.from(panel.querySelectorAll('[data-nav-row]')).filter((r) => r.offsetParent !== null).map((row) => {
        ...      const range = document.createRange();
        ...      range.selectNodeContents(row);
        ...      const rect = range.getBoundingClientRect();
        ...      return { label: row.textContent || '', top: rect.top, bottom: rect.bottom };
        ...    });
        ...    const bad = [];
        ...    for (let i = 1; i < rows.length; i++) {
        ...      const gap = rows[i].top - rows[i - 1].bottom;
        ...      if (gap < 8) bad.push(rows[i-1].label + ' / ' + rows[i].label + ': ' + gap.toFixed(1) + 'px');
        ...    }
        ...    return { count: rows.length, bad };
        Should Be True    ${gap_check}[count] > 0
        Should Be Empty    ${gap_check}[bad]
    END

Shell Deep Link Opens Inside Shell And Account Menu Opens Help Link Focusing Main
    [Documentation]    Port of shell.spec.ts: deep link /protected/dispatch/trip-tickets renders without 404,
    ...                and Account menu exposes theme choices + Contact information link that moves focus to main.
    [Tags]             spec:shell
    Open E2E Desktop Browser    navigate_to=protected/dispatch/trip-tickets
    Wait For Url Pattern    /protected/dispatch/trip-tickets$
    Verify Element Does Not Contain Text    main    ${NOT_FOUND_TEXT}

    Goto E2E App    protected/today
    Open Account Menu
    ${theme_choices}=    Get Role Elements Text    menuitemradio    within=[role="menu"]
    @{expected_themes}=    Create List    System    Light    Dark
    Should Be Equal    ${theme_choices}    ${expected_themes}
    Verify Role Element Visible    menuitem    Contact information    within=[role="menu"]
    Click Role Element    menuitem    Contact information    within=[role="menu"]
    Verify Role Element Hidden    menu
    Verify Role Element Focused    main

# ==============================================================================
# theme.spec.ts (Dual-mode)
# ==============================================================================
Theme Switches Light To Dark And Persists After Reload
    [Documentation]    Port of theme.spec.ts: switches light -> dark on /protected/help/policies,
    ...                verifies data-theme, darker computed background, and localStorage persistence after reload.
    [Tags]             spec:theme
    Open E2E Desktop Browser    theme=light    navigate_to=protected/help/policies
    Verify Role Element Visible    heading    Notices and policies    level=1    timeout=30
    ${theme_before}=    Get Element Attribute    css:html    data-theme
    Should Be Equal    ${theme_before}    light
    ${bg_before}=    Get Effective Background    main > *
    ${l_before}=     Color Lightness    ${bg_before}

    Pick Theme From Account Menu    Dark
    ${theme_after}=    Get Element Attribute    css:html    data-theme
    Should Be Equal    ${theme_after}    dark
    Sleep    0.2s
    ${bg_after}=    Get Effective Background    main > *
    ${l_after}=     Color Lightness    ${bg_after}
    Should Be True    ${l_after} < ${l_before}    Expected dark background (${bg_after}) darker than light (${bg_before})

    Reload Page
    Wait For App Shell
    ${theme_reload}=    Get Element Attribute    css:html    data-theme
    Should Be Equal    ${theme_reload}    dark
    ${stored}=    Get LocalStorage Item    ${THEME_STORAGE_KEY}
    Should Be Equal    ${stored}    dark

Theme Switches Dark To Light And Persists After Reload
    [Documentation]    Port of theme.spec.ts: switches dark -> light on /protected/help/policies,
    ...                verifies data-theme, lighter computed background, and localStorage persistence after reload.
    [Tags]             spec:theme
    Open E2E Desktop Browser    theme=dark    navigate_to=protected/help/policies
    Verify Role Element Visible    heading    Notices and policies    level=1    timeout=30
    ${theme_before}=    Get Element Attribute    css:html    data-theme
    Should Be Equal    ${theme_before}    dark
    ${bg_before}=    Get Effective Background    main > *
    ${l_before}=     Color Lightness    ${bg_before}

    Pick Theme From Account Menu    Light
    ${theme_after}=    Get Element Attribute    css:html    data-theme
    Should Be Equal    ${theme_after}    light
    Sleep    0.2s
    ${bg_after}=    Get Effective Background    main > *
    ${l_after}=     Color Lightness    ${bg_after}
    Should Be True    ${l_after} > ${l_before}    Expected light background (${bg_after}) lighter than dark (${bg_before})

    Reload Page
    Wait For App Shell
    ${theme_reload}=    Get Element Attribute    css:html    data-theme
    Should Be Equal    ${theme_reload}    light
    ${stored}=    Get LocalStorage Item    ${THEME_STORAGE_KEY}
    Should Be Equal    ${stored}    light

# ==============================================================================
# notfound.spec.ts (Dual-mode)
# ==============================================================================
NotFound Page Displays 404 Heading Go Home Link And Search Trigger
    [Documentation]    Port of notfound.spec.ts: unknown protected route shows 404 heading and path,
    ...                Search button opens command palette, and Go home returns to Today with focus + route announcer.
    [Tags]             spec:notfound
    Open E2E Desktop Browser    navigate_to=protected/does-not-exist
    Verify Role Element Visible    heading    ${NOT_FOUND_TEXT}    level=1    within=main
    Verify Element Contains Text    main    /protected/does-not-exist

    Click Role Element    button    Search    within=main
    Verify Role Element Visible    dialog    Search
    Press Key Combo    Escape
    Verify Role Element Hidden    dialog    Search

    Click Role Element    link    Go home    within=main
    Wait For Url Pattern    /protected/today$
    Verify Element Does Not Contain Text    main    ${NOT_FOUND_TEXT}
    Verify Role Element Focused    main
    Verify Element Contains Text    [data-slot="route-announcer"]    \\S    is_regex=${True}
    ${announcer}=    Execute Javascript    return (document.querySelector('[data-slot="route-announcer"]')?.textContent || '').trim();
    Should Not Be Empty    ${announcer}
    Should Not Contain    ${announcer}    ${NOT_FOUND_TEXT}

# ==============================================================================
# page-titles.spec.ts (Dual-mode)
# ==============================================================================
Sampled Pages Render Exactly One H1 With Expected Page Title
    [Documentation]    Port of page-titles.spec.ts: verifies each sampled page has exactly one <h1>
    ...                matching its expected page title inside main#main-content.
    [Tags]             spec:page-titles
    Open E2E Desktop Browser    navigate_to=protected/today
    Verify Single H1 On Route    protected/units/settings    Unit settings
    Verify Single H1 On Route    protected/watchlog/view     24-hour watch log
    Verify Single H1 On Route    protected/today             /\\S/
    Verify Single H1 On Route    protected/logstat           LOGSTAT
    Verify Single H1 On Route    protected/fuel              Bulk fuel
    Verify Single H1 On Route    protected/feedback/mine     My feedback
    Verify Single H1 On Route    protected/missions          Missions
    Verify Single H1 On Route    protected/personnel         Personnel

# ==============================================================================
# a11y.spec.ts (Dual-mode, Desktop Light + Dark)
# ==============================================================================
Accessibility Desktop Frame Palette Account Menu Flyout And Pinned Sidebar In Light Theme
    [Documentation]    Port of a11y.spec.ts (light theme, desktop): audits frame on Today, 404 page,
    ...                command palette with results, account menu, and rail flyout + pinned sidebar (classic)
    ...                or section tabs + dropdown menu (simplified).
    [Tags]             spec:a11y
    Open E2E Desktop Browser    theme=light    navigate_to=protected/today
    ${simplified}=    Is Simplified Navigation
    Run Accessibility Audit    exclude_selector=main#main-content > *    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa
    Verify WCAG Target Sizes    min_px=24    exclude_main=${True}

    Open Command Palette With Button
    Fill Role Element    combobox    ${NONE}    tr    within=[role="dialog"]
    Verify Role Element Visible    option    within=[role="dialog"]
    Run Accessibility Audit    exclude_selector=main#main-content > *    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa
    Press Key Combo    Escape

    Open Account Menu
    Run Accessibility Audit    exclude_selector=main#main-content > *    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa
    Press Key Combo    Escape

    IF    ${simplified}
        Click Role Element    button    Requests    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
        Wait Until Element Is Visible    css:[data-slot="section-tabs"]    timeout=10s
        Run Accessibility Audit    exclude_selector=main#main-content > *    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa
        Click Role Element    button    Equipment    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
        Wait Until Element Is Visible    css:[data-slot="section-tabs"]    timeout=10s
        Click Role Element    button    Catalog    exact=${True}    within=[data-slot="section-tabs"]
        Verify Role Element Visible    menu
        Run Accessibility Audit    include_selector=[role="menu"]    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa
        Press Key Combo    Escape
    ELSE
        Open Desktop Rail Flyout    Requests
        Run Accessibility Audit    exclude_selector=main#main-content > *    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa
        Click Role Element    button    Keep the menu open as a sidebar    within=[data-slot="nav-flyout"]
        Run Accessibility Audit    exclude_selector=main#main-content > *    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa
    END

    Goto E2E App    protected/does-not-exist
    Run Accessibility Audit    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa

Accessibility Desktop Frame Palette Account Menu Flyout And Pinned Sidebar In Dark Theme
    [Documentation]    Port of a11y.spec.ts (dark theme, desktop): audits frame on Today, 404 page,
    ...                command palette with results, account menu, and rail flyout (classic) or section tabs (simplified).
    [Tags]             spec:a11y
    Open E2E Desktop Browser    theme=dark    navigate_to=protected/today
    ${simplified}=    Is Simplified Navigation
    Run Accessibility Audit    exclude_selector=main#main-content > *    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa
    Verify WCAG Target Sizes    min_px=24    exclude_main=${True}

    Open Command Palette With Button
    Fill Role Element    combobox    ${NONE}    tr    within=[role="dialog"]
    Verify Role Element Visible    option    within=[role="dialog"]
    Run Accessibility Audit    exclude_selector=main#main-content > *    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa
    Press Key Combo    Escape

    Open Account Menu
    Run Accessibility Audit    exclude_selector=main#main-content > *    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa
    Press Key Combo    Escape

    IF    ${simplified}
        Click Role Element    button    Requests    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
        Wait Until Element Is Visible    css:[data-slot="section-tabs"]    timeout=10s
        Run Accessibility Audit    exclude_selector=main#main-content > *    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa
    ELSE
        Open Desktop Rail Flyout    Requests
        Run Accessibility Audit    exclude_selector=main#main-content > *    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa
    END

    Goto E2E App    protected/does-not-exist
    Run Accessibility Audit    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,wcag22a,wcag22aa

# ==============================================================================
# apps.spec.ts & apps-way-back.spec.ts (Mock-only: role permutations)
# ==============================================================================
TCPT-Only Dispatcher Sees Only TCPT Across Menu Search Home And Refuses Other Apps
    [Documentation]    Port of apps.spec.ts (desktop 1440): a TCPT-only dispatcher lands on Today
    ...                with no app switcher, no Supply/Admin rail items, scoped search & notifications,
    ...                and receives Access Denied for MEU/ARG (/protected/naval) + one-line notice on /protected/apps.
    [Tags]             mock_only    spec:apps
    Require Mock Mode    ${REASON_ONE_APP_DISPATCHER}
    Open E2E Desktop Browser    roles=${DISPATCHER_ROLES}    navigate_to=${EMPTY}
    Wait For Url Pattern    /protected/today
    Page Should Not Contain Element    css:[data-slot="app-switcher"]

    # Rail excludes Supply and Admin
    ${forbidden_rail}=    Execute Javascript
    ...    return Array.from(document.querySelectorAll('nav[aria-label="Main"] [data-slot="rail"] button[data-section]'))
    ...      .map((b) => b.innerText.trim()).filter((t) => /\\b(Supply|Admin)\\b/.test(t));
    Should Be Empty    ${forbidden_rail}

    # Search scoped to TCPT (no Search all apps; Watch log & TMR available)
    Open Command Palette With Button
    FOR    ${term}    IN    offload    logstat    utilities
        Fill Role Element    combobox    ${NONE}    ${term}    within=[role="dialog"]
        ${all_apps_opt}=    Count Role Elements    option    /Search all apps/    within=[role="dialog"]
        Should Be Equal As Integers    ${all_apps_opt}    0
    END
    Fill Role Element    combobox    ${NONE}    tmr    within=[role="dialog"]
    Verify Role Element Visible    option    /Start a TMR/    within=[role="dialog"]
    Press Key Combo    Escape

    # Home areas shows TCPT live tiles only
    Goto E2E App    protected/today?view=areas
    Wait Until Element Is Visible    css:[data-slot="area-tile"]    timeout=15s
    Page Should Not Contain Element    css:[data-slot="area-tile"][data-status="coming"]
    Page Should Not Contain Element    css:[data-slot="area-tile"][data-status="planned"]
    Verify No Horizontal Overflow
    Run Accessibility Audit

    # Visiting /protected/apps redirects to Today with one-line notice
    Goto E2E App    protected/apps
    Wait For Url Pattern    /protected/today
    Verify Element Contains Text    [data-slot="no-apps-notice"]    Your role uses Today as its home, so Apps isn't shown.
    Click Role Element    button    Dismiss    within=[data-slot="no-apps-notice"]
    Wait Until Page Does Not Contain Element    css:[data-slot="no-apps-notice"]    timeout=10s

    # Visiting another app's page is refused
    Goto E2E App    protected/naval
    Verify Role Element Visible    heading    /is not available to you/    level=1
    Verify Element Contains Text    main    This page is in MEU/ARG

Multi-App User Reaches Your Apps From TCPT Via All Four Ways Back
    [Documentation]    Port of apps-way-back.spec.ts (desktop 1440): multi-app user returns to /protected/apps via
    ...                (1) app switcher -> All apps, (2) rail All apps, (3) Home ← All apps link, and (4) GLADM mark.
    ...                Live: skipped when the account has one app or can't open TCPT.
    [Tags]             spec:apps-way-back
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    roles=${ADMIN_STAFF_ROLES}    navigate_to=protected/apps/tcpt
    IF    not ${is_mock}
        Skip Unless Multi App
        Skip If Access Denied    TCPT
    END
    Wait For Url Pattern    /protected/today
    IF    ${is_mock}
        Wait Until Element Is Visible    css:[data-slot="sample-data-chip"]    timeout=15s
    END
    Verify No Horizontal Overflow

    # 1. App switcher -> All apps
    Click Element    css:[data-slot="app-switcher"]
    Click Role Element    menuitem    All apps    exact=${True}    within=[role="menu"]
    Wait For Url Pattern    /protected/apps$
    Verify Role Element Visible    heading    Your apps    level=1

    # 2. Rail All apps
    Goto E2E App    protected/apps/tcpt
    Click Element    css:[data-slot="rail-all-apps"]
    Wait For Url Pattern    /protected/apps$
    Verify Role Element Visible    heading    Your apps    level=1

    # 3. Home "← All apps" link
    Goto E2E App    protected/apps/tcpt
    Click Element    css:[data-slot="home-all-apps"]
    Wait For Url Pattern    /protected/apps$
    Verify Role Element Visible    heading    Your apps    level=1

    # 4. GLADM product mark
    Goto E2E App    protected/apps/tcpt
    Click Element    css:[data-slot="product-home"]
    Wait For Url Pattern    /protected/apps$
    Verify Role Element Visible    heading    Your apps    level=1

# ==============================================================================
# start-here.spec.ts (Mock-only: dispatcher job + pinned preferences)
# ==============================================================================
Start Here Leads Dispatcher Menu And Choose Whats Here Pins Page Across Reload
    [Documentation]    Port of start-here.spec.ts (desktop 1440): verifies dispatcher Start here tiles & Home flyout,
    ...                one-click navigation to Dispatch, dismissing tip, and pinning Motor pool via Choose what's here.
    [Tags]             mock_only    spec:start-here
    Require Mock Mode    ${REASON_DISPATCHER_JOB}
    Open E2E Desktop Browser    today_job=dispatcher    navigate_to=protected/today
    Verify Role Element Visible    link    Dispatch a mission    within=main
    Verify No Horizontal Overflow

    Open Desktop Rail Flyout    Home
    Verify Role Element Visible    heading    Start here    within=[data-slot="start-here"]
    Verify Element Contains Text    [data-slot="start-here"]    ${START_HERE_TIP}
    Click Role Element    button    Dismiss tip    within=[data-slot="nav-flyout"]
    Verify Element Does Not Contain Text    [data-slot="nav-flyout"]    ${START_HERE_TIP}

    Click Role Element    button    Choose what's here    within=[data-slot="nav-flyout"]
    Verify Role Element Visible    dialog    Choose what's here
    Fill Role Element    searchbox    Find a page    motor pool    within=[role="dialog"]
    Click Role Element    checkbox    /^Motor pool/    within=[role="dialog"]
    Click Role Element    button    Done    within=[role="dialog"]

    Reload Page
    Wait For App Shell
    Open Desktop Rail Flyout    Home
    Verify Role Element Visible    link    Motor pool    within=[data-slot="start-here"]
    Verify Element Does Not Contain Text    [data-slot="start-here"]    ${START_HERE_TIP}

# ==============================================================================
# home-areas.spec.ts (Mock-only: S-4 default All areas & LogC2 areas)
# ==============================================================================
Home Areas S4 Opens All Areas Pins Tile And Inspects LogC2 Coming Tile
    [Documentation]    Port of home-areas.spec.ts (desktop 1440): S-4 lands on All areas with TCPT tiles only,
    ...                pins & unpins Maintenance and motor pool across reload, and views LogC2 Coming tile.
    [Tags]             mock_only    spec:home-areas
    Require Mock Mode    ${REASON_S4_HOME}
    Open E2E Desktop Browser    home_view=${NONE}    navigate_to=protected/today
    Verify Role Element Visible    tab    All areas    selected=${True}
    Verify Element Contains Text    [data-slot="areas-summary"]    waiting on you
    Page Should Not Contain Element    css:[data-slot="area-tile"][data-status="coming"]
    Verify No Horizontal Overflow
    Run Accessibility Audit

    # Pin and unpin Maintenance and motor pool
    Click Role Element    button    Pin Maintenance and motor pool    within=[data-tile="maintenance"]
    ${pinned_region}=    Wait For Role Element    region    Pinned
    Verify Role Element Visible    link    /Maintenance and motor pool/    within=${pinned_region}
    Reload Page
    Wait For App Shell
    ${pinned_region}=    Wait For Role Element    region    Pinned
    Verify Role Element Visible    link    /Maintenance and motor pool/    within=${pinned_region}
    Click Role Element    button    Pin Maintenance and motor pool    within=[data-tile="maintenance"]

    # LogC2 Home shows live + coming + planned tiles
    Goto E2E App    protected/apps/logc2
    Verify Element Contains Text    [data-slot="app-home-title"]    LogC2
    Click Role Element    link    ${NONE}    within=[data-tile="battle"]
    Wait For Url Pattern    /protected/areas/battle$
    Verify Role Element Visible    heading    Battle management    level=1
    Verify Element Contains Text    [data-slot="area-status"]    Coming
    Verify Role Element Visible    button    Tell us what you need
    Run Accessibility Audit

# ==============================================================================
# first-hour-tour.spec.ts (Mock-only: first-sign-in tour state)
# ==============================================================================
First-Hour Tour Offer Starts General Tour Walks All 7 Stops And Persists Across Reload
    [Documentation]    Port of first-hour-tour.spec.ts (desktop 1440): one-time offer appears on first sign-in,
    ...                walks all 7 general stops with ring & beside placement, and Esc ends resumed tour.
    ...                Live: the account's offer was answered long ago (and is suppressed), so the general tour
    ...                (?job=requester) starts from the Account menu; tour state is browser-only (localStorage).
    [Tags]             spec:first-hour-tour
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    first_hour_tour_offered=${False}    navigate_to=protected/today
        Verify Role Element Visible    dialog    New to GLADM?
        Click Role Element    button    Take the tour    within=[role="dialog"]
        Verify Role Element Hidden    dialog    New to GLADM?
    ELSE
        Open E2E Desktop Browser    navigate_to=protected/today?job=requester
        Start Tour From Account Menu
    END

    @{stops}=    Create List    sign-in    today    menu    requests    new-tmr    search    help
    FOR    ${index}    ${stop_id}    IN ENUMERATE    @{stops}
        Wait Until Element Is Visible    css:[data-slot="tour-card"][data-tour-step="${stop_id}"]    timeout=15s
        IF    ${is_mock}
            ${ringed}=    Set Variable    ${True}
            Wait Until Element Is Visible    css:[data-slot="tour-ring"]    timeout=15s
        ELSE
            # Live: a stop whose control the account's roles hide shows its card without a ring.
            ${ringed}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="tour-ring"]    timeout=10s
        END
        IF    ${ringed}
            # The card is placed once its stop's control is on screen (a stop that opens a page draws it a moment later).
            Wait Until Keyword Succeeds    5s    250ms
            ...    Element Attribute Value Should Be    css:[data-slot="tour-card"]    data-placement    beside
        END
        Verify No Horizontal Overflow
        IF    ${index} < 6
            Click Role Element    button    Next    within=[data-slot="tour-card"]
        ELSE
            Click Role Element    button    Finish    within=[data-slot="tour-card"]
        END
    END
    Wait Until Element Is Not Visible    css:[data-slot="tour-card"]    timeout=10s
    ${saved}=    Get First Hour Tour State
    Should Contain    ${saved}    "status":"finished"

    IF    not ${is_mock}
        # The tour ended on Requests: back on the general (requester) brief before restarting.
        Goto E2E App    protected/today?job=requester
    END
    # Restart from Account menu, advance, reload (resumes), then Escape ends it
    Open Account Menu
    Click Role Element    menuitem    Take the 5-minute tour    within=[role="menu"]
    Wait Until Element Is Visible    css:[data-slot="tour-card"][data-tour-step="sign-in"]    timeout=15s
    Click Role Element    button    Next    within=[data-slot="tour-card"]
    Click Role Element    button    Next    within=[data-slot="tour-card"]
    Wait Until Element Is Visible    css:[data-slot="tour-card"][data-tour-step="menu"]    timeout=15s
    Reload Page
    Wait For App Shell
    Wait Until Element Is Visible    css:[data-slot="tour-card"][data-tour-step="menu"]    timeout=15s
    Press Key Combo    Escape
    Wait Until Element Is Not Visible    css:[data-slot="tour-card"]    timeout=10s

Top Bar Buttons Fit At 360 Logc2 Orders
    [Tags]    spec:apps
    Top Bar Buttons Fit The Phone    360    protected/logc2/orders

Top Bar Buttons Fit At 360 Naval
    [Tags]    spec:apps
    Top Bar Buttons Fit The Phone    360    protected/naval

Top Bar Buttons Fit At 360 Requests
    [Tags]    spec:apps
    Top Bar Buttons Fit The Phone    360    protected/requests

Top Bar Buttons Fit At 360 Watchlog View
    [Tags]    spec:apps
    Top Bar Buttons Fit The Phone    360    protected/watchlog/view

Top Bar Buttons Fit At 390 Logc2 Orders
    [Tags]    spec:apps
    Top Bar Buttons Fit The Phone    390    protected/logc2/orders

Top Bar Buttons Fit At 390 Naval
    [Tags]    spec:apps
    Top Bar Buttons Fit The Phone    390    protected/naval

Top Bar Buttons Fit At 390 Requests
    [Tags]    spec:apps
    Top Bar Buttons Fit The Phone    390    protected/requests

Top Bar Buttons Fit At 390 Watchlog View
    [Tags]    spec:apps
    Top Bar Buttons Fit The Phone    390    protected/watchlog/view

Single App Brand Returns Home At 1440x900
    [Tags]    spec:apps-way-back
    Single App Brand Returns Home    1440    900

Single App Brand Returns Home At 390x844
    [Tags]    spec:apps-way-back
    Single App Brand Returns Home    390    844

Single App Brand Returns Home At 768x1024
    [Tags]    spec:apps-way-back
    Single App Brand Returns Home    768    1024

All Four Links Return To The App Launcher At 390x844
    [Tags]    spec:apps-way-back
    All Four Links Return To The App Launcher    390    844

All Four Links Return To The App Launcher At 768x1024
    [Tags]    spec:apps-way-back
    All Four Links Return To The App Launcher    768    1024

Single App Redirect Explains Today And Remembers Dismissal At 390x844
    [Tags]    spec:apps
    Single App Redirect Explains Today And Remembers Dismissal    390    844

App Subtitles Describe Supply And Fit The Screen At 1440x900
    [Tags]    spec:apps
    App Subtitles Describe Supply And Fit The Screen    1440    900

App Subtitles Describe Supply And Fit The Screen At 390x844
    [Tags]    spec:apps
    App Subtitles Describe Supply And Fit The Screen    390    844

Supply Home Summary Fits The Screen At 1440x900
    [Tags]    spec:apps
    Supply Home Summary Fits The Screen    1440    900

Supply Home Summary Fits The Screen At 390x844
    [Tags]    spec:apps
    Supply Home Summary Fits The Screen    390    844

Find Orders With App Search At 1440x900
    [Tags]    spec:apps
    Find Orders With App Search    1440    900

Find Orders With App Search At 390x844
    [Tags]    spec:apps
    Find Orders With App Search    390    844

Open Orders From The LogC2 Home Tile At 1440x900
    [Tags]    spec:apps
    Open Orders From The LogC2 Home Tile    1440    900

Open Orders From The LogC2 Home Tile At 390x844
    [Tags]    spec:apps
    Open Orders From The LogC2 Home Tile    390    844

Event Manager Opens Exercises From LogC2 At 1440x900
    [Tags]    mock_only    spec:apps
    Require Mock Mode    ${REASON_EVENT_MANAGER}
    Event Manager Opens Exercises From LogC2    1440    900

Event Manager Opens Exercises From LogC2 At 390x844
    [Tags]    mock_only    spec:apps
    Require Mock Mode    ${REASON_EVENT_MANAGER}
    Event Manager Opens Exercises From LogC2    390    844

Supervisor Switches Between MEU And TCPT At 1440x900
    [Tags]    spec:apps
    Supervisor Switches Between MEU And TCPT    1440    900

Supervisor Switches Between MEU And TCPT At 390x844
    [Tags]    spec:apps
    Supervisor Switches Between MEU And TCPT    390    844

Cross App Deep Link And Search Select The Owning App At 1440x900
    [Tags]    spec:apps
    Cross App Deep Link And Search Select The Owning App    1440    900

Cross App Deep Link And Search Select The Owning App At 390x844
    [Tags]    spec:apps
    Cross App Deep Link And Search Select The Owning App    390    844

Requester Creates And Opens A Utilities Request At 1440x900
    [Tags]    mock_only    spec:apps
    Require Mock Mode    ${REASON_WRITES_USR}
    Requester Creates And Opens A Utilities Request    1440    900

Requester Creates And Opens A Utilities Request At 390x844
    [Tags]    mock_only    spec:apps
    Require Mock Mode    ${REASON_WRITES_USR}
    Requester Creates And Opens A Utilities Request    390    844

Dispatcher Can Open Shared TCPT Tasks At 1440x900
    [Tags]    mock_only    spec:apps
    Require Mock Mode    ${REASON_ONE_APP_DISPATCHER}
    Dispatcher Can Open Shared TCPT Tasks    1440    900

Dispatcher Can Open Shared TCPT Tasks At 390x844
    [Tags]    mock_only    spec:apps
    Require Mock Mode    ${REASON_ONE_APP_DISPATCHER}
    Dispatcher Can Open Shared TCPT Tasks    390    844

Single App Dispatcher Sees Only TCPT Destinations At 390x844
    [Tags]    mock_only    spec:apps
    Require Mock Mode    ${REASON_ONE_APP_DISPATCHER}
    Single App Dispatcher Sees Only TCPT Destinations    390    844

Select A Unit From Partial Name Suggestions At 1440x900
    [Tags]    spec:home-areas
    Select A Unit From Partial Name Suggestions    1440    900

Select A Unit From Partial Name Suggestions At 390x844
    [Tags]    spec:home-areas
    Select A Unit From Partial Name Suggestions    390    844

Driver Sees Four Live Areas At 1440x900
    [Tags]    spec:home-areas
    Driver Sees Four Live Areas    1440    900

Driver Sees Four Live Areas At 390x844
    [Tags]    spec:home-areas
    Driver Sees Four Live Areas    390    844

Phone Tile Picker Persists Pin And Unpin
    [Documentation]    On a phone, Choose your tiles pins a tile and unpins it, each kept across a reload (localStorage only).
    ...                Live: pins the first tile the account can still pin (skipped when none can be) instead of the mock's
    ...                Maintenance and motor pool, without the mock's "4 of 8" count.
    [Tags]    spec:home-areas
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    width=390    height=844    navigate_to=protected/today?view=areas
    IF    ${is_mock}
        FOR    ${action}    IN    pin    unpin
            ${pinned}=    Wait For Role Element    region    Pinned
            Click Role Element    button    Choose your tiles    within=${pinned}
            ${dialog}=    Wait For Role Element    dialog    Choose your tiles
            Click Role Element    checkbox    /^Maintenance and motor pool/    within=${dialog}
            IF    $action == 'pin'
                Verify Element Contains Text    [role="dialog"] [role="status"]    4 of 8 pinned.
            END
            Click Role Element    button    Done    within=${dialog}
            Reload Page
            Wait For App Shell
            ${pinned}=    Wait For Role Element    region    Pinned
            IF    $action == 'pin'
                Verify Role Element Visible    link    /Maintenance and motor pool/    within=${pinned}
            ELSE
                Verify Role Element Hidden    link    /Maintenance and motor pool/    within=${pinned}
            END
        END
    ELSE
        Live Tile Picker Pins And Unpins
    END
    Click Role Element    tab    Today
    Wait Until Element Is Visible    css:[data-slot="today-headline"]
    Goto E2E App    protected/today
    Verify Role Element Visible    tab    Today    selected=${True}

Phone Supervisor Home Separates TCPT And LogC2 Areas
    [Tags]    mock_only    spec:home-areas
    Require Mock Mode    ${REASON_S4_HOME}
    Open E2E Desktop Browser    width=390    height=844    home_view=${NONE}    navigate_to=protected/today
    Verify Role Element Visible    tab    All areas    selected=${True}
    Check Area Titles    Pinned    Requests    Transportation    Readiness
    Check Area Titles    Logistics    Dispatch and Master Log    Route planner    Maintenance and motor pool    Utilities support
    ${headings}=    Get Role Elements Text    heading    level=2
    ${expected}=    Create List    Pinned    Logistics    Forces and training    Records and tools
    Should Be Equal    ${headings}    ${expected}
    FOR    ${tile}    IN    orders    task-org    teep    naval    supply    watch    utilities    testing
        Page Should Not Contain Element    css:[data-tile="${tile}"]
    END
    Page Should Not Contain Element    css:[data-slot="area-tile"][data-status="coming"], [data-slot="areas-legend"]
    Verify Element Contains Text    [data-tile="requests"] [data-slot="area-line"]    ^1 waiting for your review · [0-9]+ more$    is_regex=${True}
    Verify Element Contains Text    [data-slot="areas-summary"]    waiting on you
    Verify No Horizontal Overflow
    Run Accessibility Audit
    Goto E2E App    protected/apps/logc2
    Verify Element Contains Text    [data-slot="app-home-title"]    LogC2
    Verify Role Element Hidden    tablist    Home view
    Check Area Titles    Command and control    Orders    Unit alerts    Task organization    Battle management    LogC2 Factory TEEP    Operation planning
    Element Attribute Value Should Be    css:[data-tile="orders"]    data-status    live
    Element Attribute Value Should Be    css:[data-tile="task-org"]    data-status    live
    Element Attribute Value Should Be    css:[data-tile="battle"]    data-status    coming
    Element Attribute Value Should Be    css:[data-tile="teep"]    data-status    planned
    Page Should Not Contain Element    css:[data-tile="requests"]
    Click Role Element    link    within=[data-tile="battle"]
    Wait For Url Pattern    /protected/areas/battle$
    Verify Role Element Visible    heading    Battle management    level=1
    Verify Element Contains Text    [data-slot="area-status"]    Coming
    Verify Role Element Visible    button    Tell us what you need
    Click Role Element    link    Back to all areas
    Verify Role Element Visible    region    Command and control

Dispatcher Starts From Home Tiles And More Menu At 390x844
    [Tags]    mock_only    spec:start-here
    Require Mock Mode    ${REASON_DISPATCHER_JOB}
    Dispatcher Starts From Home Tiles And More Menu    390    844

Dispatcher Starts From Home Tiles And More Menu At 768x1024
    [Tags]    mock_only    spec:start-here
    Require Mock Mode    ${REASON_DISPATCHER_JOB}
    Dispatcher Starts From Home Tiles And More Menu    768    1024

Driver Restarts The Tour From Account Menu
    [Documentation]    The Driver brief's tour restarts from the Account menu. Live: no first-sign-in offer to decline.
    [Tags]    spec:driver-brief
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    first_hour_tour_offered=${False}    navigate_to=protected/today?job=driver
        Click Role Element    button    No thanks    within=[role="dialog"]
    ELSE
        Open E2E Desktop Browser    navigate_to=protected/today?job=driver
    END
    Open Account Menu
    Click Role Element    menuitem    Take the 5-minute tour
    Verify Role Element Visible    dialog    You're signed in
    Verify Element Contains Text    [data-slot="tour-card"]    1 of 7
    Click Role Element    button    Next    within=[data-slot="tour-card"]
    Verify Role Element Visible    dialog    My next trip

Driver Tour Fits Portrait Phone
    [Tags]    spec:driver-brief
    Start And Walk Job Tour    driver    driver    []    390    844    ${True}

Driver Tour Fits Landscape Phone
    [Tags]    spec:driver-brief
    Start And Walk Job Tour    driver    driver    []    844    390    ${True}

Dispatcher Job Tour Covers All Seven Stops
    [Tags]    spec:first-hour-tour
    Start And Walk Job Tour    dispatcher    dispatcher    []    1440    900    ${False}

Watch Job Tour Covers All Seven Stops
    [Tags]    spec:first-hour-tour
    Start And Walk Job Tour    watch    coc    ["WATCHOFFICER"]    1440    900    ${False}

*** Keywords ***
Verify Mock Rail Sections And Admin App
    [Documentation]    Mock: the seeded user's exact TCPT rail, then the Admin app's Home + People rail and links.
    ${rail_labels}=    Execute Javascript
    ...    return Array.from(document.querySelectorAll('nav[aria-label="Main"] [data-slot="rail"] button[data-section]')).map((b) => b.innerText.trim());
    Should Be Equal    ${rail_labels}    ${MOCK_USER_SECTIONS_SHORT}

    Goto E2E App    protected/apps/admin
    ${admin_rail}=    Execute Javascript
    ...    return Array.from(document.querySelectorAll('nav[aria-label="Main"] [data-slot="rail"] button[data-section]')).map((b) => b.innerText.trim());
    @{expected_admin}=    Create List    Home    People
    Should Be Equal    ${admin_rail}    ${expected_admin}
    ${home_current}=    Get Role Element Attribute    button    Home    aria-current    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
    Should Be Equal    ${home_current}    true

    Open Desktop Rail Flyout    People
    Verify Role Element Visible    link    /^Feedback/    within=[data-slot="nav-flyout"]
    Press Key Combo    Escape
    Open Desktop Rail Flyout    Home
    ${admin_href}=    Get Role Element Attribute    link    Admin home    href    within=[data-slot="nav-flyout"]
    Should Match Regexp    ${admin_href}    /protected/admin$
    Press Key Combo    Escape

Verify Live Rail Sections And Admin App
    [Documentation]    Live: the rail is non-empty and led by Home; the Admin app (skipped when refused) has Home current,
    ...                and in the classic menu Home's flyout links Admin home.
    ${rail_labels}=    Execute Javascript
    ...    return Array.from(document.querySelectorAll('nav[aria-label="Main"] [data-slot="rail"] button[data-section]')).map((b) => b.innerText.trim());
    Should Not Be Empty    ${rail_labels}
    Should Be Equal    ${rail_labels}[0]    Home
    Goto E2E App    protected/apps/admin
    Skip If Access Denied    the Admin app
    ${admin_rail}=    Execute Javascript
    ...    return Array.from(document.querySelectorAll('nav[aria-label="Main"] [data-slot="rail"] button[data-section]')).map((b) => b.innerText.trim());
    Should Not Be Empty    ${admin_rail}
    Should Be Equal    ${admin_rail}[0]    Home
    Verify Element Contains Text    header [data-slot="app-switcher"]    Admin
    ${home_current}=    Get Role Element Attribute    button    Home    aria-current    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
    Should Be Equal    ${home_current}    true
    ${simplified}=    Is Simplified Navigation
    IF    not ${simplified}
        Open Desktop Rail Flyout    Home
        ${admin_href}=    Get Role Element Attribute    link    Admin home    href    within=[data-slot="nav-flyout"]
        Should Match Regexp    ${admin_href}    /protected/admin$
        Press Key Combo    Escape
    END

Verify Single H1 On Route
    [Documentation]    Navigates to path and verifies exactly one <h1> exists on the page matching expected title.
    [Arguments]        ${path}    ${expected_title}
    Goto E2E App       ${path}
    Verify Role Element Visible    heading    ${expected_title}    level=1    within=main#main-content    timeout=20
    ${h1_count}=    Execute Javascript    return document.querySelectorAll('h1').length;
    Should Be Equal As Integers    ${h1_count}    1    Expected exactly one <h1> on /${path}, found ${h1_count}

Button Should Fit The Width
    [Arguments]    ${button}
    ${box}=    Execute Javascript    const r=arguments[0].getBoundingClientRect(); return {left: r.left, right: r.right, width: r.width, inner: innerWidth};    ARGUMENTS    ${button}
    Should Be True    $box['width'] > 0 and $box['left'] >= 0 and $box['right'] <= $box['inner']    The button is off screen: ${box}

Top Bar Buttons Fit The Phone
    [Arguments]    ${width}    ${route}
    [Documentation]    The top bar's buttons stay on screen at a phone width. Live: the app switcher is checked only when
    ...                the account has two apps or more; a refused route still has the same top bar.
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    roles=${ADMIN_STAFF_ROLES}    width=${width}    height=800    navigate_to=${route}
    ${header}=    Wait For Role Element    banner
    @{buttons}=    Create List
    IF    ${is_mock}
        ${switch}=    Get WebElement    css:header [data-slot="app-switcher"]
        Append To List    ${buttons}    ${switch}
    ELSE
        ${switches}=    Get WebElements    css:header [data-slot="app-switcher"]
        IF    $switches
            Append To List    ${buttons}    ${switches}[0]
        END
    END
    ${search}=    Wait For Role Element    button    Search and create    within=${header}
    ${account}=    Wait For Role Element    button    /^Account menu/    within=${header}
    Append To List    ${buttons}    ${search}    ${account}
    # The browser signs in wide and is then sized down: the top bar is measured once it has laid out at ${width}.
    FOR    ${button}    IN    @{buttons}
        Element Should Be Visible    ${button}
        Wait Until Keyword Succeeds    5s    250ms    Button Should Fit The Width    ${button}
    END
    Verify No Horizontal Overflow

Single App Brand Returns Home
    [Arguments]    ${width}    ${height}
    [Documentation]    A one-app user's GLADM mark returns to Today, with no way to All apps. Local: signs in as the one-app
    ...                demo.dispatcher. Live: skipped when the account has two apps or more (the System Support account has every app).
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    roles=${DISPATCHER_ROLES}    width=${width}    height=${height}    local_user=${LOCAL_ONE_APP_USER}    navigate_to=protected/requests
    IF    ${is_mock}
        Wait Until Element Is Visible    css:[data-slot="sample-data-chip"]
    ELSE
        Skip If Multi App
    END
    Page Should Not Contain Element    css:[data-slot="app-switcher"], [data-slot="rail-all-apps"]
    Verify Role Element Hidden    link    All apps
    IF    int($width) < 1024
        Open More Navigation Sheet
        Verify Role Element Hidden    link    All apps    within=[data-slot="nav-sheet"]
        Press Key Combo    Escape
    END
    Click Element    css:[data-slot="product-home"]
    Wait For Url Pattern    /protected/today
    Page Should Not Contain Element    css:[data-slot="home-all-apps"]
    Verify Role Element Hidden    link    All apps
    Verify No Horizontal Overflow

All Four Links Return To The App Launcher
    [Arguments]    ${width}    ${height}
    [Documentation]    The four ways back to Your apps from TCPT. Live: skipped when the account has one app or can't open TCPT.
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    roles=${ADMIN_STAFF_ROLES}    width=${width}    height=${height}    navigate_to=protected/apps/tcpt
    IF    ${is_mock}
        Wait Until Element Is Visible    css:[data-slot="sample-data-chip"]
    ELSE
        Skip Unless Multi App
        Skip If Access Denied    TCPT
    END
    Wait Until Element Is Visible    css:[data-slot="app-switcher-grid"]
    Verify Role Element Visible    button    /Switch app or go to All apps/
    Element Attribute Value Should Be    css:[data-slot="app-switcher"]    aria-haspopup    menu
    IF    int($width) >= 640
        Element Text Should Be    css:[data-slot="app-switcher-label"]    TCPT
    END
    Click Element    css:[data-slot="app-switcher"]
    ${items}=    Get Role Elements Text    menuitem    within=[role="menu"]
    Should Be Equal    ${items}[0]    All apps
    Click Role Element    menuitem    All apps
    Verify Apps Landing
    Goto E2E App    protected/apps/tcpt
    Open More Navigation Sheet
    Click Role Element    link    All apps    within=[data-slot="nav-sheet"]
    Verify Apps Landing
    FOR    ${slot}    IN    home-all-apps    product-home
        Goto E2E App    protected/apps/tcpt
        Click Element    css:[data-slot="${slot}"]
        Verify Apps Landing
    END

Single App Redirect Explains Today And Remembers Dismissal
    [Arguments]    ${width}    ${height}
    [Documentation]    A one-app user sent from /protected/apps to Today is told why until they dismiss it. Local: signs in as
    ...                the one-app demo.dispatcher. Live: skipped when the account has two apps or more (it stays on Your apps).
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    roles=${DISPATCHER_ROLES}    width=${width}    height=${height}    local_user=${LOCAL_ONE_APP_USER}    navigate_to=protected/apps
    IF    not ${is_mock}
        Skip If Multi App
    END
    Wait For Url Pattern    /protected/today
    Verify Element Contains Text    [data-slot="no-apps-notice"]    Your role uses Today as its home, so Apps isn't shown.
    ${url}=    Get Location
    Should Not Contain    ${url}    from=apps
    Click Role Element    button    Dismiss    within=[data-slot="no-apps-notice"]
    Wait Until Page Does Not Contain Element    css:[data-slot="no-apps-notice"]
    Reload Page
    Wait For App Shell
    Page Should Not Contain Element    css:[data-slot="no-apps-notice"]
    Verify No Horizontal Overflow

App Subtitles Describe Supply And Fit The Screen
    [Arguments]    ${width}    ${height}
    [Documentation]    The Apps page's one-line subtitles: Supply's names LOGSTAT, each is one line on a phone.
    ...                Live: needs the Apps page with a Supply tile (skipped otherwise); counts the account's own tiles.
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    roles=["GENERALUSER","UNITSUPERVISOR"]    width=${width}    height=${height}    navigate_to=protected/apps
    IF    not ${is_mock}
        Skip Unless App Tile    supply
    END
    Verify Element Contains Text    [data-app="supply"] [data-slot="app-blurb"]    LOGSTAT
    Verify Role Element Visible    link    /Supply.*LOGSTAT/
    ${lines}=    Execute Javascript    return Array.from(document.querySelectorAll('[data-slot="app-tile"] [data-slot="app-blurb"]'), e => Math.round(e.getBoundingClientRect().height / parseFloat(getComputedStyle(e).lineHeight)));
    IF    ${is_mock}
        Should Be True    len($lines) >= 8
    ELSE
        Should Be True    len($lines) >= 2
    END
    IF    int($width) < 768
        Should Be True    set($lines) == {1}
    END
    Verify No Horizontal Overflow
    Run Accessibility Audit

Supply Home Summary Fits The Screen
    [Arguments]    ${width}    ${height}
    [Documentation]    Supply's Home leads with the stock at a glance. Live: needs a Supply tile and LOGSTAT access (skipped
    ...                otherwise); the unit's stock table shows only when it has reported, else the glance says so.
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    roles=["GENERALUSER","UNITSUPERVISOR"]    width=${width}    height=${height}    navigate_to=protected/apps
    IF    not ${is_mock}
        Skip Unless App Tile    supply
    END
    Open Launcher Tile    supply    Supply
    IF    ${is_mock}
        Verify Role Element Visible    table    Status by class of supply    within=[data-slot="supply-glance"]
    ELSE
        Verify Live Supply Glance Settled
    END
    Verify Role Element Visible    link    Open LOGSTAT    within=[data-slot="supply-glance"]
    Verify No Horizontal Overflow
    Run Accessibility Audit

Find Orders With App Search
    [Arguments]    ${width}    ${height}
    [Documentation]    Search finds LogC2's Orders from inside LogC2. Live: needs a LogC2 tile on Your apps (skipped otherwise).
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    roles=${ADMIN_STAFF_ROLES}    width=${width}    height=${height}    navigate_to=protected/apps
    IF    not ${is_mock}
        Skip Unless App Tile    logc2
    END
    Open Launcher Tile    logc2    LogC2
    Goto E2E App    protected/today
    IF    int($width) > 768
        Open Command Palette With Shortcut
    ELSE
        Open Command Palette With Button
    END
    Pick Search Result    orders    /^Orders/
    Wait For Url Pattern    /protected/logc2/orders
    Verify Role Element Visible    heading    Orders    level=1

Open Orders From The LogC2 Home Tile
    [Arguments]    ${width}    ${height}
    [Documentation]    LogC2's Home has a live Orders tile and its menu links Orders. Live: needs a LogC2 tile on Your apps
    ...                (skipped otherwise); checks Orders only, not the other tiles the mock's staff roles show.
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    roles=${ADMIN_STAFF_ROLES}    width=${width}    height=${height}    navigate_to=${EMPTY}
    IF    not ${is_mock}
        Skip Unless App Tile    logc2
    END
    Verify Apps Landing
    IF    ${is_mock}
        Wait Until Element Is Visible    css:[data-app="admin"]
    END
    Open Launcher Tile    logc2    LogC2
    Element Attribute Value Should Be    css:[data-tile="orders"]    data-status    live
    IF    ${is_mock}
        Element Attribute Value Should Be    css:[data-tile="ground-troops"]    data-status    live
    END
    ${links}=    Collect Current App Menu Links    ${width}
    Should Contain    ${links}    /sgen-tcp/protected/logc2/orders
    IF    ${is_mock} and int($width) >= 768
        Element Attribute Value Should Be    css:[data-tile="task-org"]    data-status    live
        Should Contain    ${links}    /sgen-tcp/protected/logc2/task-org
        Should Contain    ${links}    /sgen-tcp/protected/logc2/ground-troops
    END
    Goto E2E App    protected/today
    Click Role Element    link    within=[data-tile="orders"]
    Wait For Url Pattern    /protected/logc2/orders
    Verify Role Element Visible    heading    Orders    level=1

Event Manager Opens Exercises From LogC2
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    roles=["GENERALUSER","EVENTMANAGER"]    width=${width}    height=${height}    navigate_to=${EMPTY}
    Verify Apps Landing
    Verify Role Element Visible    link    /Watch floor/    within=[data-slot="app-tile"][data-app="watch"]
    Page Should Not Contain Element    css:[data-app="admin"][data-slot="app-tile"]
    Open Launcher Tile    logc2    LogC2
    ${links}=    Collect Current App Menu Links    ${width}
    Should Contain    ${links}    /sgen-tcp/protected/admin/exercises
    Goto E2E App    protected/admin/exercises
    Verify Role Element Visible    heading    Exercises    level=1
    Verify Element Contains Text    [data-slot="app-switcher"]    LogC2

Supervisor Switches Between MEU And TCPT
    [Arguments]    ${width}    ${height}
    [Documentation]    From Your apps into MEU/ARG (its own menu, no TCPT pages), then back to TCPT with the switcher.
    ...                Live: needs TCPT and MEU/ARG tiles (skipped otherwise); the tile list is the account's own, not the mock's 8.
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    roles=["GENERALUSER","UNITSUPERVISOR"]    width=${width}    height=${height}    navigate_to=${EMPTY}
    IF    not ${is_mock}
        Skip Unless App Tile    tcpt
        Skip Unless App Tile    meu
    END
    Verify Apps Landing
    ${titles}=    Execute Javascript    return Array.from(document.querySelectorAll('[data-slot="app-tile"] [data-slot="app-title"]'), el => el.textContent.trim());
    IF    ${is_mock}
        ${expected}=    Create List    TCPT    MEU/ARG    LogC2    Future ops    War Reserve    Supply    Utilities    Watch floor
        Should Be Equal    ${titles}    ${expected}
    ELSE
        List Should Contain Value    ${titles}    TCPT
        List Should Contain Value    ${titles}    MEU/ARG
    END
    Wait Until Element Is Visible    css:[data-slot="apps-summary"]
    IF    ${is_mock} or int($width) >= 768
        Verify Element Contains Text    [data-app="tcpt"] [data-slot="app-waiting"]    things? waiting on you|Nothing waiting    is_regex=${True}
    END
    Open Launcher Tile    meu    MEU/ARG
    Wait Until Element Is Visible    css:[data-tile="naval"]
    Page Should Not Contain Element    css:[data-tile="requests"]
    ${links}=    Collect Current App Menu Links    ${width}
    Should Be True    any('/protected/naval' in link for link in $links)
    Should Be True    not any(path in link for link in $links for path in ('/protected/requests','/protected/missions','/protected/dispatch'))
    Click Element    css:[data-slot="app-switcher"]
    ${items}=    Get Element Count    css:[data-slot="app-switcher-item"]
    IF    ${is_mock}
        Should Be Equal As Integers    ${items}    8
    ELSE
        ${tile_count}=    Get Length    ${titles}
        Should Be Equal As Integers    ${items}    ${tile_count}
    END
    Verify Element Contains Text    [data-slot="app-switcher-item"][aria-current="true"]    MEU/ARG
    Click Role Element    menuitem    /TCPT/
    Wait For Url Pattern    /protected/today
    Verify Element Contains Text    [data-slot="app-switcher"]    TCPT
    Page Should Not Contain Element    css:[data-slot="app-home-title"]
    Verify No Horizontal Overflow

Cross App Deep Link And Search Select The Owning App
    [Arguments]    ${width}    ${height}
    [Documentation]    A deep link into MEU/ARG from TCPT switches the app with a note; search offers the other app's page.
    ...                Live: needs TCPT and MEU/ARG (skipped when either is refused or the account has one app).
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    roles=["GENERALUSER","UNITSUPERVISOR"]    width=${width}    height=${height}    navigate_to=protected/apps/tcpt
    IF    ${is_mock}
        Set LocalStorage On Init    gladm.app.mock.user    tcpt
    ELSE
        Skip Unless Multi App
        Skip If Access Denied    TCPT
        Keep Live Current App On Reload    tcpt
    END
    Goto E2E App    protected/naval/offload
    IF    not ${is_mock}
        Skip If Access Denied    MEU/ARG offload (/protected/naval/offload)
    END
    Verify Element Contains Text    [data-slot="app-switcher"]    MEU/ARG
    Verify Element Contains Text    [data-slot="app-switched"]    You're now in MEU/ARG
    ${fits}=    Execute Javascript    return document.querySelector('[data-slot="app-switched"]').getBoundingClientRect().bottom <= document.querySelector('main').getBoundingClientRect().top + 1;
    Should Be True    ${fits}
    Dismiss Sonner Notifications
    Click Role Element    button    Close    within=[data-slot="app-switched"]
    Wait Until Page Does Not Contain Element    css:[data-slot="app-switched"]
    Goto E2E App    protected/requests
    Verify Element Contains Text    [data-slot="app-switcher"]    TCPT
    Open Command Palette With Button
    Fill Role Element    combobox    ${NONE}    offload    within=[role="dialog"]
    ${group}=    Wait For Role Element    group    In MEU/ARG
    Verify Role Element Visible    option    /Search all apps/
    Click Role Element    option    within=${group}
    Wait For Url Pattern    /protected/naval/offload
    Verify Element Contains Text    [data-slot="app-switcher"]    MEU/ARG

Requester Creates And Opens A Utilities Request
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    roles=["GENERALUSER"]    width=${width}    height=${height}    navigate_to=${EMPTY}
    Wait For Url Pattern    /protected/today
    Page Should Not Contain Element    css:[data-slot="app-switcher"]
    Open Command Palette With Button
    Pick Search Result    utilities support    /Start a utilities support request/
    Wait For Url Pattern    /protected/utilities/requests/new
    Verify Role Element Visible    heading    Ask for utilities support    level=1
    ${links}=    Collect Current App Menu Links    ${width}
    Should Be True    any('/protected/utilities/requests' in link for link in $links)
    Goto E2E App    protected/utilities/requests/new
    Click Element    css:[data-testid="ut-next-what"]
    ${count}=    Get Element Count    css:[data-testid="ut-location"]
    IF    not $count
        Click Element    css:[data-testid="ut-add-location"]
    END
    Click Role Element    combobox    Add a tent, item or system    within=[data-testid="ut-location"]
    Click Role Element    option    /GP Tent/
    Click Element    css:[data-testid="ut-next-check"]
    Click Element    css:[data-testid="ut-send"]
    Wait Until Element Is Visible    css:[data-testid="ut-request-page"]
    Verify Element Contains Text    [data-testid="ut-request-next"]    Waiting on
    Page Should Not Contain Element    css:[data-slot="app-switcher"]
    Goto E2E App    protected/usr
    Wait For Url Pattern    /protected/utilities/requests$

Dispatcher Can Open Shared TCPT Tasks
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    roles=${DISPATCHER_ROLES}    width=${width}    height=${height}    navigate_to=protected/today
    IF    int($width) < 768
        Click Role Element    link    Count fuel    within=[data-slot="today-count-fuel"]
        Verify Role Element Visible    heading    Count fuel    level=1
        Verify Role Element Hidden    link    /Bulk fuel/
        Goto E2E App    protected/today
    END
    Open Command Palette With Button
    Fill Role Element    combobox    ${NONE}    9    within=[role="dialog"]
    ${first}=    Wait For Role Element    option    within=[role="dialog"]
    Element Should Contain    ${first}    Log a MEDEVAC
    Press Key Combo    Enter
    Wait For Url Pattern    /protected/watchlog/create/medevac
    Verify Role Element Visible    heading    Log a MEDEVAC    level=1
    Page Should Not Contain Element    css:[data-slot="app-switcher"]
    Click Role Element    radio    Watch log entry
    Verify Role Element Visible    heading    Add an entry to the watch log    level=1
    Goto E2E App    protected/watchlog/view
    Verify Role Element Visible    heading    24-hour watch log    level=1
    Goto E2E App    protected/watchlog/notices
    Verify Role Element Visible    heading    /is not available to you|can't open this page/    level=1
    IF    int($width) >= 768
        ${links}=    Collect Current App Menu Links    ${width}
        Should Contain    ${links}    /sgen-tcp/protected/map
    END
    Goto E2E App    protected/map
    Wait Until Page Contains Element    xpath://h1[normalize-space(.)="Transport map"]
    Verify Role Element Hidden    heading    Operations map

Single App Dispatcher Sees Only TCPT Destinations
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    roles=${DISPATCHER_ROLES}    width=${width}    height=${height}    navigate_to=${EMPTY}
    Wait For Url Pattern    /protected/today
    Page Should Not Contain Element    css:[data-slot="app-switcher"]
    ${links}=    Collect Current App Menu Links    ${width}
    Should Be True    len($links) > 3
    FOR    ${link}    IN    @{links}
        Should Not Match Regexp    ${link}    /protected/(naval|logstat|fuel(?!/count)|ammunition|watchlog(?!/(create|view|summary|search))|utilities(?!/(requests|calculators))|admin|logc2|lattice|tak)(/|$)
    END
    Open Command Palette With Button
    FOR    ${term}    IN    offload    logstat    utilities
        Fill Role Element    combobox    ${NONE}    ${term}    within=[role="dialog"]
        Verify Role Element Hidden    option    /^(Offload|LOGSTAT|Utilities home)(?!:)/
        Verify Role Element Hidden    option    /Search all apps/
    END
    Fill Role Element    combobox    ${NONE}    watch log    within=[role="dialog"]
    Verify Role Element Visible    option    /^Watch log(?! entry)/
    Fill Role Element    combobox    ${NONE}    tmr    within=[role="dialog"]
    Verify Role Element Visible    option    /Start a TMR/
    Press Key Combo    Escape
    Goto E2E App    protected/today?view=areas
    Wait Until Element Is Visible    css:[data-slot="area-tile"]
    Page Should Not Contain Element    css:[data-slot="area-tile"]:is([data-status="coming"],[data-status="planned"],[data-tile="naval"],[data-tile="watch"])
    Click Role Element    button    /^Notifications/    within=header
    Wait Until Element Is Visible    css:[data-slot="notifications-panel"]
    Verify Element Does Not Contain Text    [data-slot="notifications-panel"]    Utilities
    Verify Element Does Not Contain Text    [data-slot="notifications-panel"]    Password help
    Press Key Combo    Escape
    Goto E2E App    protected/apps
    Wait For Url Pattern    /protected/today
    Goto E2E App    protected/naval
    Verify Role Element Visible    heading    /is not available to you/    level=1
    Verify Element Contains Text    main    This page is in MEU/ARG

Open More Navigation Sheet
    Click Role Element    button    More    within=nav[aria-label="Main"]
    Verify Role Element Visible    dialog    Menu

Verify Apps Landing
    Wait For Url Pattern    /protected/apps$
    Verify Role Element Visible    heading    Your apps    level=1

Open Launcher Tile
    [Arguments]    ${app}    ${title}
    Click Role Element    link    within=[data-slot="app-tile"][data-app="${app}"]
    Verify Element Contains Text    [data-slot="app-home-title"]    ${title}

Pick Search Result
    [Arguments]    ${query}    ${option}
    Fill Role Element    combobox    ${NONE}    ${query}    within=[role="dialog"]
    Click Role Element    option    ${option}    within=[role="dialog"]

Collect Current App Menu Links
    [Arguments]    ${width}
    ${links}=    Create List
    IF    int($width) < 768
        ${links}=    Execute Javascript    return Array.from(document.querySelectorAll('nav[aria-label="Main"] a[href]'), a => a.getAttribute('href'));
        Open More Navigation Sheet
        ${sheet}=    Execute Javascript    return Array.from(document.querySelectorAll('[data-slot="nav-sheet"] a[href]'), a => a.getAttribute('href'));
        Append To List    ${links}    @{sheet}
        Press Key Combo    Escape
        # The sheet slides away after Escape; a tap before it has gone lands on the sheet, not the page.
        Wait Until Page Does Not Contain Element    css:[data-slot="nav-sheet"]    timeout=5s
    ELSE
        ${sections}=    Execute Javascript    return Array.from(document.querySelectorAll('[data-slot="rail"] button[data-section]'), b => b.innerText.trim());
        Should Not Be Empty    ${sections}
        FOR    ${section}    IN    @{sections}
            Open Desktop Rail Flyout    ${section}
            Expand All Flyout Groups
            ${group}=    Execute Javascript    return Array.from(document.querySelectorAll('[data-slot="nav-flyout"] a[href]'), a => a.getAttribute('href'));
            Append To List    ${links}    @{group}
            Press Key Combo    Escape
        END
    END
    RETURN    ${links}

Select A Unit From Partial Name Suggestions
    [Arguments]    ${width}    ${height}
    [Documentation]    Home's unit picker finds a unit from part of its name and reads for it (?unit= in the address only).
    ...                Live: skipped when the account has one unit (no picker) or the list offers fewer than two units.
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    width=${width}    height=${height}    navigate_to=protected/today
    IF    not ${is_mock}
        ${picker}=    Run Keyword And Return Status    Wait For Role Element    combobox    Unit    within=[data-slot="unit-chip"]    timeout=20
        Skip If    not ${picker}    The live account has no unit picker on Home (it sees one unit only).
    END
    ${box}=    Wait For Role Element    combobox    Unit    within=[data-slot="unit-chip"]
    ${old}=    Get Value    ${box}
    Should Not Be Empty    ${old}
    Click Element    ${box}
    ${list}=    Wait For Role Element    listbox    Unit suggestions
    IF    not ${is_mock}
        ${options}=    Run Keyword And Return Status    Wait For Role Element    option    within=${list}    index=1    timeout=10
        Skip If    not ${options}    The live account's unit picker lists fewer than two units.
    END
    ${second}=    Wait For Role Element    option    within=${list}    index=1
    ${name}=    Execute Javascript    return arguments[0].querySelector('span').textContent.replace(/^[\\s–]+/, '');    ARGUMENTS    ${second}
    ${query}=    Evaluate    $name[:max(3,len($name)-1)]
    Fill Role Element    combobox    Unit    ${query}    within=[data-slot="unit-chip"]
    ${hit}=    Wait For Role Element    option    ${name}    within=${list}
    Verify Element Top In Viewport    ${hit}
    Click Element    ${hit}
    Wait For Url Pattern    [?&]unit=[0-9]+
    Textfield Value Should Be    ${box}    ${name}
    Should Not Be Equal    ${old}    ${name}
    Verify No Horizontal Overflow
    Run Accessibility Audit

Driver Sees Four Live Areas
    [Arguments]    ${width}    ${height}
    [Documentation]    The Driver brief's All areas: the driver's own live tiles, suggested pins first, no legend.
    ...                Live: ?job=driver works for any account; checks that every tile is live and the Pinned group
    ...                shows, not the mock's exact four tiles and titles.
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    width=${width}    height=${height}    navigate_to=protected/today?job=driver
    Verify Role Element Visible    tab    Today    selected=${True}
    Click Role Element    tab    All areas
    IF    ${is_mock}
        ${tiles}=    Get Element Count    css:[data-slot="area-tile"]
        Should Be Equal As Integers    ${tiles}    4
        ${live}=    Get Element Count    css:[data-slot="area-tile"][data-status="live"]
        Should Be Equal As Integers    ${live}    4
        Check Area Titles    Pinned    Transportation    Maintenance and motor pool
        Verify Role Element Visible    region    Your other areas
    ELSE
        Wait Until Element Is Visible    css:[data-slot="area-tile"]    timeout=15s
        ${tiles}=    Get Element Count    css:[data-slot="area-tile"]
        ${live}=    Get Element Count    css:[data-slot="area-tile"][data-status="live"]
        Should Be True    ${tiles} > 0
        Should Be Equal As Integers    ${live}    ${tiles}    Every Driver tile should be live
        Verify Role Element Visible    region    Pinned
    END
    Page Should Not Contain Element    css:[data-slot="areas-legend"]
    Verify No Horizontal Overflow
    Run Accessibility Audit

Check Area Titles
    [Arguments]    ${name}    @{expected}
    ${region}=    Wait For Role Element    region    ${name}
    ${actual}=    Execute Javascript    return Array.from(arguments[0].querySelectorAll('[data-slot="area-title"]'), e => e.innerText.trim());    ARGUMENTS    ${region}
    Should Be Equal    ${actual}    ${expected}

Dispatcher Starts From Home Tiles And More Menu
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    width=${width}    height=${height}    today_job=dispatcher    navigate_to=protected/today
    ${dispatch}=    Wait For Role Element    link    Dispatch a mission    within=[data-slot="start-here-tiles"]
    Verify Element Top In Viewport    ${dispatch}
    Verify Role Element Hidden    link    Today    within=[data-slot="start-here-tiles"]
    ${tiles}=    Get Role Elements Text    link    within=[data-slot="start-here-tiles"]
    Should Be Equal    ${tiles}[0]    Dispatch a mission
    IF    int($width) < 768
        ${expected}=    Create List    Dispatch a mission    Daily Master Log    Request board
        Should Be Equal    ${tiles}    ${expected}
        ${rows}=    Execute Javascript    return new Set(Array.from(document.querySelectorAll('[data-start-tile]')).filter(el=>el.offsetWidth).map(el=>Math.round(el.getBoundingClientRect().top))).size;
        Should Be Equal As Integers    ${rows}    1
        Verify Role Element Hidden    button    Choose what's here    within=[data-slot="start-here-tiles"]
    ELSE
        Should Be True    len($tiles) > 3
    END
    Open More Navigation Sheet
    Verify Role Element Visible    heading    Start here    within=[data-slot="start-here"]
    ${list}=    Wait For Role Element    list    Start here    within=[data-slot="start-here"]
    ${links}=    Get Role Elements Text    link    within=${list}
    Should Be True    4 <= len($links) <= 7 and $links[:3] == ['Today','Dispatch a mission','Daily Master Log']
    Verify Element Contains Text    [data-slot="start-here"]    ${START_HERE_TIP}
    ${choose}=    Wait For Role Element    button    Choose what's here    within=[data-slot="start-here"]
    Verify Element Top In Viewport    ${choose}
    Verify No Horizontal Overflow
    Click Role Element    link    Dispatch a mission    within=${list}
    Wait For Url Pattern    /protected/dispatch

Start And Walk Job Tour
    [Arguments]    ${tour}    ${job}    ${roles}    ${width}    ${height}    ${touch}
    [Documentation]    Walks a job's tour. Mock: the first-sign-in offer, with the job and extra roles seeded.
    ...                Live: the brief is picked with ?job= (any account may open any brief but Safety) and the
    ...                tour starts from the Account menu; skipped when the brief's app is refused.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    first_hour_tour_offered=${False}    today_job=${job}    extra_roles=${roles}
        ...    width=${width}    height=${height}    touch=${touch}    fixed_map_tiles=${True}    navigate_to=protected/today
        Click Role Element    button    Take the tour    within=[role="dialog"]
    ELSE
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    navigate_to=protected/today?job=${job}
        Skip If Access Denied    the ${job} brief's app
        Start Tour From Account Menu
    END
    Walk All Tour Stops    ${tour}    ${width}

Walk All Tour Stops
    [Arguments]    ${tour}    ${width}
    IF    $tour == 'driver'
        Verify Tour Stop    ${tour}    1    sign-in    You're signed in    /protected/today    ${width}
        Verify Tour Stop    ${tour}    2    my-trip    My next trip    /protected/today[?]job=driver&view=today$    ${width}
        Verify Tour Stop    ${tour}    3    check-in    Report in    /protected/today[?]job=driver&view=today$    ${width}
        Verify Tour Stop    ${tour}    4    map    The map    /protected/map    ${width}
        Verify Tour Stop    ${tour}    5    my-licences    My licenses    /protected/today[?]job=driver&view=today$    ${width}
        Verify Tour Stop    ${tour}    6    notifications    Notifications    ${NONE}    ${width}
        Verify Tour Stop    ${tour}    7    help    Help is always here    ${NONE}    ${width}
    ELSE IF    $tour == 'dispatcher'
        Verify Tour Stop    ${tour}    1    sign-in    You're signed in    /protected/today    ${width}
        Verify Tour Stop    ${tour}    2    brief    Your dispatcher brief    /protected/today    ${width}
        Verify Tour Stop    ${tour}    3    inbox    Missions: the Inbox    /protected/missions[?]bin=1$    ${width}
        Verify Tour Stop    ${tour}    4    trucks-drivers    Trucks and drivers    /protected/missions[?]bin=3$    ${width}
        Verify Tour Stop    ${tour}    5    master-log    Dispatch out and in    /protected/dispatch$    ${width}
        Verify Tour Stop    ${tour}    6    map    The Operations map    /protected/map    ${width}
        Verify Tour Stop    ${tour}    7    help    Help is always here    ${NONE}    ${width}
    ELSE IF    $tour == 'watch'
        Verify Tour Stop    ${tour}    1    sign-in    You're signed in    /protected/today    ${width}
        Verify Tour Stop    ${tour}    2    brief    Your watch brief    /protected/today    ${width}
        Verify Tour Stop    ${tour}    3    watch-log    The 24-hour watch log    /protected/watchlog/view$    ${width}
        Verify Tour Stop    ${tour}    4    medevac    Log a MEDEVAC    /protected/watchlog/view$    ${width}
        Verify Tour Stop    ${tour}    5    notices    Notices    /protected/notifications/unit$    ${width}
        Verify Tour Stop    ${tour}    6    map    What's moving    /protected/map    ${width}
        Verify Tour Stop    ${tour}    7    help    Help is always here    ${NONE}    ${width}
    END
    Wait Until Element Is Not Visible    css:[data-slot="tour-card"]
    ${saved}=    Get First Hour Tour State
    ${record}=    Evaluate    json.loads($saved)    modules=json
    Should Be Equal    ${record}[status]    finished
    Should Be Equal    ${record}[tour]    ${tour}

Verify Tour Stop
    [Arguments]    ${tour}    ${index}    ${step}    ${title}    ${route}    ${width}
    ${dialog}=    Wait For Role Element    dialog    ${title}    exact=${True}
    Element Attribute Value Should Be    css:[data-slot="tour-card"]    data-tour-step    ${step}
    Element Should Contain    ${dialog}    ${index} of 7
    IF    $route is not None
        Wait For Url Pattern    ${route}
    END
    Wait Until Element Is Visible    css:[data-slot="tour-ring"]
    IF    $tour != 'driver'
        Verify Role Element Focused    heading    ${title}    within=${dialog}
        IF    $step == 'map'
            Wait Until Element Is Visible    css:[data-slot="moving-now"] > button
        END
    END
    ${placement}=    Set Variable If    ${{int($width) < 768}}    sheet    beside
    # The card sits in the corner until the stop's page has loaded its anchor (live pages can take a few seconds).
    Wait Until Keyword Succeeds    20s    500ms    Element Attribute Value Should Be    css:[data-slot="tour-card"]    data-placement    ${placement}
    ${fits}=    Execute Javascript    const r=document.querySelector('[data-slot="tour-card"]').getBoundingClientRect(); return r.left >= 0 && r.top >= 0 && r.right <= innerWidth + 1 && r.bottom <= innerHeight + 1;
    Should Be True    ${fits}
    Verify No Horizontal Overflow
    ${action}=    Set Variable If    ${{int($index) == 7}}    Finish    Next
    Click Role Element    button    ${action}    within=${dialog}

Skip If Access Denied
    [Documentation]    Live: skips when GLADM shows its access-denied page (the account can't open ${what}).
    [Arguments]    ${what}
    Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main h1    timeout=15s
    ${denied}=    Execute Javascript
    ...    const h = document.querySelector('main h1') || document.querySelector('h1');
    ...    return !!h && /is not available to you|can[\\u2019']t open this page/.test(h.textContent || '');
    Skip If    ${denied}    The live account can't open ${what}: GLADM shows its access-denied page.

Skip If Multi App
    [Documentation]    Live: skips a one-app check when the account has two apps or more (an app switcher shows).
    ${multi}=    Run Keyword And Return Status    Wait Until Page Contains Element    css:header [data-slot="app-switcher"]    timeout=5s
    Skip If    ${multi}    The live account has two apps or more (an app switcher shows); this checks a one-app user, which the mock seeds.

Skip Unless Multi App
    [Documentation]    Live: skips a multi-app check when the account has one app (no app switcher).
    ${multi}=    Run Keyword And Return Status    Wait Until Page Contains Element    css:header [data-slot="app-switcher"]    timeout=10s
    Skip If    not ${multi}    The live account has one app (no app switcher); this checks the way back to Your apps for two apps or more.

Skip Unless App Tile
    [Documentation]    Live: on Your apps, skips unless the account has the given app's tile.
    [Arguments]    ${app}
    ${on_apps}=    Run Keyword And Return Status    Wait Until Page Contains Element    css:[data-slot="app-tile"]    timeout=15s
    Skip If    not ${on_apps}    The live account has no Your apps page (one app), so it has no ${app} tile.
    ${count}=    Get Element Count    css:[data-slot="app-tile"][data-app="${app}"]
    Skip If    ${count} == 0    The live account has no ${app} app on Your apps.

Verify Live Supply Glance Settled
    [Documentation]    Live: Supply Home's stock at a glance finishes loading into its table, or says the unit has no
    ...                LOGSTAT yet; a failed read fails. Skipped when the glance isn't shown (no LOGSTAT access).
    ${shown}=    Run Keyword And Return Status    Wait Until Page Contains Element    css:[data-slot="supply-glance"]    timeout=15s
    Skip If    not ${shown}    The live account's Supply Home has no stock at a glance (shown only to users who can open LOGSTAT).
    Wait Until Keyword Succeeds    30s    0.5s    Supply Glance Should Have Settled
    ${state}=    Get Supply Glance State
    Should Not Be Equal    ${state}    error    Supply Home couldn't load the stock at a glance

Supply Glance Should Have Settled
    ${state}=    Get Supply Glance State
    Should Not Be Equal    ${state}    loading

Get Supply Glance State
    ${state}=    Execute Javascript
    ...    const g = document.querySelector('[data-slot="supply-glance"]');
    ...    if (!g) return 'loading';
    ...    if (g.querySelector('table')) return 'table';
    ...    if (g.querySelector('[role="status"][aria-label^="Loading"]')) return 'loading';
    ...    if (Array.from(g.querySelectorAll('h3')).some((h) => /load/i.test(h.textContent || ''))) return 'error';
    ...    return 'empty';
    RETURN    ${state}

Keep Live Current App On Reload
    [Documentation]    Live: after an app was opened, keeps the account's stored current app (gladm.app.<user>) on every
    ...                load, as the mock does with gladm.app.mock.user.
    [Arguments]    ${app}
    ${app_key}=    Execute Javascript
    ...    return Object.keys(localStorage).find((k) => k.startsWith('gladm.app.') && !k.endsWith('.mock.user')) || null;
    IF    $app_key is not None
        Set LocalStorage On Init    ${app_key}    ${app}
    END

Start Tour From Account Menu
    [Documentation]    Starts the first-hour tour from the Account menu (the brief on the page, ?job=, picks the tour).
    Open Account Menu
    Click Role Element    menuitem    Take the 5-minute tour    within=[role="menu"]

Get First Hour Tour State
    [Documentation]    The stored first-hour tour state: the mock user's key, or on live the signed-in account's own.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${saved}=    Get LocalStorage Item    ${FIRST_HOUR_TOUR_KEY}
        RETURN    ${saved}
    END
    ${saved}=    Execute Javascript
    ...    const key = Object.keys(localStorage).find((k) => k.startsWith('gladm.firstHourTour.') && !k.endsWith('.mock.user'));
    ...    return key ? localStorage.getItem(key) : null;
    Should Not Be Equal    ${saved}    ${NONE}    No first-hour tour state stored for the live account
    RETURN    ${saved}

Live Tile Picker Pins And Unpins
    [Documentation]    Live: in Choose your tiles, pins the first tile that can still be pinned, checks it leads Pinned
    ...                after a reload, then unpins it and checks it left. Browser-only (localStorage); nothing is saved
    ...                on the server.
    Open Live Tile Chooser
    ${title}=    Toggle Live Tile Choice    ${NONE}
    Skip If    $title is None    Every tile the live account has is already pinned, or the pin limit is reached.
    Close Live Tile Chooser And Reload
    ${pinned}=    Get Live Pinned Tile Titles
    List Should Contain Value    ${pinned}    ${title}
    Open Live Tile Chooser
    ${again}=    Toggle Live Tile Choice    ${title}
    Should Be Equal    ${again}    ${title}
    Close Live Tile Chooser And Reload
    ${pinned}=    Get Live Pinned Tile Titles
    List Should Not Contain Value    ${pinned}    ${title}

Open Live Tile Chooser
    Wait Until Element Is Visible    css:[data-slot="area-choose"]    timeout=20s
    Click Element    css:[data-slot="area-choose"]
    Wait For Role Element    dialog    Choose your tiles
    Wait Until Page Contains Element    css:[role="dialog"] [data-slot="area-chooser-option"]    timeout=10s

Toggle Live Tile Choice
    [Documentation]    Ticks the first unticked, enabled tile (title None) or toggles the tile with this title. Returns
    ...                the tile's title, or None when there is none to tick.
    [Arguments]    ${tile_title}
    ${picked}=    Execute Javascript
    ...    const wanted = arguments[0];
    ...    const opts = Array.from(document.querySelectorAll('[role="dialog"] [data-slot="area-chooser-option"]'));
    ...    const box = (o) => o.querySelector('[role="checkbox"], input[type="checkbox"]');
    ...    const titleOf = (o) => (o.innerText || o.textContent || '').trim().split('\\n')[0].trim();
    ...    const ticked = (b) => b.getAttribute('aria-checked') === 'true' || b.checked === true;
    ...    const pick = wanted === null
    ...      ? opts.find((o) => { const b = box(o); return b && !b.disabled && !ticked(b); })
    ...      : opts.find((o) => titleOf(o) === wanted);
    ...    if (!pick || !box(pick)) return null;
    ...    box(pick).click();
    ...    return titleOf(pick);
    ...    ARGUMENTS    ${tile_title}
    RETURN    ${picked}

Close Live Tile Chooser And Reload
    ${dialog}=    Wait For Role Element    dialog    Choose your tiles
    Click Role Element    button    Done    within=${dialog}
    Verify Role Element Hidden    dialog    Choose your tiles
    Reload Page
    Wait For App Shell
    Wait Until Element Is Visible    css:[data-slot="area-tile"]    timeout=20s

Get Live Pinned Tile Titles
    ${titles}=    Execute Javascript
    ...    return Array.from(document.querySelectorAll('[data-slot="area-group"][data-group="pinned"] [data-slot="area-title"]'), (e) => (e.innerText || e.textContent || '').trim());
    RETURN    ${titles}
