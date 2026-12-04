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
    [Tags]             mock_only    spec:two-step-sign-in
    Check Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores    1440    900

Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores At 390x844
    [Tags]             spec:two-step-sign-in    mock_only
    Check Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores    390    844

Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores At 844x390
    [Tags]             spec:two-step-sign-in    mock_only
    Check Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores    844    390

Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores At 768x1024
    [Tags]             spec:two-step-sign-in    mock_only
    Check Two-Step Sign-In Allows Password Only With Reason And End Date Then Restores    768    1024

Two-Step Sign-In Account Box Points To Two-Step Section
    [Documentation]    Port of two-step-sign-in.spec.ts (desktop 1440):
    ...                Sign-in account dialog has no separate two-factor toggle and jumps to Two-step sign-in.
    [Tags]             mock_only    spec:two-step-sign-in
    Check Two-Step Sign-In Account Box Points To Two-Step Section    1440    900

Two-Step Sign-In Account Box Points To Two-Step Section At 390x844
    [Tags]             spec:two-step-sign-in    mock_only
    Check Two-Step Sign-In Account Box Points To Two-Step Section    390    844

Two-Step Sign-In Account Box Points To Two-Step Section At 844x390
    [Tags]             spec:two-step-sign-in    mock_only
    Check Two-Step Sign-In Account Box Points To Two-Step Section    844    390

Two-Step Sign-In Account Box Points To Two-Step Section At 768x1024
    [Tags]             spec:two-step-sign-in    mock_only
    Check Two-Step Sign-In Account Box Points To Two-Step Section    768    1024

Two-Step Sign-In Users List Counts And Filters Password-Only People
    [Documentation]    Port of two-step-sign-in.spec.ts (desktop 1440):
    ...                Admin > Users displays password-only count and filters list via Review them.
    [Tags]             mock_only    spec:two-step-sign-in
    Check Two-Step Sign-In Users List Counts And Filters Password-Only People    1440    900

Two-Step Sign-In Users List Counts And Filters Password-Only People At 390x844
    [Tags]             spec:two-step-sign-in    mock_only
    Check Two-Step Sign-In Users List Counts And Filters Password-Only People    390    844

Two-Step Sign-In Users List Counts And Filters Password-Only People At 844x390
    [Tags]             spec:two-step-sign-in    mock_only
    Check Two-Step Sign-In Users List Counts And Filters Password-Only People    844    390

Two-Step Sign-In Users List Counts And Filters Password-Only People At 768x1024
    [Tags]             spec:two-step-sign-in    mock_only
    Check Two-Step Sign-In Users List Counts And Filters Password-Only People    768    1024

# ==============================================================================
# existing-account.spec.ts
# ==============================================================================
Add User Spots Existing Account And Shows Refusal In View
    [Documentation]    Port of existing-account.spec.ts (desktop 1440):
    ...                Typing katie.doyle shows existing account note + free suggestion, submitting focuses
    ...                and scrolls invalid field into view, and picking suggestion populates katie.doyle2.
    [Tags]             mock_only    spec:existing-account
    Check Add User Spots Existing Account And Shows Refusal In View    1440    900

Add User Spots Existing Account And Shows Refusal In View At 390x844
    [Tags]             spec:existing-account    mock_only
    Check Add User Spots Existing Account And Shows Refusal In View    390    844

Add User Spots Existing Account And Shows Refusal In View At 844x390
    [Tags]             spec:existing-account    mock_only
    Check Add User Spots Existing Account And Shows Refusal In View    844    390

Add User Spots Existing Account And Shows Refusal In View At 768x1024
    [Tags]             spec:existing-account    mock_only
    Check Add User Spots Existing Account And Shows Refusal In View    768    1024

# ==============================================================================
# forgot-password.spec.ts
# ==============================================================================
Forgot Password Public Page Sends Request And Gives Generic Confirmation
    [Documentation]    Port of forgot-password.spec.ts (desktop 1440):
    ...                Public forgot-password page renders classification banners, validates missing fields,
    ...                clears errors as fields are completed, and shows generic confirmation on submit.
    [Tags]             mock_only    spec:forgot-password
    Check Forgot Password Public Page Sends Request And Gives Generic Confirmation    1440    900

Forgot Password Public Page Sends Request And Gives Generic Confirmation At 390x844
    [Tags]             spec:forgot-password    mock_only
    Check Forgot Password Public Page Sends Request And Gives Generic Confirmation    390    844

Forgot Password Public Page Sends Request And Gives Generic Confirmation At 844x390
    [Tags]             spec:forgot-password    mock_only
    Check Forgot Password Public Page Sends Request And Gives Generic Confirmation    844    390

Forgot Password Public Page Sends Request And Gives Generic Confirmation At 768x1024
    [Tags]             spec:forgot-password    mock_only
    Check Forgot Password Public Page Sends Request And Gives Generic Confirmation    768    1024

Forgot Password Admin Picks Suggested Account For Unmatched Request
    [Documentation]    Port of forgot-password.spec.ts (desktop 1440):
    ...                System Support opens unmatched request (Katie Doyle), verifies modal focus trap & backdrop scrim,
    ...                picks suggested katie.doyle match, generates temporary password, and verifies Reset tab.
    [Tags]             mock_only    spec:forgot-password
    Check Forgot Password Admin Picks Suggested Account For Unmatched Request    1440    900

Forgot Password Admin Picks Suggested Account For Unmatched Request At 390x844
    [Tags]             spec:forgot-password    mock_only
    Check Forgot Password Admin Picks Suggested Account For Unmatched Request    390    844

Forgot Password Admin Picks Suggested Account For Unmatched Request At 844x390
    [Tags]             spec:forgot-password    mock_only
    Check Forgot Password Admin Picks Suggested Account For Unmatched Request    844    390

Forgot Password Admin Picks Suggested Account For Unmatched Request At 768x1024
    [Tags]             spec:forgot-password    mock_only
    Check Forgot Password Admin Picks Suggested Account For Unmatched Request    768    1024

Forgot Password Admin Resets Matched Request With Repeat Warning
    [Documentation]    Port of forgot-password.spec.ts (desktop 1440):
    ...                System Support reviews Dana Dispatcher repeat-request warning, confirms identity,
    ...                generates temporary password, and dismisses the dialog.
    [Tags]             mock_only    spec:forgot-password
    Check Forgot Password Admin Resets Matched Request With Repeat Warning    1440    900

Forgot Password Admin Resets Matched Request With Repeat Warning At 390x844
    [Tags]             spec:forgot-password    mock_only
    Check Forgot Password Admin Resets Matched Request With Repeat Warning    390    844

Forgot Password Admin Resets Matched Request With Repeat Warning At 844x390
    [Tags]             spec:forgot-password    mock_only
    Check Forgot Password Admin Resets Matched Request With Repeat Warning    844    390

Forgot Password Admin Resets Matched Request With Repeat Warning At 768x1024
    [Tags]             spec:forgot-password    mock_only
    Check Forgot Password Admin Resets Matched Request With Repeat Warning    768    1024

# ==============================================================================
# idle-timeout.spec.ts
# ==============================================================================
Idle Timeout On Dirty LSR Saves Draft Without Browser Prompt And Shows Signed Out
    [Documentation]    Port of idle-timeout.spec.ts (desktop 1440):
    ...                Fast-forwards idle clock on a dirty New LSR form, verifies warning -> Signed out modal
    ...                with inert main, no beforeunload Leave site prompt, and draft persistence across reload.
    [Tags]             mock_only    spec:idle-timeout
    Require Mock Mode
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
    Require Mock Mode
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
    Require Mock Mode
    Open E2E Desktop Browser    navigate_to=protected/admin/users
    Wait For Url Pattern    /accessdenied$
    Verify Role Element Visible    heading    /is not available to you|can't open this page/    level=1    within=main

Non-Admin User Redirected To Access Denied On Keycloak Cache Route
    [Documentation]    Port of admin-guards.spec.ts:
    ...                A unit supervisor without SystemSupportPersonnel visiting /protected/admin/user/keycloak-cache
    ...                lands on /accessdenied with the shell's Access Denied heading.
    [Tags]             mock_only    spec:admin-guards
    Require Mock Mode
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
    [Tags]             mock_only    spec:test-as
    Check Test As Position Starts Shows Persistent Banner Switches And Stops    1440    900

Test As Position Starts Shows Persistent Banner Switches And Stops At 390x844
    [Tags]             spec:test-as    mock_only
    Check Test As Position Starts Shows Persistent Banner Switches And Stops    390    844

Test As Position Starts Shows Persistent Banner Switches And Stops At 768x1024
    [Tags]             spec:test-as    mock_only
    Check Test As Position Starts Shows Persistent Banner Switches And Stops    768    1024

Test As Updates Today Brief Immediately Without Page Reload
    [Documentation]    Port of test-as.spec.ts (b69 F2 / b70 F4, desktop 1440):
    ...                Switching positions via Test as updates Today's Brief for radios in-place without reloading.
    [Tags]             mock_only    spec:test-as
    Require Mock Mode
    Open E2E Desktop Browser    extra_roles=${TESTER_EXTRA_ROLES}    navigate_to=protected/today
    Verify Role Element Visible    radio    Supervisor / approver    checked=${True}
    Execute Javascript    window.__sameDocument = true;

    # Start as Watch officer
    Open Account Menu
    Click Role Element    menuitem    /Test as…/
    Verify Role Element Visible    dialog    Test as
    Click Role Element    radio    Watch officer    within=[role="dialog"]
    Click Role Element    button    Start testing    within=[role="dialog"]
    Verify Element Contains Text    [data-slot="test-as-banner"]    Testing as Watch officer
    Verify Role Element Visible    radio    COC watch
    Verify Role Element Hidden    radio    Supervisor / approver
    Verify Role Element Hidden    radio    Dispatcher

    # Switch to Dispatcher
    Open Account Menu
    Click Role Element    menuitem    /Test as…/
    Verify Role Element Visible    dialog    Test as
    Click Role Element    radio    Dispatcher    within=[role="dialog"]
    Click Role Element    button    Switch    within=[role="dialog"]
    Verify Element Contains Text    [data-slot="test-as-banner"]    Testing as Dispatcher
    Verify Role Element Visible    radio    Dispatcher
    Verify Role Element Hidden    radio    COC watch

    # Stop returns to Supervisor without document reload
    Click Role Element    button    Stop    within=[data-slot="test-as-banner"]
    Wait Until Page Does Not Contain Element    css:[data-slot="test-as-banner"]    timeout=15s
    Verify Role Element Visible    radio    Supervisor / approver    checked=${True}
    ${same_doc}=    Execute Javascript    return window.__sameDocument === true;
    Should Be True    ${same_doc}

Idle Sign In Restores The Unsaved LOGSTAT Value
    [Tags]    mock_only    spec:idle-timeout
    Require Mock Mode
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
    [Tags]    mock_only    spec:test-as
    Require Mock Mode
    Open E2E Desktop Browser    extra_roles=${TESTER_EXTRA_ROLES}    runtime_monitors=${True}    navigate_to=protected/today
    Wait Until Keyword Succeeds    10s    200ms    Unit Chip Should Show    DSB
    Open Account Menu
    Click Role Element    menuitem    /Test as…/
    Click Role Element    radio    Dispatcher    within=[role="dialog"]
    Select From List By Label    xpath://*[@role="dialog"]//select    CLB-5 (practice)
    Clear Runtime Monitors
    Click Role Element    button    Start testing    within=[role="dialog"]
    Verify Element Contains Text    [data-slot="test-as-banner"]    Testing as Dispatcher, CLB-5 (practice)
    Wait Until Keyword Succeeds    10s    200ms    Unit Chip Should Show    CLB-5
    Check Practice Unit API Responses
    Click Role Element    button    Stop    within=[data-slot="test-as-banner"]
    Wait Until Page Does Not Contain Element    css:[data-slot="test-as-banner"]
    Wait Until Keyword Succeeds    10s    200ms    Unit Chip Should Show    DSB
    Check Practice Unit API Responses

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
    Require Mock Mode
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
    Require Mock Mode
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
    Require Mock Mode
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
    Require Mock Mode
    Open E2E Desktop Browser    width=${width}    height=${height}
    Goto E2E Public Page    forgot-password
    Verify Role Element Visible    heading    Forgot your password?    level=1
    Verify Classification Banners Centered    expect_mock_text=${True}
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
    Click Role Element    button    Send request

    Verify Role Element Visible    heading    Request sent    level=1
    Verify Element Contains Text    [data-testid="forgot-password-received"]    System Support will check who you are before giving you a temporary password.
    Verify No Horizontal Overflow
    Run Accessibility Audit

Check Forgot Password Admin Picks Suggested Account For Unmatched Request
    [Arguments]    ${width}    ${height}
    Require Mock Mode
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
    Require Mock Mode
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
    Require Mock Mode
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
    Require Mock Mode
    Open E2E Desktop Browser    width=${width}    height=${height}    extra_roles=${TESTER_EXTRA_ROLES}    runtime_monitors=${True}    navigate_to=protected/today
    Open Account Menu
    Click Role Element    menuitem    /Test as…/

    Verify Role Element Visible    dialog    Test as
    Click Role Element    radio    Dispatcher    within=[role="dialog"]
    Select From List By Label    xpath://*[@role="dialog"]//select    CLB-5 (practice)
    Run Accessibility Audit    include_selector=[data-slot="test-as-sheet"]
    Verify No Horizontal Overflow

    Clear Runtime Monitors
    Click Role Element    button    Start testing    within=[role="dialog"]
    Verify Element Contains Text    [data-slot="test-as-banner"]    Testing as Dispatcher, CLB-5 (practice)
    Verify Element Contains Text    [data-slot="test-as-banner"]    ends \\d{4}Z    is_regex=${True}
    ${posts}=    Get Captured Fetch Requests    /testing/acting    POST
    Should Not Be Empty    ${posts}
    Run Accessibility Audit    include_selector=[data-slot="test-as-banner"]

    ${switch_h}=    Execute Javascript
    ...    const b = [...document.querySelectorAll('[data-slot="test-as-banner"] button')].find((x) => x.innerText.trim() === 'Switch');
    ...    return b ? b.getBoundingClientRect().height : 0;
    Should Be True    ${switch_h} >= 44
    Click Role Element    button    Switch    within=[data-slot="test-as-banner"]
    Verify Role Element Visible    dialog    Test as
    Press Key Combo    Escape
    Verify Role Element Hidden    dialog    Test as

    Goto E2E App    protected/home
    Wait Until Element Is Visible    css:[data-slot="test-as-banner"]    timeout=15s

    ${stop_h}=    Execute Javascript
    ...    const b = [...document.querySelectorAll('[data-slot="test-as-banner"] button')].find((x) => x.innerText.trim() === 'Stop');
    ...    return b ? b.getBoundingClientRect().height : 0;
    Should Be True    ${stop_h} >= 44
    Clear Runtime Monitors
    Click Role Element    button    Stop    within=[data-slot="test-as-banner"]
    Wait Until Page Does Not Contain Element    css:[data-slot="test-as-banner"]    timeout=15s
    ${deletes}=    Get Captured Fetch Requests    /testing/acting    DELETE
    Should Not Be Empty    ${deletes}

Unit Chip Should Show
    [Arguments]    ${unit}
    ${value}=    Execute Javascript    const chip=document.querySelector('[data-slot="unit-chip"]'); return chip && [chip.textContent,...Array.from(chip.querySelectorAll('input'), el=>el.value)].join(' ');
    Should Contain    ${value}    ${unit}

Check Practice Unit API Responses
    Sleep    1s
    Wait Until Keyword Succeeds    10s    250ms    All Practice Unit Requests Should Have Finished
    ${errors}=    Get Runtime Errors    ignore_legacy_noise=${False}
    Should Be Empty    ${errors}

All Practice Unit Requests Should Have Finished
    ${calls}=    Get Captured Fetch Requests    /sgen-tcp-api/
    Should Not Be Empty    ${calls}
    FOR    ${call}    IN    @{calls}
        Should Be True    $call['status'] is not None and 0 < $call['status'] < 400    ${call}[method] ${call}[url] returned ${call}[status]
    END
