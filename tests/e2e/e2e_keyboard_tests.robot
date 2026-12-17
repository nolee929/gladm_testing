*** Settings ***
Documentation     WP-15 Cross-cutting UI (layout, keyboard, wording), keyboard part (E2E Test Port Tracker, tag wp-15).
...               Ported from gladm/ui/e2e/keyboard.spec.ts: WCAG 2.2 by keyboard only (Tab, Shift+Tab, Enter, Space, the
...               arrows, Escape and typing; no mouse). At every focus stop the walk (resources/KeyboardWalk.py, the spec's
...               checker) reads, in the page: a focus ring of at least 2 px at 3:1 against its background (2.4.7, 2.4.13)
...               and the focused element not hidden under the top bar, bottom tabs, a footer or a toast (2.4.11). Every
...               dialog, sheet and menu keeps focus inside while open and gives it back to its opener on Escape (2.1.2,
...               2.4.3); 3.3.7 Redundant Entry is spot-checked in the TCPT wizards; 2.5.7 Dragging Movements on three maps;
...               3.2.6 Consistent Help (Gunny in the same place on every page).
...               Sizes as the spec: 1440 x 900 and 390 x 844, both in desktop Chromium (no touch), for the frame, the TCPT
...               flows and the toasts and maps; the other apps at 1440, and at 390 only the forms used on a phone (watch
...               log entry, MEDEVAC, LOGSTAT report) and Consistent Help. The steps are in resources/e2e_keyboard_steps.resource.
...               The other cross-cutting specs of WP-15 are in e2e_cross_cutting_ui_tests.robot. The journeys (J10
...               navigation, J01/J16 requests, J02 missions) and the WP-01..WP-11 suites drive these pages with clicks;
...               none walks them by keyboard, so nothing here repeats them.
...               Targets: the walks run on the local stack and live where they only read; a walk that writes (submit,
...               save, approve, acknowledge, create a mission, add loads and crews, log an entry, submit a LOGSTAT, save
...               an ammunition requirement, run a War Reserve plan, save a user's roles) writes on the local stack (and
...               deletes or takes back what it made where GLADM allows: requests, missions, ammunition requirements, the
...               role given; a watch log entry, a LOGSTAT report and a War Reserve run stay) and on live walks up to the
...               write and stops (Kb Live Stops Here), or leaves its dialog with Escape and goes on.
...               Live mode is read-only: every live test blocks the writes of these flows (${KB_WRITES}, non-GET only)
...               and ends by checking that none was tried. The live account's own data: the first request offering
...               Approve, Acknowledge or Forward, the first TMR to plan, the first LogC2 order, the first Future ops plan;
...               a test skips when the account has no such record or cannot open the page. Mock ids (7101, 6005, 6003,
...               501, FRAGORD 02, user 11, M18890, Native Fury 26) are used in mock mode only.
...               The site's simplified menu (enableSimplifiedNavigation) is a site-wide switch: on local and live the page
...               is answered with it on or off by a script in the page (nothing is changed on the server).
...               Not on local: Gunny (no AI assistant there), so the Gunny walk and Consistent Help skip; Future ops (no
...               back end). ARG presence and Plan the offload skip where the unit has no presence or landing plan (the
...               local seed has none).
...               Not ported: WebKit (the spec runs Chromium only: WebKit's Tab skips links).
Resource          ../../resources/e2e_keyboard_steps.resource
Test Teardown     Kb Teardown
Test Tags         e2e    e2e_cross_cutting_ui    wp-15    spec:keyboard

*** Test Cases ***
# ==============================================================================
# The frame: Today, All apps, the menu, Search, the account menu, Gunny, Consistent Help
# ==============================================================================
Keyboard Skip Link All Apps Search And Account Menu At 1440
    Check Frame Walk    1440

Keyboard Skip Link All Apps Search And Account Menu At 390
    Check Frame Walk    390

Keyboard Gunny Opens And Closes And Focus Comes Back At 1440
    Check Gunny Walk    1440

Keyboard Gunny Opens And Closes And Focus Comes Back At 390
    Check Gunny Walk    390

Keyboard Default Menu Opens A Section And A Page At 1440
    Check Menu Walk    1440    ${False}

Keyboard Default Menu Opens A Section And A Page At 390
    Check Menu Walk    390    ${False}

Keyboard Simplified Menu Opens A Section And A Page At 1440
    Check Menu Walk    1440    ${True}

Keyboard Simplified Menu Opens A Section And A Page At 390
    Check Menu Walk    390    ${True}

Keyboard Consistent Help Gunny In The Same Place On Every Page At 1440
    Check Consistent Help    1440    tcpt

Keyboard Consistent Help Gunny In The Same Place On Every Page At 390
    Check Consistent Help    390    tcpt

# ==============================================================================
# TCPT flows: new TMR, new LSR from a file, approve / acknowledge / forward, dispatch
# ==============================================================================
Keyboard A New TMR From What To Submit At 1440
    [Documentation]    Local: the TMR is saved and submitted, then deleted. Live: stops before Save and submit.
    Check New TMR Walk    1440

Keyboard A New TMR From What To Submit At 390
    Check New TMR Walk    390

Keyboard A New LSR With Add Lines From A File Saved As A Draft At 1440
    [Documentation]    Local: the draft is saved, then deleted. Live: stops before Save draft.
    Check New LSR Walk    1440

Keyboard A New LSR With Add Lines From A File Saved As A Draft At 390
    Check New LSR Walk    390

Keyboard Approve An LSR Acknowledge And Forward A TMR At 1440
    [Documentation]    Local: an LSR and a TMR of the test's own (approved and acknowledged, then deleted or canceled);
    ...                Forward is opened and left with Escape. Live: the account's first LSR offering Approve and first TMR
    ...                offering Acknowledge; each dialog is walked and left with Escape (nothing approved or acknowledged).
    Check Approve Acknowledge Forward Walk    1440

Keyboard Approve An LSR Acknowledge And Forward A TMR At 390
    Check Approve Acknowledge Forward Walk    390

Keyboard Dispatch Add A Truck And Assign Drivers At 1440
    [Documentation]    Local: a mission of the test's own (deleted after). Live: stops before Create mission.
    Check Dispatch Walk    1440

Keyboard Dispatch Add A Truck And Assign Drivers At 390
    Check Dispatch Walk    390

# ==============================================================================
# Toasts and maps
# ==============================================================================
Keyboard Toasts One Tab Stop Spread Tab On And Escape At 1440
    [Documentation]    The toasts come from adding loads and crews to a new mission. Local: the mission is deleted after.
    ...                Live: stops before Create mission.
    Check Toasts Walk    1440

Keyboard Toasts One Tab Stop Spread Tab On And Escape At 390
    Check Toasts Walk    390

Keyboard Operations Map Moves Without Dragging At 1440
    Check Operations Map Walk    1440

Keyboard Operations Map Moves Without Dragging At 390
    Check Operations Map Walk    390

Keyboard TMR Route Preview And Route Planner Maps Move Without Dragging At 1440
    [Documentation]    The TMR is never saved.
    Check Route Maps Walk    1440

Keyboard TMR Route Preview And Route Planner Maps Move Without Dragging At 390
    Check Route Maps Walk    390

# ==============================================================================
# The other apps: LogC2, Watch floor, Supply, War Reserve, Future ops, MEU/ARG, Admin
# ==============================================================================
Keyboard LogC2 Tiles And Reading An Order At 1440
    [Documentation]    Pins are kept in the browser. The order's Cancel order is opened and left with Escape. Local and live:
    ...                the unit's first order (mock: FRAGORD 02).
    Check LogC2 Walk

Keyboard Watch Floor A Watch Log Entry Then The Log At 1440
    [Documentation]    Local: the entry is logged (watch log entries cannot be deleted; it stays). Live: stops before Add to
    ...                the log.
    Check Watch Entry Walk    1440

Keyboard Watch Floor A Watch Log Entry Then The Log At 390
    Check Watch Entry Walk    390

Keyboard Watch Floor A MEDEVAC 9-Line Its Map Pick And Back At 1440
    [Documentation]    Nothing is sent.
    Check MEDEVAC Walk    1440

Keyboard Watch Floor A MEDEVAC 9-Line Its Map Pick And Back At 390
    Check MEDEVAC Walk    390

Keyboard Supply A LOGSTAT Report Review Back To Edit And Submit At 1440
    [Documentation]    Local: the report is submitted (it stays, as any LOGSTAT). Live: stops before Submit.
    Check LOGSTAT Report Walk    1440

Keyboard Supply A LOGSTAT Report Review Back To Edit And Submit At 390
    Check LOGSTAT Report Walk    390

Keyboard Supply Tick Red Items And Request Resupply And An Ammunition Requirement At 1440
    [Documentation]    Request resupply opens a new request that is never saved. Local: the ammunition requirement is saved
    ...                and deleted after. Live: stops before Save requirement.
    Check Resupply And Ammunition Walk

Keyboard War Reserve Scope Bar Location Tree How And Run Plan At 1440
    [Documentation]    The practice assessment STEEL RESERVE 27. Local: the plan is run. Live: stops before Run plan.
    Check War Reserve Walk

Keyboard Future Ops Plan Window COA Compare And Hand-Off At 1440
    [Documentation]    Nothing is saved (Add a COA's form is opened and left).
    Check Future Ops Walk

Keyboard MEU ARG Presence And Planning The Offload At 1440
    [Documentation]    Plan the offload makes the offload's waves (a server write): local and mock only; live stops before it.
    Check MEU ARG Walk

Keyboard Admin A User's Roles And Unit And Data Feeds At 1440
    [Documentation]    Local: a seeded (non-demo) user is given Safety manager, which the teardown takes back; when demo.all
    ...                sees no such user (the local seed lists only demo.* logins), a demo user's roles dialog is walked and
    ...                left with Escape instead. The move to another unit is opened and left with Escape, never confirmed
    ...                (the mock refuses it). Live: the roles dialog is walked and left with Escape (nothing saved).
    Check Admin Walk

Keyboard Consistent Help Gunny In The Same Place In Every App At 1440
    Check Consistent Help    1440    apps

Keyboard Consistent Help Gunny In The Same Place In Every App At 390
    Check Consistent Help    390    apps

*** Keywords ***
# ------------------------------------------------------------------------------
# The frame
# ------------------------------------------------------------------------------
Check Frame Walk
    [Arguments]    ${width}
    Open Kb Page    protected/today    ${width}
    Wait Until Element Is Visible    css:main [data-slot=home-all-apps]    timeout=30s
    Walk At    skip link
    Walk Press    Tab
    ${skip}=    Create Dictionary    role=link    name=Skip to main content
    Walk Focus Should Be On    ${skip}
    Walk Press    Enter
    Wait Until Keyword Succeeds    10s    200ms    Focus Should Be In Main

    Walk At    All apps
    Walk Tab To    css:main [data-slot=home-all-apps]
    Walk Go    Enter    /protected/apps
    Walk At    apps: open TCPT
    ${tcpt}=    Create Dictionary    role=link    name=/^TCPT/    within=main
    Walk Tab To    ${tcpt}
    Walk Go    Enter    /protected/today

    Walk At    Search
    Walk Tab To    ${KB_SEARCH}    back=${True}
    Walk Press    Enter
    ${palette}=    Create Dictionary    role=dialog    name=Search    exact=${True}
    Kb Element    ${palette}
    Walk Type    requests
    Walk Press    ArrowDown
    Walk Expect Modal Cycle    ${palette}    ${KB_SEARCH}

    Walk At    account menu
    Walk Tab To    ${KB_ACCOUNT}
    Walk Press    Enter
    Verify Role Element Visible    menu
    Walk Press    ArrowDown
    Walk Press    ArrowDown
    Walk Press Only    Escape
    Verify Role Element Hidden    menu
    Walk Focus Should Be On    ${KB_ACCOUNT}
    Kb Done

Kb Box Should Be Ticked
    [Documentation]    A tick box (a native checkbox, or a role=checkbox button with aria-checked) is ticked.
    [Arguments]    ${el}
    Wait Until Keyword Succeeds    5s    200ms    Kb Box Is Ticked    ${el}

Kb Box Is Ticked
    [Arguments]    ${el}
    ${on}=    Execute Javascript    const e = arguments[0]; return e.checked === true || e.getAttribute('aria-checked') === 'true' || e.getAttribute('data-state') === 'checked';    ARGUMENTS    ${el}
    Should Be True    ${on}    The box was not ticked by Space.

Kb Find Watch Entry
    [Documentation]    The watch log's entry named ${title}, paging on with Next (up to 10 pages) when it is not on this page.
    [Arguments]    ${title}
    FOR    ${i}    IN RANGE    10
        ${found}=    Run Keyword And Return Status    Wait For Role Element    article    ${title}    exact=${True}    timeout=5
        IF    ${found}    BREAK
        ${next}=    Run Keyword And Return Status    Wait For Role Element    button    Next    exact=${True}    within=[aria-label="Watch log pages"]    timeout=2
        IF    not ${next}    BREAK
        ${btn}=    Wait For Role Element    button    Next    exact=${True}    within=[aria-label="Watch log pages"]
        Click Element    ${btn}
    END
    ${entry}=    Wait For Role Element    article    ${title}    exact=${True}    timeout=10
    RETURN    ${entry}

Kb A Site DODIC
    [Documentation]    A DODIC from the site's ammunition catalogue (GET /logstat/definitions/suggest, class 5): A576 first.
    FOR    ${q}    IN    A576    A5    A    B    C    D    5.56    cartridge    grenade
        ${r}=    Api Call    GET    /logstat/definitions/suggest?q=${q}&limit=10&class=5
        ${codes}=    Evaluate    [x['dodic'] for x in ($r['body'] if isinstance($r['body'], list) else []) if x.get('dodic') and x.get('commodityClass', 5) == 5]
        IF    $codes    RETURN    ${codes}[0]
    END
    Skip    The site's ammunition catalogue has no DODIC to put on the requirement.

Kb First Order Link
    ${el}=    Execute Javascript    return [...document.querySelectorAll('main a[href*="/protected/logc2/orders/"]')].find(a => /[/]orders[/][0-9]+$/.test(new URL(a.href).pathname)) || null;
    Should Not Be Equal    ${el}    ${NONE}    No order link.
    RETURN    ${el}

Focus Should Not Be On Body
    ${where}=    Focus On Page
    Should Not Be Equal    ${where}    body    Focus fell to <body>.

Focus Should Be In Main
    ${in}=    Execute Javascript    const m = document.querySelector('main#main-content'); return !!m && m.contains(document.activeElement);
    Should Be True    ${in}    The skip link did not move focus into main.

Check Gunny Walk
    [Arguments]    ${width}
    Open Kb Page    protected/today    ${width}
    Skip Unless Gunny    ${width}
    Walk At    Gunny
    ${opener}=    Set Variable If    int($width) == 390    ${KB_ACCOUNT}    ${KB_GUNNY}
    Walk Tab To    ${opener}
    Walk Press    Enter
    IF    int($width) == 390
        ${item}=    Create Dictionary    role=menuitem    name=Gunny (AI assistant)    within=[role="menu"]
        Kb Element    ${item}
        FOR    ${i}    IN RANGE    12
            ${on}=    Walk Has Focus    ${item}
            IF    ${on}    BREAK
            Walk Press    ArrowDown
        END
        Walk Focus Should Be On    ${item}
        Walk Press    Enter
    END
    ${panel}=    Create Dictionary    role=dialog    name=Gunny    exact=${True}
    ${el}=    Kb Element    ${panel}
    Wait Until Keyword Succeeds    10s    200ms    Focus Should Be Inside    ${el}
    Walk Check
    Walk Type    How do I make a TMR?
    Walk Expect Modal Cycle    ${panel}    ${opener}    presses=6
    Kb Done

Focus Should Be Inside
    [Arguments]    ${el}
    IF    isinstance($el, str)
        ${el}=    Get WebElement    ${el}
    END
    ${in}=    Execute Javascript    return arguments[0].contains(document.activeElement);    ARGUMENTS    ${el}
    Should Be True    ${in}    Focus is not inside ${el}.

Check Menu Walk
    [Arguments]    ${width}    ${simplified}
    Open Kb Page    protected/today    ${width}    simplified=${simplified}
    ${kind}=    Set Variable If    ${simplified}    simplified    default
    Walk At    menu (${kind})
    IF    int($width) == 390
        ${more}=    Create Dictionary    role=button    name=More    exact=${True}    within=nav[aria-label="Main"]
        Walk Tab To    ${more}
        Walk Press    Enter
        ${sheet}=    Create Dictionary    role=dialog    name=Menu    exact=${True}
        Kb Element    ${sheet}
        Walk Expect Modal Cycle    ${sheet}    ${more}
    ELSE
        # The rail is one Tab stop; the arrows move along it (a roving tab stop).
        ${home}=    Create Dictionary    role=button    name=Home    exact=${True}    within=[data-slot=rail]
        ${requests}=    Create Dictionary    role=button    name=Requests    exact=${True}    within=[data-slot=rail]
        Walk Tab To    ${home}
        FOR    ${i}    IN RANGE    8
            ${on}=    Walk Has Focus    ${requests}
            IF    ${on}    BREAK
            Walk Press    ArrowDown
        END
        Walk Focus Should Be On    ${requests}
        IF    ${simplified}
            Walk Go    Enter    /protected/requests
        ELSE
            Walk Press    Enter
            Wait Until Element Is Visible    css:[data-slot=nav-flyout]    timeout=10s
            Wait Until Keyword Succeeds    10s    200ms    Focus Should Be Inside    css:[data-slot=nav-flyout]
            ${expanded}=    Execute Javascript    return document.activeElement && document.activeElement.getAttribute('aria-expanded');
            IF    $expanded == 'false'    Walk Press    Enter
            ${link}=    Wait For Role Element    link    within=[data-slot=nav-flyout]
            ${href}=    Execute Javascript    return new URL(arguments[0].href).pathname + new URL(arguments[0].href).search;    ARGUMENTS    ${link}
            Walk Tab To    ${link}    max=20
            ${pattern}=    Evaluate    re.escape($href)    modules=re
            Walk Go    Enter    ${pattern}
            Wait Until Element Is Not Visible    css:[data-slot=nav-flyout]    timeout=10s
            # Escape closes a flyout opened by keyboard and gives focus back to its rail button.
            ${rail_requests}=    Kb Element    ${requests}
            Focus Element By Script    ${rail_requests}
            Walk Press    Enter
            Wait Until Element Is Visible    css:[data-slot=nav-flyout]    timeout=10s
            Walk Press    Tab
            Walk Press Only    Escape
            Wait Until Element Is Not Visible    css:[data-slot=nav-flyout]    timeout=10s
            Walk Focus Should Be On    ${requests}
        END
    END
    Kb Done

Check Consistent Help
    [Documentation]    3.2.6: the help entry (desktop: Gunny in the top bar; phone: the account menu with its Gunny item) is
    ...                in the same place, measured from the top bar's right edge, on every page.
    [Arguments]    ${width}    ${set}
    IF    $set == 'tcpt'
        ${is_mock}=    Is Mock Mode
        ${request}=    Set Variable If    ${is_mock}    protected/requests/6005    ${NONE}
        @{pages}=    Create List    protected/today    protected/requests    protected/requests/new?type=TMR    protected/missions    protected/apps
        IF    $request is not None    Insert Into List    ${pages}    3    ${request}
        Open Kb Page    ${NONE}    ${width}
    ELSE
        @{pages}=    Create List    protected/apps/logc2    protected/logc2/orders    protected/logstat    protected/ammunition
        ...    protected/war-reserve/steel-reserve-27/requirements    protected/future-ops    protected/watchlog/view
        ...    protected/naval/presence    protected/admin/feeds
        Open Kb Page    ${NONE}    ${width}    extra_roles=["SystemSupportPersonnel", "MEFG4MANAGER"]
    END
    Goto E2E App    ${pages}[0]
    Skip Unless Gunny    ${width}
    IF    $set == 'tcpt' and $TARGET != 'mock'
        # Local and live: a request of the account's own (mock: TMR 6005).
        Goto E2E App    protected/requests?bin=all
        ${id}=    Wait Until Keyword Succeeds    20s    500ms    First Listed Request Id
        Insert Into List    ${pages}    3    protected/requests/${id}
    END
    ${places}=    Create List
    FOR    ${path}    IN    @{pages}
        Goto E2E App    ${path}
        ${entry}=    Set Variable If    int($width) == 390    ${KB_ACCOUNT}    ${KB_GUNNY}
        ${el}=    Kb Element    ${entry}    timeout=30
        Sleep    0.5s
        ${box}=    Element Box    ${el}
        IF    int($width) == 390
            Focus Element By Script    ${el}
            Walk Press Only    Enter
            Verify Role Element Visible    menuitem    Gunny (AI assistant)    within=[role="menu"]
            Walk Press Only    Escape
            Verify Role Element Hidden    menu
        END
        ${place}=    Evaluate    f"{round(int($width) - ($box['x'] + $box['width']))},{round($box['y'])}"
        Append To List    ${places}    ${path} ${place}
    END
    ${distinct}=    Evaluate    len(set(p.split(' ')[-1] for p in $places))
    Should Be Equal As Integers    ${distinct}    1    The help entry's place per page: ${places}
    Kb Writes Should Not Have Been Tried

First Listed Request Id
    ${id}=    Execute Javascript
    ...    const a = [...document.querySelectorAll('main a[href]')].map((x) => new URL(x.href).pathname.match(/\\/protected\\/requests\\/(\\d+)$/)).find(Boolean);
    ...    return a ? a[1] : null;
    Should Not Be Equal    ${id}    ${None}    No request is listed.
    RETURN    ${id}

# ------------------------------------------------------------------------------
# TCPT flows
# ------------------------------------------------------------------------------
Check New TMR Walk
    [Arguments]    ${width}
    Open Kb Page    protected/requests/new?type=TMR    ${width}
    Skip If Live Page Denied    New request
    Wizard Heading Should Be    What
    Walk At    TMR: What
    # 3.3.7: the supporting unit and the point of contact are filled in from what GLADM knows.
    ${unit}=    Wait For Role Element    combobox    /Supporting unit/
    Field Value Should Match    ${unit}    .+
    ${poc}=    Wait For Role Element    combobox    /Point of contact/
    Field Value Should Match    ${poc}    .+
    Kb Fill Phone If Empty
    Walk Next
    Walk At    TMR: Where and when
    Wizard Heading Should Be    Where and when
    Kb Pick Places
    # 3.3.7: the pickup and delivery points of contact are "Same as you", not asked again.
    Verify Element Contains Text    [data-testid="wizard-pickup-poc-same"]    Same as you
    Verify Element Contains Text    [data-testid="wizard-delivery-poc-same"]    Same as you
    Walk Next
    Walk At    TMR: Cargo
    Wizard Heading Should Be    Cargo
    ${catalog}=    Create Dictionary    role=combobox    name=Add cargo from the catalog    exact=${True}
    Walk Pick    ${catalog}    Meal    /Meal, Ready-to-Eat/    filled=${False}
    ${type}=    Wait For Role Element    combobox    /^Cargo Type/
    Field Value Should Be    ${type}    2
    Kb Next Until Check And Save    TMR    4
    Walk At    TMR: Check and save
    ${submit}=    Create Dictionary    role=button    name=Save and submit    exact=${True}
    Walk Tab To    ${submit}
    Kb Live Stops Here    Save and submit (POST /transportation-requests)
    Walk Press    Enter
    ${dialog}=    Create Dictionary    role=alertdialog    name=/^Submit .+\\?$/
    Kb Element    ${dialog}
    Walk Expect Trapped    ${dialog}
    ${dlg}=    Kb Element    ${dialog}
    ${yes}=    Create Dictionary    role=button    name=Submit    exact=${True}    within=${dlg}
    Walk Tab To    ${yes}
    Walk Go    Enter    /protected/requests/\\d+$
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Remember Created Record    request
    Kb Done

Check New LSR Walk
    [Arguments]    ${width}
    Open Kb Page    protected/requests/new?type=LSR&lines=file    ${width}
    Skip If Live Page Denied    New request
    Wizard Heading Should Be    What
    Walk At    LSR: Add lines from a file
    # 2.5.7: the drop zone has a button; Enter on it opens the file chooser (taken over here, so no window opens).
    Execute CDP Command    Page.setInterceptFileChooserDialog    ${{ {'enabled': True} }}
    ${choose}=    Create Dictionary    role=button    name=Choose the file    exact=${True}    within=[data-testid="line-file-panel"]
    Walk Tab To    ${choose}
    Walk Press Only    Enter
    Choose Walk File    [data-testid="line-file-panel"]    ${CALCULATOR_LSR_CSV}
    Verify Element Contains Text    [data-testid="line-file-review"]    calculator-lsr.csv: 8 lines to check.
    ${add}=    Create Dictionary    role=button    name=Add these 8 lines    exact=${True}    within=[data-testid="line-file-review"]
    Walk Tab To    ${add}
    Walk Press    Enter
    Verify Element Contains Text    [data-testid="line-file-panel"] [role="status"]    Added 8 lines from
    # Focus is not lost when the button it was on goes away.
    Walk Check
    Walk At    LSR: What
    Kb Fill Phone If Empty    back=${True}
    Walk Next
    Walk At    LSR: Where and when
    Kb Pick Places
    Walk Next
    Walk At    LSR: Line items
    Wizard Heading Should Be    Line items
    # 3.3.7: the file's 8 lines are here, not typed again.
    Css Count Should Be    [data-testid="line-item"]    8
    Kb Next Until Check And Save    LSR
    Walk At    LSR: Check and save
    ${save}=    Create Dictionary    role=button    name=Save draft    exact=${True}
    Walk Tab To    ${save}
    Kb Live Stops Here    Save draft (POST /transportation-requests)
    Walk Go    Enter    /protected/requests/\\d+/edit
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Remember Created Record    request
    Kb Done

Check Approve Acknowledge Forward Walk
    [Arguments]    ${width}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    # Approve (mock: LSR 7101 is Submitted; local: an LSR of the test's own, opened as demo.unitsupervisor).
    IF    ${is_live}
        Open Kb Page    ${NONE}    ${width}
        ${lsr}=    Open First Listed Request Where    LSR
        ...    return [...document.querySelectorAll('main [role=group][aria-label="Next steps"] button')].some((b) => /^Approve$/.test(b.innerText.trim()));
        ...    an Approve step for this account
    ELSE IF    ${is_mock}
        Open Kb Page    protected/requests/7101    ${width}
    ELSE
        ${tmr}=    Kb Prepare Approve And Acknowledge Records    ${width}
    END
    ${approve_btn}=    Create Dictionary    role=button    name=Approve    exact=${True}    within=main [role=group][aria-label="Next steps"]
    Kb Element    ${approve_btn}    timeout=30
    Walk At    Approve
    Walk Tab To    ${approve_btn}
    Walk Press    Enter
    ${approve}=    Create Dictionary    role=alertdialog    name=/^Approve /
    Kb Element    ${approve}
    # Escape leaves without approving, and focus goes back to Approve.
    Walk Expect Modal Cycle    ${approve}    ${approve_btn}
    Walk Press    Enter
    ${dlg}=    Kb Element    ${approve}
    ${why}=    Create Dictionary    role=textbox    name=/^Why are you approving/    within=${dlg}
    Walk Tab To    ${why}
    Walk Type    Stock checked, approved
    # Does it need transport? (8 Dec 2026; none on an older build): Tab reaches the group at its first answer, and
    # the arrow key picks "supply only", as a keyboard user answers a radio group.
    ${asked}=    Execute Javascript    return !!arguments[0].querySelector('[data-testid="lsr-needs-transport"]');
    ...    ARGUMENTS    ${dlg}
    IF    ${asked}
        ${build}=    Create Dictionary    role=radio    name=/^Yes: build the TMR now/    within=${dlg}
        Walk Tab To    ${build}
        Walk Press    ArrowDown
        ${only}=    Create Dictionary    role=radio    name=/^No: supply only/    within=${dlg}
        ${radio}=    Kb Element    ${only}
        Radio Should Be Checked By Element    ${radio}
    END
    ${yes}=    Create Dictionary    role=button    name=Approve    exact=${True}    within=${dlg}
    Walk Tab To    ${yes}
    IF    ${is_live}
        # Live: not approved; the dialog is left with Escape.
        Walk Expect Modal Cycle    ${approve}    ${approve_btn}    presses=0
    ELSE
        Walk Press    Enter
        Verify Role Element Hidden    alertdialog    /^Approve /    timeout=20
        Verify Role Element Visible    button    Assign to TMR    within=main [role=group][aria-label="Next steps"]    timeout=20
        # Focus is somewhere on the page after the dialog (not lost to <body>).
        Walk At    after Approve
        Walk Press    Tab
    END

    # Acknowledge and forward (mock: TMR 6005 is Submitted to the mock user's unit; local: a TMR of the test's own).
    IF    ${is_live}
        ${tmr}=    Open First Listed Request Where    TMR
        ...    return [...document.querySelectorAll('main [role=group][aria-label="Next steps"] button')].some((b) => /^Acknowledge/.test(b.innerText.trim()));
        ...    an Acknowledge step for this account
    ELSE IF    ${is_mock}
        Goto E2E App    protected/requests/6005
    ELSE
        Close E2E Browser
        Open Kb Page    protected/requests/${tmr}    ${width}
    END
    ${ack_btn}=    Create Dictionary    role=button    name=/^Acknowledge/    within=main [role=group][aria-label="Next steps"]
    Kb Element    ${ack_btn}    timeout=30
    Walk At    Acknowledge
    Walk Tab To    ${ack_btn}
    Walk Press    Enter
    ${ack}=    Create Dictionary    role=alertdialog
    ${dlg}=    Kb Element    ${ack}
    ${box}=    Create Dictionary    role=textbox    within=${dlg}
    Walk Tab To    ${box}
    Walk Type    Received, planning now
    ${yes}=    Create Dictionary    role=button    name=Acknowledge    exact=${True}    within=${dlg}
    Walk Tab To    ${yes}
    IF    ${is_live}
        Walk Expect Modal Cycle    ${ack}    ${ack_btn}    presses=0
    ELSE
        Walk Press    Enter
        Verify Role Element Hidden    alertdialog    timeout=20
    END

    Walk At    More actions: Forward
    ${more}=    Create Dictionary    role=button    name=/^More actions for /    within=main
    Walk Tab To    ${more}    back=${True}
    Walk Press    Enter
    ${menu}=    Wait For Role Element    menu
    ${forward_item}=    Create Dictionary    role=menuitem    name=/^Forward/    within=${menu}
    ${offered}=    Run Keyword And Return Status    Kb Element    ${forward_item}    timeout=3
    IF    not ${offered} and ${is_live}
        Walk Press Only    Escape
        Walk Problems Should Be Empty
        Kb Writes Should Not Have Been Tried
        Pass Execution    The live TMR offers no Forward before it is acknowledged (it is never acknowledged on live).
    END
    FOR    ${i}    IN RANGE    12
        ${on}=    Walk Has Focus    ${forward_item}
        IF    ${on}    BREAK
        Walk Press    ArrowDown
    END
    Walk Focus Should Be On    ${forward_item}
    Walk Press    Enter
    ${forward}=    Create Dictionary    role=alertdialog    name=/^Forward .* to another unit\\?$/
    ${dlg}=    Kb Element    ${forward}
    ${unit}=    Create Dictionary    role=combobox    name=/Forward to/    within=${dlg}
    Walk Tab To    ${unit}
    # Forward goes to the next higher UMCC, already chosen: nothing to type.
    ${unit_el}=    Kb Element    ${unit}
    IF    ${is_mock}
        Field Value Should Be    ${unit_el}    1st Distribution Support Battalion
    ELSE
        Field Value Should Match    ${unit_el}    .+
    END
    Walk Expect Trapped    ${forward}
    # Escape closes the list or the dialog: until the dialog is gone; focus returns to More actions. Never forwarded.
    Walk Expect Modal Cycle    ${forward}    ${more}    presses=0
    Kb Done

Kb Prepare Approve And Acknowledge Records
    [Documentation]    Local: demo.all makes a submitted TMR to its company (for Acknowledge) and a submitted LSR to 1st DSB,
    ...                then the browser signs in as demo.unitsupervisor at the LSR. Returns the TMR's id.
    [Arguments]    ${width}
    Open Kb Page    ${EMPTY}    ${width}
    ${tmr}=    Kb Make Submitted TMR
    ${mine}=    Set Variable    {"id": ${LOCAL_MY_UNIT_ID}}
    ${lsr}=    Create Local Request    ${LOCAL_LSR_TEMPLATE_ID}    30    Submitted    requestingUnit=${mine}    originatingUnit=${mine}
    ...    createdByUnit=${mine}    supportingUnit={"id": ${LOCAL_BATTALION_ID}}    lineItems=${LOCAL_MRE_LSR_LINES}
    Close E2E Browser
    Open Kb Page    protected/requests/${lsr}    ${width}    local_user=${LOCAL_SUPERVISOR_LOGIN}
    Note Login Switched For Cleanup
    RETURN    ${tmr}

Check Dispatch Walk
    [Arguments]    ${width}
    Kb Open New Mission    ${width}
    Kb Walk New Mission To Create
    Walk At    Add trucks
    Kb Add One Load
    Walk At    Assign drivers
    # Back up the page to it (focus is back on Add trucks, below it).
    Kb Crew The Load
    # The Next action panel (its heading is the next step once the crews are saved).
    Wait For Role Element    heading    /^Send for approval$/    timeout=20
    # Focus comes back to the page, not <body>, after the dialog.
    Walk At    after Assign drivers
    Walk Press    Tab
    Kb Done    ${width}

# ------------------------------------------------------------------------------
# Toasts and maps
# ------------------------------------------------------------------------------
Check Toasts Walk
    [Arguments]    ${width}
    Kb Open New Mission    ${width}
    Kb Walk New Mission To Create
    # Toasts from earlier steps go first: this test makes its own.
    Css Count Should Be    [data-sonner-toast]:not([data-removed="true"])    0    timeout=20s
    # The last control focus was on outside the toasts: where Escape must give it back.
    Execute Javascript
    ...    document.addEventListener('focusin', (e) => { if (!e.target.closest('[data-slot="toaster"]')) window.__beforeToasts = e.target; });
    ${front}=    Set Variable    css:[data-sonner-toast]:not([data-removed="true"])[data-front="true"]
    Walk At    Add trucks 1
    Kb Add One Load    back=${True}
    Wait Until Keyword Succeeds    15s    250ms    Page Should Contain Element
    ...    xpath://*[@data-sonner-toast and not(@data-removed="true")][contains(., "1 load added")]    limit=1
    Walk At    Toasts: Tab in, Escape
    # Tab on down the page reaches the toasts (after the page in the document): the newest one, with its ring.
    Walk Tab To    ${front}
    # One Tab stop for the toasts (the newest); spread out while focus is in them, so none hides another.
    Css Count Should Be    [data-sonner-toast][tabindex="0"]    1
    Css Count Should Be    [data-sonner-toast]:not([data-removed="true"])[data-expanded="false"]    0
    ${before}=    Get Element Count    css:[data-sonner-toast]:not([data-removed="true"])
    Walk Press    Escape
    Css Count Should Be    [data-sonner-toast]:not([data-removed="true"])    ${{ int($before) - 1 }}
    ${back}=    Back Where It Was
    Should Be True    ${back}    Escape on the toast did not give focus back to the control it came from.

    Walk At    Assign drivers
    Kb Crew The Load    check_change=${False}    trap=${False}
    Wait Until Keyword Succeeds    15s    250ms    Element Should Be Visible    xpath://*[@data-sonner-toast and not(@data-removed="true")][contains(., "Crews saved")]

    Walk At    Toasts: Tab on past them
    Walk Tab To    ${front}
    # The control focus came from (the listener goes on recording the controls focus reaches after the toasts).
    Execute Javascript    window.__cameFrom = window.__beforeToasts;
    # Tab on through the toasts' buttons and out: focus goes on, never back up the page (sonner's loop).
    FOR    ${i}    IN RANGE    10
        ${in}=    In Toaster
        IF    not ${in}    BREAK
        Walk Press    Tab    passing_body=${True}
    END
    ${in}=    In Toaster
    Should Not Be True    ${in}    Tab did not leave the toasts.
    ${back}=    Execute Javascript    return document.activeElement === window.__cameFrom && document.activeElement.tagName !== 'BODY';
    Should Not Be True    ${back}    Tab out of the toasts sent focus back to the control it came from (sonner's loop).
    # The stack closes up again once focus has left.
    Css Count Should Be    [data-sonner-toast]:not([data-removed="true"])[data-expanded="true"]    0
    Kb Done

In Toaster
    ${in}=    Execute Javascript    return !!(document.activeElement && document.activeElement.closest('[data-slot="toaster"]'));
    RETURN    ${in}

Back Where It Was
    ${back}=    Execute Javascript    return document.activeElement === window.__beforeToasts && document.activeElement.tagName !== 'BODY';
    RETURN    ${back}

Check Operations Map Walk
    [Arguments]    ${width}
    Open Kb Page    protected/map    ${width}
    Skip If Live Page Denied    the Operations map
    Wait For Map Styled
    Walk At    Operations map: Move the map
    Move Map By Buttons    main
    Walk At    Operations map: arrow keys on the map
    Walk Tab To    css:main .maplibregl-canvas    back=${True}    max=200
    ${before}=    Map View
    Walk Press    ArrowRight
    Wait Until Keyword Succeeds    5s    200ms    Map Should Have Moved    ${before}    Move right
    Map Controls Should Wear The Theme    main
    Kb Done

Check Route Maps Walk
    [Arguments]    ${width}
    Open Kb Page    protected/requests/new?type=TMR    ${width}
    Skip If Live Page Denied    New request
    Wizard Heading Should Be    What
    Kb Fill Phone If Empty
    Walk Next
    Walk At    TMR: Where and when
    Kb Pick Places
    # The Route preview section (named by its heading).
    ${preview}=    Set Variable    section[aria-labelledby="wizard-route-preview"]
    Wait Until Element Is Visible    css:${preview} .maplibregl-canvas    timeout=30s
    Wait Until Keyword Succeeds    30s    500ms    Map Should Be Styled
    Walk At    TMR: Route preview, Move the map
    Move Map By Buttons    ${preview}
    Map Controls Should Wear The Theme    ${preview}

    # The route planner: the same control on its map (opened above: it stays open for the next map in this browser).
    Goto E2E App    protected/route-planner
    Wait For Map Styled
    Walk At    Route planner: Move the map
    ${toggle}=    Wait For Role Element    button    Move the map    exact=${True}
    Attribute Should Become    ${toggle}    aria-expanded    true
    ${pad}=    Wait For Role Element    group    Move the map    exact=${True}
    ${right}=    Create Dictionary    role=button    name=Move right    exact=${True}    within=${pad}
    Walk Tab To    ${right}    max=200
    ${before}=    Map View
    Walk Press    Enter
    Wait Until Keyword Succeeds    5s    200ms    Map Should Have Moved    ${before}    Move right
    Kb Done

# ------------------------------------------------------------------------------
# The other apps
# ------------------------------------------------------------------------------
Check LogC2 Walk
    Open Kb Page    protected/apps/logc2
    Skip If Live Page Denied    LogC2
    ${pin}=    Create Dictionary    role=button    name=Pin Ground troops    exact=${True}    within=main
    ${has}=    Run Keyword And Return Status    Kb Element    ${pin}    timeout=20
    Skip If    not ${has}    This account's LogC2 has no Ground troops tile to pin.
    Walk At    LogC2 tiles: pin
    Walk Tab To    ${pin}
    ${el}=    Kb Element    ${pin}
    ${was}=    Get Element Attribute    ${el}    aria-pressed
    Walk Press    Enter
    ${now}=    Set Variable If    $was == 'true'    false    true
    Wait Until Keyword Succeeds    10s    200ms    Pin Should Be    ${pin}    ${now}
    # The tile moves (to Pinned, or back): focus goes with its pin button, not to <body> or the top of the page.
    Walk Focus Should Be On    ${pin}
    Walk Check
    Walk Press    Enter
    Wait Until Keyword Succeeds    10s    200ms    Pin Should Be    ${pin}    ${was}
    Walk Focus Should Be On    ${pin}

    Walk At    LogC2 tiles: Choose your tiles
    ${choose}=    Create Dictionary    role=button    name=Choose your tiles    exact=${True}    within=main
    Walk Tab To    ${choose}    back=${True}
    Walk Press    Enter
    ${chooser}=    Create Dictionary    role=dialog    name=Choose your tiles    exact=${True}
    ${dlg}=    Kb Element    ${chooser}
    ${box}=    Create Dictionary    role=checkbox    within=${dlg}
    Walk Tab To    ${box}    max=12
    Walk Press    Space
    Walk Press    Space
    Walk Expect Modal Cycle    ${chooser}    ${choose}

    Walk At    LogC2: open Orders from its tile
    ${orders}=    Create Dictionary    role=link    name=/^Orders/    within=main
    Walk Tab To    ${orders}
    Walk Go    Enter    /protected/logc2/orders
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${order}=    Create Dictionary    role=link    name=/^FRAGORD 02/    within=main
    ELSE
        # Local and live: the unit's first order.
        # The first link to an order (not Receive an order, also under /orders/).
        ${any}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    20s    500ms    Kb First Order Link
        Skip If    not ${any}    This account's unit has no LogC2 order to read.
        ${order}=    Kb First Order Link
    END
    Walk At    Orders: open an order
    Walk Tab To    ${order}
    Walk Go    Enter    /protected/logc2/orders/\\d+$
    Walk At    The order: the tabs and the sections
    ${tabs}=    Set Variable    css:main [role=tablist]
    ${has_tabs}=    Run Keyword And Return Status    Wait Until Element Is Visible    ${tabs}    timeout=20s
    IF    ${has_tabs} or ${is_mock}
        Walk Tab To    ${tabs}
        Walk Press    ArrowRight
        Walk Press    ArrowLeft
    END
    ${annex}=    Set Variable    xpath://main//summary[starts-with(normalize-space(.), "Annex")]
    ${has_annex}=    Run Keyword And Return Status    Wait Until Element Is Visible    ${annex}    timeout=5s
    IF    ${has_annex} or ${is_mock}
        ${annex_el}=    Get WebElement    ${annex}
        Walk Tab To    ${annex_el}
        Walk Press    Enter
        Element Attribute Value Should Be    xpath:(//main//summary[starts-with(normalize-space(.), "Annex")])[1]/..    open    true
        Walk Press    Enter
    END
    Walk At    The order: Cancel order, then keep it
    ${cancel}=    Create Dictionary    role=button    name=Cancel order    exact=${True}    within=main
    ${can}=    Run Keyword And Return Status    Kb Element    ${cancel}    timeout=5
    IF    ${can} or ${is_mock}
        Walk Tab To    ${cancel}
        Walk Press    Enter
        ${confirm}=    Set Variable    css:[role=alertdialog], [role=dialog]
        Wait Until Element Is Visible    ${confirm}    timeout=10s
        Walk Expect Modal Cycle    ${confirm}    ${cancel}
    ELSE
        Log    This order offers no Cancel order to this account; its confirm dialog was not walked.    WARN
    END
    Kb Done

Pin Should Be
    [Arguments]    ${pin}    ${pressed}
    ${el}=    Kb Element    ${pin}
    Element Attribute Value Should Be    ${el}    aria-pressed    ${pressed}

Check Watch Entry Walk
    [Arguments]    ${width}
    Open Kb Page    protected/watchlog/create    ${width}
    Skip If Live Page Denied    the watch log
    ${form}=    Wait For Role Element    form    Add to the log    exact=${True}    timeout=30
    Walk At    Watch log entry
    ${hour}=    Create Dictionary    role=button    name=1 hour ago    exact=${True}    within=${form}
    Walk Tab To    ${hour}
    Walk Press    Enter
    ${hour_el}=    Kb Element    ${hour}
    Attribute Should Become    ${hour_el}    aria-pressed    true
    ${subject}=    Create Dictionary    role=textbox    name=/Subject/    within=${form}
    ${stamp}=    Evaluate    __import__('time').strftime('%H%M%S')
    ${title}=    Set Variable    Gate 4 closed (keyboard ${stamp})
    Walk Tab To    ${subject}
    Walk Type    ${title}
    ${add}=    Create Dictionary    role=button    name=Add to the log    exact=${True}    within=${form}
    Walk Tab To    ${add}
    Kb Live Stops Here    Add to the log (POST /units/{id}/watchlogs)
    Walk Go    Enter    /protected/watchlog/view$
    Wait Until Element Is Visible    css:main article    timeout=30s
    ${where}=    Focus On Page
    Should Not Be Equal    ${where}    body    Focus fell to <body> after Add to the log.
    # The log is newest first, 25 a page: an entry from an hour ago can be past page 1 on a busy unit (the local stack).
    ${entry}=    Kb Find Watch Entry    ${title}
    Walk At    Watch log: the list
    ${first}=    Execute Javascript    return arguments[0].querySelector('button, a[href]');    ARGUMENTS    ${entry}
    Should Not Be Equal    ${first}    ${None}    The new entry has no control.
    Walk Tab To    ${first}    max=120
    Kb Done

Check MEDEVAC Walk
    [Arguments]    ${width}
    Open Kb Page    protected/watchlog/create/medevac    ${width}
    Skip If Live Page Denied    the MEDEVAC 9-line
    Walk At    MEDEVAC: pick on the map
    ${pick}=    Create Dictionary    role=button    name=Pick the pick-up site on the map    exact=${True}
    Walk Tab To    ${pick}
    Walk Press    Enter
    ${picker}=    Create Dictionary    role=dialog
    Kb Element    ${picker}
    Walk Expect Modal Cycle    ${picker}    ${pick}    presses=8
    Walk At    MEDEVAC: the lines
    ${grid}=    Create Dictionary    role=textbox    name=/^Line 1\\. Pick-up site/
    Walk Tab To    ${grid}    back=${True}
    Walk Type    11S MS 12345 67890
    ${send}=    Create Dictionary    role=button    name=/^(Send the MEDEVAC request|Fix the)/
    Walk Tab To    ${send}    max=60
    Kb Done

Check LOGSTAT Report Walk
    [Arguments]    ${width}
    Open Kb Page    protected/logstat/new    ${width}
    Skip If Live Page Denied    Report LOGSTAT
    Walk At    LOGSTAT: a count
    ${has}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:main input[data-line-input]    timeout=30s
    Skip If    not ${has}    This account's LOGSTAT report has no item lines to count.
    Walk Tab To    css:main input[data-line-input]
    Walk Type    12
    Walk At    LOGSTAT: Review
    ${review}=    Create Dictionary    role=button    name=Review    exact=${True}    within=main
    Walk Tab To    ${review}
    Walk Press    Enter
    ${back}=    Create Dictionary    role=button    name=Back to edit    exact=${True}    within=main
    Kb Element    ${back}
    # Focus moves to the review (its heading), not lost with the Review button.
    ${where}=    Focus On Page
    Should Not Be Equal    ${where}    body    Focus fell to <body> after Review.
    Walk Check
    Walk Tab To    ${back}
    Walk Press    Enter
    # Back on the form: focus on Review again (where the person left it), not lost with Back to edit.
    Kb Element    ${review}
    Walk Focus Should Be On    ${review}
    Walk Press    Enter
    Wait Until Element Is Visible    css:main [data-slot=logstat-review] button    timeout=15s
    ${submit}=    Get WebElement    css:main [data-slot=logstat-review] button
    Walk Tab To    ${submit}
    Kb Live Stops Here    the LOGSTAT report's submit (POST /logstat)
    Walk Press    Enter
    Wait Until Keyword Succeeds    20s    250ms    Location Should Not Contain    /logstat/new
    Walk Check
    Kb Done

Location Should Not Contain
    [Arguments]    ${part}
    ${url}=    Get Location
    Should Not Contain    ${url}    ${part}

Check Resupply And Ammunition Walk
    Open Kb Page    protected/logstat
    Skip If Live Page Denied    LOGSTAT
    ${is_mock}=    Is Mock Mode
    Walk At    LOGSTAT: tick a red item
    ${box}=    Create Dictionary    role=checkbox    name=/^Request resupply of /    within=main
    ${red}=    Run Keyword And Return Status    Kb Element    ${box}    timeout=20
    IF    ${red} or ${is_mock}
        Walk Tab To    ${box}    max=120
        Walk Press    Space
        ${box_el}=    Kb Element    ${box}
        Kb Box Should Be Ticked    ${box_el}
        ${request}=    Create Dictionary    role=link    name=Request resupply    exact=${True}    within=[data-slot="logstat-resupply-bar"]
        Walk Tab To    ${request}
        Walk Go    Enter    /protected/requests/new\\?
        Wait Until Element Is Visible    css:[data-testid="resupply-panel"]    timeout=20s
    ELSE
        Log    No item of this unit needs resupply (no red item to tick): the resupply part was not walked.    WARN
    END

    Walk At    Ammunition: Add requirement
    Kb Goto    protected/ammunition?tab=requirements    Ammunition
    ${add}=    Create Dictionary    role=button    name=Add requirement    exact=${True}    within=[data-slot="ammo-requirements"]
    Walk Tab To    ${add}
    Walk Press    Enter
    ${form}=    Wait For Role Element    form    Add requirement    exact=${True}
    ${sheet}=    Execute Javascript    return arguments[0].closest('[role=dialog]');    ARGUMENTS    ${form}
    Walk Expect Trapped    ${sheet}
    ${stamp}=    Evaluate    __import__('time').strftime('%H%M%S')
    ${name}=    Set Variable If    ${is_mock}    Keyboard Fury 26    Keyboard Fury ${stamp}
    ${name_box}=    Create Dictionary    role=textbox    name=/^Name/    within=${form}
    Walk Tab To    ${name_box}
    Walk Type    ${name}
    ${exercise}=    Create Dictionary    role=combobox    name=/Exercise or operation/    within=${form}
    ${dodic}=    Create Dictionary    role=combobox    name=/DODIC 1/    within=${form}
    IF    ${is_mock}
        Walk Pick    ${exercise}    native    /Native Fury 26/
    ELSE
        # Local and live: the site's first exercise (Admin > Exercises), found by its name's first word (it suggests as
        # the user types). None: the field is optional and left empty.
        ${ex}=    Api Call    GET    /exercises?filter=&page=0&size=1&sortField=name&sortOrder=asc
        ${rows}=    Evaluate    ($ex['body'] or {}).get('results') or [] if isinstance($ex['body'], dict) else []
        IF    $rows
            ${word}=    Evaluate    $rows[0]['name'].split()[0]
            Walk Pick    ${exercise}    ${word}    /./
        ELSE
            Log    No exercise on this site: Exercise or operation is left empty.
        END
    END
    IF    ${is_mock}
        Walk Pick    ${dodic}    A57    /A576/    filled=${False}
    ELSE
        # Local and live: A576 when the site's catalogue has it, else the first DODIC it has.
        ${code}=    Kb A Site DODIC
        Walk Pick    ${dodic}    ${code}    /^${code}/    filled=${False}
    END
    ${many}=    Create Dictionary    role=textbox    name=/How many/    within=${form}
    Walk Tab To    ${many}
    Walk Type    2000
    ${save}=    Create Dictionary    role=button    name=Save requirement    exact=${True}    within=${form}
    Walk Tab To    ${save}
    Kb Live Stops Here    Save requirement (POST /ammo/requirements)
    Set Test Variable    ${KB_AMMO_NAME}    ${name}
    Walk Press    Enter
    ${saved}=    Create Dictionary    role=dialog    name=${name}    exact=${True}
    Kb Element    ${saved}    timeout=20
    Walk Check
    Walk Expect Modal Cycle    ${saved}
    # The saved requirement's sheet closes: focus on the page (Add requirement or the new row), not <body>.
    ${where}=    Focus On Page
    Should Not Be Equal    ${where}    body    Focus fell to <body> when the saved requirement closed.
    Walk Check
    Kb Done

Check War Reserve Walk
    Open Kb Page    protected/war-reserve/steel-reserve-27/requirements    roles=["GENERALUSER", "UNITSUPERVISOR"]
    Skip If Live Page Denied    War Reserve
    ${there}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="wr-scope-classes"]    timeout=30s
    Skip If    not ${there}    This site has no War Reserve practice assessment STEEL RESERVE 27 (no scope bar on its Requirements step).
    Walk At    War Reserve: Classes
    ${classes}=    Set Variable    css:[data-slot="wr-scope-classes"]
    Walk Tab To    ${classes}
    Walk Press    Enter
    ${pop}=    Create Dictionary    role=dialog    name=Classes shown    exact=${True}
    ${dlg}=    Kb Element    ${pop}
    ${wrp}=    Create Dictionary    role=radio    name=WRP classes only    exact=${True}    within=${dlg}
    Walk Tab To    ${wrp}    max=20
    Walk Press    Space
    Css Text Should Match    [data-slot="wr-scope-classes"]    WRP classes
    Walk Expect Modal Cycle    ${pop}    ${classes}    presses=0

    Walk At    War Reserve: the location tree
    ${force}=    Set Variable    css:[data-slot="wr-scope-force"]
    Walk Tab To    ${force}
    Walk Press    Enter
    Wait Until Element Is Visible    css:[data-slot="wr-tree-panel"]    timeout=15s
    ${find}=    Create Dictionary    role=searchbox    name=Find a unit by name or UIC    exact=${True}    within=[data-slot="wr-tree-panel"]
    Walk Tab To    ${find}    max=30
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Walk Type    M18890
        ${hit}=    Set Variable    xpath://*[@data-slot="wr-tree-hit"][contains(., "M18890")]//button
    ELSE
        # Local and live: the tree's first unit with a UIC (its title is "name · UIC x"; All units has none), found by it.
        Wait Until Element Is Visible    css:[data-slot="wr-tree-panel"] [data-slot="wr-tree-node"] button[aria-pressed]    timeout=15s
        ${word}=    Execute Javascript
        ...    const b = document.querySelector('[data-slot="wr-tree-panel"] [data-slot="wr-tree-node"] button[aria-pressed][title*="UIC"]');
        ...    if (!b) return ''; const t = b.getAttribute('title') || ''; const m = t.match(/UIC (\\S+)$/);
        ...    return m ? m[1] : t;
        Skip If    not $word    The War Reserve location tree lists no unit here.
        Walk Type    ${word}
        ${hit}=    Set Variable    css:[data-slot="wr-tree-hit"] button
    END
    Wait Until Element Is Visible    ${hit}    timeout=15s
    ${hit_el}=    Get WebElement    ${hit}
    ${hit_name}=    Get Text    ${hit_el}
    Walk Tab To    ${hit_el}    max=10
    Walk Press    Enter
    IF    ${is_mock}
        Css Text Should Match    [data-slot="wr-scope-force"]    1st Plt, C Co
    END
    ${where}=    Focus On Page
    Should Not Be Equal    ${where}    body    Focus fell to <body> after picking a unit.
    Walk Check
    # The tree sits beside the step (not over it): Hide closes it and focus goes back to the Force button.
    ${hide}=    Create Dictionary    role=button    name=Hide    exact=${True}    within=[data-slot="wr-tree-panel"]
    ${tree_open}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="wr-tree-panel"]    timeout=3s
    IF    ${tree_open}
        Walk Tab To    ${hide}    back=${True}    max=40
        Walk Press    Enter
        Wait Until Element Is Not Visible    css:[data-slot="wr-tree-panel"]    timeout=10s
        Walk Focus Should Be On    ${force}
        Walk Check
    END

    Walk At    War Reserve: How?
    ${how}=    Set Variable    xpath:(//main//*[(self::a or self::button) and starts-with(normalize-space(.), "How?")])[1]
    # A row's How? is Gunny's explanation (shown only while Gunny is on) unless the row's working is on this step (II/VII
    # once calculated). Gunny is off on the local stack: with no How? there, this step is left out (logged).
    ${has_how}=    Run Keyword And Return Status    Wait Until Element Is Visible    ${how}    timeout=15s
    IF    ${has_how} or ${is_mock}
        ${how_el}=    Get WebElement    ${how}
        Walk Tab To    ${how_el}    max=160
        Walk Press    Enter
        # The working opens; the next Tab goes on inside it (or focus is already there), not back at the top.
        Walk Press    Tab
        ${where}=    Focus On Page
        Should Not Be Equal    ${where}    body    Focus fell to <body> after How?.
    ELSE
        Log    No How? on this step (Gunny is off here and no row has its working on the step): How? is not walked.    WARN
    END

    Walk At    War Reserve: Run plan
    ${run}=    Create Dictionary    role=link    name=Run plan    exact=${True}    within=[data-slot="wr-topbar"]
    Walk Tab To    ${run}    back=${True}    max=200
    Walk Go    Enter    /review
    ${foot}=    Wait For Role Element    region    Run plan    exact=${True}    timeout=20
    ${run_btn}=    Create Dictionary    role=button    name=Run plan    exact=${True}    within=${foot}
    Walk Tab To    ${run_btn}    max=200
    Kb Live Stops Here    Run plan (the plan is run on the server)
    Walk Go    Enter    /run
    Kb Done

Check Future Ops Walk
    IF    $TARGET == 'local'    Skip    ${KB_NO_FOPS}
    Open Kb Page    protected/future-ops/new    roles=["GENERALUSER", "UNITSUPERVISOR"]
    Skip If Live Page Denied    Future ops
    Walk At    Future ops: new plan (the plan window)
    Wait Until Element Is Visible    css:main input, main select, main textarea    timeout=30s
    ${first}=    Get WebElement    css:main input, main select, main textarea
    Walk Tab To    ${first}    max=60
    FOR    ${i}    IN RANGE    25
        Walk Press    Tab    passing_body=${True}
    END
    ${is_mock}=    Is Mock Mode
    ${plan}=    Set Variable    501
    IF    not ${is_mock}
        Goto E2E App    protected/future-ops
        ${plan}=    Execute Javascript
        ...    const m = [...document.querySelectorAll('main a[href]')].map((a) => new URL(a.href).pathname.match(/\\/protected\\/future-ops\\/(\\d+)/)).find(Boolean);
        ...    return m ? m[1] : null;
        Skip If    $plan is None    The live account has no Future ops plan to walk.
    END
    Walk At    Future ops: COA development
    Goto E2E App    protected/future-ops/${plan}/coa-development
    Verify Role Element Visible    heading    Course of action development    level=2    timeout=30
    ${add}=    Set Variable    css:[data-slot=fops-coa-add]
    Walk Tab To    ${add}    max=120
    Walk Press    Enter
    Wait Until Element Is Visible    css:[data-slot=fops-coa-form]    timeout=15s
    Walk Press    Tab
    Wait Until Keyword Succeeds    5s    200ms    Focus Should Be Inside    css:[data-slot=fops-coa-form]
    ${dialog}=    Execute Javascript    const f = document.querySelector('[data-slot=fops-coa-form]'); return f && f.closest('[role=dialog]');
    IF    $dialog is not None    Walk Expect Modal Cycle    ${dialog}    ${add}
    Walk At    Future ops: Compare and decide
    Goto E2E App    protected/future-ops/${plan}/compare-decide
    Verify Role Element Visible    heading    level=2    timeout=30
    FOR    ${i}    IN RANGE    40
        Walk Press    Tab    passing_body=${True}
    END
    Kb Done

Check MEU ARG Walk
    Open Kb Page    protected/naval/presence    extra_roles=["MEFG4MANAGER"]
    Skip If Live Page Denied    ARG presence
    Verify Role Element Visible    heading    ARG presence    level=1    timeout=30
    ${chart}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="presence-chart"]    timeout=15s
    Skip If    not ${chart}    This unit has no ARG presence plan (no presence chart; the local seed has none).
    Walk At    ARG presence: the chart as a table
    ${as_table}=    Set Variable    xpath://*[@data-slot="presence-chart"]//*[normalize-space(.)="Show as a table"]
    ${as_el}=    Get WebElement    ${as_table}
    Walk Tab To    ${as_el}    max=80
    Walk Press    Enter
    Wait Until Element Is Visible    css:[data-slot="presence-chart"] table    timeout=10s
    Walk At    ARG presence: the tabs
    Walk Tab To    css:[role=tablist]    back=${True}    max=80
    Walk Press    ArrowRight
    Verify Role Element Visible    list    Ships    exact=${True}
    FOR    ${i}    IN RANGE    12
        Walk Press    Tab    passing_body=${True}
    END

    Walk At    Plan the offload
    Goto E2E App    protected/naval/offload
    Verify Role Element Visible    heading    Plan the offload    level=1    timeout=30
    ${plan}=    Create Dictionary    role=button    name=Plan the offload    exact=${True}
    ${can}=    Run Keyword And Return Status    Kb Element    ${plan}    timeout=10
    Skip If    not ${can}    This unit has no landing plan to plan the offload of (the local seed has none).
    Walk Tab To    ${plan}    max=80
    Kb Live Stops Here    Plan the offload (it makes the offload's waves)
    Walk Press    Enter
    Wait Until Element Is Visible    css:[data-slot="wave-sentence"]    timeout=30s
    ${where}=    Focus On Page
    Should Not Be Equal    ${where}    body    Focus fell to <body> after Plan the offload.
    Walk At    Offload: Why a serial
    ${serials}=    Wait For Role Element    tab    Serials    exact=${True}
    ${list}=    Execute Javascript    return arguments[0].closest('[role=tablist]');    ARGUMENTS    ${serials}
    Walk Tab To    ${list}    max=120
    FOR    ${i}    IN RANGE    6
        ${sel}=    Get Element Attribute    ${serials}    aria-selected
        IF    $sel == 'true'    BREAK
        Walk Press    ArrowRight
    END
    Element Attribute Value Should Be    ${serials}    aria-selected    true
    ${why}=    Create Dictionary    role=button    name=/^Why S001:/
    Walk Tab To    ${why}    max=60
    Walk Press    Enter
    ${sheet}=    Create Dictionary    role=dialog
    Kb Element    ${sheet}
    Walk Expect Modal Cycle    ${sheet}    ${why}    presses=6
    Kb Done

Check Admin Walk
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    Open Kb Page    ${NONE}    extra_roles=["SystemSupportPersonnel"]
    IF    ${is_mock}
        ${user}=    Set Variable    11
    ELSE
        ${user}    ${may_save}=    Kb First User Without Safety Manager
    END
    Kb Goto    protected/admin/users/${user}    Admin > Users
    Walk At    Admin user: a role
    # The Safety manager box (a role=checkbox button named by its wrapping <label for>, which the role query does not
    # read): found by the role code it is described by.
    ${box}=    Set Variable    css:[aria-labelledby="user-roles"] [role=checkbox][aria-describedby$="-role-SAFETYMANAGER"]
    Wait Until Page Contains Element    ${box}    timeout=20s
    Element Should Contain    xpath://label[.//*[@role="checkbox"][contains(@aria-describedby, "-role-SAFETYMANAGER")]]    Safety manager
    Walk Tab To    ${box}    max=120
    Walk Press    Space
    ${box_el}=    Get WebElement    ${box}
    Kb Box Should Be Ticked    ${box_el}
    ${save}=    Create Dictionary    role=button    name=Save roles…    exact=${True}    within=main
    Walk Tab To    ${save}
    Walk Press    Enter
    ${confirm}=    Set Variable    css:[role=alertdialog], [role=dialog]
    Wait Until Element Is Visible    ${confirm}    timeout=10s
    ${dlg}=    Get WebElement    ${confirm}
    ${reason}=    Create Dictionary    role=textbox    name=/Reason/    within=${dlg}
    Walk Tab To    ${reason}    max=10
    Walk Type    Keyboard walk
    ${yes}=    Create Dictionary    role=button    name=Save roles    exact=${True}    within=${dlg}
    Walk Tab To    ${yes}    max=10
    IF    ${is_mock}
        ${may_save}=    Set Variable    ${True}
    END
    IF    ${is_live} or not ${may_save}
        # Live (or no seeded user to change on local): not saved; the dialog is left with Escape.
        Walk Expect Modal Cycle    ${confirm}    ${save}    presses=0
    ELSE
        IF    not ${is_mock}    Set Test Variable    ${KB_ROLE_USER}    ${user}
        Walk Press    Enter
        Wait Until Element Is Not Visible    ${confirm}    timeout=20s
        # Save roles… is disabled once saved: focus stays on the page (not <body>).
        Wait Until Keyword Succeeds    10s    200ms    Focus Should Not Be On Body
        Walk Check
    END

    Walk At    Admin user: move to another unit
    ${unit}=    Create Dictionary    role=combobox    name=/Move to unit/    within=main
    IF    ${is_mock}
        Walk Pick    ${unit}    Spt Co    /Support Company/    filled=${False}
        ${unit_el}=    Kb Element    ${unit}
        Field Value Should Match    ${unit_el}    Support Company
    ELSE
        # Local and live: the first unit the picker suggests for the letters "Co".
        Walk Pick    ${unit}    Co    /./    filled=${False}
    END
    ${move}=    Create Dictionary    role=button    name=Move…    exact=${True}    within=main
    Walk Tab To    ${move}
    Walk Press    Enter
    Wait Until Element Is Visible    ${confirm}    timeout=10s
    Walk Expect Modal Cycle    ${confirm}    ${move}
    IF    ${is_mock}
        Walk Press    Enter
        Wait Until Element Is Visible    ${confirm}    timeout=10s
        ${dlg}=    Get WebElement    ${confirm}
        ${do}=    Create Dictionary    role=button    name=Move    exact=${True}    within=${dlg}
        Walk Tab To    ${do}    max=10
        Walk Press    Enter
        # The mock refuses this move (another unit tree): the dialog says why, keeps focus, and Escape gives it back.
        Sleep    1s
        ${open}=    Run Keyword And Return Status    Element Should Be Visible    ${confirm}
        IF    ${open}
            Walk Check
            Walk Expect Modal Cycle    ${confirm}    ${move}    presses=4
        END
    END
    Wait Until Keyword Succeeds    10s    200ms    Focus Should Not Be On Body
    Walk Check

    Walk At    Data feeds: Add data
    Kb Goto    protected/admin/feeds    Data feeds
    ${add}=    Create Dictionary    role=button    name=Add data    exact=${True}
    Walk Tab To    ${add}    max=60
    Walk Press    Enter
    ${wizard}=    Create Dictionary    role=dialog    name=Add data    exact=${True}
    ${wdlg}=    Kb Element    ${wizard}
    ${heading}=    Wait For Role Element    heading    What do you want to update?    level=2    within=${wdlg}
    Element Should Be Focused    ${heading}
    ${radio}=    Create Dictionary    role=radio    within=${wdlg}
    Walk Tab To    ${radio}    max=10
    Walk Expect Modal Cycle    ${wizard}    ${add}
    Walk At    Data feeds: open a feed
    ${card}=    Create Dictionary    role=button    within=[role=list][aria-label="Data sources"]
    ${cards}=    Run Keyword And Return Status    Kb Element    ${card}    timeout=5
    IF    ${cards} or ${is_mock}
        Walk Tab To    ${card}    max=30
        Walk Press    Enter
        ${detail}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[role=dialog]    timeout=3s
        IF    ${detail}
            Walk Expect Modal Cycle    css:[role=dialog]    ${card}    presses=8
        ELSE
            ${where}=    Focus On Page
            Should Not Be Equal    ${where}    body    Focus fell to <body> after opening a feed.
        END
    ELSE
        Log    This site has no data feed to open (Data sources is empty): the feed card was not walked.    WARN
    END
    Kb Done

Kb First User Without Safety Manager
    [Documentation]    Returns [user id, whether the walk may save]. Local: the first seeded (non-demo, not deleted) user
    ...                without Safety manager from GET /user/all, saved and taken back after; with none (demo.all sees only
    ...                demo.* logins on the local seed), the first demo user without it, and the walk stops before the save.
    ...                Live: the first listed user, never saved.
    Goto E2E App    protected/admin/users
    Skip If Live Page Denied    Admin > Users
    Wait Until Page Contains Element    css:main a[href*="/protected/admin/users/"]    timeout=30s
    IF    $TARGET != 'local'
        ${first}=    Execute Javascript
        ...    const a = document.querySelector('main a[href*="/protected/admin/users/"]');
        ...    const m = a && new URL(a.href).pathname.match(/[/]users[/]([0-9]+)$/); return m ? m[1] : null;
        Skip If    $first is None    No user is listed on Admin > Users for this account.
        RETURN    ${first}    ${False}
    END
    ${rows}=    Create List
    FOR    ${page}    IN RANGE    10
        ${all}=    Api Call    GET    /user/all?page=${page}&size=100&sortField=id&sortOrder=asc
        ${more}=    Evaluate    (lambda b: b if isinstance(b, list) else (b.get('results') or b.get('content') or b.get('items') or []))($all['body'] or {})
        IF    not $more    BREAK
        ${rows}=    Evaluate    $rows + $more
    END
    ${fallback}=    Set Variable    ${NONE}
    FOR    ${u}    IN    @{rows}
        IF    $u.get('accountDeletedAt') or $u.get('deleted') or $u['id'] == 1    CONTINUE
        ${perms}=    Api Call    GET    /user/${u}[id]/permission
        ${has}=    Evaluate    bool(re.search(r'safety ?manager', json.dumps($perms['body']), re.I))    modules=re,json
        IF    ${has}    CONTINUE
        # The list rows carry no login (and a demo login's email is not demo.*): GET /user/{id} has it.
        ${who}=    Api Call    GET    /user/${u}[id]
        IF    $who['status'] != 200    CONTINUE
        ${name}=    Evaluate    str(($who['body'] or {}).get('username') or '')
        IF    not $name.startswith('demo.')    RETURN    ${u}[id]    ${True}
        ${fallback}=    Set Variable If    $fallback is None    ${u}[id]    ${fallback}
    END
    Skip If    $fallback is None    No user without Safety manager is listed for this account.
    Log    No seeded (non-demo) user here: the walk uses demo user ${fallback} and stops before Save roles.    WARN
    RETURN    ${fallback}    ${False}
