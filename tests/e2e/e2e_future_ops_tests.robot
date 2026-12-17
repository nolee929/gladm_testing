*** Settings ***
Documentation     WP-05 Future ops, part 1 (E2E Test Port Tracker, tag wp-05). Ported from gladm/ui/e2e:
...               - fops-am-1128, fops-approval-flow, fops-approvals-two-people, fops-brief-match, fops-coa-diff,
...                 fops-coa-explain, fops-declutter, fops-dtg-fields, fops-enemy, fops-exports-browser,
...                 fops-far-grid-tablet, fops-force-closure, fops-frago, fops-handoff-one, fops-handoff-red,
...                 fops-in-place, fops-kip-flows
...               WP-06 Future ops, part 2 (tag wp-06; its tests also drop wp-05 with -wp-05) is in this suite too:
...               - fops-map-pick, fops-name-handoff, fops-plain-run, fops-plan-window, fops-polish, fops-results-csv,
...                 fops-results-pdf, fops-ring-visibility, fops-small-1127, fops-walk-fixes, fops-wide-panel,
...                 fops-workspace, future-ops, future-ops-approve, future-ops-archive, future-ops-calculated-demand,
...                 future-ops-coas, future-ops-decide, future-ops-force, future-ops-framing, future-ops-transition
...               The future-ops*.spec.ts files test GLADM's native Future ops pages (the site switch off; the practice
...               STONE ANVIL plan 501 on the mock): live, they read the account's first plan and skip when the site runs
...               Kip's planner instead.
...               e2e/fopsPlanTools.ts and the steps the specs repeat are in resources/e2e_future_ops_steps.resource.
...               One test per Playwright test per size (the specs set their sizes on desktop Chromium: no touch).
...               Live mode is read-only: Future ops is opened on the TEST Task Force scenario and walked with no plan
...               saved or opened; what a test types or places stays in the page (the planner's own state). Nothing is
...               saved, run, recorded, approved, sent, handed over or exported on live: those parts are mock-only, and a
...               live test stops before them. Every live test blocks Future ops writes (GLADM's /fops API, FOPS's
...               bridges, the export audit record, LogC2, threat areas, the Watch log) as a backstop, and ends by
...               checking that the page tried none (Live Fops Writes Should Not Have Been Tried). Live runs with the
...               account's own roles and the site's own Future ops switch; a test skips when Future ops does not show
...               Kip's planner. Fixture values are checked in mock mode only.
...               Mock-only (tag mock_only): specs that save a plan, run a COA, record or approve, hand over, send to
...               LogC2, export (POST /exports/record), switch people through the mock (gladm.mock.futureOps.actor,
...               gladm.mock.roles) or need a mock-only seed (gladm.mock.futureOps walk mode, gladm.mock.logc2.taskorg).
...               Not ported: the journey pictures (*_SHOTS, AF_SHOTS, J71_SHOTS, HO_SHOTS, RED_SHOTS, EXPORT_SHOTS kept
...               files) and fops-declutter's DECLUTTER_TOUR walk (every step at 1440, 768 and 390, pictures only, and its
...               768 test exists only with DECLUTTER_TOUR=1).
...               WP-06 not ported (pictures only): fops-workspace's "Range & bearing and Measure as Kip draws them", "docked
...               Gunny at 1440, 768 and 390" and "key steps at 1440, 768 and 390" (FOPS_SHOTS / GUNNY_SHOTS), the
...               LQ_SHOTS and EQUIP_SHOTS extra sizes (their checks run at 1440 here), fops-ring-visibility's RING_BEFORE
...               run, and every *_SHOTS / J71_SHOTS picture.
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_future_ops_steps.resource
# Future ops plans 1st DSB's IRON TIDE operation (test scenario fops-1dsb-test).
Suite Setup       Load Local Test Scenarios For The Suite    fops-1dsb-test
Test Teardown     Run Keywords    Delete Created Records As Their Maker    AND    Close E2E Browser
Test Tags         e2e    e2e_future_ops    wp-05

*** Variables ***
${PANEL}                   [data-slot="fops-side-panel"]
${WHERE}                   [data-slot="fops-side-panel"] [data-slot="fops-where"]
${OUTPUTS}                 [data-slot="fops-side-panel"] [data-slot="fops-outputs"]
${HANDOFF}                 [data-slot="fops-side-panel"] [data-slot="fops-outputs"] [data-slot="fops-handoff"]
${ENEMY_EDITOR}            [data-slot="fops-side-panel"] [data-slot="fops-enemy-editor"]
${RED_ROWS}                [data-slot="fops-side-panel"] .redrow
${RED_CHIP}                [data-slot="fops-red-chip"]
${PLANNED_MOVES}           [data-slot="fops-side-panel"] [data-slot="fops-add-move"] [data-slot="fops-planned-moves"]
${RESULTS_EXPORT_ROW}      [data-slot="fops-side-panel"] [data-slot="fops-results-export"] [data-slot="fops-results-export-coa"]

# The mock's two people (src/modules/futureOps/testing/actor.ts MOCK_PLANNER, MOCK_APPROVER) and the G-2.
${PLANNER_NAME}            LCpl Diaz
${PLANNER_ROLES}           ["GENERALUSER","UNITSUPERVISOR"]
${APPROVER_NAME}           Capt Moreno
${APPROVER_ROLES}          ["GENERALUSER","MEFG4MANAGER"]
${G2_NAME}                 Lt Kade
${G2_ROLES}                ["GENERALUSER","INTELOFFICER"]
# The planner signed in on every load (fops-approvals-two-people open()).
${PLANNER_SEED}            localStorage.setItem('gladm.mock.roles', '["GENERALUSER","UNITSUPERVISOR"]');
...                        localStorage.setItem('gladm.mock.futureOps.actor', 'LCpl Diaz');
# The planner signed in on the first load only, so a switch to another person holds (approval flow, hand-off).
${PLANNER_ONCE_SEED}       if (!sessionStorage.getItem('__KEY__')) { localStorage.setItem('gladm.mock.roles',
...                        '["GENERALUSER","UNITSUPERVISOR"]'); localStorage.setItem('gladm.mock.futureOps.actor', 'LCpl Diaz');
...                        sessionStorage.setItem('__KEY__', '1'); }
${WALK_SEED}               localStorage.setItem('gladm.mock.futureOps', 'walk');
${GUNNY_SEEN_SEED}         localStorage.setItem('gladm.gunnyTour.seen.mock.user', '1');
# Two lines of CLR-92's OPORD 01-26 come in drafted from Annex A, for the planner to confirm (taskOrgMock).
${INPLACE_SEED}            localStorage.setItem('gladm.mock.logc2.taskorg', 'annex'); localStorage.setItem('gladm.gunnyTour.seen.mock.user', '1');
${PRACTICE_FRAGORD_FILE}   ${CURDIR}/../../resources/testdata/practice-clr-fragord.txt

# Open ground near the test scenario's port (Banda Aceh), between Bireuen and Lhokseumawe, and Camp Pendleton (far).
${RADAR_GRID}              5.55, 95.32
${INFANTRY_GRID}           5.2, 96.9
${FAR_GRID}                33.3, -117.4
${LINKED}                  COA 1's run \\d+ is linked to the plan in GLADM
${DTG}                     \\d{6}Z [A-Z]{3} \\d{2}
${DTG_ERROR}               ^Type a DTG: DDHHMMZ MON YY, for example \\d{6}Z [A-Z]{3} \\d{2}\\.$
${OLD_STAMP}               \\(coa-\\d+\\)|\\d{4}-\\d{2}-\\d{2}[ T]\\d{2}:\\d{2}|server-verified|planner figures
${RISK}                    Class V short at Langsa for 24 h; resupply by air
${ACCEPTED_BY}             Maj K. Ames
${COA_DIFF_NAME}           More fuel forward
${COA_EXPLAIN_NAME}        Battalion forward early
${COA_EXPLAIN_PURPOSE}     Move 1/1 to Langsa first so Phase II starts closer

${PEOPLE_REASON}           Switches between the mock's people (gladm.mock.futureOps.actor, gladm.mock.roles) and saves, runs, approves and hands over a plan (server-side writes).
${SAVE_RUN_REASON}         Saves a plan and runs a COA (server-side records).
${EXPORT_REASON}           Saves a plan, runs a COA and downloads its files; each download posts an export audit record (POST /exports/record).
${WALK_REASON}             Needs the mock's walk mode (gladm.mock.futureOps = walk): four plans saved by a robot account.
${FRAGO_REASON}            Saves a plan and sends its moves to a FRAGO draft in LogC2 (server-side writes).
${INPLACE_REASON}          Saves an order draft, confirms a task organization line, adds a phase and a threat area (LogC2 and route planner writes); needs the mock's Annex A lines (gladm.mock.logc2.taskorg).

*** Test Cases ***
# ==============================================================================
# fops-am-1128.spec.ts (Kip's morning re-walk 28 Nov: N7 Leaves at, N8 the Red force card, N11 the D-time)
# ==============================================================================
Leaves At Before The Enemy Arrives Is Refused And The Red Force Card Closes At 1440
    [Documentation]    Live: a radar placed on TEST Task Force (in the page; no plan open, nothing saved); the "after the
    ...                plan ends" time is 60 days after the radar arrives (the mock's 250000Z NOV 26 and D+9 in mock mode).
    [Tags]    spec:fops-am-1128
    Check Leaves At And Red Force Card    1440    900

Leaves At Before The Enemy Arrives Is Refused And The Red Force Is A Chip At 390
    [Tags]    spec:fops-am-1128
    Check Leaves At And Red Force Card    390    844

# ==============================================================================
# fops-approval-flow.spec.ts
# ==============================================================================
Planner And G-4 Manager Walk Approvals 1 To 6 And The Road Moves Reach Execute At 1440
    [Tags]    spec:fops-approval-flow    mock_only
    Require Mock Mode    ${PEOPLE_REASON}
    Check Six Approvals By Two People    1440    900

Planner And G-4 Manager Walk Approvals 1 To 6 And The Road Moves Reach Execute At 390
    [Tags]    spec:fops-approval-flow    mock_only
    Require Mock Mode    ${PEOPLE_REASON}
    Check Six Approvals By Two People    390    844

# ==============================================================================
# fops-approvals-two-people.spec.ts (walk 27 Nov, FN1)
# ==============================================================================
Planner Saves And A Second Person Approves And The Planner Sees Approved At 1440
    [Tags]    spec:fops-approvals-two-people    mock_only
    Require Mock Mode    ${PEOPLE_REASON}
    Check Second Person Approves    1440    900

Planner Saves And A Second Person Approves And The Planner Sees Approved At 390
    [Tags]    spec:fops-approvals-two-people    mock_only
    Require Mock Mode    ${PEOPLE_REASON}
    Check Second Person Approves    390    844

# ==============================================================================
# fops-brief-match.spec.ts (FN6, N1, N2)
# ==============================================================================
The Brief Reads As Results And A Plan With No Operation Is Offered None At 1440
    [Tags]    spec:fops-brief-match    mock_only
    Require Mock Mode    ${EXPORT_REASON}
    Check Brief Reads As Results    1440    900

The Brief Reads As Results And A Plan With No Operation Is Offered None At 390
    [Tags]    spec:fops-brief-match    mock_only
    Require Mock Mode    ${EXPORT_REASON}
    Check Brief Reads As Results    390    844

# ==============================================================================
# fops-coa-diff.spec.ts (C2, C15, FC1)
# ==============================================================================
COA Names What Each COA Changes One Threat Count And The Map Symbol In Words At 1440
    [Documentation]    Live: the symbol in words, the threat count, COA 2 added, named and changed in the page (no plan
    ...                open); it stops before the plan is saved and COA 2 is run (mock only).
    [Tags]    spec:fops-coa-diff
    Check COA Names Changes And Threat Count    1440    900

COA Names What Each COA Changes One Threat Count And The Map Symbol In Words At 390
    [Tags]    spec:fops-coa-diff
    Check COA Names Changes And Threat Count    390    844

# ==============================================================================
# fops-coa-explain.spec.ts
# ==============================================================================
What A COA Is And Add COA 2 Guides It And Compare Says To Run It At 1440
    [Documentation]    Live: what a COA is, Add COA 2's guide and a move added in COA 2 (in the page, no plan open); it
    ...                stops before the plan is saved and COA 2 is run for Compare (mock only).
    [Tags]    spec:fops-coa-explain
    Check COA Explained And Added    1440    900

What A COA Is And Add COA 2 Guides It And Compare Says To Run It At 390
    [Tags]    spec:fops-coa-explain
    Check COA Explained And Added    390    844

# ==============================================================================
# fops-declutter.spec.ts (the 768 test runs only with DECLUTTER_TOUR=1, a picture tour: not ported)
# ==============================================================================
After A Walkthrough One Card Per Plan One Line Per COA And The Save Line At 1440
    [Tags]    spec:fops-declutter    mock_only
    Require Mock Mode    ${WALK_REASON}
    Check Declutter After A Walkthrough    1440    900

After A Walkthrough One Card Per Plan One Line Per COA And The Save Line At 390
    [Tags]    spec:fops-declutter    mock_only
    Require Mock Mode    ${WALK_REASON}
    Check Declutter After A Walkthrough    390    844

# ==============================================================================
# fops-dtg-fields.spec.ts
# ==============================================================================
Add A Move And The Timeline Event Take A DTG And A Wrong Entry Is Refused At 1440
    [Documentation]    Live: the move and the decision point are added to TEST Task Force in the page (no plan open;
    ...                nothing saved to GLADM).
    [Tags]    spec:fops-dtg-fields
    Check DTG Fields    1440    900

Add A Move And The Timeline Event Take A DTG And A Wrong Entry Is Refused At 390
    [Tags]    spec:fops-dtg-fields
    Check DTG Fields    390    844

# ==============================================================================
# fops-enemy.spec.ts
# ==============================================================================
Add Enemy By Name Place By Grid Rings Undo And The War Game Counts Them At 1440
    [Documentation]    Live: a radar and an infantry battalion placed, removed and brought back in the page (no plan
    ...                open); it stops before the plan is saved and run for the war game (mock only).
    [Tags]    spec:fops-enemy
    Check Add Enemy    1440    900

Add Enemy By Name Place By Grid Rings Undo And The War Game Counts Them At 390
    [Tags]    spec:fops-enemy
    Check Add Enemy    390    844

# ==============================================================================
# fops-exports-browser.spec.ts
# ==============================================================================
The Results CSV PowerPoint And PDF Print The Figures Results Shows At 1440
    [Tags]    spec:fops-exports-browser    mock_only
    Require Mock Mode    ${EXPORT_REASON}
    Check Exported Files Print Results    1440    900

The Results CSV PowerPoint And PDF Print The Figures Results Shows At 390
    [Tags]    spec:fops-exports-browser    mock_only
    Require Mock Mode    ${EXPORT_REASON}
    Check Exported Files Print Results    390    844

# ==============================================================================
# fops-far-grid-tablet.spec.ts (P5: the step on the first screen; N10: a far grid)
# ==============================================================================
Future Ops Shows The Step On The First Screen At 768x1024
    [Tags]    spec:fops-far-grid-tablet
    Check Step On The First Screen    768    1024

Future Ops Shows The Step On The First Screen At 768x844
    [Tags]    spec:fops-far-grid-tablet
    Check Step On The First Screen    768    844

Future Ops Shows The Step On The First Screen At 1024x768
    [Tags]    spec:fops-far-grid-tablet
    Check Step On The First Screen    1024    768

Future Ops Shows The Step On The First Screen At 390x844
    [Tags]    spec:fops-far-grid-tablet
    Check Step On The First Screen    390    844

Future Ops Shows The Step On The First Screen At 1440x900
    [Tags]    spec:fops-far-grid-tablet
    Check Step On The First Screen    1440    900

Add Enemy Asks Before Placing A Grid 14000 Km Outside The Plan At 1440
    [Documentation]    Live: the radars are placed in the page only (no plan open).
    [Tags]    spec:fops-far-grid-tablet
    Check Far Grid Asks First    1440    900

Add Enemy Asks Before Placing A Grid 14000 Km Outside The Plan At 768
    [Tags]    spec:fops-far-grid-tablet
    Check Far Grid Asks First    768    1024

Add Enemy Asks Before Placing A Grid 14000 Km Outside The Plan At 390
    [Tags]    spec:fops-far-grid-tablet
    Check Far Grid Asks First    390    844

# ==============================================================================
# fops-force-closure.spec.ts (FOPS-128)
# ==============================================================================
Results Shows People And Equipment Force Closure Per Unit With The Critical Path At 1440
    [Documentation]    Live: TEST Task Force picked in the Scenario list (read only); the package's figures (6 of 6 units,
    ...                87 people, the routes) are checked in mock mode only.
    [Tags]    spec:fops-force-closure
    Check Force Closure

# ==============================================================================
# fops-frago.spec.ts
# ==============================================================================
The Plan's Moves Go To A FRAGO Draft And A Changed Move Goes To The Same Draft At 1440
    [Tags]    spec:fops-frago    mock_only
    Require Mock Mode    ${FRAGO_REASON}
    Check FRAGO Draft

# ==============================================================================
# fops-handoff-one.spec.ts (H1, H2, H7)
# ==============================================================================
Approved And Marked Ready One Press Hands Everything Over And The Risk Shows In Plan These Moves At 1440
    [Tags]    spec:fops-handoff-one    mock_only
    Require Mock Mode    ${PEOPLE_REASON}
    Check One Hand Over Press    1440    900

Approved And Marked Ready One Press Hands Everything Over And The Risk Shows In Plan These Moves At 390
    [Tags]    spec:fops-handoff-one    mock_only
    Require Mock Mode    ${PEOPLE_REASON}
    Check One Hand Over Press    390    844

# ==============================================================================
# fops-handoff-red.spec.ts (H3, H4)
# ==============================================================================
A Red Force Goes To The Map For The G-2 To Confirm And A Decision Point To The Watch Log At 1440
    [Tags]    spec:fops-handoff-red    mock_only
    Require Mock Mode    ${PEOPLE_REASON} The G-2 confirms the Red force on the Operations map (a write).
    Check Hand Over Sends Red And Decision Points    1440    900

A Red Force Goes To The Map For The G-2 To Confirm And A Decision Point To The Watch Log At 390
    [Tags]    spec:fops-handoff-red    mock_only
    Require Mock Mode    ${PEOPLE_REASON} The G-2 confirms the Red force on the Operations map (a write).
    Check Hand Over Sends Red And Decision Points    390    844

# ==============================================================================
# fops-in-place.spec.ts (the second test walked 768 and 390 in one test: one test per size here)
# ==============================================================================
Orders Task Org Maneuver And Red Without Leaving Future Ops At 1440
    [Tags]    spec:fops-in-place    mock_only
    Require Mock Mode    ${INPLACE_REASON}
    Check In-Place Without Leaving Future Ops

The In-Place Cards Open From Phase And Step And Fit The Screen At 768
    [Documentation]    Live: the account's own operation (no Annex A seed); the order sheet is opened and shut with
    ...                Escape (nothing is pasted or saved). Skips when the live Future ops shows no in-place card.
    [Tags]    spec:fops-in-place
    Check In-Place Cards Fit    768    1024

The In-Place Cards Open From Phase And Step And Fit The Screen At 390
    [Tags]    spec:fops-in-place
    Check In-Place Cards Fit    390    844

# ==============================================================================
# fops-kip-flows.spec.ts (Kip's 21 Nov update)
# ==============================================================================
Kip's 21 Nov Flows Work Inside GLADM's Future Ops At 1440
    [Documentation]    Live: TEST Task Force picked in the Scenario list; a move added, changed and removed, a shortfall
    ...                filled and a safety stock set in the page (no plan open); Decide is filled in but not recorded,
    ...                Transition (needs the recorded decision) is left out, and the EDL card is only read. Recording the
    ...                decision, saving the plan and loading the practice EDL are mock only.
    [Tags]    spec:fops-kip-flows
    Check Kip Flows    1440    900

Kip's 21 Nov Flows Work Inside GLADM's Future Ops At 390
    [Tags]    spec:fops-kip-flows
    Check Kip Flows    390    844

*** Keywords ***
# ==============================================================================
# fops-am-1128
# ==============================================================================
Check Leaves At And Red Force Card
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Future Ops    ${width}    ${height}
    ${phone}=    Fops Is Phone Size
    # ---- a radar on Red ----
    Open Fops Step    red
    Fops Switch Section    G-2
    ${form}=    Fops Add Enemy Form
    Fops Pick Enemy Type    ${form}    radar    /Radar, early warning/
    Fill Role Element    textbox    Enemy grid    ${RADAR_GRID}    within=${form}
    Click Role Element    button    Place    exact=${True}    within=${form}
    Fops Should Be Shown    ${ENEMY_EDITOR}
    # ---- N7: Leaves at before it arrives: refused in words, kept in the box, nothing saved ----
    ${arrives}=    Fops Text    ${ENEMY_EDITOR} .redstate .mono
    Should Match Regexp    ${arrives}    ^${DTG}$
    ${before}=    Fops DTG Plus Hours    ${arrives}    -48
    ${before_lower}=    Convert To Lower Case    ${before}
    ${leaves}=    Leaves At Box
    Fill Field    ${leaves}    ${before_lower}
    Press Keys    ${leaves}    RETURN
    Scope Should Show Text    ${ENEMY_EDITOR}    Leaves before it arrives (${arrives}). Pick a later time or empty the box.
    ${leaves}=    Leaves At Box
    Fops Value Should Be    ${leaves}    ${before_lower}
    # Escape puts the box back to empty: nothing was saved. Sent to the focused box: Press Keys with the box clicks
    # it first, and the planner then keeps the typed text.
    ${leaves}=    Leaves At Box
    Execute Javascript    arguments[0].focus();    ARGUMENTS    ${leaves}
    Press Keys    ${NONE}    ESCAPE
    ${leaves}=    Leaves At Box
    Fops Value Should Be    ${leaves}    ${EMPTY}
    Scope Text Should Match    ${ENEMY_EDITOR}    ^Empty: it stays\\.
    # after the plan ends: taken, with what that means; the D-time under it (N11: calendar days)
    IF    ${is_mock}
        ${after}=    Set Variable    250000Z NOV 26
    ELSE
        ${after}=    Fops DTG Plus Hours    ${arrives}    1440
    END
    Fill Field    ${leaves}    ${after}
    Press Keys    ${leaves}    RETURN
    ${leaves}=    Leaves At Box
    Fops Value Should Be    ${leaves}    ${after}
    Scope Text Should Match    ${ENEMY_EDITOR}    ^After the plan ends \\(${DTG}\\), so it stays for the whole plan\\.$
    IF    ${is_mock}
        Scope Text Should Match    ${ENEMY_EDITOR}    ^250000Z NOV 26 \\(D\\+9\\)\\.
    ELSE
        Scope Text Should Match    ${ENEMY_EDITOR}    ^${after} \\(D\\+\\d+\\)\\.
    END
    # a good one inside the plan: no warning
    ${good}=    Fops DTG Plus Hours    ${arrives}    24
    Fill Field    ${leaves}    ${good}
    Press Keys    ${leaves}    RETURN
    ${leaves}=    Leaves At Box
    Fops Value Should Be    ${leaves}    ${good}
    Fops Count Should Be    [data-slot="fops-enemy-leaves-warn"]    0    within=${ENEMY_EDITOR}
    Scope Text Should Match    ${ENEMY_EDITOR}    ^${good} \\(D(\\+\\d+|-\\d+|-Day[^)]*)\\)\\.
    Fops No Sideways Scroll    1
    # ---- N8: a step change closes the Red force card ----
    Open Fops Step    maneuver
    Role Should Be Gone    dialog    Red force
    Fops Count Should Be    ${RED_CHIP}    0
    Fops Should Be Shown    ${PANEL} [data-slot="fops-add-move"]
    # picked again on the timeline: the card at 1440; on a phone a one-line chip that opens the card
    Fops Pick Red On Timeline
    IF    ${phone}
        Fops Should Be Shown    ${RED_CHIP}
        Role Should Be Gone    dialog    Red force
        ${box}=    Element Box    ${RED_CHIP}
        Should Be True    ${box}[height] < 56    The Red force chip is not one line (${box}[height]px).
        Click Role Element    button    /Show/    within=${RED_CHIP}
        ${card}=    Wait For Role Element    dialog    Red force
        Click Role Element    button    Hide    within=${card}
        Role Should Be Gone    dialog    Red force
        Fops Should Be Shown    ${RED_CHIP}
    ELSE
        Verify Role Element Visible    dialog    Red force
    END
    # a tap on open map closes it
    ${map}=    Element Box    ${FOPS_MAP}
    ${x}=    Evaluate    ${map}[x] + ${map}[width] * 0.25
    ${y}=    Evaluate    ${map}[y] + ${map}[height] * 0.72
    Mouse Click At Point    ${x}    ${y}
    Role Should Be Gone    dialog    Red force
    Fops Count Should Be    ${RED_CHIP}    0
    # picked again, then a step change (Run): closed, and Run's button is reachable (not pressed)
    Fops Pick Red On Timeline
    IF    ${phone}
        Fops Should Be Shown    ${RED_CHIP}
    ELSE
        Verify Role Element Visible    dialog    Red force
    END
    Open Fops Step    run
    Role Should Be Gone    dialog    Red force
    Fops Count Should Be    ${RED_CHIP}    0
    ${run}=    Wait For Role Element    button    /Plan the deliveries|Run/    within=${PANEL}
    Scroll Element Into View    ${run}
    Element Should Be Visible    ${run}
    Fops No Sideways Scroll    1
    Live Fops Writes Should Not Have Been Tried

Leaves At Box
    ${editor}=    Fops Element    ${ENEMY_EDITOR}
    ${box}=    Wait For Role Element    textbox    Leaves at (Zulu, optional)    within=${editor}
    RETURN    ${box}

# ==============================================================================
# fops-approval-flow and fops-approvals-two-people (mock only)
# ==============================================================================
Planner Seed Once
    [Documentation]    The planner signed in through the mock on the first load only (the spec's sessionStorage guard).
    [Arguments]    ${key}
    ${seed}=    Replace String    ${PLANNER_ONCE_SEED}    __KEY__    ${key}
    RETURN    ${seed}

Where Should Be
    [Documentation]    "Where you are" names approval ${n} of 6, what it is, and who does the next action.
    [Arguments]    ${n}    ${title}    ${who}
    Fops Attribute Should Be    ${WHERE}    data-gate-n    ${n}
    Fops Text Should Contain    ${WHERE} [data-slot="fops-where-title"]    ${title}
    Fops Text Should Contain    ${WHERE} [data-slot="fops-where-next"]    ${who}

Gate Card
    [Arguments]    ${gate}
    RETURN    ${PANEL} [data-slot="fops-gate"][data-gate="${gate}"]

Phase Complete
    [Documentation]    planComplete: the planner says the phase whose card is on ${step} is complete; it then waits for the
    ...                approver.
    [Arguments]    ${step}    ${gate}    ${words}
    Open Fops Step    ${step}
    ${card}=    Gate Card    ${gate}
    Click Role Element    button    Say ${words} is complete    within=${card}
    Fops Attribute Should Be    ${card} [data-slot="fops-gate-state"]    data-state    READY
    Fops Text Should Contain    ${card} [data-slot="fops-gate-line"]
    ...    Waiting for approval by a G-4 manager or the unit supervisor.

Approve Gate
    [Documentation]    approve: the approver opens ${step} and approves its gate with the button named ${title}.
    [Arguments]    ${step}    ${gate}    ${title}    ${done}
    Fops Sign In As    ${APPROVER_NAME}    ${APPROVER_ROLES}
    Open Fops Step    ${step}
    ${card}=    Gate Card    ${gate}
    Fops Text Should Contain    ${card} [data-slot="fops-gate-line"]    It waits for your approval.
    Click Role Element    button    ${title}    exact=${True}    within=${card}
    Scope Should Show Text    body    ${done}
    Fops Attribute Should Be    ${card} [data-slot="fops-gate-state"]    data-state    APPROVED
    Fops Sign In As    ${PLANNER_NAME}    ${PLANNER_ROLES}

Record The Decision
    [Arguments]    ${rationale}
    Fill Role Element    textbox    Rationale    ${rationale}    within=${PANEL}
    Click Role Element    button    Record the decision    within=${PANEL}
    Fops Text Should Contain    ${PANEL} [data-slot="fops-decide-done"]    Recorded in GLADM

Approve The Decision
    [Documentation]    Approval 4 by the second person on Decide (open_step: moves to Decide first).
    [Arguments]    ${open_step}=${True}
    Fops Sign In As    ${APPROVER_NAME}    ${APPROVER_ROLES}
    IF    ${open_step}    Open Fops Step    decide
    ${decision}=    Set Variable    ${PANEL} [data-slot="fops-decision"]
    Click Role Element    button    Approve COA 1 as the decision    within=${decision}
    Fops Text Should Contain    ${decision} [data-slot="fops-decision-done"]    COA 1, approved by Capt Moreno
    Fops Sign In As    ${PLANNER_NAME}    ${PLANNER_ROLES}

Plan Saves So Far
    [Documentation]    How many PUT /fops/plans/{id} have come back OK (the plan saves itself a moment after a change).
    ${puts}=    Fops Captured Writes    PUT    /fops/plans/\\d+$
    ${ok}=    Evaluate    (lambda a: len([f for f in a if f.get('status') and 200 <= int(f['status']) < 300]))($puts)
    RETURN    ${ok}

Wait For Plan Save
    [Arguments]    ${before}
    Wait Until Keyword Succeeds    30s    250ms    Plan Saved After    ${before}

Plan Saved After
    [Arguments]    ${before}
    ${now}=    Plan Saves So Far
    Should Be True    ${now} > ${before}    The plan has not saved itself yet.

Mark Ready For Transition
    [Documentation]    Mark ready (Kip's checklist) and wait for the plan's own save, so it is the planner's.
    ${before}=    Plan Saves So Far
    Click Role Element    button    /mark ready for transition$/i    within=${PANEL}
    Scope Text Should Match    ${PANEL}    ^Marked ready by\\s
    Wait For Plan Save    ${before}

Check Six Approvals By Two People
    [Arguments]    ${width}    ${height}
    ${seed}=    Planner Seed Once    e2e.af.actor
    Open Future Ops    ${width}    ${height}    roles=${NONE}    seed_js=${seed}    step=gunny    runtime_monitors=${True}
    # the planner starts and saves the plan
    Fops Start New Plan    E2E approval flow
    Close Fops Plan Tools
    # 1 · Problem framing
    Open Fops Step    supplies
    Where Should Be    1    Approve the mission and guidance    planners
    Phase Complete    supplies    PROBLEM_FRAMING    Problem framing
    Where Should Be    1    Approve the mission and guidance    a G-4 manager or the unit supervisor
    Fops No Sideways Scroll    0
    Approve Gate    supplies    PROBLEM_FRAMING    Approve the mission and guidance    Problem framing is approved
    # 2 · COA development: the planner solves COA 1 first, then says it is complete
    Open Fops Step    run
    Where Should Be    2    Designate the COAs for war gaming    planners
    Fops Run COA
    Scope Text Should Match    body    ${LINKED}    timeout=90s
    Phase Complete    coa    COA_DEVELOPMENT    COA development
    Approve Gate    coa    COA_DEVELOPMENT    Designate the COAs for war gaming    COA development is approved
    # the first approval is still current
    Open Fops Step    coa
    Fops Attribute Should Be    ${WHERE}    data-approved    2
    # 3 · War game
    Phase Complete    wargame    WAR_GAME    COA war game
    Approve Gate    wargame    WAR_GAME    Review the war game    COA war game is approved
    # 4 · The commander's decision
    Open Fops Step    decide
    Where Should Be    4    Select the COA    planners
    Record The Decision    Closes on time with no lift gaps
    Where Should Be    4    Select the COA    a G-4 manager or the unit supervisor
    Approve The Decision
    Open Fops Step    decide
    Fops Attribute Should Be    ${WHERE}    data-approved    4
    # 5 · Orders development
    Phase Complete    products    ORDERS    Orders development
    Approve Gate    products    ORDERS    Approve the draft planning package    Orders development is approved
    # 6 · Transition: mark it ready, hand the road moves to execution, then the hand-off is accepted
    Open Fops Step    transition
    Where Should Be    6    Accept the hand-off to execution    planners
    ${t6}=    Gate Card    TRANSITION
    Fops Text Should Contain    ${t6} [data-slot="fops-gate-hold"]    Hand over to current ops
    Role Should Be Gone    button    Say Transition is complete    within=${t6}
    ${risk}=    Run Keyword And Return Status    Verify Role Element Visible    textbox    Risk statement    within=${PANEL}
    ...    timeout=3
    IF    ${risk}
        Fill Role Element    textbox    Risk statement    Class V short for 24 h; resupply by air    within=${PANEL}
    END
    Mark Ready For Transition
    Fops Text Should Match    ${OUTPUTS} [data-slot="fops-outputs-decision"]
    ...    ^Decided COA: COA 1 \\(approved by Capt Moreno \\(MEF G-4\\),\\s
    Fops Should Be Enabled    ${HANDOFF}
    Fops Click    ${HANDOFF}
    ${dialog}=    Wait For Role Element    dialog    Hand over to current ops
    Click Role Element    button    Hand over    exact=${True}    within=${dialog}
    Scope Should Show Text    body    Handed over to current ops.
    ${sent}=    Set Variable    ${PANEL} [data-slot="fops-sent-summary"]
    Fops Text Should Contain    ${sent}    Plan these moves
    Verify Role Element Visible    link    /Plan these moves plan/    within=${sent}
    Phase Complete    transition    TRANSITION    Transition
    Approve Gate    transition    TRANSITION    Accept the hand-off to execution    Transition is approved
    # all six approved: Where you are says so, and points to Execute
    Open Fops Step    transition
    Fops Attribute Should Be    ${WHERE}    data-approved    6
    Fops Text Should Contain    ${WHERE}    All six approvals are done
    Fops No Sideways Scroll    0
    # Execute: the road moves' missions
    Open Fops Step    execute
    Fops Text Should Contain    ${PANEL} [data-slot="fops-outputs-execution"]    Missions: 2 planned
    Fops Text Should Contain    ${PANEL} [data-slot="fops-sent-summary"]    Plan these moves
    Fops No Sideways Scroll    0

Open Problem Framing Gate
    [Documentation]    openSupplies: Problem framing's last step, Supplies, where its approval card is.
    Open Fops Step    supplies
    ${card}=    Gate Card    PROBLEM_FRAMING
    ${el}=    Fops Element    ${card}
    Scroll Element Into View    ${el}
    RETURN    ${card}

Check Second Person Approves
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    roles=${NONE}    seed_js=${PLANNER_SEED}    step=gunny
    # the planner saves the plan and says Problem framing is complete
    ${bar}=    Fops Plan Bar
    Click Role Element    button    Save    within=${bar}
    ${dialog}=    Wait For Role Element    dialog    Save the plan
    Fill Role Element    textbox    Name    E2E two-person plan    within=${dialog}
    Click Role Element    button    Save    within=${dialog}
    Scope Should Show Text    body    Saved as E2E two-person plan
    Close Fops Plan Tools
    ${card}=    Open Problem Framing Gate
    Click Role Element    button    Say Problem framing is complete    within=${card}
    ${line}=    Set Variable    ${card} [data-slot="fops-gate-line"]
    Fops Text Should Be    ${line}
    ...    The planners marked it complete. Waiting for approval by a G-4 manager or the unit supervisor.
    Fops Text Should Contain    ${card} [data-slot="fops-gate-why-not"]    someone else must approve it
    Role Should Be Gone    button    Approve the mission and guidance    within=${card}
    ${status}=    Set Variable    ${FOPS_PLAN_BAR} [data-slot="fops-plan-approval"]
    Fops Text Should Contain    ${status}
    ...    Problem framing: waiting for approval by a G-4 manager or the unit supervisor
    Fops Attribute Should Be    ${status}    data-mine    false
    Fops No Sideways Scroll    0
    # the approver signs in (a second mock person) and opens Future ops from the apps
    Fops Sign In As    ${APPROVER_NAME}    ${APPROVER_ROLES}    focus=${False}
    Go In App    protected/apps
    ${tile}=    Set Variable    [data-slot="app-tile"][data-app="fops"]
    Fops Text Should Match    ${tile} [data-slot="app-waiting"]    waiting on you
    Fops Click    ${tile}
    Wait For Fops Step    gunny
    ${bar}=    Fops Plan Bar
    Fops Accessible Name Should Match    ${bar} [data-slot="fops-plans"]    ^E2E two-person plan, \\d+ waiting for your approval$
    Fops Text Should Contain    ${status}    Waiting for your approval: Problem framing
    Fops Attribute Should Be    ${status}    data-mine    true
    Close Fops Plan Tools
    ${card}=    Open Problem Framing Gate
    Fops Text Should Be    ${line}    The planners marked it complete. It waits for your approval.
    Fops Count Should Be    ${card} [data-slot="fops-gate-why-not"]    0
    Verify Role Element Visible    button    Send back to the planners…    within=${card}
    Fops No Sideways Scroll    0
    Click Role Element    button    Approve the mission and guidance    within=${card}
    Scope Should Show Text    body    Problem framing is approved
    Fops Text Should Match    ${line}    ^Approved by Capt Moreno \\(MEF G-4\\),\\s
    Role Should Be Gone    button    Approve the mission and guidance    within=${card}
    # the planner comes back to the window: Approved, by whom, with nothing reloaded
    Fops Sign In As    ${PLANNER_NAME}    ${PLANNER_ROLES}    focus=${False}
    Execute Javascript    window.dispatchEvent(new Event('focus'));
    Fops Attribute Should Be    ${card} [data-slot="fops-gate-state"]    data-state    APPROVED
    Fops Text Should Match    ${line}    ^Approved by Capt Moreno \\(MEF G-4\\),\\s
    Fops Text Should Contain    ${status}    Problem framing approved by Capt Moreno (MEF G-4)
    Role Should Be Gone    button    /Approve/    within=${card}
    Fops No Sideways Scroll    0

# ==============================================================================
# fops-brief-match (mock only)
# ==============================================================================
Check Brief Reads As Results
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    runtime_monitors=${True}
    ${name}=    Set Variable    TEST Task Force brief ${width}
    # New plan with the default "None" operation (TEST Task Force has none of its own)
    Fops Start New Plan    ${name}
    Scope Should Not Show Visible Text    body    Saved as ${name}
    Close Fops Plan Tools
    # Run COA 1: a link made now says so (N2)
    Open Fops Step    run
    Fops Run COA    1
    Scope Text Should Match    ${PANEL}    ^Solved COA 1 in\\s    timeout=90s
    Scope Text Should Match    body    ${LINKED}    timeout=30s
    # N1: the FRAGORD card offers no operation for a "None" plan
    Open Fops Step    products
    ${none}=    Set Variable    ${PANEL} [data-slot="fops-frago"] [data-slot="fops-inplace-no-operation"]
    Fops Text Should Contain    ${none}    LogC2 operation: None
    Fops Text Should Contain    ${none}    its scenario has none of its own
    ${pick}=    Labelled Control    ${none}    Link the plan to an operation
    Fops Value Should Be    ${pick}    ${EMPTY}
    Role Should Be Gone    button    Link the plan to it    within=${PANEL}
    Fops Count Should Be    ${PANEL} [data-slot="fops-inplace-operation"]    0
    # FN6: the figures on Results
    Open Fops Step    results
    Fops Should Be Shown    ${PANEL} [data-testid="fops-verdict"]    timeout=30s
    ${figures}=    Fops Results Figures    arrows=${True}    headline_lines=${True}
    ${lines}=    Set Variable    ${figures}[lines]
    ${classes}=    Set Variable    ${figures}[classes]
    ${n}=    Get Length    ${lines}
    Should Be True    ${n} > 6
    Should Match Regexp    ${figures}[joined]    \\d+ of \\d+ supplied|Nothing due by then
    ${button}=    Wait For Role Element    button    COA 1 brief (PDF)    within=${RESULTS_EXPORT_ROW}    timeout=30
    ${download}=    Fops Download    ${button}
    Should Match Regexp    ${download}[file][name]
    ...    ^future-ops-test-task-force-brief-${width}-coa-1-run-\\d+-\\d{8}\\.pdf$
    ${head}=    Evaluate    base64.b64decode($download['file']['base64'])[:5].decode('latin-1')    modules=base64
    Should Be Equal    ${head}    %PDF-
    ${brief}=    Results Brief Text    ${download}[file][base64]
    FOR    ${line}    IN    @{lines}
        Should Contain    ${brief}    ${line}    the brief prints "${line}" as Results does
    END
    FOR    ${share}    IN    @{classes}
        Should Contain    ${brief}    ${share}
    END
    Should Contain    ${brief}    Plan: ${name} (plan${SPACE}
    Should Not Contain    ${brief}    Mock plan
    Should Contain    ${brief}    COA: COA 1
    Should Not Contain    ${brief}    (coa-1)
    Should Not Match Regexp    ${brief}    ${SPACE}items of [\\d,.]+ items${SPACE}
    Scope Should Show Text    body    Downloaded COA 1's brief.
    # N2: open another plan, then this one again: no toast, and Results says when the run was solved
    ${bar}=    Fops Plan Bar
    Fops Click    ${bar} [data-slot="fops-plans"]
    ${list}=    Wait For Role Element    dialog    Your plans
    Click Role Element    button    Open STONE ANVIL sustainment plan    within=${list}
    ${bar}=    Fops Plan Bar
    Fops Text Should Match    ${bar} [data-slot="fops-plans"]    ^STONE ANVIL sustainment plan
    Fops Click    ${bar} [data-slot="fops-plans"]
    ${list}=    Wait For Role Element    dialog    Your plans
    Click Role Element    button    Open ${name}    within=${list}
    ${bar}=    Fops Plan Bar
    Fops Text Should Match    ${bar} [data-slot="fops-plans"]    ^${name}
    Close Fops Plan Tools
    Open Fops Step    results
    ${provenance}=    Set Variable    ${PANEL} [data-testid="run-provenance"]
    Fops Text Should Match    ${provenance}    From run \\d+, solved ${DTG}    timeout=30s
    Fops Text Should Not Contain    ${provenance}    this session's
    Sleep    2s    past the time the run would be linked again
    Scope Should Not Show Text    body    ${LINKED}    regex=${True}
    Fops No Sideways Scroll    1

# ==============================================================================
# fops-coa-diff
# ==============================================================================
Check COA Names Changes And Threat Count
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Future Ops    ${width}    ${height}    step=gunny
    # C2: the symbol in words, the code under Details
    Open Fops Step    org
    ${words}=    Set Variable    ${PANEL} [data-slot="fops-symbol-words"]
    Fops Text Should Match    ${words}    ^Map symbol: [a-z]
    Fops Text Should Not Contain    ${words}    SIDC
    ${text}=    Fops Text    ${words}
    Should Not Match Regexp    ${text}    \\d{20}
    Scope Should Not Show Text    ${PANEL}    Edit symbol
    ${change}=    Change Its Map Symbol
    Scope Should Not Show Visible Text    ${change}    MIL-STD-2525D code
    ${summary}=    Execute Javascript
    ...    return [...arguments[0].children].find(function (c) { return c.tagName === 'SUMMARY'; });    ARGUMENTS    ${change}
    # Mid-panel: the panel's sticky footer (phone) and the map's buttons (desktop) cover its lower edge.
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${summary}
    Click Element    ${summary}
    Verify Role Element Visible    combobox    Echelon    within=${change}
    Scope Should Not Show Visible Text    ${change}    MIL-STD-2525D code
    ${details}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('details > summary')].find(function (s) { return s.textContent.includes('Details'); });
    ...    ARGUMENTS    ${change}
    Click Element    ${details}
    Scope Text Should Match    ${change}    MIL-STD-2525D code \\d{20}
    Fops No Sideways Scroll    0
    # FC1: COA 1's card counts the trips through a threat area as the war game does
    Open Fops Step    wargame
    ${trips}=    Set Variable    ${PANEL} [data-testid="wargame-trips"]
    Fops Text Should Contain    ${trips}    COA 1's trips
    ${figures}=    Trips Card Figures
    ${total}=    Convert To Integer    ${figures}[0]
    ${exposed}=    Convert To Integer    ${figures}[1]
    Should Be True    ${total} > 0    The packaged solve has no trips.
    Open Fops Step    coa
    Fops Text Should Contain    coa:1 [data-slot="fops-coa-run"]    ${exposed} of ${total} trips through a threat area
    Fops Text Should Not Contain    ${PANEL}    exposed leg
    # C15: Add COA 2 (a copy of COA 1), name it, change it
    ${card2}=    Fops Element    coa:2
    Click Role Element    button    Add COA 2    within=${card2}
    ${name}=    Wait For Role Element    textbox    Name of COA 2 (optional)    within=${PANEL}
    Fops Value Should Be    ${name}    ${EMPTY}
    Fill Field    ${name}    ${COA_DIFF_NAME}
    Press Keys    ${name}    RETURN
    Fops Text Should Be    coa:2 [data-slot="fops-coa-title"]    COA 2 · ${COA_DIFF_NAME}
    Fops Text Should Be    coa:2 [data-slot="fops-coa-diff"]
    ...    What this COA changes from COA 1Nothing yet: same as COA 1. Change a move, time or support to make it different.
    Open Fops Step    supplies
    ${box}=    Wait For Role Element    spinbutton    Class III safety stock, percent    within=${PANEL}
    Fill Field    ${box}    140
    Press Keys    ${box}    RETURN
    ${box}=    Wait For Role Element    spinbutton    Class III safety stock, percent    within=${PANEL}
    Fops Value Should Be    ${box}    140
    Open Fops Step    coa
    IF    ${is_mock}
        Fops Text Should Be    coa:2 [data-slot="fops-coa-diff"]
        ...    What this COA changes from COA 1Class III safety stock: 100 % → 140 %
    ELSE
        Fops Text Should Match    coa:2 [data-slot="fops-coa-diff"]
        ...    ^What this COA changes from COA 1Class III safety stock: \\d+ % → 140 %$
    END
    Fops Text Should Be    coa:2 [data-slot="fops-coa-run"]    Not run with these changes yet: open it, then Run.
    Fops Text Should Be    coa:2 [data-slot="fops-coa-effect"]    Run COA 2 with its changes to see their effect.
    Fops No Sideways Scroll    0
    IF    not ${is_mock}
        # live stops here: saving the plan and running COA 2 are writes
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    # run COA 2: its own run, and its effect against COA 1
    Fops Save Plan As    E2E COA diff ${width}
    Open Fops Step    run
    Fops Run COA    2
    Scope Text Should Match    ${PANEL}    ^Solved COA 2 in    timeout=120s
    Open Fops Step    coa
    Fops Text Should Match    coa:2 [data-slot="fops-coa-run"]    ^Solved ${DTG}: [\\d.]+ % delivered by end
    Fops Text Should Not Contain    coa:2 [data-slot="fops-coa-run"]    changed since
    Fops Text Should Match    coa:2 [data-slot="fops-coa-effect"]
    ...    ^(No effect on the figures: the same as COA 1\\.|Against COA 1: .+\\.)$
    ${run2}=    Fops Text    coa:2 [data-slot="fops-coa-run"]
    ${counts}=    Get Regexp Matches    ${run2}    (\\d+) of (\\d+) trips through a threat area    1    2
    Should Not Be Empty    ${counts}    COA 2 does not count its trips.
    ${exp2}=    Set Variable    ${counts}[0][0]
    ${trips2}=    Set Variable    ${counts}[0][1]
    # FC1: the war game says the same count for COA 2
    Open Fops Step    wargame
    Fops Text Should Contain    ${trips}    COA 2's trips
    Wait Until Keyword Succeeds    15s    250ms    Trips Card Figures Should Be    ${trips2}    ${exp2}
    # C15: Decide shows what is different and its effect, and the same threat count
    Open Fops Step    decide
    Scope Should Show Text    ${PANEL}    COA 2 · ${COA_DIFF_NAME}
    ${different}=    Exact Text Count    ${PANEL}    What is different
    Should Be True    ${different} > 0    Decide has no "What is different" row.
    Fops Nth Text Should Be    ${PANEL} [data-slot="fops-decide-diff"]    0    The scenario as it came
    Fops Nth Text Should Be    ${PANEL} [data-slot="fops-decide-diff"]    1    Class III safety stock: 100 % → 140 %
    Fops Nth Text Should Match    ${PANEL} [data-slot="fops-decide-effect"]    1
    ...    ^(No effect on the figures: the same as COA 1\\.|Against COA 1: .+\\.)$
    ${same}=    Exact Text Count    ${PANEL}    ${exp2} of ${trips2}
    Should Be True    ${same} > 0    Decide does not say ${exp2} of ${trips2}.
    Fops Text Should Not Contain    ${PANEL}    Exposed legs
    Fops No Sideways Scroll    0

Change Its Map Symbol
    [Documentation]    The one details whose own summary is "Change its map symbol".
    ${found}=    Execute Javascript
    ...    return [...document.querySelectorAll('${PANEL} details')].filter(function (d) { return [...d.children].some(function (c) { return c.tagName === 'SUMMARY' && c.textContent.trim() === 'Change its map symbol'; }); });
    Length Should Be    ${found}    1
    RETURN    ${found}[0]

Trips Card Figures
    [Documentation]    The war game's trips card: its first two big figures (all trips, through a threat area).
    ${figures}=    Execute Javascript
    ...    return [...document.querySelectorAll('${PANEL} [data-testid="wargame-trips"] .big')].map(function (e) { return e.textContent.trim(); });
    ${n}=    Get Length    ${figures}
    Should Be True    ${n} >= 2    The trips card has no figures.
    RETURN    ${figures}

Trips Card Figures Should Be
    [Arguments]    ${total}    ${exposed}
    ${figures}=    Trips Card Figures
    Should Be Equal    ${figures}[0]    ${total}
    Should Be Equal    ${figures}[1]    ${exposed}

# ==============================================================================
# fops-coa-explain
# ==============================================================================
Check COA Explained And Added
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Future Ops    ${width}    ${height}
    # COAs: what a COA is, in one line; more under a fold
    Open Fops Step    coa
    Fops Text Should Match    ${PANEL} [data-slot="fops-coa-what"]
    ...    ^What's a COA\\? A COA \\(course of action\\) is another way of doing the same mission
    ${more}=    Set Variable    ${PANEL} [data-slot="fops-coa-more"]
    Scope Should Not Show Visible Text    ${more}    ^COA 1 is the base plan    regex=${True}
    Fops Click    ${more} summary
    Scope Text Should Match    ${more}    ^COA 2 and COA 3 start as copies of COA 1
    Fops No Sideways Scroll    0
    # Add COA 2: a copy of COA 1, the guide with its name and purpose
    Fops Text Should Be    coa:2 [data-slot="fops-coa-add-note"]
    ...    Not added yet. COA 2 starts as a copy of COA 1; you change what's different.
    ${card2}=    Fops Element    coa:2
    Click Role Element    button    Add COA 2    within=${card2}
    Fops Texts Should Be    coa:2 [data-slot="fops-coa-guide"] li
    ...    COA 2 starts as a copy of COA 1.
    ...    Change what's different: moves, timing, support, force.
    ...    Run it (Plan the deliveries).
    ...    Compare on Compare and decide, and decide.
    Fops Text Should Be    coa:2 [data-slot="fops-coa-diff"]
    ...    What this COA changes from COA 1Nothing yet: same as COA 1. Change a move, time or support to make it different.
    ${guide}=    Fops Element    coa:2 [data-slot="fops-coa-guide"]
    ${name}=    Wait For Role Element    textbox    Name of COA 2 (optional)    within=${guide}
    Fill Field    ${name}    ${COA_EXPLAIN_NAME}
    Press Keys    ${name}    RETURN
    ${guide}=    Fops Element    coa:2 [data-slot="fops-coa-guide"]
    ${purpose}=    Wait For Role Element    textbox    What's different about this COA?    within=${guide}
    Fill Field    ${purpose}    ${COA_EXPLAIN_PURPOSE}
    Press Keys    ${purpose}    RETURN
    Fops Text Should Be    coa:2 [data-slot="fops-coa-title"]    COA 2 · ${COA_EXPLAIN_NAME}
    Fops No Sideways Scroll    0
    # change a move in COA 2: the top of the step says what COA 2 changes from COA 1, live
    Open Fops Step    maneuver
    ${strip}=    Set Variable    ${PANEL} [data-slot="fops-coa-strip"]
    Fops Text Should Contain    ${strip}
    ...    COA 2 · ${COA_EXPLAIN_NAME} · what it changes from COA 1: Nothing yet: same as COA 1.
    Fops Add Move    Displace forward early
    Fops Text Should Match    ${strip}
    ...    what it changes from COA 1: Added move: TEST Battalion 1/1 → Langsa( \\(FOB\\))? at ${DTG}
    Fops No Sideways Scroll    0
    # COA 2's card lists it
    Open Fops Step    coa
    Fops Texts Should Be    coa:2 [data-slot="fops-coa-diff"] li    ^Added move: TEST Battalion 1/1
    Fops Count Should Be    coa:2 [data-slot="fops-coa-guide"]    0
    IF    not ${is_mock}
        # live stops here: saving the plan and running COA 2 are writes
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    # Compare with only COA 1 solved: run COA 2 to compare it, with a button
    Fops Save Plan As    E2E COA explain ${width}
    Open Fops Step    decide
    ${next}=    Set Variable    ${PANEL} [data-slot="fops-compare-next"]
    Fops Text Should Be    ${next} b    Run COA 2 to compare it with COA 1.
    Fops No Sideways Scroll    0
    Click Role Element    button    Go to Run for COA 2    within=${next}
    Wait Until Keyword Succeeds    15s    250ms    Fops Panel Step Is    run
    Fops Run COA    2
    Scope Text Should Match    ${PANEL}    ^Solved COA 2 in    timeout=120s
    # two solved: side by side, COA 2's purpose under its name, no prompt
    Open Fops Step    decide
    Fops Count Should Be    ${next}    0
    Fops Text Should Be    ${PANEL} [data-slot="fops-decide-purpose"]    ${COA_EXPLAIN_PURPOSE}
    Fops Nth Text Should Match    ${PANEL} [data-slot="fops-decide-diff"]    1    ^Added move: TEST Battalion 1/1
    Fops No Sideways Scroll    0

# ==============================================================================
# fops-declutter (mock only)
# ==============================================================================
Check Declutter After A Walkthrough
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    path=protected/future-ops    seed_js=${WALK_SEED}
    ${waiting}=    Set Variable    [data-slot="fops-awaiting"]
    Fops Plan Tools
    Fops Should Be Shown    ${waiting}
    # one card per plan (at most 3), each with its count, the next step and one Open; the rest in Your plans
    ${cards}=    Set Variable    ${waiting} [data-slot="fops-awaiting-plan"]
    Fops Count Should Be    ${cards}    3
    ${walk}=    Fops Item With Text    ${cards}    KIP WALK 26 Nov
    Fops Text Should Contain    ${walk}    KIP WALK 26 Nov: 5 steps waiting
    Fops Text Should Contain    ${walk}    Next: Problem framing
    Role Count Is    button    ${NONE}    1    within=${walk}
    Fops Text Should Be    ${waiting} [data-slot="fops-awaiting-more"]    2 more in Your plans
    # the plan bar: a small badge, not words
    Fops Text Should Match    [data-slot="fops-plans-waiting"]    ^10
    Scope Should Not Show Text    body    No display name
    Click Role Element    button    Open KIP WALK 26 Nov    within=${walk}
    # with a plan open, the approvals fold to their heading (Show opens them)
    Fops Text Should Be    ${waiting} [data-slot="fops-awaiting-toggle"]    Show
    Fops Count Should Be    ${cards}    0
    Close Fops Plan Tools
    ${stale}=    Set Variable    [data-slot="fops-results-stale"]
    Fops Should Be Shown    ${stale}
    # both COAs changed alike: said once, one Run again, the details folded away (no record ids for a planner)
    Fops Count Should Be    ${stale} [data-slot="fops-results-stale-coa"]    1
    Fops Text Should Match    ${stale} [data-slot="fops-results-stale-coa"]
    ...    ^Both COAs’ results are older than GLADM’s data and this plan’s changes \\(changed (this morning|this afternoon|this evening|yesterday)\\)\\.$
    Role Count Is    button    Run again    1    within=${stale}
    ${details}=    Set Variable    ${stale} [data-slot="fops-results-what-changed"]
    Fops Should Be Hidden    ${details} li
    Fops Click    ${details} summary
    Fops Text Should Contain    ${details}    Both COAs
    Fops Text Should Contain    ${details}    Demand: 45 records changed, 37 added in GLADM
    Fops Text Should Not Contain    ${details}    900000284
    Fops Text Should Not Contain    ${details}    run 83
    Fops Click    ${details} summary
    Fops Text Should Match    [data-slot="fops-save-state"]    ^Saved (\\d+ \\w{3} )?\\d{4}( local|Z) by a robot account$
    Fops Attribute Should Match    [data-slot="fops-save-state"]    title    Robot account \\(fops\\.bot\\)
    Scope Should Not Show Text    body    No display name

# ==============================================================================
# fops-dtg-fields
# ==============================================================================
Same Day At
    [Documentation]    sameDay: a DTG on the same day as ${base}, at the hour (and minute) given.
    [Arguments]    ${base}    ${hh}    ${mm}=00
    ${dtg}=    Evaluate    $base[0:2] + $hh + $mm + 'Z' + $base[7:]
    RETURN    ${dtg}

Check DTG Fields
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}
    # ---- Add a move: When (Zulu) ----
    Open Fops Step    maneuver
    ${mv}=    Fops Element    ${PANEL} [data-slot="fops-add-move"]
    Fops Switch Section    G-3    within=${mv}
    Fops Count Should Be    input[type="datetime-local"]    0    within=${mv}
    Fill Role Element    combobox    /^Unit/    Battalion 1/1    within=${mv}
    Click Role Element    option    /TEST Battalion 1\\/1/    within=${mv}
    Fill Role Element    combobox    /^To/    Langsa    within=${mv}
    Click Role Element    option    /Langsa/    within=${mv}
    ${when}=    Wait For Role Element    textbox    /^When \\(Zulu\\)/    within=${mv}
    Fops Attribute Should Be    ${when}    placeholder    DDHHMMZ MON YY
    ${slider}=    Field Value    ${when}
    Should Match Regexp    ${slider}    ^${DTG}$    the time slider's time, as a DTG
    # a wrong entry: said in words, kept in the box, and Add move adds nothing
    Fill Field    ${when}    11/16/2026 18:00
    Click Role Element    button    Add move    within=${mv}
    Scope Text Should Match    ${mv}    ${DTG_ERROR}
    Fops Value Should Be    ${when}    11/16/2026 18:00
    Scope Should Show Text    ${mv}    Planned moves · 0
    # a DTG in lower case: read, shown in capitals with its D-time under it
    ${move_at}=    Same Day At    ${slider}    20
    ${lower}=    Convert To Lower Case    ${move_at}
    Fill Field    ${when}    ${lower}
    Press Keys    ${when}    RETURN
    Fops Value Should Be    ${when}    ${move_at}
    Scope Text Should Match    ${mv}    ^${move_at} \\((D[+-]\\d|D-Day)
    Click Role Element    button    Add move    within=${mv}
    Fops Text Should Match    ${PANEL} [data-slot="fops-add-move-done"]
    ...    TEST Battalion 1/1 → Langsa.* from ${move_at} \\(D.*Added to the timeline\\.
    Scope Text Should Match    ${PLANNED_MOVES}    ^${move_at} .*planned by G-3
    Fops No Sideways Scroll    1
    # ---- the timeline's event editor: Time (Zulu) ----
    Click Role Element    button    Add an event at the plan-view time    within=${FOPS_TIMELINE}
    ${editor}=    Wait For Role Element    dialog    Add event
    Fops Count Should Be    input[type="datetime-local"]    0    within=${editor}
    Click Role Element    button    Decision point    within=${editor}
    Fill Role Element    textbox    Title    DP 1: commit the reserve    within=${editor}
    ${time}=    Wait For Role Element    textbox    /^Time \\(Zulu\\)/    within=${editor}
    Fops Attribute Should Be    ${time}    placeholder    DDHHMMZ MON YY
    ${dp_at}=    Same Day At    ${slider}    22    15
    ${lower}=    Convert To Lower Case    ${dp_at}
    Fill Field    ${time}    ${lower}
    Press Keys    ${time}    RETURN
    Fops Value Should Be    ${time}    ${dp_at}
    Scope Text Should Match    ${editor}    ^${dp_at} \\((D[+-]\\d|D-Day)
    Click Role Element    button    Add    exact=${True}    within=${editor}
    Role Should Be Gone    dialog    Add event
    # edit it from its mark on the timeline: a wrong entry is refused and the event keeps its time
    Click Role Element    button    /DP 1: commit the reserve/    within=${FOPS_TIMELINE}
    ${edit}=    Wait For Role Element    dialog    Edit event
    ${edit_time}=    Wait For Role Element    textbox    /^Time \\(Zulu\\)/    within=${edit}
    Fops Value Should Be    ${edit_time}    ${dp_at}
    Fill Field    ${edit_time}    2026-11-16T23:00
    Click Role Element    button    Save    exact=${True}    within=${edit}
    Scope Text Should Match    ${edit}    ${DTG_ERROR}
    Fops Value Should Be    ${edit_time}    2026-11-16T23:00
    Element Should Be Visible    ${edit}
    # Escape puts back the saved time; a DTG then moves the event
    Press Keys    ${edit_time}    ESCAPE
    Fops Value Should Be    ${edit_time}    ${dp_at}
    ${later}=    Same Day At    ${slider}    23    45
    Fill Field    ${edit_time}    ${later}
    Press Keys    ${edit_time}    TAB
    Scope Text Should Match    ${edit}    ^${later} \\((D[+-]\\d|D-Day)
    Click Role Element    button    Save    exact=${True}    within=${edit}
    Role Should Be Gone    dialog    Edit event
    Click Role Element    button    /DP 1: commit the reserve/    within=${FOPS_TIMELINE}
    ${edit}=    Wait For Role Element    dialog    Edit event
    ${edit_time}=    Wait For Role Element    textbox    /^Time \\(Zulu\\)/    within=${edit}
    Fops Value Should Be    ${edit_time}    ${later}
    Fops No Sideways Scroll    1
    Live Fops Writes Should Not Have Been Tried

# ==============================================================================
# fops-enemy
# ==============================================================================
Add Enemy Form Checked
    [Documentation]    addEnemyForm: on a phone Add enemy opens as a full-screen sheet first.
    ${phone}=    Fops Is Phone Size
    IF    ${phone}
        Fops Should Be Hidden    ${PANEL} [data-slot="fops-add-enemy"]
        Click Role Element    button    ＋ Add enemy    within=${PANEL}
        ${sheet}=    Wait For Role Element    dialog    Add enemy
        ${box}=    Element Box    ${sheet}
        ${view}=    Execute Javascript    return {width: window.innerWidth, height: window.innerHeight};
        Should Be True    ${box}[width] >= ${view}[width] - 1    The Add enemy sheet is not as wide as the phone.
        Should Be True    ${box}[height] >= ${view}[height] - 1    The Add enemy sheet is not as tall as the phone.
    END
    ${form}=    Fops Element    ${PANEL} [data-slot="fops-add-enemy"]
    Fops Should Be Shown    ${form}
    RETURN    ${form}

Check Add Enemy
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Future Ops    ${width}    ${height}    step=gunny
    ${phone}=    Fops Is Phone Size
    # Red is the G-2's: one press to work as G-2
    Open Fops Step    red
    Fops Switch Section    G-2
    Role Should Be Gone    button    Switch to G-2    within=${PANEL}
    # a radar, by name
    ${form}=    Add Enemy Form Checked
    Fill Role Element    combobox    What is it?    radar    within=${form}
    ${suggestions}=    Wait For Role Element    listbox    What is it? suggestions    within=${form}
    Verify Role Element Visible    option    /Radar, fire control/    within=${suggestions}
    Click Role Element    option    /Radar, early warning/    within=${suggestions}
    ${preview}=    Set Variable    ${PANEL} [data-slot="fops-add-enemy"] [data-slot="fops-enemy-preview"]
    Fops Text Should Contain    ${preview}    Radar, early warning · detection range 150 km
    Fops Text Should Contain    ${preview}    Practice values: replace with your intel.
    Fill Role Element    textbox    Enemy grid    ${RADAR_GRID}    within=${form}
    Click Role Element    button    Place    exact=${True}    within=${form}
    Fops Item With Text Should Contain    ${RED_ROWS}    EW radar    150 km
    IF    ${phone}    Role Should Be Gone    dialog    Add enemy
    # N9: the radar's one Detection range is its type's 150 km; no second box at 0, no "not a threat" line
    ${editor}=    Fops Element    ${ENEMY_EDITOR}
    ${radius}=    Wait For Role Element    spinbutton    Threat radius km    within=${editor}
    Fops Value Should Be    ${radius}    150
    Role Should Be Gone    spinbutton    Detection range km    within=${ENEMY_EDITOR}
    ${labels}=    Exact Text Count    ${ENEMY_EDITOR}    Detection range (km)
    Should Be Equal As Integers    ${labels}    1
    Fops Text Should Contain    ${ENEMY_EDITOR}    threat 150 km
    Fops Text Should Contain    ${ENEMY_EDITOR}    How far it sees. The war game counts it as a threat to all movement.
    Fops Text Should Not Contain    ${ENEMY_EDITOR}    not a threat to movement
    # an infantry battalion: the echelon is read from the words
    ${form}=    Add Enemy Form Checked
    Fill Role Element    combobox    What is it?    infantry battalion    within=${form}
    ${suggestions}=    Wait For Role Element    listbox    What is it? suggestions    within=${form}
    Click Role Element    option    /^Infantry/    within=${suggestions}
    ${battalion}=    Wait For Role Element    radio    Battalion    within=${form}
    Fops Attribute Should Be    ${battalion}    aria-checked    true
    Fops Text Should Contain    ${preview}    Infantry, battalion · weapons reach 6 km · threatens ground
    Fill Role Element    textbox    Enemy grid    ${INFANTRY_GRID}    within=${form}
    Click Role Element    button    Place    exact=${True}    within=${form}
    Fops Item With Text Should Contain    ${RED_ROWS}    Infantry battalion    6 km
    Fops Count Should Be    ${RED_ROWS}    2
    # the selected one's rings: named for what they are, practice values said so
    ${editor}=    Fops Element    ${ENEMY_EDITOR}
    ${radius}=    Wait For Role Element    spinbutton    Threat radius km    within=${editor}
    Fops Value Should Be    ${radius}    6
    ${detection}=    Wait For Role Element    spinbutton    Detection range km    within=${editor}
    Fops Value Should Be    ${detection}    ${EMPTY}
    Fops Text Should Be    ${ENEMY_EDITOR} [data-slot="fops-enemy-practice"]
    ...    Practice values: replace with your intel. (Infantry · weapons reach 6 km)
    ${type}=    Wait For Role Element    combobox    Enemy type    within=${editor}
    Fops Value Should Be    ${type}    infantry
    Fops No Sideways Scroll    0
    # remove, then Undo (all in the page)
    Click Role Element    button    Remove this Red force    within=${editor}
    ${removed}=    Set Variable    ${PANEL} [data-slot="fops-enemy-removed"]
    Fops Text Should Contain    ${removed}    Removed Infantry battalion.
    Fops Count Should Be    ${RED_ROWS}    1
    Click Role Element    button    Undo    within=${removed}
    Fops Count Should Be    ${RED_ROWS}    2
    Fops Count Should Be    ${removed}    0
    IF    not ${is_mock}
        # live stops here: saving the plan and running it for the war game are writes
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    # the war game: a run, then both counted and the radar named on the trips through its ring
    Fops Save Plan As    E2E enemy ${width}
    Open Fops Step    run
    Fops Run COA    1
    Scope Text Should Match    body    ${LINKED}    timeout=90s
    Open Fops Step    wargame
    ${red}=    Set Variable    ${PANEL} [data-slot="fops-wargame-red"]
    Fops Text Should Match    ${red}    Red at .* · 2
    ${around}=    Fops Parent    ${red}
    Fops Text Should Contain    ${around}    Radar, early warning · detection range 150 km
    Fops Text Should Contain    ${around}    Infantry · weapons reach 6 km
    Scope Text Should Match    ${PANEL}    \\d+ trips? cross EW radar
    Fops No Sideways Scroll    0

# ==============================================================================
# fops-exports-browser (mock only)
# ==============================================================================
Check Exported Files Print Results
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    runtime_monitors=${True}
    ${name}=    Set Variable    TEST Task Force files ${width}
    Fops Start New Plan    ${name}
    Scope Should Not Show Visible Text    body    Saved as ${name}
    Close Fops Plan Tools
    Open Fops Step    run
    Fops Run COA    1
    Scope Text Should Match    ${PANEL}    ^Solved COA 1 in\\s    timeout=90s
    # the figures on Results
    Open Fops Step    results
    Fops Should Be Shown    ${PANEL} [data-testid="fops-verdict"]    timeout=30s
    ${figures}=    Fops Results Figures
    ${lines}=    Set Variable    ${figures}[lines]
    ${headline}=    Set Variable    ${figures}[headline]
    ${classes}=    Set Variable    ${figures}[classes]
    ${n}=    Get Length    ${lines}
    Should Be True    ${n} > 6
    Should Match Regexp    ${figures}[joined]    \\d+ of \\d+ supplied|Nothing due by then
    # the CSV
    ${button}=    Wait For Role Element    button    COA 1 results (CSV)    within=${RESULTS_EXPORT_ROW}    timeout=30
    ${csv}=    Fops Download    ${button}
    ${csv_name}=    Set Variable    ${csv}[file][name]
    Should Match Regexp    ${csv_name}    ^future-ops-test-task-force-files-${width}-coa-1-run-(\\d+)-\\d{8}\\.csv$
    ${run}=    Evaluate    re.search(r'-run-(\\d+)-', $csv_name).group(1)    modules=re
    ${made}=    Set Variable    Made in GLADM from run ${run}, using the figures on the Results screen. Not yet checked by the server.
    Should Be Equal    ${csv}[record][fileName]    ${csv_name}
    Should Match Regexp    ${csv}[record][sha256]    ^[0-9a-f]{64}$    recorded with its SHA-256
    ${rows}=    CSV Rows    ${csv}[file][base64]
    ${value}=    CSV Value    ${rows}    Made
    Should Be Equal    ${value}    ${made}
    # Kip re-walk 28 Nov am N12: the COA by its name, the times as DTGs, no internal id in the record
    ${value}=    CSV Value    ${rows}    COA
    Should Be Equal    ${value}    COA 1
    ${value}=    CSV Value    ${rows}    Solved
    Should Match Regexp    ${value}    ^${DTG}; run ${run}$
    ${value}=    CSV Value    ${rows}    Exported at
    Should Match Regexp    ${value}    ^${DTG}$
    Should Be Equal    ${csv}[record][what]    Future ops results: ${name}, COA 1
    ${marking}=    Set Variable    ${rows}[0][0]
    Should Match Regexp    ${marking}    ^UNCLASSIFIED
    ${last}=    Evaluate    (lambda rs: [r for r in rs if any(r)][-1][0])($rows)
    Should Be Equal    ${last}    ${marking}    the marking last
    ${value}=    CSV Value    ${rows}    Plan
    Should Match Regexp    ${value}    ^${name} \\(plan \\d+\\)$
    ${joined}=    Evaluate    (lambda rs: ' \\n '.join(c for r in rs for c in r))($rows)
    ${cells}=    Plain Line    ${joined}
    FOR    ${line}    IN    @{lines}
        Should Contain    ${cells}    ${line}    the CSV prints "${line}" as Results does
    END
    FOR    ${pair}    IN    @{headline}
        ${value}=    CSV Value    ${rows}    ${pair}[0]    case_insensitive=${True}
        Should Be Equal    ${value}    ${pair}[1]    the CSV's ${pair}[0] is the screen's
    END
    FOR    ${share}    IN    @{classes}
        Should Contain    ${cells}    ${share}
    END
    Should Not Contain    ${cells}    Mock plan
    Should Not Match Regexp    ${cells}    ${SPACE}items of [\\d,.]+ items${SPACE}
    Should Not Match Regexp    ${cells}    ${OLD_STAMP}
    Scope Should Show Text    body    Downloaded COA 1's results.
    # the PowerPoint
    ${button}=    Wait For Role Element    button    COA 1 brief (PowerPoint)    within=${RESULTS_EXPORT_ROW}
    ${pptx}=    Fops Download    ${button}
    ${pptx_name}=    Evaluate    $csv_name[:-4] + '.pptx'
    Should Be Equal    ${pptx}[file][name]    ${pptx_name}
    Should Match Regexp    ${pptx}[record][sha256]    ^[0-9a-f]{64}$
    ${slides}=    PPTX Slide Texts    ${pptx}[file][base64]
    ${n}=    Get Length    ${slides}
    Should Be True    ${n} >= 5
    FOR    ${index}    ${slide}    IN ENUMERATE    @{slides}    start=1
        ${marks}=    Evaluate    $slide.split('\\n').count($marking)
        Should Be Equal As Integers    ${marks}    2    slide ${index} marked top and bottom
    END
    Should Contain    ${slides}[0]    ${name} (plan${SPACE}
    Should Contain    ${slides}[0]    ${made}
    Should Match Regexp    ${slides}[0]    ${DTG}; run ${run}
    Should Be Equal    ${pptx}[record][what]    Future ops results brief (PowerPoint): ${name}, COA 1
    ${joined}=    Evaluate    ' \\n '.join($slides)
    ${deck}=    Plain Line    ${joined}
    ${deck_lower}=    Convert To Lower Case    ${deck}
    FOR    ${line}    IN    @{lines}
        Should Contain    ${deck}    ${line}    the slides print "${line}" as Results does
    END
    FOR    ${pair}    IN    @{headline}
        ${pair_line}=    Plain Line    ${pair}[0] ${pair}[1]
        ${pair_lower}=    Convert To Lower Case    ${pair_line}
        Should Contain    ${deck_lower}    ${pair_lower}
    END
    FOR    ${share}    IN    @{classes}
        Should Contain    ${deck}    ${share}
    END
    Should Not Contain    ${deck}    Mock plan
    Should Not Match Regexp    ${deck}    ${SPACE}items of [\\d,.]+ items${SPACE}
    Should Not Match Regexp    ${deck}    ${OLD_STAMP}
    Scope Should Show Text    body    Downloaded COA 1's slides.
    # the PDF brief: the same stamp (N12)
    ${button}=    Wait For Role Element    button    COA 1 brief (PDF)    within=${RESULTS_EXPORT_ROW}
    ${pdf}=    Fops Download    ${button}
    ${pdf_name}=    Evaluate    $csv_name[:-4] + '.pdf'
    Should Be Equal    ${pdf}[file][name]    ${pdf_name}
    Should Be Equal    ${pdf}[record][what]    Future ops results brief: ${name}, COA 1
    ${shown}=    PDF Shown Strings    ${pdf}[file][base64]
    ${joined}=    Evaluate    ' '.join($shown)
    ${brief}=    Plain Line    ${joined}
    Should Contain    ${brief}    COA: COA 1
    Should Match Regexp    ${brief}    Solved: ${DTG}; run ${run}
    Should Contain    ${brief}    ${made}
    Should Not Match Regexp    ${brief}    ${OLD_STAMP}
    Scope Should Show Text    body    Downloaded COA 1's brief.
    Fops No Sideways Scroll    1

# ==============================================================================
# fops-far-grid-tablet
# ==============================================================================
Check Step On The First Screen
    [Documentation]    P5: below 1024 px Future ops opens on the step (scrolled to it, Jump to step brings it back); from
    ...                1024 the step sits beside the map with nothing to scroll to.
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}
    Wait Until Keyword Succeeds    15s    250ms    Step Heading On First Screen    ${height}
    IF    ${width} < 1024
        # stacked (map and timeline above the step): the page opens scrolled to the step
        Wait Until Keyword Succeeds    15s    250ms    Panel Top Below    120
        # the map, timeline and step bar are a scroll up (GLADM's page scrolls in main#main-content, not the window)
        Execute Javascript
        ...    window.scrollTo(0, 0); const m = document.getElementById('main-content'); if (m) m.scrollTo(0, 0);
        ${top}=    Fops Top Of    ${PANEL}
        Should Be True    ${top} > ${height} * 0.5    Scrolled up, the step is not below (${top}px).
        ${jump}=    Wait For Role Element    button    Jump to step    within=${FOPS_STEP_BAR}
        Element Should Be Visible    ${jump}
        Click Element    ${jump}
        Wait Until Keyword Succeeds    15s    250ms    Panel Top Below    120
    ELSE
        # side by side: nothing to scroll to
        ${scrolled}=    Execute Javascript    return Math.round(window.scrollY);
        Should Be Equal As Integers    ${scrolled}    0    not scrolled
        Role Count Is    button    Jump to step    0    within=${FOPS_STEP_BAR}
    END
    Fops No Sideways Scroll    1
    Live Fops Writes Should Not Have Been Tried

Step Heading On First Screen
    [Arguments]    ${height}
    ${box}=    Execute Javascript
    ...    const h = document.querySelector('${PANEL}').querySelector('h1, h2, h3, h4, h5, h6, [role="heading"]');
    ...    if (!h) return null; const r = h.getBoundingClientRect(); return {y: r.y, bottom: r.bottom};
    Should Not Be Equal    ${box}    ${None}    The step has no heading.
    Should Be True    ${box}[y] >= 0 and ${box}[bottom] <= ${height}    The step heading is not on the first screen.

Panel Top Below
    [Arguments]    ${limit}
    ${top}=    Fops Top Of    ${PANEL}
    Should Be True    ${top} < ${limit}    The step starts at ${top}px.

Check Far Grid Asks First
    [Documentation]    N10: a typed grid more than 500 km outside the plan's area is not placed at once (Fix grid, Place
    ...                anyway). TEST Task Force is round Banda Aceh; Camp Pendleton is far.
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}
    Open Fops Step    red
    Fops Switch Section    G-2
    ${count0}=    Fops Count    ${RED_ROWS}
    # far: nothing placed, the amber line with Fix grid and Place anyway
    ${form}=    Fops Add Enemy Form
    Fops Pick Enemy Type    ${form}    radar    /Radar, early warning/
    ${grid}=    Wait For Role Element    textbox    Enemy grid    within=${form}
    Fill Field    ${grid}    ${FAR_GRID}
    Click Role Element    button    Place    exact=${True}    within=${form}
    ${line}=    Set Variable    ${PANEL} [data-slot="fops-add-enemy"] [data-slot="fops-far-grid"]
    Fops Should Be Shown    ${line}
    Fops Text Should Match    ${line}
    ...    That grid is 1\\d,\\d00 km outside the plan's area\\. Check it, or place it there anyway\\.
    Verify Role Element Visible    button    Fix grid    within=${line}
    Verify Role Element Visible    button    Place anyway    within=${line}
    Fops Count Should Be    ${RED_ROWS}    ${count0}
    Fops No Sideways Scroll    1
    # Fix grid: back in the box, nothing placed; a grid inside the plan is placed at once
    Click Role Element    button    Fix grid    within=${line}
    Fops Count Should Be    ${line}    0
    ${grid}=    Wait For Role Element    textbox    Enemy grid    within=${form}
    Element Should Be Focused    ${grid}
    Fill Field    ${grid}    ${RADAR_GRID}
    Press Keys    ${grid}    RETURN
    ${one_more}=    Evaluate    ${count0} + 1
    Fops Count Should Be    ${RED_ROWS}    ${one_more}
    Fops Count Should Be    [data-slot="fops-far-grid"]    0
    # Place anyway: a far placement is still allowed
    ${form}=    Fops Add Enemy Form
    Fops Pick Enemy Type    ${form}    radar    /Radar, early warning/
    Fill Role Element    textbox    Enemy grid    ${FAR_GRID}    within=${form}
    Click Role Element    button    Place    exact=${True}    within=${form}
    Click Role Element    button    Place anyway    within=${line}
    ${two_more}=    Evaluate    ${count0} + 2
    Fops Count Should Be    ${RED_ROWS}    ${two_more}
    Fops Should Be Shown    ${ENEMY_EDITOR}
    Fops Text Should Contain    ${ENEMY_EDITOR}    11S
    Live Fops Writes Should Not Have Been Tried

# ==============================================================================
# fops-force-closure
# ==============================================================================
Check Force Closure
    ${is_mock}=    Is Mock Mode
    Open Future Ops    1440    900    path=protected/future-ops    step=gunny
    Fops Select Scenario
    Open Fops Step    results
    # Kip's supply closure stays; the people-and-equipment card sits under it
    Scope Text Should Match    ${PANEL}    Commander’s question: can logistics close the force by
    Scope Should Show Text    ${PANEL}    Commander’s question: can the force close in time? People and equipment
    ${headline}=    Set Variable    ${PANEL} [data-testid="fops-unit-closure-headline"]
    ${critical}=    Set Variable    ${PANEL} [data-testid="fops-unit-closure-critical"]
    ${rows}=    Set Variable    ${PANEL} [data-testid="fops-unit-closure-row"]
    IF    ${is_mock}
        Fops Text Should Be    ${headline}    6 of 6 units close in time
        Fops Text Should Contain    ${critical}
        ...    Every unit with a required position closes in time. The last with the least to spare is
        Fops Count Should Be    ${rows}    6
        # a regiment's own people only; counts, never names
        Fops Item With Text Should Contain    ${rows}    TEST Regiment 1:    87 people
        Fops Item With Text Should Contain    ${rows}    TEST Regiment 1:    Banda Aceh (APOD/SPOD) → Sigli (FOB)
        Fops Item With Text Should Contain    ${rows}    TEST Task Force CE:    Already there
        # nothing missing in this package: no missing-data list
        Fops Count Should Be    ${PANEL} [data-testid="fops-unit-closure-missing"]    0
    ELSE
        Fops Text Should Match    ${headline}    ^\\d+ of \\d+ units? closes? in time$
        Fops Should Be Shown    ${critical}
        ${n}=    Fops Count    ${rows}
        Should Be True    ${n} > 0    Results lists no unit for force closure.
    END
    Fops No Sideways Scroll    1
    Live Fops Writes Should Not Have Been Tried

# ==============================================================================
# fops-frago (mock only)
# ==============================================================================
Check FRAGO Draft
    Open Future Ops    1440    900    seed_js=${GUNNY_SEEN_SEED}
    # Maneuver: one move, typed (Add a move, as G-3)
    Open Fops Step    maneuver
    Fops Add Move    Displace forward to support Phase II
    # save the plan in GLADM
    Fops Save Plan As    E2E FRAGO plan
    # Products: link the plan to an operation (TEST Task Force has none of its own: STONE ANVIL is picked), then send
    Open Fops Step    products
    ${card}=    Set Variable    ${PANEL} [data-slot="fops-frago"]
    Fops Text Should Contain    ${card}    Scheme of maneuver to current ops
    Role Should Be Gone    button    Link the plan to it    within=${card}
    ${pick}=    Labelled Control    ${card}    Link the plan to an operation
    Fops Value Should Be    ${pick}    ${EMPTY}
    Fops Select Option Containing    ${pick}    STONE ANVIL
    ${list}=    Set Variable    ${card} [data-slot="fops-frago-moves"]
    Fops Text Should Match    ${list}    TEST Battalion 1/1: .*Langsa.*Displace forward to support Phase II
    Click Role Element    button    Send moves to a FRAGO draft    within=${card}
    Scope Text Should Match    body    draft started with 1 move
    ${sent}=    Set Variable    ${card} [data-slot="fops-frago-sent"]
    Fops Text Should Contain    ${sent}    Moves sent to FRAGORD 03 to OPORD 02-26 draft (1 move)
    ${open}=    Wait For Role Element    link    open    within=${sent}
    Attribute Should Match    ${open}    href    /protected/logc2/orders/9301$
    Fops Count Should Be    ${list} [data-state="sent"]    1
    ${send_changes}=    Wait For Role Element    button    Send changes to the FRAGO draft    within=${card}
    Fops Should Be Enabled    ${send_changes}    enabled=${False}
    # change the move's reason on Maneuver: Products marks it, and the change goes to the same draft
    Open Fops Step    maneuver
    Click Role Element    button    /^Edit move: TEST Battalion 1\\/1/    within=${PLANNED_MOVES}
    ${mv}=    Fops Element    ${PANEL} [data-slot="fops-add-move"]
    ${why}=    Labelled Control    ${mv}    Why
    Fill Field    ${why}    Displace forward for Phase II
    Click Role Element    button    Save change    within=${mv}
    Scope Should Show Text    ${PLANNED_MOVES}    Why: Displace forward for Phase II
    Open Fops Step    products
    Fops Text Should Contain    ${card} [data-state="changed"]    Changed since sent
    Fops Text Should Contain    ${card} [data-slot="fops-frago-changed"]    1 move changed since sent
    Click Role Element    button    Send changes to the FRAGO draft    within=${card}
    Scope Text Should Match    body    draft updated: 1 changed, 0 added, 0 removed
    Fops Count Should Be    ${list} [data-state="sent"]    1
    Fops Count Should Be    ${card} [data-slot="fops-frago-changed"]    0
    Fops No Sideways Scroll    1

# ==============================================================================
# fops-handoff-one and fops-handoff-red (mock only)
# ==============================================================================
Hand Over Line Should Be
    [Documentation]    A line of the hand-over preview (or Send again?): its state, and its text when given.
    [Arguments]    ${kind}    ${state}    ${text}=${NONE}
    ${line}=    Set Variable    [role="dialog"] li[data-kind="${kind}"]
    Fops Attribute Should Be    ${line}    data-state    ${state}
    IF    $text is not None    Fops Text Should Contain    ${line}    ${text}

Check One Hand Over Press
    [Arguments]    ${width}    ${height}
    ${seed}=    Planner Seed Once    e2e.ho.actor
    Open Future Ops    ${width}    ${height}    roles=${NONE}    seed_js=${seed}    step=gunny    runtime_monitors=${True}
    # the planner starts the plan, linked to its LogC2 operation (the FRAGORD goes there)
    Fops Start New Plan    E2E hand over ${width}    operation=STONE ANVIL
    Close Fops Plan Tools
    # one planned unit move (it goes to the FRAGORD draft)
    Open Fops Step    maneuver
    Fops Add Move    Displace forward to support Phase II
    # solve COA 1 and record the decision
    Open Fops Step    run
    Fops Run COA
    Scope Text Should Match    body    ${LINKED}    timeout=90s
    Open Fops Step    decide
    Record The Decision    Closes on time with no lift gaps
    # Transition before the approval: the one press is off and says why
    Open Fops Step    transition
    Fops Text Should Be    ${HANDOFF}    Hand over to current ops
    Fops Should Be Enabled    ${HANDOFF}    enabled=${False}
    Fops Text Should Contain    ${OUTPUTS} [data-slot="fops-handoff-why"]    Waiting for approval of COA 1
    # approval 4, by the second person
    Approve The Decision
    # approved, not marked ready: still off, and it says to mark it ready first
    Open Fops Step    transition
    Fops Text Should Match    ${OUTPUTS} [data-slot="fops-outputs-decision"]
    ...    ^Decided COA: COA 1 \\(approved by Capt Moreno \\(MEF G-4\\),\\s
    Fops Should Be Enabled    ${HANDOFF}    enabled=${False}
    Fops Text Should Contain    ${OUTPUTS} [data-slot="fops-transition-not-sent"]    Mark the plan ready
    # Mark ready: the risk is stated and accepted
    Verify Role Element Visible    textbox    Risk statement    within=${PANEL}
    Fill Role Element    textbox    Risk statement    ${RISK}    within=${PANEL}
    Fill Role Element    textbox    Accepted by    ${ACCEPTED_BY}    within=${PANEL}
    Mark Ready For Transition
    # the preview: exactly what goes where, and what goes with it
    Fops Should Be Enabled    ${HANDOFF}
    Fops Text Should Contain    ${OUTPUTS} [data-slot="fops-handover-coa"]    Risk accepted by ${ACCEPTED_BY}
    Fops Click    ${HANDOFF}
    ${preview}=    Wait For Role Element    dialog    Hand over to current ops
    Hand Over Line Should Be    ready    new    under your name
    Hand Over Line Should Be    road    new    2 road moves to Plan these moves
    Hand Over Line Should Be    frago    new    1 move into a FRAGORD draft of Operation STONE ANVIL
    Hand Over Line Should Be    products    new
    Hand Over Line Should Be    drafts    none
    Fops Text Should Contain    [role="dialog"] li[data-kind="notYet"]    1 air or sea move stays in the plan
    Fops Text Should Contain    [role="dialog"] [data-slot="fops-handover-with"]
    ...    With each of them: COA 1. Risk accepted by ${ACCEPTED_BY}: “${RISK}”
    Click Role Element    button    Hand over    exact=${True}    within=${preview}
    Scope Should Show Text    body    Handed over to current ops.
    Role Should Be Gone    dialog    Hand over to current ops
    # the result: With execution now, with links, the risk and the COA
    ${sent}=    Set Variable    ${PANEL} [data-slot="fops-sent-summary"]
    Fops Text Should Contain    ${sent}    Plan these moves
    FOR    ${kind}    IN    HANDOFF    FRAGO    PRODUCTS
        Fops Should Be Shown    ${sent} [data-slot="fops-sent-list"] > li[data-kind="${kind}"]
    END
    Fops Text Should Contain    ${sent} [data-slot="fops-sent-risk"]
    ...    Risk accepted by ${ACCEPTED_BY}: “${RISK}”. It went with the road moves
    Fops Text Should Contain    ${sent} [data-slot="fops-sent-coa"]    COA 1
    Fops Count Should Be    ${OUTPUTS} [data-slot="fops-handover-result"] li[data-ok="false"]    0
    Fops No Sideways Scroll    0
    # pressed again: "Send again?", only what is new, and nothing is new
    Dismiss Sonner Notifications
    Fops Text Should Contain    ${OUTPUTS} [data-slot="fops-handoff-sent"]    Already handed over
    Fops Click    ${HANDOFF}
    ${again}=    Wait For Role Element    dialog    Send again?
    Fops Count Should Be    [data-slot="fops-handoff-again-sent"] li    1
    Fops Text Should Contain    [data-slot="fops-handoff-again-sent"]    LCpl Diaz
    FOR    ${kind}    IN    ready    road    frago    products
        Hand Over Line Should Be    ${kind}    sent
    END
    Fops Should Be Shown    [role="dialog"] [data-slot="fops-handover-nothing"]
    ${send}=    Wait For Role Element    button    Send again    exact=${True}    within=${again}
    Fops Should Be Enabled    ${send}    enabled=${False}
    Click Role Element    button    Cancel    within=${again}
    Role Should Be Gone    dialog    Send again?
    # Plan these moves: where the moves came from, the COA, and the risk accepted, by whom
    Click Role Element    link    /Plan these moves plan/    within=${sent}
    ${from}=    Set Variable    [data-slot="plan-from-future-ops"]
    Fops Text Should Contain    ${from}    From Future ops plan E2E hand over ${width}, COA 1    timeout=30s
    ${risk}=    Set Variable    ${from} [data-slot="plan-from-future-ops-risk"]
    Fops Text Should Contain    ${risk}    Risk accepted by ${ACCEPTED_BY}
    Fops Text Should Contain    ${risk}    “${RISK}”
    Fops Text Should Contain    ${risk}    recorded by LCpl Diaz
    ${link}=    Wait For Role Element    link    E2E hand over ${width}    within=${from}
    Attribute Should Match    ${link}    href    /protected/future-ops\\?plan=\\d+$
    Fops No Sideways Scroll    0

Check Hand Over Sends Red And Decision Points
    [Arguments]    ${width}    ${height}
    ${seed}=    Planner Seed Once    e2e.red.actor
    Open Future Ops    ${width}    ${height}    roles=${NONE}    seed_js=${seed}    step=gunny
    Fops Start New Plan    E2E red ${width}    operation=STONE ANVIL
    Close Fops Plan Tools
    # a Red force: an infantry company by grid (Red is the G-2 section's step in the planner)
    Open Fops Step    red
    Fops Switch Section    G-2
    ${form}=    Fops Add Enemy Form    sheet_below=${1024}
    Fops Pick Enemy Type    ${form}    infantry company    /^Infantry/
    Fill Role Element    textbox    Enemy grid    ${INFANTRY_GRID}    within=${form}
    Click Role Element    button    Place    exact=${True}    within=${form}
    Fops Count Should Be    ${RED_ROWS}    1
    # one planned unit move (it goes to the FRAGORD draft, where the decision point goes too)
    Open Fops Step    maneuver
    Fops Add Move
    # a decision point on the timeline
    Click Role Element    button    Add an event at the plan-view time    within=${FOPS_TIMELINE}
    ${event}=    Wait For Role Element    dialog    Add event
    Click Role Element    button    Decision point    within=${event}
    Fill Role Element    textbox    Title    DP 1: commit the reserve    within=${event}
    Click Role Element    button    Add    exact=${True}    within=${event}
    Role Should Be Gone    dialog    Add event
    # solve, record the decision; the G-4 approves it (on Decide, as it is)
    Open Fops Step    run
    Fops Run COA
    Scope Text Should Match    body    ${LINKED}    timeout=90s
    Open Fops Step    decide
    Record The Decision    Closes on time with no lift gaps
    Approve The Decision    open_step=${False}
    # Mark ready with the risk, then the preview: the Red force and the decision point go
    Open Fops Step    transition
    Fill Role Element    textbox    Risk statement    ${RISK}    within=${PANEL}
    Fill Role Element    textbox    Accepted by    ${ACCEPTED_BY}    within=${PANEL}
    Click Role Element    button    /mark ready for transition$/i    within=${PANEL}
    Scope Text Should Match    ${PANEL}    ^Marked ready by\\s
    Fops Should Be Enabled    ${HANDOFF}
    Fops Click    ${HANDOFF}
    ${preview}=    Wait For Role Element    dialog    Hand over to current ops
    Hand Over Line Should Be    red    new    1 Red force onto the current-ops map as threat areas from the plan
    Fops Text Should Contain    [role="dialog"] li[data-kind="red"]    for the G-2 to confirm or remove
    Hand Over Line Should Be    dps    new    1 decision point (DP 1: commit the reserve) to the Watch log (upcoming)
    Click Role Element    button    Hand over    exact=${True}    within=${preview}
    Scope Should Show Text    body    Handed over to current ops.
    Fops Attribute Should Be    ${OUTPUTS} [data-slot="fops-handover-result"] li[data-kind="red"]    data-ok    true
    # With execution now: the Red force to confirm, the decision point with its Watch log link
    ${sent}=    Set Variable    ${PANEL} [data-slot="fops-sent-situation"]
    Fops Text Should Contain    ${sent} li[data-kind="RED"]    1 to confirm by the G-2, 0 confirmed
    Fops Text Should Contain    ${sent} li[data-kind="DP"]    DP 1: commit the reserve
    Fops No Sideways Scroll    0
    # pressed again: nothing doubles
    Dismiss Sonner Notifications
    Fops Click    ${HANDOFF}
    ${again}=    Wait For Role Element    dialog    Send again?
    Hand Over Line Should Be    red    sent
    Hand Over Line Should Be    dps    sent
    Click Role Element    button    Cancel    within=${again}
    Role Should Be Gone    dialog    Send again?
    # the Watch log (in the app, no reload: the mock API lives in this page): the decision point as upcoming
    ${link}=    Wait For Role Element    link    /: to confirm$/    within=${sent}
    ${href}=    Get Element Attribute    ${link}    href
    ${decoded}=    Evaluate    urllib.parse.unquote($href)    modules=urllib.parse
    Should Match Regexp    ${decoded}    /protected/map\\?focus=area:threat-\\d+$
    Click Role Element    link    Watch log    within=${sent} li[data-kind="DP"]
    Scope Should Show Text    body    Upcoming DP: DP 1: commit the reserve    timeout=60s
    # the Operations map (the Red force's link, in the app): the planner sees it to confirm, with no Confirm
    Execute Javascript
    ...    const u = new URL(arguments[0], location.href); window.history.pushState({}, '', u.pathname + u.search);
    ...    window.dispatchEvent(new PopStateEvent('popstate'));
    ...    ARGUMENTS    ${href}
    ${card}=    Set Variable    [data-slot="ops-selected"]
    Fops Text Should Contain    ${card}    Red force from the plan, to confirm    timeout=60s
    Fops Text Should Contain    ${card}    From Future ops plan “E2E red ${width}”
    Fops Should Be Shown    ${card} [data-slot="ops-planned-enemy-wait"]
    Fops Count Should Be    ${card} [data-slot="ops-planned-enemy-confirm"]    0
    # the G-2 confirms it (the map reads the server again on focus, as for a second person)
    Fops Sign In As    ${G2_NAME}    ${G2_ROLES}
    Wait Until Keyword Succeeds    90s    1s    G-2 Sees Confirm
    Fops Click    ${card} [data-slot="ops-planned-enemy-confirm"]
    Fops Text Should Contain    ${card} [data-slot="ops-planned-enemy-said"]    Confirmed
    Fops Text Should Contain    ${card}    Red force from the plan, confirmed
    Fops Text Should Contain    ${card}    confirmed by Lt Kade
    Fops No Sideways Scroll    0

G-2 Sees Confirm
    Execute Javascript    window.dispatchEvent(new Event('focus'));
    Fops Should Be Shown    [data-slot="ops-selected"] [data-slot="ops-planned-enemy-confirm"]    timeout=5s

# ==============================================================================
# fops-in-place
# ==============================================================================
Still In Future Ops
    ${url}=    Get Location
    Should Match Regexp    ${url}    /protected/future-ops

Check In-Place Without Leaving Future Ops
    Open Future Ops    1440    900    path=protected/future-ops    seed_js=${INPLACE_SEED}    step=gunny
    # Orders: receive higher's FRAGORD (pasted) into the operation, check and save it, all over the planner
    Open Fops Step    orders
    ${orders}=    Set Variable    ${PANEL} [data-slot="fops-inplace-orders"]
    Fops Text Should Contain    ${orders}    STONE ANVIL
    Click Role Element    button    /Receive higher’s order/    within=${orders}
    ${sheet}=    Set Variable    [data-slot="fops-order-sheet"]
    Verify Role Element Visible    heading    Receive higher’s order    within=${sheet}
    ${paste}=    Fops Element    ${sheet} [placeholder="Paste higher’s OPORD or FRAGORD here"]
    ${order}=    Get File    ${PRACTICE_FRAGORD_FILE}
    Fill By Script    ${paste}    ${order}
    Click Role Element    button    Read the text    within=${sheet}
    Fops Should Be Shown    ${sheet} [data-slot="text-read"]
    Click Role Element    button    Save as a draft    within=${sheet}
    Verify Role Element Visible    button    Record as received    within=${sheet}
    Still In Future Ops
    Press Keys    None    ESCAPE
    Fops Count Should Be    ${sheet}    0
    Fops Text Should Contain    ${orders} [data-slot="fops-inplace-order-list"]    FRAGORD 01
    Still In Future Ops
    # Task Org: the Annex A lines wait for a person; confirm one here
    Open Fops Step    org
    ${org}=    Set Variable    ${PANEL} [data-slot="fops-inplace-task-org"]
    Fops Text Should Contain    ${org} [data-slot="fops-task-org-summary"]    to check against the order
    ${before}=    Fops Count    ${org} [data-confirmed="false"]
    Should Be True    ${before} > 0    No Annex A line waits to be checked.
    ${first}=    Fops Element    ${org} [data-confirmed="false"]
    Click Role Element    button    Confirm    within=${first}
    ${left}=    Evaluate    ${before} - 1
    Fops Count Should Be    ${org} [data-confirmed="false"]    ${left}
    # its toast sits beside the side panel, never over the panel's buttons
    ${toast}=    Fops Item With Text    [data-sonner-toast]    confirmed as the order says
    Fops Should Be Shown    ${toast}
    ${toast_box}=    Element Box    ${toast}
    ${panel_box}=    Element Box    ${PANEL}
    Should Be True    ${toast_box}[right] <= ${panel_box}[x]    The toast covers the side panel.
    Still In Future Ops
    # Maneuver: D-day and a new phase
    Open Fops Step    maneuver
    ${phases}=    Set Variable    ${PANEL} [data-slot="fops-inplace-phases"]
    Fops Should Be Shown    ${phases} [data-slot="fops-phase-list"]
    Click Role Element    button    Add a phase    within=${phases}
    ${name}=    Labelled Control    ${phases} [data-slot="fops-phase-form"]    Name
    Fill Field    ${name}    Exploit to OBJ BASALT
    Click Role Element    button    Add the phase    within=${phases}
    Scope Text Should Match    body    added\\.
    Still In Future Ops
    # Red: a threat area round a grid, counted by the route planner at once
    Open Fops Step    red
    ${red}=    Set Variable    ${PANEL} [data-slot="fops-inplace-threats"]
    Click Role Element    button    Add a threat area    within=${red}
    ${grid}=    Labelled Control    ${red} [data-slot="fops-threat-form"]    Grid
    Fill Field    ${grid}    34.43, -116.12
    Click Role Element    button    Add the area    within=${red} [data-slot="fops-threat-form"]
    Fops Should Be Shown    ${red} [data-slot="fops-threat-list"]
    Still In Future Ops

Check In-Place Cards Fit
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Future Ops    ${width}    ${height}    path=protected/future-ops    seed_js=${INPLACE_SEED}    step=gunny
    FOR    ${step}    ${slot}    IN
    ...    orders    fops-inplace-orders
    ...    org    fops-inplace-task-org
    ...    maneuver    fops-inplace-phases
    ...    red    fops-inplace-threats
        Open Fops Step    ${step}
        ${card}=    Set Variable    ${PANEL} [data-slot="${slot}"]
        IF    not ${is_mock}
            ${has}=    Run Keyword And Return Status    Fops Should Be Shown    ${card}    timeout=30s
            Skip If    not ${has}    The live Future ops shows no ${slot} card on ${step} for this account.
        END
        Fops Should Be Shown    ${card}
        ${el}=    Fops Element    ${card}
        Scroll Element Into View    ${el}
        Fops No Sideways Scroll    0
    END
    # the order sheet fills a phone's screen (opened and shut with Escape: nothing pasted or saved)
    Open Fops Step    orders
    Click Role Element    button    /Receive higher’s order/    within=${PANEL}
    ${sheet}=    Set Variable    [data-slot="fops-order-sheet"]
    Fops Should Be Shown    ${sheet}
    ${box}=    Element Box    ${sheet}
    Should Be True    round(${box}[width]) <= ${width}    The order sheet is wider than the screen.
    Press Keys    None    ESCAPE
    Still In Future Ops
    Live Fops Writes Should Not Have Been Tried

# ==============================================================================
# fops-kip-flows
# ==============================================================================
Check Kip Flows
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Future Ops    ${width}    ${height}    path=protected/future-ops    step=gunny
    # Kip's own synthetic package (his supply levers, proposals and EDL sample are written for it)
    ${tools}=    Fops Plan Tools
    Fops Select Scenario    within=${tools}
    Wait For Fops Step
    Close Fops Plan Tools
    # Maneuver: Add a move, the typed way to the drag. Only G-3 moves units.
    Open Fops Step    maneuver
    ${mv}=    Fops Element    ${PANEL} [data-slot="fops-add-move"]
    Fops Text Should Contain    ${PANEL} [data-slot="fops-add-move"] [data-slot="fops-add-move-readonly"]    Only G-3 moves units
    Fops Switch Section    G-3    within=${mv}
    Fill Role Element    combobox    Unit    Battalion 1/1    within=${mv}
    Click Role Element    option    /TEST Battalion 1\\/1/    within=${mv}
    ${from}=    Wait For Role Element    textbox    From    within=${mv}
    Wait Until Keyword Succeeds    15s    250ms    Field Should Not Be Empty    ${from}
    # a place that isn't in the plan is caught on the field, in plain words
    Fill Role Element    combobox    To    Atlantis    within=${mv}
    ${why}=    Labelled Control    ${mv}    Why
    Fill Field    ${why}    Displace forward to support Phase II
    Click Role Element    button    Add move    within=${mv}
    Scope Text Should Match    ${mv}    No place called “Atlantis”
    Fill Role Element    combobox    To    Langsa    within=${mv}
    Click Role Element    option    /Langsa/    within=${mv}
    Click Role Element    button    Add move    within=${mv}
    Fops Text Should Match    ${PANEL} [data-slot="fops-add-move-done"]    TEST Battalion 1/1 → Langsa .* Added to the timeline\\.
    Scope Should Show Text    ${PLANNED_MOVES}    Planned moves · 1
    Scope Should Show Text    ${PLANNED_MOVES}    Why: Displace forward to support Phase II
    # Edit changes the same move; Remove takes it away (all in the page)
    Click Role Element    button    /^Edit move: TEST Battalion 1\\/1/    within=${PLANNED_MOVES}
    ${why}=    Labelled Control    ${mv}    Why
    Fill Field    ${why}    Displace forward for Phase II
    Click Role Element    button    Save change    within=${mv}
    Scope Should Show Text    ${PLANNED_MOVES}    Why: Displace forward for Phase II
    Scope Should Show Text    ${PLANNED_MOVES}    Planned moves · 1
    Fops No Sideways Scroll    1
    Click Role Element    button    /^Remove move: TEST Battalion 1\\/1/    within=${PLANNED_MOVES}
    Scope Should Show Text    ${PLANNED_MOVES}    Planned moves · 0
    # Assume: each planning factor says whether it is in the solve
    Open Fops Step    assume
    Scope Text Should Match    ${PANEL}    in solve|Scales this item.s use|No item in this scenario is driven by this factor
    ...    timeout=20s
    # Supplies: usable stock vs required, Fill shortfall pre-fills Add or correct supply
    Open Fops Step    supplies
    Scope Should Show Text    ${PANEL}    Usable stock vs required over the horizon
    Scope Should Show Text    ${PANEL}    Add or correct supply
    Scope Should Show Text    ${PANEL}    Safety stock by class
    Scope Should Show Text    ${PANEL}    Supply classes not in the sources
    ${fills}=    Count Role Elements    button    Fill shortfall…    within=${PANEL}
    IF    ${fills} > 0
        ${last}=    Evaluate    ${fills} - 1
        Click Role Element    button    Fill shortfall…    within=${PANEL}    index=${last}
        Fops Count Matching Should Be    ${PANEL} [data-slot="fops-fill-shortfall-done"]
        ...    ^Filled in below: .+ · press Add to plan$    1
        ${add}=    Wait For Role Element    button    Add to plan    within=${PANEL}
        Element Should Be Focused    ${add}
        Element Should Be In Viewport    ${add}    Add to plan    full=${False}
        # GLADM bug (local feedback #11): the focused button lands under the page's sticky footer; centered to click it.
        Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${add}
        Click Element    ${add}
        Scope Text Should Match    ${PANEL}    SUP-|Cover the .* shortfall
    END
    # a safety-stock value set without a pointer or key release is kept
    ${slider}=    Fops Element
    ...    ${PANEL} input[type="range"][aria-label^="Class "][aria-label$=" safety stock"], ${PANEL} [role="slider"][aria-label^="Class "][aria-label$=" safety stock"]
    ${label}=    Get Element Attribute    ${slider}    aria-label
    ${class}=    Evaluate    re.sub(r'^Class (.*) safety stock$', r'\\1', $label)    modules=re
    Set Slider Value    ${slider}    120
    Fops No Sideways Scroll    1
    # Validate: his step, with Accept proposal for the validator's supply proposal
    Open Fops Step    validate
    Scope Text Should Match    ${PANEL}    READY TO SOLVE|BLOCKED|Not checked yet
    Fops No Sideways Scroll    1
    # Run: what this solve includes (Run is not pressed)
    Open Fops Step    run
    Scope Should Show Text    ${PANEL}    What this solve includes
    Scope Should Show Text    ${PANEL}    Class ${class} safety stock at 120%
    Fops No Sideways Scroll    1
    # Results: routes grouped by real class, force closure never "0 of 0", what is still not delivered
    Open Fops Step    results
    Verify Role Element Visible    button    /^All classes · \\d+ routes$/    within=${PANEL}
    Scope Should Not Show Text    ${PANEL}    Class \\? ·    regex=${True}
    Scope Text Should Match    ${PANEL}    \\d+ of [1-9]\\d* supplied
    Scope Text Should Match    ${PANEL}    not delivered on time|all delivered by the end|still not delivered at the end
    Scope Should Not Show Text    ${PANEL}    still open at the end
    Fops No Sideways Scroll    1
    Open Fops Step    coa
    Fops Text Should Match    ${PANEL} [data-slot="fops-coa-run"]    ^(Not run with these changes yet|Solved |The scenario's own run)
    # Decide: side by side, each from its own solve, with Decided by
    Open Fops Step    decide
    Scope Should Show Text    ${PANEL}    COAs side by side · each from its own solve
    ${by}=    Labelled Control    ${PANEL}    Decided by
    Fill Field    ${by}    LtCol Ames
    ${rationale}=    Labelled Control    ${PANEL}    Rationale
    Fill Field    ${rationale}    Shortest exposure; Class V covered by the fills
    IF    ${is_mock}
        # inside GLADM one press records it in GLADM too (a write: mock only), then Transition's checks
        Click Role Element    button    /^Record the decision( again)?$/    within=${PANEL}
        Scope Text Should Match    ${PANEL}    decided by LtCol Ames
        Fops No Sideways Scroll    1
        Open Fops Step    transition
        Scope Text Should Match    ${PANEL}    Commander's decision recorded \\(COA 1, LtCol Ames\\)
        Fops No Sideways Scroll    1
    END
    # Task organization: his Equipment Density List card; inside GLADM the way in is GLADM's Load an EDL
    Open Fops Step    org
    ${edl}=    Fops Item With Text    ${PANEL} .card    Equipment Density List
    Fops Should Be Shown    ${edl}
    Scope Text Should Match    ${edl}    Load it with GLADM’s
    Fops Count Should Be    input[type="file"]    0    within=${edl}
    Scope Text Should Match    ${edl}    In GLADM the file goes in through GLADM’s Load an EDL
    Fops No Sideways Scroll    1
    IF    not ${is_mock}
        # live stops here: saving the plan and loading and pinning the practice EDL are writes
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    # GLADM's Load an EDL on a test-data site: Use the practice EDL, then Load and pin
    ${equip}=    Set Variable    ${PANEL} [data-slot="fops-equipment"]
    ${needs_plan}=    Execute Javascript
    ...    const e = document.querySelector(arguments[0]); return !!e && /Save the plan/.test(e.textContent || '');
    ...    ARGUMENTS    ${equip}
    IF    ${needs_plan}    Fops Save Plan As    E2E Kip flows ${width}
    Click Role Element    button    /^Load (an|a newer) EDL$/    within=${equip}
    Click Role Element    button    Use the practice EDL    within=${equip}
    Fops Text Should Contain    ${equip} [data-slot="fops-equipment-edl-preview"]    58 of 58 rows read
    Fops Text Should Be    ${equip} [data-slot="fops-equipment-practice-used"]
    ...    Practice EDL chosen and checked: 58 of 58 rows read · press Load and pin
    Fops Text Should Be    ${equip} [data-slot="fops-equipment-file-chosen"]
    ...    Chosen: UNCLASSIFIED-PRACTICE-DATA-edl-summary.csv
    Fops No Sideways Scroll    1
    Click Role Element    button    Load and pin    within=${equip}
    Fops Text Should Contain    ${equip} [data-slot="fops-equipment-edl-pinned"]    Practice data

Field Should Not Be Empty
    [Arguments]    ${field}
    ${value}=    Field Value    ${field}
    Should Not Be Empty    ${value}

# ##############################################################################
# WP-06 Future ops, part 2 (tag wp-06; -wp-05 drops the suite's wp-05 tag)
# ##############################################################################
*** Variables ***
${MAP_PICK_HINT}           [data-slot="fops-map"] [data-slot="fops-map-pick"]
${MGRS}                    \\d{1,2}[C-X] [A-Z]{2} \\d{5} \\d{5}
${ADD_MOVE}                [data-slot="fops-side-panel"] [data-slot="fops-add-move"]
${ADD_ENEMY}               [data-slot="fops-side-panel"] [data-slot="fops-add-enemy"]
${SAVE_STATE}              [data-slot="fops-plan-bar"] [data-slot="fops-save-state"]
${PLANS_BUTTON}            [data-slot="fops-plan-bar"] [data-slot="fops-plans"]
${ALL_DATA}                [data-slot="fops-all-data"]
${APP_TILE}                [data-slot="app-tile"][data-app="fops"]
# fops-ring-visibility: open ground in the Aceh highlands (the radar's 150 km ring takes in Banda Aceh and Bireuen) and
# an artillery battalion ~60 km north-east of it
${RING_RADAR_GRID}         4.7, 96.2
${RING_ARTY_GRID}          4.95, 96.65
${EXERCISE_SEED}           localStorage.setItem('gladm.mock.logc2.exercise', 'iron-anvil');
${EMPTY_PLANS_SEED}        localStorage.setItem('gladm.mock.futureOps', 'empty');
${MIPVAL_DOWN_ONCE}        if (!sessionStorage.getItem('e2e.mipval.set')) { localStorage.setItem('gladm.mock.fops.mipval', 'down');
...                        sessionStorage.setItem('e2e.mipval.set', '1'); }
${LOGMIP_UNCHECKED_SEED}   localStorage.setItem('gladm.mock.fops.logmip', 'unchecked'); ${MIPVAL_DOWN_ONCE}
${LOGMIP_GLADM_SEED}       localStorage.setItem('gladm.mock.fops.logmip', 'gladm-check'); ${MIPVAL_DOWN_ONCE}
${NATIVE_PLAN}             STONE ANVIL sustainment plan
${G4_ROLES}                ["GENERALUSER","MEFG4MANAGER"]
${EVENT_MANAGER_ROLES}     ["GENERALUSER","EVENTMANAGER"]
${SUPPORT_ROLES}           ["GENERALUSER","SystemSupportPersonnel"]
${WR_STEPS}                Steps to build a war reserve plan
${WR_WORKSPACE}            [data-slot="wr-workspace"]
# Live backstop on War Reserve (its writes are under /war-reserve/assessments).
${WR_WRITES}               /war-reserve/

${SOLVE_REASON}            Saves a plan and runs (solves) a COA through GLADM's Plan the move (server-side records).
${PLAIN_RUN_REASON}        Needs the mock's GLADM scenario with no solve input (its dead ends) and ends with a solve (a server-side run).
${EXERCISE_REASON}         Needs the mock's March 2027 exercise (gladm.mock.logc2.exercise = iron-anvil) and starts a plan for it (a write).
${VALIDATE_REASON}         Needs the mock's LOGMIP input states and its input check switched off and on (gladm.mock.fops.logmip, gladm.mock.fops.mipval).
${PLANS_REASON}            Saves, names and reopens plans in GLADM (server-side writes) and reads the mock's practice plans.
${PRACTICE_PLAN_REASON}    Opens the mock's practice plan (STONE ANVIL sustainment plan, waiting for approval) from Your plans.
${EMPTY_REASON}            Needs the mock's unit with no plans (gladm.mock.futureOps = empty).
${DECISION_REASON}         Saves a plan, runs COA 1, records the decision and approves it as a second mock person (server-side writes).
${EQUIP_REASON}            Saves a plan, loads and pins an EDL, confirms a distribution and makes draft TMRs (server-side writes).
${NATIVE_WRITE_REASON}     Changes the practice STONE ANVIL plan (501) through the mock API and the page (COAs, runs, approvals: server-side writes).
${ROLE_REASON}             Needs another set of roles through the mock (gladm.mock.roles); live runs with the account's own roles.

*** Test Cases ***
# ==============================================================================
# fops-map-pick.spec.ts (owner 28 Nov: a click on GLADM's map chooses where)
# ==============================================================================
Add Enemy By A Click On The Map Then Place Here And Esc Cancels At 1440
    [Documentation]    Live: the radar is placed on TEST Task Force in the page (no plan open, nothing saved).
    [Tags]    wp-06    -wp-05    spec:fops-map-pick
    Check Map Pick Add Enemy    1440    900

Add Enemy By A Click On The Map Then Place Here And Esc Cancels At 768
    [Tags]    wp-06    -wp-05    spec:fops-map-pick
    Check Map Pick Add Enemy    768    1024

Add Enemy By A Click On The Map Then Place Here And Esc Cancels At 390
    [Tags]    wp-06    -wp-05    spec:fops-map-pick
    Check Map Pick Add Enemy    390    844

Add A Move Takes Unit From A Unit Symbol And To From Pick On The Map At 1440
    [Documentation]    Live: the move is added to TEST Task Force in the page (no plan open, nothing saved).
    [Tags]    wp-06    -wp-05    spec:fops-map-pick
    Check Map Pick Add Move    1440    900

Add A Move Takes Unit From A Unit Symbol And To From Pick On The Map At 768
    [Tags]    wp-06    -wp-05    spec:fops-map-pick
    Check Map Pick Add Move    768    1024

Add A Move Takes Unit From A Unit Symbol And To From Pick On The Map At 390
    [Tags]    wp-06    -wp-05    spec:fops-map-pick
    Check Map Pick Add Move    390    844

# ==============================================================================
# fops-name-handoff.spec.ts (walk 27 Nov: FN3, P3, FP3, FN4, FN5)
# ==============================================================================
A New Plan Is Named After TEST Task Force And The Hand-Off Waits For The Approved Decision At 1440
    [Tags]    wp-06    -wp-05    spec:fops-name-handoff    mock_only
    Require Mock Mode    ${PEOPLE_REASON}
    Check Name And Hand-Off    1440    900

A New Plan Is Named After TEST Task Force And The Hand-Off Waits For The Approved Decision At 390
    [Tags]    wp-06    -wp-05    spec:fops-name-handoff    mock_only
    Require Mock Mode    ${PEOPLE_REASON}
    Check Name And Hand-Off    390    844

# ==============================================================================
# fops-plain-run.spec.ts (Kip re-walk 27 Nov: FN2, S5, FN7, S7, C17)
# ==============================================================================
Validate And Run Say Why With No Solve Input And Run Is One Plain Button At 1440
    [Tags]    wp-06    -wp-05    spec:fops-plain-run    mock_only
    Require Mock Mode    ${PLAIN_RUN_REASON}
    Check Plain Validate And Run    1440    900

Validate And Run Say Why With No Solve Input And Run Is One Plain Button At 390
    [Tags]    wp-06    -wp-05    spec:fops-plain-run    mock_only
    Require Mock Mode    ${PLAIN_RUN_REASON}
    Check Plain Validate And Run    390    844

# ==============================================================================
# fops-plan-window.spec.ts (F1-F3: a plan on the exercise's own dates)
# ==============================================================================
A New Plan For A March 2027 Exercise Shows Its D-Day And Phases At 1440
    [Tags]    wp-06    -wp-05    spec:fops-plan-window    mock_only
    Require Mock Mode    ${EXERCISE_REASON}
    Check Exercise Plan Window    1440    900

A New Plan For A March 2027 Exercise Shows Its D-Day And Phases At 390
    [Tags]    wp-06    -wp-05    spec:fops-plan-window    mock_only
    Require Mock Mode    ${EXERCISE_REASON}
    Check Exercise Plan Window    390    844

With No Operation For The Exercise New Plan Starts One Waiting For The S-3 At 1440
    [Documentation]    Live: New plan's "A new operation" is filled in (its name, dates and D-Day, read back in words) and
    ...                left unstarted: Start the operation and the plan (a LogC2 operation and a plan) is mock only.
    [Tags]    wp-06    -wp-05    spec:fops-plan-window
    Check New Operation In New Plan    1440    900

With No Operation For The Exercise New Plan Starts One Waiting For The S-3 At 390
    [Tags]    wp-06    -wp-05    spec:fops-plan-window
    Check New Operation In New Plan    390    844

# ==============================================================================
# fops-polish.spec.ts (Kip re-walk 27 Nov: S13, S14, S16)
# ==============================================================================
Plan Tools Jump To Step The Map Toolbar Trip Units One D-Day And The Safety Stock Box At 1440
    [Documentation]    Live: Plan tools, Jump to step, the map toolbar, the D-Day words and the safety-stock box on TEST
    ...                Task Force in the page (no plan open); it stops before the plan is saved and COA 1 is run (the
    ...                linked toast, Results' D-Day and the trip units are mock only).
    [Tags]    wp-06    -wp-05    spec:fops-polish
    Check Polish    1440    900

Plan Tools Jump To Step The Map Toolbar Trip Units One D-Day And The Safety Stock Box At 768
    [Tags]    wp-06    -wp-05    spec:fops-polish
    Check Polish    768    1024

Plan Tools Jump To Step The Map Toolbar Trip Units One D-Day And The Safety Stock Box At 390
    [Tags]    wp-06    -wp-05    spec:fops-polish
    Check Polish    390    844

# ==============================================================================
# fops-results-csv.spec.ts and fops-results-pdf.spec.ts (FOPS-040, 041)
# ==============================================================================
Results Downloads A Solved COA's Results As A Stamped CSV At 1440
    [Tags]    wp-06    -wp-05    spec:fops-results-csv    mock_only
    Require Mock Mode    ${EXPORT_REASON}
    Check Results CSV

Results Downloads A Solved COA's Brief As A PDF Next To The CSV At 1440
    [Tags]    wp-06    -wp-05    spec:fops-results-pdf    mock_only
    Require Mock Mode    ${EXPORT_REASON}
    Check Results PDF

# ==============================================================================
# fops-ring-visibility.spec.ts (owner 28 Nov; the RING_BEFORE picture run is not ported)
# ==============================================================================
Detection And Threat Rings Light Normal And Strong On The Map And Satellite At 1440
    [Documentation]    Live: a radar and an artillery battalion placed on TEST Task Force in the page (no plan open); the
    ...                ring strength is kept in the browser (a new profile each test).
    [Tags]    wp-06    -wp-05    spec:fops-ring-visibility
    Check Ring Visibility    1440    900

Detection And Threat Rings Light Normal And Strong On The Map And Satellite At 390
    [Tags]    wp-06    -wp-05    spec:fops-ring-visibility
    Check Ring Visibility    390    844

# ==============================================================================
# fops-small-1127.spec.ts (Kip re-walk 27 Nov evening: P4, P5, N5, N6)
# ==============================================================================
The Scenario's Whole Name A Phone Opens On The Step And Leaves At Is A DTG At 1440
    [Documentation]    Live: the radar is placed on TEST Task Force in the page and its Leaves at typed (nothing saved).
    [Tags]    wp-06    -wp-05    spec:fops-small-1127
    Check Scenario Name Step And Leaves At DTG    1440    900

The Scenario's Whole Name A Phone Opens On The Step And Leaves At Is A DTG At 390
    [Tags]    wp-06    -wp-05    spec:fops-small-1127
    Check Scenario Name Step And Leaves At DTG    390    844

War Reserve Review Before The Run Marks Run Plan Not Delivery At 1440
    [Documentation]    Live: the first war reserve plan on the account's list (mock: steel-reserve-27), opened on Review
    ...                and then on Sourcing (pages only; War Reserve writes blocked).
    [Tags]    wp-06    -wp-05    spec:fops-small-1127    needs-review
    Check War Reserve Review Marks Run Plan    1440    900

War Reserve Review Before The Run Marks Run Plan Not Delivery At 390
    [Tags]    wp-06    -wp-05    spec:fops-small-1127    needs-review
    Check War Reserve Review Marks Run Plan    390    844

# ==============================================================================
# fops-walk-fixes.spec.ts (walk 26 Nov: B3, C1; TEST Task Force's packaged solve, no run)
# ==============================================================================
The War Game Shows The Solved Trips And Results Names The Failing Item At 1440
    [Documentation]    Live: TEST Task Force picked in the Scenario list and its packaged results read (no run); the
    ...                package's figures (Class V short, 32 trips) are checked in mock mode only.
    [Tags]    wp-06    -wp-05    spec:fops-walk-fixes
    Check War Game Trips And Failing Item

# ==============================================================================
# fops-wide-panel.spec.ts (owner 27 Nov: a wider side panel)
# ==============================================================================
The Side Panel Widens By Drag And Keys Expands Restores And Is Remembered At 1440
    [Documentation]    Live: the width is kept in the browser (a new profile each test, so it starts at 416 px).
    [Tags]    wp-06    -wp-05    spec:fops-wide-panel
    Check Wider Side Panel

The Side Panel Switch Keeps Each Step Name And Its Icon Inside Also At The Narrowest Width At 1440
    [Documentation]    fops-wide-panel.spec.ts (dev fb #50, Dec 2026): on a long step name (Task organization) the
    ...                switch's icon was squeezed out and the name could run past the switch's border. Each segment keeps
    ...                its 16 px icon and its whole name at 416 px and at the narrowest, 352 px (Right on the edge until
    ...                the width stops falling). Live: the width is kept in the browser only.
    [Tags]    wp-17    spec:fops-wide-panel
    Check Side Panel Switch Fits

The Side Panel Expands Full Screen And Close Brings It Back At 768
    [Tags]    wp-06    -wp-05    spec:fops-wide-panel
    Check Side Panel Full Screen    768    1024

The Side Panel Expands Full Screen And Close Brings It Back At 390
    [Tags]    wp-06    -wp-05    spec:fops-wide-panel
    Check Side Panel Full Screen    390    844

# ==============================================================================
# fops-workspace.spec.ts (Kip's planner in GLADM's frame; the three picture-only tests are not ported)
# ==============================================================================
Future Ops Steps Through Problem Framing And Runs With Only GLADM Chrome At 1440
    [Documentation]    Live: Looks good, Back and All data walked on the account's own scenario, then TEST Task Force's
    ...                Run step read; it stops before COA 1 is run (mock only).
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check Workspace Walk

Validate On GLADM's Scenario Says An Unchecked Input And Checks It On The Step At 1440
    [Tags]    wp-06    -wp-05    spec:fops-workspace    mock_only
    Require Mock Mode    ${VALIDATE_REASON}
    Check Validate Unchecked Input

Validate On GLADM's Scenario Names The Server's Build Check And Checks Again At 1440
    [Tags]    wp-06    -wp-05    spec:fops-workspace    mock_only
    Require Mock Mode    ${VALIDATE_REASON}
    Check Validate Build Check

On GLADM's Map A Rectangle Is Drawn Then Resized By A Corner And Moved By Its Edge At 1440
    [Documentation]    Live: the drawing stays in the page (no plan open); each change is undone.
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check Draw Resize And Move

On GLADM's Map One Finger On A Drawing's Handle Resizes It At 1440
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check Touch Resize

On GLADM's Timeline A Long Press Opens Kip's Event Editor At 1440
    [Documentation]    Live: the Add event editor is opened, nothing is added.
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check Timeline Long Press

A Plan Is Saved Changed Kept As A Revision And Opened Again At 1440
    [Tags]    wp-06    -wp-05    spec:fops-workspace    mock_only
    Require Mock Mode    ${PLANS_REASON}
    Check Save Change Revision Reopen    1440    900

A Plan Is Saved Changed Kept As A Revision And Opened Again At 390
    [Tags]    wp-06    -wp-05    spec:fops-workspace    mock_only
    Require Mock Mode    ${PLANS_REASON}
    Check Save Change Revision Reopen    390    844

New Plan Starts A Plan Named After The Operation And Linked To It At 1440
    [Tags]    wp-06    -wp-05    spec:fops-workspace    mock_only
    Require Mock Mode    ${PLANS_REASON}
    Check New Plan For The Operation

Coming Back Opens The Plan Worked On Last Not A New Draft At 1440
    [Tags]    wp-06    -wp-05    spec:fops-workspace    mock_only
    Require Mock Mode    ${PRACTICE_PLAN_REASON}
    Check Coming Back Opens The Last Plan    1440    900

Coming Back Opens The Plan Worked On Last Not A New Draft At 390
    [Tags]    wp-06    -wp-05    spec:fops-workspace    mock_only
    Require Mock Mode    ${PRACTICE_PLAN_REASON}
    Check Coming Back Opens The Last Plan    390    844

An Approver Sees On The Apps Page That A Plan Waits For Them At 1440
    [Documentation]    Live: the account's own Apps page; skips when nothing waits for its approval.
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check Approver Apps Tile    1440    900

An Approver Sees On The Apps Page That A Plan Waits For Them At 390
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check Approver Apps Tile    390    844

An Approver Sees What Waits For Them First At 1440
    [Documentation]    Live: what waits for the account is read, not opened; skips when nothing waits.
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check Approver Sees What Waits    1440    900

An Approver Sees What Waits For Them First At 390
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check Approver Sees What Waits    390    844

An Empty Plan List Says Why At 1440
    [Tags]    wp-06    -wp-05    spec:fops-workspace    mock_only
    Require Mock Mode    ${EMPTY_REASON}
    Check Empty Plan List    1440    900

An Empty Plan List Says Why At 390
    [Tags]    wp-06    -wp-05    spec:fops-workspace    mock_only
    Require Mock Mode    ${EMPTY_REASON}
    Check Empty Plan List    390    844

Nothing Is Sent On Before The Decision Is Approved At 1440
    [Documentation]    Live: Movement's card asks for the plan to be saved first (no plan open); saving it and reading
    ...                the unsaved decision and hand-off are mock only.
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check Nothing Sent Before Approval

Kip's Decision Is Recorded In GLADM And A Second Person Approves At 1440
    [Tags]    wp-06    -wp-05    spec:fops-workspace    mock_only
    Require Mock Mode    ${DECISION_REASON}
    Check Decision Recorded And Approved

Gunny Docks In The Planning Window And Is Told The Step And COA At 1440
    [Documentation]    Live: Gunny docked beside Kip's draft and then beside Maneuver; it stops before a question is
    ...                asked (the answer and the question sent are mock only).
    [Tags]    wp-06    -wp-05    spec:fops-workspace    needs-review
    Check Gunny Docked

Kip's Foundation Questions T/O And T/E And The Unit Calculators On GLADM's Scenario At 1440
    [Documentation]    Live: the account's own scenario; "Run for N units" runs GLADM's supply calculators, which work the
    ...                figures out and save nothing. The practice unit's names and figures are checked in mock mode only.
    [Tags]    wp-06    -wp-05    spec:fops-workspace    needs-review
    Check Foundation Questions And Unit Calculators

Equipment Fill On Task Org From The EDL To Draft TMRs At 1440
    [Tags]    wp-06    -wp-05    spec:fops-workspace    mock_only
    Require Mock Mode    ${EQUIP_REASON}
    Check Equipment Fill

One GLADM Page With No Inner Scroll And All Data In The Page At 1440x900
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check One GLADM Page    1440    900

One GLADM Page With No Inner Scroll And All Data In The Page At 1366x768
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check One GLADM Page    1366    768

One GLADM Page With No Inner Scroll And All Data In The Page At 768x1024
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check One GLADM Page    768    1024

One GLADM Page With No Inner Scroll And All Data In The Page At 390x844
    [Tags]    wp-06    -wp-05    spec:fops-workspace
    Check One GLADM Page    390    844

# ==============================================================================
# future-ops.spec.ts (GLADM's native Future ops, journey J71)
# ==============================================================================
An S-4 Starts A Plan From The Operation And Walks Its Steps At 1440
    [Documentation]    Live: the Apps tile, the plans and the New plan form are read (axe, no sideways scroll); it stops
    ...                before Start planning (a new plan) and the step state is saved (mock only).
    [Tags]    wp-06    -wp-05    spec:future-ops
    Check Native Start A Plan    1440    900

An S-4 Starts A Plan From The Operation And Walks Its Steps At 768
    [Tags]    wp-06    -wp-05    spec:future-ops
    Check Native Start A Plan    768    1024

An S-4 Starts A Plan From The Operation And Walks Its Steps At 390
    [Tags]    wp-06    -wp-05    spec:future-ops
    Check Native Start A Plan    390    844

A Planner Saves A Revision Opens An Old One Read-Only And Restores It At 1440
    [Tags]    wp-06    -wp-05    spec:future-ops    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Native Revisions    1440    900

A Planner Saves A Revision Opens An Old One Read-Only And Restores It At 768
    [Tags]    wp-06    -wp-05    spec:future-ops    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Native Revisions    768    1024

A Planner Saves A Revision Opens An Old One Read-Only And Restores It At 390
    [Tags]    wp-06    -wp-05    spec:future-ops    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Native Revisions    390    844

No Future Ops Without A Planning Role At 1440
    [Tags]    wp-06    -wp-05    spec:future-ops
    Require Mock Or Local    ${ROLE_REASON}
    Check No Future Ops For An Event Manager    1440    900

No Future Ops Without A Planning Role At 768
    [Tags]    wp-06    -wp-05    spec:future-ops
    Require Mock Or Local    ${ROLE_REASON}
    Check No Future Ops For An Event Manager    768    1024

No Future Ops Without A Planning Role At 390
    [Tags]    wp-06    -wp-05    spec:future-ops
    Require Mock Or Local    ${ROLE_REASON}
    Check No Future Ops For An Event Manager    390    844

# ==============================================================================
# future-ops-approve.spec.ts (slice 6)
# ==============================================================================
A G-4 Approves A Step And The Decision And A Later Change Puts Them Out Of Date At 1440
    [Tags]    wp-06    -wp-05    spec:future-ops-approve    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check G-4 Approves Step And Decision    1440    900

A G-4 Approves A Step And The Decision And A Later Change Puts Them Out Of Date At 768
    [Tags]    wp-06    -wp-05    spec:future-ops-approve    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check G-4 Approves Step And Decision    768    1024

A G-4 Approves A Step And The Decision And A Later Change Puts Them Out Of Date At 390
    [Tags]    wp-06    -wp-05    spec:future-ops-approve    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check G-4 Approves Step And Decision    390    844

After A New Solve Of The Recommended COA Nobody Approves Until It Is Recommended Again At 1440
    [Tags]    wp-06    -wp-05    spec:future-ops-approve    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Recommend Again Before Approval    1440    900

After A New Solve Of The Recommended COA Nobody Approves Until It Is Recommended Again At 768
    [Tags]    wp-06    -wp-05    spec:future-ops-approve    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Recommend Again Before Approval    768    1024

After A New Solve Of The Recommended COA Nobody Approves Until It Is Recommended Again At 390
    [Tags]    wp-06    -wp-05    spec:future-ops-approve    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Recommend Again Before Approval    390    844

# ==============================================================================
# future-ops-archive.spec.ts
# ==============================================================================
An S-4 Archives A Plan Finds It Under Show Archived And Brings It Back At 1440
    [Tags]    wp-06    -wp-05    spec:future-ops-archive    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Native Archive And Bring Back    1440    900

An S-4 Archives A Plan Finds It Under Show Archived And Brings It Back At 768
    [Tags]    wp-06    -wp-05    spec:future-ops-archive    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Native Archive And Bring Back    768    1024

An S-4 Archives A Plan Finds It Under Show Archived And Brings It Back At 390
    [Tags]    wp-06    -wp-05    spec:future-ops-archive    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Native Archive And Bring Back    390    844

# ==============================================================================
# future-ops-calculated-demand.spec.ts
# ==============================================================================
An S-4 Reads What The Force Needs With The Working And Puts It In The Plan At 1440
    [Documentation]    Live: the first plan on the account's list; the demand and one unit's working are read; the
    ...                climate change and Put in the plan (a saved estimate) are mock only.
    [Tags]    wp-06    -wp-05    spec:future-ops-calculated-demand
    Check Calculated Demand    1440    900

An S-4 Reads What The Force Needs With The Working And Puts It In The Plan At 768
    [Tags]    wp-06    -wp-05    spec:future-ops-calculated-demand
    Check Calculated Demand    768    1024

An S-4 Reads What The Force Needs With The Working And Puts It In The Plan At 390
    [Tags]    wp-06    -wp-05    spec:future-ops-calculated-demand
    Check Calculated Demand    390    844

# ==============================================================================
# future-ops-coas.spec.ts (slice 3)
# ==============================================================================
An S-4 Adds And Copies A COA Then Solves It In Plan The Move And Sees The Result At 1440
    [Documentation]    Live: the first plan's COA board is read; adding, copying and solving a COA are mock only.
    [Tags]    wp-06    -wp-05    spec:future-ops-coas
    Check Native COAs    1440    900

An S-4 Adds And Copies A COA Then Solves It In Plan The Move And Sees The Result At 768
    [Tags]    wp-06    -wp-05    spec:future-ops-coas
    Check Native COAs    768    1024

An S-4 Adds And Copies A COA Then Solves It In Plan The Move And Sees The Result At 390
    [Tags]    wp-06    -wp-05    spec:future-ops-coas
    Check Native COAs    390    844

# ==============================================================================
# future-ops-decide.spec.ts (slice 5)
# ==============================================================================
An S-4 Compares Two Solved COAs And Records A Recommendation At 1440
    [Tags]    wp-06    -wp-05    spec:future-ops-decide    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Native Compare And Recommend    1440    900

An S-4 Compares Two Solved COAs And Records A Recommendation At 768
    [Tags]    wp-06    -wp-05    spec:future-ops-decide    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Native Compare And Recommend    768    1024

An S-4 Compares Two Solved COAs And Records A Recommendation At 390
    [Tags]    wp-06    -wp-05    spec:future-ops-decide    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Native Compare And Recommend    390    844

# ==============================================================================
# future-ops-force.spec.ts (slice 8)
# ==============================================================================
An S-4 Reads The Force By Phase Assumes 2/92 Attached And Keeps It With The Plan At 1440
    [Documentation]    Live: the first plan's force board is read; the assumption and Keep are mock only.
    [Tags]    wp-06    -wp-05    spec:future-ops-force
    Check Native Force    1440    900

An S-4 Reads The Force By Phase Assumes 2/92 Attached And Keeps It With The Plan At 768
    [Tags]    wp-06    -wp-05    spec:future-ops-force
    Check Native Force    768    1024

An S-4 Reads The Force By Phase Assumes 2/92 Attached And Keeps It With The Plan At 390
    [Tags]    wp-06    -wp-05    spec:future-ops-force
    Check Native Force    390    844

# ==============================================================================
# future-ops-framing.spec.ts (slice 2)
# ==============================================================================
An S-4 Checks The Data Keeps The Gaps And Saves The Mission And Assumptions At 1440
    [Documentation]    Live: the first plan's data check is read; Keep these gaps and the saved assumptions are mock only.
    [Tags]    wp-06    -wp-05    spec:future-ops-framing
    Check Native Problem Framing    1440    900

An S-4 Checks The Data Keeps The Gaps And Saves The Mission And Assumptions At 768
    [Tags]    wp-06    -wp-05    spec:future-ops-framing
    Check Native Problem Framing    768    1024

An S-4 Checks The Data Keeps The Gaps And Saves The Mission And Assumptions At 390
    [Tags]    wp-06    -wp-05    spec:future-ops-framing
    Check Native Problem Framing    390    844

# ==============================================================================
# future-ops-transition.spec.ts (slice 13; the second test runs once, at 1440)
# ==============================================================================
An S-4 Hands The Approved COA To Execution And Execution Shows The Missions At 1440
    [Tags]    wp-06    -wp-05    spec:future-ops-transition    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Hand Over To Execution    1440    900

An S-4 Hands The Approved COA To Execution And Execution Shows The Missions At 768
    [Tags]    wp-06    -wp-05    spec:future-ops-transition    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Hand Over To Execution    768    1024

An S-4 Hands The Approved COA To Execution And Execution Shows The Missions At 390
    [Tags]    wp-06    -wp-05    spec:future-ops-transition    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON}
    Check Hand Over To Execution    390    844

Recommended Not Approved Nobody Hands It Over And System Support Cannot Approve At 1440
    [Tags]    wp-06    -wp-05    spec:future-ops-transition    mock_only
    Require Mock Mode    ${NATIVE_WRITE_REASON} ${ROLE_REASON}
    Check Recommended Not Approved

*** Keywords ***
# ==============================================================================
# WP-06 · fops-map-pick
# ==============================================================================
Check Map Pick Add Enemy
    [Documentation]    Add enemy: once a type is picked a click on the map puts a pending pin with Place here (on a phone
    ...                the form is a sheet, so Tap the map to place closes it first); Esc cancels. Switch to G-2 first.
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    page_js=${FOPS_MAPS_HOOK_JS}
    Open Fops Step    red
    ${prompt}=    Set Variable    ${PANEL} [data-slot="fops-red-switch-g2"]
    Fops Should Be Shown    ${prompt}
    Fops Text Should Contain    ${prompt}    Red forces are the G-2's. Switch to G-2 to add, place or move them
    Click Role Element    button    Switch to G-2    within=${prompt}
    Fops Count Should Be    ${prompt}    0
    ${count0}=    Fops Count    ${RED_ROWS}
    ${phone}=    Fops Is Phone Size
    ${form}=    Fops Add Enemy Form
    Fops Pick Enemy Type    ${form}    radar    /Radar, early warning/
    ${status}=    Set Variable    ${PANEL} [data-slot="fops-pick-status-enemy"]
    Fops Attribute Should Be    ${status}    role    status
    IF    ${phone}
        # the sheet covers the map: its button closes it and brings the map into view
        Click Role Element    button    Tap the map to place    within=${ADD_ENEMY}
    ELSE
        # no button first: the map is ready once the type is picked
        Fops Should Be Shown    ${ADD_ENEMY} [data-slot="fops-enemy-map-ready"]
    END
    Fops Text Should Contain    ${status}    Click the map to choose where the EW radar is. Esc cancels.
    Show Fops Map
    Fops Text Should Contain    ${MAP_PICK_HINT}    Click the map to choose where the EW radar is
    # a click: a pending pin, nothing placed yet
    ${at}=    Fops Map Point    ground
    Mouse Click At Point    ${at}[x]    ${at}[y]
    Fops Text Should Match    ${MAP_PICK_HINT}    EW radar at ${MGRS}\\. Place here
    Verify Role Element Visible    button    Place here    within=${MAP_PICK_HINT}
    Fops Count Should Be    ${RED_ROWS}    ${count0}
    Fops No Sideways Scroll    1
    Click Role Element    button    Place here    within=${MAP_PICK_HINT}
    ${placed}=    Evaluate    ${count0} + 1
    Fops Count Should Be    ${RED_ROWS}    ${placed}
    Fops Count Should Be    ${MAP_PICK_HINT}    0
    Fops Should Be Shown    ${ENEMY_EDITOR}
    Fops Text Should Contain    ${ENEMY_EDITOR}    Radar, early warning
    # again, then Esc: no pin, nothing placed
    IF    ${phone}    Click Role Element    button    ＋ Add enemy    within=${PANEL}
    Click Role Element    button    Tap the map to place    within=${ADD_ENEMY}
    Show Fops Map
    ${at}=    Fops Map Point    ground
    Mouse Click At Point    ${at}[x]    ${at}[y]
    Verify Role Element Visible    button    Place here    within=${MAP_PICK_HINT}
    Press Key Combo    Escape
    Fops Count Should Be    ${MAP_PICK_HINT}    0
    Fops Count Should Be    ${RED_ROWS}    ${placed}
    Live Fops Writes Should Not Have Been Tried

Check Map Pick Add Move
    [Documentation]    Add a move: a unit's symbol clicked on the map fills Unit; Pick on the map beside To: open ground
    ...                gives the grid, a place's symbol the place; Use this point fills To; Cancel leaves To as it was.
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    page_js=${FOPS_MAPS_HOOK_JS}
    Open Fops Step    maneuver
    Click Role Element    button    Switch to G-3    within=${ADD_MOVE}
    Move Field Should Match    /^Unit/    ^$
    # a unit's symbol on the map fills Unit
    Show Fops Map
    ${u}=    Fops Map Point    unit
    Mouse Click At Point    ${u}[x]    ${u}[y]
    Move Field Should Match    /^Unit/    .
    Fops Text Should Match    ${ADD_MOVE} [data-slot="fops-move-from-map"]    ^Unit: .+, from the map\\.$
    # The click also opens the unit's projection card; on a phone it lies over the form: closed as a person would.
    Close Fops Projection Card
    # Pick on the map, open ground: the grid; Use this point fills To
    Click Role Element    button    Pick on the map    within=${ADD_MOVE}
    Fops Text Should Contain    ${ADD_MOVE} [data-slot="fops-pick-status-moveTo"]    Click the map to choose where the unit goes
    ${pressed}=    Get Role Element Attribute    button    Stop picking    aria-pressed    within=${ADD_MOVE}
    Should Be Equal    ${pressed}    true
    Show Fops Map
    ${g}=    Fops Map Point    ground
    Mouse Click At Point    ${g}[x]    ${g}[y]
    Fops Text Should Match    ${MAP_PICK_HINT}    To: ${MGRS} \\(grid\\)\\. Use this point
    Fops No Sideways Scroll    1
    Click Role Element    button    Use this point    within=${MAP_PICK_HINT}
    Move Field Should Match    /^To/    ^${MGRS}$
    ${grid}=    Move Field Value    /^To/
    Fops Text Should Contain    ${ADD_MOVE} [data-slot="fops-move-from-map"]    To: ${grid}, from the map.
    # a place's symbol: the place, not a grid; Cancel leaves To as it was
    Click Role Element    button    Pick on the map    within=${ADD_MOVE}
    Show Fops Map
    ${p}=    Fops Map Point    place
    Mouse Click At Point    ${p}[x]    ${p}[y]
    Fops Text Should Match    ${MAP_PICK_HINT}    ^To: [^(]+.*\\. Use this point
    Fops Text Should Not Contain    ${MAP_PICK_HINT}    (grid)
    Click Role Element    button    Cancel    exact=${True}    within=${MAP_PICK_HINT}
    Fops Count Should Be    ${MAP_PICK_HINT}    0
    Move Field Should Match    /^To/    ^${grid}$
    # Add move: the picked grid, through the same checks as typing
    Click Role Element    button    Add move    within=${ADD_MOVE}
    Fops Text Should Contain    ${ADD_MOVE} [data-slot="fops-add-move-done"]    → Grid ${grid} from
    Fops Text Should Contain    ${ADD_MOVE} [data-slot="fops-planned-moves"]    Planned moves · 1
    Live Fops Writes Should Not Have Been Tried

Move Field Value
    [Documentation]    The value of Add a move's Unit or To box (read afresh: the card re-renders).
    [Arguments]    ${name}
    ${box}=    Wait For Role Element    combobox    ${name}    within=${ADD_MOVE}
    ${value}=    Field Value    ${box}
    RETURN    ${value}

Move Field Should Match
    [Arguments]    ${name}    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Move Field Matches    ${name}    ${pattern}

Move Field Matches
    [Arguments]    ${name}    ${pattern}
    ${value}=    Move Field Value    ${name}
    Should Match Regexp    ${value}    ${pattern}

# ==============================================================================
# WP-06 · fops-name-handoff (mock only)
# ==============================================================================
Check Name And Hand-Off
    [Documentation]    New plan on TEST Task Force is named after the scenario; the Transition card reads the plan's
    ...                approval, stays off until then and says why; a second press asks (two mock people).
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    roles=${NONE}    seed_js=${PLANNER_SEED}    step=gunny
    # New plan: TEST Task Force has no LogC2 operation of its own, so none is picked and the name follows the scenario
    ${dialog}=    Fops New Plan Dialog
    ${operation}=    Labelled Control    ${dialog}    Operation
    Field Value Should Be    ${operation}    none
    ${options}=    Execute Javascript
    ...    return [...arguments[0].options].map(function (o) { return (o.textContent || '').replace(/\\s+/g, ' ').trim(); });
    ...    ARGUMENTS    ${operation}
    Should Be Equal    ${options}[0]    None: plan TEST Task Force on its own
    ${all}=    Catenate    SEPARATOR=|    @{options}
    Should Contain    ${all}    Operation STONE ANVIL
    Name Placeholder Should Be    ${dialog}    TEST Task Force plan
    Click Role Element    button    Start the plan    within=${dialog}
    Scope Should Show Text    body    Saved as TEST Task Force plan
    # the save line names the person from the first save on
    Fops Text Should Contain    ${SAVE_STATE}    by LCpl Diaz
    Close Fops Plan Tools
    # Transition before any decision: the hand-off is off and says why
    Open Fops Step    transition
    Fops Text Should Be    ${OUTPUTS} [data-slot="fops-outputs-decision"]    No approved COA decision yet.
    Fops Should Be Enabled    ${HANDOFF}    ${False}
    Fops Text Should Contain    ${OUTPUTS} [data-slot="fops-handoff-why"]    Record the commander's decision on Decide first.
    # the planner solves COA 1 and records the decision: still not approved, still off
    Open Fops Step    run
    Fops Run COA
    Scope Text Should Match    body    ${LINKED}    timeout=90s
    Open Fops Step    decide
    Record The Decision    Closes on time with no lift gaps
    Fops Text Should Contain    ${PANEL} [data-slot="fops-decide-done"]
    ...    Ask your G-4 manager or unit supervisor to open Future ops › Compare and decide on this plan and approve COA 1.
    Fops Count Should Be    ${PANEL} [data-slot="fops-decide-delta"]    0
    Scope Should Not Show Text    ${PANEL}    — low · at|short none    regex=${True}
    Open Fops Step    transition
    Fops Text Should Be    ${OUTPUTS} [data-slot="fops-outputs-decision"]    COA 1 is the planners' decision, not approved yet.
    Fops Text Should Contain    ${OUTPUTS} [data-slot="fops-outputs-reason"]
    ...    The road moves wait for the commander's decision to be approved
    Fops Should Be Enabled    ${HANDOFF}    ${False}
    Fops Text Should Contain    ${OUTPUTS} [data-slot="fops-handoff-why"]
    ...    Waiting for approval of COA 1 by a G-4 manager or the unit supervisor. Once approved, this hands its
    Fops No Sideways Scroll    0
    # a second person approves on Decide; then the planner again: the card reads that approval
    Approve The Decision
    Open Fops Step    transition
    Fops Text Should Match    ${OUTPUTS} [data-slot="fops-outputs-decision"]
    ...    ^Decided COA: COA 1 \\(approved by Capt Moreno \\(MEF G-4\\),\\s
    # nothing goes to current operations before the plan is marked ready for transition
    Fops Should Be Enabled    ${HANDOFF}    ${False}
    Fops Text Should Contain    ${OUTPUTS} [data-slot="fops-transition-not-sent"]    Mark the plan ready
    ${risk}=    Run Keyword And Return Status    Verify Role Element Visible    textbox    Risk statement    within=${PANEL}
    ...    timeout=3
    IF    ${risk}
        Fill Role Element    textbox    Risk statement    Class V short for 24 h; resupply by air    within=${PANEL}
    END
    Click Role Element    button    /mark ready for transition$/i    within=${PANEL}
    Fops Should Be Enabled    ${HANDOFF}
    # one press: a preview first; the plan has no LogC2 operation, so the FRAGORD can't go yet
    Fops Click    ${HANDOFF}
    ${first}=    Wait For Role Element    dialog    Hand over to current ops
    ${frago}=    Fops Child    ${first}    li[data-kind="frago"]
    Fops Attribute Should Be    ${frago}    data-state    blocked
    Click Role Element    button    Hand over    exact=${True}    within=${first}
    Scope Should Show Text    body    Handed over to current ops.
    Fops Text Should Contain    ${OUTPUTS} [data-slot="fops-handoff-sent"]    Already handed over
    Scope Should Show Text    ${OUTPUTS}    Sent so far (2)
    # (the toast gone first, so it doesn't cover the question on a phone)
    Dismiss Sonner Notifications
    Fops Click    ${HANDOFF}
    ${again}=    Wait For Role Element    dialog    Send again?
    Fops Count Should Be    [data-slot="fops-handoff-again-sent"] li    1    within=${again}
    ${sent}=    Fops Child    ${again}    [data-slot="fops-handoff-again-sent"]
    Fops Text Should Contain    ${sent}    LCpl Diaz
    # the same decision again: nothing new to send
    ${road}=    Fops Child    ${again}    li[data-kind="road"]
    Fops Attribute Should Be    ${road}    data-state    sent
    ${nothing}=    Fops Child    ${again}    [data-slot="fops-handover-nothing"]
    Fops Text Should Contain    ${nothing}    Nothing new to send
    ${send}=    Wait For Role Element    button    Send again    exact=${True}    within=${again}
    Fops Should Be Enabled    ${send}    ${False}
    Click Role Element    button    Cancel    exact=${True}    within=${again}
    Role Should Be Gone    dialog    Send again?
    Scope Should Show Text    ${OUTPUTS}    Sent so far (2)
    Fops No Sideways Scroll    0
    Open Fops Step    execute
    Fops Text Should Contain    ${PANEL} [data-slot="fops-outputs-execution"]    Missions: 2 planned

Name Placeholder Should Be
    [Documentation]    The New plan dialog's Name box shows this placeholder (it follows the operation picked).
    [Arguments]    ${dialog}    ${expected}
    Wait Until Keyword Succeeds    15s    250ms    Name Placeholder Is    ${dialog}    ${expected}

Name Placeholder Is
    [Arguments]    ${dialog}    ${expected}
    ${placeholder}=    Get Role Element Attribute    textbox    Name    placeholder    exact=${True}    within=${dialog}
    Should Be Equal    ${placeholder}    ${expected}

# ==============================================================================
# WP-06 · fops-plain-run (mock only)
# ==============================================================================
Check Plain Validate And Run
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    path=protected/future-ops    step=gunny
    # FN2: GLADM's scenario (no solve input on the mock) says why and what to do; no Next into the next dead end
    Open Fops Step    validate
    ${none}=    Set Variable    ${PANEL} [data-slot="fops-no-input"]
    Fops Text Should Contain    ${none}    This scenario has no transport input yet
    Fops Text Should Contain    ${none}    nothing can be checked here yet
    Verify Role Element Visible    button    Open Network    within=${none}
    Fops Count Should Be    ${PANEL} [data-slot="fops-next"]    0
    Fops Text Should Not Contain    ${PANEL}    No LOGMIP input is attached
    Open Fops Step    run
    Fops Text Should Contain    ${none}    nothing can be solved here yet
    Fops Count Should Be    ${PANEL} [data-slot="fops-next"]    0
    Click Role Element    button    Practise on the test scenario    within=${none}
    # the TEST Task Force opens on the same step (on a phone its Scenario box is in the shut Plan tools sheet)
    Wait For Role Element    button    Plan the deliveries for COA 1    within=${PANEL}    timeout=60
    Fops Attribute Should Be    ${PANEL}    data-step    run
    ${scenario}=    Labelled Control    body    Scenario    exact=${True}
    Field Value Should Be    ${scenario}    test-task-force
    # S5: one plain button, what happens, the settings folded (closed) with their defaults
    ${solve}=    Set Variable    ${PANEL} [data-slot="fops-run-solve"]
    Fops Text Should Match    ${solve} [data-slot="fops-run-what"]
    ...    ^What happens: the input is checked again, then Gurobi works out every trip and delivery for COA 1, for up to 5 min\\.
    ${limit}=    Labelled Control    ${solve}    Time limit (s)
    Fops Should Be Hidden    ${limit}
    Fops Text Should Not Contain    ${PANEL}    JIGSAW runs
    Scope Should Not Show Text    ${PANEL}    LOGMIP 3\\.\\d    regex=${True}
    Fops Click Text    ${solve}    Advanced settings
    ${limit}=    Labelled Control    ${solve}    Time limit (s)
    Field Value Should Be    ${limit}    300
    ${gap}=    Labelled Control    ${solve}    Gap (%)
    Field Value Should Be    ${gap}    1
    Fops Click Text    ${solve}    Advanced settings
    # S7: Validate in words, the step that fixes each, the checker's own line under Details
    Open Fops Step    validate
    ${fixed}=    Set Variable    ${PANEL} [data-slot="fops-validate-fixed-before"]
    Fops Text Should Contain    ${fixed}    Fixed for you before solving
    Fops Text Should Contain    ${fixed}
    ...    Water at Banda Aceh (APOD/SPOD) on 18 Nov: you hold 30,000 gallons, but storage there is only 2,275 gallons (16 Nov to 18 Nov). Lower the stock or add storage.
    Fops Text Should Not Contain    ${PANEL}    Before FOPS fixes
    ${raw}=    Set Variable    ^Supply LOC-ACEH\\|Water\\|.+upper_bound 2275\\.0
    Scope Should Not Show Visible Text    ${fixed}    ${raw}    regex=${True}
    Fops Click Text    ${fixed}    Details
    Scope Text Should Match    ${fixed}    ${raw}
    ${warning}=    Fops Item With Text    ${PANEL} [data-slot="fops-finding"]    6 warnings: supply short
    Fops Text Should Contain    ${warning}    6 warnings: supply short of what the plan uses
    Fops Should Be Shown    ${PANEL} [data-slot="fops-next"]
    Click Role Element    button    Open Supplies    within=${warning}
    Fops Attribute Should Be    ${PANEL}    data-step    supplies
    # the solve itself still works from the plain button
    Open Fops Step    run
    Click Role Element    button    Plan the deliveries for COA 1    within=${PANEL}
    Scope Text Should Match    ${PANEL}    ^Solved COA 1 in [\\d.]+ s with\\s    timeout=90s
    Fops No Sideways Scroll    1

# ==============================================================================
# WP-06 · fops-plan-window
# ==============================================================================
Check Exercise Plan Window
    [Documentation]    New plan for Operation IRON ANVIL (practice), 1 to 20 Mar 2027, D-Day 6 Mar: the dates fill from the
    ...                operation and say what they mean; GLADM's scenario is read for them (mock only).
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    path=protected/future-ops    seed_js=${EXERCISE_SEED}    runtime_monitors=${True}
    ${dialog}=    Fops New Plan Dialog
    ${operation}=    Labelled Control    ${dialog}    Operation
    Select From List By Value    ${operation}    9271
    ${dates}=    Fops Child    ${dialog}    [data-slot="fops-plan-dates"]
    Plan Date Should Be    ${dates}    First day    01 Mar 2027
    Plan Date Should Be    ${dates}    Last day    20 Mar 2027
    Plan Date Should Be    ${dates}    D-Day    06 Mar 2027
    ${meaning}=    Fops Child    ${dates}    [data-slot="fops-plan-dates-meaning"]
    Fops Text Should Be    ${meaning}
    ...    The plan reads GLADM’s units, lift, stock, orders and phases for 01 Mar 2027 to 20 Mar 2027 (20 days, D-5 to D+14).
    Name Placeholder Should Be    ${dialog}    IRON ANVIL plan
    Fops No Sideways Scroll    0
    # the scenario read for the plan's dates and operation
    Click Role Element    button    Start the plan    within=${dialog}
    ${url}=    Wait Until Keyword Succeeds    30s    250ms    Scenario Read For Operation    9271
    Should Contain    ${url}    from\=2027-03-01
    Should Contain    ${url}    to\=2027-03-20
    Scope Should Show Text    body    Saved as IRON ANVIL plan
    Fops Text Should Contain    [data-slot="fops-plan-dates-line"]    01 Mar 2027 to 20 Mar 2027 (20 days, D-5 to D+14)
    Close Fops Plan Tools
    # Kip's Phases card reads GLADM's scenario (each phase cites the operation); the time bar counts against D-Day
    Open Fops Step    maneuver
    Scope Text Should Match    ${PANEL}    IRON ANVIL \\(practice\\), phase 1
    Scope Text Should Match    ${PANEL}    IRON ANVIL \\(practice\\), phase 2
    Scope Should Show Text    ${PANEL}    Phase I: Deploy and build up
    Scope Should Show Text    ${PANEL}    Phase II: Sustain the exercise force
    Fops Text Should Match    [data-slot="plan-phase"]    D(-\\d+|\\+\\d+|-Day)
    Fops No Sideways Scroll    0

Plan Date Should Be
    [Arguments]    ${dates}    ${label}    ${value}
    ${box}=    Wait For Role Element    textbox    /^${label}( \\*\\(required\\))?$/    within=${dates}
    Field Value Should Be    ${box}    ${value}

Type Plan Date
    [Documentation]    fill, then Tab (the box reads the date when it is left).
    [Arguments]    ${dates}    ${label}    ${value}
    # A required box's label reads "First day *(required)".
    ${box}=    Wait For Role Element    textbox    /^${label}( \\*\\(required\\))?$/    within=${dates}
    Fill Field    ${box}    ${value}
    Press Keys    ${box}    TAB

Scenario Read For Operation
    [Documentation]    The address of a /fops/scenario read for operation ${operation} (fails until there is one).
    [Arguments]    ${operation}
    ${all}=    Get Captured Fetch Requests    /fops/scenario?
    ${urls}=    Evaluate    (lambda a, op: [f['url'] for f in a if ('operation=' + op) in f.get('url', '')])($all, $operation)
    Should Not Be Empty    ${urls}    No /fops/scenario read for operation ${operation} yet.
    RETURN    ${urls}[-1]

Check New Operation In New Plan
    [Documentation]    No operation for the exercise: "A new operation: start it here" with its name, dates and D-Day says
    ...                what it starts; mock: it starts it in LogC2 as proposed ("Waiting for the S-3 to confirm" on Orders).
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Future Ops    ${width}    ${height}    path=protected/future-ops
    ${dialog}=    Fops New Plan Dialog
    ${operation}=    Labelled Control    ${dialog}    Operation
    ${values}=    Get List Items    ${operation}    values=${True}
    IF    not ${is_mock}
        Skip If    'new' not in $values    The live New plan offers no "A new operation" choice.
    END
    Select From List By Value    ${operation}    new
    Fill Role Element    textbox    Operation name    Operation IRON FORGE    within=${dialog}
    ${dates}=    Fops Child    ${dialog}    [data-slot="fops-plan-dates"]
    Type Plan Date    ${dates}    First day    1 Mar 2027
    Type Plan Date    ${dates}    Last day    15 Mar 2027
    Type Plan Date    ${dates}    D-Day    4 Mar 2027
    ${meaning}=    Fops Child    ${dates}    [data-slot="fops-plan-dates-meaning"]
    Fops Text Should Contain    ${meaning}    01 Mar 2027 to 15 Mar 2027 (15 days, D-3 to D+11)
    ${proposed}=    Fops Child    ${dialog}    [data-slot="fops-new-plan-proposed"]
    Fops Text Should Contain    ${proposed}    your S-3 (another LogC2 approver) confirms it
    Fops No Sideways Scroll    0
    IF    not ${is_mock}
        # live: stops before Start the operation and the plan (a LogC2 operation and a plan would be made)
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    Click Role Element    button    Start the operation and the plan    within=${dialog}
    # one note says both, so the S-3 line is still readable once the plan is saved
    Scope Should Show Text    body    Saved as IRON FORGE plan
    Scope Text Should Match    body    Operation IRON FORGE started in LogC2\\. Waiting for the S-3 to confirm
    Close Fops Plan Tools
    Open Fops Step    orders
    ${waiting}=    Fops Element    ${PANEL} [data-slot="operation-proposed"]
    Fops Text Should Contain    ${waiting}    Waiting for the S-3 to confirm
    # the proposer never confirms it
    Role Should Be Gone    button    Confirm the operation    within=${waiting}
    Fops No Sideways Scroll    0

# ==============================================================================
# WP-06 · fops-polish
# ==============================================================================
Check Polish
    [Documentation]    S13 (one Plan tools sheet on a phone, Jump to step, the draw toolbar on screen), C13, C16 and P6 in
    ...                the page; P8, C16 on Results and FP2 after a save and a run (mock only).
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Future Ops    ${width}    ${height}    step=gunny    runtime_monitors=${True}
    ${phone}=    Fops Is Phone Size
    IF    ${width} < 1024
        # below 1024 px Future ops opens on the step itself; the map, timeline and step bar are a scroll up
        Wait Until Keyword Succeeds    15s    250ms    Panel Top Below    120
        Execute Javascript
        ...    window.scrollTo(0, 0); const m = document.getElementById('main-content'); if (m) m.scrollTo(0, 0);
    END
    # S13: on a phone the tools are in one sheet; the step lists, Plan tools, Needs you and Jump to step on the bar
    IF    ${phone}
        Verify Role Element Visible    button    /^Plan tools/    within=${FOPS_STEP_BAR}
        Verify Role Element Hidden    button    Save    exact=${True}    within=${FOPS_STEP_BAR}
        Role Should Be Gone    combobox    Scenario
        ${bar}=    Element Box    ${FOPS_STEP_BAR}
        Should Be True    ${bar}[height] < 260    The step bar takes ${bar}[height]px of the phone screen.
        ${sheet}=    Fops Plan Tools
        Verify Role Element Visible    heading    Plan tools    within=${sheet}
        Verify Role Element Visible    button    Save    exact=${True}    within=${sheet}
        Verify Role Element Visible    button    Start a new plan    within=${sheet}
        ${scenario}=    Wait For Role Element    combobox    Scenario    within=${sheet}
        Field Value Should Be    ${scenario}    test-task-force
        Verify Role Element Visible    combobox    Section    within=${sheet}
        Verify Role Element Visible    radiogroup    Guided or workspace    within=${sheet}
        Fops No Sideways Scroll    0
        Close Fops Plan Tools
    ELSE
        Role Should Be Gone    button    /^Plan tools/    within=${FOPS_STEP_BAR}
        Verify Role Element Visible    button    Save    exact=${True}    within=${FOPS_STEP_BAR}
        Verify Role Element Visible    combobox    Scenario    within=${FOPS_STEP_BAR}
    END
    # Jump to step under the step lists (below 1024 px, where the map and timeline come first)
    IF    ${width} < 1024
        ${before}=    Fops Top Of    ${PANEL}
        Should Be True    ${before} > ${height} * 0.5    The step starts on the first screen (${before}px).
        Click Role Element    button    Jump to step    within=${FOPS_STEP_BAR}
        Wait Until Keyword Succeeds    15s    250ms    Panel Top Below    120
        ${focus}=    Execute Javascript    return document.querySelector('${PANEL}').contains(document.activeElement);
        Should Be True    ${focus}    The focus did not go with Jump to step.
        Execute Javascript    window.scrollTo(0, 0);
    ELSE
        Role Count Is    button    Jump to step    0    within=${FOPS_STEP_BAR}
    END
    # FN12: the draw toolbar, every button on the map (wrapped on a phone), undo and redo too
    Open Fops Step    maneuver
    ${tools}=    Fops Element    .pl-drawbar
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest', inline: 'nearest'});    ARGUMENTS    ${tools}
    ${map}=    Element Box    ${FOPS_MAP}
    FOR    ${name}    IN    Measure    Line    Label    Undo    Redo    Delete drawing    Layers
        ${button}=    Wait For Role Element    button    ${name}    exact=${True}    within=${tools}
        ${box}=    Element Box    ${button}
        Should Be True    ${box}[x] >= ${map}[x] - 1    ${name} starts left of the map.
        Should Be True    ${box}[right] <= ${map}[right] + 1    ${name} ends past the map.
    END
    ${sideways}=    Execute Javascript    return arguments[0].scrollWidth - arguments[0].clientWidth;    ARGUMENTS    ${tools}
    Should Be Equal As Integers    ${sideways}    0    The map toolbar scrolls sideways.
    # and it stays clear of the map's zoom buttons (MapLibre's, top right)
    ${zoom}=    Element Box    ${FOPS_MAP} .maplibregl-ctrl-zoom-out
    ${toolbar}=    Element Box    ${tools}
    ${overlap}=    Evaluate
    ...    $toolbar['right'] > $zoom['x'] and $toolbar['y'] < $zoom['bottom'] and $toolbar['bottom'] > $zoom['y']
    Should Not Be True    ${overlap}    The map toolbar covers the zoom buttons.
    # C16: one D-Day (the plan opens at D-Day +6 h); C13: place types in capitals
    IF    ${is_mock}
        Fops Text Should Contain    [data-slot="plan-phase"]    D-Day +6 h
    ELSE
        Fops Text Should Match    [data-slot="plan-phase"]    D-Day [+-]\\d+ h|D[+-]\\d+|D-Day
    END
    Click Role Element    button    Switch to G-3    within=${ADD_MOVE}
    IF    ${is_mock}
        Fops Text Should Contain    ${ADD_MOVE}    160600Z NOV 26 (D-Day +6 h)
    ELSE
        Fops Text Should Match    ${ADD_MOVE}    ${DTG} \\(D(-Day [+-]\\d+ h|[+-]\\d+|-Day)\\)
    END
    Fops Text Should Not Contain    ${ADD_MOVE}    (D-Day) ·
    ${to}=    Wait For Role Element    combobox    /^To/    within=${ADD_MOVE}
    Fill Field    ${to}    Bireuen
    ${option}=    Wait For Role Element    option    /Bireuen/
    Fops Text Should Contain    ${option}    LSA
    Fops Text Should Not Contain    ${option}    Lsa
    ${to}=    Wait For Role Element    combobox    /^To/    within=${ADD_MOVE}
    Fill Field    ${to}    ${EMPTY}
    Fops No Sideways Scroll    0
    # P6: a number box beside the safety-stock slider, 5 % steps
    Open Fops Step    supplies
    ${slider}=    Wait For Role Element    slider    /^Class .* safety stock$/    within=${PANEL}
    ${label}=    Get Element Attribute    ${slider}    aria-label
    ${class}=    Evaluate    re.sub(r'^Class (.*) safety stock$', r'\\1', $label)    modules=re
    ${box_name}=    Set Variable    Class ${class} safety stock, percent
    Fops Attribute Should Be    ${slider}    step    5
    Safety Stock Should Be    ${box_name}    100
    ${box}=    Wait For Role Element    spinbutton    ${box_name}    exact=${True}    within=${PANEL}
    Fill Field    ${box}    87
    Press Keys    ${box}    RETURN
    Safety Stock Should Be    ${box_name}    85    85
    ${slider}=    Wait For Role Element    slider    /^Class .* safety stock$/    within=${PANEL}
    Set Slider Value    ${slider}    110
    Safety Stock Should Be    ${box_name}    110
    Fops No Sideways Scroll    0
    IF    not ${is_mock}
        # live: stops before the plan is saved and COA 1 is run (P8, Results' D-Day and FP2 need a solve)
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    # P8 and C16: Run; the linked toast closes itself; Results closes the force on the plan's D-Day
    Fops Save Plan As    E2E polish ${width}
    Open Fops Step    run
    Fops Run COA    1
    Scope Text Should Match    body    ${LINKED}    timeout=90s
    # held under the pointer (the toaster pauses on hover): it still goes after 5 s
    ${toast}=    Wait Until Keyword Succeeds    10s    250ms    Shown Element Matching    ${LINKED}
    Mouse Over    ${toast}
    Scope Should Not Show Visible Text    body    ${LINKED}    regex=${True}    timeout=7s
    Open Fops Step    results
    Fops Text Should Contain    ${PANEL}    D-Day (160000Z NOV 26)
    # FP2: trip loads in units, the vehicle id under Details
    Open Fops Step    movement
    ${loads}=    Set Variable    ${PANEL} [data-slot="fops-trip-load"]
    Fops Nth Text Should Match    ${loads}    0    ^[\\d,.]+ (gal|pallets?|cases?)\\s
    Fops Count Matching Should Be    ${loads}    ${SPACE}×${SPACE}    0
    ${jp8}=    Fops Item With Text    ${loads}    gal JP-8
    Fops Should Be Shown    ${jp8}
    ${card}=    Fops Parent    ${loads}
    Scope Should Not Show Visible Text    ${card}    ^Vehicle\\s    regex=${True}
    Fops Click Text    ${card}    Details
    Scope Text Should Match    ${card}    ^Vehicle\\s
    Fops No Sideways Scroll    0

Safety Stock Should Be
    [Documentation]    The safety-stock number box (and the slider, when given) show these values (read afresh).
    [Arguments]    ${box_name}    ${box_value}    ${slider_value}=${NONE}
    Wait Until Keyword Succeeds    15s    250ms    Safety Stock Is    ${box_name}    ${box_value}    ${slider_value}

Safety Stock Is
    [Arguments]    ${box_name}    ${box_value}    ${slider_value}
    ${box}=    Wait For Role Element    spinbutton    ${box_name}    exact=${True}    within=${PANEL}
    ${value}=    Field Value    ${box}
    Should Be Equal    ${value}    ${box_value}
    IF    $slider_value is not None
        ${slider}=    Wait For Role Element    slider    /^Class .* safety stock$/    within=${PANEL}
        ${value}=    Field Value    ${slider}
        Should Be Equal    ${value}    ${slider_value}
    END

Shown Element Matching
    [Documentation]    The innermost shown element whose text matches the regex (a toast's words).
    [Arguments]    ${pattern}
    ${el}=    Execute Javascript
    ...    const re = new RegExp(arguments[0]); const shown = ${FOPS_SHOWN};
    ...    const hits = [...document.querySelectorAll('body *')].filter(function (e) { return shown(e) && re.test((e.innerText || '').trim()); });
    ...    return hits.length ? hits[hits.length - 1] : null;
    ...    ARGUMENTS    ${pattern}
    Should Not Be Equal    ${el}    ${None}    Nothing shown matches ${pattern}.
    RETURN    ${el}

# ==============================================================================
# WP-06 · fops-results-csv and fops-results-pdf (mock only)
# ==============================================================================
Check Results CSV
    [Documentation]    The results CSV built in the browser from Results' figures: UTF-8 with a BOM, the marking first and
    ...                last, the stamp lines, the figures block by block; its export audit record posted first.
    Open Future Ops    1440    900    runtime_monitors=${True}
    # not saved yet: the card says to save the plan first
    Open Fops Step    results
    ${card}=    Set Variable    ${PANEL} [data-slot="fops-results-export"]
    Fops Text Should Contain    ${card}    Save the plan (Save, above) to download its results.
    Fops Save Plan As    E2E results CSV
    Fops Text Should Match    ${card}    No COA has been solved in GLADM yet
    # Run COA 1: its GLADM run is linked to the plan's COA
    Open Fops Step    run
    Fops Run COA
    Scope Text Should Match    ${PANEL}    ^Solved COA 1 in\\s    timeout=90s
    Scope Text Should Match    body    ${LINKED}    timeout=30s
    Open Fops Step    results
    ${button}=    Wait For Role Element    button    COA 1 results (CSV)    within=${card}    timeout=30
    ${download}=    Fops Download    ${button}
    ${name}=    Set Variable    ${download}[file][name]
    Should Match Regexp    ${name}    ^future-ops-.+-coa-1-run-\\d+-\\d{8}\\.csv$
    ${bytes}=    Evaluate    base64.b64decode($download['file']['base64'])    modules=base64
    # UTF-8 with BOM: Excel reads it as UTF-8
    ${bom}=    Evaluate    list($bytes[:3])
    ${want_bom}=    Evaluate    [0xef, 0xbb, 0xbf]
    Lists Should Be Equal    ${bom}    ${want_bom}
    ${lines}=    Evaluate    $bytes.decode('utf-8')[1:].split('\\r\\n')
    ${marking}=    Set Variable    ${lines}[0]
    Should Match Regexp    ${marking}    ^UNCLASSIFIED
    FOR    ${stamp}    IN    Plan    COA    Revision    Solved    Solver    Data version    Exported by    Exported at
        ${hit}=    Evaluate    (lambda ls, s: any(l.startswith(s + ',') for l in ls))($lines, $stamp)
        Should Be True    ${hit}    The CSV has no "${stamp}" line.
    END
    List Should Contain Value    ${lines}    COA,COA 1
    ${plan}=    Evaluate    (lambda ls: any(l.startswith('Plan,E2E results CSV (plan ') for l in ls))($lines)
    Should Be True    ${plan}    The CSV's Plan line does not name the plan.
    ${run}=    Evaluate    re.search(r'-run-(\\d+)-', $name).group(1)    modules=re
    List Should Contain Value    ${lines}
    ...    Made,"Made in GLADM from run ${run}, using the figures on the Results screen. Not yet checked by the server."
    FOR    ${block}    IN    Sustainable?    The whole force    By class
        List Should Contain Value    ${lines}    ${block}
    END
    ${shortfalls}=    Evaluate    (lambda ls: any(re.match(r'^Shortfalls,\\d+$', l) for l in ls))($lines)    modules=re
    Should Be True    ${shortfalls}    The CSV has no Shortfalls count.
    ${moves}=    Evaluate    (lambda ls: any(re.match(r'^Moves,\\d+$', l) for l in ls))($lines)    modules=re
    Should Be True    ${moves}    The CSV has no Moves count.
    Should Be Equal    ${download}[record][fileName]    ${name}
    ${last}=    Evaluate    [l for l in $lines if l != ''][-1]
    Should Be Equal    ${last}    ${marking}    The CSV does not end with the marking.
    Scope Should Show Text    body    Downloaded COA 1's results.
    Fops No Sideways Scroll    1

Check Results PDF
    [Documentation]    The results brief as a PDF, next to the CSV: named as the server names its files, the marking on
    ...                every page, the stamp lines and the commander's question.
    Open Future Ops    1440    900    runtime_monitors=${True}
    Fops Save Plan As    E2E results PDF
    Open Fops Step    run
    Fops Run COA
    Scope Text Should Match    ${PANEL}    ^Solved COA 1 in\\s    timeout=90s
    Scope Text Should Match    body    ${LINKED}    timeout=30s
    Open Fops Step    results
    Wait For Role Element    button    COA 1 brief (PDF)    within=${RESULTS_EXPORT_ROW}    timeout=30
    Fops Texts Should Be    ${RESULTS_EXPORT_ROW} button    COA 1 results (CSV)    COA 1 brief (PDF)    COA 1 brief (PowerPoint)
    ${button}=    Wait For Role Element    button    COA 1 brief (PDF)    within=${RESULTS_EXPORT_ROW}
    ${download}=    Fops Download    ${button}
    Should Match Regexp    ${download}[file][name]    ^future-ops-.+-coa-1-run-\\d+-\\d{8}\\.pdf$
    ${head}=    Evaluate    base64.b64decode($download['file']['base64'])[:5].decode('latin-1')    modules=base64
    Should Be Equal    ${head}    %PDF-
    ${shown}=    PDF Shown Strings    ${download}[file][base64]
    # the marking at the top and bottom of every page (drawn on each page after its content)
    ${markings}=    Evaluate    len([s for s in $shown if s.startswith('UNCLASSIFIED')])
    Should Be True    ${markings} >= 2    The brief has the marking ${markings} time(s).
    Should Match Regexp    ${shown}[-1]    ^Future ops results brief · Page (\\d+) of \\1$
    FOR    ${stamp}    IN    Plan:    COA: COA 1    Revision:    Solved:    Solver:    Data version:    Exported by:
        ${hit}=    Evaluate    (lambda ss, p: any(s.startswith(p) for s in ss))($shown, $stamp)
        Should Be True    ${hit}    The brief has no "${stamp}" line.
    END
    List Should Contain Value    ${shown}    Commander’s question: is this scheme of maneuver sustainable?
    Scope Should Show Text    body    Downloaded COA 1's brief.
    Fops No Sideways Scroll    1

# ==============================================================================
# WP-06 · fops-ring-visibility
# ==============================================================================
Check Ring Visibility
    [Documentation]    An EW radar (its 150 km detection ring, dashed) and an artillery battalion (its 20 km threat ring,
    ...                solid) placed by grid; Layers › Rings: Light / Normal / Strong, each kind off and on, the choice
    ...                kept over a reload; the same on the Satellite map; the rings' words on their edge.
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    page_js=${FOPS_MAPS_HOOK_JS}
    Open Fops Step    red
    Click Role Element    button    Switch to G-2    within=${PANEL}
    ${count0}=    Fops Count    ${RED_ROWS}
    Ring Add Enemy    radar    /Radar, early warning/    ${RING_RADAR_GRID}
    Ring Add Enemy    artillery    /^Artillery/    ${RING_ARTY_GRID}
    ${two}=    Evaluate    ${count0} + 2
    Fops Count Should Be    ${RED_ROWS}    ${two}
    Frame Rings
    # the defaults (Normal): threat solid 2.5 px, detection dashed 2 px, each over a halo; both drawn
    Wait Until Keyword Succeeds    60s    500ms    Rings Drawn Should Be    detect    threat
    ${paint}=    Ring Paint
    Should Be Equal As Numbers    ${paint}[threat]    2.5
    Should Be Equal As Numbers    ${paint}[detect]    2
    Should Be Equal As Numbers    ${paint}[fill]    0.18
    Should Be True    ${paint}[halo]    The rings have no halo.
    ${dash}=    Evaluate    [4.5, 2.5]
    Should Be Equal    ${paint}[dash]    ${dash}    The detection ring is not dashed.
    # the rings' words, once zoomed in enough (both are at this zoom)
    Wait Until Keyword Succeeds    60s    500ms    Ring Words Should Include    Detects 150 km    Threat 20 km
    # Layers › Rings: the three strengths, on the map and on satellite
    FOR    ${style}    IN    map    satellite
        IF    $style == 'satellite'
            # A site with several base maps draws GLADM's Base map picker in place of the Map / Satellite toggle.
            ${toggle}=    Count Role Elements    button    Satellite    exact=${True}    within=${FOPS_MAP}
            ${picker}=    Get Element Count    css:${FOPS_MAP} [data-slot="gladm-map-basemap-picker"]
            IF    ${toggle} == 0 and ${picker} > 0
                Log    This site's Base map picker replaces the Satellite toggle: the rings were checked on the map only.    WARN
                BREAK
            END
            Click Role Element    button    Satellite    exact=${True}    within=${FOPS_MAP}
            ${satellite}=    Wait For Role Element    button    Satellite    exact=${True}    within=${FOPS_MAP}
            Fops Attribute Should Be    ${satellite}    aria-pressed    true
            Frame Rings
        END
        FOR    ${strength}    IN    Light    Normal    Strong
            Ring Strength    ${strength}
            Close Map Layers
        END
    END
    ${paint}=    Ring Paint
    Should Be Equal As Numbers    ${paint}[threat]    3.5
    Should Be Equal As Numbers    ${paint}[detect]    3
    Should Be True    ${paint}[fill] > 0.18    Strong does not fill the rings more.
    # each kind off and on again
    ${menu}=    Open Map Layers Menu
    Set Ring Kind    ${menu}    Detection rings    ${False}
    Wait Until Keyword Succeeds    60s    500ms    Rings Drawn Should Be    threat
    Set Ring Kind    ${menu}    Threat rings    ${False}
    Wait Until Keyword Succeeds    60s    500ms    Rings Drawn Should Be
    Set Ring Kind    ${menu}    Threat rings    ${True}
    Set Ring Kind    ${menu}    Detection rings    ${True}
    Wait Until Keyword Succeeds    60s    500ms    Rings Drawn Should Be    detect    threat
    # remembered: a reload keeps Strong
    Reload Page
    Wait For Fops Step
    ${menu}=    Open Map Layers Menu
    ${rings}=    Wait For Role Element    group    Rings    within=${menu}
    ${strong}=    Wait For Role Element    button    Strong    exact=${True}    within=${rings}
    Fops Attribute Should Be    ${strong}    aria-pressed    true
    Ring Strength    Normal
    Close Map Layers
    Live Fops Writes Should Not Have Been Tried

Ring Add Enemy
    [Documentation]    Add enemy by name and grid (on a phone the form is a full-screen sheet).
    [Arguments]    ${words}    ${option}    ${grid}
    ${form}=    Fops Add Enemy Form
    Fops Pick Enemy Type    ${form}    ${words}    ${option}
    Fill Role Element    textbox    Enemy grid    ${grid}    within=${form}
    Click Role Element    button    Place    exact=${True}    within=${form}
    ${phone}=    Fops Is Phone Size
    IF    ${phone}    Role Should Be Gone    dialog    Add enemy

Frame Rings
    [Documentation]    frameRings: both rings in view on GLADM's map, the radar's 150 km ring whole (after the map's own
    ...                load-time fits).
    Show Fops Map
    Fops Map Settled
    Execute Javascript
    ...    const m = window.__gladmMaps.slice(-1)[0]; const d = 150 / 111;
    ...    m.fitBounds([[96.2 - d, 4.7 - d], [96.2 + d, 4.7 + d]], {padding: {top: 48, bottom: 24, left: 24, right: 24}, animate: false});
    Sleep    800ms

Ring Paint
    [Documentation]    The ring layers' paint now (to check what a Rings press changed).
    ${paint}=    Execute Javascript
    ...    const m = window.__gladmMaps.slice(-1)[0];
    ...    return {threat: m.getPaintProperty('fops-redRings-line', 'line-width'), detect: m.getPaintProperty('fops-redRings-detect', 'line-width'),
    ...    fill: m.getPaintProperty('fops-redRings', 'fill-opacity'), dash: m.getPaintProperty('fops-redRings-detect', 'line-dasharray') || null,
    ...    halo: Boolean(m.getLayer('fops-redRings-halo'))};
    RETURN    ${paint}

Rings Drawn Should Be
    [Documentation]    The kinds of ring drawn in view now (sorted).
    [Arguments]    @{kinds}
    ${drawn}=    Execute Javascript
    ...    const m = window.__gladmMaps.slice(-1)[0];
    ...    const fs = m.queryRenderedFeatures(undefined, {layers: ['fops-redRings-line', 'fops-redRings-detect']});
    ...    return [...new Set(fs.map(function (f) { return f.properties.ring || 'threat'; }))].sort();
    ${want}=    Create List    @{kinds}
    Lists Should Be Equal    ${drawn}    ${want}

Ring Words Should Include
    [Arguments]    @{words}
    ${drawn}=    Execute Javascript
    ...    const m = window.__gladmMaps.slice(-1)[0];
    ...    return m.queryRenderedFeatures(undefined, {layers: ['fops-redRingLabels-label']}).map(function (f) { return f.properties.text; });
    List Should Contain Sub List    ${drawn}    ${words}

Close Fops Projection Card
    [Documentation]    Closes a unit's floating projection card (its × button) when one is open.
    ${closed}=    Execute Javascript
    ...    const card = [...document.querySelectorAll('.pl-float.pl-proj')].find(function (c) { return c.getClientRects().length > 0; });
    ...    if (!card) return false;
    ...    const x = [...card.querySelectorAll('button')].find(function (b) { return /^(×|✕)$/.test(b.innerText.trim()) || /close/i.test(b.getAttribute('aria-label') || ''); });
    ...    if (!x) return false; x.click(); return true;
    IF    ${closed}
        Fops Count Should Be    .pl-float.pl-proj    0
    END

Open Map Layers Menu
    ${open}=    Run Keyword And Return Status    Verify Role Element Visible    group    Map layers    within=${FOPS_MAP}
    ...    timeout=1
    IF    not ${open}
        ${layers}=    Wait For Role Element    button    Layers    exact=${True}    within=${FOPS_MAP}
        Click Unless Covered    ${layers}    the Future ops map's Layers button    local feedback #12
    END
    ${menu}=    Wait For Role Element    group    Map layers    within=${FOPS_MAP}
    RETURN    ${menu}

Close Map Layers
    ${open}=    Run Keyword And Return Status    Verify Role Element Visible    group    Map layers    within=${FOPS_MAP}
    ...    timeout=1
    IF    ${open}
        ${menu}=    Wait For Role Element    group    Map layers    within=${FOPS_MAP}
        Click Role Element    button    Close layers    within=${menu}
    END

Ring Strength
    [Arguments]    ${which}
    ${menu}=    Open Map Layers Menu
    ${rings}=    Wait For Role Element    group    Rings    within=${menu}
    Click Role Element    button    ${which}    exact=${True}    within=${rings}
    ${pressed}=    Wait For Role Element    button    ${which}    exact=${True}    within=${rings}
    Fops Attribute Should Be    ${pressed}    aria-pressed    true

Set Ring Kind
    [Documentation]    check / uncheck a ring kind in Layers.
    [Arguments]    ${menu}    ${name}    ${on}
    ${box}=    Wait For Role Element    checkbox    ${name}    within=${menu}
    ${checked}=    Execute Javascript
    ...    return arguments[0].checked === true || arguments[0].getAttribute('aria-checked') === 'true';    ARGUMENTS    ${box}
    IF    ${checked} != ${on}
        # Scrolled into the (phone) menu's view; a styled box hides its input, so its label is clicked then (as check()).
        ${target}=    Execute Javascript
        ...    const b = arguments[0]; b.scrollIntoView({block: 'center', inline: 'nearest'});
        ...    const r = b.getBoundingClientRect(); const hidden = r.width < 2 || r.height < 2 || getComputedStyle(b).opacity === '0';
        ...    return hidden ? (b.closest('label') || (b.id && document.querySelector('label[for="' + b.id + '"]')) || b) : b;
        ...    ARGUMENTS    ${box}
        Click Element    ${target}
        ${now}=    Execute Javascript
        ...    return arguments[0].checked === true || arguments[0].getAttribute('aria-checked') === 'true';    ARGUMENTS    ${box}
        Should Be Equal    ${now}    ${on}    ${name} did not change.
    END

# ==============================================================================
# WP-06 · fops-small-1127
# ==============================================================================
Check Scenario Name Step And Leaves At DTG
    [Documentation]    P4: every scenario's whole name fits its box, the name its title; P5: a phone opens on the step;
    ...                N5: Add enemy's Leaves at is a DTG typed as DDHHMMZ MON YY.
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}
    ${phone}=    Fops Is Phone Size
    # P5: on a phone the step's heading is on the first screen when the planner opens
    IF    ${phone}
        Wait Until Keyword Succeeds    15s    250ms    Step Heading On First Screen    ${height}
        Wait Until Keyword Succeeds    15s    250ms    Panel Top Below    120
        # the step bar, Plan tools and Jump to step are a scroll up
        Execute Javascript    window.scrollTo(0, 0);
        Verify Role Element Visible    button    /^Plan tools/    within=${FOPS_STEP_BAR}
        Verify Role Element Visible    button    Jump to step    within=${FOPS_STEP_BAR}
    END
    # P4: every scenario's name fits its box; the name is its title too
    ${tools}=    Fops Plan Tools
    ${scenario}=    Wait For Role Element    combobox    Scenario    within=${tools}
    ${shown}=    Execute Javascript
    ...    const o = arguments[0].selectedOptions[0]; return o ? o.text : '';    ARGUMENTS    ${scenario}
    Fops Attribute Should Be    ${scenario}    title    ${shown}
    ${fits}=    Execute Javascript
    ...    const select = arguments[0]; const style = getComputedStyle(select);
    ...    const ctx = document.createElement('canvas').getContext('2d'); ctx.font = style.fontWeight + ' ' + style.fontSize + ' ' + style.fontFamily;
    ...    const room = select.clientWidth - parseFloat(style.paddingLeft) - parseFloat(style.paddingRight);
    ...    return [...select.options].map(function (o) { return {name: o.text, need: Math.ceil(ctx.measureText(o.text).width), room: room}; });
    ...    ARGUMENTS    ${scenario}
    ${n}=    Get Length    ${fits}
    Should Be True    ${n} > 1    Only one scenario to pick from.
    FOR    ${fit}    IN    @{fits}
        Should Be True    ${fit}[need] <= ${fit}[room]
        ...    "${fit}[name]" does not fit (${fit}[need] px of text, ${fit}[room] px of room).
    END
    Fops No Sideways Scroll    0
    Close Fops Plan Tools
    # N5: Add enemy's Leaves at is a DTG box
    Open Fops Step    red
    Click Role Element    button    Switch to G-2    within=${PANEL}
    ${form}=    Fops Add Enemy Form
    Fops Pick Enemy Type    ${form}    radar    /Radar, early warning/
    Fill Role Element    textbox    Enemy grid    ${RADAR_GRID}    within=${form}
    Click Role Element    button    Place    exact=${True}    within=${form}
    Fops Should Be Shown    ${ENEMY_EDITOR}
    Fops Count Should Be    input[type="datetime-local"]    0    within=${ENEMY_EDITOR}
    ${leaves}=    Leaves At Box
    Fops Attribute Should Be    ${leaves}    placeholder    DDHHMMZ MON YY
    Fops Value Should Be    ${leaves}    ${EMPTY}
    # what can't be read says so and stays to be corrected
    Fill Field    ${leaves}    11/16/2026
    Press Keys    ${leaves}    TAB
    Scope Text Should Match    ${ENEMY_EDITOR}    ${DTG_ERROR}
    ${leaves}=    Leaves At Box
    Fops Value Should Be    ${leaves}    11/16/2026
    # a DTG, in lower case: read, written back in capitals, and when that is in the plan said under it
    Fill Field    ${leaves}    171200z nov 26
    Press Keys    ${leaves}    RETURN
    ${leaves}=    Leaves At Box
    Fops Value Should Be    ${leaves}    171200Z NOV 26
    Scope Text Should Match    ${ENEMY_EDITOR}    ^171200Z NOV 26 \\(D[+-]\\d|^171200Z NOV 26 \\(D-Day
    # emptied: it stays
    Fill Field    ${leaves}    ${EMPTY}
    Press Keys    ${leaves}    TAB
    Scope Text Should Match    ${ENEMY_EDITOR}    ^Empty: it stays\\.
    Fops No Sideways Scroll    0
    Live Fops Writes Should Not Have Been Tried

Check War Reserve Review Marks Run Plan
    [Documentation]    N6: War Reserve's Review (before the run) marks Run plan in the top bar, not a step of the ribbon;
    ...                a step's own screen marks its step and not Run plan.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    protected/war-reserve/steel-reserve-27/review    ${width}    ${height}    touch=${False}    roles=${FOPS_S4}
    ELSE
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    runtime_monitors=${True}
        Block App Writes    ${WR_WRITES}
        Goto E2E App    protected/war-reserve
        Skip If Live Page Denied    War Reserve
        Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main a[href*="/protected/war-reserve/"]    timeout=20s
        ${id}=    Execute Javascript
        ...    for (const a of document.querySelectorAll('main a[href]')) { const m = new URL(a.href).pathname.match(/\\/protected\\/war-reserve\\/([^/]+)/);
        ...    if (m && !['compare', 'factors', 'help', 'new'].includes(m[1])) return m[1]; }
        ...    return null;
        Skip If    $id is None    The live account has no war reserve plan on its list to open.
        Goto E2E App    protected/war-reserve/${id}/review
    END
    Fops Should Be Shown    ${WR_WORKSPACE}    timeout=30s
    ${ribbon}=    Wait For Role Element    navigation    ${WR_STEPS}
    Fops Count Should Be    [data-current]    0    within=${ribbon}
    # the top bar's Run plan (the left ribbon has a "Run plan" work area too, on this page)
    ${run}=    Fops Item With Text    ${WR_WORKSPACE} a[href$="/review"]    Run plan
    Fops Attribute Should Be    ${run}    aria-current    page
    ${areas}=    Wait For Role Element    navigation    Work areas
    Fops Text Should Contain    ${areas}    Run plan
    Fops No Sideways Scroll    0
    # a step's own screen still marks its step, and Run plan is not marked there
    Open War Reserve Step    /Sourcing/
    Wait Until Keyword Succeeds    15s    250ms    War Reserve Current Step Has    Sourcing
    Wait Until Keyword Succeeds    15s    250ms    Run Plan Is Not Current
    Live Fops Writes Should Not Have Been Tried

Open War Reserve Step
    [Documentation]    A step of the ribbon, pressed in the app (unfolded first where the bar is folded to "Step N of 8 ▾").
    [Arguments]    ${name}
    ${ribbon}=    Wait For Role Element    navigation    ${WR_STEPS}
    ${folded}=    Get Element Attribute    ${ribbon}    data-folded
    IF    $folded is not None
        ${toggle}=    Fops Child    ${ribbon}    [data-slot="wr-steps"]
        ${expanded}=    Get Element Attribute    ${toggle}    aria-expanded
        IF    $expanded != 'true'    Click Element    ${toggle}
    END
    Click Role Element    link    ${name}    within=${ribbon}

War Reserve Current Step Has
    [Arguments]    ${text}
    ${ribbon}=    Wait For Role Element    navigation    ${WR_STEPS}
    ${current}=    Fops Child    ${ribbon}    [data-current]    timeout=2s
    Fops Text Contains    ${current}    ${text}

Run Plan Is Not Current
    ${run}=    Fops Item With Text    ${WR_WORKSPACE} a[href$="/review"]    Run plan
    ${current}=    Get Element Attribute    ${run}    aria-current
    Should Not Be Equal    ${current}    page    Run plan is still marked on a step's own screen.

# ==============================================================================
# WP-06 · fops-walk-fixes
# ==============================================================================
Check War Game Trips And Failing Item
    [Documentation]    C1: the Results verdict names the short class and each item not delivered with why; B3: the war
    ...                game counts the packaged solve's trips and those through a threat.
    ${is_mock}=    Is Mock Mode
    Open Future Ops    1440    900    path=protected/future-ops    step=gunny
    Fops Select Scenario
    # the scenario switch re-renders the step bar: wait for the TEST draft, then open COA Development › Results
    Scope Text Should Match    ${PANEL}    [Dd][Rr][Aa][Ff][Tt] · [Tt][Ee][Ss][Tt] [Tt][Aa][Ss][Kk] [Ff][Oo][Rr][Cc][Ee]    timeout=60s
    Open Fops Step    results
    ${verdict}=    Set Variable    ${PANEL} [data-testid="fops-verdict"]
    ${items}=    Set Variable    ${PANEL} [data-testid="fops-failing-item"]
    IF    ${is_mock}
        Fops Text Should Be    ${verdict}    Not sustainable as modeled: Class V short
        Fops Text Should Contain    ${items}    isn't delivered to
        Fops Text Should Contain    ${items}    the plan doesn't hold enough of it to send
    ELSE
        Fops Text Should Match    ${verdict}    \\S
        ${n}=    Fops Count    ${items}
        IF    ${n} > 0    Fops Text Should Contain    ${items}    isn't delivered to
    END
    Scope Text Should Match    ${PANEL}    These figures count all supplies together, by quantity
    Fops Text Should Not Contain    ${PANEL}    vitl_stats
    # B3: the war game counts the packaged solve's trips, not "Support legs 0"
    Fops Click    ${FOPS_STEP_BAR} button[data-phase="3"]
    Fops Attribute Should Be    ${PANEL}    data-step    wargame
    ${trips}=    Set Variable    ${PANEL} [data-testid="wargame-trips"]
    Fops Text Should Contain    ${trips}    COA 1's trips
    IF    ${is_mock}    Fops Text Should Contain    ${trips}    32
    Fops Text Should Contain    ${trips}    Through a threat area
    Scope Text Should Match    ${PANEL}    Safer routes around threats
    Fops Text Should Not Contain    ${PANEL}    not connected in this environment
    Fops No Sideways Scroll    1
    Live Fops Writes Should Not Have Been Tried

# ==============================================================================
# WP-06 · fops-wide-panel
# ==============================================================================
Check Side Panel Switch Fits
    Open Future Ops    1440    900
    Open Fops Step    org
    Fops Attribute Should Be    ${PANEL}    data-step    org
    ${items}=    Set Variable    ${PANEL} [role=radiogroup][aria-label="Side panel shows"] [data-slot="segmented-control-item"]
    Wait Until Keyword Succeeds    15s    250ms    Css Count Should Be    ${items}    2
    Fops Width Should Be    ${PANEL}    416
    ${at416}=    Measure Side Panel Switch    ${items}
    ${edge}=    Wait For Role Element    separator    Side panel width
    Focus Element By Script    ${edge}
    ${now}=    Get Element Attribute    ${edge}    aria-valuenow
    FOR    ${i}    IN RANGE    10
        Press Key Combo    ArrowRight
        Sleep    0.1s
        ${next}=    Get Element Attribute    ${edge}    aria-valuenow
        IF    int($next) >= int($now)    BREAK
        ${now}=    Set Variable    ${next}
    END
    Fops Attribute Should Be    ${edge}    aria-valuenow    352
    Fops Width Should Be    ${PANEL}    352
    ${at352}=    Measure Side Panel Switch    ${items}
    # Measured at both widths first, then checked: a failure at 416 still shows the numbers at 352.
    Log    Side panel switch at 416: ${at416}; at 352: ${at352}
    Side Panel Switch Should Fit    416    ${at416}
    Side Panel Switch Should Fit    352    ${at352}
    Fops No Sideways Scroll    0
    Live Fops Writes Should Not Have Been Tried

Measure Side Panel Switch
    [Arguments]    ${items}
    ${measured}=    Execute Javascript
    ...    return [...document.querySelectorAll(arguments[0])].map((el) => { const item = el.getBoundingClientRect(); const svg = el.querySelector('svg'); const icon = svg ? svg.getBoundingClientRect() : null;
    ...      return {label: (el.textContent || '').trim(), over: el.scrollWidth - el.clientWidth, itemX: Math.round(item.x), itemRight: Math.round(item.x + item.width),
    ...              iconX: icon ? Math.round(icon.x) : null, iconWidth: icon ? Math.round(icon.width) : 0, iconRight: icon ? Math.round(icon.x + icon.width) : null}; });
    ...    ARGUMENTS    ${items}
    RETURN    ${measured}

Side Panel Switch Should Fit
    [Arguments]    ${at}    ${measured}
    FOR    ${m}    IN    @{measured}
        Should Not Be Equal    ${m}[iconX]    ${None}    ${at}: "${m}[label]" has no icon
        Should Be Equal As Integers    ${m}[iconWidth]    16    ${at}: "${m}[label]" icon width
        Should Be True    ${m}[iconX] >= ${m}[itemX]    ${at}: "${m}[label]" icon left outside its segment (${m})
        Should Be True    ${m}[iconRight] <= ${m}[itemRight]    ${at}: "${m}[label]" icon right outside its segment (${m})
        Should Be Equal As Integers    ${m}[over]    0    ${at}: "${m}[label]" overflows its segment
    END

Check Wider Side Panel
    [Documentation]    From 1024 px: drag the side panel's left edge, or focus it and use the arrow keys; Expand gives it
    ...                most of the width and Restore goes back; the width is remembered.
    Open Future Ops    1440    900
    Open Fops Step    supplies
    ${edge}=    Wait For Role Element    separator    Side panel width
    Fops Width Should Be    ${PANEL}    416
    # drag the edge 200 px to the left: the panel 200 px wider, the map 200 px narrower
    ${map_before}=    Fops Width Of    ${FOPS_MAP}
    ${box}=    Element Box    ${edge}
    ${x}=    Evaluate    $box['x'] + $box['width'] / 2
    ${y}=    Evaluate    $box['y'] + 120
    ${x1}=    Evaluate    ${x} - 100
    ${x2}=    Evaluate    ${x} - 200
    Mouse Down At Point    ${x}    ${y}
    Mouse Move To Point    ${x1}    ${y}    steps=5    pressed=${True}
    Mouse Move To Point    ${x2}    ${y}    steps=5    pressed=${True}
    Mouse Up At Point    ${x2}    ${y}
    Fops Width Should Be    ${PANEL}    616
    ${map_after}=    Evaluate    ${map_before} - 200
    Fops Width Should Be    ${FOPS_MAP}    ${map_after}
    Fops Attribute Should Be    ${edge}    aria-valuenow    616
    # the keyboard: focus shows a ring; Right narrower, Left wider
    Focus Element By Script    ${edge}
    Element Should Be Focused    ${edge}
    Press Key Combo    ArrowRight
    Press Key Combo    ArrowRight
    Fops Attribute Should Be    ${edge}    aria-valuenow    552
    ${outline}=    Execute Javascript    return getComputedStyle(arguments[0]).outlineStyle;    ARGUMENTS    ${edge}
    Should Not Be Equal    ${outline}    none    The focused edge shows no focus ring.
    Press Key Combo    ArrowLeft
    Fops Attribute Should Be    ${edge}    aria-valuenow    584
    Fops Width Should Be    ${PANEL}    584
    # Expand: most of the width; the map narrows but stays (400 px or more) and the step bar is whole
    Click Role Element    button    Expand    exact=${True}    within=${PANEL}
    Fops Width Should Exceed    ${PANEL}    900
    ${map_width}=    Fops Width Of    ${FOPS_MAP}
    Should Be True    ${map_width} >= 398    The map is ${map_width}px wide beside the expanded panel.
    # Kip's map toolbar wraps on the narrower map, clear of the map's right edge, and never scrolls sideways
    ${tools}=    Fops Element    .pl-drawbar
    ${sideways}=    Execute Javascript    return arguments[0].scrollWidth - arguments[0].clientWidth;    ARGUMENTS    ${tools}
    Should Be Equal As Integers    ${sideways}    0    The map toolbar scrolls sideways.
    ${undo}=    Wait For Role Element    button    Undo    exact=${True}    within=${tools}
    ${undo_box}=    Element Box    ${undo}
    ${map_box}=    Element Box    ${FOPS_MAP}
    Should Be True    ${undo_box}[right] <= ${map_box}[right]    Undo is past the map's right edge.
    Fops Should Be Shown    ${FOPS_MAP} canvas
    Verify Role Element Visible    button    Save    exact=${True}    within=${FOPS_STEP_BAR}
    Fops No Sideways Scroll    0
    # remembered: a reload opens it as it was; Restore goes back to 584
    Reload Page
    Wait For Fops Step
    Fops Width Should Exceed    ${PANEL}    900
    Click Role Element    button    Restore    exact=${True}    within=${PANEL}
    Fops Width Should Be    ${PANEL}    584
    Fops No Sideways Scroll    0
    Live Fops Writes Should Not Have Been Tried

Check Side Panel Full Screen
    [Documentation]    Below 1024 px Expand opens the side panel full screen with Close (Escape too); the step bar and, on
    ...                a phone, the Plan tools sheet keep working.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Future Ops    ${width}    ${height}
    Open Fops Step    supplies
    Role Should Be Gone    separator    Side panel width
    Click Role Element    button    Expand    exact=${True}    within=${PANEL}
    Fops Attribute Should Be    ${PANEL}    data-full    ${EMPTY}
    Verify Role Element Focused    button    Close    exact=${True}    within=${PANEL}
    ${box}=    Element Box    ${PANEL}
    ${panel_width}=    Evaluate    round($box['width'])
    Should Be Equal As Integers    ${panel_width}    ${width}
    Should Be True    ${box}[height] > ${height} * 0.8    The full-screen panel is ${box}[height]px high.
    # the classification banner stays on top
    IF    ${is_mock}
        Scope Should Show Text    body    UNCLASSIFIED // MOCK DATA
    ELSE
        Scope Text Should Match    body    ^UNCLASSIFIED
    END
    Fops Text Should Contain    ${PANEL}    Safety stock by class
    Fops No Sideways Scroll    0
    Click Role Element    button    Close    exact=${True}    within=${PANEL}
    Fops Attribute Should Be    ${PANEL}    data-full    ${None}
    Verify Role Element Focused    button    Expand    exact=${True}    within=${PANEL}
    # Escape closes it too
    Click Role Element    button    Expand    exact=${True}    within=${PANEL}
    Press Key Combo    Escape
    Fops Attribute Should Be    ${PANEL}    data-full    ${None}
    # the step bar and, on a phone, the Plan tools sheet still work
    ${step}=    Labelled Control    ${FOPS_STEP_BAR}    Step    exact=${True}
    Select From List By Value    ${step}    maneuver
    Fops Attribute Should Be    ${PANEL}    data-step    maneuver
    IF    ${width} <= ${FOPS_PHONE_MAX}
        Click Role Element    button    /^Plan tools/    within=${FOPS_STEP_BAR}
        Verify Role Element Visible    button    Save    exact=${True}    within=${FOPS_PLAN_TOOLS_SHEET}
        Click Role Element    button    Close    exact=${True}    within=${FOPS_PLAN_TOOLS_SHEET}
        Fops Should Be Hidden    ${FOPS_PLAN_TOOLS_SHEET}
    END
    Fops No Sideways Scroll    0
    Live Fops Writes Should Not Have Been Tried

# ==============================================================================
# WP-06 · fops-workspace
# ==============================================================================
Check Workspace Walk
    [Documentation]    GLADM's frame only (its header, step bar, map, timeline; none of FOPS's own chrome); Problem
    ...                framing step by step with Looks good and Back; All data under the map; Kip's Run on TEST Task
    ...                Force (mock: the run and its results).
    ${is_mock}=    Is Mock Mode
    Open Future Ops    1440    900    path=protected/future-ops    step=gunny
    # Gunny's draft opens first (Kip: Gunny drafts the plan, the planner edits only where needed)
    ${step}=    Execute Javascript    return document.querySelector('${PANEL}').getAttribute('data-step');
    IF    $step == 'gunny'
        Verify Role Element Visible    heading    Draft plan ready for review    within=${PANEL}
    END
    Verify Role Element Visible    banner
    Fops Count Should Be    .pl-banner, .pl-top, .pl-rail, .pl-logo    0
    Fops Should Be Shown    ${FOPS_STEP_BAR}
    Fops Should Be Shown    ${FOPS_MAP} [data-slot="gladm-map"]
    Fops Should Be Shown    ${FOPS_TIMELINE}
    # Local or Zulu on GLADM's own scenario too
    Exact Text Should Be Shown    ${FOPS_TIMELINE}    Local
    Exact Text Should Be Shown    ${FOPS_TIMELINE}    Zulu
    # Problem framing, step by step in Guided mode
    Open Fops Step    orders
    Verify Role Element Visible    heading    Orders    exact=${True}    level=${2}    within=${PANEL}
    Fops Text Should Contain    ${PANEL}    What do the orders say
    Click Role Element    button    /Looks good/    within=${PANEL}
    Fops Attribute Should Be    ${PANEL}    data-step    assume
    Click Role Element    button    /Looks good/    within=${PANEL}
    Fops Attribute Should Be    ${PANEL}    data-step    org
    Click Role Element    button    Back    exact=${True}    within=${PANEL}
    Fops Attribute Should Be    ${PANEL}    data-step    assume
    # All data: Kip's tables on demand under the map
    Open Fops Step    network
    Click Role Element    button    All data    exact=${True}    within=${PANEL}
    Fops Text Should Contain    ${ALL_DATA}    All data
    # Run on FOPS's TEST package: Kip's Run step in GLADM's panel
    Goto E2E App    ${FOPS_TEST_SCENARIO}
    Wait For Fops Step
    Open Fops Step    run
    Verify Role Element Visible    heading    Run    exact=${True}    level=${2}    within=${PANEL}
    Verify Role Element Visible    button    /^Plan the deliveries for COA/    within=${PANEL}
    IF    not ${is_mock}
        # live: stops before COA 1 is run (a solve through GLADM's Plan the move)
        Fops No Sideways Scroll    0
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    Fops Run COA
    Scope Text Should Match    ${PANEL}    ^Solved COA 1 in\\s    timeout=60s
    Open Fops Step    results
    Verify Role Element Visible    heading    Results    exact=${True}    level=${2}    within=${PANEL}
    # the fresh (mock) run's results are there, and say which run made them
    Fops Text Should Not Contain    ${PANEL}    No results yet
    Fops Text Should Match    ${PANEL}    [Rr][Uu][Nn]
    # the phase strip counts what needs the planner (Kip's bell)
    Fops Should Be Shown    [data-slot="fops-needs"]
    Fops No Sideways Scroll    0

Check Validate Unchecked Input
    [Documentation]    GLADM's own scenario carries a LOGMIP input nobody has checked; with the mock's input check down,
    ...                Validate says so in words (no crash) and Run waits; once the check is back, Check the input on
    ...                the step checks it and Run ticks valid. No client error is reported.
    Open Future Ops    1440    900    path=protected/future-ops    seed_js=${LOGMIP_UNCHECKED_SEED}    step=gunny
    ...    runtime_monitors=${True}
    Open Fops Step    validate
    Verify Role Element Visible    heading    Validate    exact=${True}    level=${2}    within=${PANEL}
    Fops Text Should Contain    ${PANEL}    Not checked yet
    # it tried by itself; the check didn't answer, and the step says so in words
    Fops Text Should Contain    ${PANEL}    The input check did not answer
    Fops Text Should Not Contain    ${PANEL}    READY TO SOLVE
    Scope Should Not Show Text    body    Something went wrong
    Fops Count Should Be    [data-testid="error-reference"]    0
    # Run says so too, and its Run button waits for a check
    Open Fops Step    run
    Fops Text Should Contain    ${PANEL}    not checked
    ${run}=    Wait For Role Element    button    /^Plan the deliveries for COA/    within=${PANEL}
    Fops Should Be Enabled    ${run}    ${False}
    # the check is back: Check the input on the step
    Execute Javascript    localStorage.removeItem('gladm.mock.fops.mipval');
    Open Fops Step    validate
    Click Role Element    button    Check the input    exact=${True}    within=${PANEL}
    Fops Text Should Contain    ${PANEL}    READY TO SOLVE
    Fops Text Should Match    ${PANEL}    mock ONR['’]s input check: the input can be solved
    Verify Role Element Visible    button    Check again    exact=${True}    within=${PANEL}
    Fops Should Be Shown    ${FOPS_STEP_BAR}
    # and Run ticks valid from that check
    Open Fops Step    run
    Exact Text Should Be Shown    ${PANEL}    valid
    ${reports}=    Fops Captured Writes    POST    /client-errors$
    Should Be Empty    ${reports}    The page reported a client error: ${reports}
    Fops No Sideways Scroll    0

Check Validate Build Check
    [Documentation]    GLADM's build check (validation_before) is named but is not a check of the solve input: NOT
    ...                CHECKED YET over it and no "valid" on Run until mip_validation answers; Check again runs it.
    Open Future Ops    1440    900    path=protected/future-ops    seed_js=${LOGMIP_GLADM_SEED}    step=gunny
    Open Fops Step    validate
    Fops Text Should Contain    ${PANEL}    NOT CHECKED YET
    Fops Text Should Contain    ${PANEL}    GLADM build check: ready
    Fops Text Should Contain    ${PANEL}    GLADM’s build check
    Fops Text Should Contain    ${PANEL}    Some demand uses the default rate
    Fops Text Should Not Contain    ${PANEL}    READY TO SOLVE
    Open Fops Step    run
    Fops Text Should Contain    ${PANEL}    not checked
    ${valid}=    Exact Text Count    ${PANEL}    valid
    Should Be Equal As Integers    ${valid}    0    Run ticks valid on GLADM's build check alone.
    # mip_validation is back: Check again, and its own words replace GLADM's check
    Execute Javascript    localStorage.removeItem('gladm.mock.fops.mipval');
    Open Fops Step    validate
    Click Role Element    button    Check again    exact=${True}    within=${PANEL}
    Fops Text Should Contain    ${PANEL}    READY TO SOLVE
    Fops Text Should Match    ${PANEL}    mock ONR['’]s input check: the input can be solved
    Fops Text Should Not Contain    ${PANEL}    NOT CHECKED YET
    Fops Count Should Be    [data-testid="error-reference"]    0

Draw Fops Rectangle
    [Documentation]    drawRectangle: opens Future ops on TEST Task Force and draws a rectangle from two corners with Kip's
    ...                draw bar in the middle of GLADM's map. Returns its far corner (cx, cy) and a point on its left edge
    ...                (ex, ey).
    Open Future Ops    1440    900    step=gunny
    Fops Should Be Shown    ${FOPS_MAP} canvas
    # GladmMap's own "Loading map" status clears when MapLibre is idle: the plan fitted, its layers drawn
    Fops Map Not Loading
    ${box}=    Element Box    ${FOPS_MAP} canvas
    ${ax}=    Evaluate    $box['x'] + $box['width'] * 0.3
    ${ay}=    Evaluate    $box['y'] + $box['height'] * 0.45
    ${cx}=    Evaluate    $box['x'] + $box['width'] * 0.5
    ${cy}=    Evaluate    $box['y'] + $box['height'] * 0.75
    Click Role Element    button    Rectangle    exact=${True}
    Mouse Click At Point    ${ax}    ${ay}
    Mouse Move To Point    ${cx}    ${cy}    steps=4
    Mouse Click At Point    ${cx}    ${cy}
    Click Role Element    button    Rectangle    exact=${True}
    ${ey}=    Evaluate    (${ay} + ${cy}) / 2
    ${at}=    Create Dictionary    cx=${cx}    cy=${cy}    ex=${ax}    ey=${ey}
    RETURN    ${at}

Fops Map Not Loading
    Scope Should Not Show Text    ${FOPS_MAP}    Loading map    timeout=60s

Select Fops Drawing
    [Documentation]    Clicks the rectangle's left edge and waits until the map has drawn the selection.
    [Arguments]    ${at}
    Mouse Click At Point    ${at}[ex]    ${at}[ey]
    Fops Map Not Loading

Check Draw Resize And Move
    ${at}=    Draw Fops Rectangle
    # select it by its edge, then drag its far corner: resized, with Kip's words (Undo says what it undoes)
    Select Fops Drawing    ${at}
    ${x}=    Evaluate    ${at}[cx] + 40
    ${y}=    Evaluate    ${at}[cy] + 20
    Mouse Down At Point    ${at}[cx]    ${at}[cy]
    Mouse Move To Point    ${x}    ${y}    steps=6    pressed=${True}
    Mouse Up At Point    ${x}    ${y}
    Press Key Combo    Control+z
    Scope Should Show Text    body    Undone: Rectangle resized
    # drag it by its edge: moved
    Select Fops Drawing    ${at}
    ${x}=    Evaluate    ${at}[ex] + 60
    ${y}=    Evaluate    ${at}[ey] - 20
    Mouse Down At Point    ${at}[ex]    ${at}[ey]
    Mouse Move To Point    ${x}    ${y}    steps=6    pressed=${True}
    Mouse Up At Point    ${x}    ${y}
    Press Key Combo    Control+z
    Scope Should Show Text    body    Undone: Drawing moved
    Live Fops Writes Should Not Have Been Tried

Check Touch Resize
    [Documentation]    One finger (CDP touch events) on the selected drawing's corner handle resizes it as the mouse does.
    ${at}=    Draw Fops Rectangle
    Select Fops Drawing    ${at}
    ${on}=    Create Dictionary    enabled=${True}    maxTouchPoints=${1}
    Execute CDP Command    Emulation.setTouchEmulationEnabled    ${on}
    Touch Event    touchStart    ${at}[cx]    ${at}[cy]
    FOR    ${i}    IN RANGE    1    7
        ${x}=    Evaluate    ${at}[cx] + ${i} * 8
        ${y}=    Evaluate    ${at}[cy] + ${i} * 4
        Touch Event    touchMove    ${x}    ${y}
    END
    Touch Event    touchEnd    0    0
    ${off}=    Create Dictionary    enabled=${False}
    Execute CDP Command    Emulation.setTouchEmulationEnabled    ${off}
    Press Key Combo    Control+z
    Scope Should Show Text    body    Undone: Rectangle resized
    Live Fops Writes Should Not Have Been Tried

Touch Event
    [Arguments]    ${type}    ${x}    ${y}
    ${params}=    Evaluate
    ...    {'type': $type, 'touchPoints': [] if $type == 'touchEnd' else [{'x': float($x), 'y': float($y)}]}
    Execute CDP Command    Input.dispatchTouchEvent    ${params}

Check Timeline Long Press
    Open Future Ops    1440    900    step=gunny
    ${band}=    Set Variable    ${FOPS_TIMELINE} [data-slot="plan-track"] > div
    Fops Should Be Shown    ${band}
    ${box}=    Element Box    ${band}
    ${x}=    Evaluate    $box['x'] + $box['width'] * 0.4
    ${y}=    Evaluate    $box['y'] + $box['height'] / 2
    Mouse Move To Point    ${x}    ${y}
    Mouse Down At Point    ${x}    ${y}
    # the press itself: a long press is held this long
    Sleep    800ms
    Mouse Up At Point    ${x}    ${y}
    Verify Role Element Visible    dialog    Add event    within=${PANEL}
    Live Fops Writes Should Not Have Been Tried

Check Save Change Revision Reopen
    [Documentation]    Save names the plan (a name the unit already has is refused); a change marks it unsaved and Save
    ...                keeps it; a named revision; another scenario at once saves the change into this plan first and
    ...                never saves the other scenario into it; it opens again from Your plans. The plan's id is read from
    ...                its saves (PUT /fops/plans/<id>), not from the POST's answer.
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    step=gunny    runtime_monitors=${True}
    ${tools}=    Fops Plan Tools
    Click Role Element    button    Save    exact=${True}    within=${tools}
    ${dialog}=    Wait For Role Element    dialog    Save the plan
    # a name one of the unit's open plans already has is refused in words, and the name is asked again
    Fill Role Element    textbox    Name    ${SPACE}stone anvil SUSTAINMENT plan    within=${dialog}
    Click Role Element    button    Save    exact=${True}    within=${dialog}
    Scope Should Show Text    body
    ...    Your unit already has a plan called "stone anvil SUSTAINMENT plan". Pick another name, or open that plan from the list.
    Verify Role Element Visible    dialog    Save the plan
    Fill Role Element    textbox    Name    E2E planner plan    within=${dialog}
    Click Role Element    button    Save    exact=${True}    within=${dialog}
    Scope Should Show Text    body    Saved as E2E planner plan
    # the bar names the open plan; the plan list tells plans apart
    Fops Accessible Name Should Match    ${PLANS_BUTTON}    ^E2E planner plan(, \\d+ waiting for your approval)?$
    ${bar}=    Fops Plan Bar
    Fops Click    ${bar} [data-slot="fops-plans"]
    Wait For Role Element    dialog    Your plans
    ${row}=    Fops Item With Text    [data-slot="fops-plan-row"]    E2E planner plan
    Fops Text Should Match    ${row}
    ...    No operation linked · 0 COAs · Problem framing: not started · CLB-7 · changed \\d{2} [A-Z][a-z]{2} \\d{4} \\d{4}Z by You
    Press Key Combo    Escape
    Fops Text Should Contain    ${SAVE_STATE}    Saved
    Close Fops Plan Tools
    # a change marks it unsaved; Save keeps it
    Open Fops Step    orders
    Draw Plan Rectangle    0    ${width}
    Fops Text Should Be    ${SAVE_STATE}    Changes not saved yet
    ${tools}=    Fops Plan Tools
    Click Role Element    button    Save    exact=${True}    within=${tools}
    Fops Text Should Contain    ${SAVE_STATE}    Saved
    # a named revision
    Click Role Element    button    Revisions    within=${tools}
    ${revisions}=    Wait For Role Element    dialog    Revisions
    Fill Role Element    textbox    Keep this version as    Before the war game    within=${revisions}
    Click Role Element    button    Keep    exact=${True}    within=${revisions}
    Scope Should Show Text    body    Kept as Before the war game
    Press Key Combo    Escape
    Verify Role Element Hidden    dialog    Revisions
    Close Fops Plan Tools
    ${plan_id}=    Last Saved Plan Id
    # another change, not saved yet, then another scenario at once: the change goes into this plan first, then the
    # plan is let go (a new, unsaved plan on the other scenario) and never saved with that scenario
    Draw Plan Rectangle    1    ${width}
    Fops Text Should Be    ${SAVE_STATE}    Changes not saved yet
    ${before}=    Plan Save Scenarios    ${plan_id}
    ${n_before}=    Get Length    ${before}
    ${tools}=    Fops Plan Tools
    ${scenario}=    Wait For Role Element    combobox    Scenario    within=${tools}
    Select From List By Index    ${scenario}    0
    Scope Should Show Text    body
    ...    You switched scenario, so this is a new plan. Your plan ‘E2E planner plan’ is unchanged. Open it again from Your plans.
    Wait Until Keyword Succeeds    15s    250ms    Fops Text Should Not Start With    ${PLANS_BUTTON}    E2E planner plan
    Wait Until Keyword Succeeds    15s    250ms    Plan Saved More Than    ${plan_id}    ${n_before}
    # past the 2 s autosave: nothing more is written into the plan with another scenario
    Sleep    3s
    Plan Saves Should Keep Scenario    ${plan_id}
    # not open now; open the practice plan, then this one again from Your plans
    ${bar}=    Fops Plan Bar
    Fops Click    ${bar} [data-slot="fops-plans"]
    ${list}=    Wait For Role Element    dialog    Your plans
    ${row}=    Fops Item With Text    [data-slot="fops-plan-row"]    E2E planner plan
    Fops Text Should Not Contain    ${row}    Open now
    Click Role Element    button    Open STONE ANVIL sustainment plan    within=${list}
    Fops Text Should Match    ${PLANS_BUTTON}    ^STONE ANVIL sustainment plan
    ${bar}=    Fops Plan Bar
    Fops Click    ${bar} [data-slot="fops-plans"]
    ${list}=    Wait For Role Element    dialog    Your plans
    Click Role Element    button    Open E2E planner plan    within=${list}
    Fops Text Should Match    ${PLANS_BUTTON}    ^E2E planner plan
    Fops Text Should Contain    ${SAVE_STATE}    Saved
    ${tools}=    Fops Plan Tools
    ${scenario}=    Wait For Role Element    combobox    Scenario    within=${tools}
    Field Value Should Be    ${scenario}    test-task-force
    Plan Saves Should Keep Scenario    ${plan_id}

Draw Plan Rectangle
    [Documentation]    A rectangle on the map: right of Kip's tool card (it opens over the map's left side); below 1024 px
    ...                in the strip above the wrapped tool bar, left of the base-map switch.
    [Arguments]    ${n}    ${width}
    ${rect}=    Wait For Role Element    button    Rectangle    exact=${True}
    Click Element    ${rect}
    ${box}=    Element Box    ${FOPS_MAP} canvas
    ${tools}=    Element Box    ${rect}
    ${points}=    Evaluate
    ...    (lambda b, t, n, w: [[b['x'] + b['width'] * (0.25 if n else 0.05), max(b['y'], t['y'] - 56) + 8], [b['x'] + b['width'] * (0.4 if n else 0.2), max(b['y'], t['y'] - 56) + 40]] if w < 1024 else [[b['x'] + b['width'] * (0.55 if n else 0.6), b['y'] + b['height'] * (0.3 if n else 0.5)], [b['x'] + b['width'] * (0.7 if n else 0.75), b['y'] + b['height'] * (0.45 if n else 0.75)]])($box, $tools, int($n), int($width))
    FOR    ${point}    IN    @{points}
        Mouse Click At Point    ${point}[0]    ${point}[1]
    END

Last Saved Plan Id
    ${puts}=    Fops Captured Writes    PUT    /fops/plans/\\d+$
    Should Not Be Empty    ${puts}    The plan was not saved with a PUT /fops/plans/<id>.
    ${id}=    Evaluate    re.search(r'/fops/plans/(\\d+)$', $puts[-1]['url']).group(1)    modules=re
    RETURN    ${id}

Plan Save Scenarios
    [Documentation]    The scenario each save into the plan carried (body.fops.scenarioId), in order.
    [Arguments]    ${plan_id}
    ${puts}=    Fops Captured Writes    PUT    /fops/plans/${plan_id}$
    ${scenarios}=    Evaluate
    ...    (lambda a: [((json.loads(f.get('body') or '{}').get('body') or {}).get('fops') or {}).get('scenarioId') for f in a])($puts)
    ...    modules=json
    RETURN    ${scenarios}

Plan Saved More Than
    [Arguments]    ${plan_id}    ${count}
    ${scenarios}=    Plan Save Scenarios    ${plan_id}
    ${n}=    Get Length    ${scenarios}
    Should Be True    ${n} > ${count}    The change was not saved into plan ${plan_id} before the scenario changed.

Plan Saves Should Keep Scenario
    [Arguments]    ${plan_id}
    ${scenarios}=    Plan Save Scenarios    ${plan_id}
    ${other}=    Evaluate    [s for s in $scenarios if s != 'test-task-force']
    Should Be Empty    ${other}    Plan ${plan_id} was saved with another scenario: ${other}

Fops Text Should Not Start With
    [Arguments]    ${target}    ${start}
    ${text}=    Fops Text    ${target}
    ${starts}=    Evaluate    ($text or '').startswith($start)
    Should Not Be True    ${starts}    ${target} still reads "${text}".

Check New Plan For The Operation
    Open Future Ops    1440    900    step=gunny
    ${dialog}=    Fops New Plan Dialog
    # TEST Task Force has no LogC2 operation of its own: none is chosen; STONE ANVIL can be picked
    ${operation}=    Labelled Control    ${dialog}    Operation
    Fops Text Should Contain    ${operation}    Operation STONE ANVIL
    Name Placeholder Should Be    ${dialog}    TEST Task Force plan
    Fops Select Option Containing    ${operation}    STONE ANVIL
    Name Placeholder Should Be    ${dialog}    STONE ANVIL plan
    Click Role Element    button    Start the plan    within=${dialog}
    Scope Should Show Text    body    Saved as STONE ANVIL plan
    # the bar names the plan now open
    Fops Accessible Name Should Match    ${PLANS_BUTTON}    ^STONE ANVIL plan(, \\d+ waiting for your approval)?$

Check Coming Back Opens The Last Plan
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    step=gunny
    ${bar}=    Fops Plan Bar
    # nothing worked on yet: the list, no "Not saved yet" draft name
    Fops Accessible Name Should Match    ${PLANS_BUTTON}    ^Your plans \\(1\\), 1 waiting for your approval$
    Fops Click    ${bar} [data-slot="fops-plans"]
    ${list}=    Wait For Role Element    dialog    Your plans
    Click Role Element    button    Open STONE ANVIL sustainment plan    within=${list}
    Fops Accessible Name Should Match    ${PLANS_BUTTON}    ^STONE ANVIL sustainment plan(, \\d+ waiting for your approval)?$
    # away and back
    Goto E2E App    ${FOPS_TEST_SCENARIO}
    Wait For Fops Step    gunny
    Scope Should Show Text    body    Opened STONE ANVIL sustainment plan, the plan you worked on last.
    ${bar}=    Fops Plan Bar
    Fops Accessible Name Should Match    ${PLANS_BUTTON}    ^STONE ANVIL sustainment plan(, \\d+ waiting for your approval)?$
    Verify Role Element Visible    button    Start a new plan    within=${bar}
    Fops Text Should Contain    ${SAVE_STATE}    Saved

Check Approver Apps Tile
    [Documentation]    The Apps page's Future ops tile says a plan waits for this person's approval.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    roles=${FOPS_S4}
        Add CDP Init Script    ${FOPS_SWITCH_ON_JS}
    ELSE
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    runtime_monitors=${True}
        Block App Writes    ${FOPS_WRITES}
    END
    Goto E2E App    protected/apps
    IF    not ${is_mock}
        ${tile}=    Run Keyword And Return Status    Fops Should Be Shown    ${APP_TILE}    timeout=45s
        Skip If    not ${tile}    The live Apps page shows no Future ops tile for this account.
        ${waiting}=    Run Keyword And Return Status    Fops Should Be Shown    ${APP_TILE} [data-slot="app-waiting"]
        Skip If    not ${waiting}    Nothing in the live Future ops waits for this account's approval.
        # The line is there either way: it reads "Nothing waiting" when nothing waits.
        Sleep    2s
        ${words}=    Fops Text    ${APP_TILE} [data-slot="app-waiting"]
        Skip If    'waiting on you' not in ($words or '')    Nothing in the live Future ops waits for this account's approval (${words}).
    END
    Fops Text Should Match    ${APP_TILE} [data-slot="app-waiting"]    waiting on you    timeout=45s
    Live Fops Writes Should Not Have Been Tried

Check Approver Sees What Waits
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Future Ops    ${width}    ${height}
    ${waiting}=    Set Variable    [data-slot="fops-awaiting"]
    Fops Plan Tools
    IF    not ${is_mock}
        ${any}=    Run Keyword And Return Status    Fops Should Be Shown    ${waiting}
        Skip If    not ${any}    Nothing in the live Future ops waits for this account's approval.
        Verify Role Element Visible    heading    /^Waiting for your approval \\(\\d+\\)$/    within=${waiting}
        # live: what waits is read, not opened
        Fops No Sideways Scroll    0
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    Verify Role Element Visible    heading    Waiting for your approval (1)    exact=${True}    within=${waiting}
    Fops Text Should Contain    ${waiting}    STONE ANVIL sustainment plan
    Fops Text Should Contain    ${waiting}    STONE ANVIL sustainment plan: 1 step waiting
    Fops Text Should Contain    ${waiting}    Next: Problem framing
    Click Role Element    button    Open STONE ANVIL sustainment plan    within=${waiting}
    Fops Accessible Name Should Match    [data-slot="fops-plans"]    ^STONE ANVIL sustainment plan(, \\d+ waiting for your approval)?$
    Fops No Sideways Scroll    0

Check Empty Plan List
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    seed_js=${EMPTY_PLANS_SEED}
    # a unit with no plans: why, in plain words, and what to do
    Fops Text Should Contain    [data-slot="fops-no-plans"]    Plans are shown for your unit and the units under it.
    Fops Count Should Be    [data-slot="fops-awaiting"]    0

Check Nothing Sent Before Approval
    [Documentation]    Kip's Movement and Transition in GLADM: nothing goes before the decision is approved.
    ${is_mock}=    Is Mock Mode
    Open Future Ops    1440    900    step=gunny
    # not saved: the card says to save first
    Open Fops Step    movement
    Fops Text Should Contain    ${OUTPUTS}    Save the plan
    IF    not ${is_mock}
        # live: stops before the plan is saved
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    Fops Save Plan As    E2E outputs plan
    # saved, nothing decided: the plan's own answer
    Fops Text Should Be    ${OUTPUTS} [data-slot="fops-outputs-decision"]    No approved COA decision yet.
    Fops Text Should Contain    ${OUTPUTS} [data-slot="fops-outputs-reason"]    wait for the commander
    ${tmrs}=    Wait For Role Element    button    Make draft TMRs    within=${OUTPUTS}
    Fops Should Be Enabled    ${tmrs}    ${False}
    Open Fops Step    transition
    Fops Should Be Enabled    ${HANDOFF}    ${False}

Check Decision Recorded And Approved
    [Documentation]    Kip's Run solves through GLADM's Plan the move and the run is linked to COA 1; Decide records the
    ...                planners' decision (who and which section said before the press); the planner can't approve it, a
    ...                second person (another mock actor with an approver role) can.
    Open Future Ops    1440    900    step=gunny
    Fops Save Plan As    E2E decision plan
    Scope Should Show Text    body    Saved as E2E decision plan
    Open Fops Step    run
    Fops Run COA
    Scope Text Should Match    body    ${LINKED}    timeout=60s
    Open Fops Step    decide
    Fill Role Element    textbox    Rationale    Closes on time with no lift gaps    within=${PANEL}
    Fops Text Should Contain    ${PANEL} [data-slot="fops-decide-actor"]    You record it as Sgt Alex Mock, G-4 (Supervisor).
    Click Role Element    button    Record the decision    within=${PANEL}
    Fops Text Should Contain    ${PANEL} [data-slot="fops-decide-done"]
    ...    Recorded in GLADM: COA 1 is the planners' decision and Compare and decide is complete.
    Fops Text Should Match    ${PANEL}    entered by Sgt Alex Mock, G-4,\\s
    ${card}=    Set Variable    ${PANEL} [data-slot="fops-decision"]
    Fops Text Should Contain    ${card} [data-slot="fops-decision-recorded"]    COA 1 is the planners' decision (G-4
    Role Should Be Gone    button    /Record COA 1|Say Compare and decide/    within=${card}
    # the planner who recorded it can't approve it; a second person can
    Role Should Be Gone    button    /Approve COA 1/    within=${card}
    Execute Javascript    localStorage.setItem('gladm.mock.futureOps.actor', 'Maj Second Approver');
    Open Fops Step    decide
    Open Fops Step    products
    Open Fops Step    decide
    Click Role Element    button    Approve COA 1 as the decision    within=${card}
    Fops Text Should Contain    ${card} [data-slot="fops-decision-done"]    COA 1, approved by

Check Gunny Docked
    [Documentation]    Kip's Gunny view opens first, docked: his draft on top, GLADM's Gunny under it; a step, then Needs
    ...                you: Gunny docks beside that step and is told it (mock: a question, its answer, the same
    ...                conversation as the top bar's Gunny, and the draft brought back).
    ${is_mock}=    Is Mock Mode
    Open Future Ops    1440    900    seed_js=${GUNNY_SEEN_SEED}    step=gunny    runtime_monitors=${True}
    Fops Attribute Should Be    ${PANEL}    data-step    gunny
    Fops Attribute Should Be    ${PANEL}    data-gunny    ${EMPTY}
    Verify Role Element Visible    heading    Draft plan ready for review    within=${PANEL}
    IF    not ${is_mock}
        # GLADM's Gunny docks only where the assistant is open to the account (GET /ai/status available).
        ${ai}=    Api Call    GET    /ai/status
        ${available}=    Evaluate    200 <= $ai['status'] < 300 and isinstance($ai.get('body'), dict) and $ai['body'].get('available') is True
        Skip If    not ${available}    GLADM's assistant (Gunny) is not available on this site for this account (GET /ai/status: ${ai}[status]).
    END
    Verify Role Element Visible    region    Ask Gunny    within=${PANEL}
    Role Should Be Gone    textbox    Ask Gunny    within=${PANEL}
    # a step, then Needs you: Gunny docks beside that step and is told it
    Open Fops Step    maneuver
    Fops Attribute Should Be    ${PANEL}    data-gunny    ${None}
    Fops Click    [data-slot="fops-needs"]
    Fops Attribute Should Be    ${PANEL}    data-gunny    ${EMPTY}
    Fops Attribute Should Be    ${PANEL}    data-step    maneuver
    ${chat}=    Wait For Role Element    region    Ask Gunny    within=${PANEL}
    ${about}=    Fops Child    ${chat}    [data-slot="assistant-about-page"]
    Fops Text Should Contain    ${about}    Maneuver · COA 1
    IF    not ${is_mock}
        # live: stops before a question is sent to GLADM's assistant
        Fops No Sideways Scroll    0
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    Fill Role Element    textbox    Your question    Are trucks short on this step?    within=${chat}
    ${question}=    Wait For Role Element    textbox    Your question    within=${chat}
    Press Keys    ${question}    RETURN
    Scope Text Should Match    ${chat}    14 trucks available today
    ${asked}=    Fops Captured Writes    POST    /ai/chat/stream$
    Should Not Be Empty    ${asked}    No question was sent to the assistant.
    ${records}=    Evaluate    json.loads($asked[-1]['body']).get('pageRecords') or {}    modules=json
    Should Be Equal    ${records}[fopsStep]    maneuver
    Should Be Equal    ${records}[fopsCoa]    COA-1
    # the same conversation as the top bar's Gunny
    Click Role Element    button    Gunny (AI assistant)
    ${top}=    Wait For Role Element    dialog    Gunny    exact=${True}
    Scope Should Show Text    ${top}    Are trucks short on this step?
    Press Key Combo    Escape
    Role Should Be Gone    dialog    Gunny    exact=${True}
    # asking folded the draft to give the answer room; Show brings it back, and Review in it opens that step
    Click Role Element    button    /^Show the draft/    within=${PANEL}
    Click Role Element    button    Review    exact=${True}    within=${PANEL} [data-slot="fops-gunny-draft"]
    Fops Attribute Should Be    ${PANEL}    data-gunny    ${None}
    Fops No Sideways Scroll    0

Check Foundation Questions And Unit Calculators
    [Documentation]    On GLADM's scenario for the unit: Gunny's draft sums up L-1 to L-18; Task organization's own
    ...                questions and the T/O & T/E card; All data's T/O and T/E tables; Assume's force basis; Supplies'
    ...                calculators per unit and task, and where the plan's demand comes from.
    ${is_mock}=    Is Mock Mode
    Open Future Ops    1440    900    path=protected/future-ops    seed_js=${GUNNY_SEEN_SEED}    step=gunny
    Scope Should Show Text    ${PANEL}    Foundation logistics questions · L-1 to L-18
    # Task organization: the step's own questions (folded) and the T/O & T/E card from GLADM's billets, people and T/E
    Open Fops Step    org
    ${questions}=    Set Variable    ${PANEL} details.lq
    Fops Text Should Contain    ${questions} summary    Foundation logistics questions at this step
    IF    ${is_mock}
        Scope Should Show Text    ${PANEL}    T/O & T/E · CLB-92 (prac) and below
        Fops Text Should Contain    ${PANEL}    deadlined
    ELSE
        Scope Text Should Match    ${PANEL}    ^T/O & T/E ·\\s
    END
    Fops Text Should Contain    ${PANEL}    assigned of authorized
    Fops Click    ${questions} summary
    Fops Should Be Shown    ${questions} [data-lq]
    # All data: the T/O and T/E tables (counts only)
    Click Role Element    button    All data    exact=${True}    within=${PANEL}
    Fops Text Should Contain    ${ALL_DATA}    T/O: people by pay grade and MOS
    Fops Text Should Contain    ${ALL_DATA}    T/E: equipment by TAMCN
    Click Role Element    button    Hide data    exact=${True}    within=${PANEL}
    Fops Count Should Be    ${ALL_DATA}    0
    # Assume: the force basis the calculators count
    Open Fops Step    assume
    Scope Should Show Text    ${PANEL}    Force basis · people the plan counts
    # Supplies: GLADM's supply calculators per subordinate unit and task (they work figures out; nothing is saved)
    Open Fops Step    supplies
    Scope Text Should Match    ${PANEL}    ^Requirements per unit and task
    Click Role Element    button    /^Run for \\d+ units?$/    within=${PANEL}
    Scope Text Should Match    ${PANEL}    ^ran\\s    timeout=20s
    IF    ${is_mock}    Scope Text Should Match    ${PANEL}    water [\\d,]+ gal
    # GLADM's card under it names where the plan's demand comes from: the unit calculators
    ${source}=    Wait For Role Element    region    Where the demand comes from    within=${PANEL}
    IF    ${is_mock}
        Fops Text Should Contain    ${source}    From the unit calculators, factors practice-2026-11-15 (PRACTICE)
        ${units}=    Wait For Role Element    list    Units of the force    within=${source}
        Fops Text Should Contain    ${units}    CLB-92 A Co (prac)
    ELSE
        Fops Text Should Contain    ${source}    From the unit calculators
        Verify Role Element Visible    list    Units of the force    within=${source}
    END
    Fops No Sideways Scroll    0
    Live Fops Writes Should Not Have Been Tried

Check Equipment Fill
    [Documentation]    Equipment fill on Task Org: the shortfall on GLADM's own T/E, the practice EDL loaded and pinned,
    ...                where to fill from, the distribution worked out, confirmed, and draft TMRs.
    Open Future Ops    1440    900    seed_js=${GUNNY_SEEN_SEED}
    Open Fops Step    org
    ${card}=    Set Variable    ${PANEL} [data-slot="fops-equipment"]
    Fops Text Should Contain    ${card}    Save the plan
    Fops Save Plan As    E2E equipment fill
    # the shortfall on GLADM's own T/E first (no EDL pinned), biggest gap first
    Fops Text Should Contain    ${card}    No EDL is pinned
    Fops Text Should Contain    ${card} [data-slot="fops-equipment-totals"]    7 items short
    Fops Text Should Contain    ${card} [data-slot="fops-equipment-table"] tbody tr    3 short
    # load the practice EDL: check the columns, then load and pin
    Click Role Element    button    Load an EDL    within=${card}
    ${file}=    Set Variable    ${TEMPDIR}${/}e2e-wp06-edl${/}UNCLASSIFIED-PRACTICE-DATA-edl-summary.csv
    Create File    ${file}    UNCLASSIFIED//PRACTICE DATA\nUIC,TAMCN,Authorized Qty (T/E)\n
    ${input}=    Labelled Control    ${card}    The list (unit × TAMCN)
    Choose File    ${input}    ${file}
    Click Role Element    button    Check the columns    within=${card}
    Fops Text Should Contain    ${card} [data-slot="fops-equipment-edl-preview"]    125 of 125 rows read
    Click Role Element    button    Load and pin    within=${card}
    Fops Text Should Contain    ${card} [data-slot="fops-equipment-edl-pinned"]    Practice data
    # where to fill from: donors with road time and serials
    Click Role Element    button    Where to fill from    within=${card}
    Fops Text Should Contain    ${card} [data-slot="fops-equipment-sources"]    can fill 6 of 7 short items
    # work it out, then confirm, then draft TMRs
    Click Role Element    button    Work out the distribution    within=${card}
    Fops Text Should Contain    ${card} [data-slot="fops-equipment-results"]
    ...    5 of 5 short items filled in 2 moves; 2 still short    timeout=60s
    Role Should Be Gone    button    Make draft TMRs    within=${card}
    ${note}=    Labelled Control    ${card}    Note (why it is right)
    Fill Field    ${note}    S-4 checked the donors
    Click Role Element    button    Confirm the proposal    within=${card}
    Fops Text Should Contain    ${card} [data-slot="fops-equipment-confirmed"]    Confirmed by
    Click Role Element    button    Make draft TMRs    within=${card}
    Fops Text Should Contain    ${card} [data-slot="fops-equipment-drafts"]    Draft TMR-PR-1001
    Fops No Sideways Scroll    0

Check One GLADM Page
    [Documentation]    One GLADM page on laptops, tablets and phones: nothing in the workspace scrolls up and down on its
    ...                own (the map's own lists aside); a long step runs at its full length and the page scrolls; Back /
    ...                Next stay in reach; All data in the page, brought into view.
    [Arguments]    ${width}    ${height}
    Open Future Ops    ${width}    ${height}    step=gunny
    Inner Scrollers Should Be None
    # a long step (Kip's unit tree): it runs at its full length and the page scrolls
    Open Fops Step    org
    Inner Scrollers Should Be None
    ${scrolls}=    Execute Javascript
    ...    const m = document.getElementById('main-content'); return !!m && m.scrollHeight > m.clientHeight;
    Should Be True    ${scrolls}    The page (main) does not scroll with the long step.
    # Back / Next stay in reach while the step is in view: 600 px down into the step
    Execute Javascript
    ...    const m = document.getElementById('main-content'); const step = m.querySelector('${PANEL}');
    ...    const top = step ? step.getBoundingClientRect().top - m.getBoundingClientRect().top + m.scrollTop : 0; m.scrollTo(0, top + 600);
    ${looks}=    Wait For Role Element    button    /Looks good/    within=${PANEL}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be In Viewport    ${looks}    Looks good    full=${False}
    IF    ${width} >= 1024
        # laptops: the step bar and the map stay in view beside the step
        ${bar}=    Fops Element    ${FOPS_STEP_BAR}
        Element Should Be In Viewport    ${bar}    The step bar    full=${False}
        ${map}=    Fops Element    ${FOPS_MAP}
        Element Should Be In Viewport    ${map}    The map    full=${False}
    END
    # All data: Kip's tables in the page at their full length, brought into view
    Open Fops Step    network
    Click Role Element    button    All data    exact=${True}    within=${PANEL}
    Fops Text Should Contain    ${ALL_DATA}    All data
    ${data}=    Fops Element    ${ALL_DATA}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be In Viewport    ${data}    All data    full=${False}
    Inner Scrollers Should Be None
    Fops No Sideways Scroll    0
    Live Fops Writes Should Not Have Been Tried

Inner Scrollers Should Be None
    ${inner}=    Execute Javascript
    ...    const root = document.querySelector('[data-slot="fops-workspace"]'); if (!root) return ['no fops-workspace'];
    ...    return [root, ...root.querySelectorAll('*')].filter(function (el) { return !el.closest('[data-slot="fops-map"], .maplibregl-map') && el.checkVisibility(); })
    ...    .filter(function (el) { const y = getComputedStyle(el).overflowY; return (y === 'auto' || y === 'scroll') && el.scrollHeight > el.clientHeight + 1; })
    ...    .map(function (el) { return el.tagName.toLowerCase() + '.' + (el.getAttribute('data-slot') || String(el.className).slice(0, 60)); });
    Should Be Empty    ${inner}    Something in the workspace scrolls up and down on its own: ${inner}

# ==============================================================================
# WP-06 · future-ops (GLADM's native Future ops)
# ==============================================================================
Check Native Start A Plan
    [Documentation]    An S-4 opens Future ops from the Apps page, lands on its plans; New plan fills the name and mission
    ...                from the one LogC2 operation in planning (mock: STONE ANVIL); mock: Start planning, the step marked
    ...                complete with gaps, the next step from the rail (the Step list on a phone).
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Native Future Ops    ${width}    ${height}    protected/apps
    Fops Should Be Shown    [data-slot="apps-page"]    timeout=45s
    IF    not ${is_mock}
        ${tile}=    Run Keyword And Return Status    Fops Should Be Shown    ${APP_TILE}
        Skip If    not ${tile}    The live Apps page shows no Future ops tile for this account.
    END
    Fops Text Should Contain    ${APP_TILE}    Future ops
    Fops Click    ${APP_TILE} a
    # the plans, and New plan
    Native Future Ops Should Show    1    Future ops
    IF    ${is_mock}
        Verify Role Element Visible    link    ${NATIVE_PLAN}    exact=${True}
    END
    Fops Page Checked
    Fops Click    [data-slot="fops-new-plan"]
    # New plan: the one operation in planning is picked and fills the name and mission
    Native Future Ops Should Show    1    New plan
    ${name}=    Labelled Control    main    Plan name
    IF    ${is_mock}
        Field Value Should Be    ${name}    Operation STONE ANVIL (practice) plan
        ${section}=    Labelled Control    main    Your section
        Field Value Should Be    ${section}    S-4
    END
    Fops Page Checked
    IF    not ${is_mock}
        # live: stops before Start planning (a new plan)
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    Fops Click    [data-slot="fops-start"]
    # Problem framing: the mission, where the step is, GLADM's pages for it, what is coming next
    Verify Role Element Visible    heading    Problem framing    exact=${True}    level=${2}    timeout=45
    Wait For Url Pattern    /protected/future-ops/\\d+/problem-framing$
    Scope Should Show Text    body    For Operation STONE ANVIL (practice)
    Fops Page Checked
    ${state}=    Labelled Control    main    Step is
    Select From List By Value    ${state}    GAPS
    ${note}=    Labelled Control    main    Note    exact=${True}
    Fill Field    ${note}    No Class IV figures yet
    Fops Click    [data-slot="fops-step-save"]
    Fops Text Should Contain    [data-slot="fops-step-state"]    Last set by
    Fops Text Should Contain    [data-slot="fops-step-state"]    Complete with gaps
    # the next step: from the rail, or the Step list on a phone
    IF    ${width} < 768
        ${step}=    Labelled Control    body    Step    exact=${True}
        Select From List By Value    ${step}    coa-development
    ELSE
        Fops Attribute Should Be    [data-slot="fops-step-rail"] a    data-state    GAPS
        Click Role Element    link    /Course of action development/    within=[data-slot="fops-step-rail"]
    END
    Verify Role Element Visible    heading    Course of action development    exact=${True}    level=${2}
    Fops Click    [data-slot="fops-step-current"]
    Fops Count Should Be    [data-slot="fops-step-current"]    0
    Verify Role Element Visible    link    /Plan the move/
    Fops Page Checked

Check Native Revisions
    [Documentation]    Save revision with a note, an old revision read-only beside the plan now, Restore after a confirm
    ...                that says what changes (a new revision; nothing deleted).
    [Arguments]    ${width}    ${height}
    Open Native Future Ops    ${width}    ${height}    protected/future-ops/501/problem-framing
    ${panel}=    Set Variable    [data-slot="fops-revisions"]
    Fops Count Should Be    ${panel} [data-slot="fops-revision"]    3    timeout=45s
    Fops Text Should Contain    ${panel} [data-slot="fops-revision"][data-number="3"]    D-Day changed
    # Save revision: a name to start from, an optional note
    ${name}=    Labelled Control    ${panel}    Revision name
    Fill Field    ${name}    Before the S-3 brief
    ${note}=    Labelled Control    ${panel}    Revision note
    Fill Field    ${note}    Class IV still missing
    Fops Click    ${panel} [data-slot="fops-save-revision-button"]
    Scope Should Show Text    ${panel}    Saved as revision 4.
    Fops Text Should Contain    ${panel} [data-slot="fops-revision"]    Before the S-3 brief
    Fops Page Checked
    # an old revision, read-only, beside the plan now; Restore asks first and says what changes
    Click Role Element    button    View revision 1: Plan started    within=${panel}
    Fops Text Should Contain    ${panel} [data-slot="fops-revision-content"]    OBJ FLINT.
    ${compared}=    Wait For Role Element    region    Compared with the plan now    within=${panel}
    Fops Text Should Contain    ${compared}    D-Day
    Fops Page Checked
    Fops Click    ${panel} [data-slot="fops-revision-restore"]
    ${dialog}=    Wait For Role Element    alertdialog    Restore revision 1?
    Fops Text Should Contain    ${dialog}    Nothing is deleted.
    Click Role Element    button    Restore    exact=${True}    within=${dialog}
    Scope Text Should Match    ${panel}    Restored\\. The plan is now as it was in revision 1
    Fops Click    ${panel} [data-slot="fops-revision-back"]
    Fops Count Should Be    ${panel} [data-slot="fops-revision"]    5
    Fops Text Should Contain    ${panel} [data-slot="fops-revision"]    Restored revision 1
    Fops Page Checked

Check No Future Ops For An Event Manager
    [Arguments]    ${width}    ${height}
    Open Native Future Ops    ${width}    ${height}    protected/apps    roles=${EVENT_MANAGER_ROLES}    as_role_login=${True}
    Fops Should Be Shown    [data-slot="apps-page"]    timeout=45s
    Fops Should Be Shown    [data-slot="app-tile"]
    Fops Count Should Be    ${APP_TILE}    0

# ==============================================================================
# WP-06 · future-ops-approve (mock only)
# ==============================================================================
Set Mock Actor
    [Documentation]    Who the mock API takes as signed in (gladm.mock.futureOps.actor).
    [Arguments]    ${name}
    Execute Javascript    localStorage.setItem('gladm.mock.futureOps.actor', arguments[0]);    ARGUMENTS    ${name}

As Mock Person
    [Documentation]    asPerson: as ${actor}, through the mock API in this page: prepare (a Ship-to-shore COA, both COAs
    ...                linked to Plan the move's practice runs 9101 and 9102, compared, Ship-to-shore recommended and step
    ...                4 marked complete) or change (step 1's part of the plan, the mission, changed).
    [Arguments]    ${actor}    ${work}
    ${statuses}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1]; const actor = arguments[0]; const work = arguments[1];
    ...    localStorage.setItem('gladm.mock.futureOps.actor', actor);
    ...    const api = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const send = function (method, path, body) { return fetch(api + path, {method: method, credentials: 'include', headers: {'Content-Type': 'application/json'}, body: body === undefined ? undefined : JSON.stringify(body)}); };
    ...    const plan = async function () { return (await send('GET', '/fops/plans/501')).json(); };
    ...    (async function () { const out = [];
    ...    if (work === 'prepare') {
    ...    out.push((await send('POST', '/fops/plans/501/coas', {name: 'Ship-to-shore', changes: {naval: true}})).status);
    ...    out.push((await send('POST', '/fops/plans/501/coas/coa-1/runs', {runId: 9101})).status);
    ...    out.push((await send('POST', '/fops/plans/501/coas/coa-2/runs', {runId: 9102})).status);
    ...    const compared = await send('POST', '/plans/mip/compare', {runIds: [9101, 9102]});
    ...    out.push(compared.status === 202 ? 200 : compared.status);
    ...    const comparisonId = (await compared.json()).id; const p = await plan();
    ...    const recommendation = {coaKey: 'coa-2', coaName: 'Ship-to-shore', runId: 9102, baselineCoaKey: 'coa-1', comparisonId: comparisonId, comparedRunIds: [9101, 9102], sustainable: 'unknown', closes: 'yes', reason: 'All on time; ships take the load off MSR TIN.', section: 'S-4', setAt: new Date().toISOString()};
    ...    out.push((await send('PUT', '/fops/plans/501', {version: p.version, body: Object.assign({}, p.body, {recommendation: recommendation})})).status);
    ...    out.push((await send('PUT', '/fops/plans/501/workflow/steps/COMPARE_DECIDE', {state: 'COMPLETE'})).status);
    ...    } else {
    ...    const p = await plan(); const body = Object.assign({}, p.body, {mission: p.body.mission + ' Hold OBJ SHALE until relieved.'});
    ...    out.push((await send('PUT', '/fops/plans/501', {version: p.version, body: body})).status); }
    ...    return out; })().then(done, function (e) { done([String(e)]); });
    ...    ARGUMENTS    ${actor}    ${work}
    FOR    ${status}    IN    @{statuses}
        Should Be True    $status in (200, 201)    A mock API call answered ${status} (${statuses}).
    END

Solve Ship-To-Shore Again
    [Documentation]    solveAgain: the planner (Sgt Rivera) solves Ship-to-shore again in Plan the move and links the new
    ...                run to COA 2 (mock API). Returns the new run's id.
    ${run}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    localStorage.setItem('gladm.mock.futureOps.actor', 'Sgt Rivera');
    ...    const api = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const send = function (method, path, body) { return fetch(api + path, {method: method, credentials: 'include', headers: {'Content-Type': 'application/json'}, body: body === undefined ? undefined : JSON.stringify(body)}); };
    ...    (async function () { const run = await (await send('POST', '/plans/mip', {name: 'Ship-to-shore', instance: {}})).json();
    ...    for (let i = 0; i < 20; i++) { const r = await (await send('GET', '/plans/mip/' + run.id)).json(); if (r.status === 'DONE') break; }
    ...    const linked = await send('POST', '/fops/plans/501/coas/coa-2/runs', {runId: run.id});
    ...    return linked.status === 200 ? run.id : -linked.status; })().then(done, function (e) { done(String(e)); });
    Should Be True    $run > 0    Solving Ship-to-shore again failed (${run}).
    RETURN    ${run}

Check G-4 Approves Step And Decision
    [Documentation]    A G-4 who did not do the work approves step 1 and the decision; a later change to step 1's part
    ...                puts both out of date.
    [Arguments]    ${width}    ${height}
    Open Native Future Ops    ${width}    ${height}    protected/future-ops    roles=${G4_ROLES}
    Native Future Ops Should Show    1    Future ops
    As Mock Person    Sgt Rivera    prepare
    Set Mock Actor    Capt Lee
    # step 1: approve problem framing (the S-4 marked it complete with gaps)
    Open Native Plan Step In App    problem-framing    Problem framing
    ${gate}=    Set Variable    [data-slot="fops-gate"]
    Fops Text Should Contain    ${gate}    Not approved yet
    Fops Text Should Contain    ${gate}    It sends nothing to units and issues no orders.
    ${why}=    Labelled Control    ${gate}    Why (optional)
    Fill Field    ${why}    Gaps are known; the S-4 owns the Class IV figures.
    Fops Click    ${gate} [data-slot="fops-gate-approve"]
    Fops Attribute Should Be    ${gate}    data-status    approved
    Fops Text Should Contain    ${gate}    By Capt Lee (MEF G-4)
    Fops Page Checked
    # step 4: approve the decision, the recommended COA
    Open Native Plan Step In App    compare-decide    Compare and decide
    ${decision}=    Wait For Role Element    region    The decision    timeout=30
    Fops Text Should Contain    ${decision}    Recommended by the S-4: Ship-to-shore
    ${approve}=    Fops Child    ${decision}    [data-slot="fops-gate-approve"]
    Click Element    ${approve}
    Fops Text Should Contain    ${decision}    Decision: Ship-to-shore approved on version
    Fops Text Should Match    ${decision}    From comparison \\d+, move plan 9102\\.
    Fops Text Should Contain    [data-slot="fops-recommendation"]    not the decision
    Fops Page Checked
    # the S-4 changes step 1's part (the mission): step 1 and the decision after it are out of date, approve again
    As Mock Person    Sgt Rivera    change
    Set Mock Actor    Capt Lee
    Open Native Plan Step In App    problem-framing    Problem framing
    Fops Attribute Should Be    ${gate}    data-status    stale
    Fops Text Should Match    [data-slot="fops-gate-stale"]    Out of date: approved on version \\d+, plan is now version \\d+
    Fops Text Should Contain    [data-slot="fops-gate-stale"]    This step’s part of the plan was changed after it was approved.
    Fops Text Should Be    ${gate} [data-slot="fops-gate-approve"]    Approve this step again
    IF    ${width} >= 768
        Fops Should Be Shown    [data-slot="fops-step-rail"] [data-gate="stale"]
    END
    Fops Page Checked

Check Recommend Again Before Approval
    [Documentation]    The planner solved the recommended COA again: the planner is asked to recommend again; the second
    ...                person's approve button is there but off, with why and who acts.
    [Arguments]    ${width}    ${height}
    Open Native Future Ops    ${width}    ${height}    protected/future-ops    roles=${G4_ROLES}
    Native Future Ops Should Show    1    Future ops
    As Mock Person    Sgt Rivera    prepare
    ${newer}=    Solve Ship-To-Shore Again
    # the planner sees the prompt on the recommendation
    Open Native Plan Step In App    compare-decide    Compare and decide
    ${prompt}=    Set Variable    [data-slot="fops-recommend-again"]
    Fops Text Should Contain    ${prompt}    Ship-to-shore was solved again after it was recommended (now move plan ${newer})
    Fops Text Should Contain    ${prompt}    Compare again and recommend again
    Fops Page Checked
    # the second person: the approve button is there but off, with why and who acts
    Set Mock Actor    Capt Lee
    Open Native Plan Step In App    problem-framing    Problem framing
    Open Native Plan Step In App    compare-decide    Compare and decide
    ${decision}=    Wait For Role Element    region    The decision    timeout=30
    ${stale}=    Fops Child    ${decision}    [data-slot="fops-gate-rec-stale"]
    Fops Text Should Contain    ${stale}    Recommend again before approving
    Fops Text Should Contain    ${stale}
    ...    The planner solved again after recommending. They need to compare and recommend again before this can be approved.
    ${who}=    Fops Child    ${stale}    [data-slot="fops-gate-rec-stale-who"]
    Fops Text Should Contain    ${who}    Who acts: the planners
    ${approve}=    Fops Child    ${decision}    [data-slot="fops-gate-approve"]
    Fops Should Be Enabled    ${approve}    ${False}
    Fops Page Checked

# ==============================================================================
# WP-06 · future-ops-archive (mock only)
# ==============================================================================
Check Native Archive And Bring Back
    [Arguments]    ${width}    ${height}
    Open Native Future Ops    ${width}    ${height}    protected/future-ops/501/problem-framing
    Native Future Ops Should Show    2    Problem framing
    # Archive this plan: the confirm says what it does; Keep it on the list changes nothing
    ${archive}=    Set Variable    [data-slot="fops-plan-archive"]
    Fops Text Should Be    ${archive}    Archive this plan
    Fops Click    ${archive}
    ${dialog}=    Wait For Role Element    alertdialog    Archive “${NATIVE_PLAN}”?
    Fops Text Should Contain    ${dialog}    It leaves the plans list and becomes read-only.
    Fops Text Should Contain    ${dialog}    Nothing is deleted
    Fops Page Checked
    Click Role Element    button    Keep it on the list    within=${dialog}
    Role Should Be Gone    alertdialog    Archive “${NATIVE_PLAN}”?
    Fops Click    ${archive}
    ${dialog}=    Wait For Role Element    alertdialog
    Click Role Element    button    Archive plan    within=${dialog}
    # back on the plans list, with a confirmation; the plan is off the list
    Wait For Url Pattern    /protected/future-ops/?$
    Scope Should Show Text    body    Archived “${NATIVE_PLAN}”.
    Scope Should Show Text    body    No plans yet
    # Show archived: the plan, read-only, with when; it opens read-only
    Click Role Element    checkbox    Show archived
    ${archived}=    Set Variable    [data-slot="fops-archived-plans"]
    Verify Role Element Visible    link    ${NATIVE_PLAN}    exact=${True}    within=${archived}
    Fops Page Checked
    Click Role Element    link    ${NATIVE_PLAN}    exact=${True}    within=${archived}
    ${note}=    Set Variable    [data-slot="fops-plan-archived"]
    Fops Text Should Contain    ${note}    This plan is archived: you can read it, but not change it.
    Fops Count Should Be    ${archive}    0
    Fops Count Should Be    [data-slot="fops-step-save"]    0
    Fops Page Checked
    # Bring back, from the plan: it can be changed again and is on the list
    Click Role Element    button    Bring back    within=${note}
    Scope Should Show Text    body    “${NATIVE_PLAN}” is back on the plans list.
    Fops Should Be Shown    ${archive}
    Fops Count Should Be    ${note}    0
    # ...and from the list: archive again, then Bring back under Show archived
    Fops Click    ${archive}
    ${dialog}=    Wait For Role Element    alertdialog
    Click Role Element    button    Archive plan    within=${dialog}
    Wait For Url Pattern    /protected/future-ops/?$
    Click Role Element    checkbox    Show archived
    Click Role Element    button    Bring back ${NATIVE_PLAN}
    Scope Should Show Text    body    No archived plans.
    ${table}=    Wait For Role Element    table    /Your unit’s plans/
    Verify Role Element Visible    link    ${NATIVE_PLAN}    exact=${True}    within=${table}
    Fops Page Checked

# ==============================================================================
# WP-06 · future-ops-calculated-demand, future-ops-framing, future-ops-force, future-ops-coas (live: read only)
# ==============================================================================
Check Calculated Demand
    [Documentation]    What the force needs, with the working; mock: a climate changes the basis, and Put in the plan /
    ...                Stop using it.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Native Plan Step    ${width}    ${height}    coa-development    Course of action development
    ${panel}=    Set Variable    [data-slot="fops-calculated-demand"]
    Fops Should Be Shown    ${panel}    timeout=45s
    IF    ${is_mock}
        Fops Text Should Contain    ${panel} [data-slot="fops-demand-totals"]    2,412 gal
        Fops Text Should Contain    ${panel} [data-slot="fops-demand-basis"]    12 Nov to 20 Nov (9 days)
        Fops Text Should Contain    ${panel}    Needs weapon counts
        ${unit}=    Wait For Role Element    article    CLB-92    exact=${True}    within=${panel}
    ELSE
        Fops Text Should Match    ${panel} [data-slot="fops-demand-totals"]    \\S
        Fops Text Should Match    ${panel} [data-slot="fops-demand-basis"]    \\S
        ${units}=    Count Role Elements    article    within=${panel}
        Skip If    ${units} == 0    The live plan's calculated demand has no unit to show the working for.
        ${unit}=    Wait For Role Element    article    within=${panel}
    END
    Fops Click Text    ${unit}    How we got this
    ${explain}=    Fops Child    ${unit}    [data-slot="fops-demand-explain"]
    IF    ${is_mock}
        Fops Text Should Contain    ${explain}    Water: 40 people × 6 gal a person a day × 9 days \= 2160 gal
    ELSE
        Fops Should Be Shown    ${explain}
    END
    Fops Page Checked
    IF    not ${is_mock}
        # live: stops before the climate is changed and the demand is put in the plan (a saved estimate)
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    ${climate}=    Labelled Control    ${panel}    Climate
    Select From List By Value    ${climate}    hot-arid
    Fops Text Should Contain    ${panel} [data-slot="fops-demand-basis"]    9 gal a person a day (hot and dry
    Fops Click    ${panel} [data-slot="fops-demand-use-button"]
    Fops Text Should Contain    ${panel} [data-slot="fops-demand-use"]    Put in the plan: 2 saved estimates.
    Fops Text Should Contain    ${panel} [data-slot="fops-demand-in-plan"]
    ...    In the plan: the calculated demand for the operation’s phases
    Fops Page Checked
    Fops Click    ${panel} [data-slot="fops-demand-stop-button"]
    Fops Text Should Contain    ${panel} [data-slot="fops-demand-use"]    Not in the plan yet.

Check Native Problem Framing
    [Documentation]    The data check lists every input with its count, source, when it was read and its gaps, each gap
    ...                with the page that puts it right; mock: Keep these gaps, then the mission, intent and assumptions
    ...                (a value, a range, a choice, each with a reason) saved in the plan.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Native Plan Step    ${width}    ${height}    problem-framing    Problem framing
    ${board}=    Set Variable    [data-slot="fops-readiness"]
    IF    ${is_mock}
        Scope Should Show Text    ${board}    1 ready, 1 with gaps, 10 with no data
    ELSE
        Scope Text Should Match    ${board}    \\d+ ready, \\d+ with gaps, \\d+ with no data
    END
    Scope Text Should Match    ${board}    Read live from GLADM
    IF    ${is_mock}
        Fops Text Should Contain    ${board} [data-domain="units"]    11 units · from unit records (11)
        ${lift}=    Set Variable    ${board} [data-domain="lift"]
        Fops Text Should Contain    ${lift}    46 vehicles are not counted in capacity
        ${href}=    Get Role Element Attribute    link    /Put it right in Capacity board/    href    within=${lift}
        Should Match Regexp    ${href}    /protected/capacity$
    END
    Fops Page Checked
    IF    not ${is_mock}
        # live: stops before the gaps are kept and the assumptions saved
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    Fops Click    [data-slot="fops-keep-gaps"]
    Fops Text Should Contain    [data-slot="fops-kept-gaps"]    Kept with the plan: 27 gaps
    # mission, intent and assumptions, each value with a reason
    ${form}=    Set Variable    [data-slot="fops-framing"]
    Framing Field    ${form}    Commander’s intent    Keep 1st Bn at 3 days of supply or better through OBJ SHALE.
    Framing Field    ${form}    T/O fill (%)    90
    Framing Field    ${form}    Why: T/O fill    S-1 strength report, 12 Nov
    Fops Click Text    ${form} [data-assumption="equipmentReadiness"]    A range
    Framing Field    ${form}    Equipment readiness: lowest (%)    80
    Framing Field    ${form}    Highest (%)    90
    Framing Field    ${form}    Why: Equipment readiness    GCSS-MC, last 30 days
    Framing Field    ${form}    Days of supply: lowest (days)    3
    Framing Field    ${form}    Why: Days of supply: lowest    Regiment’s order
    ${consumption}=    Labelled Control    ${form}    Consumption    exact=${True}
    Fops Select Option Containing    ${consumption}    Assault
    Framing Field    ${form}    Why: Consumption    Phase II attack
    Fops Click    [data-slot="fops-framing-save"]
    Fops Text Should Contain    [data-slot="fops-framing-saved"]    It approves nothing.
    Fops Text Should Contain    ${form} [data-assumption="equipmentReadiness"]    Saved 80 to 90 %, version 1, by the S-4
    Fops Page Checked

Framing Field
    [Arguments]    ${form}    ${label}    ${text}
    ${field}=    Labelled Control    ${form}    ${label}
    Fill Field    ${field}    ${text}

Check Native Force
    [Documentation]    The force in each phase from LogC2's task organization, each unit's people and equipment against what
    ...                it is authorized, the gaps with the page that puts each right; mock: 2/92 assumed attached from
    ...                Phase II, the force kept with the plan, read in the data check and as the lift above the COAs.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Native Plan Step    ${width}    ${height}    problem-framing    Problem framing
    ${force}=    Set Variable    [data-slot="fops-force"]
    Fops Should Be Shown    ${force}    timeout=30s
    IF    ${is_mock}
        ${clb}=    Set Variable    ${force} [data-unit="961000005"]
        Fops Text Should Contain    ${clb}    People 66 of 87 (76%) · Equipment 46 of 53
        Fops Text Should Contain    ${clb}    Short 5 Truck, RTAA, Cargo, 7 Ton
        ${href}=    Get Role Element Attribute    link    /Put it right in Unit page, T\\/E/    href    within=${clb}
        Should Match Regexp    ${href}    /protected/records/units/961000005\\?tab\=te&short\=1$
        Fops Text Should Contain    ${force} [data-unit="961000008"]    Counted in CLB-92 Alpha
        Fops Text Should Contain    ${force} [data-slot="fops-force-totals"]    Cargo lift
    END
    Fops Page Checked
    IF    not ${is_mock}
        # live: stops before an assumption is added and the force kept with the plan
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    # assume 2/92 attached to CLB-92 from Phase II
    Fops Click    ${force} [data-slot="fops-force-adj-add"]
    ${form}=    Set Variable    ${force} [data-slot="fops-force-adj-form"]
    ${unit}=    Labelled Control    ${form}    Unit    exact=${True}
    Select From List By Label    ${unit}    2/92
    ${to}=    Labelled Control    ${form}    To (optional)
    Select From List By Label    ${to}    Combat Logistics Battalion 92
    ${why}=    Labelled Control    ${form}    Why    exact=${True}
    Fill Field    ${why}    Warning order 03: 2/92 attached for the attack
    Fops Page Checked
    Fops Click    ${form} [data-slot="fops-force-adj-save"]
    Fops Text Should Contain    ${force} [data-adjustment="adj-1"]
    ...    Assume 2/92 attached to Combat Logistics Battalion 92 from Phase II on
    Click Role Element    radio    /^Phase II:/    within=${force}
    ${bn}=    Set Variable    ${force} [data-unit="961000018"]
    Fops Text Should Contain    ${bn}    Your assumption
    Fops Text Should Contain    ${bn}    isn’t shared with you
    Fops Click    ${force} [data-slot="fops-force-keep"]
    Fops Text Should Contain    ${force} [data-slot="fops-force-kept"]    Kept with the plan
    Fops Text Should Match    [data-slot="fops-readiness"] [data-domain="force"]
    ...    Phase II: \\d+ units, \\d+ of \\d+ cargo trucks and trailers available
    Fops Page Checked
    # the COAs read the lift in each phase
    ${steps}=    Wait For Role Element    navigation    Steps    exact=${True}
    Click Role Element    link    /Course of action development/    within=${steps}
    Fops Text Should Match    [data-slot="fops-coa-lift"]    Phase II: \\d+ of \\d+ cargo trucks and trailers available
    Fops Page Checked

Fops Day
    [Documentation]    dayShort / dayWords: ${n} days from now (UTC), as "8 Dec" and "8 Dec 2026".
    [Arguments]    ${n}
    ${day}=    Evaluate    datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(days=int($n))    modules=datetime
    ${short}=    Evaluate    str($day.day) + ' ' + $day.strftime('%b')
    ${words}=    Evaluate    $short + ' ' + str($day.year)
    RETURN    ${short}    ${words}

Check Native COAs
    [Documentation]    The COA board; mock: a COA with its changes (only the first two days), copied (the source
    ...                unchanged), solved from Plan the move's Build (filled in from the COA), and back on the COA its run,
    ...                status and the solver's evidence.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Native Plan Step    ${width}    ${height}    coa-development    Course of action development
    ${board}=    Set Variable    [data-slot="fops-coas"]
    Fops Should Be Shown    ${board}    timeout=30s
    IF    ${is_mock}
        Fops Text Should Contain    ${board} [data-coa="coa-1"]    Leaves out: Ships and their lift
    END
    Fops Page Checked
    IF    not ${is_mock}
        # live: stops before a COA is added, copied and solved
        Live Fops Writes Should Not Have Been Tried
        RETURN
    END
    ${d1}    ${d1_words}=    Fops Day    1
    ${d2}    ${d2_words}=    Fops Day    2
    # add a COA with its changes: only the first two days (tomorrow and the day after), so it plans fewer moves
    Fops Click    [data-slot="fops-coa-add"]
    ${form}=    Set Variable    [data-slot="fops-coa-form"]
    Framing Field    ${form}    Name    First two days
    Framing Field    ${form}    What is different about it
    ...    Plans only the first two days of the estimates, to see what the later days need on their own.
    Type COA Day    ${form}    /First day/    ${d1_words}
    Type COA Day    ${form}    /Last day/    ${d2_words}
    Fops Text Should Contain    ${form}    Plans ${d1} to ${d2}.
    Fops Page Checked
    Fops Click    ${form} [data-slot="fops-coa-save"]
    ${added}=    Set Variable    ${board} [data-coa="coa-2"]
    Fops Text Should Contain    ${added}    Days: ${d1} to ${d2}
    # copy it: the copy starts with the same changes; the source is unchanged
    Click Role Element    button    Copy First two days    within=${added}
    Fops Text Should Contain    ${board} [data-coa="coa-3"]    Copied from First two days
    Fops Text Should Contain    ${board} [data-coa="coa-3"]    Days: ${d1} to ${d2}
    # Solve this COA: Build filled in from it
    Fops Click    ${added} [data-slot="fops-coa-solve"]
    Fops Text Should Contain    [data-slot="build-for-coa"]    Solving First two days    timeout=30s
    ${plan_name}=    Wait For Role Element    textbox    Plan name    exact=${True}
    Field Value Should Match    ${plan_name}    : First two days$
    Fops Should Be Shown    [data-slot="build-lines"]
    Fops Page Checked
    Fops Click    [data-slot="make-the-plan"]
    Wait For Url Pattern    /protected/plans/move/\\d+    timeout=60
    Fops Text Should Contain    [data-slot="solved-for-coa"]    Solved for First two days    timeout=60s
    # back on the COA: its run, status and the solver's evidence
    Fops Click    [data-slot="solved-for-coa"] a
    Wait For Url Pattern    /protected/future-ops/501/coa-development$
    ${coa}=    Set Variable    [data-coa="coa-2"]
    Fops Should Be Shown    ${coa} [data-slot="fops-coa-result"]
    Fops Attribute Should Match    ${coa}    data-state    working|solved
    Fops Attribute Should Be    ${coa}    data-state    solved    timeout=30s
    Fops Text Should Contain    ${coa} [data-slot="fops-coa-result"]    returned a plan
    Fops Page Checked

Type COA Day
    [Arguments]    ${form}    ${name}    ${text}
    ${box}=    Wait For Role Element    textbox    ${name}    within=${form}
    Fill Field    ${box}    ${text}
    Press Keys    ${box}    TAB

# ==============================================================================
# WP-06 · future-ops-decide (mock only)
# ==============================================================================
Check Native Compare And Recommend
    [Documentation]    Two COAs solved by Plan the move's practice runs (linked through the mock API before the plan's
    ...                COAs are first read); Compare: each COA's answers, the "same setup?" note and the measures against
    ...                the baseline; Ship-to-shore recommended (not the decision); away and back, read back as it was.
    [Arguments]    ${width}    ${height}
    Open Native Future Ops    ${width}    ${height}    protected/future-ops
    Native Future Ops Should Show    1    Future ops
    ${coa}=    Evaluate    {'name': 'Ship-to-shore', 'changes': {'naval': True}}
    ${made}=    Api Call    POST    /fops/plans/501/coas    ${coa}
    Should Be Equal As Integers    ${made}[status]    201
    FOR    ${key}    ${run}    IN    coa-1    9101    coa-2    9102
        ${body}=    Evaluate    {'runId': int($run)}
        ${linked}=    Api Call    POST    /fops/plans/501/coas/${key}/runs    ${body}
        Should Be Equal As Integers    ${linked}[status]    200
    END
    Open Native Plan Step In App    compare-decide    Compare and decide
    ${pick}=    Set Variable    [data-slot="fops-decide-pick"]
    Verify Role Element Visible    checkbox    Ship-to-shore    within=${pick}    checked=${True}
    Verify Role Element Visible    checkbox    Main supply route by road    within=${pick}    checked=${True}
    Fops Page Checked
    Fops Click    [data-slot="fops-decide-compare"]
    ${road}=    Set Variable    [data-slot="fops-verdict"][data-coa="coa-1"]
    ${ship}=    Set Variable    [data-slot="fops-verdict"][data-coa="coa-2"]
    Fops Should Be Shown    ${ship}    timeout=30s
    Fops Text Should Contain    ${road}    Baseline
    Fops Attribute Should Be    ${road} [data-slot="fops-q-sustainable"]    data-answer    risk
    Fops Text Should Contain    ${road}    Reserve: unknown.
    Fops Attribute Should Be    ${ship} [data-slot="fops-q-closes"]    data-answer    yes
    Fops Attribute Should Be    ${ship} [data-slot="fops-q-sustainable"]    data-answer    unknown
    Fops Text Should Contain    [data-slot="fops-decide-setup"]    Not the same setup
    Fops Text Should Contain    [data-slot="fops-deltas"] [data-measure="on_time_consumption_pct"]    +18 pts
    Fops Page Checked
    Fops Click    ${ship} [data-slot="fops-recommend"]
    ${why}=    Labelled Control    ${ship}    Why this one (optional)
    Fill Field    ${why}    All on time; ships take the load off MSR TIN.
    Fops Page Checked
    Fops Click    ${ship} [data-slot="fops-recommend-save"]
    ${note}=    Set Variable    [data-slot="fops-recommendation"]
    Fops Text Should Contain    ${note}    Recommended: Ship-to-shore
    Fops Text Should Contain    ${note}    not the decision
    Fops Text Should Contain    ${ship}    Recommended
    Fops Page Checked
    # away and back: the comparison is read back, nothing pressed, no new measuring
    FOR    ${slug}    IN    coa-development    compare-decide
        Execute Javascript
        ...    history.pushState({}, '', location.pathname.replace(/\\/[^/]+$/, '/' + arguments[0])); dispatchEvent(new PopStateEvent('popstate'));
        ...    ARGUMENTS    ${slug}
    END
    Verify Role Element Visible    heading    Compare and decide    exact=${True}    level=${2}
    Fops Should Be Shown    ${ship}    timeout=30s
    Fops Text Should Contain    ${ship}    Recommended
    Fops Should Be Shown    [data-slot="fops-deltas"]

# ==============================================================================
# WP-06 · future-ops-transition (mock only)
# ==============================================================================
Recommend Ship To Shore
    [Documentation]    In the page's mock API: Ship-to-shore solved by run 9102 and recommended in step 4 by Sgt Rivera, who
    ...                marks step 4 complete; with ${approve}, Capt Lee (a second person) approves the decision.
    [Arguments]    ${approve}
    ${statuses}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1]; const approve = arguments[0]; const key = 'gladm.mock.futureOps.actor';
    ...    localStorage.setItem(key, 'Sgt Rivera');
    ...    const api = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const send = function (method, path, body) { return fetch(api + path, {method: method, credentials: 'include', headers: {'Content-Type': 'application/json'}, body: body === undefined ? undefined : JSON.stringify(body)}); };
    ...    (async function () { const out = [];
    ...    out.push((await send('POST', '/fops/plans/501/coas', {name: 'Ship-to-shore', changes: {naval: true}})).status);
    ...    out.push((await send('POST', '/fops/plans/501/coas/coa-2/runs', {runId: 9102})).status);
    ...    const plan = await (await send('GET', '/fops/plans/501')).json();
    ...    const recommendation = {coaKey: 'coa-2', coaName: 'Ship-to-shore', runId: 9102, baselineCoaKey: 'coa-1', comparisonId: 1, comparedRunIds: [9101, 9102], sustainable: 'unknown', closes: 'yes', reason: 'All on time; ships take the load off MSR TIN.', section: 'S-4', setAt: new Date().toISOString()};
    ...    out.push((await send('PUT', '/fops/plans/501', {version: plan.version, body: Object.assign({}, plan.body, {recommendation: recommendation})})).status);
    ...    out.push((await send('PUT', '/fops/plans/501/workflow/steps/COMPARE_DECIDE', {state: 'COMPLETE'})).status);
    ...    if (approve) { localStorage.setItem(key, 'Capt Lee'); const now = await (await send('GET', '/fops/plans/501')).json();
    ...    out.push((await send('POST', '/fops/plans/501/decisions', {step: 'COMPARE_DECIDE', version: now.version, coaKey: 'coa-2'})).status);
    ...    localStorage.setItem(key, 'Sgt Rivera'); }
    ...    return out; })().then(done, function (e) { done([String(e)]); });
    ...    ARGUMENTS    ${approve}
    ${want}=    Evaluate    [201, 200, 200, 200, 201] if $approve else [201, 200, 200, 200]
    Lists Should Be Equal    ${statuses}    ${want}

Check Hand Over To Execution
    [Documentation]    Transition says "Approved: Ship-to-shore"; the checklist; Hand the chosen COA to execution, what goes,
    ...                Hand over; Plan these moves works it out; the plan is accepted on its page; Execution lists the
    ...                missions with their status.
    [Arguments]    ${width}    ${height}
    Open Native Future Ops    ${width}    ${height}    protected/future-ops    runtime_monitors=${True}
    Native Future Ops Should Show    1    Future ops
    Recommend Ship To Shore    ${True}
    Open Native Plan Step In App    transition    Transition
    ${gate}=    Set Variable    [data-slot="fops-handoff-gate"]
    Fops Attribute Should Be    ${gate}    data-state    approved
    Fops Text Should Contain    ${gate}    Approved: Ship-to-shore
    ${list}=    Set Variable    [data-slot="fops-checklist"]
    Fops Attribute Should Be    ${list} [data-check="chosen"]    data-done    true
    Fops Text Should Contain    ${list} [data-check="chosen"]    Ship-to-shore
    Fops Attribute Should Be    ${list} [data-check="solved"]    data-done    true
    Fops Attribute Should Be    ${list} [data-check="approved"]    data-done    true
    Fops Attribute Should Be    ${list} [data-check="handed"]    data-done    false
    ${start}=    Set Variable    [data-slot="fops-handoff"] [data-slot="run-plan-start"]
    Fops Text Should Be    ${start}    Hand the chosen COA to execution
    Fops Should Be Enabled    ${start}
    Fops Page Checked
    Fops Click    ${start}
    ${hand_over}=    Wait For Role Element    button    /^Hand over \\d+ moves?$/    within=[data-slot="fops-handoff"]
    Fops Should Be Shown    [data-slot="run-plan-preview"]
    Fops Page Checked
    Click Element    ${hand_over}
    ${made}=    Set Variable    [data-slot="run-plan-made"]
    Fops Should Be Shown    ${made}
    ${made_text}=    Fops Text    ${made}
    ${plan_id}=    Evaluate    int(re.search(r'plan (\\d+)', $made_text, re.I).group(1))    modules=re
    Should Be True    ${plan_id} > 0
    Fops Attribute Should Be    ${list} [data-check="handed"]    data-done    true
    Fops Attribute Should Be    ${list} [data-check="accepted"]    data-done    false
    # handed over: the step list says so on Transition, and the step links to the plan made in Plan these moves
    ${handed}=    Set Variable    [data-slot="fops-handed-over"]
    Fops Text Should Contain    ${handed}    Handed over to Plan these moves
    Verify Role Element Visible    link    Open plan ${plan_id}    exact=${True}    within=${handed}
    IF    ${width} < 768
        ${step}=    Labelled Control    body    Step    exact=${True}
        ${option}=    Execute Javascript
        ...    const o = arguments[0].querySelector('option[value="transition"]'); return o ? o.textContent : '';
        ...    ARGUMENTS    ${step}
        Should Match Regexp    ${option}    Transition \\(Handed over
    ELSE
        ${step6}=    Set Variable    [data-slot="fops-step-rail"] a[data-handed="true"]
        Fops Text Should Contain    ${step6}    Transition
        Fops Text Should Contain    ${step6}    Handed over
    END
    Fops Page Checked
    Accept Handed Plan    ${plan_id}
    Open Native Plan Step In App    execution    Execution
    ${card}=    Set Variable    [data-slot="fops-handed-plan"]
    Fops Text Should Contain    ${card}    Accepted
    ${row}=    Set Variable    ${card} [data-slot="fops-missions"] tbody tr
    Fops Should Be Shown    ${row}
    Fops Text Should Be    ${row} [data-slot="fops-mission-status"]    New
    Fops Attribute Should Match    ${row} a    href    /protected/missions/\\d+$
    Fops Page Checked

Accept Handed Plan
    [Documentation]    Accept on the plan page (so the normal mutation refreshes the cached plan), then back to Transition.
    [Arguments]    ${plan_id}
    Click Role Element    link    Open plan ${plan_id}    exact=${True}    within=[data-slot="fops-handed-over"]
    Wait For Url Pattern    /protected/plans/${plan_id}$
    Click Role Element    button    /^Accept (?:plan|the (?:\\d+ )?planned trips?)$/
    ${dialog}=    Wait For Role Element    alertdialog    Accept this plan?
    Click Role Element    button    /^Create \\d+ missions?$/    within=${dialog}
    Wait Until Keyword Succeeds    15s    250ms    Plan Accept Answered    ${plan_id}
    ${missions}=    Wait For Role Element    list    Missions created
    Verify Role Element Visible    link    within=${missions}
    Go Back
    Verify Role Element Visible    heading    Transition    exact=${True}    level=${2}

Plan Accept Answered
    [Arguments]    ${plan_id}
    ${accepts}=    Fops Captured Writes    POST    /plans/${plan_id}/accept$
    Should Not Be Empty    ${accepts}
    Should Be Equal As Integers    ${accepts}[-1][status]    200

Check Recommended Not Approved
    [Documentation]    Recommended, not approved: nobody can hand it over; System Support reads the decision but can't
    ...                approve it.
    Open Native Future Ops    1440    900    protected/future-ops    roles=${SUPPORT_ROLES}
    Native Future Ops Should Show    1    Future ops
    Recommend Ship To Shore    ${False}
    Open Native Plan Step In App    transition    Transition
    Fops Should Be Enabled    [data-slot="fops-handoff"] [data-slot="run-plan-start"]    ${False}    timeout=30s
    ${gate}=    Set Variable    [data-slot="fops-handoff-gate"]
    Fops Attribute Should Be    ${gate}    data-state    needs-approval
    Fops Text Should Contain    ${gate}    Ship-to-shore is recommended, not yet approved
    Open Native Plan Step In App    compare-decide    Compare and decide
    Scope Should Show Text    body    Only a G-4 manager or a unit supervisor can approve a planning step.    timeout=30s
    Role Should Be Gone    button    /^Approve/
