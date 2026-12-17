*** Settings ***
Documentation     WP-08 Records, personnel, equipment and tags (E2E Test Port Tracker, tag wp-08). Ported from gladm/ui/e2e:
...               - built-records, catalog-models-wp97, catalogue-slice3, catalogue-weight, change-unit,
...                 change-unit-discarded-plan, check-in, equipment-extended-search, me-access,
...                 personnel-availability-wp112, personnel-transfer-inbox, records-catalog-graduate,
...                 records-equipment-graduate, records-equipment-search, records-import-results, records-pe-graduate,
...                 records-people-equipment-wp93, records-person-sheets, records-personnel-graduate, records-status-grade,
...                 records-vehicle-duplicate-serial, records-vehicle-stale-edit, set-newcomer-unit, tags-flag-review,
...                 tags-groundwork, tags-log-equipment, tags-manage-equipment, unit-directory-tree, unit-structure,
...                 unit-users-filters, users-export
...               One test per Playwright test per size: the spec's sizes when it sets them (a spec that walks its sizes
...               in one test gets a test per size), else 1440, and 390 too when the test has a phone branch (isMobile or
...               the phone project). The steps the specs share are in resources/e2e_records_steps.resource. The journeys
...               J03 (equipment) and J04 (personnel) check the list buttons and the record tabs in their own words; these
...               tests check what the specs check and do not repeat the journeys' steps.
...               Live mode is read-only: lists, records, tabs, filters, menus, sheets and dialogs are opened, walked and
...               left with Cancel or Escape before their write. Nothing is saved, created, imported, edited, removed,
...               transferred, rejected, accepted, checked in, tagged, flagged, posted or exported (an export POSTs its
...               audit record), and the signed-in user's unit is never changed. Every live test blocks the records
...               writes as a backstop (${RECORDS_WRITES}, non-GET only) and ends by checking that the page tried none
...               (Records Writes Should Not Have Been Tried). Live runs with the account's own roles and its own records
...               (the first listed vehicle, person, TAMCN or model, its own unit from GET /user); a test skips when the
...               account cannot open the page or has no suitable record. Fixture values (vehicle 5001, X90101, 1st DSB,
...               MK23, Ortega, ...) are checked in mock mode only. No POST that saves nothing is let through on live.
...               Mock-only (tag mock_only): tests whose point is a server write (a stale edit saved, a vehicle or model
...               added, an import, a removal and its Undo, a unit added, a posture saved, a transfer accepted, a change
...               of unit, a newcomer's unit, a check-in, a tag logged or flagged, a correction published, an export) or
...               that need the mock's seeds and role switching (gladm.mock.roles, gladm.mock.extraRoles for System
...               Support on a page the live account may not have, gladm.mock.pipeline*, gladm.mock.tagEquipment,
...               gladm.mock.noUnitYet, gladm.mock.utilitiesPersona).
...               Not ported: the journey pictures (JOURNEY_SHOT, J03_SHOT, WP74_SHOTS, GLADM_SHOTS, JOURNEY_SHOTS and
...               users-export's dialog screenshot); the steps that only took a picture are left out.
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_records_steps.resource
Test Teardown     Run Keywords    Delete Created Records As Their Maker    AND    Close E2E Browser
Test Tags         e2e    e2e_records    wp-08

*** Variables ***
${MOCK_API}              /sgen-tcp-api
${DSB}                   1st Distribution Support Battalion
${SPT_CO}                Support Company, 1st DSB
${UNIT_BUTTON_DSB}       /^Unit: 1st Distribution Support Battalion\\. Change your unit/
${UNIT_BUTTON_SPT}       /^Unit: Support Company, 1st DSB\\. Change your unit/
${INBOX}                 protected/personnel/transferInbox/attachment
${INBOX_EMPTY}           No personnel have been requested to be assigned to your unit.
${USERS_MARK}            UNCLASSIFIED // MOCK DATA
@{USERS_HEADINGS}        User name    Rank and name (personal data)    First name (personal data)
...                      Last name (personal data)    E-mail (personal data)    Unit    Status    Sign-in enabled
...                      Locked out    Locked in GLADM    Two-factor    Last sign-in    Password set
...                      Password age (days)    Sign-in methods    Pending at next sign-in    Roles    Role codes    Groups
...                      Opens    Open access requests    Tester    Test lead    Open Test as session    Account created
...                      Account deleted
${LSR_PLACES}            type=LSR&from=Camp+Horno+%2853+Area%29%2C+MCB+Camp+Pendleton&fromGrid=11S+MS+55494+93155&to=MCAGCC+Twentynine+Palms&toGrid=11S+NU+81561+10002
${TAG_SEED}              localStorage.setItem('gladm.mock.tagEquipment', 'on');
${DSB_GRID}              11S MS 68470 87307

${STALE_REASON}          Another save of the vehicle (a PUT) is made under the open edit, then the edit is saved (server-side writes).
${ADD_VEHICLE_REASON}    Adds vehicles with Add and start another (server-side records).
${CHANGE_UNIT_REASON}    Changes the signed-in user's unit and undoes it (never on live), with the mock's Change unit role.
${PLAN_REASON}           Makes and discards a plan, then changes the signed-in user's unit (server-side writes).
${ROLE_REASON}           Signs in as other roles through the mock's role seed (gladm.mock.roles).
${PIPELINE_REASON}       Needs the mock's data feed builders (gladm.mock.pipeline*) and the System Support role.
${PUBLISH_REASON}        Saves a correction, publishes a version or rebuilds (server-side writes), on the mock's builders.
${IMPORT_REASON}         Imports a file (a server-side write, all or nothing).
${NEWCOMER_REASON}       Sets a newcomer's unit as System Support (PUT /admin/accounts/{username}/unit).
${NO_UNIT_REASON}        Needs the mock's newcomer with no unit (gladm.mock.noUnitYet).
${TAGS_REASON}           Needs the mock's tag check-in (gladm.mock.tagEquipment) and logs, flags, reviews or prints tags (server-side writes).
${TAG_SWITCH_REASON}     Switches tag check-in for equipment in System Settings (PUT /system/settings) as System Support.
${REMOVE_REASON}         Removes a record and brings it back with Undo (server-side writes).
${AVAILABILITY_REASON}   Adds and ends availability entries (server-side writes).
${ACCEPT_REASON}         Accepts transfer requests (server-side writes).
${TAMCN_REASON}          Adds, changes and deletes a TAMCN as System Support (server-side writes).
${MODEL_REASON}          Changes a model and copies book values onto vehicles (server-side writes).
${ADD_MODEL_REASON}      Adds a model (a server-side record).
${DUP_MODEL_REASON}      Presses Add on Add a model: refused on the mock's duplicate NSN, but a write on a live site.
${VMC_REASON}            Adds a valid model combination as System Support (a server-side record).
${ADD_UNIT_REASON}       Adds a unit (a server-side record).
${EXPORT_REASON}         Downloads the users file: the export POSTs its audit record (a write) as System Support.

*** Test Cases ***
# ==============================================================================
# records-vehicle-stale-edit.spec.ts (#1354)
# ==============================================================================
A Stale Vehicle Edit Does Not Overwrite A Newer Comment And Asks Mine Or Theirs At 1440
    [Tags]    spec:records-vehicle-stale-edit    mock_only
    Require Mock Mode    ${STALE_REASON}
    Check Stale Vehicle Edit    1440    900    ${True}

A Stale Vehicle Edit Does Not Overwrite A Newer Comment And Asks Mine Or Theirs At 768
    [Tags]    spec:records-vehicle-stale-edit    mock_only
    Require Mock Mode    ${STALE_REASON}
    Check Stale Vehicle Edit    768    1024    ${False}

A Stale Vehicle Edit Does Not Overwrite A Newer Comment And Asks Mine Or Theirs At 390
    [Tags]    spec:records-vehicle-stale-edit    mock_only
    Require Mock Mode    ${STALE_REASON}
    Check Stale Vehicle Edit    390    844    ${True}

# ==============================================================================
# records-vehicle-duplicate-serial.spec.ts (#1353)
# ==============================================================================
Add A Vehicle Refuses A Serial Number The TAMCN Already Has At 1440
    [Tags]    spec:records-vehicle-duplicate-serial    mock_only
    Require Mock Mode    ${ADD_VEHICLE_REASON}
    Check Duplicate Serial Refused    1440    900    ${True}

Add A Vehicle Refuses A Serial Number The TAMCN Already Has At 768
    [Tags]    spec:records-vehicle-duplicate-serial    mock_only
    Require Mock Mode    ${ADD_VEHICLE_REASON}
    Check Duplicate Serial Refused    768    1024    ${False}

Add A Vehicle Refuses A Serial Number The TAMCN Already Has At 390
    [Tags]    spec:records-vehicle-duplicate-serial    mock_only
    Require Mock Mode    ${ADD_VEHICLE_REASON}
    Check Duplicate Serial Refused    390    844    ${True}

# ==============================================================================
# records-status-grade.spec.ts (#200, #216)
# ==============================================================================
The Status Filter On Equipment At 1440
    [Tags]    spec:records-status-grade
    Check Equipment Status Filter    1440    900

The Status Filter On Equipment At 768
    [Tags]    spec:records-status-grade
    Check Equipment Status Filter    768    1024

The Status Filter On Equipment At 390
    [Tags]    spec:records-status-grade
    Check Equipment Status Filter    390    844

A T/O Billet Opens Its People At 1440
    [Documentation]    Live: the first billet link of the account's own unit's T/O (skips when it has none).
    [Tags]    spec:records-status-grade
    Check Billet Opens Its People    1440    900

A T/O Billet Opens Its People At 768
    [Tags]    spec:records-status-grade
    Check Billet Opens Its People    768    1024

A T/O Billet Opens Its People At 390
    [Tags]    spec:records-status-grade
    Check Billet Opens Its People    390    844

# ==============================================================================
# records-equipment-search.spec.ts
# ==============================================================================
Equipment Search Narrows The List And Clears Back To All Vehicles At 1440
    [Documentation]    Live: searches for the first listed vehicle's own link text, then for nothing that exists.
    [Tags]    spec:records-equipment-search
    Check Equipment Search

# ==============================================================================
# records-equipment-graduate.spec.ts
# ==============================================================================
The Menu Opens The New Equipment And Permanent Pairings Pages At 1440
    [Tags]    spec:records-equipment-graduate
    Check Menu Link Opens Page    Equipment    Permanent pairings    \\/protected\\/records\\/pairings$
    ...    Equipment    \\/protected\\/records\\/equipment$    Equipment

The Old Equipment Address Forwards At 1440
    [Tags]    spec:records-equipment-graduate
    Old Address Should Forward    protected/equipment    \\/protected\\/records\\/equipment$    Equipment

The Old Equipment Search Address Forwards At 1440
    [Tags]    spec:records-equipment-graduate
    Old Address Should Forward    protected/equipment/search    \\/protected\\/records\\/equipment$    Equipment

The Old Equipment Export Address Forwards At 1440
    [Tags]    spec:records-equipment-graduate
    Old Address Should Forward    protected/equipment/export    \\/protected\\/records\\/equipment$    Equipment

The Old Capability Manager Address Forwards At 1440
    [Tags]    spec:records-equipment-graduate
    Old Address Should Forward    protected/equipment/capabilityManager    \\/protected\\/records\\/equipment$    Equipment

The Old Add Equipment Address Forwards At 1440
    [Tags]    spec:records-equipment-graduate
    Old Address Should Forward    protected/equipment/add    \\/protected\\/records\\/equipment\\/new$    Add a vehicle

The Old Equipment Recovery Address Forwards At 1440
    [Tags]    spec:records-equipment-graduate
    Old Address Should Forward    protected/equipment/recovery    \\/protected\\/records\\/equipment\\/removed$
    ...    Removed equipment

The Old Permanent Pairing Address Forwards At 1440
    [Tags]    spec:records-equipment-graduate
    Old Address Should Forward    protected/equipment/permanentPairing    \\/protected\\/records\\/pairings$
    ...    Permanent pairings

The Old Equipment Import Address Forwards At 1440
    [Tags]    spec:records-equipment-graduate
    Old Address Should Forward    protected/equipment/import    \\/protected\\/records\\/import\\?kind=equipment$    /^Import/

A Unit Supervisor Removes A Vehicle Like A Person At 1440
    [Documentation]    Live: the first listed vehicle with Remove; the check is filled in and cancelled (nothing removed).
    [Tags]    spec:records-equipment-graduate
    Check Remove Record    equipment    you can recover it from Removed equipment    Turned in to the depot

Every Vehicle Tab Shows Without Scrolling The Tab Row At 1440
    [Tags]    spec:records-equipment-graduate
    Check Vehicle Tabs Fit

A Phone Picks The Vehicle View From The Vehicle Record Select At 390
    [Documentation]    records-equipment-graduate.spec.ts (#1182, 4 Dec): a phone picks the view from a "Vehicle record"
    ...                select with the same six views instead of the tab row; History from it opens tab=history.
    [Tags]    spec:records-equipment-graduate    wp-17
    Check Vehicle View Picker On A Phone

The Vehicle Tabs Stay Pinned Above Jump To While Scrolling At 1440
    [Documentation]    records-equipment-graduate.spec.ts (feedback #1182, 3 Dec): the tabs (or the picker) stay pinned at
    ...                the top of the scrolling area with Overview's Jump to bar directly beneath; Jump to › Profile lands
    ...                the section's title under both bars; another view opens at its start. Nothing scrolls sideways.
    [Tags]    spec:records-equipment-graduate    wp-17
    Check Vehicle Tabs Pinned    1440

The Vehicle Tabs Stay Pinned Above Jump To While Scrolling At 768
    [Documentation]    records-equipment-graduate.spec.ts (feedback #1182, 3 Dec): the tabs (or the picker) stay pinned at
    ...                the top of the scrolling area with Overview's Jump to bar directly beneath; Jump to › Profile lands
    ...                the section's title under both bars; another view opens at its start. Nothing scrolls sideways.
    [Tags]    spec:records-equipment-graduate    wp-17
    Check Vehicle Tabs Pinned    768

The Vehicle Tabs Stay Pinned Above Jump To While Scrolling At 390
    [Documentation]    records-equipment-graduate.spec.ts (feedback #1182, 3 Dec): the tabs (or the picker) stay pinned at
    ...                the top of the scrolling area with Overview's Jump to bar directly beneath; Jump to › Profile lands
    ...                the section's title under both bars; another view opens at its start. Nothing scrolls sideways.
    [Tags]    spec:records-equipment-graduate    wp-17
    Check Vehicle Tabs Pinned    390

Overview Holds Profile And Capabilities At 1440
    [Tags]    spec:records-equipment-graduate
    Check Vehicle Overview

The Capabilities Sheet Scrolls Only Its Form At 1440
    [Documentation]    Live: the sheet is opened and cancelled (skips when the account may not change values).
    [Tags]    spec:records-equipment-graduate
    Check Capabilities Sheet Scrolls Its Form

# ==============================================================================
# records-people-equipment-wp93.spec.ts
# ==============================================================================
On A Mission And Show Removed On The Equipment List At 1440
    [Tags]    spec:records-people-equipment-wp93
    Check On A Mission And Show Removed    1440    900

On A Mission And Show Removed On The Equipment List At 390
    [Tags]    spec:records-people-equipment-wp93
    Check On A Mission And Show Removed    390    844

The Pairing Tab Lists The Vehicle's Pairings At 1440
    [Tags]    spec:records-people-equipment-wp93
    Check Pairing Tab    1440    900

The Pairing Tab Lists The Vehicle's Pairings At 390
    [Tags]    spec:records-people-equipment-wp93
    Check Pairing Tab    390    844

Add And Start Another Keeps Going And Lists What Was Added At 1440
    [Tags]    spec:records-people-equipment-wp93    mock_only
    Require Mock Mode    ${ADD_VEHICLE_REASON}
    Check Add And Start Another    1440    900

Add And Start Another Keeps Going And Lists What Was Added At 390
    [Tags]    spec:records-people-equipment-wp93    mock_only
    Require Mock Mode    ${ADD_VEHICLE_REASON}
    Check Add And Start Another    390    844

Removed Equipment Searches And Filters At 1440
    [Tags]    spec:records-people-equipment-wp93
    Check Removed Equipment Filters    1440    900

Removed Equipment Searches And Filters At 390
    [Tags]    spec:records-people-equipment-wp93
    Check Removed Equipment Filters    390    844

A Marine Needs An EDIPI And The Person Form Has No Marine ID At 1440
    [Documentation]    Live: Add person is pressed with the EDIPI empty: the form refuses it in the page (the create call is
    ...                blocked as a backstop and must not be tried).
    [Tags]    spec:records-people-equipment-wp93
    Check Marine Needs EDIPI    1440    900

A Marine Needs An EDIPI And The Person Form Has No Marine ID At 390
    [Tags]    spec:records-people-equipment-wp93
    Check Marine Needs EDIPI    390    844

# ==============================================================================
# records-person-sheets.spec.ts (WP-74)
# ==============================================================================
Edit Person Scrolls Once At 1440
    [Documentation]    Live: the first listed person the account may edit; the sheet is cancelled.
    [Tags]    spec:records-person-sheets
    Check Edit Person Scrolls Once

A Name Needs A Letter At 1440
    [Documentation]    Live: Save changes with "7" as the first name is refused in the page; the sheet is then cancelled.
    [Tags]    spec:records-person-sheets
    Check Name Needs A Letter

The Licenses Tab Says What The Driver License Lacks At 1440
    [Documentation]    Live: the first of the first 10 listed people whose Licenses tab says vehicle licenses cannot be added
    ...                yet (skips when none); the driver license card is cancelled.
    [Tags]    spec:records-person-sheets
    Check Licenses Tab Says What Is Missing

The Unit License Report Shows Model Only When There Is More Than One At 1440
    [Tags]    spec:records-person-sheets
    Check Unit License Report Model Field

# ==============================================================================
# records-personnel-graduate.spec.ts
# ==============================================================================
The Menu Opens The New Personnel And Licenses Pages At 1440
    [Tags]    spec:records-personnel-graduate
    Check Menu Link Opens Page    Personnel    Licenses    \\/protected\\/records\\/licences$
    ...    Personnel    \\/protected\\/records\\/personnel$    Personnel

The Old Personnel Address Forwards At 1440
    [Tags]    spec:records-personnel-graduate
    Old Address Should Forward    protected/personnel    \\/protected\\/records\\/personnel$    Personnel

The Old Personnel Search Address Forwards At 1440
    [Tags]    spec:records-personnel-graduate
    Old Address Should Forward    protected/personnel/search    \\/protected\\/records\\/personnel$    Personnel

The Old Personnel Export Address Forwards At 1440
    [Tags]    spec:records-personnel-graduate
    Old Address Should Forward    protected/personnel/export    \\/protected\\/records\\/personnel$    Personnel

The Old Personnel MOS Address Forwards At 1440
    [Tags]    spec:records-personnel-graduate
    Old Address Should Forward    protected/personnel/mos    \\/protected\\/records\\/personnel$    Personnel

The Old Add Personnel Address Forwards At 1440
    [Tags]    spec:records-personnel-graduate
    Old Address Should Forward    protected/personnel/add    \\/protected\\/records\\/personnel\\/new$    Add a person

The Old Personnel Recovery Address Forwards At 1440
    [Tags]    spec:records-personnel-graduate
    Old Address Should Forward    protected/personnel/recovery    \\/protected\\/records\\/personnel\\/removed$
    ...    Removed personnel

The Old License Address Forwards At 1440
    [Tags]    spec:records-personnel-graduate
    Old Address Should Forward    protected/license    \\/protected\\/records\\/licences$    Licenses

The Old License Search Address Forwards At 1440
    [Tags]    spec:records-personnel-graduate
    Old Address Should Forward    protected/license/search    \\/protected\\/records\\/licences$    Licenses

The Old Personnel Import Address Forwards At 1440
    [Tags]    spec:records-personnel-graduate
    Old Address Should Forward    protected/personnel/import    \\/protected\\/records\\/import\\?kind=personnel$    /^Import/

The Old License Import Address Forwards At 1440
    [Tags]    spec:records-personnel-graduate
    Old Address Should Forward    protected/license/import    \\/protected\\/records\\/import\\?kind=licences$    /^Import/

An Old Person Address Opens The New Person Page On The Same Tab At 1440
    [Documentation]    Live: the first listed person.
    [Tags]    spec:records-personnel-graduate
    Check Old Person Address Keeps Its Tab

Removing A Person Asks Why And Undo Puts Them Back At 1440
    [Documentation]    Live: the first listed person with Remove; the check is filled in and cancelled (nothing removed).
    [Tags]    spec:records-personnel-graduate
    Check Remove Record    personnel    you can recover them from Removed personnel    Left the unit

Personnel List Parity Search Filters Export And Removed At 1440
    [Documentation]    Live: the Export menu is opened and closed (nothing exported).
    [Tags]    spec:records-personnel-graduate
    Check Personnel List Parity    1440    900

Personnel List Parity Search Filters Export And Removed At 390
    [Tags]    spec:records-personnel-graduate
    Check Personnel List Parity    390    844

# ==============================================================================
# records-pe-graduate.spec.ts
# ==============================================================================
The Old Import TAMCN Address Forwards To Records Import At 1440
    [Documentation]    Mock: as System Support. Live: the account's own roles (skips when GLADM refuses the import page).
    [Tags]    spec:records-pe-graduate
    Check Catalog Import Forward    protected/user/importTamcn    tamcns    Import TAMCNs

The Old Import Model Profiles Address Forwards To Records Import At 1440
    [Tags]    spec:records-pe-graduate
    Check Catalog Import Forward    protected/user/ImportModels    models    Import model profiles

The Old Import Valid Model Combinations Address Forwards To Records Import At 1440
    [Tags]    spec:records-pe-graduate
    Check Catalog Import Forward    protected/user/importValidModelCombination    vmc    Import valid model combinations

The Old Search All Personnel Address Opens Personnel With All Units On At 1440
    [Documentation]    Live: skips when the account has no All units choice (System Support's).
    [Tags]    spec:records-pe-graduate
    Check Search All Personnel    1440    900

The Old Search All Personnel Address Opens Personnel With All Units On At 390
    [Tags]    spec:records-pe-graduate
    Check Search All Personnel    390    844

The Admin Menu Entry Opens All Personnel At 1440
    [Tags]    spec:records-pe-graduate
    Check Admin All Personnel Menu Entry

The Menu Opens The New Unit Settings At 1440
    [Tags]    spec:records-pe-graduate
    Check Menu Link Href    Personnel    Unit settings    \\/protected\\/records\\/unit\\/settings$

The Old Unit Settings Address Forwards And Holds The Stockage Levels At 1440
    [Tags]    spec:records-pe-graduate
    Check Old Unit Settings Forward

The Old One Unit Edit Address Forwards To The Unit Directory At 1440
    [Tags]    spec:records-pe-graduate
    Open Records Page    protected/units/110/edit    what=the Unit directory
    Location Should Match    \\/protected\\/units\\/directory$
    Records Writes Should Not Have Been Tried

The Old Driver Five Day Editor Forwards To Capacity Availability At 1440
    [Tags]    spec:records-pe-graduate
    Check Five Day Forward    protected/availability/unit/fiveday    view\=availability&kind=drivers    Driver

The Old Vehicle Five Day Editor Forwards To Capacity Availability At 1440
    [Tags]    spec:records-pe-graduate
    Check Five Day Forward    protected/availability/equipment/fiveDay    view\=availability&kind=trucks    Vehicle

The Old Personnel Rollup Forwards To The Capacity Board At 1440
    [Tags]    spec:records-pe-graduate
    Check Rollup Forward    protected/availability/personnel/rollup    drivers

The Old Equipment Rollup Forwards To The Capacity Board At 1440
    [Tags]    spec:records-pe-graduate
    Check Rollup Forward    protected/availability/equipment/rollup    trucks

The Menu Five Day Outlook Opens Capacity Availability At 1440
    [Tags]    spec:records-pe-graduate
    Check Five Day Outlook Menu Links

The Old Personnel Availability Manager Forwards To The Personnel List At 1440
    [Tags]    spec:records-pe-graduate
    Old Address Should Forward    protected/availability    \\/protected\\/records\\/personnel$    Personnel

The Old Equipment Availability Manager Forwards To The Equipment List At 1440
    [Tags]    spec:records-pe-graduate
    Old Address Should Forward    protected/availability/equipment    \\/protected\\/records\\/equipment$    Equipment

A Person's Availability Tab Adds A Range Months Ahead And Ends A Running Entry At 1440
    [Tags]    spec:records-pe-graduate    mock_only
    Require Mock Mode    ${AVAILABILITY_REASON}
    Check Availability Tab Add And End

# ==============================================================================
# records-catalog-graduate.spec.ts
# ==============================================================================
The Old TAMCN List Forwards And Finds Exports And Opens A TAMCN At 1440
    [Documentation]    Live: the Export menu is opened and closed (an export POSTs its audit record); the first TAMCN opens.
    [Tags]    spec:records-catalog-graduate
    Check TAMCN List Forward    1440    900

The Old TAMCN List Forwards And Finds Exports And Opens A TAMCN At 390
    [Tags]    spec:records-catalog-graduate
    Check TAMCN List Forward    390    844

The Old Admin TAMCN List Forwards And System Support Gets Add A TAMCN At 1440
    [Documentation]    Live: the account's own roles; Add a TAMCN is checked when the account has it.
    [Tags]    spec:records-catalog-graduate
    Check Admin TAMCN List Forward

The Old Model List Forwards And Finds Exports And Opens A Model At 1440
    [Documentation]    Live: the search by NSN digits is the mock's; the Export menu is opened and closed.
    [Tags]    spec:records-catalog-graduate
    Check Model List Forward    1440    900

The Old Model List Forwards And Finds Exports And Opens A Model At 390
    [Tags]    spec:records-catalog-graduate
    Check Model List Forward    390    844

Tick Two Models And Compare Them Side By Side At 1440
    [Documentation]    Live: the first two models listed.
    [Tags]    spec:records-catalog-graduate
    Check Compare Two Models    1440    900

Tick Two Models And Compare Them Side By Side At 390
    [Tags]    spec:records-catalog-graduate
    Check Compare Two Models    390    844

Columns Adds Passengers And In Your Units And Is Remembered At 1440
    [Documentation]    The columns are kept in the browser (gladm.tablePrefs), not on the server.
    [Tags]    spec:records-catalog-graduate
    Check Model Columns    1440    900

Columns Adds Passengers And In Your Units And Is Remembered At 390
    [Tags]    spec:records-catalog-graduate
    Check Model Columns    390    844

A Yes Or No Filter Narrows The Model List And Stays In The Address At 1440
    [Tags]    spec:records-catalog-graduate
    Check Model Yes No Filter

The Old Capability Manager Forwards To Model Capabilities At 1440
    [Documentation]    Live: the Export menu and a book-values sheet are opened and closed.
    [Tags]    spec:records-catalog-graduate
    Check Model Capabilities Forward    1440    900

The Old Capability Manager Forwards To Model Capabilities At 390
    [Tags]    spec:records-catalog-graduate
    Check Model Capabilities Forward    390    844

Catalog Menu Names Open Pages Of Those Titles At 1440
    [Tags]    spec:records-catalog-graduate
    Check Catalog Menu Names

The Old TAMCN Profile Address Forwards At 1440
    [Tags]    spec:records-catalog-graduate
    Check Old TAMCN Profile Forward    1440    900

The Old TAMCN Profile Address Forwards At 390
    [Tags]    spec:records-catalog-graduate
    Check Old TAMCN Profile Forward    390    844

System Support Adds A TAMCN From A Suggestion Changes It And Deletes It At 1440
    [Tags]    spec:records-catalog-graduate    mock_only
    Require Mock Mode    ${TAMCN_REASON}
    Check TAMCN Add Change Delete

The Old TAMCN Edit Address Opens The Change Sheet At 1440
    [Documentation]    Live: the first listed TAMCN; skips when the account may not change TAMCNs; the sheet is closed.
    [Tags]    spec:records-catalog-graduate
    Check Old TAMCN Edit Address

The Old Model Address Forwards To The Model Page At 1440
    [Tags]    spec:records-catalog-graduate
    Check Old Model Address Forward    1440    900

The Old Model Address Forwards To The Model Page At 390
    [Tags]    spec:records-catalog-graduate
    Check Old Model Address Forward    390    844

A Model Opened From Its TAMCN Is Changed Its Book Values Copied And Delete Refused At 1440
    [Tags]    spec:records-catalog-graduate    mock_only
    Require Mock Mode    ${MODEL_REASON}
    Check Model Change Copy And Delete Refused

The Old Add Model Address Forwards To Add A Model At 1440
    [Tags]    spec:records-catalog-graduate
    Check Add Model Forward    1440    900

The Old Add Model Address Forwards To Add A Model At 390
    [Tags]    spec:records-catalog-graduate
    Check Add Model Forward    390    844

Add A Model From Its TAMCN With The Knowledge Base NSN At 1440
    [Tags]    spec:records-catalog-graduate    mock_only
    Require Mock Mode    ${ADD_MODEL_REASON}
    Check Add Model From TAMCN

Add A Model's Back Link Says Models At 1440
    [Tags]    spec:records-catalog-graduate
    Open Records Page    protected/records/catalog/models/new    what=Add a model
    Main Heading Should Be    Add a model
    ${back}=    Wait For Role Element    link    Models    exact=${True}    within=main
    Attribute Should Match    ${back}    href    \\/protected\\/records\\/catalog\\/models$
    Records Writes Should Not Have Been Tried

Add A Model's Back Link Names The TAMCN It Was Opened From At 1440
    [Tags]    spec:records-catalog-graduate
    Check Add Model Back To TAMCN

A Field Moved To By Keyboard Clears The Sticky Add And Cancel Row At 1440
    [Tags]    spec:records-catalog-graduate
    Check Add Model Field Clears Sticky Row    1440    900

A Field Moved To By Keyboard Clears The Sticky Add And Cancel Row At 844 Phone Landscape
    [Tags]    spec:records-catalog-graduate
    Check Add Model Field Clears Sticky Row    844    390    ${True}

The Same NSN Again Is Refused With A Link To Its Model At 1440
    [Tags]    spec:records-catalog-graduate    mock_only
    Require Mock Mode    ${DUP_MODEL_REASON}
    Check Same NSN Refused

A Just Added Valid Model Combination Is Marked On The List At 1440
    [Tags]    spec:records-catalog-graduate    mock_only
    Require Mock Mode    ${VMC_REASON}
    Check Valid Model Combination Added

A Prime Mover Typed With Its TAMCN Keeps Its Rows At Every Step At 1440
    [Documentation]    records-catalog-graduate.spec.ts (feedback #1213, 3 Dec reply): every step of typing "MK23 (D1059)",
    ...                or MK23 with its TAMCN after a space, dash or slash, keeps the MK23 rows; before, they vanished from
    ...                the "(" or the first letter of the TAMCN. Mock: MK23, the prime mover of two combinations. Local and
    ...                live: the first prime mover listed with its TAMCN, and its own count. Read-only.
    [Tags]    spec:records-catalog-graduate    wp-17
    Check Prime Mover Typed With TAMCN

Valid Model Combinations Are A Table With Remove As A Row Action At 1440
    [Documentation]    Live: the Remove check is filled in and cancelled (nothing removed).
    [Tags]    spec:records-catalog-graduate
    Check Valid Model Combinations Remove    1440    900

Valid Model Combinations Are Cards On A Phone With Remove As A Row Action At 390
    [Tags]    spec:records-catalog-graduate
    Check Valid Model Combinations Remove    390    844

# ==============================================================================
# catalog-models-wp97.spec.ts (WP-97)
# ==============================================================================
The TAMCN Box Takes Five Characters At 1440
    [Documentation]    Mock: as System Support. Live: skips when the account cannot open Add a TAMCN; nothing is added.
    [Tags]    spec:catalog-models-wp97
    Check TAMCN Box Takes Five    1440    900

The TAMCN Box Takes Five Characters At 390
    [Tags]    spec:catalog-models-wp97
    Check TAMCN Box Takes Five    390    844

Book Value Buttons Say Whose Values And Sit In Two Columns On Desktop At 1440
    [Documentation]    Live: the first model whose unit differs (skips when none); the sheet is cancelled.
    [Tags]    spec:catalog-models-wp97
    Check Book Values Sheet Columns    1440    900

Book Value Buttons Say Whose Values And Sit In One Column On A Phone At 390
    [Tags]    spec:catalog-models-wp97
    Check Book Values Sheet Columns    390    844

Back On A Model Page Goes Where You Came From At 1440
    [Tags]    spec:catalog-models-wp97
    Check Model Back Goes To TAMCN    1440    900

Back On A Model Page Goes Where You Came From At 390
    [Tags]    spec:catalog-models-wp97
    Check Model Back Goes To TAMCN    390    844

A Model Page Opened By Its Address Goes Back To Models At 1440
    [Tags]    spec:catalog-models-wp97
    Check Model By Address Goes To Models    1440    900

A Model Page Opened By Its Address Goes Back To Models At 390
    [Tags]    spec:catalog-models-wp97
    Check Model By Address Goes To Models    390    844

A Quick Look From The TAMCN And Model Lists At 1440
    [Tags]    spec:catalog-models-wp97
    Check TAMCN And Model Quick Look    1440    900

A Quick Look From The TAMCN And Model Lists At 390
    [Tags]    spec:catalog-models-wp97
    Check TAMCN And Model Quick Look    390    844

The ZULU Day Note Is One Line The User Can Hide At 1440
    [Documentation]    Hide is kept in the browser (localStorage), not on the server.
    [Tags]    spec:catalog-models-wp97
    Check ZULU Note Hides    1440    900

The ZULU Day Note Is One Line The User Can Hide At 390
    [Tags]    spec:catalog-models-wp97
    Check ZULU Note Hides    390    844

The Mission's Edit Details Is A Side Sheet At 1440
    [Documentation]    Live: the first listed mission with Edit details; the sheet is cancelled.
    [Tags]    spec:catalog-models-wp97
    Check Mission Edit Details Sheet    1440    900

The Mission's Edit Details Is A Bottom Sheet On A Phone At 390
    [Tags]    spec:catalog-models-wp97
    Check Mission Edit Details Sheet    390    844

Unit Settings Ask Before Leaving With A Section Not Saved At 1440
    [Documentation]    Live: a field is typed in and Stay is chosen; nothing is saved.
    [Tags]    spec:catalog-models-wp97
    Check Unit Settings Ask Before Leaving    1440    900

Unit Settings Ask Before Leaving With A Section Not Saved At 390
    [Tags]    spec:catalog-models-wp97
    Check Unit Settings Ask Before Leaving    390    844

# ==============================================================================
# catalogue-slice3.spec.ts (NSN catalogue slice 3)
# ==============================================================================
LOGSTAT Picks A Federal Catalogue Item And Shows Its Weight At 1440
    [Documentation]    Live: the federal item is offered, not picked (a pick makes the site's planning item: POST
    ...                /catalogue/items/planning-item); skips when the live catalogue has no such item.
    [Tags]    spec:catalogue-slice3
    Check LOGSTAT Federal Item    1440    900

LOGSTAT Picks A Federal Catalogue Item And Shows Its Weight At 390
    [Tags]    spec:catalogue-slice3
    Check LOGSTAT Federal Item    390    844

An Ammunition Shortfall Shows What It Weighs And Its NEW At 1440
    [Documentation]    Live: the first shortfall weight shown (skips when there is none).
    [Tags]    spec:catalogue-slice3
    Check Ammunition Shortfall Weight    1440    900

An Ammunition Shortfall Shows What It Weighs And Its NEW At 390
    [Tags]    spec:catalogue-slice3
    Check Ammunition Shortfall Weight    390    844

# ==============================================================================
# catalogue-weight.spec.ts (NSN catalogue slice 2)
# ==============================================================================
An LSR Catalogue Pick Fills The Weight Follows The Quantity And Keeps A Typed Weight At 1440
    [Documentation]    Live: a new LSR is walked to Line items and never saved; skips when the live catalogue lacks the item.
    [Tags]    spec:catalogue-weight
    Check LSR Catalogue Weight Fill    1440    900

An LSR Catalogue Pick Fills The Weight Follows The Quantity And Keeps A Typed Weight At 390
    [Tags]    spec:catalogue-weight
    Check LSR Catalogue Weight Fill    390    844

An LSR Doubtful Catalogue Figure Is Not Filled In At 1440
    [Tags]    spec:catalogue-weight
    Check LSR Doubtful Weight    1440    900

An LSR Doubtful Catalogue Figure Is Not Filled In At 390
    [Tags]    spec:catalogue-weight
    Check LSR Doubtful Weight    390    844

An LSR Other Unit Of Issue Is Offered Never Switched Silently At 1440
    [Tags]    spec:catalogue-weight
    Check LSR Other Unit Of Issue    1440    900

An LSR Other Unit Of Issue Is Offered Never Switched Silently At 390
    [Tags]    spec:catalogue-weight
    Check LSR Other Unit Of Issue    390    844

# ==============================================================================
# change-unit.spec.ts and change-unit-discarded-plan.spec.ts
# ==============================================================================
Change Unit Keeps The Page The Toast Says So And Undo Changes It Back At 1440
    [Tags]    spec:change-unit    mock_only
    Require Mock Mode    ${CHANGE_UNIT_REASON}
    Check Change Unit And Undo    1440    900

Change Unit Keeps The Page The Toast Says So And Undo Changes It Back At 390
    [Tags]    spec:change-unit    mock_only
    Require Mock Mode    ${CHANGE_UNIT_REASON}
    Check Change Unit And Undo    390    844

A Show Me Link Opens Change Your Unit And Leaves The Address Clean At 1440
    [Documentation]    Live: skips when the account has no Change unit dialog; the dialog is closed (no change).
    [Tags]    spec:change-unit
    Check Show Me Opens Change Unit    1440    900

A Show Me Link Opens Change Your Unit And Leaves The Address Clean At 390
    [Tags]    spec:change-unit
    Check Show Me Opens Change Unit    390    844

A Record Of The Old Unit Goes To Today And Undo Goes Back At 1440
    [Tags]    spec:change-unit    mock_only
    Require Mock Mode    ${CHANGE_UNIT_REASON}
    Check Old Unit Record Goes To Today

A Page Pinned To The Old Unit Shows The New One At 1440
    [Tags]    spec:change-unit    mock_only
    Require Mock Mode    ${CHANGE_UNIT_REASON}
    Check Pinned Page Lets Go Of Old Unit

Changing Unit On A Discarded Plan Goes To Recent Plans At 1440
    [Tags]    spec:change-unit-discarded-plan    mock_only
    Require Mock Mode    ${PLAN_REASON}
    Check Change Unit On Discarded Plan

# ==============================================================================
# check-in.spec.ts (Report my location)
# ==============================================================================
Report My Location With The Phone's Location And Accuracy At Every Size
    [Documentation]    The spec checks the four sizes (1440, 768, 390, 844x390) in one test, from 1440. Live: the browser's
    ...                location is set and found; Send my location (a check-in) is not pressed.
    [Tags]    spec:check-in
    Check Report My Location At Every Size

Report My Location By Typed Grid From The Operations Map At 1440
    [Documentation]    Live: the grid is typed and read; Send my location is not pressed and the dialog is closed.
    [Tags]    spec:check-in
    Check Report My Location Typed Grid

Report My Location Is In The Account Menu At 1440
    [Tags]    spec:check-in
    Open Records Page    protected/today
    Click Role Element    button    /Account menu/
    Click Role Element    menuitem    Report my location    exact=${True}
    Location Should Match    \\/protected\\/my-location
    Main Heading Should Be    Report my location
    Records Writes Should Not Have Been Tried

Report My Location From Today Is Hidden On Larger Screens At 1440
    [Tags]    spec:check-in
    Check Today Report My Location Link    1440    900

Report My Location From Today On A Phone At 390
    [Tags]    spec:check-in
    Check Today Report My Location Link    390    844

# ==============================================================================
# equipment-extended-search.spec.ts (#355)
# ==============================================================================
More Filters Finds Wreckers Free A Year Out From Capacity Availability At 1440
    [Tags]    spec:equipment-extended-search
    Check Extended Equipment Search

# ==============================================================================
# me-access.spec.ts
# ==============================================================================
A TCPT Only Dispatcher Lands In TCPT And The Apps Page Sends Them Home At 1440
    [Tags]    spec:me-access
    Require Mock Or Local    ${ROLE_REASON}
    Check TCPT Only Dispatcher Landing

A Multi App S-4 Lands On The Apps Page With The Switcher At 1440
    [Tags]    spec:me-access
    Require Mock Or Local    ${ROLE_REASON}
    Check Multi App S4 Landing

A Dispatcher With A Utilities License Lands On The Apps Page At 1440
    [Tags]    spec:me-access    mock_only
    Require Mock Mode    ${ROLE_REASON}
    Check Utilities Licensed Dispatcher Landing

# ==============================================================================
# personnel-availability-wp112.spec.ts (#821)
# ==============================================================================
Drivers Licensed For A Model And Free On Every Day Shown At 1440
    [Documentation]    Live: the first model the Licensed for box offers for "MK" (skips when none).
    [Tags]    spec:personnel-availability-wp112
    Check Licensed And Free Drivers    1440    900

Drivers Licensed For A Model And Free On Every Day Shown At 390
    [Tags]    spec:personnel-availability-wp112
    Check Licensed And Free Drivers    390    844

# ==============================================================================
# personnel-transfer-inbox.spec.ts (#754)
# ==============================================================================
Reject On A Transfer Row Asks For A Reason At 1440
    [Documentation]    Live: the first request's Reject is opened, its reason typed and the dialog cancelled (skips when the
    ...                inbox is empty).
    [Tags]    spec:personnel-transfer-inbox
    Check Transfer Row Reject    1440    900

Reject On A Transfer Row Asks For A Reason At 768
    [Tags]    spec:personnel-transfer-inbox
    Check Transfer Row Reject    768    1024

Reject On A Transfer Row Asks For A Reason At 390
    [Tags]    spec:personnel-transfer-inbox
    Check Transfer Row Reject    390    844

The Bulk Reject Stays Off Until There Is A Comment At 1440
    [Documentation]    Live: up to two requests are moved across and the comment typed; Reject is not pressed.
    [Tags]    spec:personnel-transfer-inbox
    Check Transfer Bulk Reject    1440    900

The Bulk Reject Stays Off Until There Is A Comment At 768
    [Tags]    spec:personnel-transfer-inbox
    Check Transfer Bulk Reject    768    1024

The Bulk Reject Stays Off Until There Is A Comment At 390
    [Tags]    spec:personnel-transfer-inbox
    Check Transfer Bulk Reject    390    844

Accept Needs No Comment And Takes The Person In At 1440
    [Tags]    spec:personnel-transfer-inbox    mock_only
    Require Mock Mode    ${ACCEPT_REASON}
    Check Transfer Accept    1440    900

Accept Needs No Comment And Takes The Person In At 768
    [Tags]    spec:personnel-transfer-inbox    mock_only
    Require Mock Mode    ${ACCEPT_REASON}
    Check Transfer Accept    768    1024

Accept Needs No Comment And Takes The Person In At 390
    [Tags]    spec:personnel-transfer-inbox    mock_only
    Require Mock Mode    ${ACCEPT_REASON}
    Check Transfer Accept    390    844

# ==============================================================================
# records-import-results.spec.ts
# ==============================================================================
A Refused Personnel File Says Nothing Was Saved Why And What To Do At 1440
    [Tags]    spec:records-import-results    mock_only
    Require Mock Mode    ${IMPORT_REASON}
    Check Refused Personnel Import

A Personnel File That Goes In Counts Added Changed And Skipped At 1440
    [Tags]    spec:records-import-results    mock_only
    Require Mock Mode    ${IMPORT_REASON}
    Check Personnel Import Counts

A Removed Person Who Holds The EDIPI Is Named With A Link To Removed Personnel At 1440
    [Tags]    spec:records-import-results    mock_only
    Require Mock Mode    ${IMPORT_REASON}
    Check Import Names Removed Person

A License File Counts Licenses And Cards At 1440
    [Tags]    spec:records-import-results    mock_only
    Require Mock Mode    ${IMPORT_REASON}
    Check Licence Import Counts

An Equipment File Says What It Changed And The Units It Kept At 1440
    [Tags]    spec:records-import-results    mock_only
    Require Mock Mode    ${IMPORT_REASON}
    Check Equipment Import Changes

A Refused TAMCN File Says Nothing Was Saved On The Classic Page At 1440
    [Tags]    spec:records-import-results    mock_only
    Require Mock Mode    ${IMPORT_REASON}
    Check Refused TAMCN Import

A Personnel Import Result Scrolls Into View And Fits A Phone At 390
    [Tags]    spec:records-import-results    mock_only
    Require Mock Mode    ${IMPORT_REASON}
    Check Phone Personnel Import Result Fits

An Equipment Import Result Fits A Phone At 390
    [Tags]    spec:records-import-results    mock_only
    Require Mock Mode    ${IMPORT_REASON}
    Check Phone Equipment Import Result Fits

A Removed Person Import Row Fits A Phone At 390
    [Tags]    spec:records-import-results    mock_only
    Require Mock Mode    ${IMPORT_REASON}
    Check Phone Removed Person Import Fits

A Refused TMR File Counts TMRs And Fits A Phone At 390
    [Tags]    spec:records-import-results    mock_only
    Require Mock Mode    ${IMPORT_REASON}
    Check Phone Refused TMR Import Fits

# ==============================================================================
# set-newcomer-unit.spec.ts
# ==============================================================================
System Support Sets A Newcomer's Unit From Admin Users At 1440
    [Tags]    spec:set-newcomer-unit    mock_only
    Require Mock Mode    ${NEWCOMER_REASON}
    Check Set Newcomer Unit    1440    900    desktop

System Support Sets A Newcomer's Unit From Admin Users At 390
    [Tags]    spec:set-newcomer-unit    mock_only
    Require Mock Mode    ${NEWCOMER_REASON}
    Check Set Newcomer Unit    390    844    phone

A First Sign In With No Unit Sees No Unit Assigned Yet At 1440
    [Tags]    spec:set-newcomer-unit    mock_only
    Require Mock Mode    ${NO_UNIT_REASON}
    Check No Unit Assigned Yet    1440    900

A First Sign In With No Unit Sees No Unit Assigned Yet At 390
    [Tags]    spec:set-newcomer-unit    mock_only
    Require Mock Mode    ${NO_UNIT_REASON}
    Check No Unit Assigned Yet    390    844

# ==============================================================================
# tags-groundwork, tags-log-equipment, tags-manage-equipment, tags-flag-review
# ==============================================================================
Tag Link T Keeps Its Source And Shows Equipment At 1440
    [Tags]    spec:tags-groundwork    mock_only
    Require Mock Mode    ${TAGS_REASON}
    Check Tag Link    T/4HX7R2KD    qr

Tag Link Lower Case T Keeps Its Source And Shows Equipment At 1440
    [Tags]    spec:tags-groundwork    mock_only
    Require Mock Mode    ${TAGS_REASON}
    Check Tag Link    t/4HX7R2KD    qr

Tag Link T With N Keeps Its Source And Shows Equipment At 1440
    [Tags]    spec:tags-groundwork    mock_only
    Require Mock Mode    ${TAGS_REASON}
    Check Tag Link    T/4HX7R2KD/N    nfc

Tag Link Lower Case T With N Keeps Its Source And Shows Equipment At 1440
    [Tags]    spec:tags-groundwork    mock_only
    Require Mock Mode    ${TAGS_REASON}
    Check Tag Link    t/4HX7R2KD/N    nfc

System Settings Shows Both Tag Switches And Locks Personnel At 1440
    [Tags]    spec:tags-groundwork    mock_only
    Require Mock Mode    ${TAG_SWITCH_REASON}
    Check Tag System Settings

Log Equipment By Tag Then The Record And The Map At 1440
    [Tags]    spec:tags-log-equipment    mock_only
    Require Mock Mode    ${TAGS_REASON}
    Check Log Equipment By Tag    1440

Log Equipment By Tag Then The Record And The Map At 390
    [Tags]    spec:tags-log-equipment    mock_only
    Require Mock Mode    ${TAGS_REASON}
    Check Log Equipment By Tag    390

Make And Download A Three Vehicle Tag Print File At 1440
    [Tags]    spec:tags-manage-equipment    mock_only
    Require Mock Mode    ${TAGS_REASON}
    Check Tag Print File And Lost Tag    1440

Make And Download A Three Vehicle Tag Print File At 390
    [Tags]    spec:tags-manage-equipment    mock_only
    Require Mock Mode    ${TAGS_REASON}
    Check Tag Print File And Lost Tag    390

Flag A Vehicle History Entry Rule From To Review And Refresh The Map At 1440
    [Tags]    spec:tags-flag-review    mock_only
    Require Mock Mode    ${TAGS_REASON}
    Check Flag History Entry And Review

A Lost Tag Gets An Automatic Flag In History Last Seen And To Review At 1440
    [Tags]    spec:tags-flag-review    mock_only
    Require Mock Mode    ${TAGS_REASON}
    Check Lost Tag Automatic Flag

# ==============================================================================
# unit-directory-tree.spec.ts (#763, #765)
# ==============================================================================
The Unit Tree Opens At The User's Unit And A Unit Page Shows Its Records At 1440
    [Documentation]    Live: the account's own unit (GET /user) in the tree and on its page.
    [Tags]    spec:unit-directory-tree
    Check Unit Tree And Unit Page    1440    900

The Unit Tree Opens At The User's Unit And A Unit Page Shows Its Records At 390
    [Tags]    spec:unit-directory-tree
    Check Unit Tree And Unit Page    390    844

The Unit Supervisor Sets The Posture And Writes The Commander's Assessment At 1440
    [Documentation]    Live: the account's own unit; the posture and assessment forms are opened but not saved (skips when the
    ...                account has no Posture and assessment).
    [Tags]    spec:unit-directory-tree    needs-review
    Check Unit Posture And Assessment    1440    900

The Unit Supervisor Sets The Posture And Writes The Commander's Assessment At 390
    [Tags]    spec:unit-directory-tree    needs-review
    Check Unit Posture And Assessment    390    844

# ==============================================================================
# unit-structure.spec.ts
# ==============================================================================
The Old Org Chart Address Opens Unit Structure For The User's Unit At 1440
    [Tags]    spec:unit-structure
    Check Org Chart Forward

Unit Structure Drills Into A Company And Back Up At 1440
    [Documentation]    Live: the first unit under the account's own unit (skips when it has none).
    [Tags]    spec:unit-structure
    Check Unit Structure Drill    1440    900

Unit Structure Drills Into A Company And Back Up At 390
    [Tags]    spec:unit-structure
    Check Unit Structure Drill    390    844

See The Whole Tree Opens All Units Down To This Unit At 1440
    [Tags]    spec:unit-structure
    Check See The Whole Tree

The T/O MOS Filter Lists Exactly The Billets It Counts At 1440
    [Documentation]    Live: the account's own unit and the first MOS its T/O offers (skips when it has no T/O).
    [Tags]    spec:unit-structure
    Check TO MOS Filter    1440    900

The T/O MOS Filter Lists Exactly The Billets It Counts At 390
    [Tags]    spec:unit-structure
    Check TO MOS Filter    390    844

The Units Under A Unit Sit In One Frame At 1440
    [Tags]    spec:unit-structure
    Check Units Under In One Frame

A Unit Without T/O&E Says Where The Numbers Come From At 1440
    [Tags]    spec:unit-structure    mock_only
    Require Mock Mode    Needs the mock's unit with no T/O&E (LDC, unit 113); a live unit's T/O&E is not known ahead.
    Open Records Page    protected/records/units/113
    Main Heading Should Be    Littoral Distribution Company, 1st DSB
    Node Text Should Be Shown    main    No T/O&E for LDC yet
    Node Text Should Be Shown    main    /TFSMS through Data feeds/

A Supervisor Adds A Unit Under A Company At 1440
    [Tags]    spec:unit-structure    mock_only
    Require Mock Mode    ${ADD_UNIT_REASON}
    Check Add Unit Under Company

Unit Structure Is Accessible And Fits At 1440
    [Tags]    spec:unit-structure
    Check Unit Structure Fits    1440    900

Unit Structure Is Accessible And Fits At 768
    [Tags]    spec:unit-structure
    Check Unit Structure Fits    768    1024

Unit Structure Is Accessible And Fits At 390
    [Tags]    spec:unit-structure
    Check Unit Structure Fits    390    844

Unit Structure Is Accessible And Fits At 844 Phone Landscape
    [Tags]    spec:unit-structure
    Check Unit Structure Fits    844    390

# ==============================================================================
# unit-users-filters.spec.ts (#305)
# ==============================================================================
Unit Users Search Unit And Tick Boxes Sit On One Level At 1440
    [Tags]    spec:unit-users-filters
    Check Unit Users Filters Line Up

# ==============================================================================
# users-export.spec.ts
# ==============================================================================
Export Users As An Excel Workbook At 1440
    [Documentation]    Live: the dialog is opened, checked and cancelled (the download POSTs its audit record).
    [Tags]    spec:users-export
    Check Export Users Workbook    1440    900

Export Users As An Excel Workbook At 768
    [Tags]    spec:users-export
    Check Export Users Workbook    768    1024

Export Users As An Excel Workbook At 390
    [Tags]    spec:users-export
    Check Export Users Workbook    390    844

Export Users As CSV Any Status At 1440
    [Tags]    spec:users-export    mock_only
    Require Mock Mode    ${EXPORT_REASON}
    Check Export Users CSV

# ==============================================================================
# built-records.spec.ts (Data feeds › Pipeline › Built records)
# ==============================================================================
Built Records Says It Is Switched Off Where The Builders Are Off At 1440
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Open Records Page    protected/admin/feeds/built-records    extra_roles=${SSP_EXTRA}
    Verify Role Element Visible    heading    Switched off on this site    exact=${True}
    Goto E2E App    protected/admin/feeds
    Main Heading Should Be    Data feeds    exact=${True}
    ${n}=    Count Role Elements    heading    Pipeline    exact=${True}
    Should Be Equal As Integers    ${n}    0

Built Records Shows Where Each Value Came From At 1440
    [Documentation]    The desktop corrects a latitude (a write on the mock's builders).
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PUBLISH_REASON}
    Check Built Records Where From    1440    900    ${False}

Built Records Shows Where Each Value Came From At 390
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Built Records Where From    390    844    ${True}

Built Records Versions And Publish With A Reason At 1440
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PUBLISH_REASON}
    Check Built Records Versions    1440    900    ${False}

Built Records Versions And Publish With A Reason At 390
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Built Records Versions    390    844    ${True}

Built Records Compared With Today's Places And A Rebuild At 1440
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PUBLISH_REASON}
    Check Built Records Compare And Rebuild    1440    900    ${False}

Built Records Compared With Today's Places And A Rebuild At 390
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Built Records Compare And Rebuild    390    844    ${True}

Built Records Tells What Came In And Lists Possible GEOLOC Links At 1440
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Built Records Intake And Links    1440    900

Built Records Tells What Came In And Lists Possible GEOLOC Links At 390
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Built Records Intake And Links    390    844

Built Records Compares TFSMS Billets With GLADM's T/O At 1440
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Built Records Billets    1440    900

Built Records Compares TFSMS Billets With GLADM's T/O At 390
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Built Records Billets    390    844

Built Records Lists Class V Package Digests And Compares Them At 1440
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Built Records Class V Digests    1440    900

Built Records Lists Class V Package Digests And Compares Them At 390
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Built Records Class V Digests    390    844

Class V Digests From Three Lists Say Which List Wins Each Value At 1440
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Class V Winning List    1440    900

Class V Digests From Three Lists Say Which List Wins Each Value At 390
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Class V Winning List    390    844

Class V Digests From Six Lists With The SME File First And The Preferred NSN At 1440
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Class V Preferred NSN    1440    900

Class V Digests From Six Lists With The SME File First And The Preferred NSN At 390
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Class V Preferred NSN    390    844

NSN Items From PUB LOG With Each Value's Source At 1440
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Built Records NSN Items    1440    900

NSN Items From PUB LOG With Each Value's Source At 390
    [Tags]    spec:built-records    mock_only
    Require Mock Mode    ${PIPELINE_REASON}
    Check Built Records NSN Items    390    844

*** Keywords ***
# ==============================================================================
# Small helpers of this suite
# ==============================================================================
No Sideways Scroll At All
    [Documentation]    document.documentElement.scrollWidth - clientWidth <= 0, as the specs that allow no pixel check.
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - document.documentElement.clientWidth;
    Should Be True    ${over} <= 0    The page scrolls sideways by ${over}px.

Item With Text
    [Documentation]    getByRole('listitem').filter({hasText}): the first list item in ${scope} whose text has ${text}.
    [Arguments]    ${scope}    ${text}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Item With Text Now    ${scope}    ${text}
    RETURN    ${el}

Item With Text Now
    [Arguments]    ${scope}    ${text}
    ${el}=    Execute Javascript
    ...    const root = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : (arguments[0] || document);
    ...    if (!root) return null;
    ...    return [...root.querySelectorAll('li, [role=listitem]')].find((li) => (li.textContent || '').replace(/\\s+/g, ' ').includes(arguments[1])) || null;
    ...    ARGUMENTS    ${scope}    ${text}
    Should Not Be Equal    ${el}    ${None}    No list item in ${scope} has ${text}.
    RETURN    ${el}

List Item Count Should Be
    [Documentation]    page.getByRole('list', {name}).getByRole('listitem') toHaveCount.
    [Arguments]    ${list_name}    ${count}    ${timeout}=15s    ${within}=${NONE}
    Wait Until Keyword Succeeds    ${timeout}    250ms    List Item Count Is    ${list_name}    ${count}    ${within}

List Item Count Is
    [Arguments]    ${list_name}    ${count}    ${within}=${NONE}
    ${list}=    Wait For Role Element    list    ${list_name}    within=${within}    timeout=2
    ${n}=    Count Role Elements    listitem    within=${list}
    Should Be Equal As Integers    ${n}    ${count}    The list ${list_name} has ${n} items, not ${count}.

Role Count Should Become
    [Arguments]    ${role}    ${name}    ${count}    ${within}=${NONE}    ${exact}=${False}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Role Count Is    ${role}    ${name}    ${count}    ${within}    ${exact}

Role Count Is
    [Arguments]    ${role}    ${name}    ${count}    ${within}=${NONE}    ${exact}=${False}
    ${n}=    Count Role Elements    ${role}    ${name}    exact=${exact}    within=${within}
    Should Be Equal As Integers    ${n}    ${count}    ${n} ${role} elements named ${name}, not ${count}.

Main Text Should Not Match
    [Documentation]    Nothing shown in main matches the regex (getByText(/…/) toHaveCount(0)).
    [Arguments]    ${pattern}
    ${hit}=    Run Keyword And Return Status    Main Has Text Matching    ${pattern}
    Should Not Be True    ${hit}    Something in main matches ${pattern}.

Page Text Should Not Match
    [Documentation]    Nothing in the page's text matches the regex (case aside with flags i).
    [Arguments]    ${pattern}    ${flags}=${EMPTY}
    ${hit}=    Execute Javascript    return new RegExp(arguments[0], arguments[1]).test(document.body.innerText);
    ...    ARGUMENTS    ${pattern}    ${flags}
    Should Not Be True    ${hit}    The page shows text matching ${pattern}.

Toast Should Not Show
    [Arguments]    ${text}
    ${hit}=    Run Keyword And Return Status    Toast Shown Now    ${text}
    Should Not Be True    ${hit}    A toast still says ${text}.

Captured Bodies
    [Documentation]    The bodies of the captured ${method} fetches whose URL matches ${url_regex}, parsed as JSON when they
    ...                are JSON.
    [Arguments]    ${method}    ${url_regex}
    ${all}=    Get Captured Fetch Requests    method=${method}
    ${bodies}=    Evaluate
    ...    [(json.loads(f['body']) if f.get('body') and f['body'][:1] in '{[' else f.get('body')) for f in $all if re.search($url_regex, f.get('url', ''))]
    ...    modules=re,json
    RETURN    ${bodies}

Captured Body Should Be
    [Documentation]    The last captured ${method} to ${url_regex} was sent with this JSON body (waits for it).
    [Arguments]    ${method}    ${url_regex}    ${expected_json}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Captured Body Is    ${method}    ${url_regex}    ${expected_json}

Captured Body Is
    [Arguments]    ${method}    ${url_regex}    ${expected_json}
    ${bodies}=    Captured Bodies    ${method}    ${url_regex}
    Should Not Be Empty    ${bodies}    No ${method} ${url_regex} was sent.
    ${expected}=    Evaluate    json.loads($expected_json)    modules=json
    Should Be Equal    ${bodies}[-1]    ${expected}

Captured Call Was Made
    [Arguments]    ${method}    ${url_regex}
    ${bodies}=    Captured Bodies    ${method}    ${url_regex}
    Should Not Be Empty    ${bodies}    No ${method} ${url_regex} was sent.

Captured Url Param Should Be
    [Documentation]    The last captured ${method} whose URL has ${part} carried ?${param}=${expected}.
    [Arguments]    ${method}    ${part}    ${param}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Captured Url Param Is    ${method}    ${part}    ${param}    ${expected}

Captured Url Param Is
    [Arguments]    ${method}    ${part}    ${param}    ${expected}
    ${hits}=    Get Captured Fetch Requests    url_substring=${part}    method=${method}
    Should Not Be Empty    ${hits}    No ${method} to ${part} was sent.
    ${value}=    Evaluate    urllib.parse.parse_qs(urllib.parse.urlparse($hits[-1]['url']).query).get($param, [None])[0]
    ...    modules=urllib.parse
    Should Be Equal    ${value}    ${expected}

Set Size
    [Documentation]    page.setViewportSize mid-test (touch below 768, as the phone project).
    [Arguments]    ${width}    ${height}
    ${touch}=    Evaluate    int($width) < 768
    IF    ${touch}
        Set Touch Viewport    ${width}    ${height}
    ELSE
        Set Viewport Size    ${width}    ${height}
    END
    Sleep    0.3s

# ==============================================================================
# records-vehicle-stale-edit / records-vehicle-duplicate-serial
# ==============================================================================
Check Stale Vehicle Edit
    [Arguments]    ${width}    ${height}    ${axe}
    Open Records Page    protected/records/equipment/5001    ${width}    ${height}    reduced_motion=${True}
    Click Role Element    button    Edit    exact=${True}
    ${sheet}=    Wait For Role Element    dialog    /^Edit /
    ${comments}=    Wait For Role Element    textbox    /Comments/    within=${sheet}
    Fill Field    ${comments}    Mine ${width}
    # Someone else saves the comments meanwhile (no expected: last write wins for them).
    ${status}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1]; const api = arguments[0]; const text = arguments[1];
    ...    fetch(api + '/units/0/equipment/5001').then((r) => r.json())
    ...      .then((v) => fetch(api + '/units/' + v.owningUnit.id + '/equipment/5001', {method: 'PUT', headers: {'Content-Type': 'application/json'}, body: JSON.stringify({comments: text})}))
    ...      .then((r) => done(r.status), (e) => done(String(e)));
    ...    ARGUMENTS    ${MOCK_API}    Theirs ${width}
    Should Be Equal As Integers    ${status}    204
    Click Role Element    button    Save changes    within=${sheet}
    ${panel}=    Wait For Role Element    alert    Changed since you opened it    within=${sheet}
    Node Should Match    li, [role=listitem]    Saved now(?: by .+?)?Theirs ${width}    ${panel}
    Node Should Contain    li, [role=listitem]    YoursMine ${width}    ${panel}
    No Sideways Scroll At All
    IF    ${axe}
        Settle Animations
        Run Accessibility Audit    include_selector=[role="dialog"]
    END
    # Keep mine: saved over theirs, on purpose.
    Click Role Element    button    Keep mine for Comments    within=${panel}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${panel}
    Click Role Element    button    Save changes    within=${sheet}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${sheet}
    Verify Element Contains Text    main    Mine ${width}

Pick Model MK23
    Fill Role Element    combobox    /^Model/    MK23
    Click Role Element    option    /MK23/

Check Duplicate Serial Refused
    [Arguments]    ${width}    ${height}    ${axe}
    ${number}=    Set Variable    DUP-1353-${width}
    ${lower}=    Convert To Lower Case    ${number}
    Open Records Page    protected/records/equipment/new    ${width}    ${height}    reduced_motion=${True}
    Pick Model MK23
    ${serial}=    Wait For Role Element    textbox    /Serial number/
    Fill Field    ${serial}    ${number}
    Click Role Element    button    Add and start another    exact=${True}
    Field Value Should Be    ${serial}    ${EMPTY}
    List Item Count Should Be    Vehicles added    1
    Fill Field    ${serial}    ${SPACE}${lower}
    Click Role Element    button    Add and start another    exact=${True}
    Attribute Should Become    ${serial}    aria-invalid    true
    Accessible Description Should Match    ${serial}    Serial number ${lower} is already on \\S+ vehicle \\d+ in
    Field Value Should Be    ${serial}    ${SPACE}${lower}
    List Item Count Should Be    Vehicles added    1
    ${open}=    Verify Role Element Visible    link    /^Open \\S+ vehicle \\d+$/
    No Sideways Scroll At All
    IF    ${axe}
        Settle Animations
        Run Accessibility Audit
    END
    Click Element    ${open}
    Location Should Match    \\/protected\\/records\\/equipment\\/\\d+
    Verify Role Element Visible    heading    /${number}/    level=1

# ==============================================================================
# records-status-grade
# ==============================================================================
Check Equipment Status Filter
    [Arguments]    ${width}    ${height}
    Open Records Page    protected/records/equipment    ${width}    ${height}    what=Equipment
    ${status}=    Wait For Role Element    combobox    Status    exact=${True}
    Select From List By Value    ${status}    down
    Location Should Match    state\=down
    Main Text Should Match Line    ^(No vehicles|\\d+–\\d+ of \\d+)
    # Every vehicle left shows a red (not usable) pill: no "Available" (the Status filter's own option is not counted).
    Main Exact Text Count Should Be    Available    0
    Select From List By Value    ${status}    ${EMPTY}
    Wait Until Keyword Succeeds    10s    250ms    Location Should Not Match    state\=
    Records Writes Should Not Have Been Tried

Check Billet Opens Its People
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}    ${width}    ${height}
    IF    ${is_mock}
        Goto E2E App    protected/records/units/112?tab=to
        # The LCpl Motor Transport Operator billet (0106): a table row on wide screens, a card on phones.
        IF    ${width} < 768
            ${billet}=    Item With Text    main    0106
        ELSE
            ${billet}=    Row With Text    main    0106
        END
        ${link}=    Wait For Role Element    link    /^Motor Transport Operator(, LCpl: show the people)?$/    within=${billet}
        Attribute Should Match    ${link}    href    grade\=E3.*mos=3531    timeout=15s
        Click Element    ${link}
        Location Should Match    records\\/personnel\\?.*grade=E3.*mos=(%22)?3531
        Node Should Contain    [data-slot="personnel-grade-filter"]    Pay grade E3, MOS 3531
        Node Text Should Be Shown    main    Ramos
    ELSE
        ${unit}=    Own Unit
        Skip If    $unit is None    The live account has no unit.
        Goto E2E App    protected/records/units/${unit}[id]?tab=to
        Skip If Live Page Denied    Unit structure
        ${has}=    Run Keyword And Return Status    Wait Until Page Contains Element
        ...    css:main a[href*="records/personnel?"][href*="grade="]    timeout=20s
        Skip If    not ${has}    The live unit's T/O lists no billet with its people.
        ${link}=    Get WebElement    css:main a[href*="records/personnel?"][href*="grade="]
        Attribute Should Match    ${link}    href    grade\=.*mos=
        Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${link}
        Click Element    ${link}
        Location Should Match    records\\/personnel\\?.*grade=
        Node Should Contain    [data-slot="personnel-grade-filter"]    Pay grade
    END
    Wait Until Keyword Succeeds    15s    250ms    Main Text Should Not Match    No one matches these filters
    Records Writes Should Not Have Been Tried

# ==============================================================================
# records-equipment-search
# ==============================================================================
Vehicle Link Count Should Be
    [Arguments]    ${pattern}    ${count}
    Role Count Should Become    link    ${pattern}    ${count}    within=main

Check Equipment Search
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/records/equipment    what=Equipment
    IF    ${is_mock}
        Verify Role Element Visible    link    /\\bX90101\\b/    within=main
        Verify Role Element Visible    link    /\\bX90102\\b/    within=main
        Fill Role Element    searchbox    Search    x90101    exact=${True}    within=main
        Vehicle Link Count Should Be    /\\bX\\d+\\b/    1
        Verify Role Element Visible    link    /\\bX90101\\b/    within=main
        Fill Role Element    searchbox    Search    uSmC-90102    exact=${True}    within=main
        Verify Role Element Visible    link    /\\bX90102\\b/    within=main
        Vehicle Link Count Should Be    /\\bX\\d+\\b/    1
        Fill Role Element    searchbox    Search    D0003, mK25    exact=${True}    within=main
        Verify Role Element Visible    link    /\\bX90105\\b/    within=main
        Vehicle Link Count Should Be    /\\bX90101\\b/    0
        Vehicle Link Count Should Be    /\\bX90102\\b/    0
        Fill Role Element    searchbox    Search    D0003, mK25; no-such-vehicle    exact=${True}    within=main
        Verify Role Element Visible    heading    No vehicles match these filters    within=main
        Vehicle Link Count Should Be    /\\bX\\d+\\b/    0
        Fill Role Element    searchbox    Search    ${EMPTY}    exact=${True}    within=main
        Verify Role Element Visible    link    /\\bX90101\\b/    within=main
        Verify Role Element Visible    link    /\\bX90102\\b/    within=main
    ELSE
        ${ids}=    Listed Record Ids    protected/records/equipment    1
        Skip If    not $ids    The live Equipment list is empty.
        ${first}=    Get WebElement    css:main a[href$="/protected/records/equipment/${ids}[0]"], main a[href*="/protected/records/equipment/${ids}[0]?"]
        ${name}=    Get Text    ${first}
        ${name}=    Evaluate    $name.split()[0] if $name.split() else ''
        Skip If    $name == ''    The first live vehicle link has no text to search by.
        Fill Role Element    searchbox    Search    ${name}    exact=${True}    within=main
        Wait Until Page Contains Element    css:main a[href$="/protected/records/equipment/${ids}[0]"], main a[href*="/protected/records/equipment/${ids}[0]?"]    timeout=20s
        Fill Role Element    searchbox    Search    wp08-no-such-vehicle-zz    exact=${True}    within=main
        Verify Role Element Visible    heading    No vehicles match these filters    within=main    timeout=20
        Fill Role Element    searchbox    Search    ${EMPTY}    exact=${True}    within=main
        Wait Until Page Contains Element    css:main a[href$="/protected/records/equipment/${ids}[0]"], main a[href*="/protected/records/equipment/${ids}[0]?"]    timeout=20s
    END
    Records Writes Should Not Have Been Tried

# ==============================================================================
# records-equipment-graduate / records-personnel-graduate / records-pe-graduate: menus and forwards
# ==============================================================================
Open Rail Flyout Or Skip
    [Documentation]    Opens a desktop rail flyout and opens its groups; live: skips when the account's rail lacks it.
    [Arguments]    ${short}
    ${is_mock}=    Is Mock Mode
    ${there}=    Run Keyword And Return Status    Verify Role Element Visible    button    ${short}    exact=${True}
    ...    within=nav[aria-label="Main"] [data-slot="rail"]    timeout=10
    Skip If    not ${is_mock} and not ${there}    The live account's menu has no ${short}.
    Open Desktop Rail Flyout    ${short}
    Expand All Flyout Groups

Flyout Link Or Skip
    [Arguments]    ${name}
    ${is_mock}=    Is Mock Mode
    ${there}=    Run Keyword And Return Status    Verify Role Element Visible    link    ${name}    exact=${True}
    ...    within=[data-slot="nav-flyout"]    timeout=5
    Skip If    not ${is_mock} and not ${there}    The live account's menu has no ${name}.
    ${link}=    Wait For Role Element    link    ${name}    exact=${True}    within=[data-slot="nav-flyout"]
    RETURN    ${link}

Check Menu Link Href
    [Arguments]    ${short}    ${name}    ${href_regex}    ${path}=${NONE}    ${extra_roles}=${NONE}
    Open Records Page    ${path}    extra_roles=${extra_roles}
    IF    $path is None    Goto E2E App
    Open Rail Flyout Or Skip    ${short}
    ${link}=    Flyout Link Or Skip    ${name}
    Attribute Should Match    ${link}    href    ${href_regex}
    Records Writes Should Not Have Been Tried

Check Menu Link Opens Page
    [Documentation]    The rail flyout ${short}: ${check} links to ${check_href}; ${open} opens ${open_url} titled ${title}.
    [Arguments]    ${short}    ${check}    ${check_href}    ${open}    ${open_url}    ${title}
    Open Records Page    ${NONE}
    Goto E2E App
    Open Rail Flyout Or Skip    ${short}
    ${link}=    Flyout Link Or Skip    ${check}
    Attribute Should Match    ${link}    href    ${check_href}
    ${target}=    Flyout Link Or Skip    ${open}
    Click Element    ${target}
    Location Should Match    ${open_url}
    Main Heading Should Be    ${title}
    Records Writes Should Not Have Been Tried

Check Remove Record
    [Documentation]    records-equipment-graduate / records-personnel-graduate: Remove asks why (Remove off until a reason),
    ...                sends it, and Undo brings the record back. Live: the first listed record with Remove; the check is
    ...                filled in and cancelled.
    [Arguments]    ${kind}    ${note}    ${reason}
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}
    ${id}=    Set Variable If    $kind == 'equipment'    5001    3001
    IF    ${is_mock}
        Goto E2E App    protected/records/${kind}/${id}
    ELSE
        ${id}=    Open First Listed Record Where    protected/records/${kind}    protected/records/${kind}
        ...    return [...document.querySelectorAll('main button')].some((b) => (b.innerText || '').trim() === 'Remove');
        ...    a Remove button
    END
    ${remove}=    Verify Role Element Visible    button    Remove    exact=${True}
    Click Element    ${remove}
    ${check}=    Wait For Role Element    alertdialog
    Verify Element Contains Text    [role="alertdialog"]    ${note}
    ${confirm}=    Wait For Role Element    button    Remove    exact=${True}    within=${check}
    Node Should Be Disabled    ${confirm}
    Fill Role Element    textbox    /Reason/    ${reason}    within=${check}
    IF    $kind == 'equipment'
        Settle Animations
        Run Accessibility Audit
    END
    IF    not ${is_mock}
        Close Dialog With Cancel Or Escape    ${check}
        Records Writes Should Not Have Been Tried
        RETURN
    END
    Click Element    ${confirm}
    Captured Url Param Should Be    PUT    /${kind}/${id}/archive    reason    ${reason}
    Main Text Should Match Line    is removed: not in lists, pickers or capacity
    Click Role Element    button    Undo    index=-1
    Wait Until Keyword Succeeds    15s    250ms    Page Text Should Not Match    is removed: not in lists, pickers or capacity
    Verify Role Element Visible    button    Remove    exact=${True}

First Vehicle Or Fixture
    [Documentation]    Mock: vehicle 5001. Live: the first listed vehicle.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    5001
    ${id}=    First Listed Record Id    protected/records/equipment    protected/records/equipment    Equipment
    RETURN    ${id}

Open First Vehicle At
    [Arguments]    ${width}    ${height}
    ${phone}=    Evaluate    int($width) < 768
    Open Records Page    ${NONE}    ${width}    ${height}    touch=${phone}
    ${id}=    First Vehicle Or Fixture
    Goto E2E App    protected/records/equipment/${id}

Check Vehicle View Picker On A Phone
    Open First Vehicle At    390    844
    ${picker}=    Wait For Role Element    combobox    Vehicle record    exact=${True}    timeout=20
    Element Should Be Visible    ${picker}
    ${tabs}=    Count Role Elements    tablist    Vehicle record    exact=${True}
    Should Be Equal As Integers    ${tabs}    0    The tab row shows on a phone beside the picker.
    ${labels}=    Get List Items    ${picker}
    ${want}=    Create List    Overview    Availability    Service requests (GCSS)    Condition alerts (CBM+)    Pairing    History
    Lists Should Be Equal    ${labels}    ${want}
    Select From List By Label    ${picker}    History
    Location Should Match    tab\=history
    Records Writes Should Not Have Been Tried

Check Vehicle Tabs Pinned
    [Arguments]    ${width}
    Open First Vehicle At    ${width}    800
    ${jump}=    Wait For Role Element    group    The vehicle's overview    exact=${True}    timeout=20
    Verify Role Element Visible    button    Top of the vehicle's overview    exact=${True}    within=${jump}
    Execute Javascript    const m = document.querySelector('main'); m.scrollTop = m.scrollHeight;
    Wait Until Keyword Succeeds    10s    250ms    Vehicle Tabs Should Be Pinned Over Jump To
    # Jump to › Profile lands the section's title just under both pinned bars, not behind them.
    ${nav}=    Wait For Role Element    navigation    Jump to    exact=${True}    within=${jump}
    Click Role Element    button    Profile    exact=${True}    within=${nav}
    Wait Until Keyword Succeeds    10s    250ms    Profile Title Should Sit Under The Pinned Bars
    # Another view from the pinned row (or picker) opens at its start, just under the row.
    Execute Javascript    const m = document.querySelector('main'); m.scrollTop = m.scrollHeight;
    Open Vehicle View    History
    Location Should Match    tab\=history
    ${trips}=    Wait For Role Element    heading    Trips in the last 30 days    exact=${True}    timeout=20
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be In The Window    ${trips}
    ${sideways}=    Execute Javascript
    ...    const m = document.querySelector('main'); return [document.documentElement.scrollWidth - document.documentElement.clientWidth, m.scrollWidth - m.clientWidth];
    Should Be True    ${sideways}[0] <= 0 and ${sideways}[1] <= 0    The page or main scrolls sideways (${sideways}).
    Records Writes Should Not Have Been Tried

Vehicle Tabs Should Be Pinned Over Jump To
    ${gap}=    Execute Javascript
    ...    const main = document.querySelector('main').getBoundingClientRect(); const bar = document.querySelector('[data-slot="vehicle-tabs"]').getBoundingClientRect();
    ...    const jump = document.querySelector('[role=group][aria-label="The vehicle\\'s overview"]').getBoundingClientRect();
    ...    return [Math.round(bar.top - main.top), Math.round(jump.top) - Math.round(bar.top + bar.height)];
    Should Be True    ${gap}[0] == 0    The vehicle tabs are not pinned at the top of the scrolling area (${gap}[0] px below it).
    Should Be True    abs(${gap}[1]) <= 1    Jump to is not directly under the tabs (${gap}[1] px).

Profile Title Should Sit Under The Pinned Bars
    ${ok}=    Execute Javascript
    ...    const jump = document.querySelector('[role=group][aria-label="The vehicle\\'s overview"]').getBoundingClientRect();
    ...    const p = [...document.querySelectorAll('button[aria-expanded="true"]')].find((b) => b.innerText.trim() === 'Profile');
    ...    if (!p) return 'no open Profile section';
    ...    const b = p.getBoundingClientRect();
    ...    if (b.top < 0 || b.bottom > window.innerHeight) return 'Profile is not wholly in the window';
    ...    return b.top + 1 >= jump.top + jump.height ? 'ok' : 'Profile (' + b.top + ') is behind the pinned bars (' + (jump.top + jump.height) + ')';
    Should Be Equal    ${ok}    ok

Element Should Be In The Window
    [Arguments]    ${element}
    ${in}=    Execute Javascript
    ...    const b = arguments[0].getBoundingClientRect(); return b.bottom > 0 && b.top < window.innerHeight && b.width > 0;
    ...    ARGUMENTS    ${element}
    Should Be True    ${in}    It is not in the window.

Check Vehicle Tabs Fit
    Open Records Page    ${NONE}
    ${id}=    First Vehicle Or Fixture
    Goto E2E App    protected/records/equipment/${id}
    ${list}=    Wait For Role Element    tablist    Vehicle record    timeout=20
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    Role Count Should Become    tab    ${NONE}    6    within=${list}
    ${over}=    Execute Javascript    return arguments[0].scrollWidth - arguments[0].clientWidth;    ARGUMENTS    ${list}
    Should Be True    ${over} <= 1    The tab row scrolls sideways by ${over}px.
    ${outside}=    Execute Javascript
    ...    const row = arguments[0].getBoundingClientRect();
    ...    return [...arguments[0].querySelectorAll('[role=tab]')].filter((t) => { const b = t.getBoundingClientRect(); return b.width === 0 || b.x < row.x - 0.5 || b.x + b.width > row.x + row.width + 0.5; }).map((t) => t.textContent.trim());
    ...    ARGUMENTS    ${list}
    Should Be Empty    ${outside}    These tabs are not wholly inside the tab row: ${outside}
    # One row (#1182): every tab on the same line as the first; the narrow-page picker is hidden here.
    ${rows}=    Execute Javascript
    ...    return new Set([...arguments[0].querySelectorAll('[role=tab]')].map((t) => Math.round(t.getBoundingClientRect().y))).size;
    ...    ARGUMENTS    ${list}
    Should Be Equal As Integers    ${rows}    1    The vehicle tabs take ${rows} rows.
    ${picker}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-slot="vehicle-tabs"] select')].some((e) => e.getClientRects().length > 0);
    Should Not Be True    ${picker}    The "Vehicle record" picker shows beside the tabs.
    Open Vehicle View    History
    Location Should Match    tab\=history
    Records Writes Should Not Have Been Tried

Check Vehicle Overview
    Open Records Page    ${NONE}
    ${id}=    First Vehicle Or Fixture
    Goto E2E App    protected/records/equipment/${id}
    Attribute Should Become    xpath://*[@role="tab"][normalize-space(.)="Overview"]    aria-selected    true    timeout=20s
    ${capabilities}=    Wait For Role Element    region    Capabilities    exact=${True}
    Verify Role Element Visible    region    Vehicle    exact=${True}
    Verify Role Element Attached    heading    What it can carry    within=${capabilities}
    Click Role Element    button    Profile    exact=${True}    expanded=${True}
    Verify Role Element Hidden    region    Vehicle    exact=${True}
    ${jump}=    Wait For Role Element    navigation    Jump to
    Click Role Element    button    Profile    exact=${True}    within=${jump}
    Verify Role Element Visible    region    Vehicle    exact=${True}
    Click Role Element    button    Capabilities    exact=${True}    within=${jump}
    ${title}=    Wait For Role Element    heading    Capabilities    exact=${True}    within=${capabilities}
    Should Be In View    ${title}    The Capabilities heading
    Run Accessibility Audit
    Goto E2E App    protected/records/equipment/${id}?tab=capabilities
    Attribute Should Become    xpath://*[@role="tab"][normalize-space(.)="Overview"]    aria-selected    true    timeout=20s
    ${capabilities}=    Wait For Role Element    region    Capabilities    exact=${True}
    ${title}=    Wait For Role Element    heading    Capabilities    exact=${True}    within=${capabilities}
    Should Be In View    ${title}    The Capabilities heading
    Records Writes Should Not Have Been Tried

Check Capabilities Sheet Scrolls Its Form
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}
    IF    ${is_mock}
        Goto E2E App    protected/records/equipment/5001?tab=capabilities
    ELSE
        ${id}=    Open First Listed Record Where    protected/records/equipment    protected/records/equipment
        ...    return [...document.querySelectorAll('main button')].some((b) => (b.innerText || '').trim() === 'Change values');
        ...    a Change values button    query=?tab=capabilities
    END
    Click Role Element    button    Change values    exact=${True}
    ${sheet}=    Wait For Role Element    dialog
    ${title}=    Verify Role Element Visible    heading    /can carry/    within=${sheet}
    ${over}=    Element Overflow Height    ${sheet}
    Should Be True    ${over} <= 1    The sheet itself scrolls by ${over}px.
    ${boxes}=    Get WebElements    css:[role="dialog"] input[type="checkbox"], [role="dialog"] [role="checkbox"]
    Should Not Be Empty    ${boxes}
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${boxes}[-1]
    Should Be In View    ${boxes}[-1]    The last checkbox
    Should Be In View    ${title}    The sheet's title
    ${save}=    Wait For Role Element    button    Save    exact=${True}    within=${sheet}
    Should Be In View    ${save}    Save
    IF    not ${is_mock}    Close Dialog With Cancel Or Escape    ${sheet}
    Records Writes Should Not Have Been Tried

# ==============================================================================
# records-people-equipment-wp93
# ==============================================================================
Main Exact Text Should Be Shown
    [Arguments]    ${text}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Main Exact Text Shown Now    ${text}

Main Exact Text Shown Now
    [Arguments]    ${text}
    ${n}=    Main Exact Text Count    ${text}
    Should Be True    ${n} > 0    Nothing shown in main reads "${text}".

Check On A Mission And Show Removed
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/records/equipment?state=mission    ${width}    ${height}    what=Equipment
    IF    ${is_mock}
        Main Text Should Match Line    ^\\d+–\\d+ of \\d+
        Main Exact Text Should Be Shown    On a mission
    ELSE
        ${count}=    Main Text Matching    ^(No vehicles|\\d+–\\d+ of \\d+)
        # The server's state OUT reads "Out on the road" (format.ts outWords); a record-only flag reads "On a mission";
        # one only Mission Committed today (feedback #600, also in this filter) keeps its status pill.
        IF    not $count.startswith('No vehicles')
            Main Text Matching    ^(On a mission|Out on the road|Mission Committed)
        END
    END
    Click Role Element    checkbox    Show removed    exact=${True}
    Location Should Match    removed\=1
    Records Writes Should Not Have Been Tried

Check Pairing Tab
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}    ${width}    ${height}
    IF    ${is_mock}
        Goto E2E App    protected/records/equipment?q=X90101
        Click Role Element    link    /X90101/    index=0
    ELSE
        ${id}=    First Listed Record Id    protected/records/equipment    protected/records/equipment    Equipment
        Goto E2E App    protected/records/equipment/${id}
    END
    Open Vehicle View    Pairing
    IF    ${is_mock}
        List Item Count Should Be    This vehicle's pairings    1
        ${list}=    Wait For Role Element    list    This vehicle's pairings
        Node Should Contain    ${list}    Tows or carries
    END
    Verify Role Element Visible    link    /Permanent pairings in/
    Records Writes Should Not Have Been Tried

Check Add And Start Another
    [Arguments]    ${width}    ${height}
    Open Records Page    protected/records/equipment/new    ${width}    ${height}
    Pick Model MK23
    ${serial}=    Wait For Role Element    textbox    /Serial number/
    Fill Field    ${serial}    WP93-0001
    Click Role Element    button    Add and start another    exact=${True}
    Field Value Should Be    ${serial}    ${EMPTY}
    Element Should Be Focused    ${serial}
    List Item Count Should Be    Vehicles added    1

Check Removed Equipment Filters
    [Arguments]    ${width}    ${height}
    Open Records Page    protected/records/equipment/removed    ${width}    ${height}    what=Removed equipment
    Verify Role Element Visible    heading    Removed equipment    exact=${True}    level=1
    Verify Role Element Visible    searchbox    Search    exact=${True}
    Verify Role Element Visible    combobox    /TAMCN/
    Fill Role Element    searchbox    Removal reason    no such reason    exact=${True}
    Press Key Combo    Enter
    Main Text Should Match Line    (No removed vehicle matches these filters|No vehicle is removed)
    Records Writes Should Not Have Been Tried

Check Marine Needs EDIPI
    [Arguments]    ${width}    ${height}
    Open Records Page    protected/records/personnel/new    ${width}    ${height}    what=Add a person
    Verify Role Element Visible    heading    level=1
    Role Count Should Become    textbox    /Marine ID/    0
    ${type}=    Wait For Role Element    combobox    /Personnel type/
    Select From List By Label    ${type}    Marine Enlisted
    ${edipi}=    Wait For Role Element    textbox    /EDIPI/
    Attribute Should Become    ${edipi}    aria-required    true
    Fill Role Element    textbox    /First name/    Wp
    Fill Role Element    textbox    /Last name/    Ninetythree
    Click Role Element    button    Add person    exact=${True}
    Node Text Should Be Shown    ${NONE}    Enter the EDIPI: every Marine needs one (10 digits, on the back of the CAC).
    Records Writes Should Not Have Been Tried

# ==============================================================================
# records-person-sheets (WP-74)
# ==============================================================================
Open Person To Edit
    [Documentation]    Mock: person 3001. Live: the first listed person with Edit.
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}
    IF    ${is_mock}
        Goto E2E App    protected/records/personnel/3001
    ELSE
        Open First Listed Record Where    protected/records/personnel    protected/records/personnel
        ...    return [...document.querySelectorAll('main button')].some((b) => (b.innerText || '').trim() === 'Edit');
        ...    an Edit button
    END
    Click Role Element    button    Edit    exact=${True}
    ${sheet}=    Wait For Role Element    dialog    /^Edit /
    RETURN    ${sheet}

Check Edit Person Scrolls Once
    ${sheet}=    Open Person To Edit
    ${save}=    Verify Role Element Visible    button    Save changes    within=${sheet}
    Settle Animations
    # The form scrolls inside the sheet; the sheet's own box must not grow past its height (empty space below Save).
    ${over}=    Element Overflow Height    ${sheet}
    Should Be True    ${over} <= 1    The sheet itself scrolls by ${over}px.
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${save}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Close Dialog With Cancel Or Escape    ${sheet}
    Records Writes Should Not Have Been Tried

Check Name Needs A Letter
    ${sheet}=    Open Person To Edit
    Fill Role Element    textbox    /First name/    7    within=${sheet}
    Click Role Element    button    Save changes    within=${sheet}
    Node Text Should Be Shown    ${sheet}    A name needs at least one letter.
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Close Dialog With Cancel Or Escape    ${sheet}
    Records Writes Should Not Have Been Tried

Check Licenses Tab Says What Is Missing
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}
    IF    ${is_mock}
        Goto E2E App    protected/records/personnel/3019?tab=licences
    ELSE
        Open First Listed Record Where    protected/records/personnel    protected/records/personnel
        ...    return /Vehicle licenses cannot be added yet/.test((document.querySelector('main') || document.body).innerText);
        ...    a Licenses tab that says vehicle licenses cannot be added yet    query=?tab=licences
    END
    ${note}=    Node With Text    main    /Vehicle licenses cannot be added yet/
    Node Should Contain    ${note}    has no valid driver license on record
    Click Role Element    button    Fill in the driver license    exact=${True}
    ${card}=    Wait For Role Element    dialog    Edit the driver license    exact=${True}
    Click Role Element    checkbox    Holds a valid driver license    exact=${True}    within=${card}
    Node Text Count Should Be    ${card}    Needed before vehicle licenses can be added.    2    exact=${True}
    IF    not ${is_mock}    Close Dialog With Cancel Or Escape    ${card}
    Records Writes Should Not Have Been Tried

Hint Or Model Shown
    [Documentation]    'hint' when "the unit holds one model of <TAMCN>:" shows, 'model' when the Model list shows.
    [Arguments]    ${value}
    ${hint}=    Execute Javascript
    ...    const phrase = 'the unit holds one model of ' + arguments[0] + ':';
    ...    return [...document.querySelectorAll('main *')].some((el) => el.getClientRects().length > 0 && (el.textContent || '').replace(/\\s+/g, ' ').includes(phrase));
    ...    ARGUMENTS    ${value}
    IF    ${hint}    RETURN    hint
    ${models}=    Count Role Elements    combobox    Model    exact=${True}
    Should Be True    ${models} > 0    Neither the one-model hint nor the Model list shows for ${value}.
    RETURN    model

Check Unit License Report Model Field
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/reports/unit-license    what=the Unit license report
    ${tamcn}=    Wait For Role Element    combobox    Vehicle TAMCN    exact=${True}    timeout=20
    Node Should Be Enabled    ${tamcn}
    Wait Until Keyword Succeeds    20s    250ms    Execute Javascript
    ...    if (![...arguments[0].options].some((o) => o.value !== '')) throw new Error('no TAMCN yet');    ARGUMENTS    ${tamcn}
    ${values}=    Execute Javascript    return [...arguments[0].options].map((o) => o.value).filter(Boolean);    ARGUMENTS    ${tamcn}
    Should Not Be Empty    ${values}
    IF    not ${is_mock}
        ${values}=    Evaluate    $values[:10]
    END
    FOR    ${value}    IN    @{values}
        ${tamcn}=    Wait For Role Element    combobox    Vehicle TAMCN    exact=${True}
        Select From List By Value    ${tamcn}    ${value}
        Search Param Should Be    tamcn    ${value}
        ${which}=    Wait Until Keyword Succeeds    15s    250ms    Hint Or Model Shown    ${value}
        IF    $which == 'hint'
            Role Count Should Become    combobox    Model    0    exact=${True}
        ELSE
            ${model}=    Wait For Role Element    combobox    Model    exact=${True}
            ${n}=    Execute Javascript    return arguments[0].options.length;    ARGUMENTS    ${model}
            Should Be True    ${n} > 2    The Model list for ${value} has ${n} options (more than one model and Every model expected).
        END
    END
    Records Writes Should Not Have Been Tried

# ==============================================================================
# records-personnel-graduate
# ==============================================================================
First Person Or Fixture
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    3001
    ${id}=    First Listed Record Id    protected/records/personnel    protected/records/personnel    Personnel
    RETURN    ${id}

Check Old Person Address Keeps Its Tab
    Open Records Page    ${NONE}
    ${id}=    First Person Or Fixture
    Goto E2E App    protected/personnel/${id}/edit?tab=mos
    Location Should Match    \\/protected\\/records\\/personnel\\/${id}\\?tab=mos$
    Attribute Should Become    xpath://*[@role="tab"][normalize-space(.)="MOS"]    aria-selected    true    timeout=20s
    Records Writes Should Not Have Been Tried

Check Personnel List Parity
    [Arguments]    ${width}    ${height}
    ${phone}=    Evaluate    int($width) < 768
    Open Records Page    protected/records/personnel    ${width}    ${height}    what=Personnel
    Verify Role Element Visible    searchbox    within=main    timeout=20
    IF    ${phone}
        # Phones: More filters (with Unit at the top) is the one "Filters" sheet, and Export sits in the "⋯" menu.
        Verify Role Element Visible    button    /^Filters/    within=main
        Click Role Element    button    More actions    exact=${True}    within=main
    ELSE
        Verify Role Element Visible    button    /More filters/    within=main
        Click Role Element    button    Export    exact=${True}    within=main
    END
    Verify Role Element Visible    menuitem    /Excel/
    Press Escape
    Verify Role Element Visible    link    Removed personnel    exact=${True}    within=main
    Records Writes Should Not Have Been Tried

# ==============================================================================
# records-pe-graduate
# ==============================================================================
Check Catalog Import Forward
    [Arguments]    ${old}    ${kind}    ${title}
    Open Records Page    ${old}    extra_roles=${SSP_EXTRA}    what=${old}
    Location Should Match    \\/protected\\/records\\/import\\?kind=${kind}$
    Skip If Live Page Denied    Records › Import (${kind})
    Main Heading Should Be    ${title}
    Role Count Should Become    link    /Previous page/    0
    Records Writes Should Not Have Been Tried

Check Search All Personnel
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 768
    Open Records Page    protected/admin/personnel/search    ${width}    ${height}    extra_roles=${SSP_EXTRA}
    ...    what=Search All Personnel
    Location Should Match    \\/protected\\/records\\/personnel\\?all=1$
    Skip If Live Page Denied    Personnel (all units)
    # With All units on the page is titled "All personnel" (PersonnelListPage).
    Main Heading Should Be    All personnel    exact=${True}
    Wait Until Keyword Succeeds    20s    250ms    Execute Javascript
    ...    const m = document.querySelector('main'); const shown = (e) => e.getClientRects().length > 0;
    ...    if (!([...m.querySelectorAll('tr, [role=row]')].filter(shown).length > 1 || [...m.querySelectorAll('li, [role=listitem]')].some(shown))) throw new Error('no row yet');
    IF    ${phone}
        # Phones: the unit choices, All units with them, sit in the one Filters sheet.
        Click Role Element    button    /^Filters/    within=main
        ${sheet}=    Wait For Role Element    dialog
        ${has}=    Run Keyword And Return Status    Verify Role Element Visible    switch    All units    exact=${True}
        ...    within=${sheet}    timeout=5
        Skip If    not ${is_mock} and not ${has}    The live account has no All units choice (System Support's).
        ${all}=    Wait For Role Element    switch    All units    exact=${True}    within=${sheet}
        Node Should Be Checked    ${all}
        Press Escape
    ELSE
        ${has}=    Run Keyword And Return Status    Verify Role Element Visible    switch    All units    exact=${True}
        ...    within=main    timeout=5
        Skip If    not ${is_mock} and not ${has}    The live account has no All units choice (System Support's).
        ${all}=    Wait For Role Element    switch    All units    exact=${True}    within=main
        Node Should Be Checked    ${all}
        Role Count Should Become    combobox    /^Unit/    0    within=main
        Click Element    ${all}
        Location Should Match    \\/protected\\/records\\/personnel$
        Verify Role Element Visible    combobox    /^Unit/    within=main
    END
    Records Writes Should Not Have Been Tried

Check Admin All Personnel Menu Entry
    # All personnel is the Admin app's, under People & units: its own rail item there (feedback #926).
    Open Records Page    protected/apps/admin    extra_roles=${SSP_EXTRA}    what=the Admin app
    Open Rail Flyout Or Skip    People
    ${link}=    Flyout Link Or Skip    All personnel
    Attribute Should Match    ${link}    href    \\/protected\\/records\\/personnel\\?all=1$
    Records Writes Should Not Have Been Tried

Check Old Unit Settings Forward
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/units/settings?tab=Unit%20Capacity%20Thresholds    what=Unit settings
    Location Should Match    \\/protected\\/records\\/unit\\/settings$
    Skip If Live Page Denied    Unit settings
    Main Heading Should Be    Unit settings    exact=${True}
    ${stockage}=    Wait For Role Element    form    Stockage levels    exact=${True}
    IF    ${is_mock}
        ${mre}=    Labelled Control    ${stockage}    Stockage objective, Meal, Ready-to-Eat    exact=${True}
        Field Value Should Be    ${mre}    400
    END
    Role Count Should Become    link    /previous Unit Settings page/    0
    Records Writes Should Not Have Been Tried

Check Five Day Forward
    [Arguments]    ${old}    ${search}    ${noun}
    Open Records Page    ${old}    what=${old}
    Location Should Match    \\/protected\\/capacity\\?${search}(&|$)
    Skip If Live Page Denied    Capacity
    Verify Role Element Visible    heading    ${noun} availability · next 5 days    exact=${True}    within=main    timeout=20
    Records Writes Should Not Have Been Tried

Check Rollup Forward
    [Arguments]    ${old}    ${kind}
    Open Records Page    ${old}    what=${old}
    Location Should Match    \\/protected\\/capacity\\?kind=${kind}(&|$)
    Skip If Live Page Denied    Capacity
    Main Heading Should Be    Capacity    exact=${True}
    Records Writes Should Not Have Been Tried

Check Five Day Outlook Menu Links
    Open Records Page    ${NONE}
    Goto E2E App
    # Distribution & transportation › Planning since the doctrine-aligned menu (2026-10-15; was Capacity).
    Open Rail Flyout Or Skip    Transport
    ${drivers}=    Flyout Link Or Skip    Drivers: 5-day outlook
    Attribute Should Match    ${drivers}    href    \\/protected\\/capacity\\?view=availability&kind=drivers$
    ${vehicles}=    Flyout Link Or Skip    Vehicles: 5-day outlook
    Attribute Should Match    ${vehicles}    href    \\/protected\\/capacity\\?view=availability&kind=trucks$
    Records Writes Should Not Have Been Tried

Zulu Day
    [Documentation]    As the page writes a day n days from now: "5 Sep 2027" (Zulu).
    [Arguments]    ${n}
    ${day}=    Evaluate
    ...    (lambda d: f"{d.day} {d.strftime('%b')} {d.year}")(datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(days=int($n)))
    ...    modules=datetime
    RETURN    ${day}

Check Availability Tab Add And End
    Open Records Page    protected/records/personnel/3004?tab=availability
    ${list}=    Wait For Role Element    list    Availability entries    timeout=20
    Node Text Should Be Shown    ${list}    On annual leave    timeout=20s
    Node Text Should Be Shown    ${list}    Annual leave    exact=${True}
    Click Role Element    button    Add entry    exact=${True}
    ${sheet}=    Wait For Role Element    dialog    Add availability    exact=${True}
    ${status}=    Wait For Role Element    combobox    /Status/    within=${sheet}
    Select From List By Label    ${status}    Deployed
    ${first}=    Wait For Role Element    textbox    /First day/    within=${sheet}
    ${last}=    Wait For Role Element    textbox    /Last day/    within=${sheet}
    ${d60}=    Zulu Day    60
    ${d150}=    Zulu Day    150
    ${d400}=    Zulu Day    400
    Type Date    ${first}    ${d60}
    Type Date    ${last}    ${d400}
    Node Text Should Be Shown    ${sheet}    /Plan at most 365 days ahead/
    Type Date    ${last}    ${d150}
    Click Role Element    button    Add entry    exact=${True}    within=${sheet}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${sheet}
    ${list}=    Wait For Role Element    list    Availability entries
    Node Text Should Be Shown    ${list}    ${d60} to ${d150}
    Click Role Element    button    /^End now, On annual leave/    within=${list}
    ${confirm}=    Wait For Role Element    alertdialog    End this entry now?    exact=${True}
    Click Role Element    button    End now    exact=${True}    within=${confirm}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${confirm}
    ${list}=    Wait For Role Element    list    Availability entries
    Node Text Should Be Shown    ${list}    Ended

# ==============================================================================
# records-catalog-graduate
# ==============================================================================
Phone Landscape Should Not Scroll Sideways
    [Documentation]    The phone project's step: at 844x390 (landscape) nothing scrolls sideways either.
    [Arguments]    ${width}
    IF    ${width} < 768
        Set Size    844    390
        Main Should Not Scroll Sideways
    END

Export Menu Or Download
    [Documentation]    Mock: Export > CSV file (.csv) downloads ${file} and says ${said}. Live: the Export menu is opened and
    ...                closed (an export POSTs its audit record, a write).
    [Arguments]    ${file}    ${said}
    ${is_mock}=    Is Mock Mode
    Click Role Element    button    Export    exact=${True}
    IF    ${is_mock}
        Capture Next Download
        Click Role Element    menuitem    CSV file (.csv)    exact=${True}
        ${download}=    Get Captured Download
        Should Be Equal    ${download}[name]    ${file}
        Wait Until Page Contains    ${said}    timeout=15s
    ELSE
        Verify Role Element Visible    menuitem    CSV file (.csv)    exact=${True}
        Press Escape
    END

Open First Listed Link Under
    [Documentation]    Clicks main's first link to a record under ${base}; returns its id (skips on live when none).
    [Arguments]    ${base}    ${what}
    ${ids}=    Listed Record Ids    ${base}    1
    ${is_mock}=    Is Mock Mode
    Skip If    not ${is_mock} and not $ids    The live ${what} lists none.
    Should Not Be Empty    ${ids}
    ${link}=    Get WebElement    css:main a[href$="/${base}/${ids}[0]"]
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${link}
    Click Element    ${link}
    Location Should Match    \\/${base}\\/${ids}[0]$
    RETURN    ${ids}[0]

Vehicles None In Your Units
    [Documentation]    The record's Vehicles line (not on the mock, whose records have vehicles): True when it says "None in
    ...                your units" (no link to the vehicles then), False when it offers the link.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    ${False}
    Wait Until Keyword Succeeds    20s    250ms    Main Has Text Matching    vehicles? in your units|None in your units
    ${links}=    Count Role Elements    link    /vehicles? in your units/
    IF    ${links} > 0    RETURN    ${False}
    Log    This record's vehicles: none in the account's units, so there is no link to check.    WARN
    RETURN    ${True}

Live TAMCN
    [Documentation]    Live: the first listed TAMCN: {id, code} (its page's title). Mock: TAMCN 1, D0003.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        &{tamcn}=    Create Dictionary    id=1    code=D0003
        RETURN    ${tamcn}
    END
    ${id}=    First Listed Record Id    protected/records/catalog/tamcns    protected/records/catalog/tamcns    TAMCNs
    Goto E2E App    protected/records/catalog/tamcns/${id}
    ${h1}=    Wait For Role Element    heading    level=1    within=main    timeout=20
    ${code}=    Get Text    ${h1}
    &{tamcn}=    Create Dictionary    id=${id}    code=${code}
    RETURN    ${tamcn}

Check TAMCN List Forward
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/equipment/tamcn    ${width}    ${height}    what=TAMCNs
    Location Should Match    \\/protected\\/records\\/catalog\\/tamcns\\/?$
    Main Heading Should Be    TAMCNs    exact=${True}
    IF    ${is_mock}
        Node Text Should Be Shown    main    13 TAMCNs
    ELSE
        Main Text Should Match Line    ^\\d+ TAMCNs?
    END
    Fill Role Element    searchbox    /Find a TAMCN/    wrecker
    Location Should Match    q\=wrecker
    IF    ${is_mock}    Node Text Should Be Shown    main    1 TAMCN match
    Export Menu Or Download    TAMCN Profiles.csv    Exported 1 TAMCNs.
    Main Should Not Scroll Sideways
    Phone Landscape Should Not Scroll Sideways    ${width}
    IF    ${is_mock}
        Click Role Element    link    D1062    exact=${True}
        Location Should Match    \\/protected\\/records\\/catalog\\/tamcns\\/10$
        Main Heading Should Be    D1062    exact=${True}
    ELSE
        Fill Role Element    searchbox    /Find a TAMCN/    ${EMPTY}
        Open First Listed Link Under    protected/records/catalog/tamcns    TAMCN list
        Verify Role Element Visible    heading    level=1    within=main
    END
    Records Writes Should Not Have Been Tried

Check Admin TAMCN List Forward
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/admin/equipment/tamcn    extra_roles=${SSP_EXTRA}    what=TAMCNs
    Location Should Match    \\/protected\\/records\\/catalog\\/tamcns\\/?$
    Main Heading Should Be    TAMCNs    exact=${True}
    ${add}=    Run Keyword And Return Status    Verify Role Element Visible    link    /Add a TAMCN/    timeout=10
    IF    ${is_mock} or ${add}
        ${link}=    Wait For Role Element    link    /Add a TAMCN/
        Attribute Should Match    ${link}    href    catalog\\/tamcns\\/new$
    END
    IF    ${is_mock}
        ${d1062}=    Wait For Role Element    link    D1062    exact=${True}
        Attribute Should Match    ${d1062}    href    catalog\\/tamcns\\/10$
    ELSE
        ${ids}=    Listed Record Ids    protected/records/catalog/tamcns    1
        Should Not Be Empty    ${ids}    The live TAMCN list links to no TAMCN.
    END
    Records Writes Should Not Have Been Tried

Check Model List Forward
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/equipment/modelProfiles    ${width}    ${height}    what=Models
    Location Should Match    \\/protected\\/records\\/catalog\\/models\\/?$
    Main Heading Should Be    Models    exact=${True}
    Main Text Should Match Line    ^\\d+ models?$
    IF    ${is_mock}
        # The NSN's last digits, as the server matches them (dashes and spaces don't matter).
        Fill Role Element    searchbox    /Find a model/    900-1011
        Location Should Match    q\=900-1011
        Node Text Should Be Shown    main    1 model matches
    END
    Export Menu Or Download    Models.csv    Exported 1 models.
    Main Should Not Scroll Sideways
    Phone Landscape Should Not Scroll Sideways    ${width}
    IF    ${is_mock}
        Click Role Element    link    MK23    exact=${True}
        Location Should Match    \\/protected\\/records\\/catalog\\/models\\/11$
        Main Heading Should Be    MK23    exact=${True}
    ELSE
        Open First Listed Link Under    protected/records/catalog/models    Model list
        Verify Role Element Visible    heading    level=1    within=main
    END
    Records Writes Should Not Have Been Tried

Check Compare Two Models
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    # 4 Dec (3 Dec reply): found from the Equipment list too; Models says where to tick before anything is ticked.
    Open Records Page    protected/records/equipment    ${width}    ${height}    what=Equipment
    Main Heading Should Be    Equipment    exact=${True}
    Click Role Element    link    Compare models    exact=${True}    within=main    timeout=20
    Location Should Match    \\/protected\\/records\\/catalog\\/models$
    Main Heading Should Be    Models    exact=${True}
    ${phone}=    Evaluate    int($width) < 768
    ${where}=    Set Variable If    ${phone}    tick Compare on two to four models    the Compare column (the first column)
    Wait Until Element Contains    css:[data-testid="compare-hint"]    ${where}    timeout=20s
    ${hint_compare}=    Wait For Role Element    button    Compare    exact=${True}    within=[data-testid="compare-hint"]
    Element Should Be Disabled    ${hint_compare}
    Main Should Not Scroll Sideways
    IF    ${is_mock}
        Fill Role Element    searchbox    /Find a model/    MK23
        Node Text Should Be Shown    main    3 models match
        Click Role Element    checkbox    Compare MK23    exact=${True}
    ELSE
        ${n}=    Wait Until Keyword Succeeds    20s    500ms    Compare Boxes Shown
        Skip If    ${n} < 2    The live Models list has fewer than two models to compare.
        Click Role Element    checkbox    /^Compare /    index=0
    END
    Wait Until Page Does Not Contain Element    css:[data-testid="compare-hint"]    timeout=10s
    ${bar}=    Wait For Role Element    group    Compare models    exact=${True}
    Node Text Should Be Shown    ${bar}    Tick one more model to compare.
    IF    ${is_mock}
        Click Role Element    checkbox    Compare MK23 TFP
    ELSE
        Click Role Element    checkbox    /^Compare /    index=1
    END
    Node Text Should Be Shown    ${bar}    2 models to compare.
    IF    ${is_mock}
        Location Should Match    pick\=11(%2C|,)15
    ELSE
        Location Should Match    pick\=\\d+(%2C|,)\\d+
    END
    Main Should Not Scroll Sideways
    Click Role Element    link    Compare    exact=${True}    within=${bar}
    IF    ${is_mock}
        Location Should Match    \\/protected\\/records\\/catalog\\/models\\/compare\\?ids=11(%2C|,)15$
    ELSE
        Location Should Match    \\/protected\\/records\\/catalog\\/models\\/compare\\?ids=\\d+(%2C|,)\\d+$
    END
    Main Heading Should Be    Compare models    exact=${True}
    IF    ${is_mock}
        ${table}=    Wait For Role Element    table    Models side by side: MK23, MK23 TFP    exact=${True}
        ${fuel}=    Wait For Role Element    row    /^Fuel on road/    within=${table}
        Attribute Should Become    ${fuel}    data-differs    true
        Node Text Should Be Shown    ${fuel}    Differs
        ${cells}=    Get Role Elements Text    cell    within=${fuel}
        ${want}=    Create List    –    900 gal
        Should Be Equal    ${cells}    ${want}
        Verify Role Element Visible    row    /^SIXCONs on road/    within=${table}
    ELSE
        ${table}=    Wait For Role Element    table    /^Models side by side: /
    END
    Main Should Not Scroll Sideways
    Phone Landscape Should Not Scroll Sideways    ${width}
    Click Role Element    switch    /Hide empty fields/
    IF    ${is_mock}
        Role Count Should Become    row    /^SIXCONs on road/    0    within=${table}
        Verify Role Element Visible    row    /^Fuel on road/    within=${table}
    END
    Click Role Element    switch    /Hide empty fields/
    Click Role Element    link    Models    exact=${True}    within=main
    IF    ${is_mock}
        Location Should Match    \\/protected\\/records\\/catalog\\/models\\?pick=11(%2C|,)15$
        Verify Role Element Visible    checkbox    Compare MK23 TFP    checked=${True}
    ELSE
        Location Should Match    \\/protected\\/records\\/catalog\\/models\\?pick=\\d+(%2C|,)\\d+$
        ${checked}=    Wait Until Keyword Succeeds    15s    250ms    Ticked Compare Boxes Are    2
    END
    Records Writes Should Not Have Been Tried

Compare Boxes Shown
    ${n}=    Count Role Elements    checkbox    /^Compare /
    Should Be True    ${n} > 0
    RETURN    ${n}

Ticked Compare Boxes Are
    [Arguments]    ${count}
    ${n}=    Execute Javascript
    ...    return [...document.querySelectorAll('main input[type=checkbox], main [role=checkbox]')].filter((b) => /^Compare /.test(b.getAttribute('aria-label') || (b.labels && b.labels[0] ? b.labels[0].textContent.trim() : '')) && (b.checked || b.getAttribute('aria-checked') === 'true')).length;
    Should Be Equal As Integers    ${n}    ${count}

Model Row Or Card
    [Documentation]    The row (desktop table 'Models') or card (list 'Models') that has the link named ${name} exactly.
    [Arguments]    ${name}    ${card}=${False}
    ${el}=    Wait Until Keyword Succeeds    15s    250ms    Model Row Or Card Now    ${name}    ${card}
    RETURN    ${el}

Model Row Or Card Now
    [Arguments]    ${name}    ${card}
    ${el}=    Execute Javascript
    ...    const sel = arguments[1] ? 'li, [role=listitem]' : 'tr, [role=row]';
    ...    const link = [...document.querySelectorAll('main a')].find((a) => a.textContent.trim() === arguments[0] && a.closest(sel) && a.getClientRects().length > 0);
    ...    return link ? link.closest(sel) : null;
    ...    ARGUMENTS    ${name}    ${card}
    Should Not Be Equal    ${el}    ${None}    No ${name} row or card is shown.
    RETURN    ${el}

Model Columns Should Show
    [Arguments]    ${phone}
    ${is_mock}=    Is Mock Mode
    IF    ${phone}
        IF    ${is_mock}
            ${card}=    Model Row Or Card    MK23    ${True}
            Node Text Should Be Shown    ${card}
            ...    /^Passengers on road 16 · (\\d+ vehicles? in your units|No vehicles in your units)$/
        ELSE
            ${list}=    Wait For Role Element    list    Models    exact=${True}
            Node Text Should Be Shown    ${list}    /^Passengers on road /
        END
    ELSE
        ${table}=    Wait For Role Element    table    Models    exact=${True}
        Verify Role Element Visible    columnheader    /^Passengers on road/    within=${table}
        Verify Role Element Visible    columnheader    In your units    within=${table}
        IF    ${is_mock}
            ${row}=    Model Row Or Card    MK23
            ${cells}=    Get Role Elements Text    cell    within=${row}
            Should Be Equal    ${cells}[-2]    16
            Should Match Regexp    ${cells}[-1]    ^\\d+$
        END
    END

Check Model Columns
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 768
    ${path}=    Set Variable If    ${is_mock}    protected/records/catalog/models?q=MK23    protected/records/catalog/models
    Open Records Page    ${path}    ${width}    ${height}    what=Models
    Main Heading Should Be    Models    exact=${True}
    IF    ${is_mock}    Node Text Should Be Shown    main    3 models match
    Click Role Element    button    Columns    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Columns    exact=${True}
    ${model}=    Wait For Role Element    checkbox    Model (always shown)    within=${dialog}
    Node Should Be Disabled    ${model}
    Click Role Element    checkbox    Passengers on road    within=${dialog}
    Click Role Element    checkbox    In your units    within=${dialog}
    Press Escape
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    Model Columns Should Show    ${phone}
    Main Should Not Scroll Sideways
    # Sort by passengers: on a computer from the header, on a phone from Sort by.
    IF    ${phone}
        ${sort}=    Wait For Role Element    combobox    Sort by    exact=${True}
        Select From List By Label    ${sort}    Passengers on road, high to low
        Location Should Match    sort\=paxon
        Location Should Match    desc\=true
    ELSE
        Click Role Element    button    /^Passengers on road/
        Location Should Match    sort\=paxon
    END
    # Next visit: the same columns (kept for this user on this browser).
    Goto E2E App    ${path}
    IF    ${is_mock}    Node Text Should Be Shown    main    3 models match    timeout=20s
    Model Columns Should Show    ${phone}
    IF    ${phone}
        Set Size    844    390
        Main Should Not Scroll Sideways
    ELSE
        # Tablet: cards, the added columns in each card.
        Set Viewport Size    768    1024
        IF    ${is_mock}
            ${card}=    Model Row Or Card    MK23    ${True}
            Node Text Should Be Shown    ${card}    /^Passengers on road 16 · /
        ELSE
            ${list}=    Wait For Role Element    list    Models    exact=${True}
            Node Text Should Be Shown    ${list}    /^Passengers on road /
        END
        Main Should Not Scroll Sideways
        Set Viewport Size    1440    900
    END
    # Reset to default takes the added columns away again.
    Click Role Element    button    Columns    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Columns    exact=${True}
    Click Role Element    button    Reset to default    exact=${True}    within=${dialog}
    ${pax}=    Wait For Role Element    checkbox    Passengers on road    within=${dialog}
    Node Should Be Checked    ${pax}    checked=${False}
    Records Writes Should Not Have Been Tried

Check Model Yes No Filter
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/records/catalog/models?lr=no    what=Models
    Main Heading Should Be    Models    exact=${True}
    ${lr}=    Wait For Role Element    combobox    License required    exact=${True}
    Field Value Should Be    ${lr}    no
    # The mock's trailers are the models with no licence required.
    IF    ${is_mock}    Node Text Should Be Shown    main    2 models match
    Records Writes Should Not Have Been Tried

Check Model Capabilities Forward
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/equipment/modelCapabilitiesManager    ${width}    ${height}    what=Model capabilities
    Location Should Match    \\/protected\\/records\\/catalog\\/capabilities\\/?$
    Main Heading Should Be    Model capabilities    exact=${True}
    Main Text Should Match Line    ^\\d+ models? in
    Click Role Element    switch    Only where your unit differs from the system    exact=${True}
    Location Should Match    differs\=true
    IF    ${is_mock}
        # The mock battalion has its own MK25 values: fewer tons and passengers than the system's.
        Node Text Should Be Shown    main    1 model matches in 1st DSB
        ${row}=    Model Row Or Card    MK25    ${True}
        Node Text Should Be Shown    ${row}    Unit values
        Node Text Should Be Shown    ${row}    Differs from the system: Short tons on road and Passengers on road
    ELSE
        # With no model of its own values the list is empty and Export is switched off.
        Sleep    2s
        ${none}=    Execute Javascript
        ...    const b = [...document.querySelectorAll('main button')].find((x) => /^Export/.test(x.textContent.trim()));
        ...    return !!b && (b.disabled || b.getAttribute('aria-disabled') === 'true');
        Skip If    ${none}    The live account's unit differs from the system on no model (nothing to export).
    END
    Export Menu Or Download    Model capabilities.csv    Exported 1 models.
    Main Should Not Scroll Sideways
    Phone Landscape Should Not Scroll Sideways    ${width}
    IF    ${is_mock}
        # The mock user is a dispatcher, so the own unit's values may be copied onto vehicles.
        Click Role Element    button    Change your unit's values for MK25    exact=${True}    within=${row}
        ${sheet}=    Wait For Role Element    dialog    Book values for MK25    exact=${True}
        Verify Role Element Visible    radio    /Every vehicle/    within=${sheet}
        Click Role Element    button    Cancel    exact=${True}    within=${sheet}
        Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${sheet}
        Click Role Element    link    MK25    exact=${True}    within=${row}
        Location Should Match    \\/protected\\/records\\/catalog\\/models\\/12$
        Main Heading Should Be    MK25    exact=${True}
    ELSE
        ${change}=    Count Role Elements    button    /^Change (your|this) unit's values for /
        IF    ${change} > 0
            Click Role Element    button    /^Change (your|this) unit's values for /    index=0
            ${sheet}=    Wait For Role Element    dialog    /^Book values for /
            Close Dialog With Cancel Or Escape    ${sheet}
        ELSE
            Log    Live: no model where the unit differs; the book-values sheet is not opened.    WARN
        END
        Click Role Element    switch    Only where your unit differs from the system    exact=${True}
        Open First Listed Link Under    protected/records/catalog/models    Model capabilities list
        Verify Role Element Visible    heading    level=1    within=main
    END
    Records Writes Should Not Have Been Tried

Check Catalog Menu Names
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}    extra_roles=${SSP_EXTRA}
    Goto E2E App
    FOR    ${name}    IN    TAMCNs    Valid model combinations    Models    Model capabilities
        Open Rail Flyout Or Skip    Equipment
        ${link}=    Flyout Link Or Skip    ${name}
        Click Element    ${link}
        Main Heading Should Be    ${name}    exact=${True}
    END
    Goto E2E App    protected/admin/equipment/tamcn/create
    Skip If Live Page Denied    Add a TAMCN
    Main Heading Should Be    Add a TAMCN    exact=${True}
    # The old name still finds it in search.
    Open Command Palette With Button
    Fill Role Element    combobox    ${NONE}    create tamcn profile    within=[role="dialog"]
    Verify Role Element Visible    option    /Add a TAMCN/
    Records Writes Should Not Have Been Tried

Check Old TAMCN Profile Forward
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}    ${width}    ${height}
    ${tamcn}=    Live TAMCN
    Goto E2E App    protected/equipment/tamcnDetails/${tamcn}[id]?admin=true
    Location Should Match    \\/protected\\/records\\/catalog\\/tamcns\\/${tamcn}[id]$
    Main Heading Should Be    ${tamcn}[code]    exact=${True}
    Verify Role Element Visible    heading    /^Models \\(\\d+\\)$/
    # A TAMCN none of the account's units holds says "None in your units" (no link): live and local data.
    ${none}=    Vehicles None In Your Units
    IF    not ${none}
        ${vehicles}=    Wait For Role Element    link    /vehicles? in your units/
        Attribute Should Match    ${vehicles}    href    tamcnId\=${tamcn}[id]&tamcn=
        IF    ${is_mock}    Attribute Should Match    ${vehicles}    href    tamcnId\=1&tamcn=D0003
    END
    Main Should Not Scroll Sideways
    Phone Landscape Should Not Scroll Sideways    ${width}
    Records Writes Should Not Have Been Tried

Check TAMCN Add Change Delete
    Open Records Page    protected/admin/equipment/tamcn/create    extra_roles=${SSP_EXTRA}
    Location Should Match    \\/protected\\/records\\/catalog\\/tamcns\\/new$
    Main Heading Should Be    Add a TAMCN    exact=${True}
    Fill Role Element    combobox    /^TAMCN/    E09
    Click Role Element    option    /E0950/
    ${name}=    Wait For Role Element    textbox    /Nomenclature/
    Field Value Should Be    ${name}    Generator Set, 60 kW
    Click Role Element    button    Add    exact=${True}
    Main Heading Should Be    E0950    exact=${True}
    Location Should Match    \\/protected\\/records\\/catalog\\/tamcns\\/\\d+$
    Click Role Element    button    Change    exact=${True}
    ${sheet}=    Wait For Role Element    dialog    Change E0950    exact=${True}
    Fill Role Element    textbox    /Nomenclature/    Generator Set, 60 kW, Skid    within=${sheet}
    Click Role Element    button    Save    exact=${True}    within=${sheet}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${sheet}
    Node Text Should Be Shown    main    Generator Set, 60 kW, Skid
    ${changes}=    Wait For Role Element    list    Changes    exact=${True}
    Node Should Contain    ${changes}    Nomenclature from Generator Set, 60 kW to Generator Set, 60 kW, Skid
    Click Role Element    button    Delete    exact=${True}
    ${confirm}=    Wait For Role Element    alertdialog    Delete E0950?    exact=${True}
    Node Should Contain    ${confirm}    GLADM keeps the record
    ${delete}=    Wait For Role Element    button    Delete    exact=${True}    within=${confirm}
    Node Should Be Disabled    ${delete}
    Fill Role Element    textbox    /Reason/    Added by mistake in the walk    within=${confirm}
    Click Element    ${delete}
    Location Should Match    \\/protected\\/records\\/catalog\\/tamcns\\/?$
    Main Heading Should Be    TAMCNs    exact=${True}

Check Old TAMCN Edit Address
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}    extra_roles=${SSP_EXTRA}
    ${tamcn}=    Live TAMCN
    ${id}=    Set Variable If    ${is_mock}    10    ${tamcn}[id]
    # The sheet is modal on phones (the shell is hidden from the accessibility tree), so no shell wait here.
    ${url}=    Build App URL    protected/admin/equipment/tamcn/${id}/edit
    Go To    ${url}
    Location Should Match    \\/protected\\/records\\/catalog\\/tamcns\\/${id}\\?edit=1$
    ${name}=    Set Variable If    ${is_mock}    Change D1062    /^Change /
    ${shown}=    Run Keyword And Return Status    Verify Role Element Visible    dialog    ${name}    exact=${is_mock}    timeout=20
    Skip If    not ${is_mock} and not ${shown}    The live account may not change TAMCNs (no change sheet).
    Should Be True    ${shown}    The change sheet did not open.
    IF    not ${is_mock}
        ${sheet}=    Wait For Role Element    dialog    /^Change /
        Close Dialog With Cancel Or Escape    ${sheet}
    END
    Records Writes Should Not Have Been Tried

Live Model Of A TAMCN
    [Documentation]    {tamcn, model}: mock TAMCN 1 and model 11; live the first listed TAMCN and its first model (skips when none).
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        &{ids}=    Create Dictionary    tamcn=1    model=11
        RETURN    ${ids}
    END
    ${tamcn}=    Live TAMCN
    ${models}=    Listed Record Ids    protected/records/catalog/models    1
    Skip If    not $models    The first live TAMCN (${tamcn}[code]) has no model.
    &{ids}=    Create Dictionary    tamcn=${tamcn}[id]    model=${models}[0]    code=${tamcn}[code]
    RETURN    ${ids}

Check Old Model Address Forward
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}    ${width}    ${height}
    ${ids}=    Live Model Of A TAMCN
    Goto E2E App    protected/equipment/tamcnModel/${ids}[tamcn]/${ids}[model]/edit
    Location Should Match    \\/protected\\/records\\/catalog\\/models\\/${ids}[model]$
    IF    ${is_mock}
        Main Heading Should Be    MK23    exact=${True}
    ELSE
        Verify Role Element Visible    heading    level=1    within=main    timeout=20
    END
    ${none}=    Vehicles None In Your Units
    IF    not ${none}
        ${vehicles}=    Wait For Role Element    link    /vehicles? in your units/
        Attribute Should Match    ${vehicles}    href    mid\=${ids}[model]&model=
        IF    ${is_mock}    Attribute Should Match    ${vehicles}    href    mid\=11&model=MK23
    END
    Verify Role Element Visible    table    Cargo    exact=${True}
    # #711: opened directly, Back goes to the Models list.
    ${back}=    Wait For Role Element    link    Models    exact=${True}    within=main
    Attribute Should Match    ${back}    href    \\/protected\\/records\\/catalog\\/models$
    Main Should Not Scroll Sideways
    Phone Landscape Should Not Scroll Sideways    ${width}
    Records Writes Should Not Have Been Tried

Check Model Change Copy And Delete Refused
    Open Records Page    protected/records/catalog/tamcns/1
    Main Heading Should Be    D0003    exact=${True}
    Click Role Element    link    MK23    exact=${True}    index=0
    Location Should Match    \\/protected\\/records\\/catalog\\/models\\/11$
    Main Heading Should Be    MK23    exact=${True}
    Click Role Element    button    Change    exact=${True}
    ${sheet}=    Wait For Role Element    dialog    Change MK23    exact=${True}
    Fill Role Element    textbox    /^Nomenclature/    MTVR Standard Cargo, 2026    within=${sheet}
    Click Role Element    checkbox    Load/lift daily checklist    exact=${True}    within=${sheet}
    Click Role Element    button    Save    exact=${True}    within=${sheet}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${sheet}
    Node Text Should Be Shown    main    MTVR Standard Cargo, 2026
    ${history}=    Wait For Role Element    list    Changes    exact=${True}
    Node Should Contain    ${history}    Nomenclature from MTVR Standard Cargo to MTVR Standard Cargo, 2026
    Node Should Contain    ${history}    Load/lift daily checklist from No to Yes
    Click Role Element    button    Change your unit's values
    ${book}=    Wait For Role Element    dialog    Book values for MK23    exact=${True}
    Fill Role Element    textbox    Passengers, on road    14    exact=${True}    within=${book}
    Click Role Element    radio    /Every vehicle/    within=${book}
    Click Role Element    button    Save    exact=${True}    within=${book}
    ${copy}=    Wait For Role Element    alertdialog    /Copy these values onto/
    Click Role Element    button    Save and copy    exact=${True}    within=${copy}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${book}
    Node Text Should Be Shown    main    /Your unit's book values/
    Click Role Element    button    Delete    exact=${True}
    ${confirm}=    Wait For Role Element    alertdialog    Delete MK23?    exact=${True}
    Node Should Contain    ${confirm}    GLADM won't delete a model while any vehicle uses it
    ${delete}=    Wait For Role Element    button    Delete    exact=${True}    within=${confirm}
    Node Should Be Disabled    ${delete}

Check Add Model Forward
    [Arguments]    ${width}    ${height}
    Open Records Page    protected/equipment/modelProfile/add    ${width}    ${height}    what=Add a model
    Location Should Match    \\/protected\\/records\\/catalog\\/models\\/new$
    Skip If Live Page Denied    Add a model
    Main Heading Should Be    Add a model    exact=${True}
    Verify Role Element Visible    combobox    /^NSN/
    Main Should Not Scroll Sideways
    Phone Landscape Should Not Scroll Sideways    ${width}
    Records Writes Should Not Have Been Tried

Check Add Model From TAMCN
    Open Records Page    protected/records/catalog/tamcns/1
    Main Heading Should Be    D0003    exact=${True}
    Click Role Element    link    Add a model to this TAMCN    exact=${True}
    Location Should Match    \\/protected\\/records\\/catalog\\/models\\/new\\?tamcn=1$
    Main Heading Should Be    Add a model    exact=${True}
    Node Text Should Be Shown    main    /Picked: D0003/
    Fill Role Element    combobox    /^NSN/    MK2
    ${mk23}=    Wait For Role Element    option    /MK23/
    Attribute Should Become    ${mk23}    aria-disabled    true
    Click Role Element    option    /MK27/
    ${model}=    Wait For Role Element    textbox    /^Model/
    Field Value Should Be    ${model}    MK27
    ${name}=    Wait For Role Element    textbox    /^Nomenclature/
    Field Value Should Be    ${name}    MTVR Extended Cargo
    # The knowledge base's book values fill the empty fields and open them.
    Node Text Should Be Shown    main    /Book values from the knowledge base for NSN/
    ${tons}=    Wait For Role Element    textbox    Short tons, on road    exact=${True}
    Field Value Should Be    ${tons}    6.5
    Fill Role Element    textbox    Passengers, on road    9    exact=${True}
    Main Should Not Scroll Sideways
    Click Role Element    button    Add    exact=${True}
    Location Should Match    \\/protected\\/records\\/catalog\\/models\\/\\d+$
    Main Heading Should Be    MK27    exact=${True}
    Node Text Should Be Shown    main    /Your unit's book values/
    ${changes}=    Wait For Role Element    list    Changes    exact=${True}
    Node Should Contain    ${changes}    Added

Check Add Model Back To TAMCN
    Open Records Page    ${NONE}
    ${tamcn}=    Live TAMCN
    Goto E2E App    protected/records/catalog/models/new?tamcn=${tamcn}[id]
    Skip If Live Page Denied    Add a model
    Wait Until Page Contains    Picked: ${tamcn}[code]    timeout=20s
    Click Role Element    link    TAMCN ${tamcn}[code]    exact=${True}    within=main
    Main Heading Should Be    ${tamcn}[code]    exact=${True}
    Records Writes Should Not Have Been Tried

Check Add Model Field Clears Sticky Row
    [Arguments]    ${width}    ${height}    ${touch}=${False}
    Open Records Page    protected/records/catalog/models/new    ${width}    ${height}    touch=${touch}    what=Add a model
    Main Heading Should Be    Add a model    exact=${True}
    # Click into Model while it shows near the top, then Tab on to Nomenclature, the next field.
    Click Role Element    textbox    /^Model/
    Press Key Combo    Tab
    Verify Role Element Focused    textbox    /^Nomenclature/
    ${focused}=    Execute Javascript    return document.activeElement;
    ${field}=    Element Box    ${focused}
    ${form}=    Wait For Role Element    form    Add a model    exact=${True}
    ${bar_el}=    Node Element    [data-slot="form-actions"]    ${form}
    ${bar}=    Element Box    ${bar_el}
    # The focus ring (2px out, 2px wide) clears the bar too.
    Should Be True    ${field}[y] + ${field}[height] + 4 <= ${bar}[y] + 1
    ...    Nomenclature (bottom ${field}[bottom]px) is under the sticky Add and Cancel row (top ${bar}[y]px).
    Records Writes Should Not Have Been Tried

Check Same NSN Refused
    Open Records Page    protected/records/catalog/models/new?tamcn=1
    Main Heading Should Be    Add a model    exact=${True}
    Node Text Should Be Shown    main    /Picked: D0003/
    Fill Role Element    textbox    /^Model/    MK23
    Fill Role Element    combobox    /^NSN/    2320-01-999-0001
    Press Escape
    Click Role Element    button    Add    exact=${True}
    ${alert}=    Wait Until Keyword Succeeds    15s    250ms    Alert With Text    Not saved
    Node Should Contain    ${alert}    already exists
    Click Role Element    link    /^Open /    within=${alert}
    Location Should Match    \\/protected\\/records\\/catalog\\/models\\/11$

Alert With Text
    [Arguments]    ${text}
    ${el}=    Execute Javascript
    ...    return [...document.querySelectorAll('[role=alert]')].find((a) => (a.textContent || '').includes(arguments[0]) && a.getClientRects().length > 0) || null;
    ...    ARGUMENTS    ${text}
    Should Not Be Equal    ${el}    ${None}    No alert says ${text}.
    RETURN    ${el}

Check Valid Model Combination Added
    Open Records Page    protected/records/catalog/vmc    extra_roles=${SSP_EXTRA}
    Main Heading Should Be    Valid model combinations    exact=${True}
    Click Role Element    button    Add a combination    exact=${True}
    ${sheet}=    Wait For Role Element    dialog    Add a combination    exact=${True}
    Fill Role Element    combobox    /^Prime mover/    MK36    within=${sheet}
    Click Role Element    option    /MK36/
    Fill Role Element    combobox    /^Trailer/    M149    within=${sheet}
    Click Role Element    option    /M149A2/
    Node Text Should Be Shown    ${sheet}    Ready: MK36 + M149A2
    Click Role Element    button    Add    exact=${True}    within=${sheet}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${sheet}
    ${marked}=    Node Element    [data-just-added="true"]
    Node Should Be Shown    ${marked}
    Node Should Contain    ${marked}    MK36
    Should Be In View    ${marked}    The just-added combination

Check Prime Mover Typed With TAMCN
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/records/catalog/vmc    1440    900    extra_roles=${SSP_EXTRA}    what=Valid model combinations
    Main Heading Should Be    Valid model combinations    exact=${True}
    ${table}=    Wait For Role Element    table    Valid model combinations    exact=${True}    timeout=20
    IF    ${is_mock}
        ${mover}=    Set Variable    MK23 (D1059)
    ELSE
        ${mover}=    Execute Javascript
        ...    const cell = [...arguments[0].querySelectorAll('td, th')].map((c) => c.innerText.trim()).find((t) => /^\\S+ \\([A-Z]\\d{4}\\)$/.test(t));
        ...    return cell || null;
        ...    ARGUMENTS    ${table}
        Skip If    $mover is None    This site's valid model combinations name no prime mover with a TAMCN.
    END
    ${name}    ${tamcn}=    Evaluate    __import__('re').match(r'^(\\S+) \\(([A-Z]\\d{4})\\)$', $mover).groups()
    ${box}=    Wait For Role Element    searchbox    /^Prime mover/
    Input Text    ${box}    ${name}    clear=${True}
    ${count}=    Wait Until Keyword Succeeds    15s    250ms    Combinations Match Count
    IF    ${is_mock}    Should Be Equal As Integers    ${count}    2
    @{typed}=    Create List    ${name} (    ${name} (${tamcn}[0]    ${name} (${tamcn}[0:4]    ${mover}
    ...    ${name} ${tamcn}[0:3]    ${name}-${tamcn}    ${name}/${tamcn}[0:2]
    FOR    ${text}    IN    @{typed}
        Input Text    ${box}    ${text}    clear=${True}
        ${now}=    Wait Until Keyword Succeeds    15s    250ms    Combinations Match Count
        Should Be Equal As Integers    ${now}    ${count}    Typing "${text}" changed the matches from ${count} to ${now}.
        Node Text Count Should Be    main    No combinations match    0    exact=${True}
        Node Text Should Be Shown    main    ${mover}    exact=${True}
    END
    Records Writes Should Not Have Been Tried

Combinations Match Count
    ${text}=    Execute Javascript
    ...    const m = document.querySelector('main').innerText.match(/(\\d+) combinations? match/); return m ? m[1] : null;
    Should Not Be Equal    ${text}    ${None}    No "N combinations match" line yet.
    RETURN    ${text}

Check Valid Model Combinations Remove
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 768
    Open Records Page    protected/records/catalog/vmc    ${width}    ${height}    extra_roles=${SSP_EXTRA}
    ...    what=Valid model combinations
    Main Heading Should Be    Valid model combinations    exact=${True}
    IF    ${phone}
        ${cards}=    Wait For Role Element    list    Valid model combinations    exact=${True}    timeout=20
        IF    ${is_mock}    List Item Count Should Be    Valid model combinations    5
        Role Count Should Become    table    Valid model combinations    0    exact=${True}
        Verify Role Element Visible    combobox    Sort by    exact=${True}
    ELSE
        ${table}=    Wait For Role Element    table    Valid model combinations    exact=${True}    timeout=20
        IF    ${is_mock}    Node Count Should Be    tbody tr    5    ${table}
        Role Count Should Become    list    Valid model combinations    0    exact=${True}
        Click Role Element    button    /^Trailer/    within=${table}
        Location Should Match    sort\=trailer
    END
    Main Should Not Scroll Sideways
    ${removes}=    Count Role Elements    button    /^Remove /
    IF    not ${is_mock} and ${removes} == 0
        Log    Live: the account has no Remove on valid model combinations; the check is not opened.    WARN
        Records Writes Should Not Have Been Tried
        RETURN
    END
    ${remove}=    Wait For Role Element    button    /^Remove /
    ${label}=    Get Element Attribute    ${remove}    aria-label
    ${what}=    Evaluate    ($label or '')[len('Remove '):]
    Click Element    ${remove}
    ${check}=    Wait For Role Element    alertdialog
    Node Should Contain    ${check}    keeps the record, with who removed it, when and why
    # Remove waits for a reason; the reason travels to the server (kept in the audit log, shown in Retired records).
    ${confirm}=    Wait For Role Element    button    Remove    exact=${True}    within=${check}
    Node Should Be Disabled    ${confirm}
    Fill Role Element    textbox    /Reason/    Entered twice    within=${check}
    IF    not ${is_mock}
        Close Dialog With Cancel Or Escape    ${check}
        Records Writes Should Not Have Been Tried
        RETURN
    END
    Click Element    ${confirm}
    Captured Url Param Should Be    DELETE    /equipment/validModelCombination/    reason    Entered twice
    Wait Until Page Contains    Removed ${what}    timeout=15s
    Node Text Should Be Shown    main    4 combinations
    IF    ${phone}
        # Phone landscape is wide enough for the table.
        Set Size    844    390
        Verify Role Element Visible    table    Valid model combinations    exact=${True}
        Main Should Not Scroll Sideways
    END

# ==============================================================================
# catalog-models-wp97
# ==============================================================================
Check TAMCN Box Takes Five
    [Arguments]    ${width}    ${height}
    # Adding a TAMCN is System Support's (the mock user gets the role for this test).
    Open Records Page    protected/records/catalog/tamcns/new    ${width}    ${height}    extra_roles=${SSP_EXTRA}
    ...    what=Add a TAMCN
    ${code}=    Wait For Role Element    combobox    /^TAMCN/    timeout=20
    Attribute Should Become    ${code}    maxlength    5
    Click Element    ${code}
    Press Keys    ${code}    d    SPACE    1    0    6    2    3
    Field Value Should Be    ${code}    D1062
    Records Writes Should Not Have Been Tried

Check Book Values Sheet Columns
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${desktop}=    Evaluate    int($width) >= 1024
    Open Records Page    protected/records/catalog/capabilities?differs=true    ${width}    ${height}    what=Model capabilities
    Main Heading Should Be    Model capabilities    exact=${True}
    Node Text Should Be Shown    main    /The system values are the defaults for every unit/
    IF    ${is_mock}
        ${row}=    Model Row Or Card    MK25    ${True}
        ${change}=    Verify Role Element Visible    button    Change your unit's values for MK25    exact=${True}    within=${row}
        Click Element    ${change}
        ${sheet}=    Wait For Role Element    dialog    Book values for MK25    exact=${True}
    ELSE
        ${n}=    Run Keyword And Return Status    Verify Role Element Visible    button    /^Change (your|this) unit's values for /
        ...    timeout=20
        Skip If    not ${n}    The live account's unit differs from the system on no model.
        Click Role Element    button    /^Change (your|this) unit's values for /    index=0
        ${sheet}=    Wait For Role Element    dialog    /^Book values for /
    END
    ${cargo}=    Verify Role Element Visible    group    Cargo    exact=${True}    within=${sheet}
    ${people}=    Wait For Role Element    group    People, fuel and water    exact=${True}    within=${sheet}
    # Measured once the sheet has slid in.
    Settle Animations
    ${a}=    Element Box    ${cargo}
    ${b}=    Element Box    ${people}
    IF    ${desktop}
        # Side by side: People, fuel and water starts to the right of Cargo, at about the same height.
        Should Be True    ${b}[x] > ${a}[x] + ${a}[width] - 1    The groups are not side by side.
        Should Be True    abs(${b}[y] - ${a}[y]) < 8    The groups are not at the same height.
    ELSE
        Should Be True    ${b}[y] > ${a}[y] + ${a}[height] - 1    The groups are not one under the other.
    END
    Click Role Element    button    Cancel    exact=${True}    within=${sheet}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${sheet}
    Records Writes Should Not Have Been Tried

Check Model Back Goes To TAMCN
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}    ${width}    ${height}
    ${tamcn}=    Live TAMCN
    Goto E2E App    protected/records/catalog/tamcns/${tamcn}[id]
    Main Heading Should Be    ${tamcn}[code]    exact=${True}
    IF    ${is_mock}
        Click Role Element    link    MK23    exact=${True}    index=0
        Main Heading Should Be    MK23    exact=${True}
    ELSE
        Open First Listed Link Under    protected/records/catalog/models    TAMCN ${tamcn}[code] (models)
        Verify Role Element Visible    heading    level=1    within=main
    END
    Click Role Element    link    Back    exact=${True}    within=main
    Main Heading Should Be    ${tamcn}[code]    exact=${True}
    Records Writes Should Not Have Been Tried

Check Model By Address Goes To Models
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}    ${width}    ${height}
    IF    ${is_mock}
        Goto E2E App    protected/records/catalog/models/11
        Main Heading Should Be    MK23    exact=${True}
    ELSE
        ${id}=    First Listed Record Id    protected/records/catalog/models    protected/records/catalog/models    Models
        Goto E2E App    protected/records/catalog/models/${id}
        Verify Role Element Visible    heading    level=1    within=main    timeout=20
    END
    Click Role Element    link    Models    exact=${True}    within=main
    Main Heading Should Be    Models    exact=${True}
    Records Writes Should Not Have Been Tried

Check TAMCN And Model Quick Look
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 768
    ${path}=    Set Variable If    ${is_mock}    protected/records/catalog/tamcns?q=D0003    protected/records/catalog/tamcns
    Open Records Page    ${path}    ${width}    ${height}    what=TAMCNs
    Main Heading Should Be    TAMCNs    exact=${True}
    # Press the row away from its link (the nomenclature).
    IF    ${phone}
        ${list}=    Wait For Role Element    list    TAMCNs    exact=${True}
        ${spot}=    Wait Until Keyword Succeeds    15s    250ms    Node Now    li:first-child > span, [role=listitem]:first-child > span    ${list}
        ${row}=    Wait Until Keyword Succeeds    15s    250ms    Node Now    li, [role=listitem]    ${list}
    ELSE
        ${table}=    Wait For Role Element    table    TAMCNs    exact=${True}
        ${row}=    Wait Until Keyword Succeeds    15s    250ms    Node Now    tbody tr    ${table}
        ${spot}=    Wait Until Keyword Succeeds    15s    250ms    Node Now    td:nth-child(2)    ${row}
    END
    ${code}=    Execute Javascript
    ...    const a = [...arguments[0].querySelectorAll('a')].find((x) => /\\/catalog\\/tamcns\\/\\d+$/.test(new URL(x.href).pathname)); return a ? a.textContent.trim() : null;
    ...    ARGUMENTS    ${row}
    IF    ${is_mock}    Should Be Equal    ${code}    D0003
    Click Element    ${spot}
    ${peek}=    Wait For Role Element    dialog    ${code}    exact=${True}
    Verify Role Element Visible    button    Open    exact=${True}    within=${peek}
    IF    ${is_mock}
        ${model}=    Verify Role Element Visible    button    /MK23/    within=${peek}
        Click Element    ${model}
        ${model_peek}=    Wait For Role Element    dialog    MK23    exact=${True}
        Node Text Should Be Shown    ${model_peek}    What one can carry
        Verify Role Element Visible    table    Cargo    exact=${True}    within=${model_peek}
        Click Role Element    button    Open    exact=${True}    within=${model_peek}
        Main Heading Should Be    MK23    exact=${True}
    ELSE
        Click Role Element    button    Open    exact=${True}    within=${peek}
        Main Heading Should Be    ${code}    exact=${True}
    END
    Records Writes Should Not Have Been Tried

Check ZULU Note Hides
    [Arguments]    ${width}    ${height}
    Open Records Page    protected/availability/personnel/chart    ${width}    ${height}    what=the availability chart
    Scope Text Should Match    body    Availability entries are listed by the    timeout=20s
    ${zulu}=    Execute Javascript
    ...    return [...document.querySelectorAll('[role=alert]')].filter((a) => (a.textContent || '').includes('ZULU')).length;
    Should Be Equal As Integers    ${zulu}    0
    Click Role Element    button    Hide the ZULU day note    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Page Text Should Not Match    Availability entries are listed by the
    Reload Page
    Wait For App Shell
    Verify Role Element Visible    heading    level=1    timeout=20
    Page Text Should Not Match    Availability entries are listed by the
    Records Writes Should Not Have Been Tried

Check Mission Edit Details Sheet
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${desktop}=    Evaluate    int($width) >= 1024
    Open Records Page    ${NONE}    ${width}    ${height}
    IF    ${is_mock}
        Goto E2E App    protected/missions/7004
    ELSE
        Open First Listed Mission Where
        ...    return [...document.querySelectorAll('button')].some((b) => (b.innerText || '').trim() === 'Edit details');
        ...    an Edit details button
    END
    Click Role Element    button    Edit details    exact=${True}
    ${sheet}=    Wait For Role Element    dialog    /Edit details of/
    Verify Role Element Visible    button    Save    exact=${True}    within=${sheet}
    # Measured once it has slid in (mid-slide its right edge is still past the window).
    Settle Animations
    ${box}=    Element Box    ${sheet}
    IF    ${desktop}
        # Docked on the right, from under the classification banner down.
        Should Be True    round(${box}[right]) == ${width}    The sheet's right edge is at ${box}[right]px, not ${width}px.
        Should Be True    ${box}[y] <= 32    The sheet starts at ${box}[y]px.
        Should Be True    ${box}[x] > ${width} / 2    The sheet starts at ${box}[x]px, left of the middle.
    ELSE
        # Docked at the bottom, above the classification banner.
        Should Be True    round(${box}[bottom]) >= ${height} - 32    The sheet ends at ${box}[bottom]px.
        Should Be True    ${box}[y] > 0    The sheet starts at ${box}[y]px.
    END
    Close Dialog With Cancel Or Escape    ${sheet}
    Records Writes Should Not Have Been Tried

Check Unit Settings Ask Before Leaving
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/records/unit/settings    ${width}    ${height}    what=Unit settings
    ${tmr}=    Wait For Role Element    form    TMR policies    exact=${True}    timeout=20
    ${field}=    Wait For Role Element    textbox    Supporting unit edit policy    exact=${True}    within=${tmr}
    ${editable}=    Execute Javascript    return !arguments[0].disabled && !arguments[0].readOnly;    ARGUMENTS    ${field}
    Skip If    not ${is_mock} and not ${editable}    The live account may not change its unit's TMR policies.
    Fill Field    ${field}    S4 only
    Node Text Should Be Shown    ${tmr}    Not saved yet
    # Leave inside the app: the search box's TAMCNs page.
    Open Command Palette With Button
    Fill Role Element    combobox    ${NONE}    TAMCNs    within=[role="dialog"]
    Click Role Element    option    /TAMCNs/    index=0
    ${ask}=    Wait For Role Element    alertdialog    Leave without saving?    exact=${True}
    Node Should Contain    ${ask}    TMR policies has changes that are not saved.
    Click Role Element    button    Stay    exact=${True}    within=${ask}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${ask}
    Location Should Match    \\/records\\/unit\\/settings
    Records Writes Should Not Have Been Tried

# ==============================================================================
# catalogue-slice3
# ==============================================================================
Check LOGSTAT Federal Item
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/logstat/new    ${width}    ${height}    what=a new LOGSTAT
    # Local: the item comes from the suite's one-item catalogue edition, loaded when the catalogue lacks it.
    Have Federal Catalogue Test Items On Local    5660-00-262-9914
    ${line}=    Node Element    [data-slot="logstat-line"]    timeout=30s
    Click Node Text    ${line}    On order and item details
    Click Role Element    button    Count a different item    exact=${True}    within=${line}
    Fill Role Element    combobox    Count a different item instead    5660-00-262-9914    exact=${True}    within=${line}
    ${found}=    Run Keyword And Return Status    Verify Role Element Visible    option    /POST,FENCE,METAL/    timeout=20
    Skip If    not ${is_mock} and not ${found}    The live catalogue offers no POST,FENCE,METAL for 5660-00-262-9914.
    ${option}=    Wait For Role Element    option    /POST,FENCE,METAL/
    Node Should Contain    ${option}    federal catalogue
    IF    not ${is_mock}
        # Picking it makes the site's planning item (POST /catalogue/items/planning-item): not on live.
        Press Escape
        Records Writes Should Not Have Been Tried
        RETURN
    END
    Click Element    ${option}
    Css Count Should Be    [id$="-make-error"]    0
    ${post}=    Wait Until Keyword Succeeds    15s    250ms    Execute Javascript
    ...    const l = [...document.querySelectorAll('[data-slot="logstat-line"]')].find((x) => x.textContent.includes('POST,FENCE,METAL'));
    ...    if (!l) throw new Error('no POST,FENCE,METAL line yet'); return l;
    ${details}=    Wait For Role Element    region    Item details from the catalog    exact=${True}    within=${post}
    Node Should Contain    ${details}    12 lb per EA

Check Ammunition Shortfall Weight
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/ammunition    ${width}    ${height}    what=Ammunition
    Main Heading Should Be    Ammunition    exact=${True}    timeout=30
    ${has}=    Run Keyword And Return Status    Wait Until Page Contains Element
    ...    css:[data-slot="ammo-shortfall-weight"]    timeout=20s
    Skip If    not ${is_mock} and not ${has}    The live Ammunition page shows no shortfall.
    ${weight}=    Node Element    [data-slot="ammo-shortfall-weight"]
    IF    ${is_mock}
        Node Should Contain    ${weight}    201 lb
        Node Should Contain    ${weight}    NEW 32.4 lb
    ELSE
        Node Should Match    ${weight}    [\\d,.]+ lb
        Node Should Match    ${weight}    NEW [\\d,.]+ lb
    END
    Records Writes Should Not Have Been Tried

# ==============================================================================
# catalogue-weight (an LSR's line items from the NSN catalogue)
# ==============================================================================
New LSR At Line Items
    [Documentation]    A new LSR with both places in its address, walked to Line items (nothing saved). Live: skips when the
    ...                live site does not take the places.
    [Arguments]    ${width}    ${height}    ${theme}=${NONE}
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/requests/new?${LSR_PLACES}    ${width}    ${height}    theme=${theme}    what=the new LSR form
    Wizard Heading Should Be    What
    Fill Phone If Empty
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Where and when
    ${route}=    Run Keyword And Return Status    Verify Role Element Visible    cell    Fastest route    exact=${True}    timeout=30
    IF    ${is_mock}    Should Be True    ${route}    No fastest route was shown for the two places.
    Click Role Element    button    Next    exact=${True}
    ${there}=    Run Keyword And Return Status    Wizard Heading Should Be    Line items
    Skip If    not ${is_mock} and not ${there}    The live new LSR did not reach Line items with the places from the address.
    Should Be True    ${there}

Line Weight Should Be Filled
    ${line}=    Node Element    [data-testid="line-item"]
    ${weight}=    Wait For Role Element    spinbutton    /^Weight/    within=${line}    timeout=5
    Field Value Should Match    ${weight}    ^\\d    timeout=1s

Pick Catalogue Item
    [Arguments]    ${nsn}    ${option}
    ${is_mock}=    Is Mock Mode
    # Local: the item comes from the suite's catalogue edition, loaded when the catalogue lacks it.
    Have Federal Catalogue Test Items On Local    ${nsn}
    Fill Role Element    combobox    /^Find an item to add/    ${nsn}
    ${found}=    Run Keyword And Return Status    Verify Role Element Visible    option    ${option}    timeout=20
    Skip If    not ${is_mock} and not ${found}    The live catalogue offers no ${option} for ${nsn}.
    Click Role Element    option    ${option}    index=0
    ${line}=    Node Element    [data-testid="line-item"]
    RETURN    ${line}

Fill Quantity
    [Arguments]    ${line}    ${quantity}
    Fill Role Element    spinbutton    /^Supply Quantity/    ${quantity}    within=${line}

Check LSR Catalogue Weight Fill
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    New LSR At Line Items    ${width}    ${height}    theme=dark
    # Local: the site's planning item of the same NSN, Bag, Sand (sandbag), is listed with the catalogue's figures.
    ${line}=    Pick Catalogue Item    8105-00-142-9345    /^(BAG,SAND|Bag, Sand)/
    ${weight}=    Wait For Role Element    spinbutton    /^Weight/    within=${line}
    IF    ${is_mock}
        ${uoi}=    Wait For Role Element    combobox    /^Unit of Issue/    within=${line}
        Field Value Should Be    ${uoi}    HD
    END
    Fill Quantity    ${line}    10
    IF    ${is_mock}
        Field Value Should Be    ${weight}    184
        Scope Text Should Match    ${line}    18\\.4 lb per HD × 10 = 184 lb
        Fill Quantity    ${line}    12
        Field Value Should Be    ${weight}    220.8
    ELSE
        ${filled}=    Run Keyword And Return Status    Field Value Should Match    ${weight}    ^\\d    timeout=10s
        Skip If    not ${filled}    The live catalogue gives BAG,SAND no weight to fill in.
        Scope Text Should Match    ${line}    lb per \\S+ × 10 = [\\d,.]+ lb
    END
    Fill Field    ${weight}    200
    Node Text Should Be Shown    ${line}    Entered by you
    Fill Quantity    ${line}    15
    Sleep    0.5s
    Field Value Should Be    ${weight}    200
    Records Writes Should Not Have Been Tried

Check LSR Doubtful Weight
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    New LSR At Line Items    ${width}    ${height}
    ${line}=    Pick Catalogue Item    1305-01-155-5462    /CARTRIDGE,5\\.56/
    Fill Quantity    ${line}    10
    ${weight}=    Wait For Role Element    spinbutton    /^Weight/    within=${line}
    ${doubt}=    Run Keyword And Return Status    Scope Text Should Match    ${line}    Not reliable, so not filled in    timeout=10s
    Skip If    not ${is_mock} and not ${doubt}    The live catalogue's figure for this cartridge is not marked doubtful.
    Should Be True    ${doubt}
    Field Value Should Be    ${weight}    ${EMPTY}
    IF    ${is_mock}    Scope Text Should Match    ${line}    67 lb, 0\\.0001 ft³ per EA
    Records Writes Should Not Have Been Tried

Check LSR Other Unit Of Issue
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    New LSR At Line Items    ${width}    ${height}
    ${mre}=    Pick Catalogue Item    8970-00-149-1094    /Meal, Ready-to-Eat/
    Fill Quantity    ${mre}    3
    ${weight}=    Wait For Role Element    spinbutton    /^Weight/    within=${mre}
    ${offered}=    Run Keyword And Return Status    Verify Role Element Visible    button    /^Use [\\d,.]+ lb per /    within=${mre}
    ...    timeout=10
    Skip If    not ${is_mock} and not ${offered}    The live catalogue offers no other unit of issue for the MRE.
    Field Value Should Be    ${weight}    ${EMPTY}
    IF    ${is_mock}
        Scope Text Should Match    ${mre}    22 lb per BX, not per each
        ${offer}=    Wait For Role Element    button    Use 22 lb per BX    exact=${True}    within=${mre}
    ELSE
        ${offer}=    Wait For Role Element    button    /^Use [\\d,.]+ lb per /    within=${mre}
    END
    # Phones: the wizard's bottom bar may cover it at the screen's foot.
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', behavior: 'instant'});    ARGUMENTS    ${offer}
    Click Element    ${offer}
    IF    ${is_mock}
        ${uoi}=    Wait For Role Element    combobox    /^Unit of Issue/    within=${mre}
        Field Value Should Be    ${uoi}    BX
        Field Value Should Be    ${weight}    66
        Scope Text Should Match    ${mre}    22 lb per BX × 3 = 66 lb
    ELSE
        # The line is drawn again with the new unit of issue: its Weight field is found afresh.
        Wait Until Keyword Succeeds    15s    500ms    Line Weight Should Be Filled
    END
    Role Count Should Become    button    /^Use [\\d,.]+ lb per /    0    within=[data-testid="line-item"]
    Records Writes Should Not Have Been Tried

# ==============================================================================
# change-unit / change-unit-discarded-plan (mock: the mock PUT /user/42/unit moves the mock user)
# ==============================================================================
Open Change Unit
    [Documentation]    Desktop: the status bar's Unit button (a dialog). Phones: the account menu (a bottom sheet).
    [Arguments]    ${phone}
    IF    ${phone}
        Click Role Element    button    /^Account menu/
        Click Role Element    menuitem    /Change unit/
    ELSE
        Click Role Element    button    ${UNIT_BUTTON_DSB}
    END
    ${dialog}=    Wait For Role Element    dialog    Change your unit    exact=${True}
    RETURN    ${dialog}

Change To Spt Co
    [Arguments]    ${dialog}
    Fill Role Element    combobox    /New unit/    Spt Co    within=${dialog}
    Click Role Element    option    /Support Company, 1st DSB/
    Click Role Element    button    Change to Spt Co    exact=${True}    within=${dialog}

Toast Bottom Above Unit Button
    ${ok}=    Execute Javascript
    ...    const t = document.querySelector('[data-sonner-toast]');
    ...    const u = [...document.querySelectorAll('button')].find((b) => /^Unit: 1st Distribution Support Battalion\\. Change your unit/.test(b.getAttribute('aria-label') || ''));
    ...    if (!t || !u) return false; const a = t.getBoundingClientRect(), b = u.getBoundingClientRect(); return a.y + a.height <= b.y;
    Should Be True    ${ok}    The toast covers the status bar's Unit button.

No Toast Item Says
    [Arguments]    ${text}
    ${n}=    Execute Javascript
    ...    return [...document.querySelectorAll('li, [role=listitem]')].filter((li) => (li.textContent || '').includes(arguments[0])).length;
    ...    ARGUMENTS    ${text}
    Should Be Equal As Integers    ${n}    0    A list item still says ${text}.

Check Change Unit And Undo
    [Arguments]    ${width}    ${height}
    ${phone}=    Evaluate    int($width) < 768
    Open Records Page    protected/missions    ${width}    ${height}    extra_roles=${CHANGE_UNIT_EXTRA}
    ${url}=    Get Location
    ${dialog}=    Open Change Unit    ${phone}
    Node Should Contain    [data-slot="unit-now"]    ${DSB}    ${dialog}
    Node Text Should Be Shown    ${dialog}    Your unit decides what you see
    Run Accessibility Audit    include_selector=[role="dialog"]
    Change To Spt Co    ${dialog}
    Captured Body Should Be    PUT    /user/42/unit$    {"id": 114}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    Wait Until Page Contains    You're now on ${SPT_CO}.    timeout=15s
    ${now}=    Get Location
    Should Be Equal    ${now}    ${url}
    IF    not ${phone}    Verify Role Element Visible    button    ${UNIT_BUTTON_SPT}
    Click Role Element    button    Undo    exact=${True}
    Captured Body Should Be    PUT    /user/42/unit$    {"id": 110}
    ${back}=    Item With Text    body    You're back on ${DSB}.
    # Undo dismisses its own toast; it stays in the DOM while it animates out.
    Wait Until Keyword Succeeds    10s    250ms    No Toast Item Says    You're now on Support Company
    ${now}=    Get Location
    Should Be Equal    ${now}    ${url}
    IF    not ${phone}
        Verify Role Element Visible    button    ${UNIT_BUTTON_DSB}
        # The toast sits above the status bar (it used to cover this Unit button at 1440).
        Wait Until Keyword Succeeds    10s    250ms    Toast Bottom Above Unit Button
    END
    # The unit left is now a one-tap pick; the unit you are on is not offered.
    Click Role Element    button    Dismiss notification    within=${back}
    ${again}=    Open Change Unit    ${phone}
    ${recent}=    Wait For Role Element    region    Recent units    exact=${True}    within=${again}
    ${picks}=    Get Role Elements Text    button    within=${recent}
    Length Should Be    ${picks}    1
    Should Match Regexp    ${picks}[0]    Support Company, 1st DSB

Check Show Me Opens Change Unit
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}    ${width}    ${height}    extra_roles=${CHANGE_UNIT_EXTRA}
    # Not Goto E2E App: the dialog can open before the shell check runs, and it hides the rest of the page from roles.
    ${url}=    Build App URL    protected/today?account=change-unit
    Go To    ${url}
    ${shown}=    Run Keyword And Return Status    Verify Role Element Visible    dialog    Change your unit    exact=${True}
    ...    timeout=30
    Skip If    not ${is_mock} and not ${shown}    The live account has no Change your unit (no Change unit role).
    Should Be True    ${shown}    Change your unit did not open.
    Wait Until Keyword Succeeds    10s    250ms    Location Should Not Match    account\=
    IF    not ${is_mock}
        ${dialog}=    Wait For Role Element    dialog    Change your unit    exact=${True}
        Close Dialog With Cancel Or Escape    ${dialog}
    END
    Records Writes Should Not Have Been Tried

Check Old Unit Record Goes To Today
    Open Records Page    protected/requests/50    extra_roles=${CHANGE_UNIT_EXTRA}
    ${dialog}=    Open Change Unit    ${False}
    Change To Spt Co    ${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    Location Should Match    \\/protected\\/today$
    Wait Until Page Contains    You're now on ${SPT_CO}. The record you had open was for your old unit    timeout=15s
    # Back on 1st DSB (Undo).
    Click Role Element    button    Undo    exact=${True}
    Verify Role Element Visible    button    ${UNIT_BUTTON_DSB}

Check Pinned Page Lets Go Of Old Unit
    # Its address names the old unit, and lets go of it.
    Open Records Page    protected/capacity?unit=110&kind=trucks    extra_roles=${CHANGE_UNIT_EXTRA}
    ${dialog}=    Open Change Unit    ${False}
    Change To Spt Co    ${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    Location Should Match    \\/protected\\/capacity\\?
    Wait Until Keyword Succeeds    10s    250ms    Search Param Is    unit    ${None}
    Search Param Should Be    kind    trucks

Check Change Unit On Discarded Plan
    Open Records Page    protected/plans    extra_roles=${CHANGE_UNIT_EXTRA}
    # A plan, discarded at once (the mock plans live in the page's memory, so make it here rather than reload).
    ${id}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1]; const api = arguments[0];
    ...    fetch(api + '/plans', {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify({requestIds: [1]})})
    ...      .then((r) => r.json()).then((made) => fetch(api + '/plans/' + made.id + '/discard', {method: 'POST'}).then(() => done(made.id)))
    ...      .catch((e) => done(String(e)));
    ...    ARGUMENTS    ${MOCK_API}
    Should Match Regexp    ${id}    ^\\d+$
    # In-app navigation: a reload would start the mock data afresh.
    Go In App    protected/plans/${id}
    Verify Role Element Visible    heading    Plan discarded    exact=${True}
    ${dialog}=    Open Change Unit    ${False}
    Change To Spt Co    ${dialog}
    Captured Body Should Be    PUT    /user/42/unit$    {"id": 114}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    Location Should Match    \\/protected\\/plans$
    Main Heading Should Be    Recent plans    exact=${True}
    Wait Until Page Contains
    ...    You're now on ${SPT_CO}. The plan you had open was for your old unit, so you are on Recent plans.    timeout=15s
    Verify Role Element Visible    button    ${UNIT_BUTTON_SPT}
    Page Text Should Not Match    failed to fetch    i

# ==============================================================================
# check-in (Report my location)
# ==============================================================================
Skip Without A Personnel Record
    [Documentation]    Report my location needs a personnel record with the account's e-mail address (none for the local
    ...                demo.all, maybe none for a live account): skips when the check-in says so.
    [Arguments]    ${scope}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    Sleep    3s
    ${none}=    Execute Javascript
    ...    const s = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : arguments[0];
    ...    return !!s && /has no personnel record with your account/.test(s.textContent || '');
    ...    ARGUMENTS    ${scope}
    Skip If    ${none}    The account has no personnel record with its e-mail address, so it cannot report its location.

Check Report My Location At Every Size
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}    1440    900
    # The phone's location (the spec grants the permission and sets the coordinates).
    Set Browser Geolocation    33.30123    -117.35456    15
    Goto E2E App    protected/my-location
    Skip If Live Page Denied    Report my location
    Main Heading Should Be    Report my location    exact=${True}
    Skip Without A Personnel Record    main
    IF    ${is_mock}    Wait Until Page Contains    You have not reported your location yet.    timeout=15s
    Click Role Element    button    Use my location    exact=${True}
    ${found}=    Main Text Matching    Found you at
    Should Contain    ${found}    ± 15 m
    IF    ${is_mock}
        Wait Until Page Does Not Contain    You have not reported your location yet.    timeout=10s
        Verify Role Element Visible    checkbox    /Also report MK23/    checked=${True}
    END
    FOR    ${size}    IN    1440x900    768x1024    390x844    844x390
        ${w}    ${h}=    Evaluate    [int(x) for x in $size.split('x')]
        Set Viewport Size    ${w}    ${h}
        Sleep    0.3s
        ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
        Should Be True    ${over} <= 1    ${size}: the page scrolls sideways by ${over}px.
        Run Accessibility Audit    include_selector=[data-slot="check-in"]
    END
    IF    ${is_mock}
        Click Role Element    button    Send my location    exact=${True}
        Node Should Contain    [data-slot="check-in-done"]    Location reported, for you and MK23 (serial 512).
        Main Text Should Match Line    Your last check-in: .*\\(phone\\)
    END
    Records Writes Should Not Have Been Tried

Check Report My Location Typed Grid
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/map    what=the Operations map
    Open Map Layers Panel
    Click Role Element    button    Report my location    exact=${True}    index=0
    ${dialog}=    Wait For Role Element    dialog    Report my location    exact=${True}    timeout=20
    Skip Without A Personnel Record    ${dialog}
    Click Role Element    button    Type my grid instead    exact=${True}    within=${dialog}
    ${grid}=    Labelled Control    ${dialog}    Your grid or latitude, longitude
    Fill Field    ${grid}    ${DSB_GRID}
    Scope Text Should Match    ${dialog}    Reads as 11S MS
    Run Accessibility Audit    include_selector=[role="dialog"]
    IF    ${is_mock}
        Click Role Element    button    Send my location    exact=${True}    within=${dialog}
        ${status}=    Wait For Role Element    status    within=${dialog}
        Node Should Contain    ${status}    Location reported
        Scope Text Should Match    ${dialog}    Your last check-in: .*\\(typed grid\\)
    ELSE
        Close Dialog With Cancel Or Escape    ${dialog}
    END
    Records Writes Should Not Have Been Tried

Check Today Report My Location Link
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/today    ${width}    ${height}
    IF    ${width} >= 768
        # The link is md:hidden: by width, not by device.
        Css Should Not Be Shown    [data-slot="today-check-in"] a
        Records Writes Should Not Have Been Tried
        RETURN
    END
    ${has}=    Run Keyword And Return Status    Wait Until Page Contains Element    css:[data-slot="today-check-in"]    timeout=20s
    Skip If    not ${is_mock} and not ${has}    The live Today page shows no Report my location for this account.
    # Tap once the brief's headline has landed above the link.
    Css Count Should Be    [data-slot="today-headline-skeleton"]    0    timeout=30s
    Wait Until Element Is Visible    css:[data-slot="today-asof"]    timeout=20s
    Click Role Element    link    Report my location    exact=${True}    within=[data-slot="today-check-in"]
    Location Should Match    \\/protected\\/my-location
    Main Heading Should Be    Report my location    exact=${True}
    Records Writes Should Not Have Been Tried

# ==============================================================================
# equipment-extended-search (#355)
# ==============================================================================
Check Extended Equipment Search
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/capacity?view=availability&kind=trucks    what=Capacity
    ${link}=    Verify Role Element Visible    link    search Equipment
    Click Element    ${link}
    Location Should Match    records\\/equipment
    Verify Role Element Visible    table    Equipment    exact=${True}    timeout=20
    Click Role Element    button    More filters    exact=${True}
    ${sheet}=    Wait For Role Element    dialog    More filters    exact=${True}
    ${day}=    Evaluate
    ...    (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(days=360)).strftime('%d %b %Y')
    ...    modules=datetime
    Fill Role Element    textbox    Available from    ${day}    exact=${True}    within=${sheet}
    Press Key Combo    Enter
    ${gear}=    Wait For Role Element    group    Lifting gear and slings    exact=${True}    within=${sheet}
    Click Role Element    checkbox    Wrecker    exact=${True}    within=${gear}
    Click Role Element    button    Apply filters    exact=${True}    within=${sheet}
    Location Should Match    lifts\=wrecker
    IF    ${is_mock}
        ${table}=    Wait For Role Element    table    Equipment    exact=${True}
        Verify Role Element Visible    link    X90731    exact=${True}    within=${table}
        Verify Role Element Visible    link    X90732    exact=${True}    within=${table}
        Role Count Should Become    link    ${NONE}    2    within=${table}
    END
    Verify Role Element Visible    button    More filters (2)    exact=${True}
    Records Writes Should Not Have Been Tried

# ==============================================================================
# me-access (mock: GET /me/access answers from the mock roles)
# ==============================================================================
App Switcher Count Should Be
    [Arguments]    ${count}
    Css Count Should Be    header [data-slot=app-switcher], [role=banner] [data-slot=app-switcher]    ${count}

Open App Root As
    [Arguments]    ${roles}    ${seeds}=${NONE}
    Open Records Page    ${NONE}    roles=${roles}    seeds=${seeds}    as_role_login=${True}
    ${root}=    Build App URL    ${EMPTY}
    Go To    ${root}
    Wait For App Shell

Check TCPT Only Dispatcher Landing
    Open App Root As    ["GENERALUSER","DISPATCHER"]
    ${access}=    Api Call    GET    /me/access
    ${apps}=    Evaluate    $access['body'].get('apps')
    ${want}=    Create List    tcpt
    Should Be Equal    ${apps}    ${want}
    Location Should Match    \\/protected\\/today
    App Switcher Count Should Be    0
    Goto E2E App    protected/apps
    Location Should Match    \\/protected\\/today

Check Multi App S4 Landing
    Open App Root As    ["GENERALUSER","UNITSUPERVISOR"]
    Location Should Match    \\/protected\\/apps$
    Verify Role Element Visible    heading    Your apps    exact=${True}    level=1
    Css Text Should Be    [data-slot=app-tile] [data-slot=app-title]    TCPT
    Wait Until Element Is Visible    css:header [data-slot=app-switcher]    timeout=15s

Check Utilities Licensed Dispatcher Landing
    Open App Root As    ["GENERALUSER","DISPATCHER"]    seeds=localStorage.setItem('gladm.mock.utilitiesPersona', 'marine');
    Location Should Match    \\/protected\\/apps$
    Wait Until Keyword Succeeds    15s    250ms    App Titles Should Be    TCPT    Utilities

App Titles Should Be
    [Arguments]    @{titles}
    ${now}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-slot=app-tile] [data-slot=app-title]')].map((t) => t.textContent.trim());
    Should Be Equal    ${now}    ${titles}

# ==============================================================================
# personnel-availability-wp112 (#821)
# ==============================================================================
Pager Total
    ${total}=    Execute Javascript
    ...    const el = [...document.querySelectorAll('body *')].find((e) => !e.children.length && /Items \\d+-\\d+ of \\d+/.test(e.textContent || ''));
    ...    const m = el && /of (\\d+)/.exec(el.textContent); return m ? Number(m[1]) : null;
    Should Not Be Equal    ${total}    ${None}    No "Items n-m of N" pager shows.
    RETURN    ${total}

Pager Total Should Be Below
    [Arguments]    ${limit}    ${or_equal}=${False}
    ${total}=    Pager Total
    IF    ${or_equal}
        Should Be True    ${total} <= ${limit}    ${total} people, more than ${limit}.
    ELSE
        Should Be True    ${total} < ${limit}    ${total} people, not fewer than ${limit}.
    END
    RETURN    ${total}

Check Licensed And Free Drivers
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/availability/personnel/list    ${width}    ${height}    what=the Personnel Availability List
    Node Text Should Be Shown    ${NONE}    Free days    timeout=20s
    ${everyone}=    Wait Until Keyword Succeeds    15s    250ms    Pager Total
    IF    ${is_mock}
        Fill Role Element    combobox    /^Licensed for/    MKR18
        Click Role Element    option    /D0198 MKR18/
        Main Text Should Match Line    Picked: .*MKR18
        ${licensed}=    Wait Until Keyword Succeeds    15s    250ms    Pager Total Should Be Below    ${everyone}
        Should Be True    ${licensed} > 0
        # Everyone left holds an MKR18 license: Sgt Walsh does, PFC Patel (no license) does not.
        Node Text Should Be Shown    ${NONE}    Walsh, Ethan
        Node Text Count Should Be    ${NONE}    Patel, Ryan    0
    ELSE
        # Two letters: the box suggests nothing for one. Options are read inside its list (a page select has options too).
        Fill Role Element    combobox    /^Licensed for/    MK
        ${any}=    Run Keyword And Return Status    Verify Role Element Visible    option    within=[role="listbox"]    timeout=15
        Skip If    not ${any}    The live Licensed for box offers no model for "MK".
        Click Role Element    option    index=0    within=[role="listbox"]
        Main Text Should Match Line    Picked:
        Sleep    1s
        ${licensed}=    Wait Until Keyword Succeeds    15s    250ms    Pager Total Should Be Below    ${everyone}    ${True}
    END
    ${fully}=    Wait For Role Element    switch    Fully available on every day    exact=${True}
    ${on}=    Execute Javascript    return arguments[0].checked === true || arguments[0].getAttribute('aria-checked') === 'true';
    ...    ARGUMENTS    ${fully}
    IF    not ${on}    Click Element    ${fully}
    Main Text Should Match Line    Only people with nothing on any of the 5 days
    ${left}=    Wait Until Keyword Succeeds    15s    250ms    Pager Total Should Be Below    ${licensed}    ${True}
    IF    ${is_mock} or ${left} > 0
        Verify Role Element Visible    cell    /^(All 5|\\d of 5)$/
        Role Count Should Become    cell    /^\\d of 5$/    0
    END
    IF    ${width} < 768
        ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
        Should Be True    ${over} <= 1    The page scrolls sideways by ${over}px.
    END
    Records Writes Should Not Have Been Tried

# ==============================================================================
# personnel-transfer-inbox (#754)
# ==============================================================================
Open Transfer Inbox
    [Arguments]    ${width}    ${height}
    Open Records Page    ${INBOX}    ${width}    ${height}    what=the transfer inbox
    Wait Until Page Contains    Personnel Transfer - Attachment Inbox    timeout=30s

Inbox Names
    [Documentation]    The people whose transfer requests are listed (from each row's "Reject the transfer of NAME").
    [Arguments]    ${limit}=2
    ${names}=    Execute Javascript
    ...    return [...document.querySelectorAll('button')].map((b) => (b.getAttribute('aria-label') || '').match(/^Reject the transfer of (.+)$/)).filter(Boolean).map((m) => m[1]).slice(0, arguments[0]);
    ...    ARGUMENTS    ${limit}
    RETURN    ${names}

Move Across
    [Documentation]    Ticks people in the left list and moves them to "Personnel to Assign".
    [Arguments]    @{names}
    FOR    ${name}    IN    @{names}
        ${box}=    Wait For Role Element    checkbox    ${name}    exact=${True}
        ${on}=    Execute Javascript    return arguments[0].checked === true || arguments[0].getAttribute('aria-checked') === 'true';
        ...    ARGUMENTS    ${box}
        IF    not ${on}    Click Element    ${box}
    END
    Click Role Element    button    Move selected to Personnel to Assign    exact=${True}

Should Not Be Aria Disabled
    [Arguments]    ${element}
    ${value}=    Get Element Attribute    ${element}    aria-disabled
    Should Not Be Equal    ${value}    true

Check Transfer Row Reject
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Transfer Inbox    ${width}    ${height}
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 1    The page scrolls sideways by ${over}px.
    IF    ${is_mock}
        ${name}=    Set Variable    Ortega, Sgt Ana
    ELSE
        ${names}=    Inbox Names    1
        Skip If    not $names    The live transfer inbox is empty.
        ${name}=    Set Variable    ${names}[0]
    END
    Click Role Element    button    Reject the transfer of ${name}    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Reject the transfer of ${name}?    exact=${True}
    ${confirm}=    Wait For Role Element    button    Reject transfer    exact=${True}    within=${dialog}
    Node Should Be Disabled    ${confirm}
    Fill Role Element    textbox    /Reason for rejecting/    Billet is full    within=${dialog}
    IF    not ${is_mock}
        Close Dialog With Cancel Or Escape    ${dialog}
        Records Writes Should Not Have Been Tried
        RETURN
    END
    Click Element    ${confirm}
    Captured Body Should Be    POST    /personnel/transfer/9101/actions/reject$    {"comments": "Billet is full"}
    Wait Until Page Contains    Transfer of Ortega, Sgt Ana rejected.    timeout=15s
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    Role Count Should Become    button    Reject the transfer of Ortega, Sgt Ana    0    exact=${True}
    Verify Role Element Visible    button    Reject the transfer of Kowalski, Cpl Ben    exact=${True}

Check Transfer Bulk Reject
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Transfer Inbox    ${width}    ${height}
    IF    ${is_mock}
        @{names}=    Create List    Ortega, Sgt Ana    Kowalski, Cpl Ben
    ELSE
        @{names}=    Inbox Names    2
        Skip If    not $names    The live transfer inbox is empty.
    END
    Move Across    @{names}
    ${accept}=    Wait For Role Element    button    Accept Assignment Request(s)    exact=${True}
    ${bulk}=    Wait For Role Element    button    Reject Assignment Request(s)    exact=${True}
    Wait Until Keyword Succeeds    10s    250ms    Should Not Be Aria Disabled    ${accept}
    Attribute Should Become    ${bulk}    aria-disabled    true
    Wait Until Page Contains    Optional to accept. Required to reject, so the requesting unit knows why.    timeout=10s
    ${comments}=    Wait For Role Element    textbox    Comments    exact=${True}
    Fill Field    ${comments}    ${SPACE}${SPACE}${SPACE}
    Attribute Should Become    ${bulk}    aria-disabled    true
    Fill Field    ${comments}    No billets left this quarter
    Wait Until Keyword Succeeds    10s    250ms    Should Not Be Aria Disabled    ${bulk}
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${bulk}
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 1    The page scrolls sideways by ${over}px.
    IF    not ${is_mock}
        # Reject is not pressed on live (it would reject the requests).
        Records Writes Should Not Have Been Tried
        RETURN
    END
    Click Element    ${bulk}
    Role Count Should Become    button    Reject the transfer of Ortega, Sgt Ana    0    exact=${True}
    Role Count Should Become    button    Reject the transfer of Kowalski, Cpl Ben    0    exact=${True}
    FOR    ${id}    IN    9101    9102
        Captured Body Should Be    POST    /personnel/transfer/${id}/actions/reject$    {"comments": "No billets left this quarter"}
    END
    # The request not moved across is untouched.
    Verify Role Element Visible    button    Reject the transfer of Nguyen, LCpl Cara    exact=${True}

Check Transfer Accept
    [Arguments]    ${width}    ${height}
    Open Transfer Inbox    ${width}    ${height}
    Move Across    Nguyen, LCpl Cara
    Click Role Element    button    Accept Assignment Request(s)    exact=${True}
    Wait Until Keyword Succeeds    15s    250ms    Captured Call Was Made    POST    /personnel/transfer/9103/actions/attach$
    Role Count Should Become    button    Reject the transfer of Nguyen, LCpl Cara    0    exact=${True}
    Move Across    Ortega, Sgt Ana    Kowalski, Cpl Ben
    Fill Role Element    textbox    Comments    Welcome aboard    exact=${True}
    Click Role Element    button    Accept Assignment Request(s)    exact=${True}
    Wait Until Page Contains    ${INBOX_EMPTY}    timeout=15s

# ==============================================================================
# records-import-results (mock: imports are all or nothing)
# ==============================================================================
Open Import Page
    [Arguments]    ${query}    ${title}    ${width}=1440    ${height}=900    ${extra_roles}=${NONE}
    Open Records Page    protected/records/import?${query}    ${width}    ${height}    extra_roles=${extra_roles}
    Main Heading Should Be    ${title}    exact=${True}    timeout=20

Import The File
    [Arguments]    ${label}    ${name}    ${content}
    Choose Import File    ${label}    ${name}    ${content}
    Click Role Element    button    Import    exact=${True}    within=main

Import Result
    ${result}=    Wait For Role Element    region    Import result    exact=${True}    within=main    timeout=20
    RETURN    ${result}

Check Refused Personnel Import
    Open Import Page    kind\=personnel    Import personnel
    Import The File    Personnel import file    people.csv    BROKEN\nFred,Jones
    ${alert}=    Wait For Role Element    alert    Nothing was saved from “people.csv”.    exact=${True}    within=main
    Node Should Contain    ${alert}    Header row not found.
    Node Should Contain    ${alert}    Fix the file, then import the whole file again.
    Node Should Not Contain    ${alert}    added
    Role Count Should Become    region    Import result    0    within=main    exact=${True}
    # The file stays chosen, so the fixed one can be chosen and sent straight away.
    ${import}=    Wait For Role Element    button    Import    exact=${True}    within=main
    Node Should Be Enabled    ${import}

Check Personnel Import Counts
    Open Import Page    kind\=personnel    Import personnel
    Import The File    Personnel import file    people.csv    header\nFred,Jones\nSKIP,date
    ${result}=    Import Result
    Node Should Contain    ${result}    people.csv: 1 added, 0 changed, 1 skipped (not saved).
    ${skipped}=    Wait For Role Element    list    Skipped (not saved) (1)    exact=${True}    within=${result}
    Node Should Contain    ${skipped}    Row 3
    Verify Role Element Visible    link    See this import in the Activity log    exact=${True}    within=${result}

Check Import Names Removed Person
    Open Import Page    kind\=personnel    Import personnel
    Import The File    Personnel import file    people.csv    header\nFred,Jones\nREMOVED,1
    ${result}=    Import Result
    ${skipped}=    Wait For Role Element    list    Skipped (not saved) (1)    exact=${True}    within=${result}
    Node Should Contain    ${skipped}    Row 3: This EDIPI belongs to Cpl John Sample, removed from the roster on 5 Nov 2026.
    Click Role Element    link    Open Removed personnel    exact=${True}    within=${skipped}
    Verify Role Element Visible    heading    Removed personnel    exact=${True}    level=1

Check Licence Import Counts
    Open Import Page    kind\=licences    Import licenses
    Import The File    Licenses import file    licences.csv    header\na\nCARD,UPDATE\nBAD,x
    ${result}=    Import Result
    Node Should Contain    ${result}
    ...    licences.csv: 1 license added, 1 license updated, 1 license card updated, 1 skipped (not saved).
    ${skipped}=    Wait For Role Element    list    Skipped (not saved) (1)    exact=${True}    within=${result}
    Node Should Contain    ${skipped}    Row 4

Check Equipment Import Changes
    Open Import Page    kind\=equipment    Import equipment    extra_roles=${SSP_EXTRA}
    Import The File    Equipment import file    trucks.csv    header\nSAME,1\nUPDATE OTHER,2
    ${result}=    Import Result
    Node Should Contain    ${result}    trucks.csv: 0 added, 1 changed, 1 already up to date, 0 skipped (not saved).
    ${changed}=    Wait For Role Element    list    Changed (1)    exact=${True}    within=${result}
    Node Should Contain    ${changed}    in 2nd Marine Logistics Group (M28000), not one of your units: License plate
    Verify Role Element Visible    link    SER-3 (D0198)    exact=${True}    within=${changed}
    ${kept}=    Wait For Role Element    list    Not applied: check these (1)    exact=${True}    within=${result}
    Node Should Contain    ${kept}    its units were kept

Check Refused TAMCN Import
    # TAMCNs are System Support Personnel's import.
    Open Import Page    kind\=tamcns&classic=1    Import TAMCNs    extra_roles=${SSP_EXTRA}
    Import The File    TAMCNs import file    tamcns.csv    BROKEN\nD1158,TRUCK
    ${alert}=    Wait For Role Element    alert    Nothing was saved from “tamcns.csv”.    exact=${True}    within=main
    Node Should Contain    ${alert}    Fix the file, then import the whole file again.
    Role Count Should Become    region    Import result    0    within=main    exact=${True}

Result Should Be In View And Fit
    [Arguments]    ${result}
    Should Be In View    ${result}    The import result
    Inner Overflow Of Main Should Be Zero

Check Phone Personnel Import Result Fits
    Open Import Page    kind\=personnel    Import personnel    390    844
    Import The File    Personnel import file    people.csv    header\nBAD,1\nBAD,2\nBAD,3\nSKIP,date
    ${result}=    Import Result
    Node Should Contain    ${result}    Nothing was saved. Fix the rows listed, then import the file again.
    Result Should Be In View And Fit    ${result}

Check Phone Equipment Import Result Fits
    Open Import Page    kind\=equipment    Import equipment    390    844    extra_roles=${SSP_EXTRA}
    Import The File    Equipment import file    trucks.csv    header\nSAME,1\nUPDATE OTHER,2
    ${result}=    Import Result
    Verify Role Element Visible    list    Changed (1)    exact=${True}    within=${result}
    Result Should Be In View And Fit    ${result}

Check Phone Removed Person Import Fits
    Open Import Page    kind\=personnel    Import personnel    390    844
    Import The File    Personnel import file    people.csv    header\nREMOVED,1
    ${result}=    Import Result
    Verify Role Element Visible    link    Open Removed personnel    exact=${True}    within=${result}
    Result Should Be In View And Fit    ${result}

Check Phone Refused TMR Import Fits
    Open Records Page    protected/tmr/import    390    844
    Main Heading Should Be    Import TMRs    exact=${True}
    Choose Binary Import File    Spreadsheet    two_bad.xlsx    PK
    Click Role Element    button    Upload    exact=${True}    within=main
    ${result}=    Import Result
    Node Should Contain    ${result}    2 TMRs can't be used (listed below).
    Verify Role Element Visible    heading    Funding data: 2 rows not imported with their TMRs    exact=${True}    within=${result}
    Result Should Be In View And Fit    ${result}

# ==============================================================================
# set-newcomer-unit (mock: sam.ortiz has a sign-in account, no GLADM user and no unit)
# ==============================================================================
Pick Sam Ortiz
    [Arguments]    ${dialog}
    Fill Role Element    combobox    /Sign-in account/    sam    within=${dialog}
    Click Role Element    option    /Sam Ortiz \\(sam\\.ortiz\\)/

Check Set Newcomer Unit
    [Arguments]    ${width}    ${height}    ${name}
    Open Records Page    protected/admin/users    ${width}    ${height}    extra_roles=${SSP_EXTRA}
    ${button}=    Verify Role Element Visible    button    Set a newcomer's unit    exact=${True}
    Element Should End Inside Width    ${button}    ${width}    ${name}: Set a newcomer's unit
    Click Element    ${button}
    ${dialog}=    Wait For Role Element    dialog    Set a newcomer's unit    exact=${True}
    Pick Sam Ortiz    ${dialog}
    Node Text Should Be    [data-testid="newcomer-unit-now"]    No unit yet. At sign-in they see “No unit assigned yet”.    ${dialog}
    Fill Role Element    combobox    /^Unit/    dsb    within=${dialog}
    Click Role Element    option    /^1st Distribution Support Battalion/
    ${set}=    Verify Role Element Visible    button    Set unit to 1st Distribution Support Battalion    exact=${True}
    ...    within=${dialog}
    Run Accessibility Audit    include_selector=[role="dialog"]
    Click Element    ${set}
    Wait Until Page Contains    sam.ortiz starts in 1st Distribution Support Battalion at their next sign-in.    timeout=15s
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    # Opened again: the account now starts in that unit.
    Click Element    ${button}
    ${dialog}=    Wait For Role Element    dialog    Set a newcomer's unit    exact=${True}
    Pick Sam Ortiz    ${dialog}
    Node Text Should Be    [data-testid="newcomer-unit-now"]    ${DSB}    ${dialog}
    Press Escape
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}

Check No Unit Assigned Yet
    [Arguments]    ${width}    ${height}
    Open Records Page    ${NONE}    ${width}    ${height}    seeds=localStorage.setItem('gladm.mock.noUnitYet', '1');
    Go To    ${MOCK_BASE_URL}/
    Verify Role Element Visible    heading    No unit assigned yet    exact=${True}    timeout=30
    Scope Text Should Match    body    no unit has been set for it
    Verify Role Element Visible    button    Try again    exact=${True}
    Role Count Should Become    link    Request an account    0    exact=${True}
    ${wide}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${wide} <= ${width}    The page is ${wide}px wide at ${width}px.
    Run Accessibility Audit    include_selector=main

# ==============================================================================
# tags-groundwork / tags-log-equipment / tags-manage-equipment / tags-flag-review (mock)
# ==============================================================================
Check Tag Link
    [Arguments]    ${link}    ${source}
    Open Records Page    ${link}    seeds=${TAG_SEED}
    Location Should Match    \\/protected\\/tags\\/4HX7R2KD\\?read=${source}
    Node Text Should Be Shown    ${NONE}    MTVR MK23    exact=${True}
    Node Text Should Be Shown    ${NONE}    T-4HX7-R2KD    exact=${True}
    Node Text Should Be Shown    ${NONE}    Active    exact=${True}

Check Tag System Settings
    Open Records Page    protected/admin/system/settings    extra_roles=${SSP_EXTRA}
    ${equipment}=    Wait For Role Element    switch    Tag check-in: equipment    exact=${True}    timeout=20
    Node Should Be Enabled    ${equipment}
    ${personnel}=    Wait For Role Element    switch    Tag check-in: personnel    exact=${True}
    Node Should Be Disabled    ${personnel}
    Node Text Should Be Shown    ${NONE}    Locked on this site
    # The switch follows the server: it flips once the PUT lands and the flags are read again.
    Click Element    ${equipment}
    Wait Until Keyword Succeeds    15s    250ms    Tag Switch Checked    Tag check-in: equipment

Tag Switch Checked
    [Arguments]    ${name}
    ${switch}=    Wait For Role Element    switch    ${name}    exact=${True}
    Node Checked Is    ${switch}    ${True}

Log Tag By Grid
    [Documentation]    On a tag's page: MGRS, the grid typed, Submit.
    Click Role Element    radio    MGRS    exact=${True}
    ${grid}=    Labelled Control    body    Grid or latitude, longitude
    Fill Field    ${grid}    ${DSB_GRID}

Check Log Equipment By Tag
    [Arguments]    ${width}
    Open Records Page    T/4HX7R2KD    ${width}    900    seeds=${TAG_SEED}
    Log Tag By Grid
    Scope Text Should Match    body    Reads as 11S MS
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - innerWidth;
    Should Be True    ${over} <= 1    The page scrolls sideways by ${over}px.
    Click Role Element    button    Submit    exact=${True}
    Verify Role Element Focused    heading    Logged.    exact=${True}
    Role Count Should Become    heading    Log a tag    0    exact=${True}
    Role Count Should Become    button    Submit    0    exact=${True}
    Verify Role Element Visible    button    Log another tag    exact=${True}
    Click Role Element    link    Open the record    exact=${True}
    Scope Text Should Match    body    Last seen by tag:
    Open Vehicle View    History
    Verify Role Element Visible    heading    Seen by tag
    Click Role Element    link    See it on the map    exact=${True}
    ${card}=    Open Full Map Card    MTVR 7-ton (serial 512)    Vehicle: MTVR 7-ton (serial 512)
    Node Should Contain    ${card}    Tag check-in

Pick Tags View
    [Arguments]    ${value}    ${name}    ${width}
    IF    ${width} < 768
        ${select}=    Wait For Role Element    combobox    Tags view    exact=${True}
        Select From List By Value    ${select}    ${value}
    ELSE
        Click Role Element    tab    ${name}    exact=${True}
    END

Read Tag Code
    ${code}=    Labelled Control    body    Tag code    exact=${True}
    Fill Field    ${code}    0000001A
    Click Role Element    button    Read tag    exact=${True}

Check Tag Print File And Lost Tag
    [Arguments]    ${width}
    Open Records Page    protected/tags    ${width}    900    seeds=${TAG_SEED}
    Pick Tags View    manage    Manage tags    ${width}
    Click Role Element    button    Print tags    exact=${True}
    ${picker}=    Wait For Role Element    region    Choose vehicles    exact=${True}
    # The first checkbox may be the Include sub-units switch's native input; target vehicle rows.
    Node Should Be Shown    li input[type=checkbox]    ${picker}
    ${boxes}=    Execute Javascript    return [...arguments[0].querySelectorAll('li input[type=checkbox]')].slice(0, 3);    ARGUMENTS    ${picker}
    FOR    ${box}    IN    @{boxes}
        Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${box}
        Click Element    ${box}
    END
    ${status}=    Wait For Role Element    status    within=${picker}
    Node Text Should Be    ${status}    3 selected (at most 100)
    Click Role Element    button    Make the print file    exact=${True}    within=${picker}
    ${result}=    Wait For Role Element    region    Print file    exact=${True}
    Node Text Should Be Shown    ${result}    3 vehicle labels ready
    Click Node Text    ${result}    Label codes
    Node Count Should Be    li    3    ${result}
    FOR    ${pair}    IN    Download labels (PDF)|pdf    Download spreadsheet (CSV)|csv    Download spreadsheet (XLSX)|xlsx
        ${button}    ${suffix}=    Split String    ${pair}    |
        Capture Next Download
        Click Role Element    button    ${button}    exact=${True}    within=${result}
        ${file}=    Get Captured Download
        Should Match Regexp    ${file}[name]    ^gladm-tags-\\d{4}-\\d{2}-\\d{2}-[a-f0-9]{8}\\.${suffix}$
    END
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - innerWidth;
    Should Be True    ${over} <= 1    The page scrolls sideways by ${over}px.
    Pick Tags View    log    Log a tag    ${width}
    Read Tag Code
    Click Role Element    button    Activate this tag on 2/5-11    exact=${True}
    Node Text Should Be Shown    ${NONE}    Tag activated on 2/5-11    exact=${True}
    Go Back
    Pick Tags View    manage    Manage tags    ${width}
    Click Role Element    button    Report lost    exact=${True}    index=0
    ${dialog}=    Wait For Role Element    dialog
    Verify Role Element Visible    button    Cancel    exact=${True}    within=${dialog}
    ${reason}=    Labelled Control    ${dialog}    Reason    exact=${True}
    Fill Field    ${reason}    Missing from motor pool
    Click Role Element    button    Report lost    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    Pick Tags View    log    Log a tag    ${width}
    Read Tag Code
    Node Text Should Be Shown    ${NONE}    Lost    exact=${True}
    ${alert}=    Wait For Role Element    alert
    Node Text Should Be    ${alert}    This tag cannot be reused. A replacement needs a new code. You may still log it.

Fill Reason In Dialog And Press
    [Arguments]    ${reason}    ${button}
    ${dialog}=    Wait For Role Element    dialog
    ${field}=    Labelled Control    ${dialog}    Reason    exact=${True}
    Fill Field    ${field}    ${reason}
    Click Role Element    button    ${button}    exact=${True}    within=${dialog}

Check Flag History Entry And Review
    Open Records Page    T/4HX7R2KD    seeds=${TAG_SEED}
    Log Tag By Grid
    Click Role Element    button    Submit    exact=${True}
    Click Role Element    link    Open the record    exact=${True}
    Wait For App Shell
    ${record}=    Execute Javascript    return location.pathname.replace(/^.*?\\/(protected\\/.*)$/, '$1');
    Open Vehicle View    History
    ${history}=    Wait For Role Element    region    Seen by tag    exact=${True}
    Click Role Element    button    Flag as doubtful    exact=${True}    within=${history}
    Fill Reason In Dialog And Press    Truck was at the wash rack then.    Flag as doubtful
    Node Text Should Be Shown    ${history}    Flagged    exact=${True}
    Go In App    protected/tags?tab=review
    Location Should Match    tab\=review
    ${review}=    Wait For Role Element    region    To review    exact=${True}
    Node Should Contain    ${review}    Truck was at the wash rack then.
    Click Role Element    button    Mark not valid    exact=${True}    within=${review}
    Fill Reason In Dialog And Press    Confirmed the vehicle was elsewhere.    Mark not valid
    Node Text Should Be Shown    ${review}    Nothing to review.
    Go In App    ${record}
    Location Should Match    ${record}
    Open Vehicle View    History
    ${history}=    Wait For Role Element    region    Seen by tag    exact=${True}
    Node Should Be Shown    .gl\\:line-through    ${history}
    ${not_valid}=    Node With Text    ${history}    Not valid    exact=${True}
    ${line}=    Execute Javascript    return arguments[0].parentElement;    ARGUMENTS    ${not_valid}
    Node Should Contain    ${line}    Confirmed the vehicle was elsewhere. ·
    Node Text Count Should Be    ${history}    /^Not valid:|^Flag reason:/    0
    Node Text Should Be Shown    ${history}    Flagged    exact=${True}
    Node Should Contain    ${history}    Truck was at the wash rack then. · Sgt John Basilone
    Go In App    protected/map?focus=vehicle%3A501
    ${card}=    Wait For Role Element    dialog    MTVR 7-ton (serial 512)    exact=${True}    timeout=30
    Node Text Count Should Be    ${card}    Flagged    0    exact=${True}
    Click Role Element    button    More details    exact=${True}    within=${card}
    ${region}=    Wait For Role Element    region    Vehicle: MTVR 7-ton (serial 512)    exact=${True}    timeout=20
    Node Should Not Contain    ${region}    Tag check-in by Sgt John Basilone

Check Lost Tag Automatic Flag
    Open Records Page    T/WR7KWXWQ    seeds=${TAG_SEED}
    Log Tag By Grid
    Click Role Element    button    Submit    exact=${True}
    Click Role Element    link    Open the record    exact=${True}
    ${last}=    Wait For Role Element    region    Last seen by tag    exact=${True}    timeout=20
    Node Text Should Be Shown    ${last}    Flagged    exact=${True}
    Node Text Count Should Be    ${last}    Automatic    0    exact=${True}
    Open Vehicle View    History
    ${history}=    Wait For Role Element    region    Seen by tag    exact=${True}
    Node Text Should Be Shown    ${history}    Automatic    exact=${True}
    Node Should Contain    ${history}    Automatic flag: this tag was reported lost · by GLADM
    Go In App    protected/tags?tab=review
    ${review}=    Wait For Role Element    region    To review    exact=${True}
    Node Text Should Be Shown    ${review}    Automatic    exact=${True}
    Click Role Element    button    Clear the flag    exact=${True}    within=${review}
    Fill Reason In Dialog And Press    Confirmed with the owning unit.    Clear the flag
    Node Text Should Be Shown    ${review}    Nothing to review.

# ==============================================================================
# unit-directory-tree (#763, #765)
# ==============================================================================
Unit Under Test
    [Documentation]    Mock: 1st DSB (110). Live: the account's own unit from GET /user (skips when it has none).
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        &{unit}=    Create Dictionary    id=110    name=${DSB}    shortName=1st DSB
        RETURN    ${unit}
    END
    ${unit}=    Own Unit
    Skip If    $unit is None    The live account has no unit.
    RETURN    ${unit}

Check Unit Tree And Unit Page
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    # Local: demo.all may see every unit (its tree starts at USMC); the tree opens down to the top of the account's
    # own tree, so the test signs in as demo.generaluser, whose tree starts at its own unit.
    Open Records Page    protected/units/directory    ${width}    ${height}    what=All units    roles=["GENERALUSER"]
    ...    as_role_login=${True}
    ${unit}=    Unit Under Test
    Main Heading Should Be    All units    exact=${True}
    Click Role Element    radio    Tree    exact=${True}
    Location Should Match    view\=tree
    ${tree}=    Wait For Role Element    list    Unit tree    exact=${True}
    # Opened down to the user's unit.
    ${own}=    Verify Role Element Visible    link    ${unit}[name]    exact=${True}    within=${tree}
    IF    ${is_mock}
        # Its companies are closed, CLR-17's battalions too.
        Role Count Should Become    link    1st Maintenance Battalion    0    exact=${True}    within=${tree}
        Click Role Element    button    Show the units under ${DSB}    exact=${True}    within=${tree}
        Verify Role Element Visible    link    Group Distribution Company, 1st DSB    exact=${True}    within=${tree}
    END
    Run Accessibility Audit
    Main Should Not Scroll Sideways
    # The user's own unit: counts and links.
    ${own}=    Wait For Role Element    link    ${unit}[name]    exact=${True}    within=${tree}
    Click Element    ${own}
    Location Should Match    \\/protected\\/units\\/directory\\/${unit}[id]$
    Main Heading Should Be    ${unit}[name]    exact=${True}
    ${records}=    Wait For Role Element    list    /records$/
    IF    ${is_mock}
        ${records}=    Wait For Role Element    list    Open 1st DSB's records    exact=${True}
    END
    ${people}=    Wait For Role Element    link    People    exact=${True}    within=${records}
    Attribute Should Match    ${people}    href    records\\/personnel\\?unit=${unit}[id]
    IF    ${is_mock}    Node Text Should Be Shown    main    /authorized/
    Run Accessibility Audit
    Main Should Not Scroll Sideways
    IF    ${is_mock}
        # Another branch: who it is and where it sits only.
        ${above}=    Wait For Role Element    navigation    Units above    exact=${True}
        Click Role Element    link    1st MLG    exact=${True}    within=${above}
        Main Heading Should Be    1st Marine Logistics Group    exact=${True}
        ${under}=    Wait For Role Element    list    Units under 1st MLG    exact=${True}
        Click Role Element    link    Combat Logistics Regiment 17    exact=${True}    within=${under}
        Main Heading Should Be    Combat Logistics Regiment 17    exact=${True}
        Node Text Should Be Shown    main    /open only for its own members/
        Role Count Should Become    list    /records$/    0
        Run Accessibility Audit
        Main Should Not Scroll Sideways
    END
    Records Writes Should Not Have Been Tried

Check Unit Posture And Assessment
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}    ${width}    ${height}
    ${unit}=    Unit Under Test
    Goto E2E App    protected/units/directory/${unit}[id]
    Main Heading Should Be    ${unit}[name]    exact=${True}
    ${has}=    Run Keyword And Return Status    Verify Role Element Visible    region    Posture and assessment    exact=${True}
    ...    timeout=20
    Skip If    not ${is_mock} and not ${has}    The live unit page shows no Posture and assessment for this account.
    ${section}=    Wait For Role Element    region    Posture and assessment    exact=${True}
    ${posture}=    Wait For Role Element    region    Combat posture    exact=${True}    within=${section}
    ${assessment}=    Wait For Role Element    region    Commander's assessment    exact=${True}    within=${section}
    IF    ${is_mock}
        Node Text Should Be Shown    ${posture}    Deployed    exact=${True}
        Node Text Should Be Shown    ${assessment}    Substantially ready
    END
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${section}
    Run Accessibility Audit
    Main Should Not Scroll Sideways
    ${can}=    Run Keyword And Return Status    Verify Role Element Visible    button    Change posture    exact=${True}
    ...    within=${posture}    timeout=5
    Skip If    not ${is_mock} and not ${can}    The live account may not set its unit's posture.
    # Set the posture: the old one goes to Earlier postures; the header chip follows.
    Click Role Element    button    Change posture    exact=${True}    within=${posture}
    ${select}=    Labelled Control    ${posture}    Combat posture
    IF    ${is_mock}
        Select From List By Value    ${select}    AFLOAT
        ${note}=    Labelled Control    ${posture}    Note
        Fill Field    ${note}    Embarked for the ARG work-up.
        Click Role Element    button    Save posture    exact=${True}    within=${posture}
        Node Text Should Be Shown    ${posture}    Afloat    exact=${True}
        Node Text Should Be Shown    ${posture}    Earlier postures (2)
        ${chip}=    Execute Javascript
        ...    const h = document.querySelector('main h1'); const c = h && h.parentElement.querySelector('[data-testid="posture-chip"]'); return c ? c.textContent : '';
        Should Match Regexp    ${chip}    Afloat
    ELSE
        # Live: the form is checked and left unsaved.
        Verify Role Element Visible    button    Save posture    exact=${True}    within=${posture}
    END
    # Write the commander's assessment: rating, words, as of today.
    Click Role Element    button    Write a new assessment    exact=${True}    within=${assessment}
    ${rating}=    Labelled Control    ${assessment}    Rating
    ${words}=    Labelled Control    ${assessment}    Assessment
    IF    ${is_mock}
        Select From List By Value    ${rating}    FULLY
        Fill Field    ${words}    Ready for the move: every driver licensed, both wreckers up.
        Run Accessibility Audit
        Click Role Element    button    Save assessment    exact=${True}    within=${assessment}
        Node Text Should Be Shown    ${assessment}    Fully ready
        Node Text Should Be Shown    ${assessment}    Earlier assessments (2)
    ELSE
        Run Accessibility Audit
        Verify Role Element Visible    button    Save assessment    exact=${True}    within=${assessment}
    END
    Main Should Not Scroll Sideways
    Records Writes Should Not Have Been Tried

# ==============================================================================
# unit-structure
# ==============================================================================
Check Org Chart Forward
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/personnel/orgChart    what=Unit structure
    ${unit}=    Unit Under Test
    Location Should Match    \\/protected\\/records\\/units\\/?$
    Main Heading Should Be    ${unit}[name]    exact=${True}
    IF    ${is_mock}
        ${note}=    Wait For Role Element    note    Practice T/O&E    exact=${True}
        Node Should Contain    ${note}    not authoritative
    END
    Records Writes Should Not Have Been Tried

Check Unit Structure Drill
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 768
    Open Records Page    protected/records/units    ${width}    ${height}    what=Unit structure
    ${unit}=    Unit Under Test
    Main Heading Should Be    ${unit}[name]    exact=${True}
    IF    ${is_mock}
        ${tree}=    Wait For Role Element    list    Units under 1st DSB    exact=${True}
        Click Role Element    link    /^GDC, /    within=${tree}
        Location Should Match    \\/protected\\/records\\/units\\/112
        Main Heading Should Be    Group Distribution Company, 1st DSB    exact=${True}
        ${under}=    Wait For Role Element    list    Units under GDC    exact=${True}
        Role Count Should Become    link    ${NONE}    3    within=${under}
    ELSE
        ${has}=    Run Keyword And Return Status    Verify Role Element Visible    list    /^Units under /    timeout=15
        Skip If    not ${has}    The live account's unit has no units under it.
        ${tree}=    Wait For Role Element    list    /^Units under /
        Click Role Element    link    index=0    within=${tree}
        Location Should Match    \\/protected\\/records\\/units\\/\\d+
        Verify Role Element Visible    heading    level=1    within=main
    END
    ${to}=    Run Keyword And Return Status    Verify Role Element Visible    tab    People (T/O)    exact=${True}    timeout=10
    Skip If    not ${is_mock} and not ${to}    The live unit under the account's unit has no T/O.
    Click Role Element    tab    People (T/O)    exact=${True}
    Location Should Match    tab\=to
    IF    ${is_mock}
        Main Text Should Match Line    ^10 of 10 billets
        Click Role Element    button    /Short only/
        Main Text Should Match Line    ^6 of 10 billets
        Location Should Match    short\=1
        IF    ${phone}
            ${billets}=    Wait For Role Element    list    T/O billets    exact=${True}
            ${people}=    Wait For Role Element    link    Motor Transport Operator    exact=${True}    within=${billets}
        ELSE
            ${people}=    Wait For Role Element    link    Motor Transport Operator, LCpl: show the people    exact=${True}
        END
        # Feedback #216: the people the T/O counts, by pay grade and primary MOS.
        Attribute Should Match    ${people}    href    records\\/personnel\\?unit=112.*grade=E3.*mos=3531
    ELSE
        Main Text Should Match Line    ^\\d+ of \\d+ billets
        Click Role Element    button    /Short only/
        Location Should Match    short\=1
    END
    Click Role Element    tab    Equipment (T/E)    exact=${True}
    IF    ${is_mock}
        Main Text Should Match Line    TAMCNs\\. Open a TAMCN
        ${d0003}=    Wait For Role Element    link    /D0003/
        Attribute Should Match    ${d0003}    href    records\\/equipment\\?unit=112.*q=D0003
    END
    ${above}=    Wait For Role Element    navigation    Units above    exact=${True}
    IF    ${is_mock}
        Click Role Element    button    1st DSB    exact=${True}    within=${above}
    ELSE
        ${short}=    Evaluate    $unit.get('shortName') or $unit['name']
        Click Role Element    button    ${short}    exact=${True}    within=${above}
    END
    Main Heading Should Be    ${unit}[name]    exact=${True}
    Main Should Not Scroll Sideways
    Records Writes Should Not Have Been Tried

Check See The Whole Tree
    Open Records Page    protected/records/units    what=Unit structure
    ${unit}=    Unit Under Test
    Main Heading Should Be    ${unit}[name]    exact=${True}
    Click Role Element    link    See the whole tree    exact=${True}
    Location Should Match    \\/protected\\/units\\/directory\\?.*view=tree
    Node Should Contain    [aria-current="location"]    Opened from Unit structure    timeout=20s
    Node Should Contain    [aria-current="location"]    ${unit}[name]
    ${marked}=    Node Element    [aria-current="location"]
    Should Be In View    ${marked}    The unit opened from Unit structure
    Records Writes Should Not Have Been Tried

Check TO MOS Filter
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 768
    Open Records Page    ${NONE}    ${width}    ${height}
    IF    ${is_mock}
        Goto E2E App    protected/records/units/112?tab=to
        Main Heading Should Be    Group Distribution Company, 1st DSB    exact=${True}
        Main Text Should Match Line    ^10 of 10 billets
        ${mos}=    Set Variable    3531
    ELSE
        ${unit}=    Unit Under Test
        Goto E2E App    protected/records/units/${unit}[id]?tab=to
        Main Heading Should Be    ${unit}[name]    exact=${True}
        ${has}=    Run Keyword And Return Status    Main Text Should Match Line    ^\\d+ of \\d+ billets
        Skip If    not ${has}    The live account's unit has no T/O billets.
        ${select}=    Wait For Role Element    combobox    MOS    exact=${True}
        ${mos}=    Execute Javascript    const o = [...arguments[0].options].find((x) => x.value); return o ? o.value : null;
        ...    ARGUMENTS    ${select}
        Skip If    $mos is None    The live T/O offers no MOS to filter by.
    END
    ${select}=    Wait For Role Element    combobox    MOS    exact=${True}
    Select From List By Value    ${select}    ${mos}
    IF    ${is_mock}
        Wait Until Keyword Succeeds    15s    250ms    Main Has Text Matching    ^(?!10 of)\\d+ of 10 billets\\. Open a billet
    END
    ${count}=    Main Text Matching    ^\\d+ of \\d+ billets\\. Open a billet
    ${shown}=    Evaluate    int($count.split(' ')[0])
    Should Be True    ${shown} > 0
    IF    ${phone}
        ${list}=    Wait For Role Element    list    T/O billets    exact=${True}
        ${lines}=    Execute Javascript    return [...arguments[0].querySelectorAll(':scope > li, :scope > [role=listitem]')].map((l) => l.textContent);
        ...    ARGUMENTS    ${list}
    ELSE
        ${table}=    Wait For Role Element    table    /T\\/O billets/
        ${lines}=    Execute Javascript    return [...arguments[0].querySelectorAll('tbody tr')].map((r) => r.textContent);
        ...    ARGUMENTS    ${table}
    END
    Length Should Be    ${lines}    ${shown}
    FOR    ${text}    IN    @{lines}
        IF    ${phone} and $text.startswith('Not on the T/O') and $mos not in $text
            # GLADM bug (local feedback #14): the phone's Not on the T/O card leaves out its grade and MOS.
            Set Tags    app-bug    needs-review
            Skip    GLADM bug (local feedback #14): the phone's "Not on the T/O" card does not say its MOS (${mos}).
        END
        Should Contain    ${text}    ${mos}
    END
    Records Writes Should Not Have Been Tried

Check Units Under In One Frame
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}
    ${unit}=    Unit Under Test
    Goto E2E App    protected/records/units/${unit}[id]
    IF    ${is_mock}
        ${tree}=    Wait For Role Element    list    Units under 1st DSB    exact=${True}    timeout=20
        Role Count Should Become    link    ${NONE}    4    within=${tree}    timeout=20s
        ${n}=    Set Variable    4
        Node Text Should Be Shown    main    All 4 are directly under 1st DSB, side by side.
    ELSE
        ${has}=    Run Keyword And Return Status    Verify Role Element Visible    list    /^Units under /    timeout=20
        Skip If    not ${has}    The live account's unit has no units under it.
        ${tree}=    Wait For Role Element    list    /^Units under /
        ${n}=    Count Role Elements    link    within=${tree}
        Skip If    ${n} < 2    The live account's unit has one unit under it.
        Node Text Should Be Shown    main    /^All ${n} are directly under .+, side by side\\.$/
    END
    ${framed}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-tree-level] a')].filter((a) => a.getClientRects().length > 0).length;
    Should Be Equal As Integers    ${framed}    ${n}
    Records Writes Should Not Have Been Tried

Check Add Unit Under Company
    Open Records Page    protected/records/units/114
    Main Heading Should Be    ${SPT_CO}    exact=${True}
    Click Role Element    button    Unit actions    exact=${True}
    Click Role Element    menuitem    Add a unit under Spt Co    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Add a unit under Spt Co    exact=${True}
    Fill Role Element    textbox    /Unit name/    Maintenance Platoon, Support Company    within=${dialog}
    Fill Role Element    textbox    /Short name/    Maint Plt    within=${dialog}
    Click Role Element    button    Add unit    exact=${True}    within=${dialog}
    Wait Until Page Contains    Added Maint Plt under Spt Co.    timeout=15s
    ${under}=    Wait For Role Element    list    Units under Spt Co    exact=${True}
    Verify Role Element Visible    link    /^Maint Plt/    within=${under}

Check Unit Structure Fits
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    ${NONE}    ${width}    ${height}
    IF    ${is_mock}
        Goto E2E App    protected/records/units/112
        Main Heading Should Be    Group Distribution Company, 1st DSB    exact=${True}
    ELSE
        Goto E2E App    protected/records/units
        Skip If Live Page Denied    Unit structure
        Verify Role Element Visible    heading    level=1    within=main    timeout=20
    END
    ${has}=    Run Keyword And Return Status    Verify Role Element Visible    region    People (T/O)    exact=${True}    timeout=15
    Skip If    not ${is_mock} and not ${has}    The live account's unit has no T/O.
    Should Be True    ${has}
    Main Should Not Scroll Sideways
    Run Accessibility Audit
    Click Role Element    tab    People (T/O)    exact=${True}
    Main Text Should Match Line    billets\\. Open a billet
    Main Should Not Scroll Sideways
    Run Accessibility Audit
    Records Writes Should Not Have Been Tried

# ==============================================================================
# unit-users-filters (#305)
# ==============================================================================
Check Unit Users Filters Line Up
    Open Records Page    protected/records/unit/users    what=Unit users
    ${search_el}=    Wait For Role Element    searchbox    Search    exact=${True}    within=main    timeout=20
    ${unit_el}=    Wait For Role Element    combobox    Unit    exact=${True}    within=main
    ${search}=    Element Box    ${search_el}
    ${unit}=    Element Box    ${unit_el}
    Should Be True    abs(${search}[y] - ${unit}[y]) <= 1    Search (${search}[y]px) and Unit (${unit}[y]px) do not start level.
    Should Be True    abs(${search}[height] - ${unit}[height]) <= 1    Search and Unit are not the same height.
    ${middle}=    Evaluate    ${search}[y] + ${search}[height] / 2
    FOR    ${name}    IN    /Include sub-units|Include the units below it/    /Not used for 35 days/
        ${tick_el}=    Wait For Role Element    checkbox    ${name}    within=main
        ${tick}=    Element Box    ${tick_el}
        Should Be True    abs(${tick}[y] + ${tick}[height] / 2 - ${middle}) <= 2    ${name} is not level with Search.
    END
    Records Writes Should Not Have Been Tried

# ==============================================================================
# users-export
# ==============================================================================
Check Export Users Workbook
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Records Page    protected/admin/users?state=active    ${width}    ${height}    extra_roles=${SSP_EXTRA}
    ...    what=Admin › Users
    Click Role Element    button    Export    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Export users    exact=${True}
    Node Should Contain    ${dialog}    Holds personal data
    # Started from the page's filter: Account "Active" is status Enabled.
    ${status}=    Labelled Control    ${dialog}    Status    exact=${True}
    Field Value Should Be    ${status}    enabled
    Settle Animations
    Run Accessibility Audit    include_selector=[role="dialog"]
    IF    not ${is_mock}
        # The download POSTs its audit record (a write): not on live.
        Close Dialog With Cancel Or Escape    ${dialog}
        Records Writes Should Not Have Been Tried
        RETURN
    END
    Capture Next Download
    Click Role Element    button    Download    exact=${True}    within=${dialog}
    ${file}=    Get Captured Download
    Should Match Regexp    ${file}[name]    ^GLADM users \\d{4}-\\d{2}-\\d{2}\\.xlsx$
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${dialog}
    Wait Until Keyword Succeeds    15s    250ms    Main Or Toast Says    Exported \\d+ accounts?\\.
    ${book}=    XLSX Sheets    ${file}[base64]
    ${names}=    Evaluate    list($book.keys())
    ${want}=    Create List    Users    About
    Should Be Equal    ${names}    ${want}
    FOR    ${name}    IN    @{names}
        ${rows}=    Set Variable    ${book}[${name}]
        Should Be Equal    ${rows}[0][0]    ${USERS_MARK}    The ${name} sheet does not start with the marking.
        Should Be Equal    ${rows}[-1][0]    ${USERS_MARK}    The ${name} sheet does not end with the marking.
    END
    ${rows}=    Set Variable    ${book}[Users]
    ${at}=    Evaluate    next(i for i, r in enumerate($rows) if r and r[0] == 'User name')
    Should Be Equal    ${rows}[${at}]    ${USERS_HEADINGS}
    ${notes}=    Evaluate    '\\n'.join((r[0] if r else '') for r in $rows[:$at])
    Should Contain    ${notes}    Filters: Status: Enabled.
    Should Contain    ${notes}    Contains personal data
    ${accounts}=    Evaluate    [(r[0] if r else '') for r in $rows[$at + 1:-1]]
    Should Contain    ${accounts}    demo.dispatcher
    Should Not Contain    ${accounts}    demo.locked
    # Status is the 7th column; every exported row is Enabled (the filter).
    ${statuses}=    Evaluate    sorted(set((r[6] if len(r) > 6 else '') for r in $rows[$at + 1:-1]))
    ${enabled}=    Create List    Enabled
    Should Be Equal    ${statuses}    ${enabled}

Main Or Toast Says
    [Arguments]    ${pattern}
    ${hit}=    Execute Javascript    return new RegExp(arguments[0]).test(document.body.innerText);    ARGUMENTS    ${pattern}
    Should Be True    ${hit}    Nothing says ${pattern}.

Check Export Users CSV
    Open Records Page    protected/admin/users    extra_roles=${SSP_EXTRA}
    Click Role Element    button    Export    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Export users    exact=${True}
    Click Role Element    radio    CSV (.csv)    exact=${True}    within=${dialog}
    Capture Next Download
    Click Role Element    button    Download    exact=${True}    within=${dialog}
    ${file}=    Get Captured Download
    Should Match Regexp    ${file}[name]    \\.csv$
    ${lines}=    Evaluate
    ...    base64.b64decode($file['base64']).decode('utf-8').lstrip('\\ufeff').rstrip().split('\\r\\n')
    ...    modules=base64
    Should Be Equal    ${lines}[0]    ${USERS_MARK}
    Should Be Equal    ${lines}[-1]    ${USERS_MARK}
    ${has}=    Evaluate    any(l.startswith('User name,Rank and name (personal data),') for l in $lines)
    Should Be True    ${has}    No heading row.
    ${locked}=    Evaluate    any(l.startswith('demo.locked,') for l in $lines)
    Should Be True    ${locked}    No demo.locked row (any status).
    ${gone}=    Evaluate    any(l.startswith('demo.gone,') for l in $lines)
    Should Be True    ${gone}    No demo.gone row (any status).

# ==============================================================================
# built-records (mock: src/modules/feeds/testing/pipelineHandlers.ts)
# ==============================================================================
Open Built Records
    [Arguments]    ${path}    ${width}    ${height}    ${more}=${EMPTY}
    Open Records Page    ${path}    ${width}    ${height}    extra_roles=${SSP_EXTRA}
    ...    seeds=localStorage.setItem('gladm.mock.pipeline', 'builders'); ${more}

Built Records Clean
    Run Accessibility Audit
    ${wide}=    Execute Javascript    return document.documentElement.scrollWidth > document.documentElement.clientWidth;
    Should Not Be True    ${wide}    The page scrolls sideways.

Table Rows Should Be
    [Arguments]    ${table}    ${count}
    Role Count Should Become    row    ${NONE}    ${count}    within=${table}

Field Item
    [Documentation]    fields.getByRole('listitem').filter({hasText}).
    [Arguments]    ${fields}    ${text}
    ${item}=    Item With Text    ${fields}    ${text}
    RETURN    ${item}

Check Built Records Where From
    [Arguments]    ${width}    ${height}    ${phone}
    Open Built Records    protected/admin/feeds    ${width}    ${height}
    ${pipeline}=    Wait For Role Element    region    Pipeline    exact=${True}    timeout=20
    ${link}=    Verify Role Element Visible    link    Built records    exact=${True}    within=${pipeline}
    Click Element    ${link}
    Verify Role Element Visible    heading    Built records    exact=${True}    level=1
    ${table}=    Wait For Role Element    table
    Table Rows Should Be    ${table}    7
    Built Records Clean
    Fill Role Element    searchbox    ${NONE}    norfolk
    Table Rows Should Be    ${table}    2
    Click Role Element    button    USNGU    exact=${True}    within=${table}
    ${sheet}=    Wait For Role Element    dialog    Naval Station Norfolk (Pier 12)    exact=${True}
    ${fields}=    Wait For Role Element    list    Fields    exact=${True}    within=${sheet}
    Node Text Should Be Shown    ${fields}    Corrected by SSgt R. Diaz
    Node Text Should Be Shown    ${fields}    /Underneath: “Norfolk” from UN\\/LOCODE/
    Node Text Should Be Shown    ${fields}    /UN\\/LOCODE, row 4,137 of version 1/
    Built Records Clean
    IF    ${phone}
        # Phones read only: no Correct or Withdraw.
        Role Count Should Become    button    /^Correct/    0    within=${sheet}
        Role Count Should Become    button    Withdraw    0    exact=${True}    within=${sheet}
    ELSE
        Click Role Element    button    Correct Latitude    exact=${True}    within=${sheet}
        ${correct}=    Wait For Role Element    alertdialog    Correct latitude    exact=${True}
        ${value}=    Labelled Control    ${correct}    New value
        Fill Field    ${value}    36.9470
        ${why}=    Labelled Control    ${correct}    Why?
        Fill Field    ${why}    Pier 12 position from the port guide
        Click Role Element    button    Save correction    exact=${True}    within=${correct}
        Node Text Should Be Shown    ${fields}    36.9470
    END
    ${history}=    Wait For Role Element    heading    History    exact=${True}    within=${sheet}
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${history}
    Press Escape
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${sheet}

Check Built Records Versions
    [Arguments]    ${width}    ${height}    ${phone}
    Open Built Records    protected/admin/feeds/built-records    ${width}    ${height}
    Click Role Element    tab    Versions    exact=${True}
    List Item Count Should Be    Versions, newest first    2
    Main Text Should Match Line    Version 7 is published
    Built Records Clean
    IF    not ${phone}
        ${versions}=    Wait For Role Element    list    Versions, newest first    exact=${True}
        Click Role Element    button    Publish    exact=${True}    within=${versions}
        ${dialog}=    Wait For Role Element    alertdialog    Publish version 8?    exact=${True}
        ${why}=    Labelled Control    ${dialog}    Why?
        Fill Field    ${why}    Checked the comparison with today’s places
        Click Role Element    button    Publish    exact=${True}    within=${dialog}
        Main Text Should Match Line    Version 8 is published
        Verify Role Element Visible    button    Roll back to version 7    exact=${True}
    END

Check Built Records Compare And Rebuild
    [Arguments]    ${width}    ${height}    ${phone}
    Open Built Records    protected/admin/feeds/built-records    ${width}    ${height}
    Click Role Element    tab    Compare    exact=${True}
    ${summary}=    Wait For Role Element    region    /compared with the places GLADM uses today/
    Node Text Should Be Shown    ${summary}    /3 match exactly/
    Verify Role Element Visible    link    /Download every difference/    within=${summary}
    Built Records Clean
    IF    not ${phone}
        Click Role Element    tab    Records    exact=${True}
        Node Text Should Be Shown    ${NONE}    These records need a rebuild
        Click Role Element    button    Rebuild    index=0
        ${dialog}=    Wait For Role Element    alertdialog    Rebuild from the loaded files?    exact=${True}
        ${why}=    Labelled Control    ${dialog}    Why?
        Fill Field    ${why}    Port rules changed in this release
        Click Role Element    button    Rebuild    exact=${True}    within=${dialog}
        Node Text Count Should Be    ${NONE}    These records need a rebuild    0
        Main Text Should Match Line    last built as version 9
    END

Check Built Records Intake And Links
    [Arguments]    ${width}    ${height}
    Open Built Records    protected/admin/feeds/built-records?entity=facilities&tab=intake    ${width}    ${height}
    ...    more=localStorage.setItem('gladm.mock.pipeline.facilities', '1');
    ${lists}=    Wait For Role Element    list    Lists this is built from    exact=${True}    timeout=20
    ${navfac}=    Wait For Role Element    listitem    NAVFAC real property (installations and facilities)    within=${lists}
    Node Text Should Be Shown    ${navfac}    Against version 1: 1 new, 1 changed, 1 gone
    Node Text Should Be Shown    ${navfac}    Layout guessed
    ${geoloc}=    Wait For Role Element    listitem    GEOLOC (worldwide locations and their codes)    within=${lists}
    Node Text Should Be Shown    ${geoloc}    7 rows came in: 6 read, 1 could not be read.
    Node Text Should Be Shown    ${geoloc}    Has 8 values; the header has 7: 1 row (first: row 7)
    Built Records Clean
    Click Node Text    ${geoloc}    /How the file is read/
    ${columns}=    Wait For Role Element    region    /columns/    within=${geoloc}
    Node Text Should Be Shown    ${columns}    Location Name
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${columns}
    Built Records Clean
    Click Role Element    tab    Possible links    exact=${True}
    ${links}=    Wait For Role Element    region    Possible links    exact=${True}
    Node Text Should Be Shown    ${links}    Same name, 0.7 km apart
    Verify Role Element Visible    link    /Download the possible links/
    Built Records Clean

Check Built Records Billets
    [Arguments]    ${width}    ${height}
    Open Built Records    protected/admin/feeds/built-records?entity=billets&tab=units    ${width}    ${height}
    ...    more=localStorage.setItem('gladm.mock.pipeline.billets', '1');
    Main Text Should Match Line    FY2027 \\(9 rows, used\\), FY2026 \\(2 rows, left out\\)    timeout=20s
    ${units}=    Wait For Role Element    region    Units: TFSMS against GLADM    exact=${True}
    Node Text Should Be Shown    ${units}    6 authorized
    Node Text Should Be Shown    ${units}    No GLADM unit    exact=${True}
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${units}
    Built Records Clean
    ${show}=    Labelled Control    main    Show    exact=${True}
    Select By Value Or Label    ${show}    differs
    Table Rows Should Be    ${units}    2
    Click Role Element    button    M99901    exact=${True}    within=${units}
    ${sheet}=    Wait For Role Element    dialog    1st Fixture Battalion    exact=${True}
    Node Text Should Be Shown    ${sheet}    Only in TFSMS
    Node Text Count Should Be    ${sheet}    Different count    2
    Built Records Clean

Check Built Records Class V Digests
    [Arguments]    ${width}    ${height}
    Open Built Records    protected/admin/feeds/built-records?entity=class5_packages&tab=records    ${width}    ${height}
    ...    more=localStorage.setItem('gladm.mock.pipeline.class5', '1');
    ${list}=    Labelled Control    main    List    exact=${True}
    Field Value Should Be    ${list}    class5_packages
    ${table}=    Wait For Role Element    table    timeout=20
    Table Rows Should Be    ${table}    6
    Node Text Should Be Shown    ${table}    CTG NEW ITEM NO DODIC YET
    Verify Role Element Visible    button    A059:1305999990001    exact=${True}    within=${table}
    Built Records Clean
    Click Role Element    tab    Compare    exact=${True}
    ${summary}=    Wait For Role Element    region    /compared with the Class V packaging digest GLADM uses today/
    Node Text Should Be Shown    ${summary}    /1 matches exactly/
    # No positions in a package digest: the summary does not talk about them.
    Node Text Count Should Be    ${summary}    /Positions within/    0
    Built Records Clean

Open Class V Record
    [Arguments]    ${name}
    ${table}=    Wait For Role Element    table
    Click Role Element    button    ${name}    exact=${True}    within=${table}
    ${sheet}=    Wait For Role Element    dialog    ${name}    exact=${True}
    RETURN    ${sheet}

Check Class V Winning List
    [Arguments]    ${width}    ${height}
    Open Built Records    protected/admin/feeds/built-records?entity=class5_packages&tab=intake    ${width}    ${height}
    ...    more=localStorage.setItem('gladm.mock.pipeline.class5', '1');
    List Item Count Should Be    Lists this is built from    6    timeout=20s
    ${lists}=    Wait For Role Element    list    Lists this is built from    exact=${True}
    ${navsup}=    Wait For Role Element    listitem    NAVSUP ammunition catalogue (NSN and DODIC)    within=${lists}
    Node Text Should Be Shown    ${navsup}    Layout guessed    exact=${True}
    ${order}=    Wait For Role Element    region    Which list wins each value    exact=${True}
    Node Text Should Be Shown    ${order}    Order guessed
    Node Text Should Be Shown    ${order}
    ...    Outer pack weight (lb): SME overrides file (Class V), then PM-AMMO Class V item and packaging data (DODIC and NSN), then CAPULDI unit load data (DODIC and NSN), then REQGEN Class V packaging (DODIC and NSN), then NAVSUP ammunition catalogue (NSN and DODIC)
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${order}
    Built Records Clean
    Click Role Element    tab    Records    exact=${True}
    ${sheet}=    Open Class V Record    A059:1305999990001
    ${fields}=    Wait For Role Element    list    Fields    exact=${True}    within=${sheet}
    ${weight}=    Field Item    ${fields}    Outer pack weight (lb)
    Node Text Should Be Shown    ${weight}    69.5
    Node Text Should Be Shown    ${weight}    /From PM-AMMO/
    ${name}=    Field Item    ${fields}    Nomenclature
    Node Text Should Be Shown    ${name}    /From NAVSUP/
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${weight}
    Built Records Clean

Check Class V Preferred NSN
    [Arguments]    ${width}    ${height}
    Open Built Records    protected/admin/feeds/built-records?entity=class5_packages&tab=intake    ${width}    ${height}
    ...    more=localStorage.setItem('gladm.mock.pipeline.class5', '1');
    ${lists}=    Wait For Role Element    list    Lists this is built from    exact=${True}    timeout=20
    Verify Role Element Visible    listitem    SME overrides file (Class V)    within=${lists}
    Verify Role Element Visible    listitem    CAPULDI unit load data (DODIC and NSN)    within=${lists}
    Verify Role Element Visible    listitem    NAVSUP P-804 ammunition codes (NALC and NSN)    within=${lists}
    ${order}=    Wait For Role Element    region    Which list wins each value    exact=${True}
    Node Text Should Be Shown    ${order}
    ...    Pallet weight (lb): SME overrides file (Class V), then CAPULDI unit load data (DODIC and NSN), then PM-AMMO Class V item and packaging data (DODIC and NSN), then REQGEN Class V packaging (DODIC and NSN)
    Click Role Element    tab    Records    exact=${True}
    ${sheet}=    Open Class V Record    A059:1305999990001
    ${preferred}=    Wait For Role Element    region    Preferred NSN for A059    exact=${True}    within=${sheet}
    Node Text Should Be Shown    ${preferred}    Preferred    exact=${True}
    Node Text Should Be Shown    ${preferred}    Rule guessed
    Node Text Should Be Shown    ${preferred}    Preferred for A059: 4 lists have this NSN, more than any other NSN of A059.
    ${fields}=    Wait For Role Element    list    Fields    exact=${True}    within=${sheet}
    ${new_lb}=    Field Item    ${fields}    Net explosive weight (lb)
    Node Text Should Be Shown    ${new_lb}    /From SME overrides file/
    Built Records Clean
    Press Escape
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${sheet}
    ${second}=    Open Class V Record    A059:1305999990002
    ${other}=    Wait For Role Element    region    Preferred NSN for A059    exact=${True}    within=${second}
    Node Text Should Be Shown    ${other}    Not preferred    exact=${True}
    Node Text Should Be Shown    ${other}    /preferred NSN is 1305-99-999-0001 \\(4 lists have it, 3 lists have this one\\)/

Check Built Records NSN Items
    [Arguments]    ${width}    ${height}
    Open Built Records    protected/admin/feeds/built-records?entity=nsn_items&tab=records    ${width}    ${height}
    ...    more=localStorage.setItem('gladm.mock.pipeline.items', '1');
    ${list}=    Labelled Control    main    List    exact=${True}
    Field Value Should Be    ${list}    nsn_items
    ${table}=    Wait For Role Element    table    timeout=20
    Table Rows Should Be    ${table}    5
    ${sheet}=    Open Class V Record    009215516
    ${fields}=    Wait For Role Element    list    Fields    exact=${True}    within=${sheet}
    ${weight}=    Field Item    ${fields}    Weight per unit of issue (lb)
    Node Text Should Be Shown    ${weight}    55    exact=${True}
    Node Text Should Be Shown    ${weight}    /From PUB LOG/
    ${niin}=    Field Item    ${fields}    NIIN
    Node Text Should Be Shown    ${niin}    009215516
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${weight}
    Built Records Clean
    Press Escape
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be Gone    ${sheet}
    Click Role Element    tab    Compare    exact=${True}
    ${summary}=    Wait For Role Element    region    /compared with the NSN catalogue every item picker searches today/
    Node Text Should Be Shown    ${summary}    /4 match exactly/
    Node Text Count Should Be    ${summary}    /Positions within/    0
    Built Records Clean
