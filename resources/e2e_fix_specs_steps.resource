*** Settings ***
Documentation     Steps for the WP-16 suite (tests/e2e/e2e_fix_specs_tests.robot), the CLC2S and 4 December fix specs that
...               check fixes on many screens: opening a page at a size (mock seeds and roles in mock mode only; the live
...               write backstop on live; on the local stack a demo login for a role), the records a local test makes for
...               itself through GLADM's API and the teardown that removes them (or puts a changed site-wide row back),
...               a clipboard the page writes into, print media, and the live account's own roles.
...               Reuses the page-reading steps of e2e_fleet_steps.resource (Node..., Row With Text, Location Should
...               Match, Fill Field, Type Date), e2e_records_steps.resource (Open Records Page, Own Unit, Close Dialog With
...               Cancel Or Escape, Element Should Be Gone), e2e_reports_steps.resource (Open Reports Page, Skip Live If,
...               Role Shown Within, Element Text..., Page Errors) and e2e_supply_steps.resource (Open Supply Page, Open
...               Calculators At, Document Should Not Scroll Sideways, Axe Clean In).
...               Live mode: the account's own roles and records; every write these pages make is blocked (Block App
...               Writes on ${FIX_WRITES}) and a test ends with Fix Writes Should Not Have Been Tried.
Library           OperatingSystem
Resource          e2e_fixtures.resource
Resource          e2e_shared_steps.resource
Resource          e2e_fleet_steps.resource
Resource          e2e_records_steps.resource
Resource          e2e_reports_steps.resource
Resource          e2e_supply_steps.resource

*** Variables ***
# Live backstop (non-GET only): requests (a new or changed request, a rapid request's extension, its workflow), plans,
# missions (not POST /missions/workflow/batch, a read), mission notices, the supply calculators' packaging factors,
# ammunition requirements, unit alerts (not POST /unit-alerts/reading, which only reads the number an alert would
# watch), people and their licences, permanent pairings, the admin accounts, Gunny's chat, ItemEyes, the export audit
# record and the user's own saved settings. Let through (they save nothing): POST /transportation-requests/search and
# the other POST searches, POST /logstat/definitions/search and /match.
${FIX_WRITES}           /transportation-requests(\\?|$)|/transportation-requests/\\d+|/plans(/|\\?|$)|/missions(/\\d+|\\?|$)|/mission-notices|/notices(/|\\?|$)|/supply/cos/factors|/ammo/|/unit-alerts(/\\d+)?(\\?|$)|/personnel(/|\\?|$)|/licenses|/permanent-pairings|/admin/|/user/\\d+/(unit|account|permission|settings)|/ai/|/itemeyes/|/exports/record
# The clipboard the page writes into (navigator.clipboard.writeText / write), kept in the page (window.__e2eClipboard)
# and read back by readText, so a copy is checked by what the page hands the clipboard (no browser permission asked).
${FIX_CLIPBOARD_JS}     (function () { window.__e2eClipboard = ''; const keep = (t) => { window.__e2eClipboard = String(t); return Promise.resolve(); };
...                     const board = { writeText: keep, readText: () => Promise.resolve(window.__e2eClipboard),
...                     write: async (items) => { for (const item of items || []) { if (item.types && item.types.includes('text/plain')) { const b = await item.getType('text/plain'); window.__e2eClipboard = await b.text(); } } },
...                     read: () => Promise.resolve([]) };
...                     try { Object.defineProperty(navigator, 'clipboard', { configurable: true, get: () => board }); } catch (e) {} })();

*** Keywords ***
# ==============================================================================
# Opening a page
# ==============================================================================
Open Fix Page
    [Documentation]    Opens the browser at a size with the runtime monitors (the page's fetches are read), blocks the
    ...                writes of ${FIX_WRITES} on live (and on the local stack unless ${local_writes}), adds the mock
    ...                seeds (a script, mock only) and goes to ${path} (none: stays on about:blank). Mock roles and extra
    ...                roles are left out on live and local. as_role_login: on the local stack, sign in as the demo login
    ...                of ${roles}' one role besides General user (Local Login For Roles) instead of demo.all. ${scripts}
    ...                run before every page in every mode (client-side stubs only). Live: skips when GLADM refuses the page.
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${roles}=${NONE}    ${extra_roles}=${NONE}
    ...    ${seeds}=${NONE}    ${what}=this page    ${touch}=${NONE}    ${timezone}=${NONE}    ${scripts}=${NONE}
    ...    ${reduced_motion}=${False}    ${as_role_login}=${False}    ${local_writes}=${False}    ${fake_clock}=${False}
    ${is_mock}=    Is Mock Mode
    ${local_user}=    Set Variable    ${NONE}
    IF    ${as_role_login} and $TARGET == 'local' and $roles is not None
        ${local_user}=    Local Login For Roles    ${roles}
    END
    IF    not ${is_mock}
        ${extra_roles}=    Set Variable    ${NONE}
        ${roles}=    Set Variable    ${NONE}
    END
    IF    $touch is None
        ${touch}=    Evaluate    int($width) < 768
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${roles}
    ...    extra_roles=${extra_roles}    timezone_id=${timezone}    reduced_motion=${reduced_motion}
    ...    runtime_monitors=${True}    local_user=${local_user}    fake_clock=${fake_clock}
    IF    not (${local_writes} and $TARGET == 'local')    Live Should Not Write    ${FIX_WRITES}
    IF    ${is_mock} and $seeds is not None    Add CDP Init Script    ${seeds}
    IF    $scripts is not None    Add CDP Init Script    ${scripts}
    IF    $path is not None
        Goto E2E App    ${path}
        Close App Switched Notice
        IF    $local_user is None    Skip If Live Page Denied    ${what}
    END

Go Fix Page
    [Documentation]    page.goto(path) in a test that is already open. Live: skips when GLADM refuses the page.
    [Arguments]    ${path}    ${what}=this page
    Goto E2E App    ${path}
    Close App Switched Notice
    Skip If Live Page Denied    ${what}

Fix Writes Should Not Have Been Tried
    [Documentation]    Live: the page tried no write that the backstop stopped (what the test did stayed in the page). The
    ...                user's own saved settings (/user/{id}/settings) are blocked too but not counted.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${all}=    Get Captured Fetch Requests
    ${tried}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for f in $all if (f.get('status') == -2 or f.get('error') == 'BlockedByTest') and not re.search(r'/user/\\d+/settings', f.get('url', ''))]
    ...    modules=re
    Should Be Empty    ${tried}    The page tried to write on the live site (stopped by the test's backstop): ${tried}

Fix Live Stops Here
    [Documentation]    Live: what follows writes (or downloads, which record an export first). Checks that no write was
    ...                tried and ends the test as passed. Mock and local (writes allowed): carry on.
    [Arguments]    ${what}
    ${live}=    Is Live Mode
    ${writes}=    Writes Allowed
    IF    not ${live} and ${writes}    RETURN
    Fix Writes Should Not Have Been Tried
    Pass Execution    Live stops before ${what} (a server write); the rest runs on the local stack and in mock mode.

Skip On Live If
    [Documentation]    Live only: skips with ${reason} when ${condition} holds (as Skip Live If, which skips on the local
    ...                stack too). Mock and local: the test goes on and fails where the data or fix is missing.
    [Arguments]    ${condition}    ${reason}
    ${live}=    Is Live Mode
    ${condition}=    Evaluate    str($condition) if isinstance($condition, bool) else $condition
    IF    ${live}    Skip If    ${condition}    ${reason}

Is Desktop Width
    [Documentation]    The spec's desktop project (1440): tables, not cards.
    [Arguments]    ${width}
    ${desktop}=    Evaluate    int($width) >= 1024
    RETURN    ${desktop}

Is Phone Size
    [Documentation]    The spec's phone project (390), where lists are cards.
    [Arguments]    ${width}
    ${phone}=    Evaluate    int($width) < 640
    RETURN    ${phone}

# ==============================================================================
# The live account
# ==============================================================================
Account Roles
    [Documentation]    The signed-in account's roles (GET /me/access), as GLADM names them.
    ${access}=    Api Call    GET    /me/access
    ${roles}=    Evaluate    list(($access['body'] or {}).get('roles') or []) if isinstance($access['body'], dict) else []
    RETURN    ${roles}

Account Has Any Role
    [Arguments]    @{wanted}
    ${roles}=    Account Roles
    ${has}=    Evaluate    any(r.upper() in [w.upper() for w in $wanted] for r in $roles)
    RETURN    ${has}

# ==============================================================================
# What a local test makes, and its cleanup
# ==============================================================================
Note Fix Cleanup
    [Documentation]    Remembers one API call the teardown makes (newest first): a DELETE of a record the test made, or a
    ...                PUT that puts a changed row back. ${body} is sent as JSON.
    [Arguments]    ${method}    ${path}    ${body}=${NONE}
    ${calls}=    Get Variable Value    ${FIX_CLEANUP}    ${NONE}
    IF    $calls is None
        ${calls}=    Create List
    END
    ${call}=    Create Dictionary    method=${method}    path=${path}    body=${body}
    Insert Into List    ${calls}    0    ${call}
    Set Test Variable    ${FIX_CLEANUP}    ${calls}

Note Packaging Row To Restore
    [Documentation]    Local: the packaging factor row ${id} as it was (its data) is put back in the teardown, with the
    ...                version it has then (a site-wide row: the site is left as it was found).
    [Arguments]    ${id}    ${data}
    Set Test Variable    ${FIX_PACKAGING_RESTORE}    ${{ {'id': $id, 'data': $data} }}

Run Fix Cleanup
    [Documentation]    Teardown: in the first browser (demo.all on the local stack), puts back a changed packaging row and
    ...                makes the remembered cleanup calls. A call that fails is logged as a warning with what to remove.
    ${calls}=    Get Variable Value    ${FIX_CLEANUP}    ${NONE}
    ${row}=    Get Variable Value    ${FIX_PACKAGING_RESTORE}    ${NONE}
    IF    $calls is None and $row is None    RETURN
    ${ids}=    Get Browser Ids
    IF    not $ids
        Log    Test cleanup: no browser left; remove by hand: ${calls} ${row}    WARN
        RETURN
    END
    Switch Browser    ${ids}[0]
    IF    $row is not None    Restore Packaging Row    ${row}
    IF    $calls is None    RETURN
    FOR    ${call}    IN    @{calls}
        ${reply}=    Run Keyword And Ignore Error    Api Call    ${call}[method]    ${call}[path]    ${call}[body]
        ${ok}=    Evaluate    $reply[0] == 'PASS' and 200 <= int($reply[1]['status']) < 300 or ($reply[0] == 'PASS' and int($reply[1]['status']) == 404)
        IF    ${ok}
            Log    Test cleanup: ${call}[method] ${call}[path] done.
        ELSE
            Log    Test cleanup: ${call}[method] ${call}[path] failed (${reply}); remove it by hand.    WARN
        END
    END

Restore Packaging Row
    [Arguments]    ${row}
    ${now}=    Api Call    GET    /supply/cos/factors?table=class5.qryPkgLookup
    ${version}=    Evaluate    (lambda body, rid: next((r.get('version') for t in (body.get('tables') or []) for r in (t.get('rows') or []) if r.get('id') == rid), None))($now['body'], $row['id'])
    ${back}=    Api Call    PUT    /supply/cos/factors/rows/${row}[id]    ${{ {'data': $row['data'], 'version': $version, 'reason': 'E2E test: put back as it was'} }}
    IF    not 200 <= int(${back}[status]) < 300
        Log    Test cleanup: packaging row ${row}[id] was not put back (${back}[status] ${back}[body]); set it back by hand under Supply calculators › Ammunition packaging.    WARN
    END

Local Day
    [Documentation]    Today (Zulu) plus ${days} days, as yyyy-mm-dd.
    [Arguments]    ${days}
    ${day}=    Evaluate    (datetime.datetime.now(datetime.timezone.utc).date() + datetime.timedelta(days=int($days))).isoformat()    modules=datetime
    RETURN    ${day}

Create Local Rapid Request
    [Documentation]    Local: a Submitted rapid TMR of demo.all's unit (or ${requesting}), from ${start} to ${end} days from
    ...                today, supported by ${supporting}. Remembered for the teardown's Delete Created Records. Returns its id.
    [Arguments]    ${start}    ${end}    ${requesting}=${LOCAL_MY_UNIT_ID}    ${supporting}=${LOCAL_OTHER_UNIT_ID}
    ${from}=    Local Day    ${start}
    ${to}=    Local Day    ${end}
    ${unit}=    Set Variable    {"id": ${requesting}}
    ${id}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    30    Submitted    requestingUnit=${unit}    originatingUnit=${unit}
    ...    createdByUnit=${unit}    supportingUnit={"id": ${supporting}}    rapid=true    rapidStartDate=${from}    rapidEndDate=${to}
    RETURN    ${id}

Create Local Person
    [Documentation]    Local: a person of the test's own in demo.all's unit (copied from a seeded Marine's rank, type and
    ...                unit; a valid driver licence), remembered for the teardown. Returns {id, firstName, lastName}.
    [Arguments]    ${first}    ${last}
    ${src}=    Api Call    GET    /personnel/900000090
    Should Be Equal As Integers    ${src}[status]    200    The seeded Marine 900000090 to copy: ${src}[body]
    ${body}=    Evaluate    (lambda b: {k: b.get(k) for k in ('personnelType', 'rank', 'owningUnit', 'attachedUnit', 'gender', 'billet', 'licenseStatus', 'licenseIssue', 'licenseIssuingAuthority', 'validDriverLicense', 'dateOfBirth', 'licenseNumber')})($src['body'])
    ${edipi}=    Evaluate    str(random.randint(10**9, 10**10 - 1))    modules=random
    ${valid}=    Local Day    300
    Set To Dictionary    ${body}    firstName=${first}    lastName=${last}    edipi=${edipi}    licenseExpire=${valid}
    ${made}=    Api Call    POST    /personnel?confirmDuplicate=true    ${body}
    Should Be True    200 <= ${made}[status] < 300    Adding a person was refused (${made}[status]): ${made}[body]
    ${id}=    Set Variable    ${made}[body][id]
    Note Fix Cleanup    DELETE    /personnel/${id}?reason=E2E%20test%20cleanup
    ${person}=    Create Dictionary    id=${id}    firstName=${first}    lastName=${last}
    RETURN    ${person}

Unique Tag
    [Documentation]    A short tag that makes a test's own names unique (letters, so a search finds only them).
    ${tag}=    Evaluate    ''.join(random.choice('BCDFGHJKLMNPQRSTVWXZ') for _ in range(5))    modules=random
    RETURN    ${tag}

# ==============================================================================
# Clipboard, print and menus
# ==============================================================================
Install Page Clipboard
    [Documentation]    The page's clipboard kept in the page (see ${FIX_CLIPBOARD_JS}), from the next page loaded on.
    Add CDP Init Script    ${FIX_CLIPBOARD_JS}

Page Clipboard Text
    ${text}=    Execute Javascript    return window.__e2eClipboard || '';
    RETURN    ${text}

Page Clipboard Should Not Be Empty
    ${text}=    Page Clipboard Text
    Should Not Be Empty    ${text}    The page put nothing on the clipboard.
    RETURN    ${text}

Emulate Media
    [Documentation]    page.emulateMedia({media}): print or screen.
    [Arguments]    ${media}
    Execute CDP Command    Emulation.setEmulatedMedia    ${{ {'media': $media} }}

Right Click Element
    [Documentation]    A right-click (contextmenu) on ${element}, scrolled into view first.
    [Arguments]    ${element}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${element}
    Open Context Menu    ${element}

Menu Item Texts
    [Arguments]    ${menu}
    ${texts}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('[role=menuitem]')].map((m) => m.textContent.replace(/\\s+/g, ' ').trim());
    ...    ARGUMENTS    ${menu}
    RETURN    ${texts}

Words Inside Each Box
    [Documentation]    For each element: the space between its words and its own box on the left and on the right
    ...                ({left, right}); negative when the words run over the box.
    [Arguments]    ${css}    ${within}=${NONE}
    ${boxes}=    Execute Javascript
    ...    const root = arguments[1] || document;
    ...    return [...root.querySelectorAll(arguments[0])].map((el) => { const range = document.createRange(); range.selectNodeContents(el);
    ...      const words = range.getBoundingClientRect(); const box = el.getBoundingClientRect(); return {left: words.left - box.left, right: box.right - words.right}; });
    ...    ARGUMENTS    ${css}    ${within}
    RETURN    ${boxes}
