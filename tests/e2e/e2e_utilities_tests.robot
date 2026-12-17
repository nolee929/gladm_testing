*** Settings ***
Documentation     WP-11 Utilities, motor pool, naval, safety and watch log (E2E Test Port Tracker, tag wp-11). Ported from
...               gladm/ui/e2e:
...               - manuals-report-problem, mishap-bulk-archive, mishap-trip-picker, motorpool, motorpool-parked-it,
...                 motorpool-setup, naval, naval-last-position-1321, safety-graduate, safety-mishap-stale-edit,
...                 safety-wp92, urgent-watch-alert, utilities-board, utilities-dispatch, utilities-files, utilities-home,
...                 utilities-operations, utilities-posture, utilities-quick-look, utilities-reports,
...                 utilities-request-export, utilities-requests, utilities-tour, watchlog-general-user,
...                 watchlog-occurred-at, workflow-override-mishap, workflow-override-peek, workflow-override-usr
...               One test per Playwright test per size and theme: the spec's sizes and themes when it sets them, else 1440,
...               and 390 too when the test has a phone branch. The steps the tests share are in
...               resources/e2e_utilities_steps.resource.
...               The journeys J14 (safety), J15 (watch log), J40 (motor pool), J41/J66 (naval) and J48/J57 (utilities) in
...               tests/journeys only open these pages and check their headings and main controls; these tests check what the
...               specs check and do not repeat the journeys' steps. J88, J90 and J91 are guides only (gladm/ui
...               docs/journeys), with no Robot journey to compare. The naval pages open with WP-10's Open Naval Page (now in
...               resources/e2e_supply_steps.resource); MEU sustainment and resupply (WP-10) are not repeated.
...               Live mode is read-only: pages, sheets, menus and dialogs are opened, walked and left with Cancel or Escape
...               before their write. Nothing is saved, created, sent, accepted, dispatched (sent out, brought in), parked,
...               moved, archived or recovered, overridden, reported (Report this problem, mishaps, watch log entries),
...               uploaded, edited, approved or deleted, and no file is downloaded (every download on these pages records
...               the export first, POST /exports/record). Every live test blocks the writes of these pages as a backstop
...               (${UT_WRITES}, non-GET only) and ends by checking that the page tried none (Utilities Writes Should Not
...               Have Been Tried, or Supply Writes Should Not Have Been Tried on the naval pages). Live runs with the
...               account's own roles and data (its first citation, Draft mishap, motor pool vehicle, operation and site,
...               Utilities request); a test skips when the account cannot open the page or has no suitable record. Fixture
...               values (HQ-12, Lot A, USS Boxer, Op Iron Well, Site Snow, UVS-PRAC-0001, Camp Horno, Sgt Hale, ...) are
...               checked in mock mode only; mock seeds, mock roles, the mock's Utilities personas and the server-error
...               probe's stand-in answer (a script in the page; nothing is sent) are client-side only. No POST is let
...               through on live: these pages read with GETs only.
...               Mock-only (tag mock_only): tests whose point is a server write (parking, lots and spaces, archiving,
...               a mishap saved or edited, stale edits, overrides, accepting, sending out, bringing in, logging today,
...               files, planning and locking an operation, TMRs from an operation, a saved draft, a request sent, watch
...               log entries) or that need the mock's role switch, personas or seeds (the Utilities chief, requester and
...               Marine homes, the urgent watch alert, the board cap, the Utilities tours, a General user).
...               Not ported: the journey and guide pictures (J14, J15, J40, J42, J49 to J57, J13), which are screenshot
...               steps only; the taps and seconds the J49, J51/J52 and J55 walks count (an annotation, not a check).
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_fleet_steps.resource
Resource          ../../resources/e2e_records_steps.resource
Resource          ../../resources/e2e_reports_steps.resource
Resource          ../../resources/e2e_supply_steps.resource
Resource          ../../resources/e2e_utilities_steps.resource
Test Teardown     Run Keywords    Delete Local Ut Requests Of This Test    AND    Delete Created Records As Their Maker
...               AND    Close E2E Browser
Test Tags         e2e    e2e_utilities    wp-11

*** Variables ***
${OPEN_LIST}                [data-testid="combobox-popup"]:not([hidden]) [role="listbox"]
${GP_TENT_OPTION}           /^(Tent, General Purpose|TENT,GENERAL PURPOSE)/
${MANUALS_PROBE_JS}         (function () { const real = window.fetch.bind(window); window.fetch = function (input, init) {
...                         const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
...                         if (/\\/zz-server-error-probe$/.test(url)) { return Promise.resolve(new Response(JSON.stringify({ error: 'Internal server error. Give the correlation id to your system administrator.', correlationId: '5be1-0c9d-77aa' }), { status: 500, headers: { 'Content-Type': 'application/json' } })); }
...                         return real(input, init); }; })();
${MISHAPS}                  protected/safety/mishaps
${CITATIONS}                protected/safety/citations
${MISHAP_ARCHIVE_REASON}    Archives two mishap reports and recovers one (PUT /mishaps/archive, /mishaps/unarchive).
${MISHAP_TRIP_REASON}       Saves a mishap report from the mock's trip M-1006, edits it and adds its vehicle and driver.
${MISHAP_STALE_REASON}      Saves a Draft mishap over someone else's newer save (PUT /mishaps/{id} from the page and the sheet).
${MISHAP_PDF_REASON}        Downloads the mock's report 1 as a PDF (a download records the export first, POST /exports/record).
${CITATION_SAVE_REASON}     Saves a citation's comments (PUT /citations/{id}).
${URGENT_REASON}            The mock's urgent watch alert (gladm.mock.urgentWatchAlert) for an entry logged in a company.
${MOTORPOOL}                protected/motor-pool
${PARKING_REASON}           Moves, parks, swaps and takes vehicles out of spaces (PUT /motor-pool/parking/..., a server write).
${BOARD_CAP_REASON}         The mock's board cap (gladm.mock.motorPoolBoardCap) and parking A-20 (a server write).
${PARKED_IT_REASON}         Parks the mock user's last vehicle and undoes it (PUT /motor-pool/parking/{id}).
${LOT_SETUP_REASON}         Saves a new lot and its spaces (POST /motor-pool/areas, /motor-pool/areas/{id}/spaces).
${UT_BOARD_REASON}          Accepts a request (POST /utilities-support-requests/{id}/actions/accept) as the mock's Utilities chief.
${UT_SEND_REASON}           Sends sites out and undoes it (POST /utilities/operations/{id}/dispatch/...).
${UT_BRING_REASON}          Logs today's numbers and brings a site in, as the mock's site lead (PUT .../daily, POST .../bring-in).
${UT_FILES_REASON}          Uploads, relabels and removes files on a request, a site and an operation.
${UT_HOME_REASON}           Plays the mock's Utilities persona (gladm.mock.utilitiesPersona) and its fixture home.
${UT_START_REASON}          Plays the mock's Utilities chief with a Today job (gladm.mock.extraRoles, gladm.today.job).
${UT_PLAN_REASON}           Plans an operation from a request, adds gear and Marines and locks it (server writes).
${UT_TMRS_REASON}           Saves a TMR from an operation, attaches and takes one off, and cancels the draft (server writes).
${UT_DETAILS_REASON}        Saves an operation's details with an assistant site commander (PUT /utilities/operations/{id}).
${UT_ASK_REASON}            Sends a Utilities request (POST /utilities-support-requests) as the mock's requester.
${UT_DRAFT_REASON}          Saves a Utilities request draft (POST /utilities-support-requests).
${UT_ACCEPT_REASON}           Accepts a request and answers another with Can't support, as the mock's Utilities chief (server writes).
${UT_TOUR_REASON}           The tour is offered to the mock's Utilities chief or site lead (mock roles and personas); the tour's own state is browser-local.
${WATCH_GU_ROLES}           ["GENERALUSER"]
${WATCH_GU_REASON}          Plays a TCPT-only General user (the mock's role switch gladm.mock.roles).
${WATCH_GU_WRITE_REASON}    Logs and changes a watch log entry as a General user (POST and PUT /units/{id}/watchlogs).
${WATCH_LATE_REASON}        Logs a late watch log entry (POST /units/{id}/watchlogs) and checks it among the mock's entries.
${WATCH_AUTHOR_REASON}      Logs and changes a watch log entry (POST and PUT /units/{id}/watchlogs) and checks the mock's Sgt Hale.
${OVERRIDE}                 protected/user/workflow/override
${OVERRIDE_REASON}          Overrides a status with a reason (PUT /mishaps/bulk, POST /utilities-support-requests/{id}/status-override).
# The OSM tile the map asks for, answered with one dot (mock: the mock's fixed tiles instead).
${FIXED_TILES_SEED}         localStorage.setItem('gladm.mock.fixedMapTiles', '1');
# The safety-graduate forwards: old address, the new address (a regex) and the new page's title.
${SG_MISHAPS}               /protected/safety/mishaps(\\?sub=true)?$
${SG_CITATIONS}             /protected/safety/citations(\\?sub=true)?$
# motorpool-setup: about 146 x 100 m, a keep-out in row B, the exit on the east side.
${LOT_CORNERS}              34.68, -77.35\n34.68, -77.3484\n34.6809, -77.3484\n34.6809, -77.35
${LOT_KEEP_OUT}             34.68016, -77.34945\n34.68016, -77.34934\n34.6803, -77.34934\n34.6803, -77.34945
${LOT_EXIT}                 34.68045, -77.34845
${UT_PDF}                   %PDF-1.7\n%mock\n

*** Test Cases ***
# ==============================================================================
# manuals-report-problem.spec.ts (#172, #31)
# ==============================================================================
Manuals Opens In A New Tab And Leaves The Page As It Was At 1440
    [Tags]    spec:manuals-report-problem
    Check Manuals Opens In A New Tab

A Server Error Offers Report This Problem With Its Reference At 1440
    [Documentation]    The server error is a stand-in answer in the page (a script; nothing is sent). Live: Send feedback is
    ...                opened filled in and cancelled, never sent.
    [Tags]    spec:manuals-report-problem
    Check Server Error Report Problem

# ==============================================================================
# mishap-bulk-archive.spec.ts (#772-#776, #1313, #1328)
# ==============================================================================
With Show Archived On The Exported File Says Which Reports Are Archived At 1440
    [Documentation]    Live: the archived-included list and its Export menu only (a download records the export first).
    [Tags]    spec:mishap-bulk-archive
    Check Mishap Export Has The Archived Column

All Dates Says Every Date At 1440
    [Tags]    spec:mishap-bulk-archive
    Check Mishap All Dates

Tick Mishap Reports Archive Them In One Go Then Recover One At 1440
    [Tags]    spec:mishap-bulk-archive    mock_only
    Require Mock Mode    ${MISHAP_ARCHIVE_REASON}
    Check Mishap Bulk Archive    1440    900

Tick Mishap Reports Archive Them In One Go Then Recover One At 390
    [Tags]    spec:mishap-bulk-archive    mock_only
    Require Mock Mode    ${MISHAP_ARCHIVE_REASON}
    Check Mishap Bulk Archive    390    844

The Mishap Search Says What It Finds And A Citation Names What Is Not Recorded At 1440
    [Documentation]    Live: the account's first listed citation (skips when it has none).
    [Tags]    spec:mishap-bulk-archive
    Check Mishap Search And Citation    1440    900

The Mishap Search Says What It Finds And A Citation Names What Is Not Recorded At 390
    [Tags]    spec:mishap-bulk-archive
    Check Mishap Search And Citation    390    844

# ==============================================================================
# mishap-trip-picker.spec.ts (#539)
# ==============================================================================
Pick The Mission And Load And The Mishap Report Fills And Links To The Trip At 1440
    [Tags]    spec:mishap-trip-picker    mock_only
    Require Mock Mode    ${MISHAP_TRIP_REASON}
    Check Mishap Trip Picker    1440    900

Pick The Mission And Load And The Mishap Report Fills And Links To The Trip At 390
    [Tags]    spec:mishap-trip-picker    mock_only
    Require Mock Mode    ${MISHAP_TRIP_REASON}
    Check Mishap Trip Picker    390    844

# ==============================================================================
# motorpool.spec.ts (motor pool planner slices 4 and 5, #1368, #1441, #1444)
# ==============================================================================
Motor Pool Parking Board At 1440
    [Documentation]    On desktop also drags a vehicle onto an empty space (HTML5 drag events sent in the page).
    [Tags]    spec:motorpool    mock_only
    Require Mock Mode    ${PARKING_REASON}
    Check Parking Board    1440    900

Motor Pool Parking Board At 768
    [Tags]    spec:motorpool    mock_only
    Require Mock Mode    ${PARKING_REASON}
    Check Parking Board    768    1024

Motor Pool Parking Board At 390
    [Tags]    spec:motorpool    mock_only
    Require Mock Mode    ${PARKING_REASON}
    Check Parking Board    390    844

Motor Pool Parking Board At 844 By 390
    [Tags]    spec:motorpool    mock_only
    Require Mock Mode    ${PARKING_REASON}
    Check Parking Board    844    390

The Menu Lists Motor Pool Under Equipment And Maintenance At 1440
    [Documentation]    The menu picture is not ported.
    [Tags]    spec:motorpool
    Check Motor Pool In The Menu

Find A Vehicle Reaches Vehicles Past The Board's List At 1440
    [Tags]    spec:motorpool    mock_only
    Require Mock Mode    ${BOARD_CAP_REASON}
    Check Find Past The Board List    1440    900

Find A Vehicle Reaches Vehicles Past The Board's List At 390
    [Tags]    spec:motorpool    mock_only
    Require Mock Mode    ${BOARD_CAP_REASON}
    Check Find Past The Board List    390    844

Faded Tiles Keep AA Contrast While Searching Light At 1440
    [Documentation]    Live: the account's own board, searched for its first parked vehicle (skips when none is parked).
    [Tags]    spec:motorpool
    Check Faded Tiles    light    1440    900

Faded Tiles Keep AA Contrast While Searching Light At 390
    [Tags]    spec:motorpool
    Check Faded Tiles    light    390    844

Faded Tiles Keep AA Contrast While Searching Dark At 1440
    [Tags]    spec:motorpool
    Check Faded Tiles    dark    1440    900

Faded Tiles Keep AA Contrast While Searching Dark At 390
    [Tags]    spec:motorpool
    Check Faded Tiles    dark    390    844

# ==============================================================================
# motorpool-parked-it.spec.ts (motor pool slice 7)
# ==============================================================================
Motor Pool I Parked It At 390
    [Tags]    spec:motorpool-parked-it    mock_only
    Require Mock Mode    ${PARKED_IT_REASON}
    Check I Parked It    390    844

Motor Pool I Parked It At 844 By 390
    [Tags]    spec:motorpool-parked-it    mock_only
    Require Mock Mode    ${PARKED_IT_REASON}
    Check I Parked It    844    390

Motor Pool On A Computer Has No I Parked It And Set Up Has Its Own Address At 1440
    [Documentation]    Live: Set up a lot is opened (nothing is saved) and Back returns to the board; skips when the
    ...                account may not set up a lot. The J40 picture is not ported.
    [Tags]    spec:motorpool-parked-it
    Check Motor Pool On A Computer

# ==============================================================================
# motorpool-setup.spec.ts (motor pool planner slice 6)
# ==============================================================================
Motor Pool Set Up A Lot At 1440
    [Documentation]    Also changes Lot C to two rows: the other 12 spaces go only with a reason.
    [Tags]    spec:motorpool-setup    mock_only
    Require Mock Mode    ${LOT_SETUP_REASON}
    Check Set Up A Lot    1440    900

Motor Pool Set Up A Lot At 768
    [Tags]    spec:motorpool-setup    mock_only
    Require Mock Mode    ${LOT_SETUP_REASON}
    Check Set Up A Lot    768    1024

Motor Pool On A Phone Has No Set Up And Shows The Lot Read Only At 390
    [Documentation]    Live: the account's first lot (skips when the board has none).
    [Tags]    spec:motorpool-setup
    Check Lot Read Only On A Phone    390    844

Motor Pool On A Phone Has No Set Up And Shows The Lot Read Only At 844 By 390
    [Tags]    spec:motorpool-setup
    Check Lot Read Only On A Phone    844    390

# ==============================================================================
# naval.spec.ts (naval slice 1)
# ==============================================================================
ARG-MEU Picture And Ship Classes And Connectors At 1440
    [Documentation]    Live: the account's own ARG-MEU (skips when it has no naval role or no ship). The J42 pictures are
    ...                not ported.
    [Tags]    spec:naval
    Check ARG MEU Picture    1440    900

ARG-MEU Picture And Ship Classes And Connectors At 768
    [Tags]    spec:naval
    Check ARG MEU Picture    768    1024

ARG-MEU Picture And Ship Classes And Connectors At 390
    [Tags]    spec:naval
    Check ARG MEU Picture    390    844

ARG-MEU Picture And Ship Classes And Connectors At 844 By 390
    [Tags]    spec:naval
    Check ARG MEU Picture    844    390

# ==============================================================================
# naval-last-position-1321.spec.ts (#1321)
# ==============================================================================
A Ship's Last Position Opens The Map On That Ship At 1440
    [Documentation]    Live: the account's first ship with a last position. Mock: the mock's fixed map tiles stand in for
    ...                the OSM tiles the spec answers with one dot.
    [Tags]    spec:naval-last-position-1321
    Check Ship Last Position    1440    900

A Ship's Last Position Opens The Map On That Ship At 390
    [Tags]    spec:naval-last-position-1321
    Check Ship Last Position    390    844

# ==============================================================================
# safety-graduate.spec.ts (safety plan S29, #667, #823, #997)
# ==============================================================================
The Old Mishap Address Forwards To Mishaps At 1440
    [Tags]    spec:safety-graduate
    Check Safety Forward    protected/mishap    ${SG_MISHAPS}    Mishaps

The Old Add Mishap Address Forwards To Add A Mishap At 1440
    [Tags]    spec:safety-graduate
    Check Safety Forward    protected/mishap/add    /protected/safety/mishaps/new$    Add a mishap

The Old Add Mishap Address With A Master Log Entry Keeps It At 1440
    [Tags]    spec:safety-graduate
    Check Safety Forward    protected/mishap/add?masterLogId=77    /protected/safety/mishaps/new\\?masterLogId=77$    Add a mishap

The Old Mishap Report Address Forwards To Mishaps At 1440
    [Tags]    spec:safety-graduate
    Check Safety Forward    protected/mishap/report    ${SG_MISHAPS}    Mishaps

The Old Mishap Export Address Forwards To Mishaps At 1440
    [Tags]    spec:safety-graduate
    Check Safety Forward    protected/safety/mishaps/export    ${SG_MISHAPS}    Mishaps

The Old Citation Address Forwards To Citations At 1440
    [Tags]    spec:safety-graduate
    Check Safety Forward    protected/citation    ${SG_CITATIONS}    Citations

The Old Add Citation Address Forwards To Add A Citation At 1440
    [Tags]    spec:safety-graduate
    Check Safety Forward    protected/citation/add    /protected/safety/citations/new$    Add a citation

The Old Citation Recovery Address Forwards To Archived Citations At 1440
    [Tags]    spec:safety-graduate
    Check Safety Forward    protected/citation/recovery    /protected/safety/citations\\?archived=true(&sub=true)?$    /citations/i

The Menu Opens The New Safety Pages At 1440
    [Documentation]    Live: skips when the account's Watch menu has no Mishaps. J14's menu picture is not ported.
    [Tags]    spec:safety-graduate
    Check Safety Menu

A Citation's Edit Sheet Closes On Save With The Toast At 1440
    [Tags]    spec:safety-graduate    mock_only
    Require Mock Mode    ${CITATION_SAVE_REASON}
    Check Citation Edit Saves

# ==============================================================================
# safety-mishap-stale-edit.spec.ts (#1362)
# ==============================================================================
A Stale Mishap Edit Does Not Undo Newer Notes And Asks Mine Or Theirs At 1440
    [Tags]    spec:safety-mishap-stale-edit    mock_only
    Require Mock Mode    ${MISHAP_STALE_REASON}
    Check Stale Mishap Edit    1440    900

A Stale Mishap Edit Does Not Undo Newer Notes And Asks Mine Or Theirs At 768
    [Tags]    spec:safety-mishap-stale-edit    mock_only
    Require Mock Mode    ${MISHAP_STALE_REASON}
    Check Stale Mishap Edit    768    1024

A Stale Mishap Edit Does Not Undo Newer Notes And Asks Mine Or Theirs At 390
    [Tags]    spec:safety-mishap-stale-edit    mock_only
    Require Mock Mode    ${MISHAP_STALE_REASON}
    Check Stale Mishap Edit    390    844

# ==============================================================================
# safety-wp92.spec.ts (#540, #577, #579, #584, #590, #602, #970, #1309, #1318)
# ==============================================================================
Mishaps Filters Line Up And Export Offers Equipment Passengers And Files At 1440
    [Documentation]    The Export menu is opened and left with Escape. J14's picture is not ported.
    [Tags]    spec:safety-wp92
    Check Mishap Filters And Export Menu    1440    900

Mishaps Filters Line Up And Export Offers Equipment Passengers And Files At 390
    [Tags]    spec:safety-wp92
    Check Mishap Filters And Export Menu    390    844

Tick Citations And Export Just Those At 1440
    [Documentation]    Live: ticking is in the page only; the export menu is opened and left with Escape.
    [Tags]    spec:safety-wp92
    Check Citations Export Ticked    1440    900

Tick Citations And Export Just Those At 390
    [Tags]    spec:safety-wp92
    Check Citations Export Ticked    390    844

A Draft Mishap Says Edit And Its Sheet Opens On Its Title And Can Change The Mishap Unit At 1440
    [Documentation]    Live: the account's first Draft (skips when it lists none); the sheet is closed unsaved.
    [Tags]    spec:safety-wp92
    Check Draft Mishap Edit Sheet

A Mishap PDF Prints The Narrative Investigation Date Vehicle And Person Facts At 1440
    [Tags]    spec:safety-wp92    mock_only
    Require Mock Mode    ${MISHAP_PDF_REASON}
    Check Mishap PDF

Form Library Previews A Form On The Page At 1440
    [Documentation]    J14/J15's picture is not ported.
    [Tags]    spec:safety-wp92
    Check Form Library Preview    1440    900

Form Library Previews A Form On The Page At 390
    [Tags]    spec:safety-wp92
    Check Form Library Preview    390    844

# ==============================================================================
# urgent-watch-alert.spec.ts (CLC2S R896 / R893)
# ==============================================================================
An Urgent Entry In A Company Reaches The Battalion Watch's Bell And Opens That Log At 1440
    [Tags]    spec:urgent-watch-alert    mock_only
    Require Mock Mode    ${URGENT_REASON}
    Check Urgent Watch Alert    1440    900

An Urgent Entry In A Company Reaches The Battalion Watch's Bell And Opens That Log At 390
    [Tags]    spec:urgent-watch-alert    mock_only
    Require Mock Mode    ${URGENT_REASON}
    Check Urgent Watch Alert    390    844

# ==============================================================================
# utilities-board.spec.ts (J56, UT-45, UT-39, UT-32, #367, #1117)
# ==============================================================================
J56 Run The Day From The Utilities Board At 1440
    [Tags]    spec:utilities-board    mock_only
    Require Mock Mode    ${UT_BOARD_REASON}
    Check Utilities Board    light    1440    900

J56 Run The Day From The Utilities Board At 768
    [Tags]    spec:utilities-board    mock_only
    Require Mock Mode    ${UT_BOARD_REASON}
    Check Utilities Board    light    768    1024

J56 Run The Day From The Utilities Board At 390
    [Tags]    spec:utilities-board    mock_only
    Require Mock Mode    ${UT_BOARD_REASON}
    Check Utilities Board    light    390    844

J56 Run The Day From The Utilities Board At 844 By 390
    [Tags]    spec:utilities-board    mock_only
    Require Mock Mode    ${UT_BOARD_REASON}
    Check Utilities Board    light    844    390

J56 Run The Day From The Utilities Board Dark At 1440
    [Tags]    spec:utilities-board    mock_only
    Require Mock Mode    ${UT_BOARD_REASON}
    Check Utilities Board    dark    1440    900

J56 Run The Day From The Utilities Board Dark At 390
    [Tags]    spec:utilities-board    mock_only
    Require Mock Mode    ${UT_BOARD_REASON}
    Check Utilities Board    dark    390    844

# ==============================================================================
# utilities-dispatch.spec.ts (J53, J54, J55, UT-25, UT-26, UT-41, UT-42, b61, V605, V613, R128)
# ==============================================================================
J53 Send All Out And Undo At 1440
    [Tags]    spec:utilities-dispatch    mock_only
    Require Mock Mode    ${UT_SEND_REASON}
    Check Send All Out And Undo    light    1440    900

J53 Send All Out And Undo At 768
    [Tags]    spec:utilities-dispatch    mock_only
    Require Mock Mode    ${UT_SEND_REASON}
    Check Send All Out And Undo    light    768    1024

J53 Send All Out And Undo At 390
    [Tags]    spec:utilities-dispatch    mock_only
    Require Mock Mode    ${UT_SEND_REASON}
    Check Send All Out And Undo    light    390    844

J53 Send All Out And Undo Dark At 1440
    [Tags]    spec:utilities-dispatch    mock_only
    Require Mock Mode    ${UT_SEND_REASON}
    Check Send All Out And Undo    dark    1440    900

J53 Send All Out And Undo Dark At 390
    [Tags]    spec:utilities-dispatch    mock_only
    Require Mock Mode    ${UT_SEND_REASON}
    Check Send All Out And Undo    dark    390    844

J54 And J55 Log Today And Bring A Site In On The Site Lead's Phone At 1440
    [Tags]    spec:utilities-dispatch    mock_only
    Require Mock Mode    ${UT_BRING_REASON}
    Check Log Today And Bring In    light    1440    900

J54 And J55 Log Today And Bring A Site In On The Site Lead's Phone At 768
    [Tags]    spec:utilities-dispatch    mock_only
    Require Mock Mode    ${UT_BRING_REASON}
    Check Log Today And Bring In    light    768    1024

J54 And J55 Log Today And Bring A Site In On The Site Lead's Phone At 390
    [Tags]    spec:utilities-dispatch    mock_only
    Require Mock Mode    ${UT_BRING_REASON}
    Check Log Today And Bring In    light    390    844

J54 And J55 Log Today And Bring A Site In On The Site Lead's Phone Dark At 1440
    [Tags]    spec:utilities-dispatch    mock_only
    Require Mock Mode    ${UT_BRING_REASON}
    Check Log Today And Bring In    dark    1440    900

J54 And J55 Log Today And Bring A Site In On The Site Lead's Phone Dark At 390
    [Tags]    spec:utilities-dispatch    mock_only
    Require Mock Mode    ${UT_BRING_REASON}
    Check Log Today And Bring In    dark    390    844

# ==============================================================================
# utilities-files.spec.ts (MLS2REQ-695, -1966, #853)
# ==============================================================================
Files On A Request An Operation And A Site At 1440
    [Tags]    spec:utilities-files    mock_only
    Require Mock Mode    ${UT_FILES_REASON}
    Check Utilities Files    1440    900

Files On A Request An Operation And A Site At 768
    [Tags]    spec:utilities-files    mock_only
    Require Mock Mode    ${UT_FILES_REASON}
    Check Utilities Files    768    1024

Files On A Request An Operation And A Site At 390
    [Tags]    spec:utilities-files    mock_only
    Require Mock Mode    ${UT_FILES_REASON}
    Check Utilities Files    390    844

# ==============================================================================
# utilities-home.spec.ts (UT-47): the chief, a requester at 1st Marines, a utilities Marine
# ==============================================================================
Utilities Home For The Chief At 1440
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    chief    light    1440    900

Utilities Home For The Chief At 768
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    chief    light    768    1024

Utilities Home For The Chief At 390
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    chief    light    390    844

Utilities Home For The Chief At 844 By 390
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    chief    light    844    390

Utilities Home For The Chief Dark At 1440
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    chief    dark    1440    900

Utilities Home For The Chief Dark At 390
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    chief    dark    390    844

Utilities Home For A Requester At 1440
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    requester    light    1440    900

Utilities Home For A Requester At 768
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    requester    light    768    1024

Utilities Home For A Requester At 390
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    requester    light    390    844

Utilities Home For A Requester At 844 By 390
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    requester    light    844    390

Utilities Home For A Requester Dark At 1440
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    requester    dark    1440    900

Utilities Home For A Requester Dark At 390
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    requester    dark    390    844

Utilities Home For A Utilities Marine At 1440
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    marine    light    1440    900

Utilities Home For A Utilities Marine At 768
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    marine    light    768    1024

Utilities Home For A Utilities Marine At 390
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    marine    light    390    844

Utilities Home For A Utilities Marine At 844 By 390
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    marine    light    844    390

Utilities Home For A Utilities Marine Dark At 1440
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    marine    dark    1440    900

Utilities Home For A Utilities Marine Dark At 390
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_HOME_REASON}
    Check Utilities Home    marine    dark    390    844

The Utilities Chief's Start Here Leads With Utilities And One Tap Opens It At 1440
    [Tags]    spec:utilities-home    mock_only
    Require Mock Mode    ${UT_START_REASON}
    Check Chief Start Here

# ==============================================================================
# utilities-operations.spec.ts (J51, J52, UT-17 to UT-24, R41-R43, R54, UT-064, #982, #137, b62 F1, R8-R40, R9-R153)
# ==============================================================================
J51 And J52 Plan An Operation From A Request And Lock It At 1440
    [Tags]    spec:utilities-operations    mock_only
    Require Mock Mode    ${UT_PLAN_REASON}
    Check Plan And Lock An Operation    light    1440    900

J51 And J52 Plan An Operation From A Request And Lock It At 768
    [Tags]    spec:utilities-operations    mock_only
    Require Mock Mode    ${UT_PLAN_REASON}
    Check Plan And Lock An Operation    light    768    1024

J51 And J52 Plan An Operation From A Request And Lock It At 390
    [Tags]    spec:utilities-operations    mock_only
    Require Mock Mode    ${UT_PLAN_REASON}
    Check Plan And Lock An Operation    light    390    844

J51 And J52 Plan An Operation From A Request And Lock It Dark At 1440
    [Tags]    spec:utilities-operations    mock_only
    Require Mock Mode    ${UT_PLAN_REASON}
    Check Plan And Lock An Operation    dark    1440    900

J51 And J52 Plan An Operation From A Request And Lock It Dark At 390
    [Tags]    spec:utilities-operations    mock_only
    Require Mock Mode    ${UT_PLAN_REASON}
    Check Plan And Lock An Operation    dark    390    844

TMRs From An Operation Made Pre-Filled Attached By Number And Listed At 1440
    [Tags]    spec:utilities-operations    mock_only
    Require Mock Mode    ${UT_TMRS_REASON}
    Check TMRs From An Operation    1440    900

TMRs From An Operation Made Pre-Filled Attached By Number And Listed At 768
    [Tags]    spec:utilities-operations    mock_only
    Require Mock Mode    ${UT_TMRS_REASON}
    Check TMRs From An Operation    768    1024

TMRs From An Operation Made Pre-Filled Attached By Number And Listed At 390
    [Tags]    spec:utilities-operations    mock_only
    Require Mock Mode    ${UT_TMRS_REASON}
    Check TMRs From An Operation    390    844

The Operation Board Filters With Counts And A Teaching Empty State At 1440
    [Documentation]    Live: the account's own operations; the Canceled filter shows its empty state only when it has none.
    [Tags]    spec:utilities-operations
    Check Operation Board Filters

J51 Operations List Made By Me More Filters And Site Commander At 1440
    [Documentation]    Live: the filters only change the view (and the address); skips when the account lists no operation.
    [Tags]    spec:utilities-operations
    Check Operations List Filters    1440    900

J51 Operations List Made By Me More Filters And Site Commander At 768
    [Tags]    spec:utilities-operations
    Check Operations List Filters    768    1024

J51 Operations List Made By Me More Filters And Site Commander At 390
    [Tags]    spec:utilities-operations
    Check Operations List Filters    390    844

An Operation Exports As An Excel Workbook At 1440
    [Documentation]    Live: the account's first operation's Export menu only (a download records the export first).
    [Tags]    spec:utilities-operations
    Check Operation Excel Export

Details With A Site Needs Both Commanders To Save At 1440
    [Tags]    spec:utilities-operations    mock_only
    Require Mock Mode    ${UT_DETAILS_REASON}
    Check Operation Details Commanders

Print Log Opens The Site Operation Log As A PDF At 1440
    [Documentation]    Live: the account's first site's Print log button only (the log records the export first). The J52
    ...                picture is not ported.
    [Tags]    spec:utilities-operations
    Check Print Operation Log

The Form Library Makes The Blank Operation Log And Extension Sheets At 1440
    [Documentation]    Live: the Form Library's buttons only (a download records the export first). The picture is not
    ...                ported.
    [Tags]    spec:utilities-operations
    Check Blank Operation Log Forms

# ==============================================================================
# utilities-posture.spec.ts (J57 steps 7-8, J52, UT-31, UT-36)
# ==============================================================================
J57 Utilities Posture And J52 Suggested Gear At 1440
    [Documentation]    Live: the posture report, then the account's first site's suggested gear: the load is typed and
    ...                never saved (saving it is a write).
    [Tags]    spec:utilities-posture
    Check Posture And Suggested Gear    1440    900

J57 Utilities Posture And J52 Suggested Gear At 768
    [Tags]    spec:utilities-posture
    Check Posture And Suggested Gear    768    1024

J57 Utilities Posture And J52 Suggested Gear At 390
    [Tags]    spec:utilities-posture
    Check Posture And Suggested Gear    390    844

# ==============================================================================
# utilities-quick-look.spec.ts (UT-009, UT-053, UT-064)
# ==============================================================================
Quick Look From The Lists And GCSS In Add Gear At 1440
    [Documentation]    Live: Quick look on the account's request list and Add gear on its first site (left with Escape);
    ...                live stops before UT-064 (a TMR is saved and cancelled).
    [Tags]    spec:utilities-quick-look
    Check Utilities Quick Look    1440    900

Quick Look From The Lists And GCSS In Add Gear At 390
    [Tags]    spec:utilities-quick-look
    Check Utilities Quick Look    390    844

# ==============================================================================
# utilities-reports.spec.ts (J57, UT-43, UT-44, #321)
# ==============================================================================
J57 License Coverage And Dispatcher Activity At 1440
    [Documentation]    Live: the account's own coverage and dispatchers; the Export menu is opened, never pressed.
    [Tags]    spec:utilities-reports
    Check License Coverage And Dispatchers    light    1440    900

J57 License Coverage And Dispatcher Activity At 768
    [Tags]    spec:utilities-reports
    Check License Coverage And Dispatchers    light    768    1024

J57 License Coverage And Dispatcher Activity At 390
    [Tags]    spec:utilities-reports
    Check License Coverage And Dispatchers    light    390    844

J57 License Coverage And Dispatcher Activity At 844 By 390
    [Tags]    spec:utilities-reports
    Check License Coverage And Dispatchers    light    844    390

J57 License Coverage And Dispatcher Activity Dark At 1440
    [Tags]    spec:utilities-reports
    Check License Coverage And Dispatchers    dark    1440    900

J57 License Coverage And Dispatcher Activity Dark At 390
    [Tags]    spec:utilities-reports
    Check License Coverage And Dispatchers    dark    390    844

# ==============================================================================
# utilities-request-export.spec.ts (R162, R237)
# ==============================================================================
Export A Request AutoDise File And Whole Request At 1440
    [Documentation]    Live: the account's first request's Export menu only (a download records the export first).
    [Tags]    spec:utilities-request-export
    Check Request Export    1440    900

Export A Request AutoDise File And Whole Request At 768
    [Tags]    spec:utilities-request-export
    Check Request Export    768    1024

Export A Request AutoDise File And Whole Request At 390
    [Tags]    spec:utilities-request-export
    Check Request Export    390    844

# ==============================================================================
# utilities-requests.spec.ts (J49, J50, UT-06 to UT-12, #831, #845-#851, #954, #958, #1364, #1388, #1390)
# ==============================================================================
J49 Ask For A Generator And Showers At 1440
    [Tags]    spec:utilities-requests    mock_only
    Require Mock Mode    ${UT_ASK_REASON}
    Check Ask For Generator And Showers    light    1440    900

J49 Ask For A Generator And Showers At 768
    [Tags]    spec:utilities-requests    mock_only
    Require Mock Mode    ${UT_ASK_REASON}
    Check Ask For Generator And Showers    light    768    1024

J49 Ask For A Generator And Showers At 390
    [Tags]    spec:utilities-requests    mock_only
    Require Mock Mode    ${UT_ASK_REASON}
    Check Ask For Generator And Showers    light    390    844

J49 Ask For A Generator And Showers Dark At 1440
    [Tags]    spec:utilities-requests    mock_only
    Require Mock Mode    ${UT_ASK_REASON}
    Check Ask For Generator And Showers    dark    1440    900

J49 Ask For A Generator And Showers Dark At 390
    [Tags]    spec:utilities-requests    mock_only
    Require Mock Mode    ${UT_ASK_REASON}
    Check Ask For Generator And Showers    dark    390    844

J49 Where And The Exercise Come From GLADM's Lists At 1440
    [Documentation]    Live: the account's own places and exercises (the exercise part skips when it has none); nothing is
    ...                saved.
    [Tags]    spec:utilities-requests    needs-review
    Check Where And Exercise Lists    1440    900

J49 Where And The Exercise Come From GLADM's Lists At 768
    [Tags]    spec:utilities-requests    needs-review
    Check Where And Exercise Lists    768    1024

J49 Where And The Exercise Come From GLADM's Lists At 390
    [Tags]    spec:utilities-requests    needs-review
    Check Where And Exercise Lists    390    844

J49 Add A Tent Item Or System Searches Every GLADM List At 1440
    [Documentation]    Live: nothing is saved; the three groups are checked in mock mode (the live lists may lack one).
    [Tags]    spec:utilities-requests
    Check Item Search Lists    1440    900

J49 Add A Tent Item Or System Searches Every GLADM List At 768
    [Tags]    spec:utilities-requests
    Check Item Search Lists    768    1024

J49 Add A Tent Item Or System Searches Every GLADM List At 390
    [Tags]    spec:utilities-requests
    Check Item Search Lists    390    844

J50 The Chief Accepts One Request And Can't Support Another At 1440
    [Tags]    spec:utilities-requests    mock_only
    Require Mock Mode    ${UT_ACCEPT_REASON}
    Check Chief Accepts And Cannot Support    1440    900

J50 The Chief Accepts One Request And Can't Support Another At 768
    [Tags]    spec:utilities-requests    mock_only
    Require Mock Mode    ${UT_ACCEPT_REASON}
    Check Chief Accepts And Cannot Support    768    1024

J50 The Chief Accepts One Request And Can't Support Another At 390
    [Tags]    spec:utilities-requests    mock_only
    Require Mock Mode    ${UT_ACCEPT_REASON}
    Check Chief Accepts And Cannot Support    390    844

J50 More Filters Narrow The List And Stay In The Address At 1440
    [Documentation]    Live: the account's own requests; the Urgent filter only narrows the list (nothing is saved).
    [Tags]    spec:utilities-requests
    Check Request More Filters    1440    900

J50 More Filters Narrow The List And Stay In The Address At 768
    [Tags]    spec:utilities-requests
    Check Request More Filters    768    1024

J50 More Filters Narrow The List And Stay In The Address At 390
    [Tags]    spec:utilities-requests
    Check Request More Filters    390    844

The Location Card Fits A Tablet At 768
    [Documentation]    Live: the account's own first place, tent and Utilities item; nothing is saved.
    [Tags]    spec:utilities-requests    needs-review
    Check Location Card Fits    768    1024

The Location Card Fits A Phone At 390
    [Tags]    spec:utilities-requests    needs-review
    Check Location Card Fits    390    844

The Form Says Lights Laptops And Radios Go Under A Tent At 1440
    [Documentation]    Live: skips when the site's Utilities items have no GP Tent or TWPS; nothing is saved.
    [Tags]    spec:utilities-requests
    Check Consumers Go Under A Tent    1440    900

The Form Says Lights Laptops And Radios Go Under A Tent At 768
    [Tags]    spec:utilities-requests
    Check Consumers Go Under A Tent    768    1024

The Form Says Lights Laptops And Radios Go Under A Tent At 390
    [Tags]    spec:utilities-requests
    Check Consumers Go Under A Tent    390    844

A Tent From The Supply Catalog Takes A Laptop At 1440
    [Documentation]    Live: skips when the catalog has no general purpose tent; stops before Send (a server write).
    [Tags]    spec:utilities-requests
    Check Catalog Tent Takes A Laptop    1440    900

A Tent From The Supply Catalog Takes A Laptop At 768
    [Tags]    spec:utilities-requests
    Check Catalog Tent Takes A Laptop    768    1024

A Tent From The Supply Catalog Takes A Laptop At 390
    [Tags]    spec:utilities-requests
    Check Catalog Tent Takes A Laptop    390    844

Starting Again In The Same Tab Continues The Saved Draft At 1440
    [Tags]    spec:utilities-requests    mock_only
    Require Mock Mode    ${UT_DRAFT_REASON}
    Check Saved Draft Continues

The Check And Send Step Reads The Form As It Is Now At 1440
    [Documentation]    Live: the phone is cleared in the form only; Send stays disabled and is never pressed.
    [Tags]    spec:utilities-requests
    Check Cleared Phone Needs Fix

# ==============================================================================
# utilities-tour.spec.ts (UT-49, #488)
# ==============================================================================
The Utilities Chief Tour Is Offered Once And Walks Its 8 Stops At 1440
    [Tags]    spec:utilities-tour    mock_only
    Require Mock Mode    ${UT_TOUR_REASON}
    Check Utilities Tour    chief    1440    900

The Utilities Chief Tour Is Offered Once And Walks Its 8 Stops At 768
    [Tags]    spec:utilities-tour    mock_only
    Require Mock Mode    ${UT_TOUR_REASON}
    Check Utilities Tour    chief    768    1024

The Utilities Chief Tour Is Offered Once And Walks Its 8 Stops At 390
    [Tags]    spec:utilities-tour    mock_only
    Require Mock Mode    ${UT_TOUR_REASON}
    Check Utilities Tour    chief    390    844

The Utilities Chief Tour Is Offered Once And Walks Its 8 Stops At 844 By 390
    [Tags]    spec:utilities-tour    mock_only
    Require Mock Mode    ${UT_TOUR_REASON}
    Check Utilities Tour    chief    844    390

The Utilities Site Tour Is Offered Once And Walks Its 6 Stops At 1440
    [Tags]    spec:utilities-tour    mock_only
    Require Mock Mode    ${UT_TOUR_REASON}
    Check Utilities Tour    site    1440    900

The Utilities Site Tour Is Offered Once And Walks Its 6 Stops At 768
    [Tags]    spec:utilities-tour    mock_only
    Require Mock Mode    ${UT_TOUR_REASON}
    Check Utilities Tour    site    768    1024

The Utilities Site Tour Is Offered Once And Walks Its 6 Stops At 390
    [Tags]    spec:utilities-tour    mock_only
    Require Mock Mode    ${UT_TOUR_REASON}
    Check Utilities Tour    site    390    844

The Utilities Site Tour Is Offered Once And Walks Its 6 Stops At 844 By 390
    [Tags]    spec:utilities-tour    mock_only
    Require Mock Mode    ${UT_TOUR_REASON}
    Check Utilities Tour    site    844    390

# ==============================================================================
# watchlog-general-user.spec.ts (WP-80, #401, #405, #1325)
# ==============================================================================
A General User Opens The Watch Log From TCPT And Reads Every Entry At 1440
    [Tags]    spec:watchlog-general-user    mock_only
    Require Mock Mode    ${WATCH_GU_REASON}
    Check General User Reads The Watch Log    1440    900

A General User Opens The Watch Log From TCPT And Reads Every Entry At 390
    [Tags]    spec:watchlog-general-user    mock_only
    Require Mock Mode    ${WATCH_GU_REASON}
    Check General User Reads The Watch Log    390    844

A General User Opens The Watch Log Summary And Search Too At 1440
    [Tags]    spec:watchlog-general-user
    Require Mock Or Local    ${WATCH_GU_REASON}
    Check General User Summary And Search

A General User Changes Only What They Logged And Finds It Under Entries You Logged At 1440
    [Tags]    spec:watchlog-general-user    mock_only
    Require Mock Mode    ${WATCH_GU_WRITE_REASON}
    Check General User Changes Own Entry

# ==============================================================================
# watchlog-occurred-at.spec.ts (journey friction 58, V546, #12)
# ==============================================================================
A Late Watch Log Entry Keeps When It Happened In Zulu With When It Was Logged At 1440
    [Tags]    spec:watchlog-occurred-at    mock_only
    Require Mock Mode    ${WATCH_LATE_REASON}
    Check Late Watch Log Entry

A Watch Log Entry Says Who Logged It Right After Its Time At 1440
    [Documentation]    Then checks 1440 and 768 (the desktop project's sizes).
    [Tags]    spec:watchlog-occurred-at    mock_only
    Require Mock Mode    ${WATCH_AUTHOR_REASON}
    Check Watch Log Entry Author    1440    900

A Watch Log Entry Says Who Logged It Right After Its Time At 390
    [Documentation]    Then checks 390 and 844 by 390 (the phone project's sizes).
    [Tags]    spec:watchlog-occurred-at    mock_only
    Require Mock Mode    ${WATCH_AUTHOR_REASON}
    Check Watch Log Entry Author    390    844

A Watch Log Time In The Future Is Refused Before It Is Sent At 1440
    [Documentation]    Live: the form refuses before sending (the backstop would stop it anyway).
    [Tags]    spec:watchlog-occurred-at
    Check Future Watch Log Time Refused

The Watch Log Time Field And Quick Picks Fit A Phone On Its Side At 844 By 390
    [Documentation]    Live: a quick pick is pressed; nothing is added to the log.
    [Tags]    spec:watchlog-occurred-at
    Check Watch Log Time Fits Phone Landscape

# ==============================================================================
# workflow-override-mishap.spec.ts (What's new 2026-11-22-93)
# ==============================================================================
A Mishap Report Is Overridden Only With A Reason Which Its Page Then Shows At 1440
    [Tags]    spec:workflow-override-mishap    mock_only
    Require Mock Mode    ${OVERRIDE_REASON}
    Check Mishap Override With Reason

# ==============================================================================
# workflow-override-peek.spec.ts (Missions G1, #1280)
# ==============================================================================
Override Workflow Status Mission Quick Look Opens The Mission Peek At 1440
    [Documentation]    Live: needs System Support (skips when the page is refused or lists no mission). The J13 pictures
    ...                are not ported.
    [Tags]    spec:workflow-override-peek
    Check Override Quick Look    MISSION    mission

Override Workflow Status RA Quick Look Opens The Mission Peek At 1440
    [Tags]    spec:workflow-override-peek
    Check Override Quick Look    RA    mission

Override Workflow Status TMR Quick Look Opens The TMR Side Panel At 1440
    [Tags]    spec:workflow-override-peek
    Check Override Quick Look    TMR    tmr

# ==============================================================================
# workflow-override-usr.spec.ts (#139, #140)
# ==============================================================================
The Override Type List Has USR And No Personnel Or Equipment At 1440
    [Documentation]    Live: needs System Support (skips when the page is refused). The J13 picture is not ported.
    [Tags]    spec:workflow-override-usr
    Check Override Type List

A USR Is Overridden With A Reason And Shows Its New Status At 1440
    [Tags]    spec:workflow-override-usr    mock_only
    Require Mock Mode    ${OVERRIDE_REASON}
    Check USR Override With Reason

*** Keywords ***
# ==============================================================================
# manuals-report-problem
# ==============================================================================
Check Manuals Opens In A New Tab
    Open Ut Page    protected/today    1440    900    touch=${False}    what=Today
    ${before}=    Get Location
    ${manuals}=    Node Element    [data-slot=rail-manuals]    timeout=20s
    Node Attribute Should Be    ${manuals}    target    _blank
    ${url}=    Address Of New Tab After Click    ${manuals}
    Should Contain    ${url}    /docs/index.html
    ${after}=    Get Location
    Should Be Equal    ${after}    ${before}
    Utilities Writes Should Not Have Been Tried

Check Server Error Report Problem
    # The probe's 500 is answered in the page (a script that runs before GLADM's own fetch handling): nothing is sent.
    Open Ut Page    ${NONE}    1440    900    touch=${False}    scripts=${MANUALS_PROBE_JS}
    Go Ut Page    protected/records/personnel    Personnel
    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    fetch('/zz-server-error-probe').then((r) => done(r.status), () => done(-1));
    Node Text Should Be Shown    ${NONE}    Something went wrong on our side.    timeout=20s
    Node Text Should Be Shown    ${NONE}    /Reference: 5be1-0c9d-77aa/
    Click Role Element    button    Report this problem
    ${dialog}=    Wait For Role Element    dialog    Send feedback
    ${title}=    Wait For Role Element    textbox    /title/i    within=${dialog}
    Field Value Should Match    ${title}    ^Error on .*/protected/records/personnel$
    ${description}=    Wait For Role Element    textbox    /description/i    within=${dialog}
    Field Value Should Match    ${description}    Error reference \\(correlation id\\): 5be1-0c9d-77aa
    # Never sent: left with Cancel (or Escape).
    Close Dialog With Cancel Or Escape    ${dialog}
    Utilities Writes Should Not Have Been Tried

# ==============================================================================
# mishap-bulk-archive
# ==============================================================================
Check Mishap Export Has The Archived Column
    Open Ut Page    ${MISHAPS}?archived=true    1440    900    extra_roles=${UT_SAFETY}    what=Mishaps
    Node Should Be Shown    main [aria-label="Mishap reports, archived included"]    timeout=20s
    Click Role Element    button    Export    exact=${True}    within=main
    ${item}=    Wait For Role Element    menuitem    CSV file (.csv)    exact=${True}
    Live Stops Here    the CSV download (a download records the export first)
    ${file}=    Download From    ${item}
    ${rows}=    Downloaded CSV Rows    ${file}
    ${at}=    Evaluate    next(i for i, r in enumerate($rows) if 'Number' in r and 'Status' in r)
    ${first3}=    Evaluate    $rows[${at}][:3]
    ${want}=    Create List    Number    Status    Archived
    Lists Should Be Equal    ${first3}    ${want}
    ${flags}=    Evaluate    [r[2] for r in $rows[${at} + 1:] if len(r) > 2]
    List Should Contain Value    ${flags}    Yes
    List Should Contain Value    ${flags}    No

Mishap Filters Or Range Shown
    ${radio}=    Count Role Elements    radio    All dates    exact=${True}    within=main
    ${toggle}=    Count Role Elements    button    /^Filters:/    within=main
    Should Be True    ${radio} + ${toggle} > 0    Neither All dates nor the Filters button is shown yet.

Check Mishap All Dates
    Open Ut Page    ${MISHAPS}?range=all    1440    900    extra_roles=${UT_SAFETY}    what=Mishaps
    Wait Until Keyword Succeeds    20s    250ms    Mishap Filters Or Range Shown
    Show Report Filters
    ${all}=    Wait For Role Element    radio    All dates    exact=${True}    within=main
    Element Checked Should Be    ${all}    ${True}
    Node Text Should Be    main [data-testid="report-range"]    Every date
    Utilities Writes Should Not Have Been Tried

Check Mishap Bulk Archive
    [Arguments]    ${width}    ${height}
    Open Ut Page    ${MISHAPS}    ${width}    ${height}    extra_roles=${UT_SAFETY}
    Main Heading Should Be    Mishaps    exact=${True}
    ${count}=    Main Text Matching    ^\\d+–\\d+ of \\d+$
    ${before}=    Evaluate    int($count.split(' of ')[1])
    # Keep filters open while archiving on a phone, as when a user first narrows the list.
    IF    int(${width}) < 768    Show Report Filters
    Click Role Element    checkbox    /^Select (MH|Mishap )/    within=main    index=0
    Click Role Element    checkbox    /^Select (MH|Mishap )/    within=main    index=1
    # Ticking does not open the report.
    Location Should Match    /protected/safety/mishaps(\\?|$)
    ${bar}=    Wait For Role Element    region    Selected mishap reports    within=main
    Element Text Should Contain Now    ${bar}    2 mishap reports selected
    Click Role Element    button    Archive 2 mishap reports…    within=${bar}
    ${dialog}=    Wait For Role Element    alertdialog
    Element Text Should Contain Now    ${dialog}    Nothing is deleted
    Click Role Element    button    Archive    exact=${True}    within=${dialog}
    Node Text Should Be Shown    ${NONE}    Archived 2 mishap reports.
    ${after}=    Evaluate    ${before} - 2
    Main Text Should Match Line    of ${after}$
    # Show archived: they come back marked Archived, and the same bar recovers them.
    IF    int(${width}) < 768    Show Report Filters
    Click Role Element    switch    Show archived    within=main
    ${with}=    Node Element    main [aria-label="Mishap reports, archived included"]
    ${row}=    Item With Text    ${with}    tr, li    Archived
    Click Role Element    checkbox    /^Select /    within=${row}
    Click Role Element    button    /^Recover 1 mishap report$/    within=main
    Node Text Should Be Shown    ${NONE}    Recovered 1 mishap report.

Check Mishap Search And Citation
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Ut Page    ${MISHAPS}    ${width}    ${height}    extra_roles=${UT_SAFETY}    what=Mishaps
    Main Heading Should Be    Mishaps    exact=${True}
    IF    int(${width}) < 768    Show Report Filters
    ${search}=    Wait For Role Element    searchbox    Search    exact=${True}    within=main
    Accessible Description Should Match    ${search}    ^Mishap number, owning or mishap unit \\(full or short name\\), status or cause\\.$
    IF    ${is_mock}
        Go Ut Page    ${CITATIONS}/2    a citation
    ELSE
        ${id}=    First Listed Record Id    ${CITATIONS}    ${CITATIONS}    Citations
        Go Ut Page    ${CITATIONS}/${id}    a citation
    END
    ${h1}=    Wait For Role Element    heading    level=1    within=main    timeout=20
    IF    ${is_mock}
        Element Text Should Match Now    ${h1}    ^TC\\d
        Main Text Should Match Line    ^(Not recorded: |No issuing authority recorded\\. Fields: )
    ELSE
        # Live: the citation's number; "Not recorded" shows only when it lacks fields.
        Element Text Should Match Now    ${h1}    \\S
    END
    Utilities Writes Should Not Have Been Tried

# ==============================================================================
# mishap-trip-picker
# ==============================================================================
Check Mishap Trip Picker
    [Arguments]    ${width}    ${height}
    Open Ut Page    ${MISHAPS}/new    ${width}    ${height}    extra_roles=${UT_MISHAP}
    ${form}=    Wait For Role Element    form    Add a mishap    timeout=20
    ${trip}=    Wait For Role Element    combobox    /Mission and load/    within=${form}
    Fill Field    ${trip}    M-1006
    Verify Role Element Visible    option    /Mission M-1006, load 2/
    Click Role Element    option    /Mission M-1006, load 1/
    Field Value Should Be    ${trip}    Mission M-1006, load 1
    Node Text Should Be Shown    ${form}    Linked to Master Log entry 8004.
    Verify Role Element Visible    link    Open Master Log entry 8004    within=${form}
    ${going}=    Wait For Role Element    combobox    /Going to/    within=${form}
    Field Value Should Be    ${going}    Range 410 (mock)
    ${notes}=    Wait For Role Element    textbox    Other notes    exact=${True}    within=${form}
    Field Value Should Match    ${notes}    ^From Master Log entry 8004: vehicle${SPACE}
    # Another load: entry 8004's fills give way to 8005's.
    Fill Field    ${trip}    M-1006
    Click Role Element    option    /Mission M-1006, load 2/
    Verify Role Element Visible    link    Open Master Log entry 8005    within=${form}
    Field Value Should Match    ${notes}    ^From Master Log entry 8005: vehicle${SPACE}
    # The rest of what the report needs, then save: the report links back to the entry.
    FOR    ${name}    IN    Category    Cause    Incident type
        ${select}=    Wait For Role Element    combobox    ${name}    exact=${True}    within=${form}
        Select Option By Index    ${select}
    END
    Fill Ut Field    combobox    /Where it happened/    Range 410 gate    within=${form}
    Fill Ut Field    textbox    Grid (required)    11S MS 12345 67890    within=${form}    exact=${True}
    FOR    ${name}    IN    Weather    Traffic
        ${select}=    Wait For Role Element    combobox    ${name}    exact=${True}    within=${form}
        Select Option By Index    ${select}
    END
    Click Role Element    button    Not in GLADM? Type the name    within=${form}
    Fill Ut Field    textbox    /Investigator/    Capt Dana Reyes    within=${form}
    ${owner}=    Wait For Role Element    combobox    Who owns the damaged property    exact=${True}    within=${form}
    Select Option By Index    ${owner}
    Click Role Element    button    Save as Draft    within=${form}
    Location Should Match    /protected/safety/mishaps/\\d+$    timeout=20
    Node Text Should Be Shown    main    /M-1006/
    Verify Role Element Visible    link    Master Log entry 8005    within=main
    # Slice B: on the Draft, Edit changes the trip; the new trip fills only what is still empty.
    Toasts Should Go Away
    Click Role Element    button    Edit    exact=${True}    within=main
    ${sheet}=    Wait For Role Element    dialog
    ${linked}=    Wait For Role Element    combobox    /Mission and load/    within=${sheet}
    Field Value Should Be    ${linked}    Mission M-1006, load 2
    Fill Field    ${linked}    M-1006
    Click Role Element    option    /Mission M-1006, load 1/
    Verify Role Element Visible    link    Open Master Log entry 8004    within=${sheet}
    # The notes the report already has stay (they came from entry 8005 when it was saved).
    ${sheet_notes}=    Wait For Role Element    textbox    Other notes    exact=${True}    within=${sheet}
    Field Value Should Match    ${sheet_notes}    ^From Master Log entry 8005:${SPACE}
    Click Role Element    button    Save changes    within=${sheet}
    Element Should Be Gone Within    ${sheet}
    Verify Role Element Visible    link    Master Log entry 8004    within=main
    Toasts Should Go Away
    # Slice C: the trip's vehicle, then its driver, open filled in; each is added only on Add.
    Click Role Element    button    Add vehicle and driver from the trip    within=main
    ${vehicle}=    Wait For Role Element    dialog    Add vehicle
    Node Text Should Be Shown    ${vehicle}    /the trip's vehicle\\. Check it/
    ${v}=    Wait For Role Element    combobox    /^Vehicle/    within=${vehicle}
    Field Value Should Match    ${v}    .
    ${o}=    Wait For Role Element    combobox    /Owner/    within=${vehicle}
    Field Value Should Match    ${o}    .
    Click Role Element    button    Add vehicle    exact=${True}    within=${vehicle}
    Node Text Should Be Shown    [role="dialog"]    /the trip's driver\\. Check it/
    ${person}=    Wait For Role Element    dialog    Add person
    ${p}=    Wait For Role Element    combobox    /Person/    within=${person}
    Field Value Should Match    ${p}    .
    ${position}=    Wait For Role Element    combobox    /Position/    within=${person}
    Field Value Should Be    ${position}    1
    FOR    ${name}    IN    /Who they are/    /License status/    /Fault/    /Safety measure used/    /Injury/
        ${select}=    Wait For Role Element    combobox    ${name}    within=${person}
        ${value}=    Field Value    ${select}
        IF    $value == ''    Select Option By Index    ${select}
    END
    Click Role Element    button    Add person    exact=${True}    within=${person}
    # Trip 8004's load has an A-driver: offered next; Cancel stops without adding them.
    Node Text Should Be Shown    [role="dialog"]    /the trip's A-driver\\. Check it/
    ${a_driver}=    Wait For Role Element    dialog    Add person
    Click Role Element    button    Cancel    exact=${True}    within=${a_driver}
    Element Should Be Gone Within    ${a_driver}
    ${vehicles}=    Wait For Role Element    list    Vehicles    exact=${True}    within=main
    Role Count Should Reach    listitem    ${NONE}    1    within=${vehicles}
    ${people}=    Wait For Role Element    list    People    exact=${True}    within=main
    Role Count Should Reach    listitem    ${NONE}    1    within=${people}

Toasts Should Go Away
    [Documentation]    The "saved" message sits bottom right over a sheet's buttons for a few seconds (paused while the
    ...                pointer is on it): the pointer moves off and the message goes.
    Mouse Move To Point    10    10
    Css Count Should Be    [data-sonner-toast]    0    15s

# ==============================================================================
# motorpool
# ==============================================================================
Park Elsewhere
    [Documentation]    Another dispatcher parks a vehicle behind the page's back, through the mock API the page uses.
    [Arguments]    ${equipment}    ${space}
    ${body}=    Evaluate    {'spaceId': int($space)}
    ${r}=    Api Call    PUT    /motor-pool/parking/${equipment}    ${body}
    Should Be Equal As Integers    ${r}[status]    200

Space Pick In
    [Documentation]    The space box of a park or move dialog: ${typed} typed, then the option starting ${option} picked.
    [Arguments]    ${dialog}    ${typed}    ${option}
    Fill Ut Field    combobox    /Space/    ${typed}    within=${dialog}
    Click Role Element    option    /^${option}/    within=${dialog}

Check Parking Board
    [Arguments]    ${width}    ${height}
    Open Ut Page    ${MOTORPOOL}    ${width}    ${height}    touch=${False}
    ${desktop}=    Evaluate    int($width) >= 1024
    ${phone}=    Is Phone Width    ${width}
    Main Heading Should Be    Motor pool    exact=${True}
    Verify Role Element Visible    heading    Lot A    exact=${True}    level=2
    ${counts}=    Set Variable    [data-slot="motorpool-counts"]
    Node Should Contain    ${counts}    6 vehicles have no space (whole unit)
    Ut Checks
    # Status filter: Deadlined. #1441: Not in a space lists only the deadlined one (MT-60), the others hidden.
    ${deadlined}=    Wait For Role Element    button    /Deadlined/    within=${counts}
    Click Element    ${deadlined}
    Attribute Should Become    ${deadlined}    aria-pressed    true
    Verify Role Element Visible    heading    Not in a space, whole unit: 1 deadlined of 6
    ${none_list}=    Wait For Role Element    list    Vehicles not in a space
    Role Count Should Reach    listitem    ${NONE}    1    within=${none_list}
    Click Element    ${deadlined}
    Verify Role Element Visible    heading    Not in a space, whole unit (6)
    # #1444: one lot picked: its counts, and the no-space count and matches labelled as the whole unit's.
    ${lot}=    Wait For Role Element    combobox    Lot    exact=${True}
    Select From List By Value    ${lot}    802
    Node Should Contain    [data-slot="motorpool-counts-scope"]    Spaces and status counts are for Lot B.
    ${find}=    Fill Ut Field    searchbox    Find a vehicle    a-
    ${in_b}=    Wait For Role Element    list    In Lot B    exact=${True}
    Role Count Should Reach    listitem    ${NONE}    3    within=${in_b}
    ${whole}=    Wait For Role Element    list    Not in a space (whole unit)    exact=${True}
    Element Text Should Contain Now    ${whole}    A-20
    Select From List By Value    ${lot}    all
    # Find HQ-12, open it: the drawer with its parking history.
    Fill Field    ${find}    hq-12
    Click Role Element    button    HQ-12 · MTVR MK23 · A3, Lot A
    ${drawer}=    Wait For Role Element    dialog    HQ-12    exact=${True}
    ${history}=    Wait For Role Element    list    Parking history for HQ-12, newest first    within=${drawer}
    Element Text Should Contain Now    ${history}    Parked in A3 (Lot A)
    Element Text Should Contain Now    ${history}    Sgt Diaz
    Run Accessibility Audit    include_selector=[data-slot="motorpool-drawer"]
    # Move it to B11.
    Click Role Element    button    Move to space…    within=${drawer}
    ${move}=    Wait For Role Element    dialog    Move HQ-12    exact=${True}
    Space Pick In    ${move}    B11    B11 · Lot A
    Run Accessibility Audit    include_selector=[data-slot="park-dialog"]
    Click Role Element    button    Move    exact=${True}    within=${move}
    Element Should Be Gone Within    ${move}
    Fill Field    ${find}    ${EMPTY}
    Verify Role Element Visible    button    /^B11: HQ-12/
    # Park MT-60 from Not in a space; another dispatcher takes A6 first: the refusal names who is there.
    Click Role Element    button    Park MT-60    exact=${True}
    ${park}=    Wait For Role Element    dialog    Park MT-60    exact=${True}
    Space Pick In    ${park}    A6    A6 · Lot A
    Park Elsewhere    9031    8105
    Click Role Element    button    Park    exact=${True}    within=${park}
    ${refusal}=    Wait For Role Element    alert    within=${park}
    Element Text Should Contain Now    ${refusal}    Space A6 in Lot A is taken: MTVR MK23 (serial 589031) was parked there by
    Element Text Should Contain Now    ${refusal}    Pick a free space, or move that vehicle first.
    Space Pick In    ${park}    A12    A12 · Lot A
    Click Role Element    button    Park    exact=${True}    within=${park}
    Element Should Be Gone Within    ${park}
    Verify Role Element Visible    button    /^A12: MT-60/
    # Live updates: another dispatcher parks A-20 in C8; the board shows it within 2 s, no reload.
    Park Elsewhere    9036    8131
    Verify Role Element Visible    button    /^C8: A-20/    timeout=2
    # Swap: moving HQ-12 (B11) to C9, but another dispatcher moved HQ-23 there first: swap the two.
    Click Role Element    button    /^B11: HQ-12/
    ${hq12}=    Wait For Role Element    dialog    HQ-12    exact=${True}
    Click Role Element    button    Move to space…    within=${hq12}
    ${again}=    Wait For Role Element    dialog    Move HQ-12    exact=${True}
    Space Pick In    ${again}    C9    C9 · Lot A
    Park Elsewhere    9006    8132
    Click Role Element    button    Move    exact=${True}    within=${again}
    ${taken}=    Wait For Role Element    alert    within=${again}
    Element Text Should Contain Now    ${taken}    Space C9 in Lot A is taken: JLTV M1278
    ${swap}=    Node Element    [data-slot="park-swap"]    ${again}
    Element Text Should Contain Now    ${swap}    Swap with HQ-23? HQ-12 goes to C9 and HQ-23 goes to B11.
    Run Accessibility Audit    include_selector=[data-slot="park-dialog"]
    Click Role Element    button    Swap with HQ-23    within=${swap}
    Element Should Be Gone Within    ${again}
    Verify Role Element Visible    button    /^C9: HQ-12/
    Verify Role Element Visible    button    /^B11: HQ-23/
    # Its parking history: from -> to, who, when, how; the old stay ended "Swapped with HQ-23".
    Click Role Element    button    /^C9: HQ-12/
    ${swapped}=    Wait For Role Element    dialog    HQ-12    exact=${True}
    ${stays}=    Wait For Role Element    list    Parking history for HQ-12, newest first    within=${swapped}
    Element Text Should Contain Now    ${stays}    B11 → C9 (Lot A)
    Element Text Should Contain Now    ${stays}    Swapped with HQ-23: moved to C9 (Lot A)
    Press Escape
    Element Should Be Gone Within    ${swapped}
    # Take HQ-14 out of A1 with a reason.
    Click Role Element    button    /^A1: HQ-14/
    ${hq14}=    Wait For Role Element    dialog    HQ-14    exact=${True}
    Click Role Element    button    Take out of space…    within=${hq14}
    ${out}=    Wait For Role Element    dialog    Take HQ-14 out of A1    exact=${True}
    Fill Ut Field    textbox    /Reason/    Sent to the maintenance shop    within=${out}
    Click Role Element    button    Take out    exact=${True}    within=${out}
    Element Should Be Gone Within    ${out}
    Verify Role Element Visible    heading    Not in a space, whole unit (4)
    IF    ${desktop}
        # Drag HQ-41 from Not in a space onto the empty A1.
        ${source}=    Wait For Role Element    button    /^HQ-41 JLTV M1278/
        Attribute Should Become    ${source}    draggable    true
        ${target}=    Wait For Role Element    button    /^A1: empty/
        Drag Element Onto    ${source}    ${target}
        Verify Role Element Visible    button    /^A1: HQ-41/
    END
    IF    ${phone}
        ${row_a}=    Wait For Role Element    list    Lot A, Row A    exact=${True}
        Click Role Element    button    Park a vehicle in A1    exact=${True}    within=${row_a}
        ${sheet}=    Node Element    [data-slot="park-dialog"]
        Verify Role Element Visible    heading    Park a vehicle    exact=${True}    within=${sheet}
        Fill Ut Field    combobox    /Vehicle/    HQ-41    within=${sheet}
        Click Role Element    option    /^HQ-41/    within=${sheet}
        Click Role Element    button    Park    exact=${True}    within=${sheet}
        Element Should Be Gone Within    ${sheet}
        Verify Role Element Visible    button    /^A1: HQ-41/    within=${row_a}
    END
    Ut Checks

Check Motor Pool In The Menu
    Open Ut Page    protected/records/equipment    1440    900    touch=${False}    what=Equipment
    Open Desktop Rail Flyout    Equipment
    Expand All Flyout Groups
    ${n}=    Count Role Elements    link    Motor pool    exact=${True}    within=[data-slot="nav-flyout"]
    IF    ${n} == 0
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live account's Equipment menu has no Motor pool.
    END
    ${link}=    Wait For Role Element    link    Motor pool    exact=${True}    within=[data-slot="nav-flyout"]
    Attribute Should Match    ${link}    href    /protected/motor-pool$
    Click Element    ${link}
    Main Heading Should Be    Motor pool    exact=${True}
    Utilities Writes Should Not Have Been Tried

Check Find Past The Board List
    [Arguments]    ${width}    ${height}
    # The mock board lists at most 4 vehicles not in a space (the server lists 500), so A-20 is past the list.
    ${seeds}=    Seed Script    gladm.mock.motorPoolBoardCap=4
    Open Ut Page    ${MOTORPOOL}    ${width}    ${height}    touch=${False}    seeds=${seeds}
    Wait Until Page Contains    Showing 4 of 6. Use Find a vehicle for the others.    20s
    Role Count Should Reach    button    Park A-20    0    exact=${True}
    ${find}=    Fill Ut Field    searchbox    Find a vehicle    A-20
    ${found}=    Wait For Role Element    button    /^A-20 .* · Not in a space$/
    Verify Role Element Visible    heading    1 vehicle matches
    # The whole board with the search on: the results and the faded, non-matching tiles.
    Ut Checks
    Click Element    ${found}
    ${drawer}=    Wait For Role Element    dialog    A-20    exact=${True}
    Click Role Element    button    Park in a space…    within=${drawer}
    ${dialog}=    Wait For Role Element    dialog    Park A-20    exact=${True}
    Space Pick In    ${dialog}    A12    A12 · Lot A
    Click Role Element    button    Park    exact=${True}    within=${dialog}
    Element Should Be Gone Within    ${dialog}
    Verify Role Element Visible    button    /^A-20 .* · A12, Lot A$/
    Fill Field    ${find}    ${EMPTY}
    Verify Role Element Attached    button    /^A12: A-20/

Faded Count Should Exceed
    [Arguments]    ${count}
    ${n}=    Get Element Count    css:[data-faded]
    Should Be True    ${n} > ${count}    Only ${n} tiles are faded, not more than ${count}.

Check Faded Tiles
    [Arguments]    ${theme}    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Ut Page    ${MOTORPOOL}    ${width}    ${height}    touch=${False}    theme=${theme}    what=Motor pool
    Attribute Should Become    css:html    data-theme    ${theme}
    IF    ${is_mock}
        Verify Role Element Visible    heading    Lot A    exact=${True}    level=2
        ${vehicle}=    Set Variable    hq-12
        ${least}=    Set Variable    10
    ELSE
        Verify Role Element Visible    heading    level=2    within=main    timeout=30
        # The first parked vehicle's short name (bumper number or serial), from its tile "A3: HQ-12 · MTVR MK23, Up".
        ${vehicle}=    Execute Javascript
        ...    for (const b of document.querySelectorAll('main button[aria-label]')) { const m = /^[^:]+: (.+)$/.exec(b.getAttribute('aria-label'));
        ...      if (m && !/^(empty|no parking)/.test(m[1]) && !/Park a vehicle here$/.test(m[1])) return m[1].split(' · ')[0].split(', ')[0]; }
        ...    return null;
        IF    $vehicle is None
            Utilities Writes Should Not Have Been Tried
            Skip    The live motor pool board has no parked vehicle.
        END
        ${least}=    Set Variable    0
    END
    Fill Ut Field    searchbox    Find a vehicle    ${vehicle}
    IF    ${is_mock}
        Verify Role Element Visible    button    HQ-12 · MTVR MK23 · A3, Lot A
        ${tile}=    Wait For Role Element    button    /^A3: HQ-12/
    ELSE
        ${tile}=    Wait For Role Element    button    /^[^:]+: ${vehicle}/
    END
    ${faded}=    Execute Javascript    return arguments[0].hasAttribute('data-faded');    ARGUMENTS    ${tile}
    Should Not Be True    ${faded}    The matching tile is faded.
    Node Should Be Shown    [data-faded]
    Faded Count Should Exceed    ${least}
    Settle Animations
    Run Accessibility Audit    include_selector=main
    # A status filter fades the other statuses' tiles the same way; Not in a space hides them (#1441, D15).
    Fill Ut Field    searchbox    Find a vehicle    ${EMPTY}
    ${deadlined}=    Count Role Elements    button    /Deadlined/    within=[data-slot="motorpool-counts"]
    IF    ${deadlined} == 0
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live board offers no Deadlined filter.
    END
    Click Role Element    button    /Deadlined/    within=[data-slot="motorpool-counts"]
    IF    ${is_mock}
        Verify Role Element Visible    heading    Not in a space, whole unit: 1 deadlined of 6
        Css Count Should Be    \#motorpool-not-in-space li    1
        Faded Count Should Exceed    10
    ELSE
        Verify Role Element Visible    heading    /^Not in a space, whole unit: \\d+ deadlined of \\d+$/
    END
    Settle Animations
    Run Accessibility Audit    include_selector=main
    Utilities Writes Should Not Have Been Tried

# ==============================================================================
# motorpool-parked-it
# ==============================================================================
Check I Parked It
    [Arguments]    ${width}    ${height}
    Open Ut Page    ${MOTORPOOL}    ${width}    ${height}    touch=${False}
    Verify Role Element Visible    heading    Lot A    exact=${True}    level=2
    Verify Role Element Visible    button    /^A3: HQ-12/
    # Tap 1: I parked it. My vehicle is already chosen (the one I last drove on the Master Log).
    Click Role Element    button    I parked it    exact=${True}
    ${sheet}=    Wait For Role Element    dialog    I parked it    exact=${True}
    Element Text Should Contain Now    ${sheet}    You last drove
    Element Text Should Contain Now    ${sheet}    HQ-12
    ${nearest}=    Wait For Role Element    list    Nearest free spaces    within=${sheet}
    ${first}=    Wait For Role Element    button    within=${nearest}
    Accessible Name Should Be    ${first}    A6 · Lot A
    Run Accessibility Audit    include_selector=[data-slot="i-parked-it-sheet"]
    # Type-ahead by label finds any free space; clearing it brings the nearest back.
    ${find}=    Fill Ut Field    searchbox    Find a space    b4    within=${sheet}
    ${matches}=    Wait For Role Element    list    Free spaces that match    within=${sheet}
    ${hit}=    Wait For Role Element    button    within=${matches}
    Accessible Name Should Be    ${hit}    B4 · Lot A
    Fill Field    ${find}    ${EMPTY}
    # Tap 2: the space. Tap 3: Parked in A6.
    ${nearest}=    Wait For Role Element    list    Nearest free spaces    within=${sheet}
    ${a6}=    Wait For Role Element    button    A6 · Lot A    exact=${True}    within=${nearest}
    Click Element    ${a6}
    Attribute Should Become    ${a6}    aria-pressed    true
    Click Role Element    button    Parked in A6    within=${sheet}
    Element Should Be Gone Within    ${sheet}
    Node Text Should Be Shown    ${NONE}    HQ-12 is in A6, Lot A.
    Verify Role Element Visible    button    /^A6: HQ-12/
    # Undo within 10 s: back in A3.
    Click Role Element    button    Undo    exact=${True}
    Node Text Should Be Shown    ${NONE}    Undone. HQ-12 is back in A3.
    Verify Role Element Visible    button    /^A3: HQ-12/
    Ut Checks

Check Motor Pool On A Computer
    ${is_mock}=    Is Mock Mode
    Open Ut Page    ${MOTORPOOL}    1440    900    touch=${False}    what=Motor pool
    IF    ${is_mock}
        Verify Role Element Visible    heading    Lot A    exact=${True}    level=2
        Verify Role Element Visible    button    Park a vehicle    exact=${True}
    ELSE
        Main Heading Should Be    Motor pool    exact=${True}
    END
    Role Count Should Reach    button    I parked it    0    exact=${True}
    ${setup}=    Count Role Elements    button    Set up a lot    exact=${True}
    IF    ${setup} == 0
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live account may not set up a lot (no Set up a lot).
    END
    Click Role Element    button    Set up a lot    exact=${True}
    Verify Role Element Visible    heading    Set up a lot    exact=${True}    level=2
    Location Should Match    setup=new
    Node Should Be Shown    canvas.maplibregl-canvas    timeout=30s
    # Back returns to the board (nothing was saved).
    Go Back
    IF    ${is_mock}
        Verify Role Element Visible    heading    Lot A    exact=${True}    level=2
    ELSE
        Main Heading Should Be    Motor pool    exact=${True}
    END
    Wait Until Keyword Succeeds    10s    250ms    Location Should Not Match    setup=
    Utilities Writes Should Not Have Been Tried

# ==============================================================================
# motorpool-setup
# ==============================================================================
Type Lot Shape
    [Documentation]    The keyboard way: open "type the corners", type them, and press ${button}.
    [Arguments]    ${text}    ${button}
    ${typed}=    Node Element    [data-slot="lot-setup"] [data-slot="type-corners"]
    Click Node    summary    ${typed}
    ${box}=    Wait For Role Element    textbox    within=${typed}
    Fill Field    ${box}    ${text}
    Click Role Element    button    ${button}    within=${typed}

Set Spin Number
    [Arguments]    ${name}    ${value}
    Fill Ut Field    spinbutton    ${name}    ${value}

Check Set Up A Lot
    [Arguments]    ${width}    ${height}
    Open Ut Page    ${MOTORPOOL}    ${width}    ${height}    touch=${False}
    Verify Role Element Visible    heading    Lot A    exact=${True}    level=2
    Click Role Element    button    Set up a lot    exact=${True}
    Verify Role Element Visible    heading    Set up a lot    exact=${True}    level=2
    Fill Ut Field    textbox    /Name/    Lot C
    # Draw by clicking the map: corners counted; Undo takes the last one back.
    Click Role Element    button    Draw outline    exact=${True}
    ${bar}=    Wait For Role Element    group    Drawing the outline
    Element Text Should Contain Now    ${bar}    0 corners
    ${canvas}=    Node Element    canvas.maplibregl-canvas    timeout=30s
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${canvas}
    Settle Animations
    ${box}=    Element Box    ${canvas}
    FOR    ${fx}    ${fy}    IN    0.4    0.4    0.6    0.4    0.6    0.6
        ${x}=    Evaluate    $box['x'] + $box['width'] * ${fx}
        ${y}=    Evaluate    $box['y'] + $box['height'] * ${fy}
        Mouse Click At Point    ${x}    ${y}
    END
    Element Text Should Contain Now    ${bar}    3 corners
    Click Role Element    button    Undo    exact=${True}    within=${bar}
    Element Text Should Contain Now    ${bar}    2 corners
    # The keyboard way: type the corners, a keep-out and the exit.
    Type Lot Shape    ${LOT_CORNERS}    Use these corners
    ${drawn}=    Wait For Role Element    list    What is drawn
    Element Text Should Match Now    ${drawn}    Outline: 4 corners, 1\\.\\d ha
    Click Role Element    button    Add keep-out    exact=${True}
    Type Lot Shape    ${LOT_KEEP_OUT}    Use these corners
    Element Text Should Contain Now    ${drawn}    Keep-out 1:
    Click Role Element    button    Place exit    exact=${True}
    Type Lot Shape    ${LOT_EXIT}    Use this position
    Element Text Should Contain Now    ${drawn}    Exit: placed
    Ut Checks
    Click Role Element    button    Save lot    exact=${True}
    Verify Role Element Visible    heading    Set up Lot C    exact=${True}    level=2
    # Make spaces: too many first.
    Set Spin Number    /Spaces per row/    30
    Click Role Element    button    Preview spaces    exact=${True}
    ${preview}=    Wait For Role Element    region    Preview    exact=${True}
    Node Should Match    [data-slot="preview-fit"]    of 90 spaces fit: \\d+ didn't fit    ${preview}
    ${warnings}=    Wait For Role Element    list    Warnings    exact=${True}    within=${preview}
    Element Text Should Contain Now    ${warnings}    didn't fit inside the outline
    # 3 x 12, row C maintenance bays.
    Set Spin Number    /Spaces per row/    12
    Click Role Element    button    Add a kind rule    exact=${True}
    Fill Ut Field    textbox    Row    C    exact=${True}
    Click Role Element    button    Preview spaces    exact=${True}
    Node Text Should Be    [data-slot="preview-fit"]    36 of 36 spaces fit    ${preview}
    Element Text Should Contain Now    ${preview}    36 spaces fit: 36 new, 0 changed, 0 unchanged.
    Verify Role Element Visible    list    Preview colors    exact=${True}
    Ut Checks
    Click Role Element    button    Save spaces    exact=${True}    within=${preview}
    Verify Role Element Visible    heading    Lot C    exact=${True}    level=2
    Verify Role Element Visible    list    Lot C, Row C    exact=${True}
    IF    int(${width}) != 1440    RETURN
    # Change it: 2 rows; the 12 others go only with a reason.
    Click Role Element    button    Set up Lot C    exact=${True}
    Verify Role Element Visible    heading    Set up Lot C    exact=${True}    level=2
    Set Spin Number    /^Rows/    2
    Click Role Element    button    Preview spaces    exact=${True}
    ${preview}=    Wait For Role Element    region    Preview    exact=${True}
    Element Text Should Contain Now    ${preview}    24 spaces fit: 0 new, 0 changed, 24 unchanged.
    ${others}=    Wait For Role Element    group    12 spaces in Lot C are not in this plan    within=${preview}
    Click Role Element    radio    /Remove them/    within=${others}
    Click Role Element    button    Save spaces    exact=${True}    within=${preview}
    ${alert}=    Wait For Role Element    alert
    Element Text Should Contain Now    ${alert}    Say why the 12 other spaces are being removed.
    Fill Ut Field    textbox    /Why are they being removed/    Row C is the wash point now    within=${others}
    Settle Animations
    Run Accessibility Audit    include_selector=main
    Click Role Element    button    Save spaces    exact=${True}    within=${preview}
    Verify Role Element Visible    heading    Lot C    exact=${True}    level=2
    Role Count Should Reach    list    Lot C, Row C    0    exact=${True}

Check Lot Read Only On A Phone
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Ut Page    ${MOTORPOOL}    ${width}    ${height}    touch=${False}    what=Motor pool
    IF    ${is_mock}
        Verify Role Element Visible    heading    Lot A    exact=${True}    level=2
        ${lot}=    Set Variable    Lot A
    ELSE
        Verify Role Element Visible    heading    level=2    within=main    timeout=30
        ${views}=    Count Role Elements    button    /^View /    within=main
        IF    ${views} == 0
            Utilities Writes Should Not Have Been Tried
            Skip    The live motor pool board has no lot to view.
        END
        ${view}=    Wait For Role Element    button    /^View /    within=main
        ${name}=    Accessible Name Of    ${view}
        ${lot}=    Evaluate    $name[len('View '):]
    END
    # Phones: no set-up; the lot read-only.
    Role Count Should Reach    button    Set up a lot    0    exact=${True}
    Click Role Element    button    View ${lot}    exact=${True}
    Node Text Should Be Shown    ${NONE}    Set up on a larger screen
    ${list}=    Wait For Role Element    list    Spaces in ${lot}, by row    exact=${True}
    IF    ${is_mock}    Element Text Should Contain Now    ${list}    Row D (4): D1 (maintenance bay)
    Role Count Should Reach    button    Draw outline    0    exact=${True}
    Ut Checks
    Utilities Writes Should Not Have Been Tried

# ==============================================================================
# naval, naval-last-position-1321
# ==============================================================================
Ship Card Named
    [Arguments]    ${name}
    ${card}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-slot="ship-card"]')].find((c) => [...c.querySelectorAll('h1, h2, h3, h4, [role=heading]')].some((h) => (h.textContent || '').includes(arguments[0]))) || null;
    ...    ARGUMENTS    ${name}
    Should Not Be Equal    ${card}    ${None}    No ship card has the heading ${name}.
    RETURN    ${card}

Check ARG MEU Picture
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Naval Page    protected/naval    ${width}    ${height}
    Verify Role Element Visible    heading    ARG-MEU picture    exact=${True}    level=1    timeout=30
    ${sentence}=    Set Variable    [data-slot="arg-sentence"]
    ${ships}=    Run Keyword And Return Status    Node Should Be Shown    [data-slot="ship-card"]    timeout=30s
    IF    not ${ships}
        Supply Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live ARG-MEU picture has no ship for this account.
    END
    IF    ${is_mock}
        Node Should Contain    ${sentence}    3 ships, 1 needs resupply, 1 in maintenance.
        ${boxer}=    Wait Until Keyword Succeeds    15s    250ms    Ship Card Named    USS Boxer (LHD-4)
        ${stocks}=    Wait For Role Element    table    /Stocks on USS Boxer/    within=${boxer}
        Element Text Should Contain Now    ${stocks}    980,000 gal
        Element Text Should Contain Now    ${boxer}    10 MV-22B (8 up)
        ${ferry}=    Ship Card Named    USS Harpers Ferry (LSD-49)
        Element Text Should Contain Now    ${ferry}    In maintenance
        # Feedback #1177: the card names the stocks behind its state.
        Node Text Should Be    [data-slot="ship-worst-stocks"]    Resupply: Class IX    ${ferry}
    ELSE
        Node Should Be Shown    ${sentence}
    END
    # A key explains the stock states (open for axe).
    ${legend}=    Node Element    [data-slot="stock-state-legend"]
    Click Node Text    ${legend}    What the stock states mean
    Node Text Should Be Shown    ${legend}    /Below the red line/
    # Phones show the MEU units as cards (a list), wider screens as a table; both carry the same name and links.
    ${phone}=    Is Phone Width    ${width}
    ${shape}=    Set Variable If    ${phone}    list    table
    IF    ${is_mock}
        ${meu}=    Wait For Role Element    ${shape}    /MEU units ashore/
        ${unit}=    Wait For Role Element    link    1/5    exact=${True}    within=${meu}
        Attribute Should Match    ${unit}    href    /protected/logstat\\?unit=900000061
    ELSE
        ${meus}=    Count Role Elements    ${shape}    /MEU units ashore/
        IF    ${meus} > 0    Verify Role Element Visible    ${shape}    /MEU units ashore/
    END
    Ut Checks
    ${n}=    Count Role Elements    link    Ship classes and connectors    exact=${True}
    ${last}=    Evaluate    max(int($n) - 1, 0)
    Click Role Element    link    Ship classes and connectors    exact=${True}    index=${last}
    Verify Role Element Visible    heading    Ship classes and connectors    exact=${True}    level=1    timeout=20
    ${classes}=    Wait For Role Element    ${shape}    /Ship classes/
    ${connectors}=    Wait For Role Element    ${shape}    /Connectors/
    IF    ${is_mock}
        Element Text Should Contain Now    ${classes}    3 LCAC or 2 LCU
        Element Text Should Contain Now    ${classes}    Navy fact file
        Element Text Should Contain Now    ${connectors}    Sea state 3, wind 25 kt
    END
    Ut Checks
    Supply Writes Should Not Have Been Tried

Check Ship Last Position
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Ut Page    protected/naval    ${width}    ${height}    seeds=${FIXED_TILES_SEED}    what=the ARG-MEU picture
    IF    not ${is_mock}
        ${url}=    Get Location
        ${away}=    Evaluate    '/protected/naval' not in $url
        Skip If    ${away}    The live account is sent away from the ARG-MEU picture (no MEU/ARG naval role).
    END
    IF    ${is_mock}
        ${link}=    Wait For Role Element    link    /show USS Boxer on the Operations map$/    timeout=60
    ELSE
        ${has}=    Role Shown Within    link    /show .+ on the Operations map$/    timeout=60
        IF    not ${has}
            Utilities Writes Should Not Have Been Tried
            Skip    No live ship has a last position to show.
        END
        ${link}=    Wait For Role Element    link    /show .+ on the Operations map$/
    END
    ${shown}=    Execute Javascript    return arguments[0].innerText.trim();    ARGUMENTS    ${link}
    Click Element    ${link}
    Location Should Match    /protected/map\\?.*focus=pin
    ${label}=    Search Param    label
    IF    ${is_mock}
        Should Be Equal    ${label}    USS Boxer (LHD-4)
    ELSE
        Should Not Be Empty    ${label}
    END
    ${focus}=    Search Param    focus
    ${at}=    Evaluate    '%.2f, %.2f' % tuple(float(v) for v in $focus[4:].split('_')[:2])
    Should Be Equal    ${at}    ${shown}
    IF    int(${width}) >= 768
        ${card}=    Node Element    [data-slot="ops-point-card"]    timeout=60s
        Node Should Be Shown    ${card}    timeout=60s
        ${h2}=    Wait For Role Element    heading    level=2    within=${card}
        Element Text Should Become    ${h2}    ${label}
    END
    Utilities Writes Should Not Have Been Tried

# ==============================================================================
# safety-graduate
# ==============================================================================
Check Safety Forward
    [Arguments]    ${old}    ${next}    ${title}
    Open Ut Page    ${old}    1440    900    extra_roles=${UT_SAFETY}    what=${old}
    Location Should Match    ${next}
    Main Heading Should Be    ${title}
    Utilities Writes Should Not Have Been Tried

Check Safety Menu
    Open Ut Page    ${LANDING_PATH}    1440    900    touch=${False}    extra_roles=${UT_SAFETY}    what=Today
    # Safety moved from Reports to Watch & Safety (2026-10-13).
    Open Desktop Rail Flyout    Watch
    Expand All Flyout Groups
    ${flyout}=    Set Variable    [data-slot="nav-flyout"]
    ${n}=    Count Role Elements    link    Mishaps    exact=${True}    within=${flyout}
    IF    ${n} == 0
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live account's Watch menu has no Mishaps (no safety role).
    END
    ${mishaps}=    Wait For Role Element    link    Mishaps    exact=${True}    within=${flyout}
    Attribute Should Match    ${mishaps}    href    /protected/safety/mishaps$
    ${is_mock}=    Is Mock Mode
    ${citations}=    Count Role Elements    link    Citations    exact=${True}    within=${flyout}
    # Live: an account with a mishap role only may have no Citations.
    IF    ${is_mock} or ${citations} > 0
        ${link}=    Wait For Role Element    link    Citations    exact=${True}    within=${flyout}
        Attribute Should Match    ${link}    href    /protected/safety/citations$
    END
    # #997: no Mishap bulk export entry (retired, #823).
    Role Count Should Reach    link    /bulk export/i    0    within=${flyout}
    Click Element    ${mishaps}
    Location Should Match    ${SG_MISHAPS}
    Main Heading Should Be    Mishaps    exact=${True}
    Utilities Writes Should Not Have Been Tried

Check Citation Edit Saves
    Open Ut Page    ${CITATIONS}/2    1440    900    extra_roles=${UT_SAFETY}
    ${h1}=    Wait For Role Element    heading    level=1    within=main    timeout=20
    Element Text Should Match Now    ${h1}    ^TC\\d
    ${number}=    Element Text    ${h1}
    Click Role Element    button    Edit    exact=${True}    within=main
    ${sheet}=    Wait For Role Element    dialog    Edit ${number}
    Fill Ut Field    textbox    Comments    Paid at PMO (e2e \#667).    within=${sheet}    exact=${True}
    Click Role Element    button    Save citation    within=${sheet}
    Node Text Should Be Shown    ${NONE}    ${number} saved.
    Element Should Be Gone Within    ${sheet}
    Node Text Should Be Shown    main    Paid at PMO (e2e \#667).

# ==============================================================================
# safety-mishap-stale-edit
# ==============================================================================
First Draft Mishap Id
    [Documentation]    The first of the mock's reports 1-28 that is a Draft and not archived (0: none).
    ${id}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    (async () => { for (let n = 1; n <= 28; n++) { const m = await (await fetch(base + '/mishaps/' + n)).json();
    ...      if (m.statusType && m.statusType.name === 'Draft' && !m.archived) return n; } return 0; })().then(done, () => done(0));
    RETURN    ${id}

Check Stale Mishap Edit
    [Arguments]    ${width}    ${height}
    # The mock's state lives in the page: set up the Draft, then move in the app (a reload would reset it).
    Open Ut Page    ${MISHAPS}    ${width}    ${height}    extra_roles=${UT_MISHAP}    reduced_motion=${True}
    Main Heading Should Be    Mishaps    exact=${True}
    ${id}=    First Draft Mishap Id
    Should Be True    ${id} > 0    The mock has no Draft mishap report.
    # A complete Draft (nothing left to fill before saving).
    ${complete}=    Evaluate
    ...    {'incidentType': {'id': 2}, 'trafficConditionType': {'id': 2}, 'propertyDmgOwner': {'id': 2}, 'investigatorName': 'Capt Dana Reyes', 'additionalComments': 'Original note', 'investigationComments': 'Original MTO'}
    ${r}=    Api Call    PUT    /mishaps/${id}    ${complete}
    Should Be Equal As Integers    ${r}[status]    200
    Go In App    protected/safety/mishaps/${id}
    Click Role Element    button    Edit    exact=${True}    within=main    timeout=20
    ${sheet}=    Wait For Role Element    dialog    /^Edit /
    ${mine}=    Set Variable    Mine ${width}
    ${theirs}=    Set Variable    Theirs ${width}
    ${their_mto}=    Set Variable    MTO theirs ${width}
    Fill Ut Field    textbox    Other notes    ${mine}    within=${sheet}    exact=${True}
    # Someone else saves Other notes and the MTO/MTC comments meanwhile.
    ${later}=    Evaluate    {'additionalComments': $theirs, 'investigationComments': $their_mto}
    ${r}=    Api Call    PUT    /mishaps/${id}    ${later}
    Should Be Equal As Integers    ${r}[status]    200
    Click Role Element    button    Save changes    within=${sheet}
    ${panel}=    Wait For Role Element    alert    Changed since you opened it    within=${sheet}
    Node Should Match    li, [role=listitem]    Saved now(?: by .+?)?${theirs}    ${panel}
    Node Should Contain    li, [role=listitem]    Yours${mine}    ${panel}
    # Their MTO/MTC comments (a field this sheet did not change) are taken in.
    ${mto}=    Wait For Role Element    textbox    MTO/MTC investigation comments    within=${sheet}
    Field Value Should Be    ${mto}    ${their_mto}
    Document Should Not Scroll Sideways
    IF    int(${width}) != 768
        Settle Animations
        Run Accessibility Audit    include_selector=[role="dialog"]
    END
    # Keep mine: saved over theirs, on purpose; their MTO/MTC comments stay.
    Click Role Element    button    Keep mine for Other notes    within=${panel}
    Element Should Be Gone Within    ${panel}
    Click Role Element    button    Save changes    within=${sheet}
    Element Should Be Gone Within    ${sheet}
    ${saved}=    Api Call    GET    /mishaps/${id}
    Should Be Equal    ${saved}[body][additionalComments]    ${mine}
    Should Be Equal    ${saved}[body][investigationComments]    ${their_mto}

# ==============================================================================
# safety-wp92
# ==============================================================================
Check Mishap Filters And Export Menu
    [Arguments]    ${width}    ${height}
    Open Ut Page    ${MISHAPS}    ${width}    ${height}    extra_roles=${UT_SAFETY}    what=Mishaps
    Main Heading Should Be    Mishaps    exact=${True}
    IF    int(${width}) >= 768
        # The three controls share one row: the select and the search box top-aligned, the switch centred on them.
        ${status}=    Wait For Role Element    combobox    Status    exact=${True}    within=main
        ${search}=    Wait For Role Element    searchbox    Search    exact=${True}    within=main
        ${archived}=    Wait For Role Element    switch    Show archived    exact=${True}    within=main
        ${a}=    Element Box    ${status}
        ${b}=    Element Box    ${search}
        ${c}=    Element Box    ${archived}
        Should Be True    abs(${a}[y] - ${b}[y]) <= 2    Status and Search are not top-aligned.
        Should Be True    abs((${c}[y] + ${c}[height] / 2) - (${b}[y] + ${b}[height] / 2)) <= 4    Show archived is not centred on Search.
    END
    Click Role Element    button    Export    exact=${True}    within=main
    Verify Role Element Visible    menuitem    With equipment, passengers and files (.xlsx)
    Press Escape
    Utilities Writes Should Not Have Been Tried

Check Citations Export Ticked
    [Arguments]    ${width}    ${height}
    Open Ut Page    ${CITATIONS}    ${width}    ${height}    extra_roles=${UT_SAFETY}    what=Citations
    Main Heading Should Be    Citations    exact=${True}
    Run Keyword And Ignore Error    Verify Role Element Visible    checkbox    /^Select /    within=main    timeout=20
    ${boxes}=    Count Role Elements    checkbox    /^Select /    within=main
    IF    ${boxes} < 2
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live account lists fewer than two citations.
    END
    # Ticking is in the page only.
    Click Role Element    checkbox    /^Select /    within=main    index=1
    ${bar}=    Wait For Role Element    region    Selected citations    within=main
    Click Role Element    button    Export 1 citation    within=${bar}
    Verify Role Element Visible    menuitem    CSV file (.csv)
    Press Escape
    Utilities Writes Should Not Have Been Tried

Check Draft Mishap Edit Sheet
    ${is_mock}=    Is Mock Mode
    Open Ut Page    ${MISHAPS}    1440    900    extra_roles=${UT_SAFETY}    what=Mishaps
    Main Heading Should Be    Mishaps    exact=${True}
    ${found}=    Run Keyword And Return Status    Row With Text    main    Draft    20s
    IF    not ${found}
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live account lists no Draft mishap report.
    END
    ${draft}=    Row With Text    main    Draft
    Click Node    a[data-mishap-link]    ${draft}
    ${edit}=    Wait For Role Element    button    Edit    exact=${True}    within=main    timeout=20
    Role Count Should Reach    button    Change the header    0
    Click Element    ${edit}
    ${sheet}=    Wait For Role Element    dialog
    # #970: the sheet opens on its title, not in a look-up field with its list popped open.
    Verify Role Element Focused    heading    /^Edit /    within=${sheet}
    Role Count Should Reach    listbox    ${NONE}    0
    Node Text Should Be Shown    ${sheet}    /\\(owning unit\\)\\. That doesn’t change here\\./
    Verify Role Element Visible    combobox    /Unit the mishap happened to/    within=${sheet}
    IF    not ${is_mock}
        # Never saved.
        Close Dialog With Cancel Or Escape    ${sheet}
    END
    Utilities Writes Should Not Have Been Tried

Check Mishap PDF
    # Report 1 of the mocks has two vehicles and two people.
    Open Ut Page    ${MISHAPS}/1    1440    900    extra_roles=${UT_SAFETY}
    ${button}=    Wait For Role Element    button    Export PDF    within=main    timeout=20
    Element Should Be Enabled Now    ${button}
    ${file}=    Download From    ${button}
    Should Match Regexp    ${file}[name]    ^Mishap_.+\\.pdf$
    # jsPDF writes its text uncompressed, so the labels can be read from the file (a long label may wrap, so a word).
    ${text}=    PDF Text    ${file}[base64]
    FOR    ${label}    IN    Description:    Completed:    Plate/Tag    Injuries    Okafor, Jordan    Fault
        Should Contain    ${text}    ${label}
    END

Check Form Library Preview
    [Arguments]    ${width}    ${height}
    Open Ut Page    protected/files/transportation    ${width}    ${height}    what=Form Library
    # As the spec (name, not exact: any letter case): the page now says "Form library".
    Main Heading Should Be    Form Library
    ${phone}=    Evaluate    int($width) < 768
    IF    ${phone}
        Verify Role Element Visible    link    Download Crane Checklist, PDF    within=main
        Role Count Should Reach    button    Preview Crane Checklist    0
        Utilities Writes Should Not Have Been Tried
        RETURN
    END
    ${offered}=    Role Shown Within    button    Preview Crane Checklist    timeout=20    within=main
    IF    not ${offered}
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live Form Library has no Crane Checklist.
    END
    Click Role Element    button    Preview Crane Checklist    within=main
    # The Crane Checklist is a dynamic Adobe (XFA) form: no browser draws it, so the sheet says so (#1318).
    ${sheet}=    Wait For Role Element    dialog    Crane Checklist    exact=${True}
    Node Text Should Be Shown    ${sheet}    /opens only in Adobe Acrobat Reader/    timeout=20s
    Node Count Should Be    iframe    0    ${sheet}
    ${download}=    Wait For Role Element    button    Download    exact=${True}    within=${sheet}
    Element Should Be Enabled Now    ${download}
    Click Role Element    button    Close    exact=${True}    within=${sheet}
    Element Should Be Gone Within    ${sheet}
    # An ordinary PDF form shows in the frame.
    Click Role Element    button    Preview DD 1149    exact=${True}    within=main
    ${dd}=    Wait For Role Element    dialog    DD 1149    exact=${True}
    Node Attribute Should Match    iframe[title="Preview of DD 1149"]    src    ^blob:    ${dd}
    Node Text Count Should Be    ${dd}    /opens only in Adobe Acrobat Reader/    0
    ${download}=    Wait For Role Element    button    Download    exact=${True}    within=${dd}
    Element Should Be Enabled Now    ${download}
    Click Role Element    button    Close    exact=${True}    within=${dd}
    Element Should Be Gone Within    ${dd}
    Utilities Writes Should Not Have Been Tried

# ==============================================================================
# urgent-watch-alert
# ==============================================================================
Check Urgent Watch Alert
    [Arguments]    ${width}    ${height}
    ${seeds}=    Seed Script    gladm.mock.urgentWatchAlert=1
    Open Ut Page    ${LANDING_PATH}    ${width}    ${height}    touch=${False}    seeds=${seeds}
    # 1. The bell: the alert in plain words, under Watch log.
    Click Role Element    button    /^Notifications/
    ${notice}=    Node With Text    ${NONE}    Urgent watch log entry in GDC: Vehicle rollover on ASR Blue
    Node Should Be Shown    ${notice}
    # 2. Pressed: the company's watch log, picked for you, with the entry on it.
    Click Element    ${notice}
    Location Should Match    protected/watchlog/view\\?unit=112
    # A cold dev server may reload once while it prepares the watch log's code: allow for it.
    ${entry}=    Wait For Role Element    article    Vehicle rollover on ASR Blue    timeout=60
    Element Text Should Contain Now    ${entry}    Urgent
    ${unit}=    Wait For Role Element    combobox    Unit    exact=${True}
    Field Value Should Be    ${unit}    112
    Ut Checks

# ==============================================================================
# Utilities: shared
# ==============================================================================
Open Ut Export Menu
    [Documentation]    The Utilities Export button ([data-testid=${testid}]) is disabled while its data loads: waits for
    ...                it, presses it and returns the menu.
    ...                Live and local: skips when it stays disabled because the report is empty ("Nothing to export").
    [Arguments]    ${testid}=ut-export
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${enabled}=    Run Keyword And Return Status    Node Should Be Enabled    [data-testid="${testid}"]    timeout=30s
        IF    not ${enabled}
            ${why}=    Execute Javascript
            ...    const w = document.querySelector('[data-slot="ut-export-why"]'); return w ? w.textContent.trim() : '';
            Skip If    $why.startswith('Nothing to export')    This site's report has nothing to export (${why}).
        END
    END
    Node Should Be Enabled    [data-testid="${testid}"]    timeout=30s
    Click Node    [data-testid="${testid}"]
    ${menu}=    Wait For Role Element    menu
    RETURN    ${menu}

Ut Persona Seeds
    [Documentation]    The mock's Utilities persona (chief, requester or marine) and, for the site lead, the site lead flag.
    [Arguments]    ${persona}    ${site_lead}=${False}
    IF    ${site_lead}
        ${seeds}=    Seed Script    gladm.mock.utilitiesSiteLead=1    gladm.mock.utilitiesPersona=${persona}
    ELSE
        ${seeds}=    Seed Script    gladm.mock.utilitiesPersona=${persona}
    END
    RETURN    ${seeds}

Last Node
    [Documentation]    locator(css).last() in ${within} (waits for one).
    [Arguments]    ${css}    ${within}=${NONE}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Last Node Now    ${css}    ${within}
    RETURN    ${el}

Last Node Now
    [Arguments]    ${css}    ${within}
    ${els}=    Execute Javascript    return ${NODES_JS}(arguments[0], arguments[1]);    ARGUMENTS    ${css}    ${within}
    Should Not Be Empty    ${els}    Nothing matches ${css}.
    RETURN    ${els}[-1]

Wizard Next Until Check And Save
    [Documentation]    The TMR wizard: Next until its heading reads Check and save (at most 8 steps).
    FOR    ${i}    IN RANGE    8
        ${heading}=    Node Text    [data-testid="wizard-heading"]
        IF    $heading == 'Check and save'    BREAK
        Click Role Element    button    Next    exact=${True}
        Sleep    0.3s
    END
    Wizard Heading Should Be    Check and save

Save Draft TMR From Operation
    [Documentation]    Make a TMR on Op Iron Well (mock): the wizard opens filled from the operation; the phone, then Next
    ...                to Check and save, Save draft, and back to the operation (same page session).
    [Arguments]    ${tmrs}
    Click Node    [data-testid="ut-op-make-tmr"]    ${tmrs}
    Location Should Match    /protected/requests/new\\?.*utOperation=11
    Fill Role Element    textbox    /Phone/    760-555-0101
    Wizard Next Until Check And Save
    Click Role Element    button    Save draft    exact=${True}
    Location Should Match    /protected/requests/\\d+/edit
    Go Back Until Location Matches    /protected/utilities/operations/11

Pick Cancel Reason
    [Arguments]    ${dialog}
    Click Role Element    combobox    /Why is it being canceled/    within=${dialog}
    Click Role Element    option    /^No longer needed/

# ==============================================================================
# utilities-board
# ==============================================================================
Check Utilities Board
    [Arguments]    ${theme}    ${width}    ${height}
    Open Ut Page    protected/utilities    ${width}    ${height}    touch=${False}    theme=${theme}    extra_roles=${UT_CHIEF}
    Node Should Be Shown    [data-testid="ut-home-board"]    timeout=30s
    Click Node    [data-testid="ut-home-board"]
    Node Should Be Shown    [data-testid="ut-board"]    timeout=30s
    ${first}=    Node Element    [data-testid="ut-board-request"]
    ${accept}=    Wait For Role Element    button    /^Accept /    within=${first}
    Ut Checks    ${theme}
    ${number}=    Node Text    h3    ${first}
    Click Element    ${accept}
    Notifications Should Contain    ${number} accepted
    # Accepted: still not on an operation, now with Plan it.
    ${again}=    Item With Text    body    [data-testid="ut-board-request"]    ${number}
    Verify Role Element Visible    button    Plan ${number} as an operation    within=${again}
    # #1117: it is outlined and its Plan it has the focus, so the chief does not lose it when it moves down.
    Attribute Should Become    ${again}    data-just-accepted    true
    Verify Role Element Focused    button    Plan ${number} as an operation    within=${again}
    # #367: each operation shows the Support Roster's site commander, gear and people.
    ${op}=    Node Element    [data-testid="ut-board-operations"] [data-testid="ut-board-op"]
    Element Text Should Match Now    ${op}    Site commander:\\s*\\S
    Element Text Should Match Now    ${op}    Gear:\\s*\\d
    Element Text Should Match Now    ${op}    People:\\s*\\d
    ${menu}=    Open Ut Export Menu
    Element Text Should Contain Now    ${menu}    Excel workbook (.xlsx)
    ${csv}=    Wait For Role Element    menuitem    CSV file (.csv)    exact=${True}    within=${menu}
    ${file}=    Download From    ${csv}
    Should Match Regexp    ${file}[name]    ^Utilities board \\d{4}-\\d{2}-\\d{2} to \\d{4}-\\d{2}-\\d{2}\\.csv$
    ${text}=    Downloaded Text    ${file}
    Should Contain    ${text}    Sites,Equipment count,Personnel count,Site commander,Requests
    Ut Checks    ${theme}

# ==============================================================================
# utilities-dispatch
# ==============================================================================
Check Send All Out And Undo
    [Arguments]    ${theme}    ${width}    ${height}
    Open Ut Page    protected/utilities/operations/12    ${width}    ${height}    touch=${False}    theme=${theme}
    ...    extra_roles=${UT_CHIEF}
    Click Node    [data-testid="ut-op-open-board"]    timeout=30s
    Node Should Be Shown    [data-testid="ut-dispatch-board"]    timeout=30s
    ${rain}=    Set Variable    [data-testid="ut-dispatch-site-302"]
    Node Should Contain    ${rain}    Not sent yet
    Node Should Contain    [data-testid="ut-dispatch-site-301"]    Out, day 3
    Ut Checks    ${theme}
    Click Node    [data-testid="ut-send-all"]
    Node Should Contain    ${rain}    Out, day 1
    Notifications Should Contain    1 site, 1 gear, 1 Marine sent out
    ${toasts}=    Wait For Role Element    region    /Notifications/
    Click Role Element    button    Undo    exact=${True}    within=${toasts}
    Node Should Contain    ${rain}    Not sent yet
    Node Should Contain    [data-testid="ut-dispatch-history"]    Undo send-out
    Ut Checks    ${theme}

Check Log Today And Bring In
    [Arguments]    ${theme}    ${width}    ${height}
    ${seeds}=    Ut Persona Seeds    marine    site_lead=${True}
    Open Ut Page    protected/utilities    ${width}    ${height}    touch=${False}    theme=${theme}    seeds=${seeds}
    # J54: Log today, filled in from yesterday.
    ${card}=    Item With Text    body    [data-testid="ut-my-site"]    Site Snow    30s
    Ut Checks    ${theme}
    Click Node    [data-testid="ut-my-site-log"]    ${card}
    Node Text Should Be Shown    ${NONE}    /Filled in from yesterday/
    ${fuel}=    Node Element    [data-testid="ut-total-fuelGal"]
    Field Value Should Be    ${fuel}    180
    Fill Field    ${fuel}    190
    # V605: Fuel left in the tanks, never filled in from yesterday; the hint shows the last reading.
    ${left}=    Node Element    [data-testid="ut-total-fuelLeftGal"]
    Field Value Should Be    ${left}    ${EMPTY}
    Node Should Contain    [data-testid="ut-fuel-left"]    Last time: 710 gal
    Fill Field    ${left}    900
    Node Should Contain    [data-testid="ut-fuel-left"]    unless fuel was delivered
    Fill Field    ${left}    520
    Node Should Not Contain    [data-testid="ut-fuel-left"]    unless fuel was delivered
    Ut Checks    ${theme}
    Click Node    [data-testid="ut-daily-save"]
    Node Text Should Be Shown    ${NONE}    /Saved for this day/
    # b61 F4: the confirmation is next to the button (a toast and "Saved"), not only at the top of the form.
    Notifications Should Contain    Today's numbers saved
    Node Text Should Be    [data-testid="ut-daily-save"]    Saved
    # b61 F6: each earlier day reads in plain words.
    Node Text Should Be Shown    ${NONE}    /kW available · \\d+ kW used/
    # J55: from My site, bring the site in.
    Go Ut Page    protected/utilities
    ${snow}=    Item With Text    body    [data-testid="ut-my-site"]    Site Snow    30s
    Click Node    [data-testid="ut-my-site-bring-in"]    ${snow}
    ${sheet}=    Wait For Role Element    dialog
    Node Text Should Be Shown    ${sheet}    /Filled in from your daily numbers/
    # The 2 days logged before today (the mock starts over on a page load): 175 + 180 gal.
    ${sheet_fuel}=    Node Element    [data-testid="ut-total-fuelGal"]    ${sheet}
    Field Value Should Be    ${sheet_fuel}    355
    ${laundry}=    Node Element    [data-testid="ut-total-laundryLb"]    ${sheet}
    Fill Field    ${laundry}    300
    Node Should Be Checked    [data-testid="ut-bring-marines"]    ${sheet}
    # b61 F5: the generator's hours reading is in the same sheet, checked against its out reading.
    ${gear}=    Set Variable    [data-testid="ut-bring-gear"]
    Node Should Contain    ${gear}    Out reading was 1,204.5    ${sheet}
    ${hours}=    Node Element    \#ut-gear-hours-903    ${sheet}
    Fill Field    ${hours}    1000
    Node Should Contain    ${gear}    Lower than when it went out    ${sheet}
    Fill Field    ${hours}    1371.4
    Node Should Contain    ${gear}    166.9 hours this operation    ${sheet}
    # V613: a set nobody knows about asks for its reading without needing one; empty, it still comes in.
    Node Text Should Be    [data-testid="ut-hours-optional"]    Optional: add it if the set has a meter    ${sheet}
    ${unknown}=    Node Element    \#ut-gear-hours-990    ${sheet}
    Field Value Should Be    ${unknown}    ${EMPTY}
    Ut Checks    ${theme}    [role="dialog"]
    Click Node    [data-testid="ut-bring-in-save"]    ${sheet}
    Notifications Should Contain    Site Snow brought in
    Notifications Should Contain    of gear in too
    # R128: the totals on the dispatch board and on the site page, reached through the app (the mock starts over on
    # a page load). Log today's back link opens the dispatch board; the board's opens the operation.
    Click Role Element    link    Op Venom Power    exact=${True}
    ${totals}=    Set Variable    [data-testid="ut-op-totals"]
    Node Should Contain    ${totals}    Added up over the 1 of 2 sites brought in so far.
    Node Should Contain    ${totals}    355 gal
    Node Should Contain    [data-testid="ut-site-totals-line-301"]    Site totals: 355 gal fuel used
    Ut Checks    ${theme}
    Click Role Element    link    Op Venom Power    exact=${True}
    Click Role Element    link    Open Site Snow    exact=${True}
    Node Should Contain    [data-testid="ut-site-totals"]    300 lb
    Ut Checks    ${theme}

# ==============================================================================
# utilities-files
# ==============================================================================
Add Ut File
    [Documentation]    Chooses the PDF, checks its label (from its name), relabels it and adds it (#853: chosen, labelled,
    ...                not added yet, Add 1 file is the main button).
    [Arguments]    ${files}
    ${input}=    Node Element    [data-testid="ut-files-input"]    ${files}
    # The field is hidden behind Add files: shown for the file to be chosen, as setInputFiles does.
    Execute Javascript    arguments[0].hidden = false; arguments[0].style.display = 'block';    ARGUMENTS    ${input}
    Choose File Into    ${input}    Site plan rev 2.pdf    ${UT_PDF}
    ${label}=    Wait For Role Element    textbox    Label for Site plan rev 2.pdf    exact=${True}    within=${files}
    Field Value Should Be    ${label}    Site plan rev 2
    Fill Field    ${label}    Section A layout
    Click Role Element    button    Add 1 file    exact=${True}    within=${files}
    Item With Text    ${files}    [data-testid="ut-file-label"]    Section A layout

Check Utilities Files
    [Arguments]    ${width}    ${height}
    ${seeds}=    Ut Persona Seeds    chief
    Open Ut Page    protected/utilities/requests/6    ${width}    ${height}    touch=${False}    theme=light
    ...    extra_roles=${UT_CHIEF}    seeds=${seeds}
    # The request: add, relabel, remove and Undo.
    Node Should Be Shown    [data-testid="ut-request-page"]    timeout=30s
    ${files}=    Node Element    [data-testid="ut-files"]
    Verify Role Element Visible    button    Add files    exact=${True}    within=${files}
    Add Ut File    ${files}
    Ut Checks
    Click Role Element    button    Edit the label of Section A layout    within=${files}
    Fill Ut Field    textbox    Label    Section A layout rev 2    within=${files}    exact=${True}
    Click Role Element    button    Save label    exact=${True}    within=${files}
    Node Text Should Be Shown    ${files}    Section A layout rev 2
    Click Role Element    button    Remove Section A layout rev 2    within=${files}
    Click Role Element    button    Remove    exact=${True}    within=[role="alertdialog"]
    Node Text Count Should Be    ${files}    Section A layout rev 2    0
    Click Role Element    button    Undo    exact=${True}
    Node Text Should Be Shown    ${files}    Section A layout rev 2
    # The site: its own file.
    Go Ut Page    protected/utilities/operations/11/sites/300
    Node Should Be Shown    [data-testid="ut-site-page"]    timeout=30s
    ${site_files}=    Node Element    [data-testid="ut-files"]
    Add Ut File    ${site_files}
    Ut Checks
    # The operation: its own file (mock data starts afresh on each page load).
    Go Ut Page    protected/utilities/operations/11
    Node Should Be Shown    [data-testid="ut-op-page"]    timeout=30s
    ${op_files}=    Node Element    [data-testid="ut-files"]
    Add Ut File    ${op_files}
    Node Count Should Be    [data-testid="ut-file"]    1    ${op_files}
    Ut Checks

# ==============================================================================
# utilities-home
# ==============================================================================
Check Utilities Home
    [Arguments]    ${persona}    ${theme}    ${width}    ${height}
    ${seeds}=    Ut Persona Seeds    ${persona}
    ${extra}=    Set Variable If    $persona == 'chief'    ${UT_CHIEF}    []
    Open Ut Page    protected/utilities    ${width}    ${height}    touch=${False}    theme=${theme}    extra_roles=${extra}
    ...    seeds=${seeds}
    Verify Role Element Visible    heading    Utilities    exact=${True}    level=1    timeout=20
    ${summary}=    Set Variable    [data-testid="ut-summary"]
    ${ask}=    Wait For Role Element    link    Ask for utilities support    within=main
    Attribute Should Match    ${ask}    href    /protected/utilities/requests/new$
    IF    $persona == 'chief'
        Node Text Should Be    ${summary}    Needs you first: 2 requests, 1 license ending
        ${waiting}=    Wait For Role Element    region    /Requests waiting on you/
        Node Count Should Be    [data-testid="ut-request-card"]    2    ${waiting}
        ${review}=    Wait For Role Element    link    Review and accept: UVS-PRAC-0001    within=${waiting}
        Attribute Should Match    ${review}    href    /protected/utilities/requests/959000001$
        ${watch}=    Wait For Role Element    region    /License watch/
        Element Text Should Contain Now    ${watch}    Cpl Tyler Brooks' TWPS license ends
        IF    int(${width}) < 1024
            # The chief's first phone tab is Utilities.
            ${nav}=    Wait For Role Element    navigation    Main    exact=${True}
            ${tab}=    Wait For Role Element    link    within=${nav}    index=1
            Element Text Should Become    ${tab}    Utilities
        END
    ELSE IF    $persona == 'requester'
        Node Text Should Be    ${summary}    Needs you first: 1 request not sent yet
        ${ours}=    Wait For Role Element    region    /Requests from 1st Marine Regiment/
        Node Count Should Be    [data-testid="ut-request-card"]    3    ${ours}
        Element Text Should Contain Now    ${ours}    Waiting on 7th ESB Util Plt (prac) to accept it.
        Verify Role Element Visible    link    Finish and send: UVS-PRAC-0004    within=${ours}
        Role Count Should Reach    region    /Requests waiting on you/    0
    ELSE
        Node Text Should Be    ${summary}    Needs you first: your license ends soon
        Verify Role Element Visible    heading    You're not on a site yet
        ${mine}=    Wait For Role Element    region    /Your licenses/
        Node Count Should Be    [data-testid="ut-my-licence"]    2    ${mine}
        Node Should Contain    [data-testid="ut-my-licence"]    TWPS    ${mine}
    END
    Ut Checks    ${theme}

Check Chief Start Here
    ${seeds}=    Ut Persona Seeds    chief
    # The mock user also holds UNITSUPERVISOR (S-4 job); a utilities chief's default job is Requester.
    Open Ut Page    protected/apps/utilities    1440    900    touch=${False}    extra_roles=${UT_CHIEF}    seeds=${seeds}
    ...    today_job=requester
    Open Desktop Rail Flyout    Home
    ${list}=    Wait For Role Element    list    Start here    exact=${True}    within=[data-slot="nav-flyout"] [data-slot=start-here]
    ${link}=    Wait For Role Element    link    within=${list}    index=1
    Element Text Should Become    ${link}    Utilities
    Click Element    ${link}
    Location Should Match    /protected/utilities$
    Verify Role Element Visible    heading    Utilities    exact=${True}    level=1

# ==============================================================================
# utilities-operations
# ==============================================================================
Check Plan And Lock An Operation
    [Arguments]    ${theme}    ${width}    ${height}
    ${seeds}=    Ut Persona Seeds    chief
    Open Ut Page    protected/utilities/requests/6    ${width}    ${height}    touch=${False}    theme=${theme}
    ...    extra_roles=${UT_CHIEF}    seeds=${seeds}
    ${phone}=    Evaluate    int($width) < 768
    # J51: the accepted request, one tap.
    Node Should Be Shown    [data-testid="ut-request-page"]    timeout=30s
    Node Should Be Shown    [data-testid="ut-plan-operation"]
    Ut Checks    ${theme}
    Click Node    [data-testid="ut-plan-operation"]
    Node Should Be Shown    [data-testid="ut-op-page"]
    ${next}=    Set Variable    [data-testid="ut-op-next"]
    Node Should Contain    ${next}    Next: Company CP needs a Marine.
    Node Count Should Be    [data-testid="ut-op-site"]    2    [data-testid="ut-op-sites"]
    IF    ${phone}    Node Text Should Be    [data-testid="ut-op-step-line"]    Step 1 of 5: Plan
    Ut Checks    ${theme}
    # J52: the Next bar's Fix opens the site.
    Click Node    [data-testid="ut-op-next-fix"]    ${next}
    Node Should Be Shown    [data-testid="ut-site-page"]
    Verify Role Element Visible    heading    Company CP    exact=${True}    level=1
    IF    ${phone}    Click Role Element    tab    /Gear/
    Click Node    [data-testid="ut-site-add-gear"]
    ${sheet}=    Wait For Role Element    dialog
    ${fits}=    Wait For Role Element    region    Fits this load    exact=${True}    within=${sheet}
    Element Text Should Contain Now    ${fits}    AMMPS 60 kW
    ${busy}=    Wait For Role Element    region    Busy or down    exact=${True}    within=${sheet}
    Element Text Should Contain Now    ${busy}    Deadlined (GCSS)
    Ut Checks    ${theme}
    # R18: gear with a transfer pending is not offered; the picker says why, with no Add button.
    ${kept}=    Wait For Role Element    region    Not offered    exact=${True}    within=${sheet}
    Element Text Should Contain Now    ${kept}    Bath Shower Unit · SN VS-PRAC-SHW-2
    Element Text Should Contain Now    ${kept}    Transfer to 1st MLG Util Co pending
    Role Count Should Reach    button    ${NONE}    0    within=${kept}
    Click Role Element    button    /^Add AMMPS 60 kW/    within=${fits}
    Element Should Be Gone Within    ${sheet}
    Node Should Contain    [data-testid="ut-site-licences"]    1 gap
    Click Node    [data-testid="ut-site-who"]
    ${who}=    Wait For Role Element    dialog
    Verify Role Element Visible    heading    /Who can run the AMMPS 60 kW/    within=${who}
    ${first}=    Node Element    [data-testid="ut-marine-option"]    ${who}
    Element Text Should Contain Now    ${first}    Sgt Linh Nguyen
    Ut Checks    ${theme}
    Click Role Element    button    Add Sgt Linh Nguyen    within=${first}
    Node Should Contain    [data-testid="ut-site-licences"]    Covered
    IF    ${phone}    Click Role Element    tab    /Marines/
    Node Should Contain    [data-testid="ut-site-marine"]    Can run: AMMPS 60 kW
    Ut Checks    ${theme}
    # Back on the operation: the Next bar names the next gap.
    Click Role Element    link    MLG change of command    exact=${True}
    Node Should Contain    ${next}    Next: Aid station needs a Marine.
    Click Node    [data-testid="ut-op-next-fix"]
    Verify Role Element Visible    heading    Aid station    exact=${True}    level=1
    Click Node    [data-testid="ut-site-add-marine"]
    ${pick}=    Wait For Role Element    dialog
    Click Role Element    button    Add Cpl Samir Haddad    within=${pick}
    Element Should Be Gone Within    ${pick}
    Click Role Element    link    MLG change of command    exact=${True}
    # Ready: the site with no gear is a warning, and Lock is the one button.
    Node Should Contain    ${next}    Ready to lock.
    Node Should Contain    [data-testid="ut-op-checklist"]    has no gear yet (you can still lock)
    Ut Checks    ${theme}
    Click Node    [data-testid="ut-op-next-action"]    ${next}
    Node Should Contain    ${next}    Locked. Start the operation
    IF    not ${phone}
        ${where}=    Wait For Role Element    navigation    Where this operation is    exact=${True}
        Element Text Should Contain Now    ${where}    Lock
    END
    Ut Checks    ${theme}
    # R30, R31, R167: the operation's History, newest first, with who, the note and before → after; filter by kind.
    ${history}=    Node Element    [data-testid="ut-op-history"]
    Node Should Be Shown    [data-testid="ut-op-history-entry"]    ${history}
    Element Text Should Contain Now    ${history}    Step: Planning → Locked
    Click Role Element    radio    /^Marines/    within=${history}
    Node Count Should Be    [data-testid="ut-op-history-entry"]    2    ${history}
    Click Role Element    radio    /^All/    within=${history}
    Ut Checks    ${theme}

Check TMRs From An Operation
    [Arguments]    ${width}    ${height}
    ${seeds}=    Ut Persona Seeds    chief
    Open Ut Page    protected/utilities/operations/11    ${width}    ${height}    touch=${False}    extra_roles=${UT_CHIEF}
    ...    seeds=${seeds}
    ${tmrs}=    Set Variable    [data-testid="ut-op-tmrs"]
    Node Should Be Shown    [data-testid="ut-op-tmrs-empty"]    ${tmrs}    timeout=30s
    Ut Checks
    Click Node    [data-testid="ut-op-make-tmr"]    ${tmrs}
    Location Should Match    /protected/requests/new\\?.*utOperation=11
    ${panel}=    Node Element    [data-testid="ut-op-tmr-panel"]
    Element Text Should Contain Now    ${panel}    TMR for Op Iron Well
    ${gear}=    Wait For Role Element    list    Gear to move    exact=${True}    within=${panel}
    Role Count Should Reach    listitem    ${NONE}    2    within=${gear}
    Element Text Should Contain Now    ${panel}    8,600 lb
    # UT-064: the TMR takes the operation's priority (Op Iron Well is Urgent), marked as from the operation.
    Element Text Should Contain Now    ${panel}    Urgent: the operation's priority
    ${urgent}=    Wait For Role Element    radio    /Urgent/
    Element Checked Should Be    ${urgent}    ${True}
    Ut Checks
    Fill Role Element    textbox    /Phone/    760-555-0101
    Wizard Next Until Check And Save
    Click Role Element    button    Save draft    exact=${True}
    Location Should Match    /protected/requests/\\d+/edit
    # Back on the operation (same page session, so the mock keeps the link): the TMR is listed, made from here.
    Go Back Until Location Matches    /protected/utilities/operations/11
    ${rows}=    Set Variable    [data-testid="ut-op-tmrs"] [data-testid="ut-op-tmr"]
    Css Count Should Be    ${rows}    1
    Node Should Contain    ${rows}    Made from this operation
    Node Should Contain    ${rows}    Draft
    Click Node    [data-testid="ut-op-attach-tmr"]    ${tmrs}
    ${box}=    Node Element    ${tmrs}
    ${number}=    Labelled Control    ${box}    TMR number
    Fill Field    ${number}    T-D-000301
    Click Role Element    button    Attach    exact=${True}    within=${tmrs}
    Css Count Should Be    ${rows}    2
    Node Should Contain    ${tmrs}    Submitted
    Ut Checks
    Click Role Element    button    Take T-D-000301 off the operation    within=${tmrs}
    Click Role Element    button    Take off    exact=${True}    within=[role="alertdialog"]
    Css Count Should Be    ${rows}    1
    # UT-064: Cancel draft on the Draft TMR (the TMR's own Cancel, with its reason); it stays listed, Canceled.
    Click Node    [data-testid="ut-op-cancel-draft"]    ${rows}
    ${cancel}=    Wait For Role Element    alertdialog    /^Cancel T.*\\?$/
    Pick Cancel Reason    ${cancel}
    Ut Checks
    Click Role Element    button    Cancel TMR    exact=${True}    within=${cancel}
    Element Should Be Gone Within    ${cancel}
    Node Should Contain    ${rows}    Canceled
    Node Count Should Be    [data-testid="ut-op-cancel-draft"]    0    ${rows}

Check Operation Board Filters
    ${is_mock}=    Is Mock Mode
    Open Ut Page    protected/utilities/operations    1440    900    touch=${False}    extra_roles=${UT_CHIEF}
    ...    what=Utilities operations
    Verify Role Element Visible    heading    Utilities operations    exact=${True}    level=1    timeout=30
    IF    ${is_mock}    Css Count Should Be    [data-testid="ut-op-row"]    3
    # #1053, #982: the hint says what the search finds.
    ${find}=    Wait For Role Element    textbox    Find an operation    exact=${True}
    Attribute Should Become    ${find}    placeholder    Name, number, place, site or grid
    IF    ${is_mock}
        ${canceled}=    Wait For Role Element    button    Canceled (0)    exact=${True}
    ELSE
        ${canceled}=    Wait For Role Element    button    /^Canceled \\(\\d+\\)$/
    END
    ${label}=    Accessible Name Of    ${canceled}
    Click Element    ${canceled}
    IF    $label.endswith('(0)')
        Verify Role Element Visible    heading    No canceled operations
        Node Text Should Be Shown    ${NONE}    /press Plan this as an operation/
    ELSE
        Node Should Be Shown    [data-testid="ut-op-row"]
    END
    Ut Checks
    Utilities Writes Should Not Have Been Tried

Check Operations List Filters
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Ut Page    protected/utilities/operations    ${width}    ${height}    touch=${False}    extra_roles=${UT_CHIEF}
    ...    what=Utilities operations
    Verify Role Element Visible    heading    Utilities operations    exact=${True}    level=1    timeout=30
    ${rows}=    Set Variable    [data-testid="ut-op-row"]
    IF    ${is_mock}
        Css Count Should Be    ${rows}    3
        Node Should Match    [data-testid="ut-op-row-commander"]    Site commander: \\S+    ${rows}
        ${before}=    Set Variable    3
    ELSE
        ${listed}=    Run Keyword And Return Status    Node Should Be Shown    ${rows}    timeout=20s
        IF    not ${listed}
            Utilities Writes Should Not Have Been Tried
            Skip    The live account lists no Utilities operation.
        END
        Node Should Be Shown    [data-testid="ut-op-row-commander"]    ${rows}
        ${before}=    Get Element Count    css:${rows}
    END
    # Made by me narrows the list and comes off again.
    Click Role Element    checkbox    Made by me    exact=${True}
    IF    ${is_mock}    Css Count Should Be    ${rows}    1
    Click Role Element    checkbox    Made by me    exact=${True}
    Css Count Should Be    ${rows}    ${before}
    Click Role Element    button    More filters    exact=${True}
    ${sheet}=    Node Element    [data-testid="ut-op-filters"]
    Verify Role Element Visible    heading    More filters    exact=${True}    within=${sheet}
    Role Count Should Reach    checkbox    Include sub-units    1    within=${sheet}    exact=${True}
    ${priority}=    Wait For Role Element    combobox    Priority    exact=${True}    within=${sheet}
    Select From List By Label    ${priority}    Urgent
    Settle Animations
    Run Accessibility Audit    include_selector=[data-testid="ut-op-filters"]
    Click Role Element    button    Apply filters    exact=${True}    within=${sheet}
    ${on}=    Set Variable    [data-testid="ut-op-filters-on"]
    Node Should Contain    ${on}    Filtered by Priority: Urgent
    Verify Role Element Visible    button    More filters (1)    exact=${True}
    IF    ${is_mock}
        Css Count Should Be    ${rows}    1
        Node Should Contain    ${rows}    Urgent
    ELSE
        Wait Until Keyword Succeeds    15s    250ms    Every Row Says Urgent    ${rows}
    END
    Ut Checks
    # A reload (or a shared link) keeps the filters.
    Reload Page
    Wait For App Shell
    Node Should Contain    ${on}    Filtered by Priority: Urgent
    IF    ${is_mock}    Css Count Should Be    ${rows}    1
    Click Role Element    button    Clear filters    within=${on}
    Css Count Should Be    ${on}    0
    Css Count Should Be    ${rows}    ${before}
    Utilities Writes Should Not Have Been Tried

Every Row Says Urgent
    [Arguments]    ${rows}
    ${others}=    Execute Javascript
    ...    return [...document.querySelectorAll(arguments[0])].filter((r) => !(r.textContent || '').includes('Urgent')).length;
    ...    ARGUMENTS    ${rows}
    Should Be Equal As Integers    ${others}    0    ${others} rows are not Urgent.

Check Operation Excel Export
    ${is_mock}=    Is Mock Mode
    Open Ut Page    ${NONE}    1440    900    touch=${False}    extra_roles=${UT_CHIEF}
    IF    ${is_mock}
        Go Ut Page    protected/utilities/operations/12
        Verify Role Element Visible    heading    /Op Venom Power/    level=1    timeout=30
    ELSE
        ${ids}=    Listed Ids On    protected/utilities/operations    protected/utilities/operations    1
        Go Ut Page    protected/utilities/operations/${ids}[0]    a Utilities operation
        Verify Role Element Visible    heading    level=1    within=main    timeout=30
    END
    ${menu}=    Open Ut Export Menu
    ${xlsx}=    Wait For Role Element    menuitem    Excel workbook (.xlsx)    exact=${True}    within=${menu}
    IF    not ${is_mock}    Press Escape
    Live Stops Here    the workbook download (a download records the export first)
    ${file}=    Download From    ${xlsx}
    Should Match Regexp    ${file}[name]    \\.xlsx$
    Node Text Count Should Be    ${NONE}    /Couldn't make the file|Check your connection/    0

Required Mark Shown
    [Arguments]    ${box}
    ${ok}=    Execute Javascript
    ...    const el = arguments[0]; if (!el.hasAttribute('required')) return false;
    ...    const f = el.closest('[data-slot="select-field"]'); const m = f && f.querySelector('[data-slot="required-mark"]');
    ...    return !!m && m.getClientRects().length > 0;
    ...    ARGUMENTS    ${box}
    Should Be True    ${ok}    The box is not marked required.

Assistant Commander Should Be Set
    [Arguments]    ${details}
    ${value}=    Execute Javascript
    ...    const dt = [...arguments[0].querySelectorAll('*')].find((e) => (e.textContent || '').trim() === 'Assistant' && e.children.length === 0);
    ...    if (!dt) return null; let dd = dt.nextElementSibling; while (dd && dd.tagName !== 'DD') dd = dd.nextElementSibling;
    ...    return dd ? dd.textContent.trim() : null;
    ...    ARGUMENTS    ${details}
    Should Not Be Equal    ${value}    ${None}    No Assistant line.
    Should Not Be Equal    ${value}    Not set

Check Operation Details Commanders
    Open Ut Page    protected/utilities/operations/11    1440    900    touch=${False}    extra_roles=${UT_CHIEF}
    ${details}=    Node Element    [data-testid="ut-op-details"]    timeout=30s
    Click Role Element    button    Change    exact=${True}    within=${details}
    ${sc}=    Wait For Role Element    combobox    /^Site commander/    within=${details}
    ${asc}=    Wait For Role Element    combobox    /^Assistant site commander/    within=${details}
    Wait Until Keyword Succeeds    10s    250ms    Required Mark Shown    ${sc}
    Wait Until Keyword Succeeds    10s    250ms    Required Mark Shown    ${asc}
    Node Should Contain    [data-testid="ut-op-commanders-hint"]    both are needed to save    ${details}
    Click Role Element    button    Save details    exact=${True}    within=${details}
    Node Text Should Be Shown    ${details}    Pick the assistant site commander    exact=${True}
    Verify Role Element Visible    button    Save details    exact=${True}    within=${details}
    Select Option By Index    ${asc}    1
    Click Role Element    button    Save details    exact=${True}    within=${details}
    Role Count Should Reach    button    Save details    0    within=${details}    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Assistant Commander Should Be Set    ${details}
    Ut Checks

Check Print Operation Log
    ${is_mock}=    Is Mock Mode
    Open Ut Page    ${NONE}    1440    900    touch=${False}    extra_roles=${UT_CHIEF}
    IF    ${is_mock}
        Go Ut Page    protected/utilities/operations/12
        ${snow}=    Item With Text    body    [data-testid="ut-op-site"]    Site Snow    30s
        Click Role Element    link    within=${snow}
        Verify Role Element Visible    heading    Site Snow    exact=${True}    level=1    timeout=30
    ELSE
        ${site}=    Live First Operation Site
        Go Ut Page    ${site}    a Utilities site
        Verify Role Element Visible    heading    level=1    within=main    timeout=30
    END
    ${button}=    Node Element    [data-testid="ut-site-print-log"]    timeout=20s
    Node Should Be Shown    ${button}
    Ut Checks
    Live Stops Here    the operation log PDF (it records the export first)
    ${pdf}=    File Shown In New Tab    ${button}
    ${text}=    PDF Text    ${pdf}
    ${head}=    Evaluate    base64.b64decode($pdf)[:5]    modules=base64
    Should Be Equal    ${head}    ${{b'%PDF-'}}
    FOR    ${words}    IN    SECTION A: HEADER    SECTION B: SCHEDULED PMCS    SECTION C: PMCS LOG
    ...    SECTION D: EQUIPMENT OPERATIONS LOG    Site Snow    Sgt Linh Nguyen \\(Site commander\\)    1,204.5
    ...    Yes \\(B0030\\)
        Should Contain    ${text}    (${words})
    END
    ${pages}=    PDF Page Count    ${pdf}
    Should Be Equal As Integers    ${pages}    2
    Node Text Count Should Be    ${NONE}    Couldn't make the operation log    0

Check Blank Operation Log Forms
    Open Ut Page    protected/files/utilities    1440    900    touch=${False}    what=Form Library
    ${offered}=    Role Shown Within    button    Download Operation Log, PDF    timeout=30
    IF    not ${offered}
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live Form Library has no Operation Log.
    END
    Ut Checks
    Live Stops Here    the blank forms' downloads (a download records the export first)
    ${log}=    Wait For Role Element    button    Download Operation Log, PDF
    ${blank}=    Download From    ${log}
    Should Be Equal    ${blank}[name]    Operation log (blank).pdf
    ${text}=    PDF Text    ${blank}[base64]
    Should Contain    ${text}    (SECTION A: HEADER)
    Should Contain    ${text}    (Blank form from GLADM)
    ${pages}=    PDF Page Count    ${blank}[base64]
    Should Be Equal As Integers    ${pages}    2
    FOR    ${sheet}    IN    A    B    C    D
        ${button}=    Wait For Role Element    button    Download Operation Log: Extension Sheet ${sheet}, PDF
        ${ext}=    Download From    ${button}
        Should Be Equal    ${ext}[name]    Operation log extension sheet ${sheet} (blank).pdf
        ${ext_text}=    PDF Text    ${ext}[base64]
        Should Contain    ${ext_text}    (EXTENSION SHEET ${sheet}:${SPACE}
    END
    Node Text Count Should Be    ${NONE}    /Couldn't make the blank/    0

# ==============================================================================
# utilities-posture
# ==============================================================================
Check Posture And Suggested Gear
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Ut Page    protected/reports/utilities-posture    ${width}    ${height}    touch=${False}    theme=light
    ...    extra_roles=${UT_CHIEF}    what=Utilities posture
    # UT-31: the worst first, each line with Fix; the page prints alone.
    ${listed}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="ut-posture-item"]    timeout=90s
    IF    not ${listed}
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live Utilities posture lists nothing for this account.
    END
    IF    ${is_mock}
        Node Attribute Should Be    [data-testid="ut-posture-item"]    data-level    ACT
        Node Should Contain    [data-testid="ut-posture-headline"]    3 need action now · 1 to watch
    ELSE
        Node Should Be Shown    [data-testid="ut-posture-headline"]
    END
    Ut Checks
    Node Should Be Shown    [data-testid="ut-posture-print"]
    # UT-36: type the load, read the suggestion, put it on the site.
    IF    ${is_mock}
        Go Ut Page    protected/utilities/operations/11/sites/300
    ELSE
        ${site}=    Live First Operation Site
        Go Ut Page    ${site}    a Utilities site
    END
    ${card}=    Set Variable    [data-testid="ut-suggested-gear"]
    ${planner}=    Run Keyword And Return Status    Node Should Be Shown    ${card}    timeout=30s
    IF    not ${planner}
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live site has no Suggested gear for this account (planners only).
    END
    Click Node    [data-testid="ut-load-edit"]    ${card}
    ${kw}=    Node Element    [data-testid="ut-load-kw"]    ${card}
    Fill Field    ${kw}    42
    ${people}=    Node Element    [data-testid="ut-load-people"]    ${card}
    Fill Field    ${people}    300
    Live Stops Here    saving the site's load (PUT /utilities/operations/{id}/sites/{siteId})
    Click Node    [data-testid="ut-load-save"]    ${card}
    ${power}=    Set Variable    [data-testid="ut-suggest-power"]
    Node Should Contain    ${power}    Load 42 kW with 20% headroom → 1 × AMMPS 30kW MEP-1060 (B0953)
    ${power_el}=    Node Element    ${power}
    Click Node Text    ${power_el}    How GLADM worked it out
    Node Should Contain    [data-testid="ut-suggest-steps"]    42 kW ÷ 0.8 = 52.5 kW of generators    ${power_el}
    Ut Checks
    Click Node    [data-testid="ut-suggest-accept"]    ${card}
    Node Should Contain    ${power}    covered by the generators on the site

# ==============================================================================
# utilities-quick-look
# ==============================================================================
Check Utilities Quick Look
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${seeds}=    Ut Persona Seeds    chief
    Open Ut Page    protected/utilities/requests    ${width}    ${height}    touch=${False}    extra_roles=${UT_CHIEF}
    ...    seeds=${seeds}    what=Utilities requests
    # UT-009: Quick look on the list; Escape and the list is as it was.
    ${listed}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="ut-request-row"]    timeout=30s
    IF    not ${listed}
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live account lists no Utilities request.
    END
    ${look}=    Node Element    [data-testid="ut-request-peek"]
    Accessible Name Should Match    ${look}    ^Quick look at${SPACE}
    Focus Element By Script    ${look}
    Press Keys    ${NONE}    ENTER
    ${peek}=    Wait For Role Element    dialog
    Verify Role Element Visible    heading    Locations and services    within=${peek}
    Element Text Should Contain Now    ${peek}    Requesting unit
    Verify Role Element Visible    button    Open    exact=${True}    within=${peek}
    Ut Checks    light    ${NONE}
    Press Escape
    Element Should Be Gone Within    ${peek}
    Location Should Match    /protected/utilities/requests$
    Element Should Be Focused    ${look}
    # UT-053: Add gear on a site: GCSS status under each item that has a record.
    IF    ${is_mock}
        Go Ut Page    protected/utilities/operations/11
        Click Role Element    link    Water point    exact=${True}
    ELSE
        ${site}=    Live First Operation Site
        Go Ut Page    ${site}    a Utilities site
    END
    Node Should Be Shown    [data-testid="ut-site-page"]    timeout=30s
    IF    int(${width}) < 768    Click Role Element    tab    /Gear/
    ${can_add}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="ut-site-add-gear"]    timeout=10s
    IF    not ${can_add}
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live site offers no Add gear to this account.
    END
    Click Node    [data-testid="ut-site-add-gear"]
    ${sheet}=    Wait For Role Element    dialog
    IF    ${is_mock}
        ${deadlined}=    Item With Text    ${sheet}    [data-testid="ut-gear-option"]    VS-PRAC-G60-2
        Node Should Contain    [data-testid="ut-gear-gcss"]    GCSS: Deadlined · SR VS-SR-0109, Fuel pump    ${deadlined}
        Node Should Contain    [data-testid="ut-gear-gcss-note"]    once a night    ${sheet}
    END
    Ut Checks    light    ${NONE}
    Press Escape
    Element Should Be Gone Within    ${sheet}
    Live Stops Here    UT-064 (a TMR is saved from the operation and cancelled)
    # UT-064: a Draft TMR made from the operation; Quick look reads it on the operation page.
    Go Ut Page    protected/utilities/operations/11
    ${tmrs}=    Set Variable    [data-testid="ut-op-tmrs"]
    Node Should Be Shown    [data-testid="ut-op-tmrs-empty"]    ${tmrs}    timeout=30s
    Save Draft TMR From Operation    ${tmrs}
    ${rows}=    Set Variable    [data-testid="ut-op-tmrs"] [data-testid="ut-op-tmr"]
    Css Count Should Be    ${rows}    1
    Node Should Contain    ${rows}    Draft
    Click Node    [data-testid="ut-op-tmr-peek"]    ${rows}
    ${tmr_peek}=    Wait For Role Element    dialog
    Element Text Should Contain Now    ${tmr_peek}    TMR
    Verify Role Element Visible    button    Open    exact=${True}    within=${tmr_peek}
    Ut Checks    light    ${NONE}
    Press Escape
    Element Should Be Gone Within    ${tmr_peek}
    Location Should Match    /protected/utilities/operations/11$
    # Cancel and take off: one step, with the TMR's reason list.
    Click Node    [data-testid="ut-op-cancel-take-off"]    ${rows}
    ${confirm}=    Wait For Role Element    alertdialog    /^Cancel T.* and take it off this operation\\?$/
    Pick Cancel Reason    ${confirm}
    Ut Checks    light    ${NONE}
    Click Role Element    button    Cancel and take off    exact=${True}    within=${confirm}
    Element Should Be Gone Within    ${confirm}
    Css Count Should Be    ${rows}    0
    Node Should Be Shown    [data-testid="ut-op-tmrs-empty"]    ${tmrs}

# ==============================================================================
# utilities-reports
# ==============================================================================
Spilled Segment Labels
    [Arguments]    ${report}
    ${spilled}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('[data-slot="segmented-control-item"]')].filter((el) => el.scrollWidth > el.clientWidth + 1).map((el) => el.textContent);
    ...    ARGUMENTS    ${report}
    RETURN    ${spilled}

Check License Coverage And Dispatchers
    [Arguments]    ${theme}    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    # The Utilities app (apps, 21 Oct 2026): its Reports menu holds the utilities reports. The rail from 1024 up; below
    # it the report opens by its link.
    Open Ut Page    protected/apps/utilities    ${width}    ${height}    touch=${False}    theme=${theme}
    ...    extra_roles=${UT_CHIEF}    what=the Utilities app
    Location Should Match    /protected/today
    ${rail}=    Evaluate    int($width) >= 1024
    ${shelf}=    Set Variable    ${False}
    IF    ${rail}
        Open Desktop Rail Flyout    Reports
        Expand All Flyout Groups
        IF    ${is_mock}    Role Count Should Reach    link    ${NONE}    4    within=[data-slot="nav-flyout"]
        ${shelf}=    Role Shown Within    link    /License coverage/    timeout=10    within=[data-slot="nav-flyout"]
    END
    IF    ${shelf}
        Click Role Element    link    /License coverage/    within=[data-slot="nav-flyout"]
    ELSE
        Should Not Be True    ${rail} and ${is_mock}    The Reports menu has no License coverage.
        Go Ut Page    protected/reports/utilities-licences    License coverage
    END
    ${report}=    Node Element    [data-testid="ut-coverage"]    timeout=30s
    Node Should Be Shown    ${report}    timeout=30s
    IF    ${is_mock}
        Node Should Contain    [data-testid="ut-coverage-summary"]    6 Marines · 1 ending in 30 days · 1 expired
        ${brooks}=    Item With Text    body    [data-testid="ut-cov-person"]    Cpl Tyler Brooks
        Element Text Should Match Now    ${brooks}    Ends \\d+ \\w{3} \\(in 5 days\\)
        # EPA 608/609 refrigerant certifications (HVAC-R) are listed with the other endorsements.
        Element Text Should Contain Now    ${brooks}    EPA 608 Universal
        Element Text Should Contain Now    ${brooks}    EPA 609
        ${whitfield}=    Item With Text    body    [data-testid="ut-cov-person"]    LCpl Jordan Whitfield
        Element Text Should Match Now    ${whitfield}    Expired \\d+ \\w{3}
    ELSE
        Node Should Be Shown    [data-testid="ut-coverage-summary"]
    END
    Ut Checks    ${theme}
    # #321: every filter segment's label stays inside its own box.
    ${spilled}=    Spilled Segment Labels    ${report}
    Should Be Empty    ${spilled}    Segment labels spill out of their boxes: ${spilled}
    Click Role Element    radio    /Ending or expired/
    # Brooks and Whitfield (a licence), Nguyen (her hazmat endorsement ends in 20 days).
    IF    ${is_mock}    Css Count Should Be    [data-testid="ut-cov-person"]    3
    Click Role Element    radio    My unit only    exact=${True}
    IF    ${is_mock}    Node Should Contain    [data-testid="ut-coverage-summary"]    Util Plt
    Node Should Not Contain    [data-testid="ut-coverage-summary"]    and below
    Click Role Element    radio    My unit and below    exact=${True}
    Node Should Contain    [data-testid="ut-coverage-summary"]    and below
    ${menu}=    Open Ut Export Menu
    Element Text Should Contain Now    ${menu}    CSV file (.csv)
    ${csv}=    Wait For Role Element    menuitem    CSV file (.csv)    exact=${True}    within=${menu}
    IF    ${is_mock}
        ${file}=    Download From    ${csv}
        Should Match Regexp    ${file}[name]    ^License coverage Util Plt.*\\.csv$
    ELSE
        # Live: never pressed (a download records the export first).
        Press Escape
    END
    # Dispatcher activity: a number opens its detail.
    Go Ut Page    protected/reports/utilities-dispatchers    Dispatcher activity
    IF    ${is_mock}
        ${who}=    Item With Text    body    [data-testid="ut-dispatcher"]    Sgt Linh Nguyen    30s
        ${gear}=    Wait For Role Element    button    5 gear    exact=${True}    within=${who}
    ELSE
        ${listed}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="ut-dispatcher"]    timeout=30s
        IF    not ${listed}
            Utilities Writes Should Not Have Been Tried
            Skip    The live Dispatcher activity lists no dispatcher.
        END
        ${who}=    Node Element    [data-testid="ut-dispatcher"]
        ${moved}=    Role Shown Within    button    /^\\d+ gear$/    timeout=5    within=${who}
        IF    not ${moved}
            Utilities Writes Should Not Have Been Tried
            Skip    The first live dispatcher moved no gear.
        END
        ${gear}=    Wait For Role Element    button    /^\\d+ gear$/    within=${who}
    END
    Ut Checks    ${theme}
    Click Element    ${gear}
    ${drill}=    Node Element    [data-testid="ut-disp-drill"]
    IF    ${is_mock}
        Element Text Should Contain Now    ${drill}    Sgt Linh Nguyen: actions that moved gear
        Node Count Should Be    [data-testid="ut-disp-item"]    3    ${drill}
    ELSE
        Element Text Should Contain Now    ${drill}    actions that moved gear
    END
    Ut Checks    ${theme}
    Click Role Element    button    All dispatchers    exact=${True}    within=${drill}
    IF    ${is_mock}
        Css Count Should Be    [data-testid="ut-dispatcher"]    2
    ELSE
        Node Should Be Shown    [data-testid="ut-dispatcher"]
    END
    Utilities Writes Should Not Have Been Tried

# ==============================================================================
# utilities-request-export
# ==============================================================================
Check Request Export
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Ut Page    ${NONE}    ${width}    ${height}    touch=${False}    theme=light    extra_roles=${UT_CHIEF}
    IF    ${is_mock}
        Go Ut Page    protected/utilities/requests/5
    ELSE
        ${ids}=    Listed Ids On    protected/utilities/requests    protected/utilities/requests    1
        Go Ut Page    protected/utilities/requests/${ids}[0]    a Utilities request
    END
    Node Should Be Shown    [data-testid="ut-request-page"]    timeout=30s
    ${offered}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="ut-request-export"]
    IF    not ${offered}
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live request offers no Export to this account.
    END
    Ut Checks
    ${menu}=    Open Ut Export Menu    ut-request-export
    ${autodise}=    Wait For Role Element    menuitem    AutoDise import file (.xlsx)    exact=${True}    within=${menu}
    IF    not ${is_mock}    Press Escape
    Live Stops Here    the AutoDise and Excel downloads (a download records the export first)
    ${file}=    Download From    ${autodise}
    Should Match Regexp    ${file}[name]    AutoDise import.*\\.xlsx$
    ${sheets}=    XLSX Sheets    ${file}[base64]
    ${names}=    Evaluate    list($sheets)
    ${want}=    Create List    AutoDise import    Instructions    Shelters by location
    Lists Should Be Equal    ${names}    ${want}
    ${ws}=    Set Variable    ${sheets}[AutoDise import]
    Should Be Equal    ${ws}[1][3]    Shelter
    Should Match Regexp    ${ws}[2][3]    -1$
    ${menu}=    Open Ut Export Menu    ut-request-export
    ${whole}=    Wait For Role Element    menuitem    Whole request, Excel (.xlsx)    exact=${True}    within=${menu}
    ${book}=    Download From    ${whole}
    ${book_sheets}=    XLSX Sheets    ${book}[base64]
    ${book_names}=    Evaluate    list($book_sheets)
    ${want}=    Create List    Request    Locations    Items    Consumers    Services    Comments
    Lists Should Be Equal    ${book_names}    ${want}

# ==============================================================================
# utilities-requests
# ==============================================================================
Open Ask Form
    [Documentation]    Ask for utilities support, opened by its address as the mock's requester (live: the account).
    [Arguments]    ${width}    ${height}    ${theme}=light
    ${seeds}=    Ut Persona Seeds    requester
    # Local: Next saves the request's draft (POST /utilities-support-requests): let it through, deleted after the test.
    ${writes}=    Set Variable    ${UT_WRITES}
    IF    $TARGET == 'local'
        ${writes}=    Evaluate    $UT_WRITES.replace('/utilities-support-requests|', '')
    END
    Open Ut Page    protected/utilities/requests/new    ${width}    ${height}    touch=${False}    theme=${theme}
    ...    seeds=${seeds}    what=Ask for utilities support    writes=${writes}
    IF    $TARGET == 'local'    Note Local Ut Requests Before This Test
    Verify Role Element Visible    heading    Ask for utilities support    exact=${True}    level=1    timeout=30

Go To What They Need
    [Documentation]    Step 1's Next, then the first location card (added when there is none). Returns the card.
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Skip If    $TARGET != 'local'    Next saves the request's draft (a write): live stops at step 1.
        Fill Ask Step One If Empty
    END
    Click Node    [data-testid="ut-next-what"]
    Node Should Contain    [data-testid="wizard-step"]    Step 2 of 3
    ${cards}=    Get Element Count    css:[data-testid="ut-location"]
    IF    ${cards} == 0    Click Node    [data-testid="ut-add-location"]
    ${loc}=    Node Element    [data-testid="ut-location"]
    RETURN    ${loc}

Item Box Of
    [Arguments]    ${loc}
    ${box}=    Wait For Role Element    combobox    Add a tent, item or system    exact=${True}    within=${loc}
    # Mid-screen: on a phone the sticky step actions bar covers the lower edge.
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${box}
    RETURN    ${box}

Search Items
    [Documentation]    Clears the item box, clicks it and types ${text} a key at a time.
    [Arguments]    ${loc}    ${text}
    ${box}=    Item Box Of    ${loc}
    Click Element    ${box}
    # Emptied by keys, as a person does (Selenium's clear sends React no change, so the old words stayed).
    Press Keys    ${box}    CTRL+a    BACKSPACE
    Type Slowly Into    ${box}    ${text}
    RETURN    ${box}

Pick Option
    [Arguments]    ${name}
    Click Role Element    option    ${name}

Add Showers
    [Arguments]    ${loc}
    Click Node    [data-testid="ut-add-service"]    ${loc}
    ${svc}=    Last Node    [data-testid="ut-service"]    ${loc}
    ${service}=    Wait For Role Element    combobox    Service    exact=${True}    within=${svc}
    Select From List By Label    ${service}    Hygiene › Showers
    Fill Role Element    textbox    /What for/    120 Marines, 7 days    within=${svc}

Check Ask For Generator And Showers
    [Arguments]    ${theme}    ${width}    ${height}
    ${seeds}=    Ut Persona Seeds    requester
    Open Ut Page    protected/utilities    ${width}    ${height}    touch=${False}    theme=${theme}    seeds=${seeds}
    Click Role Element    link    Ask for utilities support    within=main    timeout=30
    Verify Role Element Visible    heading    Ask for utilities support    exact=${True}    level=1
    # Step 1: filled from what GLADM knows.
    Node Should Contain    [data-testid="ut-contact-line"]    You, LCpl Diaz, 555-0142
    Node Should Contain    [data-testid="ut-transport-line"]    a day either side
    Node Text Should Be Shown    ${NONE}    /Usually .*: your unit's last request went there/
    # #831: who brings the operators, the supporting unit's by default.
    ${supporting}=    Wait For Role Element    radio    /^Supporting unit/
    Element Checked Should Be    ${supporting}    ${True}
    Ut Checks    ${theme}
    # Step 2: a tent with lights and an ECU, then showers. The panel adds it up as it goes.
    ${loc}=    Go To What They Need
    ${box}=    Item Box Of    ${loc}
    Click Element    ${box}
    Pick Option    /GP Tent/
    ${tent}=    Last Node    [data-testid="ut-item"]    ${loc}
    Click Role Element    button    Light set    exact=${True}    within=${tent}
    Click Role Element    button    ECU (5 ton)    exact=${True}    within=${tent}
    Click Role Element    button    One more Light set    exact=${True}    within=${tent}
    Add Showers    ${loc}
    ${panel}=    Set Variable If    int(${width}) >= 1024    [data-testid="ut-load-panel"]    [data-testid="ut-load-bar"]
    Node Should Contain    ${panel}    kW
    Node Should Match    ${panel}    generator
    # #845 #848 #851: the card's header strip, Stays put or moves (one choice), the gear "In each" tent.
    Node Should Contain    [data-testid="ut-location-head"]    Location 1    ${loc}
    Node Text Should Be Shown    ${loc}    /^In each GP Tent/
    Click Role Element    radio    /^Stationary/    within=${loc}
    Fill Role Element    textbox    /Comments on this location/    Gate 3: ask the guard    within=${loc}
    Ut Checks    ${theme}
    Click Node    [data-testid="ut-next-check"]
    # Step 3: Ready to send, then Send.
    Node Should Be Shown    [data-testid="ut-checklist"]
    Node Should Contain    [data-testid="ut-send-summary"]    showers
    Ut Checks    ${theme}
    Click Node    [data-testid="ut-send"]
    Node Should Be Shown    [data-testid="ut-request-page"]
    Node Should Contain    [data-testid="ut-request-next"]    Waiting on
    Ut Checks    ${theme}

First Option Name
    ${option}=    Wait For Role Element    option    within=[role="listbox"]
    ${name}=    Accessible Name Of    ${option}
    RETURN    ${option}    ${name}

Check Where And Exercise Lists
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Ask Form    ${width}    ${height}
    # Where: typed, the places list offers its places; the unit's own place comes first as Recent.
    ${where}=    Wait For Role Element    combobox    /^Where/
    IF    ${is_mock}
        # Start from "My last request" fills Where; wait for it, or a slow run types over the late fill.
        Wait Until Keyword Succeeds    15s    250ms    Field Value Should Not Be Empty    ${where}
    END
    Clear Element Text    ${where}
    ${typed}=    Set Variable If    ${is_mock}    Hor    Ca
    Type Slowly Into    ${where}    ${typed}
    IF    ${is_mock}
        ${place}=    Wait For Role Element    option    /Camp Horno \\(53 Area\\), MCB Camp Pendleton/    within=[role="listbox"]
        ${first}=    Wait For Role Element    option    within=[role="listbox"]
        Element Text Should Contain Now    ${first}    Recent
        ${name}=    Set Variable    Camp Horno (53 Area), MCB Camp Pendleton
    ELSE
        ${offered}=    Role Shown Within    option    timeout=15    within=[role="listbox"]
        IF    not ${offered}
            Utilities Writes Should Not Have Been Tried
            Skip    The live places list offers nothing for "${typed}".
        END
        ${place}    ${label}=    First Option Name
        ${name}=    Set Variable    ${NONE}
    END
    Ut Checks    light
    Click Element    ${place}
    IF    ${is_mock}
        Field Value Should Be    ${where}    ${name}
        ${grid}=    Labelled Control    body    Grid
        Wait Until Keyword Succeeds    15s    250ms    Field Value Should Not Be Empty    ${grid}
    ELSE
        Wait Until Keyword Succeeds    15s    250ms    Field Value Should Not Be Empty    ${where}
    END
    # A place not on the list is kept, and the form says so plainly.
    Clear Element Text    ${where}
    Input Text    ${where}    Hill 412 LZ
    Node Should Contain    [data-testid="ut-where-not-saved"]    Not a saved place
    # Exercise or event: the site's exercises, coming ones first; a pick fills the place, grid and dates.
    ${exercise}=    Wait For Role Element    combobox    /^Exercise or event/
    Clear Element Text    ${exercise}
    ${typed}=    Set Variable If    ${is_mock}    Native    e
    Type Slowly Into    ${exercise}    ${typed}
    IF    ${is_mock}
        Click Role Element    option    /Native Fury 26/    within=[role="listbox"]
        Field Value Should Be    ${exercise}    Native Fury 26
    ELSE
        ${offered}=    Role Shown Within    option    timeout=15    within=[role="listbox"]
        IF    not ${offered}
            Utilities Writes Should Not Have Been Tried
            Skip    The live exercise list offers nothing for "${typed}" (the places part passed).
        END
        ${option}    ${label}=    First Option Name
        Click Element    ${option}
        Wait Until Keyword Succeeds    15s    250ms    Field Value Should Not Be Empty    ${exercise}
    END
    Node Text Should Be Shown    ${NONE}    /An admin adds exercises under Admin › Exercises/
    Ut Checks    light
    Utilities Writes Should Not Have Been Tried

Field Value Should Not Be Empty
    [Arguments]    ${field}
    ${value}=    Get Value    ${field}
    Should Not Be Empty    ${value}

Toggle Sits On Its Heading
    [Documentation]    The group's Hide / Show toggle lies over its heading (same top and height, 1 px either way).
    [Arguments]    ${popup}    ${group}
    ${list}=    Node Element    [role="listbox"]    ${popup}
    ${grp}=    Wait For Role Element    group    /^${group}/    within=${list}
    ${head}=    Node Element    li[role="presentation"]    ${grp}
    ${toggle}=    Wait For Role Element    button    /^(Hide|Show) ${group}/    within=${popup}
    ${a}=    Element Box    ${head}
    ${b}=    Element Box    ${toggle}
    Should Be True    abs(${a}[y] - ${b}[y]) <= 1 and abs(${a}[height] - ${b}[height]) <= 1
    ...    The ${group} toggle is not on its heading: ${a} / ${b}

Check Item Search Lists
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Ask Form    ${width}    ${height}
    ${loc}=    Go To What They Need
    ${before}=    Execute Javascript    return arguments[0].querySelectorAll('[data-testid="ut-item"]').length;
    ...    ARGUMENTS    ${loc}
    Search Items    ${loc}    water
    ${popup}=    Node Element    [data-testid="combobox-popup"]:not([hidden])    ${loc}
    ${list}=    Wait For Role Element    listbox
    # Three lists in one box: Utilities items, the NSN supply catalogue and equipment, each a group under its heading.
    IF    ${is_mock}
        Verify Role Element Visible    group    /^Supply catalog \\(NSN\\) \\(\\d+\\)$/    within=${list}
        Verify Role Element Visible    group    /^Utilities items \\(\\d+\\)$/    within=${list}
        Verify Role Element Visible    group    /^Equipment \\(TAMCN\\) \\(\\d+\\)$/    within=${list}
        Verify Role Element Visible    option    /TWPS/    within=${list}
    ELSE
        Verify Role Element Visible    group    /\\(\\d+\\)$/    within=${list}    timeout=20
    END
    # axe with the list open: the listbox holds only groups and options (the Hide / Show toggles sit beside it).
    Ut Checks    light
    ${utilities}=    Role Shown Within    group    /^Utilities items/    timeout=5    within=${list}
    IF    ${utilities}
        Toggle Sits On Its Heading    ${popup}    Utilities items
        ${equipment}=    Role Shown Within    group    /^Equipment \\(TAMCN\\)/    timeout=2    within=${list}
        IF    ${equipment}
            Execute Javascript    arguments[0].scrollTop = arguments[0].scrollHeight;    ARGUMENTS    ${list}
            Wait Until Keyword Succeeds    10s    250ms    Toggle Sits On Its Heading    ${popup}    Equipment \\(TAMCN\\)
            Execute Javascript    arguments[0].scrollTop = 0;    ARGUMENTS    ${list}
        END
        ${fold}=    Wait For Role Element    button    /^(Hide|Show) Utilities items/    within=${popup}
        Element Text Should Become    ${fold}    Hide
        Click Element    ${fold}
        IF    ${is_mock}    Role Count Should Reach    option    /TWPS/    0    within=${list}
        Element Text Should Become    ${fold}    Show
        Click Element    ${fold}
        IF    ${is_mock}    Verify Role Element Visible    option    /TWPS/    within=${list}
    END
    # Pick the first supply item: it keeps its NSN; GLADM has no draw for it, so it asks about power.
    ${has_nsn}=    Role Shown Within    option    /NSN \\d{4}-/    timeout=5    within=${list}
    IF    not ${has_nsn}
        Should Not Be True    ${is_mock}    The mock's supply catalog offers no NSN item for "water".
        Utilities Writes Should Not Have Been Tried
        Skip    The live supply catalog offers no NSN item for "water".
    END
    ${supply}=    Wait For Role Element    option    /NSN \\d{4}-/    within=${list}
    ${name}=    Execute Javascript    const s = arguments[0].querySelector('span'); return ((s && s.textContent) || '').trim();
    ...    ARGUMENTS    ${supply}
    Click Element    ${supply}
    ${after}=    Evaluate    int($before) + 1
    Node Count Should Be    [data-testid="ut-item"]    ${after}    ${loc}
    ${item}=    Last Node    [data-testid="ut-item"]    ${loc}
    Element Text Should Contain Now    ${item}    ${name}
    Node Should Contain    [data-testid="ut-item-catalogue"]    NSN    ${item}
    Click Role Element    checkbox    Needs power    exact=${True}    within=${item}
    ${kw}=    Labelled Control    ${item}    About how many kW each
    Fill Field    ${kw}    2
    Ut Checks    light
    Utilities Writes Should Not Have Been Tried

Check Chief Accepts And Cannot Support
    [Arguments]    ${width}    ${height}
    ${seeds}=    Ut Persona Seeds    chief
    Open Ut Page    protected/utilities/requests    ${width}    ${height}    touch=${False}    theme=light
    ...    extra_roles=${UT_CHIEF}    seeds=${seeds}
    Verify Role Element Visible    heading    Utilities requests    exact=${True}    level=1    timeout=30
    ${first}=    Node Element    [data-testid="ut-request-row"]
    Element Text Should Become    ${first}    Needs you
    Ut Checks
    Click Element    ${first}
    Node Should Contain    [data-testid="ut-request-next"]    Accept it, pass it to another unit
    Ut Checks
    # R80, R107: what they need, read-only: each location's kind and comments, each item's comment.
    ${where}=    Node Element    [data-testid="ut-req-location"]
    Node Should Be Shown    [data-testid="ut-req-location-about"]    ${where}
    # #412: When and where shows the request's place on a map, inside the same section as the words.
    ${when}=    Wait For Role Element    region    When and where    exact=${True}
    ${map}=    Node Element    [data-testid="ut-req-map"]    ${when}
    Node Should Be Shown    [aria-label^="Map of "]    ${map}
    Ut Checks
    Click Node    [data-testid="ut-accept"]
    Node Should Contain    [data-testid="ut-request-next"]    Plan the support
    # R49 to R53, R55: the request's History: every send, pass-on and answer, who, when, the note, before → after.
    ${history}=    Node Element    [data-testid="ut-req-history"]
    Node Should Be Shown    [data-testid="ut-req-history-entry"]    ${history}
    Click Role Element    radio    /^Sending and answers/    within=${history}
    Element Text Should Become    ${history}    Passed from
    Element Text Should Contain Now    ${history}    They have the water purification unit free
    Ut Checks
    Click Role Element    radio    /^All/    within=${history}
    Click Role Element    link    All requests    exact=${True}
    ${needs}=    Item With Text    body    [data-testid="ut-request-row"]    Needs you
    Click Element    ${needs}
    Click Role Element    button    Can't support    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Can't support    exact=${True}
    ${confirm}=    Node Element    [data-testid="ut-ask-confirm"]    ${dialog}
    Element Should Be Disabled    ${confirm}
    Fill Role Element    textbox    /Why not/    No water unit free those dates    within=${dialog}
    Click Element    ${confirm}
    # b61 F1: it has left the unit, so the chief is back on the list with what happened (no "check your connection").
    Notifications Should Contain    can't-support sent to
    Verify Role Element Visible    heading    Utilities requests    exact=${True}    level=1
    Node Text Count Should Be    ${NONE}    /Check your connection/    0

Check Request More Filters
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${seeds}=    Ut Persona Seeds    chief
    Open Ut Page    protected/utilities/requests    ${width}    ${height}    touch=${False}    theme=light
    ...    extra_roles=${UT_CHIEF}    seeds=${seeds}    what=Utilities requests
    Verify Role Element Visible    heading    Utilities requests    exact=${True}    level=1    timeout=30
    ${rows}=    Set Variable    [data-testid="ut-request-row"]
    ${listed}=    Run Keyword And Return Status    Node Should Be Shown    ${rows}    timeout=20s
    IF    not ${listed}
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live account lists no Utilities request.
    END
    ${before}=    Get Element Count    css:${rows}
    Click Role Element    button    More filters    exact=${True}
    ${sheet}=    Node Element    [data-testid="ut-request-filters"]
    Verify Role Element Visible    heading    More filters    exact=${True}    within=${sheet}
    Role Count Should Reach    checkbox    Include sub-units    3    within=${sheet}    exact=${True}
    ${priority}=    Wait For Role Element    combobox    Priority    exact=${True}    within=${sheet}
    Select From List By Label    ${priority}    Urgent
    Settle Animations
    Run Accessibility Audit    include_selector=[data-testid="ut-request-filters"]
    Click Role Element    button    Apply filters    exact=${True}    within=${sheet}
    ${on}=    Set Variable    [data-testid="ut-request-filters-on"]
    Node Should Contain    ${on}    Filtered by Priority: Urgent
    Verify Role Element Visible    button    More filters (1)    exact=${True}
    ${urgent}=    Get Element Count    css:[data-testid="ut-request-priority"]
    IF    ${is_mock} or ${urgent} > 0
        Node Text Should Be    [data-testid="ut-request-priority"]    Urgent
        ${others}=    Execute Javascript
        ...    return [...document.querySelectorAll('[data-testid="ut-request-priority"]')].filter((p) => p.textContent.trim() !== 'Urgent').length;
        Should Be Equal As Integers    ${others}    0
    END
    ${after}=    Get Element Count    css:${rows}
    IF    ${is_mock}    Should Be True    ${after} < ${before}
    Ut Checks
    # A reload (or a shared link) keeps the filters.
    Reload Page
    Wait For App Shell
    Node Should Contain    ${on}    Filtered by Priority: Urgent
    Click Role Element    button    Clear filters    within=${on}
    Css Count Should Be    ${on}    0
    Css Count Should Be    ${rows}    ${before}
    Utilities Writes Should Not Have Been Tried

Spills Past
    [Documentation]    Everything inside the card that reaches past its right edge, or past the window (#1364).
    [Arguments]    ${card}
    ${out}=    Execute Javascript
    ...    const el = arguments[0]; const box = el.getBoundingClientRect(); const cw = document.documentElement.clientWidth;
    ...    const edge = Math.min(box.right, cw) + 1; const out = [];
    ...    if (box.right > cw + 1) out.push('card: right ' + Math.round(box.right) + ' > window ' + cw);
    ...    for (const n of el.querySelectorAll('*')) { const r = n.getBoundingClientRect();
    ...    if (r.width > 0 && r.right > edge) out.push(n.tagName.toLowerCase() + '.' + String(n.className).slice(0, 60) + ': right ' + Math.round(r.right)); }
    ...    const walker = document.createTreeWalker(el, NodeFilter.SHOW_TEXT);
    ...    for (let t = walker.nextNode(); t; t = walker.nextNode()) { const range = document.createRange(); range.selectNodeContents(t);
    ...    let right = range.getBoundingClientRect().width > 0 ? range.getBoundingClientRect().right : 0;
    ...    for (let a = t.parentElement; a && a !== el; a = a.parentElement) { if (getComputedStyle(a).overflowX !== 'visible') right = Math.min(right, a.getBoundingClientRect().right); }
    ...    if (right > edge) out.push('text "' + (t.textContent || '').slice(0, 40) + '": right ' + Math.round(right)); }
    ...    return out.slice(0, 8);
    ...    ARGUMENTS    ${card}
    RETURN    ${out}

Check Location Card Fits
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Ask Form    ${width}    ${height}
    ${loc}=    Go To What They Need
    # The tester's place: a long saved name, picked from the list (live: the first place for "Ca").
    ${place}=    Wait For Role Element    combobox    Location    exact=${True}    within=${loc}
    Clear Element Text    ${place}
    IF    ${is_mock}
        Type Slowly Into    ${place}    Hor
        Pick Option    /Camp Horno \\(53 Area\\), MCB Camp Pendleton/
    ELSE
        Type Slowly Into    ${place}    Ca
        ${offered}=    Role Shown Within    option    timeout=15    within=[role="listbox"]
        IF    ${offered}
            ${option}    ${label}=    First Option Name
            Click Element    ${option}
        ELSE
            Press Escape
        END
    END
    # What the tester had: a tent with lights, a platform, a catalog item, and a service.
    ${box}=    Item Box Of    ${loc}
    Click Element    ${box}
    IF    ${is_mock}
        Pick Option    /GP Tent/
        ${tent}=    Last Node    [data-testid="ut-item"]    ${loc}
        Click Role Element    button    Light set    exact=${True}    within=${tent}
        Search Items    ${loc}    TWPS
        Pick Option    /^Tactical Water Purification/
    ELSE
        ${tents}=    Role Shown Within    option    /Tent/    timeout=15    within=[role="listbox"]
        IF    ${tents}
            Pick Option    /Tent/
        ELSE
            Press Escape
        END
    END
    # Catalog names are often one long word (NSN nomenclature, commas and no spaces).
    Search Items    ${loc}    TENT,GENERAL,PURPOSE,MEDIUM,TAN
    Pick Option    /^Not in GLADM's lists/
    Add Showers    ${loc}
    # The header strip's kW and every remove button stay on screen: nothing in the card reaches past its edge.
    IF    ${is_mock}    Node Should Contain    [data-testid="ut-location-head"]    kW    ${loc}
    ${spilled}=    Spills Past    ${loc}
    Should Be Empty    ${spilled}    The location card spills: ${spilled}
    Page Overflow Should Be At Most    0
    Utilities Writes Should Not Have Been Tried

Consumer Hint Should Be Shown
    [Arguments]    ${loc}
    Node Text Should Be    [data-testid="ut-consumer-hint"]
    ...    Lights, laptops and radios go under a tent or shelter: add one from any list first.    ${loc}

Check Consumers Go Under A Tent
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Ask Form    ${width}    ${height}
    ${loc}=    Go To What They Need
    # A location with nothing that takes consumers says where they go.
    Consumer Hint Should Be Shown    ${loc}
    # Searching for a consumer in the item search says it too, at the top of the list and under the box.
    ${box}=    Search Items    ${loc}    laptop
    ${said}=    Set Variable    [data-testid="ut-consumer-search-hint"]
    Node Should Contain    ${said}    go under a tent or shelter    ${loc}
    Node Attribute Should Be    ${said}    role    status    ${loc}
    ${popup}=    Node Element    [data-testid="combobox-popup"]:not([hidden])    ${loc}
    Node Should Contain    [data-testid="combobox-note"]    go under a tent or shelter    ${popup}
    IF    not ${is_mock}
        ${any}=    Role Shown Within    option    ${NONE}    timeout=15    within=${OPEN_LIST}
        Skip If    not ${any}    This site's item lists offer nothing for "laptop".
    END
    # The open list (a hidden location-name list comes first on the page).
    Wait For Role Element    option    within=${OPEN_LIST}
    # axe with the list open: the note is beside the listbox, not in it.
    Ut Checks    light
    # Closed, the line stays under the box.
    Press Escape
    Role Count Should Reach    listbox    ${NONE}    0
    Node Should Be Shown    ${said}    ${loc}
    Ut Checks    light
    # A tent from the Utilities items takes them: the card's line goes, and the search points at that tent.
    Search Items    ${loc}    GP
    ${gp}=    Role Shown Within    option    /GP Tent/    timeout=15
    IF    not ${gp}
        Should Not Be True    ${is_mock}    The mock offers no GP Tent.
        Utilities Writes Should Not Have Been Tried
        Skip    The live Utilities items have no GP Tent (the hint parts passed).
    END
    Pick Option    /GP Tent/
    Node Count Should Be    [data-testid="ut-consumer-hint"]    0    ${loc}
    ${tent}=    Last Node    [data-testid="ut-item"]    ${loc}
    Verify Role Element Visible    button    Laptop    exact=${True}    within=${tent}
    ${tent_name}=    Set Variable If    ${is_mock}    GP Tent (medium)    GP Tent
    Search Items    ${loc}    laptop
    Node Should Contain    ${said}    under ${tent_name}    ${loc}
    # A system (no consumers) alone keeps the line.
    Clear Element Text    ${box}
    Press Escape
    Click Role Element    button    /^Remove GP Tent/    within=${loc}
    Search Items    ${loc}    TWPS
    ${twps}=    Role Shown Within    option    /^Tactical Water Purification/    timeout=15
    IF    not ${twps}
        Should Not Be True    ${is_mock}    The mock offers no TWPS.
        Utilities Writes Should Not Have Been Tried
        Skip    The live Utilities items have no TWPS (the tent parts passed).
    END
    Pick Option    /^Tactical Water Purification/
    Consumer Hint Should Be Shown    ${loc}
    Ut Checks    light
    Utilities Writes Should Not Have Been Tried

Check Catalog Tent Takes A Laptop
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Ask Form    ${width}    ${height}
    ${loc}=    Go To What They Need
    Consumer Hint Should Be Shown    ${loc}
    # Local: the tent comes from the suite's catalogue edition, loaded when the catalogue lacks it.
    Have Federal Catalogue Test Items On Local    8340-01-185-4498
    # The tent is picked from the Supply catalog (NSN): its FSC (8340, tents) marks it "Tent or shelter". The mock's
    # name is "Tent, General Purpose, Medium"; PUB LOG's is "TENT,GENERAL PURPOSE".
    ${box}=    Search Items    ${loc}    general purpose
    ${found}=    Role Shown Within    option    ${GP_TENT_OPTION}    timeout=20
    IF    not ${found}
        Should Not Be True    ${is_mock}    The mock's catalog has no general purpose tent.
        Utilities Writes Should Not Have Been Tried
        Skip    This site's supply catalog has no general purpose tent.
    END
    ${option}=    Wait For Role Element    option    ${GP_TENT_OPTION}
    ${tent_name}=    Execute Javascript    return arguments[0].querySelector('span').textContent.trim();    ARGUMENTS    ${option}
    IF    ${is_mock}
        Element Text Should Contain Now    ${option}    Tent or shelter · NSN 8340-01-185-4498
    ELSE
        Element Text Should Match Now    ${option}    Tent or shelter · NSN 8340-
    END
    Click Element    ${option}
    ${tent}=    Last Node    [data-testid="ut-item"]    ${loc}
    Element Text Should Match Now    ${tent}    Supply catalog: NSN 8340-
    # A tent asks no power question: what draws power goes under it. The card's line goes.
    Role Count Should Reach    checkbox    Needs power    0    within=${tent}    exact=${True}
    Node Count Should Be    [data-testid="ut-consumer-hint"]    0    ${loc}
    Click Role Element    button    Laptop    exact=${True}    within=${tent}
    Node Text Should Be Shown    ${tent}    Laptop (each)    exact=${True}
    Node Text Should Be Shown    ${tent}    In each ${tent_name}
    Ut Checks    light
    # The item search now points at that tent.
    Search Items    ${loc}    laptop
    Node Should Contain    [data-testid="ut-consumer-search-hint"]    under ${tent_name} above    ${loc}
    Clear Element Text    ${box}
    Press Escape
    # A water can from the same list takes nothing: no + buttons under it, the power question instead.
    Search Items    ${loc}    water
    ${can_found}=    Role Shown Within    option    /^Water, Drinking/    timeout=15
    IF    ${can_found}
        Pick Option    /^Water, Drinking/
        ${can}=    Last Node    [data-testid="ut-item"]    ${loc}
        Verify Role Element Visible    checkbox    Needs power    exact=${True}    within=${can}
        Role Count Should Reach    button    Laptop    0    within=${can}    exact=${True}
        Click Role Element    button    /^Remove Water, Drinking/    within=${loc}
    ELSE
        Should Not Be True    ${is_mock}    The mock's catalog has no Water, Drinking.
        Press Escape
    END
    Add Showers    ${loc}
    Click Node    [data-testid="ut-next-check"]
    Node Should Be Shown    [data-testid="ut-checklist"]
    # Local sends it too (the test's teardown takes it back and deletes it).
    IF    $TARGET != 'local'    Live Stops Here    Send (POST /utilities-support-requests)
    # Saved with the request: the request page lists the laptop under the tent.
    Click Node    [data-testid="ut-send"]
    Node Should Contain    [data-testid="ut-request-page"]    ${tent_name}
    Node Should Contain    [data-testid="ut-request-page"]    Laptop

Check Saved Draft Continues
    Open Ask Form    1440    900
    ${loc}=    Go To What They Need
    Fill Role Element    textbox    /Comments on this location/    Behind the motor pool    within=${loc}
    Click Role Element    button    Save draft    exact=${True}
    Node Text Should Be Shown    ${NONE}    Draft saved. Only your unit can see it until you send it.    exact=${True}
    # Utilities requests, then Ask for utilities support again, in the same tab (no reload).
    Click Node    [data-testid="ut-new-back"]
    Click Role Element    link    Ask for utilities support
    ${resume}=    Wait For Role Element    radio    /^Continue my draft U/    timeout=30
    Element Checked Should Be    ${resume}    ${True}    timeout=30s
    ${again}=    Go To What They Need
    ${note}=    Wait For Role Element    textbox    /Comments on this location/    within=${again}
    Field Value Should Be    ${note}    Behind the motor pool

Check Cleared Phone Needs Fix
    Open Ask Form    1440    900
    Go To What They Need
    Click Node    [data-testid="ut-next-check"]
    Node Should Contain    [data-testid="wizard-step"]    Step 3 of 3
    ${steps}=    Wait For Role Element    navigation    Steps    exact=${True}
    Click Role Element    button    /When and where/    within=${steps}
    ${contact}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="ut-contact-line"]    timeout=3s
    IF    ${contact}
        Click Role Element    button    Change    exact=${True}    within=[data-testid="ut-contact-line"]
    END
    ${phone}=    Labelled Control    body    Phone
    # Emptied by keys, as a person does (Selenium's clear sends React no change).
    Fill Field    ${phone}    ${EMPTY}
    Click Role Element    button    /Check and send/    within=${steps}
    ${check}=    Wait For Role Element    region    Check and send    exact=${True}
    ${line}=    Item With Text    ${check}    [role="listitem"], li    Contact phone
    Verify Role Element Visible    button    Fix    exact=${True}    within=${line}
    Node Should Be Disabled Now    [data-testid="ut-send"]    ${check}
    Utilities Writes Should Not Have Been Tried

Node Should Be Disabled Now
    [Arguments]    ${target}    ${within}=${NONE}
    ${el}=    Node Element    ${target}    ${within}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Disabled    ${el}

# ==============================================================================
# utilities-tour
# ==============================================================================
Tour Card Should Fit
    [Arguments]    ${width}    ${height}
    ${box}=    Element Box    [data-slot=tour-card]
    Should Be True    ${box}[x] >= 0 and ${box}[right] <= ${width} + 1 and ${box}[bottom] <= ${height} + 1
    ...    The tour card is off the screen: ${box}
    Page Overflow Should Be At Most    0

Check Utilities Tour
    [Arguments]    ${which}    ${width}    ${height}
    IF    $which == 'chief'
        ${tour}=    Set Variable    utilities-chief
        ${seeds}=    Ut Persona Seeds    chief
        ${extra}=    Set Variable    ${UT_CHIEF}
        ${stops}=    Evaluate    [('sign-in', "You're signed in", r'/protected/utilities$'), ('ut-home', 'Utilities: what needs you first', r'/protected/utilities$'), ('ut-requests', 'Requests for support', r'/protected/utilities/requests$'), ('ut-plan', 'Plan an operation', r'/protected/utilities/board$'), ('ut-who', 'Who can run this?', r'/protected/utilities/operations$'), ('ut-lock', 'Lock the plan', r'/protected/utilities/operations$'), ('ut-dispatch', 'The dispatch board', r'/protected/utilities/operations$'), ('ut-reports', 'Reports', r'/protected/reports/utilities-licences$')]
    ELSE
        ${tour}=    Set Variable    utilities-site
        ${seeds}=    Ut Persona Seeds    marine    site_lead=${True}
        ${extra}=    Set Variable    ${NONE}
        ${stops}=    Evaluate    [('sign-in', "You're signed in", r'/protected/utilities$'), ('ut-my-site', 'My site', r'/protected/utilities$'), ('ut-log-today', 'Log today', r'/protected/utilities$'), ('ut-bring-in', 'Bring in', r'/protected/utilities$'), ('ut-my-licences', 'Your licenses', r'/protected/utilities$'), ('help', 'Help is always here', None)]
    END
    Open Ut Page    protected/utilities    ${width}    ${height}    extra_roles=${extra}    seeds=${seeds}
    ...    tour_offered=${False}
    ${offer}=    Node Element    [data-slot=ut-tour-offer]    timeout=30s
    Element Text Should Contain Now    ${offer}    New to Utilities?
    Click Role Element    button    Take the tour    exact=${True}    within=${offer}
    Element Should Be Gone Within    ${offer}
    ${count}=    Get Length    ${stops}
    FOR    ${index}    ${stop}    IN ENUMERATE    @{stops}
        ${dialog}=    Wait For Role Element    dialog    ${stop}[1]    exact=${True}
        Attribute Should Become    css:[data-slot=tour-card]    data-tour-step    ${stop}[0]
        ${n}=    Evaluate    ${index} + 1
        Element Text Should Become    ${dialog}    ${n} of ${count}
        IF    $stop[2] is not None    Location Should Match    ${stop}[2]
        # Every stop rings its control (or the page's own fallback) at every size.
        Node Should Be Shown    [data-slot=tour-ring]
        Tour Card Should Fit    ${width}    ${height}
        # Feedback #488: on the operations page the card covered what it talks about; it can be made small and back.
        IF    $stop[0] == 'ut-who'
            Click Role Element    button    Make the tour small    exact=${True}    within=${dialog}
            Attribute Should Become    css:[data-slot=tour-card]    data-small    ${EMPTY}
            ${small}=    Element Box    [data-slot=tour-card]
            Should Be True    ${small}[height] < 90    The small tour card is ${small}[height] px high.
            Node Should Be Shown    [data-slot=tour-ring]
            Click Role Element    button    Show the step    exact=${True}    within=[data-slot=tour-card]
            Wait Until Keyword Succeeds    10s    250ms    Tour Card Should Not Be Small
            Verify Role Element Visible    button    Next    exact=${True}    within=${dialog}
        END
        ${button}=    Set Variable If    ${n} < ${count}    Next    Finish
        Click Role Element    button    ${button}    exact=${True}    within=${dialog}
    END
    Css Count Should Be    [data-slot=tour-card]    0
    ${saved}=    Execute Javascript    return localStorage.getItem('gladm.firstHourTour.mock.user');
    ${state}=    Evaluate    json.loads($saved or '{}')    modules=json
    Should Be Equal    ${state}[status]    finished
    Should Be Equal    ${state}[tour]    ${tour}
    # Offered once: not again on the next visit. The account menu starts it again.
    Go Ut Page    protected/utilities
    Verify Role Element Visible    heading    Utilities    exact=${True}    level=1    timeout=30
    Css Count Should Be    [data-slot=ut-tour-offer]    0
    Click Role Element    button    /^Account menu/    within=[role="banner"], header
    Click Role Element    menuitem    Take the Utilities tour    exact=${True}
    Attribute Should Become    css:[data-slot=tour-card]    data-tour-step    sign-in
    Press Escape
    Css Count Should Be    [data-slot=tour-card]    0

Tour Card Should Not Be Small
    ${small}=    Execute Javascript    return document.querySelector('[data-slot=tour-card]').hasAttribute('data-small');
    Should Not Be True    ${small}

# ==============================================================================
# watchlog-general-user
# ==============================================================================
Open Watch Log As General User
    [Arguments]    ${path}    ${width}=1440    ${height}=900
    Open Ut Page    ${path}    ${width}    ${height}    roles=${WATCH_GU_ROLES}    as_role_login=${True}

Check General User Reads The Watch Log
    [Arguments]    ${width}    ${height}
    Open Watch Log As General User    protected/today    ${width}    ${height}
    IF    int(${width}) >= 1024
        # TCPT's rail: Watch & Safety › Watch log › Log.
        Open Desktop Rail Flyout    Watch
        Expand All Flyout Groups
        Click Role Element    link    Log    exact=${True}    within=[data-slot="nav-flyout"]
    ELSE
        Go Ut Page    protected/watchlog/view
    END
    Location Should Match    /protected/watchlog/view
    Verify Role Element Visible    heading    24-hour watch log    exact=${True}    level=1    timeout=30
    Node Text Should Be Shown    ${NONE}    /You can read every entry\\. You can change only the entries you logged/
    # Someone else's entry: read, no Edit, no Delete, no tick box.
    ${theirs}=    Wait For Role Element    article    PM service scheduled
    Role Count Should Reach    button    /^Edit/    0    within=${theirs}
    Role Count Should Reach    button    /^Delete/    0
    Role Count Should Reach    checkbox    /^Select/    0
    Ut Checks    light    ${NONE}

Check General User Summary And Search
    Open Watch Log As General User    protected/watchlog/summary
    Verify Role Element Visible    heading    Watch log summary    exact=${True}    level=1    timeout=30
    Node Text Should Be Shown    ${NONE}    /to add entries and change the ones you logged\\./
    Go In App    protected/watchlog/search
    Verify Role Element Visible    heading    Search the watch log    exact=${True}    level=1    timeout=30

Check General User Changes Own Entry
    # Log one first (the mock signs it as the mock user, Sgt Hale).
    Open Watch Log As General User    protected/watchlog/create
    ${form}=    Wait For Role Element    form    Add to the log    exact=${True}    timeout=30
    Fill Role Element    textbox    /Subject/    Gate 2 open (WP-80)    within=${form}
    Click Role Element    button    Add to the log    exact=${True}    within=${form}
    Location Should Match    /protected/watchlog/view
    ${mine}=    Wait For Role Element    article    Gate 2 open (WP-80)
    Verify Role Element Visible    button    Edit Gate 2 open (WP-80)    exact=${True}    within=${mine}
    ${theirs}=    Wait For Role Element    article    PM service scheduled
    Role Count Should Reach    button    /^Edit/    0    within=${theirs}
    # Feedback #1325: Edit opens with nothing to save until something changes.
    Click Role Element    button    Edit Gate 2 open (WP-80)    exact=${True}    within=${mine}
    ${edit}=    Wait For Role Element    form    Save    exact=${True}
    ${none}=    Wait For Role Element    button    No changes to save    exact=${True}    within=${edit}
    Element Should Be Disabled    ${none}
    Fill Role Element    textbox    /What happened/    Opened at 0700.    within=${edit}
    Click Role Element    button    Save    exact=${True}    within=${edit}
    Node Text Should Be Shown    ${NONE}    Entry saved.    exact=${True}
    # Show › Entries you logged: only theirs, in the address so it can be bookmarked.
    ${show}=    Wait For Role Element    radiogroup    Show    exact=${True}
    Click Role Element    radio    Entries you logged    exact=${True}    within=${show}
    Location Should Match    show=mine
    ${list}=    Wait For Role Element    list    Entries you logged    exact=${True}
    Verify Role Element Visible    article    Gate 2 open (WP-80)    within=${list}
    Role Count Should Reach    article    PM service scheduled    0    within=${list}
    Ut Checks    light    ${NONE}
    Click Role Element    radio    Everyone's entries    exact=${True}    within=${show}
    Verify Role Element Visible    list    Watch log entries    exact=${True}

# ==============================================================================
# watchlog-occurred-at
# ==============================================================================
Watch Log Checks
    Ut Checks    light    ${NONE}

Add Late Entry
    [Arguments]    ${subject}
    Go In App    protected/watchlog/create
    ${form}=    Wait For Role Element    form    Add to the log    exact=${True}    timeout=30
    Verify Role Element Visible    group    /When it happened \\(Zulu\\)/    within=${form}
    ${now}=    Wait For Role Element    button    Now    exact=${True}    within=${form}
    Attribute Should Become    ${now}    aria-pressed    true
    Watch Log Checks
    Click Role Element    button    1 hour ago    exact=${True}    within=${form}
    ${hour}=    Wait For Role Element    button    1 hour ago    exact=${True}    within=${form}
    Attribute Should Become    ${hour}    aria-pressed    true
    Fill Role Element    textbox    /Subject/    ${subject}    within=${form}
    Click Role Element    button    Add to the log    exact=${True}    within=${form}
    Location Should Match    /protected/watchlog/view$

Open Watch Log Page
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${touch}=${NONE}
    Open Ut Page    ${path}    ${width}    ${height}    touch=${touch}    reduced_motion=${True}    what=the watch log

Check Late Watch Log Entry
    Open Watch Log Page    protected/today
    Add Late Entry    Gate 3 closed (late entry)
    ${card}=    Wait For Role Element    article    Gate 3 closed (late entry)    exact=${True}
    Node Text Should Be Shown    ${card}    /^\\d{2} [A-Z][a-z]{2} \\d{4} \\d{4}Z/
    Node Text Should Be Shown    ${card}    /^logged \\d{2} [A-Z][a-z]{2} \\d{4} \\d{4}Z/
    # In the order things happened: after the entry from 30 minutes ago, before the one from 1½ hours ago.
    ${list}=    Wait For Role Element    list    Watch log entries    exact=${True}
    ${subjects}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('h1,h2,h3,h4,h5,h6,[role="heading"]')].map((h) => h.textContent.trim());
    ...    ARGUMENTS    ${list}
    ${late}=    Evaluate    $subjects.index('Gate 3 closed (late entry)')
    ${after}=    Evaluate    $subjects.index('Convoy M-1001 SP')
    ${before}=    Evaluate    $subjects.index('Deadline report: LVSR X90203')
    Should Be True    ${after} < ${late} < ${before}    The late entry is out of order: ${subjects}
    Watch Log Checks

Author After Time
    [Documentation]    The text of the line holding the card's first time (time's parent).
    [Arguments]    ${card}
    ${text}=    Execute Javascript    const t = arguments[0].querySelector('time'); return t ? t.parentElement.textContent : '';
    ...    ARGUMENTS    ${card}
    RETURN    ${text}

Check Watch Log Entry Author
    [Arguments]    ${width}    ${height}
    Open Watch Log Page    protected/today    ${width}    ${height}
    # Feedback #12: the server fills the author from the signed-in user (mock: Sgt Hale), never from the form.
    Add Late Entry    Fuel truck arrived
    ${card}=    Wait For Role Element    article    Fuel truck arrived    exact=${True}
    ${line}=    Author After Time    ${card}
    Should Match Regexp    ${line}    \\d{4}Z.*· .*Sgt Hale
    Node Text Should Be Shown    ${card}    Sgt Hale    exact=${True}
    ${title}=    Execute Javascript
    ...    const el = [...arguments[0].querySelectorAll('*')].find((e) => e.children.length === 0 && e.textContent.trim() === 'Sgt Hale');
    ...    return el ? el.getAttribute('title') : null;
    ...    ARGUMENTS    ${card}
    Should Be Equal    ${title}    User name: mock.user
    # Entries by someone with no person record show the user name.
    ${theirs}=    Wait For Role Element    article    PM service scheduled
    ${their_line}=    Author After Time    ${theirs}
    Should Contain    ${their_line}    okafor.j
    Watch Log Checks
    IF    int(${width}) >= 768
        ${sizes}=    Evaluate    [(1440, 900), (768, 1024)]
    ELSE
        ${sizes}=    Evaluate    [(390, 844), (844, 390)]
    END
    FOR    ${size}    IN    @{sizes}
        Set Viewport Size    ${size}[0]    ${size}[1]
        Node Text Should Be Shown    ${card}    Sgt Hale    exact=${True}
        Page Overflow Should Be At Most    0
    END
    # Editing it says who logged it and, after the save, who last changed it.
    Click Role Element    button    Edit Fuel truck arrived    exact=${True}    within=${card}
    ${sheet}=    Wait For Role Element    dialog
    Node Text Should Be Shown    ${sheet}    /^Logged .* by Sgt Hale\\.$/
    Fill Role Element    textbox    /Subject/    Fuel truck arrived, 5000 gal    within=${sheet}
    Click Role Element    button    Save    exact=${True}    within=${sheet}
    ${edited}=    Wait For Role Element    article    Fuel truck arrived, 5000 gal    exact=${True}
    Node Text Should Be Shown    ${edited}    /^changed .* by Sgt Hale$/

Check Future Watch Log Time Refused
    Open Watch Log Page    protected/watchlog/create
    ${form}=    Wait For Role Element    form    Add to the log    exact=${True}    timeout=30
    ${when}=    Wait For Role Element    group    /When it happened \\(Zulu\\)/    within=${form}
    ${tomorrow}=    Evaluate
    ...    (lambda d: f"{d.day} {d.strftime('%b')} {d.year}")(datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(days=1))
    ...    modules=datetime
    Fill Role Element    textbox    /date$/    ${tomorrow}    within=${when}
    ${time}=    Fill Ut Field    textbox    /time, 24-hour/    2359    within=${when}
    Press Keys    ${time}    TAB
    Fill Role Element    textbox    /Subject/    Typo    within=${form}
    # The form refuses it before it is sent (the backstop stops a watch log POST on live, and the end check fails it).
    Click Role Element    button    Add to the log    exact=${True}    within=${form}
    Node Text Should Be Shown    ${form}    /That's in the future/
    Location Should Match    /protected/watchlog/create
    Utilities Writes Should Not Have Been Tried

Check Watch Log Time Fits Phone Landscape
    Open Watch Log Page    protected/watchlog/create    844    390    touch=${True}
    ${form}=    Wait For Role Element    form    Add to the log    exact=${True}    timeout=30
    Verify Role Element Visible    button    2 hours ago    exact=${True}    within=${form}
    Page Overflow Should Be At Most    0
    # A quick pick only sets the field (nothing is sent).
    Click Role Element    button    1 hour ago    exact=${True}    within=${form}
    ${hour}=    Wait For Role Element    button    1 hour ago    exact=${True}    within=${form}
    Attribute Should Become    ${hour}    aria-pressed    true
    Utilities Writes Should Not Have Been Tried

# ==============================================================================
# workflow-override-*
# ==============================================================================
Open Override Page
    [Arguments]    ${query}=${EMPTY}
    Open Ut Page    ${OVERRIDE}${query}    1440    900    touch=${False}    extra_roles=${UT_SSP}
    ...    what=Override Workflow Status

Override Row
    [Arguments]    ${pattern}    ${from}
    ${row}=    Wait For Role Element    row    /${pattern}/    timeout=30
    Verify Role Element Visible    cell    ${from}    exact=${True}    within=${row}
    RETURN    ${row}

Pick Override Status
    [Arguments]    ${row}    ${status}
    Click Node Text    ${row}    None    exact=${True}
    Click Role Element    option    ${status}    exact=${True}
    Click Role Element    button    Apply Changes    exact=${True}

Check Mishap Override With Reason
    # Report 4 of the safety mock (MH260904-0004) is a Draft in the user's own unit.
    Open Override Page    ?workflowType=MISHAP&filter=MH260904
    ${row}=    Override Row    MH260904-0004    Draft
    Pick Override Status    ${row}    Closed
    ${dialog}=    Wait For Role Element    dialog
    Node Text Should Be Shown    ${dialog}    /selected mishap reports/
    ${confirm}=    Wait For Role Element    button    Override status    exact=${True}    within=${dialog}
    Element Should Be Disabled    ${confirm}
    Fill Role Element    textbox    ${NONE}    Closed on paper after the board    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Enabled    ${confirm}
    Click Element    ${confirm}
    Element Should Be Gone Within    ${dialog}
    Verify Role Element Visible    cell    Closed    exact=${True}    within=${row}
    Page Overflow Should Be At Most    0
    # The report's page shows the reason as its Status note (same mock state: an in-app link, no reload).
    Go In App    protected/safety/mishaps/4
    Node Text Should Be Shown    ${NONE}    Status override: Closed on paper after the board    timeout=30s

Check Override Quick Look
    [Arguments]    ${type}    ${object_type}
    Open Override Page    ?workflowType=${type}
    ${shown}=    Role Shown Within    button    /^Quick look at /    timeout=30
    IF    not ${shown}
        Utilities Writes Should Not Have Been Tried
        Skip Live If    ${True}    The live override page lists no ${type} row.
    END
    ${look}=    Wait For Role Element    button    /^Quick look at /
    Attribute Should Become    ${look}    data-object-type    ${object_type}
    ${label}=    Get Element Attribute    ${look}    aria-label
    ${number}=    Evaluate    $label.replace('Quick look at ', '')
    Should Match Regexp    ${number}    \\S
    IF    $type == 'TMR'
        Click Element    ${look}
    ELSE
        # Keyboard: the button is reachable and Enter opens the peek.
        Focus Element By Script    ${look}
        Press Keys    ${NONE}    ENTER
    END
    ${peek}=    Wait For Role Element    dialog    ${number}    exact=${True}
    Verify Role Element Visible    button    Open    exact=${True}    within=${peek}
    IF    $type != 'TMR'
        Node Text Should Be Shown    ${peek}    Loads    exact=${True}
    END
    Press Escape
    Element Should Be Gone Within    ${peek}
    IF    $type != 'TMR'    Element Should Be Focused    ${look}
    Utilities Writes Should Not Have Been Tried

Check Override Type List
    Open Override Page
    Click Role Element    combobox    Type *    exact=${True}    timeout=30
    Verify Role Element Visible    option    USR    exact=${True}
    Role Count Should Reach    option    Personnel    0
    Role Count Should Reach    option    Equipment    0
    Press Escape
    Utilities Writes Should Not Have Been Tried

Check USR Override With Reason
    Open Override Page    ?workflowType=USR
    ${row}=    Override Row    U260920-0001    Draft
    # Override Status reads None until a new status is picked; a click opens the list.
    Pick Override Status    ${row}    Completed
    ${dialog}=    Wait For Role Element    dialog
    Fill Role Element    textbox    ${NONE}    Exercise over; request stuck in Draft    within=${dialog}
    Click Role Element    button    Override status    exact=${True}    within=${dialog}
    Verify Role Element Visible    cell    Completed    exact=${True}    within=${row}
    Page Overflow Should Be At Most    0
