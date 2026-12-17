*** Settings ***
Documentation     Phase 1 Critical E2E Suite — Command Palette, What's New, Classification Banners, Notification Settings, Empty States & Watch/Map/Today (Desktop 1440x900).
...               Ported from Playwright critical specs:
...               - palette.spec.ts
...               - palette-goto.spec.ts
...               - whats-new.spec.ts
...               - banner-center.spec.ts
...               - notification-settings.spec.ts
...               - empty-states.spec.ts
...               - watch-map-today.spec.ts
Resource          ../../resources/e2e_fixtures.resource
Test Teardown     Close E2E Browser
Test Tags         e2e    e2e_critical    e2e_palette_notices

*** Variables ***
${WATCH_EXTRA_ROLES}        ["WATCHOFFICER"]
${TESTER_LEAD_ROLES}        ["TESTER", "TESTLEAD"]

*** Test Cases ***
# ==============================================================================
# palette.spec.ts (Dual-mode core + mock fixture lookups)
# ==============================================================================
Command Palette Opens With Advertised Shortcut Focuses Combobox And Closes On Escape
    [Documentation]    Port of palette.spec.ts (desktop): opens via advertised Mod+K shortcut,
    ...                verifies combobox focus, and confirms Escape closes and returns focus to opener.
    [Tags]             spec:palette
    Open E2E Desktop Browser    navigate_to=protected/today
    Open Command Palette With Shortcut
    Verify Role Element Focused    combobox    within=[role="dialog"]
    Press Key Combo    Escape
    Verify Role Element Hidden    dialog    Search

    # Keyboard opener returns focus on Escape
    ${opener}=    Wait For Role Element    button    Search and create    within=header, [role="banner"]
    Execute Javascript    arguments[0].focus();    ARGUMENTS    ${opener}
    Press Key Combo    Enter
    Verify Role Element Visible    dialog    Search
    Press Key Combo    Escape
    Verify Role Element Hidden    dialog    Search
    Verify Role Element Focused    button    Search and create    within=header, [role="banner"]

Command Palette A New Search Highlights Its First Row Even One That Arrives Later
    [Documentation]    palette.spec.ts (Dec 2026): a new search highlights its first row and keeps following it: the
    ...                unit row that arrives later and ranks first ("1st DSB", above the glossary's DSB) takes the highlight.
    ...                Read-only on every target (the unit is a search result; local and live have a 1st DSB unit).
    [Tags]             spec:palette    wp-17
    Open E2E Desktop Browser    navigate_to=protected/today
    Open Command Palette With Shortcut
    Press Keys    None    tmr
    Wait Until Keyword Succeeds    15s    250ms    First Palette Option Should Start With    Start a TMR
    Press Keys    None    END
    Press Keys    None    CTRL+a
    Press Keys    None    BACKSPACE
    # Local: the palette's unit search covers demo.all's own unit tree (1st DSB GDC and its platoons; the battalion,
    # short-named "1-DSB", is above it), so local types its own company's name, which also ranks above the glossary.
    ${query}    ${first}=    Set Variable If    $TARGET == 'local'
    ...    ${{ ['1st dsb gdc', '1st DSB GDC'] }}    ${{ ['1st dsb', '1st DSB'] }}
    Press Keys    None    ${query}
    Verify Role Element Visible    group    Units    exact=${True}    within=[role="dialog"]    timeout=20
    Wait Until Keyword Succeeds    20s    250ms    First Palette Option Should Start With    ${first}
    Wait Until Keyword Succeeds    5s    250ms    First Palette Option Should Be Highlighted

Command Palette A New Search Starts At The Top Of The List
    [Documentation]    palette.spec.ts (Dec 2026): the list scrolled down goes back to the top when the search changes,
    ...                even when the first row stays the same ("req" and "requ" both start with Request chow and water).
    [Tags]             spec:palette    wp-17
    Open E2E Desktop Browser    navigate_to=protected/today
    Open Command Palette With Shortcut
    Press Keys    None    req
    Wait Until Keyword Succeeds    15s    250ms    First Palette Option Should Start With    Request chow and water
    Execute Javascript    const l = document.querySelector('[role=dialog] [role=listbox]'); l.scrollTop = l.scrollHeight;
    ${top}=    Execute Javascript    return document.querySelector('[role=dialog] [role=listbox]').scrollTop;
    Should Be True    ${top} > 0    The palette's list did not scroll (too short for this test).
    Press Keys    None    u
    Wait Until Keyword Succeeds    5s    250ms    Element Attribute Value Should Be    css:[role=dialog] [role=combobox]    value    requ
    Wait Until Keyword Succeeds    15s    250ms    First Palette Option Should Start With    Request chow and water
    ${long}=    Execute Javascript    const l = document.querySelector('[role=dialog] [role=listbox]'); return l.scrollHeight > l.clientHeight;
    Should Be True    ${long}    The list for "requ" is too short to scroll, so a list left scrolled down would not show.
    Wait Until Keyword Succeeds    5s    250ms    First Palette Option Should Be Highlighted
    Wait Until Keyword Succeeds    5s    250ms    Palette List Should Be At The Top

Command Palette Ranks Trip Tickets Availability Rollup Start TMR And Records Recent Picks
    [Documentation]    Port of palette.spec.ts (desktop): checks ranking for 'trip', 'availability rollup',
    ...                'tmr', and verifies Recent picks group appears after selecting Trip tickets.
    [Tags]             spec:palette
    Open E2E Desktop Browser    navigate_to=protected/today
    Open Command Palette With Shortcut
    Fill Role Element    combobox    ${NONE}    availability rollup    within=[role="dialog"]
    Verify Role Element Visible    option    /Capacity board/    within=[role="dialog"]
    ${old_rollup}=    Count Role Elements    option    /Availability Rollup/    within=[role="dialog"]
    Should Be Equal As Integers    ${old_rollup}    0

    # 'trip' ranks Trip tickets first; Enter opens it and focuses main
    Fill Role Element    combobox    ${NONE}    trip    within=[role="dialog"]
    ${first_opt}=    Wait For Role Element    option    within=[role="dialog"]    index=0
    ${first_txt}=    Get Text    ${first_opt}
    Should Contain    ${first_txt}    Trip tickets
    Press Key Combo    Enter
    Verify Role Element Hidden    dialog    Search
    Wait For Url Pattern    /protected/dispatch/trip-tickets$
    Verify Role Element Focused    main

    # Recent picks now contains Trip tickets
    Open Command Palette With Button
    Verify Role Element Visible    group    Recent    within=[role="dialog"]
    Verify Element Contains Text    [role="dialog"]    Trip tickets

    # 'tmr' ranks Start a TMR first and opens New TMR form
    Fill Role Element    combobox    ${NONE}    tmr    within=[role="dialog"]
    ${tmr_opt}=    Wait For Role Element    option    within=[role="dialog"]    index=0
    ${tmr_txt}=    Get Text    ${tmr_opt}
    Should Contain    ${tmr_txt}    Start a TMR
    Press Key Combo    Enter
    Wait For Url Pattern    /protected/requests/new\\?type=TMR$

Command Palette Finds MEDEVAC By Shorthand 9 And Mock TMR By Number
    [Documentation]    Port of palette.spec.ts (feedback #11 & server search, desktop):
    ...                '9' ranks Log a MEDEVAC first in Watch floor, and '#T26' finds mock TMRs.
    ...                Live: the '#T26' record search is skipped (mock TMR numbers); the Watch floor '9' shorthand runs,
    ...                and the test skips when the live account can't open the Watch floor or log a MEDEVAC.
    [Tags]             spec:palette
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    navigate_to=protected/today
    IF    ${is_mock}
        Open Command Palette With Shortcut
        Fill Role Element    combobox    ${NONE}    \#T26    within=[role="dialog"]
        Verify Role Element Visible    group    Requests    within=[role="dialog"]
        Verify Role Element Visible    option    /^TMR T26/    within=[role="dialog"]
        Press Key Combo    Escape
    END

    Goto E2E App    protected/apps/watch
    IF    ${is_mock}
        Wait For Url Pattern    /protected/today
    ELSE
        ${state}=    Wait Until Keyword Succeeds    30s    500ms    Live Route Should Have Settled    /protected/today
        Skip If    $state == 'denied'    The Watch floor app is not available to the live account (GLADM shows its access-denied page).
    END
    Open Command Palette With Shortcut
    Fill Role Element    combobox    ${NONE}    9    within=[role="dialog"]
    IF    not ${is_mock}
        ${medevac}=    Run Keyword And Return Status    Verify Role Element Visible    option    /Log a MEDEVAC/    within=[role="dialog"]    timeout=10
        Skip If    not ${medevac}    The live account may not add to the watch log, so the palette offers no Log a MEDEVAC.
    END
    ${first_opt}=    Wait For Role Element    option    within=[role="dialog"]    index=0
    ${first_txt}=    Get Text    ${first_opt}
    Should Contain    ${first_txt}    Log a MEDEVAC
    Press Key Combo    Enter
    Wait For Url Pattern    /protected/watchlog/create/medevac$

# ==============================================================================
# palette-goto.spec.ts
# ==============================================================================
Command Palette On The Map Opens Red Beach Pin And Tracked LCAC Card
    [Documentation]    Port of palette-goto.spec.ts (desktop 1440): searching 'red beach' opens the
    ...                Operations map focused on Red Beach with pin & card; searching 'LCAC 91' moves to craft card.
    [Tags]             mock_only    spec:palette-goto
    Check Command Palette On The Map Opens Red Beach Pin And Tracked LCAC Card    1440    900

Command Palette On The Map Opens Red Beach Pin And Tracked LCAC Card At 390x844
    [Tags]             spec:palette-goto    mock_only
    Check Command Palette On The Map Opens Red Beach Pin And Tracked LCAC Card    390    844

Command Palette On The Map Opens Red Beach Pin And Tracked LCAC Card At 768x1024
    [Tags]             spec:palette-goto    mock_only
    Check Command Palette On The Map Opens Red Beach Pin And Tracked LCAC Card    768    1024

# ==============================================================================
# whats-new.spec.ts (Dual-mode routes + mock-only pop-up & update bar)
# ==============================================================================
Whats New Legacy Release Notes Redirects And Command Palette Finds Whats New
    [Documentation]    Port of whats-new.spec.ts (with everything seen):
    ...                /protected/help/releaseNotes redirects to /protected/help/whats-new,
    ...                and searching "what's new" in the command palette navigates there.
    [Tags]             spec:whats-new
    Open E2E Desktop Browser    navigate_to=protected/help/releaseNotes
    Wait For Url Pattern    /protected/help/whats-new$
    Verify Role Element Visible    heading    What's new    level=1

    Goto E2E App    protected/today
    Open Command Palette With Button
    Fill Role Element    combobox    ${NONE}    what's new    within=[role="dialog"]
    Verify Role Element Visible    option    /What's new/    within=[role="dialog"]
    Verify Element Does Not Contain Text    [role="dialog"]    Searching records…    timeout=10
    Click Role Element    option    /What's new/    within=[role="dialog"]
    Wait For Url Pattern    /protected/help/whats-new$

Whats New Popup Shows Highlights Once Filters Full Page And Opens After App Update
    [Documentation]    Port of whats-new.spec.ts (desktop 1440):
    ...                (1) First visit shows What's new dialog with change-what/change-why above Show me, Got it persists;
    ...                (2) Full page search & Fixed filter work;
    ...                (3) Simulated deployedVersion mismatch raises update bar, Reload opens What's new since last visit.
    ...                Live: only (2) runs; the pop-up needs the mock user's unseen state and (3) the mock deployedVersion.
    [Tags]             spec:whats-new
    Check Whats New Popup Shows Highlights Once Filters Full Page And Opens After App Update    1440    900

Whats New Popup Shows Highlights Once Filters Full Page And Opens After App Update At 390x844
    [Tags]             spec:whats-new
    Check Whats New Popup Shows Highlights Once Filters Full Page And Opens After App Update    390    844

Whats New Waits While The User Is Working And Opens Once They Pause
    [Documentation]    whats-new.spec.ts (HSI sweep, 11 Dec 2026): the pop-up used to open about 2 s into the first page,
    ...                take focus and catch the user's next click. Now it waits until the user pauses (4 s without a key,
    ...                press, scroll or touch): a key every 700 ms for over 8 s keeps it shut, then it opens with Got it
    ...                focused. Mock: the mock user has seen nothing. Local and live: this browser's What's new memory for
    ...                the signed-in user (the runs switch the pop-up off) is cleared and the page loaded again. Got it is
    ...                remembered in this browser only.
    [Tags]             spec:whats-new    wp-17
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    whats_new_seen=${NONE}    navigate_to=protected/today
    ELSE
        Open E2E Desktop Browser    navigate_to=protected/today
        Execute Javascript
        ...    Object.keys(localStorage).filter((k) => k.startsWith('gladm.whatsNew.')).forEach((k) => localStorage.removeItem(k));
        Reload Page
        Wait For App Shell
    END
    FOR    ${i}    IN RANGE    12
        Press Keys    None    SHIFT
        Sleep    0.7s
        ${open}=    Count Role Elements    dialog    What's new in GLADM
        Should Be Equal As Integers    ${open}    0    What's new opened while keys were still being pressed (${i}).
    END
    Verify Role Element Visible    dialog    What's new in GLADM    timeout=15
    Verify Role Element Focused    button    Got it    within=[role="dialog"]
    Click Role Element    button    Got it    within=[role="dialog"]
    Verify Role Element Hidden    dialog    What's new in GLADM

# ==============================================================================
# banner-center.spec.ts (Dual-mode)
# ==============================================================================
Classification Banners Are Centered On Signed-In Today And Public Forgot Password Pages
    [Documentation]    Port of banner-center.spec.ts (desktop 1440): measures Range text center vs viewport center
    ...                for both top and bottom classification banners (within 2px, full bar width, no overlap).
    [Tags]             spec:banner-center
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    navigate_to=protected/today
    Verify Classification Banners Centered    expect_mock_text=${is_mock}

    Goto E2E Public Page    forgot-password
    Verify Classification Banners Centered    expect_mock_text=${is_mock}

Classification Banners Are Centered On Tablet
    [Tags]    spec:banner-center
    Check Classification Banners At Size    768    1024

Classification Banners Are Centered On Portrait Phone
    [Tags]    spec:banner-center
    Check Classification Banners At Size    390    844

Classification Banners Are Centered On Landscape Phone
    [Tags]    spec:banner-center
    Check Classification Banners At Size    844    390

# ==============================================================================
# notification-settings.spec.ts
# ==============================================================================
Notification Settings Shows Own-Time Default Inline Saved Today Hidden Kind And Reset Undo
    [Documentation]    Port of notification-settings.spec.ts (desktop 1440, America/Los_Angeles):
    ...                verifies the Zulu default time (1300Z or 1400Z, 0600 on this device), inline Saved beside toggled switch,
    ...                Today naming the hidden notification kind, and Reset to defaults + Undo.
    ...                Live: read-only structure only (heading, switches, Send at in Zulu, Reset to defaults offered); no switch
    ...                is toggled and nothing is reset, because the settings are saved on the server.
    [Tags]             spec:notification-settings
    Check Notification Settings Shows Own-Time Default Inline Saved Today Hidden Kind And Reset Undo    1440    900

Notification Settings Shows Own-Time Default Inline Saved Today Hidden Kind And Reset Undo At 390x844
    [Tags]             spec:notification-settings
    Check Notification Settings Shows Own-Time Default Inline Saved Today Hidden Kind And Reset Undo    390    844

Notification Settings Shows Own-Time Default Inline Saved Today Hidden Kind And Reset Undo At 768x1024
    [Tags]             spec:notification-settings
    Check Notification Settings Shows Own-Time Default Inline Saved Today Hidden Kind And Reset Undo    768    1024

# ==============================================================================
# empty-states.spec.ts
# ==============================================================================
Teaching Empty States Guide New Users On Equipment Notices And Empty Watch Log
    [Documentation]    Port of empty-states.spec.ts (desktop 1440, light & dark themes):
    ...                verifies teaching empty state copy, guide link, primary action button, WCAG audit,
    ...                and navigation on Equipment Notices and Spt Co Watch Log.
    ...                Live: checks the same teaching empty state wherever the live account's Equipment notices or watch log is
    ...                empty (its own unit, not the mock's Spt Co); skips when neither is empty. Nothing is posted.
    [Tags]             spec:empty-states
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Check Live Teaching Empty States
    ELSE
        FOR    ${theme}    IN    light    dark
            Open E2E Desktop Browser    theme=${theme}    navigate_to=protected/equipment/notices
            Verify Role Element Visible    heading    No notices yet    within=[data-slot="empty-state"]
            Verify Element Contains Text    [data-slot="empty-state"]    tells everyone in your unit at once
            ${guide_href}=    Get Role Element Attribute    link    Read the guide: notices    href    within=[data-slot="empty-state"]
            Should Match Regexp    ${guide_href}    docs/journeys/J10-navigation-today-notices/index\\.html$
            ${post_class}=    Get Role Element Attribute    button    Post the first notice    class    within=[data-slot="empty-state"]
            Should Contain    ${post_class}    gl:bg-primary
            Run Accessibility Audit    include_selector=main
            Verify No Horizontal Overflow
            Click Role Element    button    Post the first notice    within=[data-slot="empty-state"]
            Verify Element Contains Text    main    Post a notice

            Goto E2E App    protected/watchlog/view
            Select From List By Label    xpath://main//select    Spt Co
            Verify Role Element Visible    heading    Nothing logged in the last 24 hours    within=[data-slot="empty-state"]
            Verify Element Contains Text    [data-slot="empty-state"]    the unit's record of the watch
            Verify Role Element Visible    link    Read the guide: the watch log    within=[data-slot="empty-state"]
            ${add_class}=    Get Role Element Attribute    link    Add the first entry    class    within=[data-slot="empty-state"]
            Should Contain    ${add_class}    gl:bg-primary
            Run Accessibility Audit    include_selector=main
            Verify No Horizontal Overflow
            Click Role Element    link    Add the first entry    within=[data-slot="empty-state"]
            Wait For Url Pattern    /protected/watchlog/create$
            Close E2E Browser
        END
    END

# ==============================================================================
# watch-map-today.spec.ts (Dual-mode bell footer + mock-only map/tour ordering)
# ==============================================================================
Notifications Bell Footer Links To Unit Notices
    [Documentation]    Port of watch-map-today.spec.ts: clicking Notifications bell shows Unit notices link
    ...                which navigates to /protected/notifications/unit.
    [Tags]             spec:watch-map-today
    Open E2E Desktop Browser    navigate_to=protected/today
    Click Role Element    button    /^Notifications/    within=header, [role="banner"]
    Click Role Element    link    Unit notices
    Wait For Url Pattern    /protected/notifications/unit

Watch Officer Map Shows Moving Now Without Weather And First Sign-In Offers Tour Before Whats New
    [Documentation]    Port of watch-map-today.spec.ts (desktop 1440):
    ...                (1) Watch officer sees Moving now chip on map with weather off by default;
    ...                (2) First sign-in offers First-hour tour first and holds What's new until declined.
    [Tags]             mock_only    spec:watch-map-today
    Require Mock Mode    Needs the mock's seeded roles and Today job (gladm.mock.extraRoles WATCHOFFICER, today job coc), fixed map tiles, and the mock user's unseen first-hour-tour / What's new state; the live account's roles and onboarding state are fixed.
    Open E2E Desktop Browser    today_job=coc    extra_roles=${WATCH_EXTRA_ROLES}    fixed_map_tiles=${True}    navigate_to=protected/map
    Verify Role Element Visible    button    /^Moving now \\(\\d+\\)/    timeout=20
    Verify Element Does Not Contain Text    body    Weather key:
    Click Role Element    button    /^Moving now \\(\\d+\\)/
    Wait Until Element Is Visible    css:[data-slot="mover-row"], [data-slot="out-row"]    timeout=15s
    Close E2E Browser

    Open E2E Desktop Browser    first_hour_tour_offered=${False}    whats_new_seen=${NONE}    navigate_to=protected/today
    Verify Role Element Visible    dialog    New to GLADM?    timeout=15
    Sleep    3.5s
    ${wn_count}=    Count Role Elements    dialog    What's new in GLADM
    Should Be Equal As Integers    ${wn_count}    0
    Click Role Element    button    No thanks    within=[role="dialog"]
    Verify Role Element Visible    dialog    What's new in GLADM    timeout=15

*** Keywords ***
Trigger Visibility Check For Update Bar
    [Documentation]    Dispatches visibilitychange to trigger version.json check and verifies GLADM was updated bar.
    Execute Javascript    document.dispatchEvent(new Event('visibilitychange'));
    Verify Element Contains Text    [data-slot="app-update"]    GLADM was updated    timeout=3

Check Classification Banners At Size
    [Documentation]    Mock: the banners carry the MOCK text; live: the same centering checks on the site's real banners.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser
    Set Viewport Size    ${width}    ${height}
    Goto E2E App    protected/today
    Verify Classification Banners Centered    expect_mock_text=${is_mock}
    Goto E2E Public Page    forgot-password
    Verify Classification Banners Centered    expect_mock_text=${is_mock}

Check Notification Settings Shows Own-Time Default Inline Saved Today Hidden Kind And Reset Undo
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Check Live Notification Settings Structure    ${width}    ${height}
        RETURN
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    timezone_id=America/Los_Angeles    navigate_to=protected/settings/notifications
    Verify Role Element Visible    heading    Notifications    level=1

    ${send_at_text}=    Execute Javascript
    ...    const s = document.querySelector('select[aria-label="Send at"], select');
    ...    const opt = s ? s.querySelector('option:checked') : null;
    ...    return opt ? opt.textContent.trim() : '';
    Should Match Regexp    ${send_at_text}    ^1[34]00Z$
    ${zulu_note}=    Execute Javascript
    ...    const re = /^Times are Zulu\\. The default, 1[34]00Z, is 0600 on this device\\./;
    ...    return Array.from(document.querySelectorAll('body *')).some(e => e.getClientRects().length > 0 && re.test(e.textContent.replace(/\\s+/g, ' ').trim()));
    Should Be True    ${zulu_note}    msg=The "Times are Zulu. The default, 1300Z/1400Z, is 0600 on this device." note is not shown.

    Click Role Element    switch    Finish and submit
    Verify Role Element Visible    switch    Finish and submit    checked=${False}
    Verify Element Contains Text    [data-slot="notif-saved"]    Saved.
    ${saved_count}=    Execute Javascript    return document.querySelectorAll('[data-slot="notif-saved"]').length;
    Should Be Equal As Integers    ${saved_count}    1

    ${toggle}=    Wait For Role Element    switch    Finish and submit
    ${inline}=    Execute Javascript
    ...    const row=arguments[0].closest('li'), saved=row?.querySelector('[data-slot="notif-saved"]');
    ...    if (!saved) return false;
    ...    const box=row.getBoundingClientRect(), mark=saved.getBoundingClientRect(); return mark.top >= box.top - 1 && mark.bottom <= box.bottom + 1;
    ...    ARGUMENTS    ${toggle}
    Should Be True    ${inline}

    # Client-side navigate to Today to keep in-memory MSW state
    Execute Javascript
    ...    history.pushState({}, '', '/sgen-tcp/protected/today');
    ...    dispatchEvent(new PopStateEvent('popstate', { state: {} }));
    Verify Element Contains Text    [data-slot="today-waiting-hidden"]    1 more (Finish and submit) is hidden by your notification settings.
    Click Role Element    link    notification settings    within=[data-slot="today-waiting-hidden"]
    Wait For Url Pattern    settings/notifications#notif-submit$
    Verify Role Element Focused    switch    Finish and submit

    Click Role Element    switch    E-mail me a daily summary
    Click Role Element    button    Reset to defaults
    Verify Role Element Visible    alertdialog    Reset notification settings?
    Verify Element Contains Text    [role="alertdialog"]    its time back at 1[34]00Z    is_regex=${True}
    Click Role Element    button    Reset    within=[role="alertdialog"]
    Verify Role Element Visible    switch    Finish and submit    checked=${True}
    Verify Role Element Visible    switch    E-mail me a daily summary    checked=${False}

    Click Role Element    button    Undo
    Verify Role Element Visible    switch    Finish and submit    checked=${False}
    Verify Role Element Visible    switch    E-mail me a daily summary    checked=${True}
    Verify No Horizontal Overflow

Check Whats New Popup Shows Highlights Once Filters Full Page And Opens After App Update
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Check Live Whats New Full Page Filters    ${width}    ${height}
        RETURN
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    whats_new_seen=${NONE}    navigate_to=protected/today
    Verify Role Element Visible    dialog    What's new in GLADM    timeout=15
    Verify Element Contains Text    [data-slot="change-why"]    Why it helps:
    Verify Role Element Focused    button    Got it    within=[role="dialog"]
    Click Role Element    link    See everything that changed    within=[role="dialog"]
    Wait For Url Pattern    /protected/help/whats-new#release-
    Verify Role Element Visible    heading    What's new    level=1
    Verify Role Element Hidden    dialog    What's new in GLADM

    Fill Role Element    searchbox    Search changes    export
    Verify Element Contains Text    main    \\d+ changes? found    is_regex=${True}
    Click Role Element    radio    Fixed
    Fill Role Element    searchbox    Search changes    zzzz no such change
    Verify Role Element Visible    heading    No change matches 'zzzz no such change'
    Click Role Element    button    Show all changes

    # Verify update bar flow with mock deployed version
    Close E2E Browser
    Open E2E Desktop Browser    width=${width}    height=${height}    whats_new_seen=${ALL_SEEN}    extra_roles=${TESTER_LEAD_ROLES}    navigate_to=protected/today
    Set LocalStorage Item    ${MOCK_DEPLOYED_VERSION_KEY}    f00dfeed
    Wait Until Keyword Succeeds    30s    1s    Trigger Visibility Check For Update Bar
    Set LocalStorage On Init    ${WHATS_NEW_SEEN_KEY}    2026-10-16-27
    Click Role Element    button    Reload    within=[data-slot="app-update"]
    Wait For App Shell
    Verify Role Element Visible    dialog    What's new in GLADM    timeout=30
    Verify Element Contains Text    [role="dialog"]    since you last looked
    ${link}=    Wait For Role Element    link    /^Show me: /    within=[role="dialog"]
    ${target}=    Execute Javascript    return arguments[0].pathname;    ARGUMENTS    ${link}
    Click Element    ${link}
    Verify Role Element Hidden    dialog    What's new in GLADM
    ${target_pattern}=    Regexp Escape    ${target}
    Wait For Url Pattern    ${target_pattern}([?#].*)?$

Check Command Palette On The Map Opens Red Beach Pin And Tracked LCAC Card
    [Arguments]    ${width}    ${height}
    Require Mock Mode    Needs the mock's map fixtures (place Red Beach id 900000027, tracked craft LCAC 91) and fixed map tiles; the live site's places and tracked craft are unknown.
    Open E2E Desktop Browser    width=${width}    height=${height}    fixed_map_tiles=${True}    navigate_to=protected/apps/watch
    Wait For Url Pattern    /protected/today

    Open Command Palette With Button
    ${palette}=    Wait For Role Element    dialog    Search
    Fill Role Element    combobox    ${NONE}    red beach    within=${palette}
    ${group}=    Wait For Role Element    group    On the map    within=${palette}
    Click Role Element    option    /Red Beach, MCB Camp Pendleton/    within=${group}
    Verify Role Element Hidden    dialog    Search
    Wait For Url Pattern    /protected/map\\?.*focus=place(%3A|:)900000027
    Verify Role Element Visible    region    Place: Red Beach, MCB Camp Pendleton    timeout=20
    Verify Element Contains Text    [data-slot="ops-pin"]    Red Beach, MCB Camp Pendleton
    Verify No Horizontal Overflow

    Open Command Palette With Button
    ${palette}=    Wait For Role Element    dialog    Search
    Fill Role Element    combobox    ${NONE}    LCAC 91    within=${palette}
    ${group}=    Wait For Role Element    group    On the map    within=${palette}
    Verify Role Element Visible    option    within=${group}    timeout=15
    Press Key Combo    Enter
    Verify Role Element Hidden    dialog    Search
    Wait For Url Pattern    focus=(asset|tracked)
    Verify Role Element Visible    dialog    /LCAC/    timeout=20
    Wait Until Page Does Not Contain Element    css:[data-slot="ops-pin"]    timeout=10s

# ==============================================================================
# Live-mode helpers (read-only on the live site; no fixture records)
# ==============================================================================
Live Route Should Have Settled
    [Documentation]    Returns 'denied' when GLADM shows its access-denied page, 'ok' once the path matches ${path_regex}
    ...                and the page has a main landmark; fails meanwhile.
    [Arguments]    ${path_regex}
    ${state}=    Execute Javascript
    ...    const hs = [...document.querySelectorAll('h1')];
    ...    if (hs.some((h) => /is not available to you|can.t open this page/.test(h.textContent || ''))) return 'denied';
    ...    return new RegExp(arguments[0]).test(location.pathname + location.search) && document.querySelector('main') ? 'ok' : '';
    ...    ARGUMENTS    ${path_regex}
    Should Not Be Empty    ${state}
    RETURN    ${state}

Check Live Whats New Full Page Filters
    [Documentation]    Live: the What's new page's search, Fixed filter, no-match state and Show all changes (release notes
    ...                ship with the app, so the search finds them on any site).
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    width=${width}    height=${height}    navigate_to=protected/help/whats-new
    Verify Role Element Visible    heading    What's new    level=1
    Fill Role Element    searchbox    Search changes    export
    Verify Element Contains Text    main    \\d+ changes? found    is_regex=${True}
    Click Role Element    radio    Fixed
    Fill Role Element    searchbox    Search changes    zzzz no such change
    Verify Role Element Visible    heading    No change matches 'zzzz no such change'
    Click Role Element    button    Show all changes
    Verify Role Element Hidden    heading    No change matches 'zzzz no such change'

Live Send At Should Be In Zulu
    ${send_at_text}=    Execute Javascript
    ...    const s = [...document.querySelectorAll('main select')].find((x) => /\\d{4}Z/.test((x.querySelector('option:checked') || {}).textContent?.trim() || ''));
    ...    return s ? s.querySelector('option:checked').textContent.trim() : '';
    Should Match Regexp    ${send_at_text}    \\b\\d{4}Z\\b
    RETURN    ${send_at_text}

Check Live Notification Settings Structure
    [Documentation]    Live, read-only: heading, at least one switch, the daily-summary switch, Send at in Zulu with its note,
    ...                and Reset to defaults offered. Nothing is toggled or reset (the settings are saved on the server).
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    width=${width}    height=${height}    timezone_id=America/Los_Angeles    navigate_to=protected/settings/notifications
    ${state}=    Wait Until Keyword Succeeds    30s    500ms    Live Route Should Have Settled    /protected/settings/notifications
    Skip If    $state == 'denied'    Notification settings are not available to the live account (GLADM shows its access-denied page).
    Verify Role Element Visible    heading    Notifications    level=1
    Verify Role Element Visible    switch    E-mail me a daily summary
    ${switches}=    Count Role Elements    switch    within=main
    Should Be True    ${switches} >= 1
    # Live: GLADM writes "1400Z", "0600 local (1400Z)" or "1400Z (0600 local)", following the unit's zone. The
    # Send at box fills in once the saved settings load: wait for it rather than reading it at once.
    ${send_at_text}=    Wait Until Keyword Succeeds    20s    500ms    Live Send At Should Be In Zulu
    ${zone_note}=    Execute Javascript
    ...    const s = [...document.querySelectorAll('main select')].find((x) => /\\d{4}Z/.test((x.querySelector('option:checked') || {}).textContent || ''));
    ...    const ids = (s && s.getAttribute('aria-describedby') || '').split(/\\s+/).filter(Boolean);
    ...    return ids.map((id) => (document.getElementById(id) || {}).textContent || '').join(' ').trim();
    Log    Send at note: ${zone_note}
    ${says_zulu}=    Evaluate    re.search(r'Times are Zulu[.]|Z is Zulu[.]', $zone_note) is not None    modules=re
    IF    not ${says_zulu}
        # The times themselves are checked as Zulu above; only the wording of the note differs on the live build.
        Awaiting Feedback    The Send at note does not say the times are Zulu (live build): "${zone_note}"
    END
    Verify Role Element Visible    button    Reset to defaults
    Verify No Horizontal Overflow

Live Empty State Or List Should Show
    [Documentation]    Returns 'denied', 'empty' (a teaching empty state is shown) or 'list' once the page has settled.
    [Arguments]    ${path_regex}
    ${state}=    Live Route Should Have Settled    ${path_regex}
    IF    $state == 'denied'
        RETURN    denied
    END
    ${kind}=    Execute Javascript
    ...    if (document.querySelector('main [data-slot="empty-state"]')) return 'empty';
    ...    return document.querySelector('main ul li, main table tbody tr, main article, main [role="listitem"]') ? 'list' : '';
    Should Not Be Empty    ${kind}
    RETURN    ${kind}

Get Live Page Content Kind
    [Arguments]    ${path_regex}
    ${status}    ${kind}=    Run Keyword And Ignore Error    Wait Until Keyword Succeeds    30s    500ms    Live Empty State Or List Should Show    ${path_regex}
    IF    $status != 'PASS'
        RETURN    unknown
    END
    RETURN    ${kind}

Check Live Teaching Empty States
    [Documentation]    Live: for each theme, checks Equipment notices and the watch log for the live account's own unit and,
    ...                where one is empty, its teaching empty state (copy, guide link, primary action, WCAG, no overflow).
    ...                Following the primary action only opens the new-notice / new-entry form; nothing is posted.
    ${checked}=    Set Variable    ${0}
    FOR    ${theme}    IN    light    dark
        Open E2E Desktop Browser    theme=${theme}    navigate_to=protected/equipment/notices
        ${kind}=    Get Live Page Content Kind    /protected/equipment/notices
        IF    $kind == 'empty'
            ${checked}=    Evaluate    ${checked} + 1
            Verify Role Element Visible    heading    No notices yet    within=[data-slot="empty-state"]
            Verify Element Contains Text    [data-slot="empty-state"]    tells
            ${guide_href}=    Get Role Element Attribute    link    Read the guide: notices    href    within=[data-slot="empty-state"]
            Should Match Regexp    ${guide_href}    docs/journeys/J10-navigation-today-notices/index\\.html$
            Run Accessibility Audit    include_selector=main
            Verify No Horizontal Overflow
            ${can_post}=    Count Role Elements    button    Post the first notice    within=[data-slot="empty-state"]
            IF    ${can_post} > 0
                Click Role Element    button    Post the first notice    within=[data-slot="empty-state"]
                Verify Element Contains Text    main    Post a notice
            END
        END

        Goto E2E App    protected/watchlog/view
        ${kind}=    Get Live Page Content Kind    /protected/watchlog/view
        IF    $kind == 'empty'
            ${checked}=    Evaluate    ${checked} + 1
            Verify Role Element Visible    heading    Nothing logged in the last 24 hours    within=[data-slot="empty-state"]
            Verify Element Contains Text    [data-slot="empty-state"]    the unit's record of the watch
            Verify Role Element Visible    link    Read the guide: the watch log    within=[data-slot="empty-state"]
            Run Accessibility Audit    include_selector=main
            Verify No Horizontal Overflow
            ${can_add}=    Count Role Elements    link    Add the first entry    within=[data-slot="empty-state"]
            IF    ${can_add} > 0
                ${add_class}=    Get Role Element Attribute    link    Add the first entry    class    within=[data-slot="empty-state"]
                Should Contain    ${add_class}    gl:bg-primary
                Click Role Element    link    Add the first entry    within=[data-slot="empty-state"]
                Wait For Url Pattern    /protected/watchlog/create$
            END
        END
        Close E2E Browser
    END
    Skip If    ${checked} == 0    Neither Equipment notices nor the watch log is empty (or open) for the live account, so there is no teaching empty state to check.

First Palette Option Should Start With
    [Documentation]    The palette's first option's accessible name (its aria-label, else its text) starts with ${text}.
    [Arguments]    ${text}
    ${name}=    Execute Javascript
    ...    const o = document.querySelector('[role=dialog] [role=option]');
    ...    return o ? (o.getAttribute('aria-label') || o.innerText || '').replace(/\\s+/g, ' ').trim() : '';
    Should Start With    ${name}    ${text}

First Palette Option Should Be Highlighted
    Element Attribute Value Should Be    css:[role=dialog] [role=option]    aria-selected    true

Palette List Should Be At The Top
    ${top}=    Execute Javascript    return document.querySelector('[role=dialog] [role=listbox]').scrollTop;
    Should Be Equal As Numbers    ${top}    0    The list stayed scrolled down (${top}px) after the search changed.
