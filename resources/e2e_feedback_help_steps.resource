*** Settings ***
Documentation     Feedback, assistant (Gunny) and help steps for the WP-12 suite (tests/e2e/e2e_feedback_help_tests.robot):
...               opening a page at a size (mock seeds and roles in mock mode only; a demo login of the right role on the
...               local stack; the write backstop on live), Gunny's panel, the feedback triage page's filters, the
...               feedback items a local test makes for itself (and closes again), and the checks the specs share.
...               Reuses the page-reading steps of e2e_fleet_steps.resource (Node..., Row With Text, Toast Should Show,
...               Location Should Match, Fill Field), e2e_records_steps.resource (Main Heading Should Be, Press Escape,
...               Element Should Be Gone), e2e_reports_steps.resource (Element Text..., Downloaded CSV Rows) and
...               e2e_supply_steps.resource (Seed Script, Axe Clean In, Document Should Not Scroll Sideways).
...               Live mode: the account's own roles; every write these pages make is blocked (Block App Writes on
...               ${FB_WRITES}) and a test ends with Fb Writes Should Not Have Been Tried.
...               Local mode: writes are allowed. Feedback items a test makes are titled "${FB_TEST_MARK} ..." (so they are
...               never taken for real findings or the test findings filed earlier, #4-#14) and are closed (Won't do)
...               when the test ends (feedback items cannot be deleted). Watch log entries and missions a test makes are
...               deleted, and a test round opened for demo.tester is closed. Answers are given as demo.feedbackresponder
...               (the only role that may answer; it lands on /accessdenied after signing in, having no General user role).
Library           OperatingSystem
Resource          e2e_fixtures.resource
Resource          e2e_shared_steps.resource
Resource          e2e_local_data.resource
Resource          e2e_fleet_steps.resource
Resource          e2e_records_steps.resource
Resource          e2e_reports_steps.resource
Resource          e2e_supply_steps.resource

*** Variables ***
# Live backstop (non-GET only): feedback (sending, attachments, status and answers, verify, still not working, text
# edits, comments), Gunny (chat, explain, files, saved chats), mission comments, watch log entries, the testing guide's
# answers, the export audit record, What's new reads marked, and the user's own saved settings. Nothing on these pages
# reads with a POST.
${FB_WRITES}            /feedback|/ai/|/missions/\\d+/comments|/units/\\d+/watchlogs|/testing|/exports/record|/whats-new|/user/\\d+/settings
# Every feedback item a local test makes starts with this, so it is never taken for a real finding (local feedback
# #4-#14 are the test findings filed for people to approve; their status is never changed by these tests).
${FB_TEST_MARK}         E2E test item (WP-12, closed after the test):
${FB_MANAGER_LOGIN}     demo.feedbackmanager
${FB_RESPONDER_LOGIN}   demo.feedbackresponder
${FB_TESTER_LOGIN}      demo.tester
${FB_TRIAGE}            protected/admin/feedback
${FB_MINE}              protected/feedback/mine
# navigator.clipboard.writeText records what is written (window.__copied) instead of needing a permission.
${CLIPBOARD_STUB_JS}    (function () { const copied = []; window.__copied = copied; Object.defineProperty(navigator, 'clipboard',
...                     { configurable: true, value: { writeText: async (text) => void copied.push(text) } }); })();
${GUNNY_LOCAL_OFF}      The local stack has no AI assistant (GET /ai/status: Gunny is turned off by an administrator), so
${GUNNY_LIVE_SCRIPTED}    Gunny's answers on the live site are the model's own, not the mock's scripted stream, so

*** Keywords ***
# ==============================================================================
# Opening a page
# ==============================================================================
Open Fb Page
    [Documentation]    Opens the browser at a size with the runtime monitors (the page's fetches are read), blocks the
    ...                writes of ${writes} on live, adds the mock seeds (${seeds}: a script run before the page, mock only;
    ...                build it with Seed Script) and ${scripts} (every target), and goes to ${path} (none: stays on
    ...                about:blank). Mock roles and extra roles are left out on live and local. ${login}: on the local
    ...                stack, sign in as this demo login instead of demo.all. ${touch}: none = below 768 (the phone
    ...                project); the specs that set their sizes "once, on desktop Chromium" pass ${False}.
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${login}=${NONE}    ${roles}=${NONE}    ${extra_roles}=${NONE}
    ...    ${seeds}=${NONE}    ${scripts}=${NONE}    ${what}=this page    ${touch}=${NONE}    ${theme}=${NONE}
    ...    ${reduced_motion}=${False}    ${gunny_tour_seen}=${True}    ${writes}=${FB_WRITES}    ${ambient}=${True}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    ${local_user}=    Set Variable If    $TARGET == 'local'    ${login}    ${NONE}
    IF    not ${is_mock}
        ${extra_roles}=    Set Variable    ${NONE}
        ${roles}=    Set Variable    ${NONE}
    END
    IF    $touch is None
        ${touch}=    Evaluate    int($width) < 768
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${roles}
    ...    extra_roles=${extra_roles}    theme=${theme}    reduced_motion=${reduced_motion}
    ...    gunny_tour_seen=${gunny_tour_seen}    runtime_monitors=${True}    local_user=${local_user}
    ...    suppress_ambient_dialogs=${ambient}
    IF    ${is_live}    Block App Writes    ${writes}
    IF    ${is_mock} and $seeds is not None    Add CDP Init Script    ${seeds}
    IF    $scripts is not None    Add CDP Init Script    ${scripts}
    IF    $path is not None    Go Fb Page    ${path}    ${what}

Go Fb Page
    [Documentation]    page.goto(path) + waitForLoaderDismissed in a test that is already open (a reload: the mock's store
    ...                starts over). Live: skips when GLADM refuses the page.
    [Arguments]    ${path}    ${what}=this page
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${what}
    Close App Switched Notice

Open Triage Page
    [Documentation]    Admin › Feedback (triage) at a size: the mock user (a Feedback manager), demo.feedbackmanager on the
    ...                local stack, the account itself on live (skips when it may not triage).
    [Arguments]    ${query}=${EMPTY}    ${width}=1440    ${height}=900    ${touch}=${NONE}    ${scripts}=${NONE}
    ...    ${reduced_motion}=${False}    ${theme}=${NONE}
    Open Fb Page    ${FB_TRIAGE}${query}    ${width}    ${height}    login=${FB_MANAGER_LOGIN}    touch=${touch}
    ...    scripts=${scripts}    what=Admin › Feedback    reduced_motion=${reduced_motion}    theme=${theme}
    Skip If Triage Denied

Skip If Triage Denied
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    ${ok}=    Run Keyword And Return Status    Wait For Role Element    tablist    Feedback views    timeout=20
    Skip If    not ${ok}    The live account may not triage feedback (no Feedback manager or System Support role).

Fb Writes Should Not Have Been Tried
    [Documentation]    Live: the page tried no write that the backstop stopped (what the test did stayed in the page). The
    ...                user's own saved settings (/user/{id}/settings) are blocked too but not counted.
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    ${all}=    Get Captured Fetch Requests
    ${tried}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if (f.get('status') == -2 or f.get('error') == 'BlockedByTest') and not re.search(r'/user/\\d+/settings', f.get('url', ''))]
    ...    modules=re
    Should Be Empty    ${tried}    The page tried to write on the live site (stopped by the test's backstop): ${tried}

Fb Live Stops Here
    [Documentation]    Live: what follows writes. Checks that no write was tried and ends the test as passed. Mock and
    ...                local: carry on.
    [Arguments]    ${what}
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    Fb Writes Should Not Have Been Tried
    Pass Execution    Live stops before ${what} (a server write); the rest runs on the local stack and in mock mode.

Require Mock Gunny
    [Documentation]    Skips on the local stack (no AI assistant) and on live (the model's own answers) when the test
    ...                needs the mock's scripted Gunny: ${needs} says what for.
    [Arguments]    ${needs}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    IF    $TARGET == 'local'    Skip    ${GUNNY_LOCAL_OFF} ${needs} cannot be checked here.
    Skip    ${GUNNY_LIVE_SCRIPTED} ${needs} cannot be checked there.

Gunny Status
    [Documentation]    GET /ai/status from the page: {available, reason} (None when the site has no AI at all).
    ${r}=    Api Call    GET    /ai/status
    IF    ${r}[status] != 200    RETURN    ${NONE}
    RETURN    ${r}[body]

# ==============================================================================
# Checks the specs share
# ==============================================================================
Fb Checks
    [Documentation]    checks(page, include): axe (WCAG 2.1 A/AA) on ${scope}, then nothing scrolls sideways (no tolerance).
    [Arguments]    ${scope}=main
    Settle Animations
    Run Accessibility Audit    include_selector=${scope}
    Document Should Not Scroll Sideways

No Side Scroll
    [Documentation]    scrollWidth - innerWidth <= 0.
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 0    The page scrolls sideways by ${over}px.

Table Rows
    [Documentation]    page.getByRole('table').getByRole('row') count (the header row included).
    ${n}=    Execute Javascript
    ...    const t = document.querySelector('main table, main [role="table"]'); return t ? t.querySelectorAll('tr, [role="row"]').length : 0;
    RETURN    ${n}

Table Rows Should Be
    [Arguments]    ${count}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Table Rows Are    ${count}

Table Rows Are
    [Arguments]    ${count}
    ${n}=    Table Rows
    Should Be Equal As Integers    ${n}    ${count}

Visible Text Count
    [Documentation]    getByText(regex) count among the shown elements in ${scope} (innermost matches).
    [Arguments]    ${scope}    ${pattern}
    ${n}=    Execute Javascript
    ...    const root = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : (arguments[0] || document.body);
    ...    if (!root) return 0; const re = new RegExp(arguments[1]); const norm = (e) => (e.textContent || '').replace(/\\s+/g, ' ').trim();
    ...    const hit = (e) => re.test(norm(e)); const shown = (e) => e.getClientRects().length > 0 && getComputedStyle(e).visibility !== 'hidden';
    ...    return [...root.querySelectorAll('*')].filter((e) => hit(e) && ![...e.children].some(hit) && shown(e)).length;
    ...    ARGUMENTS    ${scope}    ${pattern}
    RETURN    ${n}

Visible Text Count Should Be
    [Arguments]    ${scope}    ${pattern}    ${count}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Visible Text Count Is    ${scope}    ${pattern}    ${count}

Visible Text Count Is
    [Arguments]    ${scope}    ${pattern}    ${count}
    ${n}=    Visible Text Count    ${scope}    ${pattern}
    Should Be Equal As Integers    ${n}    ${count}    ${scope} shows ${n} text(s) matching ${pattern}, not ${count}.

Select Value Should Be
    [Arguments]    ${select}    ${value}    ${timeout}=15s
    Field Value Should Be    ${select}    ${value}    ${timeout}

Choose Option Value
    [Documentation]    selectOption(value) on a <select> element.
    [Arguments]    ${select}    ${value}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${select}
    Select From List By Value    ${select}    ${value}

Choose Option Label
    [Documentation]    selectOption({label}) on a <select> element.
    [Arguments]    ${select}    ${label}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${select}
    Select From List By Label    ${select}    ${label}

Checked Option Text Should Match
    [Documentation]    picker.locator('option:checked') toHaveText(/…/).
    [Arguments]    ${select}    ${pattern}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Checked Option Text Matches    ${select}    ${pattern}

Checked Option Text Matches
    [Arguments]    ${select}    ${pattern}
    ${text}=    Execute Javascript
    ...    const o = arguments[0].selectedOptions[0]; return o ? o.textContent.replace(/\\s+/g, ' ').trim() : '';
    ...    ARGUMENTS    ${select}
    Should Match Regexp    ${text}    ${pattern}

Element Bottom Of
    [Arguments]    ${element}
    ${box}=    Element Box    ${element}
    ${bottom}=    Evaluate    $box['y'] + $box['height']
    RETURN    ${bottom}

# ==============================================================================
# Gunny's panel (top bar from 1024 px, the account menu below)
# ==============================================================================
Open Gunny Panel
    [Documentation]    openAssistant: from 1024 px the top bar's Gunny, below it the account menu's Gunny (AI assistant);
    ...                ${by_menu}: the account menu whatever the width. Returns the dialog "Gunny".
    [Arguments]    ${by_menu}=${NONE}
    IF    $by_menu is None
        ${width}=    Execute Javascript    return window.innerWidth;
        ${by_menu}=    Evaluate    int($width) < 1024
    END
    IF    ${by_menu}
        Click Role Element    button    /^Account menu/
        Click Role Element    menuitem    Gunny (AI assistant)    exact=${True}
    ELSE
        Click Role Element    button    Gunny    exact=${True}    within=header, [role="banner"]
    END
    ${dialog}=    Wait For Role Element    dialog    Gunny    exact=${True}    timeout=20
    RETURN    ${dialog}

Ask Gunny
    [Arguments]    ${dialog}    ${question}
    Fill Role Element    textbox    Your question    ${question}    within=${dialog}
    Click Role Element    button    Send    exact=${True}    within=${dialog}

Nothing Wider Than Panel
    [Documentation]    No [data-slot^="assistant-"] (and ${more}) element in the panel ends right of it; ${skip_js}: a filter
    ...                (el) => boolean of elements left out.
    [Arguments]    ${dialog}    ${selector}=[data-slot^="assistant-"]    ${skip_js}=(el) => false
    ${over}=    Execute Javascript
    ...    const panel = arguments[0]; const box = panel.getBoundingClientRect(); const skip = ${skip_js};
    ...    return [...panel.querySelectorAll(arguments[1])].filter((el) => !skip(el)).map((el) => ({slot: el.getAttribute('data-slot'), right: el.getBoundingClientRect().right})).filter((el) => el.right > box.right + 1);
    ...    ARGUMENTS    ${dialog}    ${selector}
    Should Be Empty    ${over}    Parts of Gunny's panel are wider than the panel: ${over}

# ==============================================================================
# The triage page's several-choice filters (#1009)
# ==============================================================================
Pick Filter Choices
    [Documentation]    pick(page, filter, choices): opens the filter's menu, ticks each choice, closes it with Escape.
    [Arguments]    ${filter}    @{choices}
    ${trigger}=    Wait For Role Element    button    /^${filter} /
    Click Element    ${trigger}
    Attribute Should Become    ${trigger}    aria-expanded    true
    Wait For Role Element    menuitemcheckbox
    FOR    ${choice}    IN    @{choices}
        Click Role Element    menuitemcheckbox    ${choice}    exact=${True}
    END
    Press Keys    ${NONE}    ESCAPE
    Attribute Should Become    ${trigger}    aria-expanded    false

Summary Tile Number
    [Documentation]    The number on the Overview's tile whose name starts ${label}: (e.g. Open now).
    [Arguments]    ${label}
    ${tiles}=    Wait For Role Element    list    Summary    exact=${True}    timeout=30
    ${tile}=    Wait For Role Element    button    /^${label}: \\d+\\./    within=${tiles}    timeout=20
    ${name}=    Get Element Attribute    ${tile}    aria-label
    ${name}=    Set Variable If    $name    ${name}    ${EMPTY}
    IF    not $name
        ${name}=    Execute Javascript    return arguments[0].textContent;    ARGUMENTS    ${tile}
    END
    ${n}=    Evaluate    int(re.search(r'${label}: (\\d+)\\.', $name).group(1))    modules=re
    RETURN    ${n}

Slice Banner Should Contain
    [Arguments]    ${text}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Contains    [data-slot=feedback-slice]    ${text}

Items From Overview Text
    [Arguments]    ${n}
    ${words}=    Set Variable If    int($n) == 1    item    items
    RETURN    ${n} ${words} from the Overview

# ==============================================================================
# The local stack's feedback items of a test (created, then closed)
# ==============================================================================
Create Local Feedback Item
    [Documentation]    Local: files a feedback item as the signed-in login (POST /feedback), titled "${FB_TEST_MARK}
    ...                ${title}", then sets ${status} (PATCH, a triage role) when it is not new. Remembered for the
    ...                teardown's Close Local Feedback Items Of This Test. Returns {id, title}.
    [Arguments]    ${title}    ${type}=bug    ${status}=new    ${page_url}=/protected/requests    ${description}=${NONE}
    ...    ${priority}=${NONE}
    ${full}=    Set Variable    ${FB_TEST_MARK} ${title}
    ${text}=    Set Variable If    $description is None    Made by the taf-gladm WP-12 e2e test "${TEST NAME}". Not a real finding.    ${description}
    ${body}=    Create Dictionary    type=${type}    title=${full}    description=${text}    pageUrl=${page_url}
    ...    context=${{ {'roles': [], 'viewport': '1440x900', 'recentErrors': []} }}
    ${r}=    Api Call    POST    /feedback    ${body}
    Should Be True    ${r}[status] in (200, 201)    Filing the test's feedback item was refused (${r}[status]): ${r}[body]
    ${id}=    Set Variable    ${r}[body][id]
    ${items}=    Get Variable Value    ${FB_LOCAL_ITEMS}    ${{ [] }}
    Append To List    ${items}    ${id}
    Set Test Variable    ${FB_LOCAL_ITEMS}    ${items}
    IF    $status != 'new'    Set Local Feedback Status    ${id}    ${status}
    IF    $priority is not None
        ${p}=    Api Call    PATCH    /feedback/${id}    ${{ {'priority': $priority} }}
        Should Be Equal As Integers    ${p}[status]    200    Setting #${id}'s priority: ${p}[body]
    END
    Log    Made feedback item #${id} (${full}) for this test.
    ${item}=    Create Dictionary    id=${id}    title=${full}
    RETURN    ${item}

Set Local Feedback Status
    [Arguments]    ${id}    ${status}
    ${r}=    Api Call    PATCH    /feedback/${id}    ${{ {'status': $status} }}
    Should Be Equal As Integers    ${r}[status]    200    Setting #${id} to ${status} was refused: ${r}[body]

Answer Local Feedback Item
    [Documentation]    POST /feedback/{id}/answer: the answer the reporter reads, with the status and the What's new entries
    ...                that answer it.
    [Arguments]    ${id}    ${answer}    ${status}=done    @{whats_new}
    ${body}=    Create Dictionary    status=${status}    answer=${answer}    whatsNewIds=${whats_new}
    ${r}=    Api Call    POST    /feedback/${id}/answer    ${body}
    Should Be Equal As Integers    ${r}[status]    200    Answering #${id} was refused: ${r}[body]

Page Hovers Like A Mouse
    [Documentation]    Headless Chrome reports (hover: none), so the page's @media (hover: hover) rules (Tailwind's hover:
    ...                styles) never apply however the pointer moves. This copies those rules out of their media query,
    ...                into the same cascade layer, as a desktop with a mouse would have them. Returns how many it copied.
    ${n}=    Execute Javascript
    ...    const out = [];
    ...    const walk = (rules, layer) => { for (const r of rules) {
    ...      if (r instanceof CSSLayerBlockRule) walk(r.cssRules, r.name);
    ...      else if (r instanceof CSSMediaRule && /\\(hover:\\s*hover\\)/.test(r.conditionText)) for (const x of r.cssRules) out.push(layer ? '@layer ' + layer + ' { ' + x.cssText + ' }' : x.cssText);
    ...      else if (r.cssRules && !(r instanceof CSSStyleRule)) walk(r.cssRules, layer);
    ...    } };
    ...    for (const sh of document.styleSheets) { try { walk(sh.cssRules, ''); } catch (e) {} }
    ...    const st = document.createElement('style'); st.dataset.e2e = 'hover'; st.textContent = out.join("\\n"); document.head.appendChild(st);
    ...    return out.length;
    Should Be True    ${n} > 0    The page has no (hover: hover) rules to copy.
    RETURN    ${n}

Answer As Responder
    [Documentation]    Local: answers item ${id} as demo.feedbackresponder (POST /feedback/{id}/answer needs the
    ...                FEEDBACKRESPONDER role, which neither demo.feedbackmanager nor demo.all holds), in a browser of its
    ...                own; the browser open before is closed. The login is made with scripts/add_role_logins.sh
    ...                FEEDBACKRESPONDER.
    [Arguments]    ${id}    ${answer}    ${status}=done    @{whats_new}
    # Whatever happens next, the teardown closes the items as demo.feedbackmanager.
    Set Test Variable    ${FB_ITEMS_NEED_MANAGER}    ${True}
    Close E2E Browser
    # The responder holds no General user role, so the app sends it to /accessdenied after signing in and the sign-in
    # keyword's wait for /protected fails; the session is made all the same and the API answers it.
    ${signed_in}=    Run Keyword And Return Status    Open E2E Desktop Browser    local_user=${FB_RESPONDER_LOGIN}
    IF    not ${signed_in}    Location Should Contain    /sgen-tcp/accessdenied
    Answer Local Feedback Item    ${id}    ${answer}    ${status}    @{whats_new}
    Close E2E Browser

Close Local Feedback Items Of This Test
    [Documentation]    Teardown (local): the feedback items this test made are closed (Won't do; GLADM cannot delete
    ...                feedback), the reporter's Verified mark taken back and their answers read, so nothing of the test
    ...                stays open, asks for attention or pops up for the login. Never fails.
    ${items}=    Get Variable Value    ${FB_LOCAL_ITEMS}    ${NONE}
    IF    $items is None or not $items or $TARGET != 'local'    RETURN
    # An item sent by a login that may not triage (demo.tester) is closed by demo.feedbackmanager.
    ${manager}=    Get Variable Value    ${FB_ITEMS_NEED_MANAGER}    ${False}
    IF    ${manager}
        Close E2E Browser
        Open E2E Desktop Browser    local_user=${FB_MANAGER_LOGIN}
        Goto E2E App    ${LANDING_PATH}
    END
    FOR    ${id}    IN    @{items}
        ${ok}=    Run Keyword And Return Status    Close One Local Feedback Item    ${id}
        IF    not ${ok}    Log    Test cleanup: feedback item #${id} may still be open; set it to Won't do on Admin › Feedback.    WARN
    END
    Set Test Variable    ${FB_LOCAL_ITEMS}    ${{ [] }}

Close One Local Feedback Item
    [Arguments]    ${id}
    Run Keyword And Ignore Error    Api Call    DELETE    /feedback/${id}/verified
    ${r}=    Api Call    PATCH    /feedback/${id}    ${{ {'status': 'wont_do'} }}
    Should Be Equal As Integers    ${r}[status]    200
    Run Keyword And Ignore Error    Api Call    GET    /feedback/${id}
    Run Keyword And Ignore Error    Api Call    DELETE    /feedback/${id}/verified

Local Feedback Teardown
    [Documentation]    The suite's test teardown: the test's feedback items closed, its watch log entries and records
    ...                deleted, its test round closed, then the browser closed.
    Run Keyword And Ignore Error    Close Local Feedback Items Of This Test
    Run Keyword And Ignore Error    Close Local Test Round Of This Test
    Run Keyword And Ignore Error    Delete Local Watch Entries Of This Test
    Run Keyword And Ignore Error    Delete Created Records As Their Maker
    Close E2E Browser

# ==============================================================================
# Watch log entries a local test adds
# ==============================================================================
Remember Local Watch Entry
    [Documentation]    Local: the watch log entry with subject ${subject} the test just added (newest of the unit's log)
    ...                is deleted by the teardown.
    [Arguments]    ${subject}
    Set Test Variable    ${FB_WATCH_SUBJECT}    ${subject}

Delete Local Watch Entries Of This Test
    [Documentation]    Local: deletes the watch log entries whose subject is ${FB_WATCH_SUBJECT} (Remember Local Watch Entry)
    ...                from every unit whose watch log the page loaded (DELETE needs a reason; it is kept in the audit log).
    ${subject}=    Get Variable Value    ${FB_WATCH_SUBJECT}    ${NONE}
    IF    $subject is None or $TARGET != 'local'    RETURN
    @{units}=    Execute Javascript
    ...    return [...new Set(performance.getEntriesByType('resource').map((e) => (e.name.match(/\\/units\\/(\\d+)\\/watchlogs/) || [])[1]).filter(Boolean))];
    ${removed}=    Create List
    FOR    ${unit}    IN    @{units}
        ${r}=    Api Call    GET    /units/${unit}/watchlogs?pageSize=100&sortColumn=createdAt&sortOrder=desc
        IF    ${r}[status] != 200    CONTINUE
        FOR    ${row}    IN    @{r}[body][results]
            IF    $row.get('subject') != $subject    CONTINUE
            ${d}=    Api Call    DELETE    /units/${unit}/watchlogs/${row}[id]?reason=E2E%20test%20entry%20(WP-12)
            Append To List    ${removed}    ${unit}/${row}[id]:${d}[status]
        END
    END
    Log    Watch log entries "${subject}" removed (units ${units}): ${removed}    console=True

# ==============================================================================
# A test round a local test opens for demo.tester (Help > Testing)
# ==============================================================================
Open Local Test Round For Tester
    [Documentation]    Local, signed in as demo.all (a test lead): opens a test round of the test's own with the guide
    ...                ${guide} and gives it to ${tester} (POST /testing/rounds, /testing/rounds/{id}/assignments). The
    ...                round is not started (Start round resets the test scenarios for everyone). The teardown closes it.
    [Arguments]    ${guide}    ${tester}=${FB_TESTER_LOGIN}
    ${people}=    Api Call    GET    /testing/testers
    Should Be Equal As Integers    ${people}[status]    200    GET /testing/testers: ${people}[body]
    ${ids}=    Evaluate    [p['id'] for p in people if p.get('name') == tester]    namespace=${{ {'people': $people['body'], 'tester': $tester} }}
    Should Not Be Empty    ${ids}    ${tester} is not a tester on this site.
    ${body}=    Create Dictionary    name=E2E test round (WP-12, closed after the test)    guideKeys=${{ [$guide] }}
    ${round}=    Api Call    POST    /testing/rounds    ${body}
    Should Be Equal As Integers    ${round}[status]    201    Opening a test round was refused: ${round}[body]
    Set Test Variable    ${FB_TEST_ROUND}    ${round}[body][id]
    ${give}=    Create Dictionary    reviewerIds=${ids}    guideKeys=${{ [$guide] }}
    ${assigned}=    Api Call    POST    /testing/rounds/${round}[body][id]/assignments    ${give}
    Should Be Equal As Integers    ${assigned}[status]    200    Giving ${tester} the guide was refused: ${assigned}[body]
    Log    Opened test round ${round}[body][id] with ${guide} for ${tester}.

Close Local Test Round Of This Test
    [Documentation]    Teardown (local): closes the test round the test opened (as demo.all, a test lead). Never fails.
    ${round}=    Get Variable Value    ${FB_TEST_ROUND}    ${NONE}
    IF    $round is None or $TARGET != 'local'    RETURN
    Close E2E Browser
    Open E2E Desktop Browser
    Goto E2E App    ${LANDING_PATH}
    ${r}=    Api Call    PATCH    /testing/rounds/${round}    ${{ {'status': 'closed'} }}
    IF    ${r}[status] != 200
        Log    Test cleanup: test round ${round} is still open (${r}[status]); close it on Help > Testing > Lead.    WARN
    ELSE
        Log    Closed test round ${round}.
    END
    Set Test Variable    ${FB_TEST_ROUND}    ${NONE}
