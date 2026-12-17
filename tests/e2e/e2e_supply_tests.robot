*** Settings ***
Documentation     WP-10 Supply, LOGSTAT, LogC2 and MEU (E2E Test Port Tracker, tag wp-10). Ported from gladm/ui/e2e:
...               - ammunition, fuel, gcss-service-requests, ground-troops, itemeyes, logc2-order-file, logc2-orders,
...                 logc2-task-org, logstat, logstat-catalog-details, logstat-resupply, logstat-runout, logstat-wp102,
...                 logstat-wp118, meu-resupply, meu-sustainment, miles-live-search, pipeline-source, supply-calculators,
...                 supply-calculators-invalid, supply-calculators-tcpt-menu
...               One test per Playwright test per size: the spec's sizes when it sets them (a spec that walks its sizes
...               in one test gets a test per size, Draft annexes aside: it resizes one plan's view), else 1440, and 390
...               too when the test has a phone branch. The steps the tests share are in resources/e2e_supply_steps.resource.
...               The journeys J18, J38, J39 and J70 (tests/journeys/j18_j38_j39_j70_supply_tests.robot) and J61-J63
...               (j61_j63_logc2_tests.robot) only open these pages and check their headings and tabs; these tests check
...               what the specs check and do not repeat the journeys' steps. The calculator LSR hand-off (WP-02) and the
...               COS class III / V calls of Future operations (WP-05/06) are not repeated here.
...               Live mode is read-only: pages, drawers, sheets, menus and dialogs are opened, walked and left with Cancel,
...               Escape or Keep before their write. Nothing is saved, created, submitted, uploaded or imported (LOGSTAT
...               uploads, LogC2 order files, CMR files), ordered, requested (an LSR or TMR is opened filled in, never
...               saved), counted, approved, ended or deleted, and no file is exported. Every live test blocks the writes of
...               these pages as a backstop (${SUPPLY_WRITES}, non-GET only) and ends by checking that the page tried none
...               (Supply Writes Should Not Have Been Tried). Live runs with the account's own roles and data (its unit,
...               its first DODIC, fuel place, LOGSTAT line, order or service request); a test skips when the account cannot
...               open the page or has no suitable record. Fixture values (A576, Las Pulgas, 1st DSB, STONE ANVIL, USS
...               Boxer, PRAC-SR-0001, 412 people, ...) are checked in mock mode only, and mock seeds, mock roles and the
...               pinned clocks are left out on live. POSTs let through on live because they save nothing: the Supply
...               calculators' sums and storage plan (POST /supply/cos/class3, /supply/cos/class5), the LSR LOGSTAT
...               suggests (POST /logstat/resupply/suggestion) and the POST searches (/logstat/definitions/search and
...               /match, /transportation-requests/search).
...               Mock-only (tag mock_only): tests whose point is a server write (requirements, priorities and approvals,
...               counts, task organization lines, orders received, resupply plans, targets, pipeline loads) or that need
...               the mock's role switch, presets or fixtures (ItemEyes roles, LogC2 presets, the data feeds pipeline, a
...               dispatcher, System Support, the mock's trip 8009).
...               Not ported: the journey and review pictures (J38, J39, J44, J45, J61, J62, J63, J70, J72, J77, J15, J32, J08,
...               the GT/ORD/TO/RESUPPLY/MEU review screenshots and the ORDFILE pictures) and the screenshot-only tests
...               (MEU sustainment and Resupply plan dark, the J44/J45/J61/J62/J63 guide tests, the LogC2 review tests).
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_records_steps.resource
Resource          ../../resources/e2e_reports_steps.resource
Resource          ../../resources/e2e_supply_steps.resource
Test Teardown     Run Keywords    Delete Created Records As Their Maker    AND    Close E2E Browser
Test Tags         e2e    e2e_supply    wp-10

*** Variables ***
${AMMO}                     protected/ammunition
${AMMO_REQ_REASON}          Adds, copies and imports ammunition requirements (POST /ammo/requirements...): server writes.
${AMMO_PRI_REASON}          The priorities board saves its draft as you go (PUT /ammo/board/{dodic}/draft), saves a priority list, sends back and approves allocations: server writes.
${AMMO_ASK_REASON}          Plays a drafter who may not approve (the mock's gladm-mock-ammo-approver) and asks for approval (a server write).
${AMMO_TWO_REASON}          Two planners on one draft (the mock plays the other one through gladm-mock-ammo-other-save); drafts are saved.
# Playwright's dragTo for an HTML5 draggable card: dragstart on the card, dragover and drop on the target, dragend.
${AMMO_DRAG_JS}             const src = arguments[0]; const dst = arguments[1]; const dt = new DataTransfer();
...                         const at = (el) => { const r = el.getBoundingClientRect(); return {clientX: r.x + r.width / 2, clientY: r.y + r.height / 2}; };
...                         const fire = (el, type) => el.dispatchEvent(new DragEvent(type, Object.assign({bubbles: true, cancelable: true, dataTransfer: dt}, at(el))));
...                         fire(src, 'dragstart'); fire(dst, 'dragenter'); fire(dst, 'dragover'); fire(dst, 'drop'); fire(src, 'dragend');
${GCSS_DISPATCHER_REASON}    Signs in as a dispatcher (the mock's role switch gladm.mock.roles) to be refused the page.
${GCSS_PANEL}                Supply and maintenance (GCSS-MC)
${GCSS_APPLY}                /apply|accept|overwrite|use gcss/i
${LOGSTAT}                  protected/logstat
${LOGSTAT_MAIN}             main#main-content
# An item card in the stock list (glossary terms and info tips open dialogs too: they carry a data-slot).
${LOGSTAT_ITEM_BUTTON}      main#main-content [data-slot="logstat-stock"] button[aria-haspopup="dialog"]:not([data-slot])
${LOGSTAT_MRE}              Meal, Ready-to-Eat
${LOGSTAT_JP8}              Fuel, Turbine, Aviation (JP-8)
${LOGSTAT_JP8_RE}           Fuel, Turbine, Aviation \\(JP-8\\)
${LOGSTAT_SSP_REASON}       Adds System Support to the mock user (gladm.mock.extraRoles) to be offered Edit in the catalog.
# logstat-wp102: the report read with Fuel Oil, Diesel's stoplights and run-out dates cleared, so it shows No target (mock).
${LOGSTAT_DIESEL_NO_TARGET}    (function () { const original = window.fetch.bind(window); window.fetch = async function (input, init) {
...                         const response = await original(input, init); const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
...                         if (!/\\/logstats\\/report\\b/.test(url) || !response.ok) { return response; } const rows = await response.clone().json();
...                         const out = rows.map((r) => r.commodityName === 'Fuel Oil, Diesel' ? Object.assign({}, r, { amountOnHandStatus: null, dosStatus: null, daysOfSupply: null, winchesterUpper: null, winchesterBasedOnAvg: null, winchesterLower: null }) : r);
...                         return new Response(JSON.stringify(out), { status: 200, headers: { 'Content-Type': 'application/json' } }); }; })();
# logstat-wp118: JP-8 at the battalion (unit 110): 3,000 on order for three days from now, and an open LSR for it (mock).
${LOGSTAT_JP8_ON_ORDER}     (function () { const name = 'Fuel, Turbine, Aviation (JP-8)'; const day = 86400000; const original = window.fetch.bind(window);
...                         window.fetch = async function (input, init) { const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
...                         if (/\\/logstat\\/resupply\\/open\\b/.test(url)) { return new Response(JSON.stringify([{ unitId: 110, commodityName: name, requestId: 9001, requestNumber: 'L261110-0003', status: 'Submitted', quantity: 3000 }]), { status: 200, headers: { 'Content-Type': 'application/json' } }); }
...                         const response = await original(input, init); if (!/\\/logstats\\/report\\b/.test(url) || !response.ok) { return response; }
...                         const rows = await response.clone().json();
...                         const out = rows.map((r) => r.commodityName === name && r.unitId === 110 ? Object.assign({}, r, { currentlyOnOrder: 3000, estimatedDeliveryDate: Date.now() + 3 * day }) : r);
...                         return new Response(JSON.stringify(out), { status: 200, headers: { 'Content-Type': 'application/json' } }); }; })();
${MEU_RESUPPLY_REASON}      Plans MEU resupply (POST /naval/args/{id}/resupply-plans saves the plan, listed under Resupply plans).
${MEU_FACTOR_REASON}        Changes a planning factor (PUT /naval/sustainment-factors/{id}), as System Support.
${MILES_DISPATCH_REASON}    Needs a trip that is out (the mock's trip 8009) to show its Dispatch in form; no such live trip is known.
${PIPELINE_REASON}          The mock's data feeds pipeline (gladm.mock.pipeline) as System Support (a mock role); stopping a load, taking in a file and publishing a version are server writes.
${PIPELINE_PORTS}           protected/admin/feeds/pipeline/demo_csv
# LogC2 (ground-troops, logc2-orders, logc2-task-org, logc2-order-file): midday at Twentynine Palms, a fixed day (mock
# only: the practice operation's times are relative to now).
${LOGC2_MIDDAY}             2026-10-20T19:00:00Z
${GT_PAGE}                  protected/logc2/ground-troops
${GT_HEADLINE}              1 of 3 covered. At risk: 1/92. No direct support: 2/92.
${GT_PLACED_SEED}           localStorage.setItem('gladm.mock.logc2', 'placed');
${ORD_LIST}                 protected/logc2/orders
${ORD_RECEIVE}              protected/logc2/orders/receive
${ORD_FRAGORD_02}           protected/logc2/orders/961000004
${ORD_OPORD_01}             protected/logc2/orders/961000001
${ORD_OPORD_02}             protected/logc2/orders/961000002
# The first look (Retry-After: 5 s) finds Gunny reading; the next one finds it done.
${ORD_AI_SEED}              localStorage.setItem('gladm.mock.logc2.aiDelayMs', '6000');
${TO_PAGE}                  protected/logc2/task-org
${TO_CLD}                   Combat Logistics Detachment 921
${TO_A3}                    CLB-92 A Co 3d Truck Platoon
${TO_SECTION}               CLR-92 GS Truck Co 2d Section
${TO_BRAVO}                 CLB-92 Bravo (Supply & Maint) Co
# Higher's practice orders (copied from gladm/ui src/modules/logc2/testing: PRACTICE_CLR_FRAGORD, PRACTICE_OPORD_ANNEXES).
${LOGC2_FRAGORD_TEXT}       ${CURDIR}/../../resources/testdata/practice-clr-fragord.txt
${LOGC2_OPORD_TEXT}         ${CURDIR}/../../resources/testdata/logc2/practice-opord-annexes.txt
${LOGC2_FILES_DIR}          ${OUTPUT DIR}${/}e2e-logc2-files
${GT_SEED_REASON}           Uses the mock's Ground troops presets (gladm.mock.logc2: units placed, no operation, no server update).
${ORD_RECEIVE_REASON}       Saves higher's order as a draft, asks Gunny, confirms fields and records it as received (server writes).
${ORD_GUNNY_REASON}         Asks Gunny to read an order (POST /logc2/orders/{id}/analyses, after saving the draft) with the mock's delays.
${ORD_VIEWER_REASON}        Plays a reader without the right to change the operation (mock preset gladm.mock.logc2.access).
${ORD_DRAFTS_REASON}        Drafts the annexes with a plan (POST /logc2/orders/{id}/products, a write).
${TO_CLOCK_REASON}          Pins the clock across a clock change against the mock's practice operation (fixture times).
${TO_WRITE_REASON}          Adds and ends task organization lines (POST /logc2/operations/{id}/task-org, PUT /logc2/task-org/{id}).
${TO_ANNEX_REASON}          Confirms lines drafted from Annex A (the mock preset gladm.mock.logc2.taskorg; a server write).
${TO_VIEWER_REASON}         Plays a reader without the right (mock preset gladm.mock.logc2.access).
${ORD_FILE_REASON}          Uploads an order file to be read and adds phases to the operation (LogC2 order files are never uploaded on live).
# itemeyes.spec.ts: the mock's ItemEyes roles (one per login, as the FSMAO-approved app), the practice CMR file and why
# every ItemEyes test is mock only.
${IE_REASON}            ItemEyes runs as mock roles (Responsible Officer, Supply Officer, CO, Inventory Marine ...) on the mock's practice CMRs; its steps save counts, packages, files and people.
${IE_RO}                ["GENERALUSER","RESPONSIBLEOFFICER"]
${IE_DISPATCHER}        ["GENERALUSER","DISPATCHER"]
${IE_SUPPLY}            ["GENERALUSER","SUPPLYOFFICER"]
${IE_CO}                ["GENERALUSER","COMMANDINGOFFICER"]
${IE_SUPPLY_AND_CO}     ["GENERALUSER","SUPPLYOFFICER","COMMANDINGOFFICER"]
${IE_OLDER_STAFF}       ["GENERALUSER","UNITSUPERVISOR"]
${IE_INVENTORY_MARINE}  ["GENERALUSER","INVENTORYMARINE"]
${IE_SUPPLY_AND_RO}     ["GENERALUSER","SUPPLYOFFICER","RESPONSIBLEOFFICER"]
# The practice CMR file GLADM ships (gladm/ui public/files/itemeyes), copied into the plugin's test data.
${IE_PRACTICE_CMR}      ${CURDIR}/../../resources/testdata/itemeyes/PRACTICE-CMR-CLB-92.csv
${IE_FILES_DIR}         ${OUTPUT DIR}${/}e2e-itemeyes-files
${IE_PACKAGE}           protected/itemeyes/package?inventory=963000005
${IE_HS_QUARTERLY}      Quarterly · CLB-92 H&S (prac)
${IE_LONG_LOGIN}        christopher.featherstonehaugh-wolfeschlegel.ctr

*** Test Cases ***
# ==============================================================================
# ammunition.spec.ts (ammunition planner slices 2-7, J39, #1167)
# ==============================================================================
Ammunition Dashboard At 1440
    [Documentation]    Live: the account's own unit's ammunition (skips when it lists no DODIC); the first DODIC's drawer
    ...                is read (Decide priorities and Add requirement are not pressed), the filter, By location and the
    ...                exercise filter only change the view. The mock's A576, Steel Knight 26 and shortfalls are checked in
    ...                mock mode only. J39's pictures are not ported.
    [Tags]    spec:ammunition
    Check Ammo Dashboard    1440    900

Ammunition Dashboard At 768
    [Tags]    spec:ammunition
    Check Ammo Dashboard    768    1024

Ammunition Dashboard At 390
    [Tags]    spec:ammunition
    Check Ammo Dashboard    390    844

Ammunition Dashboard At 844 By 390
    [Tags]    spec:ammunition
    Check Ammo Dashboard    844    390

Ammunition Requirements Add Copy And Import At 1440
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_REQ_REASON}
    Check Ammo Requirements    1440    900

Ammunition Requirements Add Copy And Import At 768
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_REQ_REASON}
    Check Ammo Requirements    768    1024

Ammunition Requirements Add Copy And Import At 390
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_REQ_REASON}
    Check Ammo Requirements    390    844

Ammunition Requirements Add Copy And Import At 844 By 390
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_REQ_REASON}
    Check Ammo Requirements    844    390

Ammunition Priorities Board Lists Allocations And Approval At 1440
    [Documentation]    The desktop reorders by drag (HTML5 drag events sent in the page), the smaller sizes by Move up.
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_PRI_REASON}
    Check Ammo Priorities    1440    900

Ammunition Priorities Board Lists Allocations And Approval At 768
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_PRI_REASON}
    Check Ammo Priorities    768    1024

Ammunition Priorities Board Lists Allocations And Approval At 390
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_PRI_REASON}
    Check Ammo Priorities    390    844

Ammunition Priorities Board Lists Allocations And Approval At 844 By 390
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_PRI_REASON}
    Check Ammo Priorities    844    390

Ammunition Ask For Approval At 1440
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_ASK_REASON}
    Check Ammo Ask For Approval    1440    900

Ammunition Ask For Approval At 768
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_ASK_REASON}
    Check Ammo Ask For Approval    768    1024

Ammunition Ask For Approval At 390
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_ASK_REASON}
    Check Ammo Ask For Approval    390    844

Ammunition Ask For Approval At 844 By 390
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_ASK_REASON}
    Check Ammo Ask For Approval    844    390

The Menu Lists Ammunition Under Supply At 1440
    [Documentation]    Live: skips when the account's rail has no Supply. The menu picture is not ported.
    [Tags]    spec:ammunition
    Check Ammo In Supply Menu

Two Planners On One Draft The Later Save Is Refused With Reload At 1440
    [Tags]    spec:ammunition    mock_only
    Require Mock Mode    ${AMMO_TWO_REASON}
    Check Ammo Two Planners

The Ammunition Unit Is Found By Typing Part Of Its Name At 1440
    [Tags]    spec:ammunition
    Check Ammo Unit Found By Typing

# ==============================================================================
# fuel.spec.ts (bulk fuel slices 3 and 4, J38)
# ==============================================================================
Bulk Fuel The Fuel Picture Filters Request Resupply And A Fuel Point On The Map At 1440
    [Documentation]    Live: the account's own fuel places (skips when it has none). Request resupply and Plan a run to
    ...                here only open a new LSR or TMR (nothing is saved); Update count's form is opened and cancelled. The
    ...                mock's places, counts and quantities (Las Pulgas, qty=8200, resupply=110403) are checked in mock
    ...                mode only. J38's pictures are not ported.
    [Tags]    spec:fuel
    Check Bulk Fuel Picture

Bulk Fuel Does Not Scroll Sideways At 1440
    [Documentation]    The spec walks 1440x900, 768x1024, 390x844 and 844x390 in one test, on desktop Chromium.
    [Tags]    spec:fuel
    Check Bulk Fuel Fits    1440    900

Bulk Fuel Does Not Scroll Sideways At 768
    [Tags]    spec:fuel
    Check Bulk Fuel Fits    768    1024

Bulk Fuel Does Not Scroll Sideways At 390
    [Tags]    spec:fuel
    Check Bulk Fuel Fits    390    844

Bulk Fuel Does Not Scroll Sideways At 844 By 390
    [Tags]    spec:fuel
    Check Bulk Fuel Fits    844    390

Bulk Fuel On A Phone Shows Cards Run Out First At 390
    [Tags]    spec:fuel
    Check Bulk Fuel Phone Cards

Count Fuel On A Phone From Today With The Keypad Save And Undo At 390
    [Documentation]    Live: the account's own fuel point (skips when Today offers no Count fuel); the keypad is walked
    ...                and the test stops before Save count (a count is a write). Mock: Save, Count saved and Undo.
    [Tags]    spec:fuel
    Check Count Fuel On A Phone

# ==============================================================================
# gcss-service-requests.spec.ts (R-001 slices R1-R4, J77)
# ==============================================================================
A Unit Page Shows GCSS-MC Beside GLADM And Its Open Service Requests At 1440
    [Documentation]    Live: the account's own unit (skips when its page has no GCSS-MC panel or no open service request).
    ...                The panel is read-only on every site; nothing on it is pressed but an SR card and the vehicle link.
    ...                The mock's 1st DSB figures (2 values differ, PRAC-SR-0001, Down 6 days) are checked in mock mode
    ...                only. J77's pictures are not ported.
    [Tags]    spec:gcss-service-requests
    Check Gcss Unit Panel    1440    900

A Unit Page Shows GCSS-MC Beside GLADM And Its Open Service Requests At 390
    [Tags]    spec:gcss-service-requests
    Check Gcss Unit Panel    390    844

The Vehicle GCSS Tab Shows The Same Service Request With Its Four Facts At 1440
    [Documentation]    Mock: vehicle 5004. Live: the vehicle of the first open SR on the account's unit page.
    [Tags]    spec:gcss-service-requests
    Check Gcss Vehicle Tab    1440    900

The Vehicle GCSS Tab Shows The Same Service Request With Its Four Facts At 390
    [Tags]    spec:gcss-service-requests
    Check Gcss Vehicle Tab    390    844

Include Sub Units Off Narrows The Service Requests To The Unit Itself At 1440
    [Documentation]    The box is a view choice (nothing saved). Live: the box turns off; the mock's "No open service
    ...                requests for 1st DSB." is checked in mock mode only.
    [Tags]    spec:gcss-service-requests
    Check Gcss Sub Units Off    1440    900

Include Sub Units Off Narrows The Service Requests To The Unit Itself At 390
    [Tags]    spec:gcss-service-requests
    Check Gcss Sub Units Off    390    844

GCSS-MC Items Lists The Items That Differ And One Opens In Full At 1440
    [Documentation]    Live: skips when the account may not open GCSS-MC items. The typed NSN (5120-00-293-9296, not in
    ...                GLADM's catalog) is the mock's: on live the first listed item's NSN is typed instead.
    [Tags]    spec:gcss-service-requests
    Check Gcss Items    1440    900

GCSS-MC Items Lists The Items That Differ And One Opens In Full At 390
    [Tags]    spec:gcss-service-requests
    Check Gcss Items    390    844

A Dispatcher Without The Catalog Roles Is Refused GCSS-MC Items At 1440
    [Tags]    spec:gcss-service-requests
    Require Mock Or Local    ${GCSS_DISPATCHER_REASON}
    Check Gcss Dispatcher Refused    1440    900

A Dispatcher Without The Catalog Roles Is Refused GCSS-MC Items At 390
    [Tags]    spec:gcss-service-requests
    Require Mock Or Local    ${GCSS_DISPATCHER_REASON}
    Check Gcss Dispatcher Refused    390    844

# ==============================================================================
# itemeyes.spec.ts (J72): one size, the phone (390), as the spec ("test once")
# ==============================================================================
A Responsible Officer Opens The CMR Finds A Line And Sees A CMR Nobody Signed For At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Responsible Officer Opens The CMR

The Supply Officer Imports A CMR File Matches Checks Confirms The Lines Not In It And Loads At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Supply Officer Imports A CMR File

The Supply Officer Schedules An Inventory Is Warned When A CMR Has No RO And Cancels One At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Supply Officer Schedules And Cancels

The Supply Officer Directs One Inventory To Several CMRs Removes The Refused One And Edits One At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Supply Officer Directs To Several CMRs

The Supply Officer Assigns An RO Links One With No Login Adds And Ends An RI At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Supply Officer Assigns People

The Responsible Officer Sees Their Inventories And Cannot Schedule At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Responsible Officer Sees Their Inventories

The Inventory Marine Is Never Offered Start Count At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Inventory Marine Has No Start Count

The RO Conducts The CMR Inventory Whose Start Date Has Come At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie RO Conducts The CMR Inventory

Supply Has No Conduct CMR Inventory And Directs Inventories Instead At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Supply Has No Conduct

The RO Starts A Count Taps On Hand Reports A Missing Item And Tries A Failed Save Again At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie RO Starts A Count

The Supply Officer Follows A Count Sees A Changed Line And Finds By Serial At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Supply Officer Follows A Count

The RO Splits The Cots Verifies Completes And Gets The Discrepancy Summary At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie RO Splits Verifies And Completes

The Supply Officer Reads A Completed Inventory's Discrepancy Summary With Its Draft Value At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Supply Officer Reads A Summary

Supply Reviews Bravo's Discrepancy Package And With Every Line Resolved It Closes At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Supply Reviews The Package

Another Supply Officer Writes Notes Saves A Draft And Endorses And The CO Is Next At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Another Supply Officer Endorses

A Long Login Fits When An Account With No Personnel Record Endorses At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Long Login Fits

The CO Endorses The Package Supply Endorsed And Supply's MVGL Comes Next At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie CO Endorses

Supply Uploads The MVGL And Submits It To The CO And Never Signs It At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Supply Uploads The MVGL

The CO Draws A Signature On The Submitted MVGL And It Is Approved And Closed At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie CO Signs The MVGL

The Count List Folds By TAMCN And A Discrepancy Opens Its Package Line At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Count List Folds

The CO Reads The MVGL In GLADM Before Signing And A PDF Document Previews Too At 390
    [Documentation]    The phone branch: the preview opens in a new tab (its address is checked, not opened), so the
    ...                spec's served stand-in PDF (page.route of ?inline=true, practicePdf) is not needed here.
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie CO Reads The MVGL

Supply's RO Accounts List Marks The Account That Waits On Them At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie RO Accounts List Marks The Account

The RO Moves Between CMR Inventories And Discrepancies And Sees The Scheduled Banner At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie RO Moves Between Tabs

An Older Staff Role Without An ItemEyes Role Is Told What It Needs At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Older Staff Role Is Told

With The FSMAO Flow Off An Older Staff Role Keeps Its Supply Steps At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie FSMAO Flow Off

A Login With Both Sides Switches Between Inventory And Supply At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Both Sides Switch

The RO Adds An Existing User As An RI On Their Own CMR And Ends One At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie RO Adds And Ends An RI

Supply Is Told A CMR Inventory Started And View Opens It And Marks It Read At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Supply Is Told An Inventory Started

A Dispatcher Has No ItemEyes At 390
    [Tags]    spec:itemeyes    mock_only
    Require Mock Mode    ${IE_REASON}
    Check Ie Dispatcher Has No ItemEyes

# ==============================================================================
# ground-troops.spec.ts (J61)
# ==============================================================================
Ground Troops Says Who Is Covered Shows The Map With The Overlay And Opens A Unit At 1440
    [Documentation]    Live: the account's own operation (skips when the site shows none): the headline, the cards with their
    ...                status, the map when the page draws one, the first card's drill-in and All units. STONE ANVIL's
    ...                words, the overlay and the decision points are checked in mock mode only.
    [Tags]    spec:ground-troops
    Gt Check Desktop Answer And Drill In

Ground Troops Places Units On The Map And Opens One From It At 1440
    [Tags]    spec:ground-troops    mock_only
    Require Mock Mode    ${GT_SEED_REASON}
    Gt Check Units Placed Desktop

Ground Troops On A Phone Shows Cards And No Show On Map For A Unit With No Position At 390
    [Documentation]    Live: the first card opened; when it reports no position the page offers no Show on map.
    [Tags]    spec:ground-troops
    Gt Check Phone No Position

Ground Troops On A Phone Has The Map One Tap Away And Opens A Unit From It At 390
    [Tags]    spec:ground-troops    mock_only
    Require Mock Mode    ${GT_SEED_REASON}
    Gt Check Phone Units Placed

Ground Troops With No Operation Says What It Is For And How To Load The Practice At 1440
    [Tags]    spec:ground-troops    mock_only
    Require Mock Mode    ${GT_SEED_REASON}
    Gt Check No Operation Yet

Ground Troops On A Site Without The Server Update Says So At 1440
    [Tags]    spec:ground-troops    mock_only
    Require Mock Mode    ${GT_SEED_REASON}
    Gt Check Not On This Site

The Old Coming Link Points To Ground Troops At 1440
    [Tags]    spec:ground-troops
    Logc2 Check Area Is Live    protected/areas/ground-troops    Open Ground troops    Ground troops

# ==============================================================================
# logc2-orders.spec.ts (J62)
# ==============================================================================
Orders Shows The Family Tree A FRAGORD As Changes Only Its History And Gunny's Analysis At 1440
    [Documentation]    Live: the account's orders (skips when there are none): the first order opened; its Cancel, when
    ...                offered, opens the confirm, whose Cancel the order stays disabled, and is left with Keep the order;
    ...                the History tab; Gunny's analysis tab when the order has one. STONE ANVIL's orders in mock mode only.
    [Tags]    spec:logc2-orders
    Orders Check Family Tree And Order

The S-3 Receives Higher's FRAGORD Gunny Drafts While They Type And Each Field Is Confirmed At 1440
    [Tags]    spec:logc2-orders    mock_only
    Require Mock Mode    ${ORD_RECEIVE_REASON}
    Orders Check Receive Higher FRAGORD

Cancel Stops Gunny While It Waits Its Turn And Nothing Is Drafted At 1440
    [Tags]    spec:logc2-orders    mock_only
    Require Mock Mode    ${ORD_GUNNY_REASON}
    Orders Check Cancel Gunny While Waiting

Gunny's Analysis Tab Asks Again Follows It And Cancels While It Reads At 1440
    [Tags]    spec:logc2-orders    mock_only
    Require Mock Mode    ${ORD_GUNNY_REASON}
    Orders Check Analyse Again And Cancel

Gunny Refuses A CUI Order And The Page Says Why At 1440
    [Documentation]    Asking Gunny on the intake form saves the order as a draft first (OrderIntake askGunny).
    [Tags]    spec:logc2-orders    mock_only
    Require Mock Mode    ${ORD_GUNNY_REASON}
    Orders Check Gunny Refuses CUI

A Reader Who May Not Change The Operation Has No Drafts Or Actions And Is Told Why At 1440
    [Tags]    spec:logc2-orders    mock_only
    Require Mock Mode    ${ORD_VIEWER_REASON}
    Orders Check Viewer

An Order And The Intake Form Are Readable And Clean At 390
    [Documentation]    Live: the first listed order, then the intake form with higher's practice FRAGORD pasted and read
    ...                (Read the text reads it in the page; nothing is saved and the form is left). Skips when the account
    ...                may not enter higher's order.
    [Tags]    spec:logc2-orders
    Orders Check Phone Order And Intake

Draft Annexes Are Drafted With A Plan And Read Clean At 1440 768 And 390
    [Documentation]    The spec walks 1440, 768 and 390 in one test (the window resized).
    [Tags]    spec:logc2-orders    mock_only
    Require Mock Mode    ${ORD_DRAFTS_REASON}
    Orders Check Draft Annexes

The Old Coming Link Points To Orders At 1440
    [Tags]    spec:logc2-orders
    Logc2 Check Area Is Live    protected/areas/orders    Open Orders    Orders

# ==============================================================================
# logc2-task-org.spec.ts (J63)
# ==============================================================================
Task Organization Shows Who Supports Whom What Changed And Another Phase At 1440
    [Documentation]    Live: the account's operation (skips when there is none): the phase picker, the summary and the
    ...                groups; a line's set-by order link and a group's Ground troops link open those pages; Phase I when the
    ...                page offers it. STONE ANVIL's lines and changes in mock mode only.
    [Tags]    spec:logc2-task-org
    Task Org Check Desktop Board

Task Organization Keeps The D-Days And Local Times Across The Fall Back At 1440
    [Tags]    spec:logc2-task-org    mock_only
    Require Mock Mode    ${TO_CLOCK_REASON}
    Task Org Check Across Clock Change    2026-11-02T20:00:00Z

Task Organization Keeps The D-Days And Local Times Across The Spring Forward At 1440
    [Tags]    spec:logc2-task-org    mock_only
    Require Mock Mode    ${TO_CLOCK_REASON}
    Task Org Check Across Clock Change    2027-03-15T19:00:00Z

Task Organization Adds A Line Is Refused A Unit Not Ours And Ends A Line At 1440
    [Tags]    spec:logc2-task-org    mock_only
    Require Mock Mode    ${TO_WRITE_REASON}
    Task Org Check Add Refuse And End

Lines Drafted From Annex A Are Marked Check This And Confirmed By A Person At 1440
    [Tags]    spec:logc2-task-org    mock_only
    Require Mock Mode    ${TO_ANNEX_REASON}
    Task Org Check Annex A Lines

A Reader Without The Right Reads The Task Organization With No Actions At 1440
    [Tags]    spec:logc2-task-org    mock_only
    Require Mock Mode    ${TO_VIEWER_REASON}
    Task Org Check Viewer

Task Organization On A Phone Is Cards By Phase In One Column At 390
    [Documentation]    Live: the account's operation; the add form is opened and closed with Cancel or Escape (nothing saved).
    [Tags]    spec:logc2-task-org
    Task Org Check Phone Cards

# ==============================================================================
# logc2-order-file.spec.ts (J62, order file)
# ==============================================================================
An Order File Fills The Paragraphs And Lists What The Annexes Propose Each Cited At 1440
    [Tags]    spec:logc2-order-file    mock_only
    Require Mock Mode    ${ORD_FILE_REASON}
    Orders Check Order File Read

# ==============================================================================
# logstat.spec.ts (J18, #328, #330, #548, #550, #959, #963, #1113)
# ==============================================================================
Every LOGSTAT Tab Renders Its Content At 1440
    [Documentation]    Live: the account's own unit's LOGSTAT (skips when it shows no stock). The page's console errors
    ...                (a 501 aside) are read from the runtime monitors.
    [Tags]    spec:logstat
    Check Logstat Every Tab    1440    900

Every LOGSTAT Tab Renders Its Content At 390
    [Tags]    spec:logstat
    Check Logstat Every Tab    390    844

The Ten Class Table Fits At Desktop Width With Even Rows At 1440
    [Documentation]    "Show all ten classes" is a view switch (if it remembers the choice in the user's settings, that
    ...                write is blocked on live and not counted).
    [Tags]    spec:logstat
    Check Logstat Ten Class Table Fits

The Critical Item Add Button Lines Up With Its Box At 1440
    [Tags]    spec:logstat
    Check Logstat Critical Add Lines Up    1440

The Critical Item Add Button Lines Up With Its Box At 768
    [Tags]    spec:logstat
    Check Logstat Critical Add Lines Up    768

The Days Of Supply Chart Shows One Row Per Unit And Fits At 1440
    [Tags]    spec:logstat
    Check Logstat Days Of Supply Chart    1440    900

The Days Of Supply Chart Shows One Row Per Unit And Fits At 768
    [Tags]    spec:logstat
    Check Logstat Days Of Supply Chart    768    1024

The Days Of Supply Chart Shows One Row Per Unit And Fits At 390
    [Tags]    spec:logstat
    Check Logstat Days Of Supply Chart    390    844

Short Since And The Last 14 Days By Class At 1440
    [Documentation]    Mock: Class V (short). Live: skips when no line is short; the strip's first class row is checked.
    [Tags]    spec:logstat
    Check Logstat Short Since    1440    900    14

Short Since And The Last 14 Days By Class At 768
    [Tags]    spec:logstat
    Check Logstat Short Since    768    1024    14

Short Since And The Last 7 Days By Class At 390
    [Tags]    spec:logstat
    Check Logstat Short Since    390    844    7

The Legacy LOGSTAT List Address Lands On The New Page At 1440
    [Tags]    spec:logstat
    Check Logstat Legacy List Address

The Legacy LOGSTAT Add Address Lands On The New Page At 1440
    [Tags]    spec:logstat
    Check Logstat Legacy Add Address

The LOGSTAT Stock Page Passes Axe On Every Tab In Light At 1440
    [Tags]    spec:logstat
    Check Logstat Stock Axe    light    1440    900

The LOGSTAT Stock Page Passes Axe On Every Tab In Light At 390
    [Tags]    spec:logstat
    Check Logstat Stock Axe    light    390    844

The LOGSTAT Stock Page Passes Axe On Every Tab In Dark At 1440
    [Tags]    spec:logstat
    Check Logstat Stock Axe    dark    1440    900

The LOGSTAT Stock Page Passes Axe On Every Tab In Dark At 390
    [Tags]    spec:logstat
    Check Logstat Stock Axe    dark    390    844

The LOGSTAT Report Form Passes Axe In Light At 1440
    [Documentation]    Report LOGSTAT is opened and read; nothing is reported.
    [Tags]    spec:logstat
    Check Logstat Report Form Axe    light

The LOGSTAT Report Form Passes Axe In Dark At 1440
    [Tags]    spec:logstat
    Check Logstat Report Form Axe    dark

On A Phone The LOGSTAT Stock Is Cards Nothing Scrolls Sideways And Axe Passes At 375
    [Tags]    spec:logstat
    Check Logstat Phone Stock Cards

On A Phone Nothing Scrolls Sideways On The LOGSTAT Report Form And Axe Passes At 375
    [Tags]    spec:logstat
    Check Logstat Phone Report Form

The LOGSTAT Unit Is Found By Typing Its Name On The Page At 1440
    [Tags]    spec:logstat
    Check Logstat Unit Found By Typing On The Page

The LOGSTAT Unit Is Found By Typing Its Name On The Report Form At 1440
    [Tags]    spec:logstat
    Check Logstat Unit Found By Typing On The Form

# ==============================================================================
# logstat-catalog-details.spec.ts (J18 step 9a)
# ==============================================================================
A LOGSTAT Line's Catalog Details Are Read Only And A Unit Supervisor Asks System Support At 1440
    [Documentation]    Live: the account's own roles, so the words for a unit supervisor (or Edit in the catalog for System
    ...                Support) are checked in mock mode only; the details are read-only on every site. Nothing is reported.
    [Tags]    spec:logstat-catalog-details
    Check Logstat Catalog Details Read Only    1440    900

A LOGSTAT Line's Catalog Details Are Read Only And A Unit Supervisor Asks System Support At 390
    [Tags]    spec:logstat-catalog-details
    Check Logstat Catalog Details Read Only    390    844

System Support Gets Edit In The Catalog Which Opens The Catalog Searched For That Item At 1440
    [Tags]    spec:logstat-catalog-details
    Require Mock Or Local    ${LOGSTAT_SSP_REASON}
    Check Logstat Edit In The Catalog    1440    900

System Support Gets Edit In The Catalog Which Opens The Catalog Searched For That Item At 390
    [Tags]    spec:logstat-catalog-details
    Require Mock Or Local    ${LOGSTAT_SSP_REASON}
    Check Logstat Edit In The Catalog    390    844

Counting A Different Item Offers A Typed Name As A New Item With Its Own Details At 1440
    [Documentation]    The new item is only added to the form (the LOGSTAT is never sent).
    [Tags]    spec:logstat-catalog-details
    Check Logstat Count A Different Item    1440    900

Counting A Different Item Offers A Typed Name As A New Item With Its Own Details At 390
    [Tags]    spec:logstat-catalog-details
    Check Logstat Count A Different Item    390    844

# ==============================================================================
# logstat-resupply.spec.ts (owner 2026-10-15 slice 1, #907, J16, J18)
# ==============================================================================
A Red LOGSTAT Line Becomes A Filled LSR And Once Saved The Line Shows The Request At 1440
    [Documentation]    Live: the first red line the account may tick (skips when none); the new LSR is opened filled from
    ...                the server's suggestion (POST /logstat/resupply/suggestion, a read) and left before Save draft (a
    ...                save links the LSR to the line). Mock: phone filled in, Save draft, the line names its request.
    [Tags]    spec:logstat-resupply
    Check Logstat Red Line Becomes LSR

On A Phone The LOGSTAT Item Drawer Opens The Filled LSR At 390
    [Documentation]    Live: the first item whose drawer offers Request resupply (skips when none); the LSR is not saved.
    [Tags]    spec:logstat-resupply
    Check Logstat Phone Drawer Opens LSR

# ==============================================================================
# logstat-runout.spec.ts (roadmap brief 6, J18 step 1a)
# ==============================================================================
Which Unit Runs Out Of Water First In Three Clicks Or Fewer At 1440
    [Documentation]    Mock: the S-4 (unit supervisor) roles and the mock's water at 1st DSB. Live: the account's own
    ...                roles (skips when its Apps page has no Supply tile) and the first item of Runs out first.
    [Tags]    spec:logstat-runout
    Check Logstat Runs Out First    1440    900

Which Unit Runs Out Of Water First In Three Clicks Or Fewer At 390
    [Tags]    spec:logstat-runout
    Check Logstat Runs Out First    390    844

The Runs Out Column Shows The Estimate With How And Show Opens The Item At 1440
    [Tags]    spec:logstat-runout
    Check Logstat Runs Out Column

# ==============================================================================
# logstat-wp102.spec.ts (#798-#802)
# ==============================================================================
Set Target From No Target Stale Counts In Red And Edit Count Buttons At 1440
    [Documentation]    Mock: the clock pinned to 9 Nov 2026 1600Z and Fuel Oil, Diesel made "No target" in the report read;
    ...                the target is saved. Live: a line's Set or Change target dialog is filled in and cancelled (a target
    ...                is a write); skips that part when the account may not set targets. The stale-count words need the
    ...                pinned clock and are checked in mock mode only.
    [Tags]    spec:logstat-wp102
    Check Logstat Set Target And Edit Count    1440    900

Set Target From No Target Stale Counts In Red And Edit Count Buttons At 390
    [Tags]    spec:logstat-wp102
    Check Logstat Set Target And Edit Count    390    844

A LOGSTAT Window With No Two Counts Offers One That Has Them At 1440
    [Documentation]    January 2026. Live: skips when the account's unit has two counts in that window.
    [Tags]    spec:logstat-wp102
    Check Logstat Window Note    1440    900

A LOGSTAT Window With No Two Counts Offers One That Has Them At 390
    [Tags]    spec:logstat-wp102
    Check Logstat Window Note    390    844

The LOGSTAT Upload Page Offers The Template For The Chosen Unit At 1440
    [Documentation]    The template button is checked, not pressed; nothing is uploaded.
    [Tags]    spec:logstat-wp102
    Check Logstat Upload Template    1440    900

The LOGSTAT Upload Page Offers The Template For The Chosen Unit At 390
    [Tags]    spec:logstat-wp102
    Check Logstat Upload Template    390    844

# ==============================================================================
# logstat-wp118.spec.ts (#798, #906, #907)
# ==============================================================================
LOGSTAT Tables Line Up With A Resupply Column A Row Menu And On Order On The Chart At 1440
    [Documentation]    Mock: JP-8 at the battalion made 3,000 on order with an open LSR (L261110-0003) in the page's reads.
    ...                Live: the account's own lines (the alignment, the first row's menu, the first item's chart); the
    ...                on-order step is checked in mock mode only.
    [Tags]    spec:logstat-wp118
    Check Logstat Wp118    1440    900

LOGSTAT Tables Line Up With A Resupply Column A Row Menu And On Order On The Chart At 768
    [Tags]    spec:logstat-wp118
    Check Logstat Wp118    768    1024

LOGSTAT Tables Line Up With A Resupply Column A Row Menu And On Order On The Chart At 390
    [Tags]    spec:logstat-wp118
    Check Logstat Wp118    390    844

# ==============================================================================
# meu-resupply.spec.ts (MEU logistics slice 3c, J45)
# ==============================================================================
Plan MEU Resupply At 1440
    [Documentation]    Live: the Plan resupply dialog is opened, its days and More options checked and closed with Escape
    ...                before Plan (a plan is saved). Mock: the clock starts on 6 Nov 2026 1200Z and runs on; the plan is
    ...                made and read. The dark and J45 screenshots are not ported.
    [Tags]    spec:meu-resupply
    Check Plan MEU Resupply    1440    900

Plan MEU Resupply At 768
    [Tags]    spec:meu-resupply
    Check Plan MEU Resupply    768    1024

Plan MEU Resupply At 390
    [Tags]    spec:meu-resupply
    Check Plan MEU Resupply    390    844

# ==============================================================================
# meu-sustainment.spec.ts (MEU logistics slice 2, J44)
# ==============================================================================
MEU Sustainment Answers First With Bars Drill Down Ranked List And CLF Cards At 1440
    [Documentation]    Live: the account's own ARG-MEU (skips when the page has no sustainment picture); another class's
    ...                bar opens its drill-down and the first ship of Who runs out first opens its card. The mock's figures
    ...                (JP-5 on USS Boxer, 6.8 days) are checked in mock mode only. The dark and J44 screenshots are not
    ...                ported.
    [Tags]    spec:meu-sustainment
    Check MEU Sustainment    1440    900

MEU Sustainment Answers First With Bars Drill Down Ranked List And CLF Cards At 768
    [Tags]    spec:meu-sustainment
    Check MEU Sustainment    768    1024

MEU Sustainment Answers First With Bars Drill Down Ranked List And CLF Cards At 390
    [Tags]    spec:meu-sustainment
    Check MEU Sustainment    390    844

The MEU Planning Factors Show Their Sources And Check And One Can Be Changed At 1440
    [Documentation]    Live: the first factor's Change dialog (when offered) is filled in and cancelled; Save is mock only.
    [Tags]    spec:meu-sustainment
    Check MEU Planning Factors

# ==============================================================================
# miles-live-search.spec.ts (WP-99: #529, #609, #615, #1326)
# ==============================================================================
The Watch Log Search Runs As You Type With No Search Button At 1440
    [Documentation]    The search is a GET of the unit's watch log (nothing saved). Live: the address follows what is
    ...                typed; the mock's entries (PM service scheduled, Cpl Santos) are checked in mock mode only. The J15
    ...                picture is not ported.
    [Tags]    spec:miles-live-search
    Check Watch Log Search As You Type

Display Settings Say Miles And Mph Are The Defaults At 1440
    [Documentation]    Live: the account's own saved choices may differ from the defaults, so the default options' words
    ...                are checked and the chosen ones only in mock mode. The J32 picture is not ported.
    [Tags]    spec:miles-live-search
    Check Display Settings Miles Default

Dispatch In Odometer Fields Say Miles At 1440
    [Documentation]    The J08 picture (typing an odometer reading) is not ported.
    [Tags]    spec:miles-live-search    mock_only    needs-review
    Require Mock Mode    ${MILES_DISPATCH_REASON}
    Check Dispatch In Odometer Miles

# ==============================================================================
# pipeline-source.spec.ts (feeds v2, J27 steps 65-70)
# ==============================================================================
A Pipeline List Says It Is Switched Off Where The Pipeline Is Off At 1440
    [Tags]    spec:pipeline-source    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Pipeline Switched Off

A Pipeline List's Loads And The Rows A Load Could Not Read At 1440
    [Documentation]    The J27 pictures are not ported.
    [Tags]    spec:pipeline-source    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Pipeline Loads And Rejected Rows    1440    900

A Pipeline List's Loads And The Rows A Load Could Not Read At 390
    [Tags]    spec:pipeline-source    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Pipeline Loads And Rejected Rows    390    844

A Load That Is Going Is Stopped After A Confirm At 1440
    [Tags]    spec:pipeline-source    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Pipeline Stop A Load    1440    900

A Load That Is Going Is Stopped After A Confirm At 390
    [Tags]    spec:pipeline-source    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Pipeline Stop A Load    390    844

A Pipeline List's Files And The Drop Folder At 1440
    [Tags]    spec:pipeline-source    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Pipeline Files And Drop Folder    1440    900

A Pipeline List's Files And The Drop Folder At 390
    [Tags]    spec:pipeline-source    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Pipeline Files And Drop Folder    390    844

A Pipeline List's Versions And Publish After A Confirm At 1440
    [Tags]    spec:pipeline-source    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Pipeline Publish A Version    1440    900

A Pipeline List's Versions And Publish After A Confirm At 390
    [Tags]    spec:pipeline-source    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Pipeline Publish A Version    390    844

# ==============================================================================
# supply-calculators.spec.ts (#784, J70)
# ==============================================================================
Supply Calculators From Utilities Home Food And Water Class VI Packs And Class II And VIII At 1440
    [Documentation]    Live: the account's unit's head count (any number); the sums are checked for their words, the
    ...                mock's figures (412 people, 55,620 gal, 42 packs) in mock mode only. The calculators' POSTs
    ...                (/supply/cos/class3, /supply/cos/class5) are sums and save nothing. J70's pictures are not ported.
    [Tags]    spec:supply-calculators
    Check Calculators Food Water And Packs    1440    900

Supply Calculators From Utilities Home Food And Water Class VI Packs And Class II And VIII At 768
    [Tags]    spec:supply-calculators
    Check Calculators Food Water And Packs    768    1024

Supply Calculators From Utilities Home Food And Water Class VI Packs And Class II And VIII At 390
    [Tags]    spec:supply-calculators
    Check Calculators Food Water And Packs    390    844

Supply Calculators Fuel And Where To Store It At 1440
    [Documentation]    Mock: Gurobi is refused, then HiGHS by choice. Live: the storage plan the site makes (HiGHS when
    ...                Gurobi is refused); skips when the live unit gets no storage plan.
    [Tags]    spec:supply-calculators    needs-review
    Check Calculators Fuel And Storage    1440    900

Supply Calculators Fuel And Where To Store It At 768
    [Tags]    spec:supply-calculators    needs-review
    Check Calculators Fuel And Storage    768    1024

Supply Calculators Fuel And Where To Store It At 390
    [Tags]    spec:supply-calculators    needs-review
    Check Calculators Fuel And Storage    390    844

Supply Calculators Ammunition And Rounds Per Weapon At 1440
    [Tags]    spec:supply-calculators
    Check Calculators Ammunition    1440    900

Supply Calculators Ammunition And Rounds Per Weapon At 768
    [Tags]    spec:supply-calculators
    Check Calculators Ammunition    768    1024

Supply Calculators Ammunition And Rounds Per Weapon At 390
    [Tags]    spec:supply-calculators
    Check Calculators Ammunition    390    844

# ==============================================================================
# supply-calculators-invalid.spec.ts (#1357)
# ==============================================================================
A Negative Water Rate Is A Field Error And Holds The Water Result At 1440
    [Tags]    spec:supply-calculators-invalid
    Check Negative Water Rate    1440    900

A Negative Water Rate Is A Field Error And Holds The Water Result At 768
    [Tags]    spec:supply-calculators-invalid
    Check Negative Water Rate    768    1024

A Negative Water Rate Is A Field Error And Holds The Water Result At 390
    [Tags]    spec:supply-calculators-invalid
    Check Negative Water Rate    390    844

# ==============================================================================
# supply-calculators-tcpt-menu.spec.ts (#1358)
# ==============================================================================
A General User Finds Supply Calculators In Search And Opens It At 1440
    [Documentation]    Mock: a General user (GENERALUSER only). Live: the account's own roles (any role may open the page).
    [Tags]    spec:supply-calculators-tcpt-menu
    Check Calculators Found In Search    1440    900

A General User Finds Supply Calculators In Search And Opens It At 768
    [Tags]    spec:supply-calculators-tcpt-menu
    Check Calculators Found In Search    768    1024

A General User Finds Supply Calculators In Search And Opens It At 390
    [Tags]    spec:supply-calculators-tcpt-menu
    Check Calculators Found In Search    390    844

Supply Calculators Is On The Rail In Transport Plan Lift With No Supply Button At 1440
    [Documentation]    The spec's desktop rail (it skips below 1024). Live: the account's own roles, so "no Supply button"
    ...                (a General user's rail) is checked in mock mode only.
    [Tags]    spec:supply-calculators-tcpt-menu
    Check Calculators On Transport Rail

*** Keywords ***
# ==============================================================================
# ammunition
# ==============================================================================
Open Ammo At
    [Documentation]    Sizes set on desktop Chromium (no touch).
    [Arguments]    ${path}    ${width}    ${height}    ${seeds}=${NONE}
    Open Supply Page    ${path}    ${width}    ${height}    touch=${False}    seeds=${seeds}    what=Ammunition

Ammo Axe And Fit
    Audit    main
    Document Should Not Scroll Sideways

Ammo Nth
    [Documentation]    locator.nth(${index}) of the ${role} elements in ${within}.
    [Arguments]    ${role}    ${index}    ${within}    ${name}=${NONE}
    ${el}=    Wait For Role Element    ${role}    ${name}    within=${within}    index=${index}
    RETURN    ${el}

Check Ammo Dashboard
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${desktop}=    Evaluate    int(${width}) >= 1024
    Open Ammo At    ${AMMO}    ${width}    ${height}
    Verify Role Element Visible    heading    Ammunition    exact=${True}    level=1    timeout=30
    ${sentence}=    Set Variable    [data-slot="ammo-sentence"]
    IF    ${is_mock}
        Node Should Contain    ${sentence}    2 DODICs short; A576 short 3,000    timeout=30s
    ELSE
        Node Should Be Shown    ${sentence}    timeout=30s
    END
    ${unit}=    Wait For Role Element    combobox    Unit    exact=${True}
    Field Value Should Match    ${unit}    .+    30s
    Ammo Axe And Fit
    # A DODIC opens its drawer: places, Update count, requests, moves with their mission, history.
    IF    ${desktop}
        ${table}=    Wait For Role Element    table    /Ammunition by DODIC/    timeout=20
        Verify Role Element Visible    columnheader    Required    exact=${True}    within=${table}
        Verify Role Element Visible    columnheader    Shortfall    exact=${True}    within=${table}
        IF    ${is_mock}    Node Should Contain    [data-state="SHORT"]    Short    ${table}
    ELSE
        ${list}=    Wait For Role Element    list    Ammunition by DODIC    exact=${True}    timeout=20
        ${shown}=    Role Shown Within    article    within=${list}    timeout=20
        Skip Live If    not ${shown}    The live Ammunition page lists no DODIC for this account's unit.
    END
    IF    ${is_mock}
        ${code}=    Set Variable    A576
        Click Role Element    button    /^Open A576/
    ELSE
        ${any}=    Role Shown Within    button    /: places, requests, moves and history$/    timeout=20
        Skip If    not ${any}    The live Ammunition page lists no DODIC for this account's unit.
        ${open}=    Wait For Role Element    button    /: places, requests, moves and history$/
        ${label}=    Get Element Attribute    ${open}    aria-label
        ${code}=    Evaluate    $label[len('Open '):].split(' ')[0].rstrip(':,')
        Click Element    ${open}
    END
    ${drawer}=    Wait For Role Element    dialog    /${code}/    timeout=20
    Location Should Match    dodic\=${code}
    IF    ${is_mock}
        ${places}=    Wait For Role Element    list    Where ${code} is held    exact=${True}    within=${drawer}
        ${place}=    Ammo Nth    listitem    0    ${places}
        Element Text Should Contain Now    ${place}    changed by ssgt.ramos
        ${decide}=    Wait For Role Element    button    Decide priorities    exact=${True}    within=${drawer}
        Element Should Be Enabled Now    ${decide}
        ${add}=    Wait For Role Element    button    Add requirement    exact=${True}    within=${drawer}
        Element Should Be Enabled Now    ${add}
        ${who}=    Wait For Role Element    region    Who needs it    exact=${True}    within=${drawer}
        Element Text Should Contain Now    ${who}    Steel Knight 26
        ${update}=    Wait For Role Element    link    Update count at ASP Camp Horno    exact=${True}    within=${drawer}
        Attribute Should Match    ${update}    href    /protected/map\\?focus=supply%3A701$
        ${gdc}=    Wait For Role Element    link    /^Update count at Group Distribution/    within=${drawer}
        Attribute Should Match    ${gdc}    href    /protected/logstat/new\\?unit=112$
        ${waiting}=    Wait For Role Element    list    Requests waiting for A576    exact=${True}    within=${drawer}
        ${lsr}=    Wait For Role Element    link    LSR-D-000041    exact=${True}    within=${waiting}
        Attribute Should Match    ${lsr}    href    /protected/requests/6101$
        ${moves}=    Wait For Role Element    list    Moves for A576    exact=${True}    within=${drawer}
        ${mission}=    Wait For Role Element    link    /Mission M-0042 · Assigned/    within=${moves}
        Attribute Should Match    ${mission}    href    /protected/missions/3301$
    ELSE
        # Live or local: the places list, or its sentence when no unit or supply point reports holding the DODIC.
        Wait Until Keyword Succeeds    20s    500ms    Ammo List Or Sentence    ${drawer}    Where ${code} is held
        ...    No unit or supply point reports holding ${code}
        Verify Role Element Visible    button    Decide priorities    exact=${True}    within=${drawer}
        Verify Role Element Visible    button    Add requirement    exact=${True}    within=${drawer}
        Verify Role Element Visible    region    Who needs it    exact=${True}    within=${drawer}
    END
    IF    ${is_mock}
        ${history}=    Wait For Role Element    list    Count history for ${code}, newest first    exact=${True}    within=${drawer}
        Element Text Should Contain Now    ${history}    10,200 → 9,000 rd
    ELSE
        Wait Until Keyword Succeeds    20s    500ms    Ammo List Or Sentence    ${drawer}    Count history for ${code}, newest first
        ...    No count changes recorded for ${code} yet
    END
    Axe Clean In    [data-slot="ammo-drawer"]
    Press Escape
    Element Should Be Gone Within    ${drawer}
    Location Should Not Match Eventually    dodic\=
    # Type-ahead on name, then NSN.
    ${find}=    Wait For Role Element    searchbox    Find a DODIC, name or NSN    exact=${True}
    IF    ${is_mock}
        Fill Field    ${find}    grenade
        Main Exact Text Count Should Be    G881    1
        Main Exact Text Count Should Be    A576    0
        Fill Field    ${find}    1305-01-155
        Main Exact Text Count Should Be    A059    1
    ELSE
        Fill Field    ${find}    ${code}
        Wait Until Keyword Succeeds    15s    250ms    Main Exact Text Count Should Not Be Zero    ${code}
    END
    Fill Field    ${find}    ${EMPTY}
    # By location: the ASP and what it holds.
    Click Role Element    radio    By location    exact=${True}
    Location Should Match    view\=location
    IF    ${is_mock}
        ${asp}=    Wait For Role Element    article    ASP Camp Horno    exact=${True}    timeout=20
        Element Text Should Contain Now    ${asp}    20,000 rd
    END
    Ammo Axe And Fit
    # Exercise filter: requests for one exercise only (the mock's Steel Knight 26).
    Click Role Element    radio    By DODIC    exact=${True}
    IF    ${is_mock}
        Fill Role Element    combobox    /Exercise or operation/    steel
        Click Role Element    option    /Steel Knight 26/    timeout=20
        Location Should Match    ex\=1
        Node Should Contain    [data-slot="ammo-exercise-note"]    Requests and requirements for Steel Knight 26 only
        Node Should Contain    ${sentence}    2 DODICs short; A576 short 4,600
    ELSE
        Fill Role Element    combobox    /Exercise or operation/    e
        # Its own suggestions (a role="option" in a listbox): the page's selects hold <option>s too.
        ${offered}=    Run Keyword And Return Status    Wait Until Element Is Visible
        ...    css:[role="listbox"] [role="option"]    timeout=15s
        IF    ${offered}
            Click Element    css:[role="listbox"] [role="option"]
            Location Should Match    ex\=\\d+
            Node Should Contain    [data-slot="ammo-exercise-note"]    Requests and requirements for
        ELSE
            Press Escape
        END
    END
    Ammo Axe And Fit
    Supply Writes Should Not Have Been Tried

Main Exact Text Count Should Not Be Zero
    [Arguments]    ${text}
    ${n}=    Main Exact Text Count    ${text}
    Should Be True    ${n} > 0    Nothing in main reads ${text}.

Ammo Choose File
    [Documentation]    setInputFiles with a buffer: ${content} (\\n a new line) written as ${name} and chosen in the file field
    ...                labelled ${label} in ${scope}.
    [Arguments]    ${scope}    ${label}    ${name}    ${content}
    ${dir}=    Set Variable    ${OUTPUT DIR}${/}e2e-supply-files${/}${TEST NAME}
    Create Directory    ${dir}
    ${text}=    Evaluate    $content.replace('\\\\n', '\\n')
    Create File    ${dir}${/}${name}    ${text}
    ${input}=    Labelled Control    ${scope}    ${label}    ${True}
    Choose File    ${input}    ${dir}${/}${name}

Check Ammo Requirements
    [Arguments]    ${width}    ${height}
    ${desktop}=    Evaluate    int(${width}) >= 1024
    Open Ammo At    ${AMMO}?tab=requirements    ${width}    ${height}
    ${tab}=    Node Element    [data-slot="ammo-requirements"]    timeout=30s
    IF    ${desktop}
        ${table}=    Wait For Role Element    table    /Ammunition requirements/    within=${tab}    timeout=20
        Element Text Should Contain Now    ${table}    Steel Knight 26
    ELSE
        Verify Role Element Visible    article    Steel Knight 26    exact=${True}    within=${tab}    timeout=20
    END
    Ammo Axe And Fit
    # Add requirement: exercise fills the period; DODIC from the catalogue; quantity in its unit of issue.
    Click Role Element    button    Add requirement    exact=${True}    within=${tab}
    ${form}=    Wait For Role Element    form    Add requirement    exact=${True}    timeout=20
    Fill Role Element    textbox    /^Name/    Native Fury 26    within=${form}
    Fill Role Element    combobox    /Exercise or operation/    native    within=${form}
    Click Role Element    option    /Native Fury 26/    timeout=20
    ${starts}=    Labelled Control    ${form}    Period starts
    Field Value Should Be    ${starts}    11 Jan 2027
    Fill Role Element    combobox    /DODIC 1/    A57    within=${form}
    Click Role Element    option    /A576/    timeout=20
    Fill Role Element    textbox    /How many \\(RD\\)/    2000    within=${form}
    Axe Clean In    [data-slot="ammo-req-sheet"]
    Click Role Element    button    Save requirement    exact=${True}    within=${form}
    ${saved}=    Wait For Role Element    dialog    Native Fury 26    exact=${True}    timeout=20
    ${line}=    Wait For Role Element    article    /A576/    within=${saved}
    Element Text Should Contain Now    ${line}    2,000 RD
    Node Should Contain    [data-slot="ammo-req-history"]    Line A576 × 2,000 added    ${saved}
    Document Should Not Scroll Sideways
    # Start from previous event: copy Iron Fist 25 and review the copy.
    Press Escape
    Element Should Be Gone Within    ${saved}
    Click Role Element    button    Start from previous event    exact=${True}    within=${tab}
    ${copy}=    Wait For Role Element    form    Start from previous event    exact=${True}    timeout=20
    Click Role Element    radio    /Iron Fist 25/    within=${copy}
    Fill Role Element    textbox    /^Name/    Iron Fist 27    within=${copy}
    Click Role Element    button    Copy and review    exact=${True}    within=${copy}
    ${copied}=    Wait For Role Element    dialog    Iron Fist 27    exact=${True}    timeout=20
    ${dodics}=    Wait For Role Element    region    DODICs (3)    exact=${True}    within=${copied}
    Element Text Should Contain Now    ${dodics}    18,000 RD
    Press Escape
    Element Should Be Gone Within    ${copied}
    # Import from a file: a row with a problem is shown in words; save without it.
    Click Role Element    button    Import from a file    exact=${True}    within=${tab}
    ${imp}=    Wait For Role Element    form    Import from a file    exact=${True}    timeout=20
    Ammo Choose File    ${imp}    File    range-411.csv    DODIC,Quantity,Needed by\\nA576,2000,2026-11-03\\nZZ99,5,\\nB519,300,\\n
    ${preview}=    Node Element    [data-slot="ammo-import-preview"]    ${imp}    20s
    Element Text Should Contain Now    ${preview}    2 rows ready; 1 row with problems
    Element Text Should Contain Now    ${preview}    DODIC ZZ99 is not in the ammunition catalog
    Fill Role Element    textbox    /^Name/    Range 411    within=${imp}
    Click Role Element    checkbox    Save without the row with problems    exact=${True}    within=${imp}
    Click Role Element    button    Save 2 lines    exact=${True}    within=${imp}
    Verify Role Element Visible    dialog    Range 411    exact=${True}    timeout=20
    Press Escape
    # The dashboard follows: A576 now needs 22,000 more.
    Click Role Element    tab    Dashboard    exact=${True}
    Node Should Contain    [data-slot="ammo-sentence"]    A576 short 25,000    timeout=20s
    Ammo Axe And Fit

Order History Or None Shown
    ${shown}=    Execute Javascript
    ...    const h = document.querySelector('[data-slot="order-history"]'); if (h && h.getClientRects().length > 0) return true;
    ...    const p = document.querySelector('[role="tabpanel"]:not([hidden])'); return !!p && /^No history recorded\\.$/.test(p.innerText.trim());
    Should Be True    ${shown}    The History tab shows neither the order's history nor "No history recorded.".

Ammo List Or Sentence
    [Documentation]    The drawer shows the list named ${name}, or the sentence it shows instead when the list would be empty.
    [Arguments]    ${drawer}    ${name}    ${sentence}
    ${lists}=    Count Role Elements    list    ${name}    exact=${True}    within=${drawer}
    ${said}=    Execute Javascript    return arguments[0].textContent.includes(arguments[1]);    ARGUMENTS    ${drawer}    ${sentence}
    Should Be True    ${lists} > 0 or ${said}    The drawer shows neither the list "${name}" nor "${sentence}".

Ammo Board Cards
    [Arguments]    ${board}
    ${cards}=    Execute Javascript    return [...arguments[0].querySelectorAll('article, [role="article"]')];    ARGUMENTS    ${board}
    RETURN    ${cards}

Ammo Card Should Contain
    [Arguments]    ${board}    ${index}    ${text}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Ammo Card Contains    ${board}    ${index}    ${text}

Ammo Card Contains
    [Arguments]    ${board}    ${index}    ${text}
    ${cards}=    Ammo Board Cards    ${board}
    ${card_text}=    Element Text    ${cards}[${index}]
    Should Contain    ${card_text}    ${text}

Ammo Card Name Should Match
    [Arguments]    ${board}    ${index}    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Ammo Card Name Matches    ${board}    ${index}    ${pattern}

Ammo Card Name Matches
    [Arguments]    ${board}    ${index}    ${pattern}
    ${cards}=    Ammo Board Cards    ${board}
    Accessible Name Should Match    ${cards}[${index}]    ${pattern}

Ammo Allocate Boxes
    [Arguments]    ${board}
    ${boxes}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('input')].filter((i) => /^Allocate/.test(i.getAttribute('aria-label') || (i.labels && i.labels[0] ? i.labels[0].textContent.trim() : '')));
    ...    ARGUMENTS    ${board}
    RETURN    ${boxes}

Ammo Lower Allocation
    [Documentation]    qty.nth(${index}).fill(its value less ${by}).
    [Arguments]    ${board}    ${index}    ${by}
    ${boxes}=    Ammo Allocate Boxes    ${board}
    ${value}=    Field Value    ${boxes}[${index}]
    ${new}=    Evaluate    str(int(float($value or 0)) - int(${by}))
    Fill Field    ${boxes}[${index}]    ${new}

Ammo Allocate Count Should Be
    [Arguments]    ${board}    ${count}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Ammo Allocate Count Is    ${board}    ${count}

Ammo Allocate Count Is
    [Arguments]    ${board}    ${count}
    ${boxes}=    Ammo Allocate Boxes    ${board}
    ${n}=    Get Length    ${boxes}
    Should Be Equal As Integers    ${n}    ${count}

Check Ammo Priorities
    [Arguments]    ${width}    ${height}
    ${desktop}=    Evaluate    int(${width}) >= 1024
    # From the drawer: Decide priorities opens the board on A576.
    Open Ammo At    ${AMMO}?dodic=A576    ${width}    ${height}
    ${drawer}=    Wait For Role Element    dialog    /A576/    timeout=30
    Click Role Element    button    Decide priorities    exact=${True}    within=${drawer}
    Location Should Match    tab\=priorities
    Location Should Match    pd\=A576
    ${board}=    Wait For Role Element    region    Board for A576    exact=${True}    timeout=20
    Node Should Contain    [data-slot="ammo-using"]    Using: 1st DSB standing order    ${board}
    IF    ${desktop}
        ${short}=    Wait For Role Element    navigation    Short DODICs    exact=${True}
        Element Text Should Contain Now    ${short}    A576
    ELSE
        ${pick}=    Wait For Role Element    combobox    Short DODIC    exact=${True}
        Field Value Should Be    ${pick}    A576
    END
    Role Count Should Reach    article    ${NONE}    4    within=${board}
    Ammo Card Should Contain    ${board}    0    Priority 1 on 1st DSB standing order; priority request
    Ammo Card Should Contain    ${board}    0    Covered in full: 1,200
    Ammo Card Should Contain    ${board}    1    Same list position; below: lower request priority.
    Ammo Card Should Contain    ${board}    2    Not covered: 0 of 2,400
    Ammo Axe And Fit
    # Include on order counts the 5,000 due.
    Click Role Element    checkbox    /Include on order/    within=${board}
    Node Should Contain    [data-slot="ammo-board-summary"]    short 10,600    ${board}
    # Reorder: drag on desktop, Move up elsewhere; the moved card asks why; the order is a draft.
    IF    ${desktop}
        ${littoral}=    Wait For Role Element    article    /Littoral Distribution Company/    within=${board}
        ${cards}=    Ammo Board Cards    ${board}
        Execute Javascript    ${AMMO_DRAG_JS}    ARGUMENTS    ${littoral}    ${cards}[1]
    ELSE
        Click Role Element    button    /Move up: Littoral Distribution Company/    within=${board}
    END
    Ammo Card Name Should Match    ${board}    1    ^2nd of 4: Littoral Distribution Company
    Ammo Card Should Contain    ${board}    1    Moved from 3rd to 2nd
    Node Should Contain    [data-slot="ammo-draft-status"]    Not saved yet: Say why for the card you moved.    ${board}
    ${why}=    Wait For Role Element    textbox    /Why 2nd instead of 3rd/    within=${board}
    Fill Field    ${why}    Live fire on day 1
    # The draft saves itself once every moved card has its reason.
    Node Should Contain    [data-slot="ammo-draft-status"]    Saved as draft    ${board}    20s
    Ammo Axe And Fit
    Click Role Element    button    Back to the default order    exact=${True}    within=${board}
    Ammo Card Name Should Match    ${board}    2    ^3rd of 4: Littoral
    # Priority lists: open the standing order, move a unit, save with a reason, read the history.
    Click Role Element    button    Priority lists    exact=${True}    within=${board}
    ${lists}=    Wait For Role Element    dialog    Priority lists    exact=${True}    timeout=20
    Click Role Element    button    Open 1st DSB standing order    exact=${True}    within=${lists}
    ${editor}=    Wait For Role Element    dialog    1st DSB standing order    exact=${True}    timeout=20
    Click Role Element    button    Move up: Littoral Distribution Company, 1st DSB    exact=${True}    within=${editor}
    Fill Role Element    textbox    /Why the change/    Brief 14 Oct    within=${editor}
    Axe Clean In    [data-slot="ammo-lists-sheet"]
    Click Role Element    button    Save the list    exact=${True}    within=${editor}
    ${history}=    Node Element    [data-slot="ammo-list-history"]    ${editor}    20s
    Element Text Should Contain Now    ${history}    Priority list changed: order
    Element Text Should Contain Now    ${history}    Order was Group Distribution Company, 1st DSB, Littoral
    Element Text Should Contain Now    ${history}    “Brief 14 Oct”
    Document Should Not Scroll Sideways
    Press Escape
    # The board follows the new order: Littoral Distribution Company comes first.
    Ammo Card Name Should Match    ${board}    0    ^1st of 4: Littoral Distribution Company
    Ammo Card Should Contain    ${board}    0    Priority 1 on 1st DSB standing order
    # Allocate: quantities prefilled in order; going over is refused in words and the bar never shows below zero.
    Ammo Allocate Count Should Be    ${board}    4
    ${boxes}=    Ammo Allocate Boxes    ${board}
    Field Value Should Be    ${boxes}[0]    2400
    ${left}=    Set Variable    [data-slot="ammo-left"]
    Node Should Contain    ${left}    Left to allocate: 0 of 14,000    ${board}
    Fill Field    ${boxes}[3]    500
    ${alert}=    Wait For Role Element    alert    within=${board}
    Element Text Should Contain Now    ${alert}    That is 500 RD more than the 14,000 RD available.
    Node Should Contain    ${left}    Left to allocate: 0 of 14,000    ${board}
    ${approve}=    Wait For Role Element    button    Approve allocations    exact=${True}    within=${board}
    Element Should Be Disabled Now    ${approve}
    Ammo Lower Allocation    ${board}    1    500
    Node Should Contain    ${left}    Left to allocate: 0 of 14,000    ${board}
    Role Count Should Reach    alert    ${NONE}    0    within=${board}
    Node Should Contain    [data-slot="ammo-draft-status"]    Saved as draft    ${board}    20s
    Ammo Axe And Fit
    # Send back: the approver asks for a change with a reason; the draft keeps its quantities.
    Click Role Element    button    Send back    exact=${True}    within=${board}
    ${back}=    Wait For Role Element    alertdialog    timeout=20
    ${send}=    Wait For Role Element    button    Send back    exact=${True}    within=${back}
    Element Should Be Disabled Now    ${send}
    Fill Role Element    textbox    /What should the planner change/    Check the 3rd card first    within=${back}
    Element Should Be Enabled Now    ${send}
    Click Element    ${send}
    Node Should Contain    [data-slot="ammo-returned"]    Check the 3rd card first    ${board}    20s
    ${cards}=    Ammo Board Cards    ${board}
    Should Be In View    ${cards}[3]    The 4th card
    Ammo Axe And Fit
    # Approve: a confirm with the summary, then read-only with who and when.
    ${approve}=    Wait For Role Element    button    Approve allocations    exact=${True}    within=${board}
    Element Should Be Enabled Now    ${approve}
    Click Element    ${approve}
    ${confirm}=    Wait For Role Element    alertdialog    timeout=20
    Node Should Contain    [data-slot="ammo-approve-summary"]    14,000 of 14,000 RD A576    ${confirm}
    Click Role Element    button    Approve allocations    exact=${True}    within=${confirm}
    Node Should Contain    [data-slot="ammo-approved"]    Approved by    ${board}    20s
    Ammo Allocate Count Should Be    ${board}    0
    Role Count Should Reach    button    /Move up/    0    within=${board}
    Ammo Card Should Contain    ${board}    3    Allocated: 500 of
    Ammo Axe And Fit

Check Ammo Ask For Approval
    [Arguments]    ${width}    ${height}
    # The mock plays both people with one planner: this key makes them a drafter who may not approve (until removed).
    ${seed}=    Seed Script    gladm-mock-ammo-approver=no
    Open Ammo At    ${AMMO}?tab=priorities&pd=A576    ${width}    ${height}    seeds=${seed}
    ${board}=    Wait For Role Element    region    Board for A576    exact=${True}    timeout=30
    Role Count Should Reach    article    ${NONE}    4    within=${board}
    Role Count Should Reach    button    Approve allocations    0    within=${board}    exact=${True}
    # Nothing is saved yet, so there is nothing to ask about.
    Role Count Should Reach    button    Ask for approval    0    within=${board}    exact=${True}
    Ammo Lower Allocation    ${board}    1    500
    Node Should Contain    [data-slot="ammo-draft-status"]    Saved as draft    ${board}    20s
    ${ask}=    Wait For Role Element    button    Ask for approval    exact=${True}    within=${board}
    Ammo Axe And Fit
    Element Should Be Enabled Now    ${ask}
    Click Element    ${ask}
    ${asked}=    Set Variable    [data-slot="ammo-asked"]
    Node Should Contain    ${asked}    Waiting for approval since    ${board}    20s
    Node Should Contain    ${asked}    asked by    ${board}
    Role Count Should Reach    button    Ask for approval    0    within=${board}    exact=${True}
    # Saving again keeps it waiting.
    Ammo Lower Allocation    ${board}    1    100
    Node Should Contain    [data-slot="ammo-draft-status"]    Saved as draft    ${board}    20s
    Node Should Contain    ${asked}    Waiting for approval since    ${board}
    Ammo Axe And Fit
    # The approver: a line at the top of the Priorities tab says a draft is waiting (open the tab again to look).
    Remove Local Storage Item    gladm-mock-ammo-approver
    Click Role Element    tab    Requirements    exact=${True}
    Click Role Element    tab    Priorities    exact=${True}
    ${for_you}=    Set Variable    [data-slot="ammo-waiting-for-you"]
    Node Should Contain    ${for_you}    1 draft waiting for you    timeout=20s
    Ammo Axe And Fit
    Click Role Element    button    Open the A576 board    exact=${True}    within=${for_you}
    Location Should Match    pd\=A576

Check Ammo In Supply Menu
    ${is_mock}=    Is Mock Mode
    Open Supply Page    protected/logstat    1440    900    what=LOGSTAT
    ${rail}=    Set Variable    nav[aria-label="Main"] [data-slot="rail"]
    ${has}=    Role Shown Within    button    Supply    exact=${True}    within=${rail}    timeout=20
    Skip Live If    not ${has}    The live account's rail has no Supply.
    Open Desktop Rail Flyout    Supply
    Expand All Flyout Groups
    ${link}=    Wait For Role Element    link    Ammunition    exact=${True}    within=[data-slot="nav-flyout"]
    Attribute Should Match    ${link}    href    /protected/ammunition$
    Click Element    ${link}
    Verify Role Element Visible    heading    Ammunition    exact=${True}    level=1    timeout=20
    Supply Writes Should Not Have Been Tried

Check Ammo Two Planners
    Open Ammo At    ${AMMO}?tab=priorities&pd=A576    1440    900
    ${board}=    Wait For Role Element    region    Board for A576    exact=${True}    timeout=30
    ${status}=    Set Variable    [data-slot="ammo-draft-status"]
    Ammo Allocate Count Should Be    ${board}    4
    # The first draft needs no version: it saves.
    Ammo Lower Allocation    ${board}    1    500
    Node Should Contain    ${status}    Saved as draft    ${board}    20s
    # Another planner saves the same draft (the mock plays them), then this planner changes a card: refused.
    Set Local Storage Item    gladm-mock-ammo-other-save    yes
    Ammo Lower Allocation    ${board}    1    100
    Node Should Contain    ${status}    Not saved: Someone saved this draft since you opened it. Reload to see their changes.
    ...    ${board}    20s
    ${reload}=    Wait For Role Element    button    Reload    exact=${True}    within=${board}
    Click Element    ${reload}
    Wait For Loader Dismissed
    ${again}=    Wait For Role Element    region    Board for A576    exact=${True}    timeout=30
    Role Count Should Reach    article    ${NONE}    4    within=${again}

Check Ammo Unit Found By Typing
    Open Supply Page    ${AMMO}    1440    900    what=Ammunition
    ${picked}=    Pick Second Unit By Typing    main
    Should Not Be Equal    ${picked}[name]    ${picked}[was]
    Location Should Match    [?&]unit=\\d+
    Supply Writes Should Not Have Been Tried

# ==============================================================================
# fuel
# ==============================================================================
Fuel Overflow
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    RETURN    ${over}

Fuel Overflow Should Be At Most One
    [Arguments]    ${label}=${EMPTY}
    ${over}=    Fuel Overflow
    Should Be True    ${over} <= 1    ${label} The page is ${over}px wider than the window.

Fuel Axe Clean
    [Documentation]    expectAxeClean: notices dismissed, the whole page (WCAG 2.1 A/AA).
    Axe Clean Page

Open Fuel Point Drawer
    [Documentation]    Mock: Las Pulgas by its address (protected/fuel?open=SUPPLY_POINT:601:9001). Live: the fuel page and
    ...                its first place's details. Returns the drawer (a dialog).
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Go Supply Page    protected/fuel?open=SUPPLY_POINT%3A601%3A9001
        ${drawer}=    Wait For Role Element    dialog    Fuel point Las Pulgas    exact=${True}    timeout=30
    ELSE
        Go Supply Page    protected/fuel    Bulk fuel
        ${drawer}=    Open First Fuel Place
    END
    RETURN    ${drawer}

Open First Fuel Place
    [Documentation]    Live: the first place's "…: open the details" button; skips when the page lists no place.
    ${any}=    Role Shown Within    button    /: open the details$/    timeout=30
    Skip If    not ${any}    The live Bulk fuel page lists no fuel place for this account.
    Click Role Element    button    /: open the details$/
    ${drawer}=    Wait For Role Element    dialog    timeout=20
    RETURN    ${drawer}

Check Bulk Fuel Picture
    ${is_mock}=    Is Mock Mode
    Open Supply Page    ${LANDING_PATH}    1440    900
    # Count fuel is a phone action: not on a desktop's Today.
    Css Count Should Be    [data-slot="today-count-fuel"]    0
    Go Supply Page    protected/apps/supply    the Supply app
    Go Supply Page    protected/fuel    Bulk fuel
    Main Heading Should Be    Bulk fuel    exact=${True}
    ${table}=    Wait For Role Element    table    /Fuel by place/    timeout=30
    IF    ${is_mock}
        Role Count Should Reach    row    ${NONE}    7    within=${table}
        Node Text Should Become Pattern    [data-slot="fuel-sentence"]    places run out of fuel by
        ${rows}=    Execute Javascript    return [...arguments[0].querySelectorAll('tr')];    ARGUMENTS    ${table}
        Element Text Should Contain Now    ${rows}[1]    1st Distribution Support Battalion
        Element Text Should Contain Now    ${rows}[1]    Out of stock
        Element Text Should Contain Now    ${rows}[2]    Camp Talega FARP
    ELSE
        ${n}=    Count Role Elements    row    within=${table}
        Skip If    ${n} < 2    The live Bulk fuel page lists no fuel place for this account.
        Node Should Be Shown    [data-slot="fuel-sentence"]
    END
    Fuel Axe Clean
    # Filters: kind of place and how far ahead.
    ${places}=    Wait For Role Element    combobox    Places    exact=${True}
    # Live or local: the kinds the site has (FARP when offered, else its first kind).
    ${kinds}=    Get List Items    ${places}    values=${True}
    ${kind}=    Evaluate    'FARP' if 'FARP' in $kinds else next((k for k in $kinds if k != 'all'), 'all')
    Select From List By Value    ${places}    ${kind}
    IF    ${is_mock}    Role Count Should Reach    row    ${NONE}    2    within=${table}
    Click Role Element    radio    14 days    exact=${True}
    Location Should Match    window\=14
    Select From List By Value    ${places}    all
    Click Role Element    button    /Show only the places that need resupply/
    IF    ${is_mock}    Role Count Should Reach    row    ${NONE}    3    within=${table}
    # Request resupply on a red row: a new LSR with what is known filled in (not saved).
    IF    ${is_mock}
        Click Role Element    link    /^Request resupply for Camp Talega FARP/
        Location Should Match    /protected/requests/new\\?.*type=LSR
        Location Should Match    qty\=8200
    ELSE
        ${red}=    Count Role Elements    link    /^Request resupply for /
        IF    ${red} > 0
            Click Role Element    link    /^Request resupply for /
            Location Should Match    /protected/requests/new\\?.*type=LSR
        END
    END
    # A unit's red row goes through LOGSTAT's own Request resupply: the LOGSTAT line id.
    Go Supply Page    protected/fuel    Bulk fuel
    IF    ${is_mock}
        ${battalion}=    Row With Text    main    1st Distribution Support Battalion
        ${link}=    Wait For Role Element    link    /^Request resupply for/    within=${battalion}
        Attribute Should Match    ${link}    href    /protected/requests/new\\?type=LSR&resupply=110403$
        Element Text Should Not Contain Now    ${battalion}    Overdue since
    END
    # A place's name opens its drawer: burn-down with the forecast, count history, what to do.
    IF    ${is_mock}
        Click Role Element    button    /^Fuel point Las Pulgas, .*open the details/
        ${drawer}=    Wait For Role Element    dialog    Fuel point Las Pulgas    exact=${True}    timeout=20
    ELSE
        ${drawer}=    Open First Fuel Place
    END
    Location Should Match    open\=
    ${counts}=    Wait For Role Element    table    /counts/    within=${drawer}    timeout=20
    IF    ${is_mock}
        Location Should Match    open\=SUPPLY_POINT
        Role Count Should Reach    row    ${NONE}    4    within=${counts}
        Node Count Should Be    [data-slot="burndown-upper"]    1    ${drawer}
        Node Count Should Be    [data-slot="burndown-average"]    1    ${drawer}
        Node Count Should Be    [data-slot="burndown-delivery"]    1    ${drawer}
    END
    Fuel Axe Clean
    # Update count: the supply point's own edit form, in the drawer, with the count filled in; cancelled.
    ${update}=    Count Role Elements    button    Update count    exact=${True}    within=${drawer}
    IF    ${is_mock} or ${update} > 0
        Click Role Element    button    Update count    exact=${True}    within=${drawer}
        ${form}=    Node Element    [data-slot="fuel-update-count"]    ${drawer}
        Node Should Be Shown    ${form}
        ${how_many}=    Wait For Role Element    textbox    /^How many/    within=${form}
        IF    ${is_mock}
            Field Value Should Be    ${how_many}    4000
        ELSE
            Field Value Should Match    ${how_many}    ^[0-9.,]+$
        END
        Click Role Element    button    Cancel    exact=${True}    within=${drawer}
    END
    # Plan a run to here: a new TMR to the place, class III, the amount that fills it, needed by its run-out.
    Click Role Element    link    Plan a run to here    exact=${True}    within=${drawer}
    Location Should Match    /protected/requests/new\\?.*type=TMR
    IF    ${is_mock}
        Location Should Match    delivery\=\\d{4}-\\d\\d-\\d\\d
    ELSE
        # Needed by: the place's run-out (else its order-by) when one is ahead; none without two counts.
        ${url}=    Get Location
        IF    'delivery=' in $url
            Should Match Regexp    ${url}    delivery=\\d{4}-\\d\\d-\\d\\d
        ELSE
            Log    This place has no run-out or order-by date ahead, so Plan a run sets no needed-by date.    WARN
        END
    END
    IF    ${is_mock}
        Location Should Match    to\=Fuel(\\+|%20)point(\\+|%20)Las(\\+|%20)Pulgas
        Location Should Match    qty\=2000
    END
    # The fuel point's card on the Operations map, from the drawer; its label says what kind it is.
    ${drawer}=    Open Fuel Point Drawer
    ${map}=    Count Role Elements    link    Open on the map    exact=${True}    within=${drawer}
    IF    not ${is_mock} and ${map} == 0
        Supply Writes Should Not Have Been Tried
        Skip    The live account's first fuel place is a unit (Open on LOGSTAT), not a fuel point on the map.
    END
    Click Role Element    link    Open on the map    exact=${True}    within=${drawer}
    Location Should Match    focus\=supply%3A|focus=supply:
    IF    ${is_mock}
        Location Should Match    focus\=supply%3A601|focus=supply:601
        Verify Role Element Visible    region    Supply point: Fuel point Las Pulgas    exact=${True}    timeout=30
        Node Should Contain    [data-slot="ops-supply-label"]    Fuel point · Class III
    ELSE
        # The focused point's own card (other supply points on the map have labels too); it holds fuel (Class III),
        # which a point with several classes may list under "and N more" in its label.
        ${card}=    Wait For Role Element    region    /^Supply point: /    timeout=30
        Wait Until Keyword Succeeds    15s    500ms    Element Text Should Contain Now    ${card}    Class III
    END
    Supply Writes Should Not Have Been Tried

Node Text Should Become Pattern
    [Arguments]    ${css}    ${pattern}    ${timeout}=15s
    Node Should Match    ${css}    ${pattern}    timeout=${timeout}

Element Text Should Not Contain Now
    [Arguments]    ${element}    ${unexpected}
    ${text}=    Element Text    ${element}
    Should Not Contain    ${text}    ${unexpected}

Check Bulk Fuel Fits
    [Documentation]    Sizes set on desktop Chromium (no touch).
    [Arguments]    ${width}    ${height}
    Open Supply Page    protected/fuel    ${width}    ${height}    touch=${False}    what=Bulk fuel
    Main Heading Should Be    Bulk fuel    exact=${True}
    Node Should Be Shown    [data-slot="fuel-dashboard"]    timeout=30s
    Fuel Overflow Should Be At Most One    ${width}x${height}
    # #273: every Show segment holds its words ("Need resupply (0)" ran past its edge).
    ${spills}=    Execute Javascript
    ...    const g = [...document.querySelectorAll('[role="radiogroup"]')].find((r) => (r.getAttribute('aria-label') || '') === 'Show');
    ...    return g ? [...g.querySelectorAll('[data-slot="segmented-control-item"]')].filter((el) => el.scrollWidth - el.clientWidth > 0).map((el) => el.textContent) : [];
    Should Be Empty    ${spills}    Show segments past their edge at ${width}x${height}: ${spills}
    # The Look ahead label lines up with the Places label (on one row on a desktop; it wraps below that).
    IF    ${width} >= 1200
        ${tops}=    Execute Javascript
        ...    const top = (t) => { const el = [...document.querySelectorAll('body *')].find((e) => (e.textContent || '').trim() === t && ![...e.children].some((c) => (c.textContent || '').trim() === t)); return el ? el.getBoundingClientRect().y : -1; };
        ...    return [top('Look ahead'), top('Places')];
        Should Be True    abs(${tops}[0] - ${tops}[1]) <= 1    Look ahead (${tops}[0]) and Places (${tops}[1]) are not on one line.
    END
    # The drawer fits too.
    ${drawer}=    Open Fuel Point Drawer
    Wait For Role Element    table    within=${drawer}    timeout=20
    Fuel Overflow Should Be At Most One    drawer ${width}x${height}
    Supply Writes Should Not Have Been Tried

Check Bulk Fuel Phone Cards
    ${is_mock}=    Is Mock Mode
    Open Supply Page    protected/fuel    390    844    what=Bulk fuel
    ${list}=    Wait For Role Element    list    Fuel by place    exact=${True}    timeout=30
    IF    ${is_mock}
        Role Count Should Reach    article    ${NONE}    6    within=${list}
        ${cards}=    Execute Javascript    return [...arguments[0].querySelectorAll('article')];    ARGUMENTS    ${list}
        Element Text Should Contain Now    ${cards}[1]    Camp Talega FARP
        Element Text Should Contain Now    ${cards}[1]    Runs out
    ELSE
        ${n}=    Count Role Elements    article    within=${list}
        Skip If    ${n} == 0    The live Bulk fuel page lists no fuel place for this account.
    END
    Role Count Should Reach    table    ${NONE}    0
    Fuel Overflow Should Be At Most One
    Fuel Axe Clean
    # The drawer on a phone: from the bottom, burn-down and history.
    IF    ${is_mock}
        Click Role Element    button    /^Camp Talega FARP, /    within=${list}
        ${drawer}=    Wait For Role Element    dialog    Camp Talega FARP    exact=${True}    timeout=20
    ELSE
        Click Role Element    button    /, /    within=${list}
        ${drawer}=    Wait For Role Element    dialog    timeout=20
    END
    Verify Role Element Visible    link    Plan a run to here    exact=${True}    within=${drawer}
    ${counts}=    Wait For Role Element    table    /counts/    within=${drawer}    timeout=20
    # This FARP is not on the mock map: its current count still shows as the one count.
    IF    ${is_mock}    Role Count Should Reach    row    ${NONE}    2    within=${counts}
    Fuel Overflow Should Be At Most One
    Fuel Axe Clean
    Supply Writes Should Not Have Been Tried

Element Height Should Be At Least
    [Arguments]    ${element}    ${min}    ${what}=The element
    ${box}=    Element Box    ${element}
    Should Be True    ${box}[height] >= ${min}    ${what} is ${box}[height]px high, under ${min}px.

Check Count Fuel On A Phone
    ${is_mock}=    Is Mock Mode
    Open Supply Page    ${LANDING_PATH}    390    844
    # Today: one tap to count my unit's fuel point.
    ${quick}=    Set Variable    [data-slot="today-count-fuel"]
    ${offered}=    Run Keyword And Return Status    Verify Role Element Visible    link    Count fuel    exact=${True}
    ...    within=${quick}    timeout=20
    IF    not ${is_mock}
        Skip If    not ${offered}    Today offers this live account no Count fuel (its unit has no fuel point).
    END
    ${count}=    Wait For Role Element    link    Count fuel    exact=${True}    within=${quick}
    Element Height Should Be At Least    ${count}    44    Count fuel
    Click Element    ${count}
    Location Should Match    /protected/fuel/count\\?point=SUPPLY_POINT
    Verify Role Element Visible    heading    Count fuel    exact=${True}    level=1    timeout=20
    # It opens on the fuel point that runs out first (none counted on this phone yet), with the last count.
    IF    ${is_mock}
        ${form}=    Wait For Role Element    form    Count fuel at Fuel point Las Pulgas    exact=${True}    timeout=20
        Node Should Contain    [data-slot="fuel-count-last"]    4,000    ${form}
    ELSE
        ${form}=    Wait For Role Element    form    /^Count fuel at /    timeout=20
    END
    # Big keys: 44 px or more.
    ${keypad}=    Wait For Role Element    group    Keypad    exact=${True}    within=${form}
    ${small}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('button')].filter((b) => b.getBoundingClientRect().height < 44).map((b) => b.getAttribute('aria-label') || b.textContent);
    ...    ARGUMENTS    ${keypad}
    Should Be Empty    ${small}    Keypad keys under 44 px: ${small}
    FOR    ${key}    IN    3    5    0    0
        Click Role Element    button    ${key}    exact=${True}    within=${keypad}
    END
    ${gallons}=    Labelled Control    ${form}    Gallons in the point now
    Field Value Should Be    ${gallons}    3,500
    IF    ${is_mock}
        Node Should Contain    [data-slot="fuel-count-change"]    −500    ${form}
        Node Should Contain    [data-slot="fuel-count-change"]    58% full    ${form}
    ELSE
        Node Should Match    [data-slot="fuel-count-change"]    % full    ${form}
    END
    Fuel Overflow Should Be At Most One
    Fuel Axe Clean
    IF    ${is_mock}
        Click Role Element    button    Save count    exact=${True}    within=${form}
        ${saved}=    Set Variable    [data-slot="fuel-count-saved"]
        Verify Role Element Visible    heading    Count saved    exact=${True}    within=${saved}    timeout=20
        Node Should Match    ${saved}    Fuel point Las Pulgas now holds 3,500 \\S+: 58% full, about \\d+ days? of supply\\.
        Fuel Axe Clean
        Click Role Element    button    Undo    exact=${True}    within=${saved}
        Main Text Should Match Line    ^Undone: the count is back to 4,000
    ELSE
        Verify Role Element Visible    button    Save count    exact=${True}    within=${form}
    END
    # Phone landscape: the keypad sits beside the figures and everything fits.
    Set Touch Viewport    844    390
    Go Supply Page    protected/fuel/count    Count fuel
    ${wide}=    Wait For Role Element    form    /^Count fuel at /    timeout=20
    # This phone counted Las Pulgas last, so it opens there again.
    IF    ${is_mock}
        Wait For Role Element    form    Count fuel at Fuel point Las Pulgas    exact=${True}    timeout=10
    END
    ${pad}=    Wait For Role Element    group    Keypad    exact=${True}    within=${wide}
    Click Role Element    button    9    exact=${True}    within=${pad}
    ${save}=    Wait For Role Element    button    Save count    exact=${True}    within=${wide}
    Element Should Be Enabled Now    ${save}
    Fuel Overflow Should Be At Most One
    ${pad_box}=    Element Box    ${pad}
    ${value}=    Labelled Control    ${wide}    Gallons in the point now
    ${value_box}=    Element Box    ${value}
    Should Be True    ${pad_box}[x] > ${value_box}[x] + ${value_box}[width] - 1    The keypad is not beside the figures.
    Fuel Axe Clean
    Supply Writes Should Not Have Been Tried

# ==============================================================================
# gcss-service-requests
# ==============================================================================
Open Gcss Unit Panel
    [Documentation]    Mock: 1st DSB (unit 110). Live: the account's own unit; skips when it has no GCSS-MC panel. Returns
    ...                the panel.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Supply Page    protected/units/directory/110    ${width}    ${height}    touch=${False}
        Main Heading Should Be    1st Distribution Support Battalion    timeout=30    exact=${True}
    ELSE
        Open Supply Page    ${LANDING_PATH}    ${width}    ${height}    touch=${False}
        Skip If Site Has No Gcss Data    units or service requests
        ${unit}=    Own Unit
        Skip If    $unit is None    The live account has no unit.
        Go Supply Page    protected/units/directory/${unit}[id]    the unit page
        Main Heading Should Be    /./    timeout=30
    END
    ${shown}=    Role Shown Within    region    ${GCSS_PANEL}    timeout=20    exact=${True}
    Skip Live If    not ${shown}    The live unit page has no GCSS-MC panel (GCSS-MC is not on this site or not for this unit).
    ${panel}=    Wait For Role Element    region    ${GCSS_PANEL}    exact=${True}
    RETURN    ${panel}

Gcss Open Service Requests
    [Documentation]    The panel's open SR list (skips on live when the unit has none).
    [Arguments]    ${panel}
    ${shown}=    Role Shown Within    list    /^Open service requests, /    timeout=20    within=${panel}
    Skip Live If    not ${shown}    The live unit has no open GCSS-MC service request.
    ${list}=    Wait For Role Element    list    /^Open service requests, /    within=${panel}
    RETURN    ${list}

Check Gcss Unit Panel
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${panel}=    Open Gcss Unit Panel    ${width}    ${height}
    # Unit details side by side: two values differ, none is changed for you.
    ${rows}=    Wait For Role Element    list    /^What GCSS-MC and GLADM say about /    within=${panel}    timeout=20
    IF    ${is_mock}
        Wait For Role Element    list    What GCSS-MC and GLADM say about 1st DSB    exact=${True}    within=${panel}
        Role Count Should Reach    listitem    ${NONE}    4    within=${rows}
        Node Text Count Should Be    ${rows}    Different    2    exact=${True}
        Node Text Should Be Shown    ${panel}    /2 values differ between GCSS-MC and GLADM/
    END
    Role Count Should Reach    button    ${GCSS_APPLY}    0    within=${panel}
    # Open service requests, with the units under it: counts and the most urgent first.
    ${tiles}=    Node Element    [aria-label^="Service requests, "]    ${panel}    20s
    IF    ${is_mock}
        Element Text Should Contain Now    ${tiles}    Open5
        Element Text Should Contain Now    ${tiles}    Down for repair (deadlined)4
    ELSE
        Element Text Should Contain Now    ${tiles}    Open
    END
    ${list}=    Gcss Open Service Requests    ${panel}
    ${first}=    Wait For Role Element    button    within=${list}
    ${sr}=    Get Element Attribute    ${first}    aria-label
    IF    ${is_mock}
        Element Text Should Contain Now    ${first}    PRAC-SR-0001
        Element Text Should Contain Now    ${first}    Down 6 days
    END
    Page And Main Should Not Scroll Sideways
    Axe Clean Page
    Click Element    ${first}
    IF    ${is_mock}
        ${sheet}=    Wait For Role Element    dialog    Service request PRAC-SR-0001    exact=${True}    timeout=20
    ELSE
        ${sheet}=    Wait For Role Element    dialog    /^Service request /    timeout=20
    END
    ${parts}=    Role Shown Within    list    Parts    exact=${True}    within=${sheet}    timeout=10
    IF    ${is_mock}
        ${list_parts}=    Wait For Role Element    list    Parts    exact=${True}    within=${sheet}
        Role Count Should Reach    listitem    ${NONE}    3    within=${list_parts}
        Node Text Should Be Shown    ${list_parts}    On order    exact=${True}
    END
    ${history}=    Wait For Role Element    list    Status history, newest first    exact=${True}    within=${sheet}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${history}
    ${entry}=    Wait For Role Element    listitem    within=${history}
    IF    ${is_mock}    Element Text Should Contain Now    ${entry}    Waiting on parts
    Axe Clean Page
    # On to the vehicle's own page, GCSS tab.
    Click Role Element    link    Open the vehicle in GLADM    exact=${True}    within=${sheet}
    IF    ${is_mock}
        Location Should Match    records/equipment/5004\\?tab=gcss
    ELSE
        Location Should Match    records/equipment/\\d+\\?tab=gcss
    END
    Supply Writes Should Not Have Been Tried

Check Gcss Vehicle Tab
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Supply Page    protected/records/equipment/5004?tab=gcss    ${width}    ${height}    touch=${False}
    ELSE
        ${panel}=    Open Gcss Unit Panel    ${width}    ${height}
        ${list}=    Gcss Open Service Requests    ${panel}
        Click Role Element    button    within=${list}
        ${sheet}=    Wait For Role Element    dialog    /^Service request /    timeout=20
        Click Role Element    link    Open the vehicle in GLADM    exact=${True}    within=${sheet}
        Location Should Match    records/equipment/\\d+\\?tab=gcss
    END
    ${vehicle}=    Wait For Role Element    region    Service requests in GCSS-MC    exact=${True}    timeout=30
    ${open}=    Wait For Role Element    list    Open service requests    exact=${True}    within=${vehicle}    timeout=20
    ${card}=    Wait For Role Element    button    within=${open}
    IF    ${is_mock}
        Element Text Should Contain Now    ${card}    PRAC-SR-0001
        Element Text Should Contain Now    ${card}    Down 6 days
        Element Text Should Contain Now    ${card}    2 parts not issued yet (1 on order)
    ELSE
        Element Text Should Match Now    ${card}    \\S
    END
    Page And Main Should Not Scroll Sideways
    Axe Clean Page
    Supply Writes Should Not Have Been Tried

Check Gcss Sub Units Off
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${panel}=    Open Gcss Unit Panel    ${width}    ${height}
    Node Should Be Shown    [aria-label^="Service requests, "]    ${panel}    20s
    ${box}=    Wait For Role Element    checkbox    /sub-units/i    within=${panel}
    ${was}=    Is Element Checked    ${box}
    Click Element    ${box}
    ${now}=    Evaluate    not ${was}
    Element Checked Should Be    ${box}    ${now}
    IF    ${is_mock}
        Node Text Should Be Shown    ${panel}    No open service requests for 1st DSB.
    END
    Supply Writes Should Not Have Been Tried

Check Gcss Items
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    # The mock user is a unit supervisor: one of the roles with the server's gcss_items view (V812).
    Open Supply Page    protected/records/catalog/gcss-items    ${width}    ${height}    touch=${False}    what=GCSS-MC items
    Main Heading Should Be    GCSS-MC items    timeout=30    exact=${True}
    Skip If Site Has No Gcss Data    items
    ${counts}=    Node Element    [aria-label="GCSS-MC items on this site"]    timeout=20s
    IF    ${is_mock}
        Element Text Should Contain Now    ${counts}    Matched in GLADM4
        Element Text Should Contain Now    ${counts}    Differ from GLADM3
    ELSE
        Element Text Should Contain Now    ${counts}    Matched in GLADM
    END
    Role Count Should Reach    button    /apply|accept|overwrite|use gcss|reject/i    0
    ${listed}=    Role Shown Within    list    Items that differ from GLADM, by NSN    exact=${True}    timeout=15
    Skip Live If    not ${listed}    No live GCSS-MC item differs from GLADM.
    ${list}=    Wait For Role Element    list    Items that differ from GLADM, by NSN    exact=${True}
    IF    ${is_mock}
        Role Count Should Reach    button    /^Item /    3    within=${list}
        ${mk23}=    Wait For Role Element    list    What differs for 2320-01-523-7681    exact=${True}    within=${list}
        Node Text Should Be Shown    ${mk23}    D1059
    END
    Page And Main Should Not Scroll Sideways
    Axe Clean Page
    IF    ${is_mock}
        Click Role Element    button    /2610-01-458-7428/    within=${list}
        ${sheet}=    Wait For Role Element    dialog    Item 2610-01-458-7428    exact=${True}    timeout=20
        ${rows}=    Wait For Role Element    list    What GCSS-MC and GLADM say about 2610-01-458-7428    exact=${True}
        ...    within=${sheet}
        Role Count Should Reach    listitem    ${NONE}    7    within=${rows}
        Node Text Should Be Shown    ${sheet}    2 values differ
    ELSE
        ${item}=    Wait For Role Element    button    /^Item /    within=${list}
        ${name}=    Get Element Attribute    ${item}    aria-label
        ${nsn}=    Evaluate    (re.search(r'\\d{4}-\\d{2}-\\d{3}-\\d{4}', $name) or re.search(r'^Item (\\S+?):', $name)).group(0).replace('Item ', '').rstrip(':')    modules=re
        Click Element    ${item}
        ${sheet}=    Wait For Role Element    dialog    /^Item /    timeout=20
        Wait For Role Element    list    /^What GCSS-MC and GLADM say about /    within=${sheet}
    END
    Axe Clean Page
    Press Escape
    Element Should Be Gone Within    ${sheet}
    # A full NSN opens the item directly, even one GLADM's catalog does not hold.
    IF    ${is_mock}
        Fill Role Element    searchbox    /Find an item/    5120-00-293-9296
        Click Role Element    button    Open item 5120-00-293-9296    exact=${True}
        ${shovel}=    Wait For Role Element    dialog    Item 5120-00-293-9296    exact=${True}    timeout=20
        Node Text Should Be Shown    ${shovel}    /GLADM’s catalog has no vehicle model/
    ELSE
        ${full}=    Evaluate    bool(re.fullmatch(r'\\d{4}-\\d{2}-\\d{3}-\\d{4}', $nsn))    modules=re
        IF    ${full}
            Fill Role Element    searchbox    /Find an item/    ${nsn}
            Click Role Element    button    Open item ${nsn}    exact=${True}
            Wait For Role Element    dialog    Item ${nsn}    exact=${True}    timeout=20
        END
    END
    Supply Writes Should Not Have Been Tried

Check Gcss Dispatcher Refused
    [Arguments]    ${width}    ${height}
    Open Supply Page    protected/records/catalog/gcss-items    ${width}    ${height}    touch=${False}
    ...    roles=["GENERALUSER","DISPATCHER"]    as_role_login=${True}
    Location Should Match    accessdenied    timeout=20

# ==============================================================================
# itemeyes.spec.ts (mock: src/modules/itemeyes/testing; every step as a mock role)
# ==============================================================================
Ie Open
    [Documentation]    asRoles + page.goto at the spec's one size (390x844, touch), with extra mock seeds.
    [Arguments]    ${path}    ${roles}    ${seeds}=${NONE}
    Open Supply Page    ${path}    390    844    roles=${roles}    seeds=${seeds}    what=ItemEyes

Ie Chain At
    [Documentation]    chainAt: Bravo's discrepancy package starts at a step of the endorsement chain (a mock preset).
    [Arguments]    ${step}
    ${js}=    Seed Script    gladm.mock.itemeyes.chain=${step}
    RETURN    ${js}

Ie Checked
    [Documentation]    checked: axe (WCAG 2.1 A/AA) on main and nothing wider than the window.
    Axe Clean In    main
    Page Overflow Should Be At Most    0

Ie Find
    [Documentation]    page.locator(css, {hasText}) (first shown, else first), then .locator(inner) in it when given.
    ...                None when nothing matches. hasText is a case-insensitive part of the text, as Playwright's.
    [Arguments]    ${css}    ${has}=${EMPTY}    ${inner}=${NONE}
    ${el}=    Execute Javascript
    ...    const has = (arguments[1] || '').toLowerCase(); const inner = arguments[2];
    ...    const all = [...document.querySelectorAll(arguments[0])].filter((el) => !has || (el.textContent || '').toLowerCase().includes(has));
    ...    const host = all.find((el) => el.getClientRects().length > 0) || all[0] || null;
    ...    if (!host) return null; return inner ? host.querySelector(inner) : host;
    ...    ARGUMENTS    ${css}    ${has}    ${inner}
    RETURN    ${el}

Ie Element
    [Documentation]    Ie Find, waited for.
    [Arguments]    ${css}    ${has}=${EMPTY}    ${inner}=${NONE}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Ie Element Now    ${css}    ${has}    ${inner}
    RETURN    ${el}

Ie Element Now
    [Arguments]    ${css}    ${has}    ${inner}
    ${el}=    Ie Find    ${css}    ${has}    ${inner}
    Should Not Be Equal    ${el}    ${None}    Nothing matches ${css} with "${has}" (${inner}).
    RETURN    ${el}

Ie Should Contain
    [Documentation]    locator(css, {hasText}).locator(inner) toContainText (waits; found again on each try).
    [Arguments]    ${css}    ${has}    ${inner}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Ie Contains Now    ${css}    ${has}    ${inner}    ${expected}

Ie Contains Now
    [Arguments]    ${css}    ${has}    ${inner}    ${expected}
    ${el}=    Ie Element Now    ${css}    ${has}    ${inner}
    ${text}=    Element Text    ${el}
    Should Contain    ${text}    ${expected}

Ie Should Not Contain
    [Arguments]    ${css}    ${has}    ${inner}    ${unexpected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Ie Lacks Now    ${css}    ${has}    ${inner}    ${unexpected}

Ie Lacks Now
    [Arguments]    ${css}    ${has}    ${inner}    ${unexpected}
    ${el}=    Ie Element Now    ${css}    ${has}    ${inner}
    ${text}=    Element Text    ${el}
    Should Not Contain    ${text}    ${unexpected}

Ie Click
    [Documentation]    Waits for locator(css, {hasText}).locator(inner), scrolls it into view and clicks it.
    [Arguments]    ${css}    ${has}=${EMPTY}    ${inner}=${NONE}    ${timeout}=15s
    ${el}=    Ie Element    ${css}    ${has}    ${inner}    ${timeout}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${el}
    Click Element    ${el}

Ie Inner Count Should Be
    [Documentation]    locator(css, {hasText}).locator(inner) toHaveCount (attached ones; 0 when the host is not there).
    [Arguments]    ${css}    ${has}    ${inner}    ${count}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Ie Inner Count Is    ${css}    ${has}    ${inner}    ${count}

Ie Inner Count Is
    [Arguments]    ${css}    ${has}    ${inner}    ${count}
    ${host}=    Ie Find    ${css}    ${has}
    ${n}=    Execute Javascript    return arguments[0] ? arguments[0].querySelectorAll(arguments[1]).length : 0;
    ...    ARGUMENTS    ${host}    ${inner}
    Should Be Equal As Integers    ${n}    ${count}    ${inner} in ${css} ("${has}"): ${n}, not ${count}.

Ie Nth
    [Documentation]    page.locator(css).nth(index), waited for.
    [Arguments]    ${css}    ${index}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Ie Nth Now    ${css}    ${index}
    RETURN    ${el}

Ie Nth Now
    [Arguments]    ${css}    ${index}
    ${el}=    Execute Javascript    return document.querySelectorAll(arguments[0])[arguments[1]] || null;
    ...    ARGUMENTS    ${css}    ${index}
    Should Not Be Equal    ${el}    ${None}    No ${css} at ${index}.
    RETURN    ${el}

Ie Shown Count Should Be
    [Documentation]    locator('css:visible') toHaveCount.
    [Arguments]    ${css}    ${count}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Ie Shown Count Is    ${css}    ${count}

Ie Shown Count Is
    [Arguments]    ${css}    ${count}
    ${n}=    Execute Javascript
    ...    return [...document.querySelectorAll(arguments[0])].filter((el) => el.getClientRects().length > 0).length;
    ...    ARGUMENTS    ${css}
    Should Be Equal As Integers    ${n}    ${count}    ${n} shown ${css}, not ${count}.

Ie Attribute Should Not Be
    [Documentation]    not.toHaveAttribute(name, value): absent or another value.
    [Arguments]    ${css}    ${attribute}    ${value}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Ie Attribute Is Not    ${css}    ${attribute}    ${value}

Ie Attribute Is Not
    [Arguments]    ${css}    ${attribute}    ${value}
    ${now}=    Execute Javascript
    ...    const el = document.querySelector(arguments[0]); return el ? el.getAttribute(arguments[1]) : null;
    ...    ARGUMENTS    ${css}    ${attribute}
    Should Not Be Equal    ${now}    ${value}    ${css} still has ${attribute}="${value}".

Ie Element Attribute Should Be
    [Documentation]    toHaveAttribute on an element found earlier (null when absent).
    [Arguments]    ${element}    ${attribute}    ${expected}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Ie Element Attribute Is    ${element}    ${attribute}    ${expected}

Ie Element Attribute Is
    [Arguments]    ${element}    ${attribute}    ${expected}
    ${now}=    Execute Javascript    return arguments[0].getAttribute(arguments[1]);    ARGUMENTS    ${element}    ${attribute}
    Should Be Equal    ${now}    ${expected}

Ie Element Attribute Should Not Be
    [Arguments]    ${element}    ${attribute}    ${value}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Ie Element Attribute Is Not    ${element}    ${attribute}    ${value}

Ie Element Attribute Is Not
    [Arguments]    ${element}    ${attribute}    ${value}
    ${now}=    Execute Javascript    return arguments[0].getAttribute(arguments[1]);    ARGUMENTS    ${element}    ${attribute}
    Should Not Be Equal    ${now}    ${value}

Ie Expand All
    [Documentation]    expandAll: the count list starts with its TAMCNs folded; Expand all opens them (when offered).
    ${n}=    Node Count    [data-slot=itemeyes-count-fold-all]
    IF    ${n} == 0    RETURN
    ${text}=    Node Text    [data-slot=itemeyes-count-fold-all]
    IF    'Expand all' in $text
        Click Node    [data-slot=itemeyes-count-fold-all]
        Node Text Should Be    [data-slot=itemeyes-count-fold-all]    Collapse all
    END

Ie Open Account
    [Documentation]    openAccount: an account from Supply's RO Accounts list (on a phone the first screen; RO Accounts
    ...                goes back to it).
    [Arguments]    ${unit}
    Wait Until Keyword Succeeds    45s    500ms    Node Shown Now    [data-slot=itemeyes-accounts], [data-slot=itemeyes-cmr]
    ${item}=    Set Variable    [data-slot=itemeyes-account][data-unit="${unit}"]
    ${shown}=    Node Is Shown    ${item}
    IF    not ${shown}    Click Node    [data-slot=itemeyes-accounts-open]
    Click Node    ${item}
    Node Should Be Shown    [data-slot=itemeyes-cmr][data-unit="${unit}"]

Ie Open Tab
    [Documentation]    openTab: a tab of the account navigation (side list, tablet drawer or phone bottom bar).
    [Arguments]    ${tab}
    ${drawer}=    Node Is Shown    [data-slot=itemeyes-account-nav-open]
    IF    ${drawer}    Click Node    [data-slot=itemeyes-account-nav-open]
    ${el}=    Wait Until Keyword Succeeds    10s    250ms    Ie Shown Node Now    [data-slot=itemeyes-account-tab][data-tab=${tab}]
    Click Element    ${el}

Ie Shown Node Now
    [Documentation]    The first shown element matching ${css} (locator(':visible')).
    [Arguments]    ${css}
    ${el}=    Execute Javascript
    ...    return [...document.querySelectorAll(arguments[0])].find((el) => el.getClientRects().length > 0) || null;
    ...    ARGUMENTS    ${css}
    Should Not Be Equal    ${el}    ${None}    No shown ${css}.
    RETURN    ${el}

Ie Choose Bytes
    [Documentation]    setInputFiles({name, buffer}): writes ${content} (\\n a new line) to a file named ${name} (a folder per
    ...                test) and chooses it in the file input ${input} (an element or a locator).
    [Arguments]    ${input}    ${name}    ${content}
    ${dir}=    Set Variable    ${IE_FILES_DIR}${/}${TEST NAME}
    Create Directory    ${dir}
    Create File    ${dir}${/}${name}    ${content}
    Choose File    ${input}    ${dir}${/}${name}

Ie Fetch Text
    [Documentation]    page.request.get(href) from the page (its origin): {status, text}.
    [Arguments]    ${href}
    ${got}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    fetch(arguments[0], {credentials: 'include'}).then((r) => r.text().then((t) => done({status: r.status, text: t.slice(0, 4000)}))).catch((e) => done({status: -1, text: String(e)}));
    ...    ARGUMENTS    ${href}
    RETURN    ${got}

Ie My Inventories Should Show
    [Documentation]    The RO's "Your inventories" with H&S Company's quarterly (45 s), then the app shell.
    Node Should Contain    [data-slot=itemeyes-my-inventories]    ${IE_HS_QUARTERLY}    timeout=45s
    Wait For App Shell

Ie Reload With
    [Documentation]    Another seed before the page, then page.reload() (the mock store starts over with it).
    [Arguments]    ${script}
    Add CDP Init Script    ${script}
    Reload Page
    Wait For App Shell

# ------------------------------------------------------------------------------
# Slice 1: the CMR
# ------------------------------------------------------------------------------
Check Ie Responsible Officer Opens The CMR
    Ie Open    protected/apps    ${IE_RO}
    Node Should Be Shown    [data-slot=apps-page]    timeout=45s
    Wait For App Shell
    ${tile}=    Set Variable    [data-slot=app-tile][data-app=itemeyes]
    Node Should Contain    ${tile}    ItemEyes
    ${link}=    Wait For Role Element    link    within=${tile}
    Click Element    ${link}
    # The CMR: who answers for it, the totals, the lines.
    Verify Role Element Visible    heading    ItemEyes    exact=${True}    level=1    timeout=30
    Location Should Match    /protected/itemeyes$
    Node Should Contain    [data-slot=itemeyes-ro]    1stLt Hana Abernathy
    Node Should Contain    [data-slot=itemeyes-ri]    GySgt Jonah Fenwick
    Node Should Contain    [data-slot=itemeyes-totals]    7 lines
    Node Count Should Be    [data-slot=itemeyes-lines] tbody tr    7
    # Only supply staff import a CMR.
    Node Count Should Be    [data-slot=itemeyes-import]    0
    Ie Checked
    # Search: part of a name, then an NSN typed without dashes.
    ${search}=    Node Element    [data-slot=itemeyes-search]
    Fill Field    ${search}    PRC-152
    Node Count Should Be    [data-slot=itemeyes-lines] tbody tr    2
    Node Text Should Be Shown    body    2 of 7 lines match “PRC-152”.
    Fill Field    ${search}    0000009630005
    Node Count Should Be    [data-slot=itemeyes-lines] tbody tr    1
    Node Should Contain    [data-slot=itemeyes-lines]    AN/PVS-14
    Fill Field    ${search}    ${EMPTY}
    # A CMR nobody has signed for.
    ${cmr}=    Wait For Role Element    combobox    CMR    exact=${True}
    Select From List By Value    ${cmr}    961000014
    Node Should Contain    [data-slot=itemeyes-no-ro]    No Responsible Officer.
    Ie Checked

# ------------------------------------------------------------------------------
# Slice 2: import
# ------------------------------------------------------------------------------
Check Ie Supply Officer Imports A CMR File
    Ie Open    protected/itemeyes    ${IE_SUPPLY}
    Node Should Be Shown    [data-slot=itemeyes-import]    timeout=45s
    Wait For App Shell
    Click Node    [data-slot=itemeyes-import]
    # Step 1: the file (the practice CMR shipped with GLADM), under the UI's base path, and it really downloads.
    Verify Role Element Visible    heading    Import a CMR    exact=${True}    level=1    timeout=20
    Node Attribute Should Be    [data-slot=ie-practice-file]    href    /sgen-tcp/files/itemeyes/PRACTICE-CMR-CLB-92.csv
    ${href}=    Execute Javascript    return document.querySelector('[data-slot=ie-practice-file]').getAttribute('href');
    ${got}=    Ie Fetch Text    ${href}
    Should Be Equal As Integers    ${got}[status]    200
    Should Contain    ${got}[text]    NSN
    Choose File    css:[data-slot=ie-import-input]    ${IE_PRACTICE_CMR}
    Node Text Should Be Shown    body    PRACTICE-CMR-CLB-92.csv
    Ie Checked
    Click Node    [data-slot=ie-next-1]
    # Step 2: the suggested matches; unused columns are listed.
    Node Text Should Be    [data-slot=ie-import-progress]    Step 2 of 4
    ${nsn}=    Wait For Role Element    combobox    NSN (needed)    exact=${True}
    Field Value Should Be    ${nsn}    NSN
    Node Should Contain    [data-slot=ie-unused]    Extended Price
    Ie Checked
    Click Node    [data-slot=ie-next-2]
    # Step 3: the check: totals, reasons, flagged rows; Load waits for the confirmation.
    Node Text Should Be    [data-slot=ie-import-progress]    Step 3 of 4
    Node Should Contain    [data-slot=ie-check-totals]    4 flagged
    Node Should Contain    [data-slot=ie-reasons]    Serial number missing: 1 row
    Node Count Should Be    [data-slot=ie-check-rows] [data-status=flagged]    4
    Ie Checked
    Node Should Be Disabled    [data-slot=ie-load]
    Click Role Element    checkbox    Yes, mark these 2 lines no longer on the CMR    exact=${True}
    Node Should Be Enabled    [data-slot=ie-load]
    Click Node    [data-slot=ie-load]
    # Step 4: loaded.
    Node Should Contain    [data-slot=ie-import-done]    2 lines added, 1 line changed, 2 lines marked no longer on the CMR.
    Ie Checked

# ------------------------------------------------------------------------------
# Slice 3 and FSMAO parity: scheduling
# ------------------------------------------------------------------------------
Check Ie Supply Officer Schedules And Cancels
    Ie Open    protected/itemeyes    ${IE_SUPPLY}
    Ie Open Account    961000006
    Node Should Be Shown    [data-slot=itemeyes-inventories]    timeout=45s
    Wait For App Shell
    # H&S Company: the quarterly was to start 6 days ago (FSMAO flow: the date is a start date).
    Node Should Contain    [data-slot=itemeyes-inventories] [data-overdue]    Ready to start, 6 days late
    Ie Checked
    # Alpha Company's annual is being counted: one inventory in progress per CMR.
    Ie Open Account    961000007
    Node Should Be Shown    [data-slot=itemeyes-ro-not-linked]
    Click Node    [data-slot=itemeyes-schedule]
    ${dialog}=    Set Variable    [data-slot=itemeyes-schedule-dialog]
    Node Should Contain    ${dialog} [data-slot=itemeyes-schedule-running]    CMR inventory already in progress for
    Click Role Element    button    Back    exact=${True}
    # CLD 921 has no Responsible Officer: the form says so first. Schedule with the defaults.
    Ie Open Account    961000014
    Click Node    [data-slot=itemeyes-schedule]
    Node Should Contain    [data-slot=itemeyes-schedule-no-ro]    assign one first or the inventory has no owner
    ${kind}=    Wait For Role Element    combobox    What kind    exact=${True}
    Field Value Should Be    ${kind}    QUARTERLY
    Ie Checked
    Click Node    [data-slot=itemeyes-schedule-save]
    Node Count Should Be    ${dialog}    0
    Ie Should Contain    [data-slot=itemeyes-inventories] li    Quarterly inventory    ${NONE}    Starts in 30 days
    # FSMAO flow (audit R7): the RO or an RI starts the count, so Supply gets no Start count (nor its wait note).
    Ie Inner Count Should Be    [data-slot=itemeyes-inventories] li    Quarterly inventory
    ...    [data-slot=itemeyes-start-count], [data-slot=itemeyes-wait-start]    0
    # Cancel CLD 921's deploying inventory, with a reason.
    Ie Click    [data-slot=itemeyes-inventories] li    Deploying inventory    [data-slot=itemeyes-cancel]
    ${reason}=    Node Element    [data-slot=itemeyes-cancel-reason]
    Fill Field    ${reason}    The deployment moved to spring
    Click Node    [data-slot=itemeyes-cancel-save]
    Node Text Should Be Shown    body    Why canceled: The deployment moved to spring
    Ie Checked
    # FSMAO flow (audit I7): Alpha's annual is being counted, so it has no Cancel, and Supply reads the count.
    Ie Open Account    961000007
    Wait Until Keyword Succeeds    15s    250ms    Ie Open Count Reads See The Count
    Ie Inner Count Should Be    [data-slot=itemeyes-inventories] li    Annual inventory    [data-slot=itemeyes-cancel]    0
    Ie Checked

Ie Open Count Reads See The Count
    ${el}=    Ie Element Now    [data-slot=itemeyes-inventories] li    Annual inventory    [data-slot=itemeyes-open-count]
    ${text}=    Element Text    ${el}
    Should Be Equal    ${text}    See the count

Check Ie Supply Officer Directs To Several CMRs
    Ie Open    protected/itemeyes    ${IE_SUPPLY}
    # From CLD 921, add H&S and Alpha: one direction, one inventory each, all or none.
    Ie Open Account    961000014
    Node Should Be Shown    [data-slot=itemeyes-inventories]    timeout=45s
    Wait For App Shell
    Click Node    [data-slot=itemeyes-schedule]
    ${dialog}=    Set Variable    [data-slot=itemeyes-schedule-dialog]
    ${add}=    Wait For Role Element    combobox    Add another CMR    exact=${True}    within=${dialog}
    Select From List By Value    ${add}    961000006
    ${add}=    Wait For Role Element    combobox    Add another CMR    exact=${True}    within=${dialog}
    Select From List By Value    ${add}    961000007
    ${kind}=    Wait For Role Element    combobox    What kind    exact=${True}    within=${dialog}
    Select From List By Value    ${kind}    ANNUAL
    Click Role Element    button    Direct 3    exact=${True}    within=${dialog}
    # Alpha's annual is being counted: nothing is directed, and the refusal says which CMR and why.
    Node Should Contain    ${dialog} [data-slot=itemeyes-schedule-error]    Error. CMR inventory already in progress for: CLB-92 Alpha
    Node Should Contain    ${dialog} [data-slot=itemeyes-schedule-error]    Remove to complete your direction.
    Ie Checked
    Click Node    ${dialog} [data-slot=itemeyes-schedule-remove-refused]
    Verify Role Element Visible    button    Direct 2    exact=${True}    within=${dialog}
    Click Role Element    button    Direct 2    exact=${True}    within=${dialog}
    Node Count Should Be    ${dialog}    0
    Ie Should Contain    [data-slot=itemeyes-inventories] li    Annual inventory    ${NONE}    Starts in 30 days
    # Edit it before it starts: another kind (the start date stays; the count still waits for it).
    Ie Click    [data-slot=itemeyes-inventories] li    Annual inventory    [data-slot=itemeyes-edit]
    ${edit}=    Set Variable    [data-slot=itemeyes-edit-dialog]
    ${kind}=    Wait For Role Element    combobox    What kind    exact=${True}    within=${edit}
    Select From List By Value    ${kind}    REDEPLOY
    Ie Checked
    Click Node    ${edit} [data-slot=itemeyes-edit-save]
    Node Count Should Be    ${edit}    0
    Ie Should Contain    [data-slot=itemeyes-inventories] li    Redeploy inventory    ${NONE}    Starts in 30 days
    # Audit R7: the RO or an RI starts the count; Supply has no Start.
    Ie Inner Count Should Be    [data-slot=itemeyes-inventories] li    Redeploy inventory
    ...    [data-slot=itemeyes-start-count], [data-slot=itemeyes-wait-start]    0
    Ie Checked

# ------------------------------------------------------------------------------
# Slice 3b: people
# ------------------------------------------------------------------------------
Check Ie Supply Officer Assigns People
    Ie Open    protected/itemeyes    ${IE_SUPPLY}
    Ie Open Account    961000006
    Node Should Be Shown    [data-slot=itemeyes-people]    timeout=45s
    Wait For App Shell
    # CLD 921 has no RO: assign one; the login fills from the e-mail, and the role hint shows.
    Ie Open Account    961000014
    Click Node    [data-slot=itemeyes-ro-change]
    ${dialog}=    Set Variable    [data-slot=itemeyes-people-dialog]
    Fill Role Element    combobox    /Who/    brandt    within=${dialog}
    Click Role Element    option    /2ndLt Mateo Brandt/    within=${dialog}
    ${login}=    Wait For Role Element    combobox    /Their GLADM login/    within=${dialog}
    Field Value Should Be    ${login}    2ndLt Brandt (brandt.practice)
    Node Should Contain    ${dialog}    They also need the Responsible Officer role (Admin › Users).
    Ie Checked
    Click Node    [data-slot=itemeyes-people-save]
    Node Count Should Be    ${dialog}    0
    Node Should Contain    [data-slot=itemeyes-ro-card]    2ndLt Mateo Brandt, since
    Node Should Be Shown    [data-slot=itemeyes-ro-card] [data-slot=itemeyes-needs-role]
    # Alpha Company's RO has no login: link it.
    Ie Open Account    961000007
    Node Should Be Shown    [data-slot=itemeyes-ro-not-linked]
    Click Node    [data-slot=itemeyes-ro-link]
    Fill Role Element    combobox    /Their GLADM login/    yilmaz    within=${dialog}
    Click Role Element    option    /yilmaz\\.practice/    within=${dialog}
    Click Node    [data-slot=itemeyes-people-save]
    Node Should Contain    [data-slot=itemeyes-ro-card]    GLADM login: yilmaz.practice
    Node Count Should Be    [data-slot=itemeyes-ro-not-linked]    0
    # Add an RI, then end one.
    Click Node    [data-slot=itemeyes-ri-add]
    Fill Role Element    combobox    /Who/    okafor    within=${dialog}
    Click Role Element    option    /SSgt Lena Okafor/    within=${dialog}
    Click Node    [data-slot=itemeyes-people-save]
    Node Should Contain    [data-slot=itemeyes-ri]    SSgt Lena Okafor, since
    Click Role Element    button    End Sgt Hana Becker    exact=${True}
    Fill Role Element    textbox    /Why/    Moved to B Co    within=[data-slot=itemeyes-end-dialog]
    Ie Checked
    Click Node    [data-slot=itemeyes-end-save]
    Node Should Not Contain    [data-slot=itemeyes-ri]    Sgt Hana Becker
    Ie Checked
    # An Inventory Marine (server V9041): counts only; listed apart from the RIs.
    Click Node    [data-slot=itemeyes-im-add]
    Node Should Contain    ${dialog}    Add an Inventory Marine
    Fill Role Element    combobox    /Who/    becker    within=${dialog}
    Click Role Element    option    /Sgt Hana Becker/    within=${dialog}
    Click Node    [data-slot=itemeyes-people-save]
    Node Should Contain    [data-slot=itemeyes-im]    Sgt Hana Becker, since
    Node Should Contain    [data-slot=itemeyes-im]    They count lines. The RO or an RI verifies and completes.
    Node Should Not Contain    [data-slot=itemeyes-ri]    Hana Becker
    Ie Checked

Check Ie Responsible Officer Sees Their Inventories
    Ie Open    protected/itemeyes    ${IE_RO}
    Ie My Inventories Should Show
    Node Should Contain    [data-slot=itemeyes-my-inventories]    Ready to start, 6 days late
    Node Count Should Be    [data-slot=itemeyes-schedule]    0
    Ie Checked

Check Ie Inventory Marine Has No Start Count
    Ie Open    protected/itemeyes    ${IE_INVENTORY_MARINE}
    Ie My Inventories Should Show
    ${mine}=    Set Variable    [data-slot=itemeyes-my-inventories]
    Node Count Should Be    ${mine} [data-slot=itemeyes-start-count]    0
    Node Count Should Be    ${mine} [data-slot=itemeyes-open-scheduled]    0
    Node Should Be Shown    ${mine} [data-slot=itemeyes-im-waits]
    Ie Checked

Check Ie RO Conducts The CMR Inventory
    Ie Open    protected/itemeyes    ${IE_RO}
    Node Text Should Be    [data-slot=itemeyes-conduct]    Conduct CMR Inventory    timeout=45s
    Wait For App Shell
    Ie Checked
    Click Node    [data-slot=itemeyes-conduct]
    ${dialog}=    Wait For Role Element    dialog    CMR Inventory    exact=${True}    timeout=15
    Node Should Contain    [data-slot=itemeyes-conduct-scheduled]    You’re about to begin the CMR inventory scheduled for    ${dialog}
    Node Count Should Be    [data-slot=itemeyes-conduct-type]    0    ${dialog}
    Ie Checked
    Click Role Element    button    Conduct Inventory    exact=${True}    within=${dialog}
    Location Should Match    itemeyes/count\\?inventory=
    Node Should Match    [data-slot=itemeyes-count-progress]    0 of \\d+ counted
    # One in progress per CMR: pressing it again says so (back in the app: the mock data lives in the page).
    Click Node    [data-slot=itemeyes-count-back]
    Click Node    [data-slot=itemeyes-conduct]
    Node Text Should Be Shown    body    Open CMR needs to be completed before starting a new CMR inventory
    Verify Role Element Hidden    dialog    CMR Inventory    exact=${True}    timeout=5

Check Ie Supply Has No Conduct
    Ie Open    protected/itemeyes    ${IE_SUPPLY}
    # The Supply side opens on the RO Accounts list: open H&S's account, where Supply schedules.
    Ie Open Account    961000006
    Node Should Be Shown    [data-slot=itemeyes-schedule]
    Wait For App Shell
    Node Count Should Be    [data-slot=itemeyes-conduct]    0

# ------------------------------------------------------------------------------
# Slice 4: the count
# ------------------------------------------------------------------------------
Check Ie RO Starts A Count
    Ie Open    protected/itemeyes    ${IE_RO}
    Ie My Inventories Should Show
    # FSMAO flow: the row opens the count page, whose own Start count begins it.
    Node Count Should Be    [data-slot=itemeyes-my-inventories] [data-slot=itemeyes-start-count]    0
    Click Node    [data-slot=itemeyes-my-inventories] [data-slot=itemeyes-open-scheduled]
    Location Should Match    itemeyes/count\\?inventory=
    Click Node    [data-slot=itemeyes-count-start-button]
    ${progress}=    Set Variable    [data-slot=itemeyes-count-progress]
    Node Should Match    ${progress}    0 of \\d+ counted
    Ie Expand All
    Ie Checked
    # The first three lines, by their own ids (the list re-renders as they change).
    ${first}=    Ie Nth    [data-line]    0
    ${first_id}=    Get Element Attribute    ${first}    data-line
    ${second}=    Ie Nth    [data-line]    1
    ${missing_id}=    Get Element Attribute    ${second}    data-line
    ${third}=    Ie Nth    [data-line]    2
    ${third_id}=    Get Element Attribute    ${third}    data-line
    # One tap: On hand.
    Click Node    [data-line="${first_id}"] [data-slot=itemeyes-line-onhand]
    Node Should Be Shown    [data-line="${first_id}"] [data-slot=itemeyes-line-saved]
    Node Should Match    ${progress}    1 of \\d+ counted
    # The quick sheet: Missing, with a note.
    Click Node    [data-line="${missing_id}"] [data-slot=itemeyes-line-other]
    ${sheet}=    Set Variable    [data-slot=itemeyes-count-sheet]
    Click Role Element    radio    /^Missing/    within=${sheet}
    ${note}=    Node Element    ${sheet} [data-slot=itemeyes-count-note]
    Fill Field    ${note}    Not in the comm cage; asked 2nd Platoon
    Ie Checked
    Click Node    ${sheet} [data-slot=itemeyes-count-save]
    Node Count Should Be    ${sheet}    0
    Node Attribute Should Be    [data-line="${missing_id}"]    data-status    MISSING
    Node Should Contain    [data-line="${missing_id}"]    Missing
    Verify Role Element Visible    radio    Problems (1)    exact=${True}
    # A dropped link: Not saved, then Try again.
    Set Local Storage Item    gladm.mock.itemeyes.save    down
    Click Node    [data-line="${third_id}"] [data-slot=itemeyes-line-onhand]
    ${failed}=    Set Variable    [data-line="${third_id}"] [data-slot=itemeyes-line-failed]
    Node Should Contain    ${failed}    Not saved
    Remove Local Storage Item    gladm.mock.itemeyes.save
    Click Node    ${failed} [data-slot=itemeyes-line-retry]
    Node Should Be Shown    [data-line="${third_id}"] [data-slot=itemeyes-line-saved]
    Node Should Match    ${progress}    3 of \\d+ counted
    Ie Checked
    # Their legend (U15) and names (P17); a PDF on an item during the count (P12).
    Click Node    [data-slot=itemeyes-status-legend] summary
    Node Should Contain    [data-slot=itemeyes-status-legend]    On Hand w/ Discrepancies
    Click Role Element    radio    /^All/
    Ie Expand All
    ${item}=    Set Variable    [data-line="${missing_id}"]
    Click Node    ${item} [data-slot=itemeyes-line-document-add]
    Node Should Contain    ${item} [data-slot=itemeyes-line-document-picker]    PII or PHI
    Ie Choose Bytes    css:${item} [data-slot=itemeyes-line-document-input]    hand-receipt-2nd-plt.pdf
    ...    %PDF-1.7\n% practice hand receipt\n%%EOF\n
    Node Should Contain    ${item} [data-slot=itemeyes-line-document]    hand-receipt-2nd-plt.pdf
    Ie Checked

Check Ie Supply Officer Follows A Count
    Ie Open    protected/itemeyes?unit=961000007    ${IE_SUPPLY}
    Node Should Be Shown    [data-slot=itemeyes-open-count]    timeout=45s
    Wait For App Shell
    Node Should Contain    [data-slot=itemeyes-inventories]    8 of 13 counted
    Click Node    [data-slot=itemeyes-open-count]
    ${progress}=    Set Variable    [data-slot=itemeyes-count-progress]
    Node Should Contain    ${progress}    8 of 13 counted
    Node Should Contain    ${progress}    2 problems · 3 verified
    # Problems: the missing radio and the DAGR a second Marine changed.
    Click Role Element    radio    Problems (2)    exact=${True}
    Ie Expand All
    Ie Should Contain    [data-line]    PRAC-AC-DG-02    [data-slot=itemeyes-line-previous]
    ...    Was On hand, by GySgt Aiden Delacroix
    Ie Checked
    # Find by serial. FSMAO parity P10: the CMR's RO or an RI verifies; Supply does not.
    Click Role Element    radio    All (13)    exact=${True}
    ${search}=    Node Element    [data-slot=itemeyes-count-search]
    Fill Field    ${search}    dg-01
    Node Count Should Be    [data-line]    1
    Node Count Should Be    [data-line] [data-slot=itemeyes-line-verify]    0
    # Audit R7: Supply reads the count (no On hand, no Verify here).
    Node Count Should Be    [data-line] [data-slot=itemeyes-line-onhand]    0
    Node Text Should Be Shown    body    /Supply reads it\\./
    Ie Checked

# ------------------------------------------------------------------------------
# Slice 5: split, verify, complete
# ------------------------------------------------------------------------------
Check Ie RO Splits Verifies And Completes
    Ie Open    protected/itemeyes    ${IE_RO}
    Ie My Inventories Should Show
    Click Node    [data-slot=itemeyes-my-inventories] [data-slot=itemeyes-open-scheduled]
    Click Node    [data-slot=itemeyes-count-start-button]
    ${progress}=    Set Variable    [data-slot=itemeyes-count-progress]
    Node Should Contain    ${progress}    0 of 7 counted
    Ie Expand All
    ${panel}=    Set Variable    [data-slot=itemeyes-count-complete]
    Node Should Contain    ${panel}    7 lines not counted
    # Every serialised line on hand, one tap each.
    FOR    ${serial}    IN    GLDJL961001    GLDHM961001    PRAC-HS-117-01    PRAC-HS-152-01    PRAC-HS-152-02    PRAC-HS-P14-01
        Ie Click    [data-line]    ${serial}    [data-slot=itemeyes-line-onhand]
        Wait Until Keyword Succeeds    15s    250ms    Ie Element Now    [data-line]    ${serial}    [data-slot=itemeyes-line-saved]
    END
    # Split the 40 cots: 2 missing, On hand fills itself with 38.
    Ie Click    [data-line]    Cot, folding    [data-slot=itemeyes-line-split]
    ${sheet}=    Set Variable    [data-slot=itemeyes-split-sheet]
    ${missing}=    Ie Nth    ${sheet} [data-slot=itemeyes-split-qty]    1
    Fill Field    ${missing}    2
    ${on_hand}=    Ie Nth    ${sheet} [data-slot=itemeyes-split-qty]    0
    Field Value Should Be    ${on_hand}    38
    ${note}=    Node Element    ${sheet} [data-slot=itemeyes-split-note]
    Fill Field    ${note}    Left at the range bivouac site
    Node Should Contain    ${sheet} [data-slot=itemeyes-split-total]    Adds up: 40 of 40.
    Ie Checked
    Click Node    ${sheet} [data-slot=itemeyes-split-save]
    Node Count Should Be    ${sheet}    0
    Ie Should Contain    [data-line]    Cot, folding    [data-slot=itemeyes-line-parts]    38 on hand
    Ie Should Contain    [data-line]    Cot, folding    [data-slot=itemeyes-line-parts]    2 missing
    Node Should Contain    ${progress}    7 of 7 counted
    # What is left: verifying. The RO verifies each line, their own count too.
    Node Should Contain    ${panel}    7 lines counted but not verified (the RO or an RI verifies each)
    Node Count Should Be    ${panel} [data-slot=itemeyes-count-complete-button]    0
    Ie Checked
    Click Role Element    radio    All (7)    exact=${True}
    Ie Expand All
    FOR    ${i}    IN RANGE    7
        Click Role Element    button    /^Verify: /
        Node Should Contain    ${progress}    ${i + 1} verified
    END
    # A verified line is locked: Change is off until someone unverifies it.
    ${other}=    Ie Element    [data-line]    PRAC-HS-117-01    [data-slot=itemeyes-line-other]
    Element Should Be Disabled Now    ${other}
    Ie Should Contain    [data-line]    PRAC-HS-117-01    [data-slot=itemeyes-line-locked]
    ...    To change status, equipment must be unverified.
    # Complete CMR Inventory: only now that every line is verified; their words and the Endorse box.
    Node Text Should Be    ${panel} [data-slot=itemeyes-count-complete-button]    Complete CMR Inventory
    Click Node    ${panel} [data-slot=itemeyes-count-complete-button]
    ${dialog}=    Wait For Role Element    dialog    CMR Inventory Complete    exact=${True}
    Node Should Contain    ${NONE}
    ...    I acknowledge that all gear has been verified, accounted for and that this CMR Inventory has been fully completed.
    ...    ${dialog}
    Node Should Contain    ${NONE}    I'm endorsing this CMR Inventory along with any discrepancies.    ${dialog}
    Click Role Element    button    Complete    exact=${True}    within=${dialog}
    Node Text Should Be    [data-slot=itemeyes-endorse-error]    Required. Check box to endorse.    ${dialog}
    Click Role Element    checkbox    Endorse    exact=${True}    within=${dialog}
    Ie Checked
    Click Role Element    button    Complete    exact=${True}    within=${dialog}
    # The summary: GLADM's draft, the 2 cots at $95.
    Location Should Match    itemeyes/summary\\?inventory=
    Node Attribute Should Be    [data-slot=itemeyes-summary]    data-final    true
    Node Should Contain    [data-slot=itemeyes-summary-label]    GLADM draft; the MVGL from GCSS-MC is the record
    Node Should Contain    [data-slot=itemeyes-summary-missing]    $190.00
    Ie Checked
    Click Node    [data-slot=itemeyes-summary-back]
    Node Should Contain    [data-slot=itemeyes-count-completed]    Completed by
    Node Count Should Be    [data-slot=itemeyes-line-onhand]    0

Check Ie Supply Officer Reads A Summary
    Ie Open    protected/itemeyes/summary?inventory=963000005    ${IE_SUPPLY}
    Node Should Be Shown    [data-slot=itemeyes-summary]    timeout=45s
    Wait For App Shell
    Node Should Contain    [data-slot=itemeyes-summary-missing]    $9,690.00
    Node Should Contain    [data-slot=itemeyes-summary-found]    $950.00
    Node Should Contain    [data-slot=itemeyes-summary-net]    -$8,740.00
    Ie Shown Count Should Be    [data-slot=itemeyes-summary] [data-row]    5
    Node Should Be Shown    [data-slot=itemeyes-summary-print]
    Ie Checked

# ------------------------------------------------------------------------------
# Slices 6 and 7: the discrepancy package and its endorsement chain
# ------------------------------------------------------------------------------
Check Ie Supply Reviews The Package
    Ie Open    protected/itemeyes/summary?inventory=963000005    ${IE_SUPPLY}
    Node Should Be Shown    [data-slot=itemeyes-summary-package]    timeout=45s
    Wait For App Shell
    Click Node    [data-slot=itemeyes-summary-package-open]
    ${pkg}=    Set Variable    [data-slot=itemeyes-package]
    # The FSMAO-approved flow: Supply's review is the first step; no Start, no Ready.
    Node Should Contain    [data-slot=itemeyes-package-progress]    1 of 3 discrepancies resolved by Supply
    Node Should Contain    [data-slot=itemeyes-package-steps] li[aria-current=step]    Supply Review
    Node Count Should Be    [data-slot=itemeyes-package-ready-button]    0
    # The header names the Responsible Officer and the Supply Officer who directed it (audit D19).
    ${people}=    Set Variable    [data-slot=itemeyes-package-people]
    Node Should Contain    ${people}    Responsible Officer:Capt Jonah Tamura
    Node Should Contain    ${people}    Supply Officer:SSgt Marisol Ortiz
    Node Should Contain    ${people}    Inventory Type:Quarterly
    Ie Checked
    # The cots: the counter's Equipment Notes read only; Supply writes the Supply Notes and saves them.
    ${line}=    Set Variable    ${pkg} [data-slot=itemeyes-package-line]
    Ie Element    ${line}    Cot, folding    [data-slot=itemeyes-package-equipment-notes]
    ${cots}=    Ie Element    ${line}    Cot, folding
    Fill Role Element    textbox    Supply Notes    Handed to range control on hand receipt RC-12    exact=${True}    within=${cots}
    Ie Click    ${line}    Cot, folding    [data-slot=itemeyes-package-save-notes]
    Ie Should Contain    ${line}    Cot, folding    ${NONE}    Saved by
    # Resolve: the notes lock until Unresolved.
    Ie Click    ${line}    Cot, folding    [data-slot=itemeyes-package-resolve]
    ${cots}=    Ie Element    ${line}    Cot, folding
    ${notes}=    Wait For Role Element    textbox    Supply Notes    exact=${True}    within=${cots}
    Element Should Be Disabled Now    ${notes}
    Wait Until Keyword Succeeds    10s    250ms    Ie Text Is    ${line}    Cot, folding    [data-slot=itemeyes-package-resolve]    Unresolved
    Ie Checked
    Ie Click    ${line}    AN/PRC-152A    [data-slot=itemeyes-package-resolve]
    Node Should Contain    [data-slot=itemeyes-package-progress]    3 of 3 discrepancies resolved by Supply
    # Supply Review: Submit, in their words; said before the press: whoever submits it can't endorse it.
    ${review}=    Set Variable    [data-slot=itemeyes-package-review]
    Node Should Contain    ${review}    Supply Officer has to review and approve causative research.
    Node Should Contain    ${review}    If you submit this, you can’t endorse it for Supply or act as the CO.
    Ie Checked
    Click Node    ${review} [data-slot=itemeyes-package-review-submit]
    Node Should Contain    [data-slot=itemeyes-package-review-submitted]    Causative research submitted by
    Node Count Should Be    [data-slot=itemeyes-package-supply-endorse]    0
    Node Should Contain    [data-slot=itemeyes-package-supply-why]    another Supply officer endorses it
    # A package someone else submitted, every line resolved: the Supply Officer's endorsement closes it.
    ${chain}=    Ie Chain At    resolved
    Ie Reload With    ${chain}
    Click Node    [data-slot=itemeyes-package-supply-endorse]
    ${dialog}=    Wait For Role Element    alertdialog
    Element Text Should Contain Now    ${dialog}    this closes the package: no CO endorsement or MVGL
    Click Role Element    checkbox    /I reviewed the research/    within=${dialog}
    Click Role Element    button    Endorse    exact=${True}    within=${dialog}
    Node Should Contain    [data-slot=itemeyes-package-resolved]    Resolved: the package is closed
    Node Text Should Be Shown    body    Discrepancies Package has been successfully resolved.
    Node Count Should Be    [data-slot=itemeyes-package-phase-2]    0
    Ie Checked

Ie Text Is
    [Arguments]    ${css}    ${has}    ${inner}    ${expected}
    ${el}=    Ie Element Now    ${css}    ${has}    ${inner}
    ${text}=    Element Text    ${el}
    Should Be Equal    ${text}    ${expected}

Check Ie Another Supply Officer Endorses
    ${chain}=    Ie Chain At    ready
    Ie Open    ${IE_PACKAGE}    ${IE_SUPPLY_AND_CO}    seeds=${chain}
    ${supply}=    Set Variable    [data-slot=itemeyes-package-supply]
    Node Should Contain    ${supply}    Supply review    timeout=45s
    Wait For App Shell
    Ie Checked
    # Their form (P17): Supply Officer Notes, Save Draft, Endorse; no send-back with the FSMAO flow (P18).
    Node Count Should Be    [data-slot=itemeyes-package-supply-back]    0
    Fill Role Element    textbox    Supply Officer Notes    Research complete; the DD 200 is open with the S-1.
    ...    exact=${True}    within=${supply}
    Click Node    ${supply} [data-slot=itemeyes-package-supply-draft]
    Node Should Contain    ${supply}    Draft saved by
    Ie Checked
    Click Node    [data-slot=itemeyes-package-supply-endorse]
    ${dialog}=    Wait For Role Element    alertdialog
    ${confirm}=    Wait For Role Element    button    Endorse    exact=${True}    within=${dialog}
    Element Should Be Disabled Now    ${confirm}
    Element Text Should Contain Now    ${dialog}    Supply Officer Notes: Research complete
    Click Role Element    checkbox    /I reviewed the research/    within=${dialog}
    Element Should Be Enabled Now    ${confirm}
    Click Element    ${confirm}
    Node Should Contain    [data-slot=itemeyes-package-supply-done]    Supply Officer Notes: Research complete
    ${now}=    Set Variable    [data-slot=itemeyes-package-steps] li[aria-current=step]
    Node Should Contain    ${now}    CO Endorsed
    Node Should Contain    ${now}    Need Endorsement
    # The MVGL waits for the CO; Supply's endorser is never the CO.
    Node Count Should Be    [data-slot=itemeyes-package-mvgl]    0
    Node Should Contain    [data-slot=itemeyes-package-co-why]    You endorsed it for Supply

Check Ie Long Login Fits
    # On an endorsement the server never uses the name a person typed: the login, with no space in it.
    ${seeds}=    Seed Script    gladm.mock.itemeyes.me=${IE_LONG_LOGIN}    gladm.mock.itemeyes.chain=ready
    Ie Open    ${IE_PACKAGE}    ${IE_SUPPLY}    seeds=${seeds}
    Node Should Contain    [data-slot=itemeyes-package-supply]    Supply review    timeout=45s
    Wait For App Shell
    Click Node    [data-slot=itemeyes-package-supply-endorse]
    ${dialog}=    Wait For Role Element    alertdialog
    Click Role Element    checkbox    /I reviewed the research/    within=${dialog}
    ${confirm}=    Wait For Role Element    button    Endorse    exact=${True}    within=${dialog}
    Element Should Be Enabled Now    ${confirm}
    Click Element    ${confirm}
    Node Should Contain    [data-slot=itemeyes-package-supply-done]    ${IE_LONG_LOGIN}
    Click Node    [data-slot=itemeyes-package-history] summary
    Node Should Contain    [data-slot=itemeyes-package-history]    ${IE_LONG_LOGIN}
    Ie Checked
    # Nothing of the name is cut off: its own box is as wide as its text.
    ${cut}=    Execute Javascript
    ...    const t = arguments[0]; const hit = (el) => (el.textContent || '').includes(t);
    ...    return [...document.querySelectorAll('body *')].filter((el) => hit(el) && ![...el.children].some(hit)).map((el) => el.scrollWidth - el.clientWidth).filter((d) => d > 0);
    ...    ARGUMENTS    ${IE_LONG_LOGIN}
    Should Be Empty    ${cut}    The long login is cut off: ${cut}

Check Ie CO Endorses
    ${chain}=    Ie Chain At    endorsed
    Ie Open    ${IE_PACKAGE}    ${IE_CO}    seeds=${chain}
    ${co}=    Set Variable    [data-slot=itemeyes-package-co]
    Node Should Contain    ${co}    CO endorsement    timeout=45s
    Wait For App Shell
    Ie Checked
    Fill Role Element    textbox    Commanding Officer Notes    Concur; FLIPL to follow.    exact=${True}    within=${co}
    Click Node    ${co} [data-slot=itemeyes-package-co-draft]
    Node Should Contain    ${co}    Draft saved by
    Click Node    [data-slot=itemeyes-package-co-endorse]
    ${endorse}=    Wait For Role Element    alertdialog
    Element Text Should Contain Now    ${endorse}    Supply then submits the MVGL and you sign it
    Click Role Element    checkbox    /endorse it as the Commanding Officer/    within=${endorse}
    Ie Checked
    ${confirm}=    Wait For Role Element    button    Endorse    exact=${True}    within=${endorse}
    Element Should Be Enabled Now    ${confirm}
    Click Element    ${confirm}
    Node Should Contain    [data-slot=itemeyes-package-co-done]    Endorsed by the CO
    Node Should Contain    [data-slot=itemeyes-package-steps] li[aria-current=step]    Supply MVGL
    Node Should Be Shown    [data-slot=itemeyes-package-mvgl-none]

Ie MVGL Input
    ${input}=    Labelled Control    [data-slot=itemeyes-package-mvgl]    The MVGL file    exact=${True}
    RETURN    ${input}

Check Ie Supply Uploads The MVGL
    ${chain}=    Ie Chain At    co-endorsed
    Ie Open    ${IE_PACKAGE}    ${IE_SUPPLY_AND_CO}    seeds=${chain}
    ${mvgl}=    Set Variable    [data-slot=itemeyes-package-mvgl]
    Node Should Contain    ${mvgl}    No MVGL yet    timeout=45s
    Wait For App Shell
    # The upload form warns before any file is picked: no PII or PHI in the file.
    Node Should Contain    ${mvgl} [data-slot=itemeyes-upload-warning]    PII or PHI
    # PDF only, by its first bytes: a CSV named .pdf is refused.
    ${input}=    Ie MVGL Input
    Ie Choose Bytes    ${input}    MVGL-Bravo-quarterly.pdf    UIC,NSN,Qty,Value\nMZ9630,0000-00-963-0004,-1,-9500.00\n
    Click Node    [data-slot=itemeyes-package-mvgl-upload]
    ${alert}=    Wait For Role Element    alert    within=${mvgl}
    Element Text Should Contain Now    ${alert}    The MVGL is the PDF from GCSS-MC
    ${input}=    Ie MVGL Input
    Ie Choose Bytes    ${input}    MVGL-Bravo-quarterly.pdf    %PDF-1.7\n% practice MVGL\n%%EOF\n
    Click Node    [data-slot=itemeyes-package-mvgl-upload]
    Node Should Contain    [data-slot=itemeyes-package-mvgl-file]    MVGL-Bravo-quarterly.pdf
    Ie Checked
    # Before Submit, the Supply Officer may delete it (kept in the history), then upload it again.
    Click Node    [data-slot=itemeyes-package-mvgl-delete]
    ${del}=    Wait For Role Element    alertdialog
    Element Text Should Contain Now    ${del}    GLADM keeps the deleted file in the history
    Click Role Element    button    Delete    exact=${True}    within=${del}
    Node Should Be Shown    [data-slot=itemeyes-package-mvgl-none]
    ${input}=    Ie MVGL Input
    Ie Choose Bytes    ${input}    MVGL-Bravo-quarterly.pdf    %PDF-1.7\n% practice MVGL\n%%EOF\n
    Click Node    [data-slot=itemeyes-package-mvgl-upload]
    Node Should Contain    [data-slot=itemeyes-package-mvgl-file]    MVGL-Bravo-quarterly.pdf
    Click Node    [data-slot=itemeyes-package-mvgl-submit]
    ${submit}=    Wait For Role Element    alertdialog
    Element Text Should Contain Now    ${submit}    Submit the MVGL to the CO?
    Click Role Element    button    Submit    exact=${True}    within=${submit}
    Node Should Contain    [data-slot=itemeyes-package-mvgl-file]    submitted by
    Node Should Contain    [data-slot=itemeyes-package-steps] li[aria-current=step]    CO MVGL
    # Whoever uploaded or submitted it never signs it: another commander does.
    Node Should Contain    [data-slot=itemeyes-package-co-why]    You uploaded or submitted this MVGL
    Node Count Should Be    [data-slot=itemeyes-package-sign]    0
    Ie Checked

Check Ie CO Signs The MVGL
    ${chain}=    Ie Chain At    submitted
    Ie Open    ${IE_PACKAGE}    ${IE_CO}    seeds=${chain}
    Node Should Contain    [data-slot=itemeyes-package-mvgl-file]    MVGL-practice-Bravo-quarterly.pdf    timeout=45s
    Wait For App Shell
    Click Node    [data-slot=itemeyes-package-sign]
    ${dialog}=    Wait For Role Element    alertdialog    MVGL Signature    exact=${True}
    ${sign}=    Wait For Role Element    button    Sign    exact=${True}    within=${dialog}
    Element Text Should Contain Now    ${dialog}
    ...    By signing this document you are approving this MVGL and completing the CMR Inventory.
    Node Should Contain    [data-slot=itemeyes-package-sign-statement]    approve this MVGL and complete the CMR inventory
    ...    within=${dialog}
    Node Should Contain    [data-slot=signature-stamp]    CO Endorsement:    within=${dialog}
    Element Should Be Disabled Now    ${sign}
    # Draw on the pad with the pointer (CDP mouse events: pointer events in the page).
    ${pad}=    Wait For Role Element    img    Signature pad    exact=${True}    within=${dialog}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${pad}
    ${box}=    Element Box    ${pad}
    ${x}=    Evaluate    $box['x'] + 20
    ${y}=    Evaluate    $box['y'] + $box['height'] * 0.6
    Mouse Down At Point    ${x}    ${y}
    FOR    ${fx}    ${fy}    IN    0.2    0.3    0.35    0.7    0.5    0.35    0.65    0.65    0.85    0.4
        ${x}=    Evaluate    $box['x'] + $box['width'] * ${fx}
        ${y}=    Evaluate    $box['y'] + $box['height'] * ${fy}
        Mouse Move To Point    ${x}    ${y}    4    ${True}
    END
    Mouse Up At Point    ${x}    ${y}
    Element Should Be Enabled Now    ${sign}
    Ie Checked
    # The keyboard way: Type my name, the name drawn in a script face.
    Click Role Element    radio    Type my name    exact=${True}    within=${dialog}
    ${typed}=    Wait For Role Element    textbox    Your name, as your signature    exact=${True}    within=${dialog}
    Field Value Should Match    ${typed}    .+
    Ie Checked
    Click Element    ${sign}
    ${closed}=    Set Variable    [data-slot=itemeyes-package-closed]
    Node Should Contain    ${closed}    MVGL signed by the CO
    Node Should Contain    ${closed}    Approved
    Node Should Contain    [data-slot=itemeyes-package-mvgl-file]    MVGL-practice-Bravo-quarterly-signed.pdf
    Node Should Contain    [data-slot=itemeyes-package-next]    approved and closed
    Node Count Should Be    [data-slot=itemeyes-package-steps] li[aria-current=step]    0
    Node Should Contain    [data-slot=itemeyes-package-phase-2] li[data-step=SIGN]    Signed
    Click Node    [data-slot=itemeyes-package-history] summary
    Node Should Contain    [data-slot=itemeyes-package-history]    Signed the MVGL as the CO (approved, closed)
    Ie Checked

Check Ie Count List Folds
    Ie Open    protected/itemeyes/count?inventory=963000002    ${IE_SUPPLY}
    Node Should Contain    [data-slot=itemeyes-count-progress]    8 of 13 counted    timeout=45s
    Wait For App Shell
    Click Role Element    radio    All (13)    exact=${True}
    Node Count Should Be    [data-slot=itemeyes-count-tamcn]    7
    ${radios}=    Set Variable    [data-slot=itemeyes-count-tamcn][data-tamcn=Z2070]
    # The TAMCNs start folded, as in the FSMAO-approved app: only the TAMCNs, each with how far it is.
    Node Count Should Be    [data-line]    0
    Node Text Should Be    [data-slot=itemeyes-count-fold-all]    Expand all
    Ie Checked
    # One opens on a tap: its NSNs and lines.
    Click Node    ${radios} [data-slot=itemeyes-count-tamcn-toggle]
    Node Should Contain    ${radios} [data-slot=itemeyes-count-nsn]    NSN 0000-00-963-0004
    Node Count Should Be    ${radios} [data-line]    3
    Node Count Should Be    [data-line]    3
    Ie Checked
    # Expand all opens the rest; Collapse all folds them again.
    Click Node    [data-slot=itemeyes-count-fold-all]
    Node Count Should Be    [data-line]    13
    Click Node    [data-slot=itemeyes-count-fold-all]
    Node Count Should Be    [data-line]    0
    # Search still works inside the groups.
    ${search}=    Node Element    [data-slot=itemeyes-count-search]
    Fill Field    ${search}    dg-03
    Node Count Should Be    [data-line]    1
    Node Count Should Be    [data-slot=itemeyes-count-tamcn]    1
    # Bravo's completed count: each discrepancy links to its line of the discrepancy package.
    Go Supply Page    protected/itemeyes/count?inventory=963000005    ItemEyes
    Node Text Should Be    [data-slot=itemeyes-count-fold-all]    Expand all    timeout=45s
    Ie Expand All
    # The missing radio (Bravo has two; the one on hand has no discrepancy, so no link).
    Wait Until Keyword Succeeds    45s    500ms    Ie Package Linked Radios Are    1
    ${link}=    Ie Package Linked Radio Link
    Wait Until Keyword Succeeds    45s    500ms    Element Text Is Now    ${link}    Discrepancy package, line 6
    Wait For App Shell
    Ie Checked
    Click Element    ${link}
    Location Should Match    itemeyes/package\\?inventory=963000005&line=963000019
    ${line}=    Node Element    [data-slot=itemeyes-package-line][data-focused=true]
    Element Should Be Focused    ${line}
    Element Text Should Contain Now    ${line}    AN/PRC-152A
    Should Be In View    ${line}    The focused package line
    Ie Checked

Ie Package Linked Radios
    [Documentation]    locator('[data-line]', {hasText: 'AN/PRC-152A', has: the package link}).
    ${els}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-line]')].filter((el) => (el.textContent || '').includes('AN/PRC-152A') && el.querySelector('[data-slot=itemeyes-line-package]'));
    RETURN    ${els}

Ie Package Linked Radios Are
    [Arguments]    ${count}
    ${els}=    Ie Package Linked Radios
    Length Should Be    ${els}    ${count}

Ie Package Linked Radio Link
    ${els}=    Ie Package Linked Radios
    ${link}=    Execute Javascript    return arguments[0].querySelector('[data-slot=itemeyes-line-package]');    ARGUMENTS    ${els}[0]
    RETURN    ${link}

Check Ie CO Reads The MVGL
    ${chain}=    Ie Chain At    submitted
    Ie Open    ${IE_PACKAGE}    ${IE_CO}    seeds=${chain}
    ${mvgl}=    Set Variable    [data-slot=itemeyes-package-mvgl]
    Node Should Contain    ${mvgl}    MVGL-practice-Bravo-quarterly.pdf    timeout=45s
    Wait For App Shell
    Verify Role Element Visible    link    Download the MVGL    exact=${True}    within=${mvgl}
    # A phone opens it in a new tab (phone browsers show no PDF in a frame), as the reference app does.
    Node Attribute Should Be    ${mvgl} [data-slot=itemeyes-preview]    target    _blank
    Node Attribute Should Match    ${mvgl} [data-slot=itemeyes-preview]    href    /package/mvgl\\?inline=true$
    Ie Checked
    # A line's PDF document: Preview next to Download; a reference-only document has neither.
    ${preview}=    Ie Element    [data-slot=itemeyes-package-line]    Temporary hand receipt
    ...    [data-slot=itemeyes-package-doc] [data-slot=itemeyes-preview]
    Should Be In View    ${preview}    The document's Preview
    Ie Inner Count Should Be    [data-slot=itemeyes-package-doc]    FLIPL-26-0012    [data-slot=itemeyes-preview]    0

Check Ie RO Accounts List Marks The Account
    Ie Open    protected/itemeyes    ${IE_SUPPLY}
    ${bravo}=    Set Variable    [data-slot=itemeyes-account][data-unit="961000011"]
    Wait Until Keyword Succeeds    45s    500ms    Node Shown Now    [data-slot=itemeyes-accounts], [data-slot=itemeyes-cmr]
    Wait For App Shell
    Node Should Be Shown    ${bravo}
    # Bravo's package is in causative research: Supply's research is next, so it is marked, with 1 in flight.
    Node Attribute Should Be    ${bravo}    data-action-needed    ${EMPTY}
    Node Should Contain    ${bravo} [data-slot=itemeyes-account-inflight]    1
    Ie Attribute Should Not Be    [data-slot=itemeyes-account][data-unit="961000006"]    data-action-needed    ${EMPTY}
    Node Should Contain    [data-slot=itemeyes-accounts-summary]    1 needs you
    Ie Checked
    Click Node    ${bravo}
    # The account: its details, the package in flight with the approvals so far, its inventories by section.
    Node Text Should Be    [data-slot=itemeyes-account-title]    CLB-92 B Co (prac) Account Details
    ${card}=    Set Variable    [data-slot=itemeyes-inflight] li[data-inventory="963000005"]
    Node Should Contain    ${card}    Waiting on you: Supply Review: the Supply Marines do the causative research
    Node Should Contain    [data-slot=itemeyes-inventories] [data-section=completed]    Quarterly inventory
    Ie Checked
    Click Node    ${card} [data-slot=itemeyes-package-open]
    Location Should Match    itemeyes/package\\?inventory=963000005

Check Ie RO Moves Between Tabs
    Ie Open    protected/itemeyes    ${IE_RO}
    Wait Until Keyword Succeeds    45s    500ms    Ie Shown Node Now
    ...    [data-slot=itemeyes-account-nav], [data-slot=itemeyes-account-nav-open]
    Wait For App Shell
    # H&S Company's quarterly has reached its start date: their banner (audit I11), red, with Conduct Inventory.
    ${banner}=    Set Variable    [data-slot=itemeyes-scheduled-banner]
    Node Attribute Should Be    ${banner}    data-tone    problem
    Node Should Contain    ${banner}    is scheduled. You have 15 days to complete it.
    Node Text Should Be    ${banner} [data-slot=itemeyes-banner-conduct]    Conduct Inventory
    Ie Checked
    Ie Open Tab    inventories
    # The banner stays above every tab, as theirs.
    Node Should Be Shown    ${banner}
    Node Should Contain    [data-slot=itemeyes-inventories] [data-section=scheduled]    Ready to start, 6 days late
    Node Text Should Be    [data-slot=itemeyes-inventories-total]    Total inventories: 1
    Ie Checked
    # Bravo Company's discrepancies: by stage, with the totals.
    ${cmr}=    Wait For Role Element    combobox    CMR    exact=${True}
    Select From List By Value    ${cmr}    961000011
    Ie Open Tab    discrepancies
    Node Should Contain    [data-slot=itemeyes-discrepancies] [data-stage=IN_PROGRESS]    Causative research
    Node Text Should Be    [data-slot=itemeyes-discrepancies-total]    Total discrepancy packages: 1
    Ie Checked

Check Ie Older Staff Role Is Told
    Ie Open    protected/itemeyes    ${IE_OLDER_STAFF}
    Verify Role Element Visible    heading    ItemEyes needs its own role    timeout=45
    Wait For App Shell
    Node Text Should Be Shown    body    /need the ItemEyes role for the job/
    Node Text Should Be Shown    body    /Supply Officer, Supply Marine or Commanding Officer/
    Node Count Should Be    [data-slot=itemeyes-page]    0
    # No way in through a step's page either: the package sends them back to the same words.
    Go Supply Page    ${IE_PACKAGE}    ItemEyes
    Verify Role Element Visible    heading    ItemEyes needs its own role    timeout=30
    Ie Checked

Check Ie FSMAO Flow Off
    ${seeds}=    Seed Script    gladm.mock.itemeyes.parity=off
    Ie Open    protected/itemeyes    ${IE_OLDER_STAFF}    seeds=${seeds}
    Node Should Be Shown    [data-slot=itemeyes-page]    timeout=45s
    Wait For App Shell
    Verify Role Element Hidden    heading    ItemEyes needs its own role    timeout=5
    Node Attribute Should Be    [data-slot=itemeyes-page]    data-side    supply

Check Ie Both Sides Switch
    Ie Open    protected/itemeyes    ${IE_SUPPLY_AND_RO}
    ${area}=    Wait For Role Element    radiogroup    ItemEyes area    exact=${True}    timeout=45
    Wait For App Shell
    ${supply}=    Wait For Role Element    radio    Supply    exact=${True}    within=${area}
    Ie Element Attribute Should Be    ${supply}    aria-checked    true
    Click Role Element    radio    Inventory    exact=${True}    within=${area}
    Location Should Match    side\=inventory
    Node Attribute Should Be    [data-slot=itemeyes-page]    data-side    inventory
    Ie Checked

Check Ie RO Adds And Ends An RI
    Ie Open    protected/itemeyes?unit=961000006    ${IE_RO}
    ${people}=    Set Variable    [data-slot=itemeyes-people]
    Node Should Be Shown    ${people}    timeout=45s
    Wait For App Shell
    Node Should Be Shown    [data-slot=itemeyes-ro-manages]
    Verify Role Element Hidden    button    Change    exact=${True}    within=${people}    timeout=5
    Click Role Element    button    Add a Responsible Individual    exact=${True}
    ${add}=    Wait For Role Element    dialog    Add a Responsible Individual    exact=${True}
    Fill Role Element    combobox    /Who/    okafor    within=${add}
    Click Role Element    option    /SSgt Lena Okafor/    within=${add}
    # The login the e-mail suggests: an existing GLADM user, picked (never made) by the RO.
    ${login}=    Wait For Role Element    combobox    /Their GLADM login/    within=${add}
    Field Value Should Be    ${login}    SSgt Okafor (okafor.practice)
    Ie Checked
    Click Role Element    button    Add RI    exact=${True}    within=${add}
    Verify Role Element Hidden    dialog    Add a Responsible Individual    exact=${True}
    Node Should Contain    [data-slot=itemeyes-ri]    SSgt Lena Okafor, since
    Click Role Element    button    End GySgt Jonah Fenwick    exact=${True}
    ${end}=    Wait For Role Element    dialog    End GySgt Jonah Fenwick?    exact=${True}
    Click Node    [data-slot=itemeyes-end-save]    ${end}
    Verify Role Element Hidden    dialog    End GySgt Jonah Fenwick?    exact=${True}
    Node Should Not Contain    [data-slot=itemeyes-ri]    GySgt Jonah Fenwick
    Ie Checked

Check Ie Supply Is Told An Inventory Started
    ${seeds}=    Seed Script    gladm.mock.itemeyesNotices=1
    Ie Open    protected/itemeyes    ${IE_SUPPLY}    seeds=${seeds}
    Verify Role Element Visible    heading    ItemEyes    exact=${True}    level=1    timeout=45
    Wait For App Shell
    ${bell}=    Wait For Role Element    button    /^Notifications, \\d+ unread$/
    Click Element    ${bell}
    ${panel}=    Set Variable    [data-slot=notifications-panel]
    Click Role Element    button    CMR Inventory Notifications    exact=${True}    within=${panel}
    ${started}=    Wait For Role Element    link    /has started CLB-92 A Co \\(prac\\)'s CMR inventory/    within=${panel}
    Ie Element Attribute Should Be    ${started}    data-unread    ${EMPTY}
    Verify Role Element Visible    link    /has completed CLB-92 B Co \\(prac\\)'s CMR inventory/    within=${panel}
    Click Element    ${started}
    Location Should Match    /protected/itemeyes/count\\?inventory=963000002
    # Acknowledged on the server: read again when the bell opens.
    Click Role Element    button    /^Notifications/
    Click Role Element    button    CMR Inventory Notifications    exact=${True}    within=${panel}
    ${again}=    Wait For Role Element    link    /has started CLB-92 A Co \\(prac\\)'s CMR inventory/    within=${panel}
    Ie Element Attribute Should Not Be    ${again}    data-unread    ${EMPTY}

Check Ie Dispatcher Has No ItemEyes
    Ie Open    ${NONE}    ${IE_DISPATCHER}
    ${url}=    Build App URL    protected/itemeyes
    Go To    ${url}
    Location Should Match    accessdenied    timeout=45

# ==============================================================================
# LogC2 shared (ground-troops, logc2-orders, logc2-task-org, logc2-order-file)
# ==============================================================================
Logc2 Open
    [Documentation]    Opens a LogC2 page at a size set on desktop Chromium (no touch), light theme, the clock pinned to
    ...                midday at Twentynine Palms on a fixed day (mock only) and the given mock seeds.
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${seeds}=${NONE}    ${extra_roles}=${NONE}
    ...    ${what}=LogC2    ${clock}=${LOGC2_MIDDAY}
    Open Supply Page    ${path}    ${width}    ${height}    touch=${False}    theme=light    seeds=${seeds}
    ...    extra_roles=${extra_roles}    clock=${clock}    what=${what}

Logc2 Live Gate
    [Documentation]    Live: waits for ${ready} (CSS) or one of the empty states ${empty} (CSS) and skips, saying ${why},
    ...                when the ready one is not shown. Mock: ${ready} must show.
    [Arguments]    ${ready}    ${empty}    ${why}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Node Should Be Shown    ${ready}    timeout=30s
        RETURN
    END
    ${any}=    Catenate    SEPARATOR=,    ${ready}    ${empty}
    Run Keyword And Ignore Error    Wait Until Page Contains Element    css:${any}    timeout=30s
    ${shown}=    Node Is Shown    ${ready}
    Skip If    not ${shown}    ${why}

Logc2 Texts Should Match In Order
    [Documentation]    toHaveText([/a/, /b/, ...]) on a CSS locator in ${within}: as many matches as patterns, each in turn.
    [Arguments]    ${css}    ${within}    @{patterns}
    Wait Until Keyword Succeeds    15s    250ms    Logc2 Texts Match In Order    ${css}    ${within}    @{patterns}

Logc2 Texts Match In Order
    [Arguments]    ${css}    ${within}    @{patterns}
    ${texts}=    Execute Javascript    return ${NODES_JS}(arguments[0], arguments[1]).map(${NORM_JS});
    ...    ARGUMENTS    ${css}    ${within}
    ${n}=    Get Length    ${patterns}
    Length Should Be    ${texts}    ${n}    ${texts}
    FOR    ${text}    ${pattern}    IN ZIP    ${texts}    ${patterns}
        Should Match Regexp    ${text}    ${pattern}
    END

Logc2 Fill Text Area
    [Documentation]    locator.fill on a long text box: the value set with the native setter and an input event (React sees it).
    [Arguments]    ${css}    ${text}
    Node Should Be Shown    ${css}
    Execute Javascript
    ...    const el = document.querySelector(arguments[0]); el.scrollIntoView({block: 'center'}); el.focus();
    ...    const proto = el instanceof HTMLTextAreaElement ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
    ...    Object.getOwnPropertyDescriptor(proto, 'value').set.call(el, arguments[1]);
    ...    el.dispatchEvent(new Event('input', {bubbles: true})); el.dispatchEvent(new Event('change', {bubbles: true}));
    ...    ARGUMENTS    ${css}    ${text}

Logc2 Check Area Is Live
    [Documentation]    batch 81: the old Coming area page says live, has no status, and its link opens the page.
    [Arguments]    ${area}    ${link}    ${heading}
    Logc2 Open    ${area}    what=${area}
    Node Attribute Should Be    [data-slot=area-detail]    data-status    live    timeout=30s
    Node Count Should Be    [data-slot=area-status]    0
    Click Role Element    link    ${link}    exact=${True}
    Verify Role Element Visible    heading    ${heading}    exact=${True}    level=1    timeout=30
    Supply Writes Should Not Have Been Tried

# ==============================================================================
# ground-troops.spec.ts
# ==============================================================================
Gt Card
    [Arguments]    ${unit}
    RETURN    [data-slot="unit-card"][data-unit="${unit}"]

Gt Open
    [Documentation]    The page at a size: the heading, and (mock) the 5-second answer; live skips without an operation.
    [Arguments]    ${width}    ${height}    ${seeds}=${NONE}
    Logc2 Open    ${GT_PAGE}    ${width}    ${height}    seeds=${seeds}    what=Ground troops
    Verify Role Element Visible    heading    Ground troops    exact=${True}    level=1    timeout=30
    Logc2 Live Gate    [data-slot="gt-headline"]    [data-slot="gt-empty"],[data-slot="gt-not-here"]
    ...    The live site shows no operation on Ground troops (or not this page yet).
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Node Text Should Be    [data-slot="gt-headline"]    ${GT_HEADLINE}
    ELSE
        Node Should Match    [data-slot="gt-headline"]    \\S
    END

Gt Axe Clean
    [Documentation]    WCAG 2.1 A/AA on main, MapLibre's own canvas and controls left out (the shared map's tests check them).
    Dismiss Sonner Notifications
    Run Accessibility Audit    include_selector=main    exclude_selector=.maplibregl-canvas-container, .maplibregl-ctrl

Gt Map Drawn
    [Documentation]    The map's canvas; mock: the overlay's 23 features, its labels and the key.
    Node Should Be Shown    [data-slot="gt-map"] canvas.maplibregl-canvas    timeout=30s
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    RETURN
    Node Count Should Be    [data-slot="gt-map"] [data-overlay-features="23"]    1    timeout=30s
    FOR    ${label}    IN    PL BRASS    PL IRON    OBJ FLINT    OBJ SHALE    CLOSED    LRP HAWK
        Node Count Should Be    [data-slot="gt-map"] [data-slot="gt-map-label"][data-label="${label}"]    1
    END
    Node Should Contain    [data-slot="gt-map"] [data-slot="gt-map-key"]    Planned move or our push

Gt Open Card
    [Arguments]    ${card_css}
    ${card}=    Node Element    ${card_css}
    Click Role Element    button    within=${card}

Gt Check Desktop Answer And Drill In
    Gt Open    1440    900
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Node Text Should Be    [data-slot="practice-tag"]    PRACTICE
        Node Should Contain    [data-slot="operation-facts"]    Phase II
        Node Should Contain    [data-slot="operation-facts"]    FRAGORD 02 issued
        Node Count Should Be    [data-slot="unit-card"]    3
        Nth Node Should Contain    [data-slot="unit-card"]    0    1/92
        Node Attribute Should Be    [data-slot="unit-card"]    data-unit    1/92
        Node Text Should Be    [data-slot="unit-card"][data-unit="1/92"] [data-slot="status-pill"]    At risk
        Node Text Should Be    [data-slot="unit-card"][data-unit="3/92"] [data-slot="status-pill"]    Covered
        Node Text Should Be    [data-slot="unit-card"][data-unit="2/92"] [data-slot="status-pill"]    No direct support
        Node Text Should Be    [data-slot="unit-card"][data-unit="1/92"] [data-slot="capacity-headline"]    10 up, 9 needed: 1 spare
        Node Should Contain    [data-slot="unit-card"][data-unit="3/92"]    Main effort
        Node Should Match    [data-slot="unit-card"][data-unit="1/92"] [data-slot="next-push"]    \\d{4} local \\(in 1 h.*\\) · A Co 3d Plt
        Node Should Contain    [data-slot="summary-decision"]    DP 3, reinforce again
        Click Node    [data-slot="status-key"] summary
        Node Should Contain    [data-slot="status-key"]    Fewer trucks or drivers than its pushes need.
        Node Should Contain    [data-slot="formation-line"]    direct support (DS)
        Node Should Contain    [data-slot="next-decision"]    DP 3: Reinforce again
        Gt Map Drawn
        Node Count Should Be    [data-slot="gt-map"] [data-slot="gt-map-unit"]    0
        Click Node    [data-slot="decision-strip"] details summary
        Node Count Should Be    [data-slot="decision-strip"] [data-dp-state="reached"]    2
        Node Should Match    [data-slot="decision-strip"] details
        ...    DP 2: Commit the reserve and switch MSR \\(OPORD 02-26\\) · reached by FRAGORD 02, \\d{4} local
        Node Should Match    [data-slot="decision-strip"] details
        ...    DP 1: Re-weight direct support \\(OPORD 02-26\\) · reached by FRAGORD 01, \\d{1,2} \\w{3} 0600 local
    ELSE
        # Every card says its status in words.
        ${cards}=    Node Count    [data-slot="unit-card"]
        Skip If    ${cards} == 0    The live operation lists no supported unit on Ground troops.
        ${pills}=    Node Count    [data-slot="unit-card"] [data-slot="status-pill"]
        Should Be Equal As Integers    ${pills}    ${cards}    Not every unit card has its status pill.
        Node Should Match    [data-slot="status-pill"]    \\S
        ${map}=    Node Count    [data-slot="gt-map"]
        IF    ${map} > 0    Gt Map Drawn
    END
    Gt Axe Clean
    Page And Main Should Not Scroll Sideways
    # Drill in: the math in plain words, who supports it, the risks.
    IF    ${is_mock}
        Gt Open Card    [data-slot="unit-card"][data-unit="1/92"]
        Location Should Match    unit\=961000017
    ELSE
        Gt Open Card    [data-slot="unit-card"]
        Location Should Match    unit\=\\d+
    END
    ${detail}=    Node Element    [data-slot="unit-detail"]
    ${title}=    Wait For Role Element    heading    level=2    within=${detail}
    Element Should Be Focused    ${title}
    IF    ${is_mock}
        Element Text Should Become    ${title}    1/92
        Node Should Contain    [data-slot="unit-math"]    Each push takes 6 truckloads    ${detail}
        Node Should Contain    [data-slot="unit-math"]    so plan 9 trucks    ${detail}
        Node Count Should Be    [data-slot="unit-supporters"] [data-supporter]    2    ${detail}
        Node Should Contain    [data-slot="unit-reasons"]    MSR COPPER north of CP 3    ${detail}
        Node Should Contain    [data-slot="their-readiness"]    Not shared with CLB-92    ${detail}
        Node Text Should Be    [data-slot="unit-position"]    No position reported.    ${detail}
        Node Text Should Be    [data-slot="unit-found-from"]    Found from: the task organization.    ${detail}
        Verify Role Element Visible    link    See which trucks are deadlined and when they come back    exact=${True}
        ...    within=${detail}
        Click Role Element    button    About Direct support (DS)    exact=${True}    within=${detail}
        Node Should Contain    [data-slot="info-tip-content"]    Supports that unit only
        Press Escape
    ELSE
        Node Should Be Shown    [data-slot="unit-position"]    ${detail}
        Node Should Match    [data-slot="unit-found-from"]    ^Found from:    ${detail}
    END
    Gt Axe Clean
    Click Role Element    button    All units    exact=${True}    within=${detail}
    IF    ${is_mock}
        Node Count Should Be    [data-slot="unit-card"]    3
        Gt Open Card    [data-slot="unit-card"][data-unit="2/92"]
        Node Text Should Be    [data-slot="unit-found-from"]
        ...    Found from: the Phase III plan, the overlay, an order that names it.
        Node Text Should Be    [data-slot="unit-position"]    No position reported.
    ELSE
        Node Should Be Shown    [data-slot="unit-card"]
    END
    Supply Writes Should Not Have Been Tried

Gt Check Units Placed Desktop
    Gt Open    1440    900    seeds=${GT_PLACED_SEED}
    Gt Map Drawn
    Node Count Should Be    [data-slot="gt-map"] [data-slot="gt-map-unit"]    3
    Gt Open Card    [data-slot="unit-card"][data-unit="1/92"]
    Node Should Match    [data-slot="unit-detail"] [data-slot="unit-position"]
    ...    ^Grid 11S NU 74865 12354\\. From LOGSTAT 41, \\d{4} local \\(5 h (19|20) min ago\\)\\.$
    Node Attribute Should Be    [data-slot="gt-map"] [data-slot="gt-map-unit"][data-unit="1/92"]    aria-pressed    true
    Gt Axe Clean
    Click Role Element    button    All units    exact=${True}    within=[data-slot="unit-detail"]
    Click Node    [data-slot="gt-map"] [data-slot="gt-map-unit"][data-unit="3/92"]
    Node Attribute Should Be    [data-slot="unit-detail"]    data-unit    3/92

Gt Check Phone No Position
    Gt Open    390    844
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Gt Open Card    [data-slot="unit-card"][data-unit="1/92"]
        Node Text Should Be    [data-slot="unit-position"]    No position reported.
        Role Count Should Reach    button    Show on map    0    exact=${True}
    ELSE
        ${cards}=    Node Count    [data-slot="unit-card"]
        Skip If    ${cards} == 0    The live operation lists no supported unit on Ground troops.
        Gt Open Card    [data-slot="unit-card"]
        Node Should Be Shown    [data-slot="unit-position"]
        ${where}=    Node Text    [data-slot="unit-position"]
        IF    $where == 'No position reported.'
            Role Count Should Reach    button    Show on map    0    exact=${True}
        END
    END
    Supply Writes Should Not Have Been Tried

Gt Check Phone Units Placed
    Gt Open    390    844    seeds=${GT_PLACED_SEED}
    Node Count Should Be    [data-slot="unit-card"]    3
    Node Count Should Be    [data-slot="gt-map"]    0
    Gt Axe Clean
    Page And Main Should Not Scroll Sideways
    Gt Open Card    [data-slot="unit-card"][data-unit="1/92"]
    Node Should Be Shown    [data-slot="unit-detail"]
    Gt Axe Clean
    Page And Main Should Not Scroll Sideways
    Click Role Element    button    Show on map    exact=${True}
    Gt Map Drawn
    Page And Main Should Not Scroll Sideways
    Click Node    [data-slot="gt-map"] [data-slot="gt-map-unit"][data-unit="3/92"]
    Node Attribute Should Be    [data-slot="unit-detail"]    data-unit    3/92

Gt Check No Operation Yet
    ${seed}=    Set Variable    localStorage.setItem('gladm.mock.logc2', 'empty');
    Logc2 Open    ${GT_PAGE}    seeds=${seed}    extra_roles=${SUPPLY_SSP_EXTRA}    what=Ground troops
    Node Should Contain    [data-slot="gt-empty"]    No operation yet    timeout=30s
    Node Text Should Be    [data-slot="gt-load-scenario"]    Load the STONE ANVIL practice scenario
    Gt Axe Clean
    Click Node    [data-slot="gt-load-scenario"]
    Location Should Match    /protected/admin/system/testData

Gt Check Not On This Site
    ${seed}=    Set Variable    localStorage.setItem('gladm.mock.logc2', 'absent');
    Logc2 Open    ${GT_PAGE}    seeds=${seed}    what=Ground troops
    Node Should Contain    [data-slot="gt-not-here"]    Ground troops is not on this site yet    timeout=30s
    Gt Axe Clean

# ==============================================================================
# logc2-orders.spec.ts
# ==============================================================================
Orders Open
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${more}=${EMPTY}
    Logc2 Open    ${path}    ${width}    ${height}    seeds=${ORD_AI_SEED} ${more}    what=Orders

Orders Field
    [Documentation]    The intake form's field for a path (e.g. situation, execution.tasksToSubordinateUnits): its CSS.
    [Arguments]    ${path}
    RETURN    [data-slot="intake-field"][data-path="${path}"]

Orders Paste Order
    [Documentation]    pasteOrder: higher's order pasted into the box, then Read the text (read in the page, nothing saved).
    [Arguments]    ${file}=${LOGC2_FRAGORD_TEXT}
    ${text}=    Get File    ${file}
    Logc2 Fill Text Area    [data-slot="order-source-text"]    ${text}
    Click Role Element    button    Read the text    exact=${True}

Orders Live Gate On List
    [Documentation]    Live: skips when the account has no order on the list.
    Logc2 Live Gate    [data-slot="order-family"]    [data-slot="viewer-note"]
    ...    The live site lists no LogC2 order for this account.

Orders Check Family Tree And Order
    Orders Open    ${ORD_LIST}
    Verify Role Element Visible    heading    Orders    exact=${True}    level=1    timeout=30
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Node Text Should Be    [data-slot="practice-tag"]    PRACTICE
        ${received}=    Node Element    [data-slot="orders-received"]
        ${h2}=    Wait For Role Element    heading    level=2    within=${received}
        Element Text Should Become    ${h2}    From higher: Combat Logistics Regiment 92
        Node Count Should Be    [data-slot="order-row"]    1    ${received}
        Node Should Contain    [data-slot="order-row"]    Received    ${received}
        ${own}=    Set Variable    [data-slot="order-family"][data-order="OPORD 02-26"]
        Logc2 Texts Should Match In Order    [data-slot="order-row"]    ${own}    OPORD 02-26    FRAGORD 01    FRAGORD 02
        Node Should Contain    [data-slot="order-row"][data-order="FRAGORD 02"]    Marks DP 2 reached    ${own}
        Node Should Be Shown    [data-slot="receive-higher"]
    ELSE
        Orders Live Gate On List
    END
    Axe Clean In    main
    Page And Main Should Not Scroll Sideways
    IF    ${is_mock}
        Click Node    [data-slot="order-family"][data-order="OPORD 02-26"] [data-slot="order-row"][data-order="FRAGORD 02"]
        Location Should Match    orders/961000004
        Verify Role Element Visible    heading    FRAGORD 02    exact=${True}    level=1    timeout=30
        Node Text Should Be    [data-slot="order-kind"]    Fragmentary order (changes only) to OPORD 02-26
        Node Should Contain    [data-slot="changes-only"]    Everything not shown here is as OPORD 02-26 says.
        Node Text Should Be    [data-slot="no-change"] summary    No change: 2. Mission, 5. Command and signal
        Node Attribute Should Be    [data-slot="no-change"]    open    ${None}
        Node Count Should Be    [data-slot="paragraph"]    3
        Node Count Should Be    [data-slot="paragraph"][data-paragraph="mission"]    0
        Node Should Contain    [data-slot="paragraph"][data-paragraph="situation"]    Other subparagraphs: no change.
        Node Should Contain    [data-slot="dp-reached"]
        ...    This order marks DP 2 reached: Commit the reserve and switch MSR (OPORD 02-26)
        Node Should Contain    [data-slot="dp-set"]    DP 3: Reinforce again
        Node Count Should Be    [data-slot="order-actions"]    0
    ELSE
        Click Node    [data-slot="order-row"]
        Location Should Match    logc2/orders/\\d+
        Verify Role Element Visible    heading    level=1    within=main    timeout=30
    END
    # The order's Cancel opens a confirm whose Cancel the order waits for a reason; Keep the order leaves it.
    ${cancels}=    Node Count    [data-slot="order-cancel"] [data-action="cancel"]
    IF    ${is_mock} or ${cancels} > 0
        Node Should Be Enabled    [data-slot="order-cancel"] [data-action="cancel"]
        Click Node    [data-slot="order-cancel"] [data-action="cancel"]
        ${dialog}=    Wait For Role Element    alertdialog    timeout=15
        IF    ${is_mock}
            Element Text Should Contain Now    ${dialog}    Cancel FRAGORD 02?
            Element Text Should Contain Now    ${dialog}    stays in the record, marked canceled, with your reason
        END
        ${go}=    Wait For Role Element    button    Cancel the order    exact=${True}    within=${dialog}
        Element Should Be Disabled Now    ${go}
        Axe Clean In    main
        Click Role Element    button    Keep the order    exact=${True}    within=${dialog}
        Role Count Should Reach    alertdialog    ${NONE}    0
        Axe Clean In    main
        Page And Main Should Not Scroll Sideways
    END
    Click Role Element    tab    History    exact=${True}
    IF    ${is_mock}
        Node Should Contain    [data-slot="order-history"] li    Practice order loaded by test data logc2-clb
    ELSE
        # Live or local: the history list, or "No history recorded." for an order nothing has happened to yet.
        Wait Until Keyword Succeeds    20s    500ms    Order History Or None Shown
    END
    Axe Clean In    main
    IF    ${is_mock}
        Go Supply Page    ${ORD_OPORD_01}?tab=analysis    Orders
        Node Should Contain    [data-slot="ai-draft-notice"]    AI draft by Gunny: check every line against the order.
        FOR    ${s}    IN    specifiedTasks    impliedTasks    logisticsRequirements    risks    questionsForCommander
            Node Should Contain    [data-slot="analysis-${s}"]    AI draft
        END
        Node Should Contain    [data-slot="analysis-risks"]    High risk
        Node Should Contain    [data-slot="analysis-impliedTasks"]    Gunny’s inference, not in the order
        Axe Clean In    main
    ELSE
        # Live: Gunny's analysis only where the order already has one (nothing is asked for).
        ${tabs}=    Count Role Elements    tab    Gunny’s analysis    exact=${True}
        IF    ${tabs} > 0
            Click Role Element    tab    Gunny’s analysis    exact=${True}
            ${has}=    Run Keyword And Return Status    Node Should Be Shown    [data-slot="analysis-body"]    timeout=10s
            IF    ${has}
                Node Should Contain    [data-slot="ai-draft-notice"]    AI draft by Gunny
            END
            Axe Clean In    main
        END
    END
    Supply Writes Should Not Have Been Tried

Orders Check Receive Higher FRAGORD
    Orders Open    ${ORD_LIST}
    Click Node    [data-slot="receive-higher"]
    Verify Role Element Visible    heading    Receive higher’s order    exact=${True}    level=1    timeout=30
    Node Text Should Be    [data-slot="intake-from"]
    ...    From: Combat Logistics Regiment 92, the operation’s higher headquarters
    Orders Paste Order
    Node Text Should Be    [data-slot="text-read"]
    ...    Read: FRAGORD 01 to OPORD 01-26, effective D+3 1800. 5 of 5 paragraphs found and filled in below, each marked for you to check.
    Wait For Role Element    radio    /Fragmentary order/    checked=${True}
    Wait For Role Element    radio    /OPORD 01-26/    checked=${True}
    ${number}=    Labelled Control    main    Order number
    Field Value Should Be    ${number}    FRAGORD 01 to OPORD 01-26
    ${situation}=    Orders Field    situation
    Node Text Should Be    ${situation} [data-slot="draft-badge"]    Taken from the text: check it
    Node Should Contain    ${situation}    From Pasted text, line 13
    Axe Clean In    main
    Click Role Element    button    Save as a draft    exact=${True}
    # The draft opens as the order, to be checked.
    Location Should Match    orders/961000\\d+$
    Verify Role Element Visible    heading    FRAGORD 01    exact=${True}    level=1    timeout=30
    Node Text Should Be    [data-order-status="DRAFT"]    Being entered
    Node Should Be Disabled    [data-slot="receive-order"]
    Node Should Contain    [data-slot="receive-blockers"]    Check and confirm the 5 drafted fields.
    # Gunny: waiting its turn, then reading; what the S-3 types is left alone.
    Click Node    [data-slot="ask-gunny"]
    Node Text Should Be    [data-slot="gunny-waiting"]    Waiting its turn
    Node Text Should Be    [data-slot="gunny-elapsed"]    Waiting under 1 min so far.
    Node Should Be Enabled    [data-slot="gunny-cancel"]
    ${reqs_field}=    Orders Field    adminLogistics.requirements
    ${reqs}=    Wait For Role Element    textbox    within=${reqs_field}
    Fill Field    ${reqs}    Extra JP-8 at BSA KESTREL (my note)
    Node Text Should Be    [data-slot="gunny-running"]    Gunny is reading the order (under 1 min)    timeout=10s
    Node Text Should Be    [data-slot="gunny-done"]
    ...    Gunny drafted Tasks to your unit. Each is marked “Drafted by Gunny: check it”.    timeout=20s
    Field Value Should Be    ${reqs}    Extra JP-8 at BSA KESTREL (my note)
    ${tasks}=    Orders Field    execution.tasksToSubordinateUnits
    Node Text Should Be    ${tasks} [data-slot="draft-badge"]    Drafted by Gunny: check it
    ${tasks_box}=    Wait For Role Element    textbox    within=${tasks}
    Field Value Should Match    ${tasks_box}    Take GS Truck Company 2d Section TACON
    Node Should Contain    ${tasks}    From Gunny: paragraph 3.b
    Axe Clean In    main
    # A person confirms each drafted field (the first also saves the typed note).
    ${left}=    Node Count    [data-slot="confirm-field"]
    Should Be Equal As Integers    ${left}    6
    WHILE    ${left} > 0
        Click Node    [data-slot="confirm-field"]
        ${left}=    Evaluate    ${left} - 1
        Node Count Should Be    [data-slot="confirm-field"]    ${left}
    END
    Node Should Match    ${tasks} [data-slot="draft-badge"]    Checked by
    Node Count Should Be    [data-slot="receive-blockers"]    0
    Node Should Be Enabled    [data-slot="receive-order"]
    Click Node    [data-slot="receive-order"]
    ${dialog}=    Wait For Role Element    alertdialog
    Element Text Should Contain Now    ${dialog}    Record FRAGORD 01 to OPORD 01-26 as received?
    Element Text Should Contain Now    ${dialog}    It binds Combat Logistics Battalion 92 as an issued order does
    Element Text Should Contain Now    ${dialog}    Its text is frozen.
    Click Role Element    button    Record as received    exact=${True}    within=${dialog}
    Node Text Should Be    [data-order-status="ISSUED"]    Received
    Node Should Contain    [data-slot="order-text"]    Take GS Truck Company 2d Section TACON
    Click Role Element    tab    History    exact=${True}
    Node Should Contain    [data-slot="order-history"] li    Received and confirmed
    Node Should Contain    [data-slot="order-history"]    Gunny drafted: Tasks to your unit
    # In the list: under higher's OPORD.
    Click Role Element    link    All orders    exact=${True}
    Logc2 Texts Should Match In Order    [data-slot="order-row"]    [data-slot="order-family"][data-order="OPORD 01-26"]
    ...    OPORD 01-26    FRAGORD 01\\s*Received

Orders Check Cancel Gunny While Waiting
    Orders Open    ${ORD_RECEIVE}    more=localStorage.setItem('gladm.mock.logc2.aiQueueMs', '600000');
    Orders Paste Order
    Click Role Element    button    Save as a draft    exact=${True}
    Node Should Be Shown    [data-order-status="DRAFT"]    timeout=20s
    Click Node    [data-slot="ask-gunny"]
    Node Text Should Be    [data-slot="gunny-waiting"]    Waiting its turn
    # Still waiting at the next look (the server's Retry-After: 5 s).
    Sleep    6s
    Node Text Should Be    [data-slot="gunny-waiting"]    Waiting its turn
    Click Node    [data-slot="gunny-cancel"]
    Node Text Should Be    [data-slot="gunny-canceled"]    Canceled. Gunny stopped and nothing in the order was changed.
    Node Text Count Should Be    main    Drafted by Gunny: check it    0
    ${tasks}=    Orders Field    execution.tasksToSubordinateUnits
    ${box}=    Wait For Role Element    textbox    within=${tasks}
    ${value}=    Field Value    ${box}
    Should Not Match Regexp    ${value}    Take GS Truck Company 2d Section TACON
    Axe Clean In    main
    # The attempt is kept, with what happened.
    Click Role Element    tab    Gunny’s analysis    exact=${True}
    Click Node    [data-slot="analysis-older"] summary
    Node Should Contain    [data-slot="analysis-older"]    Couldn’t finish
    Node Should Contain    [data-slot="analysis-older"]    before it started

Orders Check Analyse Again And Cancel
    Orders Open    ${ORD_OPORD_01}?tab=analysis    more=localStorage.setItem('gladm.mock.logc2.aiDelayMs', '600000');
    Click Node    [data-slot="analyse-again"]
    Node Should Contain    [data-slot="analysis-progress"]    Waiting its turn
    Node Should Contain    [data-slot="analysis-progress"]    Gunny is reading the order (under 1 min).    timeout=10s
    Click Node    [data-slot="analysis-cancel"]
    Node Text Should Be    [data-slot="analysis-canceled"]    Canceled. Gunny stopped and nothing was changed.
    # The earlier analysis is still the one shown.
    Node Should Be Shown    [data-slot="analysis-body"]
    Axe Clean In    main

Orders Check Gunny Refuses CUI
    Orders Open    ${ORD_RECEIVE}
    ${number}=    Labelled Control    main    Order number
    Fill Field    ${number}    OPORD 07-26
    Click Role Element    radio    /^CUI/
    ${mission}=    Orders Field    mission
    ${box}=    Wait For Role Element    textbox    within=${mission}
    Fill Field    ${box}    CLB-92 supports 92d Marines.
    Click Node    [data-slot="ask-gunny"]
    Node Text Should Be    [data-slot="gunny-refused"]    Gunny can’t read this order.
    Node Should Contain    [data-slot="gunny-refused-why"]
    ...    Only practice orders marked UNCLASSIFIED go to the AI model until this site’s model is accredited for real orders.
    Axe Clean In    main

Orders Check Viewer
    Orders Open    ${ORD_LIST}    more=localStorage.setItem('gladm.mock.logc2.access', 'viewer');
    Node Should Contain    [data-slot="viewer-note"]    Drafts stay with the staff    timeout=30s
    Node Count Should Be    [data-slot="receive-higher"]    0
    Go Supply Page    ${ORD_FRAGORD_02}    Orders
    Verify Role Element Visible    heading    FRAGORD 02    exact=${True}    level=1    timeout=30
    Node Count Should Be    [data-slot="order-actions"], [data-slot="order-cancel"]    0
    Go Supply Page    ${ORD_RECEIVE}    Orders
    Node Should Contain    [data-slot="receive-refused"]    Entering higher’s order is for the staff    timeout=30s

Orders Check Phone Order And Intake
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Orders Open    ${ORD_FRAGORD_02}    390    844
        Verify Role Element Visible    heading    FRAGORD 02    exact=${True}    level=1    timeout=30
        Node Should Be Shown    [data-slot="no-change"] summary
    ELSE
        Orders Open    ${ORD_LIST}    390    844
        Orders Live Gate On List
        Click Node    [data-slot="order-row"]
        Location Should Match    logc2/orders/\\d+
        Verify Role Element Visible    heading    level=1    within=main    timeout=30
        Node Should Be Shown    [data-slot="order-text"]    timeout=20s
    END
    Axe Clean In    main
    Page And Main Should Not Scroll Sideways
    Go Supply Page    ${ORD_RECEIVE}    Receive higher’s order
    Logc2 Live Gate    [data-slot="order-source-text"]    [data-slot="receive-refused"]
    ...    The live account may not enter higher's order (or the site has no operation).
    Orders Paste Order
    ${mission}=    Orders Field    mission
    ${box}=    Wait For Role Element    textbox    within=${mission}
    Field Value Should Be    ${box}    No change.
    Axe Clean In    main
    Page And Main Should Not Scroll Sideways
    # Nothing is saved: the read form is left as it is.
    Supply Writes Should Not Have Been Tried

Orders Check Draft Annexes
    Orders Open    ${ORD_OPORD_02}?tab=drafts
    Node Should Be Shown    [data-slot="no-drafts"]    timeout=30s
    ${plan}=    Labelled Control    main    Plan the move result
    Select From List By Value    ${plan}    9101
    Click Node    [data-action="draft-annexes"]
    ${view}=    Set Variable    [data-slot="draft-view"]
    Node Should Be Shown    ${view}    timeout=30s
    Node Attribute Should Be    ${view} [data-answer="sustainable"]    data-verdict    NOT_SUSTAINABLE
    Node Should Contain    ${view} [data-slot="annex-a"]    Combat Logistics Battalion 92 (practice)
    Node Should Contain    ${view} [data-slot="annex-d"] [data-paragraph="4.a"]    Company trains draw daily
    Node Should Be Shown    ${view} [data-slot="sync-matrix"] table
    Axe Clean In    main
    Page And Main Should Not Scroll Sideways
    FOR    ${width}    ${height}    IN    768    1024    390    844
        Set Viewport Size    ${width}    ${height}
        Settle Animations
        Node Should Be Shown    ${view}
        # The phone reads the matrix one phase at a time.
        IF    ${width} == 390    Node Should Be Shown    ${view} [data-slot="sync-phases"]
        Axe Clean In    main
        Page And Main Should Not Scroll Sideways
    END

# ==============================================================================
# logc2-task-org.spec.ts
# ==============================================================================
Task Org Group
    [Arguments]    ${name}
    RETURN    [data-slot="board-group"][data-group="${name}"]

Task Org Line
    [Documentation]    The line of ${unit} in the group ${group} (CSS).
    [Arguments]    ${group}    ${unit}
    RETURN    [data-slot="board-group"][data-group="${group}"] [data-slot="line"][data-unit="${unit}"]

Task Org Open
    [Documentation]    The board at a size: the heading and the summary (live skips without an operation).
    [Arguments]    ${width}=1440    ${height}=900    ${seeds}=${NONE}    ${clock}=${LOGC2_MIDDAY}    ${path}=${TO_PAGE}
    Logc2 Open    ${path}    ${width}    ${height}    seeds=${seeds}    clock=${clock}    what=Task organization
    Verify Role Element Visible    heading    Task organization    exact=${True}    level=1    timeout=30
    Logc2 Live Gate    [data-slot="board-summary"]    [data-slot="task-org-empty"],[data-slot="board-empty"]
    ...    The live site shows no operation (or no task organization) for this account.

Task Org Axe Dialog
    Dismiss Sonner Notifications
    Run Accessibility Audit    include_selector=[role="dialog"]

Task Org Check Desktop Board
    Task Org Open
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Task Org Check Phase II Board
    ELSE
        Node Should Be Shown    [data-slot="phase-picker"]
        Node Should Match    [data-slot="board-summary"]    lines? in effect
        ${groups}=    Node Count    [data-slot="board-group"]
        Skip If    ${groups} == 0    The live task organization has no line in this phase.
        Node Should Be Shown    [data-slot="line"]
    END
    Axe Clean In    main
    Page And Main Should Not Scroll Sideways
    # The set-by order opens the order.
    IF    ${is_mock}
        ${cld}=    Task Org Line    3/92    ${TO_CLD}
        Click Role Element    link    FRAGORD 01    exact=${True}    within=${cld} [data-slot="set-by"]
        Location Should Match    logc2/orders/961000003
        Go Back
    ELSE
        ${links}=    Node Count    [data-slot="set-by"] a
        IF    ${links} > 0
            Click Node    [data-slot="set-by"] a
            Location Should Match    logc2/orders/\\d+
            Go Back
        END
    END
    # A supported unit opens on its Ground troops card.
    IF    ${is_mock}
        Click Node    [data-slot="board-group"][data-group="3/92"] [data-slot="ground-troops-link"]
        Location Should Match    logc2/ground-troops\\?op=961000001&unit=961000019
        Verify Role Element Visible    heading    Ground troops    exact=${True}    level=1    timeout=30
    ELSE
        Node Should Be Shown    [data-slot="board-summary"]    timeout=30s
        ${gts}=    Node Count    [data-slot="ground-troops-link"]
        IF    ${gts} > 0
            Click Node    [data-slot="ground-troops-link"]
            Location Should Match    logc2/ground-troops\\?op=\\d+&unit=\\d+
            Verify Role Element Visible    heading    Ground troops    exact=${True}    level=1    timeout=30
        END
    END
    # Phase I, as it ended.
    Go Supply Page    ${TO_PAGE}    Task organization
    Node Should Be Shown    [data-slot="board-summary"]    timeout=30s
    ${phase_one}=    Count Role Elements    radio    Phase I    exact=${True}
    IF    ${is_mock} or ${phase_one} > 0
        Click Role Element    radio    Phase I    exact=${True}
        Location Should Match    phase\=1
        IF    ${is_mock}
            Node Should Contain    [data-slot="phase-facts"]    Showing how the phase ended
            Node Count Should Be    [data-slot="changes"]    0
            ${gs_cld}=    Task Org Line    General support of the whole force    ${TO_CLD}
            Node Should Be Shown    ${gs_cld}
            ${first}=    Task Org Line    1/92    CLB-92 A Co 1st Truck Platoon
            Node Should Be Shown    ${first}
            ${gs_a3}=    Task Org Line    General support of the whole force    ${TO_A3}
            Node Should Contain    ${gs_a3}    CLB reserve
        ELSE
            Node Should Be Shown    [data-slot="phase-facts"]
        END
        Axe Clean In    main
    END
    Supply Writes Should Not Have Been Tried

Task Org Check Phase II Board
    [Documentation]    Mock: STONE ANVIL in Phase II after FRAGORD 02: who supports whom, what changed, the groups.
    Node Text Should Be    [data-slot="practice-tag"]    PRACTICE
    ${now}=    Wait For Role Element    radio    /^Phase II · now/
    Attribute Should Become    ${now}    aria-checked    true
    Node Should Contain    [data-slot="phase-facts"]    Attack to OBJ FLINT and OBJ SHALE
    Node Should Contain    [data-slot="phase-facts"]    D+2 0600 to D+5 0600 local · Showing now, D+3 1200
    Node Text Should Be    [data-slot="board-summary"]    10 lines in effect · 3 changes in this phase
    Node Count Should Be    [data-slot="change"]    3
    Nth Node Should Contain    [data-slot="change"]    0    FRAGORD 01 · D+2 0600 local
    Node Text Should Be    [data-slot="change"] [data-slot="change-words"]
    ...    General support of the whole forcechanged toDirect support of 3/92
    ${changes}=    Execute Javascript    return [...document.querySelectorAll('[data-slot="change"]')];
    Node Attribute Should Be    ${changes}[1]    data-unit    ${TO_A3}
    Node Should Contain    [data-slot="change-words"]    Direct support of 1/92    ${changes}[1]
    Node Attribute Should Be    ${changes}[2]    data-kind    new
    Node Should Contain    ${changes}[2]    Under Combat Logistics Battalion 92’s tactical control
    Node Count Should Be    [data-slot="board-group"]    6
    ${bn3}=    Task Org Group    3/92
    Node Text Should Be    ${bn3} [data-slot="group-tags"]    Supported unit · Main effort
    Node Count Should Be    ${bn3} [data-slot="line"]    2
    ${cld}=    Task Org Line    3/92    ${TO_CLD}
    Node Should Contain    ${cld} [data-slot="set-by"]    FRAGORD 01
    Node Text Should Be    ${cld} [data-slot="was"]    Was: General support of the whole force (OPORD 02-26)
    Node Text Should Be    ${cld} [data-slot="meaning"]
    ...    Supports that unit only: positioned and prioritized by the supported unit; stays under its parent.
    ${section}=    Task Org Line    Combat Logistics Battalion 92    ${TO_SECTION}
    Node Should Contain    ${section}    New in FRAGORD 02

Task Org Check Across Clock Change
    [Arguments]    ${now}
    Task Org Open    clock=${now}
    ${radio}=    Wait For Role Element    radio    /^Phase II · now/
    Attribute Should Become    ${radio}    aria-checked    true
    Node Should Contain    [data-slot="phase-facts"]    D+2 0600 to D+5 0600 local · Showing now, D+3 1200
    Nth Node Should Contain    [data-slot="change"]    0    FRAGORD 01 · D+2 0600 local

Task Org Check Add Refuse And End
    Task Org Open
    Click Node    [data-slot="add-line"]
    ${dialog}=    Wait For Role Element    dialog
    Verify Role Element Visible    heading    Add a task organization line    exact=${True}    within=${dialog}
    # Nothing picked: say what to fix, send nothing.
    Click Node    [data-action="save-line"]    ${dialog}
    Element Text Should Contain Now    ${dialog}    Pick the unit.
    Element Text Should Contain Now    ${dialog}    Pick how it is task-organized.
    Task Org Axe Dialog
    ${unit}=    Labelled Control    ${dialog}    Unit (yours)
    Select From List By Label    ${unit}    ${TO_BRAVO}
    Click Role Element    radio    /^Reinforcing \\(R\\)/    within=${dialog}
    ${to}=    Labelled Control    ${dialog}    To    exact=${True}
    Select From List By Label    ${to}    ${TO_CLD}
    ${note}=    Labelled Control    ${dialog}    Note (optional)
    Fill Field    ${note}    Bravo reinforces CLD 921 at LRP HAWK east.
    Click Node    [data-action="save-line"]    ${dialog}
    Role Count Should Reach    dialog    ${NONE}    0
    Node Text Should Be    [data-slot="board-summary"]    11 lines in effect · 4 changes in this phase
    ${added}=    Task Org Line    ${TO_CLD}    ${TO_BRAVO}
    Node Should Contain    ${added} [data-slot="relationship"]    Reinforcing ${TO_CLD}
    Node Should Contain    ${added} [data-slot="set-by"]    Added in GLADM, not in an order yet
    # CLR-92's section is not in CLB-92's tree: Change is greyed (set by the issued FRAGORD 02); End is refused.
    ${section}=    Task Org Line    Combat Logistics Battalion 92    ${TO_SECTION}
    Node Should Be Disabled    ${section} [data-action="change"]
    Node Attribute Should Match    ${section} [data-action="change"]    title    is issued: change this line with a FRAGORD
    Click Node    ${section} [data-action="end"]
    ${dialog}=    Wait For Role Element    dialog
    Verify Role Element Visible    heading    End ${TO_SECTION}’s line?    exact=${True}    within=${dialog}
    Click Node    [data-action="end-line"]    ${dialog}
    Node Attribute Should Be    [data-slot="refusal"]    data-code    UNIT_NOT_YOURS    ${dialog}
    Node Should Contain    [data-slot="refusal"]    Not your unit    ${dialog}
    Node Should Contain    [data-slot="refusal"]
    ...    ${TO_SECTION} is not in your unit’s tree, so its line is set by its own headquarters or one above it.    ${dialog}
    Task Org Axe Dialog
    Click Role Element    button    Keep it    exact=${True}    within=${dialog}
    Node Should Contain    ${section} [data-slot="relationship"]    tactical control
    # End the committed reserve's line: it leaves the board and shows as ended.
    ${reserve}=    Task Org Line    1/92    ${TO_A3}
    Click Node    ${reserve} [data-action="end"]
    ${dialog}=    Wait For Role Element    dialog
    Verify Role Element Visible    heading    End ${TO_A3}’s line?    exact=${True}    within=${dialog}
    Click Node    [data-action="end-line"]    ${dialog}
    Role Count Should Reach    dialog    ${NONE}    0
    Node Count Should Be    ${reserve}    0
    Node Should Contain    [data-slot="change"][data-kind="ended"][data-unit="${TO_A3}"]
    ...    Direct support of 1/92changed toEnded

Task Org Check Annex A Lines
    Task Org Open    seeds=localStorage.setItem('gladm.mock.logc2.taskorg', 'annex');
    Node Text Should Be    [data-slot="board-summary"]    10 lines in effect · 3 changes in this phase · 2 to check
    Node Should Contain    [data-slot="check-banner"]    2 lines were drafted from an order’s Annex A.
    ${clb}=    Task Org Line    92d Marines    Combat Logistics Battalion 92
    Node Should Contain    ${clb} [data-slot="check-this"]    Check this
    Node Should Contain    ${clb} [data-slot="check-this"]    Drafted from Annex A to OPORD 01-26
    Axe Clean In    main
    Click Node    ${clb} [data-action="confirm"]
    Node Count Should Be    ${clb} [data-slot="check-this"]    0
    Node Text Should Be    [data-slot="board-summary"]    10 lines in effect · 3 changes in this phase · 1 to check

Task Org Check Viewer
    Task Org Open    seeds=localStorage.setItem('gladm.mock.logc2.access', 'viewer');
    Node Should Be Shown    [data-slot="viewer-note"]
    Node Count Should Be    [data-slot="add-line"]    0
    Node Count Should Be    [data-slot="line-actions"]    0
    Node Count Should Be    [data-slot="line"]    10
    Axe Clean In    main

Task Org Check Phone Cards
    Task Org Open    390    844
    ${is_mock}=    Is Mock Mode
    Node Should Be Shown    [data-slot="board-cards"]
    Node Count Should Be    [data-slot="board-table"]    0
    IF    ${is_mock}
        ${bn3}=    Task Org Group    3/92
        Verify Role Element Visible    heading    3/92    exact=${True}    level=2    within=${bn3}
        ${cld}=    Task Org Line    3/92    ${TO_CLD}
        Node Should Contain    ${cld}    Direct support of 3/92
        Node Should Contain    ${cld}    FRAGORD 01
    ELSE
        ${groups}=    Node Count    [data-slot="board-group"]
        Skip If    ${groups} == 0    The live task organization has no line in this phase.
        Verify Role Element Visible    heading    level=2    within=[data-slot="board-group"]
    END
    Axe Clean In    main
    Page And Main Should Not Scroll Sideways
    ${three}=    Count Role Elements    radio    Phase III    exact=${True}
    IF    ${is_mock} or ${three} > 0
        Click Role Element    radio    Phase III    exact=${True}
        IF    ${is_mock}
            Node Should Contain    [data-slot="phase-facts"]    Showing the phase’s start
            Node Count Should Be    [data-slot="line"]    6
        END
        Page And Main Should Not Scroll Sideways
    END
    # The add form fills the screen and scrolls; nothing sideways (live: closed without saving).
    ${now}=    Count Role Elements    radio    /^Phase II · now/
    IF    ${is_mock} or ${now} > 0
        Click Role Element    radio    /^Phase II · now/
    ELSE
        ${current}=    Count Role Elements    radio    /· now/
        IF    ${current} > 0    Click Role Element    radio    /· now/
    END
    ${adds}=    Node Count    [data-slot="add-line"]
    IF    ${is_mock} or ${adds} > 0
        Click Node    [data-slot="add-line"]
        ${dialog}=    Wait For Role Element    dialog
        Task Org Axe Dialog
        IF    not ${is_mock}    Close Dialog With Cancel Or Escape    ${dialog}
    END
    Supply Writes Should Not Have Been Tried

# ==============================================================================
# logc2-order-file.spec.ts
# ==============================================================================
Orders Check Order File Read
    Logc2 Open    ${ORD_RECEIVE}    what=Receive higher’s order    clock=${NONE}
    Verify Role Element Visible    heading    Receive higher’s order    exact=${True}    level=1    timeout=30
    # The practice OPORD 03-26 with annexes, as a .docx name holding text (the mock reads any text file).
    ${dir}=    Set Variable    ${LOGC2_FILES_DIR}${/}${TEST NAME}
    Create Directory    ${dir}
    Copy File    ${LOGC2_OPORD_TEXT}    ${dir}${/}OPORD-03-26-practice.docx
    ${input}=    Labelled Control    main    Order file
    Choose File    ${input}    ${dir}${/}OPORD-03-26-practice.docx
    ${annexes}=    Set Variable    [data-slot="annex-proposals"]
    Node Should Contain    ${annexes}    Annex D (Logistics) with Appendix 1 and Tab A    timeout=30s
    Node Should Contain    [data-slot="text-read"]    5 of 5 paragraphs found
    Node Should Contain    ${annexes} [data-slot="annex-task-org"]    From Annex A ¶1 (table 1 row 2)
    Node Should Contain    ${annexes} [data-slot="annex-threats"]    DRY WASH 7 BRIDGE
    Node Should Contain    ${annexes} [data-slot="annex-factors"]    Days of supply, Class III (bulk)
    Click Role Element    button    Add the 3 phases to the operation    exact=${True}    within=${annexes}
    ${added}=    Wait For Role Element    button    Phases added    exact=${True}    within=${annexes}    timeout=20
    Element Should Be Disabled Now    ${added}
    Page Overflow Should Be At Most    0

# ==============================================================================
# logstat, logstat-catalog-details, logstat-resupply, logstat-runout, logstat-wp102, logstat-wp118
# ==============================================================================
Logstat Console Errors Should Be None
    [Documentation]    watchConsole: no console error (a 501 aside, as the spec, and the browser's own failed-load lines)
    ...                and no uncaught error.
    ${errors}=    Get Runtime Errors
    ${left}=    Evaluate    [e for e in $errors if not re.search(r'status of 501|Failed to load resource', e)]    modules=re
    Should Be Empty    ${left}    LOGSTAT logged errors: ${left}

Logstat Stock Should Show
    [Documentation]    The Stock tab's class headings: mock Class I, Food and water (or ${heading}); live any class heading
    ...                (skips when the account's unit shows no stock).
    [Arguments]    ${heading}=Class I, Food and water
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Verify Role Element Visible    heading    ${heading}    exact=${True}    level=2    timeout=30
    ELSE
        ${any}=    Run Keyword And Return Status    Verify Role Element Visible    heading    /^Class [IVX]+\\b/    level=2
        ...    within=main    timeout=30
        Skip If    not ${any}    The live LOGSTAT shows no stock for this account's unit.
    END

Logstat Report Content
    [Documentation]    reportContent: the named table (desktop) or the first card in that tab's panel (phone); the Reports
    ...                tab's first report article. Waits until it shows.
    [Arguments]    ${tab}    ${table}
    ${panel}=    Wait For Role Element    tabpanel    ${tab}    exact=${True}    timeout=20
    IF    $table is None
        Wait For Role Element    article    within=${panel}    timeout=30
    ELSE
        ${none}=    Logstat Has No Usage
        IF    ${none} and $table == 'Commodity usage by day'
            Log    No item has two counts in the window: the Usage tab shows its note, not a table.    WARN
            RETURN
        END
        Wait Until Keyword Succeeds    30s    500ms    Logstat Table Or Card Shown    ${panel}    ${table}
    END

Logstat Table Or Card Shown
    [Arguments]    ${panel}    ${table}
    ${tables}=    Count Role Elements    table    ${table}    exact=${True}    within=${panel}
    ${cards}=    Count Role Elements    listitem    within=${panel}
    Should Be True    ${tables} + ${cards} > 0    ${table}: neither its table nor a card shows yet.

Check Logstat Every Tab
    [Arguments]    ${width}    ${height}
    Open Supply Page    ${LOGSTAT}    ${width}    ${height}    what=LOGSTAT
    Logstat Stock Should Show
    FOR    ${tab}    ${table}    IN
    ...    Reports    ${NONE}
    ...    Days of supply    Days of supply
    ...    By class of supply    Status by class of supply
    ...    Resupply planning    Resupply planning
    ...    Usage    Commodity usage by day
        Click Role Element    tab    ${tab}    exact=${True}
        Logstat Report Content    ${tab}    ${table}
    END
    Logstat Console Errors Should Be None
    Supply Writes Should Not Have Been Tried

Check Logstat Ten Class Table Fits
    Open Supply Page    ${LOGSTAT}?tab=classes    1440    900    what=LOGSTAT
    ${table}=    Wait For Role Element    table    Status by class of supply    exact=${True}    timeout=30
    Click Role Element    switch    /Show all ten classes/
    Verify Role Element Visible    columnheader    /Class IX/    within=${table}
    ${region}=    Wait For Role Element    region    /Status by class of supply/
    ${fit}=    Execute Javascript    return {scroll: arguments[0].scrollWidth, client: arguments[0].clientWidth};    ARGUMENTS    ${region}
    Should Be True    ${fit}[scroll] <= ${fit}[client] + 1    The table region scrolls sideways (${fit}).
    ${spills}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('td')].filter((td) => { const cell = td.getBoundingClientRect();
    ...    return [...td.querySelectorAll('*')].some((child) => { const r = child.getBoundingClientRect();
    ...    return r.width > 0 && !child.classList.contains('gl:sr-only') && (r.left < cell.left - 1 || r.right > cell.right + 1); }); }).length;
    ...    ARGUMENTS    ${table}
    Should Be Equal As Integers    ${spills}    0    ${spills} cells have something past their edge.
    # One line of heading (about 40 px), not a heading plus a wrapped class name under it.
    ${head}=    Execute Javascript    return arguments[0].querySelector('thead tr').getBoundingClientRect().height;    ARGUMENTS    ${table}
    Should Be True    ${head} < 48    The heading row is ${head}px high.
    Supply Writes Should Not Have Been Tried

Check Logstat Critical Add Lines Up
    [Arguments]    ${width}
    Open Supply Page    ${LOGSTAT}?tab=planning    ${width}    900    what=LOGSTAT
    ${box}=    Wait For Role Element    textbox    Add a critical item    exact=${True}    timeout=30
    ${add}=    Node Element    [data-slot="critical-add"]
    ${b}=    Element Box    ${box}
    ${a}=    Element Box    ${add}
    Should Be True    abs(${a}[y] - ${b}[y]) <= 1    The Add button (y ${a}[y]) is not level with its box (y ${b}[y]).
    Should Be True    abs(${a}[height] - ${b}[height]) <= 1    The Add button is ${a}[height]px high, the box ${b}[height]px.
    Supply Writes Should Not Have Been Tried

Check Logstat Days Of Supply Chart
    [Arguments]    ${width}    ${height}
    Open Supply Page    ${LOGSTAT}?tab=classes    ${width}    ${height}    what=LOGSTAT
    ${chart}=    Wait For Role Element    region    Days of supply by class    exact=${True}    timeout=30
    Verify Role Element Visible    list    /: days of supply by class$/    within=${chart}    timeout=20
    ${table}=    Wait For Role Element    table    Status by class of supply    exact=${True}    include_hidden=${True}
    # CLC2S R817: the table's first row (Whole command) is not a unit of the chart.
    ${counts}=    Execute Javascript
    ...    const units = arguments[0].querySelectorAll('li[data-unit]').length;
    ...    const heads = [...arguments[1].querySelectorAll('tbody tr:not([data-slot="command-row"])')].map((tr) => tr.querySelectorAll('th[scope="row"], [role="rowheader"]').length).reduce((a, b) => a + b, 0);
    ...    return [units, heads];
    ...    ARGUMENTS    ${chart}    ${table}
    Should Be Equal As Integers    ${counts}[0]    ${counts}[1]    The chart has ${counts}[0] units, the table ${counts}[1].
    ${fits}=    Execute Javascript    return document.documentElement.scrollWidth <= window.innerWidth;
    Should Be True    ${fits}    The page scrolls sideways.
    Skip If Logstat Has No Usage    days of supply to chart
    ${bar}=    Wait For Role Element    button    /days of supply \\(/    within=${chart}
    ${label}=    Get Element Attribute    ${bar}    aria-label
    ${unit}=    Evaluate    re.escape($label.split(', Class ')[0])    modules=re
    Click Element    ${bar}
    Verify Role Element Visible    dialog    /^${unit}: Class /    timeout=15
    Logstat Console Errors Should Be None
    Supply Writes Should Not Have Been Tried

Check Logstat Short Since
    [Arguments]    ${width}    ${height}    ${days}
    ${is_mock}=    Is Mock Mode
    Open Supply Page    ${LOGSTAT}    ${width}    ${height}    what=LOGSTAT
    Logstat Stock Should Show    Class V, Ammunition
    ${short}=    Run Keyword And Return Status    Node Should Be Shown    [data-slot="logstat-short-since"]    timeout=15s
    Skip Live If    not ${short}    No line of the live account's unit is short.
    Node Should Match    [data-slot="logstat-short-since"]    ^Short (since|\\d+\\+ days)
    Click Role Element    tab    By class of supply    exact=${True}
    ${strip}=    Wait For Role Element    table    Status by class, last ${days} days    exact=${True}    timeout=30
    IF    ${is_mock}
        ${row}=    Row With Header    ${strip}    /^Class V\\s*,/
    ELSE
        ${row}=    Row With Header    ${strip}    /^Class /
    END
    Wait Until Keyword Succeeds    15s    250ms    Node Count Is    td [data-state]    ${days}    ${row}
    IF    ${is_mock}
        Node Should Match    [data-slot="logstat-class-short"]    ^Short (since|\\d+\\+ days)    ${row}
    END
    ${fits}=    Execute Javascript    return document.documentElement.scrollWidth <= window.innerWidth;
    Should Be True    ${fits}    The page scrolls sideways.
    Logstat Console Errors Should Be None
    Supply Writes Should Not Have Been Tried

Check Logstat Legacy List Address
    Open Supply Page    protected/units/logstats/list    what=the old LOGSTAT list
    Location Should Match    /protected/logstat\\?tab=entries
    Supply Writes Should Not Have Been Tried

Check Logstat Legacy Add Address
    Open Supply Page    protected/units/logstats/add    what=the old LOGSTAT add form
    Location Should Match    /protected/logstat/new
    Logstat Report Form Should Show
    Supply Writes Should Not Have Been Tried

Logstat Report Form Should Show
    [Documentation]    Report LOGSTAT's lines: mock JP-8's heading; live any line heading (skips when the form has none).
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Verify Role Element Visible    heading    /JP-8/    level=3    timeout=30
    ELSE
        ${any}=    Run Keyword And Return Status    Verify Role Element Visible    heading    level=3    within=main    timeout=30
        Skip If    not ${any}    The live Report LOGSTAT form has no line for this account's unit.
    END

Check Logstat Stock Axe
    [Documentation]    Three whole-page scans with in-app tab switching (no reload between them).
    [Arguments]    ${theme}    ${width}    ${height}
    Open Supply Page    ${LOGSTAT}    ${width}    ${height}    theme=${theme}    what=LOGSTAT
    Logstat Stock Should Show
    Axe Clean Page
    FOR    ${tab}    ${table}    IN
    ...    Days of supply    Days of supply
    ...    By class of supply    Status by class of supply
        Click Role Element    tab    ${tab}    exact=${True}
        Logstat Report Content    ${tab}    ${table}
        Axe Clean Page
    END
    Supply Writes Should Not Have Been Tried

Check Logstat Report Form Axe
    [Arguments]    ${theme}
    Open Supply Page    ${LOGSTAT}    1440    900    theme=${theme}    what=LOGSTAT
    Logstat Stock Should Show
    # In-app navigation (no reload) to Report LOGSTAT.
    Click Role Element    link    Report LOGSTAT    exact=${True}
    Logstat Report Form Should Show
    Axe Clean Page
    Supply Writes Should Not Have Been Tried

Check Logstat Phone Stock Cards
    Open Supply Page    ${LOGSTAT}    375    812    what=LOGSTAT
    Logstat Stock Should Show
    Role Count Should Reach    table    ${NONE}    0    within=main
    ${fits}=    Execute Javascript    return document.documentElement.scrollWidth <= window.innerWidth;
    Should Be True    ${fits}    The page scrolls sideways.
    Axe Clean Page
    Supply Writes Should Not Have Been Tried

Check Logstat Phone Report Form
    Open Supply Page    ${LOGSTAT}/new    375    812    what=Report LOGSTAT
    Logstat Report Form Should Show
    ${fits}=    Execute Javascript    return document.documentElement.scrollWidth <= window.innerWidth;
    Should Be True    ${fits}    The page scrolls sideways.
    Axe Clean Page
    Supply Writes Should Not Have Been Tried

Check Logstat Unit Found By Typing On The Page
    Open Supply Page    ${LOGSTAT}    1440    900    what=LOGSTAT
    ${picked}=    Pick Second Unit By Typing
    Should Not Be Equal    ${picked}[name]    ${picked}[was]
    Location Should Match    [?&]unit=\\d+
    Supply Writes Should Not Have Been Tried

Check Logstat Unit Found By Typing On The Form
    Open Supply Page    ${LOGSTAT}/new    1440    900    what=Report LOGSTAT
    Pick Second Unit By Typing
    Supply Writes Should Not Have Been Tried

# ---- logstat-catalog-details ----
Open First Logstat Line
    [Documentation]    openFirstLine: Report LOGSTAT's first line with its "On order and item details" open.
    ${line}=    Node Element    [data-slot="logstat-line"]    timeout=30s
    Click Node Text    ${line}    On order and item details
    RETURN    ${line}

Check Logstat Catalog Details Read Only
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Supply Page    ${LOGSTAT}/new    ${width}    ${height}    what=Report LOGSTAT
    ${line}=    Open First Logstat Line
    ${details}=    Wait For Role Element    region    Item details from the catalog    exact=${True}    within=${line}
    Element Text Should Contain Now    ${details}    Class of supply
    Role Count Should Reach    textbox    ${NONE}    0    within=${details}
    Role Count Should Reach    button    /catalog details/    0    within=${line}
    IF    ${is_mock}
        Element Text Should Contain Now    ${details}    Wrong details? Ask your System Support to fix the catalog.
        Role Count Should Reach    link    /Edit in the catalog/    0    within=${details}
    END
    Supply Writes Should Not Have Been Tried

Check Logstat Edit In The Catalog
    [Arguments]    ${width}    ${height}
    Open Supply Page    ${LOGSTAT}/new    ${width}    ${height}    extra_roles=${SUPPLY_SSP_EXTRA}
    ${line}=    Open First Logstat Line
    ${heading}=    Wait For Role Element    heading    level=3    within=${line}
    ${name}=    Element Text    ${heading}
    ${link}=    Wait For Role Element    link    /Edit in the catalog/    within=${line}
    Element Text Should Not Contain Now    ${line}    Ask your System Support
    Click Element    ${link}
    Verify Role Element Visible    heading    Commodity catalog    exact=${True}    level=1    timeout=20
    ${find}=    Labelled Control    main    Find a commodity
    Field Value Should Be    ${find}    ${name}

Check Logstat Count A Different Item
    [Arguments]    ${width}    ${height}
    Open Supply Page    ${LOGSTAT}/new    ${width}    ${height}    what=Report LOGSTAT
    ${line}=    Open First Logstat Line
    Click Role Element    button    Count a different item    exact=${True}    within=${line}
    Fill Role Element    combobox    Count a different item instead    Sandbags, burlap    exact=${True}    within=${line}
    ${option}=    Wait For Role Element    option    /Add “Sandbags, burlap” as a new item/    timeout=20
    Click Element    ${option}
    ${added}=    Item With Text    main    [data-slot="logstat-line"]    Sandbags, burlap
    Verify Role Element Visible    group    New item details    exact=${True}    within=${added}
    Element Text Should Contain Now    ${added}    not in the catalog yet
    ${uoi}=    Wait For Role Element    combobox    /^Unit of issue( \\*.*)?$/    within=${added}
    Field Value Should Be    ${uoi}    ${EMPTY}
    Page Overflow Should Be At Most    0
    Supply Writes Should Not Have Been Tried

# ---- logstat-resupply ----
Check Logstat Red Line Becomes LSR
    ${is_mock}=    Is Mock Mode
    Open Supply Page    ${LOGSTAT}    1440    900    what=LOGSTAT
    IF    ${is_mock}
        Click Role Element    checkbox    Request resupply of ${LOGSTAT_MRE} for 1st Distribution Support Battalion    exact=${True}
        ...    timeout=30
    ELSE
        ${red}=    Role Shown Within    checkbox    /^Request resupply of /    timeout=30
        Skip If    not ${red}    No live LOGSTAT line of this account may be ticked for resupply.
        Click Role Element    checkbox    /^Request resupply of /
    END
    ${bar}=    Set Variable    [data-slot="logstat-resupply-bar"]
    Node Should Contain    ${bar}    1 item ticked
    Axe Clean In    ${bar}
    Click Role Element    link    Request resupply    exact=${True}    within=${bar}
    IF    ${is_mock}
        Location Should Match    /protected/requests/new\\?.*resupply=(%22)?110401
    ELSE
        Location Should Match    /protected/requests/new\\?.*resupply=
    END
    ${panel}=    Set Variable    [data-testid="resupply-panel"]
    IF    ${is_mock}
        Node Should Contain    ${panel}    ${LOGSTAT_MRE}: ask for 160    timeout=30s
        Node Should Contain    ${panel}    Target: 10 days of supply x 40 CS a day (upper daily use) = 400 CS.
        Node Should Contain    ${panel}    1st Marine Logistics Group
        Node Should Contain    ${panel}    Camp Wilson ASP
    ELSE
        Node Should Match    ${panel}    : ask for [0-9,]+    timeout=30s
    END
    Axe Clean In    ${panel}
    IF    not ${is_mock}
        # Live stops here: Save draft would save the LSR and link it to the line.
        Supply Writes Should Not Have Been Tried
        RETURN
    END
    # The one thing LOGSTAT can't know: the requester's phone (J16 step 2).
    Fill Role Element    textbox    /Phone/    760-555-0100
    FOR    ${i}    IN RANGE    6
        ${heading}=    Node Text    ${WIZARD_HEADING}
        IF    $heading == 'Check and save'    BREAK
        Click Role Element    button    Next    exact=${True}
    END
    Wizard Heading Should Be    Check and save
    Click Role Element    button    Save draft    exact=${True}
    Verify Role Element Visible    button    /^View L\\d{6}-\\d{4}$/    timeout=30
    Location Should Match    /protected/requests/\\d+/edit
    # Back on the stock (same page session, so the mock store keeps the link): the line names its request.
    Go Back Until Location Matches    /protected/logstat
    ${chip}=    Item With Text    main    [data-slot="logstat-resupply-chip"]    /L\\d{6}-\\d{4}/    30s
    Node Should Be Shown    [data-slot="status-pill"]    ${chip}

Check Logstat Phone Drawer Opens LSR
    ${is_mock}=    Is Mock Mode
    Open Supply Page    ${LOGSTAT}    390    844    what=LOGSTAT
    IF    ${is_mock}
        Click Role Element    button    /^${LOGSTAT_MRE}/    timeout=30
        ${drawer}=    Node Element    [data-slot="logstat-item-resupply"]    timeout=20s
    ELSE
        Logstat Stock Should Show
        ${drawer}=    Open First Logstat Item With Resupply
    END
    Node Should Be Shown    ${drawer}
    Click Role Element    link    Request resupply    exact=${True}    within=${drawer}
    IF    ${is_mock}
        Node Should Contain    [data-testid="resupply-panel"]    ${LOGSTAT_MRE}: ask for 160    timeout=30s
    ELSE
        Node Should Match    [data-testid="resupply-panel"]    : ask for [0-9,]+    timeout=30s
    END
    Page Overflow Should Be At Most    1
    Supply Writes Should Not Have Been Tried

Open First Logstat Item With Resupply
    [Documentation]    Live: opens the stock's items one by one (up to 10) and returns the first drawer that offers Request
    ...                resupply; skips when none does.
    ${n}=    Get Element Count    css:${LOGSTAT_ITEM_BUTTON}
    ${n}=    Evaluate    min(${n}, 10)
    FOR    ${i}    IN RANGE    ${n}
        ${buttons}=    Get WebElements    css:${LOGSTAT_ITEM_BUTTON}
        Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${buttons}[${i}]
        Click Element    ${buttons}[${i}]
        ${has}=    Run Keyword And Return Status    Verify Role Element Visible    link    Request resupply    exact=${True}
        ...    within=[data-slot="logstat-item-resupply"]    timeout=5
        IF    ${has}
            ${drawer}=    Node Element    [data-slot="logstat-item-resupply"]
            RETURN    ${drawer}
        END
        Press Escape
        Sleep    0.3s
    END
    Skip    No live LOGSTAT item of this account offers Request resupply.

# ---- logstat-runout ----
Check Logstat Runs Out First
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    # The S-4's account (a unit supervisor), as in apps.spec: Supply is one of its apps.
    Open Supply Page    protected/apps    ${width}    ${height}    roles=["GENERALUSER","UNITSUPERVISOR"]    what=Apps    logstat_data=${True}
    ${tile}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    30s    500ms    Item With Text Now    main
    ...    [data-slot=app-tile]    Supply
    Skip Live If    not ${tile}    The live account's Apps page has no Supply app.
    ${clicks}=    Set Variable    ${0}
    # Click 1: the Supply app. Click 2: Open LOGSTAT on Supply's Home.
    ${supply}=    Item With Text    main    [data-slot=app-tile]    Supply
    Click Role Element    link    within=${supply}
    ${clicks}=    Evaluate    ${clicks} + 1
    Click Role Element    link    Open LOGSTAT    exact=${True}    within=[data-slot=supply-glance]    timeout=30
    ${clicks}=    Evaluate    ${clicks} + 1
    Location Should Match    /protected/logstat
    ${strip}=    Wait For Role Element    region    Runs out first    exact=${True}    timeout=30
    # Supply's Home opens LOGSTAT on its own unit only; the panel says so and offers the units below (click 3).
    IF    ${is_mock}
        Node Should Contain    [data-slot=logstat-runs-out-scope]    1st DSB only    ${strip}
    END
    Click Role Element    button    Include sub-units    exact=${True}    within=${strip}
    ${clicks}=    Evaluate    ${clicks} + 1
    # The panel is drawn anew for the wider scope: found again.
    Wait Until Keyword Succeeds    15s    500ms    Node Contains    [data-slot=logstat-runs-out-scope]    and every unit below it
    ${strip}=    Wait For Role Element    region    Runs out first    exact=${True}    timeout=30
    IF    ${is_mock}
        ${item}=    Wait For Role Element    listitem    /^Water: /    within=${strip}    timeout=20
        # The answer, with no further click: the unit, about when, and how far off.
        Wait Until Keyword Succeeds    15s    250ms    Accessible Name Should Match    ${item}
        ...    ^Water: 1st DSB, About \\d+ \\w{3} \\(in \\d+ days?\\)$
        Node Text Should Be    [data-slot=logstat-runs-out-first-unit]    1st DSB    ${item}
        ${what}=    Set Variable    Water
    ELSE
        ${any}=    Role Shown Within    listitem    within=${strip}    timeout=20
        Skip If    not ${any}    The live Runs out first panel lists nothing for this account's unit.
        ${item}=    Wait For Role Element    listitem    within=${strip}
        ${label}=    Accessible Name    ${item}
        ${what}=    Evaluate    $label.split(':')[0]
    END
    Should Be In View    ${item}    The first item of Runs out first
    Should Be True    ${clicks} <= 3
    Axe Clean In    [data-slot="logstat-runs-out-first"]
    # How? (a third click, only to check the reasoning).
    IF    not ${is_mock}    Skip If Logstat Has No Usage    run-out estimate to explain
    Click Role Element    button    How? ${what}    exact=${True}    within=${item}
    ${how}=    Set Variable    [data-slot="logstat-runout-how-content"]
    IF    ${is_mock}
        Node Should Match    ${how}    Used about 30 .* a day over the last 5 reports
        Node Should Contain    ${how}    is not counted as use
    END
    Node Should Contain    ${how}    As of the report of
    Axe Clean In    ${how}
    Press Escape
    Node Count Should Be    ${how}    0
    Supply Writes Should Not Have Been Tried

Accessible Name
    [Documentation]    The element's accessible name as the role helpers read it (aria-label, aria-labelledby, else text).
    [Arguments]    ${element}
    ${name}=    Execute Javascript
    ...    const el = arguments[0]; const by = el.getAttribute('aria-labelledby');
    ...    if (by) return by.split(/\\s+/).map((id) => (document.getElementById(id) || {}).textContent || '').join(' ').replace(/\\s+/g, ' ').trim();
    ...    return (el.getAttribute('aria-label') || el.textContent || '').replace(/\\s+/g, ' ').trim();
    ...    ARGUMENTS    ${element}
    RETURN    ${name}

Accessible Name Should Match
    [Arguments]    ${element}    ${pattern}
    ${name}=    Accessible Name    ${element}
    Should Match Regexp    ${name}    ${pattern}

Check Logstat Runs Out Column
    ${is_mock}=    Is Mock Mode
    Open Supply Page    ${LOGSTAT}    1440    900    what=LOGSTAT
    ${has}=    Role Shown Within    table    /Class III/    timeout=30
    Skip Live If    not ${has}    The live LOGSTAT has no Class III table for this account's unit.
    ${fuel}=    Wait For Role Element    table    /Class III/
    IF    ${is_mock}
        ${jp8}=    Row With Text    ${fuel}    JP-8
    ELSE
        Skip If Logstat Has No Usage    run-out estimate
        ${jp8}=    Wait Until Keyword Succeeds    20s    500ms    Item With Text Now    ${fuel}    tbody tr
        ...    /About \\d+ \\w{3}/
    END
    Node Should Match    [data-slot=logstat-runout]    About \\d+ \\w{3}    ${jp8}
    Verify Role Element Visible    button    How?    exact=${True}    within=${jp8}
    ${strip}=    Wait For Role Element    region    Runs out first    exact=${True}
    IF    ${is_mock}
        Click Role Element    button    Show fuel at 1st DSB    exact=${True}    within=${strip}
        ${drawer}=    Wait For Role Element    dialog    /JP-8/    timeout=20
        ${runs}=    Wait For Role Element    region    Runs out    exact=${True}    within=${drawer}
        Element Text Should Contain Now    ${runs}    Used about 1,000
    ELSE
        ${show}=    Role Shown Within    button    /^Show /    within=${strip}    timeout=15
        Skip If    not ${show}    The live Runs out first panel offers no item to show.
        Click Role Element    button    /^Show /    within=${strip}
        ${drawer}=    Wait For Role Element    dialog    timeout=20
        ${runs}=    Wait For Role Element    region    Runs out    exact=${True}    within=${drawer}
        Element Text Should Match Now    ${runs}    \\S
    END
    Supply Writes Should Not Have Been Tried

# ---- logstat-wp102 ----
Check Logstat Set Target And Edit Count
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int(${width}) < 768
    # The mock's newest counts are at 0600Z the day before "now": pinned to the afternoon they are 34 h old.
    Open Supply Page    ${LOGSTAT}    ${width}    ${height}    what=LOGSTAT    clock=2026-11-09T16:00:00Z
    ...    seeds=${LOGSTAT_DIESEL_NO_TARGET}
    Logstat Stock Should Show    Class III, Fuel and oil
    ${main}=    Set Variable    ${LOGSTAT_MAIN}
    IF    ${is_mock}
        # #801: the stale counts.
        Node Should Contain    [data-slot="logstat-stale"]    Over a day old (34 h ago): the numbers may be stale    ${main}
    END
    # #798: the Unit settings line on Stock, and Set target under No target.
    Node Should Be Shown    [data-slot="logstat-targets-link"]    ${main}
    IF    ${is_mock}
        IF    ${phone}
            Click Role Element    button    /Fuel Oil, Diesel/    within=${main}
            ${drawer}=    Wait For Role Element    dialog    /Fuel Oil, Diesel/    timeout=20
            ${set}=    Wait For Role Element    button    /^Set target for Fuel Oil, Diesel/    within=${drawer}
        ELSE
            # #798 follow-up: Set target is in the line's "⋮" menu, not a button under the pill.
            ${row}=    Row With Text    ${main}    Fuel Oil, Diesel
            ${menu}=    Wait For Role Element    button    Actions    exact=${True}    within=${row}
            Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${menu}
            Click Element    ${menu}
            ${set}=    Wait For Role Element    menuitem    Set target    exact=${True}
        END
        Click Element    ${set}
        ${dialog}=    Wait For Role Element    dialog    /^Set a target for Fuel Oil, Diesel/    timeout=20
        ${walked}=    Set Variable    ${True}
    ELSE
        ${dialog}=    Open Live Target Dialog    ${phone}
        ${walked}=    Evaluate    $dialog is not None
    END
    IF    ${walked}
        ${objective}=    Wait For Role Element    textbox    /Stockage objective/    within=${dialog}
        Field Value Should Match    ${objective}    .+
        Fill Field    ${objective}    5000
        ${minimum}=    Wait For Role Element    textbox    /Minimum days of supply/    within=${dialog}
        Fill Field    ${minimum}    5
    END
    IF    ${is_mock}
        Click Role Element    button    Save the target    exact=${True}    within=${dialog}
        Element Should Be Gone Within    ${dialog}
        Node Text Should Be Shown    ${NONE}    Target saved for Fuel Oil, Diesel
        Page Overflow Should Be At Most    0
    ELSE IF    ${walked}
        # Live: the target is never saved.
        Click Role Element    button    Cancel    exact=${True}    within=${dialog}
        Element Should Be Gone Within    ${dialog}
    END
    # #800: the item panel's counts each have an Edit count button.
    Press Escape
    IF    ${phone}    Press Escape
    Sleep    0.3s
    IF    ${is_mock}
        Click Role Element    button    /JP-8/    within=${main}
        ${drawer}=    Wait For Role Element    dialog    /JP-8/    timeout=20
    ELSE
        Click Node    ${LOGSTAT_ITEM_BUTTON}
        ${drawer}=    Wait For Role Element    dialog    timeout=20
    END
    ${edit}=    Wait For Role Element    link    /^Edit count of /    within=${drawer}    timeout=20
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${edit}
    Should Be In View    ${edit}    Edit count
    Supply Writes Should Not Have Been Tried
    Skip If    not ${walked}    The live account may not set LOGSTAT targets (no Set or Change target): the dialog was not walked.

Open Live Target Dialog
    [Documentation]    Live: a line's Set or Change target (the first row's "⋮" menu on a desktop, the first item's panel on a
    ...                phone). Returns the dialog, or None when the account may not set targets.
    [Arguments]    ${phone}
    IF    ${phone}
        Click Node    ${LOGSTAT_ITEM_BUTTON}
        ${drawer}=    Wait For Role Element    dialog    timeout=20
        ${n}=    Count Role Elements    button    /^(Set|Change) target for /    within=${drawer}
        IF    ${n} == 0    RETURN    ${NONE}
        Click Role Element    button    /^(Set|Change) target for /    within=${drawer}
    ELSE
        ${menus}=    Count Role Elements    button    Actions    exact=${True}    within=${LOGSTAT_MAIN}
        IF    ${menus} == 0    RETURN    ${NONE}
        Click Role Element    button    Actions    exact=${True}    within=${LOGSTAT_MAIN}
        ${offered}=    Run Keyword And Return Status    Verify Role Element Visible    menuitem    /^(Set|Change) target$/
        ...    timeout=5
        IF    not ${offered}
            Press Escape
            RETURN    ${NONE}
        END
        Click Role Element    menuitem    /^(Set|Change) target$/
    END
    ${dialog}=    Wait For Role Element    dialog    /^(Set a|Change the) target for /    timeout=20
    RETURN    ${dialog}

Check Logstat Window Note
    [Arguments]    ${width}    ${height}
    Open Supply Page    ${LOGSTAT}?from=2026-01-01&to=2026-01-31    ${width}    ${height}    what=LOGSTAT
    ${note}=    Set Variable    [data-slot="logstat-window-note"]
    ${shown}=    Run Keyword And Return Status    Node Should Contain    ${note}
    ...    No item has two counts between 1 Jan 2026 and 31 Jan 2026    timeout=30s
    Skip Live If    not ${shown}    The live account's unit has two counts in January 2026: no window note.
    Node Should Contain    ${note}    No item has two counts between 1 Jan 2026 and 31 Jan 2026
    ${offer}=    Role Shown Within    button    /^Show from /    within=${note}    timeout=15
    Skip Live If    not ${offer}    No window of this account's unit has two LOGSTAT counts, so the note offers none.
    Click Role Element    button    /^Show from /    within=${note}
    Node Should Be Hidden    ${note}
    Location Should Not Match Eventually    to\=2026-01-31
    Node Should Not Contain    [data-slot="logstat-asof"]    1 Jan 2026
    Supply Writes Should Not Have Been Tried

Location Should Not Match Eventually
    [Arguments]    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Location Should Not Match    ${pattern}

Check Logstat Upload Template
    [Arguments]    ${width}    ${height}
    Open Supply Page    ${LOGSTAT}/upload    ${width}    ${height}    what=Upload LOGSTAT
    Verify Role Element Visible    button    /^Download the template for /    timeout=30
    Verify Role Element Visible    link    Blank template    exact=${True}
    Supply Writes Should Not Have Been Tried

# ---- logstat-wp118 ----
Check Logstat Wp118
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Supply Page    ${LOGSTAT}    ${width}    ${height}    what=LOGSTAT    seeds=${LOGSTAT_JP8_ON_ORDER}
    Logstat Stock Should Show    Class III, Fuel and oil
    ${main}=    Set Variable    ${LOGSTAT_MAIN}
    IF    ${width} >= 1024
        # #907: the same column at the same place in every class table.
        ${lefts}=    Execute Javascript
        ...    return [...document.querySelectorAll('main#main-content [data-slot="logstat-stock"] table')].map((t) => { const th = [...t.querySelectorAll('th')].find((h) => (h.textContent || '').includes('Status')); return th ? Math.round(th.getBoundingClientRect().x) : -1; });
        ${n}=    Get Length    ${lefts}
        Skip Live If    ${n} < 2    The live LOGSTAT shows fewer than two class tables for this account's unit.
        Should Be True    ${n} > 1    Only ${n} class tables.
        ${distinct}=    Evaluate    len(set($lefts))
        Should Be Equal As Integers    ${distinct}    1    The Status columns start at ${lefts}.
        IF    ${is_mock}
            ${chip}=    Node Element    [data-slot="logstat-resupply-chip"]    ${main}
            Element Text Should Contain Now    ${chip}    L261110-0003
            Node Text Should Be    [data-slot="status-pill"]    Submitted    ${chip}
            ${row}=    Row With Text    ${main}    ${LOGSTAT_JP8}
        ELSE
            ${row}=    Wait Until Keyword Succeeds    20s    500ms    Item With Text Now    ${main}    tbody tr    /\\S/
        END
        # #798: the row menu, and right-click opens the same.
        Click Role Element    button    Actions    exact=${True}    within=${row}
        ${menu}=    Wait For Role Element    menu    timeout=10
        Verify Role Element Visible    menuitem    Show details    exact=${True}    within=${menu}
        IF    ${is_mock}    Verify Role Element Visible    menuitem    Open L261110-0003    exact=${True}    within=${menu}
        Press Escape
        Element Should Be Gone Within    ${menu}
        ${cells}=    Execute Javascript    return [...arguments[0].querySelectorAll('td, th[scope="row"], [role="cell"]')];    ARGUMENTS    ${row}
        ${cell}=    Evaluate    $cells[3] if len($cells) > 3 else $cells[-1]
        Open Context Menu    ${cell}
        ${menu}=    Wait For Role Element    menu    timeout=10
        Verify Role Element Visible    menuitem    Show details    exact=${True}    within=${menu}
        Press Escape
    ELSE IF    ${is_mock}
        ${card}=    Wait For Role Element    button    /^${LOGSTAT_JP8_RE}/    within=${main}
        Element Text Should Contain Now    ${card}    L261110-0003
        ${pill}=    Item With Text    ${card}    [data-slot="status-pill"]    Submitted
        Node Should Be Shown    ${pill}
    END
    Page Overflow Should Be At Most    0
    # #906: the item's chart steps up at the expected delivery, named in the note under it.
    IF    ${is_mock}
        Click Role Element    button    /${LOGSTAT_JP8_RE}/    within=${main}
        ${drawer}=    Wait For Role Element    dialog    /${LOGSTAT_JP8_RE}/    timeout=20
    ELSE
        Click Node    ${LOGSTAT_ITEM_BUTTON}
        ${drawer}=    Wait For Role Element    dialog    timeout=20
    END
    Skip If Logstat Has No Usage    burn-down to draw
    ${chart}=    Node Element    [data-slot="logstat-burndown"]    ${drawer}    20s
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${chart}
    IF    ${is_mock}
        Node Count Should Be    [data-slot="burndown-delivery"]    1    ${chart}
        Node Should Contain    [data-slot="burndown-key"]    On order, L261110-0003, 3,000    ${chart}
    ELSE
        Node Should Be Shown    ${chart}
    END
    Page Overflow Should Be At Most    0
    Supply Writes Should Not Have Been Tried

# ==============================================================================
# meu-resupply, meu-sustainment
# ==============================================================================
Check Plan MEU Resupply
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    # The practice plan starts 05 Nov 1200Z; the clock starts one day in, before the first UNREP, and runs on.
    Open Naval Page    protected/naval/sustainment    ${width}    ${height}    clock=2026-11-06T12:00:00Z    clock_runs=${True}
    ${entry}=    Set Variable    [data-slot="resupply-entry"]
    ${has}=    Run Keyword And Return Status    Node Should Be Shown    ${entry}    timeout=30s
    Skip Live If    not ${has}    The live MEU sustainment page offers no resupply plan (no ARG-MEU for this account).
    IF    ${is_mock}
        Node Should Contain    ${entry}    Next UNREP: USNS Practice Supply alongside USS Harpers Ferry at H+48
    END
    Click Role Element    button    Plan resupply    exact=${True}    within=${entry}
    ${dialog}=    Wait For Role Element    dialog    Plan resupply    exact=${True}    timeout=20
    IF    ${is_mock}
        ${days}=    Wait For Role Element    radio    15 (standard) days    exact=${True}    within=${dialog}
        Attribute Should Become    ${days}    aria-checked    true
    ELSE
        Wait For Role Element    radio    within=${dialog}
    END
    Click Role Element    button    More options    exact=${True}    within=${dialog}
    ${limit}=    Labelled Control    ${dialog}    Time limit
    IF    ${is_mock}
        Field Value Should Be    ${limit}    30
    ELSE
        Field Value Should Match    ${limit}    ^\\d+$
    END
    Audit    main
    IF    not ${is_mock}
        # Live stops here: Plan saves a resupply plan.
        Press Escape
        Element Should Be Gone Within    ${dialog}
        Supply Writes Should Not Have Been Tried
        RETURN
    END
    Click Role Element    button    Plan    exact=${True}    within=${dialog}
    Verify Role Element Visible    dialog    Planning… usually about 30 seconds    exact=${True}    timeout=10
    Location Should Match    /protected/naval/resupply\\?arg=1&plan=3$    timeout=30
    ${next}=    Set Variable    [data-slot="next-unrep"]
    Node Text Should Be    [data-slot="next-when"]    Sat 07 Nov 1200Z    ${next}
    Node Text Should Be    [data-slot="next-who"]    USNS Practice Supply alongside USS Harpers Ferry    ${next}
    Node Should Contain    [data-slot="next-brings"]    Brings 24,000 meals food    ${next}
    IF    int(${width}) < 768
        Node Count Should Be    [data-slot="unrep-item"]    4
        Click Role Element    button    Show all 15 days    exact=${True}
        Node Count Should Be    [data-slot="unrep-item"]    6
        Role Count Should Reach    tab    Table    0    exact=${True}
    ELSE
        Node Count Should Be    [data-slot="unrep-chip"]    6
        ${vertrep}=    Wait For Role Element    button    /^VERTREP Sat 07 Nov 1200Z/
        Focus Element By Script    ${vertrep}
        Press Keys    ${NONE}    ENTER
        Attribute Should Become    ${vertrep}    aria-pressed    true
        Node Should Contain    [data-slot="event-detail"]    VERTREP: USNS Practice Supply to USS Somerset
    END
    ${boxer}=    Wait For Role Element    list    Days of supply at USS Boxer    exact=${True}
    Node Should Contain    [data-class="III_JP5"]    0.0 days → 3.8 days    ${boxer}
    ${short}=    Wait For Role Element    list    Still short    exact=${True}
    Node Count Should Be    [data-slot="shortfall"]    4    ${short}
    Element Text Should Contain Now    ${short}    request blood resupply through the medical channel
    Element Text Should Contain Now    ${short}    USS Boxer can hold only 11.1 days of III JP-5
    Node Count Should Be    [data-slot="logreq"]    3
    Node Should Contain    [data-slot="logreq-marking"]    Drafts for the S-4; format notional.
    ${plans}=    Wait For Role Element    list    Resupply plans, newest first    exact=${True}
    Node Should Contain    li    You (mock)    ${plans}
    Audit    main
    Document Should Not Scroll Sideways
    IF    int(${width}) >= 768
        Click Role Element    tab    Table    exact=${True}
        ${table}=    Wait For Role Element    table    UNREPs and lifts ashore    exact=${True}
        Node Count Should Be    [data-slot="unrep-row"]    6    ${table}
        Click Role Element    radio    Table (the chart as text)    exact=${True}
        Node Should Contain    [data-slot="chart-text"]    JP-5: lowest 0.0 days without the plan
        Audit    main
    END

Check MEU Sustainment
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Naval Page    protected/naval/sustainment    ${width}    ${height}
    Verify Role Element Visible    heading    MEU sustainment    exact=${True}    level=1    timeout=30
    ${has}=    Run Keyword And Return Status    Node Should Contain    [data-slot="summary"]    runs out first    timeout=30s
    Skip Live If    not ${has}    The live MEU sustainment page has no sustainment picture for this account.
    ${bars}=    Wait For Role Element    list    Days of supply by class    exact=${True}
    IF    ${is_mock}
        Node Should Contain    [data-slot="summary"]    Class III JP-5 on USS Boxer runs out first: 6.8 days
        Node Text Should Be    [data-slot="first-what"]    Jet fuel (JP-5) on USS Boxer (LHD-4)
        Node Should Contain    [data-slot="first-out"]    6.8 days
        Node Should Contain    [data-slot="summary"]    below the 15-day standard
        Node Should Contain    [data-slot="standard-strip"]    every class lasts 15 days
        Role Count Should Reach    button    ${NONE}    8    within=${bars}
        ${jp5}=    Node Element    [data-code="III_JP5"]    ${bars}
        Element Text Should Contain Now    ${jp5}    7.6 days
        Element Text Should Contain Now    ${jp5}    Below standard
        Attribute Should Become    ${jp5}    aria-pressed    true
        Node Should Contain    [data-slot="drill-down"]    Where it is held (4)
        ${ranked}=    Wait For Role Element    list    Who runs out first    exact=${True}
        Node Should Contain    li    USS Boxer (LHD-4)    ${ranked}
        Node Count Should Be    [data-slot="clf-card"]    2
    ELSE
        Node Should Be Shown    [data-slot="first-what"]
        Node Should Be Shown    [data-slot="drill-down"]
    END
    Audit    main
    Document Should Not Scroll Sideways
    # Another class: mock water, where it is held, soonest first; live the first bar not pressed.
    IF    ${is_mock}
        ${code}=    Set Variable    I_WATER
    ELSE
        ${code}=    Execute Javascript
        ...    const b = [...arguments[0].querySelectorAll('[data-code]')].find((e) => e.getAttribute('aria-pressed') !== 'true'); return b ? b.getAttribute('data-code') : null;
        ...    ARGUMENTS    ${bars}
        Skip If    $code is None    The live sustainment picture has one class only.
    END
    Click Node    [data-code="${code}"]    ${bars}
    ${drill}=    Set Variable    [data-slot="drill-down"]
    Node Attribute Should Be    ${drill}    data-code    ${code}
    IF    ${is_mock}
        Node Should Contain    [data-slot="place"]    7.0 days    ${drill}
        Node Should Contain    [data-slot="place"]    From counts (recorded use)    ${drill}
    END
    Audit    main
    # The first row of "who runs out first" opens that ship's card on the ARG-MEU picture.
    ${ranked}=    Wait For Role Element    list    Who runs out first    exact=${True}
    IF    ${is_mock}
        Click Role Element    link    USS Boxer (LHD-4)    exact=${True}    within=${ranked}
        Location Should Match    /protected/naval#ship-1$
        Verify Role Element Visible    heading    USS Boxer (LHD-4)    exact=${True}    timeout=20
    ELSE
        ${link}=    Wait For Role Element    link    within=${ranked}
        ${ship}=    Element Text    ${link}
        Click Element    ${link}
        Location Should Match    /protected/naval#ship-\\d+$
        Verify Role Element Visible    heading    ${ship}    exact=${True}    timeout=20
    END
    Node Should Contain    [data-slot="sustainment-link"]    runs out first
    Supply Writes Should Not Have Been Tried

Check MEU Planning Factors
    ${is_mock}=    Is Mock Mode
    Open Naval Page    protected/naval/reference    1440    900
    ${table}=    Wait For Role Element    table    MEU sustainment planning factors    exact=${True}    timeout=30
    IF    ${is_mock}
        ${jp5}=    Node Element    tr[data-code="III_JP5"]    ${table}
        Element Text Should Contain Now    ${jp5}    20,000 gal a day
        Element Text Should Contain Now    ${jp5}    [CHECK]
        Click Role Element    button    Change Class III JP-5 (aviation)    exact=${True}
        ${dialog}=    Wait For Role Element    dialog    timeout=20
        ${use}=    Labelled Control    ${dialog}    Planning use a day for the whole MEU (gal)
        Fill Field    ${use}    25000
        Click Role Element    button    Save    exact=${True}    within=${dialog}
        Element Should Be Gone Within    ${dialog}
        Element Text Should Contain Now    ${jp5}    25,000 gal a day
    ELSE
        Node Should Be Shown    tr[data-code]    ${table}
        ${offered}=    Count Role Elements    button    /^Change /    within=main
        IF    ${offered} == 0
            Supply Writes Should Not Have Been Tried
            Skip    The live account may not change the MEU planning factors (no Change button).
        END
        Click Role Element    button    /^Change /    within=main
        ${dialog}=    Wait For Role Element    dialog    timeout=20
        ${field}=    Wait For Role Element    textbox    within=${dialog}
        Fill Field    ${field}    25000
        # Live: never saved.
        Close Dialog With Cancel Or Escape    ${dialog}
        Supply Writes Should Not Have Been Tried
    END

# ==============================================================================
# miles-live-search
# ==============================================================================
Check Watch Log Search As You Type
    ${is_mock}=    Is Mock Mode
    Open Supply Page    protected/watchlog/search    1440    900    what=the watch log search
    Verify Role Element Visible    heading    Search the watch log    exact=${True}    level=1    timeout=30
    ${form}=    Wait For Role Element    form    Search the watch log    exact=${True}
    Role Count Should Reach    button    Search    0    within=${form}    exact=${True}
    ${keyword}=    Wait For Role Element    textbox    /Keyword/    within=${form}
    Click Element    ${keyword}
    Press Keys    ${keyword}    PM service
    Location Should Match    [?&]q=PM(\\+|%20)service
    IF    ${is_mock}
        ${results}=    Wait For Role Element    list    Matching entries    exact=${True}    timeout=20
        Verify Role Element Visible    article    PM service scheduled    exact=${True}    within=${results}
    END
    # #1326: who logged it, by user name.
    Fill Field    ${keyword}    santos.m
    Location Should Match    [?&]q=santos\\.m
    IF    ${is_mock}
        ${results}=    Wait For Role Element    list    Matching entries    exact=${True}
        Wait Until Keyword Succeeds    15s    250ms    First Article Contains    ${results}    Cpl Santos
        Role Count Should Reach    article    PM service scheduled    0    within=${results}    exact=${True}
    END
    # Clearing the box widens the search again, also without a button.
    Fill Field    ${keyword}    ${EMPTY}
    Location Should Not Match Eventually    [?&]q=
    Supply Writes Should Not Have Been Tried

First Article Contains
    [Arguments]    ${scope}    ${text}
    ${first}=    Wait For Role Element    article    within=${scope}    timeout=2
    Element Text Contains    ${first}    ${text}

Check Display Settings Miles Default
    ${is_mock}=    Is Mock Mode
    Open Supply Page    protected/settings/display    1440    900    what=Display settings
    Verify Role Element Visible    heading    Display settings    exact=${True}    level=1    timeout=30
    ${distances}=    Wait For Role Element    combobox    Distances    exact=${True}
    ${speeds}=    Wait For Role Element    combobox    Speeds    exact=${True}
    IF    ${is_mock}
        ${d}=    Get Selected List Label    ${distances}
        Should Be Equal    ${d}    Default (miles)
        ${s}=    Get Selected List Label    ${speeds}
        Should Be Equal    ${s}    Default (mph)
        Node Text Should Be Shown    main    Example: 46 mi    exact=${True}
        Node Text Should Be Shown    main    Example: 31 mph    exact=${True}
    ELSE
        ${d}=    Get List Items    ${distances}
        List Should Contain Value    ${d}    Default (miles)
        ${s}=    Get List Items    ${speeds}
        List Should Contain Value    ${s}    Default (mph)
        Node Text Should Be Shown    main    /^Example: [0-9.,]+ (mi|km|nmi)$/
        Node Text Should Be Shown    main    /^Example: [0-9.,]+ (mph|km\\/h|kn|kt)$/
    END
    Supply Writes Should Not Have Been Tried

Check Dispatch In Odometer Miles
    # Mock trip 8009 is out.
    Open Supply Page    protected/dispatch/8009    1440    900
    ${form}=    Wait For Role Element    form    Dispatch in    exact=${True}    timeout=30
    Verify Role Element Visible    textbox    /^Odometer out \\(miles\\)/    within=${form}
    Verify Role Element Visible    textbox    /^Odometer in \\(miles\\)/    within=${form}

# ==============================================================================
# pipeline-source (mock: src/modules/feeds/testing/pipelineSourceHandlers.ts)
# ==============================================================================
Pipeline Clean
    [Documentation]    expectClean: axe on the settled page and nothing scrolling sideways.
    Run Accessibility Audit
    Document Should Not Scroll Sideways

Open Pipeline Page
    [Arguments]    ${path}    ${width}    ${height}
    ${seeds}=    Seed Script    gladm.mock.pipeline=builders
    Open Supply Page    ${path}    ${width}    ${height}    extra_roles=${SUPPLY_SSP_EXTRA}    seeds=${seeds}

Open Port List
    [Documentation]    The site port list's page, opened by its address.
    [Arguments]    ${width}    ${height}
    Open Pipeline Page    ${PIPELINE_PORTS}    ${width}    ${height}
    Verify Role Element Visible    heading    Site port list    exact=${True}    level=1    timeout=30

Check Pipeline Switched Off
    Open Supply Page    ${PIPELINE_PORTS}    1440    900    extra_roles=${SUPPLY_SSP_EXTRA}
    Verify Role Element Visible    heading    Switched off on this site    exact=${True}    timeout=30

Check Pipeline Loads And Rejected Rows
    [Arguments]    ${width}    ${height}
    # Data feeds › Pipeline › Site port list.
    Open Pipeline Page    protected/admin/feeds    ${width}    ${height}
    ${pipeline}=    Wait For Role Element    region    Pipeline    exact=${True}    timeout=30
    ${link}=    Wait For Role Element    link    Site port list    exact=${True}    within=${pipeline}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${link}
    Click Element    ${link}
    Verify Role Element Visible    heading    Site port list    exact=${True}    level=1    timeout=20
    # Loads: state, rows read/loaded/rejected, time and who.
    ${loads}=    Wait For Role Element    list    Loads, newest first    exact=${True}    timeout=20
    ${failed}=    Wait For Role Element    listitem    Load 44    exact=${True}    within=${loads}
    Node Text Should Be Shown    ${failed}    Failed    exact=${True}
    Node Text Should Be Shown    ${failed}    1,680 rows read · 1,440 loaded · 240 could not be read    exact=${True}
    ${going}=    Wait For Role Element    listitem    Load 45    exact=${True}    within=${loads}
    Element Text Should Contain Now    ${going}    Loading: 40%
    Pipeline Clean
    # A failed load's rows, with the reason in plain words, paged, and the CSV.
    Click Role Element    button    Rows not read (240)    exact=${True}    within=${failed}
    ${sheet}=    Wait For Role Element    dialog    Rows load 44 could not read    exact=${True}    timeout=20
    ${table}=    Wait For Role Element    table    within=${sheet}
    Role Count Should Reach    row    ${NONE}    101    within=${table}
    Node Text Should Be Shown    ${table}    This row has 3 values but the header row has 11 columns.
    ${csv}=    Wait For Role Element    link    Download all 240 rows (CSV)    exact=${True}    within=${sheet}
    Attribute Should Match    ${csv}    href    /feeds/pipeline/runs/44/rejects\\.csv$
    Pipeline Clean
    Click Role Element    button    Show 100 more    exact=${True}    within=${sheet}
    Role Count Should Reach    row    ${NONE}    201    within=${table}
    Press Escape
    Element Should Be Gone Within    ${sheet}

Check Pipeline Stop A Load
    [Arguments]    ${width}    ${height}
    Open Port List    ${width}    ${height}
    ${loads}=    Wait For Role Element    list    Loads, newest first    exact=${True}    timeout=20
    ${going}=    Wait For Role Element    listitem    Load 45    exact=${True}    within=${loads}
    Click Role Element    button    Stop    exact=${True}    within=${going}
    ${stop}=    Wait For Role Element    alertdialog    Stop load 45?    exact=${True}    timeout=20
    Node Text Should Be Shown    ${stop}    /stops after the part it is reading now/
    Pipeline Clean
    Click Role Element    button    Stop load    exact=${True}    within=${stop}
    Node Text Should Be Shown    ${going}    Stopped    exact=${True}    timeout=20s
    Role Count Should Reach    button    Stop    0    within=${going}    exact=${True}

Check Pipeline Files And Drop Folder
    [Arguments]    ${width}    ${height}
    Open Port List    ${width}    ${height}
    # Files: what landed (name, size, sha, when) and what waits in the drop folder.
    Click Role Element    tab    Files    exact=${True}
    ${inbox}=    Wait For Role Element    list    Waiting in the drop folder    exact=${True}    timeout=20
    Role Count Should Reach    listitem    ${NONE}    2    within=${inbox}
    ${files}=    Wait For Role Element    list    Files, newest first    exact=${True}
    Role Count Should Reach    listitem    ${NONE}    4    within=${files}
    ${file}=    Wait For Role Element    listitem    ports-2026-11-28.csv    exact=${True}    within=${files}
    Element Text Should Contain Now    ${file}    From the drop folder
    Pipeline Clean
    Click Role Element    button    Take in ports-2026-11-30.csv    exact=${True}    within=${inbox}
    Role Count Should Reach    listitem    ${NONE}    5    within=${files}

Check Pipeline Publish A Version
    [Arguments]    ${width}    ${height}
    Open Port List    ${width}    ${height}
    # Versions: what publishing would change; Publish after a confirm.
    Click Role Element    tab    Versions    exact=${True}
    ${versions}=    Wait For Role Element    list    Versions, newest first    exact=${True}    timeout=20
    ${v13}=    Wait For Role Element    listitem    Version 13    exact=${True}    within=${versions}
    Node Text Should Be Shown    ${v13}    6,412 rows: 32 more than the published version 12 (6,380).    exact=${True}
    Pipeline Clean
    Click Role Element    button    Publish version 13    exact=${True}    within=${v13}
    ${publish}=    Wait For Role Element    alertdialog    Publish version 13?    exact=${True}    timeout=20
    Node Text Should Be Shown    ${publish}    /instead of version 12/
    Pipeline Clean
    Click Role Element    button    Publish    exact=${True}    within=${publish}
    Node Text Should Be Shown    ${NONE}    Version 13 is published    timeout=20s
    Verify Role Element Visible    button    Go back to version 12    exact=${True}    within=${versions}    timeout=20

# ==============================================================================
# supply-calculators, supply-calculators-invalid, supply-calculators-tcpt-menu
# ==============================================================================
Calc Node
    [Documentation]    page.getByTestId(${id}) as CSS.
    [Arguments]    ${id}
    RETURN    [data-testid="${id}"]

Check Calculators Food Water And Packs
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Calculators At    protected/utilities    ${width}    ${height}
    ${open}=    Node Element    [data-testid="ut-home-calculators"]    timeout=30s
    Attribute Should Match    ${open}    href    /protected/utilities/calculators$
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${open}
    Click Element    ${open}
    # Food and water: the head count from the unit, the site's factor for the climate, the working.
    Fifteen Hot Days
    IF    ${is_mock}
        # 412 x 9 gal x 15 days = 55,620 gal; 412 x 3 x 15 = 18,540 meals, 1,545 cases of 12.
        Node Should Contain    [data-testid="calc-water"]    55,620 gal
        Node Should Contain    [data-testid="calc-meals"]    1,545 MRE cases
        Node Should Contain    [data-testid="calc-working"]    412 people × 9 gal a person a day × 15 days
    ELSE
        Node Should Match    [data-testid="calc-water"]    [0-9][0-9,.]* gal
        Node Should Contain    [data-testid="calc-meals"]    MRE cases
        Node Should Match    [data-testid="calc-working"]    people × .*gal a person a day × 15 days
    END
    Audit    main
    Document Should Not Scroll Sideways
    # CLC2S C284: Class VI packs for the same people, 60 days; the days are set on another tab and carry over.
    Click Role Element    tab    Ammunition    exact=${True}
    Fill Role Element    textbox    Days    60    exact=${True}
    Click Role Element    tab    Food and water    exact=${True}
    IF    ${is_mock}
        # From day 31, 412 x 30 / 300 = 42 packs, 58 lb each.
        Node Should Contain    [data-testid="calc-packs"]    42    [data-testid="calc-class6"]
        Node Should Contain    [data-testid="calc-packs-weight"]    2,436 lb    [data-testid="calc-class6"]
    ELSE
        Node Should Match    [data-testid="calc-packs"]    [0-9]    [data-testid="calc-class6"]
        Node Should Contain    [data-testid="calc-packs-weight"]    lb    [data-testid="calc-class6"]
    END
    Audit    main
    Document Should Not Scroll Sideways
    Check Calculators Clothing And Medical    ${is_mock}
    Supply Writes Should Not Have Been Tried

Check Calculators Clothing And Medical
    [Documentation]    CLC2S C283, C286 (Dec 2026): Class II clothing and Class VIII medical for the same people and 60
    ...                days at the site's practice rates (mock: 1 and 0.5 lb a person a day for 412 people: 24,720 lb,
    ...                12.36 short tons; 12,360 lb). Then the unit's own medical rate typed over the site's (0.75 lb):
    ...                people x 0.75 x 60, marked as the user's own. Local and live: the account's unit's head count,
    ...                read from the working line, and the site's own rates.
    [Arguments]    ${is_mock}
    ${per}=    Set Variable    [data-testid="calc-per-person"]
    IF    ${is_mock}
        Node Should Contain    [data-testid="calc-clothing"]    24,720 lb    ${per}
        Node Should Contain    [data-testid="calc-clothing"]    12.36 short tons    ${per}
        Node Should Contain    [data-testid="calc-medical"]    12,360 lb    ${per}
        Node Should Contain    [data-testid="calc-per-person-working"]    412 people × 0.5 lb a person a day × 60 days = 12,360 lb    ${per}
    ELSE
        Node Should Match    [data-testid="calc-clothing"]    [0-9][0-9,.]* lb    ${per}
        Node Should Match    [data-testid="calc-medical"]    [0-9][0-9,.]* lb    ${per}
        Node Should Match    [data-testid="calc-per-person-working"]    people × [0-9.]+ lb a person a day × 60 days =    ${per}
    END
    ${working}=    Node Text    ${per} [data-testid="calc-per-person-working"]
    ${people}=    Evaluate    int(re.search(r'([0-9,]+) people ×', $working).group(1).replace(',', ''))    modules=re
    ${own}=    Evaluate    '{:,} lb'.format(round($people * 0.75 * 60))
    Fill Role Element    textbox    Medical a person a day (lb)    0.75    exact=${True}    within=${per}
    Node Should Contain    [data-testid="calc-medical"]    ${own}    ${per}
    Node Should Contain    ${per}    Your own number (typed over the site's planning factor).
    Audit    main
    Document Should Not Scroll Sideways

Open Calculators Fifteen Hot Days
    [Documentation]    openCalculators: by their own address, nothing remembered, 15 hot dry days.
    [Arguments]    ${width}    ${height}
    Open Calculators At    ${CALCULATORS}    ${width}    ${height}
    Fifteen Hot Days

Check Calculators Fuel And Storage
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Calculators Fifteen Hot Days    ${width}    ${height}
    # Fuel: the vehicles x the site burn rates, assault tempo; the TAMCN with no factor named.
    Click Role Element    tab    Fuel    exact=${True}
    Click Role Element    radio    Assault    exact=${True}
    IF    ${is_mock}
        # 15 days: MTVR 24 x 10 h x 4 gal/h = 960, HMMWV 18 x 10 x 1.5 = 270: 1,230 gal a day, 18,450 gal.
        Node Should Contain    [data-testid="calc-fuel"]    18,450 gal    timeout=30s
        Node Should Contain    [data-testid="calc-no-factor"]    D9950 (6)
    ELSE
        Node Should Match    [data-testid="calc-fuel"]    [0-9][0-9,.]* gal    timeout=30s
    END
    ${before}=    Node Text    [data-testid="calc-fuel"]
    Click Role Element    button    Add equipment    exact=${True}
    ${line}=    Node Element    [data-testid="calc-equipment-line"]
    ${what}=    Wait For Role Element    combobox    What    exact=${True}    within=${line}
    IF    ${is_mock}
        Select From List By Value    ${what}    GEN-AMMPS-60
    ELSE
        ${values}=    Execute Javascript    return [...arguments[0].options].map((o) => o.value).filter((v) => v);    ARGUMENTS    ${what}
        Skip If    not $values    The live calculators offer no equipment to add.
        ${pick}=    Evaluate    'GEN-AMMPS-60' if 'GEN-AMMPS-60' in $values else $values[0]
        Select From List By Value    ${what}    ${pick}
    END
    Fill Role Element    textbox    How many    2    exact=${True}    within=${line}
    IF    ${is_mock}
        # + 2 x 24 h x 4.3 gal/h x 15 days = 3,096: 21,546, rounded up to 21,550.
        Node Should Contain    [data-testid="calc-fuel"]    21,550 gal
    ELSE
        Wait Until Keyword Succeeds    20s    250ms    Node Lacks    [data-testid="calc-fuel"]    ${before}
    END
    Audit    main
    Document Should Not Scroll Sideways
    # Storage: the unit's own SIXCONs; Gurobi can't run in mock mode, so HiGHS by choice.
    Click Role Element    button    Work out the storage    exact=${True}
    IF    ${is_mock}
        Node Should Contain    [data-testid="calc-storage-problem"]    Gurobi couldn't make this plan    timeout=30s
        Click Role Element    button    Use HiGHS instead (rougher)    exact=${True}
        Node Should Contain    [data-testid="calc-storage-answer"]    hold JP-8    timeout=30s
    ELSE
        Wait Until Keyword Succeeds    90s    500ms    Node Shown Now
        ...    [data-testid="calc-storage-answer"], [data-testid="calc-storage-problem"]
        ${refused}=    Count Role Elements    button    Use HiGHS instead (rougher)    exact=${True}
        IF    ${refused} > 0    Click Role Element    button    Use HiGHS instead (rougher)    exact=${True}
        ${answer}=    Run Keyword And Return Status    Node Should Be Shown    [data-testid="calc-storage-answer"]    timeout=90s
        Supply Writes Should Not Have Been Tried
        Skip If    not ${answer}    The live calculators made no storage plan for this account's unit.
    END
    Document Should Not Scroll Sideways
    Supply Writes Should Not Have Been Tried

Check Calculators Ammunition
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Calculators Fifteen Hot Days    ${width}    ${height}
    # 120 rifles for 15 days of assault (the tempo is set on the Fuel tab and carries over).
    Click Role Element    tab    Fuel    exact=${True}
    Click Role Element    radio    Assault    exact=${True}
    Click Role Element    tab    Ammunition    exact=${True}
    Click Role Element    button    Add a weapon    exact=${True}
    ${first}=    Node Element    [data-testid="calc-weapon-line"]
    Fill Role Element    textbox    How many    120    exact=${True}    within=${first}
    ${ammo}=    Node Element    [data-testid="calc-ammo-result"]    timeout=30s
    IF    ${is_mock}
        # 120 x 90 rounds a day x 15 days = 162,000 rounds of A059: 97 boxes of 1,680.
        Node Should Contain    [data-testid="calc-ammo-rounds"]    162,000    ${ammo}    30s
        Node Should Contain    [data-testid="calc-ammo-containers"]    97    ${ammo}
    ELSE
        Node Should Match    [data-testid="calc-ammo-rounds"]    [1-9]    ${ammo}    30s
        Node Should Match    [data-testid="calc-ammo-containers"]    [0-9]    ${ammo}
    END
    Audit    main
    Document Should Not Scroll Sideways
    # CLC2S C291: rounds per weapon system as a chart; a second weapon adds its own bar.
    Click Role Element    button    Add a weapon    exact=${True}
    Node Count Should Be    [data-testid="calc-weapon-line"]    2
    ${lines}=    Get WebElements    css:[data-testid="calc-weapon-line"]
    ${second}=    Set Variable    ${lines}[1]
    ${pick}=    Wait For Role Element    combobox    Weapon    exact=${True}    within=${second}
    ${values}=    Execute Javascript    return [...arguments[0].options].map((o) => o.value);    ARGUMENTS    ${pick}
    ${value}=    Evaluate    ($values[1:2] or $values[:1] or [''])[0]
    Select From List By Value    ${pick}    ${value}
    Fill Role Element    textbox    How many    12    exact=${True}    within=${second}
    Node Count Should Be    [data-testid="calc-weapon-rounds"]    2    [data-testid="calc-rounds-per-weapon"]    30s
    IF    ${is_mock}
        Node Should Contain    [data-testid="calc-weapon-rounds"]    162,000 rounds    [data-testid="calc-rounds-per-weapon"]
    ELSE
        Node Should Match    [data-testid="calc-weapon-rounds"]    [0-9,]+ rounds    [data-testid="calc-rounds-per-weapon"]
    END
    Audit    main
    Document Should Not Scroll Sideways
    Supply Writes Should Not Have Been Tried

Check Negative Water Rate
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Calculators At    ${CALCULATORS}    ${width}    ${height}
    ${people}=    Wait For Role Element    textbox    People    exact=${True}    timeout=30
    IF    ${is_mock}
        Field Value Should Be    ${people}    412    20s
    ELSE
        ${filled}=    Run Keyword And Return Status    Field Value Should Match    ${people}    ^[1-9][0-9,]*$    20s
        Skip If    not ${filled}    The live calculators fill in no head count for this account's unit.
    END
    Fill Role Element    textbox    Days    15    exact=${True}
    Node Should Contain    [data-testid="calc-water"]    gal    timeout=30s
    ${water}=    Wait For Role Element    textbox    Water a person a day (gal)    exact=${True}
    Fill Field    ${water}    -1
    Attribute Should Become    ${water}    aria-invalid    true
    Node Text Should Be Shown    main    Enter a number of 0 or more (decimals are fine, like 2.5).    exact=${True}
    Node Should Not Contain    [data-testid="calc-water"]    gal
    Fill Field    ${water}    2.5
    Wait Until Keyword Succeeds    10s    250ms    Attribute Is Not True    ${water}    aria-invalid
    IF    ${is_mock}
        # 412 x 2.5 gal x 15 days = 15,450 gal.
        Node Should Contain    [data-testid="calc-water"]    15,450 gal
    ELSE
        Node Should Match    [data-testid="calc-water"]    [0-9][0-9,.]* gal
    END
    Supply Writes Should Not Have Been Tried

Attribute Is Not True
    [Arguments]    ${element}    ${attribute}
    ${value}=    Get Element Attribute    ${element}    ${attribute}
    Should Not Be Equal    ${value}    true

Check Calculators Found In Search
    [Arguments]    ${width}    ${height}
    Open Supply Page    ${LANDING_PATH}    ${width}    ${height}    touch=${False}    roles=["GENERALUSER"]
    Click Role Element    button    Search and create    exact=${True}    within=header, [role="banner"]
    ${palette}=    Wait For Role Element    dialog    Search    exact=${True}
    Fill Role Element    combobox    ${NONE}    supply calculators    within=${palette}
    Click Role Element    option    /^Supply calculators/    within=${palette}    timeout=20
    Location Should Match    /protected/utilities/calculators$
    Verify Role Element Visible    heading    Supply calculators    exact=${True}    level=1    timeout=20
    Supply Writes Should Not Have Been Tried

Check Calculators On Transport Rail
    ${is_mock}=    Is Mock Mode
    Open Supply Page    ${LANDING_PATH}    1440    900    roles=["GENERALUSER"]
    ${rail}=    Set Variable    nav[aria-label="Main"] [data-slot="rail"]
    Verify Role Element Visible    button    Transport    exact=${True}    within=${rail}    timeout=20
    IF    ${is_mock}
        ${supply}=    Count Role Elements    button    Supply    exact=${True}    within=${rail}
        Should Be Equal As Integers    ${supply}    0    A General user's rail shows a Supply button.
    END
    Open Desktop Rail Flyout    Transport
    Expand All Flyout Groups
    Click Role Element    link    Supply calculators    within=[data-slot="nav-flyout"]
    Verify Role Element Visible    heading    Supply calculators    exact=${True}    level=1    timeout=20
    Supply Writes Should Not Have Been Tried
