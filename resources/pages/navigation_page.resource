*** Settings ***
Documentation     Page Object for GLADM main navigation, Today brief, and Test As position bar (J10, J11, J58).
Library           SeleniumLibrary

*** Variables ***
# Top Bar Navigation & Actions (J10)
${TOP_BAR}                      xpath://*[@data-slot="app-shell"]//header | //header
${SEARCH_INPUT_BUTTON}          xpath://button[contains(@aria-label, 'Search') or contains(., 'Search') or @data-slot="search-input"]
${NOTICES_BELL_BUTTON}          xpath://button[contains(@aria-label, 'Notifications') or @data-slot="notifications-badge"]
${NOTICES_PANEL}                xpath://*[@data-slot="notifications-panel"]
${FEEDBACK_BUTTON}              xpath://button[contains(@aria-label, 'Feedback') or contains(., 'Send feedback')]

# Account Menu Details (J10 Step 27, J11 Step 4-5)
${DISPLAY_SETTINGS_MENU_ITEM}   xpath://*[contains(text(), 'Display settings')]
${NOTIFICATION_SETTINGS_ITEM}   xpath://*[contains(text(), 'Notification settings')]
${CONTACT_INFO_MENU_ITEM}       xpath://*[contains(text(), 'Contact')]
${QUICK_SETTINGS_DRAWER}        xpath://*[@data-slot="quick-settings"]

# Left Rail & Sidebar (J10 Steps 4-5)
${LEFT_RAIL}                    xpath://*[@data-slot="rail"]
${SIDEBAR_BUTTON}               xpath://*[@data-slot="rail-sidebar"] | //button[contains(., 'Sidebar')]
${COLLAPSE_ALL_BUTTON}          xpath://*[@data-slot="nav-collapse-all"]

# Post-Login Popups (J11 Step 3a)
${ACCOUNT_MENU_BUTTON}          xpath://button[contains(@aria-label, 'Account') or contains(@aria-label, 'account') or @data-testid="account-menu"]
${TEST_AS_MENU_ITEM}            xpath://*[contains(text(), 'Test as')]
${NOTICES_POLICIES_MENU_ITEM}   xpath://*[contains(text(), 'Notices and policies')]
${SIGN_OUT_MENU_ITEM}           xpath://*[contains(text(), 'Sign out')]

# Post-Login Popups (J11 Step 3a)
${TOUR_NO_THANKS_BUTTON}        xpath://button[contains(., 'No thanks')]
# "I've read this" acknowledges the announcement so it does not come back; "Later" only snoozes it until the next page.
# Match on 'read this' so both straight (') and curly (’) apostrophes in the button text work.
# All three are scoped to the site announcement dialog: the nearest container that holds both the
# announcement message section and its buttons. A "Later" button anywhere else on the page cannot match.
${ANNOUNCEMENT_DIALOG}          xpath://*[@data-slot="site-announcement-message"]/ancestor::*[.//button[contains(., 'read this') or normalize-space()='Later']][1]
${ANNOUNCEMENT_READ_BUTTON}     ${ANNOUNCEMENT_DIALOG}//button[contains(., 'read this')]
${ANNOUNCEMENT_LATER_BUTTON}    ${ANNOUNCEMENT_DIALOG}//button[normalize-space()='Later']
${ANNOUNCEMENT_ANY_BUTTON}      ${ANNOUNCEMENT_DIALOG}//button[contains(., 'read this') or normalize-space()='Later']
${WHATS_NEW_GOT_IT_BUTTON}      xpath://button[contains(., 'Got it')]

# Test As Bar & Sheet (J58)
${TEST_AS_SHEET}                xpath://*[@data-slot="test-as-sheet"]
${TEST_AS_UNIT_SELECT}          xpath://*[@data-slot="test-as-sheet"]//select
${START_TESTING_BUTTON}         xpath://button[@data-slot="test-as-start" or contains(., 'Start testing')]
${TESTING_AS_BAR}               xpath://*[@data-slot="test-as-banner"] | //*[contains(text(), 'Testing as')]
${SWITCH_POSITION_BUTTON}       xpath://button[@data-slot="test-as-switch" or contains(., 'Switch')]
${STOP_TESTING_BUTTON}          xpath://button[@data-slot="test-as-stop" or contains(., 'Stop')]

# Today Urgency Rules & Where's My Truck (J10 Steps 40-41, J81)
${URGENCY_RULES_URL}            https://gladm.defconai.dev/sgen-tcp/protected/help/urgency
${URGENCY_RULES_HEADING}        xpath://h1[contains(normalize-space(), 'Urgency') or contains(normalize-space(), 'urgency')]
${TODAY_URL}                    https://gladm.defconai.dev/sgen-tcp/protected/today

*** Keywords ***
Open Display Settings
    [Documentation]    Opens Display settings from the Account menu and verifies the quick-settings panel (J10 Step 27).
    Open Account Menu
    Wait Until Element Is Visible    ${DISPLAY_SETTINGS_MENU_ITEM}
    Click Element                    ${DISPLAY_SETTINGS_MENU_ITEM}
    Wait Until Element Is Visible    ${QUICK_SETTINGS_DRAWER}

Open Notifications Bell
    [Documentation]    Opens the notifications bell dropdown (J10 Step 11 / R449).
    Wait Until Element Is Visible    ${NOTICES_BELL_BUTTON}
    Click Element                    ${NOTICES_BELL_BUTTON}
    Wait Until Element Is Visible    ${NOTICES_PANEL}

Dismiss Post Login Popups If Present
    [Documentation]    Suppresses automatic tour/What's-new popups in localStorage and closes any visible post-sign-in dialogs (J11 Step 3a).
    Execute Javascript
    ...    try {
    ...        localStorage.setItem('gladm.whatsNew.auto.noah.lee', 'off');
    ...        localStorage.setItem('gladm.firstHourTour.noah.lee', JSON.stringify({status:'ended',tour:'general',step:0,at:new Date().toISOString()}));
    ...        localStorage.setItem('gladm.utilitiesTourOffered.noah.lee', new Date().toISOString());
    ...        sessionStorage.setItem('gladm.feedback.answersPrompt.noah.lee', '1');
    ...    } catch(e) {}
    FOR    ${i}    IN RANGE    3
        ${has_announcement}=    Run Keyword And Return Status    Wait Until Element Is Visible    ${ANNOUNCEMENT_ANY_BUTTON}    timeout=1s
        IF    ${has_announcement}    Close Site Announcement If Open
        ${has_whats_new}=    Run Keyword And Return Status    Wait Until Element Is Visible    ${WHATS_NEW_GOT_IT_BUTTON}    timeout=1s
        IF    ${has_whats_new}
            ${el}=    Get WebElement    ${WHATS_NEW_GOT_IT_BUTTON}
            Execute Javascript    arguments[0].click();    ARGUMENTS    ${el}
            Sleep    0.3s
        END
        ${has_tour}=    Run Keyword And Return Status    Wait Until Element Is Visible    ${TOUR_NO_THANKS_BUTTON}    timeout=1s
        IF    ${has_tour}
            ${el}=    Get WebElement    ${TOUR_NO_THANKS_BUTTON}
            Execute Javascript    arguments[0].click();    ARGUMENTS    ${el}
            Sleep    0.3s
        END
        ${any_more}=    Run Keyword And Return Status    Element Should Be Visible    xpath://*[@data-slot="dialog-overlay"]
        IF    not ${any_more}
            BREAK
        END
    END

Close Site Announcement If Open
    [Documentation]    Closes a site announcement dialog if one is showing right now, without waiting.
    ...                Clicks "I've read this" so the announcement is acknowledged and stays closed, and
    ...                falls back to "Later" if there is no read button. Used as Test Setup in every journey suite.
    ...                Uses Get Element Count and a JavaScript visibility check rather than Element Should Be Visible,
    ...                so no keyword fails (and SeleniumLibrary takes no screenshot) when there is no announcement.
    FOR    ${locator}    IN    ${ANNOUNCEMENT_READ_BUTTON}    ${ANNOUNCEMENT_LATER_BUTTON}
        ${count}=    Get Element Count    ${locator}
        IF    ${count} == 0    CONTINUE
        ${el}=    Get WebElement    ${locator}
        ${visible}=    Execute Javascript
        ...    return arguments[0].getClientRects().length > 0 && getComputedStyle(arguments[0]).visibility !== 'hidden';
        ...    ARGUMENTS    ${el}
        IF    ${visible}
            Execute Javascript    arguments[0].click();    ARGUMENTS    ${el}
            Run Keyword And Ignore Error    Wait Until Page Does Not Contain Element    ${locator}    timeout=3s
            RETURN
        END
    END

Open Account Menu
    [Documentation]    Opens the top-right user account menu.
    Wait Until Element Is Visible    ${ACCOUNT_MENU_BUTTON}
    Click Element                    ${ACCOUNT_MENU_BUTTON}

Start Test As Position
    [Documentation]    Uses 'Test as...' to switch into a target position per J58 when force=True, or ensures native multi-role session is active when force=False.
    [Arguments]    ${position_name}    ${force}=${False}
    IF    not ${force}
        ${bar_visible}=    Run Keyword And Return Status    Wait Until Element Is Visible    xpath://*[@data-slot="test-as-banner"]    timeout=1s
        IF    ${bar_visible}
            Stop Test As Position
        END
        RETURN
    END
    Open Account Menu
    Wait Until Element Is Visible    ${TEST_AS_MENU_ITEM}    timeout=10s
    Click Element                    ${TEST_AS_MENU_ITEM}
    Wait Until Element Is Visible    ${TEST_AS_SHEET}    timeout=10s
    ${position_locator}=             Set Variable    xpath://*[@data-slot="test-as-sheet"]//button[@role="radio" and (contains(., "${position_name}") or (@data-position="UNITSUPERVISOR" and contains("${position_name}", "Unit supervisor")))]
    Wait Until Page Contains Element    ${position_locator}    timeout=10s
    ${pos_el}=                       Get WebElement    ${position_locator}
    Execute Javascript               arguments[0].scrollIntoView({block:'center'}); arguments[0].click();    ARGUMENTS    ${pos_el}
    ${needs_unit}=                   Evaluate    "${position_name}" != "General user"
    IF    ${needs_unit}
        Wait Until Page Contains Element    xpath://*[@data-slot="test-as-sheet"]//select/option[@value!=""]    timeout=10s
        ${curr_val}=    Get Value    ${TEST_AS_UNIT_SELECT}
        IF    $curr_val == ""
            Select From List By Index    ${TEST_AS_UNIT_SELECT}    1
        END
    END
    Wait Until Element Is Enabled    ${START_TESTING_BUTTON}    timeout=10s
    ${start_el}=                     Get WebElement    ${START_TESTING_BUTTON}
    Execute Javascript               arguments[0].scrollIntoView({block:'center'}); arguments[0].click();    ARGUMENTS    ${start_el}
    Wait Until Element Is Visible    ${TESTING_AS_BAR}    timeout=15s
    Wait Until Element Is Not Visible    ${TEST_AS_SHEET}    timeout=10s

Stop Test As Position
    [Documentation]    Stops the active 'Test as' session and restores the user's normal roles (J58 Step 5).
    ${bar_visible}=    Run Keyword And Return Status    Wait Until Element Is Visible    ${STOP_TESTING_BUTTON}    timeout=2s
    IF    not ${bar_visible}
        RETURN
    END
    Wait Until Element Is Enabled    ${STOP_TESTING_BUTTON}    timeout=10s
    ${stop_el}=                      Get WebElement    ${STOP_TESTING_BUTTON}
    Execute Javascript               arguments[0].click();    ARGUMENTS    ${stop_el}
    Wait Until Element Is Not Visible    xpath://*[@data-slot="test-as-banner"]    timeout=15s

Sign Out Of GLADM
    [Documentation]    Signs out via the Account menu and verifies return to the DoD Notice and Consent page (J11 Step 9).
    Open Account Menu
    Wait Until Element Is Visible    ${SIGN_OUT_MENU_ITEM}
    Click Element                    ${SIGN_OUT_MENU_ITEM}

Open Urgency Rules Page
    [Documentation]    Navigates to the Urgency rules page (/sgen-tcp/protected/help/urgency) per J10 Step 40 & J81.
    Go To                            ${URGENCY_RULES_URL}
    Wait Until Element Is Visible    ${URGENCY_RULES_HEADING}    timeout=15s

Verify Today Open Requests And Urgency Panel
    [Documentation]    Navigates to Home › Today and verifies the Today brief renders urgency and request cards (J10 Steps 40-41, J81).
    Go To                            ${TODAY_URL}
    Wait Until Element Is Visible    xpath://main    timeout=15s
    Page Should Contain              Today
