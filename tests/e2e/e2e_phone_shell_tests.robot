*** Settings ***
Documentation     Phone shell touch targets and reachable Close buttons on scrolling overlays.
Resource          ../../resources/e2e_fixtures.resource
Test Tags         e2e    e2e_critical    e2e_phone    mock_only    spec:phone
Test Setup        Require Mock Mode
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
    Drill Into Phone Menu    Personnel    /menu, [0-9]+ groups?$/    button
    Verify Phone Target Sizes    ${SHEET}
    Drill Into Phone Menu    Records    /, [0-9]+ pages?$/    link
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
    Verify Phone Target Sizes    ${menu}

Page Not Found Actions Have Phone Sized Targets
    Open Phone Shell    path=protected/does-not-exist
    ${main}=    Wait For Role Element    main
    Verify Role Element Visible    link    Go home    within=${main}
    Verify Phone Target Sizes    ${main}

Menu Close Stays Reachable After Scrolling Its Pages
    Open Phone Shell    height=520
    Open Phone Menu
    Drill Into Phone Menu    Personnel    /menu, [0-9]+ groups?$/    button
    Drill Into Phone Menu    Records    /, [0-9]+ pages?$/    link
    ${sheet_element}=    Get WebElement    css:${SHEET}
    Verify Close After Scrolling    ${sheet_element}

Palette Close Stays Reachable After Scrolling Search Results
    Open Phone Shell    height=520
    ${palette}=    Search Phone Palette    e    result_index=8
    Verify Close After Scrolling    ${palette}

*** Keywords ***
Open Phone Shell
    [Arguments]    ${height}=844    ${path}=${LANDING_PATH}
    Open E2E Desktop Browser
    Set Viewport Size    390    ${height}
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

Verify Close After Scrolling
    [Arguments]    ${overlay}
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
