*** Settings ***
Documentation     WP-18 step 1: the role permission matrix. For every demo login on the local stack (one per GLADM role,
...               plus demo.all and the role-less demo.none), calls every server endpoint (1,710, from
...               resources/testdata/permission_catalog.json, built from the server source by
...               scripts/build_permission_catalog.py) and checks each answer against the site's own permission rules
...               (read live through Admin > Data browser): an endpoint the account's roles may not use must be refused
...               by the permission check (403 "Access denied"); one they may use must get past it.
...               How a call is made and judged is in resources/PermissionMatrix.py: ids in paths are 999999999 (no
...               such record; /units/{id} is the account's own unit), bodies are empty, so an allowed call finds
...               nothing to change, and a call that could act on real data (no id in its path) is made only by accounts
...               the rules refuse. A test fails ("APP BUG") only when the server lets the account through where the
...               rules refuse it. Endpoints that ask for more than they declare ("too strict"), 500s on a missing id,
...               and calls answered before the check ("inconclusive": body or content type refused, feature off) are
...               listed in the log and in permission-matrix-<account>.csv, not failed. permission-matrix-summary.csv
...               has one row per account.
...               Local only: it sends writes (to records that do not exist), so it never runs on live, and mock has no
...               server. The accounts are made by scripts/add_local_role_accounts.py; they are signed in as themselves
...               (no parallel-slot copy: the suite is no_split, and each test is a different account).
...               Known: feedback #5 (local), citation and safety managers delete citations through a field rule.
Library           ../../resources/PermissionMatrix.py
Resource          ../../resources/common.resource
Resource          ../../resources/local_stack.resource
Resource          ../../resources/pages/login_page.resource
Suite Setup       Matrix Suite Setup
Suite Teardown    Matrix Suite Teardown
Test Template     Permissions Should Match The Rules For
Test Tags         e2e    e2e_wp18_permission_matrix    wp-18    no_split    local_only

*** Test Cases ***
Permission Matrix demo.all    demo.all
Permission Matrix demo.ammoplanner    demo.ammoplanner
Permission Matrix demo.anysubordinateunit    demo.anysubordinateunit
Permission Matrix demo.bsowner    demo.bsowner
Permission Matrix demo.changeunit    demo.changeunit
Permission Matrix demo.citationmanager    demo.citationmanager
Permission Matrix demo.commandingofficer    demo.commandingofficer
Permission Matrix demo.demoviewer    demo.demoviewer
Permission Matrix demo.dispatcher    demo.dispatcher
Permission Matrix demo.eventmanager    demo.eventmanager
Permission Matrix demo.feedbackmanager    demo.feedbackmanager
Permission Matrix demo.feedbackresponder    demo.feedbackresponder
Permission Matrix demo.fsse    demo.fsse
Permission Matrix demo.generaluser    demo.generaluser
Permission Matrix demo.intelofficer    demo.intelofficer
Permission Matrix demo.inventorymarine    demo.inventorymarine
Permission Matrix demo.masterlogreview    demo.masterlogreview
Permission Matrix demo.mefg4manager    demo.mefg4manager
Permission Matrix demo.mishapmanager    demo.mishapmanager
Permission Matrix demo.mmcc    demo.mmcc
Permission Matrix demo.mscg4manager    demo.mscg4manager
Permission Matrix demo.none (no GLADM role)    demo.none
Permission Matrix demo.responsibleindividual    demo.responsibleindividual
Permission Matrix demo.responsibleofficer    demo.responsibleofficer
Permission Matrix demo.safetymanager    demo.safetymanager
Permission Matrix demo.scenarioloader    demo.scenarioloader
Permission Matrix demo.siteannouncer    demo.siteannouncer
Permission Matrix demo.squadronschedulesofficer    demo.squadronschedulesofficer
Permission Matrix demo.squadronviewer    demo.squadronviewer
Permission Matrix demo.supplymarine    demo.supplymarine
Permission Matrix demo.supplyofficer    demo.supplyofficer
Permission Matrix demo.systemsupportpersonnel    demo.systemsupportpersonnel
Permission Matrix demo.tagmmcc    demo.tagmmcc
Permission Matrix demo.tagmtc    demo.tagmtc
Permission Matrix demo.tagmto    demo.tagmto
Permission Matrix demo.tagtruckmaster    demo.tagtruckmaster
Permission Matrix demo.tagumcc    demo.tagumcc
Permission Matrix demo.tester    demo.tester
Permission Matrix demo.testlead    demo.testlead
Permission Matrix demo.unitsupervisor    demo.unitsupervisor
Permission Matrix demo.utilitieschief    demo.utilitieschief
Permission Matrix demo.watchofficer    demo.watchofficer

*** Keywords ***
Matrix Suite Setup
    Require Local Target    The permission matrix sends writes (to records that do not exist): local stack only.
    # Every test signs in as its own demo login, never a parallel slot's copy (most role logins have none).
    Set Global Variable    ${LOCAL_ACCOUNT_SUFFIX}    ${EMPTY}
    Open Test Browser
    Sign In To GLADM As    demo.systemsupportpersonnel
    ${rules}=    Load Permission Rules
    Log    ${rules} live permission rules.

Matrix Suite Teardown
    Run Keyword And Ignore Error    Write Permission Matrix Summary
    Close Test Browser

Sign In For The Matrix
    [Documentation]    Signs in as ${account}. A login without any GLADM role (demo.none) is signed in but lands on
    ...                "You don't have access to GLADM": its session still calls the API, so that page is enough.
    ...                The local gateway allows 30 sign-in posts per address in 15 minutes and 42 accounts go past it
    ...                on a first run (later runs reuse the saved sessions): on "Too many sign-in attempts", waits the
    ...                minutes it names and tries again.
    [Arguments]    ${account}
    FOR    ${attempt}    IN RANGE    3
        ${in}=    Run Keyword And Return Status    Sign In Or Land On No Access    ${account}
        IF    ${in}    RETURN
        ${limited}=    Run Keyword And Return Status    Page Should Contain    Too many sign-in attempts
        IF    not ${limited}    BREAK
        ${text}=    Get Text    css:body
        ${minutes}=    Evaluate    int((re.search(r'in (\\d+) minute', $text) or [0, 5])[1]) + 1    modules=re
        Log    The gateway's sign-in limit: waiting ${minutes} minute(s) before signing in as ${account} again.    console=True
        Sleep    ${minutes} min
    END
    Sign In Or Land On No Access    ${account}

Sign In Or Land On No Access
    [Arguments]    ${account}
    ${in}=    Run Keyword And Return Status    Sign In To GLADM As    ${account}
    IF    not ${in}
        ${limited}=    Run Keyword And Return Status    Page Should Contain    Too many sign-in attempts
        IF    ${limited}    Fail    The gateway's sign-in limit was reached.
        # Service logins without General user (FEEDBACKRESPONDER, SCENARIOLOADER, SITEANNOUNCER) are signed in but
        # land on /sgen-tcp/accessdenied (or a page they may not open), where the shared sign-in's wait fails: a
        # signed-in page is all the calls need.
        ${url}=    Get Location
        IF    '/sgen-tcp/' in $url    RETURN
        ${no_access}=    Run Keyword And Return Status    Page Should Contain    have access to GLADM
        IF    not ${no_access}
            Clear All Browser Cookies
            Go To    ${BASE_URL}/login
            ${first}=    Wait For First Visible Element    ${DOD_AGREE_BUTTON}    ${KC_USERNAME_INPUT}    timeout=${SELENIUM_TIMEOUT}
            IF    $first == $DOD_AGREE_BUTTON    Agree To DoD Notice
            Submit Keycloak Username And Password    ${account}
            # Signed in: the app (a page it may not open), /sgen-tcp/accessdenied, or "You don't have access".
            Wait Until Location Contains    /sgen-tcp/    timeout=${SELENIUM_TIMEOUT}
        END
    END

Permissions Should Match The Rules For
    [Arguments]    ${account}
    Sign In For The Matrix    ${account}
    ${s}=    Permission Matrix For Signed In Account
    Should Be Equal    ${s}[account]    ${account}    The calls were made as ${s}[account], not ${account}.
    Log    ${account} (${s}[roles]): ${s}[counts]
    # A run that refused or allowed nothing would mean the calls never reached the checks.
    Should Be True    ${s}[counts][refused] + ${s}[counts][allowed] > 1000
    ...    Only ${s}[counts][refused] refused and ${s}[counts][allowed] allowed of the endpoints: the calls did not reach the server's checks.
    ${n}=    Get Length    ${s}[LEAK]
    IF    ${n}
        ${list}=    Evaluate    "\\n".join($s["LEAK"])
        ${field}=    Evaluate    any("field rule" in x for x in $s["LEAK"])
        ${known}=    Set Variable If    ${field}    \n(field rule: the account holds a rule for one field of the table only; local feedback #5)    ${EMPTY}
        Fail    APP BUG: the server let ${account} through ${n} endpoint(s) its roles' rules refuse:\n${list}${known}
    END
