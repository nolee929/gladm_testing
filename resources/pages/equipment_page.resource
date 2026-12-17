*** Settings ***
Documentation     Page Object Model for GLADM Equipment, Vehicle Profiles, TAMCNs, and Models Catalog (J03).
Library           SeleniumLibrary
Resource          ../../variables/config.resource

*** Variables ***
# Equipment List & Filters (J03 Steps 1-3, 12-13)
${EQUIPMENT_HEADING}                xpath://h1[normalize-space()='Equipment']
${ADD_VEHICLE_BUTTON}               xpath://a[contains(., 'Add vehicle')] | //button[contains(., 'Add vehicle')]
${REMOVED_EQUIPMENT_LINK}           xpath://a[normalize-space()='Removed equipment']
${EQUIPMENT_SEARCH_INPUT}           xpath://form[@role='search']//input | //input[@type='search']
${EQUIPMENT_SEARCH_BUTTON}          xpath://form[@role='search']//button[@type='submit'] | //button[normalize-space()='Search']
${EQUIPMENT_MORE_FILTERS_BUTTON}    xpath://button[starts-with(normalize-space(), 'More filters')]
${EQUIPMENT_CLEAR_FILTERS_BUTTON}   xpath://button[normalize-space()='Clear filters']
${EQUIPMENT_SHOW_REMOVED_CHECKBOX}  xpath://label[contains(., 'Show removed')]
${EQUIPMENT_EXPORT_BUTTON}          xpath://button[normalize-space()='Export']

# Add Vehicle Form (J03 Steps 8-9)
${ADD_VEHICLE_HEADING}              xpath://h1[normalize-space()='Add a vehicle']
${NEW_VEHICLE_MODEL_INPUT}          xpath://input[@id='new-vehicle-model' or @id='new-vehicle-model-input'] | //label[contains(., 'Model')]/following::input[1]
${NEW_VEHICLE_SERIAL_INPUT}         id:new-vehicle-serialNumber
${NEW_VEHICLE_PLATE_INPUT}          id:new-vehicle-licensePlate
${NEW_VEHICLE_RFID_INPUT}           id:new-vehicle-rfid
${NEW_VEHICLE_RADIO_INPUT}          id:new-vehicle-radioSerialNumber
${NEW_VEHICLE_TRACKER_INPUT}        id:new-vehicle-trackUid
${ADD_VEHICLE_SUBMIT_BUTTON}        xpath://button[@type='submit' and normalize-space()='Add vehicle']
${ADD_AND_START_ANOTHER_BUTTON}     xpath://button[normalize-space()='Add and start another']

# Vehicle Profile & Tabs (J03 Steps 4-7, 10-11)
${VEHICLE_TAB_PROFILE}              xpath://*[@role='tab'][normalize-space()='Overview' or normalize-space()='Profile']
${VEHICLE_TAB_CAPABILITIES}         xpath://*[@role='tab'][normalize-space()='Capabilities'] | //button[normalize-space()='Capabilities'] | //a[normalize-space()='Capabilities']
${VEHICLE_TAB_AVAILABILITY}         xpath://*[@role='tab'][normalize-space()='Availability']
${VEHICLE_TAB_GCSS}                 xpath://*[@role='tab'][contains(normalize-space(), 'Service requests')]
${VEHICLE_TAB_CBM}                  xpath://*[@role='tab'][contains(normalize-space(), 'Condition alerts')]
${VEHICLE_TAB_PAIRING}              xpath://*[@role='tab'][normalize-space()='Pairing']
${VEHICLE_TAB_HISTORY}              xpath://*[@role='tab'][normalize-space()='History']
${VEHICLE_EDIT_BUTTON}              xpath://button[normalize-space()='Edit']
${VEHICLE_REMOVE_BUTTON}            xpath://button[normalize-space()='Remove']

# Catalog: TAMCNs, Models, Model Capabilities, VMCs (J03 Steps 18-25, 28)
${TAMCNS_HEADING}                   xpath://h1[normalize-space()='TAMCNs']
${FIND_TAMCN_INPUT}                 xpath://div[@role='search' and @aria-label='TAMCNs']//input | //label[contains(., 'Find a TAMCN')]/following::input[1]
${CAPACITY_BY_TAMCN_LINK}           xpath://a[contains(normalize-space(), 'In your unit (capacity by TAMCN)')]
${MODELS_HEADING}                   xpath://h1[normalize-space()='Models']
${ADD_MODEL_BUTTON}                 xpath://a[contains(., 'Add a model')] | //button[contains(., 'Add a model')]
${MODELS_COLUMNS_BUTTON}            xpath://button[normalize-space()='Columns' or contains(., 'Columns')]
${MODELS_COMPARE_CHECKBOX}          xpath:(//input[@type='checkbox' and contains(@aria-label, 'Compare')])[1] | (//table//input[@type='checkbox'])[1]
${MODELS_COMPARE_HEADING}           xpath://h1[contains(normalize-space(), 'Compare models')]
${ADD_MODEL_HEADING}                xpath://h1[normalize-space()='Add a model']
${ADD_MODEL_SAVE_BUTTON}            xpath://button[@type='submit' and normalize-space()='Add'] | //button[normalize-space()='Add']
${MODEL_CAPABILITIES_HEADING}       xpath://h1[normalize-space()='Model capabilities']
${ONLY_UNIT_DIFFERS_CHECKBOX}       xpath://label[contains(., 'Only where your unit differs from the system')]
${VMC_HEADING}                      xpath://h1[normalize-space()='Valid model combinations']
${VMC_READ_ONLY_NOTE}               css:[data-testid="vmc-read-only"]
# 4 Dec 2026 (feedback #1290, #1182): Compare models from the Equipment list, the where-to-tick line on Models,
# and the vehicle tab row (one row, pinned) with Overview's Jump to bar under it.
${COMPARE_MODELS_LINK}              xpath://main//a[normalize-space()='Compare models']
${COMPARE_HINT}                     css:[data-testid="compare-hint"]
${COMPARE_HINT_BUTTON}              xpath://*[@data-testid='compare-hint']//button[normalize-space()='Compare']
${VEHICLE_TAB_ROW}                  css:[data-slot="vehicle-tabs"]
# The first model's Compare box in the Compare column (a role=checkbox button; its label is screen-reader only).
${MODELS_FIRST_COMPARE_BOX}         xpath:(//main//table//*[@role='checkbox'][not(@disabled)])[1]

*** Keywords ***
Navigate To Equipment List
    [Documentation]    Navigates directly to the Equipment list (/sgen-tcp/protected/records/equipment) and waits for the heading (J03 Step 1).
    Go To                            ${BASE_URL}/sgen-tcp/protected/records/equipment
    Wait Until Element Is Visible    ${EQUIPMENT_HEADING}    timeout=20s

Open First Vehicle From Equipment List
    [Documentation]    Clicks the first vehicle serial link in the Equipment list table and waits for the 7 profile tabs (J03 Step 4).
    ${first_vehicle}=                Set Variable    xpath:(//table//tbody//tr[1]//a)[1] | (//a[contains(@href, '/protected/records/equipment/') and not(contains(@href, '/new')) and not(contains(@href, '/removed'))])[1]
    Wait Until Element Is Visible    ${first_vehicle}    timeout=15s
    Click Element                    ${first_vehicle}
    Wait Until Element Is Visible    ${VEHICLE_TAB_PROFILE}    timeout=15s

Verify All Seven Vehicle Profile Tabs
    [Documentation]    Verifies that all tabs on a vehicle profile page are visible and switches through Overview/Capabilities, GCSS, Pairing, and History (J03 Steps 4-6, 10).
    Element Should Be Visible        ${VEHICLE_TAB_PROFILE}
    Element Should Be Visible        ${VEHICLE_TAB_CAPABILITIES}
    Element Should Be Visible        ${VEHICLE_TAB_AVAILABILITY}
    Element Should Be Visible        ${VEHICLE_TAB_GCSS}
    Element Should Be Visible        ${VEHICLE_TAB_CBM}
    Element Should Be Visible        ${VEHICLE_TAB_PAIRING}
    Element Should Be Visible        ${VEHICLE_TAB_HISTORY}
    Wait Until Page Contains         What it can carry
    Click Element                    ${VEHICLE_TAB_GCSS}
    Wait Until Page Contains         GCSS
    Click Element                    ${VEHICLE_TAB_PAIRING}
    Wait Until Page Contains         prime mover
    Click Element                    ${VEHICLE_TAB_PROFILE}

Navigate To TAMCN Catalog
    [Documentation]    Opens Equipment › Catalog › TAMCNs (/sgen-tcp/protected/records/catalog/tamcns) (J03 Step 18, Step 35).
    Go To                            ${BASE_URL}/sgen-tcp/protected/records/catalog/tamcns
    Wait Until Element Is Visible    ${TAMCNS_HEADING}    timeout=20s

Navigate To Models Catalog
    [Documentation]    Opens Equipment › Catalog › Models (/sgen-tcp/protected/records/catalog/models) (J03 Step 19).
    Go To                            ${BASE_URL}/sgen-tcp/protected/records/catalog/models
    Wait Until Element Is Visible    ${MODELS_HEADING}    timeout=20s

Navigate To Add Model Page
    [Documentation]    Opens the Add a model page (/sgen-tcp/protected/records/catalog/models/new) (J03 Step 21).
    Go To                            ${BASE_URL}/sgen-tcp/protected/records/catalog/models/new
    Wait Until Element Is Visible    ${ADD_MODEL_HEADING}    timeout=20s

Navigate To Model Capabilities Page
    [Documentation]    Opens Equipment › Catalog › Model capabilities (/sgen-tcp/protected/records/catalog/capabilities) (J03 Step 25).
    Go To                            ${BASE_URL}/sgen-tcp/protected/records/catalog/capabilities
    Wait Until Element Is Visible    ${MODEL_CAPABILITIES_HEADING}    timeout=20s

Verify Models Columns Picker And Compare View
    [Documentation]    Verifies the Columns picker on Models (J03 Step 53) and the Compare models side-by-side page (J03 Step 52).
    Navigate To Models Catalog
    Wait Until Element Is Visible    ${MODELS_COLUMNS_BUTTON}    timeout=15s
    Click Element                    ${MODELS_COLUMNS_BUTTON}
    Wait Until Page Contains         Passengers on road
    Press Keys                       NONE    ESCAPE
    Go To                            ${BASE_URL}/sgen-tcp/protected/records/catalog/models/compare
    Wait Until Element Is Visible    xpath://h1 | //main    timeout=15s

Verify Vehicle Tabs On One Row
    [Documentation]    J03 Step 4 (4 Dec, feedback #1182): every vehicle tab sits on the first tab's row, none scrolls
    ...                out of the row, and the phone's Vehicle record picker is hidden at this width.
    Wait Until Element Is Visible    ${VEHICLE_TAB_HISTORY}    timeout=15s
    ${rows}=    Execute Javascript
    ...    const tabs = [...document.querySelectorAll('[data-slot="vehicle-tabs"] [role=tab]')];
    ...    return [tabs.length, new Set(tabs.map((t) => Math.round(t.getBoundingClientRect().y))).size];
    Should Be True    ${rows}[0] >= 6    Only ${rows}[0] vehicle tabs were found.
    Should Be Equal As Integers    ${rows}[1]    1    The vehicle tabs take ${rows}[1] rows.
    ${picker}=    Execute Javascript
    ...    return [...document.querySelectorAll('[data-slot="vehicle-tabs"] select')].some((e) => e.getClientRects().length > 0);
    Should Not Be True    ${picker}    The Vehicle record picker shows beside the tabs.

Verify Vehicle Tabs Stay Pinned With Jump To Under Them
    [Documentation]    J03 Step 4 (4 Dec, feedback #1182): scrolled to the bottom, the tab row is at the top of the
    ...                scrolling area and Overview's Jump to bar sits right under it.
    Wait Until Element Is Visible    xpath://*[@role='group' and @aria-label="The vehicle's overview"]    timeout=20s
    Execute Javascript    const m = document.querySelector('main'); m.scrollTop = m.scrollHeight;
    Wait Until Keyword Succeeds    10s    250ms    Vehicle Tabs Should Be Pinned At The Top

Vehicle Tabs Should Be Pinned At The Top
    ${gap}=    Execute Javascript
    ...    const main = document.querySelector('main').getBoundingClientRect(); const bar = document.querySelector('[data-slot="vehicle-tabs"]').getBoundingClientRect();
    ...    const jump = document.querySelector('[role=group][aria-label="The vehicle\\'s overview"]').getBoundingClientRect();
    ...    return [Math.round(bar.top - main.top), Math.round(jump.top) - Math.round(bar.top + bar.height), document.querySelector('main').scrollTop];
    Should Be True    ${gap}[2] > 0    The vehicle page did not scroll, so pinning cannot be seen.
    Should Be True    ${gap}[0] == 0    The vehicle tabs are not pinned at the top of the scrolling area (${gap}[0] px below it).
    Should Be True    abs(${gap}[1]) <= 1    Jump to is not directly under the tabs (${gap}[1] px).

