*** Settings ***
Documentation     WP-01 Requests and request forms (E2E Test Port Tracker), desktop 1440x900.
...               Ported from gladm/ui/e2e (revision 5ecfb92f2):
...               - request-wizard-time-validation.spec.ts
...               - requests-list-shift.spec.ts
...               - requests-tile-to-review.spec.ts
...               - made-by-me.spec.ts, requests-pages-bar.spec.ts, request-correlation-number.spec.ts,
...                 request-phase.spec.ts, requests-wp111.spec.ts, template-empty-next-step.spec.ts
...               - line-items-rrn.spec.ts, cargo-report-filters.spec.ts, requests-forward-suggestions.spec.ts
...               - load-citations.spec.ts, requester-a-driver.spec.ts, load-dialog-pickers.spec.ts
...               - requests-cargo-collapsed-actions.spec.ts, requests-fb9-cargo.spec.ts, submit-words-one-name.spec.ts
...               - remove-reason-2.spec.ts, retired-filters.spec.ts, retired-copy.spec.ts
...               - cargo-cube-compare.spec.ts, vehicle-cargo-cube.spec.ts, offload.spec.ts
...               Live mode is read-only: the new-request wizard keeps everything in the browser until Save draft
...               or Save and submit, so walking its steps with Next writes nothing. A test that presses Save draft
...               on live first blocks the request-create call (Block App Writes), so nothing can reach the server.
...               Tests that really save or submit a request run in mock mode only. Specs built on fixture records
...               run on live as structural checks with whatever data the account has, and skip when there is none.
...               One exception to read-only (approved 2026-12-07): the offload tests (tag live_writes) make a
...               temporary copy of a landing plan, plan and re-plan it, and soft-delete it in teardown (reason
...               "E2E test cleanup"). Each live run leaves one soft-deleted plan and its two wave plans.
Resource          ../../resources/e2e_fixtures.resource
# The New Mission wizard keywords the J02 journey uses (a mission of its own for the delete-with-reason check).
Resource          ../../resources/pages/missions_page.resource
Resource          ../../resources/e2e_shared_steps.resource
Library           OperatingSystem
Library           ../../resources/PdfText.py
# Deletes what a writing test created (Remember Created Record), with the browser still signed in, then closes it.
Test Teardown     Run Keywords    Delete Created Records    AND    Close E2E Browser
Test Tags         e2e    e2e_requests    wp-01

*** Variables ***
# POST .../transportation-requests (create); not .../transportation-requests/search, which is a read.
${CREATE_REQUEST_URL}   /transportation-requests(\\?|$)
${TIME_HINT}            00:00 to 23:59
# Sums layout-shift entries not caused by input into window.__cls (as the UX audit measured CLS).
${WATCH_LAYOUT_SHIFTS}    if (!window.__clsWatching) { window.__clsWatching = true; window.__cls = 0; new PerformanceObserver((list) => { for (const e of list.getEntries()) { if (!e.hadRecentInput) window.__cls += e.value; } }).observe({type: 'layout-shift', buffered: true}); }

# A request number (TMR, LSR or GTR) as the lists show it: current numbering (T261208-0009) or the older one the
# seeded local records carry (TMR-D-000106); see REQUEST_NUMBER_RE in e2e_fixtures.resource.
${REQUEST_NUMBER}       /^${REQUEST_NUMBER_RE}$/
# Local runs sign in as the demo account a test needs (Open E2E Desktop Browser local_user=; ignored on live and mock).
${LOCAL_SUPERVISOR_USER}     demo.unitsupervisor
# A login whose template picker is empty: it lists the user's unit's recent TMRs and the ones they made, so the login
# needs a unit with no TMRs too. demo.generaluser (GENERALUSER, as the mock's user here) is at 1st Marine Regiment,
# which has none in the seed; tests never create requests as it.
${LOCAL_NO_REQUESTS_USER}    demo.generaluser
# A login at I MEF: it sees the landing plans of the units below it, among them the practice 15th MEU's "Red Beach
# offload (practice)" from the arg-meu-workup test scenario, which the offload tests copy.
${LOCAL_NAVAL_USER}          demo.mefg4manager
${TEMPLATE_NONE_YET}    You haven't made a TMR yet. To copy someone else's, open it in Requests › ⋮ › Duplicate as new TMR.
${MODELS_CSV}           TAMCN,Model,Nomenclature,NSN,Model Type,Cargo space (cu ft)\nD0003,CUBE-1,"TRUCK, CARGO, CUBE TEST",2320-01-555-0001,Prime Mover,392\nD0003,CUBE-2,"TRUCK, CARGO, ZERO CUBE",2320-01-555-0002,Prime Mover,0
${TEMP_LANDING_PLAN_ID}    ${NONE}

*** Test Cases ***
# ==============================================================================
# request-wizard-time-validation.spec.ts
# ==============================================================================
New GTR Stays On Where And When Until Pickup Departure Is Corrected
    [Tags]    spec:request-wizard-time-validation
    Check Wizard Holds Where And When Until Time Is Corrected    GTR    Pickup/Departure    25:00    0930    Convoy

New LSR Stays On Where And When Until Delivery Destination Is Corrected
    [Tags]    spec:request-wizard-time-validation
    Check Wizard Holds Where And When Until Time Is Corrected    LSR    Delivery/Destination    25:00    1330    Line items

New TMR Stays On Where And When Until Pickup Departure Is Corrected
    [Tags]    spec:request-wizard-time-validation
    Check Wizard Holds Where And When Until Time Is Corrected    TMR    Pickup/Departure    2460    0930    Cargo

A Direct Save Draft From An Invalid Pickup Time Sends No Request
    [Documentation]    Live: the create call is blocked before Save draft is pressed, and still recorded, so the test
    ...                sees an attempt without anything reaching the server.
    [Tags]    spec:request-wizard-time-validation
    Open E2E Desktop Browser    runtime_monitors=${True}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Block App Writes    ${CREATE_REQUEST_URL}
    END
    Open Wizard Where And When    TMR
    ${input}=    Time Box    Pickup/Departure
    Fill Time Box    Pickup/Departure    2460
    Clear Runtime Monitors
    Click Role Element    button    Save draft    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Time Box Should Be Focused    Pickup/Departure
    Wait Until Keyword Succeeds    10s    250ms    Description Should Mention    ${input}    ${TIME_HINT}
    Wait For Url Pattern    /protected/requests/new\\?type=TMR
    Sleep    1s
    ${writes}=    Get Captured Fetch Requests    /transportation-requests    POST
    ${creates}=    Evaluate    [w for w in $writes if not w['url'].split('?')[0].endswith('/search')]
    Should Be Empty    ${creates}    Save draft from an invalid time tried to create a request: ${creates}

New TMR Displays The Corrected Pickup Time In Review And Saves It Before Submitting
    [Documentation]    Saves and submits a new TMR (a server-side write): runs where ALLOW_WRITES is on. Teardown recalls
    ...                and deletes it. Camp Horno, Twentynine Palms and the MRE are in the mock and the GLADM catalog.
    [Tags]    spec:request-wizard-time-validation
    Require Writable Target
    Open E2E Desktop Browser    runtime_monitors=${True}
    Open Wizard Where And When    TMR
    Pick Wizard Option    /^Pickup\\/Departure Location/    Horno    /Camp Horno/
    Pick Wizard Option    /^Delivery\\/Destination Location/    Twentynine    /MCAGCC Twentynine Palms/
    ${input}=    Time Box    Pickup/Departure
    Fill Time Box    Pickup/Departure    2460
    Click Role Element    textbox    Originator Comments    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Description Should Mention    ${input}    ${TIME_HINT}
    Fill Time Box    Pickup/Departure    0930
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Cargo
    Pick Wizard Option    Add cargo from the catalog    Meal    /Meal, Ready-to-Eat/
    Click Role Element    button    Next    exact=${True}
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Check and save
    ${where}=    Wait For Role Element    region    Where and when    exact=${True}
    Element Should Contain    ${where}    0930Z
    Wait Until Element Is Visible    css:[data-testid="review-ready"]
    Clear Runtime Monitors
    Click Role Element    button    Save and submit    exact=${True}
    ${dialog}=    Wait For Role Element    alertdialog
    ${posts}=    Wait Until Keyword Succeeds    10s    250ms    Create Request Call Should Be Captured
    ${sent}=    Set Variable    ${posts}[0][body]
    Click Role Element    button    Submit    exact=${True}    within=${dialog}
    Wait For Url Pattern    /protected/requests/[0-9]+$
    Remember Created Record    request
    # The body the form sent, where the capture can read it (the mock); otherwise what the server saved from it.
    IF    $sent
        ${body}=    Evaluate    json.loads($sent)    modules=json
        ${pickup}=    Set Variable    ${body}[pickupDateTime]
    ELSE
        ${url}=    Get Location
        ${id}=    Evaluate    re.search(r'/protected/requests/([0-9]+)', $url).group(1)    modules=re
        ${pickup}=    Request Field    ${id}    pickupDateTime
    END
    Should Match Regexp    ${pickup}    T09:30:00(\\.000)?Z$

# ==============================================================================
# requests-list-shift.spec.ts
# ==============================================================================
Requests List Does Not Shift While It Loads At 768x1024
    [Documentation]    Live: a shift of 0.1 or more is "awaiting feedback" (real data and server timing), not a failure.
    [Tags]    spec:requests-list-shift
    Check Requests List Does Not Shift While It Loads    768    1024    ${False}

Requests List Does Not Shift While It Loads At 844x390
    [Documentation]    Live: a shift of 0.1 or more is "awaiting feedback" (real data and server timing), not a failure.
    [Tags]    spec:requests-list-shift
    Check Requests List Does Not Shift While It Loads    844    390    ${True}

# ==============================================================================
# requests-tile-to-review.spec.ts
# ==============================================================================
Requests Tile Opens What It Counts And The Supervisor Submits From It At 1440
    [Documentation]    Live: checks the tile's count against the list it opens and stops before Submit (a write); skips
    ...                when the live account's tile has nothing waiting for its review.
    [Tags]    spec:requests-tile-to-review
    Check Requests Tile Opens What It Counts    1440    900

Requests Tile Opens What It Counts And The Supervisor Submits From It At 390
    [Documentation]    Live: checks the tile's count against the list it opens and stops before Submit (a write); skips
    ...                when the live account's tile has nothing waiting for its review.
    [Tags]    spec:requests-tile-to-review
    Check Requests Tile Opens What It Counts    390    844

# ==============================================================================
# made-by-me.spec.ts
# ==============================================================================
Made By Me Lists Your Own Requests Whatever Your Unit At 1440
    [Tags]    spec:made-by-me
    Check Made By Me List    1440    900    ${False}

Made By Me Lists Your Own Requests Whatever Your Unit At 768
    [Tags]    spec:made-by-me
    Check Made By Me List    768    1024    ${False}

Made By Me Lists Your Own Requests Whatever Your Unit At 390
    [Tags]    spec:made-by-me
    Check Made By Me List    390    844    ${True}

A New Request Says Who You Are Submitting As At 1440
    [Tags]    spec:made-by-me
    Check New Request Says Who You Are Submitting As    1440    900    ${False}

A New Request Says Who You Are Submitting As At 768
    [Tags]    spec:made-by-me
    Check New Request Says Who You Are Submitting As    768    1024    ${False}

A New Request Says Who You Are Submitting As At 390
    [Tags]    spec:made-by-me
    Check New Request Says Who You Are Submitting As    390    844    ${True}

# ==============================================================================
# requests-pages-bar.spec.ts
# ==============================================================================
First Sorted Request Opens Without Scrolling And The Paging Bar Sticks Further Down At 1440x840
    [Documentation]    #1374: the stuck paging bar lay over the first row. Live: skips when the list is too short to scroll.
    [Tags]    spec:requests-pages-bar
    Check Requests Paging Bar    840

First Sorted Request Opens Without Scrolling And The Paging Bar Sticks Further Down At 1440x900
    [Documentation]    #1374: the stuck paging bar lay over the first row. Live: skips when the list is too short to scroll.
    [Tags]    spec:requests-pages-bar
    Check Requests Paging Bar    900

# ==============================================================================
# request-correlation-number.spec.ts
# ==============================================================================
Message Correlation Number Is Kept Going On And Back And Takes 40 Characters At 1440
    [Tags]    spec:request-correlation-number
    Check Message Correlation Number    1440    900

Message Correlation Number Is Kept Going On And Back And Takes 40 Characters At 390
    [Tags]    spec:request-correlation-number
    Check Message Correlation Number    390    844

# ==============================================================================
# request-phase.spec.ts
# ==============================================================================
Phase Is Picked On A New TMR With The Exercise Phases First And Kept Going On And Back At 1440
    [Documentation]    Live: picks whatever exercise and phase the live lists offer (mock: Steel Knight 26, Redeploy).
    [Tags]    spec:request-phase
    Check Phase On A New TMR    1440    900

Phase Is Picked On A New TMR With The Exercise Phases First And Kept Going On And Back At 390
    [Documentation]    Live: picks whatever exercise and phase the live lists offer (mock: Steel Knight 26, Redeploy).
    [Tags]    spec:request-phase
    Check Phase On A New TMR    390    844

Phase Changed With Edit Shows On The Request And In Its History At 1440
    [Documentation]    Mock: fixture draft TMR 6013. Elsewhere: a draft TMR the test makes, and deletes in teardown.
    [Tags]    spec:request-phase
    Require Writable Target
    Check Phase Changed With Edit    1440    900

Phase Changed With Edit Shows On The Request And In Its History At 390
    [Documentation]    Mock: fixture draft TMR 6013. Elsewhere: a draft TMR the test makes, and deletes in teardown.
    [Tags]    spec:request-phase
    Require Writable Target
    Check Phase Changed With Edit    390    844

# ==============================================================================
# requests-wp111.spec.ts
# ==============================================================================
Request Number Opens The Quick Look And Past Due And The Search Hint Are On The List At 1440
    [Tags]    spec:requests-wp111
    Check Quick Look Past Due And Search Hint    1440    900    ${False}

Request Number Opens The Quick Look And Past Due And The Search Hint Are On The List At 768
    [Tags]    spec:requests-wp111
    Check Quick Look Past Due And Search Hint    768    1024    ${False}

Request Number Opens The Quick Look And Past Due And The Search Hint Are On The List At 390
    [Tags]    spec:requests-wp111
    Check Quick Look Past Due And Search Hint    390    844    ${True}

A Request Still Waiting After Its Pickup Time Says Pickup Passed At 1440
    [Documentation]    Mock: fixture TMR 6001 (In Review). Elsewhere: a TMR the test makes and submits; teardown recalls
    ...                and deletes it.
    [Tags]    spec:requests-wp111
    Require Writable Target
    Check Pickup Passed Pill    1440    900    ${False}

A Request Still Waiting After Its Pickup Time Says Pickup Passed At 768
    [Documentation]    Mock: fixture TMR 6001 (In Review). Elsewhere: a TMR the test makes and submits; teardown recalls
    ...                and deletes it.
    [Tags]    spec:requests-wp111
    Require Writable Target
    Check Pickup Passed Pill    768    1024    ${False}

A Request Still Waiting After Its Pickup Time Says Pickup Passed At 390
    [Documentation]    Mock: fixture TMR 6001 (In Review). Elsewhere: a TMR the test makes and submits; teardown recalls
    ...                and deletes it.
    [Tags]    spec:requests-wp111
    Require Writable Target
    Check Pickup Passed Pill    390    844    ${True}

Back In The Request Form Moves To The Step Before And Asks Before Leaving At 1440
    [Tags]    spec:requests-wp111
    Check Back In The Request Form    1440    900    ${False}

Back In The Request Form Moves To The Step Before And Asks Before Leaving At 768
    [Tags]    spec:requests-wp111
    Check Back In The Request Form    768    1024    ${False}

Back In The Request Form Moves To The Step Before And Asks Before Leaving At 390
    [Tags]    spec:requests-wp111
    Check Back In The Request Form    390    844    ${True}

# ==============================================================================
# template-empty-next-step.spec.ts
# ==============================================================================
Template Picker Lists The User's Recent TMRs With Nothing Typed At 1440
    [Documentation]    Live: the account's own TMRs are listed and one is copied into the form (nothing saved); an account
    ...                with none must get the "You haven't made a TMR yet" way on instead.
    [Tags]    spec:template-empty-next-step
    Check Template Picker Lists Recent TMRs    1440    900

Template Picker Lists The User's Recent TMRs With Nothing Typed At 390
    [Documentation]    Live: the account's own TMRs are listed and one is copied into the form (nothing saved); an account
    ...                with none must get the "You haven't made a TMR yet" way on instead.
    [Tags]    spec:template-empty-next-step
    Check Template Picker Lists Recent TMRs    390    844

With No TMRs At All The Template Picker Says So And Gives The Way On At 1440
    [Documentation]    Mock: the gladm.mock.noRequestsYet key stands in for a user with no TMRs. Local: signs in as
    ...                ${LOCAL_NO_REQUESTS_USER}, who has never made one. Live: skipped (the .env account's TMRs are fixed).
    [Tags]    spec:template-empty-next-step
    Require Mock Or Local    The live account has TMRs, so its template picker is never empty.
    Check Template Picker With No TMRs    1440    900

With No TMRs At All The Template Picker Says So And Gives The Way On At 390
    [Documentation]    Mock: the gladm.mock.noRequestsYet key stands in for a user with no TMRs. Local: signs in as
    ...                ${LOCAL_NO_REQUESTS_USER}, who has never made one. Live: skipped (the .env account's TMRs are fixed).
    [Tags]    spec:template-empty-next-step
    Require Mock Or Local    The live account has TMRs, so its template picker is never empty.
    Check Template Picker With No TMRs    390    844

# ==============================================================================
# line-items-rrn.spec.ts
# ==============================================================================
Line Items Search By RRN And Cargo Type Shows Line RRN And Cargo Type
    [Documentation]    Live: searches by part of the first listed RRN (skips that part when no line has one).
    [Tags]    spec:line-items-rrn
    Check Line Items Search By RRN And Cargo Type

Line Items Filter By Request Type Is Kept In The Address
    [Tags]    spec:line-items-rrn
    Check Line Items Filter By Request Type

Line Items By Request Type On A Phone
    [Tags]    spec:line-items-rrn
    Check Line Items By Request Type On A Phone

# ==============================================================================
# cargo-report-filters.spec.ts
# ==============================================================================
Cargo Report Filters Narrow Rows And Totals And Rank Takes Several And MOS Is In The Search Box
    [Documentation]    Live: the account's own report rows; skips when the report has fewer than two trips.
    [Tags]    spec:cargo-report-filters
    Check Cargo Report Filters

# ==============================================================================
# requests-forward-suggestions.spec.ts
# ==============================================================================
Forward Goes To The Next Higher UMCC Already Chosen And No Other Unit Can Be Picked
    [Documentation]    J01 step 17 (request flow; replaces #1104's suggestions). Mock: fixture TMR 6005. Local and live: the
    ...                first Submitted TMR whose workflow offers Forward (read with GETs only). The dialog is cancelled.
    [Tags]    spec:requests-forward-suggestions
    Check Forward Goes To Next Higher UMCC

# ==============================================================================
# load-citations.spec.ts
# ==============================================================================
A Driver's Citations Show On The Load And Before Approval At 1440
    [Documentation]    #625. Live: the first listed mission with a citation chip and Approve mission; the dialog is closed
    ...                without approving. Skips when no listed mission has one. Local: a citation the test gives a driver
    ...                on an Awaiting Approval mission of its unit, deleted in teardown.
    [Tags]    spec:load-citations
    [Teardown]    Run Keywords    Delete Temporary Citation    AND    Delete Created Records    AND    Close E2E Browser
    Check Load Citations    1440    900

A Driver's Citations Show On The Load And Before Approval At 390
    [Documentation]    #625. Live: the first listed mission with a citation chip and Approve mission; the dialog is closed
    ...                without approving. Skips when no listed mission has one. Local: a citation the test gives a driver
    ...                on an Awaiting Approval mission of its unit, deleted in teardown.
    [Tags]    spec:load-citations
    [Teardown]    Run Keywords    Delete Temporary Citation    AND    Delete Created Records    AND    Close E2E Browser
    Check Load Citations    390    844

# ==============================================================================
# requester-a-driver.spec.ts
# ==============================================================================
Add A Load Offers The Requesting Unit's A-Drivers When Its TMR Says So At 1440
    [Documentation]    #406. Live: the first listed mission whose Add a load offers "Or the A-driver from"; nothing is added.
    ...                Local: no seeded TMR names a unit with licensed, free Marines, so a planning mission's TMR names the
    ...                test's unit for the time of the test (put back in teardown).
    [Tags]    spec:requester-a-driver
    [Teardown]    Run Keywords    Restore A-Driver Unit    AND    Delete Created Records    AND    Close E2E Browser
    Check Requester A-Driver    1440    900

Add A Load Offers The Requesting Unit's A-Drivers When Its TMR Says So At 390
    [Documentation]    #406. Live: the first listed mission whose Add a load offers "Or the A-driver from"; nothing is added.
    ...                Local: no seeded TMR names a unit with licensed, free Marines, so a planning mission's TMR names the
    ...                test's unit for the time of the test (put back in teardown).
    [Tags]    spec:requester-a-driver
    [Teardown]    Run Keywords    Restore A-Driver Unit    AND    Delete Created Records    AND    Close E2E Browser
    Check Requester A-Driver    390    844

# ==============================================================================
# load-dialog-pickers.spec.ts
# ==============================================================================
Add A Load Enter Picks An Empty Load Waits And A Picked Truck Re-Picks At 1440
    [Documentation]    #651-#653. Live: the first listed mission with Add a load; the load is never added.
    [Tags]    spec:load-dialog-pickers
    Check Load Dialog Pickers    1440    900

Add A Load Enter Picks An Empty Load Waits And A Picked Truck Re-Picks At 390
    [Documentation]    #651-#653. Live: the first listed mission with Add a load; the load is never added.
    [Tags]    spec:load-dialog-pickers
    Check Load Dialog Pickers    390    844

# ==============================================================================
# requests-cargo-collapsed-actions.spec.ts
# ==============================================================================
A Collapsed Cargo Line Duplicates And Removes Without Opening And Remove Asks First
    [Documentation]    Mock: fixture draft TMR 6013. Elsewhere: a draft TMR the test makes, and deletes in teardown.
    [Tags]    spec:requests-cargo-collapsed-actions
    Require Writable Target
    Check Collapsed Cargo Line Actions

An Open Cargo Line Has Collapse Beside The Catalog Search
    [Documentation]    Mock: fixture draft TMR 6013. Elsewhere: a draft TMR the test makes, and deletes in teardown.
    [Tags]    spec:requests-cargo-collapsed-actions
    Require Writable Target
    Check Open Cargo Line Collapse Beside Search

# ==============================================================================
# requests-fb9-cargo.spec.ts
# ==============================================================================
A Long Cargo List Shows A Page Of 25 A Find Box And Its Totals
    [Documentation]    Mock: fixture TMR 6014. Elsewhere: a draft TMR the test makes with the same 60 lines (Repair
    ...                parts kit 01 to 60), deleted in teardown.
    [Tags]    spec:requests-fb9-cargo
    Require Writable Target
    Check Long Cargo List

The TMR PDF Has Every One Of The 60 Cargo Lines
    [Documentation]    Mock: fixture TMR 6014. Elsewhere: a draft TMR the test makes with the same 60 lines (Repair
    ...                parts kit 01 to 60), deleted in teardown.
    [Tags]    spec:requests-fb9-cargo
    Require Writable Target
    Check TMR PDF Has Every Cargo Line

The DD-1149 For 60 Cargo Lines Is One DD 1149 And 7 Continuation Sheets
    [Documentation]    Mock: fixture TMR 6014. Elsewhere: a draft TMR the test makes with the same 60 lines (Repair
    ...                parts kit 01 to 60), deleted in teardown.
    [Tags]    spec:requests-fb9-cargo
    Require Writable Target
    Check DD-1149 Continuation Sheets

# ==============================================================================
# submit-words-one-name.spec.ts
# ==============================================================================
The Submit Button And Its Dialog Both Say The Supporting Unit Gets It
    [Documentation]    Mock: fixture draft TMR 6013. Elsewhere: a draft TMR the test makes and submits; teardown recalls
    ...                and deletes it.
    [Tags]    spec:submit-words-one-name
    Require Writable Target
    Check Submit Words Name One Unit

# ==============================================================================
# remove-reason-2.spec.ts
# ==============================================================================
Deleting A Mission Asks Why And Sends The Reason
    [Documentation]    Mock: fixture mission M-1008. Elsewhere: a vehicles-only mission the test makes, then deletes here.
    [Tags]    spec:remove-reason-2
    Require Writable Target
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    runtime_monitors=${True}    navigate_to=protected/missions/7008
        ${id}=    Set Variable    7008
    ELSE
        Open E2E Desktop Browser    runtime_monitors=${True}
        ${id}=    Create Own Mission
    END
    ${more}=    Wait For Role Element    button    /^More actions for /    within=main    timeout=30
    Click Element    ${more}
    Click Role Element    menuitem    Delete mission…    exact=${True}
    Delete With Reason    /missions/${id}    Planned twice    Delete mission
    Wait For Url Pattern    /protected/missions$

Deleting A Watch Log Entry Asks Why And Sends The Reason
    [Documentation]    Mock: the first fixture entry. Elsewhere: an entry the test adds to its unit's watch log (a subject of
    ...                its own, so only it is deleted).
    [Tags]    spec:remove-reason-2
    Require Writable Target
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    runtime_monitors=${True}
    IF    ${is_mock}
        ${delete}=    Set Variable    /^Delete /
    ELSE
        ${subject}=    Add Own Unit Record    watchlogs    {subject: name, priorityType: 4, comments: 'Added by the e2e delete-with-reason check.', occurredAt: new Date().toISOString()}
        ${delete}=    Set Variable    Delete ${subject}
    END
    Goto E2E App    protected/watchlog/view
    Click Role Element    button    ${delete}    exact=${{not $is_mock}}    within=main    timeout=30
    Delete With Reason    /watchlogs/    Logged twice
    Wait Until Page Contains    Entry deleted.

Deleting A Notice Asks Why And Sends The Reason
    [Documentation]    Mock: fixture notice "Motor pool safety stand-down". Elsewhere: a Routine notice the test posts to its
    ...                unit (a caption of its own, so only it is deleted).
    [Tags]    spec:remove-reason-2
    Require Writable Target
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    runtime_monitors=${True}
    IF    ${is_mock}
        ${caption}=    Set Variable    Motor pool safety stand-down
    ELSE
        ${caption}=    Add Own Unit Record    messages    {unitId: unit, caption: name, message: 'Posted by the e2e delete-with-reason check.', messageType: type, priorityType: {id: 3}, uuid: crypto.randomUUID()}
    END
    Goto E2E App    protected/notifications/unit
    Click Role Element    button    Delete ${caption}    exact=${True}    timeout=30
    Delete With Reason    /messages    Out of date
    Wait Until Page Contains    Notice deleted.

Removed Personnel Says Why By Whom And When Each Person Was Removed
    [Documentation]    Mock: fixture person 3001, removed by demo.user. Elsewhere: a person the test adds to its unit (copied
    ...                from the unit's first person, with a name and EDIPI of its own), removed by the signed-in login. The
    ...                removed person stays in Removed personnel, as removals do.
    [Tags]    spec:remove-reason-2
    Require Writable Target
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    navigate_to=protected/records/personnel/3001
        ${by}=    Set Variable    demo.user
    ELSE
        Open E2E Desktop Browser
        ${person}=    Add Own Person
        Goto E2E App    protected/records/personnel/${person}
        # The login that signed in: in a parallel run, the slot's own copy (demo.all -> demo.all.w1).
        ${by}=    Set Variable    ${LOCAL_USER}${LOCAL_ACCOUNT_SUFFIX}
    END
    Dismiss Sonner Notifications
    Click Role Element    button    Remove    exact=${True}    within=main    timeout=30
    ${check}=    Wait For Role Element    alertdialog
    Fill Role Element    textbox    /Reason/    Left the unit    within=${check}
    Click Role Element    button    Remove    exact=${True}    within=${check}
    Wait Until Page Contains    is removed: not in lists, pickers or capacity
    # In-app links (a reload would start the mock data again).
    Click Role Element    link    Personnel    exact=${True}    within=main
    Click Role Element    link    Removed personnel    within=main
    ${list}=    Wait For Role Element    list    Removed personnel    exact=${True}
    ${by_re}=    Evaluate    re.escape($by)    modules=re
    Wait Until Keyword Succeeds    10s    250ms    Element Text Should Match    ${list}    Removed .* by ${by_re}\\. Reason: Left the unit

# ==============================================================================
# retired-filters.spec.ts
# ==============================================================================
Retired Records Filter By Unit And Deleted Dates At 1440
    [Documentation]    Live: checks the deleted-date filters and Clear filters on the account's own retired vehicles
    ...                (the unit tree part needs the mock's 1st TSB vehicle under 1st DSB).
    [Tags]    spec:retired-filters
    Check Retired Records Filters    1440    900

Retired Records Filter By Unit And Deleted Dates At 768
    [Documentation]    Live: checks the deleted-date filters and Clear filters on the account's own retired vehicles.
    [Tags]    spec:retired-filters
    Check Retired Records Filters    768    1024

Retired Records Filter By Unit And Deleted Dates At 390
    [Documentation]    Live: checks the deleted-date filters and Clear filters on the account's own retired vehicles.
    [Tags]    spec:retired-filters
    Check Retired Records Filters    390    844

# ==============================================================================
# retired-copy.spec.ts
# ==============================================================================
Retired Records Copy A Deleted Mission To A New One At 1440
    [Documentation]    Live: the first deleted mission with Copy; walks the new-mission form to Review and stops before
    ...                Create mission (a write).
    [Tags]    spec:retired-copy
    Check Retired Mission Copy    1440    900

Retired Records Copy A Deleted Mission To A New One At 768
    [Tags]    spec:retired-copy
    Check Retired Mission Copy    768    1024

Retired Records Copy A Deleted Mission To A New One At 390
    [Tags]    spec:retired-copy
    Check Retired Mission Copy    390    844

Retired Records Copy A Deleted Mission To A New One At 844x390
    [Tags]    spec:retired-copy
    Check Retired Mission Copy    844    390

Retired Records Copy A Deleted Model To Add A Model At 1440
    [Documentation]    Live: the first deleted model with Copy; the Add a model form is not saved.
    [Tags]    spec:retired-copy
    Check Retired Model Copy    1440    900

Retired Records Copy A Deleted Model To Add A Model At 768
    [Tags]    spec:retired-copy
    Check Retired Model Copy    768    1024

Retired Records Copy A Deleted Model To Add A Model At 390
    [Tags]    spec:retired-copy
    Check Retired Model Copy    390    844

Retired Records Copy A Deleted Model To Add A Model At 844x390
    [Tags]    spec:retired-copy
    Check Retired Model Copy    844    390

# ==============================================================================
# cargo-cube-compare.spec.ts
# ==============================================================================
Compare Shows Cargo Space Beside Payload And Not Recorded When None At 1440
    [Documentation]    Live: compares the first two models in the catalog.
    [Tags]    spec:cargo-cube-compare
    Check Compare Shows Cargo Space    1440    900

Compare Shows Cargo Space Beside Payload And Not Recorded When None At 390
    [Documentation]    Live: compares the first two models in the catalog.
    [Tags]    spec:cargo-cube-compare
    Check Compare Shows Cargo Space    390    844

The Model Import Sets Cargo Space And Refuses A Bad One At 1440
    [Documentation]    Mock: models CUBE-1 and CUBE-2. Elsewhere: the same two with a suffix of the run's own (a model name
    ...                is kept once retired); the one added is retired in teardown.
    [Tags]    spec:cargo-cube-compare
    Require Writable Target
    [Teardown]    Run Keywords    Retire Imported Models    AND    Delete Created Records    AND    Close E2E Browser
    Check Model Import Cargo Space    1440    900

The Model Import Sets Cargo Space And Refuses A Bad One At 390
    [Documentation]    Mock: models CUBE-1 and CUBE-2. Elsewhere: the same two with a suffix of the run's own (a model name
    ...                is kept once retired); the one added is retired in teardown.
    [Tags]    spec:cargo-cube-compare
    Require Writable Target
    [Teardown]    Run Keywords    Retire Imported Models    AND    Delete Created Records    AND    Close E2E Browser
    Check Model Import Cargo Space    390    844

# ==============================================================================
# vehicle-cargo-cube.spec.ts
# ==============================================================================
A Model's Cargo Space Is Set On Its Page And The LSR Lift Estimate Counts By It At 1440
    [Documentation]    Sets MK23's cargo space to 200 (mock: model 11; local: model 2). Off the mock, teardown clears it
    ...                again (it was Not recorded).
    [Tags]    spec:vehicle-cargo-cube
    Require Writable Target
    [Teardown]    Run Keywords    Clear Model Cargo Space    AND    Delete Created Records    AND    Close E2E Browser
    Check Vehicle Cargo Space And Lift Estimate    1440    900

A Model's Cargo Space Is Set On Its Page And The LSR Lift Estimate Counts By It At 390
    [Documentation]    Sets MK23's cargo space to 200 (mock: model 11; local: model 2). Off the mock, teardown clears it
    ...                again (it was Not recorded).
    [Tags]    spec:vehicle-cargo-cube
    Require Writable Target
    [Teardown]    Run Keywords    Clear Model Cargo Space    AND    Delete Created Records    AND    Close E2E Browser
    Check Vehicle Cargo Space And Lift Estimate    390    844

# ==============================================================================
# offload.spec.ts
# ==============================================================================
Plan The Offload At Desktop 1440
    [Documentation]    Live: runs on a temporary copy of a landing plan, removed (soft delete) in teardown; see Offload notes.
    [Tags]    spec:offload    live_writes
    [Teardown]    Remove Temporary Landing Plan And Close Browser
    Check Plan The Offload    desktop    1440    900

Plan The Offload At Tablet 768
    [Documentation]    Live: runs on a temporary copy of a landing plan, removed (soft delete) in teardown.
    [Tags]    spec:offload    live_writes
    [Teardown]    Remove Temporary Landing Plan And Close Browser
    Check Plan The Offload    tablet    768    1024

Plan The Offload At Phone 390
    [Documentation]    Live: runs on a temporary copy of a landing plan, removed (soft delete) in teardown.
    [Tags]    spec:offload    live_writes
    [Teardown]    Remove Temporary Landing Plan And Close Browser
    Check Plan The Offload    phone    390    844

Plan The Offload At Phone Landscape 844
    [Documentation]    Live: runs on a temporary copy of a landing plan, removed (soft delete) in teardown.
    [Tags]    spec:offload    live_writes
    [Teardown]    Remove Temporary Landing Plan And Close Browser
    Check Plan The Offload    phone-landscape    844    390

*** Keywords ***
Check Requests List Does Not Shift While It Loads
    [Documentation]    UX audit 2026-10-14: the bin tabs re-wrapped when their counts arrived and a line appeared above
    ...                the list. Sums layout-shift entries (CLS) over an in-app move from Help to Requests until the list
    ...                has drawn and settled; must stay below 0.1.
    [Arguments]    ${width}    ${height}    ${touch}
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}
    Add CDP Init Script    ${WATCH_LAYOUT_SHIFTS}
    Goto E2E App    protected/help
    Execute Javascript    ${WATCH_LAYOUT_SHIFTS}
    Execute Javascript
    ...    window.__cls = 0;
    ...    history.pushState({}, '', location.pathname.replace(/\\/protected\\/.*$/, '/protected/requests'));
    ...    dispatchEvent(new PopStateEvent('popstate', {state: {}}));
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Skip If Requests Denied
    END
    Verify Element Contains Text    main    (?m)^[0-9,]+–[0-9,]+ of [0-9,]+    is_regex=${True}    timeout=30
    Verify Role Element Visible    radio    /^Inbox \\([0-9,]+\\)$/    within=main    timeout=30
    # Let anything still loading (counts, the overview) land before reading the total.
    Sleep    1.5s
    ${cls}=    Execute Javascript    return window.__cls;
    Log    Layout shift while the Requests list loaded at ${width}x${height}: ${cls}
    IF    ${is_mock}
        Should Be True    ${cls} < 0.1    The Requests list shifted ${cls} (limit 0.1) while it loaded.
    ELSE IF    ${cls} >= 0.1
        Awaiting Feedback    The Requests list shifted ${cls} (limit 0.1) while it loaded at ${width}x${height} on live.
    END

Skip If Requests Denied
    ${denied}=    Run Keyword And Return Status    Verify Role Element Visible    heading
    ...    /is not available to you|can't open this page/    level=1    timeout=5
    Skip If    ${denied}    The live account cannot open Requests (GLADM shows its access-denied page).

Check Requests Tile Opens What It Counts
    [Documentation]    Walk 29 Nov W3: the Supervisor's Requests tile names its own step first ("N waiting for your
    ...                review") and opens Waiting for my review (review=SUPERVISOR), whose total is the tile's N. Mock
    ...                then opens practice TMR -0017 and submits it; live stops before any write.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    home_view=${NONE}    roles=["GENERALUSER","UNITSUPERVISOR"]    width=${width}    height=${height}    touch=${{int($width) < 768}}
    ELSE
        ${writable}=    Writes Allowed
        IF    ${writable}
            # A TMR of the test's own waits for the Supervisor (the local seed has none in Supervisor Review).
            ${own}=    Open Own Draft TMR At Size    ${width}    ${height}    home_view=${NONE}    local_user=${LOCAL_SUPERVISOR_USER}
            Set Request Status    ${own}    32    Supervisor Review
            ${own_number}=    Own Draft Number    ${own}
        ELSE
            Open E2E Desktop Browser    home_view=${NONE}    width=${width}    height=${height}    touch=${{int($width) < 768}}    local_user=${LOCAL_SUPERVISOR_USER}
        END
    END
    Goto E2E App    protected/today?view=areas
    ${line_css}=    Set Variable    main [data-slot="area-tile"][data-tile="requests"] [data-slot="area-line"]
    IF    not ${is_mock}
        ${has_tile}=    Run Keyword And Return Status    Wait Until Page Contains Element    css:${line_css}    timeout=20s
        Skip If    not ${has_tile}    The live account's Home has no Requests tile.
        ${line}=    Get Text    css:${line_css}
        ${waiting}=    Evaluate    re.match(r'^[0-9,]+ waiting for your review', $line) is not None    modules=re
        Skip If    not ${waiting}    The live account's Requests tile has nothing waiting for its review ("${line}").
    END
    Verify Element Contains Text    ${line_css}    ^[0-9,]+ waiting for your review    is_regex=${True}
    ${line}=    Get Text    css:${line_css}
    ${promised}=    Evaluate    re.match(r'^([0-9,]+)', $line).group(1)    modules=re
    Should Be True    int($promised.replace(',', '')) > 0

    Click Element    css:main [data-slot="area-tile"][data-tile="requests"] a
    Wait For Url Pattern    /protected/requests\\?.*bin=review
    IF    int($width) < 768
        Wait Until Keyword Succeeds    15s    250ms    Checked Bin Should Be    Waiting for my review (${promised})
    ELSE
        ${radio}=    Wait For Role Element    radio    Waiting for my review (${promised})    exact=${True}    within=main    timeout=20
        Wait Until Keyword Succeeds    10s    250ms    Element Attribute Value Should Be    ${radio}    aria-checked    true
    END
    Verify Element Contains Text    main    [0-9,]+–[0-9,]+ of ${promised}\\b    is_regex=${True}    timeout=20
    Wait Until Element Is Visible    css:main [data-testid="my-review-note"]    timeout=15s
    IF    int($width) >= 768
        ${status}=    Wait For Role Element    combobox    Status    exact=${True}    within=main
        ${options}=    Execute Javascript    return [...arguments[0].options].map((o) => o.textContent.trim());    ARGUMENTS    ${status}
        List Should Contain Value    ${options}    Supervisor Review
    END
    ${writable}=    Writes Allowed
    IF    not ${writable}
        Log    Stops here: submitting a waiting request is a server-side write (runs where ALLOW_WRITES is on).
        RETURN
    END

    # Mock: the practice TMR -0017 from H&S Co waits for the Supervisor. Elsewhere: the test's own TMR.
    IF    ${is_mock}
        ${row}=    Wait For Role Element    link    /^T[0-9]{6}-0017$/    within=main
    ELSE
        ${row}=    Wait For Role Element    link    ${own_number}    exact=${True}    within=main    timeout=20
    END
    ${number}=    Get Text    ${row}
    Click Element    ${row}
    ${peek}=    Wait For Role Element    dialog
    Click Role Element    button    Open    exact=${True}    within=${peek}
    Wait For Url Pattern    /protected/requests/[0-9]+$
    Verify Element Contains Text    main [data-slot="status-pill"]    Supervisor Review
    ${steps}=    Wait For Role Element    group    Next steps    exact=${True}    within=main
    Click Role Element    button    /^Submit/    within=${steps}
    ${dialog}=    Wait For Role Element    alertdialog    Submit ${number}?    exact=${True}
    Click Role Element    button    Submit    exact=${True}    within=${dialog}
    Verify Element Contains Text    main [data-slot="status-pill"]    Submitted|Acknowledged    is_regex=${True}

Checked Bin Should Be
    [Arguments]    ${text}
    ${bin}=    Wait For Role Element    combobox    Bin    exact=${True}    within=main
    ${checked}=    Execute Javascript    return arguments[0].selectedOptions[0]?.textContent.trim() || '';    ARGUMENTS    ${bin}
    Should Be Equal    ${checked}    ${text}

Check Wizard Holds Where And When Until Time Is Corrected
    [Documentation]    request-wizard-time-validation: a bad time keeps Next on Where and when with focus on the box
    ...                and its 00:00-23:59 hint; a corrected time moves on. Next writes nothing (wizard state only).
    [Arguments]    ${type}    ${field}    ${bad_time}    ${correction}    ${next_step}
    Open E2E Desktop Browser
    Open Wizard Where And When    ${type}
    ${input}=    Time Box    ${field}
    ${prefilled}=    Get Element Attribute    ${input}    value
    Should Not Be Empty    ${prefilled}    The ${field} time box starts empty.
    Fill Time Box    ${field}    ${bad_time}
    Click Role Element    textbox    Originator Comments    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Description Should Mention    ${input}    ${TIME_HINT}
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Where and when
    Wait Until Keyword Succeeds    10s    250ms    Time Box Should Be Focused    ${field}
    ${value}=    Get Element Attribute    ${input}    value
    Should Be Equal    ${value}    ${bad_time}
    Fill Time Box    ${field}    ${correction}
    IF    $field == 'Pickup/Departure'
        # Delivery stays 4 hours after the corrected pickup, as GLADM suggests. Its default was worked out from the
        # first pickup, and an account that enters times in its own zone (live: EST) can end up with it before pickup.
        ${delivery}=    Evaluate    '%02d%s' % ((int($correction[:2]) + 4) % 24, $correction[2:])
        Fill Time Box    Delivery/Destination    ${delivery}
    END
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    ${next_step}

Open Wizard Where And When
    [Documentation]    Opens the new-request wizard for a type, fills the phone on What and moves to Where and when.
    ...                Live: skips when the account cannot open the wizard.
    [Arguments]    ${type}
    Goto E2E App    protected/requests/new?type=${type}
    Skip If Wizard Denied    ${type}
    Wizard Heading Should Be    What
    Fill Role Element    textbox    /^Phone/    760-555-0123
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Where and when

Skip If Wizard Denied
    [Arguments]    ${type}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${state}=    Wait Until Keyword Succeeds    30s    500ms    Wizard Or Denied Should Show
    Skip If    $state == 'denied'    The live account cannot open the new ${type} wizard (GLADM shows its access-denied page).

Wizard Or Denied Should Show
    ${state}=    Execute Javascript
    ...    if (document.querySelector('[data-testid="wizard-heading"]')) return 'wizard';
    ...    const h = [...document.querySelectorAll('h1')].find((x) => /is not available to you|can.t open this page/.test(x.textContent || ''));
    ...    return h ? 'denied' : '';
    Should Not Be Empty    ${state}
    RETURN    ${state}

Time Box
    [Documentation]    The time half of a date-time field. Its name carries the zone: "<field> (Zulu), time, 24-hour",
    ...                or "<field> (local, PST), time, 24-hour" when the account enters times in its own zone
    ...                (entryZone.ts; the live account does). On a miss, fails listing the time boxes on the page.
    [Arguments]    ${field}
    ${name}=    Time Box Name    ${field}
    ${found}    ${el}=    Run Keyword And Ignore Error    Wait For Role Element    textbox    ${name}
    IF    $found == 'FAIL'
        ${names}=    Execute Javascript
        ...    return [...document.querySelectorAll('main input')].map((i) => i.getAttribute('aria-label') || '').filter((n) => /time/i.test(n));
        Fail    No "${field}" time box on ${field}'s step. Time boxes on the page: ${names}
    END
    RETURN    ${el}

Time Box Name
    [Arguments]    ${field}
    ${escaped}=    Evaluate    re.escape($field)    modules=re
    RETURN    /^${escaped} \\((Zulu|local[^)]*)\\), time, 24-hour$/

Fill Time Box
    [Arguments]    ${field}    ${text}
    Time Box    ${field}
    ${name}=    Time Box Name    ${field}
    Fill Role Element    textbox    ${name}    ${text}

Time Box Should Be Focused
    [Arguments]    ${field}
    ${name}=    Time Box Name    ${field}
    Verify Role Element Focused    textbox    ${name}    timeout=1

Description Should Mention
    [Documentation]    The element's accessible description (its aria-describedby text) contains the words.
    [Arguments]    ${element}    ${words}
    ${description}=    Execute Javascript
    ...    const ids = (arguments[0].getAttribute('aria-describedby') || '').split(/\\s+/).filter(Boolean);
    ...    return ids.map((id) => (document.getElementById(id) || {}).textContent || '').join(' ');
    ...    ARGUMENTS    ${element}
    Should Contain    ${description}    ${words}

Create Request Call Should Be Captured
    ${posts}=    Get Captured Fetch Requests    /transportation-requests    POST
    ${creates}=    Evaluate    [p for p in $posts if not p['url'].split('?')[0].endswith('/search')]
    Should Not Be Empty    ${creates}
    RETURN    ${creates}

# ==============================================================================
# made-by-me (shared steps: resources/e2e_shared_steps.resource)
# ==============================================================================
Open Own Draft TMR At Size
    [Documentation]    Opens the browser at a size and returns the id of a draft TMR the test may change. Mock: fixture
    ...                draft TMR 6013. Elsewhere (only where writes are allowed: the test calls Require Writable Target):
    ...                a new draft made through the wizard (Camp Horno to Twentynine Palms, one MRE line), remembered so
    ...                the test teardown deletes it. Other named arguments go to Open E2E Desktop Browser (local_user=...).
    [Arguments]    ${width}    ${height}    &{open}
    ${touch}=    Evaluate    int($width) < 768
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    &{open}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    6013
    Open Wizard Where And When    TMR
    Pick Wizard Option    /^Pickup\\/Departure Location/    Horno    /Camp Horno/
    Pick Wizard Option    /^Delivery\\/Destination Location/    Twentynine    /MCAGCC Twentynine Palms/
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Cargo
    Pick Wizard Option    Add cargo from the catalog    Meal    /^Meal, Ready-to-Eat/
    Click Role Element    button    Save draft    exact=${True}
    Wait For Url Pattern    /protected/requests/[0-9]+/edit
    Remember Created Record    request
    ${url}=    Get Location
    ${id}=    Evaluate    re.search(r'/protected/requests/([0-9]+)/edit', $url).group(1)    modules=re
    Log    Made draft TMR ${id} for this test.
    RETURN    ${id}

Open Own Long Cargo TMR
    [Documentation]    Opens the browser at 1440x900 and returns the id of a TMR with 60 cargo lines, "Repair parts kit 01"
    ...                to "60" (NSN 2530-01-400100 to -400159, quantity 1 to 60), as the mock's fixture TMR 6014 has. Off the
    ...                mock: the test's own draft (Open Own Draft TMR At Size), its one line copied 60 times through the API.
    ${id}=    Open Own Draft TMR At Size    1440    900
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    6014
    ${saved}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const url = base + '/transportation-requests/' + arguments[0];
    ...    (async () => {
    ...      const tmr = await (await fetch(url, {credentials: 'include'})).json();
    ...      const {id, ...line} = tmr.cargo[0];
    ...      const cargo = Array.from({length: 60}, (_, i) => ({...line, description: 'Repair parts kit ' + String(i + 1).padStart(2, '0') + ', NSN 2530-01-' + (400100 + i),
    ...        cargoQuantity: i + 1, weight: 100 + i * 10, length: 48, width: 40, height: 36}));
    ...      const res = await fetch(url, {method: 'PUT', credentials: 'include', headers: {'Content-Type': 'application/json'}, body: JSON.stringify({...tmr, cargo})});
    ...      const after = await (await fetch(url, {credentials: 'include'})).json();
    ...      return {status: res.status, text: res.ok ? '' : (await res.text()).slice(0, 300), lines: (after.cargo || []).length};
    ...    })().then(done, (e) => done({status: 0, text: String(e), lines: 0}));
    ...    ARGUMENTS    ${id}
    Should Be Equal As Integers    ${saved}[status]    200    Saving 60 cargo lines was refused: ${saved}[text]
    Should Be Equal As Integers    ${saved}[lines]    60
    RETURN    ${id}

Own Draft Number
    [Documentation]    The request number of the draft (the mock's 6013 is T……-0013), from the server.
    [Arguments]    ${id}
    ${number}=    Request Field    ${id}    requestNumber
    RETURN    ${number}

New Request Control
    [Documentation]    The Requests list's control that starts a new TMR: "New TMR", else "New request" (link or button).
    ${el}=    Execute Javascript
    ...    const all = [...document.querySelectorAll('main a, main button')].filter((e) => e.offsetParent !== null);
    ...    return all.find((e) => e.textContent.trim() === 'New TMR') || all.find((e) => /^New request$/.test(e.textContent.trim())) || null;
    Should Not Be Equal    ${el}    ${None}    The Requests list has no "New TMR" or "New request".
    RETURN    ${el}

Check Made By Me List
    [Documentation]    Owner 2026-10-19: Made by me lists the user's own requests with a plain note, whatever their unit.
    ...                Live: an account with no requests of its own has no rows to check.
    [Arguments]    ${width}    ${height}    ${touch}
    Open At Size    protected/requests?bin=mine    ${width}    ${height}
    Skip If Live Page Denied    Requests
    Verify Element Contains Text    [data-testid="made-by-me-note"]    whatever unit you are on now    timeout=30
    ${is_mock}=    Is Mock Mode
    ${has_rows}=    Run Keyword And Return Status    Wait Until Page Contains Element
    ...    css:main table tbody tr, main [role="row"], main li    timeout=20s
    IF    not ${is_mock} and not ${has_rows}
        Log    The live account has made no requests, so Made by me has no rows to check.    WARN
    ELSE
        Should Be True    ${has_rows}    Made by me shows no rows.
    END
    ${scroll}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${scroll} <= ${width}    The page is ${scroll}px wide on a ${width}px screen.

Check New Request Says Who You Are Submitting As
    [Arguments]    ${width}    ${height}    ${touch}
    Open At Size    protected/requests/new?type=TMR    ${width}    ${height}
    Skip If Live Page Denied    the new TMR form
    Verify Element Contains Text    [data-testid="submitting-as"]    You're submitting as:    timeout=30

# ==============================================================================
# requests-pages-bar
# ==============================================================================
Check Requests Paging Bar
    [Arguments]    ${height}
    Open At Size    protected/requests?type=TMR&sort=pickup&dir=asc&bin=all    1440    ${height}
    Skip If Live Page Denied    Requests
    ${has_row}=    Run Keyword And Return Status    Wait Until Page Contains Element    css:main table tbody tr a[href]    timeout=30s
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock} and not ${has_row}
        Skip    The live TMR list has no rows.
    END
    Should Be True    ${has_row}
    ${boxes}=    Execute Javascript
    ...    const main = document.querySelector('main#main-content'); main.scrollTo(0, 0);
    ...    const row = [...main.querySelectorAll('table tbody tr')].find((tr) => tr.querySelector('a[href]')), pages = document.querySelector('nav[aria-label="Pages"]');
    ...    const r = row.getBoundingClientRect(), m = main.getBoundingClientRect(), p = pages ? pages.getBoundingClientRect() : {height: 0};
    ...    const link = row.querySelector('a[href]'); const lb = link.getBoundingClientRect();
    ...    const hit = document.elementFromPoint(lb.left + lb.width / 2, lb.top + lb.height / 2);
    ...    return {rowTop: r.top, rowBottom: r.bottom, mainBottom: m.bottom, pagesHeight: p.height, clickable: !!hit && link.contains(hit), canScroll: main.scrollHeight - main.clientHeight};
    IF    int($height) == 840 and ${is_mock}
        # The reporter's case: the row is on screen, and a bar stuck to the foot would cover its lower part.
        Should Be True    ${boxes}[rowTop] < ${boxes}[mainBottom]
        Should Be True    ${boxes}[rowBottom] > ${boxes}[mainBottom] - ${boxes}[pagesHeight]
    END
    Should Be True    ${boxes}[clickable]    A click on the first request's link lands on something laid over it.
    IF    ${boxes}[canScroll] < 500
        IF    ${is_mock}
            Fail    The mock list is too short to scroll 500px.
        END
        Log    The live list scrolls only ${boxes}[canScroll]px, so the stuck bar further down is not checked.    WARN
        RETURN
    END
    Execute Javascript    document.querySelector('main#main-content').scrollTo(0, 500);
    Wait Until Keyword Succeeds    10s    250ms    Element Attribute Value Should Be    css:nav[aria-label="Pages"]    data-docked    ${EMPTY}
    ${stuck}=    Execute Javascript
    ...    const p = document.querySelector('nav[aria-label="Pages"]').getBoundingClientRect(), m = document.querySelector('main#main-content').getBoundingClientRect();
    ...    return Math.round(p.bottom) - Math.round(m.bottom);
    Should Be True    abs(${stuck}) <= 1    The stuck paging bar ends ${stuck}px from the foot of the page area.

# ==============================================================================
# request-correlation-number
# ==============================================================================
Check Message Correlation Number
    [Documentation]    CLC2S C253: optional Message correlation number on What, under More details, 40 characters at most,
    ...                kept when going on and back. Nothing is saved (wizard only).
    [Arguments]    ${width}    ${height}
    Open At Size    protected/requests/new?type=TMR    ${width}    ${height}
    Skip If Live Page Denied    the new TMR form
    Wizard Heading Should Be    What
    Open More Details For    textbox    /^Message correlation number/
    ${box}=    Wait For Role Element    textbox    /^Message correlation number/
    Element Attribute Value Should Be    ${box}    maxlength    40
    Fill Role Element    textbox    /^Message correlation number/    MSG-2026-1202-017
    Fill Phone If Empty
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Where and when
    Click Role Element    button    Back    exact=${True}
    Wizard Heading Should Be    What
    Open More Details For    textbox    /^Message correlation number/
    ${box}=    Wait For Role Element    textbox    /^Message correlation number/
    ${value}=    Get Element Attribute    ${box}    value
    Should Be Equal    ${value}    MSG-2026-1202-017

# ==============================================================================
# request-phase
# ==============================================================================
Check Phase On A New TMR
    [Documentation]    R392: Phase on What under More details, the picked exercise's phases first, kept going on and back.
    ...                Mock: Steel Knight 26 lists Deploy (used for it) then Redeploy. Live: the first exercise and phase
    ...                offered. Nothing is saved (wizard only).
    [Arguments]    ${width}    ${height}
    Open At Size    protected/requests/new?type=TMR    ${width}    ${height}
    Skip If Live Page Denied    the new TMR form
    Wizard Heading Should Be    What
    Open More Details For    combobox    Phase
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Fill Role Element    combobox    Exercise    Steel    exact=${True}
        Click Role Element    option    Steel Knight 26    exact=${True}
    ELSE
        Click Role Element    combobox    Exercise    exact=${True}
        ${has_exercise}=    Run Keyword And Return Status    Wait For Role Element    option    timeout=5
        IF    ${has_exercise}
            ${exercise}=    Wait For Role Element    option
            ${exercise_name}=    Get Text    ${exercise}
            Click Element    ${exercise}
            Log    Live: picked exercise ${exercise_name}.
        ELSE
            Press Key Combo    Tab
            Log    Live: no exercise is offered, so the phases are checked without one.    WARN
        END
    END
    Click Role Element    combobox    Phase    exact=${True}
    ${list}=    Wait For Role Element    listbox    Phase suggestions    exact=${True}
    ${options}=    Get Role Elements Text    option    within=${list}
    IF    ${is_mock}
        Should Be Equal As Integers    ${{len($options)}}    2
        Should Match Regexp    ${options}[0]    ^Deploy\\s*Used for Steel Knight 26$
        Should Be Equal    ${options}[1]    Redeploy
        ${pick}=    Set Variable    Redeploy
    ELSE
        Skip If    not $options    The live Phase list offers no phases.
        ${pick}=    Evaluate    re.split(r'\\s*Used for ', $options[-1])[0].strip()    modules=re
    END
    Click Role Element    option    /^${pick}/    within=${list}
    ${box}=    Wait For Role Element    combobox    Phase    exact=${True}
    Wait Until Keyword Succeeds    5s    250ms    Element Attribute Value Should Be    ${box}    value    ${pick}
    Fill Phone If Empty
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Where and when
    Click Role Element    button    Back    exact=${True}
    Wizard Heading Should Be    What
    Open More Details For    combobox    Phase
    ${box}=    Wait For Role Element    combobox    Phase    exact=${True}
    Element Attribute Value Should Be    ${box}    value    ${pick}
    Page Should Not Scroll Sideways

Check Phase Changed With Edit
    [Arguments]    ${width}    ${height}
    ${id}=    Open Own Draft TMR At Size    ${width}    ${height}
    Goto E2E App    protected/requests/${id}/edit
    Wizard Heading Should Be    What
    Open More Details For    combobox    Phase
    ${box}=    Wait For Role Element    combobox    Phase    exact=${True}
    Element Attribute Value Should Be    ${box}    value    ${EMPTY}
    Fill Role Element    combobox    Phase    deploy    exact=${True}
    Press Key Combo    Tab
    Wait Until Keyword Succeeds    5s    250ms    Element Attribute Value Should Be    ${box}    value    Deploy
    Click Role Element    button    Save draft    exact=${True}
    Click Element    css:[data-testid="wizard-view-request"]
    Click Role Element    tab    /^Comments & history/
    ${history}=    Wait For Role Element    list    History    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Contain    ${history}    Phase changed from No phase to Deploy by
    Click Role Element    tab    Details    exact=${True}
    Verify Element Contains Text    [role="tabpanel"]    Deploy

# ==============================================================================
# requests-wp111
# ==============================================================================
Check Quick Look Past Due And Search Hint
    [Documentation]    #838, #840, #842: the request number opens the quick look (the list stays), Open goes to the request,
    ...                Past due and the search hint are on the list (on a phone Past due is under Filters).
    [Arguments]    ${width}    ${height}    ${touch}
    Open At Size    protected/requests?bin=all    ${width}    ${height}
    Skip If Live Page Denied    Requests
    ${search}=    Wait For Role Element    searchbox    within=main    timeout=30
    # The current build searches subjects too; an older one (live) says "Number, item, place, unit, POC, date".
    ${placeholder}=    Get Element Attribute    ${search}    placeholder
    Should Match Regexp    ${placeholder}    ^Number, (subject, )?item, place, unit, POC, date$
    ${is_mock}=    Is Mock Mode
    ${has_number}=    Run Keyword And Return Status    Wait For Role Element    link    ${REQUEST_NUMBER}    within=main    timeout=30
    IF    not ${is_mock} and not ${has_number}
        Skip    The live request list shows no requests.
    END
    ${number}=    Wait For Role Element    link    ${REQUEST_NUMBER}    within=main
    ${request_number}=    Get Text    ${number}
    ${href}=    Get Element Attribute    ${number}    href
    # On a phone or tablet the sticky paging bar can cover the first row: bring it to the middle first.
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', behavior: 'instant'});    ARGUMENTS    ${number}
    Click Element    ${number}
    ${peek}=    Wait For Role Element    dialog
    Verify Role Element Visible    button    Open    within=${peek}
    Location Should Contain    /protected/requests?
    Settle Animations
    Click Role Element    button    Open    exact=${True}    within=${peek}
    ${path}=    Evaluate    __import__('urllib.parse').parse.urlparse($href).path
    Wait For Url Pattern    ${path}$
    Verify Role Element Visible    heading    ${request_number}    exact=${True}    level=1    within=main    timeout=30
    Goto E2E App    protected/requests?bin=all
    IF    ${touch}
        Click Role Element    button    /^Filters/    within=main
    END
    ${late}=    Wait For Role Element    button    Past due    exact=${True}
    Install Runtime Error Monitors
    Clear Runtime Monitors
    # Click Role Element waits for the Filters sheet to stop sliding (a plain click hit the sheet's edge on a phone).
    Click Role Element    button    Past due    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Element Attribute Value Should Be    ${late}    aria-pressed    true
    # #1450 (Dec 2026): Past due searches the user's unit tree only, never every unit's Reviewed pool. Live may run an
    # older build that sends no unitTreeOnly: it is checked on mock and local.
    ${is_live}=    Is Live Mode
    IF    not ${is_live}
        Wait Until Keyword Succeeds    10s    250ms    Past Due Search Should Keep To The Unit Tree
    END
    IF    ${touch}
        Press Key Combo    Escape
    END
    IF    ${is_live}
        # Current: "of your unit and the units below it"; older builds: "you can see" or "of your unit".
        Verify Element Contains Text    main    (?m)^Past due: requests (of your unit|you can see)    is_regex=${True}
    ELSE
        Verify Element Contains Text    main    (?m)^Past due: requests of your unit and the units below it    is_regex=${True}
    END

Past Due Search Should Keep To The Unit Tree
    ${searches}=    Get Captured Fetch Requests    /transportation-requests/search    POST
    ${tree}=    Evaluate    [s for s in $searches if s.get('body') and json.loads(s['body']).get('unitTreeOnly') is True]    modules=json
    Should Not Be Empty    ${tree}    No POST /transportation-requests/search with unitTreeOnly: true after Past due: ${searches}

Check Pickup Passed Pill
    [Documentation]    #828: a request still In Review after its pickup time says Pickup passed. Mock: TMR 6001's pickup is
    ...                moved an hour back through the mock API, as the server would list it once that time has gone by.
    ...                Elsewhere: a draft TMR the test makes is saved Submitted with its pickup an hour back (Submitted
    ...                waits for a decision as In Review does).
    [Arguments]    ${width}    ${height}    ${touch}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${id}    ${waiting}    ${status}=    Set Variable    6001    40    ${NONE}
        Open At Size    protected/requests?bin=all    ${width}    ${height}
    ELSE
        ${id}=    Open Own Draft TMR At Size    ${width}    ${height}
        ${waiting}    ${status}=    Set Variable    30    ${{ {'id': 30, 'name': 'Submitted'} }}
        Goto E2E App    protected/requests?bin=all
    END
    Verify Role Element Visible    link    ${REQUEST_NUMBER}    within=main    timeout=30
    ${saved}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const url = base + '/transportation-requests/' + arguments[0], status = arguments[1];
    ...    (async () => {
    ...      const tmr = await (await fetch(url, {credentials: 'include'})).json();
    ...      const hour = 3600 * 1000;
    ...      const res = await fetch(url, {method: 'PUT', credentials: 'include', headers: {'Content-Type': 'application/json'},
    ...        body: JSON.stringify({...tmr, ...(status ? {status} : {}), pickupDateTime: new Date(Date.now() - hour).toISOString(), deliveryDateTime: new Date(Date.now() + 24 * hour).toISOString()})});
    ...      const text = await res.text(); let after = {}; try { after = JSON.parse(text); } catch (e) {}
    ...      return {status: res.status, text: text.slice(0, 300), after: after.status && after.status.id, number: tmr.requestNumber};
    ...    })().then(done, (e) => done({error: String(e)}));
    ...    ARGUMENTS    ${id}    ${status}
    Should Be Equal As Integers    ${saved}[status]    200    Saving the pickup an hour back was refused: ${saved}[text]
    Should Be Equal As Integers    ${saved}[after]    ${waiting}
    Click Role Element    button    Refresh    within=main
    ${pill}=    Set Variable    xpath://main//*[self::tr or self::li][.//a[normalize-space()='${saved}[number]']]//*[@data-past-due]
    Wait Until Keyword Succeeds    15s    250ms    Element Text Should Be    ${pill}    Pickup passed
    ${title}=    Get Element Attribute    ${pill}    title
    Should Match Regexp    ${title}    ^The pickup time has passed
    Scroll Element Into View    ${pill}
    ${pill_element}=    Get WebElement    ${pill}
    Verify Element Top In Viewport    ${pill_element}

Check Back In The Request Form
    [Documentation]    #842: the browser's Back inside the request form moves to the step before; on the first step it asks
    ...                "Leave this TMR?" (Stay keeps the form; Leave goes back to Requests). Nothing is saved.
    [Arguments]    ${width}    ${height}    ${touch}
    Open At Size    protected/requests?type=TMR    ${width}    ${height}
    Skip If Live Page Denied    Requests
    # "New TMR" on the TMR list; an older build (live) has one "New request" control, a link or a button.
    ${new}=    Wait Until Keyword Succeeds    30s    500ms    New Request Control
    Click Element    ${new}
    ${step}=    Set Variable    css:[data-testid="wizard-step"]
    Wait Until Keyword Succeeds    20s    250ms    Element Text Should Match    ${step}    Step 1 of 5: What
    ${poc}=    Wait For Role Element    combobox    /Point of contact/
    ${poc_value}=    Get Element Attribute    ${poc}    value
    Should Not Be Empty    ${poc_value}    Step 1 did not fill the point of contact.
    Fill Phone If Empty
    Click Role Element    button    Next    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Element Text Should Match    ${step}    Step 2 of 5: Where and when
    Execute Javascript    history.back();
    Wait Until Keyword Succeeds    10s    250ms    Element Text Should Match    ${step}    Step 1 of 5: What
    Execute Javascript    history.forward();
    Wait Until Keyword Succeeds    10s    250ms    Element Text Should Match    ${step}    Step 2 of 5: Where and when
    Execute Javascript    history.back();
    Wait Until Keyword Succeeds    10s    250ms    Element Text Should Match    ${step}    Step 1 of 5: What
    Execute Javascript    history.back();
    ${ask}=    Wait For Role Element    alertdialog    Leave this TMR?    exact=${True}
    Click Role Element    button    Stay    exact=${True}    within=${ask}
    Verify Role Element Hidden    alertdialog
    Location Should Contain    /protected/requests/new
    Element Text Should Match    ${step}    Step 1 of 5: What
    Execute Javascript    history.back();
    ${ask}=    Wait For Role Element    alertdialog    Leave this TMR?    exact=${True}
    Click Role Element    button    Leave    exact=${True}    within=${ask}
    Wait For Url Pattern    /protected/requests(\\?|$)

# ==============================================================================
# template-empty-next-step
# ==============================================================================
Open New Request From Template
    [Arguments]    ${width}    ${height}    ${type}=TMR    ${no_requests}=${False}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}    roles=["GENERALUSER"]
        IF    ${no_requests}
            Set LocalStorage On Init    gladm.mock.noRequestsYet    ${type}
        END
    ELSE IF    ${no_requests}
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}    local_user=${LOCAL_NO_REQUESTS_USER}
    ELSE
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}
    END
    Goto E2E App    protected/transportation/requests/add?type=${type}
    Skip If Live Page Denied    the new ${type} form
    ${picker}=    Wait For Role Element    combobox    /Pick one of your ${type}s to copy/    within=main    timeout=30
    RETURN    ${picker}

Check Template Picker Lists Recent TMRs
    [Documentation]    Walk 29 Nov U7: with nothing typed the picker lists the user's own TMRs; picking one copies it into
    ...                the form (nothing is saved). "Check the number or place" is only for typed text with no match.
    [Arguments]    ${width}    ${height}
    ${picker}=    Open New Request From Template    ${width}    ${height}
    # On a phone the sticky Next bar can cover the box: bring it to the middle of the screen first.
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', behavior: 'instant'});    ARGUMENTS    ${picker}
    Click Element    ${picker}
    ${is_mock}=    Is Mock Mode
    ${has_options}=    Run Keyword And Return Status    Wait For Role Element    option    within=[role="listbox"]    timeout=15
    Page Should Not Contain    Check the number or place
    IF    not ${is_mock} and not ${has_options}
        # Live: an account with no TMRs of its own must be told so, with the way on.
        Wait Until Page Contains    ${TEMPLATE_NONE_YET}
        Log    The live account has no TMRs of its own; checked the "none yet" message instead.    WARN
        RETURN
    END
    Should Be True    ${has_options}    The template picker lists nothing with nothing typed.
    Click Role Element    option    within=[role="listbox"]
    Verify Element Contains Text    [data-testid="start-from-message"]    ^Copied    is_regex=${True}

Check Template Picker With No TMRs
    [Arguments]    ${width}    ${height}
    ${picker}=    Open New Request From Template    ${width}    ${height}    no_requests=${True}
    Click Element    ${picker}
    Wait Until Page Contains    ${TEMPLATE_NONE_YET}
    Page Should Not Contain    Check the number or place
    Fill Role Element    combobox    /Pick one of your TMRs to copy/    zzz    within=main
    Wait Until Page Contains    None of your TMRs match. Check the number or place.
    Page Should Not Contain    ${TEMPLATE_NONE_YET}

# ==============================================================================
# line-items-rrn
# ==============================================================================
Line Items Table Should Have Rows
    ${table}=    Wait For Role Element    table    Line items    exact=${True}    timeout=30
    ${rows}=    Get Element Count    css:main table tbody tr
    RETURN    ${rows}

Line Items Cells
    [Documentation]    Column texts of every body row, by heading (Request type, RRN, Cargo type...).
    ${rows}=    Execute Javascript
    ...    const t = document.querySelector('main table'); if (!t) return [];
    ...    const heads = [...t.querySelectorAll('thead th')].map((h) => h.textContent.replace(/\\s*Sort (ascending|descending)\\s*$/, '').trim());
    ...    return [...t.querySelectorAll('tbody tr')].map((tr) => Object.fromEntries([...tr.querySelectorAll('td')].map((td, i) => [heads[i] || String(i), td.innerText.trim()])));
    RETURN    ${rows}

Check Line Items Search By RRN And Cargo Type
    [Documentation]    #364: Line items searches by RRN and Cargo type and lists each line's Line, RRN and Cargo type.
    Open At Size    protected/requests/line-items    1440    900
    Skip If Live Page Denied    Requests › Line items
    ${is_mock}=    Is Mock Mode
    ${count}=    Line Items Table Should Have Rows
    IF    not ${is_mock} and ${count} == 0
        Skip    The live Line items list is empty.
    END
    ${heads}=    Get Role Elements Text    columnheader    within=main table
    ${heads}=    Evaluate    [re.sub(r'\\s*Sort (ascending|descending)\\s*$', '', h).strip() for h in $heads]    modules=re
    FOR    ${name}    IN    Request    Request type    Line    Description    RRN    Cargo type
        List Should Contain Value    ${heads}    ${name}
    END
    IF    ${is_mock}
        ${rrn}=    Set Variable    rr-26
    ELSE
        ${cells}=    Line Items Cells
        ${with_rrn}=    Evaluate    [c for c in $cells if c.get('RRN', '').strip() not in ('', '—', '–', '-')]
        IF    not $with_rrn
            Log    No live line has an RRN, so the RRN search is not checked.    WARN
            RETURN
        END
        ${first}=    Set Variable    ${with_rrn}[0]
        ${rrn}=    Evaluate    $first['RRN'][:5].lower()
    END
    ${form}=    Wait For Role Element    search    Search line items    exact=${True}
    Fill Role Element    textbox    RRN (Rapid Request Number)    ${rrn}    exact=${True}    within=${form}
    Wait For Url Pattern    rrn=${rrn}
    IF    ${is_mock}
        Wait Until Page Contains    1–1 of 1
        ${row}=    Set Variable    css:main table tbody tr:first-child
        Element Should Contain    ${row}    Small arms ammunition, palletized
        Element Should Contain    ${row}    RR-26-0417
        Element Should Contain    ${row}    Standard Pallet
        ${cells}=    Line Items Cells
        Should Be Equal    ${cells}[0][Request type]    TMR
        Should Be Equal    ${cells}[0][Line]    1
        Select From List By Label    xpath://*[@role="search"]//select[@aria-label="Cargo type" or @id=//label[normalize-space()="Cargo type"]/@for]    Standard Pallet
        Wait Until Page Contains    1–1 of 1
        Select From List By Label    xpath://*[@role="search"]//select[@aria-label="Cargo type" or @id=//label[normalize-space()="Cargo type"]/@for]    Bulk Fuel
        Verify Role Element Visible    heading    No line items    exact=${True}
    ELSE
        # Live: every line left has that RRN text, and its own cargo type keeps it.
        Wait Until Keyword Succeeds    15s    500ms    Every Line Item RRN Should Contain    ${rrn}
        ${cells}=    Line Items Cells
        ${type}=    Set Variable    ${cells}[0][Cargo type]
        IF    $type not in ('', '—', '–', '-')
            Select From List By Label    xpath://*[@role="search"]//select[@aria-label="Cargo type" or @id=//label[normalize-space()="Cargo type"]/@for]    ${type}
            Wait Until Keyword Succeeds    15s    500ms    Every Line Item Should Have    Cargo type    ${type}
        END
    END

Every Line Item RRN Should Contain
    [Arguments]    ${text}
    ${cells}=    Line Items Cells
    Should Not Be Empty    ${cells}
    FOR    ${c}    IN    @{cells}
        Should Contain    ${c}[RRN]    ${text}    ignore_case=${True}
    END

Every Line Item Should Have
    [Arguments]    ${column}    ${value}
    ${cells}=    Line Items Cells
    Should Not Be Empty    ${cells}
    FOR    ${c}    IN    @{cells}
        Should Be Equal    ${c}[${column}]    ${value}
    END

Select Line Items Request Type
    [Arguments]    ${type}
    Select From List By Value    xpath://*[@role="search"]//select[@aria-label="Request type" or @id=//label[normalize-space()="Request type"]/@for]    ${type}

Check Line Items Filter By Request Type
    [Documentation]    #420: filter by the type of request the line is on, kept in the address (rtype=).
    Open At Size    protected/requests/line-items    1440    900
    Skip If Live Page Denied    Requests › Line items
    ${count}=    Line Items Table Should Have Rows
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock} and ${count} == 0
        Skip    The live Line items list is empty.
    END
    Select Line Items Request Type    TMR
    Wait For Url Pattern    rtype=TMR
    ${state}=    Wait Until Keyword Succeeds    15s    500ms    Line Items State Should Settle
    IF    ${is_mock} or $state == 'rows'
        Wait Until Keyword Succeeds    15s    500ms    Every Line Item Should Have    Request type    TMR
    END
    Select Line Items Request Type    LSR
    Wait For Url Pattern    rtype=LSR
    IF    ${is_mock}
        Verify Role Element Visible    heading    No line items    exact=${True}
    ELSE
        ${state}=    Wait Until Keyword Succeeds    15s    500ms    Line Items State Should Settle
        IF    $state == 'rows'
            Wait Until Keyword Succeeds    15s    500ms    Every Line Item Should Have    Request type    LSR
        END
    END

Line Items State Should Settle
    ${state}=    Execute Javascript
    ...    if ([...document.querySelectorAll('main h2, main h3')].some((h) => h.textContent.trim() === 'No line items')) return 'empty';
    ...    return document.querySelector('main table tbody tr, main ul li') ? 'rows' : '';
    Should Not Be Empty    ${state}
    RETURN    ${state}

Check Line Items By Request Type On A Phone
    Open At Size    protected/requests/line-items?rtype=LSR    390    844
    Skip If Live Page Denied    Requests › Line items
    ${select}=    Set Variable    xpath://*[@role="search"]//select[@aria-label="Request type" or @id=//label[normalize-space()="Request type"]/@for]
    Wait Until Keyword Succeeds    15s    250ms    List Selection Should Be    ${select}    LSR
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Verify Role Element Visible    heading    No line items    exact=${True}
    END
    Select From List By Value    ${select}    TMR
    Wait For Url Pattern    rtype=TMR
    ${state}=    Wait Until Keyword Succeeds    20s    500ms    Line Items State Should Settle
    IF    ${is_mock} or $state == 'rows'
        Verify Element Contains Text    main    (?m)^1–[0-9,]+ of [0-9,]+    is_regex=${True}
    END
    Page Should Not Scroll Sideways

# ==============================================================================
# cargo-report-filters
# ==============================================================================
Trip Count
    ${text}=    Execute Javascript
    ...    const el = [...document.querySelectorAll('main *')].find((e) => e.children.length === 0 && /^[0-9,]+ trips?$/.test(e.textContent.trim()));
    ...    return el ? el.textContent.trim() : '';
    Should Not Be Empty    ${text}
    RETURN    ${text}

Trip Count Should Be
    [Arguments]    ${expected}
    ${text}=    Trip Count
    Should Be Equal    ${text}    ${expected}

Trip Count Should Not Be
    [Arguments]    ${before}
    ${text}=    Trip Count
    Should Not Be Equal    ${text}    ${before}

Check Cargo Report Filters
    [Documentation]    #360: Filters on Unit cargo, fuel and mileage narrow the rows and totals and go in the address; rank
    ...                takes several values; Clear filters brings every trip back; the search box finds MOS. Mock: the two
    ...                trips of 1-2 Oct 2026. Live: the account's report for its default range.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open At Size    protected/reports/unit-cargo-fuel-mileage?range=custom&from=2026-10-01&to=2026-10-05    1440    900
    ELSE
        Open At Size    protected/reports/unit-cargo-fuel-mileage    1440    900
        Skip If Live Page Denied    Unit cargo, fuel and mileage
    END
    ${all}=    Wait Until Keyword Succeeds    30s    500ms    Trip Count
    IF    ${is_mock}
        Should Be Equal    ${all}    2 trips
    ELSE
        ${n}=    Evaluate    int($all.split()[0].replace(',', ''))
        Skip If    ${n} < 2    The live report has ${all} for its range, too few to see a filter narrow it.
    END
    Click Role Element    button    Filters    exact=${True}
    ${panel}=    Wait For Role Element    region    Trip filters    exact=${True}
    IF    ${is_mock}
        Click Role Element    checkbox    Cpl    exact=${True}    within=${panel}
        Wait Until Keyword Succeeds    10s    250ms    Trip Count Should Be    1 trip
        Wait Until Page Contains    Rank: Cpl: 60 miles
        Click Role Element    checkbox    Sgt    exact=${True}    within=${panel}
        Wait Until Keyword Succeeds    10s    250ms    Trip Count Should Be    2 trips
        Select From List By Label    xpath://*[@role="region"][@aria-label="Trip filters"]//select[@aria-label="Master Log type" or @id=//label[normalize-space()="Master Log type"]/@for]    Field
        Wait Until Keyword Succeeds    10s    250ms    Trip Count Should Be    1 trip
        Element Should Contain    css:main table    M-26-0102
        Verify Role Element Visible    button    Filters (2 on)    exact=${True}
        Wait For Url Pattern    mlt=Field
    ELSE
        # Live: tick the first rank offered; the count changes (or stays when every trip has that rank) and the
        # Filters button says one is on.
        ${ranks}=    Count Role Elements    checkbox    within=${panel}
        Skip If    ${ranks} == 0    The live Trip filters offer no checkboxes.
        Click Role Element    checkbox    within=${panel}
        Wait Until Keyword Succeeds    10s    250ms    Verify Role Element Visible    button    /^Filters \\(1 on\\)$/
        ${narrowed}=    Trip Count
        Log    Live: ${all} before, ${narrowed} with one rank ticked.
    END
    Click Role Element    button    Clear filters    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Trip Count Should Be    ${all}
    IF    ${is_mock}
        Fill Role Element    searchbox    /Vehicle, mission or driver/    3531
        Wait Until Keyword Succeeds    10s    250ms    Trip Count Should Be    1 trip
        Element Should Contain    css:main table    M-26-0101
    ELSE
        # Live: the general search with a mission number from the table narrows the trips.
        ${mission}=    Execute Javascript
        ...    const m = (document.querySelector('main table') || {innerText: ''}).innerText.match(/M-\\d{2}-\\d{4}/); return m ? m[0] : '';
        IF    $mission
            Fill Role Element    searchbox    /Vehicle, mission or driver/    ${mission}
            Wait Until Keyword Succeeds    10s    250ms    Element Should Contain    css:main table    ${mission}
        END
    END

# ==============================================================================
# requests-forward-suggestions
# ==============================================================================
Check Forward Goes To Next Higher UMCC
    [Documentation]    Forward is for "my unit cannot support it": the TMR goes to the next higher UMCC, already chosen, and
    ...                nowhere else. The field holds that unit and says so; typing another unit's name finds nothing.
    ...                The dialog is never confirmed.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open At Size    protected/requests/6005    1440    900
    ELSE
        Open At Size    protected/requests?type=TMR    1440    900
        Skip If Live Page Denied    Requests
        ${id}=    First Submitted TMR Offering Forward
        Skip If    $id is None    No Submitted TMR (of the first 100) offers this account Forward.
        Goto E2E App    protected/requests/${id}
    END
    Verify Role Element Visible    heading    level=1    within=main    timeout=30
    Click Role Element    button    /^More actions for /    within=main
    Click Role Element    menuitem    /^Forward/
    ${dialog}=    Wait For Role Element    alertdialog    /^Forward .* to another unit\\?$/
    # The menu hands the focus back as it goes; wait for that before using the field.
    Wait Until Page Does Not Contain Element    css:[role="menu"]
    ${unit}=    Wait For Role Element    combobox    /Forward to/    within=${dialog}
    IF    ${is_mock}
        Wait Until Keyword Succeeds    10s    250ms    Element Attribute Value Should Be    ${unit}    value    1st Distribution Support Battalion
    END
    ${higher}=    Get Element Attribute    ${unit}    value
    IF    not $higher and not ${is_mock}
        Click Role Element    button    Cancel    exact=${True}    within=${dialog}
        Skip    This build's Forward chooses no unit (the request-flow Forward, next higher UMCC only, is not deployed here).
    END
    Should Not Be Empty    ${higher}    Forward to has no unit chosen.
    Description Should Mention    ${unit}    next higher UMCC, ${higher}
    # Typing finds no other unit.
    Clear Element Text    ${unit}
    Press Keys    ${unit}    Littoral
    Sleep    1s    Give the field time to look the name up.
    ${others}=    Count Role Elements    option    /Littoral Distribution Company/
    Should Be Equal As Integers    ${others}    0    Forward to offered another unit.
    # Never forwarded: the dialog is closed.
    Click Role Element    button    Cancel    exact=${True}    within=${dialog}

First Submitted TMR Offering Forward
    [Documentation]    The id of the first Submitted TMR (status 30) whose workflow offers this account FORWARD, or None.
    ...                GETs only: the list, then each request's workflow.
    ${id}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const get = async (path) => { const r = await fetch(base + path, {credentials: 'include'}); return r.ok ? r.json() : null; };
    ...    (async () => {
    ...      const page = await get('/transportation-requests?type=TMR&status=30&view=list&page=0&size=100');
    ...      for (const row of (page && page.results) || []) {
    ...        const wf = await get('/transportation-requests/' + row.id + '/workflow');
    ...        if (wf && (wf.actions || []).some((a) => (a.action || a) === 'FORWARD')) return row.id;
    ...      }
    ...      return null;
    ...    })().then(done, () => done(null));
    RETURN    ${id}

# ==============================================================================
# load-citations, requester-a-driver, load-dialog-pickers (missions)
# ==============================================================================
Check Load Citations
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open At Size    protected/missions/7005    ${width}    ${height}
    ELSE
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}
        ${writable}=    Writes Allowed
        IF    $TARGET == 'local' and ${writable}
            # The local seed has no citations: give a driver on one of the unit's Awaiting Approval missions one.
            ${mission}=    Cite A Driver On An Awaiting Approval Mission
            Goto E2E App    protected/missions/${mission}
        ELSE
            Open First Listed Mission Where
            ...    return !!document.querySelector('main [title^="Driver has "][title$=" on record"]') && [...document.querySelectorAll('main button')].some((b) => b.textContent.trim() === 'Approve mission');
            ...    a driver citation chip and Approve mission
        END
    END
    ${chip}=    Set Variable    css:main [title^="Driver has "][title$=" on record"]
    Wait Until Element Is Visible    ${chip}    timeout=30s
    ${title}=    Get Element Attribute    ${chip}    title
    ${chip_text}=    Get Text    ${chip}
    IF    ${is_mock}
        Should Be Equal    ${title}    Driver has 1 citation on record
        Should Be Equal    ${chip_text}    1 citation
    ELSE
        Should Match Regexp    ${chip_text}    ^[0-9]+ citations?$
    END
    Click Role Element    button    Approve mission    exact=${True}    within=main
    Wait For Role Element    alertdialog
    # The dialog opens on "Getting the defaults…" and is drawn again once the loads are read: find it again after.
    ${check}=    Wait For Role Element    group    Check before approval    exact=${True}    timeout=20
    ${dialog}=    Wait For Role Element    alertdialog
    ${items}=    Get Role Elements Text    listitem    within=${check}
    IF    ${is_mock}
        Should Be Equal As Integers    ${{len($items)}}    1
        Should Match Regexp    ${items}[0]    ^M-1005-01: Driver .+ has 1 citation\\.$
    ELSE
        ${cited}=    Evaluate    [i for i in $items if re.search(r'Driver .+ has [0-9]+ citations?\\.$', i)]    modules=re
        Should Not Be Empty    ${cited}    Check before approval does not list the driver's citations: ${items}
    END
    Element Should Contain    ${check}    This does not stop the approval.
    Verify Role Element Visible    button    Approve mission    exact=${True}    within=${dialog}
    Dialog Should Fit The Screen    ${dialog}    ${width}
    # Never approved: the dialog is closed.
    Press Key Combo    Escape

Cite A Driver On An Awaiting Approval Mission
    [Documentation]    Local, writes allowed: finds an Awaiting Approval mission of the signed-in user's unit with a driver on
    ...                a load, gives that driver a Traffic citation (as Safety › Citations › New does), keeps its id in
    ...                ${TEMP_CITATION_ID} for Delete Temporary Citation, and returns the mission's id.
    ${reply}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const get = async (path) => { const r = await fetch(base + path, {credentials: 'include'}); return r.ok ? r.json() : null; };
    ...    (async () => {
    ...      const unit = (await get('/user')).unit.id;
    ...      const page = await get('/missions?page=0&size=200');
    ...      const waiting = ((page && page.results) || []).filter((m) => m.status && m.status.id === 230 && m.organization && m.organization.id === unit);
    ...      for (const m of waiting) {
    ...        const loads = await get('/missions/' + m.id + '/loads');
    ...        const load = ((loads && loads.results) || []).find((l) => l.driver && l.driver.id);
    ...        if (!load) continue;
    ...        const body = {personnelId: load.driver.id, unitId: load.organization ? load.organization.id : unit, citationTypeId: 1, citationDate: new Date().toISOString(), comments: 'E2E test: a citation for the load citations check; the test deletes it.'};
    ...        const res = await fetch(base + '/citations', {method: 'POST', credentials: 'include', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(body)});
    ...        const id = Number((res.headers.get('Location') || '').split('/').pop());
    ...        if (!res.ok || !id) return {mission: null, text: res.status + ' ' + (await res.text()).slice(0, 300)};
    ...        return {mission: m.id, citation: id, text: ''};
    ...      }
    ...      return {mission: null, text: 'no Awaiting Approval mission of unit ' + unit + ' has a driver on a load'};
    ...    })().then(done, (e) => done({mission: null, text: String(e)}));
    IF    $reply['mission'] is None    Skip    Could not set up a cited driver: ${reply}[text]
    Set Test Variable    ${TEMP_CITATION_ID}    ${reply}[citation]
    Log    Gave a driver on mission ${reply}[mission] citation ${reply}[citation] for this test.
    RETURN    ${reply}[mission]

Point A Planning Mission's A-Driver TMR At My Unit
    [Documentation]    Local, writes allowed: finds an In-Planning mission with a TMR whose originating (or requesting) unit
    ...                provides the A-driver, makes that unit the signed-in user's own (whose platoons have licensed, free
    ...                Marines) and checks the mission now offers some. The TMR and its old unit go in ${A_DRIVER_TMR} for
    ...                Restore A-Driver Unit. Returns the mission's id; skips when no mission fits.
    ${reply}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const get = async (path) => { const r = await fetch(base + path, {credentials: 'include'}); return r.ok ? r.json() : null; };
    ...    const put = (path, body) => fetch(base + path, {method: 'PUT', credentials: 'include', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(body)});
    ...    (async () => {
    ...      const unit = (await get('/user')).unit.id;
    ...      const page = await get('/missions?page=0&size=300');
    ...      for (const m of ((page && page.results) || []).filter((x) => x.status && x.status.name === 'In-Planning')) {
    ...        const found = await get('/missions/' + m.id + '/candidates/requester-a-drivers?size=10');
    ...        for (const g of (found && found.groups) || []) {
    ...          const wf = await get('/transportation-requests/' + g.requestId + '/workflow');
    ...          if (!wf || !wf.canEdit) continue;
    ...          const field = g.provides === 'REQUESTING' ? 'requestingUnit' : 'originatingUnit';
    ...          const tmr = await get('/transportation-requests/' + g.requestId);
    ...          const old = tmr[field];
    ...          const res = await put('/transportation-requests/' + g.requestId, {...tmr, [field]: {id: unit}});
    ...          if (!res.ok) continue;
    ...          const saved = {tmr: g.requestId, field, old};
    ...          const now = await get('/missions/' + m.id + '/candidates/requester-a-drivers?size=10');
    ...          if (((now && now.groups) || []).some((x) => x.requestId === g.requestId && x.total > 0)) return {...saved, mission: m.id};
    ...          const back = await get('/transportation-requests/' + g.requestId);
    ...          await put('/transportation-requests/' + g.requestId, {...back, [field]: old});
    ...        }
    ...      }
    ...      return {mission: null};
    ...    })().then(done, (e) => done({mission: null, error: String(e)}));
    IF    $reply.get('tmr') is not None    Set Test Variable    ${A_DRIVER_TMR}    ${reply}
    IF    $reply['mission'] is None    Skip    No In-Planning mission has a TMR whose A-driver unit could be made the test's own.
    Log    TMR ${reply}[tmr]'s ${reply}[field] is the test's unit until teardown (was ${reply}[old]).
    RETURN    ${reply}[mission]

Restore A-Driver Unit
    [Documentation]    Teardown: puts back the unit Point A Planning Mission's A-Driver TMR At My Unit changed. Warns if it cannot.
    ${saved}=    Get Variable Value    ${A_DRIVER_TMR}    ${NONE}
    IF    $saved is None    RETURN
    ${read}=    Run Keyword And Ignore Error    Api Call    GET    /transportation-requests/${saved}[tmr]
    IF    $read[0] == 'PASS' and $read[1]['status'] == 200
        ${body}=    Evaluate    {**$read[1]['body'], $saved['field']: $saved['old']}
        ${reply}=    Api Call    PUT    /transportation-requests/${saved}[tmr]    ${body}
        IF    ${reply}[status] < 300
            Log    Put back TMR ${saved}[tmr]'s ${saved}[field].
            RETURN
        END
    END
    Log    Test cleanup: TMR ${saved}[tmr]'s ${saved}[field] was not put back to ${saved}[old]; set it by hand.    WARN

Delete Temporary Citation
    [Documentation]    Teardown: deletes the citation Cite A Driver On An Awaiting Approval Mission made (System Support
    ...                deletes; the server keeps it marked deleted). Warns with its id when it cannot.
    ${id}=    Get Variable Value    ${TEMP_CITATION_ID}    ${NONE}
    IF    $id is None    RETURN
    ${status}    ${reply}=    Run Keyword And Ignore Error    Api Call    DELETE    /citations/${id}
    IF    $status != 'PASS' or $reply['status'] not in (200, 204, 404)
        Log    Test cleanup: citation ${id} was not deleted (${reply}). Remove it in Safety › Citations.    WARN
    ELSE
        Log    Deleted temporary citation ${id}.
    END

Open Add A Load
    [Documentation]    Mock: mission 7004. Live: the first listed mission with Add a load (and, with a check, where the dialog
    ...                passes it). Returns the dialog. Nothing is added.
    [Arguments]    ${width}    ${height}    ${dialog_check_js}=${NONE}    ${what}=Add a load    ${mission}=${NONE}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open At Size    protected/missions/7004    ${width}    ${height}
        Click Role Element    button    Add a load    exact=${True}    within=main
        ${dialog}=    Wait For Role Element    dialog
        RETURN    ${dialog}
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}
    ${writable}=    Writes Allowed
    IF    $mission == 'local-a-driver' and $TARGET == 'local' and ${writable}
        ${id}=    Point A Planning Mission's A-Driver TMR At My Unit
        Goto E2E App    protected/missions/${id}
        Click Role Element    button    Add a load    exact=${True}    within=main    timeout=30
        ${dialog}=    Wait For Role Element    dialog
        RETURN    ${dialog}
    END
    ${check}=    Set Variable If    $dialog_check_js is None
    ...    return [...document.querySelectorAll('main button')].some((b) => b.textContent.trim() === 'Add a load');
    ...    const b = [...document.querySelectorAll('main button')].find((x) => x.textContent.trim() === 'Add a load'); if (!b) return false; if (!document.querySelector('[role="dialog"]')) b.click(); const d = document.querySelector('[role="dialog"]'); return !!d && (${dialog_check_js});
    Open First Listed Mission Where    ${check}    ${what}
    ${open}=    Run Keyword And Return Status    Wait For Role Element    dialog    timeout=2
    IF    not ${open}
        Click Role Element    button    Add a load    exact=${True}    within=main
    END
    ${dialog}=    Wait For Role Element    dialog
    RETURN    ${dialog}

Check Requester A-Driver
    [Documentation]    #406 (owner D4): when the TMR says its requesting unit provides the A-driver, Add a load offers "Or the
    ...                A-driver from <that unit>": licensed, free Marines by name and readiness. Picking one fills the seat.
    [Arguments]    ${width}    ${height}
    ${dialog}=    Open Add A Load    ${width}    ${height}
    ...    !![...d.querySelectorAll('input[role="combobox"]')].find((i) => /^Or the A-driver from /.test(i.getAttribute('aria-label') || (i.labels[0] || {}).textContent || ''))
    ...    an Add a load that offers the requesting unit's A-drivers
    ...    mission=local-a-driver
    ${field}=    Wait For Role Element    combobox    /Or the A-driver from /    within=${dialog}
    Element Text Should Match    ${dialog}    says .* provides the A-driver
    Settle Animations
    Execute Javascript    arguments[0].focus();    ARGUMENTS    ${field}
    Press Keys    ${field}    ARROW_DOWN
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${option}=    Wait For Role Element    option    /Cpl Navarro, Luis/
    ELSE
        ${option}=    Wait For Role Element    option
    END
    Element Should Contain    ${option}    Licensed, free for this mission
    ${name}=    Execute Javascript    return (arguments[0].querySelector('span') || arguments[0]).textContent.trim();    ARGUMENTS    ${option}
    Click Element    ${option}
    Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    combobox    /Or the A-driver from /    0    ${dialog}
    IF    ${is_mock}
        Element Should Contain    ${dialog}    Cpl Navarro, Luis
    ELSE
        Element Should Contain    ${dialog}    ${name}
    END
    Dialog Should Fit The Screen    ${dialog}    ${width}

Check Load Dialog Pickers
    [Documentation]    #652: Enter in the vehicle combination search picks and never adds; Add the load waits for a truck or
    ...                driver and says so. #651: a picked truck re-opens its list marked "Picked now". #653: the module or
    ...                tandem slot. The load is never added.
    [Arguments]    ${width}    ${height}
    ${dialog}=    Open Add A Load    ${width}    ${height}
    Settle Animations
    ${add}=    Wait For Role Element    button    Add the load    exact=${True}    within=${dialog}
    Element Should Be Disabled    ${add}
    Element Should Contain    ${dialog}    Pick a truck or a driver first: a load needs at least one of them.
    Verify Role Element Visible    combobox    /^Module or tandem on the truck or trailer \\(if any\\)/    within=${dialog}
    ${vmc}=    Wait For Role Element    combobox    /^Vehicle combination/    within=${dialog}
    Execute Javascript    arguments[0].focus();    ARGUMENTS    ${vmc}
    Press Keys    ${vmc}    ARROW_DOWN
    ${first}=    Wait For Role Element    option
    ${name}=    Execute Javascript    return (arguments[0].querySelector('span') || arguments[0]).textContent.trim();    ARGUMENTS    ${first}
    ${part}=    Evaluate    $name[:3]
    Fill Role Element    combobox    /^Vehicle combination/    ${part}    within=${dialog}
    Sleep    0.5s
    Press Keys    ${vmc}    ENTER
    Verify Role Element Visible    button    /^Change vehicle combination \\(vmc\\) /    within=${dialog}
    Element Should Be Visible    ${dialog}
    Element Should Be Disabled    ${add}
    Click Role Element    button    /^Clear vehicle combination \\(vmc\\) /    within=${dialog}
    ${truck}=    Wait For Role Element    combobox    /^Truck/    within=${dialog}
    Execute Javascript    arguments[0].focus();    ARGUMENTS    ${truck}
    Press Keys    ${truck}    ARROW_DOWN
    Wait For Role Element    option
    ${trucks}=    Count Role Elements    option
    Skip If    ${trucks} < 2    Fewer than two trucks are offered, so re-picking another truck cannot be checked.
    Press Keys    ${truck}    ARROW_DOWN
    Press Keys    ${truck}    ENTER
    ${picked}=    Wait For Role Element    button    /^Change truck \\(/    within=${dialog}
    ${label}=    Get Element Attribute    ${picked}    aria-label
    ${was}=    Evaluate    re.sub(r'^Change truck \\((.*)\\)$', r'\\1', $label)    modules=re
    Wait Until Keyword Succeeds    5s    250ms    Element Should Be Enabled    ${add}
    Element Should Not Contain    ${dialog}    Pick a truck or a driver first
    Click Element    ${picked}
    ${marked}=    Wait For Role Element    option    /^${{re.escape($was)}}/
    Element Should Contain    ${marked}    Picked now
    Element Attribute Value Should Be    ${marked}    aria-selected    true
    ${other}=    Execute Javascript
    ...    return [...document.querySelectorAll('[role="option"]')].find((o) => o.getAttribute('aria-disabled') !== 'true' && !o.textContent.includes('Picked now')) || null;
    Should Not Be Equal    ${other}    ${None}    No other truck can be picked.
    ${other_name}=    Execute Javascript    return (arguments[0].querySelector('span') || arguments[0]).textContent.trim();    ARGUMENTS    ${other}
    Click Element    ${other}
    Verify Role Element Visible    button    Change truck (${other_name})    exact=${True}    within=${dialog}
    Dialog Should Fit The Screen    ${dialog}    ${width}

# ==============================================================================
# requests-cargo-collapsed-actions (mock)
# ==============================================================================
Check Collapsed Cargo Line Actions
    ${id}=    Open Own Draft TMR At Size    1440    900
    Goto E2E App    protected/requests/${id}/edit?step=cargo
    ${lines}=    Set Variable    css:[data-testid="wizard-step-cargo"] [data-testid="cargo-line"]
    Wait Until Keyword Succeeds    20s    250ms    Page Should Contain Element    ${lines}    limit=1
    ${collapse_all}=    Wait For Role Element    button    Collapse all    exact=${True}    within=[data-testid="wizard-step-cargo"]
    ${enabled}=    Run Keyword And Return Status    Element Should Be Enabled    ${collapse_all}
    IF    ${enabled}    Click Element    ${collapse_all}
    ${first}=    Set Variable    css:[data-testid="wizard-step-cargo"] [data-testid="cargo-line"]:first-of-type
    Wait Until Keyword Succeeds    5s    250ms    Element Attribute Value Should Be    ${first}    data-collapsed    true
    ${quick}=    Set Variable    [data-testid="wizard-step-cargo"] [data-testid="cargo-line"]:first-of-type [data-testid="cargo-line-quick-actions"]
    Click Role Element    button    Duplicate line 1    exact=${True}    within=${quick}
    Wait Until Keyword Succeeds    10s    250ms    Page Should Contain Element    ${lines}    limit=2
    Element Attribute Value Should Be    ${first}    data-collapsed    true
    Click Role Element    button    Remove line 1    exact=${True}    within=${quick}
    ${is_mock}=    Is Mock Mode
    ${item}=    Set Variable If    ${is_mock}    Pallets, tires and batteries    Meal, Ready-to-Eat
    ${ask}=    Wait For Role Element    alertdialog    /^Remove line 1, ${item}/
    Click Role Element    button    Keep line    exact=${True}    within=${ask}
    Verify Role Element Hidden    alertdialog
    Page Should Contain Element    ${lines}    limit=2
    Click Role Element    button    Remove line 1    exact=${True}    within=${quick}
    ${ask}=    Wait For Role Element    alertdialog
    Click Role Element    button    Remove    exact=${True}    within=${ask}
    Wait Until Keyword Succeeds    10s    250ms    Page Should Contain Element    ${lines}    limit=1
    Click Role Element    button    Undo    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Page Should Contain Element    ${lines}    limit=2

Check Open Cargo Line Collapse Beside Search
    ${id}=    Open Own Draft TMR At Size    1440    900
    Goto E2E App    protected/requests/${id}/edit?step=cargo
    ${line}=    Set Variable    [data-testid="wizard-step-cargo"] [data-testid="cargo-line"]:first-of-type
    Wait Until Element Is Visible    css:${line}    timeout=20s
    ${collapsed}=    Get Element Attribute    css:${line}    data-collapsed
    IF    $collapsed == 'true'
        Click Role Element    button    Expand line 1    exact=${True}    within=${line}
    END
    ${toggle}=    Wait For Role Element    button    Collapse line 1    exact=${True}    within=${line}
    ${search}=    Wait For Role Element    combobox    /^Fill line 1 from the catalog/    within=${line}
    ${same_row}=    Execute Javascript
    ...    const t = arguments[0].getBoundingClientRect(), s = arguments[1].getBoundingClientRect(), mid = t.top + t.height / 2;
    ...    return mid >= s.top && mid <= s.bottom;
    ...    ARGUMENTS    ${toggle}    ${search}
    Should Be True    ${same_row}    Collapse is not on the catalog search's row.

# ==============================================================================
# requests-fb9-cargo (mock)
# ==============================================================================
Check Long Cargo List
    [Documentation]    b25: the cargo is one table on the Cargo tab in pages of 25 (cards on a phone), a find box once there
    ...                are more than 10 lines, and totals over every page. Mock TMR 6014 (60 lines), else the test's own.
    ${id}=    Open Own Long Cargo TMR
    Goto E2E App    protected/requests/${id}
    ${cargo}=    Wait For Role Element    region    /^Cargo \\(60\\)/    timeout=30
    Verify Element Contains Text    [data-testid="cargo-totals"]    60 cargo lines
    ${rows}=    Set Variable    xpath://*[@role="region"][@aria-label="Cargo lines"]//tbody/tr
    Wait Until Keyword Succeeds    10s    250ms    Page Should Contain Element    ${rows}    limit=25
    ${pages}=    Wait For Role Element    navigation    Cargo lines pages    exact=${True}    within=${cargo}
    Element Should Contain    ${pages}    Showing 1–25 of 60
    Element Should Contain    ${pages}    Page 1 of 3
    Click Role Element    button    Next    exact=${True}    within=${pages}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Contain    ${pages}    Showing 26–50 of 60
    Click Role Element    button    Previous    exact=${True}    within=${pages}
    Fill Role Element    searchbox    Find cargo lines    2530-01-400147    exact=${True}    within=${cargo}
    Wait Until Keyword Succeeds    10s    250ms    Page Should Contain Element    ${rows}    limit=1
    Element Should Contain    ${rows}    Repair parts kit 48
    Element Text Should Be    css:[data-testid="cargo-table-count"]    1 of 60 cargo lines match
    Page Should Not Scroll Sideways

Export Request File
    [Arguments]    ${menu_item}
    ${id}=    Open Own Long Cargo TMR
    Goto E2E App    protected/requests/${id}
    Verify Role Element Visible    heading    /^T[0-9]{6}-[0-9]{4}$/    level=1    within=main    timeout=30
    Capture Next Download
    Click Role Element    button    /^More actions for /    within=main
    Click Role Element    menuitem    ${menu_item}    exact=${True}
    ${file}=    Get Captured Download
    RETURN    ${file}[base64]

Check TMR PDF Has Every Cargo Line
    ${pdf}=    Export Request File    Export TMR as PDF
    ${text}=    PDF Text    ${pdf}
    FOR    ${n}    IN RANGE    1    61
        ${kit}=    Evaluate    'Repair parts kit %02d' % int($n)
        Should Contain    ${text}    ${kit}    msg=cargo line ${n} is missing from the PDF
    END
    ${pages}=    PDF Page Count    ${pdf}
    Should Be True    ${pages} > 1
    FOR    ${n}    IN RANGE    1    ${pages + 1}
        Should Contain    ${text}    (Page ${n} of ${pages})
    END

Check DD-1149 Continuation Sheets
    [Documentation]    #783: 5 lines on the DD 1149, then 9 a continuation sheet: 1 + 7 sheets, one page each. The DD 1149 and
    ...                the first DD 1149C stay fillable ("Sheet no." 1 and 2, "No. of sheets" 8); one shipping block.
    ${pdf}=    Export Request File    Download DD-1149 (PDF)
    ${pages}=    PDF Page Count    ${pdf}
    Should Be Equal As Integers    ${pages}    8
    ${sheet}=    PDF Text Field Values    ${pdf}    sheet[0]
    ${sheet_no}=    PDF Text Field Values    ${pdf}    sheet_no[0]
    ${numbers}=    Evaluate    $sheet + $sheet_no
    Should Be Equal    ${numbers}    ${{['1', '2']}}
    ${sheets}=    PDF Text Field Values    ${pdf}    sheets[0]
    Should Be Equal    ${sheets}    ${{['8', '8']}}
    ${from}=    PDF Text Field Values    ${pdf}    from[0]
    Length Should Be    ${from}    1

# ==============================================================================
# submit-words-one-name (mock)
# ==============================================================================
Check Submit Words Name One Unit
    [Documentation]    UX walk 2026-11-29 U4: the form's last button and the dialog it opens name the same next person; the
    ...                mock workflow's Submit goes to Submitted, so both say the supporting unit and never a supervisor.
    ${id}=    Open Own Draft TMR At Size    1440    900
    ${number}=    Own Draft Number    ${id}
    Goto E2E App    protected/requests/${id}/edit?step=review
    Click Role Element    button    Change what    exact=${True}
    Click Role Element    combobox    /Supporting unit/
    ${list}=    Wait For Role Element    listbox    Supporting unit suggestions    exact=${True}
    Click Role Element    option    within=${list}
    FOR    ${i}    IN RANGE    6
        ${heading}=    Get Text    ${WIZARD_HEADING}
        IF    $heading == 'Check and save'    BREAK
        Click Role Element    button    Next    exact=${True}
        Sleep    0.3s
    END
    Wizard Heading Should Be    Check and save
    ${button}=    Wait For Role Element    button    /^(Save and submit|Submit)$/
    ${supervisor}=    Count Role Elements    button    /supervisor/i
    Should Be Equal As Integers    ${supervisor}    0
    Click Element    ${button}
    ${dialog}=    Wait For Role Element    alertdialog    Submit ${number}?    exact=${True}
    Element Should Contain    ${dialog}    It moves to Submitted. The supporting unit sees it in their requests to support.
    ${text}=    Get Text    ${dialog}
    Should Not Match Regexp    ${text}    (?i)supervisor
    Click Role Element    button    Submit    exact=${True}    within=${dialog}
    Wait For Url Pattern    /protected/requests/${id}$
    Wait Until Keyword Succeeds    10s    250ms    Page Should Contain Element
    ...    xpath://*[starts-with(normalize-space(.), '${number} submitted. Waiting on ')]

# ==============================================================================
# remove-reason-2 (mock)
# ==============================================================================
Create Own Mission
    [Documentation]    Makes a vehicles-only mission through the New Mission wizard (as journey J02 does), remembers it for
    ...                the teardown, and returns its id; the browser is left on the mission's page.
    Start New Vehicles Only Mission Wizard
    Fill New Mission Step 2 When And Who    destination=Camp San Mateo    requested_by=1st Marine Regiment
    Click Element    ${MISSION_CREATE_BUTTON}
    Wait For Url Pattern    /protected/missions/[0-9]+
    Wait Until Element Is Visible    ${MISSION_OVERVIEW}    timeout=20s
    Remember Created Record    mission
    ${url}=    Get Location
    ${id}=    Evaluate    re.search(r'/protected/missions/([0-9]+)', $url).group(1)    modules=re
    RETURN    ${id}

Add Own Unit Record
    [Documentation]    POSTs a record to the signed-in user's unit (/units/{unit}/${kind}) and returns the name it was given
    ...                ("E2E reason check" and the time), so the test can find just that one. ${body} is a JS object literal
    ...                that may use name, unit and type (the unit's Unit notice type).
    [Arguments]    ${kind}    ${body}
    ${name}=    Evaluate    'E2E reason check ' + datetime.datetime.now().strftime('%H%M%S')    modules=datetime
    ${reply}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1], name = arguments[0];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    (async () => {
    ...      const unit = (await (await fetch(base + '/user', {credentials: 'include'})).json()).unit.id;
    ...      const types = await (await fetch(base + '/units/' + unit + '/messages/type/Unit', {credentials: 'include'})).json();
    ...      const type = Array.isArray(types) ? types[0] : null;
    ...      const res = await fetch(base + '/units/' + unit + '/${kind}', {method: 'POST', credentials: 'include', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(${body})});
    ...      return {status: res.status, text: (await res.text()).slice(0, 300)};
    ...    })().then(done, (e) => done({status: 0, text: String(e)}));
    ...    ARGUMENTS    ${name}
    Should Be True    200 <= ${reply}[status] < 300    Adding the ${kind} record was refused (${reply}[status]): ${reply}[text]
    RETURN    ${name}

Add Own Person
    [Documentation]    Adds a person to the signed-in user's unit, copied from the unit's first person with a name, EDIPI and
    ...                e-mail of its own (only its rank, type, billet, units and status are copied), and returns the new id.
    ${reply}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    (async () => {
    ...      const first = (await (await fetch(base + '/personnel?size=1&page=0', {credentials: 'include'})).json()).results[0];
    ...      const stamp = String(Date.now()).slice(-8);
    ...      const keep = ['dateOfBirth', 'rank', 'gender', 'personnelType', 'billet', 'owningUnit', 'attachedUnit', 'status'];
    ...      const rest = Object.fromEntries(keep.filter((k) => first[k] != null).map((k) => [k, first[k]]));
    ...      const body = {...rest, firstName: 'Eetoo', lastName: 'Removal' + stamp, edipi: '99' + stamp, email: 'e2e.removal' + stamp + '@example.mil', validDriverLicense: false};
    ...      const res = await fetch(base + '/personnel?confirmDuplicate=true', {method: 'POST', credentials: 'include', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(body)});
    ...      const text = await res.text(); let made = {}; try { made = JSON.parse(text); } catch (e) {}
    ...      return {status: res.status, text: text.slice(0, 300), id: made.id || null};
    ...    })().then(done, (e) => done({status: 0, text: String(e), id: null}));
    Should Be True    200 <= ${reply}[status] < 300    Adding the person was refused (${reply}[status]): ${reply}[text]
    Should Not Be Equal    ${reply}[id]    ${None}    The new person's id was not returned: ${reply}[text]
    RETURN    ${reply}[id]

Delete With Reason
    [Documentation]    Delete stays off until a reason is typed; the request carries it (?reason=).
    [Arguments]    ${url_part}    ${reason}    ${confirm_name}=Delete
    ${confirm}=    Wait For Role Element    alertdialog
    ${button}=    Wait For Role Element    button    ${confirm_name}    exact=${True}    within=${confirm}
    Element Should Be Disabled    ${button}
    Fill Role Element    textbox    /Reason/    ${reason}    within=${confirm}
    Clear Runtime Monitors
    Click Element    ${button}
    ${calls}=    Wait Until Keyword Succeeds    10s    250ms    Removal Call Should Be Captured    ${url_part}
    ${sent}=    Evaluate    urllib.parse.parse_qs(urllib.parse.urlparse($calls[0]['url']).query).get('reason', [''])[0]    modules=urllib.parse
    Should Be Equal    ${sent}    ${reason}

Removal Call Should Be Captured
    [Arguments]    ${url_part}
    ${all}=    Get Captured Fetch Requests    ${url_part}
    ${calls}=    Evaluate    [c for c in $all if c['method'] in ('DELETE', 'POST')]
    Should Not Be Empty    ${calls}
    RETURN    ${calls}

# ==============================================================================
# retired-filters, retired-copy
# ==============================================================================
Open Retired Records
    [Arguments]    ${query}    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}    extra_roles=["SystemSupportPersonnel"]
    ELSE
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}
    END
    Goto E2E App    protected/admin/retired-records${query}
    Skip If Live Page Denied    Admin › Retired records

Retired Cards
    [Documentation]    The names of the deleted-record cards: aria-label, else the text of the element aria-labelledby names.
    ${names}=    Execute Javascript
    ...    return [...document.querySelectorAll('main [role="region"][aria-label], main section[aria-label], main [role="region"][aria-labelledby], main section[aria-labelledby]')]
    ...      .map((r) => r.getAttribute('aria-label') || document.getElementById(r.getAttribute('aria-labelledby').split(' ')[0])?.textContent.trim() || '')
    ...      .filter(Boolean);
    RETURN    ${names}

Add And Delete Own Vehicle
    [Documentation]    Local, writes allowed: adds a vehicle to the signed-in user's unit (copied from its first vehicle, with a
    ...                serial number of its own) and deletes it with a reason, as Records › Vehicles › Delete does, so
    ...                Retired records has a deleted vehicle. Returns its serial number.
    ${reply}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const json = {credentials: 'include', headers: {'Content-Type': 'application/json'}};
    ...    (async () => {
    ...      const unit = (await (await fetch(base + '/user', json)).json()).unit.id;
    ...      const first = (await (await fetch(base + '/units/' + unit + '/equipment?size=1&page=0', json)).json()).results[0];
    ...      const serial = 'E2E-DEL-' + String(Date.now()).slice(-8);
    ...      const body = {serialNumber: serial, active: true, includeInCapacity: true, armor: false, ringMount: false, tamcn: {id: first.tamcn.id}, tamcnModel: {id: first.tamcnModel.id}, owningUnit: {id: unit}, attachedUnit: {id: unit}};
    ...      const made = await fetch(base + '/units/' + unit + '/equipment', {...json, method: 'POST', body: JSON.stringify(body)});
    ...      const id = (/\\/(\\d+)\\/?$/.exec(made.headers.get('Location') || '') || [])[1];
    ...      if (!made.ok || !id) return {ok: false, text: made.status + ' ' + (await made.text()).slice(0, 300)};
    ...      const gone = await fetch(base + '/units/' + unit + '/equipment/' + id + '?reason=' + encodeURIComponent('E2E test: a deleted vehicle for the Retired records filters'), {...json, method: 'DELETE'});
    ...      return {ok: gone.ok, text: gone.status + ' ' + (gone.ok ? '' : (await gone.text()).slice(0, 300)), serial};
    ...    })().then(done, (e) => done({ok: false, text: String(e)}));
    Should Be True    ${reply}[ok]    Adding and deleting a vehicle failed: ${reply}[text]
    RETURN    ${reply}[serial]

Check Retired Records Filters
    [Documentation]    #1273: Unit (with Include sub-units) and Deleted from / to for every kind, kept in the URL. Mock: 1st
    ...                TSB's deleted vehicle 582311 under 1st DSB, deleted 12 Oct 2026. Live: the date filters and Clear
    ...                filters on the account's own deleted vehicles.
    [Arguments]    ${width}    ${height}
    Open Retired Records    ?type=VEHICLE    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Verify Role Element Visible    region    582311    exact=${True}    within=main    timeout=30
        Fill Role Element    combobox    Unit    DSB    exact=${True}    within=main
        Click Role Element    option    /1st Distribution Support Battalion/
        Wait For Url Pattern    unit=110
        Verify Role Element Visible    region    582311    exact=${True}    within=main
        ${sub}=    Wait For Role Element    checkbox    Include sub-units    exact=${True}    within=main
        Checkbox Should Be Selected    ${sub}
        Page Should Not Scroll Sideways
        Run Accessibility Audit
        Click Element    ${sub}
        Wait For Url Pattern    sub=0
        Wait Until Page Contains    No deleted vehicles match
        Click Role Element    button    Clear filters    within=main
        Verify Role Element Visible    region    582311    exact=${True}    within=main
        ${url}=    Get Location
        Should Not Contain    ${url}    unit=
        Goto E2E App    protected/admin/retired-records?type=VEHICLE&from=2026-10-13&to=2026-10-31
        Wait Until Page Contains    No deleted vehicles match
        Goto E2E App    protected/admin/retired-records?type=VEHICLE&from=2026-10-12&to=2026-10-12
        Verify Role Element Visible    region    582311    exact=${True}    within=main
        Page Should Not Scroll Sideways
        RETURN
    END
    Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main h1    timeout=20s
    Sleep    2s
    ${cards}=    Retired Cards
    ${writable}=    Writes Allowed
    IF    not $cards and $TARGET == 'local' and ${writable}
        # The local seed deletes no vehicle: delete one of the test's own (only when there is none).
        ${serial}=    Add And Delete Own Vehicle
        Reload Page
        Wait Until Keyword Succeeds    20s    500ms    Retired Cards Should Show
        ${cards}=    Retired Cards
    END
    Skip If    not $cards    The live account has no deleted vehicles to filter.
    Verify Role Element Visible    combobox    Unit    exact=${True}    within=main
    Page Should Not Scroll Sideways
    Run Accessibility Audit
    # A deleted-date range long before GLADM keeps nothing; Clear filters brings the list back and drops the dates.
    Goto E2E App    protected/admin/retired-records?type=VEHICLE&from=2000-01-01&to=2000-01-02
    Wait Until Page Contains    No deleted vehicles match    timeout=20s
    Click Role Element    button    Clear filters    within=main
    Wait Until Keyword Succeeds    20s    500ms    Retired Cards Should Show
    ${url}=    Get Location
    Should Not Contain    ${url}    from=
    Page Should Not Scroll Sideways

Retired Cards Should Show
    ${cards}=    Retired Cards
    Should Not Be Empty    ${cards}

Check Retired Mission Copy
    [Documentation]    UX audit 2026-10-14 #9: Copy on a deleted mission starts a new one filled in from it, saying what is and
    ...                isn't copied; the deleted mission stays deleted. Live: stops at Review, before Create mission.
    [Arguments]    ${width}    ${height}
    Open Retired Records    ${EMPTY}    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${card}=    Wait For Role Element    region    M-26-0042    exact=${True}    within=main    timeout=30
        Element Should Contain    ${card}    by Capt Reyes (demo.admin)
        Element Should Not Contain    ${card}    Copy it to plan it again
        ${mission}=    Set Variable    M-26-0042
    ELSE
        ${has}=    Run Keyword And Return Status    Wait For Role Element    button    Copy to a new mission    within=main    timeout=20
        Skip If    not ${has}    The live account has no deleted mission to copy.
        ${button}=    Wait For Role Element    button    Copy to a new mission    within=main
        ${mission}=    Execute Javascript
        ...    const c = arguments[0].closest('[role="region"], section'), by = c.getAttribute('aria-labelledby');
        ...    return c.getAttribute('aria-label') || (by && document.getElementById(by.split(' ')[0])?.textContent.trim()) || c.querySelector('h2, h3, h4').textContent.trim();
        ...    ARGUMENTS    ${button}
        ${card}=    Execute Javascript    return arguments[0].closest('[role="region"], section');    ARGUMENTS    ${button}
        Element Text Should Match    ${card}    (?s)Deleted\\s.+?\\sby\\s+\\S+
    END
    Page Should Not Scroll Sideways
    Run Accessibility Audit
    Click Role Element    button    Copy to a new mission    within=${card}
    Wait For Url Pattern    /protected/missions/new\\?retired=[0-9]+$
    Verify Role Element Visible    heading    New mission    exact=${True}    level=1    within=main
    Verify Element Contains Text    main    Copied from deleted mission ${mission}, which stays deleted.
    IF    ${is_mock}
        Verify Element Contains Text    main    For 1st Transportation Support Battalion: same unit as the deleted mission, not your own.
    END
    Click Role Element    button    Next    exact=${True}    within=main
    Verify Role Element Visible    heading    Step 2 of 3: When and who    exact=${True}    within=main
    IF    ${is_mock}
        ${commander}=    Wait For Role Element    combobox    /^Mission commander/    within=main
        Element Attribute Value Should Be    ${commander}    value    Capt Reyes
    END
    Verify Element Contains Text    main    From deleted mission ${mission}
    Page Should Not Scroll Sideways
    Click Role Element    button    Next    exact=${True}    within=main
    Verify Role Element Visible    heading    Step 3 of 3: Review    exact=${True}    within=main
    ${notes}=    Wait For Role Element    region    What is copied from deleted mission ${mission}    exact=${True}    within=main
    Element Should Contain    ${notes}    Vehicles, drivers and other assignments
    Scroll Element Into View    ${notes}
    Page Should Not Scroll Sideways
    Run Accessibility Audit
    IF    ${is_mock}
        Click Role Element    button    Create mission    exact=${True}    within=main
        Wait For Url Pattern    /protected/missions/[0-9]+$
    ELSE
        Verify Role Element Visible    button    Create mission    exact=${True}    within=main
        Log    Live: stops before Create mission (a server-side write).
    END

Check Retired Model Copy
    [Documentation]    Copy on a deleted model opens Add a model filled in from it, saying what is copied and that the same NSN
    ...                brings the deleted model back. The form is not saved.
    [Arguments]    ${width}    ${height}
    Open Retired Records    ?type=TAMCN_MODEL    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${card}=    Wait For Role Element    region    D1062 MK27    exact=${True}    within=main    timeout=30
        ${model}=    Set Variable    D1062 MK27
    ELSE
        ${has}=    Run Keyword And Return Status    Wait For Role Element    button    Copy to a new model    within=main    timeout=20
        Skip If    not ${has}    The live account has no deleted model to copy.
        ${button}=    Wait For Role Element    button    Copy to a new model    within=main
        ${card}=    Execute Javascript    return arguments[0].closest('[role="region"], section');    ARGUMENTS    ${button}
        # The card's name: aria-label, else the element aria-labelledby names, else its heading.
        ${model}=    Execute Javascript
        ...    const c = arguments[0], by = c.getAttribute('aria-labelledby');
        ...    return c.getAttribute('aria-label') || (by && document.getElementById(by.split(' ')[0])?.textContent.trim()) || c.querySelector('h2, h3, h4').textContent.trim();
        ...    ARGUMENTS    ${card}
    END
    Element Should Contain    ${card}    Adding the copy with the same NSN brings this deleted model back.
    Click Role Element    button    Copy to a new model    within=${card}
    Wait For Url Pattern    /protected/records/catalog/models/new\\?retired=[0-9]+$
    Verify Role Element Visible    heading    Add a model    exact=${True}    level=1    within=main
    Verify Element Contains Text    main    Copied from deleted model ${model}. Adding it with the same NSN (or the same TAMCN and model) brings the deleted model back
    ${notes}=    Wait For Role Element    region    What is copied from deleted model ${model}    exact=${True}    within=main
    Element Should Contain    ${notes}    Units' own book values
    ${box}=    Wait For Role Element    textbox    /^Model/    within=main
    ${value}=    Get Element Attribute    ${box}    value
    ${expected}=    Evaluate    $model.split(' ', 1)[-1]
    Should Be Equal    ${value}    ${expected}
    Page Should Not Scroll Sideways
    Run Accessibility Audit

# ==============================================================================
# cargo-cube-compare, vehicle-cargo-cube
# ==============================================================================
Check Compare Shows Cargo Space
    [Documentation]    Models › Compare has "Cargo space (cu ft)" right after payload (Short tons off road); "Not recorded"
    ...                when a model has none, and an empty row goes under Hide empty fields. Mock: MK23 and MK23 TFP.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open At Size    protected/records/catalog/models/compare?ids=11,15    ${width}    ${height}
        ${table}=    Wait For Role Element    table    Models side by side: MK23, MK23 TFP    exact=${True}    timeout=30
    ELSE
        Open At Size    protected/records/catalog/models    ${width}    ${height}
        Skip If Live Page Denied    Records › Models
        Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main a[href*="/catalog/models/"]    timeout=20s
        ${ids}=    Execute Javascript
        ...    const ids = [];
        ...    for (const a of document.querySelectorAll('main a[href]')) { const m = new URL(a.href).pathname.match(/\\/catalog\\/models\\/(\\d+)$/); if (m && !ids.includes(m[1])) ids.push(m[1]); }
        ...    return ids.slice(0, 2);
        Skip If    len($ids) < 2    The live catalog lists fewer than two models to compare.
        Goto E2E App    protected/records/catalog/models/compare?ids=${ids}[0],${ids}[1]
        ${table}=    Wait For Role Element    table    /^Models side by side: /    timeout=30
    END
    ${has_cube}=    Run Keyword And Return Status    Wait For Role Element    row    /^Cargo space \\(cu ft\\)/    within=${table}    timeout=10
    Skip If    not ${has_cube} and not ${is_mock}    This build's Compare has no Cargo space (cu ft) row yet (the cargo-cube feature is not deployed here).
    ${cube}=    Wait For Role Element    row    /^Cargo space \\(cu ft\\)/    within=${table}
    ${cells}=    Get Role Elements Text    cell    within=${cube}
    IF    ${is_mock}
        Should Be Equal    ${cells}    ${{['Not recorded', 'Not recorded']}}
        ${differs}=    Get Element Attribute    ${cube}    data-differs
        Should Be Equal    ${differs}    ${None}
    ELSE
        FOR    ${c}    IN    @{cells}
            Should Match Regexp    ${c}    ^(Not recorded|[0-9,.]+ cu ft)$
        END
        ${differs}=    Get Element Attribute    ${cube}    data-differs
        ${same}=    Evaluate    $cells[0] == $cells[1]
        IF    ${same}
            Should Be Equal    ${differs}    ${None}
        ELSE
            Should Be Equal    ${differs}    true
        END
    END
    ${before}=    Execute Javascript
    ...    const prev = arguments[0].previousElementSibling;
    ...    return prev ? (prev.querySelector('th, [role="rowheader"]') || prev).textContent.trim() : '';
    ...    ARGUMENTS    ${cube}
    Should Match Regexp    ${before}    ^Short tons off road
    IF    ${is_mock}
        Wait Until Page Contains Element    xpath://*[starts-with(normalize-space(.), '11 of 61 rows differ')]
    END
    Page Should Not Scroll Sideways
    ${all_empty}=    Evaluate    all(c == 'Not recorded' for c in $cells)
    IF    ${all_empty}
        Click Role Element    switch    /Hide empty fields/
        Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    row    /^Cargo space \\(cu ft\\)/    0    ${table}
    END

Check Model Import Cargo Space
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}    extra_roles=["SystemSupportPersonnel"]
    Goto E2E App    protected/records/import?kind=models&classic=1
    Wait Until Page Contains    The optional Cargo space (cu ft) column takes more than 0    timeout=20s
    ${is_mock}=    Is Mock Mode
    ${suffix}=    Evaluate    '' if $is_mock else '-' + datetime.datetime.now().strftime('%m%d%H%M%S')    modules=datetime
    ${nsn}=    Evaluate    '555-0001' if $is_mock else datetime.datetime.now().strftime('%j-%H%M')    modules=datetime
    ${cube1}    ${cube2}=    Set Variable    CUBE-1${suffix}    CUBE-2${suffix}
    Set Test Variable    ${IMPORTED_MODELS}    ${{ [$cube1, $cube2] }}
    ${rows}=    Evaluate    $MODELS_CSV.replace('CUBE-1', $cube1).replace('CUBE-2', $cube2).replace('555-0001', $nsn).replace('555-0002', $nsn[:-1] + '9')
    ${csv}=    Set Variable    ${TEMPDIR}${/}models.csv
    Create File    ${csv}    ${rows}
    Choose File    xpath://main//input[@type="file"]    ${csv}
    Click Role Element    button    Import    exact=${True}    within=main
    ${result}=    Wait For Role Element    region    Import result    exact=${True}    within=main
    Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    ${result}    models.csv: 1 added
    ${refused}=    Wait For Role Element    list    /\\(1\\)$/    within=${result}
    Element Should Contain    ${refused}    Row 3: 'D0003 * ${cube2}' - Cargo space must be more than 0 cu ft (leave it empty when not known)
    Page Should Not Scroll Sideways
    Go In App    protected/records/catalog/models
    Fill Role Element    searchbox    /Find a model/    ${cube1}
    Wait Until Page Contains    1 model matches
    Click Role Element    checkbox    Compare ${cube1}    exact=${True}
    Fill Role Element    searchbox    /Find a model/    MK23
    Click Role Element    checkbox    Compare MK23    exact=${True}
    ${group}=    Wait For Role Element    group    Compare models    exact=${True}
    Click Role Element    link    Compare    exact=${True}    within=${group}
    ${table}=    Wait For Role Element    table    /^Models side by side: (${cube1}, MK23|MK23, ${cube1})$/
    ${cube}=    Wait For Role Element    row    /^Cargo space \\(cu ft\\)/    within=${table}
    Element Attribute Value Should Be    ${cube}    data-differs    true
    ${names}=    Get Role Elements Text    columnheader    within=${table}
    ${cube_first}=    Evaluate    next(i for i, n in enumerate($names) if n.startswith('${cube1}')) < next(i for i, n in enumerate($names) if n.startswith('MK23'))
    ${cells}=    Get Role Elements Text    cell    within=${cube}
    IF    ${cube_first}
        Should Be Equal    ${cells}    ${{['392 cu ft', 'Not recorded']}}
    ELSE
        Should Be Equal    ${cells}    ${{['Not recorded', '392 cu ft']}}
    END
    Page Should Not Scroll Sideways

Check Vehicle Cargo Space And Lift Estimate
    [Documentation]    V9035: MK23's Change takes Cargo space (cu ft) 200 (a plain refusal for 0 first); the Profile shows it;
    ...                then a new LSR with the supply calculator's file counts MTVRs by space with it.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${model}=    Set Variable If    ${is_mock}    11    2
    Set Test Variable    ${CHANGED_MODEL}    ${model}
    Open At Size    protected/records/catalog/models/${model}    ${width}    ${height}
    Verify Role Element Visible    heading    MK23    exact=${True}    level=1    timeout=20
    ${fact}=    Set Variable    xpath://dt[normalize-space()='Cargo space']/following-sibling::dd[1]
    Element Text Should Be    ${fact}    Not recorded
    Click Role Element    button    Change    exact=${True}
    ${sheet}=    Wait For Role Element    dialog    Change MK23    exact=${True}
    ${cube}=    Wait For Role Element    textbox    /^Cargo space \\(cu ft\\)/    within=${sheet}
    Description Should Mention    ${cube}    inside length × width × usable height
    Fill Role Element    textbox    /^Cargo space \\(cu ft\\)/    0    within=${sheet}
    Click Role Element    button    Save    exact=${True}    within=${sheet}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Contain    ${sheet}    Cargo space must be more than 0 cu ft. Leave it empty when not known.
    Fill Role Element    textbox    /^Cargo space \\(cu ft\\)/    200    within=${sheet}
    Click Role Element    button    Save    exact=${True}    within=${sheet}
    Verify Role Element Hidden    dialog    Change MK23    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Element Text Should Be    ${fact}    200 cu ft
    Dismiss Sonner Notifications
    Go In App    protected/requests/new?type=LSR&lines=file
    Wizard Heading Should Be    What
    ${panel}=    Set Variable    css:[data-testid="line-file-panel"]
    ${lsr_file}=    Normalize Path    ${CALCULATOR_LSR_CSV}
    Choose File    xpath://*[@data-testid="line-file-panel"]//input[@type="file"]    ${lsr_file}
    Click Role Element    button    Add these 8 lines    exact=${True}    within=[data-testid="line-file-panel"]
    Verify Element Contains Text    [data-testid="line-file-panel"] [role="status"]    Added 8 lines from
    Fill Phone If Empty
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Where and when
    Pick Wizard Option    /^Pickup\\/Departure Location/    Horno    /Camp Horno/
    Pick Wizard Option    /^Delivery\\/Destination Location/    Twentynine    /MCAGCC Twentynine Palms/
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Line items
    # "Lift estimate:" and the estimate are on lines of their own.
    Verify Element Contains Text    [data-testid="lift-estimate"]    about 2 MTVRs by space (1 by weight)
    Click Role Element    button    How?    exact=${True}    within=[data-testid="lift-estimate"]
    ${how}=    Set Variable    [data-testid="lift-estimate-working"]
    Verify Element Contains Text    ${how}    MTVR: by space 311 ÷ 200 cu ft (from the vehicle record, GLADM's MK23) = 2
    Verify Element Contains Text    ${how}    LVSR: by space 311 ÷ about 640 cu ft = 1
    Verify Element Contains Text    ${how}    Cargo space is from the vehicle record for the MTVR; an estimate for the LVSR
    Page Should Not Scroll Sideways

# ==============================================================================
# offload (live: a temporary landing plan, soft-deleted in teardown)
# ==============================================================================
Retire Imported Models
    [Documentation]    Teardown off the mock: retires the models the import test added (by name), as the catalog's Delete does.
    ${is_mock}=    Is Mock Mode
    ${names}=    Get Variable Value    ${IMPORTED_MODELS}    ${{ [] }}
    IF    ${is_mock} or not $names    RETURN
    ${models}=    Run Keyword And Ignore Error    Api Call    GET    /tamcn-models
    IF    $models[0] != 'PASS' or not isinstance($models[1]['body'], (list, dict))
        Log    Could not list the models to retire ${names}; retire them in Records › Catalog.    WARN
        RETURN
    END
    ${list}=    Evaluate    $models[1]['body'] if isinstance($models[1]['body'], list) else $models[1]['body'].get('results', [])
    FOR    ${m}    IN    @{list}
        IF    $m.get('model') in $names
            ${reply}=    Api Call    DELETE    /tamcn-models/${m}[id]?reason=E2E%20test%20cleanup%3A%20a%20model%20the%20import%20test%20added
            Log    Retired imported model ${m}[model] (${reply}[status]).
        END
    END

Clear Model Cargo Space
    [Documentation]    Teardown off the mock: clears the cargo space the test set on ${CHANGED_MODEL} (it was Not recorded),
    ...                sending the model back whole as the Change sheet does.
    ${is_mock}=    Is Mock Mode
    ${model}=    Get Variable Value    ${CHANGED_MODEL}    ${NONE}
    IF    ${is_mock} or $model is None    RETURN
    ${read}=    Run Keyword And Ignore Error    Api Call    GET    /tamcn-models/${model}
    IF    $read[0] != 'PASS' or $read[1]['status'] != 200
        Log    Could not read model ${model} to clear its cargo space; clear it in Records › Catalog.    WARN
        RETURN
    END
    ${m}=    Set Variable    ${read}[1][body]
    ${body}=    Evaluate    {'id': $m['id'], 'tamcn': $m.get('tamcn'), 'model': $m.get('model'), 'nomenclature': $m.get('nomenclature'), 'nsn': $m.get('nsn'), 'modelType': $m.get('modelType'), 'modelFamily': $m.get('modelFamily'), 'licenseRequired': $m.get('licenseRequired'), 'loadLiftDailyChecklist': $m.get('loadLiftDailyChecklist'), 'isTimeOdometer': $m.get('isTimeOdometer'), 'isRefueler': $m.get('isRefueler'), 'cargoCubeFt3': None}
    ${reply}=    Api Call    PUT    /tamcn-models/${model}    ${body}
    IF    ${reply}[status] >= 300    Log    Clearing model ${model}'s cargo space answered ${reply}[status]: ${reply}[body]    WARN

Tab Should Be Selected After Click
    [Documentation]    Clicks the tab (unless it is selected already) and checks it is still selected a moment later: the
    ...                offload page can redraw after a plan loads and put its tabs back on the first one.
    [Arguments]    ${name}
    ${tab}=    Wait For Role Element    tab    ${name}    exact=${True}    timeout=5
    ${selected}=    Get Element Attribute    ${tab}    aria-selected
    IF    $selected != 'true'    Click Role Element    tab    ${name}    exact=${True}
    Sleep    0.5s
    ${tab}=    Wait For Role Element    tab    ${name}    exact=${True}    timeout=5
    Element Attribute Value Should Be    ${tab}    aria-selected    true

Re-plan State
    [Documentation]    'replanned' once the heading "Plan <n>, re-plan of plan <first>" shows; 'gurobi-stop' when the re-plan card
    ...                offers Plan with HiGHS instead. Fails (with the page's words) on a field error or "Could not re-plan".
    [Arguments]    ${first_id}
    ${done}=    Count Role Elements    heading    /^Plan [0-9]+, re-plan of plan ${first_id}$/
    IF    ${done} > 0    RETURN    replanned
    ${problem}=    Execute Javascript
    ...    const f = document.querySelector('form[aria-label="Mark a connector down and re-plan"]');
    ...    if (!f) return '';
    ...    const card = f.parentElement;
    ...    if ([...card.querySelectorAll('button')].some((b) => /^Plan with HiGHS instead/.test(b.textContent.trim()))) return 'gurobi-stop';
    ...    const bad = [...card.querySelectorAll('[role="alert"], [id$="-error"]')].map((e) => e.textContent.trim()).filter(Boolean);
    ...    return bad.length ? 'error: ' + bad.join(' / ') : '';
    IF    $problem == 'gurobi-stop'    RETURN    gurobi-stop
    IF    $problem.startswith('error:')    RETURN    ${problem}
    Fail    Not re-planned yet.

Offload Plan Or Gurobi Stop
    [Documentation]    'planned' once the summary sentence shows; 'gurobi-stop' when the page offers Plan with HiGHS instead.
    ${planned}=    Run Keyword And Return Status    Page Should Contain Element    css:[data-slot="wave-sentence"]
    IF    ${planned}    RETURN    planned
    ${stop}=    Count Role Elements    button    /^Plan with HiGHS instead/
    IF    ${stop} > 0    RETURN    gurobi-stop
    ${off}=    Run Keyword And Return Status    Page Should Contain    Automatic planning is not set up
    IF    ${off}    RETURN    no-planner
    Fail    Not planned yet.

Create Temporary Landing Plan
    [Documentation]    Live: copies the first landing plan the account can see (its serials, force, weather and H-hour) into a
    ...                new plan named as a test, owned by the account's unit. Its id goes in ${TEMP_LANDING_PLAN_ID} so the
    ...                test's teardown removes it. Returns the new plan.
    ${list}=    Api Call    GET    /naval/landing-plans?includeSubunits=true&deleted=false
    Should Be Equal As Integers    ${list}[status]    200    Could not list landing plans: ${list}[body]
    ${plans}=    Set Variable    ${list}[body][plans]
    IF    not $plans and $TARGET == 'local'
        Skip    ${LOCAL_NAVAL_USER} sees no landing plan: load the arg-meu-workup test scenario (Admin › System › Test data).
    END
    Skip If    not $plans    The live account has no landing plan to copy for the offload test.
    ${source_id}=    Evaluate    next((p['id'] for p in $plans if p.get('practice')), $plans[0]['id'])
    ${source}=    Api Call    GET    /naval/landing-plans/${source_id}
    Should Be Equal As Integers    ${source}[status]    200    Could not read landing plan ${source_id}: ${source}[body]
    ${stamp}=    Get Time    format=%Y-%m-%d %H:%M:%S
    ${body}=    Evaluate    {'name': 'E2E test ' + $stamp + ', delete me', 'note': 'Temporary plan made by the taf-gladm offload e2e test; it removes the plan when it ends.', 'argId': $source['body'].get('argId'), 'landingTime': $source['body'].get('landingTime'), 'serials': $source['body'].get('serials') or [], 'force': $source['body'].get('force'), 'weather': $source['body'].get('weather'), 'practice': False}
    ${made}=    Api Call    POST    /naval/landing-plans    ${body}
    Should Be True    ${made}[status] in (200, 201)    Could not make the temporary landing plan: ${made}[status] ${made}[body]
    Set Test Variable    ${TEMP_LANDING_PLAN_ID}    ${made}[body][id]
    Log    Made temporary landing plan ${made}[body][id] ("${made}[body][name]") from plan ${source_id}.    WARN
    RETURN    ${made}[body]

Remove Temporary Landing Plan And Close Browser
    [Documentation]    Teardown: removes the test's temporary landing plan (soft delete with a reason; its wave plans go with
    ...                it), whatever happened in the test, then closes the browser. Warns with the id if it cannot.
    ${id}=    Get Variable Value    ${TEMP_LANDING_PLAN_ID}    ${NONE}
    IF    $id is not None
        ${status}    ${result}=    Run Keyword And Ignore Error    Api Call    DELETE    /naval/landing-plans/${id}?reason=E2E%20test%20cleanup
        IF    $status == 'PASS' and $result['status'] in (200, 204)
            Log    Removed temporary landing plan ${id}.
        ELSE
            Log    Could not remove temporary landing plan ${id} (${result}); remove it by hand: Transport › Amphibious › landing plans.    WARN
        END
    END
    Close E2E Browser

Check Plan The Offload
    [Documentation]    Naval slice 2: Plan the offload, the summary sentence (solver under "How this was worked out"), the
    ...                timeline from 768 or the sorties table below it, a serial's Why, the map replay, a connector down from
    ...                a time and Re-plan, what changed and the serials not landed. Mock: the practice landing plan. Live: a
    ...                temporary copy of a landing plan, removed in teardown.
    [Arguments]    ${name}    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${wide}=    Evaluate    int($width) >= 768
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}    runtime_monitors=${True}    local_user=${LOCAL_NAVAL_USER}
    Goto E2E App    protected/naval/offload
    Skip If Live Page Denied    Transport › Amphibious › Plan the offload
    Verify Role Element Visible    heading    Plan the offload    exact=${True}    level=1    timeout=30
    ${plan_select}=    Set Variable    xpath://main//select[@aria-label="Landing plan" or @id=//label[normalize-space()="Landing plan"]/@for]
    IF    ${is_mock}
        Wait Until Keyword Succeeds    15s    250ms    List Selection Should Be    ${plan_select}    1
        ${down_from}=    Set Variable    1415
        ${landing_time}=    Set Variable    ${NONE}
    ELSE
        ${plan}=    Create Temporary Landing Plan
        Reload Page
        Wait For App Shell
        Verify Role Element Visible    heading    Plan the offload    exact=${True}    level=1    timeout=30
        Wait Until Keyword Succeeds    20s    500ms    Select From List By Value    ${plan_select}    ${plan}[id]
        ${landing_time}=    Set Variable    ${plan}[landingTime]
        # 15 minutes after H-hour, in Zulu (the mock's 1415 is H-hour 1400Z + 15).
        ${down_from}=    Evaluate    None if not $landing_time else (__import__('datetime').datetime.fromisoformat($landing_time.replace('Z', '+00:00')).astimezone(__import__('datetime').timezone.utc) + __import__('datetime').timedelta(minutes=15)).strftime('%H%M')
    END
    Verify Element Contains Text    main    Not planned yet.
    Click Role Element    button    Plan the offload    exact=${True}    within=main
    # A site without a Gurobi licence (the local stack) says Gurobi couldn't plan and offers HiGHS by choice: take it.
    ${state}=    Wait Until Keyword Succeeds    120s    1s    Offload Plan Or Gurobi Stop
    IF    $state == 'gurobi-stop'
        Click Role Element    button    /^Plan with HiGHS instead/
        ${state}=    Wait Until Keyword Succeeds    120s    1s    Offload Plan Or Gurobi Stop
    END
    Skip If    $state == 'no-planner'    This site's planning service is not running ("Automatic planning is not set up on this server").
    # "Lands 58 of 62 serials ..." or "Lands all 62 serials ..."; the time in Zulu, or local with Zulu after it when
    # the account shows its own zone (live: "(1445 local (1845Z))").
    Wait Until Keyword Succeeds    120s    1s    Element Text Should Match    css:[data-slot="wave-sentence"]
    ...    Lands (all [0-9]+|[0-9]+ of [0-9]+) serials by H\\+[0-9]+:[0-9]{2} \\(([0-9]{4} local \\()?[0-9]{4}Z\\)?\\) with [0-9]+ sorties\\.
    ${sentence}=    Get Text    css:[data-slot="wave-sentence"]
    ${shown}=    Evaluate    re.search(r'\\(([0-9]{4}) local \\(([0-9]{4})Z\\)\\)', $sentence)    modules=re
    ${down_from_zulu}=    Set Variable    ${down_from}
    IF    $shown is not None and $down_from is not None
        # The same time in the account's zone (moved by the sentence's offset), for a build whose field takes local time.
        ${down_from}=    Evaluate    (lambda m, z, d: '%02d%02d' % divmod(((int(d[:2]) * 60 + int(d[2:])) + ((int(m[:2]) * 60 + int(m[2:])) - (int(z[:2]) * 60 + int(z[2:])))) % 1440, 60))($shown.group(1), $shown.group(2), $down_from)
    END
    Element Should Not Contain    css:[data-slot="wave-sentence"]    Planned with
    ${how}=    Set Variable    css:[data-slot="solver-details"]
    ${open}=    Get Element Attribute    ${how}    open
    Should Be Equal    ${open}    ${None}
    Click Element    xpath://*[@data-slot="solver-details"]//*[normalize-space()="How this was worked out"]
    Wait Until Keyword Succeeds    10s    250ms    Element Text Should Match    css:[data-slot="solver-details"] [data-slot="plan-solver-used"]
    ...    ^Planned with (Gurobi|HiGHS) in [0-9.]+ s\\.$
    Wait Until Page Contains    Sea state and wind from the forecast for the beach area.
    IF    ${wide}
        ${timeline}=    Wait For Role Element    group    Waves timeline by connector    exact=${True}
        Wait Until Element Is Visible    css:[data-slot="sortie-bar"]
    ELSE
        ${tabs}=    Count Role Elements    tab    Timeline    exact=${True}
        Should Be Equal As Integers    ${tabs}    0
        Verify Role Element Visible    table    /Sorties by launch time/
    END
    Run Accessibility Audit    include_selector=main
    Page Should Not Scroll Sideways
    Wait Until Keyword Succeeds    20s    1s    Tab Should Be Selected After Click    Serials
    Click Role Element    button    /^Why S[0-9A-Za-z-]+:/
    ${sheet}=    Wait For Role Element    dialog
    IF    ${is_mock}
        Verify Element Contains Text    [role="dialog"] [data-slot="serial-explanation"]    Lands on LZ Bluebird
    ELSE
        Verify Element Contains Text    [role="dialog"] [data-slot="serial-explanation"]    \\S    is_regex=${True}
    END
    Press Key Combo    Escape
    Verify Role Element Hidden    dialog
    Wait Until Keyword Succeeds    20s    1s    Tab Should Be Selected After Click    Map replay
    Verify Role Element Visible    button    Play    exact=${True}
    ${slider}=    Wait For Role Element    slider
    Execute Javascript
    ...    const s = arguments[0]; const set = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set;
    ...    set.call(s, '90'); s.dispatchEvent(new Event('input', {bubbles: true})); s.dispatchEvent(new Event('change', {bubbles: true}));
    ...    ARGUMENTS    ${slider}
    Verify Element Contains Text    [data-slot="replay-words"]    out:
    IF    $down_from is not None
        # The field's hint says which zone it takes ("Zulu, as HHMM." on the current build).
        ${field}=    Get WebElement    xpath://label[normalize-space()="Down from"]/following::input[1]
        ${hint}=    Execute Javascript
        ...    return (arguments[0].getAttribute('aria-describedby') || '').split(/\\s+/).map((i) => document.getElementById(i)).filter(Boolean).map((e) => e.textContent).join(' ');
        ...    ARGUMENTS    ${field}
        ${down_from}=    Set Variable If    'Zulu' in $hint or 'local' not in $hint.lower()    ${down_from_zulu}    ${down_from}
        Log    Down from ${down_from} (field hint: ${hint})
        Input Text    ${field}    ${down_from}
    ELSE
        Log    The plan has no H-hour, so the connector is down for the whole plan.    WARN
    END
    # The heading is "Plan <id>" with the database id (1 on the mock; any number on a shared site such as live).
    ${first}=    Get Text    id:wave-summary
    ${first_id}=    Evaluate    re.match(r'Plan ([0-9]+)', $first.strip()).group(1)    modules=re
    Click Role Element    button    Re-plan    exact=${True}
    # Re-plan asks for Gurobi again (the site default); on a site where Gurobi stops, take HiGHS as for the first plan.
    # Gurobi's machine can take up to 5 minutes to start.
    ${state}=    Wait Until Keyword Succeeds    6 min    2s    Re-plan State    ${first_id}
    IF    $state == 'gurobi-stop'
        Execute Javascript
        ...    const card = document.querySelector('form[aria-label="Mark a connector down and re-plan"]').parentElement;
        ...    const b = [...card.querySelectorAll('button')].find((x) => /^Plan with HiGHS instead/.test(x.textContent.trim()));
        ...    b.scrollIntoView({block: 'center', behavior: 'instant'}); b.click();
        ${state}=    Wait Until Keyword Succeeds    3 min    2s    Re-plan State    ${first_id}
    END
    Should Be Equal    ${state}    replanned    Re-plan did not finish: ${state}
    Verify Element Contains Text    [data-slot="wave-difference"]    serials? moved to another sortie\\.    is_regex=${True}
    Verify Role Element Visible    table    /Serials moved by the re-plan/    within=[data-slot="wave-difference"]
    # The tab is "Not landed (<count>)". Each serial not landed shows "(<id>, wave <n>, priority <p>)" and the
    # optimizer's reason; the mock's reason is fixed, a real planner's wording varies ("No sortie had room for it…").
    ${tab}=    Wait For Role Element    tab    /^Not landed \\([0-9]+\\)$/
    ${tab_name}=    Get Text    ${tab}
    ${count}=    Evaluate    int(re.search(r'\\(([0-9]+)\\)', $tab_name).group(1))    modules=re
    Click Role Element    tab    /^Not landed \\([0-9]+\\)$/
    IF    ${is_mock}
        Verify Element Contains Text    [aria-label="Serials not landed"]    Not landed before the end
    ELSE IF    ${count} > 0
        Verify Element Contains Text    [aria-label="Serials not landed"]
        ...    \\(S[0-9A-Za-z-]+, wave [^,)]+, priority [0-9]+\\)\\s+\\S    is_regex=${True}
    ELSE
        Verify Element Contains Text    main    Every serial lands.
    END
    Run Accessibility Audit    include_selector=main
    Page Should Not Scroll Sideways
