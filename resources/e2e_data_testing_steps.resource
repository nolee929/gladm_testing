*** Settings ***
Documentation     Data, feeds and testing tools steps for the WP-14 suite (tests/e2e/e2e_data_testing_tests.robot): opening a
...               page at a size (mock seeds and mock roles in mock mode only; a demo login of the right roles on the
...               local stack; the live write backstop on live), the checks the specs share (axe, nothing sideways), the
...               files the wizards are given, and the local stack's own records (data feeds, practice units, test
...               rounds, Test as) made for a test and removed in its teardown.
...               Reuses the page-reading steps of e2e_fleet_steps.resource (Toast Should Show, Location Should Match,
...               Fill Field, Select Option Containing, Address Of New Tab After Click), e2e_records_steps.resource (Main
...               Heading Should Be, Close Dialog With Cancel Or Escape, Element Should Be Gone), e2e_reports_steps.resource
...               (Element Text..., Item With Text, Role Shown Within, Skip Live If) and e2e_supply_steps.resource (Seed
...               Script, Axe Clean In, Axe Clean Page, Document Should Not Scroll Sideways).
...               Live mode: the account's own roles; every write these pages make is blocked (Block App Writes on
...               ${DT_WRITES}) and a test ends with Data Writes Should Not Have Been Tried.
...               Local mode: the feeds, practice units, test rounds and test scenarios a test makes are clearly named
...               (E2E WP-14, e2e-wp14-*) and removed in the teardown (Clean Up Local Data Of This Test); nothing the site
...               had before is changed or removed.
Library           OperatingSystem
Library           Collections
Library           ./StrictCsp.py
Resource          e2e_fixtures.resource
Resource          e2e_shared_steps.resource
Resource          e2e_fleet_steps.resource
Resource          e2e_records_steps.resource
Resource          e2e_reports_steps.resource
Resource          e2e_supply_steps.resource

*** Variables ***
# Live backstop (non-GET only): data feeds (drafts, uploads, mappings, dry runs, publish, undo, retire, tests of a
# connection, drop folder and SFTP checks, the pipeline and the federal catalogue), the export audit record (every
# download records itself first), the Data browser's export, record imports (Records › Import and the TMR/GTR uploads),
# test scenarios and the daily refresh, practice units and the end of a Test as session, My testing's answers, rounds,
# assignments, fix items and attachments, feedback, and the user's own saved settings. Feeds' column matching and
# previews are POSTs that only read, but they come after a draft is made, which live never does.
${DT_WRITES}            /feeds(/|\\?|$)|/exports/record|/data-browser/.*/export|/imports?(/|\\?|$)|/records/import|/upload|/admin/test-scenarios|/admin/test-data-refresh|/testing/acting/(practice-units|\\d+/end)|/testing/(results|requirement-results|rounds|assignments|attachments|catalog|fix-items)|/feedback|/user/\\d+/settings
# Test as tests also start and stop Test as (POST and DELETE /testing/acting, at a practice unit on live).
${DT_TEST_AS_WRITES}    /feeds(/|\\?|$)|/exports/record|/admin/test-scenarios|/testing/acting/(practice-units|\\d+/end)|/testing/(results|requirement-results|rounds|assignments|attachments|fix-items)|/feedback|/user/\\d+/settings
${DT_SSP}               ["GENERALUSER", "SystemSupportPersonnel"]
${DT_SSP_EXTRA}         ["SystemSupportPersonnel"]
${DT_DISPATCHER}        ["GENERALUSER", "DISPATCHER"]
${DT_FILES_DIR}         ${OUTPUT DIR}${/}e2e-data-files
# What the local stack's own records are called: a teardown removes only these.
${DT_LOCAL_NAME_RE}     (?i)e2e[ -]?wp-?14
${DT_LOCAL_SSP_LOGIN}   demo.systemsupportpersonnel
${DT_LOCAL_DISPATCHER}  demo.dispatcher

*** Keywords ***
# ==============================================================================
# Opening a page
# ==============================================================================
Open Data Page
    [Documentation]    Opens the browser at a size with the runtime monitors (the page's fetches are read), blocks the
    ...                writes of ${writes} on live, adds the mock seeds (${seeds}: a script run before the page, mock
    ...                only; build it with Seed Script) and goes to ${path} (none: stays on about:blank). Mock roles and
    ...                extra roles are left out on live and local. ${touch}: none = below 768 (the phone project).
    ...                ${local_user}: the demo login on the local stack (default demo.all). Live: skips when GLADM refuses
    ...                the page (unless ${denied_ok}).
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${extra_roles}=${NONE}    ${roles}=${NONE}
    ...    ${seeds}=${NONE}    ${what}=this page    ${touch}=${NONE}    ${theme}=${NONE}    ${writes}=${DT_WRITES}
    ...    ${local_user}=${NONE}    ${denied_ok}=${False}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${extra_roles}=    Set Variable    ${NONE}
        ${roles}=    Set Variable    ${NONE}
    END
    IF    $TARGET != 'local'
        ${local_user}=    Set Variable    ${NONE}
    END
    IF    $touch is None
        ${touch}=    Evaluate    int($width) < 768
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${roles}
    ...    extra_roles=${extra_roles}    theme=${theme}    runtime_monitors=${True}    local_user=${local_user}
    ${live}=    Is Live Mode
    IF    ${live}    Block App Writes    ${writes}
    IF    ${is_mock} and $seeds is not None    Add CDP Init Script    ${seeds}
    IF    $path is not None
        Goto E2E App    ${path}
        IF    not ${denied_ok}    Skip If Live Page Denied    ${what}
    END

Go Data Page
    [Documentation]    page.goto(path) + waitForLoaderDismissed in a test that is already open. Live: skips when GLADM
    ...                refuses the page.
    [Arguments]    ${path}    ${what}=this page
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${what}

Data Writes Should Not Have Been Tried
    [Documentation]    Live: the page tried no write that the backstop stopped (what the test did stayed in the page). The
    ...                user's own saved settings (/user/{id}/settings) are blocked too but not counted.
    ${live}=    Is Live Mode
    IF    not ${live}    RETURN
    ${all}=    Get Captured Fetch Requests
    ${tried}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if (f.get('status') == -2 or f.get('error') == 'BlockedByTest') and not re.search(r'/user/\\d+/settings', f.get('url', ''))]
    ...    modules=re
    Should Be Empty    ${tried}    The page tried to write on the live site (stopped by the test's backstop): ${tried}

Live Stops Before
    [Documentation]    Live: what follows writes (or downloads, which record an export first). Checks that no write was
    ...                tried and ends the test as passed. Mock and local: carry on.
    [Arguments]    ${what}
    ${live}=    Is Live Mode
    IF    not ${live}    RETURN
    Data Writes Should Not Have Been Tried
    Pass Execution    Live stops before ${what} (a server write); the rest runs on the local stack and in mock mode.

Local And Live Stop Before
    [Documentation]    Live and local: what follows reaches outside the site (a connection test to another server, which
    ...                neither may make) or needs the mock's practice server. Checks that live tried no write and ends the
    ...                test as passed. Mock: carries on.
    [Arguments]    ${what}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    Data Writes Should Not Have Been Tried
    Pass Execution    Stops before ${what} on ${TARGET}; the rest runs in mock mode (its practice server answers).

Account Roles
    [Documentation]    The signed-in account's roles as the server says (GET /me/access).
    ${me}=    Api Call    GET    /me/access
    Should Be Equal As Integers    ${me}[status]    200    GET /me/access: ${me}[body]
    RETURN    ${me}[body][roles]

Skip Live Unless Account Lacks
    [Documentation]    Live: a refusal test needs an account without ${role}; skips when the live account has it.
    [Arguments]    ${role}
    ${live}=    Is Live Mode
    IF    not ${live}    RETURN
    ${roles}=    Account Roles
    Skip If    $role in $roles    The live account has ${role}, so it is not refused; the refusal runs on local and mock.

Skip Live Unless Account Has
    [Arguments]    ${role}
    ${live}=    Is Live Mode
    IF    not ${live}    RETURN
    ${roles}=    Account Roles
    Skip If    $role not in $roles    The live account lacks ${role}, which this page needs.

Should Be Refused
    [Documentation]    expect(page).toHaveURL(/accessdenied/).
    Location Should Match    accessdenied    timeout=45

# ==============================================================================
# Checks the specs share
# ==============================================================================
Data Checks
    [Documentation]    expectClean / checks: axe (WCAG 2.1 A/AA) on ${scope} (none: the page) after the notices are dismissed
    ...                and animations settle, then nothing scrolls sideways (${tolerance} px).
    [Arguments]    ${scope}=${NONE}    ${tolerance}=0
    Settle Animations
    IF    $scope is None
        Axe Clean Page
    ELSE
        Axe Clean In    ${scope}
    END
    Page Overflow Should Be At Most    ${tolerance}

Scroll Overflow Should Be At Most
    [Arguments]    ${max}=1
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - document.documentElement.clientWidth;
    Should Be True    ${over} <= ${max}    The page scrolls sideways by ${over}px.

Is Phone Size
    [Documentation]    isPhoneSize: the viewport is narrower than 640 px.
    ${w}=    Execute Javascript    return window.innerWidth;
    ${phone}=    Evaluate    int($w) < 640
    RETURN    ${phone}

Css Element
    [Documentation]    The first shown element matching ${css} within ${scope} (waits).
    [Arguments]    ${css}    ${scope}=${NONE}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Css Element Now    ${css}    ${scope}
    RETURN    ${el}

Css Element Now
    [Arguments]    ${css}    ${scope}=${NONE}
    ${el}=    Execute Javascript
    ...    const root = !arguments[1] ? document : (typeof arguments[1] === 'string' ? document.querySelector(arguments[1]) : arguments[1]);
    ...    return root ? ([...root.querySelectorAll(arguments[0])].find((e) => e.getClientRects().length > 0) || null) : null;
    ...    ARGUMENTS    ${css}    ${scope}
    Should Not Be Equal    ${el}    ${None}    Nothing shown matches ${css}.
    RETURN    ${el}

Css Gone
    [Documentation]    toHaveCount(0) for shown elements matching ${css} (waits).
    [Arguments]    ${css}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Css Count Is Now    ${css}    0

Css Count Is Now
    [Arguments]    ${css}    ${count}
    ${n}=    Execute Javascript
    ...    return [...document.querySelectorAll(arguments[0])].filter((e) => e.getClientRects().length > 0).length;
    ...    ARGUMENTS    ${css}
    Should Be Equal As Integers    ${n}    ${count}    ${n} shown elements match ${css}, not ${count}.

Text Count In Should Be
    [Documentation]    getByText(${text}, exact) within ${scope} has ${count} shown elements (the innermost ones).
    [Arguments]    ${scope}    ${text}    ${count}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Text Count In Is    ${scope}    ${text}    ${count}

Text Count In Is
    [Arguments]    ${scope}    ${text}    ${count}
    ${n}=    Execute Javascript
    ...    const root = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : (arguments[0] || document.body);
    ...    if (!root) return 0; const t = arguments[1]; const m = /^\\/(.*)\\/([a-z]*)$/.exec(t); const re = m ? new RegExp(m[1], m[2]) : null;
    ...    const own = (el) => [...el.childNodes].filter((n) => n.nodeType === 3).map((n) => n.textContent).join('').replace(/\\s+/g, ' ').trim();
    ...    const full = (el) => (el.textContent || '').replace(/\\s+/g, ' ').trim();
    ...    const hit = (el) => re ? re.test(full(el)) : full(el) === t;
    ...    return [...root.querySelectorAll('*')].filter((el) => el.getClientRects().length > 0 && hit(el) && ![...el.children].some((c) => hit(c))).length;
    ...    ARGUMENTS    ${scope}    ${text}
    Should Be Equal As Integers    ${n}    ${count}    ${n} shown elements in ${scope} read ${text}, not ${count}.

# ==============================================================================
# Files given to a file field
# ==============================================================================
Choose Data File
    [Documentation]    setInputFiles: writes ${content} (lines joined by newlines) to ${name} in a folder of the test's own
    ...                and chooses it in ${input} (an element or locator).
    [Arguments]    ${input}    ${name}    @{lines}
    ${dir}=    Evaluate    os.path.join($DT_FILES_DIR, re.sub(r'[^A-Za-z0-9_-]+', '_', $TEST_NAME)[:80])    modules=os,re
    Create Directory    ${dir}
    ${content}=    Evaluate    '\\n'.join($lines)
    Create File    ${dir}${/}${name}    ${content}
    Choose File    ${input}    ${dir}${/}${name}
    RETURN    ${dir}${/}${name}

Choose Binary Data File
    [Arguments]    ${input}    ${name}    ${base64}
    ${dir}=    Evaluate    os.path.join($DT_FILES_DIR, re.sub(r'[^A-Za-z0-9_-]+', '_', $TEST_NAME)[:80])    modules=os,re
    Create Directory    ${dir}
    ${bytes}=    Evaluate    base64.b64decode($base64)    modules=base64
    Create Binary File    ${dir}${/}${name}    ${bytes}
    Choose File    ${input}    ${dir}${/}${name}

# ==============================================================================
# The local stack's own records, and their cleanup
# ==============================================================================
Clean Up Local Data Of This Test
    [Documentation]    Teardown, local only: removes the data feeds named E2E WP-14 / e2e-wp14-* (retired first when they
    ...                were used), archives the practice units and closes the test rounds the test made, stops Test as
    ...                for the login that started it, removes the test scenarios it loaded, then closes the browser.
    ...                Nothing else is touched.
    ${is_local}=    Is Local Mode
    # Test as belongs to the browser's sign-in: stop it there first (local and live), before that browser closes.
    ${test_as}=    Get Variable Value    ${DT_TEST_AS_LOGIN}    ${NONE}
    ${live_test_as}=    Get Variable Value    ${DT_LIVE_TEST_AS}    ${False}
    IF    $test_as is not None or ${live_test_as}
        Run Keyword And Ignore Error    Stop Test As For This Login
    END
    IF    ${is_local}
        Run Keyword And Ignore Error    Run Local Cleanup
    END
    Run Keyword And Ignore Error    Stop Strict CSP
    Close E2E Browser

Run Local Cleanup
    ${feeds}=    Get Variable Value    ${DT_FEEDS_MADE}    ${False}
    ${units}=    Get Variable Value    ${DT_PRACTICE_UNITS_MADE}    ${EMPTY}
    ${rounds}=    Get Variable Value    ${DT_ROUNDS_MADE}    ${EMPTY}
    ${test_as}=    Get Variable Value    ${DT_TEST_AS_LOGIN}    ${NONE}
    ${scenarios}=    Get Variable Value    ${DT_SCENARIOS_LOADED}    ${EMPTY}
    ${anything}=    Evaluate    bool($feeds or $units or $rounds or $test_as or $scenarios)
    IF    not ${anything}    RETURN
    Close E2E Browser
    Open E2E Desktop Browser
    # Any Test as session ${test_as} still has open (one started in a browser already closed) is ended as admin, as
    # Admin › Test sessions' End does. Only that login's sessions; never demo.all's own.
    IF    $test_as is not None
        End Open Test As Sessions Of    ${test_as}
    END
    IF    ${feeds}    Delete Local E2E Feeds
    FOR    ${unit}    IN    @{units}
        ${r}=    Api Call    POST    /testing/acting/practice-units/${unit}/archive
        Log    Cleanup: practice unit ${unit} archived (${r}[status]).
    END
    FOR    ${round}    IN    @{rounds}
        Close Local Test Round    ${round}
    END
    FOR    ${key}    IN    @{scenarios}
        Remove Local Scenario    ${key}
    END

Note Local Feeds Made
    [Documentation]    The test made (or may have made) data feeds: the teardown removes those named E2E WP-14 / e2e-wp14-*.
    Set Test Variable    ${DT_FEEDS_MADE}    ${True}

Delete Local E2E Feeds
    [Documentation]    Every data feed whose name or key says E2E WP-14 (only this suite makes them): a used one is retired
    ...                first (its rows stop being suggested), then each is deleted. Local only.
    ${is_local}=    Is Local Mode
    IF    not ${is_local}    RETURN
    ${list}=    Api Call    GET    /feeds
    IF    ${list}[status] != 200    RETURN
    FOR    ${feed}    IN    @{list}[body]
        ${mine}=    Evaluate    bool(re.search($DT_LOCAL_NAME_RE, ($feed.get('name') or '') + ' ' + ($feed.get('feedKey') or '')))    modules=re
        IF    not ${mine}    CONTINUE
        ${draft}=    Evaluate    $feed.get('status') == 'draft'
        ${retired}=    Evaluate    bool(($feed.get('summary') or {}).get('retired'))
        IF    not ${draft} and not ${retired}
            ${r}=    Api Call    POST    /feeds/${feed}[id]/retire
            Log    Cleanup: feed ${feed}[id] (${feed}[name]) retired (${r}[status]).
        END
        ${d}=    Api Call    DELETE    /feeds/${feed}[id]
        IF    not 200 <= ${d}[status] < 300
            Log    Cleanup: feed ${feed}[id] (${feed}[name]) was not deleted (${d}[status]): ${d}[body]    WARN
        END
    END

Local Feed Id Named
    [Documentation]    The id of the local feed called ${name} (fails when there is none).
    [Arguments]    ${name}
    ${list}=    Api Call    GET    /feeds
    ${id}=    Evaluate    (lambda feeds, name: next((f['id'] for f in feeds if f.get('name') == name), None))($list['body'] or [], $name)
    Should Not Be Equal    ${id}    ${None}    No data feed is called ${name}.
    RETURN    ${id}

Create Local Phone Feed
    [Documentation]    Local: a published People & phone numbers feed of the test's own, called ${name}, from ${csv} (lines),
    ...                made through the API as the Add data wizard makes it (draft, upload, automap, mapping, dry run,
    ...                name, publish). Returns its id. The teardown retires and deletes it. ${publish}=${False} leaves
    ...                it a draft with its upload, matching and check done (Not finished — continue setup).
    [Arguments]    ${name}    ${file_name}    @{csv}    ${publish}=${True}
    Note Local Feeds Made
    ${text}=    Evaluate    '\\n'.join($csv)
    ${reply}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const [name, fileName, text, publish] = [arguments[0], arguments[1], arguments[2], arguments[3]];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const token = (window.GLADM_CONFIG || {}).csrfToken;
    ...    const h = (json) => { const x = json ? {'Content-Type': 'application/json'} : {}; if (token) x['X-GLADM-CSRF'] = token; return x; };
    ...    const call = async (method, path, body, json = true) => { const r = await fetch(base + path, {method, credentials: 'include', headers: h(json && body !== undefined), body: body === undefined ? undefined : (json ? JSON.stringify(body) : body)}); const t = await r.text(); let b = t; try { b = JSON.parse(t); } catch (e) {} if (!r.ok) throw new Error(method + ' ' + path + ' ' + r.status + ' ' + t.slice(0, 300)); return b; };
    ...    (async () => {
    ...      const feed = await call('POST', '/feeds', {draft: true, name: 'People & phone numbers from ' + fileName, feedKey: 'e2e-wp14-' + Date.now().toString(36), canonicalType: 'contact', connectorKind: 'file', connectorConfig: {}});
    ...      const form = new FormData(); form.append('file', new File([text], fileName, {type: 'text/csv'}));
    ...      const up = await call('POST', '/feeds/' + feed.id + '/uploads', form, false);
    ...      const auto = await call('POST', '/feeds/' + feed.id + '/automap?uploadId=' + up.id);
    ...      const mapping = auto.mapping || auto;
    ...      await call('POST', '/feeds/' + feed.id + '/mappings', {mapping: mapping});
    ...      const run = await call('POST', '/feeds/' + feed.id + '/dry-run?uploadId=' + up.id);
    ...      if (!publish) return {id: feed.id};
    ...      await call('PUT', '/feeds/' + feed.id, {name, schedule: null, enabled: true});
    ...      await call('POST', '/feeds/' + feed.id + '/publish?fromRun=' + (run.id || (run.run && run.run.id)));
    ...      return {id: feed.id};
    ...    })().then(done, (e) => done({error: String(e)}));
    ...    ARGUMENTS    ${name}    ${file_name}    ${text}    ${publish}
    Should Not Contain    ${reply}    error    Making the local feed ${name} failed: ${reply}
    RETURN    ${reply}[id]

Record Local Practice Unit
    [Arguments]    ${unit_id}
    ${now}=    Get Variable Value    ${DT_PRACTICE_UNITS_MADE}    ${EMPTY}
    ${list}=    Evaluate    list($now or []) + [$unit_id]
    Set Test Variable    ${DT_PRACTICE_UNITS_MADE}    ${list}

Record Local Test Round
    [Arguments]    ${round_id}
    ${now}=    Get Variable Value    ${DT_ROUNDS_MADE}    ${EMPTY}
    ${list}=    Evaluate    list($now or []) + [$round_id]
    Set Test Variable    ${DT_ROUNDS_MADE}    ${list}

Record Local Scenario Loaded
    [Arguments]    ${key}
    ${now}=    Get Variable Value    ${DT_SCENARIOS_LOADED}    ${EMPTY}
    ${list}=    Evaluate    list($now or []) + [$key]
    Set Test Variable    ${DT_SCENARIOS_LOADED}    ${list}

Remove Local Scenario
    [Documentation]    Removes test scenario ${key}, which this test loaded (never one that was loaded before it).
    [Arguments]    ${key}
    IF    $key == 'moving-convoys'
        ${stop}=    Api Call    POST    /admin/practice-convoys/stop    ${{ {} }}
        Log    Cleanup: practice convoys stopped (${stop}[status]).
    END
    ${r}=    Api Call    POST    /admin/test-scenarios/${key}/remove    ${{ {'confirm': $key} }}
    IF    200 <= ${r}[status] < 300
        Log    Cleanup: test scenario ${key} removed (${r}[status]).
    ELSE
        Log    Cleanup: removing test scenario ${key} was refused (${r}[status]): ${r}[body]    WARN
    END

Scenario Status
    [Documentation]    The status of test scenario ${key} (loaded, not_loaded, ...), from GET /admin/test-scenarios.
    [Arguments]    ${key}
    ${r}=    Api Call    GET    /admin/test-scenarios
    ${status}=    Evaluate    (lambda rows, key: next((s.get('status') for s in rows if s.get('key') == key), None))(($r['body'] or {}).get('scenarios', []), $key)
    RETURN    ${status}

Close Local Test Round
    [Documentation]    Closes test round ${round} (a round is never deleted: it stays under Earlier rounds).
    [Arguments]    ${round}
    ${r}=    Api Call    PATCH    /testing/rounds/${round}    ${{ {"status": "closed"} }}
    Log    Cleanup: test round ${round} closed (${r}[status]).

Note Test As Started By
    [Documentation]    The teardown stops Test as for ${login} (signed in again as that login).
    [Arguments]    ${login}
    Set Test Variable    ${DT_TEST_AS_LOGIN}    ${login}

End Open Test As Sessions Of
    [Arguments]    ${login}
    ${r}=    Api Call    GET    /testing/acting/sessions?recent=true
    ${ids}=    Evaluate    (lambda rows, who: [x['id'] for x in rows if x.get('username') == who and not x.get('endedAt')])($r['body'] if isinstance($r['body'], list) else [], $login)
    FOR    ${id}    IN    @{ids}
        ${end}=    Api Call    POST    /testing/acting/${id}/end    ${{ {} }}
        Log    Cleanup: Test as session ${id} of ${login} ended (${end}[status]).
    END

Stop Test As For This Login
    [Documentation]    GET /testing/acting and, when a session is open, DELETE it (the app's own Stop).
    ${now}=    Api Call    GET    /testing/acting
    ${open}=    Evaluate    bool(isinstance($now['body'], dict) and $now['body'].get('session'))
    IF    ${open}
        ${r}=    Api Call    DELETE    /testing/acting
        Log    Test as stopped (${r}[status]).
    END

# ==============================================================================
# Test as
# ==============================================================================
Test As Login
    [Documentation]    The local demo login Test as tests sign in as: demo.tester (TESTER and General user), never demo.all
    ...                (whose saved session every agent shares).
    RETURN    ${LOCAL_TESTER_USER}

Open Test As Sheet From Menu
    [Documentation]    Account menu > Test as…; skips (live) when the account is not offered Test as.
    Open Account Menu
    ${live}=    Is Live Mode
    IF    ${live}
        ${offered}=    Run Keyword And Return Status    Verify Role Element Visible    menuitem    /Test as…/    timeout=5
        Skip If    not ${offered}    The live account is not offered Test as in the Account menu.
    END
    Click Role Element    menuitem    /Test as…/
    Verify Role Element Visible    dialog    Test as

Pick Test As Position
    [Documentation]    Chooses the position labelled ${label} (exact) in the Test as sheet; skips when it is not offered.
    [Arguments]    ${label}
    ${radio}=    Run Keyword And Ignore Error    Wait For Role Element    radio    ${label}    exact=${True}    within=[role="dialog"]    timeout=15
    Skip If    '${radio}[0]' != 'PASS'    Test as does not offer the ${label} position here.
    Wait Until Keyword Succeeds    10s    500ms    Choose Test As Radio    ${label}

Choose Test As Radio
    [Arguments]    ${label}
    Click Role Element    radio    ${label}    exact=${True}    within=[role="dialog"]
    # Once chosen the radio's name may carry more (a tick), so the chosen one is read by its text.
    ${chosen}=    Execute Javascript
    ...    const r = document.querySelector('[role="dialog"] [role="radio"][aria-checked="true"], [role="dialog"] input[type="radio"]:checked');
    ...    return r ? (r.innerText || (r.labels && r.labels[0] ? r.labels[0].innerText : '') || '').trim() : '';
    Should Start With    ${chosen}    ${label}

Pick First Practice Unit
    [Documentation]    Local and live: the first practice unit the sheet lists (Test as runs at a practice unit only, so no
    ...                real records change); skips when there is none. Returns its label.
    ${label}=    Run Keyword And Ignore Error    Wait Until Keyword Succeeds    20s    500ms    First Practice Unit Label
    Skip If    '${label}[0]' != 'PASS' or not $label[1]    No practice unit is listed in Test as, and Test as may only run at a practice unit here.
    Select From List By Label    xpath://*[@role="dialog"]//select    ${label}[1]
    ${chosen}=    Execute Javascript    return document.querySelector('[role="dialog"] select').value;
    Should Not Be Empty    ${chosen}    No practice unit is chosen in Test as; refusing to start at the account's own unit.
    RETURN    ${label}[1]

First Practice Unit Label
    ${label}=    Execute Javascript
    ...    const s = document.querySelector('[role="dialog"] select');
    ...    if (!s || s.disabled) return null;
    ...    const o = [...s.options].find((x) => x.value !== '' && !x.disabled && /practice|prac/i.test(x.textContent));
    ...    return o ? o.textContent.trim() : '';
    Should Not Be Equal    ${label}    ${None}
    RETURN    ${label}

Test As Banner Should Be At A Practice Unit
    [Documentation]    Safety net (local and live): if Test as ever runs at a real unit, stop it at once and fail.
    Wait Until Element Is Visible    css:[data-slot="test-as-banner"]    timeout=20s
    ${text}=    Get Text    css:[data-slot="test-as-banner"]
    IF    'Real unit' in $text
        Run Keyword And Ignore Error    Click Role Element    button    Stop    within=[data-slot="test-as-banner"]
        Fail    Test as started at a real unit (banner: ${text}); it was stopped.
    END

# ==============================================================================
# Reading the page
# ==============================================================================
Shows Text
    [Documentation]    getByText(${text}) within ${scope} is visible: some shown element's text has ${text} (as typed).
    [Arguments]    ${scope}    ${text}    ${timeout}=15s
    ${re}=    Evaluate    re.escape($text)    modules=re
    Scope Text Should Match    ${scope}    ${re}    ${timeout}

Shows No Text
    [Documentation]    getByText(${text}) within ${scope} has no shown element.
    [Arguments]    ${scope}    ${text}
    ${re}=    Evaluate    re.escape($text)    modules=re
    ${hit}=    Run Keyword And Return Status    Scope Has Text Matching    ${scope}    ${re}
    Should Not Be True    ${hit}    ${scope} shows ${text}.

Wizard Progress Should Be
    [Arguments]    ${text}    ${dialog}=[role="dialog"]
    Css Text Should Be    ${dialog} [data-testid="wizard-progress"]    ${text}    timeout=30s

Dialog Named
    [Documentation]    The shown dialog named ${name} (role dialog; /regex/ allowed).
    [Arguments]    ${name}    ${role}=dialog    ${timeout}=20
    ${el}=    Wait For Role Element    ${role}    ${name}    timeout=${timeout}
    RETURN    ${el}

Css Text Should Contain
    [Documentation]    The first element matching ${css} contains ${expected} (spaces collapsed; waits, finding it again).
    [Arguments]    ${css}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Css Text Contains Now    ${css}    ${expected}

Css Text Contains Now
    [Arguments]    ${css}    ${expected}
    ${el}=    Get WebElement    css:${css}
    Element Text Contains    ${el}    ${expected}
