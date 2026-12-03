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
${ADMIN_STAFF_ROLES}      ["GENERALUSER", "UNITSUPERVISOR", "SystemSupportPersonnel"]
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
    [Tags]             mock_only    spec:shell
    Require Mock Mode
    Open E2E Desktop Browser    navigate_to=${EMPTY}
    Wait For Url Pattern    /protected/apps$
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
    [Tags]             mock_only    spec:shell
    Require Mock Mode
    Open E2E Desktop Browser    navigate_to=protected/today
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
    Require Mock Mode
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
    [Tags]             mock_only    spec:apps-way-back
    Require Mock Mode
    Open E2E Desktop Browser    roles=${ADMIN_STAFF_ROLES}    navigate_to=protected/apps/tcpt
    Wait For Url Pattern    /protected/today
    Wait Until Element Is Visible    css:[data-slot="sample-data-chip"]    timeout=15s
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
    Require Mock Mode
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
    Require Mock Mode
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
    [Tags]             mock_only    spec:first-hour-tour
    Require Mock Mode
    Open E2E Desktop Browser    first_hour_tour_offered=${False}    navigate_to=protected/today
    Verify Role Element Visible    dialog    New to GLADM?
    Click Role Element    button    Take the tour    within=[role="dialog"]
    Verify Role Element Hidden    dialog    New to GLADM?

    @{stops}=    Create List    sign-in    today    menu    requests    new-tmr    search    help
    FOR    ${index}    ${stop_id}    IN ENUMERATE    @{stops}
        Wait Until Element Is Visible    css:[data-slot="tour-card"][data-tour-step="${stop_id}"]    timeout=15s
        Wait Until Element Is Visible    css:[data-slot="tour-ring"]    timeout=15s
        ${placement}=    Get Element Attribute    css:[data-slot="tour-card"]    data-placement
        Should Be Equal    ${placement}    beside
        Verify No Horizontal Overflow
        IF    ${index} < 6
            Click Role Element    button    Next    within=[data-slot="tour-card"]
        ELSE
            Click Role Element    button    Finish    within=[data-slot="tour-card"]
        END
    END
    Wait Until Element Is Not Visible    css:[data-slot="tour-card"]    timeout=10s
    ${saved}=    Get LocalStorage Item    ${FIRST_HOUR_TOUR_KEY}
    Should Contain    ${saved}    "status":"finished"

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

*** Keywords ***
Verify Single H1 On Route
    [Documentation]    Navigates to path and verifies exactly one <h1> exists on the page matching expected title.
    [Arguments]        ${path}    ${expected_title}
    Goto E2E App       ${path}
    Verify Role Element Visible    heading    ${expected_title}    level=1    within=main#main-content    timeout=20
    ${h1_count}=    Execute Javascript    return document.querySelectorAll('h1').length;
    Should Be Equal As Integers    ${h1_count}    1    Expected exactly one <h1> on /${path}, found ${h1_count}
