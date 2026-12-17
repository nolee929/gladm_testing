*** Settings ***
Documentation     WP-17: five gladm/ui e2e specs on requests, forms and the unit box:
...               - form-error-messages.spec.ts (HSI sweep 11 Dec 2026): Add a person and Add a citation say what to fix at
...                 each field (aria-describedby) and put the cursor in the first field to fix, at 1440, 768 and 390;
...               - lsr-approve-builds-tmr.spec.ts (8 Dec 2026): the S-4/G-4 approving an LSR answers "Does it need
...                 transport?" Yes, and the LSR is approved and its TMR built in one step, opened at Cargo, at desk and
...                 phone size;
...               - request-tag.spec.ts (#189): the request wizard's optional Tag (100 characters at most) under More
...                 details, at 1440, 768 and 390, and the Requests list's Tag column right after Exercise;
...               - tmr-cargo-locked-on-mission.spec.ts (#1452): a TMR on a mission keeps its cargo lines (Cargo tab with
...                 no Edit, a note and a link to the mission; the Cargo step of Edit read-only), at 1440, 768 and 390;
...               - unit-picker-enter.spec.ts (#1176): the unit box on Today, All areas and Supply Home switches the unit by
...                 tap or keyboard, Enter keeps a picked unit, and a typed name with no match stays and says so.
...               Mock: the specs' fixtures (LSR 7101, TMR 6007 on mission 7004, the S-4's tree 1st DSB (110) › HQ Co
...               (111), GDC (112), LDC (113), Spt Co (114)).
...               Local (writable): the forms are only checked (nothing is saved: every Save is refused by the form). The
...               LSR test makes an LSR of its own (demo.all's company, supported by 1st DSB, submitted) and approves it as
...               demo.unitsupervisor; the cargo-lock tests make a TMR of their own (demo.all's platoon, supported by its
...               company, submitted and acknowledged) and a New mission with it. The teardown deletes what was made
...               (the mission first; the TMR and LSR go back to Draft or are canceled, then deleted). The unit box
...               tests sign in as demo.unitsupervisor, whose unit is 1st DSB (id 19) over HQ Co, LDC, Spt Co and GDC
...               (900000022 to 900000025), and check the seeded names loosely ("1st DSB HQ Co" there).
...               Live: read-only. The forms' writes are blocked; the LSR test opens Approve on the account's first LSR
...               that offers it, answers Yes and leaves with Escape; the cargo-lock tests use the account's first TMR
...               with the lock note; the unit box uses the account's own units (skips when it has fewer than two).
...               Writes are blocked (Live Should Not Write) and a test skips when the account lacks the data.
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_local_data.resource
Test Teardown     Run Keywords    Delete Created Records As Their Maker    AND    Close E2E Browser
Test Tags         e2e    e2e_wp17_requests    wp-17

*** Variables ***
# Live safety net: the person and citation saves (reads are GETs, never blocked).
${FORM_WRITES}          /personnel(\\?|/\\d+|$)|/citations(\\?|/\\d+|$)
# Live safety net: request saves, workflow steps and creates; not POST .../transportation-requests/search (a read).
${REQUEST_WRITES}       /transportation-requests(\\?|/\\d+|$)|/missions(\\?|/\\d+|$)
${CITATION_ROLES}       ["CITATIONMANAGER"]
${APPROVE_OFFERED}      return [...document.querySelectorAll('main [role=group][aria-label="Next steps"] button')].some((b) => /^Approve$/.test(b.innerText.trim()));
${LOCK_SHOWN}           return !!document.querySelector('[data-testid="cargo-mission-lock"] a[href*="/protected/missions/"]');
${LOCK_WORDS}           ^This TMR is on mission \\S+\\. Take it off the mission to change its line items\\.
${MORE_DETAILS_WORDS}   ^More details \\(mode, A-driver, exercise, phase, tag, flight, message number\\)$

*** Test Cases ***
# ==============================================================================
# form-error-messages.spec.ts
# ==============================================================================
Add A Person Says What To Fix At Each Field At 1440
    [Tags]    spec:form-error-messages
    Check Add A Person Says What To Fix    1440    900

Add A Person Says What To Fix At Each Field At 768
    [Tags]    spec:form-error-messages
    Check Add A Person Says What To Fix    768    1024

Add A Person Says What To Fix At Each Field At 390
    [Tags]    spec:form-error-messages
    Check Add A Person Says What To Fix    390    844

Add A Citation Says What To Fix At Each Field At 1440
    [Tags]    spec:form-error-messages
    Check Add A Citation Says What To Fix    1440    900

Add A Citation Says What To Fix At Each Field At 768
    [Tags]    spec:form-error-messages
    Check Add A Citation Says What To Fix    768    1024

Add A Citation Says What To Fix At Each Field At 390
    [Tags]    spec:form-error-messages
    Check Add A Citation Says What To Fix    390    844

# ==============================================================================
# lsr-approve-builds-tmr.spec.ts
# ==============================================================================
Approving An LSR That Needs Transport Builds Its TMR At 1440
    [Documentation]    Local: an LSR of the test's own, approved by demo.unitsupervisor (1st DSB); the TMR it builds is
    ...                requested by 1st DSB. Live: the Approve dialog of the account's first LSR offering Approve is
    ...                answered Yes and left with Escape.
    [Tags]    spec:lsr-approve-builds-tmr
    Check Approve Builds TMR    1440    900

Approving An LSR That Needs Transport Builds Its TMR At 390
    [Tags]    spec:lsr-approve-builds-tmr
    Check Approve Builds TMR    390    844

# ==============================================================================
# request-tag.spec.ts
# ==============================================================================
A Request Has A Tag Of Its Own Beside The Exercise At 1440
    [Documentation]    #189. Wizard only: nothing is saved (Next keeps the request in the browser).
    [Tags]    spec:request-tag
    Check Request Tag In The Wizard    1440    900

A Request Has A Tag Of Its Own Beside The Exercise At 768
    [Tags]    spec:request-tag
    Check Request Tag In The Wizard    768    1024

A Request Has A Tag Of Its Own Beside The Exercise At 390
    [Tags]    spec:request-tag
    Check Request Tag In The Wizard    390    844

The Requests List Shows The Tag Column After Exercise At 1440
    [Documentation]    #189 (3 Dec): Tag is shown by default, right after Exercise. Live: skips when the list shows no table.
    [Tags]    spec:request-tag
    Check Tag Column After Exercise

# ==============================================================================
# tmr-cargo-locked-on-mission.spec.ts
# ==============================================================================
A TMR On A Mission Has No Cargo Edit And Says Why At 1440
    [Documentation]    #1452. Mock: TMR 6007 on mission 7004. Local: a TMR and a mission of the test's own. Live: the
    ...                account's first TMR showing the lock note (skips when none does).
    [Tags]    spec:tmr-cargo-locked-on-mission
    Check Cargo Tab Locked On Mission    1440    900

A TMR On A Mission Has No Cargo Edit And Says Why At 768
    [Tags]    spec:tmr-cargo-locked-on-mission
    Check Cargo Tab Locked On Mission    768    1024

A TMR On A Mission Has No Cargo Edit And Says Why At 390
    [Tags]    spec:tmr-cargo-locked-on-mission
    Check Cargo Tab Locked On Mission    390    844

A TMR On A Mission Lists Its Cargo Read Only In Edit At 1440
    [Tags]    spec:tmr-cargo-locked-on-mission
    Check Cargo Step Locked On Mission    1440    900

A TMR On A Mission Lists Its Cargo Read Only In Edit At 768
    [Tags]    spec:tmr-cargo-locked-on-mission
    Check Cargo Step Locked On Mission    768    1024

A TMR On A Mission Lists Its Cargo Read Only In Edit At 390
    [Tags]    spec:tmr-cargo-locked-on-mission
    Check Cargo Step Locked On Mission    390    844

# ==============================================================================
# unit-picker-enter.spec.ts
# ==============================================================================
Today A Tapped Unit Pick Switches And Enter Keeps It At 1440
    [Documentation]    #1176. Local: demo.unitsupervisor (1st DSB). Live: the account's own units; skips with fewer
    ...                than two besides the one shown.
    [Tags]    spec:unit-picker-enter
    Check Tapped Pick Then Enter Keeps Unit    1440    900

Today A Tapped Unit Pick Switches And Enter Keeps It At 768
    [Tags]    spec:unit-picker-enter
    Check Tapped Pick Then Enter Keeps Unit    768    1024

Today A Tapped Unit Pick Switches And Enter Keeps It At 390
    [Tags]    spec:unit-picker-enter
    Check Tapped Pick Then Enter Keeps Unit    390    844

Today Enter Picks The Typed Unit And Keeps Text With No Match At 1440
    [Tags]    spec:unit-picker-enter
    Check Enter Picks Typed Unit Or Says No Match    1440    900

Today Enter Picks The Typed Unit And Keeps Text With No Match At 768
    [Tags]    spec:unit-picker-enter
    Check Enter Picks Typed Unit Or Says No Match    768    1024

Today Enter Picks The Typed Unit And Keeps Text With No Match At 390
    [Tags]    spec:unit-picker-enter
    Check Enter Picks Typed Unit Or Says No Match    390    844

All Areas And Supply Home Switch The Unit By Keyboard At 1440
    [Documentation]    #1176. Local and live: the Supply Home half skips when the login has no Supply app tile.
    [Tags]    spec:unit-picker-enter
    Check Areas And Supply Home Switch By Keyboard    1440    900

All Areas And Supply Home Switch The Unit By Keyboard At 768
    [Tags]    spec:unit-picker-enter
    Check Areas And Supply Home Switch By Keyboard    768    1024

All Areas And Supply Home Switch The Unit By Keyboard At 390
    [Tags]    spec:unit-picker-enter
    Check Areas And Supply Home Switch By Keyboard    390    844

*** Keywords ***
# ------------------------------------------------------------------------------
# Shared
# ------------------------------------------------------------------------------
Open Sized Page
    [Documentation]    The browser at a size (touch below 768, as the phone project) at ${path} (none: stays on the landing).
    [Arguments]    ${path}    ${width}    ${height}    &{open}
    ${touch}=    Evaluate    int($width) < 768
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    &{open}
    IF    $path is not None    Goto E2E App    ${path}

Page Should Fit Width
    [Documentation]    The page is no wider than the screen (document scrollWidth <= ${width} + ${slack}).
    [Arguments]    ${width}    ${slack}=0
    ${scroll}=    Execute Javascript    return document.documentElement.scrollWidth;
    Should Be True    ${scroll} <= int(${width}) + int(${slack})    The page is ${scroll}px wide on a ${width}px screen.

Field Description
    [Documentation]    The words of the field's linked description (its hint, fill note and error, as a screen reader reads them).
    [Arguments]    ${field}
    ${text}=    Execute Javascript
    ...    return (arguments[0].getAttribute('aria-describedby') || '').split(/\\s+/).map((id) => id ? ((document.getElementById(id) || {}).textContent || '') : '').join(' ');
    ...    ARGUMENTS    ${field}
    RETURN    ${text}

Field Description Should Contain
    [Arguments]    ${field}    ${words}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Field Description Contains    ${field}    ${words}

Field Description Contains
    [Arguments]    ${field}    ${words}
    ${text}=    Field Description    ${field}
    Should Contain    ${text}    ${words}

Every Invalid Field Should Be Described
    [Documentation]    Every field in main marked wrong (aria-invalid="true") has words linked to it.
    ${bare}=    Execute Javascript
    ...    const words = (el) => (el.getAttribute('aria-describedby') || '').split(/\\s+/).map((id) => id ? ((document.getElementById(id) || {}).textContent || '') : '').join(' ').trim();
    ...    return [...document.querySelectorAll('main [aria-invalid="true"]')].filter((el) => !words(el)).map((el) => el.getAttribute('aria-label') || el.name || el.id || el.tagName);
    Should Be Empty    ${bare}    These fields are marked wrong with no words linked to them: ${bare}

Role Count Should Settle At
    [Arguments]    ${role}    ${name}    ${count}    ${within}=${NONE}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Role Count Now Is    ${role}    ${name}    ${count}    ${within}

Role Count Now Is
    [Arguments]    ${role}    ${name}    ${count}    ${within}
    ${n}=    Count Role Elements    ${role}    ${name}    within=${within}
    Should Be Equal As Integers    ${n}    ${count}

# ------------------------------------------------------------------------------
# form-error-messages
# ------------------------------------------------------------------------------
Open Form Page
    [Documentation]    Opens a form at a size. Mock: with ${extra_roles} (gladm.mock.extraRoles). Live: the person and
    ...                citation saves are blocked, and the test skips when GLADM refuses the page.
    [Arguments]    ${path}    ${width}    ${height}    ${what}    ${extra_roles}=${NONE}
    ${is_mock}=    Is Mock Mode
    ${roles}=    Set Variable If    ${is_mock}    ${extra_roles}    ${NONE}
    Open Sized Page    ${NONE}    ${width}    ${height}    extra_roles=${roles}
    Live Should Not Write    ${FORM_WRITES}
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${what}

Check Add A Person Says What To Fix
    [Arguments]    ${width}    ${height}
    Open Form Page    protected/records/personnel/new    ${width}    ${height}    Add a person
    Verify Role Element Visible    heading    Add a person    exact=${True}    level=1    timeout=20
    ${email}=    Wait For Role Element    textbox    /Email/
    Fill Role Element    textbox    /Email/    not-an-email
    Press Keys    ${email}    TAB
    Attribute Should Become    ${email}    aria-invalid    true
    Field Description Should Contain    ${email}    Enter an email address like name@usmc.mil.
    Fill Role Element    textbox    /EDIPI/    -99999999

    # Save: refused by the form (nothing is sent), the cursor in the first field to fix.
    Click Role Element    button    Add person    exact=${True}
    ${first}=    Wait For Role Element    textbox    /First name/
    Element Should Be Focused    ${first}
    Attribute Should Become    ${first}    aria-invalid    true
    Field Description Should Contain    ${first}    Enter the first name.
    ${edipi}=    Wait For Role Element    textbox    /EDIPI/
    Attribute Should Become    ${edipi}    aria-invalid    true
    Field Description Should Contain    ${edipi}    An EDIPI is 10 digits
    Every Invalid Field Should Be Described

Check Add A Citation Says What To Fix
    [Documentation]    Mock: the mock user writes citations as a Citation manager (as e2e/safety-wp92.spec.ts). Local:
    ...                demo.all has the role. Live: skips when the account cannot open Add a citation.
    [Arguments]    ${width}    ${height}
    Open Form Page    protected/safety/citations/new    ${width}    ${height}    Add a citation    extra_roles=${CITATION_ROLES}
    Verify Role Element Visible    heading    Add a citation    exact=${True}    level=1    timeout=20
    ${email}=    Wait For Role Element    textbox    /E-mail/
    Fill Role Element    textbox    /E-mail/    not-an-email
    Press Keys    ${email}    TAB
    Attribute Should Become    ${email}    aria-invalid    true
    Field Description Should Contain    ${email}    Type an e-mail address like name@example.mil

    Click Role Element    button    Save citation    exact=${True}
    ${person}=    Wait For Role Element    combobox    /Cited person/
    Element Should Be Focused    ${person}
    Attribute Should Become    ${person}    aria-invalid    true
    Field Description Should Contain    ${person}    Pick the person who was cited.
    # Not exact, as getByRole's default: the label also carries the required mark (an aria-hidden "*").
    ${type}=    Wait For Role Element    combobox    Citation type
    Attribute Should Become    ${type}    aria-invalid    true
    Field Description Should Contain    ${type}    Choose the citation type.
    Every Invalid Field Should Be Described

# ------------------------------------------------------------------------------
# lsr-approve-builds-tmr
# ------------------------------------------------------------------------------
Open Submitted LSR As The Approver
    [Documentation]    Copy of WP-02's Open Submitted LSR For This Test. Mock: fixture LSR 7101 (40 cases of MRE, submitted
    ...                to the mock user's battalion). Local (writes allowed): demo.all makes an LSR of the test's own from
    ...                its company with that one MRE line, supported by 1st DSB, and submits it; then the browser signs in
    ...                as demo.unitsupervisor (1st DSB's supervisor, offered Approve as the mock user is) at the LSR.
    ...                Returns the LSR's id.
    [Arguments]    ${width}    ${height}
    ${touch}=    Evaluate    int($width) < 768
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    navigate_to=protected/requests/7101
        RETURN    7101
    END
    Require Writable Target
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}
    Goto E2E App    ${LANDING_PATH}
    ${mine}=    Set Variable    {"id": ${LOCAL_MY_UNIT_ID}}
    ${id}=    Create Local Request    ${LOCAL_LSR_TEMPLATE_ID}    30    Submitted    requestingUnit=${mine}    originatingUnit=${mine}
    ...    createdByUnit=${mine}    supportingUnit={"id": ${LOCAL_BATTALION_ID}}    lineItems=${LOCAL_MRE_LSR_LINES}
    Close E2E Browser
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    local_user=${LOCAL_SUPERVISOR_LOGIN}
    Note Login Switched For Cleanup
    Goto E2E App    protected/requests/${id}
    RETURN    ${id}

Button Should Be Off
    [Arguments]    ${button}    ${what}
    ${off}=    Execute Javascript    return arguments[0].disabled === true || arguments[0].getAttribute('aria-disabled') === 'true';
    ...    ARGUMENTS    ${button}
    Should Be True    ${off}    ${what} is not off.

Check Approve Builds TMR
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    IF    ${is_live}
        Open Sized Page    ${NONE}    ${width}    ${height}
        ${lsr}=    Open First Listed Request Where    LSR    ${APPROVE_OFFERED}    an Approve step for this account
        Live Should Not Write    ${REQUEST_WRITES}
    ELSE
        ${lsr}=    Open Submitted LSR As The Approver    ${width}    ${height}
    END
    ${h1}=    Wait For Role Element    heading    level=1    within=main    timeout=30
    ${number}=    Get Text    ${h1}
    ${number}=    Strip String    ${number}
    ${next}=    Wait For Role Element    group    Next steps    exact=${True}    timeout=30
    Click Role Element    button    Approve    exact=${True}    within=${next}
    ${approve}=    Wait For Role Element    alertdialog    Approve ${number}?    exact=${True}
    ${asked}=    Execute Javascript    return !!arguments[0].querySelector('[data-testid="lsr-needs-transport"]');
    ...    ARGUMENTS    ${approve}
    IF    ${is_live} and not ${asked}
        Press Keys    None    ESCAPE
        Skip    The live build's LSR Approve does not ask "Does it need transport?" yet.
    END
    # Live: no reason is typed (Escape then leaves without a question about unsaved words).
    IF    not ${is_live}
        Fill Role Element    textbox    /^Why are you approving/    Stock on hand; it rides to the FEX.    within=${approve}
    END
    # The question has no default: Approve waits for the answer.
    ${question}=    Wait For Role Element    group    Does it need transport?    exact=${True}    within=${approve}
    ${confirm}=    Wait For Role Element    button    Approve    exact=${True}    within=${approve}
    Button Should Be Off    ${confirm}    Approve (before "Does it need transport?" is answered)
    Answer LSR Needs Transport    answer=Yes
    Element Should Contain    ${question}    Your unit requests the TMR and submits it to your UMCC.
    ${tmr}=    Wait For Role Element    combobox    TMR    exact=${True}    within=${approve}
    Field Value Should Be    ${tmr}    ${EMPTY}
    ${build}=    Wait For Role Element    button    Approve and build TMR    exact=${True}    within=${approve}
    IF    ${is_live}
        Press Keys    None    ESCAPE
        Verify Role Element Hidden    alertdialog    Approve ${number}?    exact=${True}
        Pass Execution    Live is read-only: the Approve dialog was answered Yes and left with Escape (nothing approved).
    END
    Click Element    ${build}

    # The TMR opens at Cargo, the LSR's supply item copied in and marked, for the S-4/G-4 to check and submit.
    ${url}=    Wait For Url Pattern    /protected/requests/\\d+/edit\\?step=cargo$    timeout=30
    Remember New TMR From This Page
    ${tmr_id}=    Evaluate    re.search(r'/requests/(\\d+)/edit', $url).group(1)    modules=re
    ${num_re}=    Evaluate    re.escape($number)    modules=re
    # A toast (notify.success), shown outside main.
    Wait Until Keyword Succeeds    15s    250ms    Page Has Text Matching
    ...    ^Copied 1 supply item from ${num_re} into cargo\\. Check each line
    # The approving unit (the LSR's supporting unit: the mock user's battalion, demo.unitsupervisor's 1st DSB) requests it.
    IF    ${is_mock}
        Wait Until Keyword Succeeds    15s    250ms    Page Has Text Matching    ^You[’']re submitting as: 1st DSB
    ELSE
        Wait Until Keyword Succeeds    15s    250ms    Page Has Text Matching    ^You[’']re submitting as: \\S
        ${made}=    Api Call    GET    /transportation-requests/${tmr_id}
        Should Be Equal As Integers    ${made}[body][requestingUnit][id]    ${LOCAL_BATTALION_ID}
        ...    The TMR built on Approve is not requested by the approving unit (1st DSB): ${made}[body][requestingUnit]
    END
    Wait Until Keyword Succeeds    20s    250ms    Element Text Should Be
    ...    css:[data-testid="cargo-line"]:first-of-type [data-testid="cargo-line-lsr"]    From ${number}
    ${line}=    Get WebElement    css:[data-testid="cargo-line"]
    ${description}=    Wait For Role Element    textbox    /^Description/    within=${line}
    Field Value Should Be    ${description}    MRE, Meal Ready-to-Eat, 12/case
    Page Should Fit Width    ${width}

    # The LSR is on the TMR it built (its Assigned LSRs).
    ${assigned}=    Wait For Role Element    region    Assigned LSRs (1)    exact=${True}
    Element Should Contain    ${assigned}    ${number}

# ------------------------------------------------------------------------------
# request-tag
# ------------------------------------------------------------------------------
Check Request Tag In The Wizard
    [Arguments]    ${width}    ${height}
    Open Sized Page    ${NONE}    ${width}    ${height}    reduced_motion=${True}
    Live Should Not Write    ${REQUEST_WRITES}
    Goto E2E App    protected/requests/new?type=TMR
    Skip If Live Page Denied    the new TMR form
    Wizard Heading Should Be    What
    Fill Phone If Empty
    # Live (an older build may have no Tag): Open More Details For skips there.
    Open More Details For    textbox    /^Tag/
    # gladm's words for a TMR (WhatStep): the phase and the message number are in More details too.
    Main Text Should Match Line    ${MORE_DETAILS_WORDS}
    ${tag}=    Wait For Role Element    textbox    /^Tag/
    Field Description Should Contain    ${tag}    separate from the exercise
    Verify Role Element Visible    combobox    Exercise    exact=${True}
    # Free text; the box stops at 100 characters.
    ${long}=    Evaluate    't' * 110
    Fill Role Element    textbox    /^Tag/    ${long}
    Field Value Should Be    ${tag}    ${{ 't' * 100 }}
    Fill Role Element    textbox    /^Tag/    Bravo lot 3
    Page Should Not Scroll Sideways
    # Optional: Next is not held up by it.
    Click Role Element    button    Next    exact=${True}
    Wizard Heading Should Be    Where and when

Check Tag Column After Exercise
    ${is_live}=    Is Live Mode
    Open Sized Page    protected/requests?type\=TMR&bin\=submitted    1440    900
    Skip If Live Page Denied    Requests
    ${shown}=    Run Keyword And Return Status    Wait For Role Element    columnheader    /^Tag/    within=main    timeout=30
    IF    ${is_live} and not ${shown}
        ${any}=    Count Role Elements    columnheader    within=main
        Skip If    ${any} == 0    The live Requests list shows no table for submitted TMRs (none to list).
    END
    Verify Role Element Visible    columnheader    /^Tag/    within=main    timeout=5
    ${names}=    Get Role Elements Text    columnheader    within=main
    ${tag_at}=    Evaluate    next((i for i, n in enumerate($names) if n.startswith('Tag')), -1)
    ${exercise_at}=    Evaluate    next((i for i, n in enumerate($names) if n.startswith('Exercise')), -1)
    Should Be True    ${exercise_at} >= 0    The Requests list has no Exercise column: ${names}
    Should Be Equal As Integers    ${tag_at}    ${exercise_at + 1}    Tag is not right after Exercise: ${names}
    Page Should Not Scroll Sideways

# ------------------------------------------------------------------------------
# tmr-cargo-locked-on-mission
# ------------------------------------------------------------------------------
Open TMR On A Mission
    [Documentation]    Mock: TMR 6007 on mission 7004. Local (writes allowed): demo.all makes a TMR of its platoon's that
    ...                its company supports, submits and acknowledges it, and puts it on a New mission of its own; both are
    ...                deleted in the teardown. Live: the first TMR whose Cargo tab shows the lock note with a mission link
    ...                (skips when none does); writes blocked. Opens protected/requests/<id>/${path}; returns
    ...                [tmr id, mission id].
    [Arguments]    ${width}    ${height}    ${path}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    IF    ${is_mock}
        Open Sized Page    protected/requests/6007/${path}    ${width}    ${height}
        RETURN    6007    7004
    ELSE IF    ${is_live}
        Open Sized Page    ${NONE}    ${width}    ${height}
        ${tmr}=    Open First Listed Request Where    TMR    ${LOCK_SHOWN}    a cargo lock note (a TMR on a mission)
        ...    query=?tab=cargo
        Live Should Not Write    ${REQUEST_WRITES}
        ${href}=    Execute Javascript
        ...    return document.querySelector('[data-testid="cargo-mission-lock"] a[href*="/protected/missions/"]').getAttribute('href');
        ${mission}=    Evaluate    re.search(r'/protected/missions/(\\d+)', $href).group(1)    modules=re
        Goto E2E App    protected/requests/${tmr}/${path}
        RETURN    ${tmr}    ${mission}
    END
    Require Writable Target
    Open Sized Page    ${LANDING_PATH}    ${width}    ${height}
    ${platoon}=    Set Variable    {"id": ${LOCAL_MY_PLATOON_ID}}
    ${tmr}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${platoon}    originatingUnit=${platoon}
    ...    createdByUnit=${platoon}    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}    cargo=${LOCAL_PALLET_CARGO}
    Take Request Steps    ${tmr}    SUBMIT    ACKNOWLEDGE
    ${mission}=    Create Local Mission For TMR    ${tmr}
    Goto E2E App    protected/requests/${tmr}/${path}
    RETURN    ${tmr}    ${mission}

Check Cargo Tab Locked On Mission
    [Arguments]    ${width}    ${height}
    ${tmr}    ${mission}=    Open TMR On A Mission    ${width}    ${height}    ?tab=cargo
    Wait Until Element Is Visible    css:[data-testid="cargo-mission-lock"]    timeout=30s
    ${note}=    Get WebElement    css:[data-testid="cargo-mission-lock"]
    Scope Text Should Match    ${note}    ${LOCK_WORDS}
    Role Count Should Settle At    link    /^Edit cargo\\b/    0
    ${link}=    Wait For Role Element    link    /^Open mission /    within=${note}
    Attribute Should Match    ${link}    href    /protected/missions/${mission}$
    ${box}=    Element Box    ${note}
    Should Be True    ${box}[right] <= int(${width}) + 1    The note ends at ${box}[right]px, past the ${width}px screen.
    Click Element    ${link}
    Wait For Url Pattern    /protected/missions/${mission}$    timeout=30

Check Cargo Step Locked On Mission
    [Arguments]    ${width}    ${height}
    ${tmr}    ${mission}=    Open TMR On A Mission    ${width}    ${height}    edit?step=cargo
    Wait Until Element Is Visible    css:[data-testid="cargo-locked-step"]    timeout=30s
    ${step}=    Get WebElement    css:[data-testid="cargo-locked-step"]
    Scope Text Should Match    [data-testid="cargo-locked-step"] [data-testid="cargo-mission-lock"]    ${LOCK_WORDS}
    ${lines}=    Wait For Role Element    list    Cargo lines    exact=${True}    within=${step}
    Verify Role Element Visible    listitem    within=${lines}
    # No editor: no catalog search, no line to type in, no Add cargo.
    Css Count Should Be    [data-testid="cargo-line"]    0
    Role Count Should Settle At    textbox    ${NONE}    0    within=${step}
    Page Should Fit Width    ${width}    slack=1

# ------------------------------------------------------------------------------
# unit-picker-enter
# ------------------------------------------------------------------------------
Unit Box
    [Documentation]    The shared ScopeUnitPicker's box (Today, All areas, each app's Home).
    ${box}=    Wait For Role Element    combobox    Unit    exact=${True}    within=[data-slot="unit-chip"]    timeout=30
    RETURN    ${box}

Unit Box Value Should Match
    [Arguments]    ${pattern}    ${timeout}=15s
    ${box}=    Unit Box
    Field Value Should Match    ${box}    ${pattern}    ${timeout}

Unit Options Count
    ${n}=    Execute Javascript
    ...    const list = [...document.querySelectorAll('[role="listbox"]')].find((l) => l.getAttribute('aria-label') === 'Unit suggestions');
    ...    return list ? list.querySelectorAll('[role="option"]').length : 0;
    RETURN    ${n}

Type In Unit Box
    [Documentation]    Clicks the box (its text is picked, so typing replaces it) and types, as a user does.
    [Arguments]    ${text}
    ${box}=    Unit Box
    Click Element    ${box}
    Press Keys    None    ${text}

Open Unit Box Page
    [Documentation]    Opens ${path} at a size with the fetch monitor on (the reads for a picked unit are checked). Local:
    ...                demo.unitsupervisor (1st DSB, as the mock S-4). Returns the units to pick: a dictionary of four
    ...                picks (hq, ldc, gdc, spt), each {typed, shown (regex), id (None: read from the address)}, and
    ...                "top" (a regex for the unit shown first).
    ...                Live: the account's own units, from its box's list: the first two that no other name contains
    ...                (skips with fewer, or with no unit box).
    [Arguments]    ${path}    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    Open Sized Page    ${NONE}    ${width}    ${height}    runtime_monitors=${True}    local_user=${LOCAL_SUPERVISOR_LOGIN}
    Goto E2E App    ${path}
    IF    ${is_mock}
        ${plan}=    Evaluate    {'top': '^1st DSB$', 'hq': {'typed': 'hqco', 'shown': '^HQ Co$', 'id': '111'}, 'ldc': {'typed': 'LDC', 'shown': '^LDC$', 'id': '113'}, 'gdc': {'typed': 'GDC', 'shown': '^GDC$', 'id': '112'}, 'spt': {'typed': 'spt co', 'shown': '^Spt Co$', 'id': '114'}}
        RETURN    ${plan}
    ELSE IF    not ${is_live}
        # The seeded 1st DSB (id 19) shows its short name "1-DSB"; its companies are "1st DSB HQ Co" and so on (900000022 to 900000025).
        ${plan}=    Evaluate    {'top': '^(1-DSB|1st D(SB|istribution Support Battalion))$', 'hq': {'typed': 'hqco', 'shown': '(HQ Co|Headquarters Company)', 'id': '900000022'}, 'ldc': {'typed': 'LDC', 'shown': '(LDC|Littoral Distribution Company)', 'id': '900000023'}, 'gdc': {'typed': 'GDC', 'shown': '(GDC|Group Distribution Company)', 'id': '900000025'}, 'spt': {'typed': 'spt co', 'shown': '(Spt Co|Support Company)', 'id': '900000024'}}
        RETURN    ${plan}
    END
    ${has}=    Run Keyword And Return Status    Unit Box
    Skip If    not ${has}    The live account has no unit box on this page (it sees one unit only).
    ${box}=    Unit Box
    ${now}=    Field Value    ${box}
    Click Element    ${box}
    Run Keyword And Ignore Error    Wait For Role Element    listbox    Unit suggestions    exact=${True}    timeout=10
    ${labels}=    Execute Javascript
    ...    const list = [...document.querySelectorAll('[role="listbox"]')].find((l) => l.getAttribute('aria-label') === 'Unit suggestions');
    ...    if (!list) return [];
    ...    return [...list.querySelectorAll('[role="option"]')].map((o) => ((o.querySelector('span') || o).textContent || '').replace(/^[\\s\\u00a0–]+/, '').trim()).filter(Boolean);
    Press Keys    None    ESCAPE
    ${picks}=    Evaluate    (lambda labels, now: [n for n in dict.fromkeys(labels) if n != now and not any(n.lower() in m.lower() for m in labels if m != n)][:2])($labels, $now)
    Skip If    len($picks) < 2    The live account's unit box offers fewer than two other units to pick: ${labels}
    ${plan}=    Evaluate    (lambda a, b, top: {'top': '^' + re.escape(top) + '$', 'hq': {'typed': a, 'shown': '^' + re.escape(a) + '$', 'id': None}, 'ldc': {'typed': a, 'shown': '^' + re.escape(a) + '$', 'id': None}, 'gdc': {'typed': a, 'shown': '^' + re.escape(a) + '$', 'id': None}, 'spt': {'typed': b, 'shown': '^' + re.escape(b) + '$', 'id': None}})($picks[0], $picks[1], $now)    modules=re
    # The list was opened to read it: start again from a fresh page.
    Reload Page
    Wait For App Shell
    RETURN    ${plan}

Unit Pick Should Reload
    [Documentation]    The page shows the picked unit in its address (?unit=<id>) and asks again for what waits on the user
    ...                there (GET /me/waiting?unitId=<id>): its data reloads for the pick. Returns the id.
    [Arguments]    ${unit}
    IF    $unit['id'] is None
        ${url}=    Wait For Url Pattern    [?&]unit=\\d+    timeout=20
        ${id}=    Evaluate    re.search(r'[?&]unit=(\\d+)', $url).group(1)    modules=re
    ELSE
        ${id}=    Set Variable    ${unit}[id]
        Wait For Url Pattern    [?&]unit=${id}\\b    timeout=20
    END
    Wait Until Keyword Succeeds    20s    250ms    Waiting Read Should Have Gone    ${id}
    RETURN    ${id}

Waiting Read Should Have Gone
    [Arguments]    ${id}
    ${reads}=    Get Captured Fetch Requests    /me/waiting?unitId=${id}
    Should Not Be Empty    ${reads}    No read of /me/waiting for unit ${id} yet.

Address Should Still Show Unit
    [Arguments]    ${id}
    Sleep    0.6s
    ${url}=    Get Location
    Should Match Regexp    ${url}    [?&]unit=${id}\\b

Page Should Fit Screen
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 0    The page scrolls sideways by ${over}px.

Option Words
    [Documentation]    The shown-name regex of a pick, without its ^ and $ (an option also shows the unit's other names).
    [Arguments]    ${unit}
    ${words}=    Evaluate    re.sub(r'\\$$', '', re.sub(r'^\\^', '', $unit['shown']))    modules=re
    RETURN    ${words}

Check Tapped Pick Then Enter Keeps Unit
    [Arguments]    ${width}    ${height}
    ${plan}=    Open Unit Box Page    protected/today    ${width}    ${height}
    ${hq}=    Set Variable    ${plan}[hq]
    Unit Box Value Should Match    ${plan}[top]
    Type In Unit Box    ${hq}[typed]
    ${words}=    Option Words    ${hq}
    ${first}=    Wait For Role Element    option    within=[role="listbox"][aria-label="Unit suggestions"]
    Wait Until Keyword Succeeds    10s    250ms    Element Text Should Match    ${first}    ${words}
    Clear Runtime Monitors
    Click Element    ${first}
    ${id}=    Unit Pick Should Reload    ${hq}
    Unit Box Value Should Match    ${hq}[shown]
    # Enter twice on the picked unit: it stays (it went back to the top of the tree before #1176).
    Press Keys    None    ENTER
    Press Keys    None    ENTER
    Address Should Still Show Unit    ${id}
    Unit Box Value Should Match    ${hq}[shown]
    Page Should Fit Screen

Check Enter Picks Typed Unit Or Says No Match
    [Arguments]    ${width}    ${height}
    ${plan}=    Open Unit Box Page    protected/today    ${width}    ${height}
    ${ldc}=    Set Variable    ${plan}[ldc]
    Unit Box Value Should Match    ${plan}[top]
    Clear Runtime Monitors
    Type In Unit Box    ${ldc}[typed]
    Press Keys    None    ENTER
    ${id}=    Unit Pick Should Reload    ${ldc}
    Unit Box Value Should Match    ${ldc}[shown]
    ${box}=    Unit Box
    ${shown}=    Field Value    ${box}
    # No match: the typed text stays, the list says so and names the unit still shown; Enter again changes nothing.
    Type In Unit Box    CLR9 HQ
    Press Keys    None    ENTER
    ${said}=    Evaluate    re.escape('No unit matches “CLR9 HQ”. Check the name or UIC. Still showing ' + $shown + '.')    modules=re
    Wait Until Keyword Succeeds    10s    250ms    Page Has Text Matching    ^${said}$
    Press Keys    None    ENTER
    Address Should Still Show Unit    ${id}
    Unit Box Value Should Match    ^CLR9 HQ$
    Page Should Fit Screen
    # Leaving the box without a pick puts the shown unit back.
    Press Keys    None    TAB
    Unit Box Value Should Match    ${ldc}[shown]

Check Areas And Supply Home Switch By Keyboard
    [Documentation]    Local and live: the Supply Home half skips when the login has no Supply app tile.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${plan}=    Open Unit Box Page    protected/today?view=areas    ${width}    ${height}
    ${gdc}=    Set Variable    ${plan}[gdc]
    ${spt}=    Set Variable    ${plan}[spt]
    Unit Box Value Should Match    ${plan}[top]
    Clear Runtime Monitors
    Type In Unit Box    ${gdc}[typed]
    IF    ${is_mock}
        Wait Until Keyword Succeeds    10s    250ms    Unit Options Count Should Be    1
    ELSE
        # The seeded GDC lists its platoons too; the company comes first.
        ${words}=    Option Words    ${gdc}
        ${first}=    Wait For Role Element    option    within=[role="listbox"][aria-label="Unit suggestions"]
        Wait Until Keyword Succeeds    10s    250ms    Element Text Should Match    ${first}    ${words}
    END
    Press Keys    None    ARROW_DOWN
    Press Keys    None    ENTER
    ${id}=    Unit Pick Should Reload    ${gdc}
    Unit Box Value Should Match    ${gdc}[shown]
    Press Keys    None    ENTER
    Address Should Still Show Unit    ${id}

    Goto E2E App    protected/apps
    ${tile}=    Set Variable    xpath://*[@data-slot="app-tile"][contains(normalize-space(.), "Supply")]//a
    ${has}=    Run Keyword And Return Status    Wait Until Page Contains Element    ${tile}    timeout=20s
    IF    not ${has} and not ${is_mock}
        Skip    This login has no Supply app tile on All apps, so Supply Home's unit box is not checked.
    END
    Click Element    ${tile}
    Css Text Should Be    [data-slot="app-home-title"]    Supply    timeout=30s
    Unit Box Value Should Match    \\S
    Clear Runtime Monitors
    Type In Unit Box    ${spt}[typed]
    Press Keys    None    ENTER
    Unit Pick Should Reload    ${spt}
    Unit Box Value Should Match    ${spt}[shown]
    Page Should Fit Screen

Unit Options Count Should Be
    [Arguments]    ${count}
    ${n}=    Unit Options Count
    Should Be Equal As Integers    ${n}    ${count}
