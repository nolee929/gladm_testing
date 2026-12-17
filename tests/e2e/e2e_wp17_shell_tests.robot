*** Settings ***
Documentation     WP-17: the shell specs of gladm/ui e2e (UI sync, Dec 2026), one Robot test per Playwright test per size:
...               - motor-pool-app.spec.ts: a General user opens the installed Motor Pool planner (a document outside the
...                 GLADM app, /motor-pool-planner/) from its tile on All apps and from the TCPT app switcher; with the
...                 planner not installed it is on neither launcher and its old bookmark (protected/apps/motorpool) goes
...                 back to All apps.
...               - session-countdown-button.spec.ts: the bottom bar's "Session: 8h" is a button Tab reaches, with a focus
...                 outline, and Enter extends the session (1440; at 768 there is no bottom bar, so it skips as the spec).
...               - sync-waits.spec.ts: System health > Sync waits (GET /admin/sync/waits) for System Support: near the cap,
...                 standing refusals and their fix, the caps; with sync off only "Sync is off on this server".
...               - unit-time-clock.spec.ts (#1454): the bottom bar clock says "Unit time", names the unit's zone (PST) and
...                 gives the device's time when the device (here New York) is in another zone (1440: the clock and its
...                 tooltip; 768 and 390: Display settings > Clock); none when the device keeps the unit's time.
...               Mock: the spec's seeds (gladm.mock.roles, extraRoles, motorPool.site, syncWaits, features).
...               Local and live, client-side stand-ins (scripts in the page, nothing is saved):
...               - Motor Pool: the local site does not install the planner (GLADM_MOTOR_POOL_ENABLED off in the seed
...                 stack; an install switch, not one Choose apps or the API can turn on), so GET /me/access and GET
...                 /system/links are answered with it installed (apps + motorpool, features.motorPool) or not installed,
...                 as the test needs. Selenium cannot answer a document navigation as the spec's page.route does, so the
...                 planner's own page is not checked: the test checks that the same tab left the GLADM app for
...                 /motor-pool-planner/ (whatever the site serves there: 404 on the local stack) and Back returns.
...               - the simplified UI (GET /system/features) for the clock's Unit time and Local | Zulu.
...               - Sync waits: the mock's report (T07 near its cap, FCA-1, the caps) answers GET /admin/sync/waits; for
...                 sync off, the server's own answer when its sync is off (the dev stack's), else a sync-off answer.
...               - live: the unit's time zone answered as America/Los_Angeles (GET /units/{id}/unitsettings).
...               Local writes (put back in the teardown): demo.all's unit time zone set to America/Los_Angeles through
...               Unit settings' API (PUT /units/{id}/unitsettings) when it is another, and restored to what it was.
...               Local logins: demo.generaluser (General user alone), demo.utilitieschief (Utilities chief).
...               Live: read-only (the write backstop ${UI_WRITES}; extending the session is the gateway's own session
...               refresh, not a record write); skips when the account lacks System Support or Utilities.
...               Not ported: the JOURNEY_SHOT picture (screenshot only); the planner page's heading (see above).
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_local_data.resource
Resource          ../../resources/e2e_cross_cutting_ui_steps.resource
Test Teardown     Run Keywords    Restore Unit Zone If Changed    AND    Close E2E Browser
Test Tags         e2e    e2e_wp17_shell    wp-17

*** Variables ***
${UNIT_ZONE}             America/Los_Angeles
${PLANNER_PATH_RE}       /motor-pool-planner/$
${UNIT_ZONE_TO_RESTORE}    ${NONE}
# The site's apps as the test needs them (a client-side stand-in, nothing saved): GET /me/access with Motor Pool in or
# out of the user's apps and its site switch (features.motorPool), and GET /system/links' motorPoolEnabled to match.
${MOTOR_POOL_SITE_JS}    (function (on) { const real = window.fetch.bind(window); window.fetch = async function (input, init) {
...                      const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
...                      const method = ((init && init.method) || (input && input.method) || 'GET').toUpperCase();
...                      const res = await real(input, init);
...                      const access = /\\/me\\/access(\\?|$)/.test(url); const links = /\\/system\\/links(\\?|$)/.test(url);
...                      if (method !== 'GET' || !res.ok || !(access || links)) return res;
...                      let body; try { body = await res.clone().json(); } catch (e) { return res; }
...                      if (access) { const apps = (body.apps || []).filter((a) => a !== 'motorpool'); if (on) apps.push('motorpool');
...                      body = { ...body, apps, features: { ...(body.features || {}), motorPool: on } }; }
...                      else { body = { ...body, motorPoolEnabled: on }; }
...                      return new Response(JSON.stringify(body), { status: 200, headers: { 'Content-Type': 'application/json' } }); }; })
# The mock's sync wait report (src/modules/systemHealth/testing/handlers.ts syncWaitsFixture), sync on.
${SYNC_WAITS_REPORT}     {"syncOn": true, "caps": {"perOrigin": 1000, "perOriginField": 100, "fieldCaOwn": 300, "fieldCaCarried": 100,
...                      "certGraceSeconds": 3600, "retryMax": 5}, "origins": [
...                      {"origin": "0b7a0d5e-0007-4000-8000-000000000007", "site": "T07", "waiting": 940, "certPending": 12, "viaField": 0, "left": 60, "leftField": 0},
...                      {"origin": "0b7a0d5e-0012-4000-8000-000000000012", "site": "T12", "waiting": 95, "certPending": 0, "viaField": 95, "left": 905, "leftField": 5},
...                      {"origin": "0b7a0d5e-0003-4000-8000-000000000003", "site": "T03", "waiting": 3, "certPending": 0, "viaField": 0, "left": 997, "leftField": 97}],
...                      "budgets": [{"key": "carried:FCA-1:FCA-2", "budget": "carried", "ca": "FCA-1", "forCa": "FCA-2", "waiting": 98, "legacy": 0, "cap": 100, "left": 2},
...                      {"key": "own:FCA-1", "budget": "own", "ca": "FCA-1", "forCa": null, "waiting": 95, "legacy": 4, "cap": 300, "left": 205}],
...                      "refused": [{"why": "claims edits of a site outside its field CA's operation or unit roots", "groups": 3, "crl": 2, "cert": 0,
...                      "oldest": "2026-12-05T14:20:00Z", "crlCas": [{"ca": "9f3c0b7e21d4a8c6e5f1b2d3c4a5e6f708192a3b4c5d6e7f8091a2b3c4d5e6f7a", "name": "FCA-1", "groups": 2}],
...                      "crlCasMore": 0, "certSites": [], "certSitesMore": 0},
...                      {"why": "too many changes of its site wait here", "groups": 4, "crl": 0, "cert": 1, "oldest": "2026-12-06T09:05:00Z",
...                      "crlCas": [], "crlCasMore": 0, "certSites": [{"index": 7, "code": "T07", "groups": 1}], "certSitesMore": 0}]}
${SYNC_WAITS_OFF}        {"syncOn": false, "caps": {"perOrigin": 1000, "perOriginField": 100, "fieldCaOwn": 300, "fieldCaCarried": 100,
...                      "certGraceSeconds": 3600, "retryMax": 5}, "origins": [], "budgets": [], "refused": []}

*** Test Cases ***
# ==============================================================================
# motor-pool-app.spec.ts
# ==============================================================================
A General User Opens The Installed Planner From The Apps Page And The TCPT Switcher At 1440
    [Tags]    spec:motor-pool-app
    [Documentation]    Local and live: the planner answered as installed in the page (GET /me/access, /system/links); the
    ...                planner's page itself is whatever the site serves at /motor-pool-planner/ (not checked).
    Check Planner Opens From Both Launchers

An Uninstalled Planner Is Absent From Both Launchers And Its Bookmark Returns To All Apps At 1440
    [Tags]    spec:motor-pool-app
    [Documentation]    Local and live: the planner answered as not installed in the page (the local stack does not install
    ...                it anyway). Live skips when the account has no Utilities.
    Check Uninstalled Planner Is Absent

# ==============================================================================
# session-countdown-button.spec.ts
# ==============================================================================
The Session Countdown Is A Keyboard Reachable Button That Extends The Session At 1440
    [Tags]    spec:session-countdown-button
    Check Session Countdown Button    1440    900

The Session Countdown Is A Keyboard Reachable Button That Extends The Session At 768
    [Tags]    spec:session-countdown-button
    Skip    No bottom bar below 1024 px (AppShell: footer on desktop only; tablets and phones have bottom tabs).

# ==============================================================================
# sync-waits.spec.ts
# ==============================================================================
Sync Waits Show Near The Cap Highlighted And Standing Refusals With Their Fix At 1440
    [Tags]    spec:sync-waits
    [Documentation]    Local and live: the mock's report answers GET /admin/sync/waits in the page (a dev stack has no
    ...                sites near their cap). Also checks 768 and 390 in the same test, as the spec.
    Check Sync Waits Near The Cap

Sync Waits With Sync Off Say So And Nothing Else At 1440
    [Tags]    spec:sync-waits
    [Documentation]    Local and live: the server's own answer when its sync is off, else a sync-off answer in the page.
    Check Sync Waits Off

# ==============================================================================
# unit-time-clock.spec.ts (#1454)
# ==============================================================================
The Unit Time Clock Names The Unit Zone And Gives The Device Time When It Differs At 1440
    [Tags]    spec:unit-time-clock
    [Documentation]    Browser in America/New_York, unit in America/Los_Angeles (local: set on demo.all's unit, put back).
    Check Unit Time Clock In Another Zone    1440    900

The Unit Time Clock Names The Unit Zone And Gives The Device Time When It Differs At 768
    [Tags]    spec:unit-time-clock
    [Documentation]    Browser in America/New_York, unit in America/Los_Angeles (local: set on demo.all's unit, put back).
    Check Unit Time Clock In Another Zone    768    1024

The Unit Time Clock Names The Unit Zone And Gives The Device Time When It Differs At 390
    [Tags]    spec:unit-time-clock
    [Documentation]    Browser in America/New_York, unit in America/Los_Angeles (local: set on demo.all's unit, put back).
    Check Unit Time Clock In Another Zone    390    844

The Unit Time Clock Gives No Second Time When The Device Keeps The Unit Time At 1440
    [Tags]    spec:unit-time-clock
    [Documentation]    Browser and unit both in America/Los_Angeles (local: set on demo.all's unit, put back).
    Check Unit Time Clock In The Unit Zone

*** Keywords ***
# ==============================================================================
# Opening a page
# ==============================================================================
Open Shell Page
    [Documentation]    Opens the browser at a size (touch below 768) with the runtime monitors and the live write backstop;
    ...                mock seeds (${seeds}) in mock mode only, client-side ${scripts} on every target; then ${path} (none:
    ...                stays on the landing). Roles and extra roles are mock seeds; ${local_user}: the local login.
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${roles}=${NONE}    ${extra_roles}=${NONE}
    ...    ${local_user}=${NONE}    ${timezone_id}=${NONE}    ${seeds}=${NONE}    ${scripts}=${NONE}    ${what}=this page
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${roles}=    Set Variable    ${NONE}
        ${extra_roles}=    Set Variable    ${NONE}
    END
    ${touch}=    Evaluate    int($width) < 768
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${roles}
    ...    extra_roles=${extra_roles}    timezone_id=${timezone_id}    runtime_monitors=${True}    local_user=${local_user}
    Live Should Not Write    ${UI_WRITES}
    IF    ${is_mock} and $seeds is not None    Add CDP Init Script    ${seeds}
    IF    $scripts is not None    Add CDP Init Script    ${scripts}
    IF    $path is not None    Go Ui Page    ${path}    ${what}

Motor Pool Site Script
    [Documentation]    Local and live: the stand-in that answers the planner as installed (${on}) or not. Mock: none (the
    ...                mock's own switch, gladm.mock.motorPool.site).
    [Arguments]    ${on}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    ${NONE}
    ${flag}=    Set Variable If    ${on}    true    false
    RETURN    ${MOTOR_POOL_SITE_JS}(${flag});

Sync Waits Script
    [Documentation]    A script for the page that answers GET /admin/sync/waits with ${report} (JSON); nothing is sent.
    [Arguments]    ${report}
    ${js}=    Catenate    SEPARATOR=\n
    ...    (function () { const real = window.fetch.bind(window); window.fetch = async function (input, init) {
    ...    const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
    ...    const method = ((init && init.method) || (input && input.method) || 'GET').toUpperCase();
    ...    if (method !== 'GET' || !/\\/admin\\/sync\\/waits(\\?|$)/.test(url)) return real(input, init);
    ...    return new Response(JSON.stringify(${report}), { status: 200, headers: { 'Content-Type': 'application/json' } }); }; })();
    RETURN    ${js}

# ==============================================================================
# motor-pool-app
# ==============================================================================
Mark This Document
    Execute Javascript    window.__e2eThisDocument = true;

Should Have Left For The Planner
    [Documentation]    The same tab went to /motor-pool-planner/: a document navigation outside the GLADM app (the page
    ...                marked by Mark This Document is gone).
    Wait For Url Pattern    ${PLANNER_PATH_RE}    timeout=30
    ${same}=    Execute Javascript    return window.__e2eThisDocument === true;
    Should Not Be True    ${same}    The planner opened inside the GLADM app instead of as its own document.
    ${handles}=    Get Window Handles
    Length Should Be    ${handles}    1    The planner opened in another tab.

Check Planner Opens From Both Launchers
    ${scripts}=    Motor Pool Site Script    ${True}
    Open Shell Page    protected/apps    roles=["GENERALUSER"]    local_user=${LOCAL_GENERAL_USER_LOGIN}
    ...    seeds=localStorage.setItem('gladm.mock.motorPool.site', 'on');    scripts=${scripts}    what=All apps
    ${tile}=    Set Variable    css:[data-slot=app-tile][data-app=motorpool] a
    Wait Until Element Is Visible    ${tile}    timeout=30s
    Element Should Contain    ${tile}    Motor Pool
    Mark This Document
    Click Element    ${tile}
    Should Have Left For The Planner
    Go Back
    Wait Until Element Is Visible    css:[data-slot=apps-page]    timeout=30s

    Goto E2E App    protected/motor-pool
    ${switcher}=    Set Variable    css:header [data-slot=app-switcher]
    Wait Until Element Is Visible    ${switcher}    timeout=30s
    Attribute Should Match    ${switcher}    aria-label    ^App: TCPT
    Mark This Document
    Click Element    ${switcher}
    Click Role Element    menuitem    Motor Pool    exact=${True}
    Should Have Left For The Planner

Check Uninstalled Planner Is Absent
    ${is_live}=    Is Live Mode
    ${scripts}=    Motor Pool Site Script    ${False}
    Open Shell Page    protected/apps    roles=["GENERALUSER", "UTILITIESCHIEF"]
    ...    local_user=demo.utilitieschief    scripts=${scripts}    what=All apps
    IF    ${is_live}
        ${access}=    Api Call    GET    /me/access
        Skip If    'utilities' not in ($access['body'] or {}).get('apps', [])    The live account does not have Utilities, the other app the spec shows.
    END
    Wait Until Element Is Visible    css:[data-slot=app-tile][data-app=utilities]    timeout=30s
    Css Count Should Be    [data-slot=app-tile][data-app=motorpool]    0
    Click Element    css:header [data-slot=app-switcher]
    Verify Role Element Visible    menuitem    Utilities
    Role Count Should Be    menuitem    Motor Pool    0    body
    Goto E2E Public Page    protected/apps/motorpool
    Wait For Url Pattern    /protected/apps/?$    timeout=30
    Wait Until Element Is Visible    css:[data-slot=app-tile][data-app=utilities]    timeout=30s
    Ui Writes Should Not Have Been Tried

# ==============================================================================
# session-countdown-button
# ==============================================================================
Check Session Countdown Button
    [Arguments]    ${width}    ${height}
    Open Shell Page    protected/today    ${width}    ${height}    what=Home
    ${countdown}=    Set Variable    css:[data-slot=session-countdown]
    Css Text Should Match    [data-slot=session-countdown]    ^Session: \\d    timeout=30s
    ${button}=    Wait For Role Element    button    /^Session: \\S+( \\d+m)? left, extend$/    timeout=30
    Element Should Be Visible    ${button}
    # Keyboard use first, so the focus is shown as it is for Tab: a visible outline, as the bar's other buttons have.
    Press Key Combo    Shift
    Focus Element By Script    ${button}
    Element Should Be Focused    ${button}
    ${outline}=    Execute Javascript    return getComputedStyle(arguments[0]).outlineStyle;    ARGUMENTS    ${button}
    Should Not Be Equal    ${outline}    none    The focused countdown shows no outline.
    Press Key Combo    Enter
    Css Text Should Match    [data-slot=session-countdown]    ^Session: \\d
    Wait Until Element Is Visible    css:main#main-content    timeout=15s
    Ui Writes Should Not Have Been Tried

# ==============================================================================
# sync-waits
# ==============================================================================
Open Sync Waits
    [Documentation]    System health as System Support, with ${scripts}; presses Show sync waits and returns the section.
    [Arguments]    ${seeds}=${NONE}    ${scripts}=${NONE}
    Open Shell Page    ${NONE}    extra_roles=["SystemSupportPersonnel"]    seeds=${seeds}    scripts=${scripts}
    Skip Unless Account Has Roles    SystemSupportPersonnel
    Go Ui Page    protected/admin/system/health    System health
    ${section}=    Wait For Role Element    region    Sync waits    exact=${True}    timeout=30
    Click Role Element    button    Show sync waits    exact=${True}    within=${section}
    RETURN    ${section}

Axe Clean Body
    [Documentation]    AxeBuilder.include('body') with WCAG 2.1 A/AA, then the page does not scroll sideways.
    Dismiss Sonner Notifications
    Run Accessibility Audit    include_selector=body
    Page Does Not Scroll Sideways Now

Page Does Not Scroll Sideways Now
    ${wide}=    Execute Javascript    return document.documentElement.scrollWidth > document.documentElement.clientWidth;
    Should Not Be True    ${wide}    The page scrolls sideways.

Check Sync Waits Near The Cap
    ${is_mock}=    Is Mock Mode
    ${scripts}=    Set Variable    ${NONE}
    IF    not ${is_mock}
        ${scripts}=    Sync Waits Script    ${SYNC_WAITS_REPORT}
    END
    ${section}=    Open Sync Waits    scripts=${scripts}
    ${answer}=    Wait For Css In    ${section}    [data-slot="sync-waits-answer"]    20s
    Element Text Should Contain Now    ${answer}    near or at the cap
    ${t07}=    Wait For Css In    ${section}    [data-row="T07"]
    Element Text Should Contain Now    ${t07}    Near its cap
    Element Text Should Contain Now    ${t07}    import T07's certificate
    ${t03}=    Wait For Css In    ${section}    [data-row="T03"]
    Element Text Should Contain Now    ${t03}    Room to spare
    ${refusals}=    Wait For Role Element    list    Refusals that still stand    exact=${True}    within=${section}
    Element Text Should Contain Now    ${refusals}    import a fresh revocation list from FCA-1
    Element Text Should Contain Now    ${refusals}    import T07's certificate
    ${caps}=    Wait For Css In    ${section}    details > summary
    Element Text Should Contain Now    ${caps}    The caps on this server
    Click Element    ${caps}
    Element Text Should Contain Now    ${section}    1000 changes may wait from one site.
    Settle Animations
    Axe Clean Body
    # Tablet and phone widths: the same rows stack, nothing runs off the side.
    FOR    ${width}    IN    768    390
        Set Viewport Size    ${width}    900
        Settle Animations
        Wait Until Element Is Visible    ${t07}    timeout=10s
        Page Does Not Scroll Sideways Now
    END
    Ui Writes Should Not Have Been Tried

Check Sync Waits Off
    ${is_mock}=    Is Mock Mode
    ${scripts}=    Set Variable    ${NONE}
    IF    not ${is_mock}
        # The server's own answer when its sync is off; else a sync-off answer in the page.
        Open Shell Page    ${NONE}
        ${real}=    Api Call    GET    /admin/sync/waits
        ${off}=    Evaluate    $real['status'] == 200 and isinstance($real['body'], dict) and $real['body'].get('syncOn') is False
        IF    not ${off}
            ${scripts}=    Sync Waits Script    ${SYNC_WAITS_OFF}
            Add CDP Init Script    ${scripts}
        ELSE
            Log    The ${TARGET} server's own sync is off: its answer is used.
        END
        Skip Unless Account Has Roles    SystemSupportPersonnel
        Go Ui Page    protected/admin/system/health    System health
        ${section}=    Wait For Role Element    region    Sync waits    exact=${True}    timeout=30
        Click Role Element    button    Show sync waits    exact=${True}    within=${section}
    ELSE
        ${section}=    Open Sync Waits    seeds=localStorage.setItem('gladm.mock.syncWaits', 'off');
    END
    ${off_line}=    Wait For Css In    ${section}    [data-slot="sync-waits-off"]    20s
    Wait Until Keyword Succeeds    15s    250ms    Element Text Should Be    ${off_line}    Sync is off on this server
    Element Should Not Contain    ${section}    Waiting by site
    Axe Clean Body
    Ui Writes Should Not Have Been Tried

# ==============================================================================
# unit-time-clock
# ==============================================================================
Use Unit Zone
    [Documentation]    The unit is in ${UNIT_ZONE} for this test. Mock: the mock unit is in Pacific time already. Local
    ...                and live: answered in the page (Unit Settings Zone Script; nothing is saved), so a parallel run's
    ...                other tests never see demo.all's unit in another zone. Call it with the browser open on a GLADM
    ...                page and before the test's page is loaded.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${js}=    Unit Settings Zone Script    ${UNIT_ZONE}
    Add CDP Init Script    ${js}

Restore Unit Zone If Changed
    [Documentation]    Teardown, local: the unit's time zone back to what it was before the test set it.
    IF    $UNIT_ZONE_TO_RESTORE is None    RETURN
    ${was}=    Set Variable    ${UNIT_ZONE_TO_RESTORE}
    ${back}=    Run Keyword And Ignore Error    Local Api Write    PUT    /units/${was}[unit]/unitsettings
    ...    ${{ {'id': $was['id'], 'settings': {'timeZone': $was['zone']}} }}
    ${ok}=    Evaluate    $back[0] == 'PASS' and 200 <= $back[1]['status'] < 300
    IF    not ${ok}
        Log    Test cleanup: unit ${was}[unit]'s time zone was not put back to ${was}[zone] (${back}); set it on its Unit settings page.    WARN
    END

Open Clock Page
    [Documentation]    The browser in ${timezone_id} at a size, the simplified UI on, the unit in ${UNIT_ZONE}; then ${path}.
    [Arguments]    ${path}    ${width}    ${height}    ${timezone_id}
    ${simplified}=    Simplified Ui Scripts
    Open Shell Page    ${NONE}    ${width}    ${height}    timezone_id=${timezone_id}    scripts=${simplified}
    Use Unit Zone
    Go Ui Page    ${path}

Skip If Live Clock Predates 1454
    [Documentation]    Live may run a build from before #1454 (7 Dec 2026), whose clock says "local".
    [Arguments]    ${text}
    ${is_live}=    Is Live Mode
    IF    ${is_live} and 'Unit time' not in $text and 'Zulu' not in $text
        Skip    The live build's clock predates #1454 ("${text}").
    END

Check Unit Time Clock In Another Zone
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    # The mock user's date format is "DD MMM YYYY"; the local and live accounts may have chosen another.
    ${date}=    Set Variable If    ${is_mock}    \\d{2} \\w{3} \\d{4}    .+
    IF    int($width) >= 1024
        Open Clock Page    protected/today    ${width}    ${height}    America/New_York
        ${clock}=    Set Variable    css:[data-slot=bottom-bar-clock]
        Wait Until Element Is Visible    ${clock}    timeout=30s
        ${text}=    Get Text    ${clock}
        Skip If Live Clock Predates 1454    ${text}
        Css Text Should Match    [data-slot=bottom-bar-clock]    ^Unit time ${date} \\d{4} P[SD]T \\((\\d{2} \\w{3} )?\\d{4}Z\\)$
        Mouse Over    ${clock}
        ${tip}=    Wait For Role Element    tooltip
        Element Text Should Contain Now    ${tip}    Unit time (Pacific Time (US))
        Element Text Should Contain Now    ${tip}    It follows your unit's time zone, not this device's
        Wait Until Keyword Succeeds    10s    250ms    Element Text Should Match    ${tip}    Your device: (\\d{1,2} \\w{3} )?\\d{4} E[SD]T
        # Zulu first: Zulu leads, the unit's zone in brackets, and no "Unit time" in front of a Zulu time.
        ${group}=    Wait For Role Element    group    Show and type times first in    exact=${True}
        Click Role Element    button    Zulu    exact=${True}    within=${group}
        Css Text Should Match    [data-slot=bottom-bar-clock]    ^${date} \\d{4}Z \\((\\d{2} \\w{3} )?\\d{4} P[SD]T\\)$
    ELSE
        Open Clock Page    protected/settings/display    ${width}    ${height}    America/New_York
        ${section}=    Wait For Css In    body    [data-slot=display-clock]    30s
        ${text}=    Get Text    ${section}
        Skip If Live Clock Predates 1454    ${text}
        Scope Text Should Match    ${section}    ^Now:.*\\d{4} P[SD]T \\((\\d{2} \\w{3} )?\\d{4}Z\\)$
        Element Text Should Contain Now    ${section}    Local time is Pacific Time (US), your unit's time zone, not this device's.
        Scope Text Should Match    ${section}    Your device: (\\d{1,2} \\w{3} )?\\d{4} E[SD]T\\.
    END
    Ui Writes Should Not Have Been Tried

Check Unit Time Clock In The Unit Zone
    Open Clock Page    protected/settings/display    1440    900    ${UNIT_ZONE}
    ${section}=    Wait For Css In    body    [data-slot=display-clock]    30s
    ${text}=    Get Text    ${section}
    Skip If Live Clock Predates 1454    ${text}
    Element Text Should Contain Now    ${section}    your unit's time zone, not this device's.
    Element Should Not Contain    ${section}    Your device:
    Ui Writes Should Not Have Been Tried
