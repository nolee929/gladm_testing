*** Settings ***
Documentation     Shared Robot Framework fixtures & UI helpers ported from /home/nolee/gladm/ui/e2e/fixtures.ts.
...               Runs against TARGET:live (https://gladm.defconai.dev, Keycloak + OTP), TARGET:local (the gladm/seed
...               developer stack at https://localhost:8443, demo accounts, writable) or TARGET:mock / MOCK_MODE=True
...               (MSW server at http://localhost:5190/sgen-tcp). See variables/config.resource.
Library           SeleniumLibrary
Library           Collections
Library           String
Library           ./E2EHelper.py
Library           ./AwaitingFeedback.py
Resource          ../variables/config.resource
Resource          ./common.resource
Resource          ./pages/login_page.resource
Resource          ./local_stack.resource

*** Variables ***
# Demo accounts local runs switch to when a test needs that kind of user (Open E2E Desktop Browser local_user=).
# demo.dispatcher has one app (TCPT, no app switcher) and Today's "Brief for" job switcher.
${LOCAL_ONE_APP_USER}   demo.dispatcher
# demo.tester (TESTER + GENERALUSER; scripts/add_local_role_accounts.py makes it): Test as plus Today's "Brief for".
${LOCAL_TESTER_USER}    demo.tester
# A request number: T261208-0009 (current numbering, as on live) or TMR-D-000106 (older records, as in the seeded
# local data); a split request adds -1, -2... Tests match this rather than assume one site's numbering.
${REQUEST_NUMBER_RE}    (?:T[0-9]{6}-[0-9]{4}|[A-Z]{3}-[A-Z]-[0-9]{6})(?:-[0-9]+)?
${THEME_STORAGE_KEY}           gladm.theme
${NOT_FOUND_TEXT}              We couldn't find that page
${LANDING_PATH}                protected/today
${WHATS_NEW_SEEN_KEY}          gladm.whatsNew.seen.mock.user
${ALL_SEEN}                    9999-12-31
${GUNNY_TOUR_SEEN_KEY}         gladm.gunnyTour.seen.mock.user
${FIRST_HOUR_TOUR_KEY}         gladm.firstHourTour.mock.user
${UT_TOUR_OFFERED_KEY}         gladm.utilitiesTourOffered.mock.user
${HOME_VIEW_KEY}               gladm.home.view.mock.user
${MOCK_EXTRA_ROLES_KEY}        gladm.mock.extraRoles
${MOCK_ROLES_KEY}              gladm.mock.roles
${MOCK_TODAY_JOB_KEY}          gladm.today.job.mock.user
${MOCK_DEPLOYED_VERSION_KEY}   gladm.mock.deployedVersion
${FIXED_MAP_TILES_KEY}         gladm.mock.fixedMapTiles

@{MOCK_USER_SECTIONS_SHORT}    Home    Requests    Transport    Watch    Equipment    Personnel    Reports
@{MOCK_USER_SECTIONS_TITLE}    Home    Requests    Distribution & transportation    Watch & safety    Equipment & maintenance    Personnel    Reports

*** Keywords ***
Is Mock Mode
    [Documentation]    Returns True when running against the local MSW mock server.
    ${val}=    Convert To Boolean    ${MOCK_MODE}
    RETURN    ${val}

Require Mock Mode
    [Documentation]    Skips the current test when running against the live site (MOCK_MODE=False).
    [Arguments]        ${reason}=Requires MOCK_MODE=True (MSW mock server with deterministic fixtures/roles).
    ${is_mock}=        Is Mock Mode
    IF    not ${is_mock}
        Skip    ${reason}
    END

Get Active Base URL
    [Documentation]    Returns MOCK_BASE_URL in mock mode or BASE_URL in live mode.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        RETURN    ${MOCK_BASE_URL}
    END
    RETURN    ${BASE_URL}

Get Active App Base URL
    [Documentation]    Returns MOCK_APP_URL in mock mode or APP_URL in live mode.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        RETURN    ${MOCK_APP_URL}
    END
    RETURN    ${APP_URL}

Build App URL
    [Documentation]    Joins active app base URL (/sgen-tcp) with a relative path (or preserves /sgen-tcp/... paths).
    [Arguments]        ${path}=${LANDING_PATH}
    ${base}=           Get Active Base URL
    ${app_base}=       Get Active App Base URL
    IF    '${path}' == '${EMPTY}'
        RETURN    ${app_base}/
    END
    ${starts_slash}=    Evaluate    $path.startswith('/')
    IF    ${starts_slash}
        RETURN    ${base}${path}
    END
    RETURN    ${app_base}/${path}

Open E2E Desktop Browser
    [Documentation]    Opens a fresh Chrome browser with the Playwright fixture defaults. The viewport defaults to 1440x900.
    ...                In live mode, signs into GLADM first so protected routes are authenticated.
    ...                local_user: on TARGET:local, sign in as this demo account instead of LOCAL_USER (demo.all), for a
    ...                test that needs a particular kind of user (one app, one role). Ignored on live and mock: live
    ...                keeps the .env account, and the test's own checks still skip when that account does not fit.
    ...                local_session_file: with local_user, keep that sign-in's session in this file instead of the shared one.
    [Arguments]        ${whats_new_seen}=${ALL_SEEN}
    ...                ${gunny_tour_seen}=${True}
    ...                ${first_hour_tour_offered}=${True}
    ...                ${utilities_tour_offered}=${True}
    ...                ${home_view}=today
    ...                ${theme}=${NONE}
    ...                ${extra_roles}=${NONE}
    ...                ${roles}=${NONE}
    ...                ${today_job}=${NONE}
    ...                ${fixed_map_tiles}=${False}
    ...                ${reduced_motion}=${False}
    ...                ${timezone_id}=${NONE}
    ...                ${fake_clock}=${False}
    ...                ${runtime_monitors}=${False}
    ...                ${suppress_ambient_dialogs}=${True}
    ...                ${navigate_to}=${NONE}
    ...                ${width}=${E2E_DESKTOP_WIDTH}
    ...                ${height}=${E2E_DESKTOP_HEIGHT}
    ...                ${touch}=${False}
    ...                ${local_user}=${NONE}
    ...                ${local_session_file}=${NONE}
    ${is_mock}=        Is Mock Mode
    Open Test Browser    about:blank    window_size=${width},${height}
    IF    ${touch}
        Set Touch Viewport    ${width}    ${height}
    ELSE
        Set Viewport Size    ${width}    ${height}
    END

    IF    $timezone_id is not None
        Set Browser Timezone    ${timezone_id}
    END
    IF    ${reduced_motion}
        Set Reduced Motion    ${True}
    END
    IF    ${runtime_monitors}
        Install Runtime Error Monitors
    END
    IF    not ${is_mock} and ${suppress_ambient_dialogs}
        Suppress Ambient Live Dialogs
    END
    IF    ${fake_clock}
        Install Fake Clock    persist_on_reload=${True}
    END

    # Default Playwright fixtures.ts localStorage seeds (only when not already stored)
    IF    $whats_new_seen is not None
        Seed LocalStorage If Missing On Init    ${WHATS_NEW_SEEN_KEY}    ${whats_new_seen}
    END
    IF    ${gunny_tour_seen}
        Seed LocalStorage If Missing On Init    ${GUNNY_TOUR_SEEN_KEY}    2026-10-10
    END
    IF    ${first_hour_tour_offered}
        Seed LocalStorage If Missing On Init    ${FIRST_HOUR_TOUR_KEY}    {"status":"offered","tour":"general","step":0,"at":"2026-10-18"}
    END
    IF    ${utilities_tour_offered}
        Seed LocalStorage If Missing On Init    ${UT_TOUR_OFFERED_KEY}    2026-10-19
    END
    IF    $home_view is not None
        Seed LocalStorage If Missing On Init    ${HOME_VIEW_KEY}    ${home_view}
    END
    IF    $theme is not None
        Seed LocalStorage If Missing On Init    ${THEME_STORAGE_KEY}    ${theme}
    END
    IF    $extra_roles is not None
        Set LocalStorage On Init    ${MOCK_EXTRA_ROLES_KEY}    ${extra_roles}
    END
    IF    $roles is not None
        Set LocalStorage On Init    ${MOCK_ROLES_KEY}    ${roles}
    END
    IF    $today_job is not None
        Set LocalStorage On Init    ${MOCK_TODAY_JOB_KEY}    ${today_job}
    END
    IF    ${fixed_map_tiles}
        Set LocalStorage On Init    ${FIXED_MAP_TILES_KEY}    1
    END

    IF    not ${is_mock}
        # Authenticate against live GLADM (reuses active session proxy / auth_session.json when available)
        ${live_base}=    Get Active Base URL
        Go To    ${live_base}
        IF    $TARGET == 'local' and $local_user is not None
            Sign In To GLADM As    ${local_user}    session_file=${local_session_file}
            # As for the default login: no tour, What's new or feedback prompt over the pages the test opens next. The
            # page loaded by the sign-in may already have decided to show What's new (it reads the switch once per
            # load), so it is loaded again.
            Suppress Onboarding Prompts For User    ${local_user}
            Reload Page
            Wait For App Shell
        ELSE
            Sign In To GLADM With Env Credentials
            Suppress Onboarding Prompts
        END
    END

    IF    $navigate_to is not None
        Goto E2E App    ${navigate_to}
    END

Goto E2E App
    [Documentation]    Navigates to an app route (relative to /sgen-tcp or absolute path) and waits for the shell.
    [Arguments]        ${path}=${LANDING_PATH}
    ${url}=            Build App URL    ${path}
    Go To              ${url}
    Wait For App Shell

Goto E2E Public Page
    [Documentation]    Navigates to a public route (before sign-in, e.g. forgot-password) and waits for loader dismissal.
    [Arguments]        ${path}
    ${url}=            Build App URL    ${path}
    Go To              ${url}
    Wait For Loader Dismissed

Load Local Test Scenarios For The Suite
    [Documentation]    Suite setup, TARGET:local only: loads each named test scenario (Admin > System > Test data) that is
    ...                not loaded yet, in a browser of its own that it closes after. A suite whose tests rely on a
    ...                scenario's data names it here, so a fresh database (reset-db) has it before the first test.
    [Arguments]    @{scenarios}
    ${is_local}=    Is Local Mode
    IF    not ${is_local}    RETURN
    Open E2E Desktop Browser
    TRY
        Prepare Local Test Data    @{scenarios}
    FINALLY
        Close E2E Browser
    END

Close E2E Browser
    [Documentation]    Cleans up CDP init scripts and closes the browser.
    Run Keyword And Ignore Error    Remove All CDP Init Scripts
    Close Test Browser

Open Desktop Rail Flyout
    [Documentation]    Opens a section flyout from the desktop left rail by its short label and waits for it to appear.
    [Arguments]        ${short_label}
    ${expanded}=       Get Role Element Attribute    button    ${short_label}    aria-expanded    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
    IF    $expanded != 'true'
        Click Role Element    button    ${short_label}    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
    END
    ${expanded_after}=    Get Role Element Attribute    button    ${short_label}    aria-expanded    exact=${True}    within=nav[aria-label="Main"] [data-slot="rail"]
    Should Be Equal    ${expanded_after}    true
    Wait Until Element Is Visible    css:[data-slot="nav-flyout"]    timeout=10s

Expand All Flyout Groups
    [Documentation]    Expands every collapsed disclosure group inside the open desktop nav flyout (or given CSS scope).
    [Arguments]        ${scope_css}=[data-slot="nav-flyout"]
    Expand All Disclosure Groups    ${scope_css}

Open Command Palette With Button
    [Documentation]    Opens the Search command palette via the top bar Search and create button.
    Click Role Element    button    Search and create    within=header, [role="banner"]
    Verify Role Element Visible    dialog    Search

Open Command Palette With Shortcut
    [Documentation]    Reads the advertised aria-keyshortcuts on Search and create and presses it to open the palette.
    ${shortcut}=    Get Role Element Attribute    button    Search and create    aria-keyshortcuts    within=header, [role="banner"]
    Should Match Regexp    ${shortcut}    ^(Meta|Control)\\+K$
    Press Key Combo    ${shortcut}
    Verify Role Element Visible    dialog    Search
    RETURN    ${shortcut}

Open Account Menu
    [Documentation]    Opens the Account menu from the top bar.
    Click Role Element    button    /^Account menu/
    Verify Role Element Visible    menu

Pick Theme From Account Menu
    [Documentation]    Opens Account menu, clicks Light or Dark menuitemradio, and waits for the menu to hide.
    [Arguments]        ${label}
    Open Account Menu
    Click Role Element    menuitemradio    ${label}
    Verify Role Element Hidden    menu

Open Request From Quick Look
    [Documentation]    Clicks a request link on a list, waits for its Quick Look dialog, settles animations, and clicks Open.
    [Arguments]        ${link_name}    ${within}=main
    Click Role Element    link    ${link_name}    within=${within}
    Verify Role Element Visible    dialog
    Settle Animations
    Click Role Element    button    Open    exact=${True}    within=[role="dialog"]

Dismiss Sonner Notifications
    [Documentation]    Dismisses any visible Sonner toast notifications so overlays do not block audits or clicks.
    Execute Javascript
    ...    for (const toast of document.querySelectorAll('[data-sonner-toast]:not([data-removed="true"])')) {
    ...      const btn = toast.querySelector('button[aria-label="Dismiss notification"]');
    ...      if (btn) btn.click();
    ...    }
    Sleep    0.2s
