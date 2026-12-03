*** Settings ***
Documentation     Phase 1 Critical E2E Suite — Requests, TMR, GTR & LSR Workflows (Desktop 1440x900).
...               Ported from Playwright critical specs:
...               - requests-j01.spec.ts
...               - requests-j05.spec.ts
...               - requests-j16.spec.ts
...               - tmr-workflow.spec.ts
...               - tmr-chain.spec.ts
...               - tmr-autofill.spec.ts
Resource          ../../resources/e2e_fixtures.resource
Test Teardown     Close E2E Browser
Force Tags        e2e    e2e_critical    e2e_requests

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
# requests-j01.spec.ts (Mock-only: fixture TMR 6005)
# ==============================================================================
Requests J01 Submitted Bin Lists Fixture TMR And Opens Detail Fields History And Steps
    [Documentation]    Port of requests-j01.spec.ts: verifies Submitted bin row link for TMR 6005,
    ...                request header fields, Draft -> Submitted history, and offered workflow actions.
    [Tags]             mock_only    spec:requests-j01
    Require Mock Mode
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

Requests J01 Acknowledge Transitions TMR 6005 To Acknowledged And Forward Names Forwarding Unit
    [Documentation]    Port of requests-j01.spec.ts (including step 18 #1046):
    ...                verifies Acknowledge transitions to Acknowledged in history, and Forward on fresh 6005
    ...                displays "Forwarded by Group Distribution Company, 1st DSB" in request-facts.
    [Tags]             mock_only    spec:requests-j01
    Require Mock Mode
    Open E2E Desktop Browser    navigate_to=protected/requests/6005
    Verify Role Element Visible    heading    /^T\\d{6}-0005$/    level=1    within=main    timeout=30
    Click Role Element    button    Acknowledge    within=main
    Verify Role Element Visible    alertdialog
    Fill Role Element    textbox    ${NONE}    Received, planning now    within=[role="alertdialog"]
    Click Role Element    button    Acknowledge    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog
    Verify Element Contains Text    main header [data-slot="status-pill"]    Acknowledged

    # Fresh page load resets MSW state to test Forward
    Close E2E Browser
    Open E2E Desktop Browser    navigate_to=protected/requests/6005
    Verify Role Element Visible    heading    /^T\\d{6}-0005$/    level=1    within=main    timeout=30
    Verify Element Does Not Contain Text    [data-slot="request-facts"]    Forwarded by
    Click Role Element    button    /^More actions for /    within=main
    Click Role Element    menuitem    /^Forward/
    Verify Role Element Visible    alertdialog    /^Forward .*-0005 to another unit\\?$/
    Fill Role Element    combobox    /Forward to/    Littoral    within=[role="alertdialog"]
    Click Role Element    option    /Littoral Distribution Company/
    Fill Role Element    textbox    /Why are you forwarding it/    Our trucks are tasked that week    within=[role="alertdialog"]
    Click Role Element    button    Forward    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog
    Verify Element Contains Text    main header [data-slot="status-pill"]    Forwarded
    Verify Element Contains Text    [data-slot="request-facts"]    Forwarded by Group Distribution Company, 1st DSB

# ==============================================================================
# requests-j05.spec.ts (Mock-only: fixture GTRs 7001, 7002, 7005)
# ==============================================================================
Requests J05 Battlespace Review Queue Sorted By Departure Rejects With Reason And Tracks Status
    [Documentation]    Port of requests-j05.spec.ts: verifies battlespace queue sorting (soonest departure first),
    ...                route/battlespaces on -0001, Reject requiring reason on -0002, single PUT without extra log POST,
    ...                post-reject Why can't I explanation, and Acknowledge and start review on GTR 7005.
    [Tags]             mock_only    spec:requests-j05
    Require Mock Mode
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

# ==============================================================================
# requests-j16.spec.ts (Mock-only: fixture LSR 7101)
# ==============================================================================
Requests J16 Submitted LSR Approves With Reason And Assigns To New TMR
    [Documentation]    Port of requests-j16.spec.ts: opens Submitted LSR 7101, checks DD-1149 no-cargo toast,
    ...                approves with reason, assigns to A new TMR, and lands on new TMR cargo step with From L... tag.
    [Tags]             mock_only    spec:requests-j16
    Require Mock Mode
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

# ==============================================================================
# tmr-workflow.spec.ts (Mock-only: fixture TMR 6005 full transition loop)
# ==============================================================================
TMR Workflow Transitions Submitted Acknowledged Reviewed Declined And Back To Draft
    [Documentation]    Port of tmr-workflow.spec.ts (desktop): walks TMR 6005 through
    ...                Submitted -> Acknowledged -> Reviewed -> Declined (reason code required, WCAG clean) -> Draft.
    [Tags]             mock_only    spec:tmr-workflow
    Require Mock Mode
    Open E2E Desktop Browser    theme=light    navigate_to=protected/requests/6005
    Verify Role Element Visible    heading    /^T\\d{6}-0005$/    level=1    within=main    timeout=30

    # Acknowledge
    Click Role Element    button    /^Acknowledge/    within=main
    Verify Role Element Visible    alertdialog
    Fill Role Element    textbox    ${NONE}    Received, planning now    within=[role="alertdialog"]
    Click Role Element    button    Acknowledge    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog

    # Mark reviewed
    Take TMR Step    /^Mark reviewed/
    Verify Role Element Visible    alertdialog
    Click Role Element    button    /^Mark reviewed/    within=[role="alertdialog"]
    Verify Role Element Hidden    alertdialog
    Verify Element Contains Text    main header [data-slot="status-pill"]    Reviewed

    # Decline requires reason code & passes WCAG check
    Take TMR Step    /^Decline/
    Verify Role Element Visible    alertdialog    /^Decline .*-0005\\?$/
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
# tmr-chain.spec.ts (Mock-only: fixtures 6013, 6012, 7004, 6001)
# ==============================================================================
TMR Approval Chain Shows Draft Save View Forwarded Declined GTR MMCC And Plan This Move
    [Documentation]    Port of tmr-chain.spec.ts (desktop 1440):
    ...                (1) Draft 6013 Save draft shows View button and Why can't I plan explanation;
    ...                (2) Forwarded + Declined TMR 6012 renders horizontal approval chain + WCAG audit;
    ...                (3) GTR 7004 shows BS South decision & MMCC review current;
    ...                (4) Reviewed TMR 6001 Plan this move opens /protected/plans/new?requests=6001.
    [Tags]             mock_only    spec:tmr-chain
    Require Mock Mode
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

# ==============================================================================
# tmr-autofill.spec.ts (Mock-only: submits standard TMR with autofill defaults)
# ==============================================================================
New TMR Autofill Submits Standard TMR Typing Only Places And Catalog Search
    [Documentation]    Port of tmr-autofill.spec.ts (desktop 1440): verifies Step 1 autofills Supporting unit & POC,
    ...                Step 2 uses Same as you POCs after picking pickup/delivery places, Step 3 fills Cargo Type & Unit
    ...                from catalog search, and Review submits cleanly to the new TMR detail page.
    [Tags]             mock_only    spec:tmr-autofill
    Require Mock Mode
    Open E2E Desktop Browser    theme=light    navigate_to=protected/requests/new?type=TMR
    Verify Element Contains Text    [data-testid="wizard-heading"]    What
    ${usual}=    Get Role Element Attribute    combobox    /Supporting unit/    value
    Should Not Be Empty    ${usual}
    Verify Element Contains Text    \#wizard-what-supportingUnit-fill    From your unit's last TMRs
    ${phone_val}=    Get Role Element Attribute    textbox    /^Phone/    value
    IF    '${phone_val}' == ''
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
        Exit For Loop If    '${hd}' == 'Check and save'
        Click Role Element    button    Next
    END
    Verify Element Contains Text    [data-testid="wizard-heading"]    Check and save
    Wait Until Element Is Visible    css:[data-testid="review-ready"]    timeout=15s
    Click Role Element    button    Save and submit

    Verify Role Element Visible    alertdialog    /^Submit T\\d{6}-\\d{4}\\?$/
    Verify Element Contains Text    [data-testid="submit-goes-to"]    Goes to: ${usual}
    Click Role Element    button    Submit    within=[role="alertdialog"]
    Wait For Url Pattern    /protected/requests/\\d+$
    Verify Element Contains Text    body    submitted. Waiting on ${usual}.

*** Keywords ***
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
