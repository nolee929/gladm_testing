*** Settings ***
Documentation     Phase 1 Critical E2E Suite — Requests, TMR, GTR & LSR Workflows (Desktop 1440x900).
...               Ported from Playwright critical specs:
...               - requests-j01.spec.ts
...               - requests-j05.spec.ts
...               - requests-j16.spec.ts
...               - tmr-workflow.spec.ts
...               - tmr-chain.spec.ts
...               - tmr-autofill.spec.ts
...               WP-02 TMR, GTR, LSR and split requests (E2E Test Port Tracker, tag wp-02, from gladm/ui 5ecfb92f2):
...               - find-tmrs, gtr-menu-fold-317, gtr-review-filters, gtr-review-notices, gtr-tracker-active-chart,
...                 gtr-tracker-bar, gtr-tracker-scroll, gtr-tracker-timeline-pairing
...               - lsr-calculator-oneclick, lsr-find-item, lsr-from-calculator, lsr-import-link, lsr-lift-estimate,
...                 lsr-review-gaps, lsr-to-tmr
...               - split-request-flow, split-tmr-with-lsr, split-weight-share, tmr-cargo-missions,
...                 tmr-change-route-review, tmr-copy-zero-size, tmr-from-lsr-horizon
...               WP-02 cases are not e2e_critical. On live they are read-only: the wizard is walked to Check and save
...               and stopped before Save draft; fixture specs that approve, split, save or log run in mock mode only.
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Library           OperatingSystem
Test Teardown     Run Keywords    Delete Created Records As Their Maker    AND    Close E2E Browser
Test Tags         e2e    e2e_critical    e2e_requests

*** Variables ***
# A GTR number: G261208-0005 (live, mock) or GTR-D-000123 (the seeded local site).
${GTR_NUMBER_RE}    (?:G[0-9]{6}-[0-9]{4}|GTR-[A-Z]-[0-9]{6})(?:-[0-9]+)?
# The calculators bench's file name for its Send to GLADM file, and the mock's calculators app on its demo origin.
${CALC_FILE_NAME}           defensive-position-3-tasks-gladm-lsr.csv
${MOCK_CALCULATORS_URL}     https://flightsched.gladm/calculators/
${MOCK_DEMO_APPS}           [{"id":"calculators","title":"Supply calculators (demo)","path":"calculators/","roles":["GENERALUSER","DEMOVIEWER","SystemSupportPersonnel"]}]
# Exactly what the calculators bench builds for "Open GLADM's import", less the site's address.
${BENCH_IMPORT_PATH}        /sgen-tcp/protected/requests/new?type=LSR&lines=file
# A new LSR's address with both places and their grids (the mock's places), so its route is worked out.
${LSR_PLACES}               type=LSR&from=Camp+Horno+%2853+Area%29%2C+MCB+Camp+Pendleton&fromGrid=11S+MS+55494+93155&to=MCAGCC+Twentynine+Palms&toGrid=11S+NU+81561+10002

*** Test Cases ***
# ==============================================================================
# Dual-mode read-only legacy route forwards (requests-j01 & requests-j05)
# ==============================================================================
Legacy Request Manager GTR Review And Tracker URLs Forward To New Requests Pages
    [Documentation]    Port of requests-j01.spec.ts & requests-j05.spec.ts bookmark forwarding:
    ...                old Request Manager, GTR review, and GTR tracker routes redirect cleanly without 404.
    [Tags]             spec:requests-j01    spec:requests-j05
    Open E2E Desktop Browser    navigate_to=protected/transportation/requests/manager?type=TMR
    Wait For Url Pattern    /protected/requests\\?type=TMR$
    Verify Element Does Not Contain Text    main    ${NOT_FOUND_TEXT}

    Goto E2E App    protected/transportation/requests/manager?filterBy=Status&category=36&type=GTR
    Wait For Url Pattern    /protected/requests/review$
    Verify Element Does Not Contain Text    main    ${NOT_FOUND_TEXT}

    Goto E2E App    protected/transportation/requests/manager?filterBy=Status&category=410&type=GTR
    Wait For Url Pattern    /protected/requests/review\\?stage=mmcc$

    Goto E2E App    protected/gtr/tracker
    Wait For Url Pattern    /protected/requests/tracker$
    Verify Element Does Not Contain Text    main    ${NOT_FOUND_TEXT}

# ==============================================================================
# requests-j01.spec.ts (fixture TMR 6005 in mock; first live Submitted TMR read-only)
# ==============================================================================
Requests J01 Submitted Bin Lists Fixture TMR And Opens Detail Fields History And Steps
    [Documentation]    Port of requests-j01.spec.ts: verifies Submitted bin row link for TMR 6005,
    ...                request header fields, Draft -> Submitted history, and offered workflow actions.
    [Tags]    spec:requests-j01
    ${is_mock}=    Is Mock Mode
    IF    $is_mock
        Open E2E Desktop Browser    navigate_to=protected/requests?type=TMR
        Click Role Element    radio    /^Submitted/    within=main
        ${row_href}=    Get Role Element Attribute    link    /^T\\d{6}-0005$/    href    within=main
        Should End With    ${row_href}    /sgen-tcp/protected/requests/6005

        Goto E2E App    protected/requests/6005
        Verify Role Element Visible    heading    /^T\\d{6}-0005$/    level=1    within=main    timeout=30
        Verify Element Contains Text    main header [data-slot="status-pill"]    Submitted
        Verify Element Contains Text    main    Camp Mock North MT Lot
        Verify Element Contains Text    main    FARP Echo
        Click Role Element    tab    /^Units & funding/    within=main
        Verify Element Contains Text    main    Sgt A. Whitaker
        Verify Role Element Visible    button    Acknowledge    within=main
    ELSE
        Open E2E Desktop Browser    navigate_to=protected/requests?type=TMR&bin=submitted
        Skip If Access Denied    Requests
        ${has_bin}=    Run Keyword And Return Status    Verify Role Element Visible    radio    /^Submitted/    checked=${True}    within=main    timeout=20
        IF    not $has_bin    Skip    The live account's Requests list offers no Submitted bin.
        ${id}    ${number}=    Open First Request From Current List    T
        Verify Element Contains Text    main header [data-slot="status-pill"]    \\S    is_regex=${True}
        Click Role Element    tab    /^Units & funding/    within=main
        Verify Role Element Visible    tab    /^Units & funding/    within=main    selected=${True}
    END

Requests J01 Acknowledge Transitions TMR 6005 To Acknowledged And Forward Names Forwarding Unit
    [Documentation]    Port of requests-j01.spec.ts (including step 18 #1046):
    ...                verifies Acknowledge transitions to Acknowledged in history, and Forward on fresh 6005
    ...                displays "Forwarded by Group Distribution Company, 1st DSB" in request-facts.
    [Tags]             spec:requests-j01
    Require Mock Or Local    Acknowledges and forwards a submitted TMR (server-side writes); the live site is read-only.
    Open Submitted TMR For This Test
    Click Role Element    button    Acknowledge    within=main
    Verify Role Element Visible    alertdialog
    Fill Role Element    textbox    ${NONE}    Received, planning now    within=[role="alertdialog"]
    Click Role Element    button    Acknowledge    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog
    Verify Element Contains Text    main header [data-slot="status-pill"]    Acknowledged

    # Forward on a fresh submitted TMR (mock: a fresh page load resets MSW state; local: a second TMR of its own)
    Delete Created Records
    Close E2E Browser
    Open Submitted TMR For This Test
    Verify Element Does Not Contain Text    [data-slot="request-facts"]    Forwarded by
    Click Role Element    button    /^More actions for /    within=main
    Click Role Element    menuitem    /^Forward/
    Verify Role Element Visible    alertdialog    /^Forward .+ to another unit\\?$/
    # Current GLADM (#1046 spec): a unit that cannot support it forwards it up, and the next higher UMCC (GDC's
    # battalion) is already chosen. An older build: any unit is typed in (Littoral Distribution Company).
    ${unit}=    Wait For Role Element    combobox    /Forward to/    within=[role="alertdialog"]
    ${chosen}=    Get Element Attribute    ${unit}    value
    IF    $chosen
        Should Be Equal    ${chosen}    1st Distribution Support Battalion
    ELSE
        Fill Role Element    combobox    /Forward to/    Littoral    within=[role="alertdialog"]
        Click Role Element    option    /Littoral Distribution Company/
    END
    Fill Role Element    textbox    /Why (can your unit not support it|are you forwarding it)/    Our trucks are tasked that week    within=[role="alertdialog"]
    Click Role Element    button    Forward    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog
    Verify Element Contains Text    main header [data-slot="status-pill"]    Forwarded
    Verify Element Contains Text    [data-slot="request-facts"]    Forwarded by Group Distribution Company, 1st DSB

# ==============================================================================
# requests-j05.spec.ts (fixture GTRs 7001, 7002, 7005 in mock; live checks the review queue read-only)
# ==============================================================================
Requests J05 Battlespace Review Queue Sorted By Departure Rejects With Reason And Tracks Status
    [Documentation]    Port of requests-j05.spec.ts: verifies battlespace queue sorting (soonest departure first),
    ...                route/battlespaces on -0001, Reject requiring reason on -0002, single PUT without extra log POST,
    ...                post-reject Why can't I explanation, and Acknowledge and start review on GTR 7005.
    [Tags]    spec:requests-j05
    ${is_mock}=    Is Mock Mode
    IF    $is_mock
        Open E2E Desktop Browser    runtime_monitors=${True}    navigate_to=protected/requests/review
        Verify Element Contains Text    main    Sorted by departure, soonest first.
        ${headings}=    Get Role Elements Text    heading    level=3    within=main
        Should Not Be Empty    ${headings}

        # Open -0001 and inspect route segments & battlespaces
        Click Role Element    link    /-0001$/    within=main
        Verify Element Contains Text    main    MSR Tampa
        Verify Element Contains Text    main    BS North
        Verify Element Contains Text    main    BS South

        # Open -0002 and verify Reject requires a reason, sends single PUT, and disables Edit/Submit
        Goto E2E App    protected/requests/7002
        Clear Runtime Monitors
        Click Role Element    button    Reject    within=main
        Verify Role Element Visible    alertdialog
        ${disabled}=    Get Role Element Attribute    button    Reject    disabled    within=[role="alertdialog"]
        Should Not Be Equal    ${disabled}    ${NONE}
        Fill Role Element    textbox    /^Location/    Camp Horno gate    within=[role="alertdialog"]
        Click Role Element    combobox    /^Why are you declining it\\?/    within=[role="alertdialog"]
        Click Role Element    option    /^Wrong supporting unit/
        Fill Role Element    textbox    /^More detail/    Bridge on ASR Mobile is out    within=[role="alertdialog"]
        Click Role Element    button    Reject    within=[role="alertdialog"]
        Verify Role Element Hidden    alertdialog
        Verify Element Contains Text    main header    Rejected
        ${log_posts}=    Get Captured Fetch Requests    /tracker-status-log/upload    POST
        Should Be Empty    ${log_posts}
        ${edit_btns}=    Count Role Elements    button    Edit    exact=${True}    within=main
        Should Be Equal As Integers    ${edit_btns}    0
        Click Element    xpath://main//*[contains(text(), "Why can't I")]
        Verify Element Contains Text    main    only that unit can change it and send it again

        # GTR 7005: Acknowledge and start review takes Submitted -> In Review in one step
        Goto E2E App    protected/requests/7005
        Click Role Element    button    Acknowledge and start review    within=main
        Verify Role Element Visible    alertdialog    /^Acknowledge G\\d{6}-0005 and start its review\\?$/
        Verify Element Contains Text    [role="alertdialog"]    Its history shows both steps.
        Click Role Element    button    Acknowledge and start review    within=[role="alertdialog"]
        Verify Role Element Hidden    alertdialog
        Verify Element Contains Text    main header    In Review
        Click Role Element    tab    /^Comments & history/    within=main
        Verify Element Contains Text    main    Acknowledged (Acknowledge and start review)
    ELSE
        Open E2E Desktop Browser    navigate_to=protected/requests/review
        Skip If Access Denied    GTR review
        Verify Role Element Visible    heading    GTR review    exact=${True}    level=1    within=main    timeout=30
        Verify Role Element Visible    radiogroup    Review stage    within=main
        ${has_row}=    Run Keyword And Return Status    Wait For Role Element    link    /^${GTR_NUMBER_RE}$/    within=main    timeout=15
        IF    $has_row
            ${link}=    Wait For Role Element    link    /^${GTR_NUMBER_RE}$/    within=main
            ${number}=    Get Text    ${link}
            Click Role Element    link    ${number}    exact=${True}    within=main
            Wait For Url Pattern    /protected/requests/[0-9]+$
            Verify Role Element Visible    heading    ${number}    exact=${True}    level=1    within=main    timeout=30
        ELSE
            Log    No GTR waits at the live account's review stage; only the queue's structure was checked.    WARN
        END
    END

# ==============================================================================
# requests-j16.spec.ts (fixture LSR 7101 in mock; live checks the first LSR read-only)
# ==============================================================================
Requests J16 Submitted LSR Approves With Reason And Assigns To New TMR
    [Documentation]    Port of requests-j16.spec.ts: opens Submitted LSR 7101, checks DD-1149 no-cargo toast,
    ...                approves with reason, assigns to A new TMR, and lands on new TMR cargo step with From L... tag.
    [Tags]    spec:requests-j16
    ${is_mock}=    Is Mock Mode
    IF    $is_mock
        Open E2E Desktop Browser    runtime_monitors=${True}    navigate_to=protected/requests/7101
        Verify Role Element Visible    heading    /^L\\d{6}-\\d{4}$/    level=1    within=main    timeout=30

        # DD-1149 without cargo shows container message toast
        Click Role Element    button    /^More actions for /    within=main
        Click Role Element    menuitem    /^Download DD-1149/
        Verify Element Contains Text    body    container before making a DD-1149
        Dismiss Sonner Notifications

        # Approve with reason
        Click Role Element    button    Approve    within=main
        Verify Role Element Visible    alertdialog    /^Approve L/
        Fill Role Element    textbox    /^Why are you approving/    Parity J16: supplies on hand, team free    within=[role="alertdialog"]
        # J16 walks the separate Assign to TMR step, so the approver answers "supply only" here.
        Answer LSR Needs Transport
        Click Role Element    button    Approve    within=[role="alertdialog"]
        Verify Role Element Hidden    alertdialog

        # Assign to a new TMR -> opens new TMR at ?step=cargo with LSR cargo line
        Click Role Element    button    Assign to TMR    within=main
        Verify Role Element Visible    alertdialog    /^Add L/
        Select From List By Label    xpath://*[@role="alertdialog"]//select    A new TMR
        Clear Runtime Monitors
        Click Role Element    button    Assign to TMR    within=[role="alertdialog"]
        Wait For Url Pattern    /protected/requests/\\d+/edit\\?step=cargo$
        Verify Element Contains Text    [data-testid="cargo-line-lsr"]    From L
        ${errs}=    Get Runtime Errors    ignore_legacy_noise=${True}
        Should Be Empty    ${errs}

        # Old view URL forwards to new request page
        Goto E2E App    protected/transportation/requests/7101/view?tab=ALL
        Wait For Url Pattern    /protected/requests/7101$
        Verify Role Element Visible    heading    /^L\\d{6}-\\d{4}$/    level=1    within=main
    ELSE
        Open E2E Desktop Browser
        ${id}    ${number}=    Open First Request Of Type    LSR    L
        Goto E2E App    protected/transportation/requests/${id}/view?tab=ALL
        Wait For Url Pattern    /protected/requests/${id}$
        Verify Role Element Visible    heading    ${number}    exact=${True}    level=1    within=main    timeout=30
    END

# ==============================================================================
# tmr-workflow.spec.ts (Mock-only: fixture TMR 6005 full transition loop, server-side writes)
# ==============================================================================
TMR Workflow Transitions Submitted Acknowledged Reviewed Declined And Back To Draft
    [Documentation]    Port of tmr-workflow.spec.ts (desktop): walks TMR 6005 through
    ...                Submitted -> Acknowledged -> Reviewed -> Declined (reason code required, WCAG clean) -> Draft.
    [Tags]             spec:tmr-workflow
    Require Mock Or Local    Walks a submitted TMR through Acknowledge, Mark reviewed, Decline and Return to draft (server-side writes); the live site is read-only.
    Open Submitted TMR For This Test    theme=light

    # Acknowledge
    Click Role Element    button    /^Acknowledge/    within=main
    Verify Role Element Visible    alertdialog
    Fill Role Element    textbox    ${NONE}    Received, planning now    within=[role="alertdialog"]
    Click Role Element    button    Acknowledge    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog

    # Reviewed for Approval (the step was Mark reviewed until the 5 Dec 2026 request-flow labels)
    Mark TMR Reviewed

    # Decline requires reason code & passes WCAG check
    Take TMR Step    /^Decline/
    Verify Role Element Visible    alertdialog    /^Decline .+\\?$/
    Run Accessibility Audit    include_selector=[role="alertdialog"]
    Click Role Element    combobox    /^Why are you declining it\\?/    within=[role="alertdialog"]
    Click Role Element    option    /^No vehicles available/
    Fill Role Element    textbox    /^More detail/    No trucks free that week    within=[role="alertdialog"]
    Click Role Element    button    Decline    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog

    # Return to draft
    Take TMR Step    /^Return to draft/
    Verify Role Element Visible    alertdialog
    ${has_reason_box}=    Count Role Elements    textbox    ${NONE}    within=[role="alertdialog"]
    IF    ${has_reason_box} > 0
        Fill Role Element    textbox    ${NONE}    Fixing the dates    within=[role="alertdialog"]
    END
    Click Role Element    button    /^Return to draft/    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog

# ==============================================================================
# tmr-chain.spec.ts (fixtures 6013, 6012, 7004, 6001 in mock; live checks the first TMR's chain)
# ==============================================================================
TMR Approval Chain Shows Draft Save View Forwarded Declined GTR MMCC And Plan This Move
    [Documentation]    Port of tmr-chain.spec.ts (desktop 1440):
    ...                (1) Draft 6013 Save draft shows View button and Why can't I plan explanation;
    ...                (2) Forwarded + Declined TMR 6012 renders horizontal approval chain + WCAG audit;
    ...                (3) GTR 7004 shows BS South decision & MMCC review current;
    ...                (4) Reviewed TMR 6001 Plan this move opens /protected/plans/new?requests=6001.
    [Tags]    spec:tmr-chain
    ${is_mock}=    Is Mock Mode
    IF    $is_mock
        # 1. Draft 6013 Save -> View -> Approval chain
        Open E2E Desktop Browser    navigate_to=protected/requests/6013/edit?step=review
        Wait Until Element Is Visible    css:[data-testid="wizard-view-request"]    timeout=15s
        Click Role Element    button    Save draft
        Click Role Element    button    /^View T\\d{6}-0013$/
        Wait For Url Pattern    /protected/requests/6013$
        Click Role Element    tab    /^Status & steps/    within=main
        Verify Element Contains Text    [data-testid="approval-chain"]    Drafted
        Verify Element Contains Text    [data-testid="approval-chain"] li[aria-current="step"]    Submit

        # 2. Forwarded + Declined TMR 6012 horizontal chain
        Goto E2E App    protected/requests/6012?tab=steps
        Verify Element Contains Text    [data-testid="approval-chain"]    Forwarded by 1st Distribution Support Battalion
        Verify Element Contains Text    [data-testid="approval-chain"]    Our trucks are tasked that week; GSMT Co has lift.
        Verify Element Contains Text    [data-testid="approval-chain"] li[data-state="declined"]    Declined
        Verify Element Does Not Contain Text    [data-testid="request-overview"]    No one
        ${laid_across}=    Execute Javascript
        ...    const items = document.querySelectorAll('[data-testid="approval-chain"] li');
        ...    if (items.length < 2) return false;
        ...    const a = items[0].getBoundingClientRect(), b = items[1].getBoundingClientRect();
        ...    return Math.abs(a.y - b.y) < 4 && b.x > a.x;
        Should Be True    ${laid_across}
        Run Accessibility Audit    include_selector=[data-testid="approval-chain"]

        # 3. GTR 7004 MMCC review chain
        Goto E2E App    protected/requests/7004?tab=steps
        Verify Element Contains Text    [data-testid="approval-chain"]    BS South (Combat Logistics Regiment 3): Approved
        Verify Element Contains Text    [data-testid="approval-chain"]    Cleared for 0600-1000 only.
        Verify Element Contains Text    [data-testid="approval-chain"] li[aria-current="step"]    MMCC review
        Run Accessibility Audit    include_selector=[data-testid="approval-chain"]

        # 4. Reviewed TMR 6001 -> Plan this move
        Goto E2E App    protected/requests/6001
        Click Role Element    link    Plan this move
        Wait For Url Pattern    /protected/plans/new\\?requests=(%22)?6001(%22)?$
        Verify Role Element Visible    heading    Plan moves    level=1
    ELSE
        Open E2E Desktop Browser
        ${id}    ${number}=    Open First Request Of Type    TMR    T
        Goto E2E App    protected/requests/${id}?tab=steps
        Verify Approval Chain Structure    1440
        Run Accessibility Audit    include_selector=[data-testid="approval-chain"]
    END

# ==============================================================================
# tmr-autofill.spec.ts (mock submits a TMR; live opens step 1 only)
# ==============================================================================
New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search
    [Documentation]    Port of tmr-autofill.spec.ts (desktop 1440): verifies Step 1 autofills Supporting unit & POC,
    ...                Step 2 uses Same as you POCs after picking pickup/delivery places, Step 3 fills Cargo Type & Unit
    ...                from catalog search, and Review submits cleanly to the new TMR detail page.
    [Tags]    spec:tmr-autofill
    Check New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search    1440    900    light

New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search At 1440x900 In Dark
    [Tags]             spec:tmr-autofill
    Check New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search    1440    900    dark

New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search At 390x844 In Dark
    [Tags]             spec:tmr-autofill
    Check New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search    390    844    dark

New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search At 390x844 In Light
    [Tags]             spec:tmr-autofill
    Check New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search    390    844    light

New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search At 768x1024 In Dark
    [Tags]             spec:tmr-autofill
    Check New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search    768    1024    dark

New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search At 768x1024 In Light
    [Tags]             spec:tmr-autofill
    Check New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search    768    1024    light

Forwarded And Declined Steps Fit The Viewport At 390x844
    [Tags]    spec:tmr-chain
    Forwarded And Declined Steps Fit The Viewport    390    844

Forwarded And Declined Steps Fit The Viewport At 844x390
    [Tags]    spec:tmr-chain
    Forwarded And Declined Steps Fit The Viewport    844    390

Forwarded And Declined Steps Fit The Viewport At 768x1024
    [Tags]    spec:tmr-chain
    Forwarded And Declined Steps Fit The Viewport    768    1024

Submitting A Draft Shows The Next Approval Step
    [Documentation]    Mock: fixture draft TMR 6013. Local: a draft TMR of the test's own, from demo.all's unit.
    [Tags]    spec:tmr-chain
    Require Mock Or Local    Edits and submits a draft TMR (server-side writes); the live site is read-only.
    ${id}=    Open Draft TMR For This Test    edit?step\=review
    ${number}=    Request Field    ${id}    requestNumber
    Click Role Element    button    Change what
    Click Role Element    combobox    /Supporting unit/
    ${list}=    Wait For Role Element    listbox    Supporting unit suggestions
    Click Role Element    option    within=${list}
    FOR    ${i}    IN RANGE    6
        ${step}=    Get Text    css:[data-testid="wizard-heading"]
        IF    $step == 'Check and save'    BREAK
        Click Role Element    button    Next    exact=${True}
    END
    Element Text Should Be    css:[data-testid="wizard-heading"]    Check and save
    Click Role Element    button    /^(Save and submit|Submit)$/
    ${dialog}=    Wait For Role Element    alertdialog    Submit ${number}?    exact=${True}
    Verify Element Contains Text    [data-testid="submit-goes-to"]    ^Goes to: .+    is_regex=${True}
    Verify Role Element Hidden    combobox    /Supporting unit/    within=${dialog}
    Click Role Element    button    Submit    within=${dialog}
    Wait For Url Pattern    /protected/requests/${id}$
    Verify Element Contains Text    body    ${number} submitted. Waiting on
    Click Role Element    tab    /^Status & steps/
    Verify Element Contains Text    [data-testid="approval-chain"] li[aria-current="step"]    Supporting unit acknowledges
    Wait Until Page Contains Element    xpath://*[@data-testid="approval-chain"]//li[@data-state="done" and contains(.,"Submitted")]

Decline Reason Dialog Passes Dark Theme Accessibility Audit
    [Tags]    spec:tmr-workflow
    Require Mock Or Local    Reaching the Decline dialog needs Acknowledge and Mark reviewed on a submitted TMR first (server-side writes); the live site is read-only.
    Open Submitted TMR For This Test    theme=dark

    # Acknowledge
    Click Role Element    button    /^Acknowledge/    within=main
    Verify Role Element Visible    alertdialog
    Fill Role Element    textbox    ${NONE}    Received, planning now    within=[role="alertdialog"]
    Click Role Element    button    Acknowledge    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog

    # Reviewed for Approval (the step was Mark reviewed until the 5 Dec 2026 request-flow labels)
    Mark TMR Reviewed

    # Decline requires reason code & passes WCAG check
    Take TMR Step    /^Decline/
    Verify Role Element Visible    alertdialog    /^Decline .+\\?$/
    Run Accessibility Audit

Inbox TMR Numbers And Count Match The Server
    [Documentation]    Read-only: compares the Inbox rows and count with the server's own answer (Refresh only re-reads).
    [Tags]    spec:requests-j01
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    runtime_monitors=${True}    navigate_to=protected/requests?type=TMR
    Skip If Access Denied    Requests
    IF    not $is_mock
        ${has_inbox}=    Run Keyword And Return Status    Wait For Role Element    radio    /^Inbox/    within=main    timeout=20
        IF    not $has_inbox    Skip    The live account's Requests list offers no Inbox bin.
    END
    Click Role Element    radio    /^Inbox/    within=main
    IF    not $is_mock
        ${has_rows}=    Run Keyword And Return Status    Wait For Role Element    table    /^Inbox, .*TMRs$/    within=main    timeout=20
        IF    not $has_rows    Skip    The live account's TMR Inbox shows no rows to compare.
    END
    ${table}=    Wait For Role Element    table    /^Inbox, .*TMRs$/    within=main
    Clear Runtime Monitors
    Click Role Element    button    Refresh    within=main
    Wait Until Keyword Succeeds    15s    200ms    Compare Inbox To Its Response    ${table}

Commander Review Offers Only Reject
    [Tags]    spec:requests-j05
    [Documentation]    The reviewer meets the GTR only as commander of a battlespace on its route. Mock: fixture GTR -0001.
    ...                Local: demo.unitsupervisor (1st DSB, which commands two seeded battlespaces, as the mock user's unit
    ...                does) and a seeded GTR at Submitted to Battlespaces supported outside 1st DSB. Nothing is changed.
    Require Mock Or Local    Needs a GTR at battlespace review and a login that commands a battlespace on its route; the live queue and roles are fixed.
    Open Battlespace Review GTR    -0001    supported_by_reviewer=${False}
    ${workflow}=    Wait For Role Element    region    Workflow
    ${steps}=    Wait For Role Element    group    Next steps    within=${workflow}
    Verify Role Element Visible    button    /^Reject/    within=${steps}
    ${names}=    Execute Javascript    return Array.from(arguments[0].querySelectorAll('button:enabled'), e=>e.textContent.trim().replace(/…$/, ''));
    ...    ARGUMENTS    ${steps}
    ${expected}=    Create List    Reject
    Should Be Equal    ${names}    ${expected}

Supporting Unit Review Offers Only Reject
    [Tags]    spec:requests-j05
    [Documentation]    The reviewer's unit supports the GTR. Mock: fixture GTR -0002. Local: demo.unitsupervisor and a seeded
    ...                GTR at Submitted to Battlespaces supported by 1st DSB. Nothing is changed.
    Require Mock Or Local    Needs a GTR at battlespace review supported by the login's unit; the live queue and roles are fixed.
    Open Battlespace Review GTR    -0002    supported_by_reviewer=${True}
    ${workflow}=    Wait For Role Element    region    Workflow
    ${steps}=    Wait For Role Element    group    Next steps    within=${workflow}
    Verify Role Element Visible    button    /^Reject/    within=${steps}
    ${names}=    Execute Javascript    return Array.from(arguments[0].querySelectorAll('button:enabled'), e=>e.textContent.trim().replace(/…$/, ''));
    ...    ARGUMENTS    ${steps}
    ${expected}=    Create List    Reject
    Should Be Equal    ${names}    ${expected}

LSR Line Items Show The Expected Item Quantity And NSN
    [Tags]    spec:requests-j16
    ${is_mock}=    Is Mock Mode
    IF    $is_mock
        Open E2E Desktop Browser    navigate_to=protected/requests/7101
        ${region}=    Wait For Role Element    region    Line items    exact=${True}
        Verify Role Element Visible    cell    /Meal Ready-to-Eat/    within=${region}
        ${items}=    Execute Javascript
        ...    const table=arguments[0], headers=Array.from(table.querySelectorAll('thead th'), e=>e.textContent.trim());
        ...    return Array.from(table.querySelectorAll('tbody tr'), tr=>{
        ...      const cells=tr.querySelectorAll('td'), item=cells[headers.indexOf('Item')], qty=cells[headers.indexOf('Qty')];
        ...      return [item.querySelector('span').innerText.trim(), item.innerText.match(/NSN ([^ ]+)/)?.[1].trim(), qty.innerText.trim().replace(/\\s+/g,' ')]; });
        ...    ARGUMENTS    ${region}
        Length Should Be    ${items}    1
        ${expected}=    Create List    MRE, Meal Ready-to-Eat, 12/case    8970-00-149-1094    40 CS
        Should Be Equal    ${items}[0]    ${expected}
    ELSE
        Open E2E Desktop Browser
        ${id}    ${number}=    Open First Request Of Type    LSR    L
        ${has_items}=    Run Keyword And Return Status    Wait For Role Element    region    Line items    exact=${True}    timeout=20
        IF    not $has_items    Skip    The first live LSR (${number}) shows no Line items table.
        ${region}=    Wait For Role Element    region    Line items    exact=${True}
        ${items}=    Execute Javascript
        ...    const headers=Array.from(arguments[0].querySelectorAll('thead th'), e=>e.textContent.replace(/\\s*Sort (ascending|descending)\\s*$/, '').trim());
        ...    const rows=Array.from(arguments[0].querySelectorAll('tbody tr'), tr=>{
        ...      const cells=tr.querySelectorAll('td'), item=cells[headers.indexOf('Item')], qty=cells[headers.indexOf('Qty')];
        ...      return [item ? item.innerText.trim() : '', qty ? qty.innerText.trim() : '']; });
        ...    return {headers: headers, rows: rows};
        ...    ARGUMENTS    ${region}
        List Should Contain Value    ${items}[headers]    Item
        List Should Contain Value    ${items}[headers]    Qty
        Should Not Be Empty    ${items}[rows]
        FOR    ${row}    IN    @{items}[rows]
            Should Not Be Empty    ${row}[0]    A line item row of ${number} has an empty Item cell: ${row}
            Should Not Be Empty    ${row}[1]    A line item row of ${number} has an empty Qty cell: ${row}
        END
    END

Assigned LSR References The Newly Created TMR
    [Tags]    spec:requests-j16
    Require Mock Or Local    Approves a submitted LSR and creates a TMR from it (server-side writes); the live site is read-only.
    ${lsr}=    Open Submitted LSR For This Test
    Click Role Element    button    Approve    within=main
    Fill Role Element    textbox    /^Why are you approving/    Fixture approved for assignment    within=[role="alertdialog"]
    Answer LSR Needs Transport
    Click Role Element    button    Approve    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog
    Click Role Element    button    Assign to TMR    within=main
    Select From List By Label    xpath://*[@role="alertdialog"]//select    A new TMR
    Click Role Element    button    Assign to TMR    within=[role="alertdialog"]
    Wait For Url Pattern    /protected/requests/[0-9]+/edit[?]step=cargo$
    Remember New TMR From This Page
    ${records}=    Execute Javascript
    ...    const base='/sgen-tcp-api/transportation-requests/', id=location.pathname.split('/').at(-2);
    ...    return Promise.all([id, arguments[0]].map(n=>fetch(base+n).then(r=>r.json()))).then(([tmr,lsr])=>[tmr.requestNumber,lsr.status.id,lsr.assignedTmr?.requestNumber]);
    ...    ARGUMENTS    ${lsr}
    Should Match Regexp    ${records}[0]    ^${REQUEST_NUMBER_RE}$
    Should Be Equal As Integers    ${records}[1]    1002
    Should Be Equal    ${records}[2]    ${records}[0]

# ==============================================================================
# WP-02 TMR, GTR, LSR and split requests (E2E Test Port Tracker)
# Each case: wp-02, spec:<name>, and not e2e_critical (the suite's tag for the critical ports above).
# ==============================================================================
# find-tmrs.spec.ts
# ==============================================================================
Find TMRs By Number And By Point Of Contact At 1440
    [Documentation]    R450. Live: searches the number of the first TMR the account can see; the point-of-contact part
    ...                skips its result checks when "sgt" finds nothing on live.
    [Tags]    wp-02    -e2e_critical    spec:find-tmrs
    Check Find TMRs    1440    900

Find TMRs By Number And By Point Of Contact At 768
    [Tags]    wp-02    -e2e_critical    spec:find-tmrs
    Check Find TMRs    768    1024

Find TMRs By Number And By Point Of Contact At 390
    [Tags]    wp-02    -e2e_critical    spec:find-tmrs
    Check Find TMRs    390    844

# ==============================================================================
# gtr-menu-fold-317.spec.ts
# ==============================================================================
Requests GTRs Lists GTR Review Tracker And Notices Only At 1440
    [Documentation]    #317. Live: skips when the account's menu has no Requests › GTRs.
    [Tags]    wp-02    -e2e_critical    spec:gtr-menu-fold-317
    Check Requests GTRs Menu Lists Review Tracker And Notices    1440    900

Requests GTRs Lists GTR Review Tracker And Notices Only At 390
    [Tags]    wp-02    -e2e_critical    spec:gtr-menu-fold-317
    Check Requests GTRs Menu Lists Review Tracker And Notices    390    844

Search For GTR Manager Opens Requests On Its GTR Tab At 1440
    [Tags]    wp-02    -e2e_critical    spec:gtr-menu-fold-317
    # The GTRs page (current GLADM: its own section) or Requests "was GTR manager" (an older build).
    Check Palette Search Lands    1440    900    gtr manager    /^(GTRs|Requests.*was GTR manager)/i    /^GTR manager/i
    ...    /protected/requests\\?type=GTR$

Search For GTR Manager Opens Requests On Its GTR Tab At 390
    [Tags]    wp-02    -e2e_critical    spec:gtr-menu-fold-317
    # The GTRs page (current GLADM: its own section) or Requests "was GTR manager" (an older build).
    Check Palette Search Lands    390    844    gtr manager    /^(GTRs|Requests.*was GTR manager)/i    /^GTR manager/i
    ...    /protected/requests\\?type=GTR$

Search For MMCC Opens GTR Review On Its MMCC Tab At 1440
    [Tags]    wp-02    -e2e_critical    spec:gtr-menu-fold-317
    Check Palette Search Lands    1440    900    mmcc    /^GTR review.*was GTR review: MMCC/i    /^GTR review: MMCC/i
    ...    /protected/requests/review\\?stage=mmcc$    /^GTR Review$/i

Search For MMCC Opens GTR Review On Its MMCC Tab At 390
    [Tags]    wp-02    -e2e_critical    spec:gtr-menu-fold-317
    Check Palette Search Lands    390    844    mmcc    /^GTR review.*was GTR review: MMCC/i    /^GTR review: MMCC/i
    ...    /protected/requests/review\\?stage=mmcc$    /^GTR Review$/i

The Old Address Of Requests On GTRs Still Opens At 1440
    [Tags]    wp-02    -e2e_critical    spec:gtr-menu-fold-317
    Check Old GTR Address    1440    900    protected/requests?type=GTR    /protected/requests\\?type=GTR$

The Old Address Of Requests On GTRs Still Opens At 390
    [Tags]    wp-02    -e2e_critical    spec:gtr-menu-fold-317
    Check Old GTR Address    390    844    protected/requests?type=GTR    /protected/requests\\?type=GTR$

The Old Address Of GTR Review On MMCC Still Opens At 1440
    [Tags]    wp-02    -e2e_critical    spec:gtr-menu-fold-317
    Check Old GTR Address    1440    900    protected/requests/review?stage=mmcc    /protected/requests/review\\?stage=mmcc$
    ...    /^GTR Review$/i

The Old Address Of GTR Review On MMCC Still Opens At 390
    [Tags]    wp-02    -e2e_critical    spec:gtr-menu-fold-317
    Check Old GTR Address    390    844    protected/requests/review?stage=mmcc    /protected/requests/review\\?stage=mmcc$
    ...    /^GTR Review$/i

The Old Address Of The Pre-S8 GTR Manager Still Opens At 1440
    [Tags]    wp-02    -e2e_critical    spec:gtr-menu-fold-317
    Check Old GTR Address    1440    900    protected/transportation/requests/manager?type=GTR    /protected/requests\\?.*type=GTR

The Old Address Of The Pre-S8 GTR Manager Still Opens At 390
    [Tags]    wp-02    -e2e_critical    spec:gtr-menu-fold-317
    Check Old GTR Address    390    844    protected/transportation/requests/manager?type=GTR    /protected/requests\\?.*type=GTR

# ==============================================================================
# gtr-review-filters.spec.ts
# ==============================================================================
GTR Review Search Narrows The Stage Counts The Matches And Clears
    [Documentation]    #1282. Live: searches the number of the first GTR at the Battlespace stage; skips when none is there.
    [Tags]    wp-02    -e2e_critical    spec:gtr-review-filters
    Check GTR Review Search

# ==============================================================================
# gtr-review-notices.spec.ts
# ==============================================================================
Requests GTRs Has One GTR Review Entry And No MMCC Review At 1440
    [Tags]    wp-02    -e2e_critical    spec:gtr-review-notices
    Check One GTR Review Entry    1440    900

Requests GTRs Has One GTR Review Entry And No MMCC Review At 768
    [Tags]    wp-02    -e2e_critical    spec:gtr-review-notices
    Check One GTR Review Entry    768    1024

Requests GTRs Has One GTR Review Entry And No MMCC Review At 390
    [Tags]    wp-02    -e2e_critical    spec:gtr-review-notices
    Check One GTR Review Entry    390    844

GTR Notices Search Finds Words In The Title Or Text At 1440
    [Documentation]    #211. Live: searches a word from the first notice's title; skips when there are no notices.
    [Tags]    wp-02    -e2e_critical    spec:gtr-review-notices
    Check GTR Notices Search    1440    900

GTR Notices Search Finds Words In The Title Or Text At 768
    [Tags]    wp-02    -e2e_critical    spec:gtr-review-notices
    Check GTR Notices Search    768    1024

GTR Notices Search Finds Words In The Title Or Text At 390
    [Tags]    wp-02    -e2e_critical    spec:gtr-review-notices
    Check GTR Notices Search    390    844

# ==============================================================================
# gtr-tracker-active-chart.spec.ts, gtr-tracker-bar.spec.ts
# ==============================================================================
The Active GTRs Graph Counts Each Status And A Status Lists Only Those GTRs
    [Documentation]    #1307. Live: skips when the account has no active GTRs.
    [Tags]    wp-02    -e2e_critical    spec:gtr-tracker-active-chart
    Check Active GTRs Graph

Every Segment Of A GTR Status Bar Is Big Enough To Point At
    [Documentation]    #1306. Live: skips when the tracker lists no GTR with a status bar.
    [Tags]    wp-02    -e2e_critical    spec:gtr-tracker-bar
    Check GTR Status Bar Segment Sizes

Time In Each Status Under A GTR Bar Opens With A Tap And Lists Its Statuses
    [Documentation]    #1306 follow-up. Live: "so far, since" on the last status is checked only when the GTR's last
    ...                status is still running (needs-review: the mock GTR is active; a finished live GTR may end otherwise).
    [Tags]    wp-02    -e2e_critical    spec:gtr-tracker-bar    needs-review
    Check Time In Each Status

# ==============================================================================
# gtr-tracker-scroll.spec.ts
# ==============================================================================
GTR Tracker List And Timeline Scroll On Their Own At 1920
    [Tags]    wp-02    -e2e_critical    spec:gtr-tracker-scroll
    Check GTR Tracker Scroll Areas    1920    1000    ${True}

GTR Tracker List And Timeline Scroll On Their Own At 1440
    [Tags]    wp-02    -e2e_critical    spec:gtr-tracker-scroll
    Check GTR Tracker Scroll Areas    1440    900    ${True}

GTR Tracker Stacked Opens The Timeline Under Its GTR At 768
    [Tags]    wp-02    -e2e_critical    spec:gtr-tracker-scroll
    Check GTR Tracker Scroll Areas    768    1024    ${False}

GTR Tracker Stacked Opens The Timeline Under Its GTR At 390
    [Tags]    wp-02    -e2e_critical    spec:gtr-tracker-scroll
    Check GTR Tracker Scroll Areas    390    844    ${False}

# ==============================================================================
# gtr-tracker-timeline-pairing.spec.ts (mock)
# ==============================================================================
A Later GTR Log Entry Does Not Take Over The Status Change At 1440
    [Tags]    wp-02    -e2e_critical    spec:gtr-tracker-timeline-pairing    mock_only    needs-review
    Require Mock Mode    Needs a GTR at Submitted to Battlespaces it may reject: the mock's fixture 7002. The local stack cannot make one of the test's own (a copied GTR stops at Submitted: the supporting unit's login is not offered Acknowledge, and a direct save to status 36 is refused), and rejecting a seeded one would use it up.
    Check Timeline Pairs The Status Change With Its Own Entry    1440    900

A Later GTR Log Entry Does Not Take Over The Status Change At 768
    [Tags]    wp-02    -e2e_critical    spec:gtr-tracker-timeline-pairing    mock_only    needs-review
    Require Mock Mode    Needs a GTR at Submitted to Battlespaces it may reject: the mock's fixture 7002. The local stack cannot make one of the test's own (a copied GTR stops at Submitted: the supporting unit's login is not offered Acknowledge, and a direct save to status 36 is refused), and rejecting a seeded one would use it up.
    Check Timeline Pairs The Status Change With Its Own Entry    768    1024

A Later GTR Log Entry Does Not Take Over The Status Change At 390
    [Tags]    wp-02    -e2e_critical    spec:gtr-tracker-timeline-pairing    mock_only    needs-review
    Require Mock Mode    Needs a GTR at Submitted to Battlespaces it may reject: the mock's fixture 7002. The local stack cannot make one of the test's own (a copied GTR stops at Submitted: the supporting unit's login is not offered Acknowledge, and a direct save to status 36 is refused), and rejecting a seeded one would use it up.
    Check Timeline Pairs The Status Change With Its Own Entry    390    844

# ==============================================================================
# lsr-calculator-oneclick.spec.ts
# ==============================================================================
The Calculator Answer Arrives Is Checked Added On Request And Saved As A Draft At 1440
    [Documentation]    Live: uses the site's own calculators origin (GET /me/access demoApps) and stops before Save draft;
    ...                skips when the site lists no calculators app. The link is opened as from the calculators' page
    ...                (CDP sets its referrer), so the spec's stand-in calculators page and its request check are not ported.
    [Tags]    wp-02    -e2e_critical    spec:lsr-calculator-oneclick
    Check Calculator Answer Arrives    1440    900

The Calculator Answer Arrives Is Checked Added On Request And Saved As A Draft At 390
    [Tags]    wp-02    -e2e_critical    spec:lsr-calculator-oneclick
    Check Calculator Answer Arrives    390    844

The Calculator Link From Another Origin Is Ignored And The Upload Stays At 1440
    [Tags]    wp-02    -e2e_critical    spec:lsr-calculator-oneclick
    Check Calculator Link From Another Origin Is Ignored    1440    900

The Calculator Link From Another Origin Is Ignored And The Upload Stays At 390
    [Tags]    wp-02    -e2e_critical    spec:lsr-calculator-oneclick
    Check Calculator Link From Another Origin Is Ignored    390    844

# ==============================================================================
# lsr-find-item.spec.ts
# ==============================================================================
A Class V Item Is Added From The LSR Search With No Class Chosen
    [Documentation]    Owner 2026-10-28. Live: walks a new LSR to Line items (nothing saved); skips when the live
    ...                catalogue has no DODIC A059.
    [Tags]    wp-02    -e2e_critical    spec:lsr-find-item
    Check LSR Find Item Class V

A Class V And A Class I Item Are Added From One Search Then Review
    [Documentation]    Live: stops at Check and save (nothing saved).
    [Tags]    wp-02    -e2e_critical    spec:lsr-find-item
    Check LSR Find Item Class V And Class I

# ==============================================================================
# lsr-from-calculator.spec.ts
# ==============================================================================
The Calculator File Is Checked Line By Line Added On Request And Saved Only As A Draft At 1440
    [Documentation]    Live: stops at Check and save, before Save draft.
    [Tags]    wp-02    -e2e_critical    spec:lsr-from-calculator
    Check LSR From Calculator File    1440    900

The Calculator File Is Checked Line By Line Added On Request And Saved Only As A Draft At 390
    [Tags]    wp-02    -e2e_critical    spec:lsr-from-calculator
    Check LSR From Calculator File    390    844

# ==============================================================================
# lsr-import-link.spec.ts
# ==============================================================================
The Exact Link The Calculators Build Opens A New LSR With Add Lines From A File At 1440
    [Documentation]    Live: an account without the role to make an LSR gets the "You need the General user role" page,
    ...                which passes too (never "Not found").
    [Tags]    wp-02    -e2e_critical    spec:lsr-import-link
    Check Calculators Import Link Opens New LSR    1440    900

The Exact Link The Calculators Build Opens A New LSR With Add Lines From A File At 390
    [Tags]    wp-02    -e2e_critical    spec:lsr-import-link
    Check Calculators Import Link Opens New LSR    390    844

Without A Role That Makes Requests The Import Link Says Which Role Is Needed At 1440
    [Tags]    wp-02    -e2e_critical    spec:lsr-import-link    mock_only
    Require Mock Mode    Needs a login without the General user role (the mock's role switch: DISPATCHER only). GLADM gives every account it makes General user, and the local stack's role-less demo.none cannot sign in at all; the live account's roles are fixed.
    Check Import Link Without Request Role    1440    900

Without A Role That Makes Requests The Import Link Says Which Role Is Needed At 390
    [Tags]    wp-02    -e2e_critical    spec:lsr-import-link    mock_only
    Require Mock Mode    Needs a login without the General user role (the mock's role switch: DISPATCHER only). GLADM gives every account it makes General user, and the local stack's role-less demo.none cannot sign in at all; the live account's roles are fixed.
    Check Import Link Without Request Role    390    844

# ==============================================================================
# lsr-lift-estimate.spec.ts
# ==============================================================================
The Calculator File Shows The Lift Estimate The Lines Not Counted And How At 1440
    [Documentation]    Live: checks the estimate's wording against the live catalogue (the mock's exact figures in mock).
    [Tags]    wp-02    -e2e_critical    spec:lsr-lift-estimate
    Check LSR Lift Estimate    1440    900

The Calculator File Shows The Lift Estimate The Lines Not Counted And How At 390
    [Tags]    wp-02    -e2e_critical    spec:lsr-lift-estimate
    Check LSR Lift Estimate    390    844

# ==============================================================================
# lsr-review-gaps.spec.ts
# ==============================================================================
The LSR Page Names The Supply Items With No Weight Or Size At 1440
    [Documentation]    #463. Live: the first of the first 10 listed LSRs that has the note; skips when none has.
    [Tags]    wp-02    -e2e_critical    spec:lsr-review-gaps
    Check LSR Names Items With No Weight Or Size    1440    900

The LSR Page Names The Supply Items With No Weight Or Size At 390
    [Tags]    wp-02    -e2e_critical    spec:lsr-review-gaps
    Check LSR Names Items With No Weight Or Size    390    844

# ==============================================================================
# lsr-to-tmr.spec.ts (mock)
# ==============================================================================
An Approved LSR Shows On The TMR Inbox And A New TMR From It Starts With Its Cargo At 1440
    [Tags]    wp-02    -e2e_critical    spec:lsr-to-tmr
    Require Mock Or Local    Approves a submitted LSR and makes a TMR from it (server-side writes); the live site is read-only.
    Check Approved LSR To New TMR    1440    900

An Approved LSR Shows On The TMR Inbox And A New TMR From It Starts With Its Cargo At 390
    [Tags]    wp-02    -e2e_critical    spec:lsr-to-tmr
    Require Mock Or Local    Approves a submitted LSR and makes a TMR from it (server-side writes); the live site is read-only.
    Check Approved LSR To New TMR    390    844

# ==============================================================================
# split-request-flow.spec.ts, split-tmr-with-lsr.spec.ts, split-weight-share.spec.ts (mock)
# ==============================================================================
Split Workflow Stays Usable With Many Items At 1440
    [Tags]    wp-02    -e2e_critical    spec:split-request-flow
    Require Mock Or Local    Gives a draft TMR 40 lines and splits it (server-side writes); the live site is read-only.
    Check Split With Many Items    1440    1000

Split Workflow Stays Usable With Many Items At 768
    [Tags]    wp-02    -e2e_critical    spec:split-request-flow
    Require Mock Or Local    Gives a draft TMR 40 lines and splits it (server-side writes); the live site is read-only.
    Check Split With Many Items    768    1000

Split Workflow Stays Usable With Many Items At 390
    [Tags]    wp-02    -e2e_critical    spec:split-request-flow
    Require Mock Or Local    Gives a draft TMR 40 lines and splits it (server-side writes); the live site is read-only.
    Check Split With Many Items    390    1000

A TMR Made From An LSR Splits Sharing The LSR Line Between The Children
    [Tags]    wp-02    -e2e_critical    spec:split-tmr-with-lsr
    Require Mock Or Local    Approves a submitted LSR, makes its TMR and splits it (server-side writes); the live site is read-only.
    Check Split TMR Made From LSR

A Split Shares The Line Weight Between The Children At 1440
    [Tags]    wp-02    -e2e_critical    spec:split-weight-share
    Require Mock Or Local    Splits a draft TMR (a server-side write); the live site is read-only.
    Check Split Shares Line Weight    1440    900

A Split Shares The Line Weight Between The Children At 768
    [Tags]    wp-02    -e2e_critical    spec:split-weight-share
    Require Mock Or Local    Splits a draft TMR (a server-side write); the live site is read-only.
    Check Split Shares Line Weight    768    1024

A Split Shares The Line Weight Between The Children At 390
    [Tags]    wp-02    -e2e_critical    spec:split-weight-share
    Require Mock Or Local    Splits a draft TMR (a server-side write); the live site is read-only.
    Check Split Shares Line Weight    390    844

# ==============================================================================
# tmr-cargo-missions.spec.ts
# ==============================================================================
New Mission TMR Picker Finds A TMR By Its Cargo And Shows What It Moves At 1440
    [Documentation]    #638, #639. Live: picks the first TMR offered (the mission is not saved).
    [Tags]    wp-02    -e2e_critical    spec:tmr-cargo-missions
    Check New Mission TMR Picker Shows Cargo    1440    900

New Mission TMR Picker Finds A TMR By Its Cargo And Shows What It Moves At 390
    [Tags]    wp-02    -e2e_critical    spec:tmr-cargo-missions
    Check New Mission TMR Picker Shows Cargo    390    844

A TMR On A Mission Links The Mission Beside Its Status At 1440
    [Documentation]    #650. Live: the first of the first 10 listed TMRs that is on a mission; skips when none is.
    [Tags]    wp-02    -e2e_critical    spec:tmr-cargo-missions
    Check TMR Links Its Mission    1440    900

A TMR On A Mission Links The Mission Beside Its Status At 390
    [Tags]    wp-02    -e2e_critical    spec:tmr-cargo-missions
    Check TMR Links Its Mission    390    844

# ==============================================================================
# tmr-change-route-review.spec.ts, tmr-copy-zero-size.spec.ts, tmr-from-lsr-horizon.spec.ts (mock)
# ==============================================================================
A Changed TMR Delivery Marks The Mission Route For A Look And Keep This Route Keeps It
    [Tags]    wp-02    -e2e_critical    spec:tmr-change-route-review
    Require Mock Or Local    Saves a mission route and edits the TMR on it (server-side writes); the live site is read-only.
    Check Changed Delivery Marks Route For A Look

A TMR Copied From One With A Zero Size Passes Cargo As It Is At 1440
    [Tags]    wp-02    -e2e_critical    spec:tmr-copy-zero-size
    Require Mock Or Local    Copies a TMR whose bulk-fuel line is stored as 0 x 0 x 0 in, as a General-user-only login (on live the account's roles are fixed).
    Check TMR Copy With Zero Size    1440    900

A TMR Copied From One With A Zero Size Passes Cargo As It Is At 390
    [Tags]    wp-02    -e2e_critical    spec:tmr-copy-zero-size
    Require Mock Or Local    Copies a TMR whose bulk-fuel line is stored as 0 x 0 x 0 in, as a General-user-only login (on live the account's roles are fixed).
    Check TMR Copy With Zero Size    390    844

Assign To A New TMR Asks For TMR Dates When The LSR Is Dated Past 180 Days
    [Tags]    wp-02    -e2e_critical    spec:tmr-from-lsr-horizon
    Require Mock Or Local    Approves a submitted LSR and makes a TMR from it (server-side writes); the live site is read-only.
    Check New TMR From Far LSR Asks For Dates

*** Keywords ***
Open Submitted LSR For This Test
    [Documentation]    Mock: fixture LSR 7101 (40 cases of MRE, submitted to the mock user's battalion). Local (writes
    ...                allowed): demo.all makes an LSR of the test's own from its company with that one MRE line,
    ...                supported by 1st DSB, and submits it; then the browser signs in as demo.unitsupervisor (1st DSB's
    ...                supervisor, who is offered Approve as the mock user is) at the LSR, or at ${path} when given.
    ...                Returns the LSR's id.
    [Arguments]    ${width}=1440    ${height}=900    ${path}=${NONE}    &{open}
    ${touch}=    Evaluate    int($width) < 768
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${id}=    Set Variable    7101
        ${go}=    Set Variable If    $path is None    protected/requests/7101    ${path}
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    navigate_to=${go}    &{open}
        RETURN    ${id}
    END
    Require Writable Target
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}
    ${mine}=    Set Variable    {"id": ${LOCAL_MY_UNIT_ID}}
    ${id}=    Create Local Request    ${LOCAL_LSR_TEMPLATE_ID}    30    Submitted    requestingUnit=${mine}    originatingUnit=${mine}
    ...    createdByUnit=${mine}    supportingUnit={"id": ${LOCAL_BATTALION_ID}}    lineItems=${LOCAL_MRE_LSR_LINES}
    Close E2E Browser
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    local_user=${LOCAL_SUPERVISOR_LOGIN}    &{open}
    Note Login Switched For Cleanup
    ${go}=    Set Variable If    $path is None    protected/requests/${id}    ${path}
    Goto E2E App    ${go}
    RETURN    ${id}


Open Battlespace Review GTR
    [Documentation]    Opens a GTR from the GTR review queue. Mock: the fixture whose number ends ${mock_suffix}. Local: signs in
    ...                as demo.unitsupervisor (1st Distribution Support Battalion, like the mock user) and opens the first
    ...                queued GTR at Submitted to Battlespaces that 1st DSB supports (${supported_by_reviewer}) or that a
    ...                unit outside 1st DSB supports (not ${supported_by_reviewer}).
    [Arguments]    ${mock_suffix}    ${supported_by_reviewer}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    navigate_to=protected/requests/review
        Click Role Element    link    /${mock_suffix}$/    within=main
        RETURN
    END
    Open E2E Desktop Browser    local_user=demo.unitsupervisor
    Goto E2E App    protected/requests/review?stage\=battlespace
    Wait For Role Element    link    /^${GTR_NUMBER_RE}$/    within=main    timeout=30
    ${ids}=    Execute Javascript
    ...    return [...document.querySelectorAll('main a[href*="/protected/requests/"]')].map((a) => a.getAttribute('href').split('/').pop()).filter((id) => /^[0-9]+$/.test(id));
    ${picked}=    Set Variable    ${NONE}
    FOR    ${id}    IN    @{ids}
        ${gtr}=    Api Call    GET    /transportation-requests/${id}
        ${unit}=    Evaluate    (($gtr['body'].get('supportingUnit') or {}).get('name') or '')
        ${status}=    Evaluate    ($gtr['body'].get('status') or {}).get('id')
        ${in_dsb}=    Evaluate    $unit == '1st Distribution Support Battalion' or '1st DSB' in $unit
        ${ours}=    Evaluate    $unit == '1st Distribution Support Battalion'
        ${fits}=    Evaluate    $status == 36 and ($ours if $supported_by_reviewer else not $in_dsb)
        IF    ${fits}
            ${picked}=    Set Variable    ${id}
            BREAK
        END
    END
    Should Not Be Equal    ${picked}    ${NONE}    No queued GTR at Submitted to Battlespaces fits (supported by 1st DSB: ${supported_by_reviewer}).
    Goto E2E App    protected/requests/${picked}


Open Submitted TMR For This Test
    [Documentation]    Mock: fixture TMR 6005, submitted to the mock user's unit. Local (writes allowed): a new TMR of the
    ...                test's own, submitted and supported by demo.all's unit (Group Distribution Company, 1st DSB, the
    ...                mock user's unit too), so Acknowledge, Forward and Decline are offered as on the mock. Opens it and
    ...                returns its id. Named arguments go to Open E2E Desktop Browser (theme=..., local_user=...).
    [Arguments]    &{open}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    navigate_to=protected/requests/6005    &{open}
        ${id}=    Set Variable    6005
    ELSE
        Require Writable Target
        Open E2E Desktop Browser    &{open}
        ${id}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    30    Submitted    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}
        Goto E2E App    protected/requests/${id}
    END
    Verify Role Element Visible    heading    /^${REQUEST_NUMBER_RE}$/    level=1    within=main    timeout=30
    RETURN    ${id}

Mark TMR Reviewed
    [Documentation]    The supporting unit's review step: Reviewed for Approval (formerly Mark reviewed). It has no
    ...                confirm of its own today; one is answered if it shows.
    Take TMR Step    /^(Reviewed for Approval|Mark reviewed)/
    ${asked}=    Run Keyword And Return Status    Verify Role Element Visible    alertdialog    timeout=3
    IF    ${asked}
        Click Role Element    button    /^(Reviewed for Approval|Mark reviewed|Review)/    within=[role="alertdialog"]
        Verify Role Element Hidden    alertdialog
    END
    Wait Until Keyword Succeeds    10s    250ms
    ...    Verify Element Contains Text    main header [data-slot="status-pill"]    Reviewed

Take TMR Step
    [Documentation]    Clicks a workflow step button from Next steps or falls back to More actions menu.
    [Arguments]        ${step_regex}
    ${btn_count}=    Count Role Elements    button    ${step_regex}    within=main
    IF    ${btn_count} > 0
        Click Role Element    button    ${step_regex}    within=main
    ELSE
        Click Role Element    button    /^More actions for /    within=main
        Click Role Element    menuitem    ${step_regex}    within=[role="menu"]
    END

Check New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search
    [Arguments]    ${width}    ${height}    ${theme}
    Open E2E Desktop Browser    width=${width}    height=${height}    theme=${theme}    navigate_to=protected/requests/new?type=TMR
    Skip If Access Denied    The new TMR form
    Verify Element Contains Text    [data-testid="wizard-heading"]    What
    ${is_mock}=    Is Mock Mode
    IF    not $is_mock
        # Live: step 1 only. Autofill values depend on the live unit's past TMRs, and finishing would submit a TMR.
        Verify Role Element Visible    combobox    /Supporting unit/
        Verify Role Element Visible    textbox    /^Phone/
        Verify Role Element Visible    button    Next    exact=${True}
        RETURN
    END
    ${usual}=    Get Role Element Attribute    combobox    /Supporting unit/    value
    Should Not Be Empty    ${usual}
    Verify Element Contains Text    \#wizard-what-supportingUnit-fill    From your unit's last TMRs
    ${phone_val}=    Get Role Element Attribute    textbox    /^Phone/    value
    IF    $phone_val == ''
        Fill Role Element    textbox    /^Phone/    760-555-0123
    END
    Click Role Element    button    Next

    # Step 2: Where and when
    Verify Element Contains Text    [data-testid="wizard-heading"]    Where and when
    Fill Role Element    combobox    /^Pickup\\/Departure Location/    Horno
    Click Role Element    option    /Camp Horno/
    Fill Role Element    combobox    /^Delivery\\/Destination Location/    Twentynine
    Click Role Element    option    /MCAGCC Twentynine Palms/
    Verify Element Contains Text    [data-testid="wizard-pickup-poc-same"]    Same as you
    Verify Element Contains Text    [data-testid="wizard-delivery-poc-same"]    Same as you
    Click Role Element    button    Next

    # Step 3: Cargo catalog pick
    Verify Element Contains Text    [data-testid="wizard-heading"]    Cargo
    Fill Role Element    combobox    Add cargo from the catalog    Meal
    Click Role Element    option    /Meal, Ready-to-Eat/
    ${cargo_type}=    Get Role Element Attribute    combobox    /^Cargo Type/    value
    Should Be Equal    ${cargo_type}    2
    Verify Element Contains Text    \#cargo-0-cargoType-fill    Usual for Class I: change it if not
    ${uoi}=    Get Role Element Attribute    combobox    Unit of Issue    value
    Should Be Equal    ${uoi}    case
    Click Role Element    button    Next

    # Advance through optional Funding to Review
    FOR    ${i}    IN RANGE    3
        ${hd}=    Get Text    css:[data-testid="wizard-heading"]
        IF    $hd == 'Check and save'    BREAK
        Click Role Element    button    Next
    END
    Verify Element Contains Text    [data-testid="wizard-heading"]    Check and save
    Wait Until Element Is Visible    css:[data-testid="review-ready"]    timeout=15s
    Click Role Element    button    Save and submit

    Verify Role Element Visible    alertdialog    /^Submit ${REQUEST_NUMBER_RE}\\?$/
    Verify Element Contains Text    [data-testid="submit-goes-to"]    Goes to: ${usual}
    Click Role Element    button    Submit    within=[role="alertdialog"]
    Wait For Url Pattern    /protected/requests/\\d+$
    Verify Element Contains Text    body    submitted. Waiting on ${usual}.

Forwarded And Declined Steps Fit The Viewport
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    not $is_mock
        # Live: no forwarded-and-declined fixture; check the first TMR's chain layout at this size instead.
        Open E2E Desktop Browser    width=${width}    height=${height}
        ${id}    ${number}=    Open First Request Of Type    TMR    T
        Goto E2E App    protected/requests/${id}?tab=steps
        Verify Approval Chain Structure    ${width}
        Run Accessibility Audit    include_selector=[data-testid="approval-chain"]
        RETURN
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    navigate_to=protected/requests/6012?tab=steps
    ${chain}=    Set Variable    [data-testid="approval-chain"]
    Verify Role Element Visible    heading    Approval chain    within=${chain}
    Verify Element Contains Text    ${chain}    Forwarded by 1st Distribution Support Battalion
    Verify Element Contains Text    ${chain}    Our trucks are tasked that week; GSMT Co has lift.
    Verify Element Contains Text    ${chain} li[data-state="declined"]    Declined
    Verify Element Contains Text    ${chain} li[data-state="declined"]    personal property moves go through the installation TMO
    Verify Element Contains Text    ${chain} li[data-state="declined"]    Waiting .+ on    is_regex=${True}
    Verify Element Contains Text    [data-testid="request-overview"]    Declined: that unit can change the TMR and submit it again.
    Verify Element Does Not Contain Text    [data-testid="request-overview"]    No one
    ${across}=    Execute Javascript
    ...    const [first,second] = Array.from(document.querySelectorAll('[data-testid="approval-chain"] li'), e => e.getBoundingClientRect());
    ...    return Math.abs(first.top-second.top) < 4 && second.left > first.left;
    Should Be Equal    ${across}    ${{int($width) >= 768}}
    Run Accessibility Audit

Compare Inbox To Its Response
    [Arguments]    ${table}
    ${calls}=    Get Captured Fetch Requests    /transportation-requests?    GET
    ${urls}=    Evaluate    [c['url'] for c in $calls if c['status'] == 200 and 'type=TMR' in c['url'] and 'bin=' in c['url']]
    Should Not Be Empty    ${urls}
    ${body}=    Execute Javascript    return fetch(arguments[0]).then(r=>r.json()).then(body=>({numbers: body.results.map(row=>row.requestNumber).sort(), total: body.total}));    ARGUMENTS    ${urls}[-1]
    ${expected}=    Set Variable    ${body}[numbers]
    Should Not Be Empty    ${expected}
    ${shown}=    Get Role Elements Text    link    /^${REQUEST_NUMBER_RE}$/    within=${table}
    Sort List    ${shown}
    Should Be Equal    ${shown}    ${expected}
    ${radio}=    Wait For Role Element    radio    /^Inbox/    within=main
    ${label}=    Evaluate    $radio.accessible_name
    ${is_mock}=    Is Mock Mode
    IF    $is_mock
        Should Contain    ${label}    (${{len($shown)}})
    ELSE
        # Live: the Inbox may hold more than one page, so its count is the server's total, not the rows shown.
        ${total}=    Evaluate    format(int($body['total']), ',') if $body.get('total') is not None else str(len($shown))
        Should Contain    ${label}    (${total})
    END

Skip If Access Denied
    [Documentation]    Live mode only: skips when GLADM shows its access-denied page for the current route.
    [Arguments]    ${page_name}
    ${is_mock}=    Is Mock Mode
    IF    $is_mock    RETURN
    ${denied}=    Run Keyword And Return Status    Verify Role Element Visible    heading
    ...    /is not available to you|can't open this page/    level=1    timeout=5
    IF    $denied    Skip    ${page_name} is not available to the live account (GLADM shows its access-denied page).

Open First Request Of Type
    [Documentation]    Live: opens the Requests list of one type (all bins) and then the first request it shows.
    ...                Skips when the list is denied or empty. Returns the request's id and number.
    [Arguments]    ${request_type}    ${letter}
    Goto E2E App    protected/requests?type=${request_type}&bin=all
    Skip If Access Denied    Requests
    ${id}    ${number}=    Open First Request From Current List    ${letter}
    RETURN    ${id}    ${number}

Open First Request From Current List
    [Documentation]    Live and local: opens the first request number (letter T, L or G) the current list shows; skips when
    ...                none. A number is T261208-0005 (live, mock) or TMR-D-000004 (the seeded local site; LSR-, GTR- alike).
    [Arguments]    ${letter}
    ${prefix}=    Evaluate    {'T': 'TMR', 'L': 'LSR', 'G': 'GTR'}[$letter]
    ${pattern}=    Set Variable    /^(?:${letter}\[0-9]{6}-[0-9]{4}|${prefix}-[A-Z]-[0-9]{6})(?:-[0-9]+)?$/
    ${found}=    Run Keyword And Return Status    Wait For Role Element    link    ${pattern}    within=main    timeout=20
    IF    not $found    Skip    The live list shows no ${letter}-numbered request to open.
    ${link}=    Wait For Role Element    link    ${pattern}    within=main
    ${href}=    Get Element Attribute    ${link}    href
    ${number}=    Get Text    ${link}
    Should Match Regexp    ${href}    /protected/requests/[0-9]+
    ${id}=    Evaluate    re.search(r'/protected/requests/([0-9]+)', $href).group(1)    modules=re
    Goto E2E App    protected/requests/${id}
    Verify Role Element Visible    heading    ${number}    exact=${True}    level=1    within=main    timeout=30
    RETURN    ${id}    ${number}

Verify Approval Chain Structure
    [Documentation]    Live: the Status & steps tab shows the approval chain with its steps, laid across from 768px.
    [Arguments]    ${width}
    ${chain}=    Set Variable    [data-testid="approval-chain"]
    Verify Role Element Visible    heading    Approval chain    within=${chain}    timeout=30
    Wait Until Page Contains Element    css:${chain} li    timeout=30s
    ${across}=    Execute Javascript
    ...    const items = Array.from(document.querySelectorAll('[data-testid="approval-chain"] li'), e => e.getBoundingClientRect());
    ...    if (items.length < 2) return null;
    ...    const [first, second] = items;
    ...    return Math.abs(first.top - second.top) < 4 && second.left > first.left;
    IF    $across is None
        Log    The live request's approval chain has one step, so its layout across the page is not checked.    WARN
    ELSE
        Should Be Equal    ${across}    ${{int($width) >= 768}}
    END

# ==============================================================================
# WP-02 keywords
# ==============================================================================
Main Should Not Say Not Found
    ${text}=    Get Text    css:main
    Should Not Match Regexp    ${text}    (?i)not found    The page says "not found".

Location Should Not Match
    [Arguments]    ${pattern}
    ${url}=    Get Location
    Should Not Match Regexp    ${url}    ${pattern}

Click Text In
    [Documentation]    Clicks the innermost element whose own text is exactly ${text} inside ${scope} (an element or CSS).
    [Arguments]    ${scope}    ${text}
    ${clicked}=    Execute Javascript
    ...    const root = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : arguments[0];
    ...    const hit = [...root.querySelectorAll('*')].reverse().find((el) => (el.innerText || el.textContent || '').trim() === arguments[1]);
    ...    if (!hit) return false; hit.scrollIntoView({block: 'center'}); hit.click(); return true;
    ...    ARGUMENTS    ${scope}    ${text}
    Should Be True    ${clicked}    No "${text}" to click.

Direct List Items
    [Documentation]    The list's own items (not those of lists inside them), visible or not.
    [Arguments]    ${list}
    ${n}=    Execute Javascript    return arguments[0].querySelectorAll(':scope > li, :scope > [role="listitem"]').length;    ARGUMENTS    ${list}
    RETURN    ${n}

Pick Place
    [Documentation]    Where and when: types into a place box and picks the option. Mock: the named fixture place. Live: that
    ...                place when the live list has it, else the first place offered for the text (skips when none is).
    [Arguments]    ${combobox}    ${typed}    ${option}
    Fill Role Element    combobox    ${combobox}    ${typed}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Click Role Element    option    ${option}
        RETURN
    END
    ${named}=    Run Keyword And Return Status    Verify Role Element Visible    option    ${option}    timeout=8
    IF    ${named}
        Click Role Element    option    ${option}
        RETURN
    END
    ${any}=    Run Keyword And Return Status    Verify Role Element Visible    option    timeout=5
    Skip If    not ${any}    The live places list offers nothing for "${typed}".
    Log    Live: no ${option} place; picked the first offered for "${typed}".    WARN
    Click Role Element    option

Walk New LSR To Line Items
    [Documentation]    From What (lines already added or not) to Line items: phone, Next, the two places, Next.
    Fill Phone If Empty
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Where and when
    Pick Place    /^Pickup\\/Departure Location/    Horno    /Camp Horno/
    Pick Place    /^Delivery\\/Destination Location/    Twentynine    /MCAGCC Twentynine Palms/
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Line items

Next Until Check And Save
    FOR    ${i}    IN RANGE    6
        ${heading}=    Get Text    ${WIZARD_HEADING}
        IF    $heading == 'Check and save'    BREAK
        Click Role Element    button    Next    exact=${True}
        Sleep    0.3s
    END
    Wizard Heading Should Be    Check and save

Save Draft Or Stop On Live
    [Documentation]    Mock: Save draft, and the new LSR opens for editing. Live: stops here (Save draft is a server-side write).
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Verify Role Element Visible    button    Save draft    exact=${True}
        Log    Live: stops at Check and save, before Save draft (a server-side write).
        RETURN
    END
    Click Role Element    button    Save draft    exact=${True}
    Wait For Url Pattern    /protected/requests/[0-9]+/edit
    Verify Role Element Visible    heading    /^Edit L[0-9]{6}-[0-9]{4}$/    level=1    timeout=30

# ------------------------------------------------------------------------------
# find-tmrs
# ------------------------------------------------------------------------------
Check Find TMRs
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open At Size    protected/requests/find    ${width}    ${height}
        ${typed}=    Set Variable    -0005
        ${number_link}=    Set Variable    /^T[0-9]{6}-0005/
    ELSE
        Open At Size    protected/requests?type=TMR&bin=all    ${width}    ${height}
        Skip If Live Page Denied    Requests
        ${has}=    Run Keyword And Return Status    Wait For Role Element    link    /^${REQUEST_NUMBER_RE}$/    within=main    timeout=30
        Skip If    not ${has}    The live account sees no TMRs to find.
        ${first}=    Wait For Role Element    link    /^${REQUEST_NUMBER_RE}$/    within=main
        ${typed}=    Get Text    ${first}
        ${number_link}=    Set Variable    /^${typed}/
        Goto E2E App    protected/requests/find
        Skip If Live Page Denied    Find TMRs
    END
    Verify Role Element Visible    heading    Find TMRs    exact=${True}    level=1    within=main    timeout=30
    Page Should Not Scroll Sideways
    ${number}=    Wait For Role Element    textbox    TMR number    exact=${True}    within=main
    Fill Role Element    textbox    TMR number    ${typed}    exact=${True}    within=main
    Press Keys    ${number}    ENTER
    Verify Role Element Visible    link    ${number_link}    within=main    timeout=30
    Main Text Should Match Line    ^1–1 of 1
    Page Should Not Scroll Sideways
    Click Role Element    button    Start over    exact=${True}    within=main
    Click Text In    main    Places, people and flight
    Fill Role Element    textbox    Pickup POC    sgt    exact=${True}    within=main
    Page Should Not Scroll Sideways
    Click Role Element    button    Find TMRs    exact=${True}    within=main
    Verify Role Element Visible    button    Take off Pickup POC: sgt    exact=${True}    within=main
    ${found}=    Run Keyword And Return Status    Main Text Should Match Line    ^1–[0-9]+ of [0-9]+    timeout=20s
    IF    not ${is_mock} and not ${found}
        Log    Live: no TMR has a pickup POC with "sgt", so the found list is not checked.    WARN
        RETURN
    END
    Should Be True    ${found}    Finding by Pickup POC "sgt" shows no count line.
    Page Should Not Scroll Sideways
    ${link}=    Wait For Role Element    link    /^${REQUEST_NUMBER_RE}/    within=main
    ${text}=    Get Text    ${link}
    ${name}=    Evaluate    re.search($REQUEST_NUMBER_RE, $text).group(0)    modules=re
    # The found list can redraw after it shows: click the link by its number (found again if it went stale).
    Click Role Element    link    /^${name}/    within=main
    ${peek}=    Wait For Role Element    dialog    ${name}
    Settle Animations
    Click Role Element    button    Open    exact=${True}    within=${peek}
    Verify Role Element Visible    heading    ${name}    level=1    within=main    timeout=30

# ------------------------------------------------------------------------------
# gtr-menu-fold-317, gtr-review-notices
# ------------------------------------------------------------------------------
Open Requests GTRs Menu
    [Documentation]    Opens the GTR pages' menu: the More sheet when there is no rail (phones, 768), else the rail's flyout
    ...                with every group open. Returns the CSS scope. The current GLADM has a GTRs section of its own (rail
    ...                and sheet); an older build (live) has it as Requests › GTRs, which is used when there is no GTRs
    ...                section. Live: skips when the menu has neither.
    [Arguments]    ${width}
    ${more}=    Run Keyword And Return Status    Verify Role Element Visible    button    More    exact=${True}
    ...    within=nav[aria-label="Main"]    timeout=3
    ${is_mock}=    Is Mock Mode
    IF    int($width) < 768 or ${more}
        ${scope}=    Set Variable    [data-slot="nav-sheet"]
        Click Role Element    button    More    exact=${True}    within=nav[aria-label="Main"]
        Verify Role Element Visible    dialog    Menu    exact=${True}
        ${own}=    Run Keyword And Return Status    Verify Role Element Visible    button    /^GTRs/    within=${scope}    timeout=5
        IF    not ${own}
            ${has}=    Run Keyword And Return Status    Verify Role Element Visible    button    /^Requests/    within=${scope}    timeout=5
            Skip If    not ${is_mock} and not ${has}    The account's menu has no GTRs and no Requests.
            Click Role Element    button    /^Requests/    within=${scope}
            Verify Role Element Visible    heading    Requests    exact=${True}    within=${scope}
            ${has}=    Run Keyword And Return Status    Verify Role Element Visible    button    /^GTRs/    within=${scope}    timeout=5
            Skip If    not ${is_mock} and not ${has}    The account's menu has no GTRs (neither a section nor under Requests).
        END
        Click Role Element    button    /^GTRs/    within=${scope}
    ELSE
        ${scope}=    Set Variable    [data-slot="nav-flyout"]
        ${own}=    Run Keyword And Return Status    Verify Role Element Visible    button    GTRs    exact=${True}
        ...    within=nav[aria-label="Main"] [data-slot="rail"]    timeout=5
        IF    ${own}
            Open Desktop Rail Flyout    GTRs
        ELSE
            ${has}=    Run Keyword And Return Status    Verify Role Element Visible    button    Requests    exact=${True}
            ...    within=nav[aria-label="Main"] [data-slot="rail"]    timeout=5
            Skip If    not ${is_mock} and not ${has}    The account's rail has no GTRs and no Requests.
            Open Desktop Rail Flyout    Requests
        END
        Expand All Flyout Groups
        ${gtr}=    Count Role Elements    link    /^GTR /    within=${scope}
        Skip If    not ${is_mock} and ${gtr} == 0    The account's menu has no GTR pages.
    END
    RETURN    ${scope}

Check Requests GTRs Menu Lists Review Tracker And Notices
    [Arguments]    ${width}    ${height}
    Open At Size    ${EMPTY}    ${width}    ${height}
    ${scope}=    Open Requests GTRs Menu    ${width}
    FOR    ${name}    IN    GTR review    GTR tracker    GTR notices
        Verify Role Element Visible    link    /^${name}$/i    within=${scope}
    END
    ${manager}=    Count Role Elements    link    GTR Manager    within=${scope}
    Should Be Equal As Integers    ${manager}    0
    ${mmcc}=    Count Role Elements    link    GTR Review: MMCC    within=${scope}
    Should Be Equal As Integers    ${mmcc}    0

Check One GTR Review Entry
    [Arguments]    ${width}    ${height}
    Open At Size    ${EMPTY}    ${width}    ${height}
    ${scope}=    Open Requests GTRs Menu    ${width}
    ${mmcc}=    Count Role Elements    link    MMCC review    within=${scope}
    Should Be Equal As Integers    ${mmcc}    0
    ${battlespace}=    Count Role Elements    link    Battlespace review    within=${scope}
    Should Be Equal As Integers    ${battlespace}    0
    Click Role Element    link    /^GTR review$/i    within=${scope}
    Wait For Url Pattern    /protected/requests/review
    Verify Role Element Visible    heading    /^GTR review$/i    level=1    timeout=30

Check Palette Search Lands
    [Documentation]    Ctrl K: the old page name finds the page it folded into ("was …"), not a page of its own.
    [Arguments]    ${width}    ${height}    ${query}    ${result}    ${old}    ${url}    ${heading}=${NONE}
    Open At Size    ${EMPTY}    ${width}    ${height}
    Open Command Palette With Button
    ${dialog}=    Wait For Role Element    dialog    Search
    Fill Role Element    combobox    ${NONE}    ${query}    within=${dialog}
    ${is_mock}=    Is Mock Mode
    ${found}=    Run Keyword And Return Status    Verify Role Element Visible    option    ${result}    within=${dialog}    timeout=10
    Skip If    not ${is_mock} and not ${found}    The live account's search finds no "${query}" page (its roles may not reach it).
    ${n}=    Count Role Elements    option    ${result}    within=${dialog}
    Should Be Equal As Integers    ${n}    1
    ${gone}=    Count Role Elements    option    ${old}    within=${dialog}
    Should Be Equal As Integers    ${gone}    0
    Click Role Element    option    ${result}    within=${dialog}
    Wait For Url Pattern    ${url}
    IF    $heading is not None
        Verify Role Element Visible    heading    ${heading}    level=1    timeout=30
    END

Check Old GTR Address
    [Arguments]    ${width}    ${height}    ${path}    ${url}    ${heading}=${NONE}
    Open At Size    ${path}    ${width}    ${height}
    Skip If Live Page Denied    ${path}
    Wait For Url Pattern    ${url}
    Wait Until Element Is Visible    css:main#main-content    timeout=30s
    Verify Element Does Not Contain Text    main    ${NOT_FOUND_TEXT}
    IF    $heading is not None
        Verify Role Element Visible    heading    ${heading}    level=1    timeout=30
    END

# ------------------------------------------------------------------------------
# gtr-review-filters
# ------------------------------------------------------------------------------
GTR Review Cards
    [Documentation]    Numbers of the GTR cards (main li holding a GTR number link) shown now.
    ${numbers}=    Execute Javascript
    ...    const re = new RegExp('^' + arguments[0] + '$');
    ...    return [...document.querySelectorAll('main li')].filter((li) => li.offsetParent !== null)
    ...      .map((li) => [...li.querySelectorAll('a')].map((a) => a.textContent.trim()).find((t) => re.test(t)))
    ...      .filter(Boolean);
    ...    ARGUMENTS    ${GTR_NUMBER_RE}
    RETURN    ${numbers}

GTR Review Card Count Should Be
    [Arguments]    ${expected}
    ${cards}=    GTR Review Cards
    Length Should Be    ${cards}    ${expected}

Check GTR Review Search
    Open At Size    protected/requests/review?stage=battlespace    1440    900
    Skip If Live Page Denied    GTR Review
    ${is_mock}=    Is Mock Mode
    ${has}=    Run Keyword And Return Status    Wait For Role Element    link    /^${GTR_NUMBER_RE}$/    within=main    timeout=30
    Skip If    not ${is_mock} and not ${has}    No live GTR is at the Battlespace stage.
    Should Be True    ${has}    GTR Review lists no GTR at Battlespace.
    ${cards}=    GTR Review Cards
    ${before}=    Get Length    ${cards}
    ${number}=    Set Variable    ${cards}[0]
    ${box}=    Wait For Role Element    searchbox    within=main
    Fill Role Element    searchbox    ${NONE}    ${number}    within=main
    Press Keys    ${box}    ENTER
    Wait For Url Pattern    q=${number}
    Wait Until Keyword Succeeds    15s    250ms    Verify Role Element Visible    status
    ...    /^1 of ${before} GTRs? at this stage matches\\.$/    timeout=1
    Wait Until Keyword Succeeds    15s    250ms    GTR Review Card Count Should Be    1
    Verify Role Element Visible    radio    /^Battlespace \\(1 of ${before}\\)$/    checked=${True}
    Click Role Element    button    Clear filters    exact=${True}
    Wait Until Keyword Succeeds    15s    250ms    Location Should Not Match    [?&]q=
    Wait Until Keyword Succeeds    15s    250ms    GTR Review Card Count Should Be    ${before}
    Verify Role Element Hidden    button    Clear filters    exact=${True}

# ------------------------------------------------------------------------------
# gtr-review-notices (search)
# ------------------------------------------------------------------------------
Notice Count Should Be
    [Arguments]    ${expected}
    ${list}=    Wait For Role Element    list    GTR notices    exact=${True}
    ${n}=    Count Role Elements    article    within=${list}
    Should Be Equal As Integers    ${n}    ${expected}

Check GTR Notices Search
    [Arguments]    ${width}    ${height}
    Open At Size    protected/gtr/notices    ${width}    ${height}
    Skip If Live Page Denied    GTR notices
    ${box}=    Wait For Role Element    searchbox    Search GTR notices    exact=${True}    timeout=30
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Wait Until Keyword Succeeds    15s    250ms    Notice Count Should Be    2
        ${all}=    Set Variable    ${2}
        ${word}=    Set Variable    michigan
    ELSE
        ${has}=    Run Keyword And Return Status    Wait For Role Element    list    GTR notices    exact=${True}    timeout=20
        Skip If    not ${has}    The live site has no GTR notices.
        ${list}=    Wait For Role Element    list    GTR notices    exact=${True}
        ${all}=    Count Role Elements    article    within=${list}
        Skip If    ${all} == 0    The live site has no GTR notices.
        ${titles}=    Get Role Elements Text    heading    within=${list}
        ${word}=    Evaluate    next((w for w in re.findall(r"[A-Za-z]{4,}", $titles[0])), $titles[0][:4])    modules=re
    END
    Fill Role Element    searchbox    Search GTR notices    ${word}    exact=${True}
    Press Keys    ${box}    ENTER
    IF    ${is_mock}
        Wait Until Keyword Succeeds    15s    250ms    Notice Count Should Be    1
        Verify Role Element Visible    heading    MSR Tampa closed at night    exact=${True}    within=[aria-label="GTR notices"]
    ELSE
        ${list}=    Wait For Role Element    list    GTR notices    exact=${True}
        Verify Role Element Visible    article    within=${list}
    END
    Fill Role Element    searchbox    Search GTR notices    no such words    exact=${True}
    Press Keys    ${box}    ENTER
    Wait Until Page Contains    No notice matches 'no such words'    timeout=15s
    Click Role Element    button    Show all notices    exact=${True}
    Wait Until Keyword Succeeds    15s    250ms    Notice Count Should Be    ${all}
    Page Should Not Scroll Sideways

# ------------------------------------------------------------------------------
# gtr-tracker-active-chart, gtr-tracker-bar
# ------------------------------------------------------------------------------
Open GTR Tracker
    [Arguments]    ${width}=1440    ${height}=900
    Open At Size    protected/requests/tracker    ${width}    ${height}
    Skip If Live Page Denied    GTR tracker
    Verify Role Element Visible    heading    /^GTR tracker$/i    level=1    timeout=30

Check Active GTRs Graph
    Open GTR Tracker
    ${is_mock}=    Is Mock Mode
    ${chart}=    Wait For Role Element    group    Active GTRs by status    exact=${True}
    ${has}=    Run Keyword And Return Status    Wait For Role Element    button    within=${chart}    timeout=20
    Skip If    not ${is_mock} and not ${has}    The live account has no active GTRs to graph.
    ${first}=    Wait For Role Element    button    within=${chart}
    ${label}=    Get Element Attribute    ${first}    aria-label
    ${name}=    Evaluate    $label.split(': ')[0]
    ${count}=    Evaluate    int(re.match(r'\\s*(\\d+)', $label.split(': ', 1)[1]).group(1))    modules=re
    Should Be True    ${count} > 0
    ${bar}=    Execute Javascript    const b = arguments[0].querySelector('[data-slot="bar"]'); return b ? b.getBoundingClientRect().width : 0;    ARGUMENTS    ${first}
    Should Be True    ${bar} > 0    The ${name} bar is not drawn.
    Click Element    ${first}
    Wait Until Keyword Succeeds    10s    250ms    Element Attribute Value Should Be    ${first}    aria-pressed    true
    Wait For Url Pattern    status=[0-9]+
    ${list}=    Wait For Role Element    list    GTRs    exact=${True}
    ${expected}=    Evaluate    min(${count}, 20)
    Wait Until Keyword Succeeds    15s    250ms    Direct List Items Should Be    ${list}    ${expected}
    ${cards}=    Execute Javascript    return [...arguments[0].querySelectorAll(':scope > li')].map((li) => li.innerText);    ARGUMENTS    ${list}
    FOR    ${card}    IN    @{cards}
        Should Contain    ${card}    ${name}
    END
    Click Element    ${first}
    Wait Until Keyword Succeeds    10s    250ms    Element Attribute Value Should Be    ${first}    aria-pressed    false
    Wait Until Keyword Succeeds    10s    250ms    Location Should Not Match    [?&]status=

Direct List Items Should Be
    [Arguments]    ${list}    ${expected}
    ${n}=    Direct List Items    ${list}
    Should Be Equal As Integers    ${n}    ${expected}

Check GTR Status Bar Segment Sizes
    Open GTR Tracker
    ${is_mock}=    Is Mock Mode
    ${list}=    Wait For Role Element    list    GTRs    exact=${True}
    ${has}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    20s    500ms    Status Segments Should Show    ${list}
    Skip If    not ${is_mock} and not ${has}    The live tracker lists no GTR with a status bar.
    ${sizes}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('li span[title]')].map((el) => { const r = el.getBoundingClientRect(); return {w: r.width, h: r.height, n: el.parentElement ? el.parentElement.childElementCount : 1, t: el.title}; });
    ...    ARGUMENTS    ${list}
    Should Not Be Empty    ${sizes}
    FOR    ${s}    IN    @{sizes}
        Should Be True    ${s}[h] >= 11.5    The "${s}[t]" segment is ${s}[h]px tall.
        IF    ${s}[n] <= 10
            Should Be True    ${s}[w] >= 11.5    The "${s}[t]" segment is ${s}[w]px wide.
        END
    END

Status Segments Should Show
    [Arguments]    ${list}
    ${n}=    Execute Javascript    return [...arguments[0].querySelectorAll('li span[title]')].filter((e) => e.getBoundingClientRect().width > 0).length;    ARGUMENTS    ${list}
    Should Be True    ${n} > 0

Check Time In Each Status
    Open GTR Tracker
    ${is_mock}=    Is Mock Mode
    ${list}=    Wait For Role Element    list    GTRs    exact=${True}
    ${has}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    20s    500ms    Status Segments Should Show    ${list}
    Skip If    not ${is_mock} and not ${has}    The live tracker lists no GTR with a status bar.
    ${card}=    Execute Javascript    return [...arguments[0].querySelectorAll('li')].find((li) => li.querySelector('span[title]'));    ARGUMENTS    ${list}
    ${segments}=    Execute Javascript    return arguments[0].querySelectorAll('span[title]').length;    ARGUMENTS    ${card}
    Should Be True    ${segments} > 0
    Verify Role Element Hidden    list    Time in each status    exact=${True}    within=${card}
    Click Text In    ${card}    Time in each status
    ${times}=    Wait For Role Element    list    Time in each status    exact=${True}    within=${card}
    ${items}=    Get Role Elements Text    listitem    within=${times}
    Length Should Be    ${items}    ${segments}
    ${last}=    Set Variable    ${items}[-1]
    IF    ${is_mock}
        Should Contain    ${last}    so far, since
    ELSE IF    'so far' not in $last
        Log    Live: the first GTR's last status is not still running ("${last}"), so "so far, since" is not checked.    WARN
    END

# ------------------------------------------------------------------------------
# gtr-tracker-scroll
# ------------------------------------------------------------------------------
Overflow Y Of
    [Arguments]    ${css}
    ${value}=    Execute Javascript    const el = document.querySelector(arguments[0]); return el ? getComputedStyle(el).overflowY : null;    ARGUMENTS    ${css}
    RETURN    ${value}

Main Should Not Scroll
    ${extra}=    Execute Javascript    const m = document.querySelector('main#main-content'); return m.scrollHeight - m.clientHeight;
    Should Be True    ${extra} <= 1    The page area scrolls by ${extra}px; the panes should end where the screen ends.

Check GTR Tracker Scroll Areas
    [Arguments]    ${width}    ${height}    ${side_by_side}
    Open GTR Tracker    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${list_css}=    Set Variable    [data-slot="list-scroll"]
    ${timeline_css}=    Set Variable    [data-slot="timeline-scroll"]
    Wait Until Page Contains Element    css:${list_css}    timeout=30s
    ${has}=    Run Keyword And Return Status    Wait For Role Element    listitem    within=${list_css}    timeout=20
    Skip If    not ${is_mock} and not ${has}    The live tracker lists no GTRs.
    IF    not ${side_by_side}
        ${overflow}=    Overflow Y Of    ${list_css}
        Should Be Equal    ${overflow}    visible
        Page Should Not Contain Element    css:${timeline_css}
        ${first}=    Wait For Role Element    listitem    within=${list_css}
        Click Role Element    button    /^Timeline of /    within=${first}
        Wait Until Keyword Succeeds    10s    250ms    Inline Timeline Heading Should Be In View    ${first}
        Click Role Element    button    /^Hide timeline of /    within=${first}
        Wait Until Keyword Succeeds    10s    250ms    Inline Timeline Should Be Gone    ${first}
        RETURN
    END
    Wait Until Keyword Succeeds    20s    250ms    Element Should Contain    css:${timeline_css}    Timeline of
    ${list_overflow}=    Overflow Y Of    ${list_css}
    Should Be Equal    ${list_overflow}    auto
    ${timeline_overflow}=    Overflow Y Of    ${timeline_css}
    Should Be Equal    ${timeline_overflow}    auto
    Wait Until Keyword Succeeds    10s    250ms    Main Should Not Scroll
    FOR    ${pane}    ${other}    IN    ${list_css}    ${timeline_css}    ${timeline_css}    ${list_css}
        ${tall}=    Execute Javascript    const el = document.querySelector(arguments[0]); return el.scrollHeight > el.clientHeight + 10;    ARGUMENTS    ${pane}
        IF    not ${tall}
            Log    ${pane} does not overflow at ${width}x${height}, so it is not wheel-scrolled.
            CONTINUE
        END
        ${other_before}=    Execute Javascript    return document.querySelector(arguments[0]).scrollTop;    ARGUMENTS    ${other}
        ${box}=    Execute Javascript    const r = document.querySelector(arguments[0]).getBoundingClientRect(); return {x: Math.round(40 - r.width / 2), y: Math.round(40 - r.height / 2)};    ARGUMENTS    ${pane}
        Wheel Scroll Over Element    css:${pane}    200    ${box}[x]    ${box}[y]
        Wait Until Keyword Succeeds    5s    250ms    Pane Should Have Scrolled    ${pane}
        ${main_top}=    Execute Javascript    return document.querySelector('main#main-content').scrollTop;
        Should Be Equal As Numbers    ${main_top}    0
        ${other_after}=    Execute Javascript    return document.querySelector(arguments[0]).scrollTop;    ARGUMENTS    ${other}
        Should Be Equal As Numbers    ${other_after}    ${other_before}
    END

Pane Should Have Scrolled
    [Arguments]    ${css}
    ${top}=    Execute Javascript    return document.querySelector(arguments[0]).scrollTop;    ARGUMENTS    ${css}
    Should Be True    ${top} > 0    The wheel over ${css} did not scroll it.

Inline Timeline Heading Should Be In View
    [Arguments]    ${item}
    ${in_view}=    Execute Javascript
    ...    const h = [...arguments[0].querySelectorAll('[data-slot="timeline-inline"] h1, [data-slot="timeline-inline"] h2, [data-slot="timeline-inline"] h3, [data-slot="timeline-inline"] h4, [data-slot="timeline-inline"] [role="heading"]')].find((e) => /^Timeline of /.test(e.textContent.trim()));
    ...    if (!h) return false; const r = h.getBoundingClientRect();
    ...    return r.bottom > 0 && r.top < innerHeight && r.right > 0 && r.left < innerWidth;
    ...    ARGUMENTS    ${item}
    Should Be True    ${in_view}    The inline timeline's heading is not on screen.

Inline Timeline Should Be Gone
    [Arguments]    ${item}
    ${n}=    Execute Javascript    return arguments[0].querySelectorAll('[data-slot="timeline-inline"]').length;    ARGUMENTS    ${item}
    Should Be Equal As Integers    ${n}    0

# ------------------------------------------------------------------------------
# gtr-tracker-timeline-pairing (mock)
# ------------------------------------------------------------------------------
Timeline Items Matching
    [Arguments]    ${list}    ${pattern}
    ${texts}=    Execute Javascript
    ...    const re = new RegExp(arguments[1]);
    ...    return [...arguments[0].querySelectorAll('li, [role="listitem"]')].map((li) => li.innerText.trim()).filter((t) => re.test(t));
    ...    ARGUMENTS    ${list}    ${pattern}
    RETURN    ${texts}

Check Timeline Pairs The Status Change With Its Own Entry
    [Arguments]    ${width}    ${height}
    ${reason}=    Set Variable    Bridge on ASR Mobile is out
    ${later}=    Set Variable    Holding at the gate for the escort
    ${id}=    Set Variable    7002
    Open At Size    protected/requests/7002    ${width}    ${height}
    ${number}=    Request Field    ${id}    requestNumber
    ${workflow}=    Wait For Role Element    region    Workflow    exact=${True}    timeout=30
    Click Role Element    button    /^Reject/    within=${workflow}
    ${dialog}=    Wait For Role Element    alertdialog    /^Reject ${GTR_NUMBER_RE}\\?$/
    Fill Role Element    textbox    /^Location/    Camp Horno gate    within=${dialog}
    Click Role Element    combobox    /^Why are you declining it\\?/    within=${dialog}
    Click Role Element    option    /^Wrong supporting unit/
    Fill Role Element    textbox    /^More detail/    ${reason}    within=${dialog}
    Click Role Element    button    Reject    exact=${True}    within=${dialog}
    Verify Role Element Hidden    alertdialog
    ${at}=    Evaluate    (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(minutes=4)).isoformat(timespec='milliseconds').replace('+00:00', 'Z')    modules=datetime
    ${body}=    Evaluate    {'request': {'id': int($id)}, 'status': {'id': 200, 'name': 'Rejected to Originator'}, 'startDate': $at, 'comments': $later}
    ${logged}=    Api Call    POST    /tracker-status-log/upload    ${body}
    Should Be Equal As Integers    ${logged}[status]    201
    Goto E2E App    protected/requests/tracker?gtr\=${id}
    ${timeline}=    Wait For Role Element    list    Timeline of ${number}, newest first    exact=${True}    timeout=30
    ${change}=    Timeline Items Matching    ${timeline}    ^Rejected to Originator ·
    ${logged_during}=    Timeline Items Matching    ${timeline}    ^Logged during Rejected to Originator ·
    Length Should Be    ${change}    1
    Should Contain    ${change}[0]    ${reason}
    Should Not Contain    ${change}[0]    ${later}
    Length Should Be    ${logged_during}    1
    Should Contain    ${logged_during}[0]    ${later}
    Should Not Contain    ${logged_during}[0]    ${reason}

# ------------------------------------------------------------------------------
# lsr-calculator-oneclick, lsr-from-calculator, lsr-import-link, lsr-lift-estimate
# ------------------------------------------------------------------------------
Calculator Handoff Link
    [Documentation]    The link the calculators bench makes: a new LSR with the lines file in its #calc= fragment.
    ${csv}=    Get File    ${CALCULATOR_LSR_CSV}
    ${payload}=    Evaluate    base64.urlsafe_b64encode(json.dumps({'name': $CALC_FILE_NAME, 'csv': $csv}, ensure_ascii=False, separators=(',', ':')).encode('utf-8')).decode().rstrip('=')    modules=base64,json
    ${url}=    Build App URL    protected/requests/new?type=LSR&lines=file&handoff=calculators#calc=1.${payload}
    RETURN    ${url}

Calculators Origin
    [Documentation]    Mock: the mock demo origin's calculators bench. Live: the site's own demo-app list entry
    ...                "calculators" (GET /me/access); skips when the site lists none.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    ${MOCK_CALCULATORS_URL}
    ${access}=    Api Call    GET    /me/access
    ${body}=    Set Variable    ${access}[body]
    ${url}=    Evaluate    next((a.get('url') for a in ($body.get('demoApps') or []) if isinstance(a, dict) and a.get('id') == 'calculators' and a.get('url')), None) if isinstance($body, dict) else None
    Skip If    $url is None    This site lists no calculators demo app (GET /me/access demoApps; the local stack has no demo origin), and GLADM takes the calculators hand-off only from that origin.
    RETURN    ${url}

Open LSR From Calculators Link
    [Arguments]    ${width}    ${height}    ${from}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}
        Set LocalStorage On Init    gladm.mock.demoApps    ${MOCK_DEMO_APPS}
        Goto E2E App    ${EMPTY}
    ELSE
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}
    END
    IF    $from == 'calculators'
        ${from}=    Calculators Origin
    END
    ${link}=    Calculator Handoff Link
    Navigate With Referrer    ${link}    ${from}
    Wait Until Element Is Visible    css:[data-testid="line-file-panel"]    timeout=40s
    Wait For App Shell
    Skip If Live Page Denied    the new LSR form
    Wait Until Keyword Succeeds    10s    250ms    Address Should Have No Fragment

Address Should Have No Fragment
    ${hash}=    Execute Javascript    return location.hash;
    Should Be Empty    ${hash}    The #calc= fragment stayed on the address.

Check Calculator Answer Arrives
    [Arguments]    ${width}    ${height}
    Open LSR From Calculators Link    ${width}    ${height}    calculators
    Wizard Heading Should Be    What
    ${review}=    Set Variable    [data-testid="line-file-panel"] [data-testid="line-file-review"]
    Verify Element Contains Text    ${review}    ${CALC_FILE_NAME} (from the supply calculator): 8 lines to check.    timeout=30
    ${lines}=    Get WebElements    css:${review} [data-testid="line-file-line"]
    Length Should Be    ${lines}    8
    First Calculator Line Should Be The Sandbag    ${lines}[0]
    Check First Calculator Line Weight    ${lines}[0]
    Page Should Not Scroll Sideways
    Click Role Element    button    Add these 8 lines    exact=${True}    within=${review}
    Verify Element Contains Text    [data-testid="line-file-panel"] [role="status"]    Added 8 lines from ${CALC_FILE_NAME} (from the supply calculator)
    Walk New LSR To Line Items
    ${items}=    Get Element Count    css:[data-testid="line-item"]
    Should Be Equal As Integers    ${items}    8
    Next Until Check And Save
    Save Draft Or Stop On Live

First Calculator Line Should Be The Sandbag
    [Documentation]    The file's first line is sandbags (NSN 8105-00-142-9345). The line shows the catalogue's name when GLADM's
    ...                NSN catalogue knows it ("BAG,SAND" on the mock, "Bag, Sand (sandbag)" on the seeded site), else the file's.
    [Arguments]    ${line}
    ${text}=    Get Text    ${line}
    Should Match Regexp    ${text}    (?i)\\bbag,\\s*sand
    Should Contain    ${text}    8105-00-142-9345

Check First Calculator Line Weight
    [Documentation]    Mock: the catalogue's weight for BAG,SAND. Live: a weight said to come from somewhere.
    [Arguments]    ${line}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Element Should Contain    ${line}    Weight: 1,288 lb, from GLADM's NSN catalogue
    ELSE
        Element Text Should Match    ${line}    Weight: [0-9,.]+ lb, from
    END

Check Calculator Link From Another Origin Is Ignored
    [Arguments]    ${width}    ${height}
    Open LSR From Calculators Link    ${width}    ${height}    https://evil.example/calculators/
    ${panel}=    Set Variable    [data-testid="line-file-panel"]
    Verify Element Contains Text    ${panel} [data-testid="line-file-nothing"]    Nothing came from the calculator. You can still upload the file
    Page Should Not Contain Element    css:${panel} [data-testid="line-file-review"]
    Choose File    css:${panel} input[type="file"]    ${CALCULATOR_LSR_CSV}
    Verify Element Contains Text    ${panel} [data-testid="line-file-review"]    calculator-lsr.csv: 8 lines to check.

Check LSR From Calculator File
    [Arguments]    ${width}    ${height}
    Open At Size    protected/requests/new?type=LSR&lines=file    ${width}    ${height}
    Skip If Live Page Denied    the new LSR form
    Wizard Heading Should Be    What
    ${panel}=    Set Variable    [data-testid="line-file-panel"]
    Verify Element Contains Text    ${panel} [data-testid="line-file-hint"]    From the supply calculator
    Choose File    css:${panel} input[type="file"]    ${CALCULATOR_LSR_CSV}
    ${review}=    Set Variable    ${panel} [data-testid="line-file-review"]
    Verify Element Contains Text    ${review}    calculator-lsr.csv: 8 lines to check.
    ${lines}=    Get WebElements    css:${review} [data-testid="line-file-line"]
    Length Should Be    ${lines}    8
    First Calculator Line Should Be The Sandbag    ${lines}[0]
    Element Should Contain    ${lines}[0]    8105-00-142-9345 · 70 HD
    Check First Calculator Line Weight    ${lines}[0]
    # The file's own weight (line 3) is the file's in both modes.
    Element Should Contain    ${lines}[2]    Weight: 2,940 lb, from the file
    Run Accessibility Audit    include_selector=${panel}
    Page Should Not Scroll Sideways
    Click Role Element    button    Add these 8 lines    exact=${True}    within=${review}
    Verify Element Contains Text    ${panel} [role="status"]    Added 8 lines from
    Walk New LSR To Line Items
    ${items}=    Get WebElements    css:[data-testid="line-item"]
    Length Should Be    ${items}    8
    ${is_mock}=    Is Mock Mode
    ${weight}=    Run Keyword And Return Status    Verify Role Element Visible    spinbutton    /^Weight/    within=${items}[0]    timeout=2
    IF    ${weight} and ${is_mock}
        ${box}=    Wait For Role Element    spinbutton    /^Weight/    within=${items}[0]
        Element Attribute Value Should Be    ${box}    value    1288
    END
    Next Until Check And Save
    Save Draft Or Stop On Live
    IF    ${is_mock}
        Element Text Should Match    css:[data-testid="wizard-view-request"]    ^View L[0-9]{6}-[0-9]{4}$
    END

Check Calculators Import Link Opens New LSR
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}
    IF    ${is_mock}
        Set LocalStorage On Init    gladm.mock.roles    ["GENERALUSER","UNITSUPERVISOR"]
    END
    Goto E2E App    ${BENCH_IMPORT_PATH}
    Wait For App Shell
    ${url}=    Get Location
    ${parts}=    Evaluate    (lambda u: (u.path, dict(urllib.parse.parse_qsl(u.query))))(urllib.parse.urlparse($url))    modules=urllib.parse
    Should Be Equal    ${parts}[0]    /sgen-tcp/protected/requests/new
    Should Be Equal    ${parts}[1][type]    LSR
    Should Be Equal    ${parts}[1][lines]    file
    ${needs_role}=    Run Keyword And Return Status    Verify Role Element Visible    heading
    ...    /^You need the .+ role to make an LSR$/    level=1    within=main    timeout=5
    IF    not ${is_mock} and ${needs_role}
        Log    Live: the account cannot make an LSR; the page says which role is needed (not "Not found").    WARN
    ELSE
        Wizard Heading Should Be    What
        Wait Until Element Is Visible    css:[data-testid="line-file-panel"]    timeout=20s
        Verify Element Contains Text    [data-testid="line-file-panel"] [data-testid="line-file-hint"]    From the supply calculator
        Page Should Contain Element    css:[data-testid="line-file-panel"] input[type="file"]
    END
    Main Should Not Say Not Found
    Page Should Not Scroll Sideways
    Run Accessibility Audit    include_selector=main

Check Import Link Without Request Role
    [Arguments]    ${width}    ${height}
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}    roles=["DISPATCHER"]
    Goto E2E App    ${BENCH_IMPORT_PATH}
    Wait For App Shell
    Verify Role Element Visible    heading    You need the General user role to make an LSR    exact=${True}    level=1    within=main    timeout=30
    Verify Element Contains Text    main    An LSR (logistics support request) asks for supplies.
    Verify Role Element Visible    link    Back to Today    exact=${True}    within=main
    Page Should Not Contain Element    css:[data-testid="wizard-heading"]
    Page Should Not Contain Element    css:[data-testid="line-file-panel"]
    ${path}=    Execute Javascript    return location.pathname;
    Should Be Equal    ${path}    /sgen-tcp/protected/requests/new
    Main Should Not Say Not Found
    Page Should Not Scroll Sideways
    Run Accessibility Audit    include_selector=main

Check LSR Lift Estimate
    [Arguments]    ${width}    ${height}
    Open At Size    protected/requests/new?type=LSR&lines=file    ${width}    ${height}
    Skip If Live Page Denied    the new LSR form
    Wizard Heading Should Be    What
    ${panel}=    Set Variable    [data-testid="line-file-panel"]
    Choose File    css:${panel} input[type="file"]    ${CALCULATOR_LSR_CSV}
    Click Role Element    button    Add these 8 lines    exact=${True}    within=${panel}
    Verify Element Contains Text    ${panel} [role="status"]    Added 8 lines from
    Walk New LSR To Line Items
    ${items}=    Get Element Count    css:[data-testid="line-item"]
    Should Be Equal As Integers    ${items}    8
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Verify Element Contains Text    [data-testid="lift-estimate"]
        ...    Lift estimate: about 1 MTVR by space and by weight. Not counted: 2 lines have no size.
    ELSE
        # "Lift estimate:" and its sentence may be on separate lines.
        Verify Element Contains Text    [data-testid="lift-estimate"]    ^Lift estimate:\\s+about [0-9]+ (MTVR|LVSR)    is_regex=${True}    timeout=30
    END
    Click Role Element    button    How?    exact=${True}    within=[data-testid="lift-estimate"]
    ${how}=    Set Variable    [data-testid="lift-estimate-working"]
    IF    ${is_mock}
        Verify Element Contains Text    ${how}    6 of 8 lines counted: 9,451 lb (4.7 short tons) and 311 cu ft.
        Verify Element Contains Text    ${how}    LVSR: by space 311 ÷ about 640 cu ft = 1
        Verify Element Contains Text    ${how}    Cargo space per truck is an estimate
    ELSE
        Verify Element Contains Text    ${how}    [0-9]+ of 8 lines counted:    is_regex=${True}
    END
    Verify Element Contains Text    ${how}    The real plan is done in load planning.
    Run Accessibility Audit    include_selector=[data-testid="lift-estimate"]
    Page Should Not Scroll Sideways

# ------------------------------------------------------------------------------
# lsr-find-item
# ------------------------------------------------------------------------------
Find Item And Pick
    [Documentation]    Searches "Find an item to add" and picks the first option matching. Live: skips when none matches.
    [Arguments]    ${typed}    ${option}
    Fill Role Element    combobox    /^Find an item to add/    ${typed}
    ${is_mock}=    Is Mock Mode
    ${found}=    Run Keyword And Return Status    Verify Role Element Visible    option    ${option}    timeout=15
    Skip If    not ${is_mock} and not ${found}    The live catalogue offers no ${option} item for "${typed}".
    Click Role Element    option    ${option}

Supply Class Of Line Should Be
    [Arguments]    ${line}    ${expected}
    ${select}=    Wait For Role Element    combobox    /^Class of Supply/    within=${line}
    ${label}=    Get Selected List Label    ${select}
    Should Be Equal    ${label}    ${expected}

Add Class V Line
    [Documentation]    By DODIC A059 (5.56 mm, Class V); the forced flags come with it; quantity and the comment typed.
    # The seeded local site has no NSN catalogue load: its 5.56 mm items come from the planning list (DODIC AC40), so it
    # is searched by "5.56" there.
    ${typed}=    Set Variable If    $TARGET == 'local'    5.56    A059
    Find Item And Pick    ${typed}    /5\\.56/
    ${items}=    Wait Until Keyword Succeeds    10s    250ms    Line Items Should Number    1
    ${first}=    Set Variable    ${items}[0]
    Supply Class Of Line Should Be    ${first}    Class V
    RETURN    ${first}

Line Items Should Number
    [Arguments]    ${count}
    ${items}=    Get WebElements    css:[data-testid="line-item"]
    Length Should Be    ${items}    ${count}
    RETURN    ${items}

Check LSR Find Item Class V
    Open E2E Desktop Browser    theme=dark
    Goto E2E App    protected/requests/new?type=LSR
    Skip If Live Page Denied    the new LSR form
    Wizard Heading Should Be    What
    Fill Phone If Empty
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Where and when
    Pick Place    /^Pickup\\/Departure Location/    Horno    /Camp Horno/
    Pick Place    /^Delivery\\/Destination Location/    Twentynine    /MCAGCC Twentynine Palms/
    Wait For Fastest Route
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Line items
    Verify Role Element Visible    combobox    /^Find an item to add/
    ${first}=    Add Class V Line
    Element Text Should Be    css:[data-testid="line-item"] [id$="-classOfSupply-fill"]    Filled from the item you picked. Change it if needed.
    ${description}=    Wait For Role Element    combobox    /^Description/    within=${first}
    ${text}=    Get Element Attribute    ${description}    value
    Should Not Be Empty    ${text}
    Verify Role Element Visible    checkbox    Bonded Carrier    exact=${True}    within=${first}    checked=${True}
    Wait Until Keyword Succeeds    5s    250ms    Verify Role Element Focused    spinbutton    /^Supply Quantity/    within=${first}
    Fill Role Element    spinbutton    /^Supply Quantity/    2000    within=${first}
    Fill Role Element    textbox    /^Comments/    Range week, 2nd Bn    within=${first}

Wait For Fastest Route
    [Documentation]    The route preview adds a row below the map; wait for it before the footer beneath it is clicked.
    ${is_mock}=    Is Mock Mode
    ${shown}=    Run Keyword And Return Status    Verify Role Element Visible    cell    Fastest route    exact=${True}    timeout=30
    IF    ${is_mock}
        Should Be True    ${shown}    No fastest route was shown for the two places.
    ELSE IF    not ${shown}
        Log    Live: no fastest route was shown within 30s; going on without it.    WARN
    END

Check LSR Find Item Class V And Class I
    Open E2E Desktop Browser    theme=dark
    Goto E2E App    protected/requests/new?${LSR_PLACES}
    Skip If Live Page Denied    the new LSR form
    Wizard Heading Should Be    What
    Fill Phone If Empty
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Where and when
    Wait For Fastest Route
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Line items
    ${first}=    Add Class V Line
    Fill Role Element    spinbutton    /^Supply Quantity/    2000    within=${first}
    Fill Role Element    textbox    /^Comments/    Range week, 2nd Bn    within=${first}
    Find Item And Pick    Meal    /Meal, Ready-to-Eat/
    ${items}=    Wait Until Keyword Succeeds    10s    250ms    Line Items Should Number    2
    ${second}=    Set Variable    ${items}[1]
    Supply Class Of Line Should Be    ${second}    Class I
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${unit}=    Wait For Role Element    combobox    /^Unit of Issue/    within=${second}
        Element Attribute Value Should Be    ${unit}    value    case
    END
    Fill Role Element    spinbutton    /^Supply Quantity/    40    within=${second}
    Element Text Should Be    css:[data-testid="line-items-summary"]    2 items: 2 Supply
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Check and save

# ------------------------------------------------------------------------------
# lsr-review-gaps
# ------------------------------------------------------------------------------
Check LSR Names Items With No Weight Or Size
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open At Size    protected/requests/7101    ${width}    ${height}
    ELSE
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}
        Open First Listed Request Where    LSR    return !!document.querySelector('[data-testid="line-item-gaps"]');
        ...    a supply item with no weight or size
    END
    ${items}=    Wait For Role Element    region    /^Line items \\([0-9]+\\)$/    timeout=30
    ${note}=    Wait Until Keyword Succeeds    15s    250ms    Get WebElement    css:[data-testid="line-item-gaps"]
    ${text}=    Get Text    ${note}
    IF    ${is_mock}
        Should Match Regexp    ${text}    ^Missing weight or size\\. MRE, Meal Ready-to-Eat, 12/case has no size \\(length, width and height\\)\\. They tell the supporting unit how many trucks it takes\\.
    ELSE
        Should Match Regexp    ${text}    ^Missing weight or size\\. .+ has no .+\\. They tell the supporting unit how many trucks it takes\\.
    END
    ${scroll}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${scroll} <= ${width}

# ------------------------------------------------------------------------------
# lsr-to-tmr, tmr-from-lsr-horizon (mock)
# ------------------------------------------------------------------------------
Assign LSR To A New TMR
    [Arguments]    ${number}
    ${next}=    Wait For Role Element    group    Next steps    exact=${True}    timeout=30
    Click Role Element    button    Assign to TMR    exact=${True}    within=${next}    timeout=30
    ${assign}=    Wait For Role Element    alertdialog    Add ${number} to a TMR?    exact=${True}
    ${select}=    Wait For Role Element    combobox    TMR    exact=${True}    within=${assign}
    Select From List By Label    ${select}    A new TMR
    Click Role Element    button    Assign to TMR    exact=${True}    within=${assign}
    RETURN    ${assign}

Check Approved LSR To New TMR
    [Arguments]    ${width}    ${height}
    ${lsr}=    Open Submitted LSR For This Test    ${width}    ${height}
    ${h1}=    Wait For Role Element    heading    level=1    within=main    timeout=30
    ${number}=    Get Text    ${h1}
    ${next}=    Wait For Role Element    group    Next steps    exact=${True}
    Click Role Element    button    Approve    exact=${True}    within=${next}
    ${approve}=    Wait For Role Element    alertdialog    Approve ${number}?    exact=${True}
    Fill Role Element    textbox    /^Why are you approving/    Stock on hand.    within=${approve}
    # Supply only here: this walk puts it on a TMR later, from the TMR Inbox.
    Answer LSR Needs Transport    [role="alertdialog"]
    Click Role Element    button    Approve    exact=${True}    within=${approve}
    Verify Role Element Hidden    alertdialog
    Verify Role Element Visible    button    Assign to TMR    exact=${True}    within=${next}
    # #468: the TMR Inbox says one approved LSR waits for a TMR (in-app: a reload would reset the mock).
    Click Role Element    link    Requests    exact=${True}    within=main
    IF    int($width) < 768
        ${type}=    Wait For Role Element    combobox    Type    exact=${True}    within=main
        Select From List By Value    ${type}    TMR
    ELSE
        Click Role Element    radio    TMR    exact=${True}    within=main
    END
    ${card}=    Set Variable    [data-testid="approved-lsrs-to-move"]
    # The mock has this one approved LSR; the seeded local site has others too.
    Verify Role Element Visible    heading    /^Approved LSRs to move \\([0-9]+\\)$/    within=${card}    timeout=30
    # "Show it" for one approved LSR (the mock), "Show them" for several (local).
    Click Role Element    button    /^Show (it|them)$/    within=${card}
    Wait For Url Pattern    type=LSR
    Wait For Url Pattern    status=430
    Open Request From Quick Look    ${number}
    Verify Role Element Visible    heading    ${number}    exact=${True}    level=1    within=main    timeout=30
    Assign LSR To A New TMR    ${number}
    Wait For Url Pattern    /protected/requests/[0-9]+/edit\\?step=cargo$
    Remember New TMR From This Page
    Wait Until Keyword Succeeds    20s    250ms    Element Text Should Be
    ...    css:[data-testid="cargo-line"]:first-of-type [data-testid="cargo-line-lsr"]    From ${number}
    ${line}=    Get WebElement    css:[data-testid="cargo-line"]
    ${description}=    Wait For Role Element    textbox    /^Description/    within=${line}
    Element Attribute Value Should Be    ${description}    value    MRE, Meal Ready-to-Eat, 12/case
    # A toast (notify.success), shown outside main.
    Wait Until Keyword Succeeds    15s    250ms    Page Has Text Matching    ^Copied 1 supply item from ${number} into cargo\\. Check each line
    ${scroll}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${scroll} <= ${width}
    Click Role Element    button    Save draft    exact=${True}
    Wait Until Page Contains Element    xpath://*[contains(translate(normalize-space(.), 'SAVED', 'saved'), 'saved')]    timeout=15s

Check New TMR From Far LSR Asks For Dates
    ${lsr_id}=    Open Submitted LSR For This Test    path=${EMPTY}
    ${lsr}=    Api Call    GET    /transportation-requests/${lsr_id}
    ${number}=    Set Variable    ${lsr}[body][requestNumber]
    ${pickup}=    Evaluate    (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(days=200)).isoformat(timespec='milliseconds').replace('+00:00', 'Z')    modules=datetime
    ${delivery}=    Evaluate    (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(days=201)).isoformat(timespec='milliseconds').replace('+00:00', 'Z')    modules=datetime
    ${body}=    Evaluate    {**$lsr['body'], 'status': {'id': 430}, 'reason': 'Approved for the FEX', 'pickupDateTime': $pickup, 'deliveryDateTime': $delivery}
    ${approved}=    Api Call    PUT    /transportation-requests/${lsr_id}    ${body}
    Should Be True    200 <= ${approved}[status] < 300    approve ${approved}[status]
    Go In App    protected/requests/${lsr_id}
    ${assign}=    Assign LSR To A New TMR    ${number}
    # The server's refusal comes back after a moment ("Loading" until then).
    Wait Until Keyword Succeeds    30s    500ms    Element Text Should Match    ${assign}
    ...    A TMR can be planned up to 180 days ahead\\. Set the pickup and delivery on or before
    ${dates}=    Wait For Role Element    group    The new TMR's dates    exact=${True}    within=${assign}
    Element Should Contain    ${dates}    The LSR keeps its own.
    ${pickup_date}=    Wait For Role Element    textbox    Pickup (Zulu), date    exact=${True}    within=${dates}
    ${value}=    Get Element Attribute    ${pickup_date}    value
    Should Not Be Empty    ${value}
    ${ymd}=    Evaluate    (datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(days=30)).strftime('%Y-%m-%d')    modules=datetime
    FOR    ${label}    ${time}    IN    Pickup (Zulu)    0800    Delivery (Zulu)    1600
        ${date}=    Wait For Role Element    textbox    ${label}, date    exact=${True}    within=${dates}
        Fill Role Element    textbox    ${label}, date    ${ymd}    exact=${True}    within=${dates}
        Press Keys    ${date}    ENTER
        ${clock}=    Wait For Role Element    textbox    ${label}, time, 24-hour    exact=${True}    within=${dates}
        Fill Role Element    textbox    ${label}, time, 24-hour    ${time}    exact=${True}    within=${dates}
        Press Keys    ${clock}    ENTER
    END
    Click Role Element    button    Try again    exact=${True}    within=${assign}
    Wait For Url Pattern    /protected/requests/[0-9]+/edit\\?step=cargo$    timeout=30
    Remember New TMR From This Page
    ${url}=    Get Location
    ${tmr_id}=    Evaluate    re.search(r'/requests/(\\d+)/edit', $url).group(1)    modules=re
    ${tmr}=    Api Call    GET    /transportation-requests/${tmr_id}
    ${after}=    Api Call    GET    /transportation-requests/${lsr_id}
    Should Be Equal    ${tmr}[body][pickupDateTime]    ${ymd}T08:00:00Z
    Should Be Equal    ${tmr}[body][deliveryDateTime]    ${ymd}T16:00:00Z
    Should Be Equal    ${after}[body][pickupDateTime]    ${pickup}
    Should Be Equal    ${after}[body][status][name]    Assigned To TMR

# ------------------------------------------------------------------------------
# split-request-flow, split-tmr-with-lsr, split-weight-share (mock)
# ------------------------------------------------------------------------------
Pick Supporting Units
    [Arguments]    ${count}
    FOR    ${i}    IN RANGE    ${count}
        ${picker}=    Wait For Role Element    combobox    /^Supporting unit/    within=main    index=${i}
        Click Element    ${picker}
        Click Role Element    option
    END

Split Item Row
    [Documentation]    The allocation table's row for a parent line (desktop and tablet).
    [Arguments]    ${text}    ${exact_text}=${True}
    ${xpath}=    Set Variable If    ${exact_text}
    ...    xpath://main//tr[.//*[normalize-space(text())='${text}']]
    ...    xpath://main//tr[contains(normalize-space(.), '${text}')]
    ${row}=    Get WebElement    ${xpath}
    RETURN    ${row}

Pick Child Request
    [Arguments]    ${n}
    ${nav}=    Wait For Role Element    navigation    Child requests    exact=${True}    within=main
    Click Role Element    button    /Child request ${n}/    within=${nav}

Split Calls Sent
    [Arguments]    ${pattern}
    ${all}=    Get Captured Fetch Requests    ${EMPTY}    POST
    # A comprehension can't see $vars: they go in as the lambda's parameters.
    ${calls}=    Evaluate    (lambda all_, pattern: [c for c in all_ if re.search(pattern, urllib.parse.urlparse(c['url']).path)])($all, $pattern)    modules=re,urllib.parse
    Should Not Be Empty    ${calls}
    RETURN    ${calls}

Check Split With Many Items
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}
        Goto E2E App    ${EMPTY}
        ${request}=    Api Call    GET    /transportation-requests/6013
        ${body}=    Evaluate    {**$request['body'], 'cargo': [{**$request['body']['cargo'][0], 'id': 80000 + i, 'description': f'Supply line {i + 1}', 'cargoQuantity': 12, 'weight': 120} for i in range(40)]}
        ${saved}=    Api Call    PUT    /transportation-requests/6013    ${body}
        Should Be True    200 <= ${saved}[status] < 300    Mock update failed: ${saved}[status]
        ${id}=    Set Variable    6013
    ELSE
        ${one}=    Evaluate    json.loads($LOCAL_PALLET_CARGO)[0]    modules=json
        ${lines}=    Evaluate    (lambda one: json.dumps([{**one, 'description': f'Supply line {i + 1}', 'cargoQuantity': 12, 'weight': 120} for i in range(40)]))($one)    modules=json
        ${id}=    Open Draft TMR For This Test    cargo=${lines}    width=${width}    height=${height}    touch=${{int($width) < 768}}
    END
    Go In App    protected/transportation/requests/${id}/view?tab=Split%20Request
    Click Role Element    button    Add child request    exact=${True}    within=main    timeout=30
    Pick Supporting Units    3
    Click Role Element    button    Allocate items    exact=${True}    within=main
    ${phone}=    Evaluate    int($width) < 640
    IF    ${phone}
        ${item}=    Wait For Role Element    region    Supply line 1    exact=${True}    within=main    timeout=30
        Fill Role Element    spinbutton    /^Supply line 1 quantity, Child request 1 · /    4    within=${item}
        Fill Role Element    spinbutton    /^Supply line 1 quantity, Child request 2 · /    4    within=${item}
        Click Role Element    button    /^All remaining \\(4\\) of Supply line 1 to child request 3$/    within=${item}
        ${third}=    Wait For Role Element    spinbutton    /^Supply line 1 quantity, Child request 3 · /    within=${item}
        Element Attribute Value Should Be    ${third}    value    4
        Pick Child Request    3
    ELSE
        ${item}=    Wait Until Keyword Succeeds    30s    500ms    Split Item Row    Supply line 1
        Fill Role Element    spinbutton    ${NONE}    4    within=${item}
        Pick Child Request    2
        ${item}=    Split Item Row    Supply line 1
        Fill Role Element    spinbutton    ${NONE}    4    within=${item}
        Pick Child Request    3
        ${item}=    Split Item Row    Supply line 1
        Click Role Element    button    /All remaining/    within=${item}
    END
    Wait Until Keyword Succeeds    10s    250ms    Element Should Contain    ${item}    Fully allocated
    Fill Role Element    textbox    Search items    Supply line 2    exact=${True}    within=main
    IF    ${phone}
        Verify Role Element Hidden    checkbox    Select all visible items    exact=${True}
        Click Text In    main    Assign several items at once
    END
    Click Role Element    checkbox    Select all visible items    exact=${True}    within=main
    Click Role Element    button    /Assign remaining for selected items/    within=main
    Fill Role Element    textbox    Search items    ${EMPTY}    exact=${True}    within=main
    IF    ${phone}
        ${tables}=    Count Role Elements    table    Allocate parent items    exact=${True}
        Should Be Equal As Integers    ${tables}    0
        ${cards}=    Wait For Role Element    list    Parent items, 40 shown    exact=${True}    within=main
        Wait Until Keyword Succeeds    10s    250ms    Direct List Items Should Be    ${cards}    40
        ${inputs}=    Count Role Elements    spinbutton    within=${cards}
        Should Be Equal As Integers    ${inputs}    120
    ELSE
        ${table}=    Wait For Role Element    table    Allocate parent items    exact=${True}    within=main
        ${heads}=    Count Role Elements    columnheader    within=${table}
        Should Be Equal As Integers    ${heads}    6
    END
    IF    ${phone}
        ${item}=    Wait For Role Element    region    Supply line 1    exact=${True}    within=main
        ${child_one}=    Wait For Role Element    spinbutton    /^Supply line 1 quantity, Child request 1 · /    within=${item}
    ELSE
        ${item}=    Split Item Row    Supply line 1
        ${child_one}=    Wait For Role Element    spinbutton    within=${item}
    END
    Scroll Element Into View    ${child_one}
    Verify Role Element Visible    heading    1st Distribution Support Battalion    exact=${True}    within=main
    ${fits}=    Execute Javascript    const m = document.querySelector('main'); return m.scrollWidth <= m.clientWidth + 1;
    Should Be True    ${fits}    The allocation table does not scroll within its panel.
    IF    ${phone}
        Dialog Should Fit The Screen    ${item}    ${width}
    END
    Run Accessibility Audit    include_selector=main
    Click Role Element    button    Assign all remaining to this child    exact=${True}    within=main
    Click Role Element    button    Review split    exact=${True}    within=main
    ${review}=    Wait For Role Element    region    Review child request 1    exact=${True}    within=main
    Element Should Contain    ${review}    Supply line 1 — 4 EA
    Click Role Element    button    Edit child request 1    exact=${True}    within=main
    IF    ${phone}
        ${item}=    Wait For Role Element    region    Supply line 1    exact=${True}    within=main
        ${child_one}=    Wait For Role Element    spinbutton    /^Supply line 1 quantity, Child request 1 · /    within=${item}
    ELSE
        ${item}=    Wait Until Keyword Succeeds    10s    250ms    Split Item Row    Supply line 1
        ${child_one}=    Wait For Role Element    spinbutton    within=${item}
    END
    Element Attribute Value Should Be    ${child_one}    value    4
    Click Role Element    button    Review split    exact=${True}    within=main
    Click Role Element    button    Create 3 child requests    exact=${True}    within=main
    Verify Role Element Visible    heading    Split requests    within=main    timeout=30

Check Split TMR Made From LSR
    ${lsr_id}=    Open Submitted LSR For This Test    path=${EMPTY}    runtime_monitors=${True}
    ${lsr}=    Api Call    GET    /transportation-requests/${lsr_id}
    ${body}=    Evaluate    {**$lsr['body'], 'status': {'id': 430}, 'reason': 'Approved for the FEX'}
    ${approve}=    Api Call    PUT    /transportation-requests/${lsr_id}    ${body}
    Should Be True    200 <= ${approve}[status] < 300    approve ${approve}[status]
    ${assign_body}=    Evaluate    {'lsrRequestNumber': $lsr['body']['requestNumber'], 'requestNumber': 'New TMR'}
    ${made}=    Api Call    POST    /transportation-requests/assignLsr    ${assign_body}
    Should Be Equal As Integers    ${made}[status]    201
    ${tmr_id}=    Evaluate    int($made['location'].rstrip('/').split('/')[-1])
    Go In App    protected/transportation/requests/${tmr_id}/view?tab=Split%20Request
    ${loc}=    Get Location
    Remember Created Record    request    ${{ re.sub(r'/protected/.*$', '/protected/requests/' + str($tmr_id), $loc) }}
    Verify Element Contains Text    main [data-testid="split-lsr-note"]    not yet in cargo is listed below as cargo    timeout=30
    Pick Supporting Units    2
    Click Role Element    button    Allocate items    exact=${True}    within=main
    ${row}=    Wait Until Keyword Succeeds    30s    500ms    Split Item Row    MRE, Meal Ready-to-Eat    ${False}
    Element Text Should Match    ${row}    From ${lsr}[body][requestNumber]
    Fill Role Element    spinbutton    ${NONE}    15    within=${row}
    Pick Child Request    2
    ${row}=    Split Item Row    MRE, Meal Ready-to-Eat    ${False}
    Click Role Element    button    /All remaining/    within=${row}
    Click Role Element    button    Review split    exact=${True}    within=main
    Clear Runtime Monitors
    Click Role Element    button    Create 2 child requests    exact=${True}    within=main
    Wait Until Page Contains Element    xpath://*[normalize-space(text())='Request split']    timeout=15s
    Page Should Not Contain    Couldn't split the request
    ${posts}=    Wait Until Keyword Succeeds    10s    250ms    Split Calls Sent    /transportation-requests/${tmr_id}/split$
    Length Should Be    ${posts}    1
    ${sent}=    Evaluate    json.loads($posts[0]['body'])    modules=json
    Should Be Equal As Integers    ${sent}[parent][id]    ${tmr_id}
    Should Be True    ${sent}[parent][split]
    Length Should Be    ${sent}[children]    2
    FOR    ${child}    IN    @{sent}[children]
        Should Be True    'assignedLsrs' not in $child or $child['assignedLsrs'] is None    A child carries the LSR: ${child}
        Should Be Equal    ${child}[parentRequest]    ${{ {'id': ${tmr_id}} }}
    END
    ${quantities}=    Evaluate    sorted([[l['cargoQuantity'] for l in c['cargo']] for c in $sent['children']])
    Should Be Equal    ${quantities}    ${{ [[15], [25]] }}
    Should Contain    ${sent}[children][0][cargo][0][description]    MRE

Check Split Shares Line Weight
    [Arguments]    ${width}    ${height}
    ${line}=    Set Variable    Pallets, tires and batteries
    ${id}=    Open Draft TMR For This Test    width=${width}    height=${height}    touch=${{int($width) < 768}}    runtime_monitors=${True}
    Go In App    protected/transportation/requests/${id}/view?tab=Split%20Request
    Pick Supporting Units    2
    Click Role Element    button    Allocate items    exact=${True}    within=main
    IF    int($width) < 640
        ${card}=    Wait For Role Element    region    ${line}    exact=${True}    within=main    timeout=30
        ${tables}=    Count Role Elements    table    Allocate parent items    exact=${True}
        Should Be Equal As Integers    ${tables}    0
        Fill Role Element    spinbutton    /quantity, Child request 1 · /    2    within=${card}
        Click Role Element    button    /^All remaining \\(3\\) of .* to child request 2$/    within=${card}
        ${second}=    Wait For Role Element    spinbutton    /quantity, Child request 2 · /    within=${card}
        Element Attribute Value Should Be    ${second}    value    3
    ELSE
        ${row}=    Wait Until Keyword Succeeds    30s    500ms    Split Item Row    ${line}    ${False}
        Fill Role Element    spinbutton    ${NONE}    2    within=${row}
        Pick Child Request    2
        ${row}=    Split Item Row    ${line}    ${False}
        Click Role Element    button    /All remaining/    within=${row}
    END
    Click Role Element    button    Review split    exact=${True}    within=main
    Wait Until Page Contains Element    xpath://main//li[normalize-space(.)='${line} — 2 EA · 1,800 lb share of line weight']    timeout=15s
    ${second}=    Get WebElement    xpath://main//li[normalize-space(.)='${line} — 3 EA · 2,700 lb share of line weight']
    Scroll Element Into View    ${second}
    Dialog Should Fit The Screen    ${second}    ${width}
    Clear Runtime Monitors
    Click Role Element    button    Create 2 child requests    exact=${True}    within=main
    # The split is done (and its children made) before the test ends: the cleanup removes them with their parent.
    Wait Until Page Contains Element    xpath://*[normalize-space(text())='Request split']    timeout=15s
    ${posts}=    Wait Until Keyword Succeeds    10s    250ms    Split Calls Sent    /transportation-requests/[0-9]+/split$
    Length Should Be    ${posts}    1
    ${sent}=    Evaluate    sorted([[l['cargoQuantity'], l['weight'], l['allocated']] for c in json.loads($posts[0]['body'])['children'] for l in c['cargo']], key=lambda x: x[0])    modules=json
    Should Be Equal    ${sent}    ${{ [[2, 1800, 0], [3, 2700, 0]] }}

# ------------------------------------------------------------------------------
# tmr-cargo-missions
# ------------------------------------------------------------------------------
Check New Mission TMR Picker Shows Cargo
    [Arguments]    ${width}    ${height}
    Open At Size    protected/missions/new    ${width}    ${height}
    Skip If Live Page Denied    New mission
    ${add}=    Wait For Role Element    combobox    /Add a TMR/    within=main    timeout=30
    Element Attribute Value Should Be    ${add}    placeholder    TMR number, place, POC or cargo
    Click Element    ${add}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${cargo}=    Set Variable    12 × Pallets, MRE (Standard Pallet, Class I)
        Fill Role Element    combobox    /Add a TMR/    MRE    within=main
        ${option}=    Wait Until Keyword Succeeds    15s    250ms    Option Containing    ${cargo}
    ELSE
        Press Keys    ${add}    ARROW_DOWN
        ${has}=    Run Keyword And Return Status    Wait For Role Element    option    timeout=15
        Skip If    not ${has}    The live New mission form offers no TMR to add.
        ${option}=    Wait For Role Element    option
        ${text}=    Get Text    ${option}
        ${match}=    Evaluate    re.search(r'\\d+ × [^\\n]+', $text)    modules=re
        Should Not Be Equal    ${match}    ${None}    The first TMR offered does not show what it moves: ${text}
        ${cargo}=    Evaluate    $match.group(0).strip()
    END
    Click Element    ${option}
    ${card}=    Wait Until Keyword Succeeds    10s    250ms    Main List Item Containing    ${cargo}
    Dialog Should Fit The Screen    ${card}    ${width}

Option Containing
    [Arguments]    ${text}
    ${el}=    Execute Javascript    return [...document.querySelectorAll('[role="option"]')].find((o) => o.offsetParent !== null && o.innerText.includes(arguments[0])) || null;    ARGUMENTS    ${text}
    Should Not Be Equal    ${el}    ${None}    No option shows "${text}".
    RETURN    ${el}

Main List Item Containing
    [Arguments]    ${text}
    ${el}=    Execute Javascript    return [...document.querySelectorAll('main li, main [role="listitem"]')].find((o) => o.offsetParent !== null && o.innerText.includes(arguments[0])) || null;    ARGUMENTS    ${text}
    Should Not Be Equal    ${el}    ${None}    No card in main shows "${text}".
    RETURN    ${el}

Check TMR Links Its Mission
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open At Size    protected/requests/6007    ${width}    ${height}
    ELSE
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}
        Open First Listed Request Where    TMR    return !!document.querySelector('main [data-slot="request-mission"] a');
        ...    a mission
    END
    ${on}=    Set Variable    css:main [data-slot="request-mission"]
    Wait Until Keyword Succeeds    30s    250ms    Element Should Contain    ${on}    On mission
    ${link}=    Get WebElement    css:main [data-slot="request-mission"] a
    ${href}=    Get Element Attribute    ${link}    href
    IF    ${is_mock}
        Should Match Regexp    ${href}    /protected/missions/7004$
    ELSE
        Should Match Regexp    ${href}    /protected/missions/[0-9]+$
    END
    ${box}=    Get WebElement    ${on}
    Dialog Should Fit The Screen    ${box}    ${width}
    Click Element    ${link}
    ${path}=    Evaluate    urllib.parse.urlparse($href).path    modules=urllib.parse
    Wait For Url Pattern    ${path}$

# ------------------------------------------------------------------------------
# tmr-change-route-review, tmr-copy-zero-size (mock)
# ------------------------------------------------------------------------------
Check Changed Delivery Marks Route For A Look
    [Documentation]    Mock: fixture TMR 6007 on mission 7004. Local: demo.all's own TMR (its 1st Platoon's, supported by
    ...                its company), submitted and acknowledged, on a New mission of its company's.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open At Size    protected/requests/6007/edit?step=where    1440    900
        ${route}=    Evaluate    {'from': {'label': 'Fuel farm', 'lat': 34.29, 'lon': -116.14}, 'to': {'label': 'FARP', 'lat': 34.33, 'lon': -116.1}, 'mode': 'ground'}
        ${mission}=    Set Variable    7004
    ELSE
        Require Writable Target
        Open E2E Desktop Browser
        Goto E2E App    ${EMPTY}
        ${platoon}=    Set Variable    {"id": ${LOCAL_MY_PLATOON_ID}}
        ${tmr}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${platoon}    originatingUnit=${platoon}
        ...    createdByUnit=${platoon}    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}
        Take Request Steps    ${tmr}    SUBMIT    ACKNOWLEDGE
        ${mission}=    Create Local Mission For TMR    ${tmr}
        # The real route needs no labels (LocationRef: lat and lon).
        ${route}=    Evaluate    {'from': {'lat': 34.29, 'lon': -116.14}, 'to': {'lat': 34.33, 'lon': -116.1}, 'mode': 'ground'}
        Goto E2E App    protected/requests/${tmr}/edit?step\=where
    END
    ${saved}=    Api Call    PUT    /missions/${mission}/route    ${route}
    Should Be Equal As Integers    ${saved}[status]    200
    Fill Role Element    textbox    Delivery/Destination Coordinate    11SMT1000020000    exact=${True}
    Click Role Element    button    Save changes    exact=${True}
    # The saved toast, outside main.
    Wait Until Keyword Succeeds    15s    250ms    Page Has Text Matching    ^Saved T
    Go In App    protected/missions/${mission}?tab=cargo
    ${planned}=    Wait For Role Element    group    Planned route    exact=${True}    timeout=30
    ${status}=    Wait For Role Element    status    within=${planned}
    Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    ${status}
    ...    pickup or delivery place changed after this route was saved. Check it: plan the route again, or keep it if it still fits.
    Click Role Element    button    Keep this route    exact=${True}    within=${planned}
    Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    status    ${NONE}    0    ${planned}
    Verify Role Element Hidden    button    Keep this route    exact=${True}    within=${planned}

Check TMR Copy With Zero Size
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}    roles=["GENERALUSER"]
        ${source}=    Set Variable    6001
    ELSE
        # Local: a General-user-only login makes a draft of its own unit's with that line, then copies it (a TMR
        # can be copied only by its requesting or supporting unit).
        # The seeded template is another unit's, so demo.all reads it first.
        Require Writable Target
        Open E2E Desktop Browser
        Goto E2E App    ${EMPTY}
        ${template}=    Api Call    GET    /transportation-requests/${LOCAL_TMR_TEMPLATE_ID}
        Close E2E Browser
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${{int($width) < 768}}    local_user=${LOCAL_GENERAL_USER_LOGIN}
        ${theirs}=    Set Variable    {"id": ${LOCAL_GENERAL_USER_UNIT_ID}}
        ${source}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    body=${template}[body]    requestingUnit=${theirs}    originatingUnit=${theirs}    createdByUnit=${theirs}
        ...    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}    cargo=${LOCAL_ZERO_SIZE_FUEL_CARGO}
    END
    Goto E2E App    protected/transportation/requests/add?type=TMR&copyFrom=${source}
    Verify Element Contains Text    [data-testid="start-from-message"]    ^Copied    is_regex=${True}    timeout=30
    ${steps}=    Set Variable    main nav[aria-label="Steps"] p
    FOR    ${i}    IN RANGE    4
        ${text}=    Get Text    css:${steps}
        IF    'Cargo' in $text    BREAK
        Click Role Element    button    Next    exact=${True}    within=main
        Sleep    0.3s
    END
    Element Should Contain    css:${steps}    Cargo
    ${summary}=    Get Text    css:main [data-testid="cargo-line-summary"]
    Should Not Contain    ${summary}    ${SPACE}in
    Click Role Element    button    Expand line 1    exact=${True}    within=main
    FOR    ${name}    IN    Length    Width    Height
        ${box}=    Wait For Role Element    spinbutton    /^${name}/    within=main
        Element Attribute Value Should Be    ${box}    value    ${EMPTY}
    END
    Click Role Element    button    Next    exact=${True}    within=main
    Sleep    0.5s
    ${fix}=    Count Role Elements    alert    /Fix the marked fields/    within=main
    Should Be Equal As Integers    ${fix}    0
    Wait Until Keyword Succeeds    10s    250ms    Element Should Not Contain    css:${steps}    Cargo
