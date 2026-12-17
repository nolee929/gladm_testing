*** Settings ***
Documentation     Accounts, sessions, admin and settings steps for the WP-13 suite
...               (tests/e2e/e2e_accounts_admin_tests.robot): opening a page at a size (mock seeds and mock roles in mock
...               mode only; the live write backstop on live; another demo login, or the suite's own session login, on
...               local), the account's roles on live, writes held back in the page (the request a page would send is
...               read, never sent), the test's own changes put back, and the session tests' own sign-ins.
...               Reuses the page-reading steps of e2e_fleet_steps.resource (Node..., Toast Should Show, Fill Field,
...               Select By Value Or Label, Location Should Match, Record And Download, Downloaded Text),
...               e2e_records_steps.resource (Main Heading Should Be, Close Dialog With Cancel Or Escape, Element Should
...               Be Gone, Accessible Description Should Match), e2e_reports_steps.resource (Element Text..., Skip Live
...               If, Role Shown Within) and e2e_supply_steps.resource (Seed Script, Clock Script, Axe Clean In, Document
...               Should Not Scroll Sideways).
Library           OperatingSystem
Resource          e2e_fixtures.resource
Resource          e2e_shared_steps.resource
Resource          e2e_fleet_steps.resource
Resource          e2e_records_steps.resource
Resource          e2e_reports_steps.resource
Resource          e2e_supply_steps.resource

*** Variables ***
# Live backstop (non-GET only): account requests (public and signed in) and their decisions, users, roles, locks and
# sign-in accounts, units (profile, settings, capacity colors, moves and merges), the user's own settings and notice
# preferences, system settings and features, announcements, unit and system notices, route segments, valid model
# combinations, the Knowledge Base sync, System Tools, the export audit record, comments and feedback.
${AA_WRITES}            /public/account-requests|/permissions|/user/|/admin/|/access-requests|/users(/|\\?|$)|/units/\\d+|/units(\\?|$)|/me/|/user/\\d+/settings|/system/|/announcements|/messages|/routesegments|/route-segments|/vmc|/valid-model|/knowledge-base|/exports/record|/comments|/feedback|/notices
${AA_SSP}               ["SystemSupportPersonnel"]
${AA_SSP_ROLES}         ["GENERALUSER", "SystemSupportPersonnel"]
${AA_STAFF_ROLES}       ["GENERALUSER", "SystemSupportPersonnel", "MEFG4MANAGER", "UNITSUPERVISOR"]
# The demo login the session tests sign in as on the local stack (sign out, session ends, the 3-device cap, idle
# warnings, Add a sign-in device): no other test or agent uses it, and its session is kept in its own file, so nothing
# they do touches demo.all's shared session. GENERALUSER and MASTERLOGREVIEW, TCPT only.
${AA_SESSION_LOGIN}     demo.masterlogreview
${AA_SESSION_FILE}      ${AUTH_DIR}/local_${AA_SESSION_LOGIN}.wp13.json
# A login whose own settings the tests may change for a moment (Display settings): not demo.all, whose settings the
# other tests read.
${AA_SETTINGS_LOGIN}    demo.masterlogreview
# demo.systemsupportpersonnel: System Support alone (GENERALUSER and SystemSupportPersonnel).
${AA_SSP_LOGIN}         demo.systemsupportpersonnel

*** Keywords ***
# ==============================================================================
# Opening a page
# ==============================================================================
Open Aa Page
    [Documentation]    Opens the browser at a size with the runtime monitors (the page's fetches are read), blocks the
    ...                writes of ${writes} on live (only: the local stack takes the writes), adds the mock seeds (${seeds}, a script run before the page: mock only)
    ...                and goes to ${path} (none: stays on the landing page). Mock roles and extra roles are left out on
    ...                live and local. ${login}: on the local stack, sign in as this demo login instead of demo.all.
    ...                ${session}: on the local stack, sign in as ${AA_SESSION_LOGIN} with its own saved session. ${public}:
    ...                a page that needs no sign-in (no app shell to wait for). Live: skips when GLADM refuses the page.
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${roles}=${NONE}    ${extra_roles}=${NONE}
    ...    ${seeds}=${NONE}    ${scripts}=${NONE}    ${what}=this page    ${touch}=${NONE}    ${login}=${NONE}
    ...    ${session}=${False}    ${reduced_motion}=${False}    ${timezone}=${NONE}    ${writes}=${AA_WRITES}
    ...    ${public}=${False}
    ${is_mock}=    Is Mock Mode
    ${local_user}=    Set Variable    ${NONE}
    ${session_file}=    Set Variable    ${NONE}
    IF    $TARGET == 'local' and not ${is_mock}
        IF    ${session}
            ${local_user}=    Set Variable    ${AA_SESSION_LOGIN}
            ${session_file}=    Set Variable    ${AA_SESSION_FILE}
        ELSE IF    $login is not None
            ${local_user}=    Set Variable    ${login}
        END
    END
    IF    not ${is_mock}
        ${roles}=    Set Variable    ${NONE}
        ${extra_roles}=    Set Variable    ${NONE}
    END
    IF    $touch is None
        ${touch}=    Evaluate    int($width) < 768
    END
    # A sign-in at a narrow size cannot press the DoD notice's button (the classification banner lies over it): the
    # saved session is made at 1440 first.
    IF    $local_user is not None and int($width) < 1024
        ${file}=    Set Variable If    $session_file is None    ${AUTH_DIR}/local_${local_user}.json    ${session_file}
        ${have}=    Run Keyword And Return Status    File Should Exist    ${file}
        IF    not ${have}
            Open E2E Desktop Browser    width=1440    height=900    local_user=${local_user}    local_session_file=${session_file}
            Close E2E Browser
        END
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${roles}
    ...    extra_roles=${extra_roles}    reduced_motion=${reduced_motion}    timezone_id=${timezone}
    ...    runtime_monitors=${True}    local_user=${local_user}    local_session_file=${session_file}
    ${is_live}=    Is Live Mode
    IF    ${is_live}    Block App Writes    ${writes}
    IF    ${is_mock} and $seeds is not None    Add CDP Init Script    ${seeds}
    IF    $scripts is not None    Add CDP Init Script    ${scripts}
    IF    $path is None    RETURN
    IF    ${public}
        Goto E2E Public Page    ${path}
    ELSE
        Go Aa Page    ${path}    ${what}
    END

Go Aa Page
    [Documentation]    page.goto(path) + waitForLoaderDismissed in a test that is already open. Live: skips when GLADM refuses
    ...                the page.
    [Arguments]    ${path}    ${what}=this page
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${what}

Account Roles
    [Documentation]    The signed-in account's roles (GET /me/access), or an empty list when they cannot be read.
    ${me}=    Api Call    GET    /me/access
    ${roles}=    Evaluate    ($me['body'] or {}).get('roles', []) if isinstance($me['body'], dict) else []
    RETURN    ${roles}

Skip Live Without Role
    [Documentation]    Live: skips unless the account holds ${role} (the test needs what that role sees).
    [Arguments]    ${role}    ${what}=this page
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    ${roles}=    Account Roles
    Skip If    $role not in $roles    The live account does not hold ${role}, which ${what} needs.

Skip Live With Role
    [Documentation]    Live: skips when the account holds ${role} (the test needs a person without it).
    [Arguments]    ${role}    ${why}
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    ${roles}=    Account Roles
    Skip If    $role in $roles    The live account holds ${role}: ${why}

# ==============================================================================
# Writes: kept off live, held back in the page, or stopped before
# ==============================================================================
Aa Writes Tried
    [Documentation]    The non-GET calls the page made to ${AA_WRITES} (live: stopped by the backstop), without the user's
    ...                own saved settings (/user/{id}/settings), which the shell saves by itself.
    ${all}=    Get Captured Fetch Requests
    ${tried}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if f.get('method', 'GET') != 'GET' and re.search($AA_WRITES, f.get('url', '')) and not re.search(r'/user/\\d+/settings', f.get('url', ''))]
    ...    modules=re
    RETURN    ${tried}

Aa Writes Should Not Have Been Tried
    [Documentation]    Live (and local, where the test stops before a write as well): the page sent no write.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${tried}=    Aa Writes Tried
    Should Be Empty    ${tried}    The page tried to write (stopped by the test's backstop on live): ${tried}

Live Stops Here
    [Documentation]    Live: what follows writes (or downloads, which record an export first). Checks that no write was
    ...                tried and ends the test as passed. Mock and local: carry on.
    [Arguments]    ${what}
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    Aa Writes Should Not Have Been Tried
    Pass Execution    Live stops before ${what} (a server write); the rest runs on the local stack and in mock mode.

Shared Site Stops Here
    [Documentation]    Live and local: what follows changes something every person on the site meets (the other test
    ...                runs on the shared local stack too), so the test checks that nothing was sent and ends as passed.
    ...                Mock: carries on.
    [Arguments]    ${what}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    Aa Writes Should Not Have Been Tried
    Pass Execution    Stops before ${what}: it reaches everyone on the site; the rest runs in mock mode.

Hold Back Writes To
    [Documentation]    Live and local: the page's non-GET calls to ${url_regex} are kept in the page and never sent (read
    ...                with Held Back Write). Mock: the mock answers them.
    [Arguments]    ${url_regex}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Block App Writes    ${url_regex}

Held Back Write
    [Documentation]    The last ${method} call to a URL matching ${url_regex} that the page made ({url, body}); waits for it.
    [Arguments]    ${method}    ${url_regex}    ${timeout}=15s
    ${hit}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Fetch Made    ${method}    ${url_regex}
    RETURN    ${hit}

Fetch Made
    [Arguments]    ${method}    ${url_regex}
    ${all}=    Get Captured Fetch Requests    method=${method}
    ${hits}=    Evaluate    list(filter(lambda f, r=$url_regex: re.search(r, f.get('url', '')), $all))    modules=re
    Should Not Be Empty    ${hits}    The page made no ${method} to ${url_regex}.
    RETURN    ${hits}[-1]

Fetch Body
    [Documentation]    The JSON body of a captured call.
    [Arguments]    ${fetch}
    ${body}=    Evaluate    json.loads($fetch.get('body') or 'null')    modules=json
    RETURN    ${body}

Query Of
    [Documentation]    The query parameters of a captured call ({name: value}).
    [Arguments]    ${fetch}
    ${q}=    Evaluate    dict(urllib.parse.parse_qsl(urllib.parse.urlsplit($fetch['url']).query))    modules=urllib.parse
    RETURN    ${q}

# ==============================================================================
# Reading the page
# ==============================================================================
Labelled Count Should Be
    [Documentation]    getByLabel(${label}) toHaveCount(${count}) in ${scope} (shown fields only).
    [Arguments]    ${label}    ${count}    ${exact}=${False}    ${scope}=body    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Labelled Count Is    ${label}    ${count}    ${exact}    ${scope}

Labelled Count Is
    [Arguments]    ${label}    ${count}    ${exact}    ${scope}
    ${n}=    Execute Javascript
    ...    const root = document.querySelector(arguments[0]); const want = arguments[1].toLowerCase(); const exact = arguments[2];
    ...    const names = (el) => { const parts = []; if (el.getAttribute('aria-label')) parts.push(el.getAttribute('aria-label')); const lb = el.getAttribute('aria-labelledby'); if (lb) for (const id of lb.split(/\\s+/)) { const n = document.getElementById(id); if (n) parts.push(n.textContent); } for (const l of (el.labels || [])) parts.push(l.textContent); return parts.map((t) => t.replace(/\\s+/g, ' ').trim().toLowerCase()); };
    ...    return root ? [...root.querySelectorAll('input, select, textarea')].filter((el) => el.getClientRects().length && names(el).some((n) => exact ? n === want : n.includes(want))).length : 0;
    ...    ARGUMENTS    ${scope}    ${label}    ${exact}
    Should Be Equal As Integers    ${n}    ${count}    ${n} fields labelled "${label}", not ${count}.

Fill Labelled
    [Documentation]    getByLabel(${label}).fill(${text}).
    [Arguments]    ${label}    ${text}    ${scope}=body    ${exact}=${False}
    ${field}=    Labelled Control    ${scope}    ${label}    ${exact}
    Fill Field    ${field}    ${text}
    RETURN    ${field}

Fill Role Textbox
    [Documentation]    getByRole('textbox', {name}).fill(${text}).
    [Arguments]    ${name}    ${text}    ${within}=${NONE}    ${exact}=${False}
    ${field}=    Wait For Role Element    textbox    ${name}    exact=${exact}    within=${within}
    Fill Field    ${field}    ${text}
    RETURN    ${field}

Page Overflow
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    RETURN    ${over}

Page Should Fit Width
    [Documentation]    scrollWidth - innerWidth is at most ${slack} px.
    [Arguments]    ${slack}=1
    ${over}=    Page Overflow
    Should Be True    ${over} <= ${slack}    The page scrolls sideways by ${over}px.

Box Of
    [Documentation]    The element's bounding box {x, y, width, height, right, bottom} after scrolling it into view.
    [Arguments]    ${element}
    ${box}=    Execute Javascript
    ...    arguments[0].scrollIntoView({block: 'nearest', inline: 'nearest'}); const r = arguments[0].getBoundingClientRect();
    ...    return {x: r.x, y: r.y, width: r.width, height: r.height, right: r.right, bottom: r.bottom};
    ...    ARGUMENTS    ${element}
    RETURN    ${box}

Element Should Sit Inside Width
    [Arguments]    ${element}    ${width}    ${what}=The element
    ${box}=    Box Of    ${element}
    Should Be True    ${box}[x] >= 0 and ${box}[right] <= int(${width}) + 0.5    ${what} is not inside the screen (${box}).

Role Count Now Should Be
    [Documentation]    getByRole(...) toHaveCount(${count}) (waits).
    [Arguments]    ${role}    ${name}    ${count}    ${within}=${NONE}    ${exact}=${False}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Role Count Is Now    ${role}    ${name}    ${count}    ${within}    ${exact}

Role Count Is Now
    [Arguments]    ${role}    ${name}    ${count}    ${within}    ${exact}
    ${n}=    Count Role Elements    ${role}    ${name}    exact=${exact}    within=${within}
    Should Be Equal As Integers    ${n}    ${count}    ${n} ${role} elements named ${name}, not ${count}.

Is Checked
    [Documentation]    A checkbox, radio or switch is on (aria-checked or checked).
    [Arguments]    ${element}
    ${on}=    Execute Javascript
    ...    const el = arguments[0]; const a = el.getAttribute('aria-checked'); return a !== null ? a === 'true' : !!el.checked;
    ...    ARGUMENTS    ${element}
    RETURN    ${on}

Checked Should Be
    [Arguments]    ${element}    ${expected}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Checked Is    ${element}    ${expected}

Checked Is
    [Arguments]    ${element}    ${expected}
    ${on}=    Is Checked    ${element}
    Should Be Equal    ${on}    ${expected}    Checked is ${on}.

Aa Axe
    [Documentation]    axe (WCAG 2.1 A/AA) on ${scope} (${NONE}: the whole page), notices dismissed and animations settled.
    [Arguments]    ${scope}=${NONE}
    Dismiss Sonner Notifications
    Settle Animations
    IF    $scope is None
        Run Accessibility Audit
    ELSE
        Run Accessibility Audit    include_selector=${scope}
    END

# ==============================================================================
# request-account-type
# ==============================================================================
Open Request Account
    [Documentation]    The public Request an account page (needs no sign-in). Live and local: its POST
    ...                /public/account-requests is held back in the page (the site allows 3 a client address an hour, and
    ...                a request on live would reach its administrators): the body the page would send is checked.
    [Arguments]    ${width}    ${height}
    Open Aa Page    request-account    ${width}    ${height}    public=${True}
    Hold Back Writes To    /public/account-requests

Fill Common Request Fields
    Fill Labelled    First name    Sam
    Fill Labelled    Last name    Ortiz
    Fill Labelled    Work email    sam.ortiz@acme.example.com
    ${job}=    Labelled Control    body    What you'll do in
    Select By Value Or Label    ${job}    Planner
    Fill Labelled    Why you need an account    I support the battalion with convoy planning.
    Fill Labelled    Their name    Maj Kim
    Fill Labelled    Their email    kim@example.mil

Request Sent Should Show
    [Documentation]    Mock: the page says Request sent. Live and local: the request was held back (not sent), so only
    ...                the body is checked.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    Verify Role Element Visible    heading    Request sent    level=1    timeout=15

Sent Account Requests
    [Documentation]    The bodies of the POST /public/account-requests the page made (held back on live and local).
    ${all}=    Get Captured Fetch Requests    url_substring=/public/account-requests    method=POST
    ${bodies}=    Evaluate    [json.loads(f.get('body') or 'null') for f in $all]    modules=json
    RETURN    ${bodies}

Check Contractor Asks Without A Unit
    [Arguments]    ${width}    ${height}
    Open Request Account    ${width}    ${height}
    # Step 1: three big choices, nothing else to fill in yet.
    ${step1}=    Wait For Role Element    group    Step 1 of 2: Are you…    timeout=20
    Labelled Count Should Be    First name    0
    ${choices}=    Execute Javascript    return [...arguments[0].querySelectorAll('button')];    ARGUMENTS    ${step1}
    FOR    ${choice}    IN    @{choices}
        ${box}=    Box Of    ${choice}
        Should Be True    ${box}[height] >= 56 and ${box}[x] >= 0 and ${box}[right] <= ${width}    A choice is too small or off screen: ${box}
    END
    Page Should Fit Width
    Aa Axe
    Click Role Element    button    /^Contractor/    within=${step1}
    # Step 2: the contractor's fields; the unit is optional.
    Verify Role Element Focused    heading    Step 2 of 2: Your details
    Node Text Should Be    [data-testid="request-account-type-chosen"]    Asking as: Contractor. Change
    Labelled Count Should Be    Unit    0    exact=${True}
    Click Role Element    button    Send request    exact=${True}
    ${summary}=    Wait For Role Element    alert
    Element Text Should Contain Now    ${summary}    Enter your company.
    ${text}=    Get Text    ${summary}
    Should Not Contain    ${text}    Enter your unit.
    # Change and back clears the problems; what was typed stays.
    Fill Labelled    First name    Sam
    Click Role Element    button    Change    exact=${True}
    Verify Role Element Focused    button    /^Contractor/
    Click Role Element    button    /^Contractor/
    Role Count Now Should Be    alert    ${NONE}    0
    ${first}=    Labelled Control    body    First name
    Field Value Should Be    ${first}    Sam
    Fill Common Request Fields
    Fill Labelled    Company    Acme Logistics LLC
    Fill Labelled    Contract or task order number (optional)    N00014-26-F-0042
    ${unit}=    Labelled Control    body    Supporting unit (optional)
    Accessible Description Should Match    ${unit}    ^If you don't know it, your sponsor or the admin will set it\\.$
    Verify Role Element Visible    group    Government sponsor
    Page Should Fit Width
    Aa Axe
    Click Role Element    button    Send request    exact=${True}
    Request Sent Should Show
    ${expected}=    Create Dictionary    requesterType=CONTRACTOR    firstName=Sam    lastName=Ortiz
    ...    email=sam.ortiz@acme.example.com    company=Acme Logistics LLC    contractNumber=N00014-26-F-0042
    ...    roleWanted=Planner    reason=I support the battalion with convoy planning.    sponsorName=Maj Kim
    ...    sponsorEmail=kim@example.mil
    ${bodies}=    Wait Until Keyword Succeeds    10s    250ms    Sent Account Requests Should Number    1
    Should Be Equal    ${bodies}[0]    ${expected}

Sent Account Requests Should Number
    [Arguments]    ${count}
    ${bodies}=    Sent Account Requests
    Length Should Be    ${bodies}    ${count}
    RETURN    ${bodies}

Check Military Still Give Their Unit
    [Arguments]    ${width}    ${height}
    Open Request Account    ${width}    ${height}
    Click Role Element    button    /^Military/    timeout=20
    Node Text Should Be    [data-testid="request-account-type-chosen"]    Asking as: Military. Change
    Labelled Count Should Be    Company    0
    Fill Common Request Fields
    Click Role Element    button    Send request    exact=${True}
    ${summary}=    Wait For Role Element    alert
    Element Text Should Contain Now    ${summary}    Enter your unit.
    ${unit}=    Labelled Control    body    Unit    exact=${True}
    Attribute Should Become    ${unit}    aria-invalid    true
    ${bodies}=    Sent Account Requests
    Should Be Empty    ${bodies}
    Fill Field    ${unit}    1st Bn, 7th Marines
    Role Count Now Should Be    alert    ${NONE}    0
    Page Should Fit Width
    Aa Axe
    Click Role Element    button    Send request    exact=${True}
    Request Sent Should Show
    ${bodies}=    Wait Until Keyword Succeeds    10s    250ms    Sent Account Requests Should Number    1
    Should Be Equal    ${bodies}[0][requesterType]    MILITARY
    Should Be Equal    ${bodies}[0][unitText]    1st Bn, 7th Marines
    Dictionary Should Not Contain Key    ${bodies}[0]    company

# ==============================================================================
# unit-settings-save-all, unit-settings-zone-search
# ==============================================================================
Remember Unit Profile And Colors
    [Documentation]    Local: notes the signed-in unit's MCC and capacity colors, so Put Back Unit Profile And Colors can
    ...                restore them (also from the teardown, when the test stops half way).
    ${me}=    Api Call    GET    /me/access
    ${unit}=    Set Variable    ${me}[body][unit][id]
    ${profile}=    Api Call    GET    /units/${unit}
    ${colors}=    Api Call    GET    /units/${unit}/capacity-thresholds
    Should Be Equal As Integers    ${colors}[status]    200    Capacity colors of unit ${unit}: ${colors}[body]
    ${kept}=    Evaluate    {"unit": $unit, "mcc": $profile["body"].get("mcc"), "colors": $colors["body"]}
    Set Test Variable    ${AA_UNIT_TO_PUT_BACK}    ${kept}
    RETURN    ${kept}

Put Back Unit Profile And Colors
    [Documentation]    Local: the unit's MCC and capacity colors as Remember Unit Profile And Colors found them. Nothing
    ...                when nothing was remembered or nothing changed.
    ${kept}=    Get Variable Value    ${AA_UNIT_TO_PUT_BACK}    ${NONE}
    IF    $kept is None    RETURN
    ${unit}=    Set Variable    ${kept}[unit]
    ${now}=    Api Call    GET    /units/${unit}
    IF    $now['body'].get('mcc') != $kept['mcc']
        ${mcc}=    Evaluate    $kept['mcc'] or ''
        ${put}=    Api Call    PUT    /units/${unit}    ${{ {'mcc': $mcc} }}
        IF    not 200 <= ${put}[status] < 300
            Log    Test cleanup: unit ${unit}'s MCC is not back to "${mcc}" (${put}[status]: ${put}[body]).    WARN
        END
    END
    ${colors}=    Api Call    GET    /units/${unit}/capacity-thresholds
    ${same}=    Evaluate    (lambda a, b: all(a.get(k) == b.get(k) for k in ('blackThreshold', 'redThreshold', 'yellowThreshold')))($colors['body'], $kept['colors'])
    IF    not ${same}
        ${put}=    Api Call    PUT    /units/${unit}/capacity-thresholds    ${kept}[colors]
        IF    not 200 <= ${put}[status] < 300
            Log    Test cleanup: unit ${unit}'s capacity colors are not back (${put}[status]: ${put}[body]).    WARN
        END
    END
    Set Test Variable    ${AA_UNIT_TO_PUT_BACK}    ${NONE}

Check Save All Changes
    [Arguments]    ${width}    ${height}
    Open Aa Page    protected/records/unit/settings    ${width}    ${height}    what=Unit settings
    ${is_local}=    Is Local Mode
    IF    ${is_local}    Remember Unit Profile And Colors
    ${mcc}=    Wait For Role Element    textbox    MCC    exact=${True}    timeout=20
    ${was}=    Field Value    ${mcc}
    ${new_mcc}=    Set Variable If    $was == 'A1'    B2    A1
    Fill Field    ${mcc}    ${new_mcc}
    Role Count Now Should Be    region    Save all changes    0    exact=${True}
    ${colors}=    Wait For Role Element    form    Capacity colors    exact=${True}
    ${status}=    Wait For Role Element    status    within=${colors}
    Element Text Should Contain Now    ${status}    Green
    ${yellow}=    Wait For Role Element    textbox    Yellow up to (%)    within=${colors}
    ${yellow_was}=    Field Value    ${yellow}
    # 85 in mock; elsewhere a value between the unit's own red and 99 that differs from the saved one.
    ${red}=    Wait For Role Element    textbox    Red up to (%)    within=${colors}
    ${red_now}=    Field Value    ${red}
    ${new_yellow}=    Evaluate    '85' if int($yellow_was) != 85 and int($red_now) < 85 else str(int($red_now) + 1 if int($yellow_was) != int($red_now) + 1 else int($red_now) + 2)
    Fill Field    ${yellow}    ${new_yellow}
    ${bar}=    Wait For Role Element    region    Save all changes    exact=${True}
    Element Text Should Contain Now    ${bar}    2 sections not saved: Profile and Capacity colors.
    Live Stops Here    Save all changes
    Click Role Element    button    Save all changes    within=${bar}
    Node Text Should Be Shown    ${NONE}    Saved Profile and Capacity colors.
    Role Count Now Should Be    region    Save all changes    0    exact=${True}
    Node Text Count Should Be    ${NONE}    Not saved yet    0
    IF    ${is_local}    Put Back Unit Profile And Colors

Check Find A Time Zone
    [Documentation]    Nothing is saved: the zone is picked in the form only.
    [Arguments]    ${width}    ${height}
    Open Aa Page    protected/records/unit/settings    ${width}    ${height}    what=Unit settings
    ${zone}=    Wait For Role Element    combobox    Time zone    exact=${True}    timeout=20
    ${before}=    Execute Javascript    return arguments[0].options.length;    ARGUMENTS    ${zone}
    Should Be True    ${before} > 50
    ${find}=    Wait For Role Element    searchbox    Find a time zone
    Fill Field    ${find}    okinawa
    Node Text Should Be Shown    ${NONE}    /time zones? match/
    Wait Until Keyword Succeeds    10s    250ms    Zone Options Should Be    ${zone}    Japan: Okinawa, Iwakuni    1
    ${n}=    Execute Javascript    return arguments[0].options.length;    ARGUMENTS    ${zone}
    Should Be True    ${n} < 5
    Select From List By Value    ${zone}    Asia/Tokyo
    Field Value Should Be    ${zone}    Asia/Tokyo
    Node Text Should Be Shown    ${NONE}    /^Unit time now:.*\\(UTC\\+09:00\\)/
    Fill Field    ${find}    ${EMPTY}
    Wait Until Keyword Succeeds    10s    250ms    Zone Option Count Is    ${zone}    ${before}
    Aa Writes Should Not Have Been Tried

Zone Options Should Be
    [Arguments]    ${zone}    ${text}    ${count}
    ${n}=    Execute Javascript    return [...arguments[0].options].filter((o) => o.textContent.includes(arguments[1])).length;
    ...    ARGUMENTS    ${zone}    ${text}
    Should Be Equal As Integers    ${n}    ${count}

Zone Option Count Is
    [Arguments]    ${zone}    ${count}
    ${n}=    Execute Javascript    return arguments[0].options.length;    ARGUMENTS    ${zone}
    Should Be Equal As Integers    ${n}    ${count}

# ==============================================================================
# system-features-in-settings, system-settings-one-page, -server, -thresholds
# ==============================================================================
Open System Settings
    [Documentation]    Admin › System › System Settings (or ${path}) as System Support: the mock's role switch in mock
    ...                mode, demo.all on local; live skips without the role. Nothing is saved: the form's Save is never
    ...                pressed.
    [Arguments]    ${width}    ${height}    ${path}=protected/admin/system/settings
    Open Aa Page    ${NONE}    ${width}    ${height}    roles=${AA_SSP_ROLES}    reduced_motion=${True}
    Skip Live Without Role    SystemSupportPersonnel    System settings
    Go Aa Page    ${path}    System settings

Check Feature Switches On System Settings
    [Arguments]    ${width}    ${height}
    Open System Settings    ${width}    ${height}
    Verify Role Element Visible    heading    Features    exact=${True}    level=2    within=main    timeout=20
    Verify Role Element Visible    switch    E-Talon solver    exact=${True}    within=main
    Verify Role Element Visible    switch    Enable other driver    exact=${True}    within=main
    # #927: the IP masking switch and its hint fit the page at every size.
    Verify Role Element Visible    switch    Mask IP addresses on screen    exact=${True}    within=main
    Node Text Should Be Shown    main    /show 192\\.168\\.x\\.x instead of the full address/
    Page Should Fit Width    0
    Go Aa Page    protected/admin/system/systemInstances    System instances
    Node Text Should Be Shown    main    /^This system · /
    Node Text Should Be Shown    main    /feature switches are under Admin › System › System Settings/
    Role Count Now Should Be    switch    ${NONE}    0    within=main
    Page Should Fit Width    0
    Aa Writes Should Not Have Been Tried

Check Old System Settings Address Forwards
    [Arguments]    ${width}    ${height}
    Open System Settings    ${width}    ${height}    protected/system/settings?from=bookmark
    Location Should Match    /protected/admin/system/settings\\?from=bookmark$
    Main Heading Should Be    System settings    exact=${True}
    Verify Role Element Visible    form    System settings    exact=${True}    within=main
    Role Count Now Should Be    textbox    Auth Type    0    within=main    exact=${True}

Check One System Settings Menu Entry
    [Arguments]    ${width}    ${height}
    Open System Settings    ${width}    ${height}    protected/today
    Open Account Menu
    Verify Role Element Visible    menuitem    Contact Information    within=[role="menu"]
    Role Count Now Should Be    menuitem    System Settings    0    within=[role="menu"]
    Press Escape
    Open Command Palette With Button
    ${dialog}=    Wait For Role Element    dialog    Search
    ${box}=    Wait For Role Element    combobox    within=${dialog}
    Input Text    ${box}    system settings
    # System settings is in the Admin app: from another app a strong match there shows at once, under "In Admin".
    Verify Role Element Visible    group    In Admin    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Options Matching Should Number    ${dialog}    (?i)System settings    1
    ${hit}=    Options Matching    ${dialog}    (?i)System settings
    Click Element    ${hit}[0]
    Location Should Match    /protected/admin/system/settings$
    Main Heading Should Be    System settings    exact=${True}

Options Matching
    [Arguments]    ${scope}    ${pattern}
    ${els}=    Execute Javascript
    ...    const p = arguments[1]; const ci = p.startsWith("(?i)"); const re = new RegExp(ci ? p.slice(4) : p, ci ? "i" : "");
    ...    return [...arguments[0].querySelectorAll('[role=option]')].filter((o) => re.test(o.textContent || ''));
    ...    ARGUMENTS    ${scope}    ${pattern}
    RETURN    ${els}

Options Matching Should Number
    [Arguments]    ${scope}    ${pattern}    ${count}
    ${els}=    Options Matching    ${scope}    ${pattern}
    Length Should Be    ${els}    ${count}

Check General User Refused System Settings
    [Documentation]    Local: demo.generaluser. Live: skips when the account holds System Support (it is let in).
    [Arguments]    ${width}    ${height}
    Open Aa Page    ${NONE}    ${width}    ${height}    roles=["GENERALUSER"]    login=${LOCAL_GENERAL_USER_LOGIN}
    ...    reduced_motion=${True}
    Skip Live With Role    SystemSupportPersonnel    GLADM lets it in, so the refusal cannot be seen.
    Goto E2E App    protected/system/settings
    Location Should Match    /protected/admin/system/settings$
    Verify Role Element Visible    heading    /not available to you|can't open this page/    level=1    timeout=20
    Role Count Now Should Be    form    System settings    0    exact=${True}
    Role Count Now Should Be    textbox    System Name    0    exact=${True}

Check Server Block Comes First
    [Arguments]    ${width}    ${height}
    Open System Settings    ${width}    ${height}
    ${form}=    Wait For Role Element    form    System settings    exact=${True}    within=main    timeout=20
    Wait Until Keyword Succeeds    15s    250ms    Level 2 Headings Should Be    ${form}    Server    Capacity thresholds    Help desk
    ${name}=    Wait For Role Element    textbox    System name    exact=${True}    within=${form}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Field Value Should Be    ${name}    GLADM
    ELSE
        ${value}=    Field Value    ${name}
        Should Not Be Empty    ${value}    The System name is empty.
    END
    Element Should Be Enabled    ${name}
    ${version}=    Wait For Role Element    textbox    Version number    exact=${True}    within=${form}
    Element Should Be Disabled    ${version}
    ${uuid}=    Wait For Role Element    textbox    System UUID    exact=${True}    within=${form}
    Element Should Be Disabled    ${uuid}
    Node Text Count Should Be    ${form}    Version name    0
    # Every server field sits above the Capacity thresholds heading.
    ${capacity}=    Wait For Role Element    heading    Capacity thresholds    exact=${True}    within=${form}
    ${top}=    Box Of    ${capacity}
    FOR    ${field}    IN    ${name}    ${version}    ${uuid}
        ${box}=    Execute Javascript    return arguments[0].getBoundingClientRect().y;    ARGUMENTS    ${field}
        ${cap}=    Execute Javascript    return arguments[0].getBoundingClientRect().y;    ARGUMENTS    ${capacity}
        Should Be True    ${box} < ${cap}    A server field is not above Capacity thresholds.
    END
    Page Should Fit Width    0
    Aa Writes Should Not Have Been Tried

Level 2 Headings Should Be
    [Arguments]    ${scope}    @{expected}
    ${texts}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('h2, [role=heading][aria-level="2"]')].filter((h) => h.getClientRects().length).map((h) => h.textContent.replace(/\\s+/g, ' ').trim());
    ...    ARGUMENTS    ${scope}
    Lists Should Be Equal    ${texts}    ${expected}

Threshold Rows
    [Documentation]    The Capacity thresholds table's rows: [color, From, Up to] each.
    ${rows}=    Execute Javascript
    ...    const t = [...document.querySelectorAll('main table')].find((x) => (x.getAttribute('aria-label') || (x.querySelector('caption') || {}).textContent || '').includes('Capacity thresholds'));
    ...    if (!t) return null;
    ...    return [...t.querySelectorAll('tr')].slice(1).map((tr) => { const c = tr.querySelectorAll('td'); const i = tr.querySelector('input'); return [c[0] ? c[0].textContent.trim() : null, c[1] ? c[1].textContent.trim() : null, i ? i.value : null]; });
    RETURN    ${rows}

Threshold Rows Should Be
    [Arguments]    ${expected}
    ${rows}=    Threshold Rows
    Should Be Equal    ${rows}    ${expected}

Expected Threshold Rows
    [Arguments]    ${black}    ${red}    ${yellow}
    ${rows}=    Evaluate    [['Black', '0%', str($black)], ['Red', '%d%%' % (int($black) + 1), str($red)], ['Yellow', '%d%%' % (int($red) + 1), str($yellow)], ['Green', '%d%%' % (int($yellow) + 1), '100']]
    RETURN    ${rows}

Check Thresholds Stay In Order
    [Documentation]    Nothing is saved: the form is changed and left.
    [Arguments]    ${width}    ${height}
    Open System Settings    ${width}    ${height}
    Verify Role Element Visible    table    Capacity thresholds    exact=${True}    within=main    timeout=20
    ${rows}=    Wait Until Keyword Succeeds    10s    250ms    Threshold Rows Ready
    ${is_mock}=    Is Mock Mode
    # The mock site's stored Green is 90; the page shows (and would save) 100.
    IF    ${is_mock}
        ${expected}=    Expected Threshold Rows    0    50    75
        Should Be Equal    ${rows}    ${expected}
    END
    ${black}    ${red}    ${yellow}=    Evaluate    [int(r[2]) for r in $rows[:3]]
    ${expected}=    Expected Threshold Rows    ${black}    ${red}    ${yellow}
    Should Be Equal    ${rows}    ${expected}
    ${green}=    Wait For Role Element    textbox    Green up to (%)    exact=${True}    within=main
    Element Should Be Disabled    ${green}
    # Black past Red: Red (and Yellow when needed) move up so there is no gap. Mock: Black 60 over Red 50.
    ${new_black}=    Evaluate    min(${red} + 10, 97)
    ${new_red}=    Evaluate    max(${red}, ${new_black} + 1)
    ${new_yellow}=    Evaluate    max(${yellow}, ${new_red} + 1)
    ${field}=    Wait For Role Element    textbox    Black up to (%)    exact=${True}    within=main
    Fill Field    ${field}    ${new_black}
    Execute Javascript    arguments[0].blur();    ARGUMENTS    ${field}
    ${expected}=    Expected Threshold Rows    ${new_black}    ${new_red}    ${new_yellow}
    Wait Until Keyword Succeeds    10s    250ms    Threshold Rows Should Be    ${expected}
    ${save}=    Wait For Role Element    button    Save    exact=${True}    within=main
    Element Should Be Enabled    ${save}
    Page Should Fit Width    0
    Aa Writes Should Not Have Been Tried

Threshold Rows Ready
    ${rows}=    Threshold Rows
    Should Not Be Equal    ${rows}    ${None}
    Length Should Be    ${rows}    4
    RETURN    ${rows}

# ==============================================================================
# system-alerts
# ==============================================================================
Check Storage Alert And System Health
    [Documentation]    Mock: the mock's system alert (gladm.mock.systemAlerts) in the bell opens System health. Live and
    ...                local: a database storage alert is followed from the bell when the bell has one; else System
    ...                health is opened from its address. The readings are the site's own.
    [Arguments]    ${width}    ${height}
    ${seeds}=    Seed Script    gladm.mock.systemAlerts=1
    Open Aa Page    protected/admin/users    ${width}    ${height}    extra_roles=${AA_SSP}    seeds=${seeds}    touch=${False}
    ...    what=Admin › Users
    Skip Live Without Role    SystemSupportPersonnel    System health
    Close App Switched Notice
    Click Role Element    button    /^Notifications/
    ${is_mock}=    Is Mock Mode
    ${alert}=    Run Keyword And Return Status    Verify Role Element Visible    link    /Database storage is \\d+% full/
    ...    timeout=${{ 15 if $is_mock else 5 }}
    IF    ${is_mock} or ${alert}
        ${notice}=    Wait For Role Element    link    /Database storage is \\d+% full/
        Element Text Should Contain Now    ${notice}    System alert
        Settle Animations
        Aa Axe
        Document Should Not Scroll Sideways
        Click Element    ${notice}
        Location Should Match    protected/admin/system/health
    ELSE
        Log    The bell has no database storage alert on this site now: System health is opened from its address.
        Press Escape
        Go Aa Page    protected/admin/system/health    System health
    END
    ${row}=    Node Element    [data-check="database-storage"]    timeout=30s
    IF    ${is_mock}
        Node Should Contain    [data-check="database-storage"]    78% used: 25.0 GB of 32.0 GB    timeout=30s
        Node Should Contain    [data-slot="overall"]    Database storage
    ELSE
        Node Should Match    [data-check="database-storage"]    \\d+% used: [\\d.]+ [KMGT]?B of [\\d.]+ [KMGT]?B    timeout=30s
    END
    Aa Axe
    Document Should Not Scroll Sideways
    # STIG V-222616: GLADM's own security checks, made when the page is opened.
    IF    ${is_mock}
        Node Should Contain    [data-check="security-checks"]    All 4 passed
    ELSE
        Node Should Match    [data-check="security-checks"]    All \\d+ passed|\\d+ of \\d+ passed|failed
    END
    # STIG V-222480: what the audit log records, read only.
    ${audit}=    Wait For Role Element    region    What the audit log records    exact=${True}
    Click Role Element    button    Show the audit settings    within=${audit}
    ${list}=    Wait For Role Element    list    Audit settings    exact=${True}    within=${audit}
    IF    ${is_mock}
        Node Should Contain    [data-setting="log-reads"]    Off    within=${list}
    ELSE
        Node Should Match    [data-setting="log-reads"]    \\b(On|Off)\\b    within=${list}
    END
    Node Should Contain    [data-setting="activity-log"]    Always on    within=${list}
    Aa Axe
    Document Should Not Scroll Sideways
    Aa Writes Should Not Have Been Tried

# ==============================================================================
# admin-hub-imports
# ==============================================================================
Open Admin Home As
    [Documentation]    Admin home as ${roles} (mock role switch). Local: demo.all (System Support and unit supervisor) or
    ...                ${AA_SSP_LOGIN} (System Support alone). Live: skips unless the account's roles are that kind.
    [Arguments]    ${roles}    ${with_supervisor}
    ${login}=    Set Variable If    ${with_supervisor}    ${NONE}    ${AA_SSP_LOGIN}
    Open Aa Page    ${NONE}    roles=${roles}    login=${login}
    ${is_live}=    Is Live Mode
    IF    ${is_live}
        ${mine}=    Account Roles
        Skip If    'SystemSupportPersonnel' not in $mine    The live account is not System Support.
        ${has}=    Evaluate    'UNITSUPERVISOR' in $mine
        Skip If    ${has} != ${with_supervisor}    The live account's roles do not fit (unit supervisor: ${has}).
    END
    Go Aa Page    protected/admin    Admin

Check Hub Imports With Supervisor
    Open Admin Home As    ["GENERALUSER", "SystemSupportPersonnel", "UNITSUPERVISOR"]    ${True}
    ${card}=    Wait For Role Element    region    Connections & imports    exact=${True}    within=main    timeout=20
    Verify Role Element Visible    link    Import GTR    exact=${True}    within=${card}    timeout=20
    Verify Role Element Visible    link    Upload LOGSTAT spreadsheet    exact=${True}    within=${card}
    Click Role Element    link    Import TMRs    exact=${True}    within=${card}
    Location Should Match    /protected/tmr/import$
    Main Heading Should Be    Import TMRs    exact=${True}

Check Hub Imports For System Support Alone
    Open Admin Home As    ["GENERALUSER", "SystemSupportPersonnel"]    ${False}
    ${card}=    Wait For Role Element    region    Connections & imports    exact=${True}    within=main    timeout=20
    Verify Role Element Visible    link    Import GTR    exact=${True}    within=${card}    timeout=20
    Role Count Now Should Be    link    Import TMRs    0    within=${card}    exact=${True}
    Role Count Now Should Be    link    Upload LOGSTAT spreadsheet    0    within=${card}    exact=${True}

Open Imports Flyout
    Open Desktop Rail Flyout    Imports
    ${flyout}=    Node Element    nav[aria-label="Main"] [data-slot="nav-flyout"]
    RETURN    ${flyout}

Check Imports Menu With Supervisor
    Open Admin Home As    ["GENERALUSER", "SystemSupportPersonnel", "UNITSUPERVISOR"]    ${True}
    ${flyout}=    Open Imports Flyout
    Verify Role Element Visible    link    Import GTR    exact=${True}    within=${flyout}
    Role Count Now Should Be    link    Upload LOGSTAT spreadsheet    0    within=${flyout}    exact=${True}
    Click Role Element    link    Import TMRs    exact=${True}    within=${flyout}
    Location Should Match    /protected/tmr/import$
    Main Heading Should Be    Import TMRs    exact=${True}

Check Imports Menu For System Support Alone
    Open Admin Home As    ["GENERALUSER", "SystemSupportPersonnel"]    ${False}
    ${flyout}=    Open Imports Flyout
    Verify Role Element Visible    link    Import GTR    exact=${True}    within=${flyout}
    Role Count Now Should Be    link    Import TMRs    0    within=${flyout}    exact=${True}

# ==============================================================================
# site-app-switches
# ==============================================================================
Open Apps As S4
    [Documentation]    Mock: a unit supervisor who is also Supply Officer, with the given apps switched off for the site
    ...                (gladm.mock.<app>.site = off). Live and local: the site's own switches (GET /system/links) and the
    ...                account's own apps (GET /me/access); returns {app: on} for fops, warreserve and itemeyes.
    [Arguments]    ${path}    @{off_keys}
    ${items}=    Create Dictionary
    FOR    ${key}    IN    @{off_keys}
        Set To Dictionary    ${items}    ${key}=off
    END
    ${seeds}=    Seed Script    &{items}
    Open Aa Page    ${NONE}    roles=["GENERALUSER", "UNITSUPERVISOR", "SUPPLYOFFICER"]    seeds=${seeds}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${on}=    Evaluate    (lambda off: {a: k not in off for a, k in (('fops', 'gladm.mock.fops.site'), ('warreserve', 'gladm.mock.warReserve.site'), ('itemeyes', 'gladm.mock.itemEyes.site'))})($off_keys)
        ${apps}=    Evaluate    ['tcpt', 'fops', 'warreserve', 'itemeyes']
    ELSE
        ${links}=    Api Call    GET    /system/links
        ${on}=    Evaluate    {'fops': bool($links['body'].get('futureOpsEnabled')), 'warreserve': bool($links['body'].get('warReserveEnabled')), 'itemeyes': bool($links['body'].get('itemEyesEnabled'))}
        ${me}=    Api Call    GET    /me/access
        ${apps}=    Set Variable    ${me}[body][apps]
    END
    Set Test Variable    ${AA_ACCOUNT_APPS}    ${apps}
    Goto E2E App    ${path}
    RETURN    ${on}

Apps Page Should Show
    Wait Until Element Is Visible    css:[data-slot=apps-page]    timeout=45s
    Wait For App Shell
    Wait Until Element Is Visible    css:[data-slot=app-tile][data-app=tcpt]    timeout=20s

Tile Count Should Be
    [Arguments]    ${app}    ${count}
    Css Count Should Be    [data-slot=app-tile][data-app=${app}]    ${count}

Check All Three Off No Tile
    ${on}=    Open Apps As S4    protected/apps    gladm.mock.fops.site    gladm.mock.warReserve.site    gladm.mock.itemEyes.site
    Skip If    any($on.values())    This site turns some of Future ops, War Reserve and ItemEyes on (${on}): the all-off case cannot be seen here.
    Apps Page Should Show
    FOR    ${app}    IN    fops    warreserve    itemeyes
        Tile Count Should Be    ${app}    0
    END

Check App Off Is Not On This Site
    [Documentation]    Choose apps (11 Dec 2026): an app the site leaves out says "<App> isn't on this site". Before the
    ...                site's app list loads the page may say "not available" for a moment, so the final words are
    ...                waited for. Live may run an older build, which still says "not available": either is taken there.
    [Arguments]    ${path}    ${app}    ${label}
    ${on}=    Open Apps As S4    ${path}    gladm.mock.fops.site    gladm.mock.warReserve.site    gladm.mock.itemEyes.site
    Skip If    $on[$app]    This site turns ${app} on: its page opens, so "isn't on this site" cannot be seen here.
    App Off Heading Should Show    ${label}


Check One On Only That One
    ${on}=    Open Apps As S4    protected/apps    gladm.mock.fops.site    gladm.mock.warReserve.site
    ${n}=    Evaluate    sum(1 for v in $on.values() if v)
    Skip If    ${n} != 1    This site turns ${n} of the three apps on (${on}): the one-on case cannot be seen here.
    Apps Page Should Show
    FOR    ${app}    ${is_on}    IN    &{on}
        IF    ${is_on} and $app not in $AA_ACCOUNT_APPS    Skip    The account does not get ${app} by its roles.
        Tile Count Should Be    ${app}    ${{ 1 if $is_on else 0 }}
    END

Check All Three On Show
    ${on}=    Open Apps As S4    protected/apps
    Skip If    not all($on.values())    This site turns some of the three apps off (${on}): the all-on case cannot be seen here.
    Apps Page Should Show
    FOR    ${app}    IN    fops    warreserve    itemeyes
        IF    $app not in $AA_ACCOUNT_APPS    Skip    The account does not get ${app} by its roles.
        Wait Until Element Is Visible    css:[data-slot=app-tile][data-app=${app}]    timeout=15s
    END

# ==============================================================================
# stored-state-upgrade
# ==============================================================================
Open With Stored State
    [Documentation]    Opens GLADM as ${roles} (mock role switch; local: demo.all for System Support with S-4 and G-4 roles,
    ...                ${AA_SSP_LOGIN} for System Support alone; live: skips unless the account is that kind) with what a
    ...                browser held before the apps (no gladm.app.* key), or what the first build with apps then stored
    ...                (${first_build}: gladm.app = admin), for the signed-in user, then goes to ${path}.
    [Arguments]    ${roles}    ${staff}    ${first_build}    ${path}
    ${login}=    Set Variable If    ${staff}    ${NONE}    ${AA_SSP_LOGIN}
    Open Aa Page    ${NONE}    login=${login}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${user}=    Set Variable    mock.user
    ELSE
        ${me}=    Api Call    GET    /me/access
        ${user}=    Set Variable    ${me}[body][user][username]
        ${mine}=    Set Variable    ${me}[body][roles]
        ${is_staff}=    Evaluate    'MEFG4MANAGER' in $mine and 'UNITSUPERVISOR' in $mine
        Skip If    'SystemSupportPersonnel' not in $mine    The account is not System Support.
        Skip If    ${is_staff} != ${staff}    The account's roles do not fit this case (S-4 and G-4 roles: ${is_staff}).
    END
    # Only before the first load of this test: what the app writes afterwards stays.
    Execute Javascript
    ...    const [user, roles, first, mock] = arguments;
    ...    for (const k of Object.keys(localStorage)) if (k.startsWith('gladm.app.') || k.startsWith('gladm.appState.') || k.startsWith('gladm.today.job.') || k.startsWith('gladm.nav.pinned.')) localStorage.removeItem(k);
    ...    if (mock) localStorage.setItem('gladm.mock.roles', roles);
    ...    localStorage.setItem('gladm.today.job.' + user, 'admin'); localStorage.setItem('gladm.nav.pinned.' + user, 'false');
    ...    localStorage.setItem('gladm.home.view.' + user, 'today'); localStorage.setItem('gladm.whatsNew.seen.' + user, '9999-12-31');
    ...    if (first) localStorage.setItem('gladm.app.' + user, 'admin');
    ...    ARGUMENTS    ${user}    ${roles}    ${first_build}    ${is_mock}
    Goto E2E App    ${path}

Rail Sections
    ${texts}=    Execute Javascript
    ...    return [...document.querySelectorAll('nav[aria-label="Main"] [data-slot=rail] button[data-section]')].filter((b) => b.getClientRects().length).map((b) => b.textContent.replace(/\\s+/g, ' ').trim());
    RETURN    ${texts}

Rail Should Have Requests And Transport
    ${texts}=    Rail Sections
    ${joined}=    Catenate    SEPARATOR=|    @{texts}
    Should Contain    ${joined}    Requests
    Should Contain    ${joined}    Transport
    ${n}=    Get Length    ${texts}
    Should Be True    ${n} > 3    Only ${n} rail sections: ${texts}

Check Stored State Gets Full Menu
    [Arguments]    ${roles}    ${staff}    ${first_build}
    Open With Stored State    ${roles}    ${staff}    ${first_build}    ${EMPTY}
    Location Should Match    /protected/apps$
    Wait Until Keyword Succeeds    20s    250ms    Rail Should Have Requests And Transport
    # The same after a plain reload (no hard refresh needed).
    Reload Page
    Wait For App Shell
    Wait Until Keyword Succeeds    20s    250ms    Rail Should Have Requests And Transport

Rail Should Be Admin App
    ${texts}=    Rail Sections
    ${want}=    Create List    Home    People    Data    Solver    Workflow    Imports    Testing    System
    ${n}=    Get Length    ${texts}
    Should Be Equal As Integers    ${n}    8    The rail is ${texts}.
    FOR    ${got}    ${part}    IN ZIP    ${texts}    ${want}
        Should Contain    ${got}    ${part}    The rail is ${texts}.
    END

Check Stored State Admin One Switch Away
    [Arguments]    ${roles}    ${staff}    ${first_build}
    Open With Stored State    ${roles}    ${staff}    ${first_build}    protected/apps/admin
    # Home leads; in the Admin app each Admin group is its own rail item (feedback #926).
    Wait Until Keyword Succeeds    20s    250ms    Rail Should Be Admin App
    # Picked on purpose, Admin is remembered.
    Goto E2E App    protected/today
    Wait Until Keyword Succeeds    20s    250ms    Rail Should Be Admin App

# ==============================================================================
# also-email, mail-outbox, idle-notice-setting, quick-settings
# ==============================================================================
Open Notification Settings
    [Arguments]    ${width}    ${height}    ${scripts}=${NONE}    ${session}=${False}
    Open Aa Page    protected/settings/notifications    ${width}    ${height}    scripts=${scripts}    session=${session}
    ...    what=Notification settings
    Main Heading Should Be    Notifications    exact=${True}

Prefs Saved With
    [Documentation]    The page sent PUT /me/notification-prefs with ${expression} true of its body (a Python expression of b).
    [Arguments]    ${expression}
    ${all}=    Get Captured Fetch Requests    url_substring=/me/notification-prefs    method=PUT
    ${hit}=    Evaluate    [f for f in $all if (lambda b: ${expression})(json.loads(f.get('body') or '{}'))]    modules=json
    Should Not Be Empty    ${hit}    No PUT /me/notification-prefs with ${expression}.

Check Also Email Me
    [Documentation]    Local: demo.all's own preference, ticked and unticked again (as it was). Live: stops before the tick.
    [Arguments]    ${width}    ${height}
    Open Notification Settings    ${width}    ${height}
    ${group}=    Wait For Role Element    group    Also e-mail me    exact=${True}    timeout=20
    ${off}=    Get Element Count    css:[data-slot="notif-also-email-off"]
    IF    ${off} > 0
        ${why}=    Node Text    [data-slot="notif-also-email-off"]    ${group}
        Skip    This site offers no "Also e-mail me" choices: ${why}
    END
    Element Text Should Contain Now    ${group}    what it is and a link, nothing more
    ${tmr}=    Wait For Role Element    checkbox    A TMR is submitted to your unit    exact=${True}    within=${group}
    ${was}=    Is Checked    ${tmr}
    IF    ${was}
        ${is_mock}=    Is Mock Mode
        Should Not Be True    ${is_mock}    The mock starts with the tick off.
        Live Stops Here    unticking a notice preference
        # Local: someone left it on; untick first, so the check below starts from off.
        Click Element    ${tmr}
        Checked Should Be    ${tmr}    ${False}
    END
    Live Stops Here    ticking a notice preference
    Click Element    ${tmr}
    Wait Until Keyword Succeeds    15s    250ms    Prefs Saved With    (b.get('alsoEmail') or {}).get('TMR_SUBMITTED') is True
    Checked Should Be    ${tmr}    ${True}
    Node Text Should Be Shown    ${group}    Saved.
    # Back off, as it was.
    Click Element    ${tmr}
    Checked Should Be    ${tmr}    ${False}
    IF    ${was}
        Click Element    ${tmr}
        Checked Should Be    ${tmr}    ${True}
    END
    Dismiss Sonner Notifications

Check Notices By Email Off In My Settings
    [Documentation]    Local: demo.all's own switch, off and back on (as it was). Live: stops before the switch.
    [Arguments]    ${width}    ${height}
    Open Notification Settings    ${width}    ${height}
    ${section}=    Node Element    \#notif-email    timeout=20s
    Verify Role Element Visible    heading    Notices by e-mail    exact=${True}    within=${section}
    Node Text Should Be Shown    ${section}    /Account e-mails, such as the link to set your password, always go out/
    ${notices}=    Wait For Role Element    switch    E-mail me unit and system notices    exact=${True}
    ${was}=    Is Checked    ${notices}
    Should Be True    ${was}    E-mail me unit and system notices is off (the spec starts from on).
    Live Stops Here    switching notices by e-mail off
    Click Element    ${notices}
    Wait Until Keyword Succeeds    15s    250ms    Prefs Saved With    b.get('emailNotices') is False
    Checked Should Be    ${notices}    ${False}
    Node Text Should Be Shown    ${section}    Saved.
    # Back on, as it was.
    Click Element    ${notices}
    Checked Should Be    ${notices}    ${True}
    Dismiss Sonner Notifications

Check Outgoing Email Card
    [Documentation]    Mock: the mock's counts (148 sent, 2 queued, relay timed out). Live and local: the site's own counts.
    [Arguments]    ${width}    ${height}
    Open System Settings    ${width}    ${height}
    ${card}=    Wait For Role Element    region    Outgoing e-mail    exact=${True}    timeout=20
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Node Should Contain    [data-slot="outbox-sent"]    148    within=${card}
        Node Should Contain    [data-slot="outbox-queued"]    2    within=${card}
        Node Text Should Be Shown    ${card}    relay timed out
    ELSE
        Node Should Match    [data-slot="outbox-sent"]    \\d    within=${card}
        Node Should Match    [data-slot="outbox-queued"]    \\d    within=${card}
    END
    ${text}=    Execute Javascript    return arguments[0].textContent;    ARGUMENTS    ${card}
    Should Not Contain    ${text}    @    The Outgoing e-mail card shows an address.
    Aa Writes Should Not Have Been Tried

Check Outgoing Email Card Not Offered
    [Documentation]    Local: demo.generaluser. Live: skips when the account is System Support.
    [Arguments]    ${width}    ${height}
    Open Aa Page    ${NONE}    ${width}    ${height}    roles=["GENERALUSER"]    login=${LOCAL_GENERAL_USER_LOGIN}
    Skip Live With Role    SystemSupportPersonnel    GLADM offers it the card.
    Goto E2E App    protected/admin/system/settings
    Verify Role Element Visible    heading    /is not available to you|can't open this page/    level=1    within=main    timeout=20
    Role Count Now Should Be    region    Outgoing e-mail    0    exact=${True}

Notification Stand-In
    [Documentation]    Headless Chrome reports Notification.permission "denied": a stand-in Notification API whose answer
    ...                (${answer}) the test picks, kept across reloads in sessionStorage as a browser keeps it.
    [Arguments]    ${answer}
    ${js}=    Catenate
    ...    (function () { const KEY = 'e2e.notificationPermission'; class StandIn { static get permission() { return sessionStorage.getItem(KEY) || 'default'; }
    ...    static async requestPermission() { sessionStorage.setItem(KEY, '${answer}'); return '${answer}'; } close() {} }
    ...    Object.defineProperty(window, 'Notification', { value: StandIn, configurable: true }); })();
    RETURN    ${js}

Check Sign Out Warning Opt In
    [Documentation]    The choice stays in this browser (nothing is sent). Local: the suite's session login.
    [Arguments]    ${width}    ${height}
    ${js}=    Notification Stand-In    granted
    Open Aa Page    protected/settings/notifications    ${width}    ${height}    scripts=${js}    session=${True}
    Verify Role Element Visible    heading    On this computer    exact=${True}    level=2    timeout=20
    ${toggle}=    Wait For Role Element    switch    Warn me outside GLADM before I'm signed out    exact=${True}
    Checked Should Be    ${toggle}    ${False}
    Click Element    ${toggle}
    Checked Should Be    ${toggle}    ${True}
    Reload Page
    Wait For App Shell
    ${toggle}=    Wait For Role Element    switch    Warn me outside GLADM before I'm signed out    exact=${True}    timeout=20
    Checked Should Be    ${toggle}    ${True}
    ${w}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${w} <= ${width}
    Aa Writes Should Not Have Been Tried

Check Browser Refuses Sign Out Warning
    ${js}=    Notification Stand-In    denied
    Open Aa Page    protected/settings/notifications    scripts=${js}    session=${True}
    ${toggle}=    Wait For Role Element    switch    Warn me outside GLADM before I'm signed out    exact=${True}    timeout=20
    Click Element    ${toggle}
    Checked Should Be    ${toggle}    ${False}
    Node Text Should Be Shown    ${NONE}    /Your browser blocks notifications from GLADM/
    Aa Writes Should Not Have Been Tried

Remember Distances Setting
    [Documentation]    Local: the signed-in user's own settings, to put back the distance unit the test changes.
    ${me}=    Api Call    GET    /me
    Set Test Variable    ${AA_SETTINGS_USER}    ${me}[body]

Check Display Settings Over The Page
    [Documentation]    Local: as ${AA_SETTINGS_LOGIN} (not demo.all, whose settings the other tests read); the distance
    ...                unit picked is put back. Live: the panel is opened and closed, no setting is changed.
    [Arguments]    ${width}    ${height}
    Open Aa Page    protected/records/equipment    ${width}    ${height}    login=${AA_SETTINGS_LOGIN}    what=Equipment
    ${here}=    Get Location
    Main Heading Should Be    Equipment    exact=${True}
    Close App Switched Notice
    Open Account Menu
    Click Role Element    menuitem    Display settings    exact=${True}
    ${panel}=    Wait For Role Element    dialog    Display settings    exact=${True}
    Node Should Contain    [data-slot="quick-settings-saves"]    saves as you make it    within=${panel}
    ${now}=    Get Location
    Should Be Equal    ${now}    ${here}
    ${distances}=    Wait For Role Element    combobox    Distances    exact=${True}    within=${panel}
    ${current}=    Field Value    ${distances}
    ${is_live}=    Is Live Mode
    IF    not ${is_live}
        ${other}=    Execute Javascript
        ...    const s = arguments[0]; const o = [...s.options].map((x) => x.value).find((v) => v && v !== s.value); return o || s.options[0].value;
        ...    ARGUMENTS    ${distances}
        Set Test Variable    ${AA_DISTANCES_TO_PUT_BACK}    ${current}
        Select From List By Value    ${distances}    ${other}
        Node Text Should Be Shown    ${panel}    Saved.
        # Put back at once, as it was (the teardown does it too when the test stops half way).
        Select From List By Value    ${distances}    ${current}
        Wait Until Keyword Succeeds    10s    250ms    Field Value Should Be    ${distances}    ${current}
        Set Test Variable    ${AA_DISTANCES_TO_PUT_BACK}    ${NONE}
    END
    Click Role Element    button    Done    exact=${True}    within=${panel}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${panel}
    ${now}=    Get Location
    Should Be Equal    ${now}    ${here}
    Main Heading Should Be    Equipment    exact=${True}
    # Notification settings the same way; Escape closes it too.
    Open Account Menu
    Click Role Element    menuitem    Notification settings    exact=${True}
    ${notif}=    Wait For Role Element    dialog    Notification settings    exact=${True}
    Verify Role Element Visible    combobox    Send at    exact=${True}    within=${notif}
    Press Escape
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${notif}
    ${now}=    Get Location
    Should Be Equal    ${now}    ${here}
    IF    ${is_live}    Aa Writes Should Not Have Been Tried

# ==============================================================================
# notices-email, notices-to-units-below, notices-export
# ==============================================================================
Open Post A Notice
    [Documentation]    Opens ${path} and its Post a notice form. Live and local: the post is held back in the page (a
    ...                notice reaches every person of the unit, or of the site, and their e-mail, the other test runs'
    ...                logins on the shared stack included): what the page would send is checked instead.
    [Arguments]    ${path}    ${width}    ${height}    ${roles}=${NONE}    ${heading}=${NONE}
    Open Aa Page    ${path}    ${width}    ${height}    roles=${roles}    what=${path}
    Hold Back Writes To    /messages
    IF    $heading is not None    Main Heading Should Be    ${heading}    exact=${True}
    Close App Switched Notice
    Click Role Element    button    Post a notice    exact=${True}
    ${form}=    Wait For Role Element    form    Post a notice    exact=${True}
    RETURN    ${form}

Email Checkbox
    [Documentation]    The "Also e-mail it to N people" checkbox (mock: ${mock_name}); returns [element, N].
    [Arguments]    ${form}    ${mock_name}
    ${is_mock}=    Is Mock Mode
    ${name}=    Set Variable If    ${is_mock}    ${mock_name}    /^Also e-mail it to \\d+ (people|person)$/
    IF    not ${is_mock}
        ${offered}=    Run Keyword And Return Status    Node Element    [data-slot="notice-email"]    ${form}    timeout=8s
        Skip If    not ${offered}    This site does not send e-mail: the notice form offers no "Also e-mail it" box.
    END
    ${box}=    Wait For Role Element    checkbox    ${name}    exact=${is_mock}    within=${form}
    ${label}=    Accessible Name Of Box    ${box}
    ${n}=    Evaluate    int(re.search(r'(\\d+)', $label).group(1))    modules=re
    RETURN    ${box}    ${n}

Accessible Name Of Box
    [Arguments]    ${box}
    ${name}=    Execute Javascript
    ...    const el = arguments[0]; const lb = el.getAttribute('aria-labelledby');
    ...    const t = el.getAttribute('aria-label') || (lb ? lb.split(/\\s+/).map((i) => (document.getElementById(i) || {}).textContent || '').join(' ') : '') || [...(el.labels || [])].map((l) => l.textContent).join(' ') || (el.closest('label') || {}).textContent || el.textContent;
    ...    return (t || '').replace(/\\s+/g, ' ').trim();
    ...    ARGUMENTS    ${box}
    RETURN    ${name}

Posted Notice
    [Documentation]    Mock: the POST the page sent. Live and local: the POST it would have sent (held back).
    [Arguments]    ${url_regex}
    ${hit}=    Held Back Write    POST    ${url_regex}
    ${q}=    Query Of    ${hit}
    RETURN    ${q}

Check Unit Notice Emailed To Unit And Below
    [Arguments]    ${width}    ${height}
    ${form}=    Open Post A Notice    protected/notifications/unit    ${width}    ${height}    heading=Unit notices
    ${email}    ${people}=    Email Checkbox    ${form}    Also e-mail it to 24 people
    Checked Should Be    ${email}    ${False}
    Fill Role Textbox    /Subject/    Range 400 closed Monday    within=${form}
    Click Element    ${email}
    Click Role Element    checkbox    /^Also post to the (\\d+ units|unit) below$/    within=${form}
    ${more}    ${everyone}=    Email Checkbox    ${form}    Also e-mail it to 61 people
    Checked Should Be    ${more}    ${True}
    Should Be True    ${everyone} >= ${people}
    Click Role Element    button    Post notice    exact=${True}    within=${form}
    ${q}=    Posted Notice    /units/\\d+/messages\\?
    Should Be Equal    ${q}[includeSubUnits]    true
    Should Be Equal    ${q}[email]    true
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${form}
        Node Text Should Be Shown    ${NONE}    Notice posted to this unit and the units below and e-mailed to 61 people.
        Dismiss Sonner Notifications
    END

Check System Notice Emailed To Everyone
    [Arguments]    ${width}    ${height}
    ${form}=    Open Post A Notice    protected/notifications/system    ${width}    ${height}    roles=${AA_SSP_ROLES}
    Fill Role Textbox    /Subject/    Planned outage Saturday 0200Z    within=${form}
    ${email}    ${people}=    Email Checkbox    ${form}    Also e-mail it to 312 people
    Click Element    ${email}
    Checked Should Be    ${email}    ${True}
    Click Role Element    button    Post notice    exact=${True}    within=${form}
    ${q}=    Posted Notice    /system/messages\\?
    Should Be Equal    ${q}[email]    true
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Toast Should Show    Notice posted and e-mailed to 312 people.    timeout=20s
        Verify Role Element Visible    heading    Planned outage Saturday 0200Z    exact=${True}
    END

Check Unit Notice To Units Below
    [Arguments]    ${width}    ${height}    ${size}
    ${form}=    Open Post A Notice    protected/notifications/unit    ${width}    ${height}    heading=Unit notices
    ${below}=    Wait For Role Element    checkbox    /^Also post to the (\\d+ units|unit) below$/    within=${form}
    Fill Role Textbox    /Subject/    Range 400 closed Monday ${size}    within=${form}
    Click Element    ${below}
    Checked Should Be    ${below}    ${True}
    Click Role Element    button    Post notice    exact=${True}    within=${form}
    ${q}=    Posted Notice    /units/\\d+/messages\\?
    Should Be Equal    ${q}[includeSubUnits]    true
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${form}
        Node Text Should Be Shown    ${NONE}    Notice posted to this unit and the units below.
    END

Check Every Notices Board Has Export
    @{boards}=    Create List
    ...    Unit notices|protected/notifications/unit    System notices|protected/notifications/system
    ...    TMR notices|protected/tmr/notices    Mission notices|protected/mission/notices
    ...    Resource assignment notices|protected/resources/notices    Personnel notices|protected/notifications/personnel
    ...    Equipment notices|protected/equipment/notices    GTR notices|protected/gtr/notices
    Open Aa Page    ${NONE}
    FOR    ${board}    IN    @{boards}
        ${title}    ${path}=    Evaluate    $board.split('|')
        Go Aa Page    ${path}    ${title}
        Verify Role Element Visible    heading    ${title}    exact=${True}    level=1    timeout=20
        Verify Role Element Visible    button    Export    exact=${True}
    END
    # An empty board's Export is disabled (nothing to export): the menu is opened on one that has notices.
    Have A GTR Notice On Local
    Click Role Element    button    Export    exact=${True}
    FOR    ${name}    IN    Excel workbook (.xlsx)    CSV file (.csv)    PDF (.pdf)
        Verify Role Element Visible    menuitem    ${name}    exact=${True}
    END
    Press Escape
    Aa Writes Should Not Have Been Tried

Check GTR Notices Export
    [Documentation]    Local: the export is recorded and downloaded (the site's own marking first and last). Live: stops
    ...                before the download (it records the export first).
    [Arguments]    ${width}    ${height}
    Open Aa Page    protected/gtr/notices    ${width}    ${height}    what=GTR notices
    Have A GTR Notice On Local
    ${list}=    Wait For Role Element    list    GTR notices    exact=${True}    timeout=20
    ${n}=    Execute Javascript    return arguments[0].querySelectorAll('article').length;    ARGUMENTS    ${list}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock} and ${n} == 0    Skip    This site has no GTR notices to export.
    Verify Role Element Visible    article    within=${list}
    Click Role Element    button    Export    exact=${True}
    Live Stops Here    the CSV download (it records the export first)
    ${item}=    Wait For Role Element    menuitem    CSV file (.csv)    exact=${True}
    ${got}=    Record And Download    ${item}
    Should Be Equal    ${got}[file][name]    GTR notices.csv
    Should Be Equal    ${got}[record][fileName]    GTR notices.csv
    Should Contain    ${got}[record][page]    /gtr/notices
    ${text}=    Downloaded Text    ${got}[file]
    ${lines}=    Evaluate    $text.rstrip().split('\\r\\n')
    IF    ${is_mock}
        Should Be Equal    ${lines}[0]    UNCLASSIFIED // MOCK DATA
    ELSE
        Should Match Regexp    ${lines}[0]    ^[A-Z]
    END
    Should Be Equal    ${lines}[-1]    ${lines}[0]
    List Should Contain Value    ${lines}    Priority,Subject,Notice,Posted,Edited

# ==============================================================================
# account-request-api-limit, account-request-email-limit, account-change-notices
# ==============================================================================
Open Account Requests
    [Arguments]    ${width}    ${height}    ${seeds}=${NONE}
    Open Aa Page    ${NONE}    ${width}    ${height}    extra_roles=${AA_SSP}    seeds=${seeds}
    Skip Live Without Role    SystemSupportPersonnel    New account requests
    Go Aa Page    protected/admin/account-requests    New account requests
    Main Heading Should Be    New account requests    exact=${True}

Check Request Limit Holds Back
    [Documentation]    Mock: demo.dispatcher is held back, and Clear limit lets them carry on. Live and local: the section
    ...                and, when someone is held back now, their row and its Clear limit button (not pressed: their
    ...                limit is the site's protection, and nobody is held back on a stack whose demo logins are exempt).
    [Arguments]    ${width}    ${height}
    Open Account Requests    ${width}    ${height}
    ${section}=    Wait For Role Element    region    Held back by the request limit    exact=${True}    timeout=20
    Element Text Should Contain Now    ${section}    more than 600 requests a minute
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${held}=    Execute Javascript    return [...arguments[0].querySelectorAll('[data-testid^="api-limit-"]')].filter((e) => /held/.test(e.getAttribute('data-testid'))).length;
        ...    ARGUMENTS    ${section}
        IF    ${held} == 0
            Element Text Should Contain Now    ${section}    Nobody is held back now.
            Aa Axe    [data-testid="api-limits"]
            Page Should Fit Width    0
            Aa Writes Should Not Have Been Tried
            Pass Execution    Nobody is held back by the request limit on this site now: the section says so (a held-back row is checked in mock mode).
        END
        ${row}=    Node Element    [data-testid*="held"]    ${section}
        Element Text Should Match Now    ${row}    \\d+ requests? refused since
        Verify Role Element Visible    button    /^Clear limit for /    within=${row}
        Aa Axe    [data-testid="api-limits"]
        Page Should Fit Width    0
        Aa Writes Should Not Have Been Tried
        RETURN
    END
    ${row}=    Node Element    [data-testid="api-limit-mock-held-1"]    ${section}
    Element Text Should Contain Now    ${row}    demo.dispatcher
    Element Text Should Contain Now    ${row}    37 requests refused since
    ${clear}=    Wait For Role Element    button    Clear limit for demo.dispatcher    exact=${True}    within=${row}
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${clear}
    ${w}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${w} <= ${width}
    Aa Axe    [data-testid="api-limits"]
    Click Element    ${clear}
    Node Text Should Be Shown    ${NONE}    Cleared the limit for demo.dispatcher.
    Css Count Should Be    [data-testid="api-limit-mock-held-1"]    0
    Element Text Should Contain Now    ${section}    Nobody is held back now.

Check Email Limit Card
    [Documentation]    Mock: Dee Park's declined request has reached the limit; Clear limit. Live and local: the first
    ...                request card (Pending, Approved or Declined) whose address has reached its limit, read only; skips
    ...                when there is none (the site's per-address limit takes 10 requests in 24 hours, more than its
    ...                per-client limit lets a test send).
    [Arguments]    ${width}    ${height}
    Open Account Requests    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${found}=    Set Variable    ${False}
        FOR    ${tab}    IN    Pending    Approved    Declined
            Click Role Element    tab    ${tab}    exact=${True}
            Sleep    1s
            ${n}=    Get Element Count    css:main [data-testid^="email-limit-"]
            IF    ${n} > 0
                ${found}=    Set Variable    ${True}
                BREAK
            END
        END
        Skip If    not ${found}    No account request on this site has reached its per-address limit (10 in 24 hours).
        ${limit}=    Node Element    main [data-testid^="email-limit-"]
        Element Text Should Match Now    ${limit}    \\d+ of \\d+ from this e-mail address in the last 24 hours\\.
        Verify Role Element Visible    button    Clear limit    exact=${True}    within=${limit}
        Page Should Fit Width    0
        Aa Writes Should Not Have Been Tried
        RETURN
    END
    Click Role Element    tab    Declined    exact=${True}
    ${card}=    Wait For Role Element    region    Dee Park    exact=${True}
    ${limit}=    Node Element    [data-testid="email-limit-4"]    ${card}
    Element Text Should Contain Now    ${limit}    10 of 10 from this e-mail address in the last 24 hours.
    Element Text Should Contain Now    ${limit}    Limit reached: new requests from it are not saved, and the person is not told.
    ${clear}=    Wait For Role Element    button    Clear limit    exact=${True}    within=${limit}
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${clear}
    ${w}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${w} <= ${width}
    Aa Axe    [data-testid="email-limit-4"]
    Click Element    ${clear}
    Node Text Should Be Shown    ${NONE}    dee.park@example.com can ask for an account again today.
    Css Count Should Be    [data-testid="email-limit-4"]    0

Check Account Change Notice In The Bell
    [Documentation]    Mock: the mock's account notice (gladm.mock.accountNotices). Live and local: the first account
    ...                notice in the Admin app's bell, when it has one (they come when another person creates, changes,
    ...                disables, enables or deletes an account); skips when it has none.
    [Arguments]    ${width}    ${height}
    ${seeds}=    Seed Script    gladm.mock.accountNotices=1
    Open Aa Page    protected/admin/users    ${width}    ${height}    extra_roles=${AA_SSP}    seeds=${seeds}    touch=${False}
    ...    what=Admin › Users
    Skip Live Without Role    SystemSupportPersonnel    Admin › Users
    Close App Switched Notice
    Click Role Element    button    /^Notifications/
    ${is_mock}=    Is Mock Mode
    ${name}=    Set Variable If    ${is_mock}    /Account demo\\.generaluser disabled by demo\\.admin2/    /^Account \\S+ (created|changed|disabled|enabled|deleted|locked|unlocked)\\b.* by \\S+/
    ${there}=    Run Keyword And Return Status    Verify Role Element Visible    link    ${name}    timeout=${{ 15 if $is_mock else 8 }}
    Skip If    not ${there}    The Admin bell has no account notice on this site now (another person has to change an account).
    ${notice}=    Wait For Role Element    link    ${name}
    Element Text Should Contain Now    ${notice}    Accounts
    ${text}=    Get Text    ${notice}
    Should Not Match Regexp    ${text}    @|example\\.mil
    Settle Animations
    Aa Axe    body
    Document Should Not Scroll Sideways
    Click Element    ${notice}
    Location Should Match    protected/admin/users
    Aa Writes Should Not Have Been Tried

# ==============================================================================
# late-back
# ==============================================================================
Check Late Back Across Sub Units
    [Documentation]    Mock: the mock's trip 8009 is late back. Live and local: the site's own Master Log; skips when no
    ...                trip of the unit or the units below is late back now.
    [Arguments]    ${width}    ${height}
    Open Aa Page    protected/dispatch/log    ${width}    ${height}    what=Master Log
    ${form}=    Wait For Role Element    form    Search the master log    exact=${True}    within=main    timeout=20
    Click Role Element    checkbox    Late back only    exact=${True}    within=${form}
    Click Role Element    checkbox    Include sub-units    exact=${True}    within=${form}
    Click Role Element    button    Search    exact=${True}    within=${form}
    Location Should Match    late=true
    Location Should Match    below=true
    ${late}=    Wait For Role Element    checkbox    Late back only    exact=${True}    within=${form}
    Checked Should Be    ${late}    ${True}
    ${results}=    Wait For Role Element    region    Results    exact=${True}    within=main
    Node Text Should Be Shown    ${results}    /longest out first|No entries/
    ${is_mock}=    Is Mock Mode
    ${n}=    Execute Javascript    return arguments[0].querySelectorAll('[data-slot="log-late-back"]').length;    ARGUMENTS    ${results}
    IF    not ${is_mock} and ${n} == 0
        Node Text Should Be Shown    ${results}    /No entries|No trips are late back/
        Skip    No trip of the unit or the units below is late back on this site now.
    END
    Node Should Match    [data-slot="log-late-back"]    ^due .+, (\\d+ days?( \\d+ h)?|\\d+ h( \\d+ min)?|\\d+ min) ago$    within=${results}
    Node Text Should Be Shown    ${results}    Late back    exact=${True}
    Node Text Count Should Be    ${results}    No trips are late back    0
    Page Should Fit Width
    Aa Writes Should Not Have Been Tried

# ==============================================================================
# admin-job-toggle
# ==============================================================================
Person Without Safety Manager
    [Documentation]    Mock: user 11. Live and local: the first listed person (not the signed-in one) without the Safety
    ...                manager role.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    11
    ${me}=    Api Call    GET    /me/access
    ${all}=    Api Call    GET    /user/all?size=100
    ${id}=    Evaluate    (lambda me, users: next((u['id'] for u in users if u.get('username') != me and not any(p.get('role') == 'SAFETYMANAGER' for p in u.get('permissions') or [])), None))($me['body']['user']['username'], $all['body'].get('results', []))
    Skip If    $id is None    No person without the Safety manager role is listed.
    RETURN    ${id}

Check Job Is A Toggle
    [Documentation]    Nothing is saved: the job is pressed twice and the roles are left unsaved.
    [Arguments]    ${width}    ${height}
    Open Aa Page    ${NONE}    ${width}    ${height}    extra_roles=${AA_SSP}
    Skip Live Without Role    SystemSupportPersonnel    Admin › Users
    ${id}=    Person Without Safety Manager
    Go Aa Page    protected/admin/users/${id}    the person's page
    ${jobs}=    Wait For Role Element    group    Give a job    exact=${True}    timeout=20
    ${safety}=    Wait For Role Element    button    Safety    exact=${True}    within=${jobs}
    ${roles}=    Wait For Role Element    region    Roles    exact=${True}
    ${box}=    Wait For Role Element    checkbox    Safety manager    exact=${True}    within=${roles}
    Attribute Should Become    ${safety}    aria-pressed    false
    Checked Should Be    ${box}    ${False}
    Click Element    ${safety}
    Attribute Should Become    ${safety}    aria-pressed    true
    Checked Should Be    ${box}    ${True}
    Node Text Should Be Shown    ${NONE}    /^Not saved:.*Safety manager/
    Element Text Should Contain Now    ${jobs}    Press Safety again to take it back off.
    Element Should Sit Inside Width    ${safety}    ${width}    Safety
    Aa Axe    [data-slot="job-presets"]
    Click Element    ${safety}
    Attribute Should Become    ${safety}    aria-pressed    false
    Checked Should Be    ${box}    ${False}
    Node Text Count Should Be    ${NONE}    /^Not saved:/    0
    ${save}=    Wait For Role Element    button    Save roles…    exact=${True}
    Element Should Be Disabled    ${save}
    Aa Writes Should Not Have Been Tried

# ==============================================================================
# Session tests: the suite's own session login (local), never demo.all's session
# ==============================================================================
Require Local Session Target
    [Documentation]    Local only: the test signs in, out or past the device cap as ${AA_SESSION_LOGIN}; live has only the
    ...                user's own account (whose sessions are never ended) and ${why}.
    [Arguments]    ${why}
    ${is_local}=    Is Local Mode
    IF    not ${is_local}    Skip    Local stack only: the test ends or caps sessions of a login of its own; ${why}

Pin Config Script
    [Documentation]    Mock: the demo gateway's config (GLADM_CONFIG) pinned before the page's own config.js runs, with
    ...                ${extra} (JSON object) added.
    [Arguments]    ${extra}={}
    ${js}=    Catenate
    ...    (function () { const pinned = Object.assign({ apiBase: '/sgen-tcp-api', standaloneAuth: true, sampleData: true,
    ...    logoutUrl: '/logout', sessionCheckUrl: '/session/check' }, ${extra});
    ...    Object.defineProperty(window, 'GLADM_CONFIG', { configurable: true, get: () => pinned, set: () => undefined }); })();
    RETURN    ${js}

Navigation Entries
    [Documentation]    The addresses this tab went to (its navigation history), newest last.
    ${history}=    Execute CDP Command    Page.getNavigationHistory
    ${urls}=    Evaluate    [e['url'] for e in $history['entries']]
    RETURN    ${urls}

Address Went To
    [Documentation]    The latest address in the tab's history matching ${pattern} (waits for it).
    [Arguments]    ${pattern}    ${timeout}=15s
    ${url}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Address Went To Now    ${pattern}
    RETURN    ${url}

Address Went To Now
    [Arguments]    ${pattern}
    ${urls}=    Navigation Entries
    ${hit}=    Evaluate    next(filter(lambda u, p=$pattern: re.search(p, u), reversed($urls)), None)    modules=re
    Should Not Be Equal    ${hit}    ${None}    The tab did not go to ${pattern}: ${urls}
    RETURN    ${hit}

Next Param Of
    [Arguments]    ${url}
    ${next}=    Evaluate    dict(urllib.parse.parse_qsl(urllib.parse.urlsplit($url).query)).get('next')    modules=urllib.parse
    RETURN    ${next}

Drop Session Cookies
    [Documentation]    Local: the browser forgets its sign-in (every cookie), as when the server stops taking the session;
    ...                the session itself (the suite's own login's) is left to run out on the server.
    Execute CDP Command    Network.clearBrowserCookies

GLADM Page Should Not Show
    [Documentation]    No GLADM page is shown: no main#main-content (a sign-in page or a signed-out page instead).
    Wait Until Keyword Succeeds    20s    250ms    Css Count Is    main#main-content    0

# ---------------------------------------------------------------------------
# add-sign-in-device
# ---------------------------------------------------------------------------
Check Add A Sign In Device
    [Documentation]    Mock: the demo gateway's config with addAuthenticatorUrl pinned; the gateway's page is not served
    ...                (the address the tab went to is read). Local and live: runs where the site turns it on (its
    ...                config.js has addAuthenticatorUrl); live stops before the click (it opens the set-up of a sign-in
    ...                device for the account). Local: the suite's own session login.
    [Arguments]    ${width}    ${height}
    ${page}=    Set Variable    /sgen-tcp/protected/records/equipment
    ${js}=    Pin Config Script    {addAuthenticatorUrl: '/login/add-authenticator'}
    ${is_mock}=    Is Mock Mode
    Open Aa Page    ${NONE}    ${width}    ${height}    session=${True}    scripts=${{ $js if $is_mock else None }}
    Goto E2E App    ${page}?q=hmmwv
    ${url}=    Execute Javascript    return (window.GLADM_CONFIG || {}).addAuthenticatorUrl || null;
    Skip If    $url is None    This site does not turn on Add a sign-in device (its config.js has no addAuthenticatorUrl).
    Close App Switched Notice
    Open Account Menu
    ${item}=    Wait For Role Element    menuitem    Add a sign-in device    exact=${True}
    Live Stops Here    Add a sign-in device (it starts the set-up of a sign-in device for the account)
    Click Element    ${item}
    ${went}=    Address Went To    /login/add-authenticator
    ${next}=    Next Param Of    ${went}
    Should Be Equal    ${next}    ${page}?q=hmmwv

Check No Add A Sign In Device Where Off
    [Documentation]    Mock: the config pinned without addAuthenticatorUrl. Local and live: runs where the site leaves it
    ...                off (local's config.js has none).
    ${js}=    Pin Config Script
    ${is_mock}=    Is Mock Mode
    Open Aa Page    protected/records/equipment    session=${True}    scripts=${{ $js if $is_mock else None }}
    ${url}=    Execute Javascript    return (window.GLADM_CONFIG || {}).addAuthenticatorUrl || null;
    Skip If    $url is not None    This site turns Add a sign-in device on.
    Close App Switched Notice
    Open Account Menu
    Verify Role Element Visible    menuitem    Sign out    exact=${True}
    Role Count Now Should Be    menuitem    Add a sign-in device    0    exact=${True}
    Press Escape

# ---------------------------------------------------------------------------
# session-ended
# ---------------------------------------------------------------------------
Answered 401
    ${n}=    Execute Javascript    return ((window.__gladmE2E || {}).fetches || []).filter((f) => f.status === 401 && /sgen-tcp-api/.test(f.url)).length;
    RETURN    ${n}

Mock 401 Count
    ${n}=    Execute Javascript    return Object.values(window.__gladmMock401s || {}).reduce((a, b) => a + b, 0);
    RETURN    ${n}

Check Session Ended Stops Asking
    [Documentation]    Mock: the mock API answers 401 from a moment on (gladm.mock.apiSays401). Local: the suite's own
    ...                session login, whose browser drops the API token (the server answers 401). Live: skipped.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Require Local Session Target    the server must refuse the tab's session.
    ${js}=    Pin Config Script    {}
    Open Aa Page    protected/today    ${width}    ${height}    session=${True}    scripts=${{ $js if $is_mock else None }}
    ${page}=    Set Variable    /sgen-tcp/protected/requests
    # Today has loaded what it shows: no section still loading.
    Wait Until Keyword Succeeds    20s    500ms    Css Count Is    main [aria-busy="true"]    0
    Sleep    1.5s
    IF    ${is_mock}
        Execute Javascript    localStorage.setItem('gladm.mock.apiSays401', 'server');
    ELSE
        # Only the API's own token goes: the server then answers 401, as when it stops taking the session; the page's
        # claims cookie stays (without it the page starts over instead, as another person's sign-in).
        Execute CDP Command    Network.deleteCookies    ${{ {'name': '__Host-jwt', 'domain': 'localhost'} }}
    END
    Clear Runtime Monitors
    ${t0}=    Evaluate    time.time()    modules=time
    Execute Javascript    window.history.pushState({}, '', arguments[0]); window.dispatchEvent(new PopStateEvent('popstate', { state: window.history.state }));
    ...    ARGUMENTS    ${page}
    ${dialog}=    Wait For Role Element    alertdialog    Your session ended    exact=${True}    timeout=30
    ${seconds}=    Evaluate    time.time() - ${t0}    modules=time
    Should Be True    ${seconds} < 8    The prompt came after ${seconds} s.
    Element Text Should Contain Now    ${dialog}    Sign in again to carry on where you left off.
    Verify Role Element Focused    button    Sign in    within=${dialog}
    ${at_prompt}=    IF    ${is_mock}    Mock 401 Count    ELSE    Answered 401
    Should Be True    0 < ${at_prompt} <= 20    ${at_prompt} calls were answered 401.
    Sleep    5s
    ${later}=    IF    ${is_mock}    Mock 401 Count    ELSE    Answered 401
    Should Be Equal As Integers    ${later}    ${at_prompt}    The app kept asking after the session ended.
    ${sign_in}=    Wait For Role Element    button    Sign in    exact=${True}    within=${dialog}
    Element Should Sit Inside Width    ${sign_in}    ${width}    Sign in
    Click Element    ${sign_in}
    IF    ${is_mock}
        ${went}=    Address Went To    /login\\?
        ${next}=    Next Param Of    ${went}
        Should Be Equal    ${next}    ${page}
    ELSE
        # Local: the gateway's own sign-in is still open, so /login?next=… sends the tab straight back to the page.
        Wait Until Keyword Succeeds    20s    250ms    Location Should Match    ${page}$
        Wait For App Shell
        Role Count Now Should Be    alertdialog    Your session ended    0    exact=${True}
    END

# ---------------------------------------------------------------------------
# sign-out-back
# ---------------------------------------------------------------------------
Check Back After Sign Out
    [Documentation]    Local: the suite's own session login signs out through the gateway for real, then Back.
    [Arguments]    ${width}    ${height}
    Require Local Session Target    the mock UI server has no gateway sign-out or session check (the spec stood them in).
    Open Aa Page    protected/records/equipment    ${width}    ${height}    session=${True}
    Verify Role Element Visible    heading    level=1    within=main    timeout=20
    Close App Switched Notice
    Open Account Menu
    Click Role Element    menuitem    Sign out    exact=${True}
    Wait Until Keyword Succeeds    20s    250ms    Location Should Not Match    /sgen-tcp/protected/
    GLADM Page Should Not Show
    Go Back
    GLADM Page Should Not Show
    ${url}=    Get Location
    Log    Back after Sign out shows ${url}.
    ${body}=    Execute Javascript    return document.body.innerText.slice(0, 300);
    Should Match Regexp    ${body}    (?i)sign in|signed out|Do[DW] Notice|user ?name
    # The saved session of the login is over: the next test signs in again.
    Remove File    ${AA_SESSION_FILE}

Restore From Cache
    [Documentation]    What a browser does when it shows a page again from its back/forward cache.
    Execute Javascript    window.dispatchEvent(new PageTransitionEvent('pageshow', { persisted: true }));

Session Checks
    ${n}=    Execute Javascript    return ((window.__gladmE2E || {}).fetches || []).filter((f) => /session\\/check/.test(f.url)).length;
    RETURN    ${n}

Check Cached Page After Session Ended
    [Documentation]    Local: the suite's own session login's browser forgets its sign-in, then the page is shown again
    ...                from the back/forward cache: it is checked and sent to sign in.
    Require Local Session Target    the mock UI server has no gateway session check (the spec stood it in).
    Open Aa Page    protected/records/equipment    session=${True}
    Verify Role Element Visible    heading    level=1    within=main    timeout=20
    Drop Session Cookies
    Restore From Cache
    GLADM Page Should Not Show
    ${body}=    Execute Javascript    return document.body.innerText.slice(0, 300);
    Should Match Regexp    ${body}    (?i)sign in|Do[DW] Notice|user ?name

Check Cached Page While Signed In
    Require Local Session Target    the mock UI server has no gateway session check (the spec stood it in).
    Open Aa Page    protected/records/equipment    session=${True}
    Verify Role Element Visible    heading    level=1    within=main    timeout=20
    Restore From Cache
    Wait Until Keyword Succeeds    10s    250ms    Session Check Made
    ${attr}=    Execute Javascript    return document.documentElement.getAttribute('data-session-check');
    Should Be True    not $attr    The page is still marked data-session-check="${attr}".
    ${vis}=    Execute Javascript    return getComputedStyle(document.documentElement).visibility;
    Should Be Equal    ${vis}    visible
    Wait Until Element Is Visible    css:main#main-content    timeout=10s

Session Check Made
    ${n}=    Session Checks
    Should Be True    ${n} >= 1    No session check was made.

# ---------------------------------------------------------------------------
# session-cap
# ---------------------------------------------------------------------------
Open Device
    [Documentation]    A new browser (another device) that signs in as ${AA_SESSION_LOGIN} from the start, with no saved
    ...                session (its cookies go to a file of its own in the output folder). ${take_oldest}: when the cap
    ...                is reached, sign out the oldest (devices 1 to 3 make room this way for sessions earlier tests left).
    [Arguments]    ${n}    ${width}    ${height}    ${take_oldest}=${True}
    ${file}=    Set Variable    ${OUTPUT DIR}${/}wp13-device-${n}.json
    Remove File    ${file}
    # Signed in at 1440 (at a narrow size the classification banner lies over the DoD notice's button), then sized.
    IF    ${take_oldest}
        Open E2E Desktop Browser    width=1440    height=900
        ...    local_user=${AA_SESSION_LOGIN}    local_session_file=${file}
        Set Viewport Size    ${width}    ${height}
        RETURN
    END
    Open Test Browser    about:blank    window_size=1440,900
    Set Viewport Size    1440    900
    Seed LocalStorage If Missing On Init    ${WHATS_NEW_SEEN_KEY}    ${ALL_SEEN}
    Go To    ${BASE_URL}/login
    ${first}=    Wait For First Visible Element    ${DOD_AGREE_BUTTON}    ${KC_USERNAME_INPUT}    timeout=${SELENIUM_TIMEOUT}
    IF    $first == $DOD_AGREE_BUTTON    Click Button    ${DOD_AGREE_BUTTON}
    # The same account devices 1 to 3 signed in as: in a parallel run, the slot's own copy (demo.x -> demo.x.w1).
    Submit Keycloak Username And Password    ${AA_SESSION_LOGIN}${LOCAL_ACCOUNT_SUFFIX}
    Node Element    [data-testid="session-limit"]    timeout=30s
    Set Viewport Size    ${width}    ${height}

Sign Out Device
    Open Account Menu
    Click Role Element    menuitem    Sign out    exact=${True}
    Wait Until Keyword Succeeds    20s    250ms    Location Should Not Match    /sgen-tcp/protected/

Check Fourth Sign In Signs Out The Oldest
    [Documentation]    Local: four browsers sign in as the suite's own session login where the site allows 3; the fourth
    ...                is asked, and one click signs out the oldest and opens GLADM. Mock: not run (the spec plays the
    ...                server's rule in one Node-side record shared by four browser contexts, which Robot cannot share).
    [Arguments]    ${width}    ${height}
    Require Local Session Target    the mock's session cap is a Node-side record the spec shares between four browser contexts.
    FOR    ${n}    IN RANGE    1    4
        Open Device    ${n}    ${width}    ${height}
        Wait For App Shell
    END
    Open Device    4    ${width}    ${height}    take_oldest=${False}
    ${screen}=    Node Element    [data-testid="session-limit"]    timeout=30s
    Verify Role Element Visible    heading    You're signed in on 3 devices    exact=${True}    within=${screen}
    Element Text Should Contain Now    ${screen}    This site allows 3 at once. Sign out the oldest one to continue here.
    Node Should Contain    [data-testid="session-limit-oldest"]    on a web browser    within=${screen}
    Css Count Should Be    main#main-content    0
    ${continue}=    Wait For Role Element    button    Sign out the oldest one and continue    exact=${True}    within=${screen}
    Verify Role Element Visible    button    Cancel and sign out here    exact=${True}    within=${screen}
    Element Should Sit Inside Width    ${continue}    ${width}    Sign out the oldest one and continue
    Aa Axe    [data-testid="session-limit"]
    Click Element    ${continue}
    Wait For App Shell
    # A reload on device 3 (already let in, not the oldest) stays signed in: only newer sign-ins ever wait.
    Switch Browser    3
    Reload Page
    Wait For App Shell
    Css Count Should Be    [data-testid="session-limit"]    0
    # Devices 2 to 4 are still signed in (device 1 was the oldest): signed out, so the login's next test is not at
    # the cap (a closed browser's session lasts until it is idle for 10 minutes).
    FOR    ${n}    IN RANGE    2    5
        Switch Browser    ${n}
        Run Keyword And Ignore Error    Sign Out Device
    END
    Close All Browsers
    FOR    ${n}    IN RANGE    1    5
        Remove File    ${OUTPUT DIR}${/}wp13-device-${n}.json
    END

# ---------------------------------------------------------------------------
# last-login-strip
# ---------------------------------------------------------------------------
Open After A New Sign In
    [Documentation]    Local: the page as it opens right after a sign-in (the Last login notice shows once then): the
    ...                app's session claims cookie is dropped, so the page signs in to GLADM again through the gateway's
    ...                still open sign-in (GET /login). The suite's own session login. Mock: skipped, as the spec skips
    ...                Chromium on mocks (no sign-in, so no notice).
    [Arguments]    ${path}    ${width}    ${height}    ${login}=${NONE}
    ${is_local}=    Is Local Mode
    IF    not ${is_local}
        Skip    Local stack only: on mocks Chromium never signs in (no notice; the spec runs these in WebKit), and on live a new sign-in would be recorded on the user's account.
    END
    Open Aa Page    ${NONE}    ${width}    ${height}    session=${{ $login is None }}    login=${login}
    Drop Claims Cookie
    ${url}=    Build App URL    ${path}
    Go To    ${url}
    # Each new sign-in to GLADM is a session of the login: past the site's cap, the oldest of its own is signed out.
    ${first}=    Wait For First Visible Element    css:[data-slot="last-login"]    css:[data-testid="session-limit"]
    ...    css:[data-sonner-toast]    timeout=20s
    ${limit}=    Get Element Count    css:[data-testid="session-limit"]
    IF    ${limit} > 0
        Log    The login was at the site's session cap: the oldest of its own sessions was signed out.
        Click Role Element    button    Sign out the oldest one and continue    exact=${True}
    END
    Wait For App Shell

Drop Claims Cookie
    [Documentation]    The app's readable session claims cookie, under each of its names (plain, legacy, portal), on every
    ...                path: the next page load signs in to GLADM again (GET /login) through the gateway's open sign-in.
    ...                The app page is left first: a request of it still under way (GET /session) sets the cookie again
    ...                after it was dropped, and the next page then keeps the old session with no new sign-in (no notice).
    Go To    about:blank
    Wait Until Keyword Succeeds    10s    500ms    Claims Cookie Should Be Gone

Claims Cookie Should Be Gone
    FOR    ${name}    IN    __Host-gladm_claims    gladm_claims    __Secure-gladm_claims
        Execute CDP Command    Network.deleteCookies    ${{ {'name': $name, 'domain': 'localhost'} }}
    END
    ${url}=    Build App URL    ${EMPTY}
    ${jar}=    Execute CDP Command    Network.getCookies    ${{ {'urls': [$url]} }}
    ${left}=    Evaluate    [c['name'] for c in $jar['cookies'] if c['name'].endswith('gladm_claims')]
    Should Be Empty    ${left}    The claims cookie is still set: ${left}

Check Last Login Strip
    [Arguments]    ${width}    ${height}
    Open After A New Sign In    protected/requests    ${width}    ${height}
    ${strip}=    Node Element    [data-slot="last-login"]    timeout=20s
    ${status}=    Wait For Role Element    status    within=${strip}
    Element Text Should Match Now    ${status}    ^Last login \\d{2} [A-Z][a-z]{2} \\d{4} \\d{4}
    ${toasts}=    Execute Javascript    return [...document.querySelectorAll('[data-sonner-toast]')].filter((t) => t.textContent.includes('Last login')).length;
    Should Be Equal As Integers    ${toasts}    0
    ${geo}=    Execute Javascript
    ...    const b = (s) => { const e = document.querySelector(s); if (!e) return null; const r = e.getBoundingClientRect(); return {y: r.y, h: r.height}; };
    ...    return {line: b('[data-slot="last-login"]'), main: b('main#main-content'), tabs: b('[data-slot="bottom-tabs"]')};
    # The page ends where the strip starts, and the strip ends where the tabs start.
    Should Be True    ${geo}[main][y] + ${geo}[main][h] <= ${geo}[line][y] + 1    The page runs under the strip: ${geo}
    Should Be True    ${geo}[line][y] + ${geo}[line][h] <= ${geo}[tabs][y] + 1    The strip runs under the tabs: ${geo}
    Should Be True    ${geo}[line][h] <= 60
    Settle Animations
    Run Accessibility Audit    include_selector=[data-slot="last-login"]    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,best-practice
    Click Role Element    button    Dismiss last login    exact=${True}    within=${strip}
    Css Count Should Be    [data-slot="last-login"]    0

Check First Link Opens While Notice Shows
    Open After A New Sign In    protected/records/equipment    390    844
    Node Element    [data-slot="last-login"]    timeout=20s
    ${link}=    Wait Until Keyword Succeeds    20s    500ms    First Main Link
    ${before}=    Get Location
    Click Element    ${link}
    Wait Until Keyword Succeeds    5s    250ms    Location Should Have Moved From    ${before}
    Verify Role Element Visible    heading    level=1    within=main

Location Should Have Moved From
    [Arguments]    ${before}
    ${now}=    Get Location
    Should Not Be Equal    ${now}    ${before}

First Main Link
    ${el}=    Execute Javascript
    ...    return [...document.querySelectorAll('main a[href]')].find((a) => a.getClientRects().length && /\\/protected\\/records\\/equipment\\/\\d+/.test(a.getAttribute('href'))) || null;
    Should Not Be Equal    ${el}    ${None}    No equipment record link on the page.
    RETURN    ${el}

Check Toast Sits Above The Notice
    [Documentation]    Local: a toast that saves nothing (Copy link to this page, or a record's Copy link) comes while the
    ...                notice shows; the spec's toast is a comment, which the suite's session login cannot add to a request.
    Open After A New Sign In    protected/records/equipment    390    844
    ${strip}=    Node Element    [data-slot="last-login"]    timeout=20s
    ${copy}=    Execute Javascript
    ...    return [...document.querySelectorAll('button')].find((b) => /^Copy link/.test(b.getAttribute('aria-label') || b.textContent.trim()) && b.getClientRects().length) || null;
    Skip If    $copy is None    No toast that saves nothing can be raised on this page at 390 (no Copy link button).
    # The notice stays while its Dismiss has the focus, so it is still there when the toast comes.
    Click Element    ${copy}
    ${dismiss}=    Wait For Role Element    button    Dismiss last login    exact=${True}    within=${strip}
    Focus Element By Script    ${dismiss}
    Toast Should Show    copied
    Wait Until Keyword Succeeds    10s    250ms    Toast Should Be Above Strip    copied

Toast Should Be Above Strip
    [Arguments]    ${text}
    ${gap}=    Execute Javascript
    ...    const t = [...document.querySelectorAll('[data-sonner-toast]')].find((x) => x.textContent.includes(arguments[0]));
    ...    const s = document.querySelector('[data-slot="last-login"]'); if (!t || !s) return null;
    ...    return s.getBoundingClientRect().y - t.getBoundingClientRect().bottom;
    ...    ARGUMENTS    ${text}
    Should Not Be Equal    ${gap}    ${None}    The toast or the notice is gone.
    Should Be True    ${gap} >= 0    The toast lies over the notice (${gap}px).

Check Desktop Last Login Toast
    Open After A New Sign In    protected/requests    1440    900
    Toast Should Show    Last login    timeout=20s
    Css Count Should Be    [data-slot="last-login"]    0

# ==============================================================================
# account-disable-lock, inactive-account (local only, tag account-lock)
# ==============================================================================
Require Local Account Lock Target
    ${is_local}=    Is Local Mode
    IF    not ${is_local}
        Skip    Local stack only: the test disables or locks an account (one it makes itself on local) and enables it again; never on live, and not in mock mode.
    END

Create Own Account
    [Documentation]    Local: a sign-in account of the test's own (POST /admin/accounts), with demo.masterlogreview's roles
    ...                and a generated password that is dropped unread (never logged). Remembered for the teardown, which
    ...                enables, unlocks and deletes it. Returns {username, userId}.
    ${suffix}=    Evaluate    __import__('time').strftime('%H%M%S')
    ${username}=    Set Variable    e2e.wp13.lock${suffix}
    ${made}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1]; const [username, unitId, template] = [arguments[0], arguments[1], arguments[2]];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const headers = {'Content-Type': 'application/json'}; const token = (window.GLADM_CONFIG || {}).csrfToken; if (token) headers['X-GLADM-CSRF'] = token;
    ...    (async () => {
    ...      const opts = await (await fetch(base + '/admin/accounts', {credentials: 'include'})).json();
    ...      const body = {username, firstName: 'Lock', lastName: 'Test', unitId, roles: {templateUsername: template}, actAs: false, twoFactor: opts.twoFactorDefault || 'exempt', generate: true};
    ...      const r = await fetch(base + '/admin/accounts', {method: 'POST', credentials: 'include', headers, body: JSON.stringify(body)});
    ...      const t = await r.text(); let b = {}; try { b = JSON.parse(t); } catch (e) {}
    ...      return {status: r.status, userId: b.userId || null, message: r.ok ? '' : t.slice(0, 300)};
    ...    })().then(done, (e) => done({status: 0, userId: null, message: String(e)}));
    ...    ARGUMENTS    ${username}    ${LOCAL_MY_UNIT_ID}    ${AA_SESSION_LOGIN}
    Should Be True    ${made}[status] in (200, 201) and ${made}[userId]    Making the account ${username} was refused (${made}[status]): ${made}[message]
    ${account}=    Create Dictionary    username=${username}    userId=${made}[userId]
    Set Test Variable    ${AA_OWN_ACCOUNT}    ${account}
    RETURN    ${account}

Own Account State
    [Arguments]    ${username}
    ${state}=    Api Call    GET    /admin/accounts/${username}
    Should Be Equal As Integers    ${state}[status]    200    Account ${username}: ${state}[body]
    RETURN    ${state}[body]

Own Account Should Be Usable
    [Documentation]    The account is enabled, not locked out, and its GLADM account is not locked: it can sign in again.
    [Arguments]    ${username}
    ${state}=    Own Account State    ${username}
    Should Be True    ${state}[enabled]    ${username} is still disabled.
    Should Not Be True    ${state}[locked]    ${username} is still locked out.
    ${gladm}=    Evaluate    $state.get('gladmLock')
    Should Be True    $gladm in (None, 'NONE')    ${username}'s GLADM account is still locked (${gladm}).

Put Back Own Account
    [Documentation]    Teardown backstop: the test's own account enabled and unlocked, then deleted (its GLADM user stays,
    ...                as GLADM keeps every user).
    ${account}=    Get Variable Value    ${AA_OWN_ACCOUNT}    ${NONE}
    IF    $account is None    RETURN
    ${u}=    Set Variable    ${account}[username]
    Api Call    POST    /admin/accounts/${u}/enable    ${{ {} }}
    Api Call    PUT    /user/${account}[userId]/account    ${{ {'locked': False} }}
    ${gone}=    Api Call    DELETE    /admin/accounts/${u}
    IF    not 200 <= ${gone}[status] < 300
        Log    Test cleanup: the account ${u} was not deleted (${gone}[status]: ${gone}[body]); it is enabled and unlocked.    WARN
    END
    Set Test Variable    ${AA_OWN_ACCOUNT}    ${NONE}

Account Dialog
    [Arguments]    ${username}
    Click Role Element    button    Account of ${username}    exact=${True}
    ${re}=    Evaluate    re.escape($username)    modules=re
    ${dialog}=    Wait For Role Element    dialog    /Sign-in account: ${re}/
    RETURN    ${dialog}

Close Account Dialog
    [Arguments]    ${dialog}
    # Not Escape: right after a change it may go to the toast instead of the dialog.
    Click Role Element    button    Close    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}

Account Action
    [Arguments]    ${dialog}    ${action}    ${username}
    Click Role Element    button    ${action}…    exact=${True}    within=${dialog}
    ${confirm}=    Wait For Role Element    alertdialog    ${action} ${username}?    exact=${True}
    RETURN    ${confirm}

Check Disable Locks And Enable Leaves A Separate Lock
    [Documentation]    Local: an account the test makes, disabled, enabled, locked separately, disabled and enabled again,
    ...                then unlocked; it ends usable (checked), and the teardown deletes it.
    [Arguments]    ${width}    ${height}
    Require Local Account Lock Target
    Open Aa Page    ${NONE}    ${width}    ${height}
    ${own}=    Create Own Account
    ${u}=    Set Variable    ${own}[username]
    Go Aa Page    protected/admin/users/${own}[userId]    the person's page
    ${access}=    Wait For Role Element    region    Access to GLADM    exact=${True}    timeout=30
    Node Text Should Be Shown    ${access}    Not locked    timeout=30s
    ${dialog}=    Account Dialog    ${u}
    ${off}=    Account Action    ${dialog}    Disable    ${u}
    Node Text Should Be Shown    ${off}    /their GLADM account is locked, until an administrator enables it/
    Click Role Element    button    Disable    exact=${True}    within=${off}
    ${re}=    Evaluate    re.escape($u)    modules=re
    Node Text Should Be Shown    ${NONE}    /^Disabled ${re}\\. They can't sign in, and their GLADM/
    Close Account Dialog    ${dialog}
    ${why}=    Node Element    [data-testid="locked-by-disable"]    ${access}
    Role Count Now Should Be    button    Unlock…    0    within=${access}    exact=${True}
    Element Should Sit Inside Width    ${why}    ${width}    The reason
    ${dialog}=    Account Dialog    ${u}
    ${on}=    Account Action    ${dialog}    Enable    ${u}
    Node Text Should Be Shown    ${on}    They can sign in again, and their GLADM account is unlocked.
    Click Role Element    button    Enable    exact=${True}    within=${on}
    Node Text Should Be Shown    ${dialog}    They can sign in.
    Close Account Dialog    ${dialog}
    Node Text Should Be Shown    ${access}    Not locked
    # Locked separately: Disable and Enable leave that lock, and say so.
    Click Role Element    button    Lock…    exact=${True}    within=${access}
    ${lock}=    Wait For Role Element    alertdialog    Lock ${u}?    exact=${True}
    Click Role Element    button    Lock    exact=${True}    within=${lock}
    Verify Role Element Visible    button    Unlock…    exact=${True}    within=${access}
    ${dialog}=    Account Dialog    ${u}
    ${again}=    Account Action    ${dialog}    Disable    ${u}
    Node Text Should Be Shown    ${again}    /that lock stays when you enable them/
    Click Role Element    button    Disable    exact=${True}    within=${again}
    Node Text Should Be Shown    ${dialog}    Disabled    exact=${True}
    ${still}=    Account Action    ${dialog}    Enable    ${u}
    Node Text Should Be Shown    ${still}    /GLADM will still refuse them: an administrator locked them separately/
    Aa Axe    [role="alertdialog"]
    Click Role Element    button    Enable    exact=${True}    within=${still}
    Node Text Should Be Shown    ${dialog}    /They can sign in, but GLADM refuses them/
    Close Account Dialog    ${dialog}
    ${unlock}=    Wait For Role Element    button    Unlock…    exact=${True}    within=${access}
    # Left usable within the test: the separate lock comes off too.
    Click Element    ${unlock}
    ${confirm}=    Wait For Role Element    alertdialog    /^Unlock /
    Click Role Element    button    Unlock    exact=${True}    within=${confirm}
    Node Text Should Be Shown    ${access}    Not locked
    Own Account Should Be Usable    ${u}

Check Inactive Account Enable
    [Documentation]    Local: the first account Admin › Users lists as "Disabled for inactivity" (the nightly inactivity check
    ...                disables them, where the site turns it on); its Enable puts it back. Skips when none is listed (the
    ...                local stack leaves the check off, and a test cannot make an account inactive for 35 days).
    [Arguments]    ${width}    ${height}
    Require Local Account Lock Target
    Open Aa Page    protected/admin/users?state=locked    ${width}    ${height}    what=Admin › Users
    ${there}=    Run Keyword And Return Status    Node Text Should Be Shown    main    Disabled for inactivity    timeout=20s
    Skip If    not ${there}    No account is disabled for inactivity on this site (the nightly check is off on the local stack).
    ${pill}=    Node With Text    main    Disabled for inactivity
    Element Should Sit Inside Width    ${pill}    ${width}    The state
    ${link}=    Execute Javascript
    ...    const row = arguments[0].closest('tr, li, [class*="gl:p-4"]'); return row ? row.querySelector('a[href*="/admin/users/"]') : null;
    ...    ARGUMENTS    ${pill}
    Should Not Be Equal    ${link}    ${None}
    ${who}=    Get Text    ${link}
    Click Element    ${link}
    ${btn}=    Wait For Role Element    button    /^Account of /    timeout=20
    ${name}=    Get Element Attribute    ${btn}    aria-label
    ${u}=    Evaluate    $name.replace('Account of ', '')
    Should Not Be Equal    ${u}    demo.all
    Click Element    ${btn}
    ${dialog}=    Wait For Role Element    dialog    /Sign-in account: /
    Node Text Should Be Shown    ${dialog}    Disabled for inactivity
    Node Text Should Be Shown    ${dialog}    /No sign-in for \\d+ days \\(last: /
    Aa Axe    [role="dialog"]
    ${confirm}=    Account Action    ${dialog}    Enable    ${u}
    Click Role Element    button    Enable    exact=${True}    within=${confirm}
    Node Text Should Be Shown    ${NONE}    Enabled ${u}. They can sign in again.
    Node Text Should Be Shown    ${dialog}    Enabled    exact=${True}
    Own Account Should Be Usable    ${u}

# ==============================================================================
# cac-request-access
# ==============================================================================
Decline Pending Access Requests Of
    [Documentation]    Local cleanup: declines every pending account request asked from ${username}'s own sign-in.
    [Arguments]    ${username}
    ${list}=    Api Call    GET    /admin/account-requests?status=PENDING&size=100
    ${items}=    Evaluate    $list['body'] if isinstance($list['body'], list) else ($list['body'] or {}).get('results', ($list['body'] or {}).get('items', []))
    FOR    ${item}    IN    @{items}
        IF    $item.get('keycloakUsername') == $username
            ${r}=    Api Call    POST    /admin/account-requests/${item}[id]/decline    ${{ {'note': 'E2E test cleanup'} }}
            Log    Declined account request ${item}[id] of ${username} (${r}[status]).
        END
    END

Check CAC Sign In Asks For Access
    [Documentation]    Mock: gladm.mock.noRoleYet plays the refused CAC sign-in, and Approve gives it access. Local: the
    ...                demo login without access (demo.nologin) asks from its own sign-in; System Support (demo.all)
    ...                finds it waiting and opens Approve, then cancels (approving would give that shared login access
    ...                for good); the request is declined again. Live: skipped (needs a sign-in without access).
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    Skip If    ${is_live}    Needs a sign-in without access to GLADM, which live does not have (the live account has access).
    ${cac}=    Set Variable If    ${is_mock}    steven.m.katzman.ctr    demo.nologin
    IF    not ${is_mock}
        Open Aa Page    ${NONE}    ${width}    ${height}
        Decline Pending Access Requests Of    ${cac}
        Set Test Variable    ${AA_DECLINE_ACCESS_OF}    ${cac}
        Close E2E Browser
        Open Without Access    ${cac}    ${width}    ${height}
    ELSE
        Open Aa Page    protected/admin/users    ${width}    ${height}
        Execute Javascript    localStorage.setItem('gladm.mock.extraRoles', JSON.stringify(['SystemSupportPersonnel'])); localStorage.setItem('gladm.mock.noRoleYet', '1');
    END
    # 1. The refused sign-in: "You don't have access", with Request access (not the blank public form).
    IF    ${is_mock}    Go To    ${MOCK_BASE_URL}/
    Verify Role Element Visible    heading    /You don't have access to/    timeout=30
    ${ask}=    Wait For Role Element    button    Request access    exact=${True}
    Role Count Now Should Be    link    Request an account    0    exact=${True}
    ${w}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${w} <= ${width}
    Click Element    ${ask}
    # 2. Who they are comes from the sign-in, read-only.
    ${form}=    Node Element    [data-testid="access-request"]    timeout=20s
    Verify Role Element Visible    heading    /Request access to/    within=${form}
    Node Text Should Be    [data-testid="access-request-username"]    ${cac}    within=${form}
    IF    ${is_mock}
        Node Text Should Be    [data-testid="access-request-email"]    steven.m.katzman.ctr@mail.mil    within=${form}
        Node Text Should Be    [data-testid="access-request-name"]    Steven Katzman    within=${form}
    END
    ${name}=    Node Text    [data-testid="access-request-name"]    ${form}
    Role Count Now Should Be    textbox    /First name|Last name|Work email/    0    within=${form}
    Click Role Element    button    Send request    exact=${True}    within=${form}
    Node Text Should Be Shown    ${NONE}    Choose Military, Government civilian or Contractor.
    Click Role Element    radio    Contractor    exact=${True}    within=${form}
    Fill Labelled    Company    Defcon AI    scope=[data-testid="access-request"]
    ${job}=    Labelled Control    [data-testid="access-request"]    What you'll do in
    Select By Value Or Label    ${job}    Dispatcher
    Fill Labelled    Why you need access    Plan MCHMR convoys for the exercise.    scope=[data-testid="access-request"]
    Fill Labelled    Their name    Maj Sponsor    scope=[data-testid="access-request"]
    Fill Labelled    Their email    sponsor@usmc.mil    scope=[data-testid="access-request"]
    Aa Axe    [data-testid="access-request"]
    ${w}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${w} <= ${width}
    Click Role Element    button    Send request    exact=${True}    within=${form}
    ${sent}=    Node Element    [data-testid="access-request-sent"]    timeout=20s
    Verify Role Element Visible    heading    Request sent    exact=${True}    within=${sent}
    Verify Role Element Visible    button    Try again    exact=${True}
    # 3. The admin finds the account under Admin > Users > Waiting for access.
    IF    ${is_mock}
        Execute Javascript    localStorage.removeItem('gladm.mock.noRoleYet');
    ELSE
        Close E2E Browser
        Open Aa Page    ${NONE}    ${width}    ${height}
    END
    Go Aa Page    protected/admin/users?state=waiting    Admin › Users
    ${re}=    Evaluate    re.escape($cac)    modules=re
    ${listed}=    Run Keyword And Return Status    Node Element    [data-testid="waiting-for-access"]    timeout=20s
    IF    ${listed}
        ${waiting}=    Node Element    [data-testid="waiting-for-access"]
        Node Text Should Be Shown    ${waiting}    ${name}
        Node Text Should Be Shown    ${waiting}    /${re}/
        Verify Role Element Visible    link    Review their request    exact=${True}    within=${waiting}
    ELSE
        Should Not Be True    ${is_mock}    Admin › Users lists no one waiting for access.
        # The server lists only sign-ins with no GLADM user (tcp.access_waiting); the local demo login has one.
        Node Text Should Be Shown    main    No one is waiting for access
        Log    ${cac} is not listed under Waiting for access on this site (it has a GLADM user already); the request is checked below.
    END
    ${w}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${w} <= ${width}
    # 4. Approve gives THAT sign-in account access: no user name to type, no new account.
    Go Aa Page    protected/admin/account-requests    New account requests
    ${card}=    Wait For Role Element    region    ${name}    exact=${True}    timeout=20
    ${re}=    Evaluate    re.escape($cac)    modules=re
    Node Text Should Be Shown    ${card}    /Asked from their sign-in account ${re}/
    Click Role Element    button    Approve…    exact=${True}    within=${card}
    ${dialog}=    Wait For Role Element    dialog    Approve ${name}    exact=${True}
    Node Should Contain    [data-testid="approve-request-existing"]    Approve: gives access to their existing sign-in account ${cac}.    within=${dialog}
    Role Count Now Should Be    textbox    /User name/    0    within=${dialog}
    ${unit}=    Wait For Role Element    combobox    /^Unit/    within=${dialog}
    Fill Field    ${unit}    dsb
    Click Role Element    option    /^1st Distribution Support Battalion/
    Click Role Element    radio    /Pick roles/    within=${dialog}
    Click Role Element    checkbox    Dispatcher    exact=${True}    within=${dialog}
    Verify Role Element Visible    button    Approve: give ${cac} access    exact=${True}    within=${dialog}
    Aa Axe    [role="dialog"]
    IF    not ${is_mock}
        Close Dialog With Cancel Or Escape    ${dialog}
        Decline Pending Access Requests Of    ${cac}
        Set Test Variable    ${AA_DECLINE_ACCESS_OF}    ${NONE}
        Pass Execution    Local stops before Approve (it would give the shared demo.nologin access for good); the request was declined again.
    END
    Click Role Element    button    Approve: give ${cac} access    exact=${True}    within=${dialog}
    Node Text Should Be Shown    ${NONE}    /No new account was made/
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    # 5. Try again: GLADM opens with the sign-in they already had.
    Execute Javascript    localStorage.setItem('gladm.mock.noRoleYet', '1');
    Goto E2E App    ${EMPTY}
    Role Count Now Should Be    heading    /You don't have access to/    0

Open Without Access
    [Documentation]    Local: a new browser signs in as ${login} (a demo login without GLADM access), at 1440 (at a narrow
    ...                size the classification banner lies over the DoD notice's button), then takes the test's size.
    [Arguments]    ${login}    ${width}    ${height}
    Open Test Browser    about:blank    window_size=1440,900
    Set Viewport Size    1440    900
    Seed LocalStorage If Missing On Init    ${WHATS_NEW_SEEN_KEY}    ${ALL_SEEN}
    Install Runtime Error Monitors
    Go To    ${BASE_URL}/login
    ${first}=    Wait For First Visible Element    ${DOD_AGREE_BUTTON}    ${KC_USERNAME_INPUT}    timeout=${SELENIUM_TIMEOUT}
    IF    $first == $DOD_AGREE_BUTTON    Click Button    ${DOD_AGREE_BUTTON}
    Submit Keycloak Username And Password    ${login}
    Verify Role Element Visible    heading    /You don't have access to/    timeout=30
    Set Viewport Size    ${width}    ${height}

Put Back Access Requests
    ${who}=    Get Variable Value    ${AA_DECLINE_ACCESS_OF}    ${NONE}
    IF    $who is None    RETURN
    Close E2E Browser
    Open E2E Desktop Browser
    Decline Pending Access Requests Of    ${who}

# ==============================================================================
# admin-old-pages-graduate, admin-units-give-a-place, admin-wp76
# ==============================================================================
Open As System Support
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${what}=this page    ${roles}=${NONE}
    IF    $roles is None
        Open Aa Page    ${NONE}    ${width}    ${height}    extra_roles=${AA_SSP}
    ELSE
        Open Aa Page    ${NONE}    ${width}    ${height}    roles=${roles}
    END
    Skip Live Without Role    SystemSupportPersonnel    ${what}
    Go Aa Page    ${path}    ${what}

Page Text Should Match
    [Documentation]    The page's text (shown or for screen readers only) matches ${pattern}.
    [Arguments]    ${pattern}
    ${text}=    Execute Javascript    return document.body.innerText;
    Should Match Regexp    ${text}    ${pattern}

Vmc Row Count
    [Arguments]    ${phone}
    IF    ${phone}
        ${n}=    Execute Javascript    const l = [...document.querySelectorAll('[role=list], ul, ol')].find((x) => x.getAttribute('aria-label') === 'Valid model combinations'); return l ? l.querySelectorAll(':scope > li, :scope > [role=listitem]').length : -1;
    ELSE
        ${n}=    Execute Javascript    const t = [...document.querySelectorAll('table')].find((x) => (x.getAttribute('aria-label') || '') === 'Valid model combinations'); return t ? t.querySelectorAll('tbody tr').length : -1;
    END
    RETURN    ${n}

Vmc Rows Should Be
    [Arguments]    ${phone}    ${count}
    ${n}=    Vmc Row Count    ${phone}
    Should Be Equal As Integers    ${n}    ${count}

Vmc Rows Ready
    [Arguments]    ${phone}
    ${n}=    Vmc Row Count    ${phone}
    Should Be True    ${n} > 0
    RETURN    ${n}

No Sideways Scroll In Page Or Main
    ${wide}=    Execute Javascript
    ...    const over = (el) => el ? el.scrollWidth > el.clientWidth + 1 : false; return over(document.documentElement) || over(document.querySelector('main'));
    Should Not Be True    ${wide}    The page or main scrolls sideways.

Check Export Vmc Forwards
    [Documentation]    Mock: the mock's 5 combinations, 2 with M967. Live and local: the site's own list; the search for
    ...                M967 must not list more. Local: the export is recorded and downloaded; live stops before it.
    [Arguments]    ${width}    ${height}
    ${phone}=    Evaluate    int($width) < 768
    Open As System Support    protected/user/exportValidModelCombination    ${width}    ${height}    Valid model combinations
    Location Should Match    /protected/records/catalog/vmc$
    Main Heading Should Be    Valid model combinations    exact=${True}
    ${is_mock}=    Is Mock Mode
    ${all}=    Wait Until Keyword Succeeds    20s    250ms    Vmc Rows Ready    ${phone}
    IF    ${is_mock}    Should Be Equal As Integers    ${all}    5
    ${search}=    Wait For Role Element    searchbox    Trailer    exact=${True}
    Fill Field    ${search}    M967
    Location Should Match    trailer=M967
    IF    ${is_mock}
        Wait Until Keyword Succeeds    10s    250ms    Vmc Rows Should Be    ${phone}    2
        Node Text Should Be Shown    ${NONE}    2 combinations match
    ELSE
        Wait Until Keyword Succeeds    15s    250ms    Page Text Should Match    \\d+ combinations? match|No combination
    END
    ${matched}=    Vmc Row Count    ${phone}
    # No table or list at all: "No combinations match".
    ${matched}=    Evaluate    max(int($matched), 0)
    Should Be True    ${matched} <= ${all}
    IF    not ${is_mock} and ${matched} == 0
        # This site has no M967 trailer: the search is made on the first listed prime mover instead.
        Goto E2E App    protected/records/catalog/vmc
        Wait Until Keyword Succeeds    20s    250ms    Vmc Rows Ready    ${phone}
        ${model}=    Execute Javascript
        ...    const c = document.querySelector('table tbody tr td, ul[aria-label="Valid model combinations"] > li');
        ...    if (!c) return null; const m = /^\\s*(?:Prime mover\\s+)?(\\S+)/.exec(c.innerText); return m ? m[1] : null;
        Should Not Be Equal    ${model}    ${None}
        Goto E2E App    protected/records/catalog/vmc?mover=${model}
        Wait Until Keyword Succeeds    15s    250ms    Page Text Should Match    \\d+ combinations? match
        ${matched}=    Vmc Row Count    ${phone}
        Should Be True    0 < ${matched} <= ${all}
    END
    ${export}=    Wait For Role Element    button    Export    exact=${True}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${export}
    Wait Until Keyword Succeeds    10s    500ms    Click Element    ${export}
    Live Stops Here    the CSV export (it records the export first)
    ${item}=    Wait For Role Element    menuitem    CSV file (.csv)    exact=${True}
    ${got}=    Record And Download    ${item}
    Should Be Equal    ${got}[file][name]    Valid model combinations.csv
    Node Text Should Be Shown    ${NONE}    /Exported ${{ 2 if $is_mock else $matched }} combinations?\\./
    No Sideways Scroll In Page Or Main
    IF    ${phone}
        Set Viewport Size    844    390
        No Sideways Scroll In Page Or Main
    END

Remove Vmc By Api
    [Documentation]    Local cleanup: removes the test's own combination (prime mover ${prime} + trailer ${trailer}) when still
    ...                there, by pressing its Remove on the page.
    ${pair}=    Get Variable Value    ${AA_VMC_TO_REMOVE}    ${NONE}
    IF    $pair is None    RETURN
    ${shown}=    Run Keyword And Return Status    Wait For Role Element    button    Remove ${pair}    exact=${True}    timeout=3
    IF    not ${shown}
        Log    Test cleanup: check that the combination ${pair} is gone from Records › Valid model combinations.    WARN
        RETURN
    END
    Click Role Element    button    Remove ${pair}    exact=${True}
    ${check}=    Wait For Role Element    alertdialog
    Fill Role Textbox    /Reason/    E2E test cleanup    within=${check}
    Click Role Element    button    Remove    exact=${True}    within=${check}
    Sleep    1s

Check Vmc Add Then Remove
    [Documentation]    Mock: MK36 + M967A2 added to the mock's 5, then removed. Local: the same pair added to the site's
    ...                list and removed again within the test (the teardown removes it too if the test stops half way);
    ...                skips when the pair is listed already. Live: stops before Add.
    [Arguments]    ${width}    ${height}
    ${phone}=    Evaluate    int($width) < 768
    Open As System Support    protected/equipment/validModelCombination    ${width}    ${height}    Valid model combinations
    Location Should Match    /protected/records/catalog/vmc$
    Main Heading Should Be    Valid model combinations    exact=${True}
    ${is_mock}=    Is Mock Mode
    ${before}=    Wait Until Keyword Succeeds    20s    250ms    Vmc Rows Ready    ${phone}
    IF    ${is_mock}
        Should Be Equal As Integers    ${before}    5
    ELSE
        # The site's list is long (and paged): only the MK36 combinations are listed, so the new one shows.
        ${search}=    Wait For Role Element    searchbox    Prime mover    exact=${True}
        Fill Field    ${search}    MK36
        Wait Until Keyword Succeeds    15s    250ms    Page Text Should Match    \\d+ combinations? match|No combinations match
        Sleep    0.5s
        ${before}=    Vmc Row Count    ${phone}
        ${before}=    Evaluate    max(int($before), 0)
    END
    Click Role Element    button    Add a combination    exact=${True}
    ${sheet}=    Wait For Role Element    dialog    Add a combination    exact=${True}
    ${prime}=    Wait For Role Element    combobox    /^Prime mover/    within=${sheet}
    # The sheet slides in from the bottom on a phone: the field is pressed once it has come to rest.
    Settle Animations
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${prime}
    Fill Field    ${prime}    MK36
    ${has_mk36}=    Run Keyword And Return Status    Wait For Role Element    option    /MK36/    timeout=8
    IF    not ${has_mk36}
        Close Dialog With Cancel Or Escape    ${sheet}
        Skip    This site's catalog has no MK36 prime mover.
    END
    Click Role Element    option    /MK36/
    Node Text Should Be Shown    ${sheet}    /Picked: .*MK36/
    ${trailer}=    Wait For Role Element    combobox    /^Trailer/    within=${sheet}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${trailer}
    Fill Field    ${trailer}    M967
    ${has_m967}=    Run Keyword And Return Status    Wait For Role Element    option    /M967A2/    timeout=8
    IF    ${has_m967}
        Click Role Element    option    /M967A2/
    ELSE
        Should Not Be True    ${is_mock}    The mock offers M967A2.
        # This site has no M967A2: the first trailer it offers for "M".
        Fill Field    ${trailer}    M1
        ${offered}=    Run Keyword And Return Status    Wait For Role Element    option    timeout=10
        IF    not ${offered}
            Close Dialog With Cancel Or Escape    ${sheet}
            Skip    This site's catalog offers no trailer to pair with MK36 (none for M967 or M1).
        END
        ${first}=    Wait For Role Element    option
        Click Element    ${first}
    END
    ${ready}=    Node With Text    ${sheet}    /^Ready: /
    ${pair}=    Evaluate    $ready.text.strip().splitlines()[0].replace('Ready:', '', 1).strip()
    IF    ${is_mock}    Should Be Equal    ${pair}    MK36 + M967A2
    No Sideways Scroll In Page Or Main
    ${exists}=    Count Role Elements    button    Remove ${pair}    exact=${True}
    IF    not ${is_mock} and ${exists} > 0
        Close Dialog With Cancel Or Escape    ${sheet}
        Skip    ${pair} is a valid combination on this site already.
    END
    Live Stops Here    Add (a combination every person's planning offers)
    Set Test Variable    ${AA_VMC_TO_REMOVE}    ${pair}
    Click Role Element    button    Add    exact=${True}    within=${sheet}
    Node Text Should Be Shown    ${NONE}    Added ${pair}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${sheet}
    Wait Until Keyword Succeeds    10s    250ms    Vmc Rows Should Be    ${phone}    ${{ int($before) + 1 }}
    Click Role Element    button    Remove ${pair}    exact=${True}
    ${check}=    Wait For Role Element    alertdialog
    Element Text Should Contain Now    ${check}    stop offering this combination
    Fill Role Textbox    /Reason/    Entered by mistake    within=${check}
    Click Role Element    button    Remove    exact=${True}    within=${check}
    Node Text Should Be Shown    ${NONE}    Removed ${pair}
    Set Test Variable    ${AA_VMC_TO_REMOVE}    ${NONE}
    Wait Until Keyword Succeeds    10s    250ms    Vmc Rows Should Be    ${phone}    ${before}
    No Sideways Scroll In Page Or Main
    IF    ${phone}
        Set Viewport Size    844    390
        No Sideways Scroll In Page Or Main
    END

Check Knowledge Base Sync
    [Documentation]    Mock: a run is started and followed to its end. Live and local: the page and the check before a run;
    ...                Run sync now is not pressed (a site-wide import from the Knowledge Base, turned off on local).
    [Arguments]    ${width}    ${height}
    Open As System Support    protected/user/ImportKnowledgeBase    ${width}    ${height}    Knowledge Base sync
    Location Should Match    /protected/admin/knowledge-base$
    Main Heading Should Be    Knowledge Base sync    exact=${True}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Node Text Should Be Shown    ${NONE}    Every day at 06:00 (server time)
    ELSE
        Node Text Should Be Shown    main    /Every day at|Turned off on this server/
    END
    IF    ${is_mock}
        ${runs}=    Wait For Role Element    list    Past runs, newest first    exact=${True}
        Runs Listed Should Be    ${runs}    3
    ELSE
        # The server keeps past runs only until it restarts: a site may show none yet.
        Node Text Should Be Shown    main    /No runs yet|Past runs/
    END
    Click Role Element    button    Run sync now…    exact=${True}
    ${dialog}=    Wait For Role Element    alertdialog
    Node Text Should Be Shown    ${dialog}    Run the Knowledge Base sync now?
    IF    ${is_mock}
        # The check before a run names what was synced last (the mock has past runs; a site may have none).
        Node Text Should Be Shown    ${dialog}    Model capabilities
        Node Text Should Be Shown    ${dialog}    /worked less than a day ago/
    END
    IF    not ${is_mock}
        Close Dialog With Cancel Or Escape    ${dialog}
        No Sideways Scroll In Page Or Main
        Shared Site Stops Here    Run sync now (a site-wide import)
    END
    Click Role Element    button    Run sync now    exact=${True}    within=${dialog}
    Node Text Should Be Shown    ${NONE}    Sync started. This page follows it until it finishes.
    Wait Until Keyword Succeeds    20s    500ms    Runs Listed Should Be    ${runs}    4
    Node Text Should Be Shown    ${NONE}    No sync is running.
    No Sideways Scroll In Page Or Main
    IF    int($width) < 768
        Set Viewport Size    844    390
        No Sideways Scroll In Page Or Main
    END

Runs Listed Should Be
    [Arguments]    ${runs}    ${count}
    ${n}=    Execute Javascript    return arguments[0].querySelectorAll(':scope > li, :scope > [role=listitem]').length;    ARGUMENTS    ${runs}
    Should Be Equal As Integers    ${n}    ${count}

Unassigned Unit Card
    [Documentation]    Mock: GDC 1st DSB (from TAK). Live and local: the first unit waiting under Unassigned; skips when every
    ...                unit has a place. Returns [card, its name].
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${card}=    Wait For Role Element    region    GDC 1st DSB (from TAK)    exact=${True}    timeout=20
        RETURN    ${card}    GDC 1st DSB (from TAK)
    END
    ${none}=    Run Keyword And Return Status    Node Text Should Be Shown    main    Every unit has a place    timeout=8s
    Skip If    ${none}    Every unit has a place on this site: no unit waits under Unassigned.
    ${card}=    Wait For Role Element    region    within=main [role=tabpanel]    timeout=20
    ${name}=    Get Element Attribute    ${card}    aria-label
    RETURN    ${card}    ${name}

Check Give It A Place
    [Documentation]    Mock: the unit is moved and leaves the list. Live and local: the Move dialog is opened from the card
    ...                and filled, then cancelled (a unit placed in the tree cannot be put back under Unassigned).
    Open As System Support    protected/admin/units    what=Admin › Units
    ${card}    ${name}=    Unassigned Unit Card
    Click Role Element    button    Give ${name} a place    exact=${True}    within=${card}
    ${dialog}=    Wait For Role Element    dialog    /^Move /
    Location Should Match    /protected/admin/units
    ${parent}=    Wait For Role Element    combobox    /New parent unit/    within=${dialog}
    Fill Field    ${parent}    1st
    Click Role Element    option    index=0
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Close Dialog With Cancel Or Escape    ${dialog}
        Shared Site Stops Here    Move unit (it cannot be undone)
    END
    Click Role Element    button    Move unit    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${card}
    Verify Role Element Visible    tab    Unassigned (1)    exact=${True}

Check Merge Asks For The Name
    [Documentation]    Mock: the merge is made and its moved rows list downloaded. Live and local: walked up to the confirm
    ...                (the name typed, Merge enabled), then cancelled: GLADM cannot undo a merge.
    Open As System Support    protected/admin/units    what=Admin › Units
    ${card}    ${name}=    Unassigned Unit Card
    Click Role Element    button    /^Merge /    within=${card}
    Role Count Now Should Be    button    Merge…    0    exact=${True}
    ${into}=    Wait For Role Element    combobox    /^Unit that takes everything/
    Fill Field    ${into}    Group
    Click Role Element    option    /^Group Distribution Company/
    Click Role Element    button    See what moves    exact=${True}
    ${moves}=    Labelled Control    body    What moves
    Click Role Element    button    Merge…    exact=${True}
    ${dialog}=    Wait For Role Element    alertdialog    /^Merge .* into /
    ${confirm}=    Wait For Role Element    button    Merge    exact=${True}    within=${dialog}
    Element Should Be Disabled    ${confirm}
    ${short}=    Execute Javascript    const m = /Type (\\S+) to confirm/.exec(arguments[0].textContent); return m ? m[1] : null;    ARGUMENTS    ${dialog}
    Fill Role Textbox    Type ${short} to confirm    ${short}    within=${dialog}
    Element Should Be Enabled    ${confirm}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Close Dialog With Cancel Or Escape    ${dialog}
        Shared Site Stops Here    Merge (GLADM cannot undo it)
    END
    Capture Next Download
    Click Element    ${confirm}
    ${file}=    Get Captured Download
    Should Match Regexp    ${file}[name]    (?i)moved rows.*\\.csv$
    ${panel}=    Wait For Role Element    tabpanel    Merge units    exact=${True}
    Node Text Should Be Shown    ${panel}    /^Merged GDC 1st DSB \\(from TAK\\) into /
    Verify Role Element Visible    button    Download the moved rows list again    exact=${True}

Route Segment To Edit
    [Documentation]    Mock: route segment 61 (MSR Tampa). Live and local: the first listed segment. Returns [id, name].
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    61    MSR Tampa
    Go Aa Page    protected/admin/routesegments    Route segments
    ${link}=    Wait For Role Element    link    /^Open /    within=main    timeout=20
    ${href}=    Get Element Attribute    ${link}    href
    ${text}=    Get Text    ${link}
    ${id}=    Evaluate    re.search(r'/routesegments/(\\d+)', $href).group(1)    modules=re
    ${name}=    Evaluate    re.sub(r'^Open ', '', $link.get_attribute('aria-label') or $text).strip()    modules=re
    RETURN    ${id}    ${name}

Check Route Segment Header Save
    [Documentation]    Local: the first segment's name is saved changed, then saved back as it was (the teardown puts it
    ...                back too). Live: stops before Save.
    [Arguments]    ${width}    ${height}
    Open Aa Page    ${NONE}    ${width}    ${height}    roles=${AA_SSP_ROLES}
    Skip Live Without Role    SystemSupportPersonnel    Route segments
    ${id}    ${was}=    Route Segment To Edit
    Go Aa Page    protected/admin/routesegments/${id}/edit    the route segment
    Node Text Should Be Shown    main    ${was}    timeout=20s
    Click Role Element    button    Edit    exact=${True}    within=main
    ${name}=    Wait For Role Element    textbox    /^Name/    within=main
    ${new}=    Set Variable    ${was} North
    Fill Field    ${name}    ${new}
    Verify Role Element Visible    button    Cancel    exact=${True}    within=main
    Live Stops Here    Save (the route segment's name)
    ${is_local}=    Is Local Mode
    IF    ${is_local}
        ${back}=    Create Dictionary    id=${id}    name=${was}
        Set Test Variable    ${AA_SEGMENT_TO_PUT_BACK}    ${back}
    END
    Click Role Element    button    Save    exact=${True}    within=main
    # Back to the read-only view, with the new name read back from the server.
    Verify Role Element Visible    button    Edit    exact=${True}    within=main    timeout=20
    Node Text Should Be Shown    main    ${new}
    ${over}=    Page Overflow
    Should Be True    ${over} <= 0
    IF    ${is_local}
        Put Back Route Segment
    END

Put Back Route Segment
    [Documentation]    Local: the route segment's name as it was, saved through its page.
    ${back}=    Get Variable Value    ${AA_SEGMENT_TO_PUT_BACK}    ${NONE}
    IF    $back is None    RETURN
    Goto E2E App    protected/admin/routesegments/${back}[id]/edit
    Click Role Element    button    Edit    exact=${True}    within=main    timeout=20
    ${name}=    Wait For Role Element    textbox    /^Name/    within=main
    Fill Field    ${name}    ${back}[name]
    Click Role Element    button    Save    exact=${True}    within=main
    Verify Role Element Visible    button    Edit    exact=${True}    within=main    timeout=20
    Node Text Should Be Shown    main    ${back}[name]
    Set Test Variable    ${AA_SEGMENT_TO_PUT_BACK}    ${NONE}

Check System Tools
    [Documentation]    Scans read (GET). Mock: Scan and Fix too. Live and local: stops before Scan and Fix (it corrects
    ...                records site-wide).
    [Arguments]    ${width}    ${height}
    Open Aa Page    ${NONE}    ${width}    ${height}    roles=${AA_SSP_ROLES}
    Skip Live Without Role    SystemSupportPersonnel    System Tools
    Go Aa Page    protected/admin/system/systemTools    System Tools
    ${ping}=    Wait For Role Element    button    Ping    within=main    timeout=20
    IF    int($width) >= 768
        # #735: the action is at the right edge of its card.
        ${gap}=    Execute Javascript
        ...    const b = arguments[0]; let c = b.parentElement; while (c && !/MuiCard-root/.test(c.className || '')) c = c.parentElement;
        ...    if (!c) return null; return c.getBoundingClientRect().right - b.getBoundingClientRect().right;
        ...    ARGUMENTS    ${ping}
        Should Not Be Equal    ${gap}    ${None}    Ping is not in a card.
        Should Be True    ${gap} < 40    Ping is ${gap}px from its card's right edge.
    END
    # #736: a tab scrolls to its section; the other sections stay on the page.
    Click Role Element    tab    Data Validation    exact=${True}    within=main
    ${heading}=    Wait For Role Element    heading    Data Validation    exact=${True}    level=2    within=main
    Should Be In View    ${heading}    Data Validation
    ${tab}=    Wait For Role Element    tab    Data Validation    exact=${True}    within=main
    Attribute Should Become    ${tab}    aria-selected    true
    Verify Role Element Attached    heading    Diagnostics    exact=${True}    level=2    within=main
    # #737: a scan shows a table of the records to fix, each with Open.
    Click Role Element    button    Scan Personnel    exact=${True}    within=main
    ${is_mock}=    Is Mock Mode
    ${table}=    Run Keyword And Return Status    Verify Role Element Visible    table    Personnel problems    exact=${True}    within=main    timeout=30
    IF    ${is_mock}
        Should Be True    ${table}
        ${t}=    Wait For Role Element    table    Personnel problems    exact=${True}    within=main
        ${rows}=    Execute Javascript    return arguments[0].querySelectorAll('tr').length;    ARGUMENTS    ${t}
        Should Be Equal As Integers    ${rows}    5
        Verify Role Element Visible    link    Open Cpl Diaz, Ana    exact=${True}    within=${t}
    ELSE IF    ${table}
        ${t}=    Wait For Role Element    table    Personnel problems    exact=${True}    within=main
        Verify Role Element Visible    link    /^Open /    within=${t}
    ELSE
        Node Text Should Be Shown    main    /No problems found|Checked \\d+/
    END
    Click Role Element    tab    Data Correction    exact=${True}    within=main
    IF    not ${is_mock}
        Verify Role Element Visible    button    Scan and Fix Personnel    exact=${True}    within=main
    ELSE
        # #740: Scan and Fix says what it did and what it does not do.
        Click Role Element    button    Scan and Fix Personnel    exact=${True}    within=main
        Node Text Should Be Shown    main    /Checked 42 records\\. 0 had a wrong unit assignment: 0 fixed\\./
    END
    # #741: System Events is its own page.
    Click Role Element    tab    Diagnostics    exact=${True}    within=main
    Click Role Element    link    Open system events    exact=${True}    within=main
    Location Should Match    /protected/admin/system/systemEvents$
    Verify Role Element Visible    heading    System events    exact=${True}    level=1    timeout=20
    Verify Role Element Visible    table    /System events/
    ${over}=    Page Overflow
    Should Be True    ${over} <= 0
    Aa Writes Should Not Have Been Tried

# ==============================================================================
# site-announcements
# ==============================================================================
Announcement Boxes
    [Documentation]    A moment as the date and time boxes take it in America/New_York: "21 Oct 2026" and "1430".
    [Arguments]    ${iso}
    ${boxes}=    Evaluate
    ...    (lambda d: [d.strftime('%d ') + ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][d.month - 1] + d.strftime(' %Y'), d.strftime('%H%M')])(datetime.datetime.fromisoformat($iso.replace('Z', '+00:00')).astimezone(zoneinfo.ZoneInfo('America/New_York')))
    ...    modules=datetime,zoneinfo
    RETURN    ${boxes}

Fill When
    [Arguments]    ${form}    ${name}    ${iso}
    ${date}    ${time}=    Announcement Boxes    ${iso}
    ${d}=    Wait For Role Element    textbox    ${name} (local), date    exact=${True}    within=${form}
    Fill Field    ${d}    ${date}
    Press Keys    ${d}    TAB
    ${t}=    Wait For Role Element    textbox    ${name} (local), time, 24-hour    exact=${True}    within=${form}
    Fill Field    ${t}    ${time}
    Press Keys    ${t}    TAB

Open Announcement Form
    [Documentation]    System notices as System Support with the clock pinned at ${now} (America/New_York), and the Post a
    ...                site announcement form open. Live and local: the post is never sent (an announcement opens over
    ...                every person's pages, the other test runs' included).
    [Arguments]    ${width}    ${height}    ${now}
    ${clock}=    Clock Script    ${now}
    Open Aa Page    ${NONE}    ${width}    ${height}    roles=${AA_SSP_ROLES}    scripts=${clock}    timezone=America/New_York
    ...    reduced_motion=${True}
    Skip Live Without Role    SystemSupportPersonnel    System notices
    Go Aa Page    protected/notifications/system    System notices
    Close App Switched Notice
    ${post}=    Wait For Role Element    button    Post a site announcement    exact=${True}    timeout=20
    Click Element    ${post}
    ${form}=    Wait For Role Element    form    Post a site announcement    exact=${True}
    RETURN    ${form}

Check Post An Announcement Read Once
    [Documentation]    Mock: posted, read once by a TCPT-only dispatcher, and counted. Live and local: filled in and
    ...                previewed, never posted.
    [Arguments]    ${width}    ${height}
    ${now}=    Set Variable    2026-10-21T14:00:00Z
    ${form}=    Open Announcement Form    ${width}    ${height}    ${now}
    Fill Role Textbox    Title    GLADM upgrade tonight    within=${form}
    Fill Role Textbox    Message    GLADM is down for two hours. Save your work first.    within=${form}
    Click Role Element    switch    Planned outage window    exact=${True}    within=${form}
    Fill When    ${form}    Outage starts    2026-10-21T16:20:00Z
    Fill When    ${form}    Outage ends    2026-10-21T18:20:00Z
    ${radio}=    Wait For Role Element    radio    Planned outage    exact=${True}    within=${form}
    Checked Should Be    ${radio}    ${True}
    Click Role Element    button    Preview    exact=${True}    within=${form}
    Node Should Contain    [data-slot="announcement-preview"]    GLADM upgrade tonight
    Node Should Match    [data-slot="announcement-preview"]    Outage window: .+Z\\)
    Shared Site Stops Here    Post announcement (it opens over every signed-in person's pages)
    Click Role Element    button    Post announcement    exact=${True}
    ${card}=    Node With Text    [data-slot="announcement-card"]    GLADM upgrade tonight
    Node Text Should Be    [data-slot="ack-summary"]    Read by 1 of 24    within=${card}
    Aa Page Clean
    # A TCPT-only dispatcher opens GLADM: the dialog, centred, once.
    Execute Javascript    localStorage.setItem('gladm.mock.roles', JSON.stringify(['GENERALUSER', 'DISPATCHER']));
    Go To    ${MOCK_APP_URL}/protected/today
    Wait For Loader Dismissed
    ${dialog}=    Wait For Role Element    dialog    GLADM upgrade tonight    exact=${True}    timeout=30
    Element Text Should Contain Now    ${dialog}    Planned outage
    Element Text Should Match Now    ${dialog}    Outage window: \\w{3} \\d+ \\w{3} \\d{4}–.*\\d{4} \\S+ \\(.+Z\\)
    ${box}=    Box Of    ${dialog}
    Should Be True    abs(${box}[x] + ${box}[width] / 2 - ${width} / 2) < 4    The dialog is not centred: ${box}
    Aa Page Clean
    Click Role Element    button    I’ve read this    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    ${banner}=    Wait For Role Element    region    Planned outage    exact=${True}
    Element Text Should Contain Now    ${banner}    Planned outage in 2 h 20 min (Wed 1220–1420 ET)
    Aa Page Clean
    Reload Page
    Wait Until Element Is Visible    css:main    timeout=20s
    Verify Role Element Visible    region    Planned outage    exact=${True}
    Sleep    0.5s
    Role Count Now Should Be    dialog    GLADM upgrade tonight    0    exact=${True}
    Execute Javascript    localStorage.setItem('gladm.mock.roles', JSON.stringify(['GENERALUSER', 'SystemSupportPersonnel']));
    Goto E2E App    protected/notifications/system
    ${card}=    Node With Text    [data-slot="announcement-card"]    GLADM upgrade tonight
    Node Text Should Be    [data-slot="ack-summary"]    Read by 2 of 24    within=${card}
    Click Role Element    button    Who has read GLADM upgrade tonight    exact=${True}    within=${card}
    ${sheet}=    Wait For Role Element    dialog    Who has read it    exact=${True}
    Node Text Should Be    [data-slot="ack-count"]    Read by 2 of 24    within=${sheet}
    ${people}=    Wait For Role Element    list    People    exact=${True}    within=${sheet}
    ${n}=    Execute Javascript    return arguments[0].querySelectorAll(':scope > li, :scope > [role=listitem]').length;    ARGUMENTS    ${people}
    Should Be Equal As Integers    ${n}    22
    Aa Page Clean

Aa Page Clean
    [Documentation]    expectAxeClean: notices dismissed, nothing sideways, axe on the whole page.
    Dismiss Sonner Notifications
    Settle Animations
    ${over}=    Page Overflow
    Should Be True    ${over} <= 0    The page scrolls sideways by ${over}px.
    Run Accessibility Audit

Waiting Announcements Seed
    [Arguments]    ${kind}
    ${js}=    Catenate
    ...    (function () { if (localStorage.getItem('gladm.mock.announcements') !== null) return; const now = Date.now(); const DAY = 864e5;
    ...    const item = (id, title, severity, ago, extra, message) => Object.assign({ id, title, message: message || (title + ': the details.'), severity, showFrom: new Date(now - ago).toISOString(), showUntil: new Date(now + 7 * DAY).toISOString(), version: 1, status: 'LIVE', createdAt: new Date(now - ago).toISOString() }, extra || {});
    ...    const long = Array.from({ length: 60 }, (_, i) => '- Fix ' + (i + 1) + ': one line of a long \u201cWhat we fixed from your feedback\u201d note (#' + (500 + i) + ').').join('\\n');
    ...    const items = '${kind}' === 'long' ? [item(1, 'What we fixed from your feedback', 'INFO', 60000, {}, long)] : [item(1, 'What we fixed, 18 Nov', 'INFO', 4 * DAY), item(2, 'What we fixed, 20 Nov', 'INFO', 2 * DAY), item(3, 'GLADM upgrade Thursday', 'OUTAGE', 3 * DAY, { outageStart: new Date(now + 2 * DAY).toISOString(), outageEnd: new Date(now + 2 * DAY + 72e5).toISOString() })];
    ...    localStorage.setItem('gladm.mock.roles', JSON.stringify(['GENERALUSER', 'DISPATCHER']));
    ...    localStorage.setItem('gladm.mock.announcements', JSON.stringify({ next: items.length + 1, acks: {}, items })); })();
    RETURN    ${js}

Check Long Note Keeps Actions In View
    [Arguments]    ${width}    ${height}
    ${seed}=    Waiting Announcements Seed    long
    Open Aa Page    ${NONE}    ${width}    ${height}    seeds=${seed}    reduced_motion=${True}    timezone=America/New_York
    Go To    ${MOCK_APP_URL}/protected/today
    Wait For Loader Dismissed
    ${dialog}=    Wait For Role Element    dialog    What we fixed from your feedback    exact=${True}    timeout=30
    ${read}=    Wait For Role Element    button    I’ve read this    exact=${True}    within=${dialog}
    ${later}=    Wait For Role Element    button    Later    exact=${True}    within=${dialog}
    Element Should Be In Viewport    ${read}    I’ve read this
    Element Should Be In Viewport    ${later}    Later
    ${region}=    Wait For Role Element    region    Announcement    exact=${True}    within=${dialog}
    ${scrolls}=    Execute Javascript    return arguments[0].scrollHeight > arguments[0].clientHeight + 20;    ARGUMENTS    ${region}
    Should Be True    ${scrolls}
    Aa Page Clean
    Click Element    ${later}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    Go To    ${MOCK_APP_URL}/protected/requests
    Wait For Loader Dismissed
    ${dialog}=    Wait For Role Element    dialog    What we fixed from your feedback    exact=${True}    timeout=30
    Click Role Element    button    I’ve read this    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}

Check Several Waiting In One Dialog
    [Arguments]    ${width}    ${height}
    ${seed}=    Waiting Announcements Seed    digest
    Open Aa Page    ${NONE}    ${width}    ${height}    seeds=${seed}    reduced_motion=${True}    timezone=America/New_York
    Go To    ${MOCK_APP_URL}/protected/today
    Wait For Loader Dismissed
    ${dialog}=    Wait For Role Element    dialog    3 notices while you were away    exact=${True}    timeout=30
    Role Count Now Should Be    dialog    ${NONE}    1
    ${titles}=    Execute Javascript    return [...arguments[0].querySelectorAll('h3, [role=heading][aria-level="3"]')].map((h) => h.textContent.trim());    ARGUMENTS    ${dialog}
    ${want}=    Create List    GLADM upgrade Thursday    What we fixed, 20 Nov    What we fixed, 18 Nov
    Lists Should Be Equal    ${titles}    ${want}
    ${read}=    Wait For Role Element    button    I’ve read these    exact=${True}    within=${dialog}
    Element Should Be In Viewport    ${read}    I’ve read these
    Aa Page Clean
    Click Element    ${read}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Mock Acks Should Be    1@1    2@1    3@1
    Goto E2E App    protected/requests
    Sleep    0.5s
    Role Count Now Should Be    dialog    ${NONE}    0

Mock Acks Should Be
    [Arguments]    @{want}
    ${acks}=    Execute Javascript    return Object.keys(JSON.parse(localStorage.getItem('gladm.mock.announcements') || '{}').acks || {}).sort();
    Lists Should Be Equal    ${acks}    ${want}

Check Outage Across The Clock Change
    [Documentation]    The clock is pinned at 0016 EDT on 1 Nov 2026. Mock: posted and read by a dispatcher. Live and local:
    ...                filled in and previewed (the form's and preview's words checked), never posted.
    [Arguments]    ${width}    ${height}
    ${form}=    Open Announcement Form    ${width}    ${height}    2026-11-01T04:16:00Z
    Fill Role Textbox    Title    GLADM upgrade tonight    within=${form}
    Fill Role Textbox    Message    GLADM is down while the clocks go back.    within=${form}
    Click Role Element    switch    Planned outage window    exact=${True}    within=${form}
    Fill When    ${form}    Outage starts    2026-11-01T05:30:00Z
    Fill When    ${form}    Outage ends    2026-11-01T08:30:00Z
    Element Text Should Contain Now    ${form}    0130 happens twice that night: the clocks go back. This is the first one, 0130 EDT (0530Z); the second is 0630Z.
    Click Role Element    button    Preview    exact=${True}    within=${form}
    Node Should Contain    [data-slot="announcement-preview"]    Outage window: Sun 1 Nov 0130 EDT–0330 EST (0530–0830Z)
    Node Should Contain    [data-slot="announcement-preview"]    Planned outage in 1 h 14 min (Sun 0130 EDT–0330 EST)
    Shared Site Stops Here    Post announcement (it opens over every signed-in person's pages)
    Click Role Element    button    Post announcement    exact=${True}
    Node With Text    [data-slot="announcement-card"]    GLADM upgrade tonight
    Execute Javascript    localStorage.setItem('gladm.mock.roles', JSON.stringify(['GENERALUSER', 'DISPATCHER']));
    Go To    ${MOCK_APP_URL}/protected/today
    Wait For Loader Dismissed
    ${dialog}=    Wait For Role Element    dialog    GLADM upgrade tonight    exact=${True}    timeout=30
    Element Text Should Contain Now    ${dialog}    Outage window: Sun 1 Nov 0130 EDT–0330 EST (0530–0830Z)
    Click Role Element    button    I’ve read this    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    ${banner}=    Wait For Role Element    region    Planned outage    exact=${True}
    Element Text Should Contain Now    ${banner}    Planned outage in 1 h 14 min (Sun 0130 EDT–0330 EST)
    Aa Page Clean

Have A GTR Notice On Local
    [Documentation]    Local: when the signed-in unit's GTR notices board is empty (as after a database reset), posts one
    ...                notice there through the API and reloads; the teardown deletes it. Live and mock: nothing.
    ${is_mock}=    Is Mock Mode
    IF    $TARGET != 'local' or ${is_mock}    RETURN
    ${me}=    Api Call    GET    /me/access
    ${unit}=    Set Variable    ${me}[body][unit][id]
    ${types}=    Api Call    GET    /units/${unit}/messages/type/GTR
    Should Be Equal As Integers    ${types}[status]    200    GTR notice type of unit ${unit}: ${types}[body]
    ${type}=    Set Variable    ${types}[body][0]
    ${page}=    Api Call    GET    /units/${unit}/messages?typeId=${type}[id]&page=0&size=1
    IF    ${page}[body][total] > 0    RETURN
    ${caption}=    Evaluate    'E2E GTR export notice ' + __import__('uuid').uuid4().hex[:8]
    ${body}=    Evaluate    {'unitId': int($unit), 'caption': $caption, 'message': 'Posted by the e2e tests so the board has a notice to export.', 'messageType': $type, 'priorityType': {'id': 3}, 'uuid': str(__import__('uuid').uuid4())}
    ${post}=    Api Call    POST    /units/${unit}/messages    ${body}
    Should Be True    ${post}[status] in (200, 201, 204)    Posting a GTR notice: ${post}
    ${page}=    Api Call    GET    /units/${unit}/messages?typeId=${type}[id]&page=0&size=5
    ${ids}=    Evaluate    [n['id'] for n in $page['body']['results'] if n.get('caption') == $caption]
    Should Not Be Empty    ${ids}    The GTR notice just posted is not listed: ${page}[body]
    Set Test Variable    ${AA_NOTICE_TO_REMOVE}    ${{ ($unit, $ids) }}
    Reload Page
    Wait For Role Element    list    GTR notices    exact=${True}    timeout=20

Remove Posted Notice
    ${unit}    ${ids}=    Set Variable    ${AA_NOTICE_TO_REMOVE}
    ${gone}=    Api Call    DELETE    /units/${unit}/messages?reason=E2E%20test%20cleanup    ${ids}
    Should Be True    ${gone}[status] in (200, 204)    Deleting the e2e GTR notice: ${gone}

Put Back Site Changes
    [Documentation]    Local: what a test changed on the shared site and did not put back itself (a valid model
    ...                combination, a route segment's name, an access request).
    ${vmc}=    Get Variable Value    ${AA_VMC_TO_REMOVE}    ${NONE}
    IF    $vmc is not None    Run Keyword And Ignore Error    Remove Vmc By Api
    ${notice}=    Get Variable Value    ${AA_NOTICE_TO_REMOVE}    ${NONE}
    IF    $notice is not None    Run Keyword And Ignore Error    Remove Posted Notice
    ${seg}=    Get Variable Value    ${AA_SEGMENT_TO_PUT_BACK}    ${NONE}
    IF    $seg is not None    Run Keyword And Ignore Error    Put Back Route Segment
    Run Keyword And Ignore Error    Put Back Own Account
    Run Keyword And Ignore Error    Put Back Access Requests

# ==============================================================================
# Teardown
# ==============================================================================
Aa Teardown
    [Documentation]    Puts back what a local test changed (unit profile and colors, site settings, own settings, records
    ...                it made), then closes the browser.
    Run Keyword And Ignore Error    Put Back Unit Profile And Colors
    Run Keyword And Ignore Error    Put Back Distances
    Run Keyword And Ignore Error    Put Back Site Changes
    Run Keyword And Ignore Error    Delete Created Records
    Close E2E Browser

Put Back Distances
    [Documentation]    Local: the Display settings distance unit the test changed, as it was (picked again in the panel).
    ${was}=    Get Variable Value    ${AA_DISTANCES_TO_PUT_BACK}    ${NONE}
    IF    $was is None    RETURN
    ${panel}=    Run Keyword And Return Status    Wait For Role Element    dialog    Display settings    exact=${True}    timeout=2
    IF    not ${panel}
        Open Account Menu
        Click Role Element    menuitem    Display settings    exact=${True}
    END
    ${distances}=    Wait For Role Element    combobox    Distances    exact=${True}
    Select From List By Value    ${distances}    ${was}
    Sleep    1s
