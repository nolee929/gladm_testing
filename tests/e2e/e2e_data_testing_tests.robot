*** Settings ***
Documentation     WP-14 Data, feeds and testing tools (E2E Test Port Tracker, tag wp-14). Ported from gladm/ui/e2e:
...               - connect-database, csp-strict, data-browser, data-home, data-sources, demo-apps, feeds, feeds-catalogue,
...                 feeds-drop-folder, feeds-kept-files, feeds-sftp, feeds-stream, import-marking-guard, test-as-admin,
...                 test-as-effective-roles, test-data, testing, testing-lead, testing-pictures
...               One test per Playwright test per size and theme: the spec's sizes and themes when it sets them, else 1440,
...               and 390 too when the test has a phone branch (a test that only skips on a phone runs at 1440). The steps
...               the tests share are in resources/e2e_data_testing_steps.resource.
...               Journeys: J94 in tests/journeys (j37_j90_j91_j93_j94_support_guides_tests.robot) only opens Test
...               sessions, My testing and the Lead dashboard and starts and stops Test as Dispatcher with the "Not
...               available while you are using Test as" words; J37-01 only sees Moving convoys on Test data. The Test as
...               banner, Switch and Stop, the Brief for switch and the practice-unit API reads are WP's
...               e2e_auth_session_tests.robot (test-as.spec.ts). These tests check what the specs check (practice units
...               added and archived, sessions ended, the Test as words with no Request access and Stop Test as on the
...               denied page, the route guards that follow the server's roles) and do not repeat those steps.
...               Targets. Mock: the specs as written (their fixtures, roles and seeds). Local (https://localhost:8443,
...               writes allowed): demo.all (System Support, Tester, Test lead) unless a test needs another kind of user
...               (demo.dispatcher, demo.systemsupportpersonnel, demo.unitsupervisor; Test as always as demo.tester, never
...               demo.all, and Test as is stopped in the teardown); the data feeds, drafts, practice units and test rounds a
...               test makes are named E2E WP-14 / e2e-wp14-* and removed (feeds retired and deleted, practice units
...               archived, rounds closed) in its teardown; nothing the site had is changed or removed, and no connection to
...               another server is ever tested (the database, SFTP and stream tests stop before Test connection). Fixture
...               values (Camp Pendleton places, Unit phone list, CLB-7 motor pool, 1,029 records, PRAC-0001, Stone, Reyes,
...               ...) are checked in mock mode only; local and live check the same parts of the page with the site's own
...               data.
...               Live mode is read-only: pages, wizards, sheets and dialogs are opened, walked and left with Cancel or
...               Escape before their write. Nothing is uploaded (a file chosen in Add data makes a draft feed), imported,
...               connected, tested, published, undone, loaded or removed (test scenarios), started (convoys, rounds),
...               answered (My testing), added or archived (practice units), ended (sessions) or exported, and no file is
...               downloaded (every download records the export first). Every live test blocks these pages' writes as a
...               backstop (${DT_WRITES}, non-GET only) and ends by checking that none was tried (Data Writes Should Not
...               Have Been Tried). Test as runs on live only at a practice unit and is always stopped. A test skips on
...               live when the account lacks the role (System Support, Tester, Test lead), when it has the role a refusal
...               test needs it to lack, or when the site has the feature switched off (federal catalogue, pipeline, drop
...               folder, demo apps).
...               Mock-only tests (tag mock_only) are listed with their reasons in ${*_REASON} below.
...               Not ported: the journey pictures (JOURNEY_SHOT, J27_DB_SHOTS, DATA_HOME_SHOTS, DEMOAPPS_SHOTS, the
...               shoot() calls), which are screenshot steps only.
Library           OperatingSystem
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_data_testing_steps.resource
Test Teardown     Clean Up Local Data Of This Test
Test Tags         e2e    e2e_data_testing    wp-14

*** Variables ***
${FEEDS}                    protected/admin/feeds
@{PHONES_CSV}               Name,Rank,Unit,Phone,Email    Ana Diaz,SSgt,1st MLG,760-555-0142,ana.diaz@usmc.mil
...                         Ben Ruiz,Sgt,1st MLG,,ben.ruiz@usmc.mil    Cy Lee,Cpl,CLB-5,760-555-0199,cy.lee@usmc.mil
${PHONE_ONLY}               phones are read-only: "Open GLADM on a computer"
${MARKING_NOTICE}           Made-up or public data only on this site. Real unit data goes on MCEN.
${CATALOGUE_LOADED_SEED}    localStorage.setItem('gladm.mock.catalogue', 'loaded');
${PIPELINE_SEED}            localStorage.setItem('gladm.mock.pipeline', 'builders');
${PIPELINE_FILES_SEED}      localStorage.setItem('gladm.mock.pipeline', 'builders'); localStorage.setItem('gladm.mock.pipeline.feedfiles', '1');
${DEMO_VIEWER}              ["GENERALUSER", "DEMOVIEWER"]
${S4_ROLES}                 ["GENERALUSER", "UNITSUPERVISOR"]
${DEMO_APPS_LIST}           [{"id": "flightsched", "title": "VX-20 flight schedule (demo)", "blurb": "x; opens in a new tab", "path": ""}, {"id": "dtflighttest", "title": "DT flight test scheduling (mockup)", "blurb": "x", "path": "dt-flight-test/"}, {"id": "readyroom", "title": "Flight Forge Ready Room (demo)", "blurb": "x", "path": "ready-room/"}, {"id": "hello", "title": "Hello (demo)", "blurb": "A demo site; opens in a new tab", "path": "hello/", "roles": ["DEMOVIEWER", "SystemSupportPersonnel"], "icon": "flask"}]
${TESTER_ONLY}              ["GENERALUSER", "TESTER"]
# A guide manifest with J71 on the Future ops scenarios (the mock build publishes none).
${J71_MANIFEST}             {"schema": "gladm.testing.manifest/1", "manifestSha256": "e2e", "guides": [{"key": "J71-future-ops", "short": "J71", "title": "Future ops: start a plan from your operation and walk the planning steps", "docPath": "journeys/J71-future-ops/index.html", "scenarios": [{"key": "logc2-clb"}, {"key": "fops-inputs-test"}, {"key": "fops-1dsb-test"}]}]}
${PNG_1PX}                  iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==
# Local: the real unit J59 adds as a practice unit and archives again (no tester works there meanwhile).
${LOCAL_PRACTICE_REAL_UNIT}    1st Marine Logistics Group
# The mock-only reasons.
${DRAFT_REASON}             The mock's draft source (its CONTACT_NBR column is only a guess); local makes its own draft, whose columns match.
${CATALOGUE_REASON}         The federal catalogue (PUB LOG) is switched off on the local stack; mock: gladm.mock.catalogue.
${EXPORT_LIMIT_REASON}      The mock's export limit (gladm.mock.dataBrowserExportLimit = 2); a real site's is 50,000 rows.
${DEMO_ORIGIN_REASON}       The demo apps need the site's demo origin and its list of demo apps (gladm.mock.flightsched, gladm.mock.demoApps); the local stack has none.
${SERVER_ROLES_REASON}      The mock's GET /me/access answers other roles than the session token carries (gladm.mock.serverRoles); a real server's token and roles agree.
${CUI_SITE_REASON}          A site that holds CUI (MCEN): the mock's gladm.mock.importMaxMarking; the local stack holds UNCLASSIFIED only.
${TESTING_ROUND_REASON}     The mock's test round (src/mocks/handlers/testing.ts): the MVCR1 pack's guides given to the mock user, its four-step J01 with Dispatcher at CLB-5, and its requirements.
${LEAD_ROUND_REASON}        The mock's Round 1 with three testers' answers, screenshots and a Round 0 to compare (gladm.mock.testingRounds = two).
${CLOSED_ROUND_REASON}      The mock's closed round with walk.tester and Sgt Tester (gladm.mock.testingRounds = closed).
${J71_MANIFEST_REASON}      Load both loads two large test scenarios (STONE ANVIL and the Future ops planning inputs) the other suites' runs would see; the read-only part runs on every target.
${FIELD_EX_REASON}          Loads the Battalion field exercise (72 units, about 990 Marines), which other runs on the shared stack would see; local and live read an already loaded scenario instead.

*** Test Cases ***
# ==============================================================================
# feeds.spec.ts (Admin › Data feeds, the Add data wizard)
# ==============================================================================
Data Feeds Lists The Data Sources Problems First Light At 1440
    [Documentation]    Local: one published phone list of the test's own is listed. Live: the site's own sources (or none).
    [Tags]    spec:feeds
    Check Feeds List    light

Data Feeds Lists The Data Sources Problems First Dark At 1440
    [Tags]    spec:feeds
    Check Feeds List    dark

Data Feeds Adds A Spreadsheet Of People In Five Steps At 1440
    [Documentation]    Local: saves "E2E WP-14 phone list (MLG)" and the teardown retires and deletes it. Live: stops before
    ...                the upload (a file chosen makes a draft feed).
    [Tags]    spec:feeds
    Check Five Steps

Data Feeds Adds A Unit List At 1440
    [Tags]    spec:feeds
    Check Wizard Kind    /Units/    Units    units.csv    2    5    /5 columns matched automatically/    ${NONE}
    ...    UIC,Unit Name,Abbreviation,Parent UIC,Grid    M28458,CLB-7 H&S Company,CLB7 HS,M28457,11S NT 72100 88100
    ...    M28457,Combat Logistics Battalion 7,CLB-7,M28331,11S NT 72000 88000

Data Feeds Adds A Vehicle List At 1440
    [Tags]    spec:feeds
    Check Wizard Kind    /^Equipment\\s*Vehicles and trailers/    Equipment    vehicles.csv    2    5
    ...    /5 columns matched automatically/    added:2
    ...    Serial No,TAMCN,Model,UIC,USMC ID    583921,D1158,MK23,M28457,585123    583922,D1158,MK23,M28459,585124

Data Feeds Adds A Personnel Roster At 1440
    [Tags]    spec:feeds
    Check Wizard Kind    /^Personnel\\s*Your roster/    Personnel    roster.csv    2    9    /9 columns matched automatically/
    ...    added:2    DoD ID,Last,First,MI,Rank,PTC,UIC,MOS,Billet
    ...    1000000001,Rivera,Ana,J,Sgt,Marine Enlisted,M28457,3531,DISPATCHER
    ...    1000000002,Okafor,Sam,,LCpl,Marine Enlisted,M28459,3531,

Data Feeds Adds TAMCNs At 1440
    [Tags]    spec:feeds
    Check Wizard Kind    /^TAMCNs\\s*The TAMCN catalog/    TAMCNs    tamcns.csv    2    2    /2 columns matched automatically/
    ...    text:2 will be added    TAMCN,Nomenclature    D1158,TRUCK CARGO MTVR    D0198,TRAILER CARGO

Data Feeds Adds TAMCN Models At 1440
    [Tags]    spec:feeds
    Check Wizard Kind    /^TAMCN models/    TAMCN models    models.csv    2    8    /7 columns matched automatically/
    ...    text:2 will be added    tamcn,TAMCN Nomenclature,model,nomenclature,nsn,lr,lldc,model_type
    ...    D1158,TRUCK CARGO,MK23,TRUCK CARGO MTVR,2320-01-123-4567,true,false,Prime Mover
    ...    D0198,TRAILER CARGO,M105,TRAILER CARGO,2330-00-141-8050,false,false,Trailer

Data Feeds Adds Valid Model Combinations At 1440
    [Tags]    spec:feeds
    Check Wizard Kind    /^Valid model combinations/    ${NONE}    vmc.csv    2    ${NONE}    /3 columns matched automatically/
    ...    text:2 will be added    id,mover_tamcn_model,trailer_tamcn_model,tandem_tamcn_model    ,D1158 MK23,2330-00-141-8050,N/A
    ...    ,MK23,N/A,

Data Feeds Adds Licenses At 1440
    [Tags]    spec:feeds
    Check Wizard Kind    /^Licenses/    ${NONE}    licences.csv    2    ${NONE}    /5 columns matched automatically/
    ...    text:2 will be added    EDIPI,License Type (TAMCN),License Type (Model),License Status,Expiration Date
    ...    1234567890,D1158,MK23,ACTIVE,2029-01-15    1234567890,D0198,M105,ACTIVE,2029-02-02

Data Feeds Adds A GPS Export At 1440
    [Documentation]    An earlier point of a vehicle goes to the history: the check says so.
    [Tags]    spec:feeds
    Check Wizard Kind    /^Vehicle and people positions\\s*Where vehicles and Marines are/    Vehicle and people positions
    ...    tracker.csv    3    5    /5 columns matched automatically/    gps
    ...    Serial,EDIPI,Lat,Long,DTG    583921,,33.3010,-117.3540,141305ZOCT26    ,1234567890,33.3100,-117.3600,141310ZOCT26
    ...    583921,,33.3050,-117.3500,141335ZOCT26

Data Feeds Adds Supply Points At 1440
    [Tags]    spec:feeds
    Check Wizard Kind    /^Supply points\\s*Fuel, water, rations and ammunition/    Supply points    stock-status.csv    3    8
    ...    /8 columns matched automatically/    text:3 will be added    UIC,Supply point,Lat,Lon,Class,NSN,Qty,UI
    ...    M28457,Fuel point North,33.3010,-117.3540,III,9130-01-031-5816,4000,GL
    ...    M28457,Fuel point North,,,I,8970-01-321-9153,120,CS    M28457,Water point,33.3100,-117.3600,I,4610-01-111-2222,500,GL

Records Import Of Combinations Opens The File In Add Data At 1440
    [Tags]    spec:feeds
    Check Records Import Hand Off    vmc    Import valid model combinations    Valid model combinations import file
    ...    vmc.csv    /3 columns matched automatically/    ${NONE}    Prime Mover,Trailer,Tandem    D1158 MK23,D0198 M105,

Records Import Of Models Opens The File In Add Data At 1440
    [Tags]    spec:feeds
    Check Records Import Hand Off    models    Import model profiles    Model profiles import file    models.csv
    ...    /5 columns matched automatically/    TAMCN must already be in GLADM    tamcn,model,nomenclature,nsn,model_type
    ...    D1158,MK23,TRUCK CARGO MTVR,2320-01-123-4567,Prime Mover

Records Import Of TAMCNs Opens The File In Add Data At 1440
    [Tags]    spec:feeds
    Check Records Import Hand Off    tamcns    Import TAMCNs    TAMCNs import file    tamcns.csv
    ...    /2 columns matched automatically/    ${NONE}    TAMCN,Nomenclature    D1158,TRUCK CARGO MTVR

Data Feeds Adds Rows To Another Table At 1440
    [Tags]    spec:feeds
    Check Another Table    1440    900

Data Feeds Adds Rows To Another Table At 844 By 390
    [Documentation]    The phone branch: in landscape a phone is wide enough to use the wizard.
    [Tags]    spec:feeds
    Check Another Table    844    390

Data Feeds Continues A Draft Where It Was Left At 1440
    [Documentation]    Local: a draft of the test's own (its upload matched and checked), removed in the teardown; its columns
    ...                all match, so the mock's "We think CONTACT_NBR is the phone" guess is mock only. Live: the
    ...                account's first draft, opened and closed (skips when there is none).
    [Tags]    spec:feeds
    Check Continue Draft

Data Feeds Acceptance Template Upload Skip Publish POC Autofill Then Undo At 1440
    [Documentation]    Local: "E2E WP-14 CLB-5 phone list" is published, its POC fills a new TMR (not saved), its update is
    ...                undone and the teardown retires and deletes it. Live: the template is read, then stops before the
    ...                upload.
    [Tags]    spec:feeds
    Check Feeds Acceptance

Data Feeds Tells Phone Users To Use A Computer At 390
    [Documentation]    Local: a draft of the test's own shows Not finished. Live: the draft part runs when the site has one.
    [Tags]    spec:feeds
    Check Feeds On A Phone

# ==============================================================================
# csp-strict.spec.ts (the real bundle under the production CSP without 'unsafe-eval')
# ==============================================================================
Strict CSP A Request Page Runs Without Eval At 1440
    [Documentation]    The policy is added to the page's own document response (resources/StrictCsp.py, DevTools Fetch), as
    ...                the front door does; read only on every target.
    [Tags]    spec:csp-strict
    Check Strict CSP    protected/requests/new?type=TMR    request

Strict CSP The Route Segment Form Runs Without Eval At 1440
    [Tags]    spec:csp-strict
    Check Strict CSP    protected/admin/routesegments/create    main

Strict CSP The Battlespace Form Runs Without Eval At 1440
    [Tags]    spec:csp-strict
    Check Strict CSP    protected/admin/battlespaces/create    main

Strict CSP The Map Runs Without Eval At 1440
    [Tags]    spec:csp-strict
    Check Strict CSP    protected/map    map

Strict CSP A Chart Runs Without Eval At 1440
    [Tags]    spec:csp-strict
    Check Strict CSP    protected/availability/equipment/chart    chart

Strict CSP Gunny Runs Without Eval At 1440
    [Documentation]    Gunny is opened where the site offers it (the local stack has no AI assistant: the page alone is
    ...                checked there).
    [Tags]    spec:csp-strict
    Check Strict CSP    ${LANDING_PATH}    gunny

# ==============================================================================
# data-sources.spec.ts (Admin › Reference data › Data sources, read only)
# ==============================================================================
Data Sources Shows What Comes In And How It Is Matched At 1440
    [Documentation]    Local: one published phone list of the test's own. Live: the site's first source (skips with none).
    [Tags]    spec:data-sources
    Check Data Sources    1440    900

Data Sources Shows What Comes In And How It Is Matched At 768
    [Tags]    spec:data-sources
    Check Data Sources    768    1024

Data Sources Shows What Comes In And How It Is Matched At 390
    [Tags]    spec:data-sources
    Check Data Sources    390    844

Data Sources Shows Where Data Lands At 1440
    [Tags]    spec:data-sources
    Check Where Data Lands    1440    900

Data Sources Shows Where Data Lands At 768
    [Tags]    spec:data-sources
    Check Where Data Lands    768    1024

Data Sources Shows Where Data Lands At 390
    [Tags]    spec:data-sources
    Check Where Data Lands    390    844

# ==============================================================================
# feeds-catalogue.spec.ts (Data feeds › Federal catalogue, PUB LOG)
# ==============================================================================
Federal Catalogue Says It Is Switched Off Where The PUB LOG Feed Is Off At 1440
    [Documentation]    Local: the catalogue is off there. Live: skips when the site has it on.
    [Tags]    spec:feeds-catalogue
    Check Catalogue Switched Off

Federal Catalogue Is Refused To A User Without System Support At 1440
    [Documentation]    Local: demo.dispatcher. Live: skips when the account has System Support.
    [Tags]    spec:feeds-catalogue
    Open Data Page    ${NONE}    seeds=${CATALOGUE_LOADED_SEED}    local_user=${DT_LOCAL_DISPATCHER}
    Skip Live Unless Account Lacks    SystemSupportPersonnel
    Goto E2E App    protected/admin/feeds/catalogue
    Location Should Match    /accessdenied$    timeout=45

Federal Catalogue Shows What It Holds And Loads The Waiting Edition At 1440
    [Documentation]    Skips where the catalogue is switched off (the local stack). Live: read only, stops before Load.
    [Tags]    spec:feeds-catalogue
    Check Catalogue Loaded    1440    900

Federal Catalogue Shows What It Holds And Loads The Waiting Edition At 390
    [Tags]    spec:feeds-catalogue
    Check Catalogue Loaded    390    844

# ==============================================================================
# feeds-drop-folder.spec.ts (a spreadsheet source's Settings › Drop folder)
# ==============================================================================
A Spreadsheet Source Picks Up New Files From The Drop Folder At 1440
    [Documentation]    Skips where the site watches no drop folder (the local stack: GET /feeds/drop-folder has none). Live:
    ...                the first spreadsheet source's settings, read only, stops before saving.
    [Tags]    spec:feeds-drop-folder
    Check Drop Folder    1440    900

A Spreadsheet Source Picks Up New Files From The Drop Folder At 768
    [Tags]    spec:feeds-drop-folder
    Check Drop Folder    768    1024

# ==============================================================================
# feeds-kept-files.spec.ts (Data feeds › Pipeline › Files kept from data sources)
# ==============================================================================
Nothing Shows Where Keeping Files Is Switched Off At 1440
    [Documentation]    Needs the pipeline on with its files not kept; skips otherwise (the local stack has the pipeline off).
    [Tags]    spec:feeds-kept-files
    Check Kept Files Off

Files Kept From Data Sources And Check Now At 1440
    [Documentation]    Skips where the pipeline keeps no files (the local stack). Live: read only, stops before Check now.
    [Tags]    spec:feeds-kept-files
    Check Kept Files    1440    900

Files Kept From Data Sources And Check Now At 390
    [Tags]    spec:feeds-kept-files
    Check Kept Files    390    844

# ==============================================================================
# feeds-sftp.spec.ts (Add data › Pull files from another server; How to connect GCSS-MC)
# ==============================================================================
Pull Files From Another Server Confirming Its Key First At 1440
    [Documentation]    Local and live stop before Test connection: it would reach another server (the mock's practice
    ...                server answers with its key).
    [Tags]    spec:feeds-sftp
    Check Sftp    1440    1024

Pull Files From Another Server Confirming Its Key First At 768
    [Tags]    spec:feeds-sftp
    Check Sftp    768    1024

# ==============================================================================
# feeds-stream.spec.ts (Add data › Listen to a live stream; a saved stream's Connection)
# ==============================================================================
Listen To A Live Stream And See Its Connection At 1440
    [Documentation]    Local and live stop before Test connection: it would reach another server. The saved stream (made
    ...                through the API) is mock only: on a real site it would start listening to that server.
    [Tags]    spec:feeds-stream
    Check Stream    1440    900

Listen To A Live Stream And See Its Connection At 768
    [Tags]    spec:feeds-stream
    Check Stream    768    1024

# ==============================================================================
# connect-database.spec.ts (Add data › Connect to a database, J27 steps 46-50)
# ==============================================================================
Connect A Database Test With No Table Browse The Tables Use One At 1440
    [Documentation]    Local and live fill in the connection and stop before Test connection: it would reach another server
    ...                (the mock's practice database "unit motor pool" answers).
    [Tags]    spec:connect-database
    Check Connect Database

# ==============================================================================
# data-browser.spec.ts (Admin › System › Data browser)
# ==============================================================================
Data Browser Lists Every Table By Area Light At 1440
    [Tags]    spec:data-browser
    Check Tables By Area    light

Data Browser Lists Every Table By Area Dark At 1440
    [Tags]    spec:data-browser
    Check Tables By Area    dark

Data Browser Shows Rows With Personal Details Masked And Opens A Row At 1440
    [Documentation]    Local and live: the site's own personnel (its first rows), read only; mock: Stone, Reyes, Alpha Company.
    [Tags]    spec:data-browser
    Check Personnel Rows    1440    900

Data Browser Shows Rows With Personal Details Masked And Opens A Row At 390
    [Tags]    spec:data-browser
    Check Personnel Rows    390    844

Data Browser Filters And Includes Deleted Rows Kept In The URL At 1440
    [Documentation]    Local and live filter on the first vehicle's serial number (the mock: status down, MTV-77120).
    [Tags]    spec:data-browser
    Check Browser Filters    1440    900

Data Browser Filters And Includes Deleted Rows Kept In The URL At 390
    [Tags]    spec:data-browser
    Check Browser Filters    390    844

Data Browser Exports The Filtered Rows As A CSV Download At 1440
    [Documentation]    Local: one vehicle's row (filtered on its serial number). Live stops before Export CSV (an export is
    ...                recorded).
    [Tags]    spec:data-browser
    Check Browser Export    1440    900

Data Browser Exports The Filtered Rows As A CSV Download At 390
    [Tags]    spec:data-browser
    Check Browser Export    390    844

Data Browser Says To Narrow The Search When An Export Is Too Big At 1440
    [Tags]    spec:data-browser    mock_only
    Require Mock Mode    ${EXPORT_LIMIT_REASON}
    Check Export Too Big    1440    900

Data Browser Says To Narrow The Search When An Export Is Too Big At 390
    [Tags]    spec:data-browser    mock_only
    Require Mock Mode    ${EXPORT_LIMIT_REASON}
    Check Export Too Big    390    844

Data Browser Shows A Row History By Day And Older Changes On Request At 1440
    [Documentation]    Local and live: the first unit's history (Show older only when it has more than one page).
    [Tags]    spec:data-browser
    Check Row History

# ==============================================================================
# data-home.spec.ts (Admin › Data › Data home and "Where did this come from?", J74)
# ==============================================================================
System Support Sees All The Data By App And Traces A Record To Its Feed And File At 1440
    [Documentation]    Local and live: the site's own kinds, counts and sources (the mock's feed, failed load, grouped ARGs
    ...                and its five vehicle sources are mock only); Set up a feed opens Add data and is left with Escape.
    [Tags]    spec:data-home
    Check Data Home

A File Import Shows On Data Home And In Where The Record Came From At 1440
    [Documentation]    Local and live: the vehicles' own file imports; skips when none was ever made there (the local
    ...                stack has none, and a test import would stay in its history).
    [Tags]    spec:data-home
    Check Data Home File Import

Data Home Refuses A Dispatcher At 1440
    [Documentation]    Local: demo.dispatcher. Live: skips when the account has System Support.
    [Tags]    spec:data-home
    Open Data Page    ${NONE}    roles=${DT_DISPATCHER}    local_user=${DT_LOCAL_DISPATCHER}
    Skip Live Unless Account Lacks    SystemSupportPersonnel
    Goto E2E App    protected/admin/data
    Should Be Refused

# ==============================================================================
# demo-apps.spec.ts (the demo apps' tiles at run time)
# ==============================================================================
A Demo Apps Viewer Sees The Built In Three With Their Ids And URLs At 1440
    [Tags]    spec:demo-apps    mock_only
    Require Mock Mode    ${DEMO_ORIGIN_REASON}
    Check Built In Demo Tiles    1440    844

A Demo Apps Viewer Sees The Built In Three With Their Ids And URLs At 390
    [Tags]    spec:demo-apps    mock_only
    Require Mock Mode    ${DEMO_ORIGIN_REASON}
    Check Built In Demo Tiles    390    844

A Demo App Added To The Site's List Shows Up With No Release And Opens In A New Tab At 1440
    [Tags]    spec:demo-apps    mock_only
    Require Mock Mode    ${DEMO_ORIGIN_REASON}
    Check Added Demo Tile    1440    900

A Demo App Added To The Site's List Shows Up With No Release And Opens In A New Tab At 390
    [Tags]    spec:demo-apps    mock_only
    Require Mock Mode    ${DEMO_ORIGIN_REASON}
    Check Added Demo Tile    390    844

No Demo Tiles For An S-4 Nor On A Site Without The Demo Origin At 1440
    [Documentation]    Local: demo.unitsupervisor. Live: skips when the account may see demo apps (Demo apps viewer).
    [Tags]    spec:demo-apps
    Check No Demo Tiles For An S4    1440    900

No Demo Tiles For An S-4 Nor On A Site Without The Demo Origin At 390
    [Tags]    spec:demo-apps
    Check No Demo Tiles For An S4    390    844

None On The Testers' Site Without The Demo Origin At 1440
    [Documentation]    Local and live: runs where the site has no demo origin (the local stack); skips where it has one.
    [Tags]    spec:demo-apps
    Check No Demo Tiles Without Origin    1440    900

None On The Testers' Site Without The Demo Origin At 390
    [Tags]    spec:demo-apps
    Check No Demo Tiles Without Origin    390    844

The App Switcher Lists The Demo Apps After The Outside Apps At 1440
    [Tags]    spec:demo-apps    mock_only
    Require Mock Mode    ${DEMO_ORIGIN_REASON}
    ${seed}=    Demo Apps Seed    ${DEMO_VIEWER}    ${True}    on
    Open Apps Page    1440    900    ${seed}
    Click Element    css:[data-slot=app-switcher]
    Attribute Should Become    css:[data-slot=hello-switcher-item]    href    https://flightsched.gladm/hello/
    Wait Until Element Is Visible    css:[data-slot=readyroom-switcher-item]

# ==============================================================================
# import-marking-guard.spec.ts (Exercise setup plan, Phase A: the guard)
# ==============================================================================
The Notice Sits Above The Upload And A CUI File Is Refused At 1440
    [Documentation]    Local: the file is sent and refused by the server (nothing is saved). Live stops before Import.
    [Tags]    spec:import-marking-guard
    Check Marking Guard    1440    900

The Notice Sits Above The Upload And A CUI File Is Refused At 390
    [Tags]    spec:import-marking-guard
    Check Marking Guard    390    844

A Site That Holds CUI Shows No Notice At 1440
    [Documentation]    Local and live: runs where the site holds CUI (MCEN); skips where it holds UNCLASSIFIED only (the
    ...                local stack). Mock: gladm.mock.importMaxMarking = CUI.
    [Tags]    spec:import-marking-guard
    Check CUI Site    1440    900

A Site That Holds CUI Shows No Notice At 390
    [Tags]    spec:import-marking-guard
    Check CUI Site    390    844

Admin's System Card Says What The Site Holds And That Test Data Is On At 1440
    [Documentation]    Local and live: the site's own answers (the mock and the local stack: UNCLASSIFIED, test data on).
    [Tags]    spec:import-marking-guard
    Check System Card    1440    900

Admin's System Card Says What The Site Holds And That Test Data Is On At 390
    [Tags]    spec:import-marking-guard
    Check System Card    390    844

# ==============================================================================
# test-as-admin.spec.ts (b67 F3 / F7, J59: practice units and test sessions)
# ==============================================================================
J59 Practice Units And Test Sessions At 1440
    [Documentation]    Local: adds a real unit as a practice unit with a reason and archives it; demo.tester starts Test as
    ...                (at the practice unit) so a session is open, and it is ended. Live: the lists only, stops before
    ...                Add practice unit and before End session.
    [Tags]    spec:test-as-admin
    Check Practice Units And Sessions    1440    900

J59 Practice Units And Test Sessions At 768
    [Tags]    spec:test-as-admin
    Check Practice Units And Sessions    768    1024

J59 Practice Units And Test Sessions At 390
    [Tags]    spec:test-as-admin
    Check Practice Units And Sessions    390    844

Test As An Admin Page Opened While Testing Says So In Test As Words At 1440
    [Documentation]    Local: demo.tester at the first practice unit. Live: at the first practice unit Test as lists (skips if
    ...                none). Test as is always stopped in the teardown. J94-05 starts Test as and reads the words; this test
    ...                adds the denied page's own Stop Test as and that it offers no Request access.
    [Tags]    spec:test-as-admin
    Check Test As Admin Words

# ==============================================================================
# test-as-effective-roles.spec.ts (Test as and the route guards, J58)
# ==============================================================================
J58 Test As Supervisor MTO Future Ops And Plan The Move Open With The App Switcher At 1440
    [Documentation]    Local: demo.tester at the first practice unit. Live: at the first practice unit Test as lists (skips if
    ...                none). Test as is always stopped in the teardown.
    [Tags]    spec:test-as-effective-roles
    Check J58 Test As Supervisor

The Guards Follow The Server Roles When The Token Copy Lags Behind At 1440
    [Tags]    spec:test-as-effective-roles    mock_only
    Require Mock Mode    ${SERVER_ROLES_REASON}
    ${seed}=    Server Roles Seed    ${TESTER_ONLY}    ["UNITSUPERVISOR", "GENERALUSER", "TESTER"]
    Open Data Page    protected/future-ops    seeds=${seed}    touch=${False}
    Wait For App Shell
    Main Heading Should Be    Future ops    exact=${True}
    Location Should Match    /protected/future-ops/?$
    Go Data Page    protected/plans/move/new
    Verify Role Element Visible    region    Ready to plan?
    Location Should Match    /protected/plans/move/new

Never More Than The Server Allows At 1440
    [Tags]    spec:test-as-effective-roles    mock_only
    Require Mock Mode    ${SERVER_ROLES_REASON}
    ${seed}=    Server Roles Seed    ["GENERALUSER", "UNITSUPERVISOR", "TESTER"]    ${TESTER_ONLY}
    Open Data Page    ${NONE}    seeds=${seed}    touch=${False}
    Goto E2E App    protected/future-ops
    Should Be Refused
    Goto E2E App    protected/plans/move/new
    Should Be Refused

# ==============================================================================
# test-data.spec.ts (Admin › System › Test data, J13)
# ==============================================================================
Test Data Find Load And Drive The Practice Convoys Loaded Only Remove At 1440
    [Documentation]    Local: runs only when Moving convoys is not loaded already (another run may be using it); it is loaded,
    ...                started, stopped and removed again. Live stops before Load scenario.
    [Tags]    spec:test-data
    Check Test Data Convoys    1440    900

Test Data Find Load And Drive The Practice Convoys Loaded Only Remove At 390
    [Tags]    spec:test-data
    Check Test Data Convoys    390    844

Test Data No Commands Or Practice Pill For Anyone But System Support At 1440
    [Documentation]    Local: demo.dispatcher. Live: skips when the account has System Support.
    [Tags]    spec:test-data
    Check Test Data Not Offered    1440    900

Test Data No Commands Or Practice Pill For Anyone But System Support At 390
    [Tags]    spec:test-data
    Check Test Data Not Offered    390    844

Test Data The Bar Out Of Date Warning Used By Browse And The Practice Files At 1440
    [Documentation]    Mock loads the Battalion field exercise. Local and live read the first scenario already loaded (none is
    ...                loaded for the test: ${FIELD_EX_REASON}).
    [Tags]    spec:test-data
    Check Test Data Bar    1440    900

Test Data The Bar Out Of Date Warning Used By Browse And The Practice Files At 390
    [Tags]    spec:test-data
    Check Test Data Bar    390    844

Test Data What A Scenario Needs The Guides That Need It And The Practice Units At 1440
    [Documentation]    Local and live: the site's own guide manifest and scenarios, read only; Load both is mock only
    ...                (${J71_MANIFEST_REASON}).
    [Tags]    spec:test-data
    Check Test Data Needs    1440    900

Test Data What A Scenario Needs The Guides That Need It And The Practice Units At 390
    [Tags]    spec:test-data
    Check Test Data Needs    390    844

# ==============================================================================
# testing.spec.ts (Help › Testing, My testing: J60, the empty states, the pack)
# ==============================================================================
J60 Test A Guide With My Testing At 1440
    [Tags]    spec:testing    mock_only
    Require Mock Mode    ${TESTING_ROUND_REASON}
    Check J60 My Testing    1440    900

J60 Test A Guide With My Testing At 768
    [Tags]    spec:testing    mock_only
    Require Mock Mode    ${TESTING_ROUND_REASON}
    Check J60 My Testing    768    1024

J60 Test A Guide With My Testing At 390
    [Tags]    spec:testing    mock_only
    Require Mock Mode    ${TESTING_ROUND_REASON}
    Check J60 My Testing    390    844

J60 Test A Guide With My Testing At 844 By 390
    [Tags]    spec:testing    mock_only
    Require Mock Mode    ${TESTING_ROUND_REASON}
    Check J60 My Testing    844    390

My Testing A Tester With No Guides Says Why And What To Do At 1440
    [Documentation]    Local: demo.tester (no round gives it guides). Live: skips unless the account is a tester with none.
    [Tags]    spec:testing
    Check Testing Empty State    no-guides    1440    900

My Testing A Tester With No Guides Says Why And What To Do At 390
    [Tags]    spec:testing
    Check Testing Empty State    no-guides    390    844

My Testing A Test Lead With No Round Says Why And What To Do At 1440
    [Documentation]    Local: demo.all (Test lead) while no round is open. Live: skips unless the account leads no round.
    [Tags]    spec:testing
    Check Testing Empty State    no-round    1440    900

My Testing A Test Lead With No Round Says Why And What To Do At 390
    [Tags]    spec:testing
    Check Testing Empty State    no-round    390    844

My Testing A Test Lead After A Round Closed Says Why And What To Do At 1440
    [Documentation]    Local and live: the site's own earlier rounds (skips when none was ever closed); mock: Round 1 with
    ...                walk.tester and Sgt Tester (${CLOSED_ROUND_REASON}).
    [Tags]    spec:testing
    Check Testing Empty State    closed    1440    900

My Testing A Test Lead After A Round Closed Says Why And What To Do At 390
    [Tags]    spec:testing
    Check Testing Empty State    closed    390    844

System Support Without A Testing Role Sees What My Testing Is For At 1440
    [Documentation]    Local: demo.systemsupportpersonnel. Live: skips unless the account has System Support and no testing role.
    [Tags]    spec:testing
    Check Testing What It Is    1440    900

System Support Without A Testing Role Sees What My Testing Is For At 390
    [Tags]    spec:testing
    Check Testing What It Is    390    844

My Testing Refuses People Without A Testing Role At 1440
    [Documentation]    Local: demo.dispatcher. Live: skips when the account has a testing role or System Support.
    [Tags]    spec:testing
    Open Data Page    ${NONE}    local_user=${DT_LOCAL_DISPATCHER}
    Skip Live Unless Account Lacks Any    TESTER    TESTLEAD    SystemSupportPersonnel
    Goto E2E App    protected/testing
    Should Be Refused

A Test Lead Gives The MVCR1 Pack To A Tester At 1440
    [Documentation]    Local: a round of the test's own ("E2E WP-14 round") is started, the default pack is given to
    ...                demo.tester, and the round is closed in the teardown. Live: the lead's open round, read only, stops
    ...                before Give (skips without one).
    [Tags]    spec:testing
    Check Give The Pack    1440    900

A Test Lead Gives The MVCR1 Pack To A Tester At 768
    [Tags]    spec:testing
    Check Give The Pack    768    1024

A Test Lead Gives The MVCR1 Pack To A Tester At 390
    [Tags]    spec:testing
    Check Give The Pack    390    844

J60 Steps List Clear Answer And The Show Filter At 1440
    [Documentation]    Also the phone part at 390 (the spec resizes in the test).
    [Tags]    spec:testing    mock_only
    Require Mock Mode    ${TESTING_ROUND_REASON}
    Check J60 Steps List

# ==============================================================================
# testing-lead.spec.ts (the lead dashboard)
# ==============================================================================
Lead Dashboard A Round With Three Testers At 1440
    [Tags]    spec:testing-lead    mock_only
    Require Mock Mode    ${LEAD_ROUND_REASON}
    Check Lead Dashboard    1440    900

Lead Dashboard A Round With Three Testers At 390
    [Tags]    spec:testing-lead    mock_only
    Require Mock Mode    ${LEAD_ROUND_REASON}
    Check Lead Dashboard    390    844

The Lead Dashboard Refuses Testers At 1440
    [Documentation]    Local: demo.tester. Live: skips when the account is a test lead or has System Support.
    [Tags]    spec:testing-lead
    Open Data Page    ${NONE}    extra_roles=["TESTER"]    local_user=${LOCAL_TESTER_USER}
    Skip Live Unless Account Lacks Any    TESTLEAD    SystemSupportPersonnel
    Goto E2E App    protected/testing/lead
    Should Be Refused

# ==============================================================================
# testing-pictures.spec.ts (#266, #239, #1154: a step's pictures and the Switch step)
# ==============================================================================
Add A Picture From A File Remove It The Switch Step Says How Switch Works At 1440
    [Tags]    spec:testing-pictures    mock_only
    Require Mock Mode    ${TESTING_ROUND_REASON}
    Check Testing Pictures

*** Keywords ***
# ==============================================================================
# feeds.spec.ts
# ==============================================================================
Data File Name
    [Documentation]    The spec's file name in mock mode; on local e2e-wp14-<name>, so the draft feed it makes (named after
    ...                the file) is the test's own and the teardown removes it.
    [Arguments]    ${name}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    ${name}
    RETURN    e2e-wp14-${name}

Open Feeds
    [Arguments]    ${width}=1440    ${height}=900    ${theme}=${NONE}    ${seeds}=${NONE}    ${touch}=${NONE}
    Open Data Page    ${FEEDS}    ${width}    ${height}    extra_roles=${DT_SSP_EXTRA}    theme=${theme}    seeds=${seeds}
    ...    touch=${touch}    what=Data feeds
    Main Heading Should Be    Data feeds

Feed Cards
    [Documentation]    The list "Data sources"' card buttons, without a draft's own "Delete draft" button.
    ${cards}=    Execute Javascript
    ...    const list = [...document.querySelectorAll('[role=list], ul, ol')].find((l) => (l.getAttribute('aria-label') || '') === 'Data sources');
    ...    if (!list) return [];
    ...    return [...list.querySelectorAll('button, [role=button]')].filter((b) => b.getClientRects().length > 0 && !/Delete draft/.test(b.textContent || ''));
    RETURN    ${cards}

Check Feeds List
    [Arguments]    ${theme}
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    Open Feeds    theme=${theme}
    IF    ${is_local}
        Create Local Phone Feed    E2E WP-14 phone list    e2e-wp14-list.csv    @{PHONES_CSV}
        Reload Page
        Wait For App Shell
    END
    IF    ${is_mock}
        Wait Until Keyword Succeeds    15s    250ms    Feed Card Count Should Be    5
        ${cards}=    Feed Cards
        ${first}=    Accessible Name    ${cards}[0]
        Should Match Regexp    ${first}    ^Camp Pendleton places\\..*Last update failed
        Verify Role Element Visible    button    /^Unit phone list\\. .* people\\. Working\\.$/
    ELSE IF    ${is_local}
        Verify Role Element Visible    button    /^E2E WP-14 phone list\\. .*2 people\\. Working\\./
    ELSE
        ${cards}=    Feed Cards
        ${n}=    Get Length    ${cards}
        IF    ${n} == 0    Shows Text    main    No data yet
    END
    Settle Animations
    Axe Clean Page
    Data Writes Should Not Have Been Tried

Feed Card Count Should Be
    [Arguments]    ${count}
    ${cards}=    Feed Cards
    Length Should Be    ${cards}    ${count}

Accessible Name
    [Documentation]    aria-label, else aria-labelledby's text, else the text (spaces collapsed, aria-hidden parts left out).
    [Arguments]    ${element}
    ${name}=    Execute Javascript
    ...    const el = arguments[0]; const own = el.getAttribute('aria-label'); if (own) return own.replace(/\\s+/g, ' ').trim();
    ...    const by = el.getAttribute('aria-labelledby');
    ...    if (by) return by.split(/\\s+/).map((id) => (document.getElementById(id) || {}).textContent || '').join(' ').replace(/\\s+/g, ' ').trim();
    ...    const copy = el.cloneNode(true); copy.querySelectorAll('[aria-hidden="true"]').forEach((n) => n.remove());
    ...    return (copy.textContent || '').replace(/\\s+/g, ' ').trim();
    ...    ARGUMENTS    ${element}
    RETURN    ${name}

Open Add Data Wizard
    [Documentation]    Data feeds › Add data: the wizard at Step 1 of 5.
    Click Role Element    button    Add data    exact=${True}
    ${wizard}=    Dialog Named    Add data
    Wizard Progress Should Be    Step 1 of 5
    RETURN    ${wizard}

Wizard Next
    Click Role Element    button    Next    exact=${True}    within=[role="dialog"]

Choose Spreadsheet
    [Documentation]    The wizard's "Choose a spreadsheet" file field gets ${name} (local: the test's own draft feed is made).
    [Arguments]    ${name}    @{lines}
    ${is_local}=    Is Local Mode
    IF    ${is_local}    Note Local Feeds Made
    Choose Data File    css:[role="dialog"] input[type="file"]    ${name}    @{lines}

Check Five Steps
    ${is_mock}=    Is Mock Mode
    Open Feeds
    ${wizard}=    Open Add Data Wizard
    Verify Role Element Focused    heading    What do you want to update?    within=[role="dialog"]
    Verify Role Element Visible    radio    /Units/    within=[role="dialog"]
    Verify Role Element Visible    radio    /TAMCN models/    within=[role="dialog"]
    ${old}=    Count Role Elements    radio    /Equipment models/    within=[role="dialog"]
    Should Be Equal As Integers    ${old}    0
    Click Role Element    radio    /People & phone numbers/    within=[role="dialog"]
    Data Checks
    Wizard Next
    Wizard Progress Should Be    Step 2 of 5
    Verify Role Element Visible    radio    /Upload a spreadsheet/    within=[role="dialog"]    checked=${True}
    Live Stops Before    the upload (a file chosen makes a draft data feed, POST /feeds)
    ${file}=    Data File Name    phones.csv
    Choose Spreadsheet    ${file}    @{PHONES_CSV}
    Shows Text    [role="dialog"]    We found 3 rows and 5 columns in ${file}.
    Data Checks
    Wizard Next
    Wizard Progress Should Be    Step 3 of 5
    Scope Text Should Match    [role="dialog"]    5 columns matched automatically
    Shows Text    [role="dialog"]    1 row has no phone.
    Verify Role Element Visible    radio    Skip those rows (recommended)    within=[role="dialog"]    checked=${True}
    Data Checks
    Wizard Next
    Wizard Progress Should Be    Step 4 of 5
    Scope Text Should Match    [role="dialog"]    2 will be added · 0 will be updated · 1 will be skipped · 0 removed
    Verify Role Element Visible    button    /^Will be added: 2\\./    within=[role="dialog"]
    Verify Role Element Visible    heading    Why was 1 row skipped?    within=[role="dialog"]
    Verify Role Element Visible    link    Download the list of problems    within=[role="dialog"]
    Data Checks
    Wizard Next
    Wizard Progress Should Be    Step 5 of 5
    ${name}=    Labelled Control    [role="dialog"]    Name    exact=${True}
    Field Value Should Be    ${name}    People & phone numbers from ${file}
    ${saved_name}=    Set Variable If    ${is_mock}    Unit phone list (MLG)    E2E WP-14 phone list (MLG)
    Fill Field    ${name}    ${saved_name}
    Shows Text    [role="dialog"]    Only when I upload a new file.
    Data Checks
    Click Role Element    button    Save and use    within=[role="dialog"]
    Shows Text    [role="dialog"]    Done. 2 people added.    timeout=30s
    Click Role Element    button    Back to Data feeds    within=[role="dialog"]
    ${escaped}=    Evaluate    re.escape($saved_name)    modules=re
    Verify Role Element Visible    button
    ...    /^${escaped}\\. .*2 people\\. Working\\. The last update skipped 1 row with a problem\\.$/

Check Wizard Kind
    [Documentation]    One "adds a … list" test: pick ${radio} (its example spreadsheet link named after ${example}, none:
    ...                not checked), upload ${file} with ${rows} rows and ${columns} columns (none: any), Step 3 shows
    ...                ${matched}; then ${check}: none (stop at Step 3), added:N (Will be added: N), text:… (the words
    ...                shown) or gps (2 added, 1 older report to the history, nothing skipped). Mock checks the exact counts;
    ...                local, whose units and models differ from the mock's, checks that the check ran. Live stops before
    ...                the upload.
    [Arguments]    ${radio}    ${example}    ${file}    ${rows}    ${columns}    ${matched}    ${check}    @{lines}
    ${is_mock}=    Is Mock Mode
    Open Feeds
    ${wizard}=    Open Add Data Wizard
    Click Role Element    radio    ${radio}    within=[role="dialog"]
    IF    $example is not None
        Verify Role Element Visible    link    Download an example spreadsheet of ${example}    within=[role="dialog"]
    END
    Wizard Next
    Wizard Progress Should Be    Step 2 of 5
    Live Stops Before    the upload (a file chosen makes a draft data feed, POST /feeds)
    ${name}=    Data File Name    ${file}
    Choose Spreadsheet    ${name}    @{lines}
    ${escaped}=    Evaluate    re.escape($name)    modules=re
    ${cols}=    Set Variable If    $columns is None    \\d+    ${columns}
    Scope Text Should Match    [role="dialog"]    We found ${rows} rows and ${cols} columns in ${escaped}
    Wizard Next
    Wizard Progress Should Be    Step 3 of 5
    Columns Should Match    ${matched}
    IF    $check is None
        Data Checks
        RETURN
    END
    IF    $check == 'gps'
        Shows Text    [role="dialog"]    Every row reads well. The next step checks them against GLADM's data.
    END
    Wizard Next
    Wizard Progress Should Be    Step 4 of 5
    IF    not ${is_mock}
        # The check ran: its counts (the local units and models are not the mock's, so the numbers differ).
        Scope Text Should Match    [role="dialog"]    \\d+ will be added · \\d+ will be updated · \\d+ will be skipped    timeout=30s
    ELSE IF    $check.startswith('added:')
        Verify Role Element Visible    button    /^Will be added: ${check[6:]}\\./    within=[role="dialog"]
    ELSE IF    $check.startswith('text:')
        Shows Text    [role="dialog"]    ${check[5:]}
    ELSE IF    $check == 'gps'
        Scope Text Should Match    [role="dialog"]    2 will be added
        Shows Text    [role="dialog"]    1 older report will go to the history (only the newest is current).
        Shows No Text    [role="dialog"]    same value as another row
        Shows No Text    [role="dialog"]    skipped because
        Shows No Text    [role="dialog"]    left as it is
    END
    Data Checks

Check Records Import Hand Off
    [Documentation]    Records › Import of ${kind}: the file is checked in Add data ("Finish setting up" at Step 3 of 5),
    ...                with the classic import one link away. Live stops before Check the file (it makes a draft feed).
    [Arguments]    ${kind}    ${heading}    ${field}    ${file}    ${matched}    ${note}    @{lines}
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    Open Data Page    protected/records/import?kind=${kind}    extra_roles=${DT_SSP_EXTRA}    what=${heading}
    Main Heading Should Be    ${heading}
    IF    $note is not None    Shows Text    main    ${note}
    Verify Role Element Visible    link    Classic import
    ${name}=    Data File Name    ${file}
    ${input}=    Labelled Control    main    ${field}
    Choose Data File    ${input}    ${name}    @{lines}
    Live Stops Before    Check the file (it makes a draft data feed with the file, POST /feeds)
    IF    ${is_local}    Note Local Feeds Made
    Click Role Element    button    Check the file
    ${wizard}=    Dialog Named    Finish setting up
    Wizard Progress Should Be    Step 3 of 5
    Columns Should Match    ${matched}
    Wizard Next
    IF    ${is_mock}
        Scope Text Should Match    [role="dialog"]    1 will be added    timeout=30s
    ELSE
        Scope Text Should Match    [role="dialog"]    \\d+ will be added · \\d+ will be updated · \\d+ will be skipped    timeout=30s
    END
    Data Checks

Check Another Table
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Feeds    ${width}    ${height}    touch=${False}
    ${wizard}=    Open Add Data Wizard
    Click Role Element    radio    /Another table/    within=[role="dialog"]
    Fill Role Element    searchbox    Search tables    threat    within=[role="dialog"]
    Click Role Element    radio    /Threat areas\\s*threat_areas/    within=[role="dialog"]
    ${key}=    Set Variable If    ${is_mock}    Rows match on: Name    /^Rows match on: /
    Verify Role Element Visible    heading    ${key}    within=[role="dialog"]
    Scope Text Should Match    [role="dialog"]    After each update: Route planner threat layer
    Data Checks
    Wizard Next
    Wizard Progress Should Be    Step 2 of 5
    Live Stops Before    the upload (a file chosen makes a draft data feed, POST /feeds)
    ${file}=    Data File Name    threats.csv
    Choose Spreadsheet    ${file}    Name,Threat level,Radius (m),UIC,Notes    Hill 412,High,800,M28457,IED reported
    ...    Wadi crossing,Medium,400,M28459,    ,Low,200,M28457,No name
    Shows Text    [role="dialog"]    We found 3 rows and 5 columns in ${file}.
    Wizard Next
    Wizard Progress Should Be    Step 3 of 5
    IF    ${is_mock}
        Scope Text Should Match    [role="dialog"]    Into Threat areas\\. Rows match on Name
        Shows Text    [role="dialog"]    1 row has no name.
        ${toggle}=    Item With Text    [role="dialog"]    summary, button    /matched automatically/
        Click Element    ${toggle}
        ${uic}=    Wait For Role Element    combobox    Column for Reported by unit (found by UIC)    within=[role="dialog"]
        Field Value Should Be    ${uic}    UIC
    ELSE
        # The real threat_areas table matches rows on its own keys (not Name), so the mock's no-name row and its UIC
        # column are mock only.
        Scope Text Should Match    [role="dialog"]    Into Threat areas\\. Rows match on
        Scope Text Should Match    [role="dialog"]    Which column has the geometry\\?
        Data Checks
        Set Tags    needs-review
        Pass Execution    Stops at step 3 on ${TARGET}: the real Threat areas table needs geometry and a bounding box (min/max
        ...    lon/lat), which the spec's file of names and radii does not have, so Next stays off. Steps 4 and 5 are mock only.
    END
    Data Checks
    Wizard Next
    Wizard Progress Should Be    Step 4 of 5
    IF    ${is_mock}
        Scope Text Should Match    [role="dialog"]    2 will be added · 0 will be updated · 1 will be skipped · 0 removed
        Verify Role Element Visible    button    /^Will be added: 2\\./    within=[role="dialog"]
        Verify Role Element Visible    heading    Why was 1 row skipped?    within=[role="dialog"]
    ELSE
        Scope Text Should Match    [role="dialog"]    \\d+ will be added · \\d+ will be updated · \\d+ will be skipped    timeout=30s
    END
    Data Checks

Check Continue Draft
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    Open Feeds
    IF    ${is_local}
        Create Local Phone Feed    ${NONE}    e2e-wp14-draft.csv    @{PHONES_CSV}    publish=${False}
        Reload Page
        Wait For App Shell
    END
    ${has}=    Role Shown Within    button    /Not finished — continue setup/    timeout=10
    Skip Live If    not ${has}    The live site has no unfinished data feed to continue.
    Click Role Element    button    /Not finished — continue setup/
    ${wizard}=    Dialog Named    Finish setting up
    Scope Text Should Match    [role="dialog"]    Continue where you left off
    IF    ${is_mock}
        Wizard Progress Should Be    Step 3 of 5
        Scope Text Should Match    [role="dialog"]    We think CONTACT_NBR is the phone
    ELSE
        Css Text Should Match    [role="dialog"] [data-testid="wizard-progress"]    ^Step [3-5] of 5$
    END
    Live Stops Before    anything in the draft is changed (it is left as it was)
    Close Dialog With Cancel Or Escape    ${wizard}

Check Feeds Acceptance
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    Open Feeds
    ${wizard}=    Open Add Data Wizard
    Click Role Element    radio    /People & phone numbers/    within=[role="dialog"]
    # 1. The example spreadsheet: its header row is what GLADM needs.
    ${href}=    Get Role Element Attribute    link    Download an example spreadsheet of People & phone numbers    href    within=[role="dialog"]
    Should Match Regexp    ${href}    /feeds/types/contact/template
    # The mock's example is a CSV; a real server's link gives the workbook, and the same header row as CSV on request.
    IF    not ${is_mock}
        ${href}=    Evaluate    re.sub(r'([?&])format=[^&]*&?', r'\\1', $href).rstrip('?&') + ('&' if '?' in re.sub(r'([?&])format=[^&]*&?', r'\\1', $href).rstrip('?&') else '?') + 'format=csv'    modules=re
    END
    ${template}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1]; fetch(arguments[0], {credentials: 'include'}).then((r) => r.text()).then(done, (e) => done(''));
    ...    ARGUMENTS    ${href}
    ${header}=    Evaluate    ($template.splitlines() or [''])[0].split(',')
    FOR    ${col}    IN    Name    Rank    Phone    Email
        List Should Contain Value    ${header}    ${col}
    END
    ${people}=    Evaluate    [{'Name': 'Cy Lee', 'Rank': 'Cpl', 'Unit': 'CLB-5', 'Phone': '760-555-0199', 'Email': 'cy.lee@usmc.mil'}, {'Name': 'Dee Park', 'Rank': 'Sgt', 'Unit': 'CLB-5', 'Phone': '', 'Email': 'dee.park@usmc.mil'}, {'Name': 'Eve Moss', 'Rank': 'SSgt', 'Unit': 'CLB-5', 'Phone': '760-555-0177', 'Email': 'eve.moss@usmc.mil'}]
    ${lines}=    Evaluate    (lambda hd, ppl: [','.join(hd)] + [','.join(p.get(h, '') for h in hd) for p in ppl])($header, $people)
    Wizard Next
    Live Stops Before    the upload (a file chosen makes a draft data feed, POST /feeds)
    # 2-5. Upload, skip the row without a phone, check (2 added, 1 skipped), save.
    ${file}=    Data File Name    clb5-phones.csv
    Choose Spreadsheet    ${file}    @{lines}
    ${escaped}=    Evaluate    re.escape($file)    modules=re
    Scope Text Should Match    [role="dialog"]    We found 3 rows and \\d+ columns in ${escaped}\\.
    Wizard Next
    Shows Text    [role="dialog"]    1 row has no phone.
    Verify Role Element Visible    radio    Skip those rows (recommended)    within=[role="dialog"]    checked=${True}
    Wizard Next
    Scope Text Should Match    [role="dialog"]    2 will be added · 0 will be updated · 1 will be skipped · 0 removed    timeout=30s
    Verify Role Element Visible    button    /^Will be added: 2\\./    within=[role="dialog"]
    Wizard Next
    ${saved_name}=    Set Variable If    ${is_mock}    CLB-5 phone list    E2E WP-14 CLB-5 phone list
    ${name}=    Labelled Control    [role="dialog"]    Name    exact=${True}
    Fill Field    ${name}    ${saved_name}
    Click Role Element    button    Save and use    within=[role="dialog"]
    Shows Text    [role="dialog"]    Done. 2 people added.    timeout=30s
    # 6. A new TMR (the request wizard, first step): the point of contact's phone fills from the pick. Nothing is saved.
    Click Role Element    link    start a new TMR and type a name in Point of contact.    within=[role="dialog"]
    Location Should Match    /protected/requests/new\\?type=TMR$
    ${poc}=    Wait For Role Element    combobox    /^Point of contact/
    Fill Field    ${poc}    Lee
    ${option}=    Wait For Role Element    option    /Cpl Cy Lee/    timeout=20
    # The mock shows the phone as typed; a real server formats it, (760) 555-0199.
    ${from}=    Evaluate    re.escape($saved_name)    modules=re
    Element Text Should Match Now    ${option}    (760-555-0199|\\(760\\) 555-0199) · from ${from}
    Click Element    ${option}
    ${phone}=    Wait For Role Element    textbox    /^Phone/
    ${typed}=    Get Value    ${phone}
    Should Match Regexp    ${typed}    ^(760-555-0199|\\(760\\) 555-0199)$
    Main Text Should Match Line    ^Phone of Cpl Cy Lee
    # 7. Back to Data feeds (in-app history, past the wizard's entry): undo the update.
    Go Back Until Location Matches    /protected/admin/feeds$
    # The TMR's phone was filled, so the request form may ask first: leave it unsaved (nothing is sent).
    ${asked}=    Run Keyword And Return Status    Wait For Role Element    alertdialog    Leave this TMR?    timeout=3
    IF    ${asked}    Click Role Element    button    Leave    exact=${True}    within=[role="alertdialog"]
    Main Heading Should Be    Data feeds
    Verify Role Element Hidden    dialog
    IF    ${is_mock}
        Verify Role Element Visible    region    /You have 2 sources of People & phone numbers\\. If two sources disagree, use:/
    END
    ${escaped_name}=    Evaluate    re.escape($saved_name)    modules=re
    Click Role Element    button    /^${escaped_name}\\./
    ${sheet}=    Dialog Named    ${saved_name}
    Shows Text    ${sheet}    Last updated just now · 2 people
    Data Checks
    Click Role Element    button    Undo last update    within=${sheet}
    ${confirm}=    Dialog Named    Undo the last update?    role=alertdialog
    Element Text Should Contain Now    ${confirm}    The 2 people it added will be removed.
    Element Text Should Contain Now    ${confirm}    Afterwards 0 people from this source will be suggested.
    Click Role Element    button    Undo last update    within=[role="alertdialog"]
    Shows Text    ${sheet}    Last updated just now · 0 people    timeout=30s
    Scope Text Should Match    ${sheet}    ^Undone by
    # The rows are gone: the POC suggestions no longer offer them.
    ${left}=    Api Call    GET    /contacts/suggest?q=lee
    ${names}=    Evaluate    [c.get('name') for c in ($left['body'] if isinstance($left['body'], list) else [])]
    List Should Not Contain Value    ${names}    Cy Lee

Check Feeds On A Phone
    ${is_local}=    Is Local Mode
    Open Feeds    390    844
    IF    ${is_local}
        Create Local Phone Feed    ${NONE}    e2e-wp14-phone-draft.csv    @{PHONES_CSV}    publish=${False}
        Reload Page
        Wait For App Shell
    END
    Shows Text    main    Where GLADM gets its data: the places, people, supplies and units it suggests as you type, records such as equipment and personnel, and the vehicle positions and supply point stock on the Operations map.
    Shows Text    body    Open GLADM on a computer to change data sources.
    ${add}=    Count Role Elements    button    Add data    exact=${True}
    Should Be Equal As Integers    ${add}    0
    ${delete}=    Count Role Elements    button    /^Delete draft/
    Should Be Equal As Integers    ${delete}    0
    Shows No Text    body    continue setup
    ${has}=    Role Shown Within    button    /Not finished/    timeout=10
    Skip Live If    not ${has}    The live site has no unfinished data feed (the read-only list was checked).
    Click Role Element    button    /Not finished/
    Verify Role Element Visible    heading    History    level=3    within=[role="dialog"]
    Verify Role Element Hidden    dialog    Finish setting up    timeout=3
    Data Writes Should Not Have Been Tried

Columns Should Match
    [Documentation]    Step 3 says how many columns matched automatically: ${matched} in mock mode. A real server may ask
    ...                about a column it is less sure of ("We think Long is the longitude — right?", which the mock
    ...                matches quietly): local and live answer Yes to each question and check that columns matched.
    [Arguments]    ${matched}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${matched_re}=    Evaluate    $matched.strip('/')
        Scope Text Should Match    [role="dialog"]    ${matched_re}
        RETURN
    END
    Scope Text Should Match    [role="dialog"]    \\d+ columns? matched automatically
    FOR    ${i}    IN RANGE    10
        ${asked}=    Count Role Elements    button    Yes    exact=${True}    within=[role="dialog"]
        IF    ${asked} == 0    BREAK
        ${question}=    Execute Javascript    const m = /We think [^\\n]*/.exec(document.querySelector('[role=dialog]').innerText); return m ? m[0] : '';
        Log    The server asks: ${question} (answered Yes; the mock matches it quietly).    WARN
        Click Role Element    button    Yes    exact=${True}    within=[role="dialog"]
        Sleep    0.5s
    END

# ==============================================================================
# csp-strict.spec.ts
# ==============================================================================
Check Strict CSP
    [Documentation]    One page under the strict policy: ${kind} request (the policy is in force: an inline script is
    ...                refused and reported), main, map (the MapLibre canvas), chart (an svg) or gunny (opened when offered).
    [Arguments]    ${path}    ${kind}
    Open Data Page    ${NONE}    touch=${False}
    Start Strict CSP
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${path}
    IF    $kind == 'request'
        ${blocked}=    Inline Script Is Blocked
        Should Be True    ${blocked}    An inline script ran: the policy is not in force.
        Wait Until Keyword Succeeds    10s    250ms    Inline Violation Reported
        Wait Until Element Is Visible    css:main
    ELSE IF    $kind == 'main'
        Wait Until Element Is Visible    css:main
    ELSE IF    $kind == 'map'
        Wait Until Element Is Visible    css:.maplibregl-canvas    timeout=30s
    ELSE IF    $kind == 'chart'
        Wait Until Element Is Visible    css:svg    timeout=20s
    ELSE IF    $kind == 'gunny'
        ${gunny}=    Run Keyword And Return Status    Verify Role Element Visible    button    Gunny    exact=${True}    within=header, [role="banner"]    timeout=5
        IF    ${gunny}
            Click Role Element    button    Gunny    exact=${True}    within=header, [role="banner"]
            Verify Role Element Visible    dialog    Gunny
        END
    END
    Ran Without Eval

Inline Violation Reported
    ${seen}=    CSP Violations
    ${inline}=    Evaluate    any(v.endswith(' inline') for v in $seen)
    Should Be True    ${inline}    The inline probe was not reported: ${seen}

Ran Without Eval
    [Documentation]    After a page has run: nothing broke, and the policy refused no script or worker but the probe's own
    ...                inline one, and no EvalError.
    Settle Animations
    Text Count In Should Be    body    /Something went wrong/    0
    ${docs}=    Strict CSP Documents
    Should Not Be Empty    ${docs}    No document was served with the strict policy.
    ${seen}=    CSP Violations
    ${scripts}=    Evaluate    [v for v in $seen if re.match(r'^(script-src|worker-src)', v) and not v.endswith(' inline')]    modules=re
    Should Be Empty    ${scripts}    The policy refused scripts or workers: ${scripts}
    ${errors}=    Get Runtime Errors    ignore_legacy_noise=${False}
    ${eval}=    Evaluate    [e for e in $errors if re.search(r'EvalError|unsafe-eval|Content Security Policy', e, re.I)]    modules=re
    Should Be Empty    ${eval}    The page broke under the policy: ${eval}
    Data Writes Should Not Have Been Tried

# ==============================================================================
# data-sources.spec.ts
# ==============================================================================
Open Data Sources
    [Arguments]    ${width}    ${height}
    ${is_local}=    Is Local Mode
    Open Data Page    protected/admin/data-sources    ${width}    ${height}    extra_roles=${DT_SSP_EXTRA}    what=Data sources
    IF    ${is_local}
        Create Local Phone Feed    E2E WP-14 sources list    e2e-wp14-sources.csv    @{PHONES_CSV}
        Reload Page
        Wait For App Shell
    END
    Main Heading Should Be    Data sources

Check Data Sources
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    Open Data Sources    ${width}    ${height}
    ${has}=    Run Keyword And Return Status    Verify Role Element Visible    list    Data sources    exact=${True}    timeout=15
    Skip Live If    not ${has}    The live site has no data source to show.
    ${list}=    Wait For Role Element    list    Data sources    exact=${True}
    IF    ${is_mock}
        Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    button    ${NONE}    5    ${list}
        ${source}=    Wait For Role Element    button    /^GCSS-MC supply catalog/    within=${list}
        Element Text Should Contain Now    ${source}    Another system (web address)
        ${name}=    Set Variable    GCSS-MC supply catalog
    ELSE IF    ${is_local}
        ${source}=    Wait For Role Element    button    /^E2E WP-14 sources list/    within=${list}
        Element Text Should Match Now    ${source}    (?i)spreadsheet|file
        ${name}=    Set Variable    E2E WP-14 sources list
    ELSE
        ${source}=    Wait For Role Element    button    within=${list}
        ${name}=    Set Variable    ${NONE}
    END
    Data Checks
    Click Element    ${source}
    ${sheet}=    Wait For Role Element    dialog    ${name}
    Verify Role Element Visible    heading    Last loads    within=${sheet}
    ${loads}=    Wait For Role Element    list    Loads, newest first    within=${sheet}
    ${load}=    Wait For Role Element    listitem    within=${loads}
    IF    ${is_mock}
        Element Text Should Contain Now    ${load}    Started by the schedule
    ELSE
        Element Text Should Match Now    ${load}    Started by
    END
    Click Role Element    button    within=${load}
    Verify Role Element Visible    radiogroup    Rows to show    within=${load}
    Data Checks
    ${matching}=    Wait For Role Element    region    How the columns are matched    within=${sheet}
    Scope Text Should Match    ${matching}    ^Rows are told apart by column
    Press Escape
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${sheet}
    Data Writes Should Not Have Been Tried

Check Where Data Lands
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Data Sources    ${width}    ${height}
    ${has}=    Run Keyword And Return Status    Verify Role Element Visible    tab    Where data lands    timeout=15
    Skip Live If    not ${has}    The live site has no data source to show.
    Click Role Element    tab    Where data lands
    ${table}=    Wait For Role Element    combobox    GLADM table
    IF    ${is_mock}
        Select From List By Value    ${table}    places
        ${order}=    Wait For Role Element    list    Sources that fill Places
        Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    button    ${NONE}    2    ${order}
    ELSE
        # The table the local phone list fills (or, live, the first table a source fills).
        ${value}=    Execute Javascript
        ...    const s = arguments[0]; const o = [...s.options].find((x) => /contact|people/i.test(x.textContent + ' ' + x.value)) || [...s.options].find((x) => x.value);
        ...    return o ? o.value : '';
        ...    ARGUMENTS    ${table}
        Select From List By Value    ${table}    ${value}
        ${order}=    Wait For Role Element    list    /^Sources that fill /
        Wait Until Keyword Succeeds    10s    250ms    Buttons At Least    ${order}    1
    END
    Data Checks
    Data Writes Should Not Have Been Tried

Buttons At Least
    [Arguments]    ${scope}    ${n}
    ${now}=    Count Role Elements    button    within=${scope}
    Should Be True    ${now} >= ${n}

# ==============================================================================
# feeds-catalogue.spec.ts
# ==============================================================================
Catalogue Off On This Site
    [Documentation]    Local and live: True when the site has the PUB LOG feed switched off (GET /feeds/pipeline/catalogue).
    ${r}=    Api Call    GET    /feeds/pipeline/catalogue
    ${off}=    Evaluate    $r['status'] == 404
    RETURN    ${off}

Check Catalogue Switched Off
    ${is_mock}=    Is Mock Mode
    Open Data Page    protected/admin/feeds/catalogue    extra_roles=${DT_SSP_EXTRA}    what=the federal catalogue
    IF    not ${is_mock}
        ${off}=    Catalogue Off On This Site
        Skip If    not ${off}    The federal catalogue is switched on on this site.
    END
    Verify Role Element Visible    heading    Switched off on this site
    Go Data Page    ${FEEDS}    Data feeds
    Main Heading Should Be    Data feeds
    ${n}=    Count Role Elements    heading    Federal catalogue
    Should Be Equal As Integers    ${n}    0
    Data Writes Should Not Have Been Tried

Check Catalogue Loaded
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 640
    Open Data Page    ${FEEDS}    ${width}    ${height}    extra_roles=${DT_SSP_EXTRA}    seeds=${CATALOGUE_LOADED_SEED}
    ...    touch=${False}    what=Data feeds
    IF    not ${is_mock}
        ${off}=    Catalogue Off On This Site
        Skip If    ${off}    The federal catalogue (PUB LOG) is switched off on this site; mock: gladm.mock.catalogue = loaded.
    END
    ${box}=    Wait For Role Element    region    Federal catalogue
    Verify Role Element Visible    link    Federal catalogue (PUB LOG)    within=${box}
    Click Role Element    link    Federal catalogue (PUB LOG)    within=${box}
    Main Heading Should Be    Federal catalogue (PUB LOG)
    ${now}=    Wait For Role Element    region    What GLADM holds now
    ${waiting}=    Wait For Role Element    list    Edition files waiting
    IF    ${is_mock}
        Text Count In Should Be    ${now}    2026-10-23    1
        Shows Text    ${now}    208,027
        Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    listitem    ${NONE}    2    ${waiting}
        Shows Text    ${waiting}    File checked: complete
        Shows Text    ${waiting}    File damaged: copy it again
    END
    Data Checks
    IF    ${phone}
        Shows Text    body    Open GLADM on a computer to load an edition.
        ${load}=    Count Role Elements    button    Load this edition
        Should Be Equal As Integers    ${load}    0
        IF    ${is_mock}
            ${history}=    Wait For Role Element    list    Load history
            Role Count Should Be    listitem    ${NONE}    2    ${history}
        END
        Data Writes Should Not Have Been Tried
        RETURN
    END
    Live Stops Before    Load this edition (it reads the edition into the catalogue)
    # Local: the edition waiting in the drop folder is whatever was put there (the e2e one-item file); it may also
    # be loaded already (then nothing is added). Mock: the fixture's 2026-11-13 edition and its figures.
    ${first}=    Wait For Role Element    listitem    within=${waiting}
    ${edition}=    Set Variable    2026-11-13
    IF    not ${is_mock}
        ${text}=    Get Text    ${first}
        ${edition}=    Evaluate    (lambda m: m.group(0) if m else None)(re.search(r'\\d{4}-\\d{2}-\\d{2}', $text))    modules=re
        Should Not Be Equal    ${edition}    ${None}    The waiting edition file names no edition: ${text}
    END
    Click Role Element    button    Load this edition    within=${first}
    ${confirm}=    Dialog Named    Load edition ${edition}?    role=alertdialog
    IF    ${is_mock}
        Scope Text Should Match    ${confirm}    reads the 233,515 items into the federal catalogue
    ELSE
        Scope Text Should Match    ${confirm}    reads the ([\\d,]+ items?|.+ file) into the federal catalogue
    END
    Scope Text Should Match    ${confirm}    It should take about
    Click Role Element    button    Load this edition    within=[role="alertdialog"]
    IF    ${is_mock}
        ${going}=    Wait For Role Element    status    Load in progress
        Verify Role Element Visible    progressbar    Loading the catalogue    within=${going}
        Wait Until Keyword Succeeds    20s    250ms    Element Should Be Gone    ${going}
        Scope Text Should Match    ${now}    13,180 added, 412 changed, 96 removed
    ELSE
        # A one-item edition may finish before the progress shows.
        Wait Until Keyword Succeeds    60s    500ms    Scope Text Should Match    ${now}    [\\d,]+ added, [\\d,]+ changed, [\\d,]+ removed
    END
    Text Count In Should Be    ${now}    ${edition}    1
    ${history}=    Wait For Role Element    table
    IF    ${is_mock}
        Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    row    ${NONE}    4    ${history}
    ELSE
        ${rows}=    Get Element Count    css:table tbody tr
        Should Be True    ${rows} >= 1    The load history lists no load after one.
    END
    Data Checks

# ==============================================================================
# feeds-drop-folder.spec.ts
# ==============================================================================
Drop Folder Ready On This Site
    ${r}=    Api Call    GET    /feeds/drop-folder
    ${ready}=    Evaluate    $r['status'] == 200 and bool(($r['body'] or {}).get('folderReady'))
    RETURN    ${ready}

Check Drop Folder
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    Open Feeds    ${width}    ${height}    touch=${False}
    IF    not ${is_mock}
        ${ready}=    Drop Folder Ready On This Site
        Skip If    not ${ready}    The site watches no drop folder (GET /feeds/drop-folder: no folder set up); mock: /srv/gladm/drop.
    END
    IF    ${is_local}
        Create Local Phone Feed    E2E WP-14 drop folder list    e2e-wp14-drop.csv    @{PHONES_CSV}
        Reload Page
        Wait For App Shell
    END
    ${name}=    Set Variable If    ${is_mock}    Unit phone list    E2E WP-14 drop folder list
    IF    $TARGET == 'live'
        ${cards}=    Feed Cards
        ${first}=    Evaluate    next((c for c in $cards), None)
        Skip If    $first is None    The live site has no data source to open.
        Click Element    ${first}
        ${sheet}=    Wait For Role Element    dialog
    ELSE
        Click Role Element    button    /^${name}\\. /
        ${sheet}=    Dialog Named    ${name}
    END
    Click Role Element    tab    Settings    within=${sheet}
    ${form}=    Wait For Role Element    form    Drop folder    within=${sheet}
    IF    ${is_mock}    Shows Text    ${sheet}    /srv/gladm/drop/seed-1
    Click Role Element    switch    Pick up new files from the drop folder    within=${form}
    ${names}=    Wait For Role Element    textbox    File names to pick up    within=${form}
    Fill Field    ${names}    R001_*.csv
    Verify Role Element Visible    radio    Check it, I save it    within=${form}    checked=${True}
    Data Checks
    Live Stops Before    Save drop folder settings (PUT /feeds/{id})
    Click Role Element    button    Save drop folder settings    within=${form}
    Shows Text    body    New files will be picked up.
    IF    not ${is_mock}    RETURN
    Verify Role Element Visible    heading    Files picked up    within=${sheet}
    Shows Text    ${sheet}    R001_20261128.csv
    Scope Text Should Match    ${sheet}    Checked, not saved yet
    Data Checks
    Click Role Element    button    Look now    within=${sheet}
    Shows Text    body    No new files.

# ==============================================================================
# feeds-kept-files.spec.ts
# ==============================================================================
Pipeline State
    [Documentation]    Local and live: {pipeline, files}: whether the data pipeline is on, and whether it keeps the feeds' files.
    ${p}=    Api Call    GET    /feeds/pipeline/status
    ${f}=    Api Call    GET    /feeds/pipeline/feed-files
    ${state}=    Create Dictionary    pipeline=${{ $p['status'] == 200 }}    files=${{ $f['status'] == 200 }}
    RETURN    ${state}

Check Kept Files Off
    ${is_mock}=    Is Mock Mode
    Open Feeds    seeds=${PIPELINE_SEED}    theme=light
    IF    not ${is_mock}
        ${state}=    Pipeline State
        Skip If    not ${state}[pipeline]    The data pipeline is switched off on this site; mock: gladm.mock.pipeline = builders.
        Skip If    ${state}[files]    This site keeps the feeds' files, so the box shows.
    END
    Verify Role Element Visible    heading    Pipeline    exact=${True}
    Verify Role Element Visible    link    Built records
    ${n}=    Count Role Elements    heading    Files kept from data sources
    Should Be Equal As Integers    ${n}    0
    Data Writes Should Not Have Been Tried

Check Kept Files
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 640
    Open Feeds    ${width}    ${height}    seeds=${PIPELINE_FILES_SEED}    theme=light    touch=${False}
    IF    not ${is_mock}
        ${state}=    Pipeline State
        Skip If    not ${state}[files]    The data pipeline does not keep the feeds' files on this site; mock: gladm.mock.pipeline.feedfiles = 1.
    END
    ${box}=    Wait For Role Element    region    Files kept from data sources
    Scope Text Should Match    ${box}    \\d+ files? kept
    IF    ${is_mock}
        Scope Text Should Match    ${box}    14 files kept
        ${places}=    Wait For Role Element    listitem    Camp Pendleton places    within=${box}
        Shows Text    ${places}    Not kept
        ${phones}=    Wait For Role Element    listitem    Unit phone list    within=${box}
        Text Count In Should Be    ${phones}    Kept    1
    END
    Settle Animations
    Axe Clean Page
    Document Should Not Scroll Sideways
    ${check}=    Count Role Elements    button    Check now    within=${box}
    IF    ${phone}
        Should Be Equal As Integers    ${check}    0
        Data Writes Should Not Have Been Tried
        RETURN
    END
    Live Stops Before    Check now (it reads every kept file back)
    Click Role Element    button    Check now    within=${box}
    Scope Text Should Match    ${box}    17 files kept
    Shows No Text    ${box}    Not kept
    Scope Text Should Match    ${box}    14 files read back and unchanged, 3 files added

# ==============================================================================
# feeds-sftp.spec.ts, feeds-stream.spec.ts and connect-database.spec.ts
# ==============================================================================
Check Sftp
    [Arguments]    ${width}    ${height}
    ${is_local}=    Is Local Mode
    Open Feeds    ${width}    ${height}    touch=${False}
    # The help shows under the list of sources (not on the empty page): local adds a phone list of its own first.
    IF    ${is_local}
        Create Local Phone Feed    E2E WP-14 sftp help list    e2e-wp14-sftp.csv    @{PHONES_CSV}
        Reload Page
        Main Heading Should Be    Data feeds
    END
    ${listed}=    Run Keyword And Return Status    Verify Role Element Visible    list    Data sources    exact=${True}    timeout=10
    IF    ${listed}
        ${summary}=    Item With Text    main    summary    How to connect GCSS-MC
        Click Element    ${summary}
        ${details}=    Execute Javascript    return arguments[0].closest('details');    ARGUMENTS    ${summary}
        Scope Text Should Match    ${details}    R-001 extract files
        Data Checks
    ELSE
        Log    The live site has no data source, so "How to connect GCSS-MC" (shown under the list) is not there.    WARN
    END
    Click Role Element    button    Add data    exact=${True}    index=0
    ${wizard}=    Dialog Named    Add data
    Click Role Element    radio    /People & phone numbers/    within=[role="dialog"]
    Wizard Next
    Click Role Element    radio    /Pull files from another server \\(SFTP\\)/    within=[role="dialog"]
    ${panel}=    Wait For Role Element    region    Pull files from another server    within=[role="dialog"]
    Fill Labelled    ${panel}    Server    sftp.mcen.usmc.mil    exact=${True}
    Fill Labelled    ${panel}    Folder    /outbound/r001
    Fill Labelled    ${panel}    File names to pick up    R001_*.csv
    Fill Labelled    ${panel}    Username    gladm_ro
    Fill Labelled    ${panel}    Password    practice    exact=${True}
    Data Checks
    Local And Live Stop Before    Test connection (it reaches another server)
    Click Role Element    button    Test connection    within=${panel}
    ${confirm}=    Wait For Role Element    button    It matches: confirm this key    within=${panel}
    Data Checks
    Click Element    ${confirm}
    Scope Text Should Match    ${panel}    ^Connected

Fill Labelled
    [Documentation]    getByLabel(${label}).fill(${text}) within ${scope}.
    [Arguments]    ${scope}    ${label}    ${text}    ${exact}=${False}
    ${field}=    Labelled Control    ${scope}    ${label}    exact=${exact}
    Fill Field    ${field}    ${text}

Check Stream
    [Arguments]    ${width}    ${height}
    Open Feeds    ${width}    ${height}    touch=${False}
    Click Role Element    button    Add data    exact=${True}    index=0
    ${wizard}=    Dialog Named    Add data
    Click Role Element    radio    /People & phone numbers/    within=[role="dialog"]
    Wizard Next
    Click Role Element    radio    /Listen to a live stream/    within=[role="dialog"]
    ${panel}=    Wait For Role Element    region    Listen to a live stream    within=[role="dialog"]
    Fill Labelled    ${panel}    Stream address    wss://tracks.mcen.usmc.mil/live
    Fill Labelled    ${panel}    Access token    practice-token    exact=${True}
    Local And Live Stop Before    Test connection (it reaches another server)
    Click Role Element    button    Test connection    within=${panel}
    Scope Text Should Match    ${panel}    ^Connected
    Data Checks
    # A saved stream (made through the mock API, no reload: the mock keeps it in memory), then its Connection.
    ${made}=    Api Call    POST    /feeds    ${{ {'name': 'Vehicle positions (live)', 'canonicalType': 'contact', 'connectorKind': 'stream', 'connectorConfig': {'url': 'wss://tracks.mcen.usmc.mil/live', 'mode': 'websocket', 'then': 'publish'}} }}
    Execute Javascript
    ...    const u = new URL(window.location.href); u.searchParams.delete('add'); u.searchParams.set('feed', String(arguments[0]));
    ...    window.history.pushState({}, '', u); window.dispatchEvent(new PopStateEvent('popstate'));
    ...    ARGUMENTS    ${made}[body][id]
    ${sheet}=    Dialog Named    Vehicle positions (live)
    Click Role Element    tab    Settings    within=${sheet}
    ${connection}=    Wait For Role Element    region    Connection    within=${sheet}
    Shows Text    ${connection}    Connected
    Data Checks

Check Connect Database
    ${is_mock}=    Is Mock Mode
    Open Data Page    ${FEEDS}?add=new&type=equipment    roles=${DT_SSP}    touch=${False}    what=Data feeds
    ${wizard}=    Wait For Role Element    dialog    timeout=45
    Wait Until Keyword Succeeds    45s    250ms    Equipment Kind Should Be Checked
    Wizard Next
    Click Role Element    radio    /Connect to a database/    within=[role="dialog"]
    ${kind}=    Labelled Control    [role="dialog"]    Kind of database
    Field Value Should Be    ${kind}    postgresql
    Fill Labelled    [role="dialog"]    Server    motorpool.practice.mil    exact=${True}
    Fill Labelled    [role="dialog"]    Database name    motorpool
    Fill Labelled    [role="dialog"]    Username    gladm_reader
    Fill Labelled    [role="dialog"]    Password    right    exact=${True}
    Verify Role Element Visible    region    Connect to a database    within=[role="dialog"]
    Local And Live Stop Before    Test connection (it reaches another server)
    Click Role Element    button    Test connection    within=[role="dialog"]
    Shows Text    [role="dialog"]    Connected. The login can see 5 tables and views: pick one below.
    ${browse}=    Wait For Role Element    region    Browse the database    within=[role="dialog"]
    Verify Role Element Visible    button    /motorpool\\.fleet_vehicles/    within=${browse}
    Data Checks    [role="dialog"]
    Click Role Element    button    /motorpool\\.fleet_vehicles/    within=${browse}
    Shows Text    ${browse}    PRAC-0001
    Click Role Element    button    Use this table    within=${browse}
    Shows Text    [role="dialog"]    Connected — found 1,204 rows.
    Fill Labelled    [role="dialog"]    Table or view (optional for the test)    motorpool.secret_notes
    Click Role Element    button    Test connection    within=[role="dialog"]
    ${alert}=    Wait For Role Element    alert    within=[role="dialog"]
    Element Text Should Contain Now    ${alert}    not allowed to read motorpool.secret_notes
    Element Text Should Contain Now    ${alert}    GRANT SELECT
    Data Checks    [role="dialog"]

Equipment Kind Should Be Checked
    ${checked}=    Execute Javascript
    ...    const r = document.querySelector('[role="dialog"] input[type=radio][value=equipment]'); return !!r && r.checked;
    Should Be True    ${checked}    The Equipment kind is not picked.

# ==============================================================================
# data-browser.spec.ts
# ==============================================================================
Open Data Browser
    [Arguments]    ${query}=${EMPTY}    ${width}=1440    ${height}=900    ${theme}=${NONE}    ${seeds}=${NONE}
    Open Data Page    protected/admin/data-browser${query}    ${width}    ${height}    extra_roles=${DT_SSP_EXTRA}
    ...    theme=${theme}    seeds=${seeds}    what=the Data browser

Rows Text Should Match
    [Documentation]    main.getByText('Rows 1-3 of 3', {exact}) — ${pattern} a regex of the whole text.
    [Arguments]    ${pattern}    ${timeout}=20s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Text Count In Should Be At Least    main    /^${pattern}$/    1

Text Count In Should Be At Least
    [Arguments]    ${scope}    ${text}    ${count}
    ${n}=    Execute Javascript
    ...    const root = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : arguments[0];
    ...    const t = arguments[1]; const m = /^\\/(.*)\\/([a-z]*)$/.exec(t); const re = m ? new RegExp(m[1], m[2]) : null;
    ...    const full = (el) => (el.textContent || '').replace(/\\s+/g, ' ').trim(); const hit = (el) => re ? re.test(full(el)) : full(el) === t;
    ...    return root ? [...root.querySelectorAll('*')].filter((el) => el.getClientRects().length > 0 && hit(el)).length : 0;
    ...    ARGUMENTS    ${scope}    ${text}
    Should Be True    ${n} >= ${count}    Nothing shown in ${scope} reads ${text}.

Check Tables By Area
    [Arguments]    ${theme}
    ${is_mock}=    Is Mock Mode
    Open Data Browser    theme=${theme}
    Main Heading Should Be    Data browser
    ${records}=    Wait For Role Element    region    /Units, equipment and people/    within=main
    ${equipment}=    Wait For Role Element    link    Equipment (equipment)    exact=${True}    within=${records}
    ${supply}=    Wait For Role Element    link    Supply points (supply_points)    exact=${True}    within=main
    IF    ${is_mock}
        Element Text Should Contain Now    ${equipment}    Deleted rows kept
        Element Text Should Contain Now    ${supply}    Keeps history
    ELSE
        # The site's own tables say the same kind of thing when they keep deleted rows or history.
        Element Text Should Match Now    ${equipment}    Deleted rows kept|Keeps history
    END
    Scroll Overflow Should Be At Most    1
    Settle Animations
    Axe Clean Page
    Data Writes Should Not Have Been Tried

Check Personnel Rows
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Data Browser    ${EMPTY}    ${width}    ${height}
    Fill Role Element    searchbox    Find a table    personnel    within=main
    Click Role Element    link    Personnel (personnel)    exact=${True}    within=main
    Location Should Match    [?&]t=personnel
    Verify Role Element Visible    heading    Personnel    exact=${True}    level=2    within=main
    IF    ${is_mock}
        Rows Text Should Match    Rows 1-3 of 3
        Shows Text    main    Stone
        Shows No Text    main    avery.stone@example.mil
        ${rank}=    Wait For Role Element    link    Rank: Sgt, Ranks row 3    exact=${True}    within=main
        Element Text Should Contain Now    ${rank}    Sgt
    ELSE
        Rows Text Should Match    Rows? 1(-[0-9,]+)? of [0-9,]+
        # No e-mail address shows: personal columns are masked.
        ${mail}=    Run Keyword And Return Status    Scope Has Text Matching    main    [\\w.+-]+@[\\w-]+\\.[\\w.]+
        Should Not Be True    ${mail}    An e-mail address shows in the Personnel rows.
        ${rank}=    Wait For Role Element    link    /^Rank: [^,]+, Ranks (row \\d+|\\S+)/    within=main
    END
    ${phone}=    Is Phone Size
    IF    ${phone}
        Verify Role Element Visible    list    Personnel rows    within=main
    ELSE
        Verify Role Element Visible    table    within=main
    END
    Scroll Overflow Should Be At Most    1
    Settle Animations
    Axe Clean Page
    # The first row starts on the first screen, on phones too.
    ${first_name}=    Set Variable If    ${is_mock}    Open Personnel row 501    /^Open Personnel row \\d+$/
    ${first}=    Wait For Role Element    link    ${first_name}    within=main
    ${bottom}=    Execute Javascript    const r = arguments[0].getBoundingClientRect(); return r.y + r.height;    ARGUMENTS    ${first}
    ${vh}=    Execute Javascript    return window.innerHeight;
    Should Be True    ${bottom} <= ${vh}    The first row ends at ${bottom}px, below the first screen (${vh}px).
    Shows No Text    main    Look at any table in GLADM
    # A row: masked personal details, the why once, a linked field shows the thing.
    IF    ${is_mock}
        ${row_id}=    Set Variable    502
    ELSE
        ${links}=    Execute Javascript
        ...    return [...document.querySelectorAll('main a[aria-label^="Open Personnel row "]')].filter((a) => a.getClientRects().length > 0).map((a) => a.getAttribute('aria-label').replace('Open Personnel row ', ''));
        ${row_id}=    Set Variable    ${links}[1]
    END
    Click Role Element    link    Open Personnel row ${row_id}    exact=${True}    within=main
    ${sheet}=    Dialog Named    Personnel row ${row_id}
    IF    ${is_mock}
        Shows Text    ${sheet}    Reyes
        Shows No Text    ${sheet}    555-0100
    END
    Shows Text    ${sheet}    Hidden: personal
    Text Count In Should Be    ${sheet}    /are masked for everyone/    1
    IF    ${is_mock}
        ${rank}=    Wait For Role Element    link    Rank: Sgt, Ranks row 3    exact=${True}    within=${sheet}
        Element Text Should Become    ${rank}    Sgt
    ELSE
        ${rank}=    Wait For Role Element    link    /^Rank: [^,]+, Ranks /    within=${sheet}
        ${rank_name}=    Get Element Attribute    ${rank}    aria-label
        ${shown}=    Evaluate    re.match(r'^Rank: ([^,]+),', $rank_name).group(1)    modules=re
        Element Text Should Become    ${rank}    ${shown}
    END
    Settle Animations
    Axe Clean Page
    # Follow the row's unit: it opens in the same panel over Personnel, with a way back and a way to its table.
    ${unit_link}=    Set Variable If    ${is_mock}    /^Unit: Units M23456/    /^(Owning unit|Unit): Units /
    Click Role Element    link    ${unit_link}    within=${sheet}
    ${unit}=    Dialog Named    /^Units row \\d+$/
    ${unit_title}=    Accessible Name    ${unit}
    IF    ${is_mock}
        Should Be Equal    ${unit_title}    Units row 2
        Shows Text    ${unit}    Alpha Company
    END
    Location Should Match    [?&]t=personnel
    Verify Role Element Visible    link    Open in Units    within=${unit}
    Settle Animations
    Axe Clean Page
    Click Role Element    button    Back to Personnel row ${row_id}    within=${unit}
    ${again}=    Dialog Named    Personnel row ${row_id}
    Go Back
    ${unit}=    Dialog Named    ${unit_title}
    IF    ${is_mock}
        Shows Text    ${unit}    Alpha Company
        Click Role Element    link    Equipment by owning unit: 2 rows    within=${unit}
        Location Should Match    [?&]t=equipment
        Rows Text Should Match    Rows 1-2 of 2
        Verify Role Element Visible    button    /Remove filter Owning unit: 2/    within=main
    ELSE
        ${by_unit}=    Run Keyword And Return Status    Verify Role Element Visible    link    /^Equipment by owning unit: [0-9,]+ rows?/    within=${unit}    timeout=5
        Skip If    not ${by_unit}    The unit of personnel row ${row_id} owns no equipment (the rest was checked).
        Click Role Element    link    /^Equipment by owning unit: [0-9,]+ rows?/    within=${unit}
        Location Should Match    [?&]t=equipment
        Rows Text Should Match    Rows? 1(-[0-9,]+)? of [0-9,]+
        Verify Role Element Visible    button    /^Remove filter Owning unit: /    within=main
    END
    Data Writes Should Not Have Been Tried

First Equipment Serial
    [Documentation]    Local and live: the first vehicle's serial number (GET /data-browser/tables/equipment/rows).
    ${r}=    Api Call    GET    /data-browser/tables/equipment/rows?limit=5
    ${serial}=    Evaluate    next((row.get('serial_number') for row in (($r['body'] or {}).get('rows') or []) if isinstance(row, dict) and row.get('serial_number')), None)
    Skip If    $serial is None    The site has no vehicle with a serial number to filter on.
    RETURN    ${serial}

Open Filters If Phone
    [Documentation]    Phones: the filters wait in a bottom sheet behind "Filters". Returns the filters' scope.
    ${phone}=    Is Phone Size
    IF    ${phone}
        Click Role Element    button    Filters    exact=${True}    within=main
        ${filters}=    Dialog Named    Filters
        RETURN    ${filters}
    END
    ${main}=    Get WebElement    css:main
    RETURN    ${main}

Check Browser Filters
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Data Browser    ?t=equipment    ${width}    ${height}
    IF    ${is_mock}
        Rows Text Should Match    Rows 1-3 of 3
        ${field}    ${value}=    Set Variable    status    down
    ELSE
        Rows Text Should Match    Rows? 1(-[0-9,]+)? of [0-9,]+
        ${value}=    First Equipment Serial
        ${field}=    Set Variable    serial_number
    END
    ${phone}=    Is Phone Size
    ${filters}=    Open Filters If Phone
    Click Role Element    switch    Include deleted rows    within=${filters}
    IF    ${is_mock}
        Rows Text Should Match    Rows 1-4 of 4
    END
    ${on}=    Wait For Role Element    combobox    Filter on    within=${filters}
    # "Filter on" starts at the first text column, not Id.
    IF    ${is_mock}
        Field Value Should Be    ${on}    serial_number
    ELSE
        ${first}=    Field Value    ${on}
        Should Not Be Equal    ${first}    id    Filter on starts at Id.
    END
    Select From List By Value    ${on}    ${field}
    Fill Role Element    textbox    /Value/    ${value}    within=${filters}
    Click Role Element    button    Add filter    within=${filters}
    IF    ${phone}
        Settle Animations
        Axe Clean Page
        Click Role Element    button    /^Show [0-9,]+ rows?$/    within=${filters}
        Verify Role Element Visible    button    Filters, 2 on    within=main
    END
    IF    ${is_mock}
        Rows Text Should Match    Row 1 of 1
    ELSE
        Rows Text Should Match    Rows? 1(-[0-9,]+)? of [0-9,]+
    END
    Location Should Match    deleted=1
    Reload Page
    Wait For App Shell
    IF    ${is_mock}
        Rows Text Should Match    Row 1 of 1
        Shows Text    main    MTV-77120
    ELSE
        Rows Text Should Match    Rows? 1(-[0-9,]+)? of [0-9,]+
        Shows Text    main    ${value}
    END
    Data Writes Should Not Have Been Tried

Check Browser Export
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Data Browser    ?t=equipment&f=status:ready    ${width}    ${height}
        Rows Text Should Match    Rows 1-2 of 2
    ELSE
        Open Data Browser    ?t=equipment    ${width}    ${height}
        ${serial}=    First Equipment Serial
        ${encoded}=    Evaluate    urllib.parse.quote($serial)    modules=urllib.parse
        Go Data Page    protected/admin/data-browser?t=equipment&f=serial_number:${encoded}
        Rows Text Should Match    Rows? 1(-[0-9,]+)? of [0-9,]+
    END
    ${phone}=    Is Phone Size
    IF    ${phone}
        Click Role Element    button    More actions    within=main
    ELSE
        Main Text Should Match Line    Exports are logged\\.
    END
    Live Stops Before    Export CSV (the export is recorded)
    Capture Next Download
    IF    ${phone}
        Click Role Element    menuitem    /Export CSV/
    ELSE
        Click Role Element    button    Export CSV    exact=${True}    within=main
    END
    ${file}=    Get Captured Download
    Should Match Regexp    ${file}[name]    ^equipment-\\d{4}-\\d{2}-\\d{2}\\.csv$
    ${text}=    Downloaded Text    ${file}
    ${lines}=    Evaluate    $text.lstrip('\\ufeff').strip().split('\\r\\n')
    # The configured marking first and last, as every GLADM export.
    Should Be Equal    ${lines}[0]    ${lines}[-1]
    IF    ${is_mock}
        Should Be Equal    ${lines}[0]    UNCLASSIFIED // MOCK DATA
        Should Be Equal    ${lines}[1]    Id,Serial number,Owning unit,Status,Odometer,Mission capable,Deleted at
        Length Should Be    ${lines}    5
        Should Contain    ${text}    HMV-582311
        Should Not Contain    ${text}    MTV-77120
    ELSE
        Should Match Regexp    ${lines}[0]    ^UNCLASSIFIED
        Should Match Regexp    ${lines}[1]    ^(ID|Id),
        Should Contain    ${text}    ${serial}
    END
    Toast Should Show    Downloaded ${file}[name].
    Shows No Text    main    Downloaded
    Scroll Overflow Should Be At Most    1

Check Export Too Big
    [Arguments]    ${width}    ${height}
    ${seed}=    Seed Script    gladm.mock.dataBrowserExportLimit=2
    Open Data Browser    ?t=equipment    ${width}    ${height}    seeds=${seed}
    Rows Text Should Match    Rows 1-3 of 3
    ${phone}=    Is Phone Size
    IF    ${phone}
        Click Role Element    button    More actions    within=main
        Click Role Element    menuitem    /Export CSV/
    ELSE
        Click Role Element    button    Export CSV    exact=${True}    within=main
    END
    ${alert}=    Wait For Role Element    alert    within=main
    Element Text Should Become    ${alert}    More than 50,000 rows — narrow your search or add a filter, then export again.
    Settle Animations
    Axe Clean Page

Check Row History
    ${is_mock}=    Is Mock Mode
    Open Data Browser    ?t=units
    IF    ${is_mock}
        ${row_id}=    Set Variable    2
    ELSE
        ${link}=    Wait For Role Element    link    /^Open Units row \\d+$/    within=main
        ${label}=    Get Element Attribute    ${link}    aria-label
        ${row_id}=    Evaluate    $label.rsplit(' ', 1)[1]
    END
    Click Role Element    link    Open Units row ${row_id}    exact=${True}    within=main
    ${sheet}=    Dialog Named    Units row ${row_id}
    IF    ${is_mock}    Shows Text    ${sheet}    Alpha Company
    Click Role Element    tab    History    within=${sheet}
    ${history}=    Wait For Role Element    region    Changes, newest first    within=${sheet}
    Shows Text    ${history}    From the activity log. Times are Zulu.
    IF    ${is_mock}
        ${day}=    Wait For Role Element    region    13 Oct 2026    within=${history}
        ${items}=    Execute Javascript    return [...arguments[0].querySelectorAll('[role=listitem], li')].slice(0, 2);    ARGUMENTS    ${day}
        Element Text Should Contain Now    ${items}[0]    Renamed by Sgt Jordan Reyes
        ${second}=    Element Text    ${items}[1]
        Should Not Contain    ${second}    ${SPACE}by${SPACE}
        Role Count Should Be    listitem    ${NONE}    25    ${history}
        Settle Animations
        Axe Clean Page
        Click Role Element    button    Show older    within=${history}
        Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    listitem    ${NONE}    30    ${history}
        ${older}=    Count Role Elements    button    Show older    within=${history}
        Should Be Equal As Integers    ${older}    0
    ELSE
        # At most a page of changes at first; Show older brings more when there are.
        ${n}=    Count Role Elements    listitem    within=${history}
        Should Be True    ${n} <= 25    The history shows ${n} changes at first, more than a page (25).
        Settle Animations
        Axe Clean Page
        ${older}=    Count Role Elements    button    Show older    within=${history}
        IF    ${older} > 0
            Click Role Element    button    Show older    within=${history}
            Wait Until Keyword Succeeds    10s    250ms    Listitems More Than    ${history}    ${n}
        END
    END
    Scroll Overflow Should Be At Most    1
    Data Writes Should Not Have Been Tried

Listitems More Than
    [Arguments]    ${scope}    ${n}
    ${now}=    Count Role Elements    listitem    within=${scope}
    Should Be True    ${now} > ${n}

# ==============================================================================
# data-home.spec.ts
# ==============================================================================
Open Data Home
    Open Data Page    protected/admin/data    roles=${DT_SSP}    touch=${False}    what=Data home
    Main Heading Should Be    Data home    timeout=45

Check Data Home
    ${is_mock}=    Is Mock Mode
    Open Data Home
    ${vehicles}=    Wait For Role Element    group    Vehicles and trailers    exact=${True}
    IF    ${is_mock}
        Element Text Should Contain Now    ${vehicles}    1,029 records
        Element Text Should Contain Now    ${vehicles}    Where they came from: 960 (93%) sample data, 40 (4%) from the feed “CLB-7 motor pool”, 12 (1%) from file imports and 2 more sources.
        Element Text Should Contain Now    ${vehicles}    2 deleted records are kept for history and not counted.
        Element Text Should Contain Now    ${vehicles}    Last load failed
        ${problems}=    Css Element    [data-slot=data-home-problems]
        Element Text Should Contain Now    ${problems}    A data feed for Vehicles and trailers failed its last load.
    ELSE
        Element Text Should Match Now    ${vehicles}    [0-9,]+ records?|No records yet
        Element Text Should Match Now    ${vehicles}    Where they came from: |No records yet
    END
    Data Checks    main
    IF    ${is_mock}
        ${args}=    Wait For Role Element    group    Amphibious ready groups    exact=${True}
        Element Text Should Contain Now    ${args}    Where they came from: 8 from the fleet schedule “Pacific amphibious fleet (ONR Basic Example)” and 1 from the test scenario “ARG-MEU workup (practice)”.
        ${args_text}=    Element Text    ${args}
        Should Not Contain    ${args_text}    %
        Should Not Contain    ${args_text}    (id${SPACE}
        Click Role Element    button    Show all 5 sources    within=${vehicles}
        Item With Text    ${vehicles}    li, [role=listitem]    7 from a feed that has since been removed (“Equipment from motorpool”)
        Data Checks    main
        Click Role Element    button    Show fewer    within=${vehicles}
    ELSE
        # No internal ids in where records came from.
        ${all}=    Execute Javascript    return document.querySelector('main').innerText;
        Should Not Contain    ${all}    (id${SPACE}
    END
    # Find by words; database names only on request.
    ${find}=    Wait For Role Element    searchbox    Find data
    Fill Field    ${find}    catalog
    Verify Role Element Visible    group    TAMCN catalog    exact=${True}
    Verify Role Element Hidden    group    Vehicles and trailers    exact=${True}
    Text Count In Should Be    body    tamcns    0
    Click Role Element    switch    Show database names
    Text Count In Should Be At Least    body    tamcns    1
    Click Role Element    switch    Show database names
    Fill Field    ${find}    ${EMPTY}
    # Browse: the Data browser on Equipment; open the first record and read where it came from.
    Click Role Element    link    Browse Vehicles and trailers    exact=${True}
    Location Should Match    /protected/admin/data-browser\\?t=equipment
    Verify Role Element Visible    heading    Equipment    exact=${True}    level=2
    Click Role Element    link    /^Open Equipment row/    index=0
    ${origin}=    Wait For Role Element    region    Where did this come from?
    IF    ${is_mock}
        Element Text Should Contain Now    ${origin}    Added by the data feed "CLB-7 motor pool" from the file motorpool-vehicles.csv.
        Element Text Should Contain Now    ${origin}    Load 377
        Verify Role Element Visible    link    CLB-7 motor pool    within=${origin}
    ELSE
        Element Text Should Match Now    ${origin}    \\w
    END
    Press Escape
    # Set up a feed: Add data opens with the kind already picked (nothing is made until a file is chosen).
    Go Data Page    protected/admin/data
    Click Role Element    link    Set up a feed for Vehicles and trailers    exact=${True}
    Location Should Match    /protected/admin/feeds\\?add=new&type=equipment
    ${wizard}=    Wait For Role Element    dialog
    Wait Until Keyword Succeeds    20s    250ms    Equipment Kind Should Be Checked
    Close Dialog With Cancel Or Escape    ${wizard}
    Data Writes Should Not Have Been Tried

Check Data Home File Import
    ${is_mock}=    Is Mock Mode
    Open Data Home
    ${vehicles}=    Wait For Role Element    group    Vehicles and trailers    exact=${True}
    ${has}=    Run Keyword And Return Status    Verify Role Element Visible    list    File imports    within=${vehicles}    timeout=10
    Skip Live If    not ${has}    No vehicles file was ever imported on this site (Data home lists no File imports for Vehicles and trailers).
    ${imports}=    Wait For Role Element    list    File imports    within=${vehicles}
    IF    ${is_mock}
        Element Text Should Contain Now    ${imports}    d8-vehicles.csv
        Element Text Should Contain Now    ${imports}    12 added, 3 changed, 1 skipped
        Element Text Should Contain Now    ${imports}    by walk.admin
        Element Text Should Contain Now    ${imports}    vehicles-old.xlsx
        Element Text Should Contain Now    ${imports}    nothing was saved
    ELSE
        Element Text Should Match Now    ${imports}    by \\S+
    END
    Data Checks    main
    IF    not ${is_mock}
        Data Writes Should Not Have Been Tried
        RETURN
    END
    # The second vehicle came from that file: its origin names the file, who and the day.
    Click Role Element    link    Browse Vehicles and trailers    exact=${True}
    Verify Role Element Visible    heading    Equipment    exact=${True}    level=2
    Click Role Element    link    /^Open Equipment row/    index=1
    ${origin}=    Wait For Role Element    region    Where did this come from?
    Element Text Should Contain Now    ${origin}    Imported from the file d8-vehicles.csv by walk.admin on 22 Nov 2026.
    Element Text Should Contain Now    ${origin}    by a file import
    Element Text Should Contain Now    ${origin}    Equipment import 12, run by walk.admin
    Data Checks    main

# ==============================================================================
# demo-apps.spec.ts
# ==============================================================================
Demo Apps Seed
    [Documentation]    openApps' seeds: the mock's roles, its list of demo apps (with Hello) and the site's demo origin.
    [Arguments]    ${roles}    ${extra}=${False}    ${site}=on
    ${list}=    Set Variable If    ${extra}    ${DEMO_APPS_LIST}    ${EMPTY}
    ${js}=    Evaluate    "localStorage.setItem('gladm.mock.roles', %s);" % json.dumps($roles) + ("localStorage.setItem('gladm.mock.demoApps', %s);" % json.dumps($list) if $list else '') + ("localStorage.setItem('gladm.mock.flightsched', 'off');" if $site == 'off' else '')    modules=json
    RETURN    ${js}

Open Apps Page
    [Arguments]    ${width}    ${height}    ${seed}=${NONE}    ${local_user}=${NONE}
    Open Data Page    protected/apps    ${width}    ${height}    seeds=${seed}    local_user=${local_user}    what=Your apps
    Wait Until Element Is Visible    css:[data-slot=apps-page]    timeout=45s
    Wait For App Shell

Check Built In Demo Tiles
    [Arguments]    ${width}    ${height}
    ${seed}=    Demo Apps Seed    ${DEMO_VIEWER}
    Open Apps Page    ${width}    ${height}    ${seed}
    FOR    ${id}    IN    flightsched    dtflighttest    readyroom
        Wait Until Element Is Visible    css:[data-slot=${id}-tile]
    END
    Attribute Should Become    css:[data-slot=flightsched-launch]    href    https://flightsched.gladm/
    Attribute Should Become    css:[data-slot=readyroom-launch]    href    https://flightsched.gladm/ready-room/
    Css Count Should Be    [data-slot=hello-tile]    0

Check Added Demo Tile
    [Arguments]    ${width}    ${height}
    ${seed}=    Demo Apps Seed    ${DEMO_VIEWER}    ${True}
    Open Apps Page    ${width}    ${height}    ${seed}
    ${tile}=    Css Element    [data-slot=hello-tile]
    ${link}=    Wait For Role Element    link    /Hello \\(demo\\).*opens in a new tab/    within=${tile}
    Element Attribute Value Should Be    ${link}    href    https://flightsched.gladm/hello/
    Element Attribute Value Should Be    ${link}    target    _blank
    Element Attribute Value Should Be    ${link}    rel    noopener noreferrer
    Page Overflow Should Be At Most    0
    ${url}=    Address Of New Tab After Click    ${link}
    Should Start With    ${url}    https://flightsched.gladm/hello/

Check No Demo Tiles For An S4
    [Arguments]    ${width}    ${height}
    ${seed}=    Demo Apps Seed    ${S4_ROLES}    ${True}
    Open Apps Page    ${width}    ${height}    ${seed}    local_user=demo.unitsupervisor
    ${live}=    Is Live Mode
    IF    ${live}
        ${roles}=    Account Roles
        Skip If    'DEMOVIEWER' in $roles    The live account may see demo apps (Demo apps viewer), so it is not an S-4 without them.
    END
    Wait Until Element Is Visible    css:[data-slot=app-tile]
    Css Count Should Be    [data-slot$=-tile][data-slot^=hello]    0
    FOR    ${id}    IN    flightsched    dtflighttest    readyroom
        Css Count Should Be    [data-slot=${id}-tile]    0
    END
    Data Writes Should Not Have Been Tried

Check No Demo Tiles Without Origin
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${seed}=    Demo Apps Seed    ${DEMO_VIEWER}    ${True}    off
    Open Apps Page    ${width}    ${height}    ${seed}
    IF    not ${is_mock}
        ${me}=    Api Call    GET    /me/access
        ${origin}=    Evaluate    bool((($me['body'] or {}).get('features') or {}).get('flightsched'))
        Skip If    ${origin}    This site has the demo origin (features.flightsched), so its demo apps show.
    END
    Wait Until Element Is Visible    css:[data-slot=apps-page]
    Css Count Should Be    [data-slot=hello-tile]    0
    Css Count Should Be    [data-slot=flightsched-tile]    0
    Data Writes Should Not Have Been Tried

# ==============================================================================
# import-marking-guard.spec.ts
# ==============================================================================
Open Personnel Import
    [Arguments]    ${width}    ${height}    ${seeds}=${NONE}
    Open Data Page    protected/records/import?kind=personnel    ${width}    ${height}    seeds=${seeds}    what=Import personnel
    Main Heading Should Be    Import personnel

Check Marking Guard
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Personnel Import    ${width}    ${height}
    ${has}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:main [data-testid=site-data-notice]    timeout=10s
    Skip Live If    not ${has}    This site holds CUI (MCEN): it shows no notice and takes marked files.
    ${notice}=    Get WebElement    css:main [data-testid=site-data-notice]
    Element Text Should Become    ${notice}    ${MARKING_NOTICE}
    # Above the file picker, and inside the page width.
    ${place}=    Execute Javascript
    ...    const n = arguments[0].getBoundingClientRect(); const d = document.querySelector('main [data-testid=import-drop]').getBoundingClientRect();
    ...    return {above: n.y < d.y, inside: n.x + n.width <= window.innerWidth};
    ...    ARGUMENTS    ${notice}
    Should Be True    ${place}[above]    The notice is not above the file picker.
    Should Be True    ${place}[inside]    The notice reaches past the page width.
    ${input}=    Labelled Control    main    Personnel import file
    Choose Data File    ${input}    roster.csv    CUI    EDIPI,Last Name    1,Smith
    Live Stops Before    Import (the file is sent to the server, which refuses it)
    Click Role Element    button    Import    exact=${True}    within=main
    ${alert}=    Wait For Role Element    alert    Nothing was saved from “roster.csv”.    within=main    timeout=30
    Element Text Should Contain Now    ${alert}    This site holds unclassified data only. Load this on MCEN.
    Element Text Should Contain Now    ${alert}    This file is marked CUI
    ${words}=    Element Text    ${alert}
    Should Not Contain    ${words}    Fix the file, then import the whole file again.
    ${result}=    Count Role Elements    region    Import result    within=main
    Should Be Equal As Integers    ${result}    0

Check CUI Site
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${seed}=    Seed Script    gladm.mock.importMaxMarking=CUI
    Open Personnel Import    ${width}    ${height}    ${seed}
    Wait Until Element Is Visible    css:main [data-testid=import-drop]    timeout=20s
    IF    not ${is_mock}
        ${notice}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:main [data-testid=site-data-notice]    timeout=5s
        Skip If    ${notice}    ${CUI_SITE_REASON}
    END
    Css Count Should Be    main [data-testid=site-data-notice]    0
    Data Writes Should Not Have Been Tried

Check System Card
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Data Page    protected/admin    ${width}    ${height}    roles=${DT_SSP}    what=Admin
    Skip Live Unless Account Has    SystemSupportPersonnel
    ${system}=    Wait For Role Element    region    System    exact=${True}    within=main    timeout=20
    ${facts}=    Css Element    [data-testid=site-data-facts]    ${system}    timeout=20s
    IF    ${is_mock}
        Element Text Should Contain Now    ${facts}    Holds:UNCLASSIFIED    timeout=20s
        Element Text Should Contain Now    ${facts}    Test data:on
    ELSE
        Element Text Should Match Now    ${facts}    Holds: ?[A-Z]    timeout=20s
        Element Text Should Match Now    ${facts}    Test data: ?(on|off)
    END
    Data Writes Should Not Have Been Tried

# ==============================================================================
# test-as-admin.spec.ts and test-as-effective-roles.spec.ts
# ==============================================================================
Server Roles Seed
    [Documentation]    asRoles + serverSays: the session token's roles and the roles GET /me/access answers (mock only).
    [Arguments]    ${roles}    ${server}
    ${js}=    Seed Script    gladm.mock.roles=${roles}    gladm.mock.serverRoles=${server}
    RETURN    ${js}

Skip Live Unless Account Lacks Any
    [Documentation]    Live: a refusal test needs an account with none of @{roles}; skips when it has one.
    [Arguments]    @{roles}
    ${live}=    Is Live Mode
    IF    not ${live}    RETURN
    ${mine}=    Account Roles
    ${has}=    Evaluate    (lambda roles, mine: [r for r in roles if r in mine])($roles, $mine)
    Skip If    $has    The live account has ${has}, so it is not refused; the refusal runs on local and mock.

Start Local Test As Session For
    [Documentation]    Local: ${login} starts Test as ${position} at the first practice unit (POST /testing/acting, as the
    ...                sheet's Start does), in a browser of its own that is then closed; the teardown stops it if it is
    ...                still open. Returns the practice unit's name.
    [Arguments]    ${login}    ${position}=DISPATCHER
    Open E2E Desktop Browser    local_user=${login}
    Note Test As Started By    ${login}
    ${units}=    Api Call    GET    /testing/acting/practice-units
    ${unit}=    Evaluate    next(iter($units['body'] or []), None)
    Skip If    $unit is None    No practice unit is listed on the local stack, and Test as may only run at one here.
    ${started}=    Api Call    POST    /testing/acting    ${{ {'position': $position, 'unitId': $unit['unitId']} }}
    Should Be True    200 <= ${started}[status] < 300    ${login} could not start Test as: ${started}[body]
    Close E2E Browser
    RETURN    ${unit}[name]

Check Practice Units And Sessions
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    IF    ${is_local}
        ${tester_unit}=    Start Local Test As Session For    ${LOCAL_TESTER_USER}
    END
    Open Data Page    protected/admin/testing/practice-units    ${width}    ${height}    extra_roles=["SystemSupportPersonnel", "TESTLEAD"]
    ...    touch=${False}    what=Practice units
    Wait For Loader Dismissed
    Verify Role Element Visible    heading    Practice units    exact=${True}    level=1
    IF    ${is_mock}
        Text Count In Should Be At Least    body    Combat Logistics Battalion-5    1
        Shows Text    body    Scenario: Battalion field exercise
    ELSE
        Scope Text Should Match    main    Practice units now \\(\\d+\\)|No practice units
    END
    Data Checks    main
    # 1. Add a real unit with a reason.
    ${unit_name}=    Set Variable If    ${is_mock}    1st Marine Logistics Group    ${LOCAL_PRACTICE_REAL_UNIT}
    Live Stops Before    Add practice unit (and End session)
    ${picker}=    Wait For Role Element    combobox    /Unit/
    Fill Field    ${picker}    ${unit_name}
    Click Role Element    option    /${unit_name}/    index=0    timeout=20
    ${reason}=    Labelled Control    main    Reason (needed: real unit)
    Wait Until Element Is Visible    ${reason}
    Click Role Element    button    Add practice unit
    Css Text Should Contain    \#practice-unit-reason-error    is a real unit, not test data
    Element Should Be Focused    ${reason}
    Css Count Should Be    [data-slot="practice-unit-error"]    0
    ${why}=    Set Variable If    ${is_mock}    Test round 3: S-4 guide at the MLG    E2E WP-14 test: S-4 guide (archived again at once)
    Fill Field    ${reason}    ${why}
    Click Role Element    button    Add practice unit
    ${added}=    Wait For Role Element    row    /${unit_name}/
    IF    ${is_local}
        ${list}=    Api Call    GET    /testing/acting/practice-units
        ${id}=    Evaluate    (lambda units, name: next((u['unitId'] for u in units if name in (u.get('name') or '')), None))($list['body'] or [], $unit_name)
        IF    $id is not None    Record Local Practice Unit    ${id}
    END
    Element Text Should Contain Now    ${added}    Real unit
    # 2. Archive it again (confirm first).
    Click Role Element    button    /^Archive/    within=${added}
    ${confirm}=    Wait For Role Element    alertdialog
    Element Text Should Contain Now    ${confirm}    Anyone testing there now goes back to their own unit
    Click Role Element    button    Archive    exact=${True}    within=[role="alertdialog"]
    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    row    /${unit_name}/    0    main
    IF    ${is_local}    Set Test Variable    ${DT_PRACTICE_UNITS_MADE}    ${EMPTY}
    # 3. Test sessions: open now and the last 7 days; End session.
    Go Data Page    protected/admin/testing/sessions
    Wait For Loader Dismissed
    ${open}=    Css Element    [data-slot="test-sessions-open"]
    ${who}=    Set Variable If    ${is_mock}    pfc.tester    ${LOCAL_TESTER_USER}
    Element Text Should Contain Now    ${open}    ${who}
    Element Text Should Contain Now    ${open}    Dispatcher
    IF    ${is_mock}
        Element Text Should Contain Now    ${open}    Moves back to HQ Co, 1st DSB when it ends
        ${ended}=    Css Element    [data-slot="test-sessions-ended"]
        Element Text Should Contain Now    ${ended}    Ended by walk.testlead
    ELSE
        Element Text Should Match Now    ${open}    Moves back to .+ when it ends
    END
    Data Checks    main
    ${row}=    Item With Text    ${open}    tr, [role=row], li    ${who}
    Click Role Element    button    /End/    within=${row}
    ${end}=    Wait For Role Element    alertdialog
    Element Text Should Contain Now    ${end}    ${who}
    Click Role Element    button    End session    within=[role="alertdialog"]
    IF    ${is_mock}
        Element Text Should Contain Now    ${open}    Nobody is using Test as right now.
    ELSE
        Wait Until Keyword Succeeds    15s    250ms    Element Text Should Not Have    css:[data-slot="test-sessions-open"]    ${who}
    END
    ${ended}=    Css Element    [data-slot="test-sessions-ended"]
    Element Text Should Contain Now    ${ended}    ${who}

Element Text Should Not Have
    [Arguments]    ${locator}    ${text}
    ${now}=    Get Text    ${locator}
    Should Not Contain    ${now}    ${text}

Open Test As Page
    [Documentation]    Opens ${path} as a tester: the mock's ${mock_roles} (gladm.mock.extraRoles or roles), demo.tester on
    ...                the local stack (never demo.all), the live account on live; the teardown stops Test as.
    [Arguments]    ${path}    ${extra_roles}=${NONE}    ${roles}=${NONE}
    Open Data Page    ${path}    extra_roles=${extra_roles}    roles=${roles}    touch=${False}
    ...    local_user=${LOCAL_TESTER_USER}    writes=${DT_TEST_AS_WRITES}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${login}=    Set Variable If    $TARGET == 'local'    ${LOCAL_TESTER_USER}    ${NONE}
        IF    $login is not None    Note Test As Started By    ${login}
        IF    $login is None    Set Test Variable    ${DT_LIVE_TEST_AS}    ${True}
    END
    Wait For Loader Dismissed

Start Test As At Practice Unit
    [Documentation]    In the open Test as sheet: ${position}, at ${mock_unit} in mock mode (none: the default) or the first
    ...                practice unit on local and live; Start testing; the banner says Testing as ${position}.
    [Arguments]    ${position}    ${mock_unit}=${NONE}
    ${is_mock}=    Is Mock Mode
    Pick Test As Position    ${position}
    IF    ${is_mock}
        IF    $mock_unit is not None
            ${unit}=    Labelled Control    [role="dialog"]    Unit
            Select From List By Label    ${unit}    ${mock_unit}
        END
    ELSE
        Pick First Practice Unit
    END
    Click Role Element    button    Start testing    within=[role="dialog"]
    Css Text Should Contain    [data-slot="test-as-banner"]    Testing as ${position}    timeout=20s
    IF    not ${is_mock}    Test As Banner Should Be At A Practice Unit

Check Test As Admin Words
    Open Test As Page    protected/today    extra_roles=["TESTER"]
    Open Test As Sheet From Menu
    Start Test As At Practice Unit    Dispatcher
    Goto E2E App    protected/admin/feeds
    Wait For Loader Dismissed
    Css Text Should Be    [data-slot="denied-test-as"]    Not available while you are using Test as. Stop Test as first.    timeout=20s
    ${ask}=    Count Role Elements    link    Request access
    Should Be Equal As Integers    ${ask}    0
    Click Role Element    button    Stop Test as
    Css Gone    [data-slot="test-as-banner"]
    Data Writes Should Not Have Been Tried

Check J58 Test As Supervisor
    Open Test As Page    protected/today    roles=${TESTER_ONLY}
    Open Test As Sheet From Menu
    Start Test As At Practice Unit    Supervisor (MTO)    CLB-5 (practice)
    # The app switcher is there; Future ops from it.
    ${switcher}=    Css Element    header [data-slot=app-switcher], [role=banner] [data-slot=app-switcher]
    Click Element    ${switcher}
    ${item}=    Item With Text    body    [data-slot=app-switcher-item]    Future ops
    Click Element    ${item}
    Verify Role Element Visible    heading    Future ops    exact=${True}    level=1    timeout=30
    Location Should Match    /protected/future-ops/?$
    # Plan the move.
    Goto E2E App    protected/plans/move/new
    Verify Role Element Visible    region    Ready to plan?    timeout=30
    Location Should Match    /protected/plans/move/new
    Data Writes Should Not Have Been Tried

# ==============================================================================
# test-data.spec.ts
# ==============================================================================
Open Test Data
    [Arguments]    ${width}    ${height}    ${path}=protected/admin/system/testData    ${seeds}=${NONE}
    ...    ${extra_roles}=${DT_SSP_EXTRA}    ${local_user}=${NONE}
    Open Data Page    ${path}    ${width}    ${height}    extra_roles=${extra_roles}    seeds=${seeds}
    ...    local_user=${local_user}    what=Test data

Open Palette For Size
    [Documentation]    Mod+K on desktop (the shortcut the Search button advertises), the Search button on phones.
    ${phone}=    Is Phone Size
    IF    ${phone}
        Open Command Palette With Button
    ELSE
        Open Command Palette With Shortcut
    END
    ${dialog}=    Wait For Role Element    dialog    Search
    RETURN    ${dialog}

Run Palette Command
    [Documentation]    Types into the palette and runs the first option matching ${option} (/regex/).
    [Arguments]    ${typed}    ${option}
    ${dialog}=    Open Palette For Size
    Fill Role Element    combobox    ${NONE}    ${typed}    within=${dialog}
    ${match}=    Wait For Role Element    option    ${option}    within=${dialog}
    # On a phone a toast can sit over the list, so the option is pressed by script (cmdk runs it on click).
    Execute Javascript    arguments[0].click();    ARGUMENTS    ${match}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}

Palette Offers
    [Documentation]    How many options matching ${option} the palette shows for ${typed}, after a moment.
    [Arguments]    ${typed}    ${option}
    ${dialog}=    Open Palette For Size
    Fill Role Element    combobox    ${NONE}    ${typed}    within=${dialog}
    Sleep    1s
    ${n}=    Count Role Elements    option    ${option}    within=${dialog}
    Press Escape
    RETURN    ${n}

Check Test Data Convoys
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    Open Test Data    ${width}    ${height}
    Skip Live Unless Account Has    SystemSupportPersonnel
    IF    ${is_local}
        ${status}=    Scenario Status    moving-convoys
        Skip If    $status not in (None, 'not_loaded', 'removed')    Moving convoys is loaded already (${status}): another run may be using it, so it is left alone.
    END
    IF    ${is_mock}
        ${available}=    Css Element    [data-group="available"]
        Verify Role Element Visible    heading    Available (6)    within=${available}
        Css Count Should Be    [data-group="loaded"]    0
    END
    # The search box narrows the rows as you type.
    ${find}=    Wait For Role Element    searchbox    Find a scenario
    Fill Field    ${find}    stay-out
    Verify Role Element Visible    region    Route planner networks
    Verify Role Element Hidden    region    Battalion field exercise
    Fill Field    ${find}    ${EMPTY}
    Verify Role Element Visible    region    Battalion field exercise
    Live Stops Before    Load scenario: Moving convoys (it loads practice convoys for everyone)
    # Ctrl K: Load scenario: Moving convoys (practice). A toast says when it is in.
    IF    ${is_local}    Record Local Scenario Loaded    moving-convoys
    Run Palette Command    load moving    /Load scenario: Moving convoys/
    Shows Text    body    Moving convoys (practice) loaded    timeout=60s
    ${loaded}=    Css Element    [data-group="loaded"]
    ${row}=    Wait For Role Element    region    Moving convoys (practice)    within=${loaded}    timeout=30
    Css Element    [data-slot="practice-convoy-controls"]    ${row}
    # Ctrl K: convoys start; the Practice pill shows on every page. Start keeps them going until Stop.
    Run Palette Command    convoys start    /Convoys: Start.*They keep going until you stop them/
    Shows Text    body    Practice convoys started. They keep going until you stop them.
    ${pill}=    Css Element    [data-slot="practice-pill"]    timeout=15s
    Attribute Should Become    css:[data-slot="practice-pill"]    data-state-practice    RUNNING
    ${running}=    Css Element    [data-group="running"]    timeout=15s
    ${row}=    Wait For Role Element    region    Moving convoys (practice)    within=${running}
    ${controls}=    Css Element    [data-slot="practice-convoy-controls"]    ${row}
    ${phone}=    Is Phone Size
    IF    not ${phone}
        Verify Role Element Visible    button    /Pause/    within=${controls}
    END
    ${loop}=    Count Role Elements    switch    /Loop/
    Should Be Equal As Integers    ${loop}    0
    IF    ${phone}
        Click Role Element    button    More convoy controls    within=${row}
        Verify Role Element Visible    menuitem    Stop (back to the start)
        ${loop_item}=    Count Role Elements    menuitemcheckbox    /Loop/
        Should Be Equal As Integers    ${loop_item}    0
        Press Escape
    END
    ${loops}=    Palette Offers    convoys loop    /Convoys: Loop/
    Should Be Equal As Integers    ${loops}    0
    Axe Clean In    [data-scenario="moving-convoys"]
    # The pill, from another page: Stop puts them back at their start and the pill goes away.
    Go Data Page    protected/today
    ${pill}=    Css Element    [data-slot="practice-pill"]    timeout=15s
    Click Element    ${pill}
    ${stop}=    Wait For Role Element    menuitem    Stop (back to the start)
    ${loop_menu}=    Count Role Elements    menuitem    /Loop/
    Should Be Equal As Integers    ${loop_menu}    0
    Click Element    ${stop}
    Shows Text    body    Practice convoys stopped and back at their start
    Css Gone    [data-slot="practice-pill"]
    # Loaded only: the loaded rows.
    Go Data Page    protected/admin/system/testData
    Click Role Element    switch    Loaded only
    Verify Role Element Visible    region    Moving convoys (practice)
    Verify Role Element Hidden    region    Battalion field exercise
    # Ctrl K: Remove scenario opens this page's Remove dialog (the name typed in to confirm).
    Run Palette Command    remove moving    /Remove scenario: Moving convoys/
    ${dialog}=    Dialog Named    Remove Moving convoys (practice)?    role=alertdialog
    Fill Labelled    ${dialog}    Type moving-convoys to confirm    moving-convoys
    Click Role Element    button    Remove    exact=${True}    within=[role="alertdialog"]
    IF    ${is_mock}
        Verify Role Element Visible    heading    No scenario is loaded    timeout=30
    ELSE
        # The site's other loaded scenarios stay: only this one goes.
        Wait Until Keyword Succeeds    60s    1s    Scenario Should Be Gone    moving-convoys
        Set Test Variable    ${DT_SCENARIOS_LOADED}    ${EMPTY}
    END
    Scroll Overflow Should Be At Most    1

Scenario Should Be Gone
    [Arguments]    ${key}
    ${now}=    Scenario Status    ${key}
    Should Contain Any    ${now}    not_loaded    removed

Check Test Data Not Offered
    [Arguments]    ${width}    ${height}
    Open Test Data    ${width}    ${height}    path=protected/today    extra_roles=[]    local_user=${DT_LOCAL_DISPATCHER}
    Skip Live Unless Account Lacks    SystemSupportPersonnel
    ${convoys}=    Palette Offers    convoys    /Convoys: /
    Should Be Equal As Integers    ${convoys}    0
    ${load}=    Palette Offers    load scenario    /Load scenario/
    Should Be Equal As Integers    ${load}    0
    Css Count Should Be    [data-slot="practice-pill"]    0
    Data Writes Should Not Have Been Tried

Check Test Data Bar
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Test Data    ${width}    ${height}
    Skip Live Unless Account Has    SystemSupportPersonnel
    ${bar}=    Wait For Role Element    region    Test data at a glance
    IF    ${is_mock}
        Css Text Should Contain    [data-tile="loaded"]    0
        Css Text Should Contain    [data-tile="refresh"]    Off
        ${row}=    Wait For Role Element    region    Battalion field exercise
        Click Role Element    button    Load    exact=${True}    within=${row}
        Css Element    [data-slot="scenario-result"]    ${row}    timeout=20s
        Css Text Should Contain    [data-tile="loaded"]    1
        Css Text Should Contain    [data-tile="stale"]    1
        ${stale}=    Css Element    [data-slot="scenario-stale"]    ${row}
        Element Text Should Contain Now    ${stale}    Out of date: its newest date is
        Element Text Should Contain Now    ${stale}    The daily refresh is off for it
    ELSE
        Css Text Should Match    [data-tile="loaded"]    \\d
        Css Text Should Match    [data-tile="refresh"]    \\w
        ${loaded}=    Run Keyword And Ignore Error    Css Element    [data-group="loaded"] [data-scenario]    timeout=5s
        Skip If    '${loaded}[0]' != 'PASS'    No test scenario is loaded on this site (the bar was checked).
        ${row}=    Set Variable    ${loaded}[1]
    END
    # What's in it: the apps that use it and one Data browser link per table.
    Click Role Element    button    What's in it    within=${row}
    ${used}=    Css Element    [data-slot="scenario-used-by"]    ${row}
    IF    ${is_mock}
        Element Text Should Contain Now    ${used}    Apps: TCPT, Supply
    ELSE
        Element Text Should Contain Now    ${used}    Apps:
    END
    ${browse}=    Css Element    [data-slot="scenario-browse"]    ${row}
    ${units}=    Set Variable If    ${is_mock}    /^Units/    ${NONE}
    ${link}=    Wait For Role Element    link    ${units}    within=${browse}
    Scroll Element Into View    ${link}
    ${scenario}=    Get Element Attribute    ${row}    data-scenario
    Axe Clean In    [data-scenario="${scenario}"]
    Axe Clean In    [data-slot="test-data-summary"]
    # The Data browser opens on that table with only the scenario's rows, and goes back.
    Click Element    ${link}
    Main Text Should Match Line    Only the rows the test scenario
    IF    ${is_mock}
        Shows Text    body    Alpha Company
        Text Count In Should Be    body    1st Transportation Support Bn    0
    END
    Click Role Element    link    Back to Test data
    # Practice files: the same made-up files as Future ops, with how current each is.
    ${files}=    Wait For Role Element    region    Practice files
    ${pdf}=    Wait For Role Element    link    /PDF/    within=${files}
    Attribute Should Match    ${pdf}    href    files/fops/.*\\.pdf$
    IF    ${is_mock}
        Attribute Should Match    ${pdf}    href    files/fops/OPORD-03-26-practice\\.pdf$
        ${r001}=    Wait For Role Element    link    /R-001 extract/    within=${files}
        Element Text Should Contain Now    ${r001}    updated to 20 Nov 2026
    ELSE
        ${r001}=    Wait For Role Element    link    /R-001 extract/    within=${files}
        Element Text Should Match Now    ${r001}    updated to \\d{1,2} \\w{3} \\d{4}
    END
    Data Writes Should Not Have Been Tried

Check Test Data Needs
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${seed}=    Seed Script    gladm.mock.guideManifest=${J71_MANIFEST}
    Open Test Data    ${width}    ${height}    seeds=${seed}
    Skip Live Unless Account Has    SystemSupportPersonnel
    Fill Role Element    searchbox    Find a scenario    future ops
    ${base}=    Wait For Role Element    region    Battle management: CLB-92 in Operation STONE ANVIL (practice)
    ${inputs}=    Wait For Role Element    region    Future ops planning inputs: CLB-92 (TEST data)
    ${iron}=    Wait For Role Element    region    Future ops: 1st DSB in Operation IRON TIDE (TEST data)
    ${base_status}=    Set Variable    ${NONE}
    IF    not ${is_mock}
        ${base_status}=    Scenario Status    logc2-clb
    END
    ${needs}=    Css Element    [data-slot="scenario-needs"]    ${inputs}
    IF    ${is_mock} or $base_status in ('not_loaded', 'removed')
        Element Text Should Contain Now    ${needs}    Needs: Battle management: CLB-92 in Operation STONE ANVIL (practice) (logc2-clb), not loaded. Load both loads it first.
    ELSE
        Element Text Should Contain Now    ${needs}    Needs: Battle management: CLB-92 in Operation STONE ANVIL (practice) (logc2-clb)
    END
    ${base_needs}=    Execute Javascript    return arguments[0].querySelectorAll('[data-slot="scenario-needs"]').length;    ARGUMENTS    ${base}
    Should Be Equal As Integers    ${base_needs}    0
    FOR    ${row}    IN    ${base}    ${inputs}    ${iron}
        ${by}=    Css Element    [data-slot="scenario-needed-by"]    ${row}
        IF    ${is_mock}
            Element Text Should Become    ${by}    Needed by: J71 Future ops
        ELSE
            Element Text Should Contain Now    ${by}    J71 Future ops
        END
    END
    ${iron_units}=    Css Element    [data-slot="scenario-test-as-units"]    ${iron}
    Element Text Should Contain Now    ${iron_units}    needs practice unit 1-DSB
    IF    ${is_mock}
        Element Text Should Contain Now    ${iron_units}    Test as: needs practice unit 1-DSB (not listed yet).
        Verify Role Element Visible    button    Add 1-DSB to practice units    within=${iron}
    END
    ${base_loaded}=    Evaluate    ${is_mock} or $base_status in ('not_loaded', 'removed')
    IF    ${base_loaded}
        ${load_both}=    Wait For Role Element    button    Load both    within=${inputs}
        ${base_units}=    Css Element    [data-slot="scenario-test-as-units"]    ${base}
        Element Text Should Contain Now    ${base_units}    needs practice unit CLB-92 (prac) (not listed yet; add it after Load).
        ${add}=    Count Role Elements    button    /to practice units/    within=${base}
        Should Be Equal As Integers    ${add}    0
    END
    Axe Clean In    [data-scenario="fops-inputs-test"]
    Axe Clean In    [data-scenario="fops-1dsb-test"]
    IF    not ${is_mock}
        Data Writes Should Not Have Been Tried
        Pass Execution    Stops before Load both on ${TARGET}: ${J71_MANIFEST_REASON}
    END
    # Load both: STONE ANVIL first, then the planning inputs; both end up under Loaded.
    Click Element    ${load_both}
    ${also}=    Css Element    [data-slot="scenario-also-loaded"]    ${inputs}    timeout=20s
    Element Text Should Contain Now    ${also}    Loaded first, as it needs it: Battle management: CLB-92 in Operation STONE ANVIL (practice).    timeout=20s
    ${loaded}=    Css Element    [data-group="loaded"]
    Verify Role Element Visible    region    Battle management: CLB-92 in Operation STONE ANVIL (practice)    within=${loaded}
    Verify Role Element Visible    region    Future ops planning inputs: CLB-92 (TEST data)    within=${loaded}
    Element Text Should Contain Now    ${needs}    (logc2-clb), loaded.
    Scroll Overflow Should Be At Most    1

# ==============================================================================
# testing.spec.ts, testing-lead.spec.ts and testing-pictures.spec.ts
# ==============================================================================
Open My Testing
    [Arguments]    ${width}    ${height}    ${extra_roles}    ${rounds}=${NONE}    ${local_user}=${NONE}    ${path}=protected/testing
    ${seed}=    Set Variable If    $rounds is None    ${NONE}    localStorage.setItem('gladm.mock.testingRounds', '${rounds}');
    Open Data Page    ${path}    ${width}    ${height}    extra_roles=${extra_roles}    seeds=${seed}    theme=light
    ...    touch=${False}    local_user=${local_user}    what=My testing
    Wait For Loader Dismissed

Testing Checks
    [Documentation]    checks(page): axe on main, then the document does not scroll sideways.
    Settle Animations
    Axe Clean In    main
    Document Should Not Scroll Sideways

Step Card
    [Arguments]    ${key}
    ${el}=    Css Element    [data-slot="testing-step"][data-step="${key}"]
    RETURN    ${el}

Check Testing Empty State
    [Documentation]    no-guides: a tester with no guides; no-round: a test lead with no round; closed: a test lead after a
    ...                round closed.
    [Arguments]    ${state}    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${roles}=    Set Variable If    $state == 'no-guides'    ["TESTER"]    ["TESTLEAD"]
    ${mode}=    Set Variable If    $state == 'closed'    closed    none
    ${login}=    Set Variable If    $state == 'no-guides'    ${LOCAL_TESTER_USER}    ${NONE}
    Open My Testing    ${width}    ${height}    ${roles}    ${mode}    ${login}
    Skip If Live Page Denied    My testing
    ${slot}=    Set Variable If    $state == 'no-guides'    testing-no-guides    ${{ 'testing-lead' if $state == 'no-round' else 'testing-earlier' }}
    ${shown}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="${slot}"]    timeout=15s
    IF    not ${is_mock}
        Skip If    not ${shown}    This account on ${TARGET} is not in that state (no [data-slot="${slot}"]: it has guides, an open round or no earlier round).
    END
    ${box}=    Get WebElement    css:[data-slot="${slot}"]
    IF    $state == 'no-guides'
        Element Text Should Contain Now    ${box}    No guides yet
        Element Text Should Contain Now    ${box}    Your test lead gives them out when they start a round.
    ELSE IF    $state == 'no-round'
        ${open}=    Run Keyword And Return Status    Element Text Should Contain Now    ${box}    Start a round to give testers their guides.    timeout=5s
        Skip If    not ${open}    A test round is open on ${TARGET}, so the lead is not in the no-round state.
        Element Text Should Contain Now    ${box}    Start a round → Give guides → Testers check them → See progress → Close round
    ELSE
        Element Text Should Contain Now    ${box}    Earlier rounds
        IF    ${is_mock}
            Element Text Should Contain Now    ${box}    Round 1 · closed
            Element Text Should Contain Now    ${box}    walk.tester: 0 of 1 guides done
            Element Text Should Contain Now    ${box}    Sgt Tester: 1 of 1 guides done
        ELSE
            Element Text Should Match Now    ${box}    · closed
            Element Text Should Match Now    ${box}    : \\d+ of \\d+ guides done
        END
        ${close}=    Count Role Elements    button    Close round    within=${box}
        Should Be Equal As Integers    ${close}    0
    END
    Text Count In Should Be    body    /Tester \\d+/    0
    Testing Checks
    Data Writes Should Not Have Been Tried

Check Testing What It Is
    [Arguments]    ${width}    ${height}
    Open My Testing    ${width}    ${height}    ${DT_SSP_EXTRA}    local_user=${DT_LOCAL_SSP_LOGIN}
    Skip Live Unless Account Has    SystemSupportPersonnel
    Skip Live Unless Account Lacks Any    TESTER    TESTLEAD
    ${box}=    Css Element    [data-slot="testing-what-it-is"]    timeout=20s
    Element Text Should Contain Now    ${box}    What this page is for
    Element Text Should Contain Now    ${box}    The Tester and Test lead roles are set in Admin › Users.
    ${start}=    Count Role Elements    button    Start a round
    Should Be Equal As Integers    ${start}    0
    Testing Checks
    Click Role Element    link    Admin › Users    within=${box}
    Location Should Match    /protected/admin/users
    Data Writes Should Not Have Been Tried

Start Local Test Round
    [Documentation]    Local: a round of the test's own, "E2E WP-14 round" (POST /testing/rounds, then its start), closed in
    ...                the teardown. Skips when another round is open (only one may be: someone else is testing).
    ${now}=    Api Call    GET    /testing/me
    ${open}=    Evaluate    ($now['body'] or {}).get('openRound')
    Skip If    $open    A test round is open on the local stack already (${open}); it is left alone.
    ${made}=    Api Call    POST    /testing/rounds    ${{ {'name': 'E2E WP-14 round'} }}
    Should Be True    200 <= ${made}[status] < 300    Making a test round was refused: ${made}[body]
    ${id}=    Set Variable    ${made}[body][id]
    Record Local Test Round    ${id}
    ${started}=    Api Call    POST    /testing/rounds/${id}/start    ${{ {} }}
    Should Be True    200 <= ${started}[status] < 300    Starting test round ${id} was refused: ${started}[body]
    RETURN    ${id}

Check Give The Pack
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    Open My Testing    ${width}    ${height}    ["TESTLEAD"]
    IF    ${is_local}
        Start Local Test Round
        Reload Page
        Wait For Loader Dismissed
    END
    ${lead}=    Css Element    [data-slot="testing-lead"]    timeout=20s
    ${pack_name}=    Set Variable If    ${is_mock}    /MVCR1 – TCPT \\/ CLC2S \\(5 guides\\)/    /\\(\\d+ guides\\)/
    ${has}=    Run Keyword And Return Status    Wait For Role Element    radio    ${pack_name}    within=${lead}    timeout=10
    Skip Live If    not ${has}    The live account leads no open round with a pack to give.
    Verify Role Element Visible    radio    ${pack_name}    within=${lead}    checked=${True}
    ${words}=    Css Element    [data-slot="testing-pack"]    ${lead}
    IF    ${is_mock}
        Element Text Should Contain Now    ${words}    Start here 1 · TCPT 2 · Utilities 1 · CLC2S (LOGSTAT) 1
        Element Text Should Contain Now    ${words}    as the S-4 (Test as Unit supervisor)
    END
    ${tester}=    Set Variable If    ${is_mock}    Sgt Tester    ${LOCAL_TESTER_USER}
    Live Stops Before    Give (it gives the tester the pack's guides)
    Click Role Element    checkbox    ${tester}    within=${lead}
    Testing Checks
    ${give}=    Wait For Role Element    button    /^Give the pack \\(\\d+ guides\\)$/    within=${lead}
    ${label}=    Accessible Name    ${give}
    ${count}=    Evaluate    re.search(r'\\((\\d+) guides\\)', $label).group(1)    modules=re
    Click Element    ${give}
    Shows Text    body    ${count} assignments given to 1 tester
    Verify Role Element Visible    checkbox    ${tester}    within=${lead}    checked=${False}
    # A tier is still there.
    Click Role Element    radio    Tier 2: everything else people use    within=${lead}
    Verify Role Element Visible    button    Give Tier 2 guides    within=${lead}
    ${pack_words}=    Execute Javascript    return arguments[0].querySelectorAll('[data-slot="testing-pack"]').length;    ARGUMENTS    ${lead}
    Should Be Equal As Integers    ${pack_words}    0

Check J60 My Testing
    [Documentation]    Mock only (the mock's round and J01).
    [Arguments]    ${width}    ${height}
    Open My Testing    ${width}    ${height}    ["TESTER"]
    # 1. Help › Testing: My testing, the MVCR1 pack's guides in pack order, with progress.
    Verify Role Element Visible    heading    My testing    exact=${True}    level=1
    Css Text Should Be    [data-slot="testing-pack-order"]    MVCR1 – TCPT / CLC2S: work through these in order.
    Group Headings Should Be    Start here    TCPT    Utilities
    ${card}=    Item With Text    body    [data-slot="testing-guide"]    J01
    Element Text Should Contain Now    ${card}    0 of 4 steps
    Testing Checks
    # 2. Open the guide; answer steps 1 and 2.
    Click Element    ${card}
    Verify Role Element Visible    heading    /J01/    level=1
    ${s1}=    Step Card    step-1
    Click Role Element    radio    Matches    exact=${True}    within=${s1}
    Wait Until Keyword Succeeds    15s    250ms    Step Put Sent With Idempotency Key
    Element Text Should Become    ${{ $s1.find_element('css selector', '[data-slot="testing-save"]') }}    Saved
    ${s2}=    Step Card    step-2
    Click Role Element    radio    Doesn't match    exact=${True}    within=${s2}
    Fill Labelled    ${s2}    What is different or unclear?    The button says Send, not Submit.
    Element Text Should Become    ${{ $s2.find_element('css selector', '[data-slot="testing-save"]') }}    Saved
    Testing Checks
    # #885: step 1's words in parts.
    ${parts}=    Execute Javascript    return [...arguments[0].querySelectorAll('[data-slot="testing-step-words"] [data-slot="testing-step-part"]')].map((e) => e.textContent.trim());    ARGUMENTS    ${s1}
    Length Should Be    ${parts}    4
    Should Match Regexp    ${parts}[0]    ^What to do
    Should Match Regexp    ${parts}[1]    ^Why
    Should Match Regexp    ${parts}[2]    ^You should see
    Should Match Regexp    ${parts}[3]    ^Notes
    ${todo}=    Execute Javascript    return [...arguments[0].querySelectorAll('[data-slot="testing-step-words"] [data-part="do"] li')].map((e) => e.textContent.trim());    ARGUMENTS    ${s1}
    Should Be Equal    ${todo}    ${{ ['Open Requests.', 'Press New request.'] }}
    # 3. The step that needs Dispatcher at CLB-5: one Switch sets both.
    ${s3}=    Step Card    step-3
    ${prompt}=    Css Element    [data-slot="testing-needs"]    ${s3}
    Element Text Should Contain Now    ${prompt}    This step needs: Dispatcher at CLB-5
    Click Role Element    button    Switch    within=${prompt}
    ${posts}=    Wait Until Keyword Succeeds    10s    250ms    Acting Post Sent
    ${body}=    Evaluate    json.loads($posts[-1]['body'])    modules=json
    Should Be Equal    ${body}    ${{ {'position': 'DISPATCHER', 'unitId': 17} }}
    ${set}=    Css Element    [data-slot="testing-needs-set"]    ${s3}
    Element Text Should Contain Now    ${set}    You're set: Dispatcher at CLB-5
    Click Role Element    radio    Matches    exact=${True}    within=${s3}
    Element Text Should Become    ${{ $s3.find_element('css selector', '[data-slot="testing-save"]') }}    Saved
    ${s4}=    Step Card    step-4
    Element Text Should Contain Now    ${{ $s4.find_element('css selector', '[data-slot="testing-needs"]') }}    This step needs: General user
    # 4. A requirement the guide shows.
    ${req}=    Css Element    [data-slot="testing-requirement"]
    Click Role Element    radio    Verified    exact=${True}    within=${req}
    Element Text Should Contain Now    ${req}    Saved
    Testing Checks
    # #889: the requirement's steps as chips with their answers; a chip goes to the step.
    ${chips}=    Css Element    [data-slot="testing-req-steps"]    ${req}
    ${chip_texts}=    Get Role Elements Text    link    within=${chips}
    Should Be Equal    ${chip_texts}    ${{ ['Step 1 · Matches', "Step 2 · Doesn't match"] }}
    Click Role Element    link    Step 2 · Doesn't match    within=${chips}
    ${s2}=    Step Card    step-2
    ${h2}=    Wait For Role Element    heading    level=2    within=${s2}
    Element Should Be Focused    ${h2}
    Should Be In View    ${h2}
    # 5. Reload: every answer is still there.
    Reload Page
    Wait For Loader Dismissed
    Css Text Should Contain    [data-slot="testing-progress"]    3 of 4 steps checked
    ${s1}=    Step Card    step-1
    Verify Role Element Visible    radio    Matches    exact=${True}    within=${s1}    checked=${True}
    ${s2}=    Step Card    step-2
    ${note}=    Labelled Control    ${s2}    What is different or unclear?
    Field Value Should Be    ${note}    The button says Send, not Submit.
    ${req}=    Css Element    [data-slot="testing-requirement"]
    Verify Role Element Visible    radio    Verified    exact=${True}    within=${req}    checked=${True}
    # Back on My testing: #904 a chip per section hides it; Hide guides folds the round; both come back as they were.
    Goto E2E App    protected/testing
    Wait For Loader Dismissed
    ${card}=    Item With Text    body    [data-slot="testing-guide"]    J01
    Element Text Should Contain Now    ${card}    3 of 4 steps
    ${sections}=    Css Element    [data-slot="testing-section-chips"]
    Click Role Element    button    /^Utilities/    within=${sections}
    Group Headings Should Be    Start here    TCPT
    Testing Checks
    Click Role Element    button    Hide guides
    Css Gone    [data-slot="testing-guide"]
    Testing Checks
    Reload Page
    Wait For Loader Dismissed
    Click Role Element    button    Show guides
    Group Headings Should Be    Start here    TCPT
    ${sections}=    Css Element    [data-slot="testing-section-chips"]
    Click Role Element    button    /^Utilities/    within=${sections}
    Group Headings Should Be    Start here    TCPT    Utilities

Group Headings Should Be
    [Arguments]    @{expected}
    Wait Until Keyword Succeeds    10s    250ms    Group Headings Are    @{expected}

Group Headings Are
    [Arguments]    @{expected}
    ${now}=    Execute Javascript    return [...document.querySelectorAll('[data-slot="testing-guide-group"] h3')].filter((e) => e.getClientRects().length > 0).map((e) => e.textContent.trim());
    Should Be Equal    ${now}    ${expected}

Step Put Sent With Idempotency Key
    [Documentation]    The answer to step 1 is a PUT /testing/results/11/101 with an Idempotency-Key header.
    ${puts}=    Get Captured Fetch Requests    url_substring=/testing/results/11/101    method=PUT
    Should Not Be Empty    ${puts}
    ${headers}=    Evaluate    $puts[-1].get('headers') or {}
    ${key}=    Evaluate    next((v for k, v in $headers.items() if k.lower() == 'idempotency-key'), '')
    Should Not Be Empty    ${key}    The step's answer was sent without an Idempotency-Key.

Acting Post Sent
    ${posts}=    Get Captured Fetch Requests    url_substring=/testing/acting    method=POST
    Should Not Be Empty    ${posts}
    RETURN    ${posts}

Guide Card
    [Arguments]    ${short}
    ${el}=    Item With Text    body    [data-slot="testing-guide"]    ${short}
    RETURN    ${el}

Guide Cards Should Read
    [Documentation]    The shown guide cards, in order, match the regexes ${expected}.
    [Arguments]    @{expected}
    Wait Until Keyword Succeeds    10s    250ms    Guide Cards Read    @{expected}

Guide Cards Read
    [Arguments]    @{expected}
    ${now}=    Execute Javascript    return [...document.querySelectorAll('[data-slot="testing-guide"]')].filter((e) => e.getClientRects().length > 0).map((e) => e.textContent.replace(/\\s+/g, ' ').trim());
    Length Should Be    ${now}    ${{ len($expected) }}
    FOR    ${text}    ${want}    IN ZIP    ${now}    ${expected}
        Should Match Regexp    ${text}    ${want}
    END

Show Radios Should Read
    [Arguments]    @{expected}
    ${show}=    Wait For Role Element    radiogroup    Show
    Wait Until Keyword Succeeds    10s    250ms    Role Texts Are    radio    ${show}    @{expected}

Role Texts Are
    [Arguments]    ${role}    ${scope}    @{expected}
    ${now}=    Get Role Elements Text    ${role}    within=${scope}
    ${clean}=    Evaluate    [re.sub(r'\\s+', ' ', t).strip() for t in $now]    modules=re
    Should Be Equal    ${clean}    ${expected}

Check J60 Steps List
    [Documentation]    Mock only: the J60 / J01 / J49 guides of the mock's round.
    Open My Testing    1440    900    ["TESTER"]
    Show Radios Should Read    All (3)    Not started (3)    In progress (0)    Done (0)    Problems (0)
    # #1312: Find a guide lists only the guides that match, and the Show counts follow it.
    ${find}=    Wait For Role Element    searchbox    Find a guide
    Fill Field    ${find}    j60
    Guide Cards Should Read    J60
    Verify Role Element Visible    radio    All (1)
    Testing Checks
    Fill Field    ${find}    ${EMPTY}
    ${j60}=    Guide Card    J60
    Click Element    ${j60}
    Verify Role Element Visible    heading    /J60/    level=1
    Css Count Should Be    [data-slot="testing-step-nav"]    0
    ${s1}=    Step Card    step-1
    Click Role Element    radio    Matches    exact=${True}    within=${s1}
    Element Text Should Become    ${{ $s1.find_element('css selector', '[data-slot="testing-save"]') }}    Saved
    # J01: the Steps list beside the steps follows each answer.
    Goto E2E App    protected/testing
    Wait For Loader Dismissed
    ${j01}=    Guide Card    J01
    Click Element    ${j01}
    Verify Role Element Visible    heading    /J01/    level=1
    ${rail}=    Wait For Role Element    navigation    Steps in this guide
    Element Text Should Contain Now    ${rail}    Steps · 0 of 4 answered
    ${s1}=    Step Card    step-1
    Click Role Element    radio    Matches    exact=${True}    within=${s1}
    Element Text Should Become    ${{ $s1.find_element('css selector', '[data-slot="testing-save"]') }}    Saved
    ${s2}=    Step Card    step-2
    Click Role Element    radio    Confusing    exact=${True}    within=${s2}
    Element Text Should Become    ${{ $s2.find_element('css selector', '[data-slot="testing-save"]') }}    Saved
    # #726: Problems lists only the guides with a problem answer.
    Goto E2E App    protected/testing
    Wait For Loader Dismissed
    Click Role Element    radio    Problems (1)
    Location Should Match    [?&]show=problems
    Guide Cards Should Read    J01
    Testing Checks
    Click Role Element    radio    All (3)
    ${j01}=    Guide Card    J01
    Click Element    ${j01}
    Verify Role Element Visible    heading    /J01/    level=1
    ${s2}=    Step Card    step-2
    Fill Labelled    ${s2}    What is different or unclear?    Which unit does this mean?
    Element Text Should Become    ${{ $s2.find_element('css selector', '[data-slot="testing-save"]') }}    Saved
    ${rail}=    Wait For Role Element    navigation    Steps in this guide
    ${items}=    Get Role Elements Text    link    within=${rail}
    ${items}=    Evaluate    [re.sub(r'\\s+', ' ', t).strip() for t in $items]    modules=re
    Should Be Equal    ${items}[0]    Step 1: Open New requestMatches
    Should Be Equal    ${items}[1]    Step 2: Fill in the moveConfusing
    Should Be Equal    ${items}[2]    Step 3: Approve as the dispatcherNot answered
    Should Match Regexp    ${items}[3]    ^Step 4: .*Not answered$
    Element Text Should Contain Now    ${rail}    Steps · 2 of 4 answered
    Testing Checks
    # Press a step: it comes into view and the keyboard is on its heading; the rail stays in view.
    Click Role Element    link    /Step 4:/    within=${rail}
    ${s4}=    Step Card    step-4
    ${h4}=    Wait For Role Element    heading    level=2    within=${s4}
    Element Should Be Focused    ${h4}
    Should Be In View    ${h4}
    Should Be In View    ${rail}
    # #888: the Requirements tab lists each requirement with its answer; pressing one goes to it.
    Click Role Element    tab    /^Requirements/    within=${rail}
    ${reqs}=    Get Role Elements Text    link    within=${rail}
    Length Should Be    ${reqs}    2
    Should Match Regexp    ${reqs}[0]    ^R001 [\\s\\S]*Not answered$
    Should Match Regexp    ${reqs}[1]    ^R003 [\\s\\S]*Not answered$
    Testing Checks
    Click Role Element    link    /^R001/    within=${rail}
    ${r1}=    Wait For Role Element    heading    level=3    within=[data-slot="testing-requirement"][data-req="R001"]
    Element Should Be Focused    ${r1}
    Should Be In View    ${r1}
    Should Be In View    ${rail}
    Click Role Element    tab    /^Steps/    within=${rail}
    # Clear answer on step 2: no answer, the note stays, and it is still unanswered after a reload.
    ${s2}=    Step Card    step-2
    ${clear}=    Wait For Role Element    button    Clear answer to step 2    within=${s2}
    Testing Checks
    Click Element    ${clear}
    Element Text Should Become    ${{ $s2.find_element('css selector', '[data-slot="testing-save"]') }}    Saved
    Verify Role Element Visible    radio    Confusing    exact=${True}    within=${s2}    checked=${False}
    Verify Role Element Focused    radio    Matches    exact=${True}    within=${s2}
    ${items}=    Get Role Elements Text    link    within=${rail}
    Should Be Equal    ${{ re.sub(r'\\s+', ' ', $items[1]).strip() }}    Step 2: Fill in the moveNot answered
    Element Text Should Contain Now    ${rail}    Steps · 1 of 4 answered
    Reload Page
    Wait For Loader Dismissed
    Css Text Should Contain    [data-slot="testing-progress"]    1 of 4 steps checked
    ${s2}=    Step Card    step-2
    Verify Role Element Visible    radio    Confusing    exact=${True}    within=${s2}    checked=${False}
    ${note}=    Labelled Control    ${s2}    Note
    Field Value Should Be    ${note}    Which unit does this mean?
    # My testing: the Show filter, kept in the link and after a reload.
    Goto E2E App    protected/testing
    Wait For Loader Dismissed
    Show Radios Should Read    All (3)    Not started (1)    In progress (1)    Done (1)    Problems (0)
    Click Role Element    radio    Not started (1)
    Location Should Match    [?&]show=not-started
    Guide Cards Should Read    J49
    Testing Checks
    Reload Page
    Wait For Loader Dismissed
    Verify Role Element Visible    radio    Not started (1)    checked=${True}
    Guide Cards Should Read    J49
    # Back from a guide (the My testing link, no filter in it): the list is as it was.
    ${j49}=    Guide Card    J49
    Click Element    ${j49}
    Click Role Element    link    My testing    exact=${True}
    Wait For Loader Dismissed
    Verify Role Element Visible    radio    Not started (1)    checked=${True}
    Click Role Element    radio    In progress (1)
    Guide Cards Should Read    J01
    Click Role Element    radio    All (3)
    Location Should Not Match    show=
    Guide Cards Should Read    J60|J01|J49    J60|J01|J49    J60|J01|J49
    # Phone: the filter wraps, and Steps opens the list from below.
    Set Viewport Size    390    844
    Click Role Element    radio    Done (1)
    Guide Cards Should Read    J60
    Testing Checks
    Click Role Element    radio    All (3)
    ${j01}=    Guide Card    J01
    Click Element    ${j01}
    Verify Role Element Visible    heading    /J01/    level=1
    Css Should Not Be Shown    [data-slot="testing-step-nav"]
    ${steps}=    Wait For Role Element    button    /^Steps · 1 of 4 answered/
    Should Be In View    ${steps}
    ${s4}=    Step Card    step-4
    Scroll Element Into View    ${s4}
    Should Be In View    ${steps}
    Click Element    ${steps}
    ${drawer}=    Css Element    [data-slot="testing-step-drawer"]
    Role Count Should Be    link    ${NONE}    4    ${drawer}
    Testing Checks
    Click Role Element    link    /Step 3:/    within=${drawer}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${drawer}
    ${s3}=    Step Card    step-3
    ${h3}=    Wait For Role Element    heading    level=2    within=${s3}
    Element Should Be Focused    ${h3}
    Should Be In View    ${h3}
    ${s1}=    Step Card    step-1
    Scroll Element Into View    ${s1}
    Testing Checks
    Verify Role Element Visible    button    Clear answer to step 1    within=${s1}

Check Lead Dashboard
    [Documentation]    Mock only (the mock's Round 1 with three testers, and Round 0).
    [Arguments]    ${width}    ${height}
    Open My Testing    ${width}    ${height}    ["TESTLEAD"]    two
    # 1. My testing › the lead's progress links to the dashboard.
    ${open}=    Css Element    [data-slot="testing-lead"] [data-slot="testing-open-dashboard"]
    Click Element    ${open}
    Location Should Match    /protected/testing/lead\\?round=1
    # 2. Answers (the default view): problem steps, every tester by name, notes, screenshots.
    Verify Role Element Visible    heading    Lead dashboard    exact=${True}    level=1
    ${summary}=    Css Element    [data-slot="lead-summary"]
    Element Text Should Contain Now    ${summary}    2 of 3
    Element Text Should Contain Now    ${summary}    3 problem steps
    ${step2}=    Wait For Role Element    group    J01 · Step 2: Fill in the move
    Element Text Should Contain Now    ${step2}    Sgt Tester
    Element Text Should Contain Now    ${step2}    Cpl Vu
    Element Text Should Contain Now    ${step2}    Submit stayed gray after I picked the dates.
    Text Count In Should Be    body    /Tester \\d+/    0
    Testing Checks
    # 3. A screenshot full size: a blob URL of checked bytes; nothing links to the server's file.
    Click Role Element    button    /Screenshot 1 from Sgt Tester, J01 step 2/    within=${step2}
    ${dialog}=    Wait For Role Element    dialog    /Screenshot 1 · J01 step 2/
    ${img}=    Wait For Role Element    img    within=${dialog}
    Attribute Should Match    ${img}    src    ^blob:
    Css Count Should Be    a[href*="/testing/attachments/"]    0
    Testing Checks
    Press Escape
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    # 4. Make fix item: one press, then the step shows the fix item and its status.
    Click Role Element    button    Make fix item    within=${step2}
    ${fix}=    Css Element    [data-slot="lead-fix-item"]    ${step2}
    Element Text Should Contain Now    ${fix}    Fix item #41
    Element Text Should Contain Now    ${fix}    New
    ${again}=    Count Role Elements    button    Make fix item    within=${step2}
    Should Be Equal As Integers    ${again}    0
    Click Role Element    button    Dismiss
    # 5. Requirements: failing first, with the tester's Not met note; the untested one under its filter.
    Click Role Element    tab    Requirements
    ${r003}=    Css Element    [data-slot="lead-requirement"][data-req="R003"]
    Element Text Should Contain Now    ${r003}    Failing
    Element Text Should Contain Now    ${r003}    Approve is missing on the dispatcher view.
    Click Role Element    radio    /Not tested yet/
    Css Element    [data-slot="lead-requirement"][data-req="UT-002"]
    Click Role Element    radio    /Failing/
    Testing Checks
    # 6. Progress: each tester by name.
    Click Role Element    tab    Progress
    ${vu}=    Item With Text    body    [data-slot="lead-tester"]    Cpl Vu
    Element Text Should Contain Now    ${vu}    2 of 4 steps answered
    Css Count Should Be    [data-slot="lead-tester"]    3
    Testing Checks
    # 7. Compare rounds: against Round 0, what got worse and what was fixed.
    Click Role Element    tab    Compare rounds
    Css Text Should Contain    [data-slot="lead-compare-counts"]    1 fixed
    ${worse}=    Css Element    [data-slot="lead-compare-step"]
    Element Text Should Contain Now    ${worse}    Got worse
    Element Text Should Contain Now    ${worse}    Matches → Problem
    Testing Checks
    # 8. Export to Excel: a workbook with the Steps, Requirements and Testers sheets.
    IF    int($width) >= 1024
        Capture Next Download
        Click Role Element    button    Export to Excel
        ${file}=    Get Captured Download
        Should Match Regexp    ${file}[name]    \\.xlsx$
        ${sheets}=    Evaluate    (lambda z: [s for s in re.findall(r'<sheet [^>]*name="([^"]+)"', z.read('xl/workbook.xml').decode())])(zipfile.ZipFile(io.BytesIO(base64.b64decode($file['base64']))))    modules=zipfile,io,base64,re
        Should Be Equal    ${sheets}    ${{ ['Steps', 'Requirements', 'Testers'] }}
        ${text}=    Evaluate    (lambda z: ' '.join(z.read(n).decode('utf-8', 'replace') for n in z.namelist() if n.endswith('.xml')))(zipfile.ZipFile(io.BytesIO(base64.b64decode($file['base64']))))    modules=zipfile,io,base64
        Should Contain    ${text}    Submit stayed gray after I picked the dates.
        Should Contain    ${text}    \#41
        Should Not Match Regexp    ${text}    Tester \\d+
    END

Check Testing Pictures
    [Documentation]    Mock only (the mock's J01 and its Switch step).
    Open My Testing    1440    900    ["TESTER"]
    ${j01}=    Guide Card    J01
    Click Element    ${j01}
    ${step}=    Step Card    step-1
    Click Role Element    radio    Doesn't match    exact=${True}    within=${step}
    Element Text Should Become    ${{ $step.find_element('css selector', '[data-slot="testing-save"]') }}    Saved
    # Chromium can share a window: both ways are offered.
    ${shot}=    Wait For Role Element    button    Take a screenshot    within=${step}
    Element Should Be Enabled Now    ${shot}
    ${input}=    Get WebElement    ${{ $step.find_element('css selector', 'input[type="file"]') }}
    Choose Binary Data File    ${input}    mine.png    ${PNG_1PX}
    ${remove}=    Wait For Role Element    button    Remove screenshot 1, step 1    within=${step}
    Click Element    ${remove}
    Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    button    /Remove screenshot/    0    ${step}
    # #1154: a screenshot pasted on the answer side is added too, as in Send feedback.
    ${radio}=    Wait For Role Element    radio    Doesn't match    exact=${True}    within=${step}
    Focus Element By Script    ${radio}
    Execute Javascript
    ...    const el = arguments[0].querySelector('[data-slot="testing-answer"]'); const bytes = Uint8Array.from(atob(arguments[1]), (c) => c.charCodeAt(0));
    ...    const data = new DataTransfer(); data.items.add(new File([bytes], 'image.png', {type: 'image/png'}));
    ...    el.dispatchEvent(new ClipboardEvent('paste', {clipboardData: data, bubbles: true, cancelable: true}));
    ...    ARGUMENTS    ${step}    ${PNG_1PX}
    Verify Role Element Visible    button    Remove screenshot 1, step 1    within=${step}
    ${how}=    Css Element    [data-slot="testing-step"][data-step="step-3"] [data-slot="testing-switch-how"]
    Element Text Should Contain Now    ${how}    Switch lets you test as Dispatcher at CLB-5
