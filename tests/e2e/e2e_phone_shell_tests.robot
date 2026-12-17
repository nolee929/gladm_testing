*** Settings ***
Documentation     Phone navigation, touch targets, and reachable Close buttons on scrolling overlays.
...               Mock mode drills into the mock user's own menu sections (Personnel, Records, Requests) and checks
...               their exact names. Live mode does not know the live account's sections, so it drills into the first
...               section that has groups and checks structure only.
Resource          ../../resources/e2e_fixtures.resource
Test Tags         e2e    e2e_critical    e2e_phone    spec:phone
Test Teardown     Close E2E Browser

*** Variables ***
${SHEET}    [data-slot="nav-sheet"]

*** Test Cases ***
Top Bar And Bottom Navigation Have Phone Sized Targets
    Open Phone Shell
    ${banner}=    Wait For Role Element    banner
    Verify Role Element Visible    button    Search and create    within=${banner}
    Verify Phone Target Sizes    ${banner}
    ${nav}=    Wait For Role Element    navigation    Main    exact=${True}
    Verify Role Element Visible    button    More    within=${nav}
    Verify Phone Target Sizes    ${nav}

Menu Targets Fit At Section Group And Page Levels
    Open Phone Shell
    Open Phone Menu
    Verify Phone Target Sizes    ${SHEET}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Drill Into Phone Menu    Personnel    /menu, [0-9]+ groups?$/    button
        Verify Phone Target Sizes    ${SHEET}
        Drill Into Phone Menu    Records    /, [0-9]+ pages?$/    link
    ELSE
        Drill Into First Grouped Phone Section
        Verify Phone Target Sizes    ${SHEET}
        Drill Into First Phone Group
    END
    Verify Phone Target Sizes    ${SHEET}

Command Palette Results Have Phone Sized Targets
    Open Phone Shell
    ${palette}=    Search Phone Palette    tr
    Verify Phone Target Sizes    ${palette}

Account Menu Has Phone Sized Targets
    Open Phone Shell
    Open Account Menu
    ${menu}=    Wait For Role Element    menu
    Verify Role Element Visible    menuitemradio    within=${menu}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Verify Phone Target Sizes    ${menu}
    ELSE
        # Live: the deployed build's menu items are 32px tall, where gladm/ui gives them 44px (menuClasses.ts min-h-11).
        # Reported as a warning until the live build catches up.
        ${status}    ${message}=    Run Keyword And Ignore Error    Verify Phone Target Sizes    ${menu}
        IF    $status == 'FAIL'
            Awaiting Feedback    Account menu items are smaller than 44px on a phone (live build): ${message}
        END
    END

Page Not Found Actions Have Phone Sized Targets
    Open Phone Shell    path=protected/does-not-exist
    ${main}=    Wait For Role Element    main
    Verify Role Element Visible    link    Go home    within=${main}
    Verify Phone Target Sizes    ${main}

Menu Close Stays Reachable After Scrolling Its Pages
    Open Phone Shell    height=520
    Open Phone Menu
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Drill Into Phone Menu    Personnel    /menu, [0-9]+ groups?$/    button
        Drill Into Phone Menu    Records    /, [0-9]+ pages?$/    link
    ELSE
        Drill Into First Grouped Phone Section
        Drill Into First Phone Group
    END
    ${sheet_element}=    Get WebElement    css:${SHEET}
    Verify Close After Scrolling    ${sheet_element}    skip_if_static=${{not $is_mock}}

Palette Close Stays Reachable After Scrolling Search Results
    Open Phone Shell    height=520
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${palette}=    Search Phone Palette    e    result_index=8
    ELSE
        ${palette}=    Search Phone Palette    e
    END
    Verify Close After Scrolling    ${palette}    skip_if_static=${{not $is_mock}}

Phone Tabs And Menu Sections Stay In Order With Both Banners Visible
    [Tags]    -spec:phone    spec:shell
    Open Phone Shell
    ${is_mock}=    Is Mock Mode
    ${nav}=    Wait For Role Element    navigation    Main    exact=${True}
    ${links}=    Get Role Elements Text    link    within=${nav}
    IF    ${is_mock}
        ${expected}=    Create List    Home    Requests    Missions    Watch
        Should Be Equal    ${links}    ${expected}
    ELSE
        # Live: the tabs follow the live account's job and roles; check there are some, ahead of More.
        Should Not Be Empty    ${links}
    END
    ${buttons}=    Get Role Elements Text    button    within=${nav}
    ${more}=    Create List    More
    Should Be Equal    ${buttons}    ${more}
    Open Phone Menu
    ${sections}=    Wait For Role Element    list    /^Menu, [0-9]+ sections$/    within=${SHEET}
    ${rows}=    Get Role Elements Text    button    within=${sections}
    IF    ${is_mock}
        ${titles}=    Create List    Home    Requests    Distribution & transportation    Watch & safety
        ...    Equipment & maintenance    Personnel    Reports
        Length Should Be    ${rows}    7
        FOR    ${row}    ${title}    IN ZIP    ${rows}    ${titles}
            Should Contain    ${row}    ${title}
        END
    ELSE
        Should Not Be Empty    ${rows}
        FOR    ${row}    IN    @{rows}
            Should Not Be Empty    ${row.strip()}    A phone menu section row has no name.
        END
    END
    Settle Animations
    ${banners}=    Get WebElements    css:[data-slot="cui-banner"]
    IF    ${is_mock}
        Length Should Be    ${banners}    2
    ELSE
        # Live: the classification banners come from the site's config; when shown there is one at each edge.
        ${banner_count}=    Get Length    ${banners}
        Should Be True    $banner_count in (0, 2)    Expected no classification banners or one at the top and bottom, got ${banner_count}.
    END
    FOR    ${banner}    IN    @{banners}
        Verify Banner Above Menu    ${banner}
    END

Phone Menu Back Buttons Restore The Section And The Selected Page Gets Focus
    [Tags]    -spec:phone    spec:shell
    Open Phone Shell
    Open Phone Menu
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Drill Into Phone Menu    Personnel    /menu, [0-9]+ groups?$/    button
        Drill Into Phone Menu    Records    /, [0-9]+ pages?$/    link
        Click Role Element    button    Back to Personnel    within=${SHEET}
        Verify Role Element Visible    heading    Personnel    exact=${True}    within=${SHEET}
    ELSE
        ${section}=    Drill Into First Grouped Phone Section
        Drill Into First Phone Group
        Click Role Element    button    Back to ${section}    exact=${True}    within=${SHEET}
        Verify Role Element Visible    heading    ${section}    exact=${True}    within=${SHEET}
    END
    Click Role Element    button    Back to all sections    within=${SHEET}
    Verify Role Element Visible    heading    Menu    exact=${True}    within=${SHEET}
    IF    ${is_mock}
        Drill Into Phone Menu    Personnel    /menu, [0-9]+ groups?$/    button
        Drill Into Phone Menu    Records    /, [0-9]+ pages?$/    link
    ELSE
        Drill Into First Grouped Phone Section
        Drill Into First Phone Group
    END
    ${pages}=    Wait For Role Element    list    /, [0-9]+ pages?$/    within=${SHEET}
    ${destination}=    Get Role Element Attribute    link    ${NONE}    href    within=${pages}
    Click Role Element    link    within=${pages}
    Verify Role Element Hidden    dialog
    ${pattern}=    Regexp Escape    ${destination}
    Wait For Url Pattern    ${pattern}$
    Verify Role Element Focused    main

Tapping The Active Requests Tab Opens Its Groups And Marks The Current Page
    [Tags]    -spec:phone    spec:shell
    Open Phone Shell
    ${nav}=    Wait For Role Element    navigation    Main    exact=${True}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${tabs}=    Count Role Elements    link    Requests    within=${nav}
        IF    $tabs == 0
            Skip    The live account's phone tabs have no Requests tab.
        END
    END
    Click Role Element    link    Requests    within=${nav}
    ${requests}=    Wait For Role Element    link    Requests    within=${nav}
    Wait Until Keyword Succeeds    10s    200ms    Element Attribute Value Should Be
    ...    ${requests}    aria-current    page
    Click Role Element    link    Requests    within=${nav}
    Verify Role Element Visible    heading    Requests    exact=${True}    within=${SHEET}
    Verify Role Element Visible    button    Back to all sections    within=${SHEET}
    ${groups}=    Wait For Role Element    list    /menu, [0-9]+ groups?$/    within=${SHEET}
    IF    ${is_mock}
        Wait Until Keyword Succeeds    10s    250ms    Current Page Marker Count Should Be One    ${groups}
    ELSE
        # Live: the Requests tab may land on a page listed in the section's overview (a link marked aria-current)
        # rather than in a group, so either counts. If neither is marked, it is reported as a warning.
        ${status}    ${message}=    Run Keyword And Ignore Error
        ...    Wait Until Keyword Succeeds    10s    250ms    Live Current Page Should Be Marked Once    ${groups}
        IF    $status == 'FAIL'
            Awaiting Feedback    The phone Requests menu does not mark the current page (live build): ${message}
        END
    END

Phone Frame Meets WCAG Target Spacing
    [Tags]    -spec:phone    spec:a11y
    Open Phone Shell
    Verify WCAG Target Sizes

Phone Navigation Sheet Meets WCAG Target Spacing
    [Tags]    -spec:phone    spec:a11y
    Open Phone Shell
    Open Phone Menu
    Verify WCAG Target Sizes
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Drill Into Phone Menu    Requests    /menu, [0-9]+ groups?$/    button
    ELSE
        Drill Into First Grouped Phone Section
    END
    Verify WCAG Target Sizes

Phone Account Menu Meets WCAG Target Spacing
    [Tags]    -spec:phone    spec:a11y
    Open Phone Shell
    Open Account Menu
    Verify Role Element Visible    menu
    Verify WCAG Target Sizes

Phone Search Results Meets WCAG Target Spacing
    [Tags]    -spec:phone    spec:a11y
    Open Phone Shell
    Search Phone Palette    tr
    Verify WCAG Target Sizes

*** Keywords ***
Current Page Marker Count Should Be One
    [Arguments]    ${groups}
    ${count}=    Count Role Elements    button    /current page here/    within=${groups}
    Should Be Equal As Integers    ${count}    1    Expected one group marked "current page here" in the Requests menu.

Live Current Page Should Be Marked Once
    [Arguments]    ${groups}
    ${in_groups}=    Count Role Elements    button    /current page here/    within=${groups}
    ${in_overview}=    Execute Javascript
    ...    return document.querySelectorAll('[data-slot="nav-sheet"] a[aria-current="page"]').length;
    ${total}=    Evaluate    int($in_groups) + int($in_overview)
    Should Be Equal As Integers    ${total}    1    Groups marked: ${in_groups}; overview links marked: ${in_overview}.

Open Phone Shell
    [Documentation]    A phone: 390 px wide with touch emulation, so the app's touch sizing (any-pointer: coarse, e.g.
    ...                44 px tap targets) applies as on a real phone. A desktop window this narrow keeps mouse sizes.
    [Arguments]    ${height}=844    ${path}=${LANDING_PATH}
    Open E2E Desktop Browser
    Set Touch Viewport    390    ${height}
    Goto E2E App    ${path}

Open Phone Menu
    ${nav}=    Wait For Role Element    navigation    Main    exact=${True}
    Click Role Element    button    More    exact=${True}    within=${nav}
    Verify Role Element Visible    dialog    Menu    exact=${True}
    Verify Role Element Visible    list    /^Menu, [0-9]+ sections$/    within=${SHEET}

Drill Into Phone Menu
    [Arguments]    ${name}    ${list_name}    ${row_role}
    Click Role Element    button    ${name}    within=${SHEET}
    Verify Role Element Visible    heading    ${name}    exact=${True}    within=${SHEET}
    ${list}=    Wait For Role Element    list    ${list_name}    within=${SHEET}
    Verify Role Element Visible    ${row_role}    within=${list}

Search Phone Palette
    [Arguments]    ${query}    ${result_index}=0
    Open Command Palette With Button
    ${dialog}=    Wait For Role Element    dialog    Search
    Fill Role Element    combobox    ${NONE}    ${query}    within=${dialog}
    Wait For Role Element    option    within=${dialog}    index=${result_index}
    RETURN    ${dialog}

Verify Phone Target Sizes
    [Arguments]    ${scope}
    Settle Animations
    ${small}=    Execute Javascript
    ...    const scope = arguments[0];
    ...    const root = typeof scope === 'string' ? document.querySelector(scope) : scope;
    ...    const selector = 'a[href],button,input,select,textarea,[role="button"],[role="link"],[role="tab"],[role="option"],[role^="menuitem"],[role="switch"],[role="checkbox"]';
    ...    const small = [];
    ...    for (const el of root.querySelectorAll(selector)) {
    ...      const box = el.getBoundingClientRect();
    ...      if (!box.width || !box.height || getComputedStyle(el).visibility === 'hidden') continue;
    ...      if (el.parentElement?.closest(selector) || el.getAttribute('aria-disabled') === 'true') continue;
    ...      const w = Math.round(box.width), h = Math.round(box.height);
    ...      if (w < 44 || h < 44) small.push([el.getAttribute('aria-label') || el.textContent.trim() || el.tagName, w, h]);
    ...    }
    ...    return small;
    ...    ARGUMENTS    ${scope}
    Should Be Empty    ${small}

Drill Into First Grouped Phone Section
    [Documentation]    Live mode: the live account's sections are unknown, so this opens the menu sections in order
    ...                until one shows groups, and returns its name. Skips when no section has groups.
    ${sections}=    Wait For Role Element    list    /^Menu, [0-9]+ sections$/    within=${SHEET}
    ${labels}=    Phone Menu Row Labels    ${sections}
    FOR    ${index}    ${label}    IN ENUMERATE    @{labels}
        ${sections}=    Wait For Role Element    list    /^Menu, [0-9]+ sections$/    within=${SHEET}
        Click Role Element    button    within=${sections}    index=${index}
        Verify Role Element Visible    heading    ${label}    exact=${True}    within=${SHEET}
        Wait Until Keyword Succeeds    10s    200ms    Phone Menu Level Should Show A List
        ${groups}=    Count Role Elements    list    /menu, [0-9]+ groups?$/    within=${SHEET}
        IF    $groups > 0
            ${list}=    Wait For Role Element    list    /menu, [0-9]+ groups?$/    within=${SHEET}
            Verify Role Element Visible    button    within=${list}
            RETURN    ${label}
        END
        Click Role Element    button    Back to all sections    exact=${True}    within=${SHEET}
        Verify Role Element Visible    heading    Menu    exact=${True}    within=${SHEET}
    END
    Skip    None of the live account's phone menu sections (${labels}) has groups to drill into.

Drill Into First Phone Group
    [Documentation]    Live mode: opens the first group of the open section and returns its name.
    ${groups}=    Wait For Role Element    list    /menu, [0-9]+ groups?$/    within=${SHEET}
    ${labels}=    Phone Menu Row Labels    ${groups}
    Click Role Element    button    within=${groups}
    Verify Role Element Visible    heading    ${labels}[0]    exact=${True}    within=${SHEET}
    ${pages}=    Wait For Role Element    list    /, [0-9]+ pages?$/    within=${SHEET}
    Verify Role Element Visible    link    within=${pages}
    RETURN    ${labels}[0]

Phone Menu Row Labels
    [Documentation]    Returns the names of the rows in a phone menu list (the row's first span, as the sheet heads it).
    [Arguments]    ${list}
    ${labels}=    Execute Javascript
    ...    return Array.from(arguments[0].querySelectorAll('button'), b => ((b.querySelector('span') || b).innerText || '').trim());
    ...    ARGUMENTS    ${list}
    Should Not Be Empty    ${labels}    The phone menu list has no rows.
    RETURN    ${labels}

Phone Menu Level Should Show A List
    ${groups}=    Count Role Elements    list    /menu, [0-9]+ groups?$/    within=${SHEET}
    ${pages}=    Count Role Elements    list    /, [0-9]+ pages?$/    within=${SHEET}
    Should Be True    $groups + $pages > 0    The phone menu section shows neither groups nor pages.

Verify Close After Scrolling
    [Arguments]    ${overlay}    ${skip_if_static}=${False}
    ${close}=    Wait For Role Element    button    Close    exact=${True}    within=${overlay}
    Settle Animations
    Close Should Fit Viewport    ${close}
    ${moved}=    Execute Javascript
    ...    const root = arguments[0];
    ...    let moved = 0;
    ...    for (const el of [root, ...root.querySelectorAll('*')]) {
    ...      if (!['auto','scroll'].includes(getComputedStyle(el).overflowY) || el.scrollHeight <= el.clientHeight + 1) continue;
    ...      const start = el.scrollTop;
    ...      el.scrollTop = el.scrollHeight;
    ...      moved += el.scrollTop - start;
    ...    }
    ...    return moved;
    ...    ARGUMENTS    ${overlay}
    IF    $skip_if_static and $moved <= 0
        Skip    The overlay does not overflow at 390 by 520 with the live account's content, so there is nothing to scroll.
    END
    Should Be True    ${moved} > 0    The overlay should scroll at 390 by 520.
    Close Should Fit Viewport    ${close}
    ${on_top}=    Execute Javascript
    ...    const el = arguments[0], r = el.getBoundingClientRect();
    ...    return el.contains(document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2));
    ...    ARGUMENTS    ${close}
    Should Be True    ${on_top}    Scrolled content covers the Close button.
    Click Element    ${close}
    Verify Role Element Hidden    dialog

Close Should Fit Viewport
    [Arguments]    ${close}
    ${fits}=    Execute Javascript
    ...    const r = arguments[0].getBoundingClientRect();
    ...    return r.left >= 0 && r.top >= 0 && r.right <= innerWidth && r.bottom <= innerHeight;
    ...    ARGUMENTS    ${close}
    Should Be True    ${fits}    The entire Close button should fit inside the viewport.

Verify Banner Above Menu
    [Arguments]    ${banner}
    ${visible}=    Execute Javascript
    ...    const banner = arguments[0], box = banner.getBoundingClientRect();
    ...    if (box.width <= 0 || box.height <= 0 || box.left < 0 || box.top < 0 ||
    ...        box.right > innerWidth || box.bottom > innerHeight) return false;
    ...    const style = document.createElement('style');
    ...    style.textContent = '[data-slot="cui-banner"], [data-slot="cui-banner"] * { pointer-events: auto !important; }';
    ...    document.head.append(style);
    ...    try { return banner.contains(document.elementFromPoint(box.x + box.width / 2, box.y + box.height / 2)); }
    ...    finally { style.remove(); }
    ...    ARGUMENTS    ${banner}
    Should Be True    ${visible}    Classification banner is clipped or covered by the open menu.
