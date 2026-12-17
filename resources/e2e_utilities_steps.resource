*** Settings ***
Documentation     Utilities, motor pool, naval, safety and watch log steps for the WP-11 suite
...               (tests/e2e/e2e_utilities_tests.robot): opening a page at a size (mock seeds, mock roles and the mock's
...               personas in mock mode only; the live write backstop on live), the checks the specs share (axe on main in
...               the light theme, nothing sideways), the account's own records found in the lists, a file chosen for an
...               upload field, HTML5 drag and drop, and a file a new tab shows (the operation log).
...               Reuses the page-reading steps of e2e_fleet_steps.resource (Node..., Row With Text, Toast Should Show,
...               Location Should Match, Record And Download, Downloaded Text, Address Of New Tab After Click),
...               e2e_records_steps.resource (Main Heading Should Be, Close Dialog With Cancel Or Escape, Element Should
...               Be Gone, First Listed Record Id, Listed Record Ids), e2e_reports_steps.resource (Element Text...,
...               Item With Text, Role Shown Within, Skip Live If, Downloaded CSV Rows, Fetch Count) and
...               e2e_supply_steps.resource (Seed Script, Open Naval Page, Element Should Be Gone Within, Go Back Until
...               Location Matches, Document Should Not Scroll Sideways).
...               Live mode: the account's own roles; every write these pages make is blocked (Block App Writes on
...               ${UT_WRITES}) and a test ends with Utilities Writes Should Not Have Been Tried.
Library           OperatingSystem
Library           ./ExportFiles.py
Library           ./PdfText.py
Resource          e2e_fixtures.resource
Resource          e2e_shared_steps.resource
Resource          e2e_fleet_steps.resource
Resource          e2e_records_steps.resource
Resource          e2e_reports_steps.resource
Resource          e2e_supply_steps.resource

*** Variables ***
# Live backstop (non-GET only): every Utilities write (requests and their files, locations, contents, actions and status
# overrides; operations, sites, gear, Marines, daily numbers, send-out, bring-in, undo, suggested gear, TMR links, files),
# the export audit record (every download on these pages records itself first), feedback (Report this problem), mishaps
# and citations (save, archive, recover, bulk status, files, vehicles and people), watch log entries, the motor pool
# (parking, swaps, lots and spaces), MEU/ARG naval writes, the workflow override's writes (missions, RAs, TMRs in bulk,
# status overrides), a TMR saved from an operation, and the user's own saved settings. Nothing on these pages reads with
# a POST except the request searches (/transportation-requests/search), which are not matched.
${UT_WRITES}            /utilities/|/utilities-support-requests|/exports/record|/feedback|/mishaps|/citations|/citationFiles/|/units/\\d+/watchlogs|/motor-pool/|/naval/|/missions(/|\\?|$)|/ra(/|\\?|$)|/transportation-requests(/\\d+|/bulk|\\?|$)|/transportationRequestFiles/|/user/\\d+/settings
${UT_CHIEF}             ["UTILITIESCHIEF"]
${UT_SAFETY}            ["MISHAPMANAGER(SNCO&CO)", "CITATIONMANAGER"]
${UT_MISHAP}            ["MISHAPMANAGER(SNCO&CO)"]
${UT_SSP}               ["SystemSupportPersonnel"]
${UT_FILES_DIR}         ${OUTPUT DIR}${/}e2e-utilities-files
# Playwright's dispatchEvent drag for an HTML5 draggable: dragstart on the source, dragenter, dragover and drop on the target.
${UT_DRAG_JS}           const src = arguments[0]; const dst = arguments[1]; const dt = new DataTransfer();
...                     const fire = (el, type) => el.dispatchEvent(new DragEvent(type, {bubbles: true, cancelable: true, dataTransfer: dt}));
...                     fire(src, 'dragstart'); fire(dst, 'dragenter'); fire(dst, 'dragover'); fire(dst, 'drop');

*** Keywords ***
# ==============================================================================
# Opening a page
# ==============================================================================
Open Ut Page
    [Documentation]    Opens the browser at a size with the runtime monitors (the page's fetches are read), blocks the
    ...                writes of ${writes} on live, adds the mock seeds (${seeds}: a script run before the page, mock
    ...                only; build it with Seed Script) and goes to ${path} (none: stays on about:blank). Mock roles,
    ...                extra roles, the Today job and the seeds are left out on live. ${touch}: none = below 768 (the
    ...                phone project); the specs that set their sizes "once, on desktop Chromium" pass ${False}.
    ...                ${tour_offered}: ${False} lets the mock's one-time Utilities tour offer show. Live: skips when
    ...                GLADM refuses the page. as_role_login: on the local stack, sign in as the demo login of ${roles}
    ...                (Local Login For Roles) instead of the default login, as the mock's role seed does.
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${extra_roles}=${NONE}    ${roles}=${NONE}
    ...    ${seeds}=${NONE}    ${what}=this page    ${touch}=${NONE}    ${theme}=${NONE}    ${reduced_motion}=${False}
    ...    ${today_job}=${NONE}    ${tour_offered}=${True}    ${writes}=${UT_WRITES}    ${scripts}=${NONE}
    ...    ${as_role_login}=${False}
    ${is_mock}=    Is Mock Mode
    ${local_user}=    Set Variable    ${NONE}
    IF    ${as_role_login} and $TARGET == 'local'
        ${local_user}=    Local Login For Roles    ${roles}
    END
    IF    not ${is_mock}
        ${extra_roles}=    Set Variable    ${NONE}
        ${roles}=    Set Variable    ${NONE}
        ${today_job}=    Set Variable    ${NONE}
    END
    IF    $touch is None
        ${touch}=    Evaluate    int($width) < 768
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${roles}
    ...    extra_roles=${extra_roles}    theme=${theme}    reduced_motion=${reduced_motion}    today_job=${today_job}
    ...    utilities_tour_offered=${tour_offered}    runtime_monitors=${True}    local_user=${local_user}
    Live Should Not Write    ${writes}
    IF    ${is_mock} and $seeds is not None    Add CDP Init Script    ${seeds}
    IF    $scripts is not None    Add CDP Init Script    ${scripts}
    IF    $path is not None    Go Ut Page    ${path}    ${what}

Go Ut Page
    [Documentation]    page.goto(path) + waitForLoaderDismissed in a test that is already open (a reload: the mock's store
    ...                starts over). Live: skips when GLADM refuses the page.
    [Arguments]    ${path}    ${what}=this page
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${what}

Utilities Writes Should Not Have Been Tried
    [Documentation]    Live: the page tried no write that the backstop stopped (what the test did stayed in the page). The
    ...                user's own saved settings (/user/{id}/settings) are blocked too but not counted.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${all}=    Get Captured Fetch Requests
    ${tried}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if (f.get('status') == -2 or f.get('error') == 'BlockedByTest') and not re.search(r'/user/\\d+/settings', f.get('url', ''))]
    ...    modules=re
    Should Be Empty    ${tried}    The page tried to write on the live site (stopped by the test's backstop): ${tried}

Live Stops Here
    [Documentation]    Live: what follows writes (or downloads, which record an export first). Checks that no write was
    ...                tried and ends the test as passed. Mock: carries on.
    [Arguments]    ${what}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    Utilities Writes Should Not Have Been Tried
    Pass Execution    Live stops before ${what} (a server write); the rest runs in mock mode.

# ==============================================================================
# Checks the specs share
# ==============================================================================
Ut Checks
    [Documentation]    checks(page, theme): axe (WCAG 2.1 A/AA) on ${scope} in the light theme only, then nothing scrolls
    ...                sideways (no tolerance). ${scope}=${NONE}: the whole page.
    [Arguments]    ${theme}=light    ${scope}=main
    Settle Animations
    IF    $theme == 'light'
        IF    $scope is None
            Run Accessibility Audit
        ELSE
            Run Accessibility Audit    include_selector=${scope}
        END
    END
    Document Should Not Scroll Sideways

Is Phone Width
    [Arguments]    ${width}
    ${phone}=    Evaluate    int($width) < 640
    RETURN    ${phone}

Notifications Should Contain
    [Documentation]    page.getByRole('region', {name: /Notifications/}) toContainText.
    [Arguments]    ${text}    ${timeout}=15s
    ${region}=    Wait For Role Element    region    /Notifications/    timeout=15
    Element Text Should Contain Now    ${region}    ${text}    ${timeout}

Accessible Name Of
    [Documentation]    aria-label, else aria-labelledby's text, else the text (spaces collapsed).
    [Arguments]    ${element}
    ${name}=    Execute Javascript
    ...    const el = arguments[0]; const lb = el.getAttribute('aria-labelledby');
    ...    const t = el.getAttribute('aria-label') || (lb ? lb.split(/\\s+/).map((id) => (document.getElementById(id) || {}).textContent || '').join(' ') : el.textContent) || '';
    ...    return t.replace(/\\s+/g, ' ').trim();
    ...    ARGUMENTS    ${element}
    RETURN    ${name}

Accessible Name Should Be
    [Arguments]    ${element}    ${expected}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Accessible Name Is    ${element}    ${expected}

Accessible Name Is
    [Arguments]    ${element}    ${expected}
    ${name}=    Accessible Name Of    ${element}
    Should Be Equal    ${name}    ${expected}

Accessible Name Should Match
    [Arguments]    ${element}    ${pattern}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Accessible Name Matches    ${element}    ${pattern}

Accessible Name Matches
    [Arguments]    ${element}    ${pattern}
    ${name}=    Accessible Name Of    ${element}
    Should Match Regexp    ${name}    ${pattern}

Fill Ut Field
    [Documentation]    locator.fill on a field found by role and name (in ${within}): its text replaced, typed.
    [Arguments]    ${role}    ${name}    ${text}    ${within}=${NONE}    ${exact}=${False}
    ${field}=    Wait For Role Element    ${role}    ${name}    exact=${exact}    within=${within}    timeout=20
    Fill Field    ${field}    ${text}
    RETURN    ${field}

Type Slowly Into
    [Documentation]    pressSequentially: the text typed key by key into a field that already has the focus or is clicked.
    [Arguments]    ${field}    ${text}
    # Mid-screen: on a phone the sticky step actions bar covers the lower edge.
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${field}
    Click Element    ${field}
    Press Keys    ${field}    ${text}

Select Option By Index
    [Documentation]    selectOption({index}).
    [Arguments]    ${select}    ${index}=1
    Select From List By Index    ${select}    ${index}

# ==============================================================================
# The live account's own records
# ==============================================================================
First Site Path On Operation Page
    [Documentation]    On an operation's page: the first site link's path (protected/utilities/operations/{id}/sites/{id}),
    ...                or None.
    Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main a[href*="/sites/"]    timeout=20s
    ${path}=    Execute Javascript
    ...    for (const a of document.querySelectorAll('main a[href]')) { const m = new URL(a.href).pathname.match(/protected\\/utilities\\/operations\\/\\d+\\/sites\\/\\d+$/); if (m) return m[0]; }
    ...    return null;
    RETURN    ${path}

Live First Operation Site
    [Documentation]    Live: the first listed Utilities operation that has a site; returns the site's path (skips when
    ...                none of the first ${limit} has one).
    [Arguments]    ${limit}=5
    ${ids}=    Listed Ids On    protected/utilities/operations    protected/utilities/operations    ${limit}
    FOR    ${id}    IN    @{ids}
        Go Ut Page    protected/utilities/operations/${id}    a Utilities operation
        ${site}=    First Site Path On Operation Page
        IF    $site is not None    RETURN    ${site}
    END
    Skip    None of the first ${limit} live Utilities operations has a site.

Listed Ids On
    [Documentation]    The ids ${list_path} links to under ${base} (at most ${limit}); skips (live) or fails (mock) when there
    ...                are none.
    [Arguments]    ${list_path}    ${base}    ${limit}=5
    Go Ut Page    ${list_path}    ${list_path}
    ${ids}=    Listed Record Ids    ${base}    ${limit}
    ${n}=    Get Length    ${ids}
    ${is_mock}=    Is Mock Mode
    IF    ${n} == 0 and not ${is_mock}    Skip    The live ${list_path} lists nothing.
    Should Not Be Empty    ${ids}    ${list_path} lists nothing.
    RETURN    ${ids}

# ==============================================================================
# Files, drag and drop, a new tab's file
# ==============================================================================
Choose File Into
    [Documentation]    setInputFiles on a file input (an element): writes ${content} to ${name} (a folder per test) first.
    [Arguments]    ${input}    ${name}    ${content}
    ${dir}=    Set Variable    ${UT_FILES_DIR}${/}${TEST NAME}
    Create Directory    ${dir}
    Create File    ${dir}${/}${name}    ${content}
    Choose File    ${input}    ${dir}${/}${name}

Drag Element Onto
    [Documentation]    HTML5 drag and drop event by event (a mouse drag in headless Chromium does not always start one).
    [Arguments]    ${source}    ${target}
    Execute Javascript    ${UT_DRAG_JS}    ARGUMENTS    ${source}    ${target}

File Shown In New Tab
    [Documentation]    Clicks ${element}, which opens a new tab showing a file (a blob: address the page made); reads the
    ...                file back through this page (the blob is the opener's) and returns it as base64.
    [Arguments]    ${element}
    ${url}=    Address Of New Tab After Click    ${element}
    Should Match Regexp    ${url}    ^blob:
    ${b64}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    fetch(arguments[0]).then((r) => r.arrayBuffer()).then((b) => { const u = new Uint8Array(b); let s = '';
    ...      for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode.apply(null, u.subarray(i, i + 0x8000)); done(btoa(s)); })
    ...      .catch((e) => done(null));
    ...    ARGUMENTS    ${url}
    Should Not Be Equal    ${b64}    ${None}    The new tab's file could not be read back.
    RETURN    ${b64}

Download From
    [Documentation]    Mock only (downloads record an export first): clicks ${element} and returns the file it saves
    ...                ({name, base64}).
    [Arguments]    ${element}
    Capture Next Download
    Click Element    ${element}
    ${file}=    Get Captured Download
    RETURN    ${file}

Fill Ask Step One If Empty
    [Documentation]    Local: step 1's required boxes as a person fills them (the mock's requester persona has them
    ...                filled): a typed exercise, a place picked from GLADM's list (its grid fills in), a contact and
    ...                a phone.
    ${exercise}=    Wait For Role Element    combobox    /^Exercise or event/    timeout=20
    ${value}=    Get Value    ${exercise}
    IF    not $value
        Fill Field    ${exercise}    E2E exercise
        Press Keys    None    ESCAPE
    END
    ${where}=    Wait For Role Element    combobox    /^Where/
    ${value}=    Get Value    ${where}
    IF    not $value
        Fill Field    ${where}    Camp
        Click Role Element    option    /^Camp/    timeout=20
    END
    ${contact}=    Wait For Role Element    textbox    /^Contact/
    ${value}=    Get Value    ${contact}
    IF    not $value    Fill Field    ${contact}    Sgt E2E Tester
    ${phone}=    Wait For Role Element    textbox    /^Phone/
    ${value}=    Get Value    ${phone}
    IF    not $value    Fill Field    ${phone}    760-555-0142

Note Local Ut Requests Before This Test
    [Documentation]    Remembers the Utilities requests the local stack has now (Delete Local Ut Requests Of This Test
    ...                deletes the ones added after). Called after the browser opens.
    ${ids}=    Local Ut Request Ids
    Set Test Variable    ${E2E_UT_REQUESTS_BEFORE}    ${ids}

Local Ut Request Ids
    ${r}=    Api Call    GET    /utilities-support-requests?size=500
    Should Be True    200 <= ${r}[status] < 300    GET /utilities-support-requests: ${r}[status]
    ${ids}=    Evaluate    [x['id'] for x in ($r['body'] or {}).get('results', [])]
    RETURN    ${ids}

Delete Local Ut Requests Of This Test
    [Documentation]    Local: deletes the Utilities requests this test added (DELETE /utilities-support-requests/{id}).
    ...                Only a Draft can be deleted: a sent one is taken back to Draft first (POST .../actions/take-back).
    ${before}=    Get Variable Value    ${E2E_UT_REQUESTS_BEFORE}    ${NONE}
    IF    $before is None    RETURN
    ${now}=    Local Ut Request Ids
    FOR    ${id}    IN    @{now}
        IF    $id in $before    CONTINUE
        ${d}=    Api Call    DELETE    /utilities-support-requests/${id}
        IF    ${d}[status] == 409
            ${back}=    Create Dictionary    reason=E2E test cleanup: the test's request is deleted
            Api Call    POST    /utilities-support-requests/${id}/actions/take-back    ${back}
            ${d}=    Api Call    DELETE    /utilities-support-requests/${id}
        END
        IF    200 <= ${d}[status] < 300
            Log    Deleted Utilities request ${id} made by this test.
        ELSE
            Log    Test cleanup: Utilities request ${id} is left (${d}[status]); delete it by hand.    WARN
        END
    END

