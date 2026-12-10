*** Settings ***
Documentation     Page Object for the role-based journey guides (J37, J79–J94) that string together pages from older journeys.
...               Every check is read-only: it opens a page and looks; it never submits, saves, approves, dispatches,
...               starts tracking or edits anything, and never uses fixture records.
...               Pages that need a role the signed-in account may lack are opened with Open Guide Page, which SKIPS the
...               test (with the reason) when GLADM shows its access-denied page, instead of passing on the refusal.
Library           SeleniumLibrary
Library           ../Popups.py
Resource          ../../variables/config.resource

*** Variables ***
${RG_APP}                           ${BASE_URL}/sgen-tcp/protected
${RG_ACCESS_DENIED}                 xpath://h1[contains(., 'is not available to you') or contains(., "can't open this page")]

# Requests (J79, J80, J82, J85, J86)
${RG_REQUESTS_H1}                   xpath://h1[normalize-space()='Requests']
${RG_BIN_INBOX}                     xpath://button[@role='radio'][starts-with(normalize-space(), 'Inbox')]
${RG_BIN_ALL}                       xpath://button[@role='radio'][@aria-label='All bins']
${RG_BIN_SUPPORTING}                xpath://button[@role='radio'][starts-with(normalize-space(), 'Supporting')]
${RG_BIN_WAITING_FOR_MY_REVIEW}     xpath://button[@role='radio'][starts-with(normalize-space(), 'Waiting for my review')]
${RG_BIN_MADE_BY_ME_SELECTED}       xpath://button[@role='radio'][starts-with(@aria-label, 'Made by me')][@aria-checked='true']
${RG_INCLUDE_GTOS_SWITCH}           xpath://*[@data-slot='switch-field'][.//*[normalize-space()='Include GTOs']]//*[@role='switch']
${RG_INCLUDE_GTOS_ON}               xpath://*[@data-slot='switch-field'][.//*[normalize-space()='Include GTOs']]//*[@role='switch'][@aria-checked='true']
${RG_INCLUDE_GTOS_NOTE}             xpath://*[contains(., 'List GTRs and GTOs together; Export writes both to one spreadsheet.')][not(*[contains(., 'List GTRs and GTOs together')])]
${RG_OPEN_GTR_REVIEW_LINK}          xpath://a[normalize-space()='open GTR review']
${RG_NEW_REQUEST_H1}                xpath://h1[normalize-space()='New TMR' or normalize-space()='New GTR' or normalize-space()='New request']
${RG_WIZARD_HEADING}                css:[data-testid="wizard-heading"]
${RG_WIZARD_STEPS_NAV}              xpath://nav[@aria-label='Steps']
${RG_WIZARD_STEP_CONVOY}            xpath://nav[@aria-label='Steps']//button[contains(., 'Convoy')]
${RG_WIZARD_STEP_ROUTE}             xpath://nav[@aria-label='Steps']//button[contains(., 'Route')]
${RG_REQUEST_BOARD_H1}              xpath://h1[normalize-space()='Request board']
${RG_BOARD_LIST_LINK}               xpath://a[normalize-space()='List']
${RG_BOARD_WINDOW_30_DAYS}          xpath://*[@aria-labelledby='board-window-label']//button[@role='radio'][normalize-space()='30 days']
${RG_GTR_TRACKER_H1}                xpath://h1[normalize-space()='GTR tracker']
${RG_GTR_TRACKER_REFRESH}           xpath://button[normalize-space()='Refresh']
${RG_GTR_TRACKER_LIST_OR_EMPTY}     xpath://ul[@aria-label='GTRs'] | //*[normalize-space()='No GTRs here']
${RG_GTR_NOTICES_H1}                xpath://h1[normalize-space()='GTR notices']
${RG_GTR_NOTICES_SEARCH}            xpath://*[@role='search'][@aria-label='Search GTR notices']
${RG_LSR_SEARCH_INPUT}              xpath://*[@role='search'][@aria-label='Search LSRs']//input
${RG_GTR_REVIEW_H1}                 xpath://h1[normalize-space()='GTR review']
${RG_REVIEW_STAGES}                 xpath://*[@role='radiogroup'][@aria-label='Review stage']

# Missions, dispatch, capacity, reports (J82, J84, J86)
${RG_MISSIONS_H1}                   xpath://h1[normalize-space()='Missions']
${RG_MISSIONS_INBOX_NOTE}           xpath://p[contains(., 'The Inbox counts reviewed TMRs waiting for a mission')]
${RG_MISSIONS_BIN_AWAITING}         xpath://*[@role='radio' or @role='tab'][starts-with(normalize-space(), 'Awaiting approval')]
${RG_MISSION_STATUS_SELECT}         xpath://label[normalize-space()='Status']/following::select[1]
${RG_DAILY_MASTER_LOG_H1}           xpath://h1[normalize-space()='Daily Master Log']
${RG_DISPATCH_DAY_INPUT}            id:dispatch-day
${RG_MASTER_LOG_H1}                 xpath://h1[normalize-space()='Master log']
${RG_MASTER_LOG_REVIEW_SELECTED}    xpath://*[@role='tablist'][@aria-label='Master log']//*[@role='tab'][normalize-space()='Review'][@aria-selected='true']
${RG_REVIEW_SHOW_WAITING}           xpath://label[normalize-space()='Show']/following::select[1]/option[normalize-space()='Waiting for review']
${RG_CAPACITY_VIEWS}                xpath://*[@role='tablist'][@aria-label='Capacity views']
${RG_CAPACITY_HEADLINE}             css:[data-slot="capacity-headline"]
${RG_CAPACITY_SCOPE_BAR}            css:[data-slot="scope-bar"]
${RG_REPORT_LIBRARY_H1}             xpath://h1[normalize-space()='Report library']
${RG_REPORT_LIBRARY_INTRO}          xpath://p[contains(., 'Every report you can run, in one place.')]
${RG_DATA_SUMMARY_H1}               xpath://h1[starts-with(normalize-space(), 'Data summary')]

# People, licenses, unit (J83, J84, J92)
${RG_PERSON_TAB_AVAILABILITY}       xpath://*[@role='tab'][normalize-space()='Availability']
${RG_PERSON_AVAILABILITY_NOTE}      xpath://*[contains(., 'Days are Zulu. With no entry for a day')][not(*[contains(., 'Days are Zulu. With no entry for a day')])]
${RG_DRIVER_AVAILABILITY_HEADING}   xpath://*[@id='availability-heading'][contains(., 'Driver availability')]
${RG_PERSONNEL_AVAIL_LIST_H1}       xpath://h1[normalize-space()='Personnel availability list']
${RG_LICENSED_FOR}                  xpath://label[contains(., 'Licensed for')]
${RG_FULLY_AVAILABLE}               xpath://label[contains(., 'Fully available on every day')]
${RG_EXPIRED_LICENSES_H1}           xpath://h1[normalize-space()='Expired licenses']
${RG_EXPIRED_ALREADY}               xpath://*[@role='radio'][normalize-space()='Already expired']
${RG_EXPIRED_90_DAYS}               xpath://*[@role='radio'][normalize-space()='Due in 90 days']
${RG_EXPIRED_RESULT}                xpath://h2[normalize-space()='Vehicle licenses'] | //*[normalize-space()='Nothing for these filters']
${RG_CAPACITY_TRUCKS_AVAILABLE}     xpath://*[normalize-space()='Trucks available']
${RG_CAPACITY_DOWN_FOR_MAINT}       xpath://*[normalize-space()='Down for maintenance']
${RG_CAPACITY_NO_DRIVER}            xpath://*[normalize-space()='Trucks with no driver']
${RG_UNIT_SETTINGS_H1}              xpath://h1[normalize-space()='Unit settings']
${RG_UNIT_SETTINGS_PROFILE}         xpath://h2[normalize-space()='Profile']
${RG_UNIT_TIME_ZONE_FORM}           css:form[aria-label="Unit time zone"]
${RG_UNIT_TMR_POLICIES}             xpath://h2[normalize-space()='TMR policies']
${RG_UNIT_USERS_H1}                 xpath://h1[normalize-space()='Unit users']
${RG_UNITS_ABOVE_NAV}               css:nav[aria-label="Units above"]
${RG_FIND_A_UNIT}                   xpath://label[contains(., 'Find a unit')] | //input[@aria-label='Find a unit' or @placeholder='Find a unit']
${RG_TOE_VIEWS_OR_NONE}             xpath://*[@role='tablist'][@aria-label='T/O&E views'] | //*[starts-with(normalize-space(), 'No T/O&E for')]
${RG_ALL_UNITS_H1}                  xpath://h1[normalize-space()='All units']
${RG_TREE_VIEW_CHECKED}             xpath://*[@role='radiogroup'][@aria-label='Show units as']//*[@role='radio'][normalize-space()='Tree'][@aria-checked='true']
${RG_OPEN_ALL_BUTTON}               xpath://button[normalize-space()='Open all']
${RG_IMPORT_PERSONNEL_H1}           xpath://h1[normalize-space()='Import personnel']
${RG_IMPORT_TEMPLATE_H2}            xpath://h2[normalize-space()='1. Get the template']
${RG_ADMIN_USERS_H1}                xpath://h1[normalize-space()='Users']
${RG_ADMIN_UNITS_H1}                xpath://h1[normalize-space()='Units']
${RG_MERGE_UNITS_TAB}               xpath://*[@role='tab'][normalize-space()='Merge units']
${RG_TRIAGE_FEEDBACK_H1}            xpath://h1[normalize-space()='Triage feedback']

# Safety (J88)
${RG_MISHAPS_H1}                    xpath://h1[normalize-space()='Mishaps']
${RG_MISHAPS_INTRO}                 xpath://*[normalize-space()='Mishap reports for your unit and the units below it.']
${RG_CITATIONS_H1}                  xpath://h1[normalize-space()='Citations']
${RG_ARCHIVED_CITATIONS_H1}         xpath://h1[normalize-space()='Archived citations']
${RG_CITATIONS_WHICH}               xpath://*[@role='radiogroup'][@aria-label='Which citations']
${RG_CITATIONS_ARCHIVED_SELECTED}   xpath://*[@role='radiogroup'][@aria-label='Which citations']//*[@role='radio'][normalize-space()='Archived'][@aria-checked='true']

# Live tracking, utilities, system, testing (J37, J90, J91, J93, J94)
${RG_TEST_DATA_H1}                  xpath://h1[normalize-space()='Test data']
${RG_MOVING_CONVOYS_OR_OFF}         xpath://h3[@id='scenario-moving-convoys'] | //*[normalize-space()='Test data is off for this site']
${RG_MOVING_NOW}                    css:[data-slot="moving-now"]
${RG_TRACKED_ASSETS}                xpath://section[@aria-label='Tracked assets']
${RG_UT_REQUEST_BINS}               xpath://div[@role='group'][@aria-label='Show']
${RG_UT_NEEDS_ME_FIRST}             xpath://div[@role='group'][@aria-label='Show']//button[starts-with(normalize-space(), 'Needs me first')]
${RG_UT_ASK_LINK}                   xpath://a[normalize-space()='Ask for utilities support']
${RG_UT_REQUEST_FIND}               css:[data-testid="ut-request-find"]
${RG_UT_MADE_BY_ME}                 css:[data-testid="ut-made-by-me"]
${RG_UT_ASK_H1}                     xpath://h1[normalize-space()='Ask for utilities support']
${RG_UT_WHEN_WHERE}                 xpath://section[@aria-label='When and where']
${RG_UT_NEXT_WHAT_YOU_NEED}         xpath://button[normalize-space()='Next: what you need']
${RG_UT_HOME_SUMMARY}               css:[data-testid="ut-summary"]
${RG_UT_HOME_FIND}                  css:[data-testid="ut-home-find"]
${RG_UT_HOME_CALCULATORS}           css:[data-testid="ut-section-calculators"]
${RG_UT_HOME_LICENCE_WATCH}         css:[data-testid="ut-section-licences"]
${RG_UT_HOME_BOARD}                 css:[data-testid="ut-home-board"]
${RG_UT_POSTURE_H1}                 xpath://h1[starts-with(normalize-space(), 'Utilities posture')]
${RG_UT_POSTURE_SCOPE_OR_NOTE}      xpath://*[@role='group'][@aria-label='Whose posture'] | //*[contains(., 'This report is for the Utilities Chief and the S-4')][not(*[contains(., 'This report is for the Utilities Chief and the S-4')])]
${RG_SYSTEM_HEALTH_H1}              xpath://h1[normalize-space()='System health']
${RG_SYSTEM_HEALTH_OVERALL}         css:[data-slot="overall"][role="status"]
# Admin > System is current: the rail's System button, or the System pages tab bar's Health link (simplified menu flag on).
${RG_SYSTEM_TABS_HEALTH}            xpath://*[@data-slot='rail']//button[@data-section='adminSystem'][@aria-current='true'] | //nav[@data-slot='section-tabs'][@aria-label='System pages']//a[normalize-space()='Health']
${RG_SYSTEM_HEALTH_JOBS}            xpath://h2[@id='health-jobs']
${RG_AUDIT_LOG_H1}                  xpath://h1[normalize-space()='Audit log']
${RG_LOGS_TOOLBAR}                  css:[data-slot="logs-toolbar"]
${RG_EXPORT_CSV_BUTTON}             xpath://button[normalize-space()='Export CSV']
${RG_SYSTEM_EVENTS_HEADING}         xpath://h1[normalize-space()='System events'] | //*[@data-slot='section-page-title'][normalize-space()='System events']
${RG_TEST_AS_MENU_ENTRY}            css:[data-slot="test-as-menu"]
${RG_TEST_AS_BANNER}                css:[data-slot="test-as-banner"]
${RG_TEST_SESSIONS_H1}              xpath://h1[normalize-space()='Test sessions']
${RG_MY_TESTING_H1}                 xpath://h1[normalize-space()='My testing']
${RG_LEAD_DASHBOARD_H1}             xpath://h1[normalize-space()='Lead dashboard']

*** Keywords ***
Open Guide Page
    [Documentation]    Opens ${RG_APP}/${path} and waits for ${page_locator} or GLADM's access-denied page.
    ...                Skips the test (naming ${page_name}) when the page is refused, because the signed-in account
    ...                lacks the role; fails when neither shows.
    [Arguments]    ${path}    ${page_locator}    ${page_name}
    Go To    ${RG_APP}/${path}
    ${shown}=    Wait For First Visible Element    ${page_locator}    ${RG_ACCESS_DENIED}    timeout=${SELENIUM_TIMEOUT}
    IF    $shown is None
        Fail    ${page_name} did not load: neither the page nor GLADM's access-denied page showed.
    END
    IF    $shown == $RG_ACCESS_DENIED
        Skip    ${page_name} is refused for this account: it lacks the role this journey step needs.
    END

Note If Visible
    [Documentation]    Records in the test message whether ${locator} (a role- or data-dependent element) is showing,
    ...                without failing the test.
    [Arguments]    ${locator}    ${label}
    ${seen}=    Any Element Is Visible    ${locator}
    ${state}=    Set Variable If    ${seen}    shown    not shown for this account or data
    Set Test Message    ${label}: ${state}.    append=${True}
    RETURN    ${seen}

Type Should Be Selected
    [Documentation]    Checks the Requests list's Type control has ${type} (TMR, GTR or LSR) selected.
    [Arguments]    ${type}
    Wait Until Element Is Visible
    ...    xpath://*[@aria-label='Type']//*[@role='radio'][normalize-space()='${type}'][@aria-checked='true']
    ...    timeout=${SELENIUM_TIMEOUT}

Search Form Should Be Visible
    [Documentation]    Checks the Requests list's search landmark for ${type} ("Search TMRs", "Search LSRs") is visible.
    [Arguments]    ${type}
    Wait Until Element Is Visible    xpath://*[@role='search'][@aria-label='Search ${type}s']    timeout=${SELENIUM_TIMEOUT}
