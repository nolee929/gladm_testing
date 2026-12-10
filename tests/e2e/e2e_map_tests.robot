*** Settings ***
Documentation     WP-04 Map (E2E Test Port Tracker, tag wp-04). Ported from gladm/ui/e2e:
...               - area-edit, battlespace-list-sort, battlespace-managers, location-field, map-direct, map-group-list,
...                 map-home, map-icons, map-icons-review, map-icons-sheet, map-measure-1134, map-motion, map-open-trips,
...                 map-panels, map-past-positions, map-people, map-place-symbols, map-plan, map-route-from-here-1331,
...                 map-sea-depth, map-sources, map-utilities, map-zoom-count, overlay-header-clear, pick-on-map-grid,
...                 place-picker-open
...               One test per Playwright test per size. Live mode is read-only: maps, cards, menus, forms and dialogs
...               are opened, walked and closed with Cancel or Keep it; nothing is saved. Every live map test blocks the
...               map's writes (positions, supply points, threat and stay-out areas, and the map-layer choice the
...               Operations map saves to the user's settings) as a backstop, and every live form test blocks the
...               form's create call. Fixture values are checked in mock mode only; on live, records are found through
...               the Operations map's own data (GET /operations/map) and a test skips when the account has none.
...               Specs that move, add or change things on the map, plan moves, need mock-only seeds (gladm.mock.*:
...               the vehicle lot, the marker review assets, sea depth archives, stacked-symbol flag) or sign in as
...               other roles through the mock's role seed run in mock mode only (tag mock_only).
...               Not ported: the journey and review pictures (JOURNEY_SHOTS, *_SHOTS screenshots); the steps that only
...               took a picture are left out of the tests that keep their checks.
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Test Teardown     Run Keywords    Delete Created Records As Their Maker    AND    Close E2E Browser
Test Tags         e2e    e2e_map    wp-04

*** Variables ***
${TRACK_MAPS}            window.__gladmMaps = [];
# Live backstops (non-GET only): the Operations map's writes, the saved map-layer choice, threat and stay-out areas.
${MAP_WRITES}            /operations/|/user/\\d+/settings|/routing/threat-areas|/route-networks/
# The location-field forms' saves (POST /transportation-requests is a create; .../search is a read and is not matched).
${FORM_WRITES}           /transportation-requests(\\?|$)|/logstat(\\?|/update|$)|/units/\\d+/unitsettings|/mishaps(\\?|$)|/battlespaces/route-segments|/watch-?logs?(\\?|/|$)|/utilities/requests|/usr
${PHONE_W}               390
${PHONE_H}               664

# area-edit: the mock's seeded threat area across the coast road (threat/testing/handlers.ts).
${COAST_NAME}            Coast road ambush site
${COAST_LON}             -117.29
${COAST_LAT}             32.965

${MSC_MANAGER}           ["GENERALUSER","MSCG4MANAGER"]
${MEF_MANAGER}           ["GENERALUSER","MEFG4MANAGER"]
${UNIT_SUPERVISOR}       ["GENERALUSER","UNITSUPERVISOR"]
${LOCATION_EXTRA_ROLES}  ["MISHAPMANAGER(SNCO&CO)","MSCG4MANAGER"]
${SYSTEM_SUPPORT}        ["SystemSupportPersonnel"]
${DENIED_H1}             /is not available to you|can't open this page/

${LOT_LON}               -117.37027
${LOT_LAT}               33.31788
${LOT_BBOX}              33.305,-117.38,33.325,-117.36
${VEHICLE_LOT_SEED}      localStorage.setItem('gladm.mock.vehicleLot', '1'); window.__gladmMaps = [];
${GROUP_LIST_SEED}       localStorage.setItem('gladm.mock.vehicleLot', '1'); localStorage.setItem('gladm.mock.features', JSON.stringify({enableStackedSymbolPicker: true})); window.__gladmMaps = [];
${MARKER_REVIEW_SEED}    localStorage.setItem('gladm.mock.markerReview', '1'); window.__gladmMaps = [];
${SEA_DEPTH_SEED}        localStorage.setItem('gladm.mock.seaDepth', '1'); window.__gladmMaps = [];
${DEPTH_REMEMBERED}      localStorage.setItem('gladm.map.seaDepth.mock.user', 'on'); localStorage.setItem('gladm.map.seaDepth', 'on');
${DEPTH_CREDIT}          Sea depth: GEBCO 2026 Grid, not for navigation
${SUBIC}                 14.62,120.05,14.88,120.35
${REVIEW_BBOX}           33.05,-117.66,33.38,-117.3

# map-home: /operations/map held back 8 s in the page, and every records fit counted (GladmMap's home fit uses fitBounds).
${HOLD_MS}               8000
${SLOW_RECORDS_JS}       window.__fits = 0; window.__opsIn = false;
...                      const made = []; made.push = function (...ms) { for (const m of ms) { const fit = m.fitBounds.bind(m);
...                      m.fitBounds = (...a) => { window.__fits++; return fit(...a); }; Array.prototype.push.call(made, m); }
...                      return made.length; }; window.__gladmMaps = made;
...                      const fetchIt = window.fetch.bind(window);
...                      window.fetch = async (input, init) => { const url = typeof input === 'string' ? input : input instanceof URL ? input.href : input.url;
...                      if (new URL(url, location.href).pathname.endsWith('/operations/map')) { await new Promise((r) => setTimeout(r, 8000));
...                      const response = await fetchIt(input, init); window.__opsIn = true; return response; } return fetchIt(input, init); };

# map-place-symbols
${PLACE_ID}              990001
${PLACE_NAME}            Munn Field, MCAS Camp Pendleton
${PLACE_LON}             -117.3533
${PLACE_LAT}             33.302
${PLACE_SIDC}            130320000012080300000000000840

${ROLES_REASON}          Signs in as other roles through the mock's role seed (gladm.mock.roles); the live account's roles are its own.
${ROLES_LOCAL_REASON}    Signs in as other roles (the mock's role seed; local: that role's demo login); the live account's roles are its own.
${MAP_DIRECT_REASON}     Moves vehicles and adds and changes supply points on the map (server-side writes).
${VEHICLE_LOT_REASON}    Needs the mock's dense vehicle lot (gladm.mock.vehicleLot), which the live site does not have.
${MARKER_REVIEW_REASON}  Needs the mock's review-only marker assets (gladm.mock.markerReview).
${SHEET_REASON}          Builds the marker sheet from the app's own badge source modules, served only by the mock's Vite dev server.
${PLAN_REASON}           Plans the open TMRs and accepts the plan, which creates missions (server-side writes).
${SEA_DEPTH_REASON}      Needs the mock's sea depth archives (gladm.mock.seaDepth) and its move plan 9101.
${MAP_SOURCES_REASON}    Opens Admin › System › Map sources as System Support through the mock's role seed, and tests the mock's sources.
${OPEN_TRIP_REASON}      Needs the mock's truck 501 with an older open trip (mission 29, Master Log 8990).

*** Test Cases ***
# ==============================================================================
# area-edit.spec.ts (sizes set on desktop Chromium; the map click is at desktop size, in mock mode)
# ==============================================================================
Area Cards For A Threat And A Stay-Out Area With Remove Asked First At 1440
    [Documentation]    Mock: the coast-road threat area opened by a click inside it on the map, removed with a reason and
    ...                brought back with Undo. Live: the first threat area listed, opened from the list; Remove is
    ...                asked, the reason typed, and Keep it pressed (nothing is removed).
    [Tags]    spec:area-edit
    Check Area Cards    1440    900    ${True}

Area Cards For A Threat And A Stay-Out Area With Remove Asked First At 768
    [Tags]    spec:area-edit
    Check Area Cards    768    1024    ${False}

Area Cards For A Threat And A Stay-Out Area With Remove Asked First At 390
    [Tags]    spec:area-edit
    Check Area Cards    390    844    ${False}

Area Cards For A Threat And A Stay-Out Area With Remove Asked First At 844
    [Documentation]    A phone on its side (844x390).
    [Tags]    spec:area-edit
    Check Area Cards    844    390    ${False}

From And To Picked Runs The Trip By Itself With Add Threat Area There Before At 1440
    [Documentation]    Live: skips when the live place search does not offer Del Mar Beach and Port of San Diego.
    [Tags]    spec:area-edit
    Check Trip Runs By Itself

# ==============================================================================
# battlespace-list-sort.spec.ts
# ==============================================================================
The Battlespace List Sorts By The Commanding Unit Both Ways At 1440
    [Documentation]    #275.
    [Tags]    spec:battlespace-list-sort    mock_only
    Require Mock Mode    ${ROLES_REASON} Checks the mock's three battlespaces in order.
    Check Battlespace List Sorts By Commanding Unit

# ==============================================================================
# battlespace-managers.spec.ts
# ==============================================================================
An MSC G-4 Manager Opens Add Battlespace And Add Route Segment At 1440
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Manager Opens Both Add Pages    ${MSC_MANAGER}    1440    900

An MSC G-4 Manager Opens Add Battlespace And Add Route Segment At 768
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Manager Opens Both Add Pages    ${MSC_MANAGER}    768    1024

An MSC G-4 Manager Opens Add Battlespace And Add Route Segment At 390
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Manager Opens Both Add Pages    ${MSC_MANAGER}    390    844

A MEF G-4 Manager Opens Add Battlespace And Add Route Segment At 1440
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Manager Opens Both Add Pages    ${MEF_MANAGER}    1440    900

A MEF G-4 Manager Opens Add Battlespace And Add Route Segment At 768
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Manager Opens Both Add Pages    ${MEF_MANAGER}    768    1024

A MEF G-4 Manager Opens Add Battlespace And Add Route Segment At 390
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Manager Opens Both Add Pages    ${MEF_MANAGER}    390    844

An MSC G-4 Manager Finds Add A Battlespace In Search And Can Open The List At 1440
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Manager Finds Add A Battlespace In Search    1440    900

An MSC G-4 Manager Finds Add A Battlespace In Search And Can Open The List At 768
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Manager Finds Add A Battlespace In Search    768    1024

An MSC G-4 Manager Finds Add A Battlespace In Search And Can Open The List At 390
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Manager Finds Add A Battlespace In Search    390    844

A Unit Supervisor Is Not Offered Add A Battlespace In Search At 1440
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Supervisor Not Offered Add A Battlespace    1440    900

A Unit Supervisor Is Not Offered Add A Battlespace In Search At 768
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Supervisor Not Offered Add A Battlespace    768    1024

A Unit Supervisor Is Not Offered Add A Battlespace In Search At 390
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Supervisor Not Offered Add A Battlespace    390    844

A Unit Supervisor Gets Access Denied On Both Add Pages At 1440
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Supervisor Denied Both Add Pages    1440    900

A Unit Supervisor Gets Access Denied On Both Add Pages At 768
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Supervisor Denied Both Add Pages    768    1024

A Unit Supervisor Gets Access Denied On Both Add Pages At 390
    [Tags]    spec:battlespace-managers
    Require Mock Or Local    ${ROLES_LOCAL_REASON}
    Check Supervisor Denied Both Add Pages    390    844

# ==============================================================================
# location-field.spec.ts (mock: the mishap manager and MSC G-4 manager added through gladm.mock.extraRoles, as the
# spec does; live: the account's own roles, skipping a form it may not open)
# ==============================================================================
Unit Settings Has The Cross-Hair Beside The Grid And The Map Opens On The Unit At 1440
    [Documentation]    #524 #611. Live: nothing is saved (the grid box is cleared, never saved).
    [Tags]    spec:location-field
    Check Unit Settings Cross-Hair And Map Start

LOGSTAT A Typed Grid Moves A Location That Was The Old Grid At 1440
    [Documentation]    #582. Live: the new LOGSTAT form is filled, never saved.
    [Tags]    spec:location-field
    Check LOGSTAT Grid Moves The Location

MEDEVAC The Pick-Up Site Has The Map At 1440
    [Documentation]    #543.
    [Tags]    spec:location-field
    Check MEDEVAC Pick-Up Site Map

MEDEVAC A Click On The Unit Marker Picks The Unit's Own Grid At 1440
    [Documentation]    #1323. Live: the unit's own marker; skips when the unit has no location of its own. Not saved.
    [Tags]    spec:location-field
    Check MEDEVAC Unit Marker Pick

Mishap The Grid And The Cross-Hair Share One Row At 1440
    [Documentation]    #530. The spec adds the mishap manager role only so the form opens; live runs with the account's
    ...                own roles and skips when it may not open the form. Question: live with a skip, not mock_only — OK?
    [Tags]    spec:location-field    needs-review
    Check Mishap Grid Row

Route Segment Has One Way To The Map Beside The Box At 1440
    [Documentation]    #558. As the mishap test: live with the account's own roles, skipping when it may not add route
    ...                segments. Question: live with a skip, not mock_only — OK?
    [Tags]    spec:location-field    needs-review
    Check Route Segment Map Way

USR A Place Typed In Not Picked Needs Its Grid At 1440
    [Documentation]    #490. Live: the new utilities support request is filled, never saved.
    [Tags]    spec:location-field
    Check USR Typed Place Needs Grid

TMR The Delivery Map Shows The Pickup And Opens On It At 1440
    [Documentation]    #524. Mock: draft TMR 6013. Live: a new TMR walked to Where and when (nothing is saved).
    [Tags]    spec:location-field
    Check TMR Delivery Map Opens On The Pickup

TMR The Place And Its Grid Stay Together Both Ways At 1440
    [Documentation]    #1014. A new TMR (nothing is saved). Live: skips when the place search offers no Camp Horno.
    [Tags]    spec:location-field
    Check TMR Place And Grid Stay Together

TMR The Pickup Map Opens Centered On The Pickup Grid At 1440
    [Documentation]    #1013. Mock: draft TMR 6013. Live: a new TMR walked to Where and when (nothing is saved).
    [Tags]    spec:location-field
    Check TMR Pickup Map Centered

# ==============================================================================
# map-direct.spec.ts (the gesture follows the device: right-click and drag with a mouse; press and hold on the
# touch phone, here Chromium with touch at the iPhone 14 viewport)
# ==============================================================================
Operations Map Right-Click Moves A Vehicle Here Then Undo Restores The Earlier Source At 1440
    [Tags]    spec:map-direct    mock_only
    Require Mock Mode    ${MAP_DIRECT_REASON}
    Check Right-Click Move A Vehicle Here And Undo

Operations Map Move On The Map By Dragging The Marker At 1440
    [Tags]    spec:map-direct    mock_only
    Require Mock Mode    ${MAP_DIRECT_REASON}
    Check Drag The Move Marker

Operations Map On A Phone Press And Hold Moves A Vehicle Here At 390
    [Tags]    spec:map-direct    mock_only
    Require Mock Mode    ${MAP_DIRECT_REASON}
    Check Press And Hold Move A Vehicle Here

Operations Map Adds Supplies Here And Changes A Quantity At 1440
    [Tags]    spec:map-direct    mock_only
    Require Mock Mode    ${MAP_DIRECT_REASON}
    Check Add Supplies Here    1440    900    ${False}

Operations Map Adds Supplies Here And Changes A Quantity At 390
    [Tags]    spec:map-direct    mock_only
    Require Mock Mode    ${MAP_DIRECT_REASON}
    Check Add Supplies Here    ${PHONE_W}    ${PHONE_H}    ${True}

A Supply Point Says What It Is And How Much Each Item Holds At 1440
    [Tags]    spec:map-direct    mock_only
    Require Mock Mode    ${MAP_DIRECT_REASON}
    Check Supply Point Levels    1440    900    ${False}

A Supply Point Says What It Is And How Much Each Item Holds At 390
    [Tags]    spec:map-direct    mock_only
    Require Mock Mode    ${MAP_DIRECT_REASON}
    Check Supply Point Levels    ${PHONE_W}    ${PHONE_H}    ${True}

# ==============================================================================
# map-group-list.spec.ts
# ==============================================================================
A Cluster Badge Lists Its Records With Find And Zoom In Instead At 1440
    [Documentation]    #905, with the stacked-symbols list on (site flag enableStackedSymbolPicker, mock seed).
    [Tags]    spec:map-group-list    mock_only
    Require Mock Mode    ${VEHICLE_LOT_REASON} Also turns on the stacked-symbols list through the mock's feature seed.
    Check Cluster Badge Lists Its Records

# ==============================================================================
# map-home.spec.ts (one browser, two sizes)
# ==============================================================================
With Slow Records The Map Opens On The Unit Not The World Then Fits At 1440
    [Documentation]    Mock: the unit (1st DSB) is at Camp Pendleton. Live: the map opens at a town-to-region zoom on the
    ...                live unit's location (not checked against a place).
    [Tags]    spec:map-home
    Check Map Opens On The Unit Then Fits    1440    900

With Slow Records The Map Opens On The Unit Not The World Then Fits At 390
    [Tags]    spec:map-home
    Check Map Opens On The Unit Then Fits    390    844

A Map Moved Before The Records Come Stays Where The User Put It At 1440
    [Tags]    spec:map-home
    Check Moved Map Stays Put    1440    900

A Map Moved Before The Records Come Stays Where The User Put It At 390
    [Tags]    spec:map-home
    Check Moved Map Stays Put    390    844

# ==============================================================================
# map-icons.spec.ts (the Symbols choice and the Show filter are kept in this browser only)
# ==============================================================================
On The Map Key With Pictures At 1440
    [Tags]    spec:map-icons
    Check Map Key Symbols    1440    900    Pictures

On The Map Key With Military Symbols At 1440
    [Tags]    spec:map-icons
    Check Map Key Symbols    1440    900    Military symbols (2525)

On The Map Key With Pictures At 768
    [Tags]    spec:map-icons
    Check Map Key Symbols    768    1024    Pictures

On The Map Key With Military Symbols At 768
    [Tags]    spec:map-icons
    Check Map Key Symbols    768    1024    Military symbols (2525)

On The Map Key With Pictures At 390
    [Tags]    spec:map-icons
    Check Map Key Symbols    390    844    Pictures

On The Map Key With Military Symbols At 390
    [Tags]    spec:map-icons
    Check Map Key Symbols    390    844    Military symbols (2525)

# ==============================================================================
# map-icons-review.spec.ts (the design review views; their pictures are not kept, their checks are: no sideways
# scroll in each view, and the desktop key's marker states and axe). Question: keep these, or drop the spec as
# screenshot-only?
# ==============================================================================
Map Markers In Review Views Light At 1440
    [Tags]    spec:map-icons-review    mock_only    needs-review
    Require Mock Mode    ${MARKER_REVIEW_REASON}
    Check Marker Review Views    1440    900    light

Map Markers In Review Views Light At 768
    [Tags]    spec:map-icons-review    mock_only    needs-review
    Require Mock Mode    ${MARKER_REVIEW_REASON}
    Check Marker Review Views    768    1024    light

Map Markers In Review Views Light At 390
    [Tags]    spec:map-icons-review    mock_only    needs-review
    Require Mock Mode    ${MARKER_REVIEW_REASON}
    Check Marker Review Views    390    844    light

Map Markers In Review Views Dark At 1440
    [Tags]    spec:map-icons-review    mock_only    needs-review
    Require Mock Mode    ${MARKER_REVIEW_REASON}
    Check Marker Review Views    1440    900    dark

Map Markers In Review Views Dark At 768
    [Tags]    spec:map-icons-review    mock_only    needs-review
    Require Mock Mode    ${MARKER_REVIEW_REASON}
    Check Marker Review Views    768    1024    dark

Map Markers In Review Views Dark At 390
    [Tags]    spec:map-icons-review    mock_only    needs-review
    Require Mock Mode    ${MARKER_REVIEW_REASON}
    Check Marker Review Views    390    844    dark

# ==============================================================================
# map-icons-sheet.spec.ts
# ==============================================================================
Map Marker Contact Sheet Renders Every Marker At 1500
    [Documentation]    The spec compares the sheet to a PNG baseline (toHaveScreenshot). Robot has no baseline compare
    ...                here, so this builds the same sheet from the app's own badge source (assetBadges, assetIcons) at
    ...                device pixel ratio 2 and checks it structurally: every image loaded and not blank, the image and
    ...                cell counts and the names match the source's icon list. The satellite texture and the embedded
    ...                Inter font (there for pixel stability) are left out. Question: pixel compare dropped; structural
    ...                check instead — OK?
    [Tags]    spec:map-icons-sheet    mock_only    needs-review
    Require Mock Mode    ${SHEET_REASON}
    Check Marker Contact Sheet

# ==============================================================================
# map-measure-1134.spec.ts (sizes set on desktop Chromium: the mouse clicks the points)
# ==============================================================================
Measuring On The Map Gives Legs Total Bearing Units Rhumb Line Enter Undo Clear And Copy At 1440
    [Documentation]    #1134. Copy is checked by what the page hands the clipboard.
    [Tags]    spec:map-measure-1134
    Check Measuring On The Map    1440    900    640    360    760    330    800    470

Measuring On The Map Gives Legs Total Bearing Units Rhumb Line Enter Undo Clear And Copy At 390
    [Tags]    spec:map-measure-1134
    Check Measuring On The Map    390    844    80    580    200    550    250    650

Here Measure From Here Starts The Ruler At That Point At 1440
    [Tags]    spec:map-measure-1134
    Check Measure From Here

# ==============================================================================
# map-motion.spec.ts
# ==============================================================================
Moving Now Counts Frames Lists And Opens A Mover At 1440
    [Documentation]    Live: skips the last step (a mover's card) when nothing is moving on the live map.
    [Tags]    spec:map-motion
    Check Moving Now    1440    900    ${False}

Moving Now With Reduced Motion Counts Frames Lists And Opens A Mover At 1440
    [Tags]    spec:map-motion
    Check Moving Now    1440    900    ${True}

Moving Now Counts Frames Lists And Opens A Mover At 768
    [Tags]    spec:map-motion
    Check Moving Now    768    1024    ${False}

Moving Now With Reduced Motion Counts Frames Lists And Opens A Mover At 768
    [Tags]    spec:map-motion
    Check Moving Now    768    1024    ${True}

Moving Now Counts Frames Lists And Opens A Mover At 390
    [Tags]    spec:map-motion
    Check Moving Now    390    844    ${False}

Moving Now With Reduced Motion Counts Frames Lists And Opens A Mover At 390
    [Tags]    spec:map-motion
    Check Moving Now    390    844    ${True}

# ==============================================================================
# map-open-trips.spec.ts
# ==============================================================================
A Truck With An Older Open Trip Says So On Its Card At 1440
    [Documentation]    Live: the first truck the live Operations map data lists with an older open trip; skips when none.
    [Tags]    spec:map-open-trips
    Check Truck Card Says Also Open

What's Happening Asks To Close The Older Open Trip With A Master Log Link At 1440
    [Documentation]    Live: skips when What's happening has no open-trips item.
    [Tags]    spec:map-open-trips
    Check Happening Open Trips Item

# ==============================================================================
# map-panels.spec.ts
# ==============================================================================
Operations Map Panels Both Open On A Wide Screen With Hide In View And Map Only At 1440
    [Tags]    spec:map-panels
    Check Map Panels Wide    1440    900    ${False}

Operations Map Panels On A Phone Keep One Panel With No Map Only At 390
    [Documentation]    The spec's mobile WebKit run (iPhone 14 viewport), here Chromium with touch.
    [Tags]    spec:map-panels
    Check Map Panels Wide    ${PHONE_W}    ${PHONE_H}    ${True}

Operations Map Panels One At A Time With Hide In View And No Map Only At 1280
    [Tags]    spec:map-panels
    Check Map Panels One At A Time    1280    800

Operations Map Panels One At A Time With Hide In View And No Map Only At 768
    [Tags]    spec:map-panels
    Check Map Panels One At A Time    768    1024

Operations Map Panels One At A Time With Hide In View And No Map Only At 390
    [Tags]    spec:map-panels
    Check Map Panels One At A Time    390    844

# ==============================================================================
# map-past-positions.spec.ts (sizes set on the desktop project)
# ==============================================================================
Past Positions On The Time Slider At 1440
    [Documentation]    #1047.
    [Tags]    spec:map-past-positions
    Check Past Positions On The Time Slider    1440    900

Past Positions On The Time Slider At 768
    [Tags]    spec:map-past-positions
    Check Past Positions On The Time Slider    768    1024

Past Positions On The Time Slider At 390
    [Tags]    spec:map-past-positions
    Check Past Positions On The Time Slider    390    844

# ==============================================================================
# map-people.spec.ts
# ==============================================================================
A Marine's Card Then Set Their Position By Hand At 1440
    [Documentation]    Mock: LCpl Ortiz's card, and a position set by hand and saved. Live: the first person the live map
    ...                data lists (skips when the account may not see people); Set position is filled and cancelled.
    [Tags]    spec:map-people
    Check Person Card And Set Position

# ==============================================================================
# map-place-symbols.spec.ts (desktop Chromium; the airfield is added to the page's own copy of the map data)
# ==============================================================================
A Named Airfield Renders Its Military Symbol Also When Selected And A Dot In Pictures At 1440
    [Documentation]    The made-up place (Munn Field, id 990001) is added to the /operations/map answers in the page only,
    ...                in both modes; nothing is sent to the server. Question: is a made-up place in the page's copy of the
    ...                live data acceptable on live?
    [Tags]    spec:map-place-symbols    needs-review
    Check Place Military Symbol

# ==============================================================================
# map-plan.spec.ts
# ==============================================================================
Operations Map Plans The Open TMRs From The List Then Accepts The Plan At 1440
    [Tags]    spec:map-plan    mock_only
    Require Mock Mode    ${PLAN_REASON}
    Check Plan Moves From The Map    1440    900    ${False}

Operations Map Plans The Open TMRs From The List Then Accepts The Plan At 390
    [Documentation]    The spec's mobile WebKit run (iPhone 14 viewport), here Chromium with touch.
    [Tags]    spec:map-plan    mock_only
    Require Mock Mode    ${PLAN_REASON}
    Check Plan Moves From The Map    ${PHONE_W}    ${PHONE_H}    ${True}

# ==============================================================================
# map-route-from-here-1331.spec.ts
# ==============================================================================
Route From Here On A Place Card Puts The Place In A Not Map At 1440
    [Documentation]    #1331. Mock: place 5 with fixed map tiles. Live: the first place the live map data lists.
    [Tags]    spec:map-route-from-here-1331
    Check Route From Here Puts The Place In A

# ==============================================================================
# map-sea-depth.spec.ts
# ==============================================================================
Operations Map Layers Sea Depth At 1440
    [Tags]    spec:map-sea-depth    mock_only
    Require Mock Mode    ${SEA_DEPTH_REASON}
    Check Sea Depth Layer    1440    900

Operations Map Layers Sea Depth At 768
    [Tags]    spec:map-sea-depth    mock_only
    Require Mock Mode    ${SEA_DEPTH_REASON}
    Check Sea Depth Layer    768    1024

Operations Map Layers Sea Depth At 390
    [Tags]    spec:map-sea-depth    mock_only
    Require Mock Mode    ${SEA_DEPTH_REASON}
    Check Sea Depth Layer    390    844

Operations Map Layers Sea Depth At 844
    [Tags]    spec:map-sea-depth    mock_only
    Require Mock Mode    ${SEA_DEPTH_REASON}
    Check Sea Depth Layer    844    390

A Site Without Depth Data Shows No Sea Depth And Asks For No Archive At 1440
    [Documentation]    Live: skips when the live site serves sea depth (the row is there). The other map (the mock's move
    ...                plan 9101) is checked in mock mode only. The MGRS grid switched on is not saved on live.
    [Tags]    spec:map-sea-depth
    Check Site Without Depth Data    1440    900    ${False}

A Site Without Depth Data Shows No Sea Depth And Asks For No Archive At 390
    [Documentation]    The spec's mobile WebKit run (iPhone 14 viewport), here Chromium with touch.
    [Tags]    spec:map-sea-depth
    Check Site Without Depth Data    ${PHONE_W}    ${PHONE_H}    ${True}

Another Map Has Its Own Sea Depth Button At 1440
    [Tags]    spec:map-sea-depth    mock_only
    Require Mock Mode    ${SEA_DEPTH_REASON}
    Check Plan Map Sea Depth Button    1440    900

Another Map Has Its Own Sea Depth Button At 768
    [Tags]    spec:map-sea-depth    mock_only
    Require Mock Mode    ${SEA_DEPTH_REASON}
    Check Plan Map Sea Depth Button    768    1024

Another Map Has Its Own Sea Depth Button At 390
    [Tags]    spec:map-sea-depth    mock_only
    Require Mock Mode    ${SEA_DEPTH_REASON}
    Check Plan Map Sea Depth Button    390    844

Another Map Has Its Own Sea Depth Button At 844
    [Tags]    spec:map-sea-depth    mock_only
    Require Mock Mode    ${SEA_DEPTH_REASON}
    Check Plan Map Sea Depth Button    844    390

# ==============================================================================
# map-sources.spec.ts (sizes set on desktop Chromium)
# ==============================================================================
Map Sources List Templates And Test Connection At 1440
    [Tags]    spec:map-sources    mock_only
    Require Mock Mode    ${MAP_SOURCES_REASON}
    Check Map Sources    1440    900

Map Sources List Templates And Test Connection At 768
    [Tags]    spec:map-sources    mock_only
    Require Mock Mode    ${MAP_SOURCES_REASON}
    Check Map Sources    768    1024

Map Sources List Templates And Test Connection At 390
    [Tags]    spec:map-sources    mock_only
    Require Mock Mode    ${MAP_SOURCES_REASON}
    Check Map Sources    390    844

# ==============================================================================
# map-utilities.spec.ts (sizes set on the desktop project)
# ==============================================================================
Operations Map Utilities Layer A Site's Card And A Request's Card At 1440
    [Documentation]    UT-34. Mock: Site Rain and UVS-PRAC-0001. Live: the first utilities site and request the live map
    ...                data lists; skips when there is no site.
    [Tags]    spec:map-utilities
    Check Utilities Cards    1440    900

Operations Map Utilities Layer A Site's Card And A Request's Card At 768
    [Tags]    spec:map-utilities
    Check Utilities Cards    768    1024

Operations Map Utilities Layer A Site's Card And A Request's Card At 390
    [Tags]    spec:map-utilities
    Check Utilities Cards    390    844

Operations Map Utilities Layer A Site's Card And A Request's Card At 844
    [Tags]    spec:map-utilities
    Check Utilities Cards    844    390

The Utilities Layer Is In The Layers Panel With Its Legend In Words At 1440
    [Documentation]    Live: the layer is switched off and on again; the saved layer choice is blocked (not saved).
    [Tags]    spec:map-utilities
    Check Utilities Layer Row

# ==============================================================================
# map-zoom-count.spec.ts
# ==============================================================================
Map Zoom 8 To 18 Shows Every Truck In The Lot At 1440
    [Tags]    spec:map-zoom-count    mock_only
    Require Mock Mode    ${VEHICLE_LOT_REASON}
    Check Every Truck Shows At Every Zoom    1440    900

Map Zoom 8 To 18 Shows Every Truck In The Lot At 390
    [Tags]    spec:map-zoom-count    mock_only
    Require Mock Mode    ${VEHICLE_LOT_REASON}
    Check Every Truck Shows At Every Zoom    390    844

# ==============================================================================
# overlay-header-clear.spec.ts (Save this view is opened and closed with Escape; nothing is saved)
# ==============================================================================
Dialog And Side Panel Text Wraps Before The Top-Right Buttons Light At 1440
    [Tags]    spec:overlay-header-clear
    Check Overlay Headers Clear    1440    900    light

Dialog And Side Panel Text Wraps Before The Top-Right Buttons Light At 768
    [Tags]    spec:overlay-header-clear
    Check Overlay Headers Clear    768    1024    light

Dialog And Side Panel Text Wraps Before The Top-Right Buttons Light At 390
    [Tags]    spec:overlay-header-clear
    Check Overlay Headers Clear    390    844    light

Dialog And Side Panel Text Wraps Before The Top-Right Buttons Dark At 1440
    [Tags]    spec:overlay-header-clear
    Check Overlay Headers Clear    1440    900    dark

Dialog And Side Panel Text Wraps Before The Top-Right Buttons Dark At 768
    [Tags]    spec:overlay-header-clear
    Check Overlay Headers Clear    768    1024    dark

Dialog And Side Panel Text Wraps Before The Top-Right Buttons Dark At 390
    [Tags]    spec:overlay-header-clear
    Check Overlay Headers Clear    390    844    dark

# ==============================================================================
# pick-on-map-grid.spec.ts
# ==============================================================================
The Cross-Hair Sits On The Coordinate Line And Opens The Pick Window At 1440
    [Documentation]    #384 #392. Mock: draft TMR 6013. Live: a new TMR walked to Where and when (nothing is saved).
    [Tags]    spec:pick-on-map-grid
    Check Cross-Hair Opens The Pick Window

# ==============================================================================
# place-picker-open.spec.ts
# ==============================================================================
The Pickup Box Lists Earlier Places Before Typing At 1440
    [Documentation]    #336. Mock: draft TMR 6013 (its earlier places come from the mock's TMRs). Live: a new TMR walked
    ...                to Where and when; skips when the box offers nothing before typing. Nothing is saved.
    [Tags]    spec:place-picker-open
    Check Pickup Box Lists Earlier Places

*** Keywords ***
# ==============================================================================
# Shared by this suite
# ==============================================================================
Open Map At Size
    [Documentation]    Opens the browser at a size; on live blocks the map's writes; adds an optional init script (mock
    ...                seeds, window.__gladmMaps) and goes to ${path}. Live: skips when the account may not open it.
    [Arguments]    ${width}    ${height}    ${path}=protected/map    ${touch}=${NONE}    ${init_js}=${NONE}
    ...    ${theme}=${NONE}    ${runtime_monitors}=${False}    ${fixed_map_tiles}=${False}    ${reduced_motion}=${NONE}
    ...    ${what}=the Operations map
    Open Sized    ${NONE}    ${width}    ${height}    touch=${touch}    theme=${theme}    runtime_monitors=${runtime_monitors}
    ...    fixed_map_tiles=${fixed_map_tiles}
    Live Should Not Write    ${MAP_WRITES}
    IF    $reduced_motion is not None    Set Reduced Motion    ${reduced_motion}
    IF    $init_js is not None    Add CDP Init Script    ${init_js}
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${what}

Map Should Be Drawn
    [Arguments]    ${timeout}=30s
    Wait Until Element Is Visible    css:canvas.maplibregl-canvas    timeout=${timeout}

Side Scroll Should Be At Most One Pixel
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 1    The page scrolls sideways by ${over}px.

Live Ops Map Data
    [Documentation]    Live: the Operations map's own data (GET /operations/map, a read) for the live account's unit.
    ${r}=    Api Call    GET    /operations/map?subUnits=true
    Skip If    ${r}[status] != 200    The live Operations map data could not be read (HTTP ${r}[status]).
    RETURN    ${r}[body]

Map Zoom
    ${zoom}=    Execute Javascript    const m = (window.__gladmMaps || []).slice(-1)[0]; return m ? m.getZoom() : null;
    RETURN    ${zoom}

Jump Map To
    [Arguments]    ${lon}    ${lat}    ${zoom}
    Execute Javascript
    ...    const m = (window.__gladmMaps || []).slice(-1)[0];
    ...    if (m) { m.resize(); m.jumpTo({center: [Number(arguments[0]), Number(arguments[1])], zoom: Number(arguments[2])}); }
    ...    ARGUMENTS    ${lon}    ${lat}    ${zoom}

Screen Point Of
    [Documentation]    Where [lon, lat] is on screen on the newest map (window.__gladmMaps); fails while it is off the map.
    [Arguments]    ${lon}    ${lat}
    ${at}=    Execute Javascript
    ...    const maps = window.__gladmMaps || []; const map = maps[maps.length - 1];
    ...    if (!map) return null;
    ...    const r = map.getCanvas().getBoundingClientRect(); const p = map.project([Number(arguments[0]), Number(arguments[1])]);
    ...    const at = {x: r.left + p.x, y: r.top + p.y};
    ...    return document.elementFromPoint(at.x, at.y) === map.getCanvas() ? at : null;
    ...    ARGUMENTS    ${lon}    ${lat}
    Should Not Be Equal    ${at}    ${None}    [${lon}, ${lat}] is not on the map on screen yet.
    RETURN    ${at}

Run Long Async Script
    [Documentation]    Execute Async Javascript with a longer script timeout (the map's own waits take seconds).
    [Arguments]    ${timeout}    @{code}
    ${old}=    Set Selenium Timeout    ${timeout}
    TRY
        ${result}=    Execute Async Javascript    @{code}
    FINALLY
        Set Selenium Timeout    ${old}
    END
    RETURN    ${result}

Mouse Right Click At Point
    [Documentation]    A right-click at a viewport point (Chrome then sends the contextmenu event).
    [Arguments]    ${x}    ${y}
    ${x}=    Convert To Number    ${x}
    ${y}=    Convert To Number    ${y}
    ${move}=    Create Dictionary    type=mouseMoved    x=${x}    y=${y}
    ${down}=    Create Dictionary    type=mousePressed    x=${x}    y=${y}    button=right    buttons=${2}    clickCount=${1}
    ${up}=    Create Dictionary    type=mouseReleased    x=${x}    y=${y}    button=right    buttons=${0}    clickCount=${1}
    Execute CDP Command    Input.dispatchMouseEvent    ${move}
    Execute CDP Command    Input.dispatchMouseEvent    ${down}
    Execute CDP Command    Input.dispatchMouseEvent    ${up}

Can Draw Maps
    ${ok}=    Execute Javascript
    ...    const c = document.createElement('canvas'); return Boolean(c.getContext('webgl2') || c.getContext('webgl'));
    RETURN    ${ok}

Text Content Should Match
    [Documentation]    The first element for ${css} has whitespace-normalized textContent matching ${pattern} (as toContainText).
    [Arguments]    ${css}    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Text Content Matches    ${css}    ${pattern}

Text Content Matches
    [Arguments]    ${css}    ${pattern}
    ${text}=    Text Content Of    ${css}
    Should Match Regexp    ${text}    ${pattern}

Text Content Of
    [Arguments]    ${css}
    ${text}=    Execute Javascript
    ...    const el = document.querySelector(arguments[0]); return el ? el.textContent.replace(/\\s+/g, ' ').trim() : null;
    ...    ARGUMENTS    ${css}
    Should Not Be Equal    ${text}    ${None}    Nothing matches ${css}.
    RETURN    ${text}

Is Checked
    [Arguments]    ${element}
    ${on}=    Execute Javascript
    ...    const el = arguments[0]; return el.checked === true || el.getAttribute('aria-checked') === 'true';
    ...    ARGUMENTS    ${element}
    RETURN    ${on}

Boxes Should Be Apart
    [Arguments]    ${a}    ${b}    ${what}
    ${apart}=    Evaluate
    ...    $a['right'] <= $b['x'] or $b['right'] <= $a['x'] or $a['bottom'] <= $b['y'] or $b['bottom'] <= $a['y']
    Should Be True    ${apart}    ${what} overlap.

# ==============================================================================
# area-edit
# ==============================================================================
Check Area Cards
    [Arguments]    ${width}    ${height}    ${map_click}
    ${is_mock}=    Is Mock Mode
    Open Map At Size    ${width}    ${height}    protected/route-planner?tab=threats    touch=${False}    init_js=${TRACK_MAPS}
    ...    what=the route planner
    IF    ${is_mock}
        ${name}=    Set Variable    ${COAST_NAME}
        ${open}=    Wait For Role Element    button    ${COAST_NAME}: show on the map    exact=${True}    timeout=60
    ELSE
        ${any}=    Run Keyword And Return Status    Wait For Role Element    button    /: show on the map$/    timeout=60
        Skip If    not ${any}    The live account has no threat area listed on the route planner's Threats tab.
        ${label}=    Get Role Element Attribute    button    /: show on the map$/    aria-label
        ${name}=    Evaluate    $label[:-len(': show on the map')]
        ${open}=    Wait For Role Element    button    ${label}    exact=${True}
    END
    # The map: a click inside the area opens its card (desktop, mock: the seeded area's place is known).
    ${opened}=    Set Variable    ${False}
    IF    ${map_click} and ${is_mock}
        Map Should Be Drawn
        ${at}=    Wait Until Keyword Succeeds    30s    500ms    Screen Point Of    ${COAST_LON}    ${COAST_LAT}
        Mouse Click At Point    ${at}[x]    ${at}[y]
        ${opened}=    Set Variable    ${True}
    END
    # The keyboard way: the name in the list.
    IF    not ${opened}    Click Element    ${open}
    ${card}=    Wait For Role Element    region    ${name}    exact=${True}    timeout=20
    Wait Until Element Contains    ${card}    Threat area
    IF    ${is_mock}
        Scope Text Should Match    ${card}    Counts until \\d{1,2} \\w{3} \\d{4}Z
        Verify Role Element Visible    button    Move or reshape    within=${card}
    END
    Element Should Be In Viewport    ${card}    The threat area's card    full=${False}
    Page Should Not Scroll Sideways
    Run Accessibility Audit    include_selector=[data-slot="area-card"]

    # Remove: a reason first. Mock: removed, and Undo brings it back. Live: Keep it (nothing is removed).
    ${removable}=    Count Role Elements    button    Remove ${name}    exact=${True}    within=${card}
    IF    not ${is_mock} and ${removable} == 0
        Log    The live account may not change this threat area (no Remove), so the remove dialog is not checked.    WARN
    ELSE
        Click Role Element    button    Remove ${name}    exact=${True}    within=${card}
        ${dialog}=    Wait For Role Element    alertdialog    Remove ${name}?    exact=${True}
        ${confirm}=    Wait For Role Element    button    Remove    exact=${True}    within=${dialog}
        Element Should Be Disabled    ${confirm}
        Fill Role Element    textbox    /Why remove it/    Cleared by EOD    within=${dialog}
        Run Accessibility Audit    include_selector=[role="alertdialog"]
        IF    ${is_mock}
            Click Element    ${confirm}
            Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    button    ${name}: show on the map    0    body
            Click Role Element    button    Undo
            Verify Role Element Visible    button    ${name}: show on the map    exact=${True}    timeout=15
        ELSE
            Element Should Be Enabled    ${confirm}
            Click Role Element    button    Keep it    exact=${True}    within=${dialog}
            Verify Role Element Hidden    alertdialog
            Verify Role Element Visible    button    ${name}: show on the map    exact=${True}
        END
    END

    # Plan network: a stay-out area's card, from its row in the list.
    Goto E2E App    protected/route-planner?tab=network
    ${has}=    Run Keyword And Return Status    Wait Until Page Contains Element    css:[data-slot="stay-out-open"]    timeout=60s
    IF    not ${is_mock} and not ${has}
        Log    The live account's Plan network lists no stay-out area, so its card is not checked.    WARN
        RETURN
    END
    Should Be True    ${has}    Plan network lists no stay-out area.
    ${area}=    Get WebElement    css:[data-slot="stay-out-open"]
    Scroll Element Into View    ${area}
    Click Element    ${area}
    Wait Until Element Is Visible    css:[data-slot="area-card"]    timeout=15s
    ${stay_out}=    Get WebElement    css:[data-slot="area-card"]
    Wait Until Element Contains    ${stay_out}    Stay-out area
    Wait Until Element Contains    ${stay_out}    Blocks${SPACE}
    Element Should Be In Viewport    ${stay_out}    The stay-out area's card    full=${False}
    Page Should Not Scroll Sideways
    Run Accessibility Audit    include_selector=[data-slot="area-card"]
    Click Role Element    button    Close    exact=${True}    within=${stay_out}
    Css Count Should Be    [data-slot="area-card"]    0

Check Trip Runs By Itself
    ${is_mock}=    Is Mock Mode
    Open Map At Size    1440    900    protected/route-planner    what=the route planner
    ${add}=    Run Keyword And Return Status    Verify Role Element Visible    button    Add threat area    timeout=30
    Skip If    not ${is_mock} and not ${add}    The live account is not offered Add threat area on the route planner.
    Should Be True    ${add}    Add threat area is not there before any route.
    FOR    ${label}    ${typed}    ${option}    IN    From    del m    /Del Mar Beach/    To    port of    /Port of San Diego/
        Fill Role Element    combobox    ${label}    ${typed}    exact=${True}
        ${found}=    Run Keyword And Return Status    Verify Role Element Visible    option    ${option}    timeout=20
        Skip If    not ${is_mock} and not ${found}    The live place search offers no ${option} for "${typed}".
        Click Role Element    option    ${option}
    END
    # No Run pressed.
    ${answered}=    Run Keyword And Return Status    Verify Role Element Visible    radiogroup    /Route choice/    timeout=60
    Skip If    not ${is_mock} and not ${answered}    The live route planner gave the picked trip no route choice.
    Should Be True    ${answered}    The trip did not run by itself once From and To were picked (no Route choice).
    Verify Role Element Visible    button    Add threat area

# ==============================================================================
# battlespace-list-sort, battlespace-managers (mock only)
# ==============================================================================
Battlespace Units
    ${units}=    Execute Javascript
    ...    const t = document.querySelector('table');
    ...    if (!t) return [];
    ...    return [...t.querySelectorAll('td, [role=cell]')].map((c) => c.textContent.trim()).filter((s) => /MLG|Dental/.test(s));
    RETURN    ${units}

Battlespace Units Should Be
    [Arguments]    @{expected}
    ${units}=    Battlespace Units
    Lists Should Be Equal    ${units}    ${expected}

Click Commanding Unit Header
    ${label}=    Execute Javascript
    ...    const th = [...document.querySelectorAll('table th, table [role=columnheader]')].find((h) => /Commanding Unit/.test(h.textContent));
    ...    if (!th) return null;
    ...    const all = [th, ...th.querySelectorAll('*')].filter((e) => e.textContent.trim() === 'Commanding Unit');
    ...    return all[all.length - 1];
    Should Not Be Equal    ${label}    ${None}    The table has no Commanding Unit column header.
    Click Element    ${label}

Check Battlespace List Sorts By Commanding Unit
    Open Sized    protected/admin/battlespaces    1440    900    roles=${MSC_MANAGER}
    # The server's default order: by name (AO Bear, AO Lion, AO Tiger).
    Wait Until Keyword Succeeds    15s    250ms    Battlespace Units Should Be    3d MLG    1st Dental Bn    1st MLG
    Click Commanding Unit Header
    Wait Until Keyword Succeeds    15s    250ms    Battlespace Units Should Be    1st Dental Bn    1st MLG    3d MLG
    Click Commanding Unit Header
    Wait Until Keyword Succeeds    15s    250ms    Battlespace Units Should Be    3d MLG    1st MLG    1st Dental Bn

Exact Text Should Be Shown
    [Documentation]    The first element whose whole text is ${text} is visible (as getByText(text, {exact: true}).first()).
    [Arguments]    ${text}
    Wait Until Element Is Visible
    ...    xpath:(//*[normalize-space(.)='${text}' and not(*[normalize-space(.)='${text}'])])[1]    timeout=15s

Denied Heading Count Should Be Zero
    Wait Until Page Contains Element    css:main h1    timeout=15s
    ${n}=    Count Role Elements    heading    ${DENIED_H1}    level=1    within=main
    Should Be Equal As Integers    ${n}    0    The page says it is not available.

Check Manager Opens Both Add Pages
    [Arguments]    ${roles}    ${width}    ${height}
    Open Sized    protected/admin/battlespaces/create    ${width}    ${height}    roles=${roles}    as_role_login=${True}
    Exact Text Should Be Shown    Add battlespace
    Denied Heading Count Should Be Zero
    Goto E2E App    protected/admin/routesegments/create
    Exact Text Should Be Shown    Add route segment
    Denied Heading Count Should Be Zero
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 0    The page scrolls sideways by ${over}px.

Check Manager Finds Add A Battlespace In Search
    [Arguments]    ${width}    ${height}
    Open Sized    ${LANDING_PATH}    ${width}    ${height}    roles=${MSC_MANAGER}    as_role_login=${True}
    Open Command Palette With Button
    Fill Role Element    combobox    ${NONE}    battlespace    within=[role="dialog"]
    Click Role Element    option    /Add a battlespace/
    Wait For Url Pattern    /protected/admin/battlespaces/create$
    Exact Text Should Be Shown    Add battlespace
    # The list Add returns to after a save opens for them too.
    Goto E2E App    protected/admin/battlespaces
    Denied Heading Count Should Be Zero

Check Supervisor Not Offered Add A Battlespace
    [Arguments]    ${width}    ${height}
    Open Sized    ${LANDING_PATH}    ${width}    ${height}    roles=${UNIT_SUPERVISOR}    as_role_login=${True}
    Open Command Palette With Button
    Fill Role Element    combobox    ${NONE}    add a battlespace    within=[role="dialog"]
    # Give the palette its search before counting (toHaveCount(0) passes as soon as none is shown).
    Sleep    1s
    Role Count Should Be    option    /Add a battlespace/    0    body

Check Supervisor Denied Both Add Pages
    [Arguments]    ${width}    ${height}
    Open Sized    ${NONE}    ${width}    ${height}    roles=${UNIT_SUPERVISOR}    as_role_login=${True}
    FOR    ${path}    IN    protected/admin/battlespaces/create    protected/admin/routesegments/create
        Goto E2E App    ${path}
        Verify Role Element Visible    heading    ${DENIED_H1}    level=1    within=main
        ${add}=    Execute Javascript
        ...    return [...document.querySelectorAll('body *')].some((el) => el.getClientRects().length > 0 && /^Add (Battlespace|Route Segment)$/.test((el.innerText || '').trim()));
        Should Not Be True    ${add}    ${path} shows its Add heading to a unit supervisor.
    END

# ==============================================================================
# location-field, pick-on-map-grid, place-picker-open
# ==============================================================================
Open Location Form
    [Documentation]    Mock: with the mishap manager and MSC G-4 manager added (as the spec). Live: the account's own
    ...                roles, the form's save blocked as a backstop; skips when the account may not open it.
    [Arguments]    ${path}    ${what}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    extra_roles=${LOCATION_EXTRA_ROLES}
    ELSE
        Open E2E Desktop Browser
        Live Should Not Write    ${FORM_WRITES}
    END
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${what}

Open New TMR Where Step
    [Documentation]    A new TMR walked to Where and when. The wizard keeps everything in the browser until Save, so
    ...                nothing is written (live: the create call is blocked as a backstop).
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser
    IF    not ${is_mock}    Live Should Not Write    ${FORM_WRITES}
    Goto E2E App    protected/requests/new?type=TMR
    Skip If Live Page Denied    the new TMR form
    Wizard Heading Should Be    What
    Fill Phone If Empty
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Where and when

Open TMR Where Step
    [Documentation]    Mock: fixture draft TMR 6013 at Where and when. Live: a new TMR walked to it (nothing is saved).
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    navigate_to=protected/requests/6013/edit?step=where
        Wizard Heading Should Be    Where and when
    ELSE
        Open New TMR Where Step
    END

Pick Should Be On The Row
    [Documentation]    The cross-hair is on the box's line, to its right.
    [Arguments]    ${box}    ${pick}    ${tolerance}=6
    Wait Until Element Is Visible    ${pick}    timeout=15s
    ${b}=    Element Box    ${box}
    ${p}=    Element Box    ${pick}
    Should Be True    ${p}[x] > ${b}[x] + ${b}[width] - 1    The cross-hair is not to the right of the box.
    ${dy}=    Evaluate    abs($p['y'] + $p['height'] / 2 - ($b['y'] + $b['height'] / 2))
    Should Be True    ${dy} < ${tolerance}    The cross-hair is ${dy}px off the box's line.

Open Large Map
    [Documentation]    Opens the map window from ${pick}; it fills at least 75% of the screen's height (#583).
    [Arguments]    ${pick}
    Click Element    ${pick}
    Wait Until Element Is Visible    css:[data-testid="pick-on-map-dialog"]    timeout=15s
    ${dialog}=    Get WebElement    css:[data-testid="pick-on-map-dialog"]
    Settle Animations
    ${box}=    Element Box    ${dialog}
    ${vp}=    Execute Javascript    return {w: window.innerWidth, h: window.innerHeight};
    Should Be True    ${box}[height] >= ${vp}[h] * 0.75    The map window is ${box}[height]px high on a ${vp}[h]px screen.
    Should Be True    ${box}[width] >= min(${vp}[w], 1400) * 0.9    The map window is ${box}[width]px wide on a ${vp}[w]px screen.
    RETURN    ${dialog}

Close Map Window
    [Arguments]    ${dialog}
    Click Role Element    button    Cancel    exact=${True}    within=${dialog}
    Wait Until Element Is Not Visible    css:[data-testid="pick-on-map-dialog"]    timeout=10s

Readout Should Name
    [Arguments]    ${name}
    ${text}=    Get Text    css:[data-testid="pick-on-map-readout"]
    ${ok}=    Evaluate    $text.startswith('Grid: ') and $text.endswith('(' + $name + ')')
    Should Be True    ${ok}    The readout "${text}" does not name ${name}.

Check Unit Settings Cross-Hair And Map Start
    ${is_mock}=    Is Mock Mode
    Open Location Form    protected/records/unit/settings    Unit settings
    ${box}=    Wait For Role Element    textbox    Grid coordinate
    ${pick}=    Wait For Role Element    button    Pick the unit's location on the map
    Pick Should Be On The Row    ${box}    ${pick}
    ${grid}=    Field Value    ${box}
    ${dialog}=    Open Large Map    ${pick}
    ${draws}=    Can Draw Maps
    # The box holds the unit's grid, so the map opens there (live: when the unit has a grid in the box).
    IF    ${draws} and ($is_mock or $grid.strip())
        Wait Until Element Contains    ${dialog}    Opened on the grid in the box.
    END
    IF    ${is_mock}
        Verify Element Contains Text    [data-testid="pick-on-map-readout"]    Now: 11S MS 64900 82300
    ELSE IF    $grid.strip()
        Verify Element Contains Text    [data-testid="pick-on-map-readout"]    Now:${SPACE}
    END
    Close Map Window    ${dialog}
    # An empty box: the map opens on the unit's saved location (#611). The box is never saved.
    Fill Role Element    textbox    Grid coordinate    ${EMPTY}
    ${again}=    Open Large Map    ${pick}
    IF    ${draws} and ${is_mock}
        Wait Until Element Contains    ${again}    Opened on 1st Distribution Support Battalion's location.
    END
    Close Map Window    ${again}

Check LOGSTAT Grid Moves The Location
    Open Location Form    protected/logstat/new    the new LOGSTAT form
    Fill Role Element    combobox    Location    11SMS6490082300
    Fill Role Element    textbox    /^Grid/    11SMS6490082300
    # Typed over the selected grid, as a person retypes it (clearing it first empties Location: local feedback #10).
    ${grid_box}=    Wait For Role Element    textbox    /^Grid/
    Press Keys    ${grid_box}    CTRL+a    11SMS6600083000
    ${location}=    Wait For Role Element    combobox    Location
    Field Value Should Be    ${location}    11SMS6600083000
    ${grid}=    Wait For Role Element    textbox    /^Grid/
    ${pick}=    Wait For Role Element    button    Pick the report's location on the map
    Pick Should Be On The Row    ${grid}    ${pick}

Check MEDEVAC Pick-Up Site Map
    Open Location Form    protected/watchlog/create/medevac    the MEDEVAC form
    ${box}=    Wait For Role Element    textbox    /Line 1\\. Pick-up site/
    ${pick}=    Wait For Role Element    button    Pick the pick-up site on the map
    Pick Should Be On The Row    ${box}    ${pick}
    ${dialog}=    Open Large Map    ${pick}
    Close Map Window    ${dialog}

Check MEDEVAC Unit Marker Pick
    ${is_mock}=    Is Mock Mode
    Open Location Form    protected/watchlog/create/medevac    the MEDEVAC form
    ${box}=    Wait For Role Element    textbox    /Line 1\\. Pick-up site/
    ${pick}=    Wait For Role Element    button    Pick the pick-up site on the map
    ${dialog}=    Open Large Map    ${pick}
    ${draws}=    Can Draw Maps
    Skip If    not ${draws}    This browser cannot draw maps.
    IF    ${is_mock}
        Wait Until Element Contains    ${dialog}    Click a marker to use its exact spot.
        ${unit}=    Wait For Role Element    button    /1st Distribution Support Battalion|1st DSB/    within=${dialog}
        Click Element    ${unit}
        Css Text Should Match    [data-testid="pick-on-map-readout"]
        ...    ^Grid: 11S MS 64900 82300 \\((1st Distribution Support Battalion|1st DSB)\\)$
    ELSE
        ${markers}=    Run Keyword And Return Status    Wait Until Element Contains    ${dialog}    Click a marker to use its exact spot.
        ...    timeout=15s
        Skip If    not ${markers}    The live account's unit has no location of its own, so the map shows no unit marker.
        Wait Until Page Contains Element    css:[data-testid="pick-on-map-dialog"] .maplibregl-marker[aria-label]    timeout=15s
        ${unit}=    Get WebElement    css:[data-testid="pick-on-map-dialog"] .maplibregl-marker[aria-label]
        ${name}=    Get Element Attribute    ${unit}    aria-label
        Click Element    ${unit}
        Wait Until Keyword Succeeds    15s    250ms    Readout Should Name    ${name}
    END
    Click Role Element    button    Use this point    exact=${True}    within=${dialog}
    Wait Until Element Is Not Visible    css:[data-testid="pick-on-map-dialog"]    timeout=10s
    IF    ${is_mock}
        Field Value Should Match    ${box}    11S ?MS ?64900 ?82300
    ELSE
        Field Value Should Match    ${box}    \\S
    END

Check Mishap Grid Row
    Open Location Form    protected/safety/mishaps/new    the new mishap form
    ${box}=    Wait For Role Element    textbox    /^Grid/
    ${pick}=    Wait For Role Element    button    Pick where it happened on the map
    Pick Should Be On The Row    ${box}    ${pick}
    Role Count Should Be    button    Pick on map    0    body

Check Route Segment Map Way
    Open Location Form    protected/admin/routesegments/create    Add route segment
    Verify Role Element Visible    button    /^Pick Starting Grid Location on the map/
    Role Count Should Be    button    Pick location from map    0    body
    Role Count Should Be    button    Search locations    0    body

Check USR Typed Place Needs Grid
    Open Location Form    protected/utilities/requests/new    the new utilities support request
    Fill Role Element    combobox    /^Where/    Hill 412 water point
    Press Key Combo    Escape
    # Its name is Grid, not "Grid (optional)": a place typed in, not picked, needs its grid.
    ${grid}=    Wait For Role Element    textbox    /^Grid\\b(?! \\(optional\\))/
    ${pick}=    Wait For Role Element    button    Pick where the support is needed on the map
    Pick Should Be On The Row    ${grid}    ${pick}

Check TMR Delivery Map Opens On The Pickup
    Open TMR Where Step
    Fill Role Element    textbox    /^Pickup.Departure Coordinate/    11SMS6712984232
    Fill Role Element    textbox    /^Delivery.Destination Coordinate/    ${EMPTY}
    ${pick}=    Wait For Role Element    button    /^Pick Delivery.* on the map$/
    ${dialog}=    Open Large Map    ${pick}
    ${draws}=    Can Draw Maps
    IF    ${draws}    Wait Until Element Contains    ${dialog}    Opened on the other place of this trip.
    Close Map Window    ${dialog}

Check TMR Place And Grid Stay Together
    ${is_mock}=    Is Mock Mode
    Open New TMR Where Step
    ${where}=    Get WebElement    css:[data-testid="wizard-step-where"]
    ${location}=    Wait For Role Element    combobox    /^Pickup.Departure Location/    within=${where}
    ${grid}=    Wait For Role Element    textbox    /^Pickup.Departure Coordinate/    within=${where}
    # A grid typed first, then a place picked: the place's grid replaces it.
    Fill Role Element    textbox    /^Pickup.Departure Coordinate/    33.23, -117.41    within=${where}
    Fill Role Element    combobox    /^Pickup.Departure Location/    Horno    within=${where}
    ${found}=    Run Keyword And Return Status    Verify Role Element Visible    option    /Camp Horno/    timeout=20
    Skip If    not ${is_mock} and not ${found}    The live place search offers no Camp Horno.
    Click Role Element    option    /Camp Horno/
    Field Value Should Match    ${location}    Camp Horno
    ${place_grid}=    Field Value    ${grid}
    Should Not Be Equal    ${place_grid}    33.23, -117.41    The picked place did not replace the typed grid.
    Should Not Be Empty    ${place_grid}
    # A different grid under the picked place: the place's name gives way to the grid.
    Fill Role Element    textbox    /^Pickup.Departure Coordinate/    33.23, -117.41    within=${where}
    Field Value Should Be    ${location}    33.23, -117.41
    ${table}=    Wait For Role Element    table    Pickup and delivery    within=${where}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Not Contain    ${table}    Camp Horno

Check TMR Pickup Map Centered
    ${is_mock}=    Is Mock Mode
    Open TMR Where Step
    # About 3 km from the mock unit's own grid (11SMS6490082300), which the map also shows.
    Fill Role Element    textbox    /^Pickup.Departure Coordinate/    11SMS6712984232
    ${pick}=    Wait For Role Element    button    /^Pick Pickup.* on the map$/
    ${dialog}=    Open Large Map    ${pick}
    ${draws}=    Can Draw Maps
    Skip If    not ${draws}    This browser cannot draw maps.
    Wait Until Element Contains    ${dialog}    Opened on the grid in the box.
    ${now}=    Wait For Role Element    button    /Pickup.* now/    within=${dialog}
    IF    ${is_mock}
        Role Count Should Be    button    /1st Distribution Support Battalion|1st DSB/    1    ${dialog}
    END
    # The map has settled (a fit would have moved it after load); the pickup point is in the middle of the canvas.
    Sleep    1s
    ${canvas}=    Execute Javascript    return arguments[0].querySelector('canvas');    ARGUMENTS    ${dialog}
    ${c}=    Element Box    ${canvas}
    ${p}=    Element Box    ${now}
    ${dx}=    Evaluate    abs($p['x'] + $p['width'] / 2 - ($c['x'] + $c['width'] / 2))
    ${dy}=    Evaluate    abs($p['y'] + $p['height'] / 2 - ($c['y'] + $c['height'] / 2))
    Should Be True    ${dx} < 40    The pickup is ${dx}px from the middle of the map across.
    Should Be True    ${dy} < 60    The pickup is ${dy}px from the middle of the map up or down.
    Close Map Window    ${dialog}

Check Cross-Hair Opens The Pick Window
    Open TMR Where Step
    ${grid}=    Wait For Role Element    textbox    /^Pickup.Departure Coordinate/
    ${pick}=    Wait For Role Element    button    Pick Pickup on the map    exact=${True}
    Element Attribute Value Should Be    ${pick}    title    Pick on map
    Pick Should Be On The Row    ${grid}    ${pick}    tolerance=4
    Click Element    ${pick}
    ${dialog}=    Wait For Role Element    dialog    Pick Pickup on the map    exact=${True}
    ${draws}=    Can Draw Maps
    IF    ${draws}
        Wait Until Element Contains    ${dialog}    Click the map where it is.
    ELSE
        Scope Text Should Match    ${dialog}    This browser cannot draw maps
    END
    Click Role Element    button    Cancel    exact=${True}    within=${dialog}
    Verify Role Element Hidden    dialog    Pick Pickup on the map    exact=${True}

Check Pickup Box Lists Earlier Places
    ${is_mock}=    Is Mock Mode
    Open TMR Where Step
    ${pickup}=    Wait For Role Element    combobox    /^Pickup.Departure Location/
    Fill Role Element    combobox    /^Pickup.Departure Location/    ${EMPTY}
    Click Element    ${pickup}
    ${listed}=    Run Keyword And Return Status    Verify Role Element Visible    option    timeout=15
    Skip If    not ${is_mock} and not ${listed}    The live pickup box offers no recent or earlier place before typing.
    Should Be True    ${listed}    The pickup box lists nothing before typing.
    ${used}=    Run Keyword And Return Status    Verify Role Element Visible    option    /Used before/    timeout=5
    IF    ${is_mock}
        Should Be True    ${used}    No option says Used before.
    ELSE IF    not ${used}
        Log    The live pickup box lists recent places but none the unit used before.    WARN
    END
    Field Value Should Be    ${pickup}    ${EMPTY}

    Press Key Combo    Escape
    Verify Role Element Hidden    option
    Press Key Combo    Control+Space
    Verify Role Element Visible    option

    Press Key Combo    Escape
    Verify Role Element Hidden    option
    ${field}=    Execute Javascript    return arguments[0].parentElement;    ARGUMENTS    ${pickup}
    Click Role Element    button    List suggestions    within=${field}
    Verify Role Element Visible    option
    Element Should Be Focused    ${pickup}

    # A pick fills the box.
    ${first}=    Wait For Role Element    option
    ${name}=    Execute Javascript
    ...    const s = arguments[0].querySelector('span'); return (s ? s.textContent : '').trim();
    ...    ARGUMENTS    ${first}
    Click Element    ${first}
    Field Value Should Be    ${pickup}    ${name}

# ==============================================================================
# map-direct (mock only)
# ==============================================================================
Dispatch Map Touch
    [Documentation]    A touch event on the map's canvas container (as Playwright's dispatchEvent), at a viewport point.
    [Arguments]    ${type}    ${x}    ${y}
    Execute Javascript
    ...    const el = document.querySelector('.maplibregl-canvas-container');
    ...    const t = new Touch({identifier: 1, target: el, clientX: Number(arguments[1]), clientY: Number(arguments[2])});
    ...    const on = arguments[0] === 'touchstart' ? [t] : [];
    ...    el.dispatchEvent(new TouchEvent(arguments[0], {touches: on, targetTouches: on, changedTouches: [t], bubbles: true, cancelable: true, composed: true}));
    ...    ARGUMENTS    ${type}    ${x}    ${y}

Right Click Shows Here Menu
    [Arguments]    ${x}    ${y}
    Mouse Right Click At Point    ${x}    ${y}
    Verify Role Element Visible    menu    /^Here: /    timeout=1

Touch Start Shows Hold Ring
    [Arguments]    ${x}    ${y}
    Dispatch Map Touch    touchstart    ${x}    ${y}
    Wait Until Keyword Succeeds    1s    100ms    Css Count Is    [data-slot="ops-hold-ring"]    1

Open Here Menu
    [Documentation]    The Here menu at the middle of the map: right-click with a mouse, press and hold on a touch phone.
    ...                The menu is wired once the map has drawn its layers, so the gesture is tried again for 30 s.
    [Arguments]    ${mobile}
    ${vp}=    Execute Javascript    return {w: window.innerWidth, h: window.innerHeight};
    ${x}=    Evaluate    $vp['w'] / 2
    IF    ${mobile}
        ${y}=    Evaluate    $vp['h'] * 0.45
        Wait Until Keyword Succeeds    30s    1s    Touch Start Shows Hold Ring    ${x}    ${y}
        Verify Role Element Visible    menu    /^Here: /
        Dispatch Map Touch    touchend    ${x}    ${y}
        Verify Role Element Visible    menu    /^Here: /
    ELSE
        ${y}=    Evaluate    $vp['h'] / 2
        Wait Until Keyword Succeeds    30s    1s    Right Click Shows Here Menu    ${x}    ${y}
    END
    ${menu}=    Wait For Role Element    menu    /^Here: /
    RETURN    ${menu}

Check Right-Click Move A Vehicle Here And Undo
    Open Map At Size    1440    900
    Map Should Be Drawn
    ${menu}=    Open Here Menu    ${False}
    # The whole page with the menu open: a modal menu would leave the page aria-hidden but focusable.
    Run Accessibility Audit
    Click Role Element    menuitem    Move a vehicle here…    within=${menu}
    ${form}=    Wait For Role Element    form    Move a vehicle, aircraft or craft here
    ${why}=    Labelled Control    ${form}    Why    exact=${True}
    Field Value Should Be    ${why}    Seen at this spot
    Fill Role Element    combobox    ${NONE}    MTVR    within=${form}
    Click Role Element    option    /MTVR 7-ton \\(serial 512\\)/
    Scope Text Should Match    ${form}    From .+ to .+: [\\d.,]+${SPACE}
    Click Role Element    button    Move here    exact=${True}    within=${form}
    # Its compact card by the marker; More details opens the full card with each source.
    ${card}=    Open Full Map Card    MTVR 7-ton (serial 512)    Vehicle: MTVR 7-ton (serial 512)
    Wait Until Element Contains    ${card}    Set by hand by you: Seen at this spot
    Click Role Element    button    Undo
    Wait Until Page Contains    MTVR 7-ton (serial 512) is back at
    # Undo restores the earlier position with its own source (who set it and why), not a copy set by you.
    Wait Until Element Contains    ${card}    Set by hand by sgt.ruiz: Radio call from the convoy

Check Drag The Move Marker
    Open Map At Size    1440    900    protected/map?focus=asset%3A720
    Map Should Be Drawn
    # Move on the map from its compact card.
    ${quick}=    Wait For Role Element    dialog    LCAC (hull 91)    timeout=30
    Click Role Element    button    Move on the map    within=${quick}
    ${form}=    Wait For Role Element    form    Move LCAC (hull 91)    within=${quick}
    Wait Until Element Contains    ${form}    Drag the marker on the map
    Wait Until Element Is Visible    css:[data-slot="ops-move-marker"]    timeout=15s
    ${box}=    Element Box    [data-slot="ops-move-marker"]
    ${x}=    Evaluate    $box['x'] + $box['width'] / 2
    ${y}=    Evaluate    $box['y'] + $box['height'] / 2
    ${x1}=    Evaluate    $x - 60
    ${y1}=    Evaluate    $y + 40
    ${x2}=    Evaluate    $x - 120
    ${y2}=    Evaluate    $y + 80
    Mouse Down At Point    ${x}    ${y}
    Mouse Move To Point    ${x1}    ${y1}    steps=8    pressed=${True}
    Mouse Move To Point    ${x2}    ${y2}    steps=8    pressed=${True}
    Mouse Up At Point    ${x2}    ${y2}
    Scope Text Should Match    ${form}    From .+ to .+: [\\d.,]+${SPACE}
    Click Role Element    button    Save the move    within=${form}
    Click Role Element    button    More details    within=${quick}
    ${card}=    Wait For Role Element    region    Boat or landing craft: LCAC (hull 91)    timeout=20
    Wait Until Element Contains    ${card}    Set by hand by you: Seen at this spot
    Css Count Should Be    [data-slot="ops-move-marker"]    0

Check Press And Hold Move A Vehicle Here
    Open Map At Size    ${PHONE_W}    ${PHONE_H}    touch=${True}
    Map Should Be Drawn
    ${menu}=    Open Here Menu    ${True}
    Run Accessibility Audit
    Click Role Element    menuitem    Move a vehicle here…    within=${menu}
    ${form}=    Wait For Role Element    form    Move a vehicle, aircraft or craft here
    Fill Role Element    combobox    ${NONE}    LCAC    within=${form}
    Click Role Element    option    /LCAC \\(hull 91\\)/
    Click Role Element    button    Move here    exact=${True}    within=${form}
    ${card}=    Open Full Map Card    LCAC (hull 91)    Boat or landing craft: LCAC (hull 91)
    Wait Until Element Contains    ${card}    Set by hand by you: Seen at this spot
    Side Scroll Should Be At Most One Pixel

Start Supplies Here
    [Documentation]    Opens Add supplies here from the Here menu and picks JP-8 as item 1. Returns the form.
    [Arguments]    ${width}    ${height}    ${mobile}
    Open Map At Size    ${width}    ${height}    touch=${mobile}
    Map Should Be Drawn
    ${menu}=    Open Here Menu    ${mobile}
    Click Role Element    menuitem    Add supplies here…    within=${menu}
    ${form}=    Wait For Role Element    form    Add supplies here    exact=${True}
    RETURN    ${form}

Pick JP-8 As Item 1
    [Arguments]    ${form}
    Fill Role Element    combobox    /Item 1/    JP-8    within=${form}
    Click Role Element    option    /JP-8/

Check Add Supplies Here
    [Arguments]    ${width}    ${height}    ${mobile}
    ${form}=    Start Supplies Here    ${width}    ${height}    ${mobile}
    ${where}=    Labelled Control    ${form}    Grid or latitude, longitude
    Field Value Should Match    ${where}    ^\\d{1,2}[C-X] [A-Z]{2} \\d+ \\d+$
    Pick JP-8 As Item 1    ${form}
    Wait Until Element Contains    ${form}    Class III
    ${many}=    Labelled Control    ${form}    How many
    Input Text    ${many}    4000
    ${name}=    Labelled Control    ${form}    Name (optional)
    Input Text    ${name}    Fuel point E2E
    Run Accessibility Audit    include_selector=[data-slot="ops-supply-form"]
    Click Role Element    button    Add supplies    exact=${True}    within=${form}
    ${card}=    Wait For Role Element    region    Supply point: Fuel point E2E    timeout=20
    Scope Text Should Match    ${card}    4,000 \\S+ .*JP-8
    Click Role Element    button    Change    exact=${True}    within=${card}
    ${edit}=    Wait For Role Element    form    Change Fuel point E2E
    ${many}=    Labelled Control    ${edit}    How many
    Input Text    ${many}    2500
    Click Role Element    button    Save changes    within=${edit}
    ${card}=    Wait For Role Element    region    Supply point: Fuel point E2E
    Scope Text Should Match    ${card}    2,500 \\S+ .*JP-8
    Side Scroll Should Be At Most One Pixel

Check Supply Point Levels
    [Arguments]    ${width}    ${height}    ${mobile}
    ${form}=    Start Supplies Here    ${width}    ${height}    ${mobile}
    Pick JP-8 As Item 1    ${form}
    # The kind follows the items: fuel makes a fuel point.
    ${kind}=    Labelled Control    ${form}    Kind of point
    Field Value Should Be    ${kind}    FUEL_POINT
    ${many}=    Labelled Control    ${form}    How many
    Input Text    ${many}    4000
    ${holds}=    Labelled Control    ${form}    Holds up to
    Input Text    ${holds}    5000
    ${minimum}=    Labelled Control    ${form}    Minimum
    Input Text    ${minimum}    6000
    ${name}=    Labelled Control    ${form}    Name (optional)
    Input Text    ${name}    Fuel point Levels
    Click Role Element    button    Add supplies    exact=${True}    within=${form}
    Wait Until Element Contains    ${form}    The minimum cannot be more than it can hold.
    Input Text    ${minimum}    1000
    Run Accessibility Audit    include_selector=[data-slot="ops-supply-form"]
    Click Role Element    button    Add supplies    exact=${True}    within=${form}
    ${card}=    Wait For Role Element    region    Supply point: Fuel point Levels    timeout=20
    Wait Until Element Contains    ${card}    Fuel point
    Wait Until Element Contains    ${card}    80% full
    Click Role Element    button    Change    exact=${True}    within=${card}
    ${edit}=    Wait For Role Element    form    Change Fuel point Levels
    ${holds}=    Labelled Control    ${edit}    Holds up to
    Field Value Should Be    ${holds}    5000
    ${kind}=    Labelled Control    ${edit}    Kind of point
    Select From List By Value    ${kind}    FARP
    Click Role Element    button    Save changes    within=${edit}
    ${card}=    Wait For Role Element    region    Supply point: Fuel point Levels
    Wait Until Element Contains    ${card}    Forward arming and refueling point (FARP)
    Side Scroll Should Be At Most One Pixel

# ==============================================================================
# map-group-list (mock only)
# ==============================================================================
Find Cluster Badge
    [Documentation]    A cluster badge on screen of ${min} to ${max} records at ${zoom} over the lot, or None; ${splits}: only
    ...                one that splits by zoom 14. Brought to the middle of the map, where a click reaches it.
    [Arguments]    ${zoom}    ${min}    ${max}    ${splits}
    ${badge}=    Run Long Async Script    90 seconds
    ...    const done = arguments[arguments.length - 1];
    ...    const lon = Number(arguments[0]), lat = Number(arguments[1]), z = Number(arguments[2]), lo = Number(arguments[3]), hi = Number(arguments[4]), mustSplit = arguments[5];
    ...    const map = (window.__gladmMaps || []).slice(-1)[0];
    ...    if (!map) { done(null); return; }
    ...    const drawnAt = (center) => { map.jumpTo({center: center, zoom: z}); return new Promise((ok) => { const drawn = () => { if (!map.isMoving() && map.isSourceLoaded('ops-points') && map.areTilesLoaded()) { map.off('render', drawn); ok(); } }; map.on('render', drawn); map.triggerRepaint(); }); };
    ...    const fits = async (c) => { const count = Number(c.properties.point_count); if (count < lo || count > hi) return false; const at = await map.getSource('ops-points').getClusterExpansionZoom(Number(c.properties.cluster_id)); return !mustSplit || at <= 14; };
    ...    (async () => {
    ...    await drawnAt([lon, lat]);
    ...    const canvas = map.getCanvas(); const tried = new Set();
    ...    for (const c of map.queryRenderedFeatures(undefined, {layers: ['ops-clusters']})) {
    ...    const key = String(c.properties.cluster_id);
    ...    if (tried.has(key) || !(await fits(c))) continue;
    ...    tried.add(key);
    ...    await drawnAt(c.geometry.coordinates);
    ...    const r = canvas.getBoundingClientRect(); const mid = map.project(c.geometry.coordinates);
    ...    const atMid = () => map.queryRenderedFeatures([[mid.x - 6, mid.y - 6], [mid.x + 6, mid.y + 6]], {layers: ['ops-clusters']}).find((h) => String(h.properties.cluster_id) === key);
    ...    const here = await new Promise((ok) => { let frames = 0; const look = () => { const found = atMid(); frames += 1; if (found || frames >= 120) { map.off('render', look); ok(found); return; } map.triggerRepaint(); }; map.on('render', look); map.triggerRepaint(); });
    ...    if (!here || !(await fits(here))) continue;
    ...    const p = map.project(here.geometry.coordinates); const x = r.left + p.x; const y = r.top + p.y;
    ...    if (document.elementFromPoint(x, y) === canvas) return {x: x, y: y, count: Number(here.properties.point_count)};
    ...    }
    ...    return null;
    ...    })().then(done, () => done(null));
    ...    ARGUMENTS    ${LOT_LON}    ${LOT_LAT}    ${zoom}    ${min}    ${max}    ${splits}
    RETURN    ${badge}

Menu Items Should Number
    [Arguments]    ${menu}    ${count}
    ${n}=    Count Role Elements    menuitem    within=${menu}
    ${zoom_in}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('*')].filter((e) => e.children.length === 0 && (e.textContent || '').includes('Zoom in instead')).length;
    ...    ARGUMENTS    ${menu}
    ${expected}=    Evaluate    int($count) + int($zoom_in)
    Should Be Equal As Integers    ${n}    ${expected}

Map Zoom Should Be Above
    [Arguments]    ${before}
    ${zoom}=    Map Zoom
    Should Be True    ${zoom} > ${before}    The map did not zoom in (${zoom}).

Check Cluster Badge Lists Its Records
    Open Map At Size    1440    900    protected/map?layers=assets.vehicles,assets.people,supplies&bbox=${LOT_BBOX}
    ...    init_js=${GROUP_LIST_SEED}
    Map Should Be Drawn
    Wait Until Keyword Succeeds    30s    500ms    Execute Javascript
    ...    const m = (window.__gladmMaps || []).slice(-1)[0]; if (!m || !m.getSource('ops-points')) throw new Error('no ops-points yet');
    ${badge}=    Set Variable    ${None}
    FOR    ${z}    IN    13    13.5    14    12.5
        ${badge}=    Find Cluster Badge    ${z}    7    50    ${False}
        IF    $badge is not None    BREAK
    END
    Should Not Be Equal    ${badge}    ${None}    No cluster badge of 7 to 50 records over the lot.
    ${name}=    Set Variable    ${badge}[count] here: pick one
    ${zoom_before}=    Map Zoom
    Mouse Click At Point    ${badge}[x]    ${badge}[y]
    ${panel}=    Wait For Role Element    dialog    ${name}    exact=${True}
    ${menu}=    Wait For Role Element    menu    ${name}    exact=${True}    within=${panel}
    Wait Until Keyword Succeeds    10s    250ms    Menu Items Should Number    ${menu}    ${badge}[count]
    # The map did not zoom: the list came instead.
    ${zoom_now}=    Map Zoom
    Should Be Equal As Numbers    ${zoom_now}    ${zoom_before}

    # Find narrows the list to the records whose words match, then one opens its card.
    ${items}=    Get Role Elements Text    menuitem    within=${menu}
    ${second}=    Set Variable    ${items}[-1]
    Fill Role Element    searchbox    Find in this list    ${second}    within=${panel}
    Verify Role Element Visible    menuitem    ${second}    exact=${True}    within=${menu}
    Fill Role Element    searchbox    Find in this list    no record is called this    within=${panel}
    Wait Until Element Contains    ${panel}    Nothing in this list matches "no record is called this".
    Fill Role Element    searchbox    Find in this list    ${EMPTY}    within=${panel}
    Click Role Element    menuitem    ${second}    exact=${True}    within=${menu}
    Verify Role Element Hidden    dialog    ${name}    exact=${True}
    # Its card opens, headed with its name (a vehicle's card is a dialog, other records' a region).
    ${title}=    Evaluate    re.sub(r'^[^:]+: ', '', $second)    modules=re
    Verify Role Element Visible    heading    ${title}    exact=${True}

    # A small group that splits when zoomed in: listed too, Zoom in instead first, which zooms in to where it splits.
    Press Key Combo    Escape
    Jump Map To    ${LOT_LON}    ${LOT_LAT}    9
    ${again}=    Set Variable    ${None}
    FOR    ${z}    IN    11.5    12    11    12.5    13    10.5
        ${again}=    Find Cluster Badge    ${z}    2    50    ${True}
        IF    $again is not None    BREAK
    END
    Should Not Be Equal    ${again}    ${None}    No cluster badge over the lot that splits when zoomed in.
    ${before}=    Map Zoom
    Mouse Click At Point    ${again}[x]    ${again}[y]
    ${list}=    Wait For Role Element    menu    ${again}[count] here: pick one    exact=${True}
    ${first}=    Get Role Elements Text    menuitem    within=${list}
    Should Be Equal    ${first}[0]    Zoom in instead
    Click Role Element    menuitem    Zoom in instead    within=${list}
    Verify Role Element Hidden    menu    ${again}[count] here: pick one    exact=${True}
    Wait Until Keyword Succeeds    15s    250ms    Map Zoom Should Be Above    ${before}

# ==============================================================================
# map-home
# ==============================================================================
Home View
    ${view}=    Execute Javascript
    ...    const map = (window.__gladmMaps || []).slice(-1)[0];
    ...    if (!map) return null;
    ...    const c = map.getCenter();
    ...    return {lng: c.lng, lat: c.lat, zoom: map.getZoom(), fits: window.__fits, opsIn: window.__opsIn, styled: map.isStyleLoaded() === true};
    RETURN    ${view}

Home View Should Be Ready
    ${view}=    Home View
    Should Not Be Equal    ${view}    ${None}    No map yet.
    RETURN    ${view}

Home View Value Should Be
    [Arguments]    ${key}    ${expected}
    ${view}=    Home View Should Be Ready
    Should Be Equal    ${view}[${key}]    ${expected}

Home Fits Should Have Come
    ${view}=    Home View Should Be Ready
    Should Be True    ${view}[fits] > 0    No records fit yet.

Home Zoom Should Be Below
    [Arguments]    ${limit}
    ${view}=    Home View Should Be Ready
    Should Be True    ${view}[zoom] < ${limit}

Near Pendleton Should Be
    [Documentation]    The mock user's unit (1st Distribution Support Battalion, 11S MS 64900 82300): Camp Pendleton.
    [Arguments]    ${view}
    Should Be True    -118.5 < ${view}[lng] < -116 and 32.5 < ${view}[lat] < 34.5    The map is not near Camp Pendleton: ${view}

Check Map Opens On The Unit Then Fits
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Map At Size    ${width}    ${height}    touch=${False}    init_js=${SLOW_RECORDS_JS}
    Map Should Be Drawn
    # Opened before the records are in, on the unit's location at a town-to-region zoom.
    ${first}=    Wait Until Keyword Succeeds    10s    250ms    Home View Should Be Ready
    Should Be Equal    ${first}[opsIn]    ${False}    The records came before the map opened.
    Should Be True    ${first}[zoom] >= 9    The map opened at zoom ${first}[zoom] (the whole world, not the unit).
    IF    ${is_mock}    Near Pendleton Should Be    ${first}
    Should Be Equal As Integers    ${first}[fits]    0
    Css Count Should Be    [data-testid="map-no-records"]    0
    # The records come: one fit to their area, still nowhere near the whole world.
    Wait Until Keyword Succeeds    23s    500ms    Home Fits Should Have Come
    ${fitted}=    Home View
    Should Be Equal    ${fitted}[opsIn]    ${True}
    Should Be True    ${fitted}[zoom] > 4    The records fit went out to zoom ${fitted}[zoom].
    IF    ${is_mock}    Near Pendleton Should Be    ${fitted}

Check Moved Map Stays Put
    [Arguments]    ${width}    ${height}
    Open Map At Size    ${width}    ${height}    touch=${False}    init_js=${SLOW_RECORDS_JS}
    Map Should Be Drawn
    Wait Until Keyword Succeeds    30s    250ms    Home View Value Should Be    styled    ${True}
    # Zoom out one step with the map's own button (a user's move), then let it settle.
    Click Role Element    button    Zoom out    exact=${True}
    Wait Until Keyword Succeeds    5s    250ms    Home Zoom Should Be Below    9.01
    ${moved}=    Home View
    Should Be Equal    ${moved}[opsIn]    ${False}    The records came before the map was moved.
    Wait Until Keyword Succeeds    23s    500ms    Home View Value Should Be    opsIn    ${True}
    # Data drawn, a moment for any fit: none came, the view is where the user left it.
    Sleep    1.5s
    ${after}=    Home View
    Should Be Equal As Integers    ${after}[fits]    0    The map fitted itself to the records after the user moved it.
    Should Be True    abs(${after}[zoom] - ${moved}[zoom]) < 0.0005    The zoom moved from ${moved}[zoom] to ${after}[zoom].
    Should Be True    abs(${after}[lng] - ${moved}[lng]) < 0.0005    The map moved from where the user put it.

# ==============================================================================
# map-icons, map-icons-review
# ==============================================================================
Visible Asset Key
    ${key}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-slot="ops-asset-key"]')].find((k) => k.getClientRects().length > 0 && getComputedStyle(k).visibility !== 'hidden') || null;
    RETURN    ${key}

Asset Key Or A Way To It Should Show
    ${key}=    Visible Asset Key
    ${ways}=    Count Role Elements    button    /^Show the (layers panel|lists and layers)$/
    ${radios}=    Count Role Elements    radio    Layers    exact=${True}
    Should Be True    $key is not None or ${ways} > 0 or ${radios} > 0    Neither the map key nor a way to it is shown yet.

Open Asset Key
    [Documentation]    The Map symbols key: in the layer panel (desktop, behind its Layers tab), behind Lists and layers ›
    ...                Layers (phone and tablet). Returns the key.
    Wait Until Keyword Succeeds    20s    500ms    Asset Key Or A Way To It Should Show
    ${key}=    Visible Asset Key
    IF    $key is None
        ${layers_tab}=    Count Role Elements    button    Show the layers panel    exact=${True}
        IF    ${layers_tab} > 0
            Click Role Element    button    Show the layers panel    exact=${True}
        ELSE
            ${sheet_tab}=    Count Role Elements    button    Show the lists and layers    exact=${True}
            IF    ${sheet_tab} > 0    Click Role Element    button    Show the lists and layers    exact=${True}
            Click Map Sheet Tab    Layers
        END
    END
    ${key}=    Wait Until Keyword Succeeds    15s    250ms    Asset Key Should Show
    RETURN    ${key}

Asset Key Should Show
    ${key}=    Visible Asset Key
    Should Not Be Equal    ${key}    ${None}    The map key is not shown.
    RETURN    ${key}

Legend Codes Should Be 2525E
    [Arguments]    ${legend}
    ${codes}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('img[data-sidc]')].map((e) => e.getAttribute('data-sidc') || '');
    ...    ARGUMENTS    ${legend}
    Should Not Be Empty    ${codes}    The key shows no military symbol yet.
    FOR    ${code}    IN    @{codes}
        Should Match Regexp    ${code}    ^13\\d{28}$    ${code} is not a MIL-STD-2525E code (version 13).
    END

Check Map Key Symbols
    [Arguments]    ${width}    ${height}    ${mode}
    ${is_mock}=    Is Mock Mode
    Open Map At Size    ${width}    ${height}
    ${key}=    Open Asset Key
    ${symbols}=    Wait For Role Element    radiogroup    Symbols    within=${key}
    Click Role Element    radio    ${mode}    exact=${True}    within=${symbols}
    Verify Role Element Visible    radio    ${mode}    exact=${True}    within=${symbols}    checked=${True}
    # The list shows only while something is in view.
    IF    ${is_mock}
        ${legend}=    Wait For Role Element    list    Pictures in view    within=${key}
        Wait Until Element Contains    ${legend}    MTVR 7-ton truck
        Wait Until Element Contains    ${legend}    LCAC
        Wait Until Element Contains    ${legend}    CH-53K King Stallion
        ${pictures}=    Set Variable    ${True}
    ELSE
        ${pictures}=    Run Keyword And Return Status    Verify Role Element Visible    list    Pictures in view
        ...    within=${key}    timeout=15
        IF    ${pictures}
            ${legend}=    Wait For Role Element    list    Pictures in view    within=${key}
        ELSE
            Log    Nothing the live map shows is in view, so the key lists no pictures to check.    WARN
        END
    END
    Verify Role Element Visible    checkbox    /^Ships and craft \\(\\d+\\)$/    within=${key}    checked=${True}
    IF    $mode != 'Pictures' and ${pictures}
        # The server's MIL-STD-2525E codes (GET /symbols/classes, 30 digits, version 13), not the built-in 2525D ones.
        Wait Until Keyword Succeeds    15s    500ms    Legend Codes Should Be 2525E    ${legend}
    END
    IF    $mode == 'Pictures'
        # Moving is a bright blue ring between dark edges.
        Element Should Contain Text Content    ${key}    Moving (blue ring, pulses)
    END
    Side Scroll Should Be At Most One Pixel
    Run Accessibility Audit    include_selector=[data-slot="ops-asset-key"]
    # Remembered after a reload (in this browser).
    Reload Page
    Wait For App Shell
    ${again}=    Open Asset Key
    Verify Role Element Visible    radio    ${mode}    exact=${True}    within=${again}    checked=${True}
    # Show: hiding vehicles takes the truck out of the key (a filter kept in this browser).
    Click Role Element    checkbox    /^Vehicles/    within=${again}
    Verify Role Element Visible    checkbox    /^Vehicles/    within=${again}    checked=${False}
    IF    ${is_mock}
        ${legend}=    Wait For Role Element    list    Pictures in view    within=${again}
        Wait Until Keyword Succeeds    10s    250ms    Element Should Not Contain    ${legend}    MTVR
    END
    Click Role Element    checkbox    /^Vehicles/    within=${again}
    Verify Role Element Visible    checkbox    /^Vehicles/    within=${again}    checked=${True}

Element Should Contain Text Content
    [Documentation]    The element's textContent (shown or not, as toBeAttached on getByText) contains ${text}.
    [Arguments]    ${element}    ${text}
    ${has}=    Execute Javascript    return (arguments[0].textContent || '').includes(arguments[1]);    ARGUMENTS    ${element}    ${text}
    Should Be True    ${has}    The text "${text}" is not there.

Map Only Button Visible
    ${n}=    Count Role Elements    button    /^Map only/
    RETURN    ${n > 0}

Check Marker Review Views
    [Documentation]    Each view is set on the map itself (jumpTo) at an exact zoom; Map only hides the panels for the marker
    ...                views, and the panels view (desktop) keeps both open. No sideways scroll in any view; on desktop
    ...                the key lists Practice (P) in its marker states and passes axe.
    [Arguments]    ${width}    ${height}    ${theme}
    Open Sized    ${NONE}    ${width}    ${height}    theme=${theme}
    Add CDP Init Script    ${MARKER_REVIEW_SEED}
    ${desktop}=    Evaluate    int($width) >= 1440
    FOR    ${view}    ${lon}    ${lat}    ${zoom}    ${focus}    ${panels}    IN
    ...    mid    -117.47    33.2    10.2    ${EMPTY}    ${False}
    ...    arg-close    -117.53    33.13    11    ${EMPTY}    ${False}
    ...    arg-z13    -117.59    33.11    13    ${EMPTY}    ${False}
    ...    convoy-close    -117.391    33.2905    13    ${EMPTY}    ${False}
    ...    convoy-z14    -117.3905    33.2905    14    ${EMPTY}    ${False}
    ...    convoy-pair    -117.3905    33.2905    16    ${EMPTY}    ${False}
    ...    selected    -117.53    33.13    11    &focus=asset:960    ${False}
    ...    arg-close-panels    -117.53    33.13    11    ${EMPTY}    ${True}
        IF    ${panels} and not ${desktop}    CONTINUE
        Goto E2E App    protected/map?bbox=${REVIEW_BBOX}${focus}
        Map Should Be Drawn
        Sleep    1.5s
        # Map only (the panels' shown state is kept between pages): pressed for the marker views, not for "panels".
        ${shown}=    Map Only Button Visible
        IF    ${shown}
            ${pressed}=    Get Role Element Attribute    button    /^Map only/    aria-pressed
            IF    ($pressed == 'true') == ${panels}    Click Role Element    button    /^Map only/
        END
        IF    ${panels}
            Open Map Layers Panel
            Open Map Panel
        END
        # Jumped twice: under load the page's own first framing (the address box) can land after the first jump.
        FOR    ${wait}    IN    1.5s    4s
            Jump Map To    ${lon}    ${lat}    ${zoom}
            Sleep    ${wait}
        END
        Side Scroll Should Be At Most One Pixel
    END
    IF    ${desktop}
        Goto E2E App    protected/map?bbox=${REVIEW_BBOX}
        Open Map Layers Panel
        ${key}=    Wait Until Keyword Succeeds    30s    500ms    Asset Key Should Show
        ${states}=    Wait For Role Element    list    Marker states    within=${key}
        Wait Until Element Contains    ${states}    Practice (P)
        Run Accessibility Audit    include_selector=[data-slot="ops-asset-key"]
    END

# ==============================================================================
# map-icons-sheet (mock only, needs review)
# ==============================================================================
Build Marker Sheet
    [Documentation]    The contact sheet (e2e/map-icon-sheet.ts) built in the page from the app's own source modules (Vite
    ...                serves them in the mock's dev server): every badge at 24, 32 and 48 px on light, dark and
    ...                satellite-coloured panels, the states, and the whole sheet again in grayscale. Returns {html, ...}
    ...                or {error}.
    ${sheet}=    Run Long Async Script    60 seconds
    ...    const done = arguments[arguments.length - 1];
    ...    const base = location.pathname.slice(0, location.pathname.indexOf('/protected/'));
    ...    Promise.all([import(base + '/src/modules/opsMap/domain/assetBadges.ts'), import(base + '/src/modules/opsMap/domain/assetIcons.ts')]).then(([b, i]) => {
    ...    const img = (svg, size) => { const m = /^<svg [^>]*?width="([\\d.]+)" height="([\\d.]+)"/.exec(svg) || []; return '<img alt="" width="' + (m[1] || size) + '" height="' + (m[2] || size) + '" src="data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svg) + '">'; };
    ...    const grid = () => '<div class="grid">' + i.ICON_IDS.map((id, n) => '<div class="cell"><div class="row">' + [24, 32, 48].map((s) => img(b.badgeSvg(id, 'normal', s, false, n + 'x' + s), s)).join('') + '</div><div class="name">' + i.ICONS[id].words + '</div></div>').join('') + '</div>';
    ...    const ids = ['mtvr', 'jltv', 'lcac', 'lpd', 'mv22', 'ch53', 'person'];
    ...    const states = () => '<div class="states">' + ids.map((id) => '<div class="st">' + b.BADGE_STATES.map((st) => '<span class="m">' + img(b.badgeSvg(id, st, 36, false, 's' + st), 36) + '<i>' + st + '</i></span>').join('') + '<span class="m"><span class="tagged">' + img(b.badgeSvg(id, 'moving', 36, false, 'p'), 36) + '<b>' + img(b.practiceTagSvg(14), 14) + '</b></span><i>practice</i></span><span class="m"><span class="sel">' + img(b.selectedRingSvg(48), 48) + '<b>' + img(b.badgeSvg(id, 'normal', 36, false, 'sel'), 36) + '</b></span><i>selected</i></span></div>').join('') + '</div>';
    ...    const backgrounds = [['Light map', 'background:#eef0ea'], ['Dark map', 'background:#20262d'], ['Satellite', 'background:#4d5a3c']];
    ...    const panels = backgrounds.map(([name, css]) => '<section style="' + css + '"><h2>' + name + '</h2>' + grid() + states() + '</section>').join('');
    ...    const style = 'body{margin:0;font:12px/1.3 sans-serif;background:#fff;color:#111}h1{font-size:16px;margin:12px 16px}section{padding:10px 16px 14px}section h2{margin:0 0 8px;font-size:13px;display:inline-block;background:#fff;color:#111;padding:2px 6px;border-radius:3px}.grid{display:grid;grid-template-columns:repeat(9,1fr);gap:6px 10px}.cell{display:flex;flex-direction:column;align-items:center;gap:2px}.row{display:flex;align-items:center;gap:6px;min-height:50px}.name{font-size:10px;background:rgba(255,255,255,.85);color:#111;padding:0 4px;border-radius:2px;text-align:center;max-width:150px}.states{display:flex;flex-wrap:wrap;gap:8px 22px;margin-top:10px}.st{display:flex;gap:10px}.m{display:flex;flex-direction:column;align-items:center;gap:1px}.m i{font-style:normal;font-size:9px;background:rgba(255,255,255,.85);padding:0 3px;border-radius:2px}.tagged{position:relative;display:inline-block;width:36px;height:36px}.tagged b{position:absolute;right:-5px;top:-5px;line-height:0}.sel{position:relative;display:inline-block;width:48px;height:48px}.sel b{position:absolute;left:6px;top:6px;line-height:0}.gray{filter:grayscale(1)}';
    ...    const html = '<!doctype html><html><head><meta charset="utf-8"><style>' + style + '</style></head><body><h1>GLADM map markers: 24 / 32 / 48 px</h1><div class="sheet">' + panels + '</div><h1>Grayscale</h1><div class="sheet gray">' + panels + '</div></body></html>';
    ...    done({html: html, icons: i.ICON_IDS.length, words: i.ICON_IDS.map((id) => i.ICONS[id].words), states: b.BADGE_STATES.length, stateIds: ids.length});
    ...    }, (e) => done({error: String(e)}));
    RETURN    ${sheet}

Sheet Images Should Be Loaded
    ${ok}=    Execute Javascript
    ...    return document.images.length > 0 && [...document.images].every((i) => i.complete && i.naturalWidth > 0);
    Should Be True    ${ok}    Not every image on the sheet has loaded.

Check Marker Contact Sheet
    Open E2E Desktop Browser    width=1500    height=900    navigate_to=${LANDING_PATH}
    ${sheet}=    Build Marker Sheet
    ${error}=    Evaluate    $sheet.get('error')
    Skip If    $error is not None    The mock server does not serve the app's source modules (not a Vite dev server): ${error}
    # Retina, as the spec (deviceScaleFactor 2), on a page of its own with no app and no network.
    ${metrics}=    Create Dictionary    width=${1500}    height=${900}    deviceScaleFactor=${2}    mobile=${False}
    Execute CDP Command    Emulation.setDeviceMetricsOverride    ${metrics}
    Go To    about:blank
    Execute Javascript    document.open(); document.write(arguments[0]); document.close();    ARGUMENTS    ${sheet}[html]
    Wait Until Keyword Succeeds    30s    500ms    Sheet Images Should Be Loaded
    # The counts follow the source: 6 panels (3 backgrounds, then again in grayscale), each with every icon at 3 sizes,
    # and for 7 icons each state plus practice (2 images) and selected (2 images).
    ${per_panel}=    Evaluate    3 * ${sheet}[icons] + ${sheet}[stateIds] * (${sheet}[states] + 4)
    ${counts}=    Execute Javascript
    ...    return {images: document.images.length, cells: document.querySelectorAll('.cell').length, sections: document.querySelectorAll('section').length, names: [...document.querySelectorAll('.cell .name')].map((n) => n.textContent), height: document.documentElement.scrollHeight};
    Should Be Equal As Integers    ${counts}[sections]    6
    ${images}=    Evaluate    int($per_panel) * 6
    Should Be Equal As Integers    ${counts}[images]    ${images}
    ${cells}=    Evaluate    int($sheet['icons']) * 6
    Should Be Equal As Integers    ${counts}[cells]    ${cells}
    ${expected_names}=    Evaluate    $sheet['words'] * 6
    Lists Should Be Equal    ${counts}[names]    ${expected_names}
    Should Be True    ${counts}[height] > 900    The sheet is only ${counts}[height]px high.
    # Not blank: every distinct picture draws some pixel that is not transparent.
    ${blank}=    Run Long Async Script    60 seconds
    ...    const done = arguments[arguments.length - 1];
    ...    const seen = new Map(); for (const im of document.images) { if (!seen.has(im.src)) seen.set(im.src, im); }
    ...    const out = []; let tainted = false;
    ...    for (const im of seen.values()) {
    ...    const c = document.createElement('canvas'); c.width = Math.max(1, im.naturalWidth); c.height = Math.max(1, im.naturalHeight);
    ...    const g = c.getContext('2d'); g.drawImage(im, 0, 0);
    ...    try { const d = g.getImageData(0, 0, c.width, c.height).data; let any = false; for (let k = 3; k < d.length; k += 4) { if (d[k] > 0) { any = true; break; } } if (!any) out.push(im.src.slice(0, 120)); } catch (e) { tainted = true; }
    ...    }
    ...    done({blank: out, distinct: seen.size, tainted: tainted});
    Should Be True    ${blank}[distinct] > 0
    IF    ${blank}[tainted]
        Log    The browser would not let the sheet's SVG images be read back, so blank pictures could not be checked.    WARN
    END
    Should Be Empty    ${blank}[blank]    Blank pictures on the sheet: ${blank}[blank]

# ==============================================================================
# map-measure-1134
# ==============================================================================
Capture Clipboard Writes
    Execute Javascript
    ...    window.__copied = null;
    ...    if (navigator.clipboard) { const w = navigator.clipboard.writeText.bind(navigator.clipboard); navigator.clipboard.writeText = (t) => { window.__copied = t; return w(t).catch(() => undefined); }; }

Copied Text
    ${text}=    Execute Javascript    return window.__copied;
    Should Not Be Equal    ${text}    ${None}    Nothing was handed to the clipboard yet.
    RETURN    ${text}

Check Measuring On The Map
    [Arguments]    ${width}    ${height}    ${x1}    ${y1}    ${x2}    ${y2}    ${x3}    ${y3}
    ${legs}=    Set Variable    [data-slot="gladm-map-measure-legs"] li
    Open Map At Size    ${width}    ${height}    touch=${False}
    Map Should Be Drawn
    ${ruler}=    Wait For Role Element    button    Measure distance    exact=${True}
    # Under the zoom buttons, in the same column.
    ${zoom_out}=    Wait For Role Element    button    Zoom out    exact=${True}
    ${z}=    Element Box    ${zoom_out}
    ${r}=    Element Box    ${ruler}
    Should Be True    ${r}[y] > ${z}[y]    The ruler is not under Zoom out.
    Should Be True    abs(${r}[right] - ${z}[right]) < 2    The ruler is not in the zoom buttons' column.
    Click Element    ${ruler}
    Attribute Should Become    ${ruler}    aria-pressed    true
    ${panel}=    Wait For Role Element    region    Measure    exact=${True}
    Wait Until Element Contains    ${panel}    Click or tap the map to add points
    Wait Until Element Is Visible    css:[data-slot="gladm-map-measure-crosshair"]    timeout=10s

    FOR    ${x}    ${y}    IN    ${x1}    ${y1}    ${x2}    ${y2}    ${x3}    ${y3}
        Mouse Click At Point    ${x}    ${y}
    END
    Css Count Should Be    ${legs}    2
    Text Content Should Match    ${legs}    Leg 1[\\d.,]+ mi · \\d{3}°
    Text Content Should Match    [data-slot="gladm-map-measure-total"]    Total[\\d.,]+ mi
    Css Count Should Be    [data-slot="gladm-map-measure-label"]    2
    # No card or What's here opened by those clicks.
    Role Count Should Be    region    /Weather here/    0    body

    # Nautical miles, then the rhumb line: the same legs, other words.
    ${great_circle}=    Text Content Of    ${legs}
    Click Role Element    radio    nm    exact=${True}    within=${panel}
    Text Content Should Match    ${legs}    [\\d.,]+ nm · \\d{3}°
    Click Role Element    radio    Rhumb line    exact=${True}    within=${panel}
    Wait Until Element Contains    ${panel}    a rhumb line keeps one bearing
    ${rhumb}=    Text Content Of    ${legs}
    Should Not Be Equal    ${rhumb}    ${great_circle}    The first leg reads the same as a rhumb line.

    # Copy: the legs and the total as text.
    Capture Clipboard Writes
    Click Role Element    button    Copy    exact=${True}    within=${panel}
    ${copied}=    Wait Until Keyword Succeeds    10s    250ms    Copied Text
    Should Match Regexp    ${copied}
    ...    ^Measured on the map \\(rhumb line\\)\\nLeg 1: .+ to .+: [\\d.,]+ nm, bearing \\d{3}°\\nLeg 2: .+\\nTotal: [\\d.,]+ nm$

    # Enter on the map: the point under the cross-hair.
    Execute Javascript    document.querySelector('.maplibregl-canvas').focus();
    Press Key Combo    Enter
    Css Count Should Be    ${legs}    3
    Click Role Element    button    Undo last point    within=${panel}
    Css Count Should Be    ${legs}    2
    Click Role Element    button    Clear    exact=${True}    within=${panel}
    Css Count Should Be    ${legs}    0
    Css Count Should Be    [data-slot="gladm-map-measure-label"]    0

    Click Element    ${ruler}
    Verify Role Element Hidden    region    Measure    exact=${True}
    Css Count Should Be    [data-slot="gladm-map-measure-crosshair"]    0

Check Measure From Here
    Open Map At Size    1440    900    touch=${False}
    Map Should Be Drawn
    Wait Until Keyword Succeeds    30s    1s    Right Click Shows Here Menu    700    420
    ${menu}=    Wait For Role Element    menu    /^Here: /
    Click Role Element    menuitem    Measure from here    within=${menu}
    ${panel}=    Wait For Role Element    region    Measure    exact=${True}
    Wait Until Element Contains    ${panel}    Add the next point.
    ${ruler}=    Wait For Role Element    button    Measure distance    exact=${True}
    Attribute Should Become    ${ruler}    aria-pressed    true
    Mouse Click At Point    820    380
    Css Count Should Be    [data-slot="gladm-map-measure-legs"] li    1

# ==============================================================================
# map-motion
# ==============================================================================
Check Moving Now
    [Arguments]    ${width}    ${height}    ${reduce}
    ${is_mock}=    Is Mock Mode
    Open Map At Size    ${width}    ${height}    reduced_motion=${reduce}
    ${chip}=    Wait For Role Element    button    /^Moving now \\(\\d+\\)( · \\d+ on the road)?$/    timeout=20
    Wait Until Element Is Visible    ${chip}    timeout=10s
    ${box}=    Element Box    ${chip}
    Should Be True    ${box}[height] >= 40    Moving now is ${box}[height]px high.
    Side Scroll Should Be At Most One Pixel
    Focus Element By Script    ${chip}
    Press Key Combo    Enter
    Attribute Should Become    ${chip}    aria-expanded    true
    # With nothing moving and no truck out the list is words only (live).
    ${has_list}=    Run Keyword And Return Status    Verify Role Element Visible    list    Moving now    exact=${True}    timeout=10
    IF    ${is_mock}
        ${list}=    Wait For Role Element    list    Moving now    exact=${True}
        ${mover}=    Wait For Role Element    button    /GLDMT000196/    within=${list}
        Wait Until Element Contains    ${mover}    Reported moving
        Role Count Should Be    button    /SSC 302/    0    ${list}
    END
    Run Accessibility Audit    include_selector=[data-slot="moving-now"]
    ${sheet}=    Get Element Count    css:[data-slot="ops-moving-sheet"]
    IF    ${sheet} > 0    Run Accessibility Audit    include_selector=[data-slot="ops-moving-sheet"]
    IF    ${is_mock}
        Click Element    ${mover}
        # Its compact card: who drives and what is aboard at a glance.
        ${card}=    Wait For Role Element    dialog    MK23A1 (RTAA) (serial GLDMT000196)    timeout=15
        Wait Until Element Contains    ${card}    Sgt Boyd, Jermaine
        Wait Until Element Contains    ${card}    Practice
        Wait For Url Pattern    focus\=asset(%3A|:)905
    ELSE
        Skip If    not ${has_list}    Nothing is moving on the live map and no truck is out, so there is no mover's card to open.
        ${list}=    Wait For Role Element    list    Moving now    exact=${True}
        ${movers}=    Count Role Elements    button    within=${list}
        Skip If    ${movers} == 0    Nothing is moving on the live map, so there is no mover's card to open.
        Click Role Element    button    within=${list}
        Wait For Url Pattern    focus\=
        Verify Role Element Visible    dialog    timeout=15
    END

# ==============================================================================
# map-open-trips
# ==============================================================================
Check Truck Card Says Also Open
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Map At Size    1440    900    protected/map?focus=vehicle%3A501
        ${card}=    Wait For Role Element    dialog    MTVR 7-ton (serial 512)    timeout=30
        ${line}=    Execute Javascript    return arguments[0].querySelector('[data-slot=ops-also-open]');    ARGUMENTS    ${card}
        Should Not Be Equal    ${line}    ${None}    The card has no Also open line.
        Wait Until Element Contains    ${line}    Also open: M-D-00088, due back
        Wait Until Element Contains    ${line}    (late)
        ${mission}=    Wait For Role Element    link    M-D-00088    exact=${True}    within=${line}
        Attribute Should Match    ${mission}    href    /missions/29
        ${close}=    Wait For Role Element    link    Close it in the Master Log    exact=${True}    within=${line}
        Attribute Should Match    ${close}    href    /dispatch/8990
    ELSE
        Open Map At Size    1440    900
        ${data}=    Live Ops Map Data
        ${truck}=    Set Variable    ${None}
        FOR    ${v}    IN    @{data}[vehicles]
            IF    $v.get('alsoOpen')
                ${truck}=    Set Variable    ${v}
                BREAK
            END
        END
        Skip If    $truck is None    No truck on the live Operations map has an older open trip.
        Goto E2E App    protected/map?focus=vehicle%3A${truck}[equipmentId]
        Wait Until Page Contains Element    css:[role=dialog] [data-slot=ops-also-open]    timeout=30s
        ${line}=    Get WebElement    css:[role=dialog] [data-slot=ops-also-open]
        Wait Until Element Contains    ${line}    Also open:${SPACE}
        ${older}=    Set Variable    ${truck}[alsoOpen][0]
        IF    $older.get('missionId') is not None
            ${mission}=    Wait For Role Element    link    within=${line}
            Attribute Should Match    ${mission}    href    /missions/${older}[missionId]
        END
        ${close}=    Wait For Role Element    link    Close it in the Master Log    exact=${True}    within=${line}
        Attribute Should Match    ${close}    href    /dispatch/\\d+
    END
    Run Accessibility Audit
    Side Scroll Should Be At Most One Pixel

Check Happening Open Trips Item
    ${is_mock}=    Is Mock Mode
    Open Map At Size    1440    900
    Map Should Be Drawn
    Open Map Panel    What's happening
    ${found}=    Run Keyword And Return Status    Wait Until Page Contains Element
    ...    css:[data-slot=ops-happening] [data-kind=OPEN_TRIPS]    timeout=30s
    Skip If    not ${is_mock} and not ${found}    What's happening on the live map has no open-trips item.
    ${item}=    Get WebElement    css:[data-slot=ops-happening] [data-kind=OPEN_TRIPS]
    Wait Until Element Contains    ${item}    close the older one    timeout=30s
    Scroll Element Into View    ${item}
    ${link}=    Wait For Role Element    link    Open Master Log    within=${item}
    IF    ${is_mock}
        Attribute Should Match    ${link}    href    /dispatch/8990
    ELSE
        Attribute Should Match    ${link}    href    /dispatch/\\d+
    END

# ==============================================================================
# map-panels
# ==============================================================================
Hide Should Stay At The Top Of
    [Arguments]    ${panel}    ${name}
    Execute Javascript    arguments[0].scrollTop = arguments[0].scrollHeight;    ARGUMENTS    ${panel}
    ${hide}=    Wait For Role Element    button    ${name}    exact=${True}    within=${panel}
    Element Should Be In Viewport    ${hide}    ${name}    full=${False}
    ${h}=    Element Box    ${hide}
    ${p}=    Element Box    ${panel}
    Should Be True    ${h}[y] >= ${p}[y]    ${name} is above its panel.
    Should Be True    ${h}[bottom] <= ${p}[y] + 64    ${name} is not at the top of its panel.
    # Hide is the top element where it sits (not covered by the content scrolled under the header).
    ${top}=    Execute Javascript
    ...    const r = arguments[0].getBoundingClientRect(); const at = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2);
    ...    return at !== null && arguments[0].contains(at);
    ...    ARGUMENTS    ${hide}
    Should Be True    ${top}    ${name} is covered by the panel's content.

Check Map Panels Wide
    [Arguments]    ${width}    ${height}    ${phone}
    ${is_mock}=    Is Mock Mode
    Open Map At Size    ${width}    ${height}    touch=${phone}
    IF    ${phone}
        Open Map Panel
        Verify Role Element Visible    button    /^Hide the (details panel|lists and layers)/
        Role Count Should Be    button    Map only    0    body
        RETURN
    END
    # Map first: both closed, no Map only.
    Verify Role Element Visible    button    Show the layers panel    exact=${True}    timeout=30
    ${find_tab}=    Wait For Role Element    button    Show the details panel    exact=${True}
    Role Count Should Be    button    Map only    0    body
    # #1235: Find and lists sits at the top right, just under the zoom buttons.
    ${f}=    Element Box    ${find_tab}
    ${zoom_out}=    Wait For Role Element    button    Zoom out    exact=${True}
    ${z}=    Element Box    ${zoom_out}
    Should Be True    ${f}[y] >= ${z}[bottom]    Find and lists is not under the zoom buttons.
    Should Be True    ${f}[y] < ${z}[bottom] + 24    Find and lists is far below the zoom buttons.

    Open Map Layers Panel
    Role Count Should Be    button    Map only    0    body
    Open Map Panel    What's happening
    ${left}=    Wait For Role Element    region    Map settings    exact=${True}
    ${right}=    Wait For Role Element    region    Details    exact=${True}

    # Map only: in the map's top row, outside both panels, clear of them.
    ${map_only}=    Wait For Role Element    button    Map only    exact=${True}
    Verify Role Element Visible    button    Map only    exact=${True}    within=[data-slot=ops-map-top]
    ${mo}=    Element Box    ${map_only}
    ${lb}=    Element Box    ${left}
    ${rb}=    Element Box    ${right}
    Should Be True    ${mo}[x] >= ${lb}[right]    Map only overlaps the layers panel.
    Should Be True    ${mo}[right] <= ${rb}[x]    Map only overlaps the details panel.

    # The details panel (What's happening and the lists open) is taller than the map: it scrolls.
    ${scrolls}=    Execute Javascript    return arguments[0].scrollHeight > arguments[0].clientHeight + 40;    ARGUMENTS    ${right}
    IF    ${is_mock}
        Should Be True    ${scrolls}    The details panel does not scroll.
    ELSE IF    not ${scrolls}
        Log    The live details panel is not taller than the map, so Hide is checked without scrolling.    WARN
    END
    Hide Should Stay At The Top Of    ${left}    Hide the layers panel
    Hide Should Stay At The Top Of    ${right}    Hide the details panel

    Click Element    ${map_only}
    Verify Role Element Hidden    region    Map settings    exact=${True}
    Verify Role Element Hidden    region    Details    exact=${True}
    Role Count Should Be    button    Map only    0    body
    Verify Role Element Focused    button    Show the details panel    exact=${True}

Check Map Panels One At A Time
    [Arguments]    ${width}    ${height}
    Open Map At Size    ${width}    ${height}    touch=${False}
    Open Map Panel
    Verify Role Element Visible    button    /^Hide the (details panel|lists and layers)/
    Role Count Should Be    button    Map only    0    body
    IF    ${width} >= 1024
        Open Map Layers Panel
        Verify Role Element Visible    region    Map settings    exact=${True}
        Verify Role Element Hidden    region    Details    exact=${True}
        Role Count Should Be    button    Map only    0    body
    END

# ==============================================================================
# map-past-positions
# ==============================================================================
Positions Asked
    ${asked}=    Get Captured Fetch Requests    /operations/map/positions
    Should Not Be Empty    ${asked}    No past positions were asked for yet.
    RETURN    ${asked}

Check Past Positions On The Time Slider
    [Arguments]    ${width}    ${height}
    Open Map At Size    ${width}    ${height}    protected/map?layers=assets.vehicles    touch=${False}    runtime_monitors=${True}
    ${wide}=    Evaluate    int($width) >= 1024
    IF    ${wide}
        ${bar_css}=    Set Variable    [data-slot=ops-map-top] [data-slot=ops-time-bar]
        Wait Until Element Is Visible    css:${bar_css}    timeout=30s
        ${bar}=    Get WebElement    css:${bar_css}
        # #1375: with the panels closed the bar is wide, so the track has room for 72 hours.
        ${b}=    Element Box    ${bar}
        Should Be True    ${b}[width] >= 900    The time bar is ${b}[width]px wide.
        ${track}=    Wait For Role Element    slider    /Time/    within=${bar}
        ${t}=    Element Box    ${track}
        Should Be True    ${t}[width] >= 500    The time track is ${t}[width]px wide.
        # ...and it stays clear of the Layers tab and the Map / Satellite switch.
        ${tabs}=    Count Role Elements    button    Show the layers panel    exact=${True}
        IF    ${tabs} > 0
            ${tab}=    Wait For Role Element    button    Show the layers panel    exact=${True}
            ${o}=    Element Box    ${tab}
            Boxes Should Be Apart    ${b}    ${o}    The time bar and the Layers tab
        END
        ${groups}=    Count Role Elements    group    Base map
        IF    ${groups} > 0
            ${base}=    Wait For Role Element    group    Base map
            ${o}=    Element Box    ${base}
            Boxes Should Be Apart    ${b}    ${o}    The time bar and the Base map switch
        END
    ELSE
        Click Role Element    button    Time: Now. Change the time    timeout=30
        ${bar_css}=    Set Variable    [data-slot=ops-time-sheet] [data-slot=ops-time-bar]
        Wait Until Element Is Visible    css:${bar_css}    timeout=15s
        ${bar}=    Get WebElement    css:${bar_css}
    END
    ${slider}=    Wait For Role Element    slider    /Time/    within=${bar}
    Attribute Should Match    ${slider}    aria-valuetext    ^Now \\(\\d{2} \\w{3} \\d{4} \\d{4}Z\\)$

    # Three hours back.
    Clear Runtime Monitors
    Set Slider Value    ${slider}    21
    Attribute Should Match    ${slider}    aria-valuetext    as it was$
    ${note}=    Wait For Role Element    status    within=${bar}
    Wait Until Keyword Succeeds    15s    250ms    Element Text Should Match
    ...    ${note}    ^Vehicles and people: where they were at .*Z\\. Now goes back to live\\.$
    ${asked}=    Wait Until Keyword Succeeds    15s    250ms    Positions Asked
    ${hours_back}=    Execute Javascript
    ...    const at = new URL(arguments[0], location.href).searchParams.get('at') || ''; return (Date.now() - Date.parse(at)) / 3600000;
    ...    ARGUMENTS    ${asked}[-1][url]
    Should Be True    3 <= ${hours_back} < 4    The positions asked for are ${hours_back} hours back.
    # No sideways scroll at any size with the note under the slider.
    ${fits}=    Execute Javascript    return document.documentElement.scrollWidth <= window.innerWidth;
    Should Be True    ${fits}    The page scrolls sideways with the note under the slider.

    Click Role Element    button    Now    exact=${True}    within=${bar}
    Attribute Should Match    ${slider}    aria-valuetext    ^Now \\(\\d{2} \\w{3} \\d{4} \\d{4}Z\\)$
    Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    status    ${NONE}    0    ${bar}

# ==============================================================================
# map-people
# ==============================================================================
Check Person Card And Set Position
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Map At Size    1440    900    protected/map?focus=person%3A701
        ${name}=    Set Variable    LCpl Ortiz, Daniel
    ELSE
        Open Map At Size    1440    900
        ${data}=    Live Ops Map Data
        ${people}=    Evaluate    $data.get('people') or []
        Skip If    not $data.get('canSeePeople') or not $people    The live account sees no people on the Operations map.
        ${name}=    Set Variable    ${people}[0][name]
        Goto E2E App    protected/map?focus=person%3A${people}[0][personId]
    END
    ${card}=    Wait For Role Element    region    Person: ${name}    exact=${True}    timeout=30
    IF    ${is_mock}
        Wait Until Element Contains    ${card}    Reported by lcpl.ortiz from a phone
        Wait Until Element Contains    ${card}    Billet: Motor T operator
        Wait Until Element Contains    ${card}    Driver of MTVR 7-ton (serial 512), mission M-26-0031
    ELSE IF    $people[0].get('billet')
        Wait Until Element Contains    ${card}    Billet: ${people}[0][billet]
    END
    Side Scroll Should Be At Most One Pixel
    Run Accessibility Audit    include_selector=[aria-label="Person: ${name}"]

    ${can_set}=    Count Role Elements    button    Set position    exact=${True}    within=${card}
    IF    not ${is_mock} and ${can_set} == 0
        Log    The live account may not set people's positions, so Set position is not checked.    WARN
        RETURN
    END
    Click Role Element    button    Set position    exact=${True}    within=${card}
    ${form}=    Wait For Role Element    form    Set the position of ${name}    exact=${True}    within=${card}
    ${where}=    Labelled Control    ${form}    Grid or latitude, longitude
    Input Text    ${where}    33.30, -117.35
    ${why}=    Labelled Control    ${form}    Why    exact=${True}
    Input Text    ${why}    Radio check from the patrol
    IF    ${is_mock}
        Click Role Element    button    Save position    within=${form}
        Wait Until Element Contains    ${card}    Set by hand by you: Radio check from the patrol
    ELSE
        # Live: cancelled (the position PUT is blocked as well).
        Click Role Element    button    Cancel    exact=${True}    within=${form}
        Verify Role Element Hidden    form    Set the position of ${name}    exact=${True}
    END

# ==============================================================================
# map-place-symbols
# ==============================================================================
Rendered Place
    [Documentation]    The made-up place as the WebGL map draws it: its symbols and dots (layer and SIDC), and whether the
    ...                symbol's image is in the map.
    ${r}=    Execute Javascript
    ...    const map = (window.__gladmMaps || []).slice(-1)[0];
    ...    if (!map || !map.getLayer('ops-places')) return {symbols: [], dots: [], image: false};
    ...    const id = 'place:' + arguments[0];
    ...    const features = (layers) => map.queryRenderedFeatures(undefined, {layers: layers.filter((l) => map.getLayer(l))}).filter((f) => f.properties.id === id).map((f) => ({layer: f.layer.id, sidc: f.properties.sidc}));
    ...    return {symbols: features(['ops-places', 'ops-live-places']), dots: features(['ops-points', 'ops-live-points']), image: map.hasImage('gladm-ms-' + arguments[1])};
    ...    ARGUMENTS    ${PLACE_ID}    ${PLACE_SIDC}
    RETURN    ${r}

Place Drawn Should Be
    [Documentation]    ${part} (symbols or dots) holds the place on ${layer} (or, with ${layer} empty, nothing).
    [Arguments]    ${part}    ${layer}
    ${r}=    Rendered Place
    IF    $layer == ''
        Should Be Empty    ${r}[${part}]    The place is still drawn as ${part}: ${r}[${part}]
    ELSE
        ${hit}=    Evaluate    {'layer': $layer, 'sidc': $PLACE_SIDC} in $r[$part]
        Should Be True    ${hit}    The place is not drawn on ${layer}: ${r}
    END

Place Dots Should Be Drawn
    ${r}=    Rendered Place
    Should Not Be Empty    ${r}[dots]    The place is not drawn as a dot yet.

Ops Places Layer Should Exist
    ${ok}=    Execute Javascript    const m = (window.__gladmMaps || []).slice(-1)[0]; return Boolean(m && m.getLayer('ops-places'));
    Should Be True    ${ok}

Check Place Military Symbol
    Open Map At Size    1440    900    protected/map?layers=places&bbox=33.29,-117.365,33.315,-117.34    touch=${False}
    ...    init_js=${TRACK_MAPS}
    Map Should Be Drawn
    Open Map Layers Panel
    # The page's own copy of /operations/map gets the airfield (MSW answers in its worker, so the page's fetch is wrapped).
    Execute Javascript
    ...    const place = {id: Number(arguments[0]), name: arguments[1], type: 'airfield', lat: Number(arguments[2]), lon: Number(arguments[3])};
    ...    const fetchMap = window.fetch.bind(window);
    ...    window.fetch = async (input, init) => { const response = await fetchMap(input, init); const url = typeof input === 'string' ? input : input instanceof URL ? input.href : input.url; if (!new URL(url, location.href).pathname.endsWith('/operations/map') || !response.ok) return response; return Response.json(Object.assign({}, await response.json(), {places: [place]}), {status: response.status}); };
    ...    ARGUMENTS    ${PLACE_ID}    ${PLACE_NAME}    ${PLACE_LAT}    ${PLACE_LON}
    Click Role Element    button    Refresh the map    exact=${True}
    ${key}=    Wait Until Keyword Succeeds    30s    500ms    Asset Key Should Show
    ${symbols}=    Wait For Role Element    radiogroup    Symbols    within=${key}
    Click Role Element    radio    Pictures    exact=${True}    within=${symbols}
    Wait Until Keyword Succeeds    15s    250ms    Ops Places Layer Should Exist
    Jump Map To    ${PLACE_LON}    ${PLACE_LAT}    16
    Wait Until Keyword Succeeds    15s    250ms    Place Dots Should Be Drawn
    Place Drawn Should Be    symbols    ${EMPTY}

    Click Role Element    radio    Military symbols (2525)    exact=${True}    within=${symbols}
    Wait Until Keyword Succeeds    15s    250ms    Place Drawn Should Be    symbols    ops-places
    ${r}=    Rendered Place
    Should Be True    ${r}[image]    The military symbol's image is not in the map.
    Place Drawn Should Be    dots    ${EMPTY}

    # Picking the actual icon exercises the live/selected source.
    ${at}=    Execute Javascript
    ...    const map = (window.__gladmMaps || []).slice(-1)[0]; const p = map.project([Number(arguments[0]), Number(arguments[1])]); const b = map.getCanvas().getBoundingClientRect();
    ...    return {x: b.left + p.x, y: b.top + p.y};
    ...    ARGUMENTS    ${PLACE_LON}    ${PLACE_LAT}
    Mouse Click At Point    ${at}[x]    ${at}[y]
    Verify Role Element Visible    region    Place: ${PLACE_NAME}    exact=${True}
    Wait Until Keyword Succeeds    15s    250ms    Place Drawn Should Be    symbols    ops-live-places
    Place Drawn Should Be    dots    ${EMPTY}

    Click Role Element    radio    Pictures    exact=${True}    within=${symbols}
    Wait Until Keyword Succeeds    15s    250ms    Place Drawn Should Be    symbols    ${EMPTY}
    Wait Until Keyword Succeeds    15s    250ms    Place Drawn Should Be    dots    ops-live-points

# ==============================================================================
# map-plan (mock only)
# ==============================================================================
Check Plan Moves From The Map
    [Arguments]    ${width}    ${height}    ${phone}
    Open Map At Size    ${width}    ${height}    touch=${phone}
    IF    ${phone}
        # Open the sheet, then its List tab, where Plan moves sits.
        Open Map Panel
        ${show}=    Wait For Role Element    radiogroup    Show    exact=${True}    within=[data-slot=ops-sheet]
        Click Role Element    radio    List    exact=${True}    within=${show}
    END
    Open Map Panel    Plan moves
    ${panel}=    Wait For Role Element    region    Plan moves    exact=${True}
    Verify Role Element Visible    button    Draw a box    within=${panel}
    Click Role Element    button    Choose from the list    within=${panel}
    ${first}=    Wait For Role Element    checkbox    within=${panel}
    Wait Until Element Contains    ${panel}    It needs a pickup and a delivery grid.
    ${on}=    Is Checked    ${first}
    IF    not ${on}    Click Element    ${first}
    Click Role Element    button    /^Check \\d+ moves?$/    within=${panel}
    Verify Role Element Visible    region    Ready to plan?    within=${panel}
    Click Role Element    button    /^Plan \\d+ moves?$/    within=${panel}
    ${card}=    Wait For Role Element    region    The plan    exact=${True}    within=${panel}    timeout=30
    Wait Until Element Contains    ${card}    Moves planned
    Verify Role Element Visible    link    Open the full plan    within=${card}
    Click Role Element    button    /^Accept: make \\d+ missions?$/    within=${card}
    ${dialog}=    Wait For Role Element    alertdialog    Accept this plan?
    Verify Role Element Visible    list    Missions to create    within=${dialog}
    Click Role Element    button    /^Create \\d+ missions?$/    within=${dialog}
    Wait Until Element Contains    ${panel}    The trips show on the map as planned trips.    timeout=30s

# ==============================================================================
# map-route-from-here-1331
# ==============================================================================
Check Route From Here Puts The Place In A
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Map At Size    1440    900    protected/map?focus=place%3A5    fixed_map_tiles=${True}
    ELSE
        Open Map At Size    1440    900
        ${data}=    Live Ops Map Data
        ${places}=    Evaluate    $data.get('places') or []
        Skip If    not $places    The live Operations map lists no place near the unit.
        Goto E2E App    protected/map?focus=place%3A${places}[0][id]
    END
    Wait Until Element Is Visible    css:[data-slot="ops-point-card"]    timeout=60s
    ${card}=    Get WebElement    css:[data-slot="ops-point-card"]
    ${heading}=    Wait For Role Element    heading    level=2    within=${card}
    ${name}=    Get Text    ${heading}
    ${name}=    Strip String    ${name}
    Click Role Element    link    Route from here    within=${card}
    ${url}=    Wait For Url Pattern    /protected/route-planner\\?
    ${from}=    Evaluate    urllib.parse.parse_qs(urllib.parse.urlparse($url).query).get('from', [''])[0]    modules=urllib.parse
    Should Be Equal    ${from}    ${name}
    # The trip's From box (A) by its name: the map's base-map picker is a combobox too.
    ${a}=    Wait For Role Element    combobox    From    exact=${True}
    Field Value Should Be    ${a}    ${name}
    ${value}=    Field Value    ${a}
    Should Not Be Equal    ${value}    map

# ==============================================================================
# map-sea-depth
# ==============================================================================
Depth On Map
    ${d}=    Execute Javascript
    ...    const map = (window.__gladmMaps || []).slice(-1)[0];
    ...    if (!map) return {layers: [], loaded: false};
    ...    const ids = map.getStyle().layers.map((l) => l.id);
    ...    const loaded = map.getSource('gladm-depth-bands') ? map.isSourceLoaded('gladm-depth-bands') : false;
    ...    return {layers: ids.filter((id) => id.startsWith('gladm-depth')), loaded: loaded};
    RETURN    ${d}

Depth Layers Should Be
    [Arguments]    @{expected}
    ${d}=    Depth On Map
    Lists Should Be Equal    ${d}[layers]    ${expected}

Depth Layers Should Contain
    [Arguments]    ${layer}
    ${d}=    Depth On Map
    Should Contain    ${d}[layers]    ${layer}

Depth Bands Should Be Loaded
    ${d}=    Depth On Map
    Should Be True    ${d}[loaded]    The depth bands' tiles have not loaded.

Element Should Be On Screen Across
    [Arguments]    ${element}    ${width}
    ${box}=    Element Box    ${element}
    Should Be True    ${box}[x] >= -1    The element starts left of the screen.
    Should Be True    ${box}[right] <= int(${width}) + 1    The element ends past the ${width}px screen.

Shown
    [Arguments]    ${role}    ${name}
    ${n}=    Count Role Elements    ${role}    ${name}    exact=${True}
    RETURN    ${n > 0}

Sea Depth Row Or A Way To It Should Show
    ${n}=    Execute Javascript
    ...    return [...document.querySelectorAll('button, input, [role=checkbox], [role=radio]')].filter((el) => el.getClientRects().length > 0 && /^(Sea depth|Show the layers panel|Show the lists and layers|Layers|Open Grids and reference)$/.test((el.getAttribute('aria-label') || el.textContent || (el.labels && el.labels[0] ? el.labels[0].textContent : '') || '').trim())).length;
    Should Be True    ${n} > 0    Neither the Sea depth row nor a way to it is shown yet.

Open Sea Depth Row
    [Documentation]    Layers in the layer panel (desktop: its tab; phone and tablet: Lists and layers › Layers); layer
    ...                groups start folded, so Grids and reference is opened. Returns the Sea depth row's checkbox.
    Wait Until Keyword Succeeds    30s    500ms    Sea Depth Row Or A Way To It Should Show
    ${row}=    Shown    checkbox    Sea depth
    IF    not ${row}
        ${tab}=    Shown    button    Show the layers panel
        IF    ${tab}
            Click Role Element    button    Show the layers panel    exact=${True}
        ELSE
            ${sheet}=    Shown    button    Show the lists and layers
            IF    ${sheet}    Click Role Element    button    Show the lists and layers    exact=${True}
            Click Map Sheet Tab    Layers
        END
    END
    ${row}=    Run Keyword And Return Status    Verify Role Element Visible    checkbox    Sea depth    exact=${True}    timeout=2
    IF    not ${row}    Click Role Element    button    Open Grids and reference    exact=${True}
    ${box}=    Wait For Role Element    checkbox    Sea depth    exact=${True}
    Scroll Element Into View    ${box}
    RETURN    ${box}

Check Sea Depth Layer
    [Arguments]    ${width}    ${height}
    Open Map At Size    ${width}    ${height}    protected/map?bbox=${SUBIC}    init_js=${SEA_DEPTH_SEED}
    Map Should Be Drawn    60s
    ${row}=    Open Sea Depth Row
    # Off by default: nothing drawn, no key.
    Verify Role Element Visible    checkbox    Sea depth    exact=${True}    checked=${False}
    Depth Layers Should Be
    Click Element    ${row}
    Verify Role Element Visible    checkbox    Sea depth    exact=${True}    checked=${True}
    ${key_css}=    Set Variable    [data-slot="ops-layer"][data-layer="grid.depth"] [data-slot="depth-key"]
    Wait Until Element Is Visible    css:${key_css}    timeout=15s
    ${key}=    Get WebElement    css:${key_css}
    Verify Role Element Attached    img    /Lighter blue is shallower: 0-5 m, 5-10 m/    within=${key}
    Wait Until Element Contains    ${key}    ${DEPTH_CREDIT}
    # Drawn from the archives: bands and lines, the bands' tiles loaded, the credit in the map's credits.
    Wait Until Keyword Succeeds    30s    500ms    Depth Layers Should Be    gladm-depth-bands    gladm-depth-lines
    Wait Until Keyword Succeeds    30s    500ms    Depth Bands Should Be Loaded
    Verify Element Contains Text    .maplibregl-ctrl-attrib    not for navigation
    # The address keeps it (a link opens the map with sea depth on).
    Wait For Url Pattern    layers\=[^&]*grid\\.depth
    Side Scroll Should Be At Most One Pixel
    Scroll Element Into View    ${key}
    Element Should Be On Screen Across    ${key}    ${width}
    Run Accessibility Audit    include_selector=[data-slot="ops-layer-tree"]
    Click Element    ${row}
    Wait Until Keyword Succeeds    15s    500ms    Depth Layers Should Be
    Verify Element Does Not Contain Text    .maplibregl-ctrl-attrib    not for navigation

Depth Requests And Errors Should Be None
    [Documentation]    No pmtiles code or archive asked for, no 404 from this site, no console error on this page.
    ${asked}=    Execute Javascript
    ...    const urls = performance.getEntriesByType('resource').map((e) => e.name).concat(((window.__gladmE2E || {}).fetches || []).map((f) => f.url));
    ...    return urls.filter((u) => /pmtiles|\\/map\\/tiles\\/[^/]+\\/archive/i.test(u));
    Should Be Empty    ${asked}    Sea depth files were asked for: ${asked}
    ${not_found}=    Execute Javascript
    ...    const same = (u) => { try { return new URL(u, location.href).origin === location.origin; } catch (e) { return false; } };
    ...    const fromFetch = (((window.__gladmE2E || {}).fetches) || []).filter((f) => f.status === 404 && same(f.url)).map((f) => f.url);
    ...    const fromLoads = performance.getEntriesByType('resource').filter((e) => e.responseStatus === 404 && same(e.name)).map((e) => e.name);
    ...    return fromFetch.concat(fromLoads);
    Should Be Empty    ${not_found}    Not found: ${not_found}
    ${errors}=    Get Runtime Errors
    Should Be Empty    ${errors}

Check Site Without Depth Data
    [Arguments]    ${width}    ${height}    ${touch}
    ${is_mock}=    Is Mock Mode
    # Sea depth in the address and remembered as on from another site.
    Open Map At Size    ${width}    ${height}    protected/map?layers=missions,grid.depth    touch=${touch}
    ...    init_js=${DEPTH_REMEMBERED}    runtime_monitors=${True}
    Map Should Be Drawn    60s
    ${tab}=    Shown    button    Show the layers panel
    IF    ${tab}
        Click Role Element    button    Show the layers panel    exact=${True}
    ELSE
        ${sheet}=    Shown    button    Show the lists and layers
        IF    ${sheet}
            Click Role Element    button    Show the lists and layers    exact=${True}
            Click Map Sheet Tab    Layers
        END
    END
    # Layer groups start folded (feedback #63).
    Click Role Element    button    Open Grids and reference    exact=${True}
    Verify Role Element Visible    checkbox    MGRS grid    exact=${True}
    ${depth}=    Count Role Elements    checkbox    Sea depth    exact=${True}
    Skip If    not ${is_mock} and ${depth} > 0    The live site serves sea depth data, so it is not a site without depth data.
    Should Be Equal As Integers    ${depth}    0    A Sea depth row shows on a site without depth data.
    Css Count Should Be    [data-slot="ops-layer"][data-layer="grid.depth"]    0
    Css Count Should Be    [data-slot="depth-key"]    0
    # The group is all on with the grid alone: the row it does not show does not count. (Live: not saved.)
    Click Role Element    checkbox    MGRS grid    exact=${True}
    Verify Role Element Visible    checkbox    Grids and reference    exact=${True}    checked=${True}
    Depth Requests And Errors Should Be None

    # Another map: no Sea depth button, no key (the mock's move plan 9101).
    IF    not ${is_mock}
        Log    The other map (the mock's move plan 9101) is checked in mock mode only.
        RETURN
    END
    Goto E2E App    protected/plans/move/9101?tab=map
    Wait Until Element Is Visible    css:[data-slot="gladm-map-canvas"]    timeout=60s
    Sleep    3s
    Role Count Should Be    button    Sea depth    0    body
    Css Count Should Be    [data-slot="depth-key"]    0
    Depth Requests And Errors Should Be None

Check Plan Map Sea Depth Button
    [Arguments]    ${width}    ${height}
    Open Map At Size    ${width}    ${height}    protected/plans/move/9101?tab=map    init_js=${SEA_DEPTH_SEED}
    ...    what=the move plan
    ${button}=    Wait For Role Element    button    Sea depth    exact=${True}    timeout=30
    Attribute Should Become    ${button}    aria-pressed    false
    Element Should Be On Screen Across    ${button}    ${width}
    Click Element    ${button}
    Attribute Should Become    ${button}    aria-pressed    true
    ${key_css}=    Set Variable    [data-slot="gladm-map-canvas"] [data-slot="depth-key"]
    Wait Until Element Is Visible    css:${key_css}    timeout=15s
    ${key}=    Get WebElement    css:${key_css}
    Wait Until Element Contains    ${key}    ${DEPTH_CREDIT}
    Wait Until Keyword Succeeds    30s    500ms    Depth Layers Should Contain    gladm-depth-bands
    Side Scroll Should Be At Most One Pixel
    Element Should Be On Screen Across    ${key}    ${width}
    Run Accessibility Audit    include_selector=[data-slot="gladm-map-canvas"]
    # Remembered: a reload opens with sea depth on.
    Reload Page
    Wait For App Shell
    ${button}=    Wait For Role Element    button    Sea depth    exact=${True}    timeout=30
    Attribute Should Become    ${button}    aria-pressed    true    timeout=30s
    Click Element    ${button}
    Wait Until Keyword Succeeds    15s    500ms    Depth Layers Should Be

# ==============================================================================
# map-sources (mock only)
# ==============================================================================
Check Map Sources
    [Arguments]    ${width}    ${height}
    Open Sized    protected/admin/system/mapSources    ${width}    ${height}    touch=${False}    theme=light
    ...    extra_roles=${SYSTEM_SUPPORT}
    Verify Role Element Visible    heading    Map sources    exact=${True}    level=1
    ${osm}=    Wait For Role Element    region    OpenStreetMap    exact=${True}
    Wait Until Element Contains    ${osm}    Default
    ${imagery}=    Wait For Role Element    region    Base imagery (GeoServer)    exact=${True}
    Wait Until Element Contains    ${imagery}    X-API-Key
    Run Accessibility Audit    include_selector=main
    Page Should Not Scroll Sideways

    Click Role Element    button    Add map source    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Add a map source    exact=${True}
    Verify Role Element Visible    button    /GeoServer WMTS/    within=${dialog}
    Run Accessibility Audit    include_selector=[role="dialog"]

    Click Role Element    button    /Local tile server \\(XYZ\\)/    within=${dialog}
    Click Role Element    button    Test connection    exact=${True}    within=${dialog}
    Scope Text Should Match    ${dialog}    Connected: tile
    Run Accessibility Audit    include_selector=[role="dialog"]

    Fill Role Element    textbox    /Address/    https://untrusted.example.mil/{z}/{x}/{y}.png    within=${dialog}
    Click Role Element    button    Test connection    exact=${True}    within=${dialog}
    ${alert}=    Wait For Role Element    alert    within=${dialog}
    Wait Until Element Contains    ${alert}    TLS certificate not trusted

# ==============================================================================
# map-utilities
# ==============================================================================
Card Audit Should Pass
    [Arguments]    ${card}
    ${label}=    Get Element Attribute    ${card}    aria-label
    IF    $label
        Run Accessibility Audit    include_selector=[aria-label="${label}"]
    ELSE
        Run Accessibility Audit    include_selector=[data-slot="ops-point-card"], main
    END

Check Utilities Cards
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Map At Size    ${width}    ${height}    protected/map?layers=utilities&focus=utsite%3A959000003    touch=${False}
        ${card}=    Wait For Role Element    region    Utilities site, planned: Site Rain    exact=${True}    timeout=30
        Wait Until Element Contains    ${card}    Planned, not sent out yet
        Scope Text Should Match    ${card}    Not sent out, but the operation started
        Wait Until Element Contains    ${card}    Op Venom Power (OVS-PRAC-0002): Running
        ${site}=    Wait For Role Element    link    Open Site Rain    exact=${True}
        Attribute Should Match    ${site}    href    /protected/utilities/operations/959000002/sites/959000003
        ${op}=    Wait For Role Element    link    Open Op Venom Power    exact=${True}
        Attribute Should Match    ${op}    href    /protected/utilities/operations/959000002(\\?|$)
    ELSE
        Open Map At Size    ${width}    ${height}    protected/map?layers=utilities    touch=${False}
        ${data}=    Live Ops Map Data
        ${sites}=    Evaluate    ($data.get('utilities') or {}).get('sites') or []
        ${requests}=    Evaluate    ($data.get('utilities') or {}).get('requests') or []
        Skip If    not $sites    The live Operations map shows no utilities site.
        ${s}=    Set Variable    ${sites}[0]
        Goto E2E App    protected/map?layers=utilities&focus=utsite%3A${s}[id]
        ${card}=    Wait For Role Element    region    /^Utilities site, /    timeout=30
        Wait Until Element Contains    ${card}    ${s}[name]
        ${site}=    Wait For Role Element    link    Open ${s}[name]    exact=${True}
        Attribute Should Match    ${site}    href    /protected/utilities/operations/${s}[operationId]/sites/${s}[id]
        ${op}=    Wait For Role Element    link    Open ${s}[operationName]    exact=${True}
        Attribute Should Match    ${op}    href    /protected/utilities/operations/${s}[operationId](\\?|$)
    END
    Side Scroll Should Be At Most One Pixel
    Card Audit Should Pass    ${card}

    IF    ${is_mock}
        Goto E2E App    protected/map?layers=utilities&focus=utreq%3A959000001
        ${req}=    Wait For Role Element    region    Utilities request: UVS-PRAC-0001 at Camp Horno    exact=${True}    timeout=30
        Wait Until Element Contains    ${req}    Waiting for an answer
        ${open}=    Wait For Role Element    link    Open UVS-PRAC-0001    exact=${True}
        Attribute Should Match    ${open}    href    /protected/utilities/requests/959000001
    ELSE IF    not $requests
        Log    The live Operations map shows no utilities request, so a request's card is not checked.    WARN
    ELSE
        ${q}=    Set Variable    ${requests}[0]
        Goto E2E App    protected/map?layers=utilities&focus=utreq%3A${q}[id]
        ${req}=    Wait For Role Element    region    /^Utilities request: /    timeout=30
        IF    $q.get('number')
            ${open}=    Wait For Role Element    link    Open ${q}[number]    exact=${True}
            Attribute Should Match    ${open}    href    /protected/utilities/requests/${q}[id]
        END
    END

Check Utilities Layer Row
    ${is_mock}=    Is Mock Mode
    Open Map At Size    1440    900    protected/map?layers=utilities
    Map Should Be Drawn
    # The panel starts closed behind its Layers tab (desktop); layer groups start folded (feedback #63).
    Click Role Element    button    Show the layers panel    exact=${True}
    Click Role Element    button    Open Operations    exact=${True}
    ${shown}=    Run Keyword And Return Status    Wait Until Element Is Visible
    ...    css:[data-slot="ops-layer"][data-layer="utilities"]    timeout=30s
    Skip If    not ${is_mock} and not ${shown}    The live account is not offered the Utilities layer.
    ${row}=    Get WebElement    css:[data-slot="ops-layer"][data-layer="utilities"]
    Verify Role Element Visible    checkbox    Utilities    exact=${True}    within=${row}    checked=${True}
    ${ring}=    Execute Javascript    return document.body.textContent.includes('Ring: site planned, not sent out yet');
    Should Be True    ${ring}    The legend does not say what the ring means in words.
    # Off and on again (live: the saved layer choice is blocked, not saved).
    Click Role Element    checkbox    Utilities    exact=${True}    within=${row}
    Verify Role Element Visible    checkbox    Utilities    exact=${True}    within=${row}    checked=${False}
    Click Role Element    checkbox    Utilities    exact=${True}    within=${row}
    Verify Role Element Visible    checkbox    Utilities    exact=${True}    within=${row}    checked=${True}

# ==============================================================================
# map-zoom-count (mock only)
# ==============================================================================
Count Lot
    [Documentation]    What the map shows of the main lot (40 trucks: 36 in rows and 4 at one spot) right now.
    ${c}=    Run Long Async Script    30 seconds
    ...    const done = arguments[arguments.length - 1]; const mainLot = 40;
    ...    const map = (window.__gladmMaps || []).slice(-1)[0];
    ...    if (!map) { done({total: 0, markers: 0, inClusters: 0, missing: ['no map'], sameSpotPlaces: 0}); return; }
    ...    const lotId = (id) => { const n = Number(String(id).replace('asset:', '')); return n >= 970000 && n < 970000 + mainLot; };
    ...    (async () => {
    ...    const shown = new Set();
    ...    for (const f of map.queryRenderedFeatures(undefined, {layers: ['ops-assets', 'ops-live-assets']})) { if (lotId(f.properties.id)) shown.add(String(f.properties.id)); }
    ...    const inClusters = new Set(); const seen = new Set();
    ...    for (const c of map.queryRenderedFeatures(undefined, {layers: ['ops-clusters']})) { const id = Number(c.properties.cluster_id); if (seen.has(id)) continue; seen.add(id); for (const leaf of await map.getSource('ops-points').getClusterLeaves(id, Number.POSITIVE_INFINITY, 0)) { if (lotId(leaf.properties.id)) inClusters.add(String(leaf.properties.id)); } }
    ...    const all = [...(await map.getSource('ops-points').getData()).features, ...(await map.getSource('ops-live').getData()).features].filter((f) => lotId(f.properties.id));
    ...    const missing = all.map((f) => String(f.properties.id)).filter((id) => !shown.has(id) && !inClusters.has(id));
    ...    const z = map.getZoom(); const band = [0, 13, 15, 16, 17, 18].filter((b) => z >= b).length - 1;
    ...    const same = all.filter((f) => { const n = Number(String(f.properties.id).replace('asset:', '')); return n >= 970036 && n < 970040; });
    ...    const places = new Set(same.map((f) => JSON.stringify(f.properties['o' + band] ?? null)));
    ...    return {total: all.length, markers: shown.size, inClusters: inClusters.size, missing: missing.slice(0, 8), sameSpotPlaces: places.size};
    ...    })().then(done, (e) => done({total: -1, markers: 0, inClusters: 0, missing: [String(e)], sameSpotPlaces: 0}));
    RETURN    ${c}

Lot Total Should Be
    [Arguments]    ${expected}
    ${c}=    Count Lot
    Should Be Equal As Integers    ${c}[total]    ${expected}

Every Truck Should Show
    [Arguments]    ${zoom}
    ${c}=    Count Lot
    ${seen}=    Evaluate    $c['markers'] + $c['inClusters']
    Should Be True    ${seen} == 40 and not $c['missing']
    ...    Zoom ${zoom}: ${seen}/${c}[total] of the lot shown as a marker or in a cluster, missing ${c}[missing].
    RETURN    ${c}

Watch Missing Images
    ${ok}=    Execute Javascript
    ...    const map = (window.__gladmMaps || []).slice(-1)[0];
    ...    if (!map || !map.getSource('ops-points')) return false;
    ...    if (!window.__missing) { window.__missing = []; map.on('styleimagemissing', (e) => { if (e.id.startsWith('gladm-')) window.__missing.push(e.id); }); }
    ...    return true;
    Should Be True    ${ok}    The map has no ops-points source yet.

Check Every Truck Shows At Every Zoom
    [Arguments]    ${width}    ${height}
    Open Map At Size    ${width}    ${height}    protected/map?bbox=${LOT_BBOX}    init_js=${VEHICLE_LOT_SEED}
    Map Should Be Drawn
    # Our images reported missing (the map asks the resolver first, so none should be).
    Wait Until Keyword Succeeds    30s    500ms    Watch Missing Images
    Wait Until Keyword Succeeds    20s    500ms    Lot Total Should Be    40
    FOR    ${i}    IN RANGE    21
        ${zoom}=    Evaluate    8 + ${i} * 0.5
        Jump Map To    ${LOT_LON}    ${LOT_LAT}    ${zoom}
        ${c}=    Wait Until Keyword Succeeds    10s    250ms    Every Truck Should Show    ${zoom}
        IF    ${c}[inClusters] == 0
            # All shown as markers: the four at one spot are drawn apart, not on top of each other.
            Should Be Equal As Integers    ${c}[sameSpotPlaces]    4    Zoom ${zoom}: the four trucks at one spot overlap.
        END
    END
    ${missing}=    Execute Javascript    return window.__missing || [];
    Should Be Empty    ${missing}    Images of ours the map had to draw without: ${missing}

# ==============================================================================
# overlay-header-clear
# ==============================================================================
Overlay Header Should Be Clear
    [Documentation]    Every line box of the overlay's title and description against every top-right button (Send
    ...                feedback, Expand, Close): none overlaps, and Send feedback and Close are apart.
    [Arguments]    ${overlay}    ${label}
    ${feedback}=    Execute Javascript    return arguments[0].querySelector('[data-slot="overlay-feedback"]');    ARGUMENTS    ${overlay}
    Should Not Be Equal    ${feedback}    ${None}    ${label}: no Send feedback button.
    Wait Until Element Is Visible    ${feedback}    timeout=10s
    # The resting layout, not a frame of the entrance, with the web fonts in.
    Settle Animations
    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1]; document.fonts.ready.then(() => done(true));
    ${clashes}=    Execute Javascript
    ...    const root = arguments[0];
    ...    const fb = root.querySelector('[data-slot="overlay-feedback"]');
    ...    const buttons = Array.from(fb && fb.parentElement ? fb.parentElement.children : []).filter((el) => el instanceof HTMLElement && el.offsetParent !== null).map((el) => ({name: el.getAttribute('aria-label') || '', box: el.getBoundingClientRect()}));
    ...    const ids = [root.getAttribute('aria-labelledby'), root.getAttribute('aria-describedby')].filter(Boolean);
    ...    const out = [];
    ...    for (const id of ids) { const text = document.getElementById(id); if (!text) continue; const range = document.createRange(); range.selectNodeContents(text); for (const line of Array.from(range.getClientRects())) { if (line.width === 0 || line.height === 0) continue; for (const b of buttons) { const r = b.box; if (line.x < r.x + r.width && r.x < line.right && line.y < r.y + r.height && r.y < line.bottom) out.push(b.name + ' over "' + (text.textContent || '').slice(0, 40) + '"'); } } }
    ...    return out;
    ...    ARGUMENTS    ${overlay}
    Should Be Empty    ${clashes}    ${label}: ${clashes}
    # The buttons do not overlap each other (both boxes from the same frame).
    ${close}=    Wait For Role Element    button    Close    exact=${True}    within=${overlay}
    Wait Until Element Is Visible    ${close}    timeout=10s
    ${apart}=    Execute Javascript
    ...    const a = arguments[0].getBoundingClientRect(); const b = arguments[1].getBoundingClientRect();
    ...    return !(a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height);
    ...    ARGUMENTS    ${feedback}    ${close}
    Should Be True    ${apart}    ${label}: Send feedback and Close overlap.

Check Overlay Headers Clear
    [Arguments]    ${width}    ${height}    ${theme}
    Open Sized    protected/requests    ${width}    ${height}    theme=${theme}
    Skip If Live Page Denied    Requests
    # A centred dialog (full screen on phones): Requests > Save this view… (closed with Escape, nothing saved).
    Click Role Element    button    Save this view…    exact=${True}    within=main
    ${dialog}=    Wait For Role Element    dialog    Save this view    exact=${True}
    Overlay Header Should Be Clear    ${dialog}    ${width} ${theme} Save this view
    Press Key Combo    Escape
    Verify Role Element Hidden    dialog    Save this view    exact=${True}
    # A side panel: Account menu > Display settings.
    Open Account Menu
    Click Role Element    menuitem    Display settings    exact=${True}
    ${panel}=    Wait For Role Element    dialog    Display settings    exact=${True}
    Overlay Header Should Be Clear    ${panel}    ${width} ${theme} Display settings
