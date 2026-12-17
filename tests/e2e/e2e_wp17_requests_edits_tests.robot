*** Settings ***
Documentation     WP-17: gladm/ui e2e specs on two people changing one record (STIG V-222567 stale edits) and the request
...               flow (GTRs, GTOs, support parts, Decline from the row menu, subjects, deleting a mission awaiting approval):
...               - availability-stale-edit, dispatch-stale-edit, load-stale-edit, watchlog-medevac-stale-edit,
...                 watchlog-stale-edit (desktop 1440 only, the specs' "test once" rule);
...               - blanket-gtr, gtr-chain, gtrs-section, request-support-parts (desk and phone: 1440 and 390);
...               - decline-from-row-menu (1440 right-click and 390 long press), request-subject (1440 and 390),
...                 mission-awaiting-delete (1440, 768 and 390).
...               Mock: the spec's fixtures and numbers. Where a spec has "someone else" save in between, the mock does it
...               as the spec does, a direct call to the in-page mock from the same page.
...               Local: the test makes its own records through GLADM's API (as demo.all) and removes them in the teardown
...               (requests and missions: Delete Created Records; a person, an availability entry and watch log entries:
...               DELETE calls; a seeded Master Log trip's out remarks are put back). The other person of a stale edit is a
...               second browser signed in as another demo login (demo.unitsupervisor; demo.dispatcher for the trip) that
...               saves the same record through the API, as the spec's direct call does. The texts that name the mock's
...               own units or numbers are read from the local site's own data instead.
...               Live: read-only. Every test here saves, links, declines or deletes, so all but gtrs-section and the
...               wizard's Subject field (nothing saved) skip on live.
...               Mock only (tag mock_only): request-subject's palette and list searches (the server has no request
...               subject yet: nothing to store or search on local).
...               Local limits: blanket-gtr's GTR stays unapproved on local (the MMCC approval is a chain of other units'
...               steps), so the page's "waits until the MMCC approves" words are checked instead of "Opens in 2 days", and
...               the dispatch refusal (a mission with crewed loads ready to go) is mock only. gtr-chain approves its GTR
...               from In Review (no Submit to MMCC is offered) and skips at Publish in a GTO (the MMCC's step; demo.all is
...               not on the MMCC side). decline-from-row-menu skips when the row menu folds Decline into "more steps".
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_local_data.resource
Test Teardown     Clean Up This Test
Test Tags         e2e    e2e_wp17_requests_edits    wp-17

*** Variables ***
# The other person of a stale edit on the local stack: 1st DSB's unit supervisor (the battalion over demo.all's
# company, so the record is in their unit tree, and a role that may change availability, loads and watch log entries).
${OTHER_LOGIN}            demo.unitsupervisor
# For the Master Log trip: a dispatcher of demo.all's own company.
${OTHER_DISPATCH_LOGIN}   demo.dispatcher
# The seeded Marine of demo.all's unit copied for a person of the test's own.
${LOCAL_MARINE_ID}        900000090
# A GTR or GTO number: G261208-0005 / O261208-0001 (mock, live, new local records) or GTR-D-000123 (older local seed).
${GTR_NUMBER_RE}          (?:G[0-9]{6}-[0-9]{4}|GTR-[A-Z]-[0-9]{6})(?:-[0-9]+)?
${GTO_NUMBER_RE}          (?:O[0-9]{6}-[0-9]{4}|GTO-[A-Z]-[0-9]{6})
${SUBJECT}                Resolute Hunter
${CLEANUP_REASON}         E2E%20test%20cleanup

*** Test Cases ***
# ==============================================================================
# availability-stale-edit.spec.ts (S10)
# ==============================================================================
A Stale Change Availability Keeps What Was Typed And Saves After Reload At 1440
    [Documentation]    Mock: person 3004's annual leave; the spec's direct PUT saves "Back a day early" while Change
    ...                availability is open. Local: an annual leave of a person of the test's own; demo.unitsupervisor saves
    ...                it from a second browser. Both: Save changes saves nothing, the red notice keeps what was typed, Reload
    ...                shows their notes and the change then saves. Live: skipped (two sessions saving).
    [Tags]    spec:availability-stale-edit
    Check Stale Availability Change

# ==============================================================================
# dispatch-stale-edit.spec.ts (S7)
# ==============================================================================
A Stale Trip Correction Saves Nothing Keeps What Was Typed And Reload Loads Their Save At 1440
    [Documentation]    Mock: the first trip back in (lane 3). Local: the first trip back in of demo.all's unit (its out
    ...                remarks are put back in the teardown); demo.dispatcher saves the trip from a second browser. Both: Save
    ...                trip saves nothing, the notice says so, the remarks typed stay, axe-clean and no sideways scroll; Reload
    ...                loads their remarks and the next save goes through (version two up). Live: skipped.
    [Tags]    spec:dispatch-stale-edit
    Check Stale Trip Correction

# ==============================================================================
# load-stale-edit.spec.ts (S6)
# ==============================================================================
A Stale Change Load Keeps What Was Typed And Saves After Reload At 1440
    [Documentation]    Mock: M-1004's load 70041. Local: a New mission of the test's own (for a TMR of its own) with one
    ...                empty load; demo.unitsupervisor sets "Driver reports to" from a second browser. Both: Save saves
    ...                nothing, the notes typed stay, Reload loads "North gate" and the change then saves. Live: skipped.
    [Tags]    spec:load-stale-edit
    Check Stale Load Change

# ==============================================================================
# watchlog-medevac-stale-edit.spec.ts (S2)
# ==============================================================================
A Stale MEDEVAC Edit Saves Nothing Keeps The Lines Typed And Reload Loads Their Save At 1440
    [Documentation]    Mock and local: a MEDEVAC 9-line logged for the test (local: deleted with its watch log entry in the
    ...                teardown); the other person (mock: the spec's direct PUT; local: demo.unitsupervisor) saves callsign
    ...                Dustoff 9 meanwhile. Save saves nothing, the lines typed stay, axe-clean; Reload loads their callsign
    ...                and the next save goes through (version two up). Live: skipped.
    [Tags]    spec:watchlog-medevac-stale-edit
    Check Stale Medevac Edit

# ==============================================================================
# watchlog-stale-edit.spec.ts (S3)
# ==============================================================================
A Stale Watch Log Edit Keeps What Was Typed And Saves Only After Keep Mine At 1440
    [Documentation]    Mock: entry 6007 "Shift change". Local: a watch log entry of the test's own (deleted in the
    ...                teardown); demo.unitsupervisor saves a new subject and details meanwhile. Both: Save saves nothing,
    ...                "Changed since you opened it" asks about Subject, their details are taken in, Keep all mine then
    ...                saves. Live: skipped.
    [Tags]    spec:watchlog-stale-edit
    Check Stale Watch Log Edit

# ==============================================================================
# blanket-gtr.spec.ts
# ==============================================================================
A TMR Under An Approved Blanket GTR Is Dispatched Inside Its Window Only At 1440
    [Documentation]    Mock: GTR 7006's window opens in 2 days; TMR 6004 is attached on Related; dispatching M-1006 is
    ...                refused with the window. Local: a blanket GTR of the test's own (window in 2 days, not approved: its
    ...                words say dispatch waits for the MMCC) and a TMR of its own attached; no dispatch (see the suite's
    ...                notes). Live: skipped (links requests).
    [Tags]    spec:blanket-gtr
    Check Blanket GTR    1440    900

A TMR Under An Approved Blanket GTR Is Dispatched Inside Its Window Only At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:blanket-gtr
    Check Blanket GTR    390    844

# ==============================================================================
# gtr-chain.spec.ts
# ==============================================================================
A UMCC Sends A GTR Up The Chain And The MMCC Approves It And Puts It In A GTO At 1440
    [Documentation]    Mock: GTR 7005 Reviewed and Acknowledged by 1st DSB goes up to CLR-1; GTR 7004 approved and
    ...                published in a new GTO, which lists it. Local: two GTRs of the test's own (one submitted to demo.all's
    ...                unit, one In Review: local offers no Submit to MMCC); the same steps through the page; the new GTO is
    ...                removed in the teardown.
    ...                Live: skipped.
    [Tags]    spec:gtr-chain
    Check GTR Chain    1440    900

A UMCC Sends A GTR Up The Chain And The MMCC Approves It And Puts It In A GTO At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:gtr-chain
    Check GTR Chain    390    844

# ==============================================================================
# gtrs-section.spec.ts
# ==============================================================================
Requests The GTO Type Lists The Published GTO At 1440
    [Documentation]    The Requests type bar's GTO radio sets type=GTO. Mock: the published GTO O<yymmdd>-0001 is listed.
    ...                Local and live (read-only): every GTO listed has a GTO number; none listed is logged.
    [Tags]    spec:gtrs-section
    Check GTO Type    1440    900

Requests The GTO Type Lists The Published GTO At 390
    [Documentation]    As at 1440; a phone picks GTO from the Type list.
    [Tags]    spec:gtrs-section
    Check GTO Type    390    844

# ==============================================================================
# decline-from-row-menu.spec.ts
# ==============================================================================
Decline From The Row Menu Takes Clicks In The Dialog And Declines The TMR At 1440
    [Documentation]    Mock: TMR 6005. Local: a submitted TMR of the test's own supported by demo.all's unit. From the row's
    ...                right-click menu: Acknowledge (with words), Reviewed for Approval, then Decline: the reason list and
    ...                the words take a click, the TMR is declined and the page takes clicks again. Live: skipped.
    [Tags]    spec:decline-from-row-menu
    Check Decline From Row Menu    1440    900

Decline From The Row Menu Takes Taps In The Dialog And Declines The TMR At 390
    [Documentation]    As at 1440 with a long press (a touch pointer held 900 ms) and taps.
    [Tags]    spec:decline-from-row-menu
    Check Decline From Row Menu    390    844

# ==============================================================================
# request-subject.spec.ts
# ==============================================================================
Ctrl K Finds A Request By Its Subject And Opens It At 1440
    [Documentation]    Mock only: the palette (Mod+K) finds TMR -0001 by "Resolute Hunter" and opens it with the subject
    ...                beside the number. The server has no request subject yet.
    [Tags]    spec:request-subject    mock_only
    Check Palette Finds Subject    1440    900

Ctrl K Finds A Request By Its Subject And Opens It At 390
    [Documentation]    As at 1440; a phone opens the palette with its Search button.
    [Tags]    spec:request-subject    mock_only
    Check Palette Finds Subject    390    844

The Request List Search Finds Requests By Subject At 1440
    [Documentation]    Mock only: the list's search finds the one TMR and the GTR by their subject and shows it beside
    ...                each number. The server has no request subject yet.
    [Tags]    spec:request-subject    mock_only
    Check List Search Finds Subject    1440    900

The Request List Search Finds Requests By Subject At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:request-subject    mock_only
    Check List Search Finds Subject    390    844

The Wizard Asks For A Subject On A New TMR At 1440
    [Documentation]    Every target: the new TMR wizard has a Subject field that takes the words (nothing is saved).
    [Tags]    spec:request-subject
    Check Wizard Subject    1440    900

The Wizard Asks For A Subject On A New TMR At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:request-subject
    Check Wizard Subject    390    844

# ==============================================================================
# request-support-parts.spec.ts
# ==============================================================================
A UMCC Splits A Driver Part Off A TMR And Pushes It Up At 1440
    [Documentation]    Mock: TMR 6001; a driver part split off to GDC and pushed up to 1st DSB with a reason. Local: an
    ...                acknowledged TMR of the test's own supported by demo.all's unit; the same through Who supports what,
    ...                the units' names as the local site writes them. Live: skipped.
    [Tags]    spec:request-support-parts
    Check Support Part Split And Push Up    1440    900

A UMCC Splits A Driver Part Off A TMR And Pushes It Up At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:request-support-parts
    Check Support Part Split And Push Up    390    844

# ==============================================================================
# mission-awaiting-delete.spec.ts (R250)
# ==============================================================================
A Mission Awaiting Approval Can Be Deleted From Its Menu At 1440
    [Documentation]    Mock: M-1005. Local: a mission of the test's own brought to Awaiting approval through its workflow
    ...                actions. Its menu fits the screen; Delete mission asks why (Delete off until a reason), sends the
    ...                reason and goes back to Missions. Live: skipped (deletes).
    [Tags]    spec:mission-awaiting-delete
    Check Delete Mission Awaiting Approval    1440    900

A Mission Awaiting Approval Can Be Deleted From Its Menu At 768
    [Documentation]    As at 1440, on a tablet.
    [Tags]    spec:mission-awaiting-delete
    Check Delete Mission Awaiting Approval    768    1024

A Mission Awaiting Approval Can Be Deleted From Its Menu At 390
    [Documentation]    As at 1440, on a phone.
    [Tags]    spec:mission-awaiting-delete
    Check Delete Mission Awaiting Approval    390    844

*** Keywords ***
# ==============================================================================
# Opening, the second person, cleanup
# ==============================================================================
Open Edits Page
    [Documentation]    Opens the first browser (demo.all on local) at a size (touch below 768).
    [Arguments]    ${width}=1440    ${height}=900    ${runtime_monitors}=${False}
    ${touch}=    Evaluate    int($width) < 768
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    reduced_motion=${True}
    ...    runtime_monitors=${runtime_monitors}

Save As The Other Person
    [Documentation]    The other person's save while the form is open. Mock: from this page, as the spec's direct call to
    ...                the in-page mock. Local: from a second browser signed in as ${login}, then back to the first
    ...                browser. Returns the reply ({status, body}).
    [Arguments]    ${login}    ${method}    ${path}    ${body}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${reply}=    Api Call    ${method}    ${path}    ${body}
        RETURN    ${reply}
    END
    ${ids}=    Get Browser Ids
    ${mine}=    Set Variable    ${ids}[-1]
    ${others}=    Get Variable Value    ${OTHER_BROWSER}    ${NONE}
    IF    $others is None
        Open E2E Desktop Browser    local_user=${login}    reduced_motion=${True}
        Goto E2E App    ${LANDING_PATH}
        ${after}=    Get Browser Ids
        Set Test Variable    ${OTHER_BROWSER}    ${after}[-1]
    ELSE
        Switch Browser    ${OTHER_BROWSER}
    END
    ${reply}=    Api Call    ${method}    ${path}    ${body}
    Switch Browser    ${mine}
    RETURN    ${reply}

Note Cleanup Call
    [Documentation]    Local: a call the teardown makes (latest first) in the first browser, as demo.all.
    [Arguments]    ${method}    ${path}    ${body}=${NONE}
    ${calls}=    Get Variable Value    ${EDITS_CLEANUP}    ${NONE}
    IF    $calls is None
        ${calls}=    Create List
    END
    ${call}=    Create Dictionary    method=${method}    path=${path}    body=${body}
    Insert Into List    ${calls}    0    ${call}
    Set Test Variable    ${EDITS_CLEANUP}    ${calls}

Clean Up This Test
    [Documentation]    Teardown: back in the first browser (demo.all), the noted cleanup calls, then Delete Created Records
    ...                As Their Maker, then every browser closed. A call that fails is logged as a warning with what to remove.
    ${ids}=    Get Browser Ids
    IF    $ids
        Switch Browser    ${ids}[0]
        ${calls}=    Get Variable Value    ${EDITS_CLEANUP}    ${NONE}
        IF    $calls is not None
            FOR    ${call}    IN    @{calls}
                ${reply}=    Run Keyword And Ignore Error    Api Call    ${call}[method]    ${call}[path]    ${call}[body]
                ${ok}=    Evaluate    $reply[0] == 'PASS' and (200 <= int($reply[1]['status']) < 300 or int($reply[1]['status']) == 404)
                IF    ${ok}
                    Log    Test cleanup: ${call}[method] ${call}[path] done.
                ELSE
                    Log    Test cleanup: ${call}[method] ${call}[path] failed (${reply}); remove it by hand.    WARN
                END
            END
        END
        Run Keyword And Ignore Error    Delete Created Records As Their Maker
    END
    Close E2E Browser

My Unit Id
    ${user}=    Api Call    GET    /user
    ${unit}=    Evaluate    int((($user['body'] or {}).get('unit') or {}).get('id') or 0)
    Should Be True    ${unit} > 0    GET /user names no unit: ${user}[body]
    RETURN    ${unit}

Zulu In Days
    [Documentation]    Now (UTC) plus ${days} days at ${hour}:00Z, as ISO.
    [Arguments]    ${days}    ${hour}=0
    ${iso}=    Evaluate    (datetime.datetime.now(datetime.timezone.utc).replace(hour=int($hour), minute=0, second=0, microsecond=0) + datetime.timedelta(days=int($days))).strftime('%Y-%m-%dT%H:%M:%S.000Z')    modules=datetime
    RETURN    ${iso}

Short Tag
    ${tag}=    Evaluate    ''.join(random.choice('BCDFGHJKLMNPQRSTVWXZ') for _ in range(5))    modules=random
    RETURN    ${tag}

# ==============================================================================
# Small page helpers
# ==============================================================================
Alert Containing
    [Documentation]    The shown [role=alert] in ${scope} (an element or CSS) whose text contains ${text} (filter hasText).
    [Arguments]    ${scope}    ${text}    ${timeout}=20s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Find Alert Containing    ${scope}    ${text}
    RETURN    ${el}

Find Alert Containing
    [Arguments]    ${scope}    ${text}
    ${el}=    Execute Javascript
    ...    const root = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : arguments[0];
    ...    if (!root) return null;
    ...    return [...root.querySelectorAll('[role=alert]')].find((a) => a.getClientRects().length > 0 && (a.textContent || '').replace(/\\s+/g, ' ').includes(arguments[1])) || null;
    ...    ARGUMENTS    ${scope}    ${text}
    Should Not Be Equal    ${el}    ${None}    No alert in ${scope} says "${text}".
    RETURN    ${el}

No Alert Containing
    [Arguments]    ${scope}    ${text}
    ${n}=    Execute Javascript
    ...    const root = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : arguments[0];
    ...    return root ? [...root.querySelectorAll('[role=alert]')].filter((a) => (a.textContent || '').includes(arguments[1])).length : 0;
    ...    ARGUMENTS    ${scope}    ${text}
    Should Be Equal As Integers    ${n}    0    An alert still says "${text}".

Element Should Go Away
    [Documentation]    The element is removed or no longer shown (toBeHidden).
    [Arguments]    ${element}    ${timeout}=20s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Element Is Gone    ${element}

Element Is Gone
    [Arguments]    ${element}
    ${state}=    Run Keyword And Ignore Error    Execute Javascript
    ...    return !arguments[0].isConnected || arguments[0].getClientRects().length === 0;
    ...    ARGUMENTS    ${element}
    IF    $state[0] == 'FAIL'    RETURN
    Should Be True    ${state}[1]    The element is still shown.

Element Text Should Have
    [Documentation]    Waits until the element's text contains ${text} (toContainText).
    [Arguments]    ${element}    ${text}    ${timeout}=20s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Element Has Text    ${element}    ${text}

Element Has Text
    [Arguments]    ${element}    ${text}
    ${now}=    Execute Javascript    return (arguments[0].textContent || '').replace(/\\s+/g, ' ');    ARGUMENTS    ${element}
    Should Contain    ${now}    ${text}

Element Text Should Match Here
    [Documentation]    Waits until the element's text matches the regex ${pattern} (toContainText(/…/)). The server's stale-edit
    ...                refusals say when the other person saved ("… saved this load at 2026-…Z, after you opened it."); the
    ...                mock's leave the time out.
    [Arguments]    ${element}    ${pattern}    ${timeout}=20s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Element Text Matches Here    ${element}    ${pattern}

Element Text Matches Here
    [Arguments]    ${element}    ${pattern}
    ${now}=    Execute Javascript    return (arguments[0].textContent || '').replace(/\\s+/g, ' ');    ARGUMENTS    ${element}
    Should Match Regexp    ${now}    ${pattern}

Last Open Dialog
    [Documentation]    The last shown dialog or alertdialog (dialog.or(alertdialog).last()).
    ${el}=    Wait Until Keyword Succeeds    15s    250ms    Find Last Open Dialog
    RETURN    ${el}

Find Last Open Dialog
    ${el}=    Execute Javascript
    ...    const all = [...document.querySelectorAll('[role=dialog], [role=alertdialog]')].filter((d) => d.getClientRects().length > 0);
    ...    return all.length ? all[all.length - 1] : null;
    Should Not Be Equal    ${el}    ${None}    No dialog is open.
    RETURN    ${el}

Body Takes Clicks Again
    Wait Until Keyword Succeeds    10s    250ms    Body Pointer Events Are Not None

Body Pointer Events Are Not None
    ${pe}=    Execute Javascript    return getComputedStyle(document.body).pointerEvents;
    Should Not Be Equal    ${pe}    none    The page still blocks clicks (body pointer-events: none).

Select Option Whose Text Matches
    [Documentation]    Picks the option of <select> ${select} whose text matches the regex; returns its text.
    [Arguments]    ${select}    ${pattern}
    ${label}=    Wait Until Keyword Succeeds    15s    250ms    Option Text Matching    ${select}    ${pattern}
    Select From List By Label    ${select}    ${label}
    RETURN    ${label}

Option Text Matching
    [Arguments]    ${select}    ${pattern}
    ${label}=    Execute Javascript
    ...    const re = new RegExp(arguments[1]);
    ...    const o = [...arguments[0].options].find((x) => re.test(x.textContent.trim()));
    ...    return o ? o.textContent.trim() : null;
    ...    ARGUMENTS    ${select}    ${pattern}
    Should Not Be Equal    ${label}    ${None}    No option matches ${pattern}.
    RETURN    ${label}

Regex Escape
    [Arguments]    ${text}
    ${escaped}=    Evaluate    re.escape($text).replace('\\\\-', '-')    modules=re
    RETURN    ${escaped}

# ==============================================================================
# availability-stale-edit
# ==============================================================================
Check Stale Availability Change
    Require Mock Or Local    Two people save one availability entry; the live site is read-only.
    ${is_mock}=    Is Mock Mode
    Open Edits Page
    IF    ${is_mock}
        ${person}=    Set Variable    3004
        Goto E2E App    protected/records/personnel/3004?tab=availability
        ${read}=    Api Call    GET    /availability/3004
        ${leave}=    Evaluate    next((e for e in $read['body'] if (e.get('status') or {}).get('id') == 2), $read['body'][0])
    ELSE
        Require Writable Target
        Goto E2E App    ${LANDING_PATH}
        ${person}=    Create Test Person
        ${leave}=    Create Annual Leave For    ${person}
        Goto E2E App    protected/records/personnel/${person}?tab=availability
    END
    ${list}=    Wait For Role Element    list    Availability entries    timeout=30
    IF    ${is_mock}
        Scope Text Should Match    ${list}    On annual leave    timeout=20s
        Click Role Element    button    /^Change On annual leave/    within=${list}
    ELSE
        Click Role Element    button    /^Change /    within=${list}    timeout=20
    END
    ${sheet}=    Wait For Role Element    dialog    Change availability    exact=${True}
    Settle Animations

    # Someone else saves the entry while the sheet is open (no expectedVersion: the last save wins for them).
    ${theirs}=    Evaluate    {'startDate': $leave['startDate'], 'endDate': $leave['endDate'], 'status': {'id': $leave['status']['id']}, 'profile': {'id': int($person)}, 'notes': 'Back a day early'}
    ${status}=    Save As The Other Person    ${OTHER_LOGIN}    PUT    /availability/${leave}[id]    ${theirs}
    Should Be Equal As Integers    ${status}[status]    200    The other person's save was refused: ${status}[body]

    ${notes}=    Wait For Role Element    textbox    Notes    within=${sheet}
    Fill Role Element    textbox    Notes    Extended by the CO    within=${sheet}
    Click Role Element    button    Save changes    within=${sheet}
    ${notice}=    Alert Containing    ${sheet}    Your entries are still here until you reload.
    Element Text Should Match Here    ${notice}    saved this availability entry( at [^,]+)?, after you opened it\\. Nothing was saved\\.
    Field Value Should Be    ${notes}    Extended by the CO

    Click Role Element    button    Reload    within=${notice}
    Element Should Go Away    ${notice}
    ${latest}=    Wait Until Keyword Succeeds    15s    250ms    Get WebElement    css:[role=dialog] [data-testid="availability-latest"]
    Element Text Should Have    ${latest}    Notes: Back a day early
    ${notes}=    Wait For Role Element    textbox    Notes    within=${sheet}
    Field Value Should Be    ${notes}    Extended by the CO
    Click Role Element    button    Save changes    within=${sheet}
    Element Should Go Away    ${sheet}
    ${list}=    Wait For Role Element    list    Availability entries
    Scope Text Should Match    ${list}    Extended by the CO

Create Test Person
    [Documentation]    Local: a person of the test's own in demo.all's unit (a copy of a seeded Marine's rank, type and
    ...                unit), deleted in the teardown. Returns the id.
    ${src}=    Api Call    GET    /personnel/${LOCAL_MARINE_ID}
    Should Be Equal As Integers    ${src}[status]    200    The seeded Marine ${LOCAL_MARINE_ID} to copy: ${src}[body]
    ${body}=    Evaluate    (lambda b: {k: b.get(k) for k in ('personnelType', 'rank', 'owningUnit', 'attachedUnit', 'gender', 'billet', 'licenseStatus', 'licenseIssue', 'licenseIssuingAuthority', 'validDriverLicense', 'dateOfBirth', 'licenseNumber', 'licenseExpire')})($src['body'])
    ${tag}=    Short Tag
    ${edipi}=    Evaluate    str(random.randint(10**9, 10**10 - 1))    modules=random
    Set To Dictionary    ${body}    firstName=Stale    lastName=Leave${tag}    edipi=${edipi}
    ${made}=    Api Call    POST    /personnel?confirmDuplicate=true    ${body}
    Should Be True    200 <= ${made}[status] < 300    Adding a person was refused (${made}[status]): ${made}[body]
    ${id}=    Set Variable    ${made}[body][id]
    Note Cleanup Call    DELETE    /personnel/${id}?reason=${CLEANUP_REASON}
    RETURN    ${id}

Create Annual Leave For
    [Documentation]    Local: an annual leave (the status whose name says so, else id 2 as on the mock) of ${person}, 10 to
    ...                14 days ahead, removed in the teardown (before the person). Returns the entry as the list reads it.
    [Arguments]    ${person}
    ${statuses}=    Api Call    GET    /availability/statuses
    ${status}=    Evaluate    next((s['id'] for s in ($statuses['body'] if isinstance($statuses['body'], list) else []) if re.search('annual leave', str(s.get('description') or s.get('name') or ''), re.I)), 2)    modules=re
    ${from}=    Zulu In Days    10
    ${to}=    Zulu In Days    14
    ${body}=    Evaluate    {'startDate': $from, 'endDate': $to, 'status': {'id': int($status)}, 'profile': {'id': int($person)}, 'notes': ''}
    ${made}=    Api Call    POST    /availability    ${body}
    Should Be True    200 <= ${made}[status] < 300    Adding the annual leave was refused (${made}[status]): ${made}[body]
    Note Cleanup Call    DELETE    /availability/${made}[body][id]
    ${read}=    Api Call    GET    /availability/${person}
    ${entry}=    Evaluate    next(e for m, rows in [($made, $read['body'])] for e in rows if e['id'] == m['body']['id'])
    RETURN    ${entry}

# ==============================================================================
# dispatch-stale-edit
# ==============================================================================
Trip Out Remarks Are
    [Arguments]    ${expected}
    ${form}=    Wait For Role Element    form    Correct the trip    timeout=2
    ${box}=    Wait For Role Element    textbox    Out remarks    within=${form}    timeout=2
    Field Value Is    ${box}    ${expected}

Check Stale Trip Correction
    Require Mock Or Local    Two dispatchers save one Master Log trip; the live site is read-only.
    ${is_mock}=    Is Mock Mode
    Open Edits Page
    Goto E2E App    protected/dispatch
    # A trip that is back in (Correct the trip): lane 3.
    ${lane}=    Api Call    GET    /master-logs?page=0&size=100&dispatch=3
    ${id}=    Evaluate    int(((($lane['body'] or {}).get('results') or [{}])[0] or {}).get('id') or 0)
    IF    not ${is_mock}
        Skip If    ${id} == 0    demo.all's unit has no Master Log trip back in (lane 3) on this site to correct.
        Require Writable Target
        ${before}=    Api Call    GET    /master-logs/${id}
        ${remarks}=    Evaluate    $before['body'].get('outRemarks') or ''
        Note Cleanup Call    PUT    /master-logs/${id}/trip    ${{ {'outRemarks': $remarks} }}
        ${version}=    Evaluate    int($before['body'].get('version') or 0)
    ELSE
        Should Be True    ${id} > 0    The mock lists no trip back in.
        ${version}=    Set Variable    1
    END
    Goto E2E App    protected/dispatch/${id}
    ${form}=    Wait For Role Element    form    Correct the trip    timeout=30
    Fill Role Element    textbox    Out remarks    Mine: gate 3    within=${form}

    # Another dispatcher saves the trip meanwhile (their remarks).
    ${status}=    Save As The Other Person    ${OTHER_DISPATCH_LOGIN}    PUT    /master-logs/${id}/trip    ${{ {'outRemarks': 'Theirs: gate 1'} }}
    Should Be Equal As Integers    ${status}[status]    200    The other dispatcher's save was refused: ${status}[body]

    Click Role Element    button    Save trip    within=${form}
    ${notice}=    Alert Containing    ${form}    Nothing was saved.
    Element Text Should Match Here    ${notice}    saved this Master Log trip( \\([^)]*\\))?( at [^,]+)?, after you opened it\\. Nothing was saved\\.
    Element Text Should Have    ${notice}    Your entries are still here until you reload.
    # The form draws itself again as the refusal comes in: find the box anew on each look.
    Wait Until Keyword Succeeds    15s    250ms    Trip Out Remarks Are    Mine: gate 3
    Dismiss Sonner Notifications
    Settle Animations
    Run Accessibility Audit    include_selector=form[aria-labelledby="trip-form-title"]
    Page Should Not Scroll Sideways

    # Reload: their save in the form, the notice gone; the change made again saves on their version.
    Click Role Element    button    Reload    within=${notice}
    ${fresh}=    Wait For Role Element    form    Correct the trip
    Wait Until Keyword Succeeds    15s    250ms    Trip Out Remarks Are    Theirs: gate 1
    Wait Until Keyword Succeeds    10s    250ms    No Alert Containing    form[aria-labelledby="trip-form-title"]    Nothing was saved.
    # The form is drawn again with their save: take it anew.
    ${fresh}=    Wait For Role Element    form    Correct the trip
    Fill Role Element    textbox    Out remarks    Mine: gate 3    within=${fresh}
    Click Role Element    button    Save trip    within=${fresh}
    ${no_changes}=    Wait For Role Element    button    No changes to save    within=${fresh}    timeout=20
    Element Should Be Disabled    ${no_changes}
    ${saved}=    Api Call    GET    /master-logs/${id}
    Should Be Equal    ${saved}[body][outRemarks]    Mine: gate 3
    IF    ${is_mock}
        Should Be Equal As Integers    ${saved}[body][version]    3
    ELSE
        # Local: one trip save moves the version by 2 (13 -> 15 for their PUT /trip, 15 -> 17 for the page's), so the check
        # is that the page's save went on top of theirs, not an exact count.
        Should Be True    int(${saved}[body][version]) > int(${status}[body][version]) > ${version}
        ...    Versions: opened ${version}, their save ${status}[body][version], the page's save ${saved}[body][version].
    END

# ==============================================================================
# load-stale-edit
# ==============================================================================
Check Stale Load Change
    Require Mock Or Local    Two planners save one load; the live site is read-only.
    ${is_mock}=    Is Mock Mode
    Open Edits Page
    IF    ${is_mock}
        ${mission}=    Set Variable    7004
        ${load}=    Set Variable    70041
    ELSE
        Require Writable Target
        Goto E2E App    ${LANDING_PATH}
        ${mission}=    Create Mission Of Our Own
        ${made}=    Api Call    POST    /missions/${mission}/loads    ${{ {'organizationId': int($LOCAL_MY_UNIT_ID), 'missionId': int($mission)} }}
        Should Be True    200 <= ${made}[status] < 300    Adding a load to mission ${mission} was refused (${made}[status]): ${made}[body]
        ${load}=    Set Variable    ${made}[body][id]
    END
    Goto E2E App    protected/missions/${mission}
    Click Role Element    button    /^Change load /    within=main    timeout=30
    ${dialog}=    Wait For Role Element    dialog    /^Change load /
    Settle Animations

    # Someone else saves the load while the dialog is open (no expectedVersion: last save wins for them).
    ${status}=    Save As The Other Person    ${OTHER_LOGIN}    PUT    /missions/${mission}/loads/${load}    ${{ {'reportTo': 'North gate', 'dispatchStatusDate': None} }}
    Should Be Equal As Integers    ${status}[status]    200    The other planner's save was refused: ${status}[body]

    ${notes}=    Wait For Role Element    textbox    /^Notes for the crew/    within=${dialog}
    Fill Role Element    textbox    /^Notes for the crew/    Fuel at the ASP first.    within=${dialog}
    Click Role Element    button    Save    exact=${True}    within=${dialog}
    ${notice}=    Alert Containing    ${dialog}    Your entries are still here until you reload.
    Element Text Should Match Here    ${notice}    saved this load( at [^,]+)?, after you opened it\\. Nothing was saved\\.
    Field Value Should Be    ${notes}    Fuel at the ASP first.
    Element Should Be Visible    ${dialog}

    Click Role Element    button    Reload    within=${notice}
    Element Should Go Away    ${notice}
    ${report}=    Wait For Role Element    textbox    /^Driver reports to/    within=${dialog}
    Field Value Should Be    ${report}    North gate
    Fill Role Element    textbox    /^Notes for the crew/    Fuel at the ASP first.    within=${dialog}
    Click Role Element    button    Save    exact=${True}    within=${dialog}
    Element Should Go Away    ${dialog}

Create Mission Of Our Own
    [Documentation]    Local: a TMR of the test's own (demo.all's platoon asks, demo.all's company supports, acknowledged) and
    ...                a New mission for it; both removed in the teardown. Returns the mission's id.
    ${platoon}=    Set Variable    {"id": ${LOCAL_MY_PLATOON_ID}}
    ${tmr}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${platoon}    originatingUnit=${platoon}
    ...    createdByUnit=${platoon}    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}
    Take Request Steps    ${tmr}    SUBMIT    ACKNOWLEDGE
    ${mission}=    Create Local Mission For TMR    ${tmr}
    Set Test Variable    ${MISSION_TMR}    ${tmr}
    RETURN    ${mission}

# ==============================================================================
# watchlog-medevac-stale-edit
# ==============================================================================
Check Stale Medevac Edit
    Require Mock Or Local    Two people save one MEDEVAC 9-line; the live site is read-only.
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Require Writable Target
    Open Edits Page
    # The mock's state lives in the page: log the 9-line here, then Refresh (a reload would reset it).
    Goto E2E App    protected/watchlog/view
    ${unit}=    My Unit Id
    IF    ${is_mock}
        ${grid}=    Set Variable    11S MS 40000 50000
    ELSE
        ${n}=    Evaluate    random.randint(10000, 99999)    modules=random
        ${grid}=    Set Variable    11S MS ${n} 50000
    END
    ${nine}=    Evaluate    {'line1Location': $grid, 'line2Callsign': 'Dustoff 6', 'line3Urgent': 1, 'line3Priority': 0, 'line3Routine': 0, 'line4Speqt': '', 'line5Litter': 1, 'line5Ambulatory': 0, 'line6Security': False, 'line6Comment': '', 'line7Marking': '', 'line8USMilitary': 1, 'line8USCivilian': 0, 'line8NonUSMilitary': 0, 'line8NonUSCivilian': 0, 'line8Epw': 0, 'line9Nuc': False, 'line9Bio': False, 'line9Chem': False}
    ${logged}=    Api Call    POST    /units/${unit}/watchlogs/medevac    ${nine}
    Should Be True    200 <= ${logged}[status] < 300    Logging the MEDEVAC 9-line was refused (${logged}[status]): ${logged}[body]
    ${m}=    Set Variable    ${logged}[body]
    IF    not ${is_mock}
        Note Cleanup Call    DELETE    /units/${unit}/watchlogs/${m}[watchLogId]?reason=${CLEANUP_REASON}
    ELSE
        Should Be Equal As Integers    ${m}[version]    1
    END
    Click Role Element    button    Refresh    exact=${True}
    Click Role Element    button    Edit MEDEVAC: ${grid}    timeout=20
    ${sheet}=    Wait For Role Element    dialog    Edit the MEDEVAC request    exact=${True}
    ${form}=    Wait For Role Element    form    Save    exact=${True}    within=${sheet}
    Fill Role Element    textbox    /Line 7/    VS-17 panel    within=${form}

    # Someone else saves the 9-line meanwhile (their callsign), on the version they loaded.
    IF    ${is_mock}
        ${theirs}=    Evaluate    {'line2Callsign': 'Dustoff 9', 'expectedVersion': 1}
    ELSE
        ${theirs}=    Evaluate    {**$nine, 'line2Callsign': 'Dustoff 9', 'expectedVersion': $m['version']}
    END
    ${status}=    Save As The Other Person    ${OTHER_LOGIN}    PUT    /units/${unit}/watchlogs/${m}[watchLogId]/medevac/${m}[id]    ${theirs}
    Should Be Equal As Integers    ${status}[status]    200    The other person's save was refused: ${status}[body]

    Click Role Element    button    Save    exact=${True}    within=${form}
    ${notice}=    Alert Containing    ${form}    Nothing was saved.
    Element Text Should Match Here    ${notice}    saved this MEDEVAC 9-line( at [^,]+)?, after you opened it\\. Nothing was saved\\.
    Element Text Should Have    ${notice}    Your entries are still here until you reload.
    ${line7}=    Wait For Role Element    textbox    /Line 7/    within=${form}
    Field Value Should Be    ${line7}    VS-17 panel
    ${line2}=    Wait For Role Element    textbox    /Line 2/    within=${form}
    Field Value Should Be    ${line2}    Dustoff 6
    Dismiss Sonner Notifications
    Settle Animations
    Run Accessibility Audit    include_selector=[role="dialog"]
    Page Should Not Scroll Sideways

    # Reload: their save in the form, the notice gone; the change made again saves on their version.
    Click Role Element    button    Reload    within=${notice}
    ${line2}=    Wait For Role Element    textbox    /Line 2/    within=${sheet}
    Field Value Should Be    ${line2}    Dustoff 9
    Wait Until Keyword Succeeds    10s    250ms    No Alert Containing    ${sheet}    Nothing was saved.
    Fill Role Element    textbox    /Line 7/    VS-17 panel    within=${sheet}
    Click Role Element    button    Save    exact=${True}    within=${sheet}
    Element Should Go Away    ${sheet}
    ${saved}=    Api Call    GET    /units/${unit}/watchlogs/${m}[watchLogId]/medevac
    Should Be Equal    ${saved}[body][line2Callsign]    Dustoff 9
    Should Be Equal    ${saved}[body][line7Marking]    VS-17 panel
    Should Be Equal As Integers    ${saved}[body][version]    ${{ int($m['version']) + 2 }}

# ==============================================================================
# watchlog-stale-edit
# ==============================================================================
Check Stale Watch Log Edit
    Require Mock Or Local    Two people save one watch log entry; the live site is read-only.
    ${is_mock}=    Is Mock Mode
    Open Edits Page
    IF    ${is_mock}
        Goto E2E App    protected/watchlog/view
        ${unit}=    My Unit Id
        ${id}=    Set Variable    6007
        ${subject}=    Set Variable    Shift change
        ${exact}=    Set Variable    ${False}
        ${mine}=    Set Variable    Shift change complete
    ELSE
        Require Writable Target
        Goto E2E App    ${LANDING_PATH}
        ${unit}=    My Unit Id
        ${tag}=    Short Tag
        ${subject}=    Set Variable    Shift change ${tag}
        ${exact}=    Set Variable    ${True}
        ${mine}=    Set Variable    Shift change complete ${tag}
        ${made}=    Api Call    POST    /units/${unit}/watchlogs    ${{ {'priorityType': 3, 'subject': $subject, 'comments': 'Relieved the watch.'} }}
        Should Be True    200 <= ${made}[status] < 300    Logging the watch log entry was refused (${made}[status]): ${made}[body]
        ${id}=    Set Variable    ${made}[body][id]
        Note Cleanup Call    DELETE    /units/${unit}/watchlogs/${id}?reason=${CLEANUP_REASON}
        Goto E2E App    protected/watchlog/view
    END
    Click Role Element    button    Edit ${subject}    exact=${exact}    timeout=30
    ${form}=    Wait For Role Element    form    Save    exact=${True}

    # Someone else saves a new subject and details while the form is open (a save with no `expected`: last write wins).
    ${theirs}=    Evaluate    {'priorityType': 3, 'subject': $subject.replace('Shift change', 'Shift change 1900', 1), 'comments': 'Turned over to Sgt Bennett.'}
    ${status}=    Save As The Other Person    ${OTHER_LOGIN}    PUT    /units/${unit}/watchlogs/${id}    ${theirs}
    Should Be Equal As Integers    ${status}[status]    200    The other person's save was refused: ${status}[body]

    Fill Role Element    textbox    /Subject/    ${mine}    within=${form}
    Click Role Element    button    Save    exact=${True}    within=${form}

    # As the LOGSTAT edit (lock-s1): who saved, the typing kept until Reload.
    Scope Text Should Match    ${form}    changed (the )?subject on this watch log entry.*Your entries are still here until you reload\\.    timeout=20s
    Verify Role Element Visible    button    Reload    within=${form}
    ${panel}=    Wait For Role Element    alert    Changed since you opened it    within=${form}
    Element Text Should Have    ${panel}    Subject
    ${box}=    Wait For Role Element    textbox    /Subject/    within=${form}
    Field Value Should Be    ${box}    ${mine}
    ${what}=    Wait For Role Element    textbox    /What happened/    within=${form}
    Field Value Should Be    ${what}    Turned over to Sgt Bennett.

    Click Role Element    button    Keep all mine    within=${panel}
    Element Should Go Away    ${panel}
    Click Role Element    button    Save    exact=${True}    within=${form}
    Element Should Go Away    ${form}
    ${card}=    Wait For Role Element    article    ${mine}    exact=${True}    timeout=20
    Element Text Should Have    ${card}    Turned over to Sgt Bennett.

# ==============================================================================
# blanket-gtr
# ==============================================================================
Check Blanket GTR
    [Arguments]    ${width}    ${height}
    Require Mock Or Local    Attaches a TMR to a GTR and dispatches; the live site is read-only.
    ${is_mock}=    Is Mock Mode
    Open Edits Page    ${width}    ${height}
    IF    ${is_mock}
        ${gtr}=    Set Variable    7006
        ${tmr}=    Set Variable    6004
        ${remove}=    Set Variable    /^Remove T/
    ELSE
        Require Writable Target
        Goto E2E App    ${LANDING_PATH}
        # A GTR of the test's own (the seed GTR's units: demo.all's unit supports it), made a blanket GTR whose window
        # opens in two days, while it is a draft (the window is part of what the MMCC approves).
        ${gtr}=    Create Local Request    ${LOCAL_GTR_TEMPLATE_ID}
        ${start}=    Zulu In Days    2    6
        ${end}=    Zulu In Days    9    18
        ${set}=    Api Call    PUT    /transportation-requests/${gtr}/blanket    ${{ {'blanket': True, 'windowStart': $start, 'windowEnd': $end} }}
        Should Be True    200 <= ${set}[status] < 300    Making GTR ${gtr} a blanket GTR was refused (${set}[status]): ${set}[body]
        ${mine}=    Set Variable    {"id": ${LOCAL_MY_UNIT_ID}}
        ${tmr}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${mine}    originatingUnit=${mine}
        ...    createdByUnit=${mine}    supportingUnit={"id": ${LOCAL_OTHER_UNIT_ID}}
        ${number}=    Request Field    ${tmr}    requestNumber
        ${remove}=    Set Variable    Remove ${number}
    END
    Goto E2E App    protected/requests/${gtr}?tab=route
    ${blanket}=    Wait For Role Element    region    Blanket window    timeout=30
    IF    ${is_mock}
        Scope Text Should Match    ${blanket}    ^Opens in \\d+ days?\\.$
    ELSE
        # Not approved yet on local (see the suite's notes): the same line says dispatch waits for the MMCC.
        Scope Text Should Match    ${blanket}    ^Dispatch waits until the MMCC approves this GTR\\.$
    END
    Scope Text Should Match    ${blanket}    ^None yet\\. Attach or take off TMRs

    Goto E2E App    protected/requests/${gtr}?tab=related
    ${links}=    Wait For Role Element    region    Linked requests    timeout=30
    Click Role Element    button    Attach a TMR    within=${links}
    ${pick}=    Wait For Role Element    alertdialog
    # Not exact, as getByLabel's default: the label also carries the required mark (an aria-hidden "*").
    ${select}=    Labelled Control    ${pick}    TMR
    Wait Until Keyword Succeeds    20s    250ms    Select From List By Value    ${select}    ${tmr}
    Click Role Element    button    Link    exact=${True}    within=${pick}
    Element Should Go Away    ${pick}
    Verify Role Element Visible    button    ${remove}    within=${links}    timeout=20

    IF    not ${is_mock}
        Log    Local: GTR ${gtr} is not approved, so dispatching under it is not tried (mock only).
        RETURN
    END
    # The sheet opens over the page at once (as dispatch-graduate.spec.ts), so no wait for the app shell here.
    ${url}=    Build App URL    protected/dispatch?mission=M-1006
    Go To    ${url}
    ${sheet}=    Wait For Role Element    dialog    Dispatch a mission    exact=${True}    timeout=30
    Verify Role Element Visible    group    Loads to send out    within=${sheet}    timeout=20
    Click Role Element    button    /^Dispatch (\\d+ )?out$/    within=${sheet}
    Scope Text Should Match    body    Nothing was dispatched\\..*is under blanket GTR .* which allows dispatch only from    timeout=20s

# ==============================================================================
# gtr-chain
# ==============================================================================
Take GTR Step
    [Documentation]    The step's button in the Next card, or, when it is not one of the bar's buttons, in the request's
    ...                actions menu; then its dialog (with ${comment} in its first box) confirmed.
    [Arguments]    ${step}    ${confirm}    ${comment}=${NONE}
    Verify Role Element Visible    region    Workflow    timeout=30
    ${n}=    Count Role Elements    button    ${step}
    IF    ${n} > 0
        Click Role Element    button    ${step}
    ELSE
        Click Role Element    button    /^More actions for /
        Click Role Element    menuitem    ${step}
    END
    ${dialog}=    Last Open Dialog
    IF    $comment is not None
        Fill Role Element    textbox    ${NONE}    ${comment}    within=${dialog}
    END
    Click Role Element    button    ${confirm}    within=${dialog}
    Element Should Go Away    ${dialog}

Bring Request Through Statuses
    [Documentation]    Local: takes request ${id}'s offered workflow steps (GET .../actions), one per status in @{statuses},
    ...                each the offered step to that status, saved as the app saves a step. Skips (LOCAL STACK GAP) with
    ...                what is offered when this login is not offered the next one.
    [Arguments]    ${id}    @{statuses}
    FOR    ${to}    IN    @{statuses}
        ${offered}=    Api Call    GET    /transportation-requests/${id}/actions
        Should Be Equal As Integers    ${offered}[status]    200    Request ${id}'s steps: ${offered}[body]
        ${step}=    Evaluate    next((a for acts, t in [($offered['body'] or [], int($to))] for a in acts if a.get('toStatusId') == t and a.get('enabled') is not False), None)
        IF    $step is None
            ${names}=    Evaluate    [(a.get('label') or a.get('action'), a.get('toStatusId')) for a in ($offered['body'] or [])]
            Skip    LOCAL STACK GAP: request ${id} cannot be moved on to status ${to} by this login here; it is offered ${names}.
        END
        ${now}=    Api Call    GET    /transportation-requests/${id}
        ${body}=    Evaluate    {**$now['body'], 'status': {'id': $step['toStatusId'], 'name': $step['toStatusName']}, 'reason': 'E2E test step'}
        ${saved}=    Api Call    PUT    /transportation-requests/${id}    ${body}
        Should Be True    200 <= ${saved}[status] < 300    ${step}[action] of request ${id} was refused (${saved}[status]): ${saved}[body]
    END

Check GTR Chain
    [Arguments]    ${width}    ${height}
    Require Mock Or Local    Takes GTR steps and publishes a GTO; the live site is read-only.
    ${is_mock}=    Is Mock Mode
    Open Edits Page    ${width}    ${height}
    IF    ${is_mock}
        ${up}=    Set Variable    7005
        ${approve}=    Set Variable    7004
    ELSE
        Require Writable Target
        Goto E2E App    ${LANDING_PATH}
        # Submitted to demo.all's unit (the seed GTR's supporting unit), as GTR 7005 to the mock user's.
        ${up}=    Create Local Request    ${LOCAL_GTR_TEMPLATE_ID}
        Take Request Steps    ${up}    SUBMIT    SUBMIT_TO_HIGHER
        # Ready for approval, as GTR 7004.
        ${approve}=    Create Local Request    ${LOCAL_GTR_TEMPLATE_ID}
        # The server takes only offered steps (Draft straight to MMCC Review is refused): Send to Supervisor, Submit to
        # Higher, Acknowledge, Begin Review (the ADLOG GTR workflow). In Review, demo.all's unit is offered Approve,
        # Reject and Cancel but not Submit to MMCC (local has no MMCC path for it), so it approves it from In Review,
        # where the mock's GTR 7004 is approved from MMCC Review.
        Bring Request Through Statuses    ${approve}    32    30    31    35
    END
    Goto E2E App    protected/requests/${up}?tab=steps
    Take GTR Step    /^Reviewed and Acknowledged$/    /^Reviewed and Acknowledged$/    Route and loads checked
    IF    ${is_mock}
        Scope Text Should Match    main    Reviewed and Acknowledged by 1st Distribution Support Battalion
        # Now with the next higher UMCC, which acknowledges it next.
        Scope Text Should Match    main    Supported by Combat Logistics Regiment 1
    ELSE
        # The local site's own units: demo.all's, then the one above it.
        Scope Text Should Match    main    Reviewed and Acknowledged by \\S
        Scope Text Should Match    main    Supported by \\S
    END

    Goto E2E App    protected/requests/${approve}?tab=steps
    Take GTR Step    /^Approve$/    /^Approve$/
    # Approved, it is back with the requesting unit (6 Dec 2026): nothing waits on the MMCC, and the GTO step is optional.
    Wait Until Keyword Succeeds    10s    250ms    Page Should Not Contain    MMCC puts it in a GTO
    IF    not ${is_mock}
        # Publish in a GTO is the MMCC's step (server GtrChain: FSSE in the MMCC unit of the requesting unit, I MEF for
        # the seed GTR's unit); demo.all is not on the MMCC side on local, so demo.mmcc (FSSE, I MEF MMCC) publishes it.
        ${offered}=    Api Call    GET    /transportation-requests/${approve}/actions
        ${publish}=    Evaluate    any(a.get('action') == 'PUBLISH_GTO' for a in ($offered['body'] or []))
        IF    not ${publish}
            Note Login Switched For Cleanup
            Close E2E Browser
            Open E2E Desktop Browser    local_user=demo.mmcc
            Goto E2E App    protected/requests/${approve}?tab=steps
            ${offered}=    Api Call    GET    /transportation-requests/${approve}/actions
            ${publish}=    Evaluate    any(a.get('action') == 'PUBLISH_GTO' for a in ($offered['body'] or []))
        END
        ${names}=    Evaluate    [a.get('label') or a.get('action') for a in ($offered['body'] or [])]
        Skip If    not ${publish}    LOCAL STACK GAP: Approved GTR ${approve} is not offered Publish in a GTO to demo.all or demo.mmcc (the MMCC's step: FSSE in the MMCC unit, I MEF here); offered to demo.mmcc: ${names}. Approve from the page was checked.
    END
    # The dialog asks which GTO: a new one (the default) or one already published.
    Take GTR Step    /^Publish in a GTO$/    /^Publish$/
    Scope Text Should Match    main    In a published GTO
    # It stays a GTR.
    Css Text Should Match    [data-slot="request-facts"]    ^GTR

    # The new GTO is its own record, linked from the GTR's Related tab, and lists the GTR.
    Goto E2E App    protected/requests/${approve}?tab=related
    ${links}=    Wait For Role Element    region    Linked requests    timeout=30
    Verify Role Element Visible    heading    In GTO    within=${links}
    Role Count Should Be    button    /^Remove O/    0    ${links}
    ${gto}=    Wait For Role Element    link    /^${GTO_NUMBER_RE}$/    within=${links}
    Click Element    ${gto}
    Wait For Url Pattern    /protected/requests/\\d+
    # Remembered from its own page's address (the link may belong to an earlier login's browser).
    IF    not ${is_mock}    Remember Created Record    request
    Css Text Should Match    [data-slot="request-facts"]    ^GTO
    ${loc}=    Get Location
    ${gto_id}=    Evaluate    re.search(r'/requests/(\\d+)', $loc).group(1)    modules=re
    Goto E2E App    protected/requests/${gto_id}?tab=related
    ${links}=    Wait For Role Element    region    Linked requests    timeout=30
    Verify Role Element Visible    heading    GTRs in this GTO    within=${links}

# ==============================================================================
# gtrs-section
# ==============================================================================
Check GTO Type
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Edits Page    ${width}    ${height}
    Goto E2E App    protected/requests
    Skip If Live Page Denied    Requests
    IF    int($width) < 768
        # A phone shows the type bar as a Type list.
        ${type}=    Wait For Role Element    combobox    Type    within=main    timeout=30
        Select From List By Label    ${type}    GTO
    ELSE
        Click Role Element    radio    GTO    exact=${True}    within=main    timeout=30
    END
    Wait For Url Pattern    type=GTO
    IF    ${is_mock}
        # The GTO's number is O<yymmdd>-0001 (the mock publishes it a day back).
        Verify Role Element Visible    link    /^O\\d{6}-0001$/    timeout=20
    ELSE
        Sleep    2s
        ${listed}=    Count Role Elements    link    /^${GTO_NUMBER_RE}$/    within=main
        # Not a GTO number: the local seed's GTO-D-000001 also fits REQUEST_NUMBER_RE's older XXX-D-000000 form.
        ${others}=    Count Role Elements    link    /^(?!${GTO_NUMBER_RE}$)(?:${REQUEST_NUMBER_RE}|${GTR_NUMBER_RE})$/    within=main
        Should Be Equal As Integers    ${others}    0    The GTO list shows ${others} TMR or GTR numbers.
        IF    ${listed} == 0    Log    This site lists no GTO (none published yet): only the type bar was checked.
    END

# ==============================================================================
# decline-from-row-menu
# ==============================================================================
Long Press
    [Documentation]    As a finger does it: a touch pointer held down past the menu's delay (700 ms), then lifted.
    [Arguments]    ${element}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${element}
    Execute Javascript
    ...    const el = arguments[0]; const r = el.getBoundingClientRect();
    ...    const x = r.x + Math.min(12, r.width / 2), y = r.y + r.height / 2;
    ...    window.__e2eLongPress = {el, x, y};
    ...    el.dispatchEvent(new PointerEvent('pointerdown', {bubbles: true, cancelable: true, composed: true, pointerType: 'touch', pointerId: 11, isPrimary: true, button: 0, buttons: 1, clientX: x, clientY: y}));
    ...    ARGUMENTS    ${element}
    Sleep    0.9s
    Execute Javascript
    ...    const {el, x, y} = window.__e2eLongPress;
    ...    el.dispatchEvent(new PointerEvent('pointerup', {bubbles: true, cancelable: true, composed: true, pointerType: 'touch', pointerId: 11, isPrimary: true, clientX: x, clientY: y}));

From Row Menu
    [Arguments]    ${number_re}    ${item}    ${touch}
    ${number}=    Wait For Role Element    link    /^${number_re}$/    within=main    timeout=30
    IF    ${touch}
        Long Press    ${number}
    ELSE
        Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${number}
        Open Context Menu    ${number}
    END
    ${menu}=    Wait For Role Element    menu
    ${found}=    Run Keyword And Return Status    Wait For Role Element    menuitem    ${item}    within=${menu}
    IF    not ${found}
        ${items}=    Execute Javascript
        ...    return [...arguments[0].querySelectorAll('[role="menuitem"]')].map((m) => (m.textContent || '').replace(/\\s+/g, ' ').trim() + (m.getAttribute('aria-disabled') === 'true' ? ' (off)' : ''));
        ...    ARGUMENTS    ${menu}
        # The row menu lists at most 10 items (ROW_MENU_MAX in the UI's rowMenu.ts); steps past that fold into "N more
        # steps on the request page". The local server offers this TMR more steps than the mock does, so the step can
        # be folded away there: the row menu then has no such item to test.
        ${folded}=    Evaluate    any(re.search(r'more steps on the request page$', i) for i in $items)    modules=re
        ${is_mock}=    Is Mock Mode
        Skip If    ${folded} and not ${is_mock}    LOCAL STACK GAP: the local server offers this TMR more steps than the row menu holds (10 items), so ${item} is folded into "more steps on the request page"; the menu offers: ${items}
        Fail    The row menu offers no ${item}; it offers: ${items}
    END
    ${entry}=    Wait For Role Element    menuitem    ${item}    within=${menu}    timeout=1
    ${off}=    Get Element Attribute    ${entry}    aria-disabled
    Should Not Be Equal    ${off}    true    ${item} is offered but turned off.
    Click Element    ${entry}
    Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    menu    ${NONE}    0    body

Check Decline From Row Menu
    [Arguments]    ${width}    ${height}
    Require Mock Or Local    Acknowledges and declines a TMR; the live site is read-only.
    ${is_mock}=    Is Mock Mode
    ${touch}=    Evaluate    int($width) < 768
    Open Edits Page    ${width}    ${height}
    IF    ${is_mock}
        ${number_re}=    Set Variable    T\\d{6}-0005
        ${list}=    Set Variable    protected/requests?type=TMR&bin=all
    ELSE
        Require Writable Target
        Goto E2E App    ${LANDING_PATH}
        # Submitted and supported by demo.all's unit, as TMR 6005 by the mock user's battalion.
        ${id}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    30    Submitted    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}
        ${number}=    Request Field    ${id}    requestNumber
        ${number_re}=    Regex Escape    ${number}
        ${list}=    Set Variable    protected/requests?type=TMR&bin=all&q=${number}
    END
    Goto E2E App    ${list}

    From Row Menu    ${number_re}    /^Acknowledge/    ${touch}
    ${ack}=    Wait For Role Element    alertdialog    /^Acknowledge .*${number_re}\\?$/
    Fill Role Element    textbox    ${NONE}    Received, planning now    within=${ack}
    Click Role Element    button    /^Acknowledge/    within=${ack}
    Element Should Go Away    ${ack}
    # The page takes clicks again once the dialog is gone.
    Body Takes Clicks Again

    From Row Menu    ${number_re}    /^Reviewed for Approval/    ${touch}
    ${review}=    Wait For Role Element    alertdialog    /${number_re}\\?$/
    Click Role Element    button    /^Reviewed for Approval/    within=${review}
    Element Should Go Away    ${review}
    Body Takes Clicks Again

    From Row Menu    ${number_re}    /^Decline/    ${touch}
    ${decline}=    Wait For Role Element    alertdialog    /^Decline .*${number_re}\\?$/
    ${confirm}=    Wait For Role Element    button    Decline    exact=${True}    within=${decline}
    Element Should Be Disabled    ${confirm}
    ${why}=    Wait For Role Element    combobox    /^Why are you declining it\\?/    within=${decline}
    ${detail}=    Wait For Role Element    textbox    /^More detail/    within=${decline}
    # A real click (or tap) on each: the closed menu's hold on the page must not stay on the dialog.
    Click Element    ${why}
    Click Role Element    option    /^No vehicles available/
    Click Element    ${detail}
    Press Keys    None    No trucks that day
    Field Value Should Be    ${detail}    No trucks that day
    Wait Until Element Is Enabled    ${confirm}    timeout=10s
    Click Element    ${confirm}
    Element Should Go Away    ${decline}
    Scope Text Should Match    body    ${number_re} is now Declined\\.    timeout=20s
    Body Takes Clicks Again

# ==============================================================================
# request-subject
# ==============================================================================
Check Palette Finds Subject
    [Arguments]    ${width}    ${height}
    Require Mock Mode    The server has no request subject yet: nothing on local or live to find by it.
    Open Edits Page    ${width}    ${height}
    Goto E2E App    ${LANDING_PATH}
    IF    int($width) < 768
        Open Command Palette With Button
    ELSE
        Open Command Palette With Shortcut
    END
    ${dialog}=    Wait For Role Element    dialog    Search
    Fill Role Element    combobox    ${NONE}    ${SUBJECT}    within=${dialog}
    ${requests}=    Wait For Role Element    group    Requests    within=${dialog}
    ${hit}=    Wait For Role Element    option    /^TMR T\\d{6}-0001 · ${SUBJECT}/    within=${requests}    timeout=20
    Click Element    ${hit}
    Element Should Go Away    ${dialog}
    Verify Role Element Visible    heading    /^T\\d{6}-0001$/    level=1    within=main    timeout=20
    Css Text Should Be    main header [data-slot="request-subject"]    ${SUBJECT}

Check List Search Finds Subject
    [Arguments]    ${width}    ${height}
    Require Mock Mode    The server has no request subject yet: nothing on local or live to search by it.
    Open Edits Page    ${width}    ${height}
    Goto E2E App    protected/requests?bin=all
    ${search}=    Wait Until Keyword Succeeds    20s    250ms    Get WebElement    css:main input[type=search], main [role=searchbox]
    ${placeholder}=    Get Element Attribute    ${search}    placeholder
    Should Match Regexp    ${placeholder}    subject
    Input Text    ${search}    resolute hunt
    Press Keys    ${search}    RETURN
    Wait For Url Pattern    [?&]q=resolute(\\+|%20)hunt
    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    link    /^T\\d{6}-\\d{4}$/    1    main
    ${number}=    Wait For Role Element    link    /^T\\d{6}-\\d{4}$/    within=main
    Element Text Should Match    ${number}    -0001$
    Css Count Should Be    main [data-slot="request-subject"]    1
    Css Text Should Be    main [data-slot="request-subject"]    ${SUBJECT}
    ${shown}=    Get WebElement    css:main [data-slot="request-subject"]
    Element Should Be In Viewport    ${shown}    The subject    full=${False}

    # The GTR list (the LSR and GTR mocks answer their own type) finds the GTR by the same words.
    Goto E2E App    protected/requests?bin=all&type=GTR&q=Resolute%20Hunter
    Verify Role Element Visible    link    /^G\\d{6}-0001$/    within=main    timeout=20
    Role Count Should Be    link    /^G\\d{6}-000[2-9]$/    0    main
    Css Text Should Be    main [data-slot="request-subject"]    ${SUBJECT}

Check Wizard Subject
    [Arguments]    ${width}    ${height}
    Open Edits Page    ${width}    ${height}
    Goto E2E App    protected/requests/new?type=TMR
    Skip If Live Page Denied    The new TMR form
    ${box}=    Wait For Role Element    textbox    /^Subject/    timeout=30
    Fill Role Element    textbox    /^Subject/    ${SUBJECT}
    Field Value Should Be    ${box}    ${SUBJECT}

# ==============================================================================
# request-support-parts
# ==============================================================================
Support Part Item
    [Documentation]    The first support part listed in ${section}; returns its name ("Driver part 1").
    [Arguments]    ${section}
    ${part}=    Wait For Role Element    listitem    /^Driver part \\d+$/    within=${section}    timeout=20
    ${name}=    Get Element Attribute    ${part}    aria-label
    RETURN    ${name}

Check Support Part Split And Push Up
    [Arguments]    ${width}    ${height}
    Require Mock Or Local    Splits a part off a TMR and pushes it up; the live site is read-only.
    ${is_mock}=    Is Mock Mode
    Open Edits Page    ${width}    ${height}
    IF    ${is_mock}
        ${id}=    Set Variable    6001
        ${holder}=    Set Variable    ^GDC \\(holds it now\\)$
    ELSE
        Require Writable Target
        Goto E2E App    ${LANDING_PATH}
        # Supported by demo.all's company (it holds it), as TMR 6001 by GDC under the mock user's battalion.
        ${platoon}=    Set Variable    {"id": ${LOCAL_MY_PLATOON_ID}}
        ${id}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${platoon}    originatingUnit=${platoon}
        ...    createdByUnit=${platoon}    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}
        Take Request Steps    ${id}    SUBMIT    ACKNOWLEDGE
        ${holder}=    Set Variable    \\(holds it now\\)$
    END
    Goto E2E App    protected/requests/${id}?tab=units
    ${section}=    Wait For Role Element    region    Who supports what    timeout=30
    Scope Text Should Match    ${section}    the supporting unit\\. The TMR follows the vehicle support

    Click Role Element    button    Split off a part    exact=${True}    within=${section}
    ${split}=    Wait For Role Element    alertdialog
    ${by}=    Labelled Control    ${split}    Supported by
    ${held}=    Select Option Whose Text Matches    ${by}    ${holder}
    ${need}=    Labelled Control    ${split}    What is needed
    Input Text    ${need}    2 drivers licensed for the LVSR
    Click Role Element    button    Split off    exact=${True}    within=${split}
    Element Should Go Away    ${split}

    ${section}=    Wait For Role Element    region    Who supports what
    ${name}=    Support Part Item    ${section}
    IF    ${is_mock}    Should Be Equal    ${name}    Driver part 1
    ${part}=    Wait For Role Element    listitem    ${name}    exact=${True}    within=${section}
    Scope Text Should Match    ${part}    Waiting for the unit
    Click Role Element    button    Push up: ${name}    exact=${True}    within=${part}
    ${push}=    Wait For Role Element    alertdialog
    ${go}=    Wait For Role Element    button    Push up    exact=${True}    within=${push}
    Element Should Be Disabled    ${go}
    ${why}=    Labelled Control    ${push}    Why can your unit not support it
    Input Text    ${why}    No licensed LVSR drivers this week.
    Click Role Element    button    Push up    exact=${True}    within=${push}
    Element Should Go Away    ${push}

    ${section}=    Wait For Role Element    region    Who supports what
    ${part}=    Wait For Role Element    listitem    ${name}    exact=${True}    within=${section}
    IF    ${is_mock}
        Scope Text Should Match    ${part}    ^Pushed up from GDC: No licensed LVSR drivers this week\\.$
        Scope Text Should Match    ${part}    ^1st DSB$
    ELSE
        # The local site's own unit words: pushed up from the unit that held it, to the one above it.
        ${from}=    Evaluate    re.escape(re.sub(r' \\(holds it now\\)$', '', $held))    modules=re
        Scope Text Should Match    ${part}    ^Pushed up from ${from}: No licensed LVSR drivers this week\\.$
    END

# ==============================================================================
# mission-awaiting-delete
# ==============================================================================
Ready Mission Loads
    [Documentation]    Local: what the mission's Finalize Loads asks for (MISSION_NOT_READY): one load of demo.all's unit with
    ...                a truck (a seeded Prime Mover of the unit that is free: GLDMT000041 to 45, then 001 to 005), a driver
    ...                (by name) and all of the TMR's cargo on it. A mission reaches Awaiting approval only when its loads
    ...                are finalized; no workflow action leads there directly. The load goes with the mission (teardown).
    [Arguments]    ${mission}    ${tmr}
    ${made}=    Api Call    POST    /missions/${mission}/loads    ${{ {'organizationId': int($LOCAL_MY_UNIT_ID), 'missionId': int($mission)} }}
    Should Be True    200 <= ${made}[status] < 300    Adding a load to mission ${mission} was refused (${made}[status]): ${made}[body]
    ${load}=    Set Variable    ${made}[body][id]
    ${request}=    Api Call    GET    /transportation-requests/${tmr}
    ${cargo}=    Evaluate    [{'cargoItemId': c['id'], 'quantity': int(c.get('cargoQuantity') or 0)} for c in ($request['body'].get('cargo') or []) if c.get('id')]
    ${set}=    Api Call    PUT    /missions/${mission}/loads/${load}    ${{ {'driverName': 'Cpl E2E Driver', 'loadTmrCargo': $cargo} }}
    Should Be True    200 <= ${set}[status] < 300    Putting a driver and the cargo on load ${load} was refused (${set}[status]): ${set}[body]
    ${truck}=    Set Variable    ${NONE}
    ${tries}=    Create List
    FOR    ${vehicle}    IN    900000041    900000042    900000043    900000044    900000045    900000001    900000002    900000003    900000004    900000005
        ${on}=    Api Call    POST    /missions/${mission}/loads/${load}/equipment    ${{ {'equipment': {'id': int($vehicle)}, 'orderId': 1} }}
        IF    200 <= ${on}[status] < 300
            ${truck}=    Set Variable    ${vehicle}
            BREAK
        END
        Append To List    ${tries}    ${vehicle}: ${on}[status]
    END
    Skip If    $truck is None    LOCAL STACK GAP: no seeded Prime Mover of demo.all's unit is free for load ${load}: ${tries}

Bring Mission To Awaiting Approval
    [Documentation]    Local: takes the mission's offered workflow actions (as the page does: POST
    ...                /missions/{id}/actions/{workflowActionId}) until it is Awaiting approval (230): the one that leads
    ...                there when offered, else the next planning step. Fails with what was offered when it cannot get there.
    [Arguments]    ${mission}
    FOR    ${i}    IN RANGE    5
        ${flow}=    Api Call    GET    /missions/${mission}/workflow
        Should Be Equal As Integers    ${flow}[status]    200    Mission ${mission}'s workflow: ${flow}[body]
        ${now}=    Set Variable    ${flow}[body][statusId]
        IF    $now == 230    RETURN
        ${next}=    Evaluate    (lambda acts: next((a for a in acts if a.get('enabled') and a.get('toStatusId') == 230), None) or next((a for a in acts if a.get('enabled') and a.get('workflowActionId') and (re.search('plan|approv', str(a.get('toStatusName') or ''), re.I) or a.get('toStatusId') == 46) and not re.search('declin|cancel|reject', str(a.get('toStatusName') or '') + str(a.get('action') or ''), re.I)), None))($flow['body'].get('actions') or [])    modules=re
        Should Not Be Equal    ${next}    ${None}    Mission ${mission} (status ${now}) cannot be brought to Awaiting approval here; offered: ${flow}[body][actions]
        ${done}=    Api Call    POST    /missions/${mission}/actions/${next}[workflowActionId]    ${{ {'expectedStatusId': $now} }}
        Should Be True    200 <= ${done}[status] < 300    ${next}[label] on mission ${mission} was refused (${done}[status]): ${done}[body]
    END
    Fail    Mission ${mission} is not Awaiting approval after five steps.

Check Delete Mission Awaiting Approval
    [Arguments]    ${width}    ${height}
    Require Mock Or Local    Deletes a mission; the live site is read-only.
    ${is_mock}=    Is Mock Mode
    Open Edits Page    ${width}    ${height}    runtime_monitors=${True}
    IF    ${is_mock}
        ${id}=    Set Variable    7005
        ${number}=    Set Variable    M-1005
    ELSE
        Require Writable Target
        Goto E2E App    ${LANDING_PATH}
        ${id}=    Create Mission Of Our Own
        Ready Mission Loads    ${id}    ${MISSION_TMR}
        Bring Mission To Awaiting Approval    ${id}
        ${read}=    Api Call    GET    /missions/${id}
        ${number}=    Set Variable    ${read}[body][missionNumber]
    END
    Goto E2E App    protected/missions/${id}
    ${number_re}=    Regex Escape    ${number}
    Verify Role Element Visible    heading    /${number_re}/    level=1    within=main    timeout=30
    ${more}=    Wait For Role Element    button    More actions for ${number}    exact=${True}    within=main
    Element Should End Inside Width    ${more}    ${width}    The menu button
    Click Element    ${more}
    Click Role Element    menuitem    Delete mission…    exact=${True}
    ${dialog}=    Wait For Role Element    alertdialog
    Element Text Should Have    ${dialog}    Delete mission ${number}?
    Element Text Should Have    ${dialog}    its TMRs go back to be planned again (they are not deleted)
    ${confirm}=    Wait For Role Element    button    Delete mission    exact=${True}    within=${dialog}
    Element Should Be Disabled    ${confirm}
    Fill Role Element    textbox    /Reason/    Planned twice    within=${dialog}
    Clear Runtime Monitors
    Wait Until Element Is Enabled    ${confirm}    timeout=10s
    Click Element    ${confirm}
    Scope Text Should Match    body    ${number_re} deleted\\.    timeout=20s
    Wait For Url Pattern    /protected/missions/?(\\?|$)
    ${sent}=    Get Captured Fetch Requests    /missions/${id}    DELETE
    Should Not Be Empty    ${sent}    No DELETE of mission ${id} was sent.
    ${reason}=    Evaluate    urllib.parse.parse_qs(urllib.parse.urlparse($sent[0]['url']).query).get('reason', [''])[0]    modules=urllib.parse
    Should Be Equal    ${reason}    Planned twice
