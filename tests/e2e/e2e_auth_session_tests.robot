*** Settings ***
Documentation     Phase 1 Critical E2E Suite — Auth, Session, Admin Guards & Test As (Desktop 1440x900).
...               Ported from Playwright critical specs:
...               - two-step-sign-in.spec.ts
...               - existing-account.spec.ts
...               - forgot-password.spec.ts
...               - idle-timeout.spec.ts
...               - admin-guards.spec.ts
...               - test-as.spec.ts
Resource          ../../resources/e2e_fixtures.resource
Test Teardown     Close E2E Browser
Test Tags         e2e    e2e_critical    e2e_auth

*** Variables ***
${ADMIN_EXTRA_ROLES}     ["SystemSupportPersonnel"]
${TESTER_EXTRA_ROLES}    ["TESTER"]

*** Test Cases ***
# ==============================================================================
# two-step-sign-in.spec.ts
# ==============================================================================
Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores
    [Documentation]    Port of two-step-sign-in.spec.ts (desktop 1440):
    ...                System Support enables password-only sign-in with reason + end date on user 11,
    ...                verifies audit toast & card state, then restores Require two-step sign-in.
    [Tags]             spec:two-step-sign-in
    Check Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores    1440    900

Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores At 390x844
    [Tags]             spec:two-step-sign-in
    Check Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores    390    844

Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores At 844x390
    [Tags]             spec:two-step-sign-in
    Check Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores    844    390

Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores At 768x1024
    [Tags]             spec:two-step-sign-in
    Check Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores    768    1024

Two-Step Sign-In Account Box Points To Two-Step Section
    [Documentation]    Port of two-step-sign-in.spec.ts (desktop 1440):
    ...                Sign-in account dialog has no separate two-factor toggle and jumps to Two-step sign-in.
    [Tags]             spec:two-step-sign-in
    Check Two-Step Sign-In Account Box Points To Two-Step Section    1440    900

Two-Step Sign-In Account Box Points To Two-Step Section At 390x844
    [Tags]             spec:two-step-sign-in
    Check Two-Step Sign-In Account Box Points To Two-Step Section    390    844

Two-Step Sign-In Account Box Points To Two-Step Section At 844x390
    [Tags]             spec:two-step-sign-in
    Check Two-Step Sign-In Account Box Points To Two-Step Section    844    390

Two-Step Sign-In Account Box Points To Two-Step Section At 768x1024
    [Tags]             spec:two-step-sign-in
    Check Two-Step Sign-In Account Box Points To Two-Step Section    768    1024

Two-Step Sign-In Users List Counts And Filters Password-Only People
    [Documentation]    Port of two-step-sign-in.spec.ts (desktop 1440):
    ...                Admin > Users displays password-only count and filters list via Review them.
    [Tags]             spec:two-step-sign-in
    Check Two-Step Sign-In Users List Counts And Filters Password-Only People    1440    900

Two-Step Sign-In Users List Counts And Filters Password-Only People At 390x844
    [Tags]             spec:two-step-sign-in
    Check Two-Step Sign-In Users List Counts And Filters Password-Only People    390    844

Two-Step Sign-In Users List Counts And Filters Password-Only People At 844x390
    [Tags]             spec:two-step-sign-in
    Check Two-Step Sign-In Users List Counts And Filters Password-Only People    844    390

Two-Step Sign-In Users List Counts And Filters Password-Only People At 768x1024
    [Tags]             spec:two-step-sign-in
    Check Two-Step Sign-In Users List Counts And Filters Password-Only People    768    1024

# ==============================================================================
# existing-account.spec.ts
# ==============================================================================
Add User Spots Existing Account And Shows Refusal In View
    [Documentation]    Port of existing-account.spec.ts (desktop 1440):
    ...                Typing katie.doyle shows existing account note + free suggestion, submitting focuses
    ...                and scrolls invalid field into view, and picking suggestion populates katie.doyle2.
    [Tags]             spec:existing-account
    Check Add User Spots Existing Account And Shows Refusal In View    1440    900

Add User Spots Existing Account And Shows Refusal In View At 390x844
    [Tags]             spec:existing-account
    Check Add User Spots Existing Account And Shows Refusal In View    390    844

Add User Spots Existing Account And Shows Refusal In View At 844x390
    [Tags]             spec:existing-account
    Check Add User Spots Existing Account And Shows Refusal In View    844    390

Add User Spots Existing Account And Shows Refusal In View At 768x1024
    [Tags]             spec:existing-account
    Check Add User Spots Existing Account And Shows Refusal In View    768    1024

# ==============================================================================
# forgot-password.spec.ts
# ==============================================================================
Forgot Password Public Page Sends Request And Gives Generic Confirmation
    [Documentation]    Port of forgot-password.spec.ts (desktop 1440):
    ...                Public forgot-password page renders classification banners, validates missing fields,
    ...                clears errors as fields are completed, and shows generic confirmation on submit.
    [Tags]             spec:forgot-password
    Check Forgot Password Public Page Sends Request And Gives Generic Confirmation    1440    900

Forgot Password Public Page Sends Request And Gives Generic Confirmation At 390x844
    [Tags]             spec:forgot-password
    Check Forgot Password Public Page Sends Request And Gives Generic Confirmation    390    844

Forgot Password Public Page Sends Request And Gives Generic Confirmation At 844x390
    [Tags]             spec:forgot-password
    Check Forgot Password Public Page Sends Request And Gives Generic Confirmation    844    390

Forgot Password Public Page Sends Request And Gives Generic Confirmation At 768x1024
    [Tags]             spec:forgot-password
    Check Forgot Password Public Page Sends Request And Gives Generic Confirmation    768    1024

Forgot Password Admin Picks Suggested Account For Unmatched Request
    [Documentation]    Port of forgot-password.spec.ts (desktop 1440):
    ...                System Support opens unmatched request (Katie Doyle), verifies modal focus trap & backdrop scrim,
    ...                picks suggested katie.doyle match, generates temporary password, and verifies Reset tab.
    [Tags]             spec:forgot-password
    Check Forgot Password Admin Picks Suggested Account For Unmatched Request    1440    900

Forgot Password Admin Picks Suggested Account For Unmatched Request At 390x844
    [Tags]             spec:forgot-password
    Check Forgot Password Admin Picks Suggested Account For Unmatched Request    390    844

Forgot Password Admin Picks Suggested Account For Unmatched Request At 844x390
    [Tags]             spec:forgot-password
    Check Forgot Password Admin Picks Suggested Account For Unmatched Request    844    390

Forgot Password Admin Picks Suggested Account For Unmatched Request At 768x1024
    [Tags]             spec:forgot-password
    Check Forgot Password Admin Picks Suggested Account For Unmatched Request    768    1024

Forgot Password Admin Resets Matched Request With Repeat Warning
    [Documentation]    Port of forgot-password.spec.ts (desktop 1440):
    ...                System Support reviews Dana Dispatcher repeat-request warning, confirms identity,
    ...                generates temporary password, and dismisses the dialog.
    [Tags]             spec:forgot-password
    Check Forgot Password Admin Resets Matched Request With Repeat Warning    1440    900

Forgot Password Admin Resets Matched Request With Repeat Warning At 390x844
    [Tags]             spec:forgot-password
    Check Forgot Password Admin Resets Matched Request With Repeat Warning    390    844

Forgot Password Admin Resets Matched Request With Repeat Warning At 844x390
    [Tags]             spec:forgot-password
    Check Forgot Password Admin Resets Matched Request With Repeat Warning    844    390

Forgot Password Admin Resets Matched Request With Repeat Warning At 768x1024
    [Tags]             spec:forgot-password
    Check Forgot Password Admin Resets Matched Request With Repeat Warning    768    1024

# ==============================================================================
# idle-timeout.spec.ts
# ==============================================================================
Idle Timeout On Dirty LSR Saves Draft Without Browser Prompt And Shows Signed Out
    [Documentation]    Port of idle-timeout.spec.ts (desktop 1440):
    ...                Fast-forwards idle clock on a dirty New LSR form, verifies warning -> Signed out modal
    ...                with inert main, no beforeunload Leave site prompt, and draft persistence across reload.
    [Tags]             mock_only    spec:idle-timeout
    Require Mock Mode    Forces the idle sign-out with a pinned demo-gateway config (standaloneAuth, sessionIdleMinutes=3) and a fake clock. Live signs in through Keycloak, the forced sign-out would end the saved session (.auth/auth_session.json), and waiting out the real server idle timeout is not practical.
    Open E2E Desktop Browser    runtime_monitors=${True}
    Pin Idle Gateway Config    3
    Goto E2E App    protected/requests/new?type=LSR
    Install Fake Clock
    Verify Role Element Visible    heading    New LSR    level=1    timeout=30
    Fill Role Element    textbox    /^Phone/    555-0100
    Sleep    1s

    # Fast-forward to warning (2 min 10 sec on 3-min idle timeout)
    Fast Forward Clock    130000
    Verify Role Element Visible    button    I'm still here    timeout=15

    # Fast-forward past expiry (+60s)
    Fast Forward Clock    60000
    Verify Role Element Visible    alertdialog    Signed out    timeout=15
    Verify Element Contains Text    [role="alertdialog"]    You've been signed out for inactivity. Your work is saved.
    Verify Role Element Hidden    button    I'm still here
    ${btn_count}=    Count Role Elements    button    within=[role="alertdialog"]
    Should Be Equal As Integers    ${btn_count}    1
    ${main_inert}=    Execute Javascript    return document.querySelector('main#main-content')?.closest('[inert]') != null;
    Should Be True    ${main_inert}
    ${before_unload}=    Was BeforeUnload Prompt Triggered
    Should Not Be True    ${before_unload}

    # Verify Sign in again button is present and draft is saved for restoration on return
    Verify Role Element Visible    button    Sign in again    within=[role="alertdialog"]
    Reload Page
    Wait For App Shell
    Verify Element Contains Text    [role="status"]    We restored your unsaved LSR    timeout=30
    ${phone_val}=    Get Role Element Attribute    textbox    /^Phone/    value
    Should Be Equal    ${phone_val}    555-0100

Idle Timeout Warning Shows Over Open Gunny Panel And Still Here Works
    [Documentation]    Port of idle-timeout.spec.ts (feedback #14, desktop 1440):
    ...                Opening Gunny AI panel then idling shows Session Expiring warning on top;
    ...                clicking I'm still here closes the warning and leaves Gunny open.
    [Tags]             mock_only    spec:idle-timeout
    Require Mock Mode    Raises the idle warning with a pinned demo-gateway config (standaloneAuth, sessionIdleMinutes=3) and a fake clock. Live signs in through Keycloak, so the warning can't be forced without replacing its real config, and waiting out the real server idle timeout is not practical.
    Open E2E Desktop Browser
    Pin Idle Gateway Config    3
    Goto E2E App    protected/today
    Install Fake Clock
    Click Role Element    button    Gunny (AI assistant)
    Verify Role Element Visible    dialog    Gunny

    Fast Forward Clock    130000
    Verify Role Element Visible    button    I'm still here    timeout=15
    Verify Role Element Focused    button    I'm still here
    Click Role Element    button    I'm still here
    Verify Role Element Hidden    alertdialog    Session Expiring
    Verify Role Element Visible    dialog    Gunny

# ==============================================================================
# admin-guards.spec.ts
# ==============================================================================
Non-Admin User Redirected To Access Denied On Admin Users Route
    [Documentation]    Port of admin-guards.spec.ts:
    ...                A unit supervisor without SystemSupportPersonnel visiting /protected/admin/users
    ...                lands on /accessdenied with the shell's Access Denied heading.
    [Tags]             mock_only    spec:admin-guards
    Require Mock Mode    Needs a user without System Support (the mock's seeded roles); the live account holds System Support, so the admin pages open for it.
    Open E2E Desktop Browser    navigate_to=protected/admin/users
    Wait For Url Pattern    /accessdenied$
    Verify Role Element Visible    heading    /is not available to you|can't open this page/    level=1    within=main

Non-Admin User Redirected To Access Denied On Keycloak Cache Route
    [Documentation]    Port of admin-guards.spec.ts:
    ...                A unit supervisor without SystemSupportPersonnel visiting /protected/admin/user/keycloak-cache
    ...                lands on /accessdenied with the shell's Access Denied heading.
    [Tags]             mock_only    spec:admin-guards
    Require Mock Mode    Needs a user without System Support (the mock's seeded roles); the live account holds System Support, so the admin pages open for it.
    Open E2E Desktop Browser    navigate_to=protected/admin/user/keycloak-cache
    Wait For Url Pattern    /accessdenied$
    Verify Role Element Visible    heading    /is not available to you|can't open this page/    level=1    within=main

# ==============================================================================
# test-as.spec.ts
# ==============================================================================
Test As Position Starts Shows Persistent Banner Switches And Stops
    [Documentation]    Port of test-as.spec.ts (J58, desktop 1440):
    ...                Tester opens Account menu > Test as…, selects Dispatcher + CLB-5 (practice),
    ...                starts, verifies POST /testing/acting, banner on Today and /protected/home,
    ...                44px target height on Switch & Stop, then stops cleanly with DELETE /testing/acting.
    [Tags]             spec:test-as
    [Teardown]         Stop Test As And Close Browser
    Check Test As Position Starts Shows Persistent Banner Switches And Stops    1440    900

Test As Position Starts Shows Persistent Banner Switches And Stops At 390x844
    [Tags]             spec:test-as
    [Teardown]         Stop Test As And Close Browser
    Check Test As Position Starts Shows Persistent Banner Switches And Stops    390    844

Test As Position Starts Shows Persistent Banner Switches And Stops At 768x1024
    [Tags]             spec:test-as
    [Teardown]         Stop Test As And Close Browser
    Check Test As Position Starts Shows Persistent Banner Switches And Stops    768    1024

Test As Updates Today Brief Immediately Without Page Reload
    [Documentation]    Port of test-as.spec.ts (b69 F2 / b70 F4, desktop 1440):
    ...                Switching positions via Test as updates Today's Brief for radios in-place without reloading.
    ...                Live: runs at the first practice unit Test as lists (skips if none) and always stops Test as in teardown;
    ...                after Stop it expects the account's own brief (read before starting) to be chosen again.
    ...                Local: signs in as demo.tester (TESTER + GENERALUSER: Test as and Today's "Brief for"), as
    ...                demo.all has Test as but no brief to switch.
    [Tags]             spec:test-as
    [Teardown]         Stop Test As And Close Browser
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    extra_roles=${TESTER_EXTRA_ROLES}    local_user=${LOCAL_TESTER_USER}    navigate_to=protected/today
    IF    ${is_mock}
        Verify Role Element Visible    radio    Supervisor / approver    checked=${True}
        ${home_job}=    Set Variable    Supervisor / approver
    ELSE
        ${home_job}=    Get Live Today Job Or Skip
    END
    Execute Javascript    window.__sameDocument = true;

    # Start as Watch officer
    Open Test As Sheet
    Verify Role Element Visible    dialog    Test as
    IF    ${is_mock}
        Click Role Element    radio    Watch officer    within=[role="dialog"]
    ELSE
        Pick Live Test As Position And Practice Unit    WATCHOFFICER
    END
    Click Role Element    button    Start testing    within=[role="dialog"]
    Verify Element Contains Text    [data-slot="test-as-banner"]    Testing as Watch officer
    IF    not ${is_mock}
        Live Test As Banner Should Be At A Practice Unit
    END
    Verify Role Element Visible    radio    COC watch
    Verify Role Element Hidden    radio    Supervisor / approver
    Verify Role Element Hidden    radio    Dispatcher

    # Switch to Dispatcher
    Open Test As Sheet
    Verify Role Element Visible    dialog    Test as
    IF    ${is_mock}
        Click Role Element    radio    Dispatcher    within=[role="dialog"]
    ELSE
        Click Live Test As Position    DISPATCHER
    END
    Click Role Element    button    Switch    within=[role="dialog"]
    Verify Element Contains Text    [data-slot="test-as-banner"]    Testing as Dispatcher
    IF    not ${is_mock}
        Live Test As Banner Should Be At A Practice Unit
    END
    Verify Role Element Visible    radio    Dispatcher
    Verify Role Element Hidden    radio    COC watch

    # Stop returns to the own brief (Supervisor in the mock) without document reload
    Click Role Element    button    Stop    within=[data-slot="test-as-banner"]
    Wait Until Page Does Not Contain Element    css:[data-slot="test-as-banner"]    timeout=15s
    Verify Role Element Visible    radio    ${home_job}    checked=${True}
    ${same_doc}=    Execute Javascript    return window.__sameDocument === true;
    Should Be True    ${same_doc}

Idle Sign In Restores The Unsaved LOGSTAT Value
    [Tags]    mock_only    spec:idle-timeout
    Require Mock Mode    Forces the idle sign-out with a pinned demo-gateway config and a fake clock, then follows Sign in again. On live that would sign the saved session (.auth/auth_session.json) out, and waiting out the real server idle timeout is not practical.
    Open E2E Desktop Browser    runtime_monitors=${True}
    Pin Idle Gateway Config    3
    Goto E2E App    protected/logstat/new
    Install Fake Clock
    Verify Role Element Visible    heading    /JP-8/    level=3
    ${row}=    Get WebElement    xpath://li[.//h3[contains(.,"JP-8")]]
    Fill Role Element    textbox    /On hand now/    4100    within=${row}
    Sleep    1s
    Fast Forward Clock    130000
    Verify Role Element Visible    button    I'm still here
    Fast Forward Clock    60000
    ${dialog}=    Wait For Role Element    alertdialog    Signed out
    Element Should Contain    ${dialog}    Your work is saved.
    Verify Role Element Hidden    button    I'm still here
    ${buttons}=    Count Role Elements    button    within=${dialog}
    Should Be Equal As Integers    ${buttons}    1
    ${inert}=    Execute Javascript    return !!document.querySelector('main').closest('[inert]');
    Should Be True    ${inert}
    ${return_path}=    Execute Javascript    return location.pathname + location.search;
    Click Role Element    button    Sign in again    within=${dialog}
    Wait For Url Pattern    /login[?]
    Alert Should Not Be Present
    ${next}=    Execute Javascript    return new URL(location.href).searchParams.get('next');
    Should Be Equal    ${next}    ${return_path}
    ${origin}=    Execute Javascript    return location.origin;
    Go To    ${origin}${next}
    Wait For Loader Dismissed
    Wait Until Page Contains    We restored your unsaved LOGSTAT    timeout=60s
    ${row}=    Get WebElement    xpath://li[.//h3[contains(.,"JP-8")]]
    ${value}=    Get Role Element Attribute    textbox    /On hand now/    value    within=${row}
    Should Be Equal    ${value}    4100

Practice Unit Switch Sends No Refused API Reads
    [Documentation]    Test as Dispatcher at a practice unit moves the unit chip there and back, and no API read is refused.
    ...                Live: uses the first practice unit Test as lists (skips if none), compares the chip with the one shown
    ...                before starting, and always stops Test as in teardown.
    [Tags]    spec:test-as
    [Teardown]    Stop Test As And Close Browser
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    extra_roles=${TESTER_EXTRA_ROLES}    runtime_monitors=${True}    navigate_to=protected/today
    IF    ${is_mock}
        Wait Until Keyword Succeeds    10s    200ms    Unit Chip Should Show    DSB
        ${home_chip}=    Set Variable    DSB
    ELSE
        ${home_chip}=    Get Live Unit Chip Text Or Skip
    END
    Open Test As Sheet
    IF    ${is_mock}
        Click Role Element    radio    Dispatcher    within=[role="dialog"]
        Select From List By Label    xpath://*[@role="dialog"]//select    CLB-5 (practice)
        ${practice_chip}=    Set Variable    CLB-5
        ${noise_ok}=    Set Variable    ${False}
    ELSE
        ${unit_label}=    Pick Live Test As Position And Practice Unit    DISPATCHER
        ${practice_chip}=    Evaluate    re.sub(r'\\s*\\(practice\\)$', '', $unit_label)    modules=re
        ${noise_ok}=    Set Variable    ${True}
    END
    Clear Runtime Monitors
    Click Role Element    button    Start testing    within=[role="dialog"]
    IF    ${is_mock}
        Verify Element Contains Text    [data-slot="test-as-banner"]    Testing as Dispatcher, CLB-5 (practice)
    ELSE
        Verify Element Contains Text    [data-slot="test-as-banner"]    Testing as Dispatcher
        Live Test As Banner Should Be At A Practice Unit
    END
    Wait Until Keyword Succeeds    10s    200ms    Unit Chip Should Show    ${practice_chip}
    Check Practice Unit API Responses    ${noise_ok}
    Click Role Element    button    Stop    within=[data-slot="test-as-banner"]
    Wait Until Page Does Not Contain Element    css:[data-slot="test-as-banner"]
    Wait Until Keyword Succeeds    10s    200ms    Unit Chip Should Show    ${home_chip}
    Check Practice Unit API Responses    ${noise_ok}

*** Keywords ***
Pin Idle Gateway Config
    [Documentation]    Pins window.GLADM_CONFIG with a short sessionIdleMinutes on first load (port of pinIdleConfig).
    [Arguments]        ${idle_minutes}=3
    ${script}=    Catenate    SEPARATOR=\n
    ...    (() => {
    ...      if (sessionStorage.getItem('e2e.idleConfig') === 'used') return;
    ...      sessionStorage.setItem('e2e.idleConfig', 'used');
    ...      const pinned = {
    ...        apiBase: '/sgen-tcp-api',
    ...        standaloneAuth: true,
    ...        logoutUrl: '/logout',
    ...        sessionIdleMinutes: ${idle_minutes},
    ...        activityUrl: '/session/activity',
    ...      };
    ...      Object.defineProperty(window, 'GLADM_CONFIG', { configurable: true, get: () => pinned, set: () => undefined });
    ...    })();
    Add CDP Init Script    ${script}

Check Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Check Live Password Only Sheet Opens And Cancels    ${width}    ${height}
        RETURN
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    extra_roles=${ADMIN_EXTRA_ROLES}    navigate_to=protected/admin/users/11
    Verify Element Contains Text    [data-testid="two-step-sign-in"]    Required
    Click Role Element    button    Allow password only…    within=[data-testid="two-step-sign-in"]

    Verify Role Element Visible    dialog    /sign in with a password only/
    Verify Element Contains Text    [role="dialog"]    less secure
    ${last_day}=    Get Role Element Attribute    textbox    /Last day of password only/    value    within=[role="dialog"]
    Should Not Be Empty    ${last_day}
    Fill Role Element    textbox    /Reason/    Works in a building where phones are not allowed    within=[role="dialog"]
    Run Accessibility Audit    include_selector=[role="dialog"]
    Click Role Element    button    Allow password only    within=[role="dialog"]
    Verify Role Element Hidden    dialog    /sign in with a password only/

    Verify Element Contains Text    [data-sonner-toast]    Recorded in the audit log.
    Dismiss Sonner Notifications
    Verify Element Contains Text    [data-testid="two-step-sign-in"]    Password only, until \\d{1,2} [A-Z][a-z]{2} \\d{4}    is_regex=${True}
    Verify Element Contains Text    [data-testid="two-step-sign-in"]    Reason: Works in a building where phones are not allowed
    Run Accessibility Audit    include_selector=[data-testid="two-step-sign-in"]

    Click Role Element    button    Require two-step again…    within=[data-testid="two-step-sign-in"]
    Verify Role Element Visible    alertdialog    /Require two-step sign-in/
    Click Role Element    button    Require two-step    within=[role="alertdialog"]
    Verify Element Contains Text    [data-testid="two-step-sign-in"]    Required
    Verify Role Element Visible    button    Allow password only…    within=[data-testid="two-step-sign-in"]

Check Two-Step Sign-In Account Box Points To Two-Step Section
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Check Live Account Box Points To Two-Step Section    ${width}    ${height}
        RETURN
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    extra_roles=${ADMIN_EXTRA_ROLES}    navigate_to=protected/admin/users/11
    Wait Until Element Is Visible    css:[data-testid="sign-in-account-status"]    timeout=15s
    Wait Until Element Is Visible    css:[data-testid="two-step-sign-in"]    timeout=15s
    Click Role Element    button    /^Account of /
    Verify Role Element Visible    dialog    /^Sign-in account: /
    Verify Element Contains Text    [role="dialog"]    Password only is set on their page, with a reason and an end date.
    ${tfa_btns}=    Count Role Elements    button    /Two-factor/    within=[role="dialog"]
    Should Be Equal As Integers    ${tfa_btns}    0
    Run Accessibility Audit    include_selector=[role="dialog"]
    Click Role Element    button    Go to Two-step sign-in    within=[role="dialog"]
    Verify Role Element Hidden    dialog    /^Sign-in account: /
    Verify Element Top In Viewport    [data-testid="two-step-sign-in"]

Check Two-Step Sign-In Users List Counts And Filters Password-Only People
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Check Live Users List Filters Password-Only People    ${width}    ${height}
        RETURN
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    extra_roles=${ADMIN_EXTRA_ROLES}    navigate_to=protected/admin/users
    Verify Element Contains Text    [data-testid="password-only-count"]    1 signs in with a password only
    Click Role Element    button    Review them
    IF    int($width) < 1024
        Click Role Element    button    Filters, 1 on
        Verify Role Element Visible    dialog    Filters
    END
    ${signin_val}=    Get Role Element Attribute    combobox    Sign-in    value
    Should Be Equal    ${signin_val}    password-only
    IF    int($width) < 1024
        Click Role Element    button    Show 1 person    within=[role="dialog"]
        Verify Role Element Hidden    dialog    Filters
    END
    Verify Element Contains Text    main    1 person
    Verify Element Contains Text    main    demo.clb
    Verify Element Contains Text    main    Password only

Check Forgot Password Public Page Sends Request And Gives Generic Confirmation
    [Arguments]    ${width}    ${height}
    [Documentation]    Live: the same checks up to the filled form; the request is never sent (it would reach System Support).
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    width=${width}    height=${height}
    Goto E2E Public Page    forgot-password
    Verify Role Element Visible    heading    Forgot your password?    level=1
    Verify Classification Banners Centered    expect_mock_text=${is_mock}
    Verify No Horizontal Overflow
    Run Accessibility Audit

    Click Role Element    button    Send request
    Verify Element Contains Text    [role="alert"]    Fix 3 problems
    ${u_inv}=    Get Role Element Attribute    textbox    User name    aria-invalid
    ${n_inv}=    Get Role Element Attribute    textbox    Your full name    aria-invalid
    Should Be Equal    ${u_inv}    true
    Should Be Equal    ${n_inv}    true

    Fill Role Element    textbox    Your full name    Dana Reyes
    Fill Role Element    textbox    Unit    CLB-7
    Fill Role Element    textbox    How can we reach you?    760-555-0123
    Verify Role Element Hidden    alert
    Click Role Element    checkbox    /I also lost my authenticator app/
    IF    not ${is_mock}
        # Read-only on live: stop before Send request; the form is complete and valid.
        Verify Role Element Visible    checkbox    /I also lost my authenticator app/    checked=${True}
        Verify Role Element Visible    button    Send request
        Verify No Horizontal Overflow
        RETURN
    END
    Click Role Element    button    Send request

    Verify Role Element Visible    heading    Request sent    level=1
    Verify Element Contains Text    [data-testid="forgot-password-received"]    System Support will check who you are before giving you a temporary password.
    Verify No Horizontal Overflow
    Run Accessibility Audit

Check Forgot Password Admin Picks Suggested Account For Unmatched Request
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Check Live Unmatched Password Request Opens Which Account Dialog    ${width}    ${height}
        RETURN
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    extra_roles=${ADMIN_EXTRA_ROLES}    navigate_to=protected/admin/password-resets
    Verify Element Contains Text    [data-testid="password-reset-nomatch-9"]    No account has the user name they typed.
    ${card}=    Wait For Role Element    region    Katie Doyle    within=main
    Click Role Element    button    Reset password…    within=${card}

    Verify Role Element Visible    dialog    Which account is this?
    Verify Element Contains Text    [data-testid="pick-account-katie.doyle"]    Suggested match
    Verify Element Contains Text    [data-testid="pick-account-katie.doyle"]    Name matches
    Verify No Horizontal Overflow
    Run Accessibility Audit    include_selector=[role="dialog"]

    # Focus trap inside modal dialog
    FOR    ${i}    IN RANGE    6
        Press Key Combo    Tab
        ${inside}=    Execute Javascript    return document.querySelector('[role="dialog"]').contains(document.activeElement);
        Should Be True    ${inside}
    END

    Click Element    css:[data-testid="pick-account-katie.doyle"]
    Click Role Element    button    Continue    within=[role="dialog"]
    Verify Role Element Visible    dialog    Reset katie.doyle's password?
    Verify Element Contains Text    [role="dialog"]    You picked katie.doyle for Katie Doyle's request.
    Click Role Element    checkbox    I confirmed who is asking    within=[role="dialog"]
    Run Accessibility Audit    include_selector=[role="dialog"]
    Click Role Element    button    Make temporary password    within=[role="dialog"]

    Verify Role Element Visible    dialog    Temporary password for katie.doyle
    ${pwd}=    Get Text    css:[data-testid="temporary-password"]
    Should Not Be Empty    ${pwd}
    Click Role Element    button    Done    within=[role="dialog"]
    Verify Role Element Hidden    region    Katie Doyle    within=main
    Click Role Element    tab    Reset    within=main
    Verify Element Contains Text    [data-testid="password-reset-resolved-9"]    katie.doyle, picked by System Support
    Verify No Horizontal Overflow

Check Forgot Password Admin Resets Matched Request With Repeat Warning
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Check Live Matched Password Request Opens Reset Dialog    ${width}    ${height}
        RETURN
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    extra_roles=${ADMIN_EXTRA_ROLES}    navigate_to=protected/admin/password-resets
    Verify Role Element Visible    heading    Forgot password    level=1    within=main
    ${card}=    Wait For Role Element    region    Dana Dispatcher    within=main
    Verify Element Contains Text    [data-testid="password-reset-repeats-7"]    2 more requests for this name since
    Verify Element Contains Text    [data-testid="password-reset-repeats-7"]    The contacts differ
    Verify No Horizontal Overflow
    Run Accessibility Audit    include_selector=main

    Click Role Element    button    Reset password…    within=${card}
    Verify Role Element Visible    dialog    Reset demo.dispatcher's password?
    Verify Role Element Visible    checkbox    Also reset their authenticator app    within=[role="dialog"]    checked=${True}
    Click Role Element    checkbox    I confirmed who is asking    within=[role="dialog"]
    Run Accessibility Audit    include_selector=[role="dialog"]
    Click Role Element    button    Make temporary password    within=[role="dialog"]

    Verify Role Element Visible    dialog    Temporary password for demo.dispatcher
    ${pwd}=    Get Text    css:[data-testid="temporary-password"]
    Should Not Be Empty    ${pwd}
    Verify Element Contains Text    [role="dialog"]    Never e-mail or message it.
    Run Accessibility Audit    include_selector=[role="dialog"]
    Click Role Element    button    Done    within=[role="dialog"]
    Wait Until Page Does Not Contain Element    css:[data-testid="temporary-password"]    timeout=10s
    Verify Role Element Hidden    region    Dana Dispatcher    within=main

Check Add User Spots Existing Account And Shows Refusal In View
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Check Live Add User Spots Existing Account    ${width}    ${height}
        RETURN
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    extra_roles=${ADMIN_EXTRA_ROLES}    navigate_to=protected/admin/users
    Click Role Element    button    Add user
    Verify Role Element Visible    dialog    Add user
    Fill Role Element    textbox    /User name/    katie.doyle    within=[role="dialog"]

    Verify Element Contains Text    [data-testid="existing-account-username"]    katie.doyle already has an account (created
    Verify Role Element Visible    link    Open it: katie.doyle's account    within=[data-testid="existing-account-username"]
    Verify Element Contains Text    [data-testid="existing-account-username"]    katie.doyle2 is free
    ${fits}=    Execute Javascript
    ...    const n = document.querySelector('[data-testid="existing-account-username"]').getBoundingClientRect();
    ...    const d = document.querySelector('[role="dialog"]').getBoundingClientRect();
    ...    return n.x + n.width <= d.x + d.width + 1;
    Should Be True    ${fits}

    Click Role Element    button    Add user    within=[role="dialog"]
    Verify Role Element Focused    textbox    /User name/    within=[role="dialog"]
    ${invalid}=    Get Role Element Attribute    textbox    /User name/    aria-invalid    within=[role="dialog"]
    Should Be Equal    ${invalid}    true
    ${name_el}=    Wait For Role Element    textbox    /User name/    within=[role="dialog"]
    Verify Element Top In Viewport    ${name_el}
    Verify Element Contains Text    body    Not added: that user name has an account.
    Run Accessibility Audit    include_selector=[role="dialog"]

    Click Role Element    button    Use katie.doyle2    within=[data-testid="existing-account-username"]
    ${val}=    Get Role Element Attribute    textbox    /User name/    value    within=[role="dialog"]
    Should Be Equal    ${val}    katie.doyle2
    Wait Until Page Does Not Contain Element    css:[data-testid="existing-account-username"]    timeout=10s

Check Test As Position Starts Shows Persistent Banner Switches And Stops
    [Arguments]    ${width}    ${height}
    [Documentation]    Live: picks Dispatcher and the first practice unit Test as lists (skips if none); the test's teardown
    ...                always stops Test as.
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    width=${width}    height=${height}    extra_roles=${TESTER_EXTRA_ROLES}    runtime_monitors=${True}    navigate_to=protected/today
    Open Test As Sheet

    Verify Role Element Visible    dialog    Test as
    IF    ${is_mock}
        Click Role Element    radio    Dispatcher    within=[role="dialog"]
        Select From List By Label    xpath://*[@role="dialog"]//select    CLB-5 (practice)
    ELSE
        Pick Live Test As Position And Practice Unit    DISPATCHER
    END
    Run Accessibility Audit    include_selector=[data-slot="test-as-sheet"]
    Verify No Horizontal Overflow

    Clear Runtime Monitors
    Click Role Element    button    Start testing    within=[role="dialog"]
    IF    ${is_mock}
        Verify Element Contains Text    [data-slot="test-as-banner"]    Testing as Dispatcher, CLB-5 (practice)
    ELSE
        Verify Element Contains Text    [data-slot="test-as-banner"]    Testing as Dispatcher
        Live Test As Banner Should Be At A Practice Unit
    END
    Verify Element Contains Text    [data-slot="test-as-banner"]    ends (\\d{4}Z|\\d{4} local [(]\\d{4}Z[)])    is_regex=${True}
    ${posts}=    Get Captured Fetch Requests    /testing/acting    POST
    Should Not Be Empty    ${posts}
    Run Accessibility Audit    include_selector=[data-slot="test-as-banner"]

    ${switch_h}=    Execute Javascript
    ...    const b = [...document.querySelectorAll('[data-slot="test-as-banner"] button')].find((x) => x.innerText.trim() === 'Switch');
    ...    return b ? b.getBoundingClientRect().height : 0;
    Should Be True    ${switch_h} >= 44
    # Switch is disabled while Test as is still updating, and the Today page redraws once the new role lands,
    # so a single early click can do nothing. Wait for it to be enabled, then click until the sheet opens.
    Wait Until Element Is Enabled    css:[data-slot="test-as-switch"]    timeout=15s
    Wait Until Keyword Succeeds    20s    1s    Open Test As From Banner Switch
    Press Key Combo    Escape
    Verify Role Element Hidden    dialog    Test as

    Goto E2E App    protected/home
    Wait Until Element Is Visible    css:[data-slot="test-as-banner"]    timeout=15s

    ${stop_h}=    Execute Javascript
    ...    const b = [...document.querySelectorAll('[data-slot="test-as-banner"] button')].find((x) => x.innerText.trim() === 'Stop');
    ...    return b ? b.getBoundingClientRect().height : 0;
    Should Be True    ${stop_h} >= 44
    Wait Until Element Is Enabled    css:[data-slot="test-as-stop"]    timeout=15s
    Clear Runtime Monitors
    Click Role Element    button    Stop    within=[data-slot="test-as-banner"]
    Wait Until Page Does Not Contain Element    css:[data-slot="test-as-banner"]    timeout=15s
    ${deletes}=    Get Captured Fetch Requests    /testing/acting    DELETE
    Should Not Be Empty    ${deletes}

Open Test As From Banner Switch
    [Documentation]    Clicks Switch on the Test as banner and checks that the Test as sheet opens.
    Click Element    css:[data-slot="test-as-switch"]
    Verify Role Element Visible    dialog    Test as    timeout=3

Unit Chip Should Show
    [Arguments]    ${unit}
    ${value}=    Execute Javascript    const chip=document.querySelector('[data-slot="unit-chip"]'); return chip && [chip.textContent,...Array.from(chip.querySelectorAll('input'), el=>el.value)].join(' ');
    Should Contain    ${value}    ${unit}

Check Practice Unit API Responses
    [Arguments]    ${ignore_noise}=${False}
    Sleep    1s
    Wait Until Keyword Succeeds    10s    250ms    All Practice Unit Requests Should Have Finished
    ${errors}=    Get Runtime Errors    ignore_legacy_noise=${ignore_noise}
    Should Be Empty    ${errors}

All Practice Unit Requests Should Have Finished
    ${calls}=    Get Captured Fetch Requests    /sgen-tcp-api/
    Should Not Be Empty    ${calls}
    ${is_mock}=    Is Mock Mode
    FOR    ${call}    IN    @{calls}
        # Live: a System Support account's Practice pill polls /admin/practice-convoys, which Test as refuses (403).
        # The mock user has no pill, so this is only tolerated live, and logged so it can be raised with GLADM.
        IF    not ${is_mock} and $call['status'] == 403 and '/admin/practice-convoys' in $call['url']
            Awaiting Feedback    ${call}[method] ${call}[url] returned 403 while testing as another position (the Practice pill keeps polling).
            CONTINUE
        END
        # A read the app cancels itself (the unit changed under it) ends in an AbortError, not a refusal.
        IF    $call['status'] == -1 and $call.get('error') == 'AbortError'
            Log    ${call}[method] ${call}[url] was cancelled by the app (AbortError), not refused.
            CONTINUE
        END
        Should Be True    $call['status'] is not None and 0 < $call['status'] < 400    ${call}[method] ${call}[url] returned ${call}[status]
    END

# ==============================================================================
# Live-mode helpers (read-only on the live site; no fixture records)
# ==============================================================================
Live Page Should Have Settled
    [Documentation]    Returns 'denied' when GLADM shows its access-denied page, 'ok' once the page has its main h1; fails meanwhile.
    ${state}=    Execute Javascript
    ...    const hs = [...document.querySelectorAll('h1')];
    ...    if (hs.some((h) => /is not available to you|can.t open this page/.test(h.textContent || ''))) return 'denied';
    ...    return document.querySelector('main h1') ? 'ok' : '';
    Should Not Be Empty    ${state}
    RETURN    ${state}

Open Live Admin Page Or Skip
    [Documentation]    Opens an app page and skips the test when GLADM refuses it to the live account.
    [Arguments]    ${path}    ${what}
    Goto E2E App    ${path}
    ${state}=    Wait Until Keyword Succeeds    30s    500ms    Live Page Should Have Settled
    Skip If    $state == 'denied'    ${what} is not available to the live account (GLADM shows its access-denied page).

First Admin User Link Should Be Listed
    ${path}=    Execute Javascript
    ...    const a = [...document.querySelectorAll('main a[href]')].find((x) => /\\/protected\\/admin\\/users\\/\\d+$/.test(x.pathname));
    ...    return a ? a.pathname : '';
    Should Not Be Empty    ${path}
    RETURN    ${path}

First Listed Username Should Be Shown
    ${name}=    Execute Javascript
    ...    const s = document.querySelector('main [data-slot="username"]');
    ...    if (s && s.textContent.trim()) return s.textContent.trim();
    ...    const a = [...document.querySelectorAll('main a[href]')].find((x) => /\\/protected\\/admin\\/users\\/\\d+$/.test(x.pathname));
    ...    if (!a) return '';
    ...    const t = a.textContent.trim();
    ...    const m = t.match(/^(\\S+) \\(/);
    ...    return m ? m[1] : t;
    Should Not Be Empty    ${name}
    RETURN    ${name}

Open First Live Admin User Page
    [Documentation]    Opens Admin > Users and then the first person it lists (picked at run time).
    Open Live Admin Page Or Skip    protected/admin/users    Admin > Users
    ${found}    ${path}=    Run Keyword And Ignore Error
    ...    Wait Until Keyword Succeeds    30s    500ms    First Admin User Link Should Be Listed
    Skip If    $found != 'PASS'    Admin > Users lists nobody with a page on the live site.
    ${url}=    Build App URL    ${path}
    Go To    ${url}
    Wait For App Shell
    Wait Until Element Is Visible    css:[data-testid="two-step-sign-in"]    timeout=30s

Check Live Password Only Sheet Opens And Cancels
    [Documentation]    Live, read-only: on the first listed person's page opens "Allow password only…", checks the sheet
    ...                (less-secure warning, default last day, reason field, WCAG audit) and cancels. Nothing is saved.
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    width=${width}    height=${height}
    Open First Live Admin User Page
    ${offered}=    Count Role Elements    button    Allow password only…    within=[data-testid="two-step-sign-in"]
    Skip If    ${offered} == 0    The first listed person already signs in with a password only or has an administrator account, so "Allow password only…" is not offered.
    Verify Element Contains Text    [data-testid="two-step-sign-in"]    Required
    Click Role Element    button    Allow password only…    within=[data-testid="two-step-sign-in"]
    Verify Role Element Visible    dialog    /sign in with a password only/
    Verify Element Contains Text    [role="dialog"]    less secure
    ${last_day}=    Get Role Element Attribute    textbox    /Last day of password only/    value    within=[role="dialog"]
    Should Not Be Empty    ${last_day}
    Verify Role Element Visible    textbox    /Reason/    within=[role="dialog"]
    Run Accessibility Audit    include_selector=[role="dialog"]
    Click Role Element    button    Cancel    exact=${True}    within=[role="dialog"]
    Verify Role Element Hidden    dialog    /sign in with a password only/
    Verify Element Contains Text    [data-testid="two-step-sign-in"]    Required
    Verify Role Element Visible    button    Allow password only…    within=[data-testid="two-step-sign-in"]

Check Live Account Box Points To Two-Step Section
    [Documentation]    Live: the first listed person's Account dialog has no Two-factor toggle and jumps to Two-step sign-in.
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    width=${width}    height=${height}
    Open First Live Admin User Page
    ${has_account}=    Run Keyword And Return Status
    ...    Wait Until Element Is Visible    css:[data-testid="sign-in-account-status"]    timeout=15s
    Skip If    not ${has_account}    The first listed person has no readable sign-in account on the live site.
    Click Role Element    button    /^Account of /
    Verify Role Element Visible    dialog    /^Sign-in account: /
    Verify Element Contains Text    [role="dialog"]    Password only is set on their page, with a reason and an end date.
    ${tfa_btns}=    Count Role Elements    button    /Two-factor/    within=[role="dialog"]
    Should Be Equal As Integers    ${tfa_btns}    0
    Run Accessibility Audit    include_selector=[role="dialog"]
    Click Role Element    button    Go to Two-step sign-in    within=[role="dialog"]
    Verify Role Element Hidden    dialog    /^Sign-in account: /
    Verify Element Top In Viewport    [data-testid="two-step-sign-in"]

Check Live Users List Filters Password-Only People
    [Documentation]    Live: when the list says some people sign in with a password only, Review them sets the Sign-in
    ...                filter and the list shows Password only. Skips when nobody does.
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    width=${width}    height=${height}
    Open Live Admin Page Or Skip    protected/admin/users    Admin > Users
    ${has_count}=    Run Keyword And Return Status
    ...    Wait Until Element Is Visible    css:[data-testid="password-only-count"]    timeout=20s
    Skip If    not ${has_count}    Nobody on the live site signs in with a password only, so the count and Review them are not shown.
    Verify Element Contains Text    [data-testid="password-only-count"]    \\d[\\d,]* signs? in with a password only    is_regex=${True}
    Click Role Element    button    Review them
    IF    int($width) < 1024
        Click Role Element    button    Filters, 1 on
        Verify Role Element Visible    dialog    Filters
    END
    ${signin_val}=    Get Role Element Attribute    combobox    Sign-in    value
    Should Be Equal    ${signin_val}    password-only
    IF    int($width) < 1024
        Click Role Element    button    /^Show (1 person|[\\d,]+ people)$/    within=[role="dialog"]
        Verify Role Element Hidden    dialog    Filters
    END
    Verify Element Contains Text    main    \\d[\\d,]* (person|people)    is_regex=${True}
    Verify Element Contains Text    main    Password only

Check Live Add User Spots Existing Account
    [Documentation]    Live, read-only: types the first listed person's user name into Add user, checks the existing-account
    ...                note stays inside the dialog, and uses the free suggestion when the server offers one. Never submits.
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    width=${width}    height=${height}
    Open Live Admin Page Or Skip    protected/admin/users    Admin > Users
    ${found}    ${username}=    Run Keyword And Ignore Error
    ...    Wait Until Keyword Succeeds    30s    500ms    First Listed Username Should Be Shown
    Skip If    $found != 'PASS'    Admin > Users lists nobody on the live site.
    ${can_add}=    Run Keyword And Return Status    Verify Role Element Visible    button    Add user    timeout=10
    Skip If    not ${can_add}    Add user is not offered to the live account.
    Click Role Element    button    Add user
    Verify Role Element Visible    dialog    Add user
    Fill Role Element    textbox    /User name/    ${username}    within=[role="dialog"]

    Wait Until Element Is Visible    css:[data-testid="existing-account-username"]    timeout=20s
    Verify Element Contains Text    [data-testid="existing-account-username"]    ${username} already has an account
    ${fits}=    Execute Javascript
    ...    const n = document.querySelector('[data-testid="existing-account-username"]').getBoundingClientRect();
    ...    const d = document.querySelector('[role="dialog"]').getBoundingClientRect();
    ...    return n.x + n.width <= d.x + d.width + 1;
    Should Be True    ${fits}
    Run Accessibility Audit    include_selector=[role="dialog"]

    ${offers}=    Count Role Elements    button    /^Use /    within=[data-testid="existing-account-username"]
    IF    ${offers} > 0
        ${use_btn}=    Wait For Role Element    button    /^Use /    within=[data-testid="existing-account-username"]
        ${use_text}=    Get Text    ${use_btn}
        ${suggestion}=    Evaluate    $use_text.strip()[4:].strip()
        Click Element    ${use_btn}
        ${val}=    Get Role Element Attribute    textbox    /User name/    value    within=[role="dialog"]
        Should Be Equal    ${val}    ${suggestion}
        Wait Until Page Does Not Contain Element    css:[data-testid="existing-account-username"]    timeout=10s
    END

Password Reset List Should Have Settled
    ${ready}=    Execute Javascript
    ...    return !!document.querySelector('main [data-testid^="password-reset-"], main [data-slot="empty-state"]');
    Should Be True    ${ready}

Get Live Password Reset Card
    [Documentation]    Returns the first waiting request card whose user name matched (kind=match) or did not (kind=nomatch), or None.
    [Arguments]    ${kind}
    Run Keyword And Ignore Error    Wait Until Keyword Succeeds    30s    500ms    Password Reset List Should Have Settled
    ${card}=    Execute Javascript
    ...    const t = document.querySelector('main [data-testid^="password-reset-' + arguments[0] + '-"]');
    ...    return t ? t.closest('section') : null;
    ...    ARGUMENTS    ${kind}
    RETURN    ${card}

Open Live Password Resets Page
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    width=${width}    height=${height}
    Open Live Admin Page Or Skip    protected/admin/password-resets    Admin > Forgot password
    Verify Role Element Visible    heading    Forgot password    level=1    within=main
    Verify Role Element Visible    tab    Waiting    within=main
    Verify Role Element Visible    tab    Reset    within=main
    Verify Role Element Visible    tab    Closed    within=main

Check Live Unmatched Password Request Opens Which Account Dialog
    [Documentation]    Live, read-only: on the first waiting request with no matching account, Reset password… opens
    ...                "Which account is this?" (focus trapped, WCAG audit); Escape closes it. No password is made.
    [Arguments]    ${width}    ${height}
    Open Live Password Resets Page    ${width}    ${height}
    ${card}=    Get Live Password Reset Card    nomatch
    Skip If    $card is None    No waiting forgot-password request on the live site has an unmatched user name.
    Click Role Element    button    Reset password…    within=${card}
    Verify Role Element Visible    dialog    Which account is this?
    Verify No Horizontal Overflow
    Run Accessibility Audit    include_selector=[role="dialog"]
    FOR    ${i}    IN RANGE    6
        Press Key Combo    Tab
        ${inside}=    Execute Javascript    return document.querySelector('[role="dialog"]').contains(document.activeElement);
        Should Be True    ${inside}
    END
    Press Key Combo    Escape
    Verify Role Element Hidden    dialog    Which account is this?

Check Live Matched Password Request Opens Reset Dialog
    [Documentation]    Live, read-only: on the first waiting request that matched an account, Reset password… opens the
    ...                confirm dialog with "I confirmed who is asking" and Make temporary password; Escape closes it unused.
    [Arguments]    ${width}    ${height}
    Open Live Password Resets Page    ${width}    ${height}
    Verify No Horizontal Overflow
    ${card}=    Get Live Password Reset Card    match
    Skip If    $card is None    No waiting forgot-password request on the live site matched an account.
    Click Role Element    button    Reset password…    within=${card}
    Verify Role Element Visible    dialog    /^Reset .+'s password\\?$/
    Verify Role Element Visible    checkbox    I confirmed who is asking    within=[role="dialog"]    checked=${False}
    Verify Role Element Visible    button    Make temporary password    within=[role="dialog"]
    Run Accessibility Audit    include_selector=[role="dialog"]
    Press Key Combo    Escape
    Verify Role Element Hidden    dialog    /^Reset .+'s password\\?$/
    Page Should Not Contain Element    css:[data-testid="temporary-password"]

Open Test As Sheet
    [Documentation]    Account menu > Test as…; in live mode skips when the account is not offered Test as.
    Open Account Menu
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${offered}=    Run Keyword And Return Status    Verify Role Element Visible    menuitem    /Test as…/    timeout=5
        Skip If    not ${offered}    The live account is not offered Test as in the Account menu.
    END
    Click Role Element    menuitem    /Test as…/

Click Live Test As Position
    [Arguments]    ${position_key}
    # The sheet reads its positions from the server after it opens: wait for the list before deciding it is missing.
    Run Keyword And Ignore Error    Wait Until Page Contains Element    css:[role="dialog"] [data-position]    timeout=15s
    ${offered}=    Execute Javascript
    ...    return !!document.querySelector('[role="dialog"] [data-position="' + arguments[0] + '"]');
    ...    ARGUMENTS    ${position_key}
    Skip If    not ${offered}    Test as on the live site does not offer the ${position_key} position.
    # The phone sheet slides up as it opens, so a click can land on the radio group mid-animation: retry until chosen.
    Wait Until Keyword Succeeds    10s    500ms    Choose Live Test As Position    ${position_key}

Choose Live Test As Position
    [Arguments]    ${position_key}
    ${locator}=    Set Variable    css:[role="dialog"] [data-position="${position_key}"]
    Scroll Element Into View    ${locator}
    Click Element    ${locator}
    Element Attribute Value Should Be    ${locator}    aria-checked    true

Live Practice Units Should Be Loaded
    ${label}=    Execute Javascript
    ...    const s = document.querySelector('[role="dialog"] select');
    ...    if (!s || s.disabled) return null;
    ...    const o = [...s.options].find((x) => x.value !== '' && !x.disabled);
    ...    return o ? o.textContent.trim() : '';
    Should Not Be Equal    ${label}    ${None}
    RETURN    ${label}

Pick Live Test As Position And Practice Unit
    [Documentation]    Picks the position (by its server key) and the first practice unit Test as lists. Skips when there
    ...                is none: on live, Test as may only run at a practice unit. Returns the unit's label.
    [Arguments]    ${position_key}
    Click Live Test As Position    ${position_key}
    ${status}    ${unit_label}=    Run Keyword And Ignore Error
    ...    Wait Until Keyword Succeeds    20s    500ms    Live Practice Units Should Be Loaded
    Skip If    $status != 'PASS' or $unit_label == ''    No practice unit is listed in Test as on the live site, and Test as may only run at a practice unit.
    Select From List By Label    xpath://*[@role="dialog"]//select    ${unit_label}
    ${chosen}=    Execute Javascript    return document.querySelector('[role="dialog"] select').value;
    Should Not Be Empty    ${chosen}    msg=No practice unit is chosen in Test as; refusing to start at the account's own unit.
    RETURN    ${unit_label}

Live Test As Banner Should Be At A Practice Unit
    [Documentation]    Safety net: if Test as ever runs at a real unit, stop it at once and fail.
    Wait Until Element Is Visible    css:[data-slot="test-as-banner"]    timeout=20s
    ${text}=    Get Text    css:[data-slot="test-as-banner"]
    IF    'Real unit' in $text
        Run Keyword And Ignore Error    Click Role Element    button    Stop    within=[data-slot="test-as-banner"]
        Fail    Test as started at a real unit (banner: ${text}); it was stopped.
    END

Get Live Today Job Or Skip
    [Documentation]    The brief Today shows as chosen for the live account (its own job), read before Test as starts.
    ${status}    ${job}=    Run Keyword And Ignore Error    Wait Until Keyword Succeeds    20s    500ms    Today Job Should Be Chosen
    Skip If    $status != 'PASS'    Today shows no "Brief for" job switcher for the live account.
    RETURN    ${job}

Today Job Should Be Chosen
    ${job}=    Execute Javascript
    ...    const box = document.querySelector('[data-slot="today-job"]');
    ...    const r = box && box.querySelector('[role="radio"][aria-checked="true"]');
    ...    return r ? (r.textContent || '').replace(/\\s+/g, ' ').trim() : '';
    Should Not Be Empty    ${job}
    RETURN    ${job}

Get Live Unit Chip Text Or Skip
    ${status}    ${chip}=    Run Keyword And Ignore Error    Wait Until Keyword Succeeds    15s    500ms    Unit Chip Text Should Be Shown
    Skip If    $status != 'PASS'    Today shows no unit chip for the live account.
    RETURN    ${chip}

Unit Chip Text Should Be Shown
    ${value}=    Execute Javascript    const chip=document.querySelector('[data-slot="unit-chip"]'); return chip ? [chip.textContent,...Array.from(chip.querySelectorAll('input'), el=>el.value)].join(' ') : '';
    Should Not Be Empty    ${value.strip()}
    RETURN    ${value}

Stop Test As And Close Browser
    [Documentation]    Teardown for Test as tests: on live, always ends any Test as session before closing the browser.
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Run Keyword And Ignore Error    Stop Live Test As Session
    END
    Close E2E Browser

Stop Live Test As Session
    [Documentation]    GET /testing/acting and, if a session is open, DELETE it (the app's own Stop). Test as re-issues the
    ...                session cookie, so the cookies are saved again afterwards while the app still opens signed in.
    ${url}=    Build App URL    protected/today
    Go To    ${url}
    ${result}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const cfg = window.GLADM_CONFIG || {};
    ...    const prefix = typeof cfg.basePath === 'string' ? cfg.basePath : '';
    ...    const api = (typeof cfg.apiBase === 'string' ? cfg.apiBase : prefix + '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const url = api + '/testing/acting';
    ...    fetch(url, { credentials: 'include', cache: 'no-store' })
    ...      .then((r) => (r.ok ? r.json() : null))
    ...      .then((s) => {
    ...        if (!s || !s.session) { done('no Test as session'); return; }
    ...        return fetch(url, { method: 'DELETE', credentials: 'include' }).then((r) => done('stopped: HTTP ' + r.status));
    ...      })
    ...      .catch((e) => done('error: ' + e));
    Log    Test as teardown: ${result}    console=True
    IF    $result.startswith('error') or ($result.startswith('stopped') and not $result.endswith(('200', '204')))
        Log    Test as may still be on for the live account: ${result}. Stop it from the banner.    WARN
    END
    Go To    ${url}
    ${signed_in}=    Run Keyword And Return Status    Wait For Protected App Shell
    IF    ${signed_in}
        Save Session Cookies    ${CURRENT_SESSION_FILE}
    END
