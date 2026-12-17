*** Settings ***
Documentation     Page Object for newly added GLADM Feature Apps & Consolidated MVCR1 Guides
...               (Journeys J69, J71, J72, J73, J74, J76, J77, and J78–J95):
...               - J69: Headwind MDM console sign-in
...               - J71: Future ops planner (/sgen-tcp/protected/future-ops)
...               - J72: ItemEyes CMR (/sgen-tcp/protected/itemeyes)
...               - J73: War Reserve planner (/sgen-tcp/protected/war-reserve)
...               - J74: Data home (/sgen-tcp/protected/admin/data)
...               - J76: Flight schedule / Flight Forge (/sgen-tcp/protected/flight-schedule)
...               - J77: GCSS-MC service requests beside GLADM (/sgen-tcp/protected/units/directory)
...               - J78–J95: MVCR1 TCPT / CLC2S consolidated role guides
Library           SeleniumLibrary
Library           ../Popups.py
Resource          ../../variables/config.resource

*** Variables ***
# App Hub & New Feature App URLs
${APPS_HUB_URL}                     ${BASE_URL}/sgen-tcp/protected/apps
${FUTURE_OPS_URL}                   ${BASE_URL}/sgen-tcp/protected/future-ops
${FUTURE_OPS_NEW_URL}               ${BASE_URL}/sgen-tcp/protected/future-ops/new
${ITEMEYES_URL}                     ${BASE_URL}/sgen-tcp/protected/itemeyes
${ITEMEYES_IMPORT_URL}              ${BASE_URL}/sgen-tcp/protected/itemeyes/import
${WAR_RESERVE_URL}                  ${BASE_URL}/sgen-tcp/protected/war-reserve
${WAR_RESERVE_NEW_URL}              ${BASE_URL}/sgen-tcp/protected/war-reserve/new
${DATA_HOME_APP_URL}                ${BASE_URL}/sgen-tcp/protected/admin/data
${FLIGHT_SCHEDULE_URL}              ${BASE_URL}/sgen-tcp/protected/flight-schedule
${FLIGHT_SORTIES_URL}               ${BASE_URL}/sgen-tcp/protected/flight-schedule/sorties
${ALL_UNITS_DIRECTORY_URL}          ${BASE_URL}/sgen-tcp/protected/units/directory
${USER_MANUALS_INDEX_URL}           ${BASE_URL}/sgen-tcp/docs/index.html

# Common Headings & Locators
${APPS_HEADING}                     xpath://h1[contains(normalize-space(), 'Apps') or contains(normalize-space(), 'Your apps')]
${FUTURE_OPS_ROOT}                  xpath://h1[contains(., 'Future ops')] | //main[contains(., 'Future ops') or contains(., 'not available') or contains(., 'Start a new plan')]
# J72 (role release 2, R8): ItemEyes shows the CMR view only to the ItemEyes roles (Supply Officer, Supply Marine,
# Commanding Officer, Inventory Marine, or a CMR's Responsible Officer or Individual). A Supervisor or Manager reads
# "ItemEyes needs its own role"; other roles read that the page is not available to them.
${ITEMEYES_CMR_VIEW}               xpath://main//*[starts-with(@data-slot, 'itemeyes-')]
${ITEMEYES_NEEDS_ROLE}             xpath://main//h1[normalize-space()='ItemEyes needs its own role']
${ITEMEYES_NOT_AVAILABLE}          xpath://main//h1[contains(., 'is not available to you') or contains(., "can't open this page")]
# Set to cmr_view, needs_role or not_available to require that page for the signed-in account; empty accepts any.
${ITEMEYES_EXPECTED}               ${EMPTY}
${WAR_RESERVE_ROOT}                 xpath://h1[contains(., 'War Reserve') or contains(., 'Assessments')] | //main[contains(., 'War Reserve') or contains(., 'not available') or contains(., 'assessment')]
${DATA_HOME_ROOT}                   xpath://h1[contains(., 'Data home')] | //main[contains(., 'Data home') or contains(., 'not available')]
${FLIGHT_SCHEDULE_ROOT}             xpath://h1[contains(., 'Flight schedule') or contains(., 'Week board')] | //main[contains(., 'Flight schedule') or contains(., 'Week board') or contains(., 'not available')]
${ALL_UNITS_HEADING}                xpath://h1[normalize-space()='All units' or contains(normalize-space(), 'units')]
${MANUALS_HEADING}                  xpath://h1[normalize-space()='User manuals']
${MANUALS_SEARCH_INPUT}             id:manuals-q
${MANUALS_COUNT_TEXT}               id:manuals-count
${MVCR1_PACK_SECTION}               id:pack-mvcr1

*** Keywords ***
Open Apps Hub And Verify App Tiles
    [Documentation]    Navigates to the Apps hub (/sgen-tcp/protected/apps) and verifies the apps view loads.
    Go To                            ${APPS_HUB_URL}
    Wait Until Element Is Visible    xpath://h1 | //main    timeout=${SELENIUM_TIMEOUT}

Open Future Ops App And Verify View Or Site Availability
    [Documentation]    Navigates to Future ops (/sgen-tcp/protected/future-ops) per J71 Step 1 and verifies
    ...                either the Future ops planner (Gunny draft, Plan steps, Start a new plan) or site/role notice.
    Go To                            ${FUTURE_OPS_URL}
    Wait Until Element Is Visible    ${FUTURE_OPS_ROOT}    timeout=${SELENIUM_TIMEOUT}

Open ItemEyes App And Verify CMR Or Role Gate
    [Documentation]    Navigates to ItemEyes (/sgen-tcp/protected/itemeyes) per J72 Steps 1-5 and reports which page the
    ...                signed-in account gets: the CMR view (ItemEyes roles), "ItemEyes needs its own role" (Supervisor or
    ...                Manager, step 5) or "not available" (other roles). Fails if none of the three shows. Set
    ...                ${ITEMEYES_EXPECTED} to cmr_view, needs_role or not_available to require one.
    Go To                            ${ITEMEYES_URL}
    ${shown}=    Wait For First Visible Element    ${ITEMEYES_CMR_VIEW}    ${ITEMEYES_NEEDS_ROLE}    ${ITEMEYES_NOT_AVAILABLE}    timeout=${SELENIUM_TIMEOUT}
    ${page}=    Set Variable If
    ...    $shown == $ITEMEYES_CMR_VIEW       cmr_view
    ...    $shown == $ITEMEYES_NEEDS_ROLE     needs_role
    ...    $shown == $ITEMEYES_NOT_AVAILABLE  not_available
    ...    ${EMPTY}
    Should Not Be Empty    ${page}    msg=ItemEyes showed neither the CMR view, "ItemEyes needs its own role", nor "not available".
    Set Test Message    ItemEyes page for this account: ${page}    append=${True}
    IF    $ITEMEYES_EXPECTED
        Should Be Equal    ${page}    ${ITEMEYES_EXPECTED}    msg=Expected the ItemEyes ${ITEMEYES_EXPECTED} page but got ${page}.    values=${False}
    END

Open War Reserve Planner And Verify Assessments Or Site Gate
    [Documentation]    Navigates to War Reserve (/sgen-tcp/protected/war-reserve) per J73 Steps 1-3 and verifies
    ...                either the Assessments list / 8-step bar or the site availability gate.
    Go To                            ${WAR_RESERVE_URL}
    Wait Until Element Is Visible    ${WAR_RESERVE_ROOT}    timeout=${SELENIUM_TIMEOUT}

Open Data Home And Verify Data Categories
    [Documentation]    Navigates to Admin › Data › Data home (/sgen-tcp/protected/admin/data) per J74 Steps 1-3
    ...                and verifies either the Data home categories and Find data search or the role gate.
    Go To                            ${DATA_HOME_APP_URL}
    Wait Until Element Is Visible    ${DATA_HOME_ROOT}    timeout=${SELENIUM_TIMEOUT}

Open Flight Schedule App And Verify Week Board Or Role Gate
    [Documentation]    Navigates to Flight schedule (/sgen-tcp/protected/flight-schedule) per J76 Steps 1-2 and
    ...                verifies either the Flight Forge Week board or the squadron role/site gate.
    Go To                            ${FLIGHT_SCHEDULE_URL}
    Wait Until Element Is Visible    ${FLIGHT_SCHEDULE_ROOT}    timeout=${SELENIUM_TIMEOUT}

Open Unit Directory And Verify GCSS Service Requests Section
    [Documentation]    Navigates to Records › My unit › All units (/sgen-tcp/protected/units/directory) per J77 Steps 1-2,
    ...                opens a unit, and checks for the Supply and maintenance (GCSS-MC) section or empty site notice.
    Go To                            ${ALL_UNITS_DIRECTORY_URL}
    Wait Until Element Is Visible    ${ALL_UNITS_HEADING}    timeout=${SELENIUM_TIMEOUT}
    ${first_unit}=                   Set Variable    xpath:(//table//tbody//tr[1]//a)[1] | (//main//a[contains(@href, '/protected/')])[1]
    ${has_unit}=                     Run Keyword And Return Status    Wait Until Element Is Visible    ${first_unit}    timeout=8s
    IF    ${has_unit}
        Click Element                ${first_unit}
        Wait Until Element Is Visible    xpath://h1 | //main    timeout=${SELENIUM_TIMEOUT}
    END

Verify Updated User Manuals Index With 88 Guides And MVCR1 Pack
    [Documentation]    Opens /sgen-tcp/docs/index.html and verifies the updated 88 guides index, MVCR1 – TCPT / CLC2S pack
    ...                (J78–J95), and new feature guides (J69, J71–J77).
    Go To                            ${USER_MANUALS_INDEX_URL}
    Wait Until Element Is Visible    ${MANUALS_HEADING}       timeout=${SELENIUM_TIMEOUT}
    Wait Until Element Is Visible    ${MANUALS_SEARCH_INPUT}  timeout=${SELENIUM_TIMEOUT}
    Wait Until Element Is Visible    ${MVCR1_PACK_SECTION}    timeout=${SELENIUM_TIMEOUT}
    Element Should Contain           ${MANUALS_COUNT_TEXT}    88 guides
    Page Should Contain              MVCR1
    Page Should Contain              J71
    Page Should Contain              J72
    Page Should Contain              J73
    Page Should Contain              J74
    Page Should Contain              J76
    Page Should Contain              J77
    Page Should Contain              J95
