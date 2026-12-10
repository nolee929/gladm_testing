*** Settings ***
Documentation     WP-07 Fleet and war reserve (E2E Test Port Tracker, tag wp-07). Ported from gladm/ui/e2e:
...               - amphibs-launcher, arg-presence, fleet-adopt, fleet-args, fleet-compare, fleet-custom-window,
...                 fleet-edits, fleet-import, fleet-model, fleet-repair, fleet-rules, fleet-schedule,
...                 fleet-schedule-off, fleet-views, fleet-whatif, jigsaw-launcher
...               - war-reserve, war-reserve-briefs, war-reserve-declutter, war-reserve-guide,
...                 war-reserve-header-layout, war-reserve-new, war-reserve-next-run, war-reserve-own-plan,
...                 war-reserve-scope
...               One test per Playwright test per size (the specs set their sizes on desktop Chromium: no touch). The
...               steps the specs share are in resources/e2e_fleet_steps.resource.
...               Live mode is read-only: pages, tabs, menus and dialogs are opened, walked and closed with Cancel;
...               nothing is saved, created, copied, adopted, applied, imported, edited, repaired, scheduled, approved,
...               archived or exported (an export POSTs its audit record). Every live test blocks the page's writes as a
...               backstop (fleet: /naval/ and /exports/record; War Reserve: /war-reserve/ and /exports/record) and ends
...               by checking that the page tried none (Live Writes Should Not Have Been Tried). Live runs with the
...               account's own roles: the fleet pages skip when the site has no fleet schedule (GET /system/links
...               fleetScheduleEnabled false, as on the testers' site) or the account is sent away from them; War Reserve
...               skips when it does not open. Fixture values (the mock's Basic Example schedule, its fixes, the practice
...               numbers) are checked in mock mode only. On live, War Reserve is walked on its built-in practice scenario
...               STEEL RESERVE 27 (client-side; no server record) while it has no saved copy: its practice run, practice
...               switches, Guidance typing and exclusions stay in the page. Delivery's "Ask GLADM's router" (POST
...               /routing/distance, a calculation: nothing is kept but the router's leg cache) is let run on live.
...               Mock-only (tag mock_only): tests whose point is a server write (create an ARG or assessment, save an
...               edit or rule, copy a what-if, import, start or apply a fix, make a presence plan, approve, archive,
...               save, calculate a saved assessment's classes, export) or that need the mock's role switching
...               (gladm.mock.roles / gladm.mock.futureOps.actor) or seeds (gladm.mock.fleetWhatIf, fleetArgsRace,
...               warReserve=saved, amphibs/jigsaw off).
...               Not ported: the journey pictures (every shoot(), AMPHIBS_SHOTS, JIGSAW_SHOTS, J73_SHOTS); the steps that
...               only took a picture are left out of the tests that keep their checks. war-reserve-guide (the J73
...               pictures, run only with J73_SHOTS) is ported for its checks without the pictures (tag needs-review), at
...               J73_SIZE laptop (1440) and phone (390), light theme. war-reserve-own-plan's page.pdf() (a print-media PDF,
...               headless Chromium only) is not ported; its print-media text is checked instead.
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_fleet_steps.resource
Test Teardown     Run Keywords    Delete Created Records As Their Maker    AND    Close E2E Browser
Test Tags         e2e    e2e_fleet    wp-07

*** Variables ***
&{AMPHIBS}              slot=amphibs-tile    link=/Amphib scheduler \\(ONR\\).*opens in a new tab/    origin=https://amphibs.gladm
...                     blurb=ONR's Amphibious Ship Scheduler with its own screens, as built by ONR Code 31
...                     roles=["GENERALUSER","MEFG4MANAGER"]    no_roles=["GENERALUSER","UNITSUPERVISOR"]
...                     seed=gladm.mock.amphibs    field=amphibsUrl    what=Amphib scheduler (ONR)
&{JIGSAW}               slot=jigsaw-tile    link=/JIGSAW.*opens in a new tab/    origin=https://jigsaw.gladm
...                     blurb=ONR's JIGSAW plan visualization, as built by the academic team
...                     roles=["GENERALUSER","UNITSUPERVISOR"]    no_roles=["GENERALUSER","WATCHOFFICER","EVENTMANAGER"]
...                     seed=gladm.mock.jigsaw    field=jigsawUrl    what=JIGSAW
${FIX_4}                protected/naval/fleet-schedule-fix?schedule=1&run=4
${FY27}                 from=2026-10-01&to=2027-09-30|to=2027-09-30.*from=2026-10-01
${MG4_ROLES}            ["GENERALUSER","MEFG4MANAGER"]
${DISPATCHER_ROLES}     ["GENERALUSER","DISPATCHER"]
${MARKING}              UNCLASSIFIED // EXERCISE · PRACTICE DATA
${APPROVAL_NEEDS}       Approval needs a MEF or MSC G-4 who didn't save this version
@{WR_SCREENS}           Assessments|protected/war-reserve    Annual DLA submission|protected/war-reserve#dla
...                     New|protected/war-reserve/new    Guidance|protected/war-reserve/steel-reserve-27/guidance
...                     Force|protected/war-reserve/steel-reserve-27/force
...                     Requirements|protected/war-reserve/steel-reserve-27/requirements
...                     Factors|protected/war-reserve/factors    Sourcing|protected/war-reserve/steel-reserve-27/sourcing
...                     Inventory|protected/war-reserve/steel-reserve-27/inventory
...                     Review before the run|protected/war-reserve/steel-reserve-27/review
...                     Run|protected/war-reserve/steel-reserve-27/run
...                     Delivery|protected/war-reserve/steel-reserve-27/delivery
...                     Support plan|protected/war-reserve/steel-reserve-27/plan
...                     Commander's summary|protected/war-reserve/steel-reserve-27/summary
...                     Compare|protected/war-reserve/compare    Help|protected/war-reserve/help

${ROLE_REASON}          Signs in as other roles through the mock's role seed (gladm.mock.roles).
${SITE_OFF_REASON}      Needs the mock's site switch (gladm.mock.amphibs / gladm.mock.jigsaw = off).
${APPLY_REASON}         Applies a fix's changes and undoes the apply (server-side writes on the schedule).
${ARGS_REASON}          Creates ARGs from the schedule and sets an MEU (server-side writes).
${ARGS_RACE_REASON}     Needs the mock's race flag (gladm.mock.fleetArgsRace) and creates ARGs (server-side writes).
${EDIT_REASON}          Saves schedule edits (server-side writes, with history).
${WHATIF_REASON}        Needs the mock's what-if copy (gladm.mock.fleetWhatIf) and saves changes to it (server-side writes).
${COPY_REASON}          Makes a what-if copy of the schedule and saves a repair and model settings on it (server-side writes).
${WR_CREATE_REASON}     Creates a War Reserve assessment (a server-side record).
${WR_SAVED_REASON}      Needs the mock's saved copy of STEEL RESERVE 27 (gladm.mock.warReserve = saved) and works classes out on it (server-side records).
${WR_APPROVE_REASON}    Presses Approve (live is read-only: nothing is approved).
${WR_SAVE_REASON}       Saves the practice scenario to the server and saves Guidance as a new version.

*** Test Cases ***
# ==============================================================================
# amphibs-launcher.spec.ts and jigsaw-launcher.spec.ts (ONR's apps, launched from the Apps page)
# ==============================================================================
A G-4 Opens The Amphib Scheduler In A New Tab From The Apps Page At 1440
    [Documentation]    Live: when the site has an amphibsUrl and the account sees the tile, its link is checked and not
    ...                followed (it opens ONR's own app, outside GLADM).
    [Tags]    spec:amphibs-launcher
    Check Launcher Tile Opens    1440    900    ${AMPHIBS}

A G-4 Opens The Amphib Scheduler In A New Tab From The Apps Page At 768
    [Tags]    spec:amphibs-launcher
    Check Launcher Tile Opens    768    1024    ${AMPHIBS}

A G-4 Opens The Amphib Scheduler In A New Tab From The Apps Page At 390
    [Tags]    spec:amphibs-launcher
    Check Launcher Tile Opens    390    844    ${AMPHIBS}

No Amphib Scheduler Tile Without A Naval Planning Role At 1440
    [Tags]    spec:amphibs-launcher    mock_only
    Require Mock Mode    ${ROLE_REASON}
    Check No Launcher Tile For Role    1440    900    ${AMPHIBS}

No Amphib Scheduler Tile Without A Naval Planning Role At 768
    [Tags]    spec:amphibs-launcher    mock_only
    Require Mock Mode    ${ROLE_REASON}
    Check No Launcher Tile For Role    768    1024    ${AMPHIBS}

No Amphib Scheduler Tile Without A Naval Planning Role At 390
    [Tags]    spec:amphibs-launcher    mock_only
    Require Mock Mode    ${ROLE_REASON}
    Check No Launcher Tile For Role    390    844    ${AMPHIBS}

No Amphib Scheduler Tile On A Site Without The Scheduler At 1440
    [Documentation]    Live: runs when the live site has no amphibsUrl (the testers' site), with the account's own roles.
    [Tags]    spec:amphibs-launcher
    Check No Launcher Tile On A Site Without It    1440    900    ${AMPHIBS}

No Amphib Scheduler Tile On A Site Without The Scheduler At 768
    [Tags]    spec:amphibs-launcher
    Check No Launcher Tile On A Site Without It    768    1024    ${AMPHIBS}

No Amphib Scheduler Tile On A Site Without The Scheduler At 390
    [Tags]    spec:amphibs-launcher
    Check No Launcher Tile On A Site Without It    390    844    ${AMPHIBS}

A Planner Opens JIGSAW In A New Tab From The Apps Page At 1440
    [Documentation]    Live: when the site has a jigsawUrl and the account sees the tile, its link is checked and not
    ...                followed (it opens ONR's own app, outside GLADM).
    [Tags]    spec:jigsaw-launcher
    Check Launcher Tile Opens    1440    900    ${JIGSAW}

A Planner Opens JIGSAW In A New Tab From The Apps Page At 768
    [Tags]    spec:jigsaw-launcher
    Check Launcher Tile Opens    768    1024    ${JIGSAW}

A Planner Opens JIGSAW In A New Tab From The Apps Page At 390
    [Tags]    spec:jigsaw-launcher
    Check Launcher Tile Opens    390    844    ${JIGSAW}

No JIGSAW Tile Without The Plan The Move Role At 1440
    [Tags]    spec:jigsaw-launcher    mock_only
    Require Mock Mode    ${ROLE_REASON}
    Check No Launcher Tile For Role    1440    900    ${JIGSAW}

No JIGSAW Tile Without The Plan The Move Role At 768
    [Tags]    spec:jigsaw-launcher    mock_only
    Require Mock Mode    ${ROLE_REASON}
    Check No Launcher Tile For Role    768    1024    ${JIGSAW}

No JIGSAW Tile Without The Plan The Move Role At 390
    [Tags]    spec:jigsaw-launcher    mock_only
    Require Mock Mode    ${ROLE_REASON}
    Check No Launcher Tile For Role    390    844    ${JIGSAW}

No JIGSAW Tile On A Site Without JIGSAW At 1440
    [Documentation]    Live: runs when the live site has no jigsawUrl (the testers' site), with the account's own roles.
    [Tags]    spec:jigsaw-launcher
    Check No Launcher Tile On A Site Without It    1440    900    ${JIGSAW}

No JIGSAW Tile On A Site Without JIGSAW At 768
    [Tags]    spec:jigsaw-launcher
    Check No Launcher Tile On A Site Without It    768    1024    ${JIGSAW}

No JIGSAW Tile On A Site Without JIGSAW At 390
    [Tags]    spec:jigsaw-launcher
    Check No Launcher Tile On A Site Without It    390    844    ${JIGSAW}

# ==============================================================================
# arg-presence.spec.ts (MEU/ARG > Amphibious > ARG presence)
# ==============================================================================
ARG Presence Walks Its Plan Tabs What If And New Plans At 1440
    [Documentation]    Live: the account's own plan; the tabs are read and What if's form is checked; it stops before
    ...                Show the difference (the what-if is kept with the plan) and Make a plan.
    [Tags]    spec:arg-presence
    Check ARG Presence    1440    900

ARG Presence Walks Its Plan Tabs What If And New Plans At 768
    [Tags]    spec:arg-presence
    Check ARG Presence    768    1024

ARG Presence Walks Its Plan Tabs What If And New Plans At 390
    [Tags]    spec:arg-presence
    Check ARG Presence    390    844

ARG Presence Walks Its Plan Tabs What If And New Plans At 844 Phone Landscape
    [Tags]    spec:arg-presence
    Check ARG Presence    844    390

The Menu Reaches ARG Presence For A G-4 At 1440
    [Tags]    spec:arg-presence
    Check Amphibious Menu Link    ARG presence    \\/protected\\/naval\\/presence$    ARG presence    gate=${False}

# ==============================================================================
# fleet-adopt.spec.ts (Fix the schedule > Apply this fix)
# ==============================================================================
Apply This Fix Applies A Pick And Then All Changes At 1440
    [Tags]    spec:fleet-adopt    mock_only
    Require Mock Mode    ${APPLY_REASON}
    Check Apply This Fix    1440    900

Apply This Fix Applies A Pick And Then All Changes At 768
    [Tags]    spec:fleet-adopt    mock_only
    Require Mock Mode    ${APPLY_REASON}
    Check Apply This Fix    768    1024

Apply This Fix Applies A Pick And Then All Changes At 390
    [Tags]    spec:fleet-adopt    mock_only
    Require Mock Mode    ${APPLY_REASON}
    Check Apply This Fix    390    844

# ==============================================================================
# fleet-args.spec.ts (Fleet schedule > ARGs from this schedule)
# ==============================================================================
ARGs From The Fleet Schedule Are Created And Given An MEU At 1440
    [Tags]    spec:fleet-args    mock_only
    Require Mock Mode    ${ARGS_REASON}
    Check ARGs From The Schedule

An ARG Name Already Taken Says So And Proposes A Free Name At 1440
    [Tags]    spec:fleet-args    mock_only
    Require Mock Mode    ${ARGS_RACE_REASON}
    Check ARG Name Already Taken    1440    900

An ARG Name Already Taken Says So And Proposes A Free Name At 768
    [Tags]    spec:fleet-args    mock_only
    Require Mock Mode    ${ARGS_RACE_REASON}
    Check ARG Name Already Taken    768    1024

An ARG Name Already Taken Says So And Proposes A Free Name At 390
    [Tags]    spec:fleet-args    mock_only
    Require Mock Mode    ${ARGS_RACE_REASON}
    Check ARG Name Already Taken    390    844

# ==============================================================================
# fleet-compare.spec.ts (Fleet schedule > Compare)
# ==============================================================================
Compare The Fleet Schedule With A Fix At 1440
    [Documentation]    Live: the schedule in force against its newest finished fix (skips when there is none); pages only.
    [Tags]    spec:fleet-compare
    Check Compare Schedules    1440    900

Compare The Fleet Schedule With A Fix At 390
    [Tags]    spec:fleet-compare
    Check Compare Schedules    390    844

# ==============================================================================
# fleet-custom-window.spec.ts (Period shown > Custom…, Change dates…)
# ==============================================================================
Custom Period And Change Dates At 1440
    [Documentation]    Live: the period is typed and picked (it lives in the address); Change dates… opens Copy as a
    ...                what-if, which is cancelled (the copy and the new planning dates are mock only).
    [Tags]    spec:fleet-custom-window
    Check Custom Period And Change Dates    1440    900

Custom Period And Change Dates At 768
    [Tags]    spec:fleet-custom-window
    Check Custom Period And Change Dates    768    1024

Custom Period And Change Dates At 390
    [Tags]    spec:fleet-custom-window
    Check Custom Period And Change Dates    390    844

# ==============================================================================
# fleet-edits.spec.ts (Fleet schedule edits)
# ==============================================================================
Fleet Schedule Edits Move An ISRA And Change A Crew At 1440
    [Tags]    spec:fleet-edits    mock_only
    Require Mock Mode    ${EDIT_REASON}
    Check Fleet Schedule Edits At Desktop

Fleet Schedule Edit From A Ship's Card On A Phone At 390
    [Tags]    spec:fleet-edits    mock_only
    Require Mock Mode    ${EDIT_REASON}
    Check Fleet Schedule Edit On A Phone

Fleet Schedule Edit Dialog On A Tablet At 768
    [Documentation]    Live: the first listed ship's first Change opens its dialog, which is checked and cancelled.
    [Tags]    spec:fleet-edits
    Check Fleet Schedule Edit On A Tablet

# ==============================================================================
# fleet-import.spec.ts (Import a schedule, Download ONR files, a fix's downloads)
# ==============================================================================
Import A Schedule And Download ONR Files At 1440
    [Documentation]    Live: the file actions and the Import dialog (Import stays off with no files), cancelled. The
    ...                downloads (each POSTs its audit record) and the import are mock only.
    [Tags]    spec:fleet-import
    Check Import And Download    1440    900

Import A Schedule And Download ONR Files At 768
    [Tags]    spec:fleet-import
    Check Import And Download    768    1024

Import A Schedule And Download ONR Files At 390
    [Tags]    spec:fleet-import
    Check Import And Download    390    844

# ==============================================================================
# fleet-model.spec.ts (Change this what-if: ships and events)
# ==============================================================================
Change This What-If Ships And Events At 1440
    [Tags]    spec:fleet-model    mock_only
    Require Mock Mode    ${WHATIF_REASON}
    Check Change This What-If

# ==============================================================================
# fleet-repair.spec.ts (Fix the schedule)
# ==============================================================================
Fix The Schedule At 1440
    [Documentation]    Live: the Fix controls and Check inputs (GET .../repairs/check: nothing is kept); it stops before
    ...                Fix the schedule (a fix run is a server-side record).
    [Tags]    spec:fleet-repair
    Check Fix The Schedule    1440    900

Fix The Schedule At 390
    [Tags]    spec:fleet-repair
    Check Fix The Schedule    390    844

# ==============================================================================
# fleet-rules.spec.ts (the schedule's rules on a what-if)
# ==============================================================================
Fleet Schedule Rules On A What-If At 1440
    [Tags]    spec:fleet-rules    mock_only
    Require Mock Mode    ${WHATIF_REASON}
    Check Rules On A What-If

Fleet Schedule Rules Drydock Lead Time Skip And Slip On A What-If At 1440
    [Tags]    spec:fleet-rules    mock_only
    Require Mock Mode    ${WHATIF_REASON}
    Check Rules Drydock Lead Time And Slip

Fleet Schedule Rules Phases Versions And A New Kind Of Work On A What-If At 1440
    [Tags]    spec:fleet-rules    mock_only
    Require Mock Mode    ${WHATIF_REASON}
    Check Rules Phases Versions And New Kind

Fleet Schedule Facilities Seats And Last-Done Dates On A What-If At 1440
    [Tags]    spec:fleet-rules    mock_only
    Require Mock Mode    ${WHATIF_REASON}
    Check Facilities And Last Done Dates

Fleet Schedule Keep In Planned Order On A What-If At 1440
    [Tags]    spec:fleet-rules    mock_only
    Require Mock Mode    ${WHATIF_REASON}
    Check Keep In Planned Order

Fleet Schedule Deployments And Ships Grids On A What-If At 1440
    [Tags]    spec:fleet-rules    mock_only
    Require Mock Mode    ${WHATIF_REASON}
    Check Deployments And Ships Grids

# ==============================================================================
# fleet-schedule.spec.ts (MEU/ARG > Amphibious > Fleet schedule)
# ==============================================================================
Fleet Schedule At 1440
    [Documentation]    Live: the MEU/ARG home's tile, the schedule in force, its tabs, charts and changes, for the first
    ...                listed ship (mock: LHA-6); the chart's PNG download (it POSTs its audit record) is mock only.
    [Tags]    spec:fleet-schedule
    Check Fleet Schedule    1440    900

Fleet Schedule At 768
    [Tags]    spec:fleet-schedule
    Check Fleet Schedule    768    1024

Fleet Schedule At 390
    [Tags]    spec:fleet-schedule
    Check Fleet Schedule    390    844

Fleet Schedule At 844 Phone Landscape
    [Tags]    spec:fleet-schedule
    Check Fleet Schedule    844    390

The Menu Reaches The Fleet Schedule For A G-4 At 1440
    [Tags]    spec:fleet-schedule
    Check Amphibious Menu Link    Fleet schedule    \\/protected\\/naval\\/fleet-schedule$    Fleet schedule

# ==============================================================================
# fleet-schedule-off.spec.ts (a site without the fleet schedule)
# ==============================================================================
A Site Without The Fleet Schedule Has No Menu Item And No Tile At 1440
    [Documentation]    Live: runs when the live site has the fleet schedule off (fleetScheduleEnabled false, the
    ...                testers' site), with the account's own roles.
    [Tags]    spec:fleet-schedule-off
    Check No Fleet Schedule In Menu Or Home

A Site Without The Fleet Schedule Sends The Schedule Address To The MEU/ARG Home At 1440
    [Tags]    spec:fleet-schedule-off
    Check Fleet Address Opens MEU/ARG Home    protected/naval/fleet-schedule?schedule\=1

A Site Without The Fleet Schedule Sends The Fix Address To The MEU/ARG Home At 1440
    [Tags]    spec:fleet-schedule-off
    Check Fleet Address Opens MEU/ARG Home    protected/naval/fleet-schedule-fix

A Site Without The Fleet Schedule Sends The Compare Address To The MEU/ARG Home At 1440
    [Tags]    spec:fleet-schedule-off
    Check Fleet Address Opens MEU/ARG Home    protected/naval/fleet-schedule-compare

A Site Without The Fleet Schedule Plans ARG Presence On The Practice Fleet At 1440
    [Tags]    spec:fleet-schedule-off
    Check Presence Without Fleet Schedule

# ==============================================================================
# fleet-views.spec.ts (Current plan / Solver result / Comparison, By ship / By ARG)
# ==============================================================================
Fleet Schedule Views By Ship And By ARG At 1440
    [Documentation]    Live: the views and the Display menu (kept on this device, put back to the defaults at the end);
    ...                the comparison parts run when the newest fix has finished.
    [Tags]    spec:fleet-views
    Check Fleet Schedule Views    1440    900

Fleet Schedule Views By Ship And By ARG At 390
    [Tags]    spec:fleet-views
    Check Fleet Schedule Views    390    844

# ==============================================================================
# fleet-whatif.spec.ts (what-ifs, Ship needs repair, Model settings, Coming up)
# ==============================================================================
Fleet Schedule What-If And Ship Repair At 1440
    [Tags]    spec:fleet-whatif    mock_only
    Require Mock Mode    ${COPY_REASON}
    Check What-If And Ship Repair    1440    900

Fleet Schedule What-If And Ship Repair At 390
    [Tags]    spec:fleet-whatif    mock_only
    Require Mock Mode    ${COPY_REASON}
    Check What-If And Ship Repair    390    844

Fleet Schedule Coming Up And A Suggested What-If At 1440
    [Documentation]    Live: Coming up and a suggested what-if's Copy as a what-if, cancelled (the copy is mock only).
    [Tags]    spec:fleet-whatif
    Check Coming Up And Suggested What-If    1440    900

Fleet Schedule Coming Up And A Suggested What-If At 390
    [Tags]    spec:fleet-whatif
    Check Coming Up And Suggested What-If    390    844

# ==============================================================================
# war-reserve.spec.ts (War Reserve release 1 and the IMAT refinements)
# ==============================================================================
War Reserve Every Screen Opens With No Console Errors And No Axe Findings In Light At 1440
    [Documentation]    Live: the practice scenario's screens and the app's own pages (pages only).
    [Tags]    spec:war-reserve
    Check Every War Reserve Screen Clean    light

War Reserve Every Screen Opens With No Console Errors And No Axe Findings In Dark At 1440
    [Tags]    spec:war-reserve
    Check Every War Reserve Screen Clean    dark

War Reserve Nothing Is Wider Than The Page At 1280
    [Tags]    spec:war-reserve
    Check Every War Reserve Screen Fits    1280    720

War Reserve Nothing Is Wider Than The Page At 1366
    [Tags]    spec:war-reserve
    Check Every War Reserve Screen Fits    1366    768

War Reserve Nothing Is Wider Than The Page At 1920
    [Tags]    spec:war-reserve
    Check Every War Reserve Screen Fits    1920    1080

War Reserve Every Screen Works At 768
    [Tags]    spec:war-reserve
    Check Every War Reserve Screen Works    768    1024

War Reserve Every Screen Works At 390
    [Tags]    spec:war-reserve
    Check Every War Reserve Screen Works    390    844

War Reserve Every Screen Works At 844 Phone Landscape
    [Tags]    spec:war-reserve
    Check Every War Reserve Screen Works    844    390

On A Phone A War Reserve Table Is One Card Per Row At 390
    [Tags]    spec:war-reserve
    Check War Reserve Table Cards On A Phone

A Cross-MEF Move Is Recorded With Who And When At 1440
    [Tags]    spec:war-reserve    mock_only
    Require Mock Mode    ${WR_APPROVE_REASON}
    Check Cross MEF Move Recorded

Class IX Is Counted On The Assessments List And Requirements At 1440
    [Tags]    spec:war-reserve
    Check Class IX On Assessments And Requirements

Class IX Is Counted On Sourcing At 1440
    [Tags]    spec:war-reserve
    Check Class IX On Sourcing

Class IX Is Counted On The Support Plan At 1440
    [Tags]    spec:war-reserve
    Check Class IX On The Support Plan

Delivery Works The Strategic Lift Out From Each Item At 1440
    [Tags]    spec:war-reserve
    Check Delivery Strategic Lift

Force Excludes Pasted Equipment Types With One Reason At 1440
    [Documentation]    Live: on the practice scenario while it has no saved copy (the exclusions stay in the page).
    [Tags]    spec:war-reserve
    Check Force Excludes Pasted Types

Review Before The Run And The Run Carries On In The Background At 1440
    [Documentation]    Live: the practice run (worked out in the page, no server record) while the scenario has no saved
    ...                copy.
    [Tags]    spec:war-reserve
    Check Review And Background Run

A Step With An Error Says Error On The Ribbon At 1440
    [Tags]    spec:war-reserve
    Check Step Error On The Ribbon

Annual DLA Submission Lists Each NIIN Once And Downloads A Recorded CSV At 1440
    [Documentation]    Live: the submission's table; Download CSV (it POSTs its audit record) is mock only.
    [Tags]    spec:war-reserve
    Check DLA Submission

War Reserve IMAT Refinements On A Phone At 390
    [Tags]    spec:war-reserve
    Check IMAT Refinements On A Phone

Guidance Is Editable With Its Checks And A Change Marks Later Steps Out Of Date At 1440
    [Documentation]    Live: typed on the practice scenario while it has no saved copy, then Undo my changes.
    [Tags]    spec:war-reserve
    Check Guidance Editable

Save To The Server Keeps The Assessment And History Lists It At 1440
    [Tags]    spec:war-reserve    mock_only
    Require Mock Mode    ${WR_SAVE_REASON}
    Check Save To The Server

Class I Is Worked Out From The Units On A Saved Assessment At 1440
    [Tags]    spec:war-reserve    mock_only
    Require Mock Mode    ${WR_SAVED_REASON}
    Check Class I From Units    1440    900

Class I Is Worked Out From The Units On A Saved Assessment At 390
    [Tags]    spec:war-reserve    mock_only
    Require Mock Mode    ${WR_SAVED_REASON}
    Check Class I From Units    390    844

Class II/VII Is Worked Out By CARF On A Saved Assessment At 1440
    [Tags]    spec:war-reserve    mock_only
    Require Mock Mode    ${WR_SAVED_REASON}
    Check Class II VII By CARF    1440    900

Class II/VII Is Worked Out By CARF On A Saved Assessment At 390
    [Tags]    spec:war-reserve    mock_only
    Require Mock Mode    ${WR_SAVED_REASON}
    Check Class II VII By CARF    390    844

Factors Reads Site Factors And Delivery Asks The Router For Its Legs At 1440
    [Documentation]    Live: Ask GLADM's router runs (POST /routing/distance is a calculation; nothing is kept but the
    ...                router's leg cache).
    [Tags]    spec:war-reserve
    Check Factors And Router Legs

On A Phone What This Step Means Jumps To The Step's Answer At 390
    [Tags]    spec:war-reserve
    Check Step Meaning Jump On A Phone

One GLADM Page With No Frame Of Its Own And No Inner Scroll At 1440
    [Tags]    spec:war-reserve
    Check One GLADM Page    1440    900

One GLADM Page With No Frame Of Its Own And No Inner Scroll At 768
    [Tags]    spec:war-reserve
    Check One GLADM Page    768    1024

One GLADM Page With No Frame Of Its Own And No Inner Scroll At 390
    [Tags]    spec:war-reserve
    Check One GLADM Page    390    844

Force From GLADM's Units At 1440
    [Tags]    spec:war-reserve    mock_only
    Require Mock Mode    ${WR_SAVED_REASON}
    Check Force From Units    1440    900

Force From GLADM's Units At 390
    [Tags]    spec:war-reserve    mock_only
    Require Mock Mode    ${WR_SAVED_REASON}
    Check Force From Units    390    844

III(B) And V(W) Are Worked Out With ONR's Calculators From The Force List At 1440
    [Tags]    spec:war-reserve    mock_only
    Require Mock Mode    ${WR_SAVED_REASON}
    Check Fuel And Ammo From Force List    1440    900

III(B) And V(W) Are Worked Out With ONR's Calculators From The Force List At 390
    [Tags]    spec:war-reserve    mock_only
    Require Mock Mode    ${WR_SAVED_REASON}
    Check Fuel And Ammo From Force List    390    844

# ==============================================================================
# war-reserve-briefs.spec.ts (the CG brief and executive summary previews)
# ==============================================================================
The CG Brief Preview Marks Every Slide With Print Save As And Close At 1440
    [Documentation]    Live: the preview, its slides and Print (the browser's print is stubbed); Save as… (it POSTs its
    ...                audit record) is mock only.
    [Tags]    spec:war-reserve-briefs
    Check CG Brief Preview

The Executive Summary Preview Is One Marked Page Saved As A Recorded Download At 1440
    [Documentation]    Live: the preview; Save as… (it POSTs its audit record) is mock only.
    [Tags]    spec:war-reserve-briefs
    Check Executive Summary Preview

# ==============================================================================
# war-reserve-declutter.spec.ts (one header line, "⋯", the Practice menu and the step bar)
# ==============================================================================
War Reserve Declutter One Header Line More Menu Practice Menu And Step Bar At 1440
    [Tags]    spec:war-reserve-declutter
    Check War Reserve Declutter    1440    900    200    ${False}

War Reserve Declutter One Header Line More Menu Practice Menu And Step Bar At 768
    [Tags]    spec:war-reserve-declutter
    Check War Reserve Declutter    768    1024    220    ${True}

War Reserve Declutter One Header Line More Menu Practice Menu And Step Bar At 390
    [Tags]    spec:war-reserve-declutter
    Check War Reserve Declutter    390    844    220    ${True}

# ==============================================================================
# war-reserve-guide.spec.ts (J73's walk; its pictures are not ported, only its checks)
# ==============================================================================
J73 A Planner Makes An Assessment And Walks Its Eight Steps At 1440
    [Tags]    spec:war-reserve-guide    mock_only    needs-review
    Require Mock Mode    ${WR_CREATE_REASON}
    Check J73 Planner Walks Eight Steps    1440    900

J73 A Planner Makes An Assessment And Walks Its Eight Steps At 390
    [Tags]    spec:war-reserve-guide    mock_only    needs-review
    Require Mock Mode    ${WR_CREATE_REASON}
    Check J73 Planner Walks Eight Steps    390    844

J73 A MEF G-4 Who Did Not Save The Version Approves The Move At 1440
    [Tags]    spec:war-reserve-guide    mock_only    needs-review
    Require Mock Mode    ${WR_APPROVE_REASON}
    Check J73 G4 Approves    1440    900

J73 A MEF G-4 Who Did Not Save The Version Approves The Move At 390
    [Tags]    spec:war-reserve-guide    mock_only    needs-review
    Require Mock Mode    ${WR_APPROVE_REASON}
    Check J73 G4 Approves    390    844

J73 A Planner Runs The Practice Scenario Start To Finish At 1440
    [Documentation]    Live: the practice run (in the page) while the scenario has no saved copy; the CG brief preview is
    ...                opened and closed; Gunny is not opened on live.
    [Tags]    spec:war-reserve-guide    needs-review
    Check J73 Practice Start To Finish    1440    900

J73 A Planner Runs The Practice Scenario Start To Finish At 390
    [Tags]    spec:war-reserve-guide    needs-review
    Check J73 Practice Start To Finish    390    844

J73 A Planner Narrows What The Page Shows At 1440
    [Tags]    spec:war-reserve-guide    needs-review
    Check J73 Narrow The Scope    1440    900

J73 A Planner Narrows What The Page Shows At 390
    [Tags]    spec:war-reserve-guide    needs-review
    Check J73 Narrow The Scope    390    844

J73 A Dispatcher Has No War Reserve At 1440
    [Tags]    spec:war-reserve-guide    needs-review
    Require Mock Or Local    ${ROLE_REASON}
    Check J73 Dispatcher Has No War Reserve    1440    900

J73 A Dispatcher Has No War Reserve At 390
    [Tags]    spec:war-reserve-guide    needs-review
    Require Mock Or Local    ${ROLE_REASON}
    Check J73 Dispatcher Has No War Reserve    390    844

J73 Cleanup A Planner Archives Their Assessment And Can Restore It At 1440
    [Tags]    spec:war-reserve-guide    mock_only    needs-review
    Require Mock Mode    ${WR_CREATE_REASON}
    Check J73 Archive Cleanup    1440    900

J73 Cleanup A Planner Archives Their Assessment And Can Restore It At 390
    [Tags]    spec:war-reserve-guide    mock_only    needs-review
    Require Mock Mode    ${WR_CREATE_REASON}
    Check J73 Archive Cleanup    390    844

# ==============================================================================
# war-reserve-header-layout.spec.ts (breadcrumb readable, Next clear of the steps)
# ==============================================================================
War Reserve Header Breadcrumb Readable And Next Clear Of The Steps At 1440
    [Documentation]    Live: the practice scenario's screens; the new assessment's Run plan (a created record) is mock
    ...                only.
    [Tags]    spec:war-reserve-header-layout
    Check War Reserve Header Layout    1440    900

War Reserve Header Breadcrumb Readable And Next Clear Of The Steps At 768
    [Tags]    spec:war-reserve-header-layout
    Check War Reserve Header Layout    768    1024

War Reserve Header Breadcrumb Readable And Next Clear Of The Steps At 390
    [Tags]    spec:war-reserve-header-layout
    Check War Reserve Header Layout    390    844

War Reserve Header Breadcrumb Readable And Next Clear Of The Steps At 844 Phone Landscape
    [Tags]    spec:war-reserve-header-layout
    Check War Reserve Header Layout    844    390

# ==============================================================================
# war-reserve-new.spec.ts (New assessment, Copy, Archive and Restore)
# ==============================================================================
A Planner Creates A Blank Assessment And A Copy Of It At 1440
    [Documentation]    Live: the New form says what to fix before anything is sent and is filled in; it stops before
    ...                Create assessment (a created record).
    [Tags]    spec:war-reserve-new
    Check Create Blank Assessment And Copy    1440    900

A Planner Creates A Blank Assessment And A Copy Of It At 390
    [Tags]    spec:war-reserve-new
    Check Create Blank Assessment And Copy    390    844

A Planner Archives A Saved Assessment And Restores It At 1440
    [Tags]    spec:war-reserve-new    mock_only
    Require Mock Mode    ${WR_CREATE_REASON}
    Check Archive And Restore    1440    900

A Planner Archives A Saved Assessment And Restores It At 390
    [Tags]    spec:war-reserve-new    mock_only
    Require Mock Mode    ${WR_CREATE_REASON}
    Check Archive And Restore    390    844

# ==============================================================================
# war-reserve-next-run.spec.ts (one Next per step, approval explained first, no demo run on your own)
# ==============================================================================
One Next Per Step Approval Explained First And No Demo Run On Your Own Assessment At 1440
    [Tags]    spec:war-reserve-next-run    mock_only
    Require Mock Mode    ${WR_CREATE_REASON}
    Check One Next Per Step    1440    900

One Next Per Step Approval Explained First And No Demo Run On Your Own Assessment At 390
    [Tags]    spec:war-reserve-next-run    mock_only
    Require Mock Mode    ${WR_CREATE_REASON}
    Check One Next Per Step    390    844

A G-4 Who Did Not Save The Version Approves And The Practice Run Keeps Its Demo At 1440
    [Tags]    spec:war-reserve-next-run    mock_only
    Require Mock Mode    ${WR_APPROVE_REASON}
    Check G4 Approves And Practice Demo Run

# ==============================================================================
# war-reserve-own-plan.spec.ts (a new assessment's Support plan, PDF and CSV are its own)
# ==============================================================================
A New Assessment's Support Plan PDF And CSV Are Its Own At 1440
    [Tags]    spec:war-reserve-own-plan    mock_only
    Require Mock Mode    ${WR_CREATE_REASON}
    Check Own Support Plan    1440    900

A New Assessment's Support Plan PDF And CSV Are Its Own At 390
    [Tags]    spec:war-reserve-own-plan    mock_only
    Require Mock Mode    ${WR_CREATE_REASON}
    Check Own Support Plan    390    844

The Practice Scenario Keeps Its Own Support Plan At 1440
    [Tags]    spec:war-reserve-own-plan
    Check Practice Keeps Its Support Plan

# ==============================================================================
# war-reserve-scope.spec.ts (the scope bar and the location tree)
# ==============================================================================
War Reserve Scope Bar And Location Tree At 1440
    [Documentation]    Live: the scope bar, the classes picker and the tree; the UIC search and pick use the mock's tree
    ...                (mock only); the scope lives in the address.
    [Tags]    spec:war-reserve-scope
    Check Scope Bar And Location Tree    1440    900    ${False}

War Reserve Scope Bar And Location Tree At 390
    [Tags]    spec:war-reserve-scope
    Check Scope Bar And Location Tree    390    844    ${True}

*** Keywords ***
# ==============================================================================
# amphibs-launcher and jigsaw-launcher
# ==============================================================================
Open Apps Page
    [Documentation]    openApps: the Apps page at a size. Mock: ${roles} through the role seed and, with ${off_seed}, the
    ...                site switch off. Live: the account's own roles; skips when the account has one app (no Apps page).
    [Arguments]    ${width}    ${height}    ${roles}    ${off_seed}=${NONE}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    roles=${roles}
        IF    $off_seed is not None    Set LocalStorage On Init    ${off_seed}    off
    ELSE
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    runtime_monitors=${True}
        Block App Writes    ${APPS_WRITES}
    END
    Goto E2E App    protected/apps
    ${apps}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot=apps-page]    timeout=45s
    Skip If    not ${is_mock} and not ${apps}    The live account has one app: GLADM shows it no Apps page.
    Should Be True    ${apps}    The Apps page did not open.

Check Launcher Tile Opens
    [Documentation]    The tile, its one line and its link (the app's own origin, a new tab, noopener noreferrer); in mock
    ...                mode the link is followed and the new tab's address checked.
    [Arguments]    ${width}    ${height}    ${app}
    ${is_mock}=    Is Mock Mode
    Open Apps Page    ${width}    ${height}    ${app}[roles]
    ${href}=    Set Variable    ${app}[origin]/
    IF    not ${is_mock}
        ${href}=    Live Site Link    ${app}[field]
        Skip If    not $href    The live site has no ${app}[field] (GET /system/links): the ${app}[what] launcher is off there.
    END
    ${tile}=    Set Variable    [data-slot=${app}[slot]]
    ${shown}=    Run Keyword And Return Status    Node Should Be Shown    ${tile}
    Skip If    not ${is_mock} and not ${shown}    The live account sees no ${app}[what] tile (no role that may use it).
    Should Be True    ${shown}    No ${app}[what] tile on the Apps page.
    ${link}=    Wait For Role Element    link    ${app}[link]    within=${tile}
    Node Attribute Should Be    ${link}    href    ${href}
    Node Attribute Should Be    ${link}    target    _blank
    Node Attribute Should Be    ${link}    rel    noopener noreferrer
    Node Should Contain    ${tile}    ${app}[blurb]
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 0    The Apps page scrolls sideways by ${over}px.
    IF    not ${is_mock}
        Log    Live: the link is not followed (it opens ONR's own app, outside GLADM).
        Live Writes Should Not Have Been Tried
        RETURN
    END
    # The mock's origin does not answer on a test machine: the address the new tab was sent to is what is checked.
    ${url}=    Address Of New Tab After Click    ${link}
    Should Start With    ${url}    ${app}[origin]
    Node Should Be Shown    [data-slot=apps-page]

Check No Launcher Tile For Role
    [Arguments]    ${width}    ${height}    ${app}
    Open Apps Page    ${width}    ${height}    ${app}[no_roles]
    Node Should Be Shown    [data-slot=app-tile]
    Node Count Should Be    [data-slot=${app}[slot]]    0

Check No Launcher Tile On A Site Without It
    [Arguments]    ${width}    ${height}    ${app}
    ${is_mock}=    Is Mock Mode
    Open Apps Page    ${width}    ${height}    ${app}[roles]    off_seed=${app}[seed]
    IF    not ${is_mock}
        ${url}=    Live Site Link    ${app}[field]
        Skip If    $url    The live site has the ${app}[what] launcher (${app}[field] ${url}).
    END
    Node Should Be Shown    [data-slot=app-tile]
    Node Count Should Be    [data-slot=${app}[slot]]    0
    Live Writes Should Not Have Been Tried

# ==============================================================================
# arg-presence
# ==============================================================================
Check ARG Presence
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Fleet    protected/naval/presence    ${width}    ${height}    pin_today=${False}    gate=${False}
    Skip If Live Page Denied    ARG presence
    ${page}=    Run Keyword And Return Status    Fleet Heading Should Show    ARG presence    timeout=30
    Skip If    not ${is_mock} and not ${page}    The live account can't open ARG presence (no MEU/ARG naval-planning role).
    Should Be True    ${page}    ARG presence did not open.
    ${chart}=    Set Variable    [data-slot="presence-chart"]
    IF    ${is_mock}
        Node Should Contain    [data-slot="practice-notice"]    Practice data.
        Node Should Contain    [data-slot="plan-sentence"]    This plan keeps 2.14 ARGs deployed on average against 3
        Verify Role Element Visible    img    /11 of 36 months reach 3/    within=${chart}
        Node Should Contain    [data-slot="robustness"]    one planned on schedule would keep 1.83
    ELSE
        ${has_plan}=    Run Keyword And Return Status    Node Should Be Shown    ${chart}    timeout=30s
        Skip If    not ${has_plan}    The live ARG presence page shows no plan.
        Node Should Be Shown    [data-slot="plan-sentence"]
    END
    Click Node Text    ${chart}    Show as a table
    Verify Role Element Visible    table    within=${chart}
    Audit
    Page Should Not Scroll Sideways

    Click Role Element    tab    Ships and ARGs
    ${ships}=    Wait For Role Element    list    Ships    exact=${True}
    Location Should Match    tab\=ships
    IF    ${is_mock}
        ${n}=    Count Role Elements    listitem    within=${ships}
        Should Be Equal As Integers    ${n}    32
        Node Text Should Be Shown    ${ships}    /^LHD-A can't redeploy until Feb 2030: dwell 2×/
        Node Text Should Be Shown    ${ships}    /^LSD-A leaves service Sep 2028: no work-up, deployment or maintenance/
    END
    Audit
    Page Should Not Scroll Sideways

    # Docks and sea days (amphibs plan 1.3, 1.4)
    Click Role Element    tab    Docks and sea days
    ${limits}=    Set Variable    [data-slot="limits"]
    Location Should Match    tab\=limits
    Node Should Be Shown    ${limits}
    IF    ${is_mock}
        Node Count Should Be    [data-slot="drydock"]    3    within=${limits}
        Node Text Should Be Shown    ${limits}    /^LSD-F's docking availability starts Jan 2027, not Dec 2026 as planned/
        Node Should Contain    [data-slot="sea-rule"]    at most 220 days at sea in any 12 months    within=${limits}
    END
    Audit
    Page Should Not Scroll Sideways

    Click Role Element    tab    Costly slips
    Node Should Be Shown    [data-slot="slip-list"]
    IF    ${is_mock}    Node Should Contain    li    If LPD-H's maintenance availability    within=[data-slot="slip-list"]
    Audit
    Page Should Not Scroll Sideways

    # What if LPD-D's availability slips 3 months: the difference in words, figures and by month.
    Click Role Element    tab    What if
    ${ship}=    Wait For Role Element    combobox    Ship    exact=${True}
    ${slips}=    Wait For Role Element    combobox    Its availability slips
    IF    not ${is_mock}
        Verify Role Element Visible    button    Show the difference
        Log    Live: stops before Show the difference (the what-if is kept with the plan) and Make a plan.
        Live Writes Should Not Have Been Tried
        RETURN
    END
    Select By Value Or Label    ${ship}    LPD-D
    Select By Value Or Label    ${slips}    3
    Click Role Element    button    Show the difference
    ${result}=    Set Variable    [data-slot="what-if-result"]
    Node Should Contain    ${result}    If LPD-D's availability slips 3 months, the best re-plan has 69 ARG-months
    Node Should Contain    ${result}    77 → 69
    Audit
    Page Should Not Scroll Sideways

    # Make a new plan: being made, then shown. The ships default to the fleet schedule in force.
    ${fleet}=    Wait For Role Element    combobox    Ships in a new plan
    Field Value Should Be    ${fleet}    1
    Click Role Element    radio    On schedule
    Click Role Element    button    Make a plan
    Node Should Be Shown    [data-slot="plan-running"]
    Node Should Be Shown    [data-slot="plan-sentence"]    timeout=15s
    ${plan}=    Wait For Role Element    combobox    Plan    exact=${True}
    Field Value Should Be    ${plan}    2
    Node Should Contain    [data-slot="plan-sentence"]    This plan keeps 0.89 ARGs deployed on average against 1
    ${notice}=    Set Variable    [data-slot="fleet-notice"]
    Node Should Contain    ${notice}    The ships of Pacific amphibious fleet.
    Click Node Text    ${notice}    What this plan assumed (4)
    Node Text Should Be Shown    ${notice}    /every ship counts as ready\\.$/
    Audit
    Page Should Not Scroll Sideways

    # Make this the schedule (amphibs plan 5.1): a draft copy with the plan's ARGs
    ${make}=    Set Variable    [data-slot="make-schedule"]
    Click Role Element    button    Make a draft schedule    within=${make}
    ${made}=    Set Variable    [data-slot="make-schedule-result"]
    Node Should Contain    ${made}    Draft made: Draft from ARG presence plan 2 from Pacific amphibious fleet.
    Click Node Text    ${made}    What changed on the draft (4)
    Verify Role Element Visible    link    Open the draft schedule    within=${made}
    Audit
    Page Should Not Scroll Sideways

    # Start a plan from a fix (amphibs plan 5.2)
    ${from}=    Wait For Role Element    combobox    Start from
    ${first_fix}=    Execute Javascript    return arguments[0].options[1].textContent;    ARGUMENTS    ${from}
    Select From List By Label    ${from}    ${first_fix}
    Node Should Contain    [data-slot="from-fix-help"]    stay where the fix put them
    Click Role Element    button    Make a plan
    Click Node Text    ${notice}    /^What this plan assumed/
    Node Text Should Be Shown    ${notice}    /^Made from Fix the schedule \\d+ of /    timeout=15s
    Audit
    Page Should Not Scroll Sideways

Check Amphibious Menu Link
    [Documentation]    The MEU/ARG menu's Amphibious section links ${name}; it opens the page.
    [Arguments]    ${name}    ${href}    ${heading}    ${gate}=${True}
    Open Fleet    protected/apps/meu    1440    900    gate=${gate}    page=${False}
    Skip If Live Page Denied    MEU/ARG
    Open Amphibious Flyout
    ${link}=    Wait For Role Element    link    ${name}    exact=${True}    within=[data-slot="nav-flyout"]
    Node Attribute Should Match    ${link}    href    ${href}
    Click Element    ${link}
    Fleet Heading Should Show    ${heading}
    Live Writes Should Not Have Been Tried

# ==============================================================================
# fleet-adopt
# ==============================================================================
Check Apply This Fix
    [Arguments]    ${width}    ${height}
    ${desktop}=    Evaluate    int($width) == 1440
    Open Fleet    ${FIX_4}    ${width}    ${height}    pin_today=${False}
    ${panel}=    Node Element    [data-slot="apply-fix"]    timeout=90s
    Verify Role Element Visible    heading    Apply this fix    level=3    within=${panel}    timeout=90
    Node Should Contain    ${panel}    changes until you apply
    Verify Role Element Visible    button    Apply all 141 changes    within=${panel}
    IF    ${desktop}
        Audit
        Page Should Not Scroll Sideways
    END

    # Choose changes: by ship, a count; the shorter after-docking alone brings its DSRA's move, named.
    Click Role Element    button    Choose changes…    within=${panel}
    ${sheet}=    Wait For Role Element    dialog    Choose changes to apply
    Node Text Should Be    [data-slot="apply-count"]    0 of 141 changes chosen    within=${sheet}
    Click Role Element    button    Show the changes for ARG deployments    within=${sheet}
    ${arg}=    Wait For Role Element    list    Changes: ARG deployments    within=${sheet}
    Click Role Element    checkbox    /lha6_deployment_001 \\(dep\\) is 47 days longer/    within=${arg}
    Node Text Should Be    [data-slot="apply-count"]    1 of 141 changes chosen    within=${sheet}
    IF    ${desktop}    Audit    [data-slot="apply-choose"]
    Click Role Element    button    Apply 1 change    within=${sheet}
    Node Should Contain    [data-slot="apply-linked"]    Deployment lha6_deployment_001 (dep) moves 57 days later    within=${sheet}
    IF    ${desktop}    Audit    [data-slot="apply-choose"]
    Click Role Element    button    Apply 2 changes    within=${sheet}
    Verify Role Element Hidden    dialog    Choose changes to apply
    ${done}=    Set Variable    [data-slot="apply-done"]
    Node Should Match    ${done}    Applied 2 changes to .*\\.
    Node Should Contain    ${done}    1 more change came with the ones you picked
    IF    ${desktop}
        Audit
        Page Should Not Scroll Sideways
    END

    # Undo, then Apply all: the confirm says what changes, in plain words.
    Click Role Element    button    Undo this apply    within=${done}
    ${undo}=    Wait For Role Element    alertdialog    Undo this apply?
    Click Role Element    button    Undo the apply    within=${undo}
    Node Should Contain    [data-slot="apply-undone"]    Undid the apply of 2 changes
    Click Role Element    button    Apply all 141 changes    within=[data-slot="apply-fix"]
    ${confirm}=    Wait For Role Element    alertdialog    /^Apply 141 changes to /
    Node Should Contain    ${confirm}    118 moved, 16 longer or shorter and 7 crew changes.
    IF    ${desktop}    Audit    [role="alertdialog"]
    Click Role Element    button    Apply 141 changes    exact=${True}    within=${confirm}
    Node Should Match    ${done}    Applied 141 changes to .*\\.
    Verify Role Element Visible    button    Undo this apply
    IF    ${desktop}
        Audit
        Page Should Not Scroll Sideways
    END

# ==============================================================================
# fleet-args
# ==============================================================================
Open ARGs Tab
    [Arguments]    ${width}    ${height}    ${seeds}=${NONE}
    Open Fleet    protected/apps/meu    ${width}    ${height}    seeds=${seeds}    page=${False}
    Goto E2E App    protected/naval/fleet-schedule?tab\=args
    Fleet Heading Should Show
    Verify Role Element Visible    heading    ARGs from this schedule    level=2    within=[data-slot="fleet-args"]

Check ARGs From The Schedule
    Open ARGs Tab    1440    900
    ${section}=    Set Variable    [data-slot="fleet-args"]
    Node Should Contain    [data-slot="fleet-args-line"]    No ARGs made from this schedule yet.    within=${section}
    Verify Role Element Visible    button    Create ARGs from this schedule    within=${section}
    Audit
    Click Role Element    button    Create ARGs from this schedule    within=${section}
    ${dialog}=    Wait For Role Element    dialog    ARGs from this schedule
    Node Should Match    [data-slot="fleet-args-headline"]    ^This creates \\d+ ARGs?\\.$    within=${dialog}
    Node Should Contain    ${dialog}    (big deck) joins
    Audit    [role="dialog"]
    Click Role Element    button    Create these ARGs    within=${dialog}
    Verify Role Element Hidden    dialog    ARGs from this schedule

    ${card}=    Node Element    [data-slot="fleet-arg"]    ${section}
    Node Should Contain    ${card}    No MEU yet
    Node Should Contain    [data-slot="fleet-args-line"]    no MEU yet    within=${section}
    Verify Role Element Visible    button    Refresh ARGs from this schedule    within=${section}
    Audit
    Click Role Element    button    Set the MEU    within=${card}
    ${meu}=    Wait For Role Element    dialog    /^Set the MEU of /
    Verify Role Element Visible    combobox    MEU    exact=${True}    within=${meu}
    Audit    [role="dialog"]
    # Pick a unit of the user's tree and save: the ARG now has an MEU (the mock names it by id).
    Click Role Element    option    within=${meu}
    Click Role Element    button    Save the MEU    within=${meu}
    Verify Role Element Hidden    dialog    /^Set the MEU of /
    ${card}=    Node Element    [data-slot="fleet-arg"]    ${section}
    Node Should Not Contain    [data-slot="fleet-arg-meu"]    No MEU yet    within=${card}
    Verify Role Element Visible    button    Change the MEU    within=${card}
    Page Should Not Scroll Sideways

Check ARG Name Already Taken
    [Arguments]    ${width}    ${height}
    ${race}=    Create Dictionary    gladm.mock.fleetArgsRace=1
    Open ARGs Tab    ${width}    ${height}    seeds=${race}
    ${section}=    Set Variable    [data-slot="fleet-args"]
    Click Role Element    button    Create ARGs from this schedule    within=${section}
    ${dialog}=    Wait For Role Element    dialog    ARGs from this schedule
    Node Should Match    [data-slot="fleet-args-headline"]    ^This creates \\d+ ARGs?\\.$    within=${dialog}
    Click Role Element    button    Create these ARGs    within=${dialog}
    ${notice}=    Node Element    [data-slot="arg-name-taken"]    ${dialog}
    Node Should Match    ${notice}    ^An ARG named ".+" already exists\\. Pick another name or open that one\\.
    ${open}=    Wait For Role Element    link    /^Open that ARG/    within=${notice}
    Node Attribute Should Match    ${open}    href    arg\=9650900
    ${create}=    Wait For Role Element    button    Create these ARGs    within=${dialog}
    Node Should Be Disabled    ${create}
    Audit    [role="dialog"]
    Page Should Not Scroll Sideways
    Click Role Element    button    Pick free names and check again    within=${notice}
    Node Should Be Hidden    [data-slot="arg-name-taken"]
    Node Should Match    ${dialog}    New: .+ \\S+ \\(2\\)
    Node Should Contain    ${dialog}    to tell them apart
    Click Role Element    button    Create these ARGs    within=${dialog}
    Verify Role Element Hidden    dialog    ARGs from this schedule
    Node Should Be Shown    [data-slot="fleet-arg"]    ${section}
    Node Should Match    ${section}    ${SPACE}\\(2\\)

# ==============================================================================
# fleet-compare
# ==============================================================================
Check Compare Schedules
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${desktop}=    Evaluate    int($width) == 1440
    Open Fleet    protected/naval/fleet-schedule    ${width}    ${height}
    Fleet Heading Should Show
    # one click from What needs attention: the schedule as it stands against the latest fix
    ${quick}=    Set Variable    [data-slot="attention-compare"]
    ${has_quick}=    Run Keyword And Return Status    Node Should Be Shown    ${quick}    timeout=10s
    IF    ${is_mock} or ${has_quick}
        Click Node    ${quick}
        Fleet Heading Should Show    Compare schedules
        IF    ${is_mock}
            Verify Role Element Visible    heading    Fix 4 against In force    level=2    within=[data-slot="compare-answer"]
        END
        Go Back
        Fleet Heading Should Show
    END
    Click Role Element    link    Compare with another schedule or fix
    Fleet Heading Should Show    Compare schedules
    IF    ${is_mock}    Node Should Contain    [data-slot="compare-same"]    Both sides are the same.

    ${b}=    Wait For Role Element    group    With (B)
    ${version}=    Wait For Role Element    combobox    Version    within=${b}
    IF    ${is_mock}
        ${fix}=    Set Variable    Fix 4: the schedule it worked out (162 changes)
        ${n}=    Execute Javascript    return [...arguments[0].options].filter((o) => o.textContent.includes('Fix 4:')).length;
        ...    ARGUMENTS    ${version}
        Should Be Equal As Integers    ${n}    1
    ELSE
        ${fix}=    Execute Javascript
        ...    const o = [...arguments[0].options].find((x) => /^Fix \\d+:/.test(x.textContent.trim())); return o ? o.textContent.trim() : null;
        ...    ARGUMENTS    ${version}
        Skip If    $fix is None    The live schedule has no finished fix to compare with.
    END
    Select From List By Label    ${version}    ${fix}
    ${answer}=    Set Variable    [data-slot="compare-answer"]
    ${answer_head}=    Set Variable If    ${is_mock}    Fix 4 against In force    /against/
    Verify Role Element Visible    heading    ${answer_head}    level=2    within=${answer}
    Node Should Contain    [data-slot="compare-lead"]    from today to
    Node Should Contain    ${answer}    pieces of work differ
    IF    ${is_mock}    Node Should Contain    ${answer}    Fix 4: This plan
    Audit
    Page Should Not Scroll Sideways

    ${ships}=    Set Variable    [data-slot="compare-ships"]
    IF    ${desktop}
        ${picture}=    Set Variable    [data-slot="fix-picture"]
        Verify Role Element Visible    heading    Side by side, ship by ship    within=${picture}
        IF    ${is_mock}
            Click Role Element    button    /^LHA-7/    within=${picture}
            Node Should Contain    ${ships}    Showing LHA-7 only.
            Node Count Should Be    [data-ship]    1    within=${ships}
            Click Role Element    button    Show every ship    within=${ships}
        END
    ELSE
        Node Count Should Be    [data-slot="fix-picture"]    0
    END
    Click Node Text    ${NONE}    ARG coverage year by year
    Node Should Be Shown    [data-slot="compare-years"] tbody tr
    Audit
    Page Should Not Scroll Sideways
    Live Writes Should Not Have Been Tried

# ==============================================================================
# fleet-custom-window
# ==============================================================================
Check Custom Period And Change Dates
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 640
    ${picker}=    Set Variable    [data-slot="period-picker"]
    Open Fleet    protected/naval/fleet-schedule    ${width}    ${height}
    Fleet Heading Should Show
    # the page opens on the applied planning window
    Radio Should Be On    /^Planning window \\(/    ${picker}
    # Custom…: From and To start at the dates shown (5 years: a year back to 5 ahead), nothing jumps
    Click Role Element    radio    5 years    exact=${True}    within=${picker}
    Click Role Element    radio    Custom…    exact=${True}    within=${picker}
    ${custom}=    Wait For Role Element    form    Your dates    exact=${True}    within=${picker}
    ${from}=    Wait For Role Element    textbox    From    exact=${True}    within=${custom}
    ${to}=    Wait For Role Element    textbox    To    exact=${True}    within=${custom}
    IF    ${is_mock}
        Field Value Should Be    ${from}    26 Oct 2025
        Field Value Should Be    ${to}    25 Oct 2031
    END
    Location Should Not Match    from\=

    # plain words when To comes before From
    Type Date    ${from}    1 Oct 2027
    Type Date    ${to}    30 Sep 2026
    Node Should Contain    ${custom}    “To” must come after “From”.
    Click Role Element    button    Show these dates    within=${custom}
    Location Should Not Match    from\=
    Audit

    # FY27 typed in: the figures, sentences, strip and charts count that window; the address keeps it
    Type Date    ${from}    1 Oct 2026
    Type Date    ${to}    30 Sep 2027
    Node Should Not Contain    ${custom}    must come after
    Click Role Element    button    Show these dates    within=${custom}
    Location Should Match    ${FY27}
    Radio Should Be On    Custom…    ${picker}
    Node Text Should Be    [data-slot="period-words"]    Your dates: 1 Oct 2026 to 30 Sep 2027.
    Node Should Be Shown    [data-slot="usage-under"] [data-slot="args-chart"]
    # ARG coverage is on its own tab; the period stays as it is
    Click Role Element    tab    ARGs and drydocks
    ${coverage}=    Section With Heading    ARG coverage
    ${sentence}=    Set Variable If    ${is_mock}    ^In your dates: An ARG is deployed on [\\d,]+ of 365 days    ^In your dates:${SPACE}
    Node Should Match    [data-slot="coverage-sentence"]    ${sentence}    within=${coverage}
    Node Count Should Be    [data-slot="past-sentence"]    0    within=${coverage}
    Node Count Should Be    [data-slot="coverage-strip"] [data-level]    12    within=${coverage}
    Audit
    Page Should Not Scroll Sideways

    # a fiscal year in one pick
    ${custom}=    Wait For Role Element    form    Your dates    exact=${True}    within=${picker}
    ${fy}=    Wait For Role Element    combobox    Or a fiscal year    within=${custom}
    ${fy28}=    Set Variable    FY28: 1 Oct 2027 to 30 Sep 2028
    ${has_fy28}=    Execute Javascript    return [...arguments[0].options].some((o) => o.textContent.trim() === arguments[1]);
    ...    ARGUMENTS    ${fy}    ${fy28}
    IF    ${is_mock} or ${has_fy28}
        Select From List By Label    ${fy}    ${fy28}
        Location Should Match    from\=2027-10-01
        Node Text Should Be    [data-slot="period-words"]    Your dates: 1 Oct 2027 to 30 Sep 2028.
        IF    ${is_mock}    Node Should Match    [data-slot="coverage-sentence"]    of 366 days    within=${coverage}
    END

    # a shared link opens on the same window
    Goto E2E App    protected/naval/fleet-schedule?from\=2026-10-01&to=2027-09-30
    Node Text Should Be    [data-slot="period-words"]    Your dates: 1 Oct 2026 to 30 Sep 2027.    timeout=60s
    Radio Should Be On    Custom…    ${picker}
    # a link whose dates can't be shown says so, and shows the default
    Goto E2E App    protected/naval/fleet-schedule?from\=2027-09-30&to=2026-10-01
    Node Text Should Be    [data-slot="period-link-problem"]
    ...    The dates in the address can’t be shown. “To” must come after “From”.    timeout=60s
    Radio Should Be On    /^Planning window \\(/    ${picker}

    # the dates go along to Compare and back
    Goto E2E App    protected/naval/fleet-schedule?from\=2026-10-01&to=2027-09-30
    Click Role Element    link    Compare with another schedule or fix
    Fleet Heading Should Show    Compare schedules
    Location Should Match    ${FY27}
    Click Role Element    link    Fleet schedule
    Fleet Heading Should Show
    Location Should Match    ${FY27}
    Node Text Should Be    [data-slot="period-words"]    Your dates: 1 Oct 2026 to 30 Sep 2027.

    # and to the fix: its before / after picture shows the same window
    ${entry}=    Set Variable    [data-slot="fix-entry"]
    ${has_fix}=    Run Keyword And Return Status    Verify Role Element Visible    link    See what changed    within=${entry}    timeout=30
    IF    ${is_mock} or ${has_fix}
        Click Role Element    link    See what changed    within=${entry}    timeout=30
        Fleet Heading Should Show    Fix the schedule
        Location Should Match    ${FY27}
        IF    not ${phone}
            ${fix_picker}=    Set Variable    [data-slot="fix-picture"] [data-slot="period-picker"]
            Radio Should Be On    Custom…    ${fix_picker}    timeout=30s
            Node Should Contain    ${fix_picker}    Period shown (from 1 Oct 2026; the past is shaded)
            Node Should Contain    [data-slot="coverage-after"]    of days in your dates
            Audit
        END
        Page Should Not Scroll Sideways
    END

    # Change dates…: the schedule in force changes only through a what-if copy, then the planning dates
    Goto E2E App    protected/naval/fleet-schedule
    ${line}=    Set Variable    [data-slot="fix-window-line"]
    Node Should Contain    ${line}    from today    timeout=30s
    Click Role Element    button    Change dates…    within=${line}
    ${copy}=    Wait For Role Element    dialog    Copy as a what-if
    Node Should Contain    ${copy}    Planning dates change on a what-if copy only
    Audit    [role="dialog"]
    IF    not ${is_mock}
        Log    Live: Copy as a what-if is cancelled (the copy and its planning dates are server-side writes).
        Click Role Element    button    Cancel    exact=${True}    within=${copy}
        Verify Role Element Hidden    dialog    Copy as a what-if
        Live Writes Should Not Have Been Tried
        RETURN
    END
    Click Role Element    button    Make the copy and change dates    within=${copy}
    ${dates}=    Wait For Role Element    dialog    Change the planning dates    timeout=30
    Page Should Contain Element    css:[data-slot="what-if-banner"]
    Verify Role Element Visible    textbox    /^Today/    within=${dates}
    Verify Role Element Visible    textbox    Plan from    within=${dates}
    ${gaps}=    Count Role Elements    radio    /No gaps inside the plan window/    within=${dates}
    Should Be Equal As Integers    ${gaps}    0
    # ONR's quick picks: whole years from Today, each keeping the other end; and the real today
    ${picks}=    Node Element    [data-slot="quick-picks"]    ${dates}
    Click Role Element    button    /^Plan to \\+10 yr, /    within=${picks}
    ${plan_to}=    Wait For Role Element    textbox    Plan to    within=${dates}
    Field Value Should Be    ${plan_to}    21 Oct 2036
    Node Should Contain    [data-slot="real-today"]    Set to the real today (26 Oct 2026)    within=${dates}
    Type Date    ${plan_to}    30 Sep 2035
    Fill Role Element    textbox    /^Reason/    N95 asks: plan through FY35 only    within=${dates}
    Audit    [role="dialog"]
    Click Role Element    button    Save dates    within=${dates}
    Node Should Contain    [data-slot="dates-done"]    30 Sep 2035
    Node Should Contain    ${line}    to 30 Sep 2035
    Audit
    Page Should Not Scroll Sideways

# ==============================================================================
# fleet-edits
# ==============================================================================
Check Fleet Schedule Edits At Desktop
    Open Fleet    protected/naval/fleet-schedule    1440    900
    Fleet Heading Should Show
    # the planners' help is in How to read now
    Node Should Be Shown    [data-slot="how-to-read"]

    # A ship's list: every item that isn't over has Change.
    ${lha6}=    Wait For Role Element    button    /^LHA-6/
    Click Element    ${lha6}
    ${list}=    Wait For Role Element    list    LHA-6 in this period
    Verify Role Element Visible    button    /^Change ISRA,/    within=${list}
    Audit
    Click Role Element    button    /^Change ISRA,/    within=${list}

    # Move it: the rule's limit in words, the preview, the suggested reason.
    ${dialog}=    Wait For Role Element    dialog    Change LHA-6 ISRA
    ${move}=    Wait For Role Element    radio    /Move it/    within=${dialog}
    Node Should Be Checked    ${move}
    ${start}=    Wait For Role Element    textbox    /^New start/    within=${dialog}
    Type Date    ${start}    27 Oct 2029
    Node Text Should Be    [data-slot="edit-limit"]    A fix may move it up to 180 days earlier or later.    within=${dialog}
    Node Text Should Be    [data-slot="edit-preview"]    LHA-6 ISRA moves from 12 Sep 2029 to 27 Oct 2029 (+45 days).    within=${dialog}
    Fill Role Element    textbox    /^Reason/    Yard slot slipped (NAVSEA letter)    within=${dialog}
    Audit    [role="dialog"]
    Click Role Element    button    Save change    within=${dialog}

    # Saved: the toast says what changed, with Undo; the list and the bar are marked Edited.
    Toast Should Show    LHA-6 ISRA moves from 12 Sep 2029 to 27 Oct 2029
    Node Should Contain    [data-slot="edits-since-fix"]    1 item edited since the last fix
    ${list}=    Wait For Role Element    list    LHA-6 in this period
    Node Should Be Shown    [data-slot="edited-tag"]    ${list}
    Node Element    [data-ship="LHA-6"] [data-edited]

    # The change in Changes (its own tab): what, when, who, why, before -> after.
    Click Role Element    tab    Changes    exact=${True}
    ${changes}=    Wait For Role Element    region    Changes    exact=${True}
    Node Should Contain    [data-slot="history-change"]    Changed LHA-6 ISRA    within=${changes}
    Node Should Contain    [data-slot="history-change"]    Reason: Yard slot slipped (NAVSEA letter)    within=${changes}
    Node Should Contain    [data-slot="history-change"]    Start: 12 Sep 2029 → 27 Oct 2029    within=${changes}
    Audit

    # A crew change: only ships that may fill the seat, each with what it is doing then.
    Click Role Element    tab    Schedule    exact=${True}
    ${lha6}=    Wait For Role Element    button    /^LHA-6/
    ${expanded}=    Get Element Attribute    ${lha6}    aria-expanded
    IF    $expanded != 'true'    Click Element    ${lha6}
    ${list}=    Wait For Role Element    list    LHA-6 in this period
    Click Role Element    button    /^Change Deployment, integrated phase/    within=${list}
    ${crew}=    Wait For Role Element    dialog    /^Change Deployment with LHA-6/
    Click Role Element    radio    /Change a ship in its crew/    within=${crew}
    ${seat}=    Wait For Role Element    combobox    Seat    exact=${True}    within=${crew}
    Select From List By Value    ${seat}    flex
    Fill Role Element    combobox    /^Ship/    LSD-49    within=${crew}
    Click Role Element    option    /LSD-49/    within=${crew}
    Node Should Contain    [data-slot="edit-preview"]    LSD-49 takes the flex seat    within=${crew}
    Audit    [role="dialog"]
    Click Role Element    button    Save change    within=${crew}
    Toast Should Show    LSD-49 fills the flex seat

Check Fleet Schedule Edit On A Phone
    Open Fleet    protected/naval/fleet-schedule    390    844
    ${ships}=    Wait For Role Element    list    Ships    exact=${True}    timeout=60
    ${card}=    Node Element    [data-ship="LHA-6"]    ${ships}
    Click Node Text    ${card}    Show all in this period
    Click Role Element    button    /^Change ISRA,/    within=${card}
    ${dialog}=    Wait For Role Element    dialog    Change LHA-6 ISRA
    ${start}=    Wait For Role Element    textbox    /^New start/    within=${dialog}
    Type Date    ${start}    27 Oct 2029
    Node Should Contain    [data-slot="edit-preview"]    (+45 days)    within=${dialog}
    Audit    [role="dialog"]
    Click Role Element    button    Save change    within=${dialog}
    Node Should Be Shown    [data-sonner-toast]

Check Fleet Schedule Edit On A Tablet
    ${is_mock}=    Is Mock Mode
    Open Fleet    protected/naval/fleet-schedule    768    1024
    Fleet Heading Should Show
    ${ship}=    First Listed Ship
    Click Role Element    button    /^${ship}/
    ${list}=    Wait For Role Element    list    ${ship} in this period
    IF    ${is_mock}
        Click Role Element    button    /^Change ISRA,/    within=${list}
        ${dialog}=    Wait For Role Element    dialog    Change LHA-6 ISRA
        ${start}=    Wait For Role Element    textbox    /^New start/    within=${dialog}
        Type Date    ${start}    27 Oct 2029
        Node Should Contain    [data-slot="edit-preview"]    (+45 days)    within=${dialog}
        Audit    [role="dialog"]
        RETURN
    END
    ${change}=    Run Keyword And Return Status    Verify Role Element Visible    button    /^Change /    within=${list}    timeout=5
    Skip If    not ${change}    The live ship ${ship} has nothing in this period that may be changed.
    Click Role Element    button    /^Change /    within=${list}
    ${dialog}=    Wait For Role Element    dialog    /^Change ${ship}/
    Audit    [role="dialog"]
    Log    Live: the edit dialog is cancelled (Save change is a server-side write).
    Click Role Element    button    Cancel    exact=${True}    within=${dialog}
    Verify Role Element Hidden    dialog    /^Change ${ship}/
    Live Writes Should Not Have Been Tried

# ==============================================================================
# fleet-import
# ==============================================================================
Check Import And Download
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${desktop}=    Evaluate    int($width) == 1440
    ${phone}=    Evaluate    int($width) < 640
    ${actions}=    Set Variable If    ${phone}    [data-slot="schedule-menu"]    [data-slot="fleet-file-actions"]
    Open Fleet    protected/naval/fleet-schedule    ${width}    ${height}    pin_today=${False}
    IF    ${is_mock}
        Node Should Contain    [data-slot="schedule-line"]    Pacific amphibious fleet (in force): 21 ships    timeout=60s
    ELSE
        Node Should Be Shown    [data-slot="schedule-line"]    timeout=60s
        ${has}=    Run Keyword And Return Status    Node Should Be Shown    ${actions}    timeout=10s
        Skip If    not ${has}    The live account has no schedule file actions (it may not import or download).
    END

    # Download ONR files (.zip): ONR's three files and the manifest their scheduler opens (mock: the download POSTs
    # its audit record first).
    IF    ${is_mock}
        Capture Next Download
        Fleet Schedule Action    Download ONR files (.zip)    ${width}
        ${zip}=    Get Captured Download
        Should Match Regexp    ${zip}[name]    ^Pacific amphibious fleet \\(ONR files, \\d{1,2} \\w{3} \\d{4}\\)\\.zip$
        ${zip_path}=    Save Download To Disk    ${zip}
    END
    IF    ${desktop}    Audit
    Page Should Not Scroll Sideways

    # Import a schedule: the file is checked at once; the name comes from it (a free one).
    Fleet Schedule Action    Import a schedule    ${width}
    ${dialog}=    Wait For Role Element    dialog    Import a fleet schedule
    ${import}=    Wait For Role Element    button    Import    exact=${True}    within=${dialog}
    Node Should Be Disabled    ${import}
    IF    ${desktop}    Audit    [data-slot="import-dialog"]
    IF    not ${is_mock}
        Log    Live: the Import dialog is cancelled (no files chosen: the check is a server dry run and the import a write).
        Click Role Element    button    Cancel    exact=${True}    within=${dialog}
        Verify Role Element Hidden    dialog    Import a fleet schedule
        Live Writes Should Not Have Been Tried
        RETURN
    END

    # A file that isn't one of the three: named, in plain words; nothing imported.
    Create File    ${OUTPUT DIR}${/}rule_schema.json    {"templates": []}
    Create File    ${OUTPUT DIR}${/}notes.json    {"hello": 1}
    ${input}=    Labelled Control    ${dialog}    Choose the scheduler files
    Choose File    ${input}    ${OUTPUT DIR}${/}rule_schema.json\n${OUTPUT DIR}${/}notes.json
    Fill Role Element    textbox    /Name/    Odd files    within=${dialog}
    Node Should Contain    [data-slot="import-first-problem"]    Not one of the three scenario files    within=${dialog}    timeout=10s
    Node Should Be Disabled    ${import}
    IF    ${desktop}    Audit    [data-slot="import-dialog"]

    Click Role Element    button    Choose other files    within=${dialog}
    Fill Role Element    textbox    /Name/    ${EMPTY}    within=${dialog}
    ${input}=    Labelled Control    ${dialog}    Choose the scheduler files
    Choose File    ${input}    ${zip_path}
    ${name}=    Wait For Role Element    textbox    /Name/    within=${dialog}
    Field Value Should Be    ${name}    Pacific amphibious fleet (2)
    Node Should Contain    [data-slot="import-ready"]    Ready to import    within=${dialog}    timeout=10s
    Node Should Contain    [data-slot="import-ready"]    21    within=${dialog}
    IF    ${desktop}    Audit    [data-slot="import-dialog"]
    Page Should Not Scroll Sideways

    Click Role Element    button    Import    exact=${True}    within=${dialog}
    Verify Role Element Hidden    dialog    Import a fleet schedule
    Location Should Match    fleet-schedule\\?.*schedule\=2
    Node Should Contain    [data-slot="schedule-line"]    Pacific amphibious fleet (2): 21 ships
    IF    ${desktop}    Audit

    # A fix's downloads: the optimized schedule as ONR files, the change list as a spreadsheet.
    Goto E2E App    ${FIX_4}
    ${files}=    Set Variable    [data-slot="fix-downloads"]
    Node Should Be Shown    ${files}    timeout=20s
    Capture Next Download
    Click Role Element    button    Download the change list (.csv)    within=${files}
    ${csv}=    Get Captured Download
    Should Match Regexp    ${csv}[name]    ^Pacific amphibious fleet \\(change list, fix 4, .*\\)\\.csv$
    Capture Next Download
    Click Role Element    button    Download the optimized schedule (ONR files .zip)    within=${files}
    ${fix_zip}=    Get Captured Download
    Should Match Regexp    ${fix_zip}[name]    ^Pacific amphibious fleet \\(optimized schedule, fix 4, .*\\)\\.zip$
    IF    ${desktop}    Audit
    Page Should Not Scroll Sideways

# ==============================================================================
# fleet-model
# ==============================================================================
Check Change This What-If
    ${what_if}=    Create Dictionary    gladm.mock.fleetWhatIf=1
    Open Fleet    protected/naval/fleet-schedule?schedule\=2&tab=model    1440    900    seeds=${what_if}
    ${area}=    Wait For Role Element    region    Change this what-if    timeout=60
    ${ships}=    Wait For Role Element    radio    Ships (21)    exact=${True}    within=${area}
    Node Should Be Checked    ${ships}
    Verify Role Element Visible    button    Add a ship    exact=${True}    within=${area}
    Audit    [data-slot="fleet-model"]

    # Add a ship: pick it, its class comes from GLADM, the dry run says what will happen.
    Click Role Element    button    Add a ship    exact=${True}    within=${area}
    ${dialog}=    Wait For Role Element    dialog    Add a ship to this what-if
    Click Role Element    combobox    /^Ship/    within=${dialog}
    Click Role Element    option    /LPD-33/    within=${dialog}
    Node Text Should Be    [data-slot="model-summary"]    LPD-33 joins this what-if as an LPD, in service from 1 Jun 2029.    within=${dialog}
    Audit    [role="dialog"]
    Click Role Element    button    Add the ship    within=${dialog}
    Toast Should Show    LPD-33 joins this what-if
    Verify Role Element Visible    radio    Ships (22)    exact=${True}    within=${area}

    # Take out a ship that has deployed: refused, in words, before anything is sent.
    Click Role Element    button    Take LHD-8 out    within=${area}
    ${out}=    Wait For Role Element    dialog    Take LHD-8 out of this what-if
    Node Should Contain    [data-slot="model-incomplete"]    which already started    within=${out}
    ${take}=    Wait For Role Element    button    Take it out    within=${out}
    Node Should Be Disabled    ${take}
    Audit    [role="dialog"]
    Click Role Element    button    Cancel    exact=${True}    within=${out}

    # Add a deployment: its first day; the phases come from the rule; a ship in the big deck seat.
    Click Role Element    radio    Deployments and maintenance    within=${area}
    Click Role Element    button    Add a deployment    within=${area}
    ${dep}=    Wait For Role Element    dialog    Add a deployment
    ${start}=    Wait For Role Element    textbox    /^Starts \\(its first phase\\)/    within=${dep}
    Type Date    ${start}    1 Mar 2032
    Node Should Be Shown    [data-slot="deployment-phases"]    ${dep}
    ${bd}=    Wait For Role Element    combobox    /^Big deck/    within=${dep}
    Select Option Containing    ${bd}    LHA-7
    Node Should Contain    [data-slot="model-summary"]    crewed by LHA-7    within=${dep}
    Audit    [role="dialog"]
    Click Role Element    button    Add the deployment    within=${dep}
    Toast Should Show    is added

# ==============================================================================
# fleet-repair
# ==============================================================================
Check Fix The Schedule
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 640
    Open Fleet    protected/naval/fleet-schedule    ${width}    ${height}    pin_today=${False}
    ${entry}=    Set Variable    [data-slot="fix-entry"]
    IF    ${is_mock}
        Node Should Contain    [data-slot="fix-status"]    Done: 162 changes proposed    within=${entry}    timeout=30s
        Node Text Should Be    [data-slot="fix-options-line"]    Usually ready in under a minute.    within=${entry}
    ELSE
        ${has}=    Run Keyword And Return Status    Verify Role Element Visible    button    Fix the schedule    within=${entry}    timeout=30
        Skip If    not ${has}    The live account has no Fix the schedule (it may not fix the schedule).
    END
    Verify Role Element Visible    button    Fix the schedule    within=${entry}
    # the time limit by the button, 30 seconds to 1 hour
    ${limit}=    Wait For Role Element    combobox    Time limit    within=${entry}
    IF    ${is_mock}    Field Value Should Be    ${limit}    300
    Click Node Text    ${entry}    Options    exact=${True}
    ${crews}=    Wait For Role Element    checkbox    Keep crews as planned    within=${entry}
    IF    ${is_mock}    Node Should Be Checked    ${crews}    checked=${False}
    # the dates the next fix plans with, and Check inputs before it runs (GET .../repairs/check: nothing is kept)
    Node Should Contain    [data-slot="fix-window-line"]    from today    within=${entry}
    Click Role Element    button    Check inputs    within=${entry}
    IF    ${is_mock}
        Node Should Contain    [data-slot="fix-input-check"]    The scheduler accepts this schedule    within=${entry}
    ELSE
        Node Should Be Shown    [data-slot="fix-input-check"]    ${entry}    timeout=30s
    END
    IF    not ${phone}    Audit
    IF    not ${is_mock}
        Log    Live: stops before Fix the schedule (a fix run is a server-side record).
        Page Should Not Scroll Sideways
        Live Writes Should Not Have Been Tried
        RETURN
    END
    Click Node Text    ${entry}    Options    exact=${True}
    Click Role Element    button    Fix the schedule    within=${entry}

    Fleet Heading Should Show    Fix the schedule
    Location Should Match    fleet-schedule-fix\\?.*run\=5
    Node Should Contain    [data-slot="fix-progress"]    Searching
    Node Should Contain    [data-slot="fix-progress"]    of the best possible
    Verify Role Element Visible    button    Stop    exact=${True}
    # ONR's four steps, the search under way
    ${steps}=    Set Variable    [data-slot="fix-steps"]
    Node Should Contain    ${steps}    Reading inputs
    Node Should Match    [aria-current="step"]    Searching for the best plan    within=${steps}
    IF    not ${phone}    Audit
    Page Should Not Scroll Sideways

    Verify Role Element Visible    heading    What this fix does    level=2    timeout=20
    # ONR's status for the result, and its caption with one decimal place
    Node Should Contain    [data-slot="fix-status-name"]    Good plan found
    Node Should Match    [data-slot="fix-status-name"]    Solved in .* · could still improve by up to \\d
    # Answer first: ARG presence after vs before, what it moves, ONR's check.
    Node Should Match    [data-slot="fix-answer-lead"]
    ...    ^This fix breaks none of ONR’s rules and has an ARG deployed on \\d+\\.\\d% of days from today to Oct 2054, (up|down) from \\d+\\.\\d%
    Node Should Contain    [data-slot="fix-answer-more"]    moves 101 maintenance and training periods
    Node Should Contain    [data-slot="proposed-notice"]    Nothing has changed yet.
    Node Should Contain    [data-slot="fix-check"]    no rule broken
    Node Count Should Be    [data-slot="fix-highlights"] [data-highlight]    7
    IF    not ${phone}    Audit
    Page Should Not Scroll Sideways

    IF    ${phone}
        # Phones: no picture, no By year; the list by ship.
        Node Count Should Be    [data-slot="fix-picture"]    0
        ${by_year}=    Count Role Elements    radio    By year    exact=${True}
        Should Be Equal As Integers    ${by_year}    0
    ELSE
        ${picture}=    Set Variable    [data-slot="fix-picture"]
        Node Count Should Be    [data-ship]    21    within=${picture}
        Node Should Be Shown    [data-ship="LPD-25"] [data-bar="before"]    ${picture}
        Execute Javascript    document.querySelector('[data-slot="fix-picture"]').scrollIntoView({block: 'start'});
        # Under the ships: ARGs deployed and drydocks in use with the fix and as the schedule stands.
        ${usage}=    Node Element    [data-slot="fix-usage"]    ${picture}
        Node Element    [data-slot="args-chart"] [data-line="before"]    ${usage}
        Node Text Should Be    [data-slot="drydock-chart"] [data-slot="capacity-label"]    capacity 2    within=${usage}
        ${key}=    Wait For Role Element    list    Key to Drydocks in use    within=${usage}
        Node Should Contain    ${key}    With this fix
    END
    # "See LPD-25's changes": the list narrows to LPD-25, open.
    Click Role Element    button    See LPD-25’s changes
    Location Should Match    ship\=LPD-25
    ${lpd25}=    Wait For Role Element    list    Changes: LPD-25
    Node Count Should Be    :scope > li    10    within=${lpd25}
    Node Should Contain    :scope > li    ISRA: 15 days earlier    within=${lpd25}
    Node Text Should Be    [data-slot="fix-shown"]    10 of 162 changes shown.
    # why, where the schedule shows it: a full drydock at the planned dates, the work before it moving
    Node Should Contain    ${lpd25}    Why: At its planned dates more ships needed a drydock than there are docks, on 39 days.
    Node Should Contain    ${lpd25}    Why: Moves with this ship’s ISRA just before it, which moved 15 days earlier.
    IF    not ${phone}    Audit
    Page Should Not Scroll Sideways
    IF    not ${phone}
        Click Role Element    button    Show all changes
        Click Role Element    radio    By year    exact=${True}
        Location Should Match    by\=date
        Node Should Be Shown    [data-group="2027"]
        Audit
        Page Should Not Scroll Sideways
    END

    # Past fixes: the one where Gurobi couldn't run offers Try again and HiGHS by choice.
    ${past}=    Wait For Role Element    list    Past fixes    exact=${True}
    Node Count Should Be    :scope > li    4    within=${past}
    Click Role Element    link    Fix 3    exact=${True}    within=${past}
    Node Should Contain    [data-slot="fix-error"]    Gurobi couldn't make this plan
    Verify Role Element Visible    button    Try again    exact=${True}
    Verify Role Element Visible    button    Fix with HiGHS (rougher)
    IF    not ${phone}    Audit
    Page Should Not Scroll Sideways

    # The input problems: the first prominent, the rest listed.
    ${past}=    Wait For Role Element    list    Past fixes    exact=${True}
    Click Role Element    link    Fix 2    exact=${True}    within=${past}
    Node Should Contain    [data-slot="fix-error"]    LSD-47's ISRA (isra)
    Verify Role Element Visible    heading    2 more problems
    Click Node Text    ${NONE}    History of this fix
    ${history}=    Wait For Role Element    list    History of Fix 2
    Node Should Contain    ${history}    Asked for a fix: Automatic (Gurobi), up to 30 minutes
    IF    not ${phone}    Audit
    Page Should Not Scroll Sideways

# ==============================================================================
# fleet-rules
# ==============================================================================
Open The What-If Model Tab
    [Documentation]    The Model and rules tab of the mock's what-if copy (gladm.mock.fleetWhatIf), picked in Schedule.
    ${what_if}=    Create Dictionary    gladm.mock.fleetWhatIf=1
    Open Fleet    protected/naval/fleet-schedule?tab\=model    1440    900    seeds=${what_if}
    Pick The What-If Schedule

Check Rules On A What-If
    Open Fleet    protected/naval/fleet-schedule?tab\=model    1440    900
    # The schedule in force: its rules are read-only, with the way to a what-if.
    ${rules}=    Wait For Role Element    region    Rules    exact=${True}    timeout=60
    Node Should Contain    ${rules}    make a what-if copy of this schedule and change it there
    ${changes}=    Count Role Elements    button    /^Change the rule/    within=${rules}
    Should Be Equal As Integers    ${changes}    0

    # A what-if copy (as Copy as a what-if makes it): the mock starts with one when asked; pick it in Schedule.
    Set Local Storage Item    gladm.mock.fleetWhatIf    1
    Reload Page
    Wait For App Shell
    ${pick}=    Wait For Role Element    combobox    Schedule    exact=${True}    timeout=60
    ${n}=    Execute Javascript    return [...arguments[0].options].filter((o) => o.textContent.includes('What-if: ')).length;
    ...    ARGUMENTS    ${pick}
    Should Be Equal As Integers    ${n}    1
    Pick The What-If Schedule
    ${rules}=    Wait For Role Element    region    Rules    exact=${True}
    ${isra}=    Node Element    [data-rule="isra_block"]    ${rules}
    Node Should Contain    ${isra}    ISRA: 150 days, may move up to 180 days earlier or later; its length is fixed.
    Verify Role Element Visible    button    Change the rule: ISRA    within=${isra}
    Audit
    Click Role Element    button    Change the rule: ISRA    within=${isra}

    # The form: what the rule means, the rows by how far the work is from today, the dry run before → after.
    ${dialog}=    Wait For Role Element    dialog    Change the rule: ISRA
    Fill Role Element    textbox    /^Usual length/    140    within=${dialog}
    ${moves}=    Node Element    [data-slot="rule-moves"]    ${dialog}
    ${near}=    Wait For Role Element    group    Within 990 days of today    within=${moves}
    Fill Role Element    textbox    /^Earlier by up to/    60    within=${near}
    Fill Role Element    textbox    /^Later by up to/    60    within=${near}
    Node Should Contain    ${near}    A fix may move it up to 60 days earlier or later, at 25 a day.
    Node Should Contain    [data-slot="rule-preview"]    ISRA: usual length: 150 days → 140 days    within=${dialog}
    Fill Role Element    textbox    /^Reason/    Yard can do ISRAs in 140 days    within=${dialog}
    Audit    [role="dialog"]
    Click Role Element    button    Save rule    within=${dialog}

    # Saved: the toast with Undo; the list reads the new rule.
    Toast Should Show    ISRA: usual length: 150 days → 140 days
    Node Should Contain    [data-rule="isra_block"]    ISRA: 140 days, may move up to 180 days earlier or later

    # How often a rule repeats.
    ${rules}=    Wait For Role Element    region    Rules    exact=${True}
    Click Role Element    button    Change how often ISRA repeats    within=${rules}
    ${often}=    Wait For Role Element    dialog    How often: ISRA
    Click Role Element    checkbox    ISRA repeats    within=${often}
    Fill Role Element    textbox    /^Every/    1095    within=${often}
    Node Should Contain    [data-slot="rule-preview"]    ISRA: doesn’t repeat → repeats every 1,095 days (about 3 years).    within=${often}
    Audit    [role="dialog"]
    Click Role Element    button    Save rule    within=${often}
    Node Should Contain    [data-rule="isra_block"]    Repeats every 1,095 days (about 3 years)

Check Rules Drydock Lead Time And Slip
    Open The What-If Model Tab
    ${rules}=    Wait For Role Element    region    Rules    exact=${True}
    ${isra}=    Node Element    [data-rule="isra_block"]    ${rules}

    # Which work needs a drydock: ISRA, only in DD1.
    Click Role Element    button    Change the rule: ISRA    within=${isra}
    ${dialog}=    Wait For Role Element    dialog    Change the rule: ISRA
    Click Role Element    radio    /Drydock or facility/    within=${dialog}
    ${add}=    Wait For Role Element    combobox    /Add a facility it needs/    within=${dialog}
    Select From List By Value    ${add}    drydock
    Click Role Element    checkbox    DD1    exact=${True}    within=${dialog}
    Node Should Contain    [data-slot="rule-preview"]    ISRA: needs while it runs: none → 1 drydock    within=${dialog}
    Fill Role Element    textbox    /^Reason/    ISRA in DD1 this cycle    within=${dialog}
    Audit    [role="dialog"]
    Click Role Element    button    Save rule    within=${dialog}
    Node Should Contain    [data-rule="isra_block"]    Needs 1 drydock while it runs (only DD1).

    # A lead time to the next deployment, and a cost to skip it.
    Click Role Element    button    Change the rule: ISRA    within=[data-rule="isra_block"]
    ${dialog}=    Wait For Role Element    dialog    Change the rule: ISRA
    Click Role Element    radio    /Lead time/    within=${dialog}
    Click Role Element    button    Add a lead time    within=[data-slot="rule-lead-near"]
    Node Should Contain    [data-slot="rule-preview"]    ends no more than 365 days before the next deployment starts    within=${dialog}
    Audit    [role="dialog"]
    Click Role Element    button    Save rule    within=${dialog}
    Node Should Contain    [data-rule="isra_block"]    Ends no more than 365 days before the next deployment starts.

    # The whole block may slip later, at a cost per day.
    ${rules}=    Wait For Role Element    region    Rules    exact=${True}
    Click Role Element    button    Change the rules of the whole ISRA    within=${rules}
    ${block}=    Wait For Role Element    dialog    Change the rule: The whole ISRA
    Click Role Element    radio    /Slip later/    within=${block}
    Click Role Element    button    Let it slip later    within=${block}
    Node Should Contain    [data-slot="rule-preview"]    the whole block slips later    within=${block}
    Audit    [role="dialog"]
    Click Role Element    button    Save rule    within=${block}
    Node Should Contain    [data-rule="isra_block"]    The whole ISRA may slip up to 30 days later, at 10 a day.

Check Rules Phases Versions And New Kind
    Open The What-If Model Tab
    ${rules}=    Wait For Role Element    region    Rules    exact=${True}
    Click Role Element    button    Change the phases of ISRA    within=${rules}
    ${dialog}=    Wait For Role Element    dialog    Phases and versions: ISRA
    Fill Role Element    textbox    /Name of the phase/    Sea trials    within=${dialog}
    Node Should Contain    [data-slot="rule-preview"]    ISRA: new phase Sea trials, 7 days    within=${dialog}
    Audit    [role="dialog"]
    Click Role Element    button    Save rule    within=${dialog}
    Node Should Contain    [data-rule="isra_block"]    ISRA, sea trials: 7 days

    ${rules}=    Wait For Role Element    region    Rules    exact=${True}
    Click Role Element    button    /^Change the phases of DSRA/    within=${rules}
    ${v}=    Wait For Role Element    dialog    Phases and versions: DSRA
    Click Role Element    radio    /Rules change on a date/    within=${v}
    ${on}=    Wait For Role Element    textbox    /Rules change on/    within=${v}
    Type Date    ${on}    1 Jan 2030
    Node Should Be Shown    [data-slot="rule-preview"], [data-slot="rule-error"]    ${v}
    Click Role Element    button    Cancel    exact=${True}    within=${v}

    ${rules}=    Wait For Role Element    region    Rules    exact=${True}
    Click Role Element    button    Add a kind of work    within=${rules}
    ${add}=    Wait For Role Element    dialog    Add a kind of work
    Fill Role Element    textbox    /^Name/    SRA    within=${add}
    Fill Role Element    textbox    /First phase/    SRA    within=${add}
    Node Should Contain    [data-slot="rule-preview"]    New kind of work: SRA (maintenance)    within=${add}
    Audit    [role="dialog"]
    Click Role Element    button    Save rule    within=${add}
    Node Should Be Shown    [data-rule="SRA"]

Check Facilities And Last Done Dates
    Open The What-If Model Tab
    ${settings}=    Wait For Role Element    region    Model settings    exact=${True}
    Click Role Element    button    Add a facility    within=${settings}
    ${add}=    Wait For Role Element    dialog    Add a facility
    Fill Role Element    textbox    /^Name/    pier    within=${add}
    Fill Role Element    textbox    /How many/    3    within=${add}
    Node Should Contain    [data-slot="rule-preview"]    New facility: pier, a pool of 3.    within=${add}
    Audit    [role="dialog"]
    Click Role Element    button    Save rule    within=${add}
    Verify Role Element Hidden    dialog    Add a facility

    ${rules}=    Wait For Role Element    region    Rules    exact=${True}
    Click Role Element    button    Change how often ISRA repeats    within=${rules}
    ${often}=    Wait For Role Element    dialog    How often: ISRA
    Click Role Element    checkbox    ISRA repeats    within=${often}
    Fill Role Element    textbox    /^Every/    1095    within=${often}
    Node Should Be Shown    [data-slot="rule-preview"]    ${often}
    Click Role Element    button    Save rule    within=${often}
    ${rules}=    Wait For Role Element    region    Rules    exact=${True}
    Click Role Element    button    When each ship last did ISRA    within=${rules}
    ${last}=    Wait For Role Element    dialog    Last done: ISRA
    ${grid}=    Node Element    [data-slot="last-done-grid"]    ${last}
    ${first}=    Wait For Role Element    textbox    within=${grid}
    Type Date    ${first}    1 Mar 2025
    Node Should Contain    [data-slot="rule-preview"]    ISRA last done:    within=${last}
    Audit    [role="dialog"]
    Click Role Element    button    Save rule    within=${last}
    Verify Role Element Hidden    dialog    Last done: ISRA

Check Keep In Planned Order
    Open The What-If Model Tab
    ${settings}=    Wait For Role Element    region    Model settings    exact=${True}
    Node Should Contain    [data-slot="keep-order"]    each ship’s own work in its planned order    within=${settings}
    Click Role Element    button    Keep in planned order…    within=${settings}
    ${d}=    Wait For Role Element    dialog    Keep in planned order
    Click Role Element    checkbox    /each ship’s own work/    within=${d}
    Node Should Contain    [data-slot="rule-preview"]    on → off    within=${d}
    Audit    [role="dialog"]
    Click Role Element    button    Save rule    within=${d}
    Node Should Contain    [data-slot="keep-order"]    A fix may change the order of any work

Check Deployments And Ships Grids
    Open The What-If Model Tab
    ${model}=    Wait For Role Element    region    Change this what-if
    Click Role Element    radio    /Deployments and maintenance/    within=${model}
    Click Role Element    button    All deployments in a grid    within=${model}
    ${grid}=    Wait For Role Element    dialog    All upcoming ARG deployments
    Fill Role Element    textbox    ARG 1 days deployed    200    within=${grid}
    Fill Role Element    textbox    ARG 2 days before deploying    45    within=${grid}
    Node Should Contain    [data-slot="rule-preview"]    2 changes:    within=${grid}
    Audit    [role="dialog"]
    Click Role Element    button    Cancel    exact=${True}    within=${grid}
    Click Role Element    radio    /Ships/    within=${model}
    Click Role Element    button    All service dates in a grid    within=${model}
    ${roster}=    Wait For Role Element    dialog    All ships: service dates
    ${until}=    Wait For Role Element    textbox    /leaves service/    within=${roster}
    Type Date    ${until}    1 Jan 2040
    Node Should Contain    [data-slot="rule-preview"]    1 ship changed    within=${roster}
    Audit    [role="dialog"]

# ==============================================================================
# fleet-schedule
# ==============================================================================
Check Fleet Schedule
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 640
    ${desktop}=    Evaluate    int($width) == 1440
    # The MEU/ARG home's Fleet schedule tile: ARG coverage ahead and the next gap; it opens the page.
    Open Fleet    protected/apps/meu    ${width}    ${height}    page=${False}
    Skip If Live Page Denied    MEU/ARG
    ${tile}=    Set Variable    [data-tile="fleet-schedule"]
    ${has_tile}=    Run Keyword And Return Status    Node Should Be Shown    ${tile}    timeout=30s
    Skip If    not ${is_mock} and not ${has_tile}    The live MEU/ARG home shows this account no Fleet schedule tile.
    IF    ${is_mock}
        Node Text Should Be    [data-slot="area-line"]    ARG out on 88% of days, next gap Feb 2027 (30 days)    within=${tile}
    END
    Audit
    Page Should Not Scroll Sideways
    Click Role Element    link    within=${tile}
    Wait For Loader Dismissed
    Fleet Heading Should Show
    ${attention}=    Set Variable    [data-slot="attention"]
    IF    ${is_mock}
        Node Should Contain    [data-slot="schedule-line"]    Pacific amphibious fleet (in force): 21 ships, 44 deployments
        # What needs attention: from today to the plan's end, the gaps, the dock clashes and the last fix
        Node Should Contain    [data-attention="gaps"]    in 17 gaps. The next starts 10 Feb 2027    within=${attention}
        Node Should Contain    [data-attention="docks"]    More ships need a drydock than there are docks on 346 days ahead.    within=${attention}
        Node Should Contain    [data-attention="fix"]    Fix 4 proposes 162 changes to review.    within=${attention}
    ELSE
        Node Should Be Shown    [data-slot="schedule-line"]
    END
    IF    ${phone}
        # on a phone it comes before the Fix controls: its heading is on the first screen
        ${head}=    Wait For Role Element    heading    /^What needs attention/    within=${attention}
        ${box}=    Element Box    ${head}
        Should Be True    ${box}[y] < int(${height}) - 120    What needs attention starts at ${box}[y]px, below the first screen.
    END
    Audit
    # the page opens on the planning window; the guide's step 2 reads the next 5 years
    ${periods}=    Set Variable    [data-slot="period-picker"]
    Radio Should Be On    /^Planning window \\(/    ${periods}
    Click Role Element    radio    5 years    exact=${True}    within=${periods}
    # One tab at a time: Schedule, ARGs and drydocks, Model and rules, Changes; the period is kept from tab to tab.
    ${tabs}=    Wait For Role Element    tablist    Fleet schedule    exact=${True}
    ${selected}=    Get Role Element Attribute    tab    Schedule    aria-selected    exact=${True}    within=${tabs}
    Should Be Equal    ${selected}    true
    Click Role Element    tab    ARGs and drydocks    within=${tabs}
    Location Should Match    tab\=args
    ${coverage}=    Section With Heading    ARG coverage
    IF    ${is_mock}
        Node Should Contain    [data-slot="coverage-sentence"]
        ...    From today: An ARG is deployed on 1,615 of 1,826 days (88.4%). 2 gaps; the longest is 181 days    within=${coverage}
        # The past year: its own sentence, the strip shaded up to the Today line.
        Node Should Contain    [data-slot="past-sentence"]    The past year (shaded): an ARG was deployed on 269 of 365 days    within=${coverage}
        Node Count Should Be    [data-level]    73    within=${coverage}
    END
    Node Should Be Shown    [data-slot="today-label"]    ${coverage}
    Node Should Be Shown    [data-slot="coverage-strip"] [data-slot="today-line"]    ${coverage}
    Audit
    Page Should Not Scroll Sideways
    ${docks}=    Section With Heading    Drydocks
    IF    ${is_mock}
        Node Should Contain    [data-slot="dock-summary"]    Never more ships than docks in this period.    within=${docks}
        Node Should Contain    ${docks}    LHA-6
    END

    Click Role Element    tab    Schedule    exact=${True}    within=${tabs}
    ${ships}=    Wait For Role Element    list    Ships    exact=${True}
    IF    ${is_mock}    Node Count Should Be    :scope > li    21    within=${ships}
    ${ship}=    First Listed Ship
    IF    ${phone}
        ${card}=    Node Element    [data-ship="${ship}"]    ${ships}
        IF    ${is_mock}
            Node Should Contain    ${card}    DSRA, in drydock until 6 Jan 2027
            Node Should Contain    ${card}    Basic training, 12 Jan 2028
            Node Should Match    ${ships}    Next training\\s*TRAV,${SPACE}
        END
        Click Node Text    ${card}    Show all in this period
        Verify Role Element Visible    list    ${ship} in this period    within=${card}
    ELSE
        # the key: ONR's scheduler's activities and colors
        IF    ${is_mock}
            ${legend}=    Wait For Role Element    list    Key to the schedule    exact=${True}
            Node Should Contain    ${legend}    DSRA: docking
            Node Should Contain    ${legend}    TRAV (42 days)
            Node Should Contain    ${legend}    Today (the past is shaded)
        END
        ${row}=    Wait For Role Element    button    /^${ship}/
        Click Element    ${row}
        Node Attribute Should Be    ${row}    aria-expanded    true
        ${list}=    Wait For Role Element    list    ${ship} in this period
        IF    ${is_mock}    Node Should Contain    ${list}    DSRA, in drydock: 21 Feb 2026 to 6 Jan 2027 (320 days)
    END
    Audit
    Page Should Not Scroll Sideways

    # The period: the planning window (what a fix may change), or the whole schedule from its first entry to its last.
    ${plan_radio}=    Set Variable If    ${is_mock}    /^Planning window \\(2026–20\\d\\d\\)$/    /^Planning window \\(/
    Click Role Element    radio    ${plan_radio}
    Location Should Match    period\=plan
    Click Role Element    tab    ARGs and drydocks    within=${tabs}
    IF    ${is_mock}
        Node Should Contain    [data-slot="coverage-sentence"]    17 gaps
        Node Should Contain    [data-slot="dock-summary"]    More ships need a dock than there are docks on 346 days
    END
    Audit
    Page Should Not Scroll Sideways
    Click Role Element    tab    Schedule    exact=${True}    within=${tabs}

    # Drydocks in use against the number of docks, and ARGs deployed, under the ship rows on their time axis.
    ${dock_chart}=    Node Element    [data-slot="usage-under"] [data-slot="drydock-chart"]
    IF    ${is_mock}
        Node Text Should Be    [data-slot="capacity-label"]    capacity 2    within=${dock_chart}
        Node Should Contain    [data-slot="usage-summary"]    More ships need a dock than there are docks on    within=${dock_chart}
    END
    ${slider}=    Wait For Role Element    slider    Drydocks in use    within=${dock_chart}
    Focus Element By Script    ${slider}
    Press Key Combo    Home
    Press Key Combo    ArrowRight
    Node Attribute Should Match    ${slider}    aria-valuetext    ${SPACE}in use
    Node Should Contain    [data-slot="usage-readout"]    ${SPACE}in use    within=${dock_chart}
    # As ONR's chart: zoom (a drag across it, or the buttons) and a PNG of what is shown.
    ${tools}=    Wait For Role Element    toolbar    Drydocks in use: zoom, move and save    within=${dock_chart}
    Click Role Element    button    Zoom in    exact=${True}    within=${tools}
    Node Should Contain    [data-slot="usage-zoom"]    Zoomed in:    within=${dock_chart}
    Click Role Element    button    Show the whole period    within=${tools}
    Node Count Should Be    [data-slot="usage-zoom"]    0    within=${dock_chart}
    IF    ${desktop}
        ${box}=    Element Box    ${slider}
        ${y}=    Evaluate    $box['y'] + $box['height'] / 2
        ${x1}=    Evaluate    $box['x'] + $box['width'] * 0.2
        ${x2}=    Evaluate    $box['x'] + $box['width'] * 0.5
        Mouse Move To Point    ${x1}    ${y}
        Mouse Down At Point    ${x1}    ${y}
        Mouse Move To Point    ${x2}    ${y}    steps=5    pressed=${True}
        Mouse Up At Point    ${x2}    ${y}
        Node Should Contain    [data-slot="usage-zoom"]    Zoomed in:    within=${dock_chart}
        Click Role Element    button    Show the whole period    within=${tools}
        IF    ${is_mock}
            ${png}=    Wait For Role Element    button    Download Drydocks in use as a picture (PNG)    within=${tools}
            ${got}=    Record And Download    ${png}
            Should Match Regexp    ${got}[file][name]    ^drydocks-in-use-\\d{4}-\\d{2}-\\d{2}-to-\\d{4}-\\d{2}-\\d{2}\\.png$
            Node Should Contain    [data-slot="usage-status"]    Saved drydocks-in-use-    within=${dock_chart}
        END
    END
    ${arg_chart}=    Node Element    [data-slot="usage-under"] [data-slot="args-chart"]
    IF    ${is_mock}    Node Element    [data-shade="none-deployed"]    ${arg_chart}
    Click Node Text    ${arg_chart}    /^Show the values/
    Verify Role Element Visible    columnheader    Deployed    within=${arg_chart}
    Audit
    Page Should Not Scroll Sideways
    # The whole schedule: back to its first entry (the history before the planning window).
    Click Role Element    radio    /^Whole schedule/
    Location Should Match    period\=all

    # Changes (its own tab): every change in plain words, newest first; the import is one item with what it added.
    Click Role Element    tab    Changes    exact=${True}    within=${tabs}
    ${changes}=    Wait For Role Element    region    Changes    exact=${True}
    IF    ${is_mock}
        Node Should Contain    [data-slot="history-change"]    Changed ship LHA-9    within=${changes}
        Node Should Contain    [data-slot="history-change"]    25 Oct 2026, 1102 ET (1502Z) · by Capt R. Pruitt    within=${changes}
        Node Should Contain    [data-slot="history-change"]    Reason: Delivery date from PEO Ships    within=${changes}
        Nth Node Should Contain    [data-slot="history-change"]    5    21 ships    within=${changes}
    END
    Audit
    Page Should Not Scroll Sideways
    IF    ${is_mock}
        # Older changes, a page at a time, to the oldest: every change is reachable.
        ${status}=    Wait For Role Element    status    within=${changes}
        Node Text Should Be    ${status}    The 200 newest changes, newest first.
        Click Role Element    button    Show older changes    within=${changes}
        Node Text Should Be    [data-slot="history-end"]
        ...    That's every change since 21 Oct 2026, 1400 ET (1800Z). Changes are kept for good.    within=${changes}
        Node Text Should Be    ${status}    All 550 changes, newest first.
        Audit
    END

    # A ship's "History for": the Changes tab, narrowed to that ship, kept in the address.
    Click Role Element    tab    Schedule    exact=${True}    within=${tabs}
    IF    ${phone}
        ${ships}=    Wait For Role Element    list    Ships    exact=${True}
        ${card}=    Node Element    [data-ship="${ship}"]    ${ships}
        ${shown}=    Run Keyword And Return Status    Verify Role Element Visible    link    History for ${ship}    within=${card}    timeout=2
        IF    not ${shown}    Click Node Text    ${card}    Show all in this period
        Click Role Element    link    History for ${ship}    within=${card}
    ELSE
        ${row}=    Wait For Role Element    button    /^${ship}/
        ${expanded}=    Get Element Attribute    ${row}    aria-expanded
        IF    $expanded != 'true'    Click Element    ${row}
        Click Role Element    link    History for ${ship}
    END
    Location Should Match    history\=${ship}
    ${selected}=    Get Role Element Attribute    tab    Changes    aria-selected    exact=${True}    within=${tabs}
    Should Be Equal    ${selected}    true
    ${changes}=    Wait For Role Element    region    Changes    exact=${True}
    ${pick}=    Wait For Role Element    combobox    Ship    exact=${True}    within=${changes}
    Field Value Should Be    ${pick}    ${ship}
    IF    ${is_mock}
        ${status}=    Wait For Role Element    status    within=${changes}
        Node Should Match    ${status}    changes about ${ship}, newest first\\.$
        Node Should Contain    [data-slot="history-change"]    ${ship}    within=${changes}
    END
    Audit
    Page Should Not Scroll Sideways
    Live Writes Should Not Have Been Tried

# ==============================================================================
# fleet-schedule-off
# ==============================================================================
Open Without Fleet Schedule
    [Documentation]    Mock: a MEF G-4 on a site without the fleet schedule (gladm.mock.fleetSchedule = off). Live: runs when
    ...                the live site has it off (fleetScheduleEnabled false), with the account's own roles.
    [Arguments]    ${path}
    ${is_mock}=    Is Mock Mode
    ${off}=    Create Dictionary    gladm.mock.fleetSchedule=off
    Open Fleet    ${path}    1440    900    pin_today=${False}    seeds=${off}    gate=${False}
    IF    not ${is_mock}
        ${on}=    Live Site Link    fleetScheduleEnabled
        Skip If    $on    The live site has the fleet schedule on (fleetScheduleEnabled true).
    END

Check No Fleet Schedule In Menu Or Home
    ${is_mock}=    Is Mock Mode
    # The MEU/ARG home: ARG presence's tile, no Fleet schedule tile.
    Open Without Fleet Schedule    protected/apps/meu
    Skip If Live Page Denied    MEU/ARG
    ${presence}=    Run Keyword And Return Status    Node Should Be Shown    [data-tile="presence"]    timeout=30s
    Skip If    not ${is_mock} and not ${presence}    The live MEU/ARG home shows this account no ARG presence tile.
    Should Be True    ${presence}    No ARG presence tile.
    Node Count Should Be    [data-tile="fleet-schedule"]    0
    # The menu's Amphibious section: ARG presence, no Fleet schedule.
    Open Amphibious Flyout
    Verify Role Element Visible    link    ARG presence    exact=${True}    within=[data-slot="nav-flyout"]
    ${n}=    Count Role Elements    link    Fleet schedule    exact=${True}    within=[data-slot="nav-flyout"]
    Should Be Equal As Integers    ${n}    0
    Live Writes Should Not Have Been Tried

Check Fleet Address Opens MEU/ARG Home
    [Arguments]    ${path}
    ${is_mock}=    Is Mock Mode
    Open Without Fleet Schedule    ${path}
    Location Should Match    /protected/today
    ${home}=    Run Keyword And Return Status    Verify Role Element Visible    heading    MEU/ARG    level=1    timeout=30
    Skip If    not ${is_mock} and not ${home}    The live account's home is not MEU/ARG (no MEU/ARG for this account).
    Should Be True    ${home}    The MEU/ARG home did not open.
    ${n}=    Count Role Elements    heading    Fleet schedule    level=1
    Should Be Equal As Integers    ${n}    0
    Live Writes Should Not Have Been Tried

Check Presence Without Fleet Schedule
    ${is_mock}=    Is Mock Mode
    Open Without Fleet Schedule    protected/naval/presence
    Skip If Live Page Denied    ARG presence
    ${page}=    Run Keyword And Return Status    Fleet Heading Should Show    ARG presence    timeout=30
    Skip If    not ${is_mock} and not ${page}    The live account can't open ARG presence.
    Should Be True    ${page}    ARG presence did not open.
    Node Should Be Shown    [data-slot="make-plan"]
    ${n}=    Count Role Elements    combobox    Ships in a new plan
    Should Be Equal As Integers    ${n}    0
    Live Writes Should Not Have Been Tried

# ==============================================================================
# fleet-views
# ==============================================================================
Tooltip Text Should Change From
    [Arguments]    ${before}
    ${tip}=    Wait For Role Element    tooltip    timeout=2
    ${now}=    Node Text    ${tip}
    Should Not Be Equal    ${now}    ${before}

Check Fleet Schedule Views
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 640
    Open Fleet    protected/naval/fleet-schedule    ${width}    ${height}
    Fleet Heading Should Show
    ${views}=    Set Variable    [data-slot="schedule-views"]
    ${current}=    Wait For Role Element    radio    Current plan    exact=${True}    within=${views}
    Node Should Be Checked    ${current}
    # the newest fix has finished: Solver result and Comparison can be picked
    ${comparison}=    Wait For Role Element    radio    Comparison    exact=${True}    within=${views}
    ${can_compare}=    Run Keyword And Return Status    Node Should Be Enabled    ${comparison}    timeout=10s
    Should Be True    ${can_compare} or not ${is_mock}    Comparison can't be picked.

    # Display: big decks only, by hull number, Okabe-Ito with fill patterns, months (kept on this device)
    IF    not ${phone}
        Click Role Element    button    Display    exact=${True}    within=${views}
        Click Role Element    menuitemcheckbox    LPD    exact=${True}
        Click Role Element    menuitemcheckbox    LSD    exact=${True}
        Click Role Element    menuitemradio    Hull number
        Click Role Element    menuitemradio    Okabe-Ito (color-blind safe)
        Click Role Element    menuitemcheckbox    Fill patterns
        Click Role Element    menuitemradio    Months    exact=${True}
        Press Key Combo    Escape
        Node Attribute Should Be    ${views}    data-activity-palette    okabe
        ${list}=    Wait For Role Element    list    Ships    exact=${True}    within=${views}
        # hull number within the big decks (LHA and LHD together, as ONR groups them): LHD-2 first
        IF    ${is_mock}    Node Attribute Should Be    :scope > li    data-ship    LHD-2    within=${list}
        ${all_big}=    Execute Javascript
        ...    return [...arguments[0].querySelectorAll(':scope > li')].every((e) => /^LH[AD]-/.test(e.getAttribute('data-ship') || ''));
        ...    ARGUMENTS    ${list}
        Should Be True    ${all_big}    A ship other than a big deck is listed.
        Node Element    [data-slot="minor-tick"]    ${views}
        Audit
        Click Role Element    button    /^Display \\(/    within=${views}
        Click Role Element    menuitem    Back to the defaults
        Wait Until Keyword Succeeds    10s    250ms    Palette Should Be Default    ${views}
    END

    # By ARG, the Current plan: a lane per big deck, its LPD and flex seat rows, ship names on the deployments
    Click Role Element    radio    By ARG    exact=${True}    within=${views}
    ${chart}=    Node Element    [data-slot="schedule-chart"]    ${views}
    ${lanes}=    Wait For Role Element    list    ARGs by big deck    within=${chart}
    IF    ${is_mock}
        Node Count Should Be    li[data-lane="LHA-6"]    3    within=${lanes}
        Node Should Contain    li[data-lane="LHA-6"][data-seat="lpd"]    LPD seat    within=${lanes}
    END
    ${has_deployment}=    Run Keyword And Return Status
    ...    Node Should Be Shown    li[data-seat="lpd"] [data-activity="deployment"]    ${lanes}
    Skip If    not ${is_mock} and not ${has_deployment}    The live schedule shows no deployment in an LPD seat in this period.
    Should Be True    ${has_deployment}    No deployment in an LPD seat.
    Execute Javascript    document.querySelector('[data-slot="schedule-views"]').scrollIntoView({block: 'nearest'});
    Page Should Not Scroll Sideways

    # the tooltip, on hover (a tap on touch screens), and on keyboard focus
    ${first}=    Node Element    li[data-seat="lpd"] [data-activity="deployment"]    ${lanes}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${first}
    Mouse Over    ${first}
    ${tip}=    Wait For Role Element    tooltip
    Node Should Contain    ${tip}    · ARG${SPACE}
    Node Should Contain    ${tip}    Seat: LPD · Crew: Big deck${SPACE}
    Mouse Move To Point    0    0
    IF    not ${phone}
        Focus Element By Script    ${first}
        ${tip}=    Wait For Role Element    tooltip
        ${before}=    Node Text    ${tip}
        Press Key Combo    ArrowRight
        Wait For Role Element    tooltip
        Wait Until Keyword Succeeds    10s    250ms    Tooltip Text Should Change From    ${before}
        Press Key Combo    Escape
        Verify Role Element Hidden    tooltip
    END

    IF    not ${can_compare}
        Log    Live: the newest fix has not finished; the Comparison parts are left out.
        Live Writes Should Not Have Been Tried
        RETURN
    END
    # Comparison by ship: the Current plan lighter above the solver result, changed work outlined red
    Click Role Element    radio    By ship    exact=${True}    within=${views}
    Click Role Element    radio    Comparison    exact=${True}    within=${views}
    ${source}=    Set Variable If    ${is_mock}    Solver result: Fix 4    Solver result:
    Node Should Contain    [data-slot="result-source"]    ${source}    within=${views}
    ${ships}=    Wait For Role Element    list    Ships    exact=${True}    within=${chart}
    Node Element    [data-bar="before"]    ${ships}
    IF    ${is_mock}
        Node Should Contain    [data-slot="view-changes"]    crew swaps    within=${views}
        Node Should Contain    [data-slot="view-figures"]    ARGs recomposed    within=${views}
        Node Count Should Be    li[data-ship]    21    within=${ships}
        Node Element    li[data-ship][data-changed] [data-bar="after"][data-changed]    ${ships}

        # Comparison by ARG: a seat another ship fills, named in red on both rows, and its tooltip
        Click Role Element    radio    /^Planning window \\(/
        Click Role Element    radio    By ARG    exact=${True}    within=${views}
        ${lanes}=    Wait For Role Element    list    ARGs by big deck    within=${views}
        ${swapped}=    Node Element    [data-new-crew][data-bar="after"]    ${lanes}
        Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${swapped}
        Mouse Over    ${swapped}
        ${tip}=    Wait For Role Element    tooltip
        Node Should Match    ${tip}    Was [A-Z]{3}-\\d+ \\((LPD|Flex) seat, now${SPACE}
        Node Should Be Shown    [data-slot="tip-change"]    ${tip}
        Mouse Move To Point    0    0

        # the same view as a table, with what differs in words
        Click Node Text    ${views}    Show this view as a table
        ${table}=    Node Element    [data-slot="schedule-table"] table    ${views}
        Node Should Be Shown    tbody tr[data-changed]    ${table}
        Node Should Match    ${table}    Was [A-Z]{3}-\\d+ \\(
    END
    Audit
    Page Should Not Scroll Sideways

    # the fix page has the same views, Comparison first
    IF    ${is_mock}
        Goto E2E App    ${FIX_4}
    ELSE
        Goto E2E App    protected/naval/fleet-schedule
        ${see}=    Run Keyword And Return Status    Verify Role Element Visible    link    See what changed    within=[data-slot="fix-entry"]    timeout=30
        IF    not ${see}
            Live Writes Should Not Have Been Tried
            RETURN
        END
        Click Role Element    link    See what changed    within=[data-slot="fix-entry"]
    END
    ${fix_views}=    Set Variable    [data-slot="schedule-views"]
    Radio Should Be On    Comparison    ${fix_views}    timeout=60s
    IF    ${is_mock}    Node Element    [data-bar="after"][data-changed]    ${fix_views}
    Page Should Not Scroll Sideways
    Live Writes Should Not Have Been Tried

Palette Should Be Default
    [Arguments]    ${views}
    ${palette}=    Execute Javascript    const el = document.querySelector(arguments[0]); return el ? el.getAttribute('data-activity-palette') : null;
    ...    ARGUMENTS    ${views}
    Should Be True    not $palette    The palette is still ${palette}.

# ==============================================================================
# fleet-whatif
# ==============================================================================
Check What-If And Ship Repair
    [Arguments]    ${width}    ${height}
    Open Fleet    protected/naval/fleet-schedule    ${width}    ${height}
    Fleet Heading Should Show
    # the schedule in force: a repair needs a what-if
    Node Should Contain    [data-slot="repair-needs-copy"]    use Copy as a what-if first
    # on a phone, Copy as a what-if is in the Schedule menu
    IF    int(${width}) < 640
        Click Role Element    button    Schedule    exact=${True}    within=[data-slot="schedule-menu"]
        Click Role Element    menuitem    Copy as a what-if
    ELSE
        Click Role Element    button    Copy as a what-if
    END
    ${copy}=    Wait For Role Element    dialog    Copy as a what-if
    ${name}=    Wait For Role Element    textbox    /^Name/    within=${copy}
    Field Value Should Be    ${name}    What-if: Pacific amphibious fleet
    Fill Role Element    textbox    /^What you want to find out/    CASREP on LHD-4: what has to move?    within=${copy}
    Audit    [role="dialog"]
    Click Role Element    button    Make the copy    within=${copy}

    ${banner}=    Set Variable    [data-slot="what-if-banner"]
    Node Should Contain    ${banner}    What-if copy of Pacific amphibious fleet.
    ${schedule}=    Wait For Role Element    combobox    Schedule    exact=${True}
    Field Value Should Match    ${schedule}    \\d+
    Audit
    Page Should Not Scroll Sideways

    Click Role Element    button    Ship needs repair…
    ${dialog}=    Wait For Role Element    dialog    Ship needs repair
    ${ship}=    Wait For Role Element    combobox    /^Ship/    within=${dialog}
    Select From List By Label    ${ship}    LHD-4 USS Boxer
    Fill Role Element    textbox    /^Days/    90    within=${dialog}
    Fill Role Element    textbox    /^Reason/    CASREP: shaft seal    within=${dialog}
    Audit    [role="dialog"]
    Click Role Element    button    Add the repair    within=${dialog}
    ${done}=    Set Variable    [data-slot="repair-done"]
    Node Should Contain    ${done}    LHD-4 needs repair 2 Nov 2026 to 30 Jan 2027 (90 days, in a drydock): CASREP: shaft seal
    Node Should Contain    ${done}    Fix the schedule moves the rest around it
    Audit
    Page Should Not Scroll Sideways

    # Model settings: in words, changed on the what-if; on the Model and rules tab
    Click Role Element    tab    Model and rules
    ${model}=    Set Variable    [data-slot="model-settings"]
    Node Should Contain    ${model}    Gaps allowed, at a cost per day; cost per day without an ARG: 1,000 a day
    Click Role Element    button    Change settings…    within=${model}
    ${settings}=    Wait For Role Element    dialog    Change model settings
    Click Role Element    radio    /No gaps inside the plan window/    within=${settings}
    Fill Role Element    textbox    Gap day: cost, row 1    2000    exact=${True}    within=${settings}
    Click Role Element    button    Add a unit    within=${settings}
    Fill Role Element    textbox    /^Reason/    Board asks: no gaps, a third drydock    within=${settings}
    Audit    [role="dialog"]
    Click Role Element    button    Save settings    within=${settings}
    ${changed}=    Node Element    [data-slot="settings-done"]    ${model}
    Node Should Contain    ${changed}    Model settings: coverage rule: gaps allowed, at a cost per day → no gaps
    Node Should Contain    ${changed}    DD3 added (holds 1)
    Node Should Contain    ${model}    No gaps inside the plan window; cost per day without an ARG: 2,000 a day
    Audit
    Page Should Not Scroll Sideways

Check Coming Up And Suggested What-If
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Fleet    protected/naval/fleet-schedule    ${width}    ${height}
    Fleet Heading Should Show
    ${coming}=    Set Variable    [data-slot="coming-up"]
    ${summary}=    Set Variable If    ${is_mock}    Coming up, and what-ifs to try (3)    /^Coming up, and what-ifs to try/
    Click Node Text    ${coming}    ${summary}
    IF    ${is_mock}
        Node Should Contain    [data-advice="gap-next"]    The next gap: no ARG deployed 10 Feb 2027 to 11 Mar 2027 (30 days)    within=${coming}
        Node Should Contain    [data-advice="overrun"]    LHA-6’s DSRA is the next drydock work to finish, on 6 Jan 2027.    within=${coming}
        ${advice}=    Set Variable    [data-slot="coming-up"] [data-advice="overrun"]
    ELSE
        ${try}=    Run Keyword And Return Status    Verify Role Element Visible    button    Try it in a what-if    within=${coming}    timeout=10
        Skip If    not ${try}    The live schedule has nothing coming up to try in a what-if.
        ${advice}=    Set Variable    ${coming}
    END
    Audit
    Click Role Element    button    Try it in a what-if    within=${advice}
    ${dialog}=    Wait For Role Element    dialog    Copy as a what-if
    ${name}=    Wait For Role Element    textbox    /^Name/    within=${dialog}
    ${find}=    Wait For Role Element    textbox    /^What you want to find out/    within=${dialog}
    IF    ${is_mock}
        Field Value Should Be    ${name}    What-if: LHA-6 DSRA 60 days long
        Field Value Should Match    ${find}    Ship needs repair… for LHA-6, 60 days from 7 Jan 2027
    ELSE
        Field Value Should Match    ${name}    ^What-if:${SPACE}
    END
    Audit    [role="dialog"]
    IF    not ${is_mock}
        Log    Live: Copy as a what-if is cancelled (the copy is a server-side write).
        Click Role Element    button    Cancel    exact=${True}    within=${dialog}
        Verify Role Element Hidden    dialog    Copy as a what-if
        Live Writes Should Not Have Been Tried
        RETURN
    END
    Click Role Element    button    Make the copy    within=${dialog}
    Node Should Contain    [data-slot="what-if-banner"]    What-if copy of Pacific amphibious fleet.

# ==============================================================================
# war-reserve
# ==============================================================================
Wr Screen Name And Path
    [Arguments]    ${item}
    ${parts}=    Evaluate    $item.split('|', 1)
    RETURN    ${parts}

Check Every War Reserve Screen Clean
    [Documentation]    Every screen: the workspace, WCAG 2.1 A/AA (axe) on it and no console errors (the errors are read on
    ...                each screen, as each one is a fresh load).
    [Arguments]    ${theme}
    Open War Reserve    ${WR}    theme=${theme}
    FOR    ${item}    IN    @{WR_SCREENS}
        ${name}    ${path}=    Wr Screen Name And Path    ${item}
        Go War Reserve    ${path}
        Settle Animations
        Audit    ${WR_WORKSPACE}
        Wr Runtime Errors Should Be None
    END
    Live Writes Should Not Have Been Tried

Check Every War Reserve Screen Fits
    [Arguments]    ${width}    ${height}
    Open War Reserve    ${WR}    ${width}    ${height}
    FOR    ${item}    IN    @{WR_SCREENS}
        ${name}    ${path}=    Wr Screen Name And Path    ${item}
        Go War Reserve    ${path}
        Wr Screen Should Fit    ${name}
    END
    Live Writes Should Not Have Been Tried

Check Every War Reserve Screen Works
    [Arguments]    ${width}    ${height}
    ${phone}=    Evaluate    int($width) < 640
    Open War Reserve    ${WR}    ${width}    ${height}
    FOR    ${item}    IN    @{WR_SCREENS}
        ${name}    ${path}=    Wr Screen Name And Path    ${item}
        Go War Reserve    ${path}
        Settle Animations
        Wr Screen Should Fit    ${name}    ${phone}
        Audit    ${WR_WORKSPACE}
        Wr Runtime Errors Should Be None
    END
    Live Writes Should Not Have Been Tried

Check War Reserve Table Cards On A Phone
    Open War Reserve    ${WR}    390    844
    # still a table to a screen reader, its rows cards on screen
    ${table}=    Wait For Role Element    table    Assessments    exact=${True}
    ${row}=    Row With Text    ${table}    STEEL RESERVE 27 (practice)
    ${look}=    Execute Javascript
    ...    const tr = arguments[0]; const type = [...tr.querySelectorAll('td')].find((td) => td.getAttribute('data-label') === 'Type');
    ...    return {display: getComputedStyle(tr).display, label: type ? getComputedStyle(type, '::before').content : ''};
    ...    ARGUMENTS    ${row}
    Should Be Equal    ${look}[display]    grid
    Should Contain    ${look}[label]    Type
    # the open step and work area are in view in their strips
    Go War Reserve    ${WR_PRACTICE}/delivery
    ${bar}=    Wr Step Bar
    ${current}=    Node Element    [data-current]    ${bar}
    Should Be In View    ${current}    The open step
    Live Writes Should Not Have Been Tried

Approved Status Count Should Be
    [Arguments]    ${count}
    ${n}=    Execute Javascript
    ...    return [...document.querySelectorAll('[role="status"], output')].filter((el) => /^Approved by /.test((el.textContent || '').trim())).length;
    Should Be Equal As Integers    ${n}    ${count}

Check Cross MEF Move Recorded
    Open War Reserve    ${WR_PRACTICE}/delivery
    # the decision's status line, recorded with the signed-in person (the mock user), not the practice planner
    Approved Status Count Should Be    0
    Click Role Element    button    Approve    exact=${True}
    Wait Until Keyword Succeeds    15s    250ms    Approved Status Count Should Be    1
    ${decided}=    Node With Text    ${NONE}    /^Approved by /
    Node Should Match    ${decided}    \\d{6}Z [A-Z]{3} \\d{2}
    Node Should Not Contain    ${decided}    Vance

Check Class IX On Assessments And Requirements
    ${is_mock}=    Is Mock Mode
    Open War Reserve    ${WR}
    Node Text Should Be Shown    ${NONE}    Class IX parts    exact=${True}
    Node Text Should Be Shown    ${NONE}    Class IV: next release, not counted.
    Go War Reserve    ${WR_PRACTICE}/requirements
    ${classes}=    Wait For Role Element    region    /War materiel requirement, what the force holds, and the war reserve requirement/
    ${ix}=    Row With Header    ${classes}    IX consumables and batteries
    IF    ${is_mock}
        Node Should Contain    ${ix}    1,090
        Node Should Contain    ${ix}    90%: 864–1,310
    END
    ${iv}=    Row With Header    ${classes}    IV construction
    Node Should Contain    ${iv}    Next release · not counted
    ${usage}=    Wait For Role Element    region    /Class IX consumables and batteries, from usage history/
    Node Text Should Be Shown    ${usage}    Practice (invented)
    Node Should Not Contain    ${usage}    GCSS-MC history
    # the usage window is a choice in the page (the practice scenario has no saved copy on live)
    Live Practice Should Be Unsaved
    Click Role Element    radio    12 months    exact=${True}    within=${usage}
    ${status}=    Wait For Role Element    status    within=${usage}
    Node Should Contain    ${status}    Window changed from 24 months since the run
    IF    ${is_mock}    Node Should Contain    ${ix}    1,187
    Live Writes Should Not Have Been Tried

Check Class IX On Sourcing
    Open War Reserve    ${WR_PRACTICE}/sourcing
    ${summary}=    Wait For Role Element    table    War reserve classes    exact=${True}
    Verify Role Element Visible    rowheader    /^IX/    within=${summary}
    ${iv}=    Row With Text    ${summary}    /^IV/
    Node Should Contain    ${iv}    Next release · not counted
    ${stages}=    Wait For Role Element    combobox    Class shown in the stages    exact=${True}
    ${disabled}=    Execute Javascript
    ...    const o = [...arguments[0].options].find((x) => x.textContent.includes('IV · next release')); return o ? o.hasAttribute('disabled') : null;
    ...    ARGUMENTS    ${stages}
    Should Be True    ${disabled}    IV · next release can be picked.
    Select From List By Label    ${stages}    IX consumables and batteries
    Verify Role Element Visible    region    Sourcing stages · Class IX consumables and batteries
    Live Writes Should Not Have Been Tried

Check Class IX On The Support Plan
    Open War Reserve    ${WR_PRACTICE}/plan
    ${by_class}=    Wait For Role Element    region    War reserve by class    exact=${True}
    Verify Role Element Visible    rowheader    /^IX/    within=${by_class}
    Node Should Contain    ${by_class}    IV:
    Live Writes Should Not Have Been Tried

Check Delivery Strategic Lift
    ${is_mock}=    Is Mock Mode
    Open War Reserve    ${WR_PRACTICE}/delivery
    ${lift}=    Wait For Role Element    region    Strategic lift    exact=${True}
    IF    ${is_mock}
        Node Should Contain    ${lift}    392 / 2,144
        Node Should Contain    ${lift}    the heaviest is 3.3 STON (LOGCOM → APOD Andersen)
    END
    Node Should Contain    ${lift}    Practice (invented)
    Click Role Element    button    How it is worked out    within=${lift}
    ${items}=    Wait For Role Element    table    What each lift line carries    within=${lift}
    IF    ${is_mock}
        Node Text Should Be Shown    ${items}    MRE, case of 12
        Node Text Should Be Shown    ${items}    /^Class IX:/
    END
    Live Writes Should Not Have Been Tried

Check Force Excludes Pasted Types
    ${is_mock}=    Is Mock Mode
    Open War Reserve    ${WR_PRACTICE}/force
    Live Practice Should Be Unsaved
    Click Role Element    button    Exclude equipment…
    ${form}=    Wait For Role Element    region    Exclude equipment types from the requirement
    ${paste}=    Labelled Control    ${form}    Paste TAMCNs
    Fill Field    ${paste}    d9804\nD9811
    ${reason}=    Labelled Control    ${form}    Reason, recorded for all of them
    Fill Field    ${reason}    At home station for depot maintenance
    Click Role Element    button    Exclude 2 TAMCNs    within=${form}
    ${excluded}=    Wait For Role Element    region    Excluded from the requirement · 2
    IF    ${is_mock}    Node Should Contain    ${excluded}    Class II/VII: −40 end items of WRMR
    Click Role Element    button    Remove the exclusion of D9811    within=${excluded}
    Verify Role Element Visible    region    Excluded from the requirement · 1
    Live Writes Should Not Have Been Tried

Check Review And Background Run
    Open War Reserve    ${WR_PRACTICE}/guidance
    Live Practice Should Be Unsaved
    Click Role Element    link    Run plan    exact=${True}
    Location Should Match    /war-reserve/steel-reserve-27/review$
    FOR    ${name}    IN    Guidance inputs    Force inputs    Requirements inputs    Sourcing inputs
        Verify Role Element Visible    table    ${name}    exact=${True}
    END
    ${run}=    Wait For Role Element    region    Run plan    exact=${True}
    Click Role Element    button    Run plan    exact=${True}    within=${run}
    Location Should Match    /war-reserve/steel-reserve-27/run$
    # another step, opened in the app (not reloaded): the header shows the run, GLADM says when it finished
    ${bar}=    Wr Step List
    Click Role Element    link    /Guidance/    within=${bar}
    Location Should Match    /guidance
    Node Text Should Be Shown    ${NONE}    Run finished    exact=${True}    timeout=15s
    Verify Role Element Visible    link    Run finished · See results
    Click Role Element    button    See results    exact=${True}
    Location Should Match    /war-reserve/steel-reserve-27/run$
    Live Writes Should Not Have Been Tried

Check Step Error On The Ribbon
    Open War Reserve    ${WR}
    ${bar}=    Wr Step Bar
    # the practice switches are in the header's Practice menu (a switch in the page, nothing saved)
    Wr Set Practice Error    planEnd
    Node Text Should Be Shown    ${bar}    /Error · plan dates/
    Wr Set Practice Error    none
    Node Text Count Should Be    ${bar}    /Error ·/    0
    Live Writes Should Not Have Been Tried

Dla Table Name
    ${is_mock}=    Is Mock Mode
    ${name}=    Set Variable If    ${is_mock}    Annual DLA submission, FY27    /^Annual DLA submission, FY\\d+/
    RETURN    ${name}

Check DLA Submission
    ${is_mock}=    Is Mock Mode
    Open War Reserve    ${WR}
    Click Role Element    radio    Annual DLA submission
    ${name}=    Dla Table Name
    ${table}=    Wait For Role Element    table    ${name}
    IF    not ${is_mock}
        Log    Live: Download CSV is not pressed (it POSTs its audit record).
        Live Writes Should Not Have Been Tried
        RETURN
    END
    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    row    7    ${table}
    ${button}=    Wait For Role Element    button    Download CSV    exact=${True}
    ${got}=    Record And Download    ${button}
    Should Be Equal As Integers    ${got}[record][rows]    6
    Should Be Equal    ${got}[file][name]    war-reserve-dla-submission-fy27-practice.csv

Role Count Should Be
    [Arguments]    ${role}    ${count}    ${within}=${NONE}    ${name}=${NONE}
    ${n}=    Count Role Elements    ${role}    ${name}    within=${within}
    Should Be Equal As Integers    ${n}    ${count}

Check IMAT Refinements On A Phone
    ${is_mock}=    Is Mock Mode
    Open War Reserve    ${WR_PRACTICE}/requirements    390    844
    ${usage}=    Wait For Role Element    region    /Class IX consumables and batteries, from usage history/
    Node Text Should Be Shown    ${usage}    Practice (invented)
    Page Should Not Scroll Sideways

    Go War Reserve    ${WR_PRACTICE}/delivery
    ${lift}=    Wait For Role Element    region    Strategic lift    exact=${True}
    IF    ${is_mock}    Node Should Contain    ${lift}    392 / 2,144
    Page Should Not Scroll Sideways

    Go War Reserve    ${WR_PRACTICE}/force
    Click Role Element    button    Exclude equipment…
    ${form}=    Wait For Role Element    region    Exclude equipment types from the requirement
    ${paste}=    Labelled Control    ${form}    Paste TAMCNs
    Element Should Be Visible    ${paste}
    Page Should Not Scroll Sideways

    Go War Reserve    ${WR_PRACTICE}/review
    Verify Role Element Visible    table    Guidance inputs    exact=${True}
    ${run}=    Wait For Role Element    region    Run plan    exact=${True}
    Verify Role Element Visible    button    Run plan    exact=${True}    within=${run}
    Page Should Not Scroll Sideways

    Go War Reserve    ${WR}
    Wr Set Practice Error    planEnd
    # folded to "Step N of 8": the error is said on the bar itself
    ${bar}=    Wr Step Bar
    Node Text Should Be Shown    ${bar}    /Error · plan dates/
    Wr Set Practice Error    none
    Press Key Combo    Escape
    Page Should Not Scroll Sideways

    Click Role Element    radio    Annual DLA submission
    ${name}=    Dla Table Name
    Verify Role Element Visible    table    ${name}
    IF    ${is_mock}
        ${region}=    Wait For Role Element    region    Annual DLA submission, FY27    exact=${True}
        Node Should Contain    ${region}    Your saved assessments are not in it yet
    END
    Page Should Not Scroll Sideways
    Live Writes Should Not Have Been Tried

Check Guidance Editable
    ${is_mock}=    Is Mock Mode
    Open War Reserve    ${WR_PRACTICE}/guidance
    Live Practice Should Be Unsaved
    Fill Role Element    spinbutton    /Plan ends/    90
    IF    ${is_mock}    Node Text Should Be Shown    ${NONE}    POS 3 ends at D+80; the plan ends at D+90.
    ${bar}=    Wr Step Bar
    Node Text Should Be Shown    ${bar}    Out of date
    Fill Role Element    spinbutton    POS 3 ends, days from D-day    90    exact=${True}
    IF    ${is_mock}    Node Text Should Be Shown    ${NONE}    All required parameters are set.
    Click Role Element    button    Undo my changes
    Node Text Count Should Be    ${bar}    Out of date    0
    Live Writes Should Not Have Been Tried

Check Save To The Server
    Open War Reserve    ${WR_PRACTICE}/guidance
    ${saved}=    Set Variable    [data-slot="wr-saved"]
    Node Text Should Be Shown    ${saved}    Not saved    exact=${True}
    Click Role Element    button    Save a copy    within=${saved}
    Node Text Should Be Shown    ${saved}    Saved    exact=${True}
    Node Text Should Be Shown    ${saved}    Version 1    exact=${True}
    Fill Role Element    spinbutton    /Fuel on hand at arrival/    4
    Click Role Element    button    Save Guidance
    Node Text Should Be Shown    ${saved}    Version 2    exact=${True}
    # who saved it and when, and History, are in the header's "⋯" menu
    ${more}=    Wr More Menu
    Node Text Should Be Shown    ${more}    /Saved: version 2 · /
    Click Role Element    button    History    exact=${True}    within=${more}
    ${history}=    Wait For Role Element    dialog    History    exact=${True}
    Node Text Should Be Shown    ${history}    First save
    Verify Role Element Visible    button    Bring back    within=${history}

Open Saved Practice Assessment
    [Arguments]    ${path}    ${width}    ${height}
    ${saved}=    Create Dictionary    gladm.mock.warReserve=saved
    Open War Reserve    ${path}    ${width}    ${height}    seeds=${saved}

Page Wider Than Window Should Be At Most One
    ${wide}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${wide} <= 1    The page is ${wide}px wider than the window.

Check Class I From Units
    [Arguments]    ${width}    ${height}
    Open Saved Practice Assessment    ${WR_PRACTICE}/requirements    ${width}    ${height}
    ${section}=    Node Element    [id="rations"]
    Node Text Should Be Shown    ${section}    Not calculated yet.
    Click Role Element    button    Calculate Class I    within=${section}
    # the mock command's units with their arrival days, and a unit with nobody on record
    Node Text Should Be Shown    ${section}    /Incomplete: some units have no people/
    ${steps}=    Wait For Role Element    list    How Class I was worked out    within=${section}
    Node Text Should Be Shown    ${steps}    WMR: 257,860 person-days × 3 meals = 773,580 meals.    exact=${True}
    Node Text Should Be Shown    ${steps}    /WRMR: 773,580 − 26,820 = 746,760 meals/
    Node Text Should Be Shown    ${section}    Not enough data
    Node Text Should Be Shown    [id="classes"]    /Calculated from your units \\(result 1\\)\\. Calculated with ONR's Class I calculator/
    Node Text Should Be Shown    ${NONE}    Class I is calculated; other values are practice (invented)
    Verify Role Element Visible    button    Calculate again    within=${section}
    Page Wider Than Window Should Be At Most One

Check Class II VII By CARF
    [Arguments]    ${width}    ${height}
    Open Saved Practice Assessment    ${WR_PRACTICE}/requirements    ${width}    ${height}
    ${section}=    Node Element    [id="class27"]
    Node Text Should Be Shown    ${section}    Not calculated yet.
    Click Role Element    button    Calculate Class II/VII    within=${section}
    # the mock's one practice CARF row (D1158); every other TAMCN needs data, never 0
    Node Text Should Be Shown    ${section}    /Incomplete: some TAMCNs have no CARF/
    ${steps}=    Wait For Role Element    list    How Class II/VII was worked out    within=${section}
    Node Text Should Be Shown    ${steps}    WRMR (combat replacement): 3 end items. WMR \= 20 + 3 \= 23.    exact=${True}
    Node Text Should Be Shown    ${section}    Needs data
    ${row}=    Row With Text    [id="classes"]    /^II\\/VII/
    Node Text Should Be Shown    ${row}    /Calculated from your units \\(result 1; 3 TAMCNs need data, not counted\\)/
    Click Role Element    link    How?    exact=${True}    within=${row}
    ${table}=    Wait For Role Element    table    Class II/VII by TAMCN    within=${section}
    Should Be In View    ${table}    Class II/VII by TAMCN
    Node Text Should Be Shown    ${NONE}    /II\\/VII are calculated; other values are practice \\(invented\\)|II\\/VII is calculated/
    Page Wider Than Window Should Be At Most One

Check Factors And Router Legs
    ${is_mock}=    Is Mock Mode
    Open War Reserve    ${WR}/factors
    Node Text Should Be Shown    ${NONE}    /Read live from GLADM's site factors/
    Verify Role Element Visible    table    /Fuel burn by equipment/
    Go War Reserve    ${WR_PRACTICE}/delivery
    # POST /routing/distance: a calculation, let run on live (nothing is kept but the router's leg cache)
    Click Role Element    button    Ask GLADM's router
    ${legs}=    Wait For Role Element    table    Delivery legs from GLADM's router
    IF    ${is_mock}    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    row    8    ${legs}
    Node Text Count Should Be    ${legs}    Asking…    0    timeout=20s
    Live Writes Should Not Have Been Tried

Check Step Meaning Jump On A Phone
    Open War Reserve    ${WR_PRACTICE}/sourcing    390    844
    ${jump}=    Wait For Role Element    link    What this step means and what to do    exact=${True}
    Should Be In View    ${jump}    The jump to What this step means
    Click Element    ${jump}
    ${panel}=    Wait For Role Element    complementary    What this step means and what to do    exact=${True}
    Should Be In View    ${panel}    What this step means
    # laptops show the panel beside the content: no jump there
    Set Viewport Size    1440    900
    Verify Role Element Hidden    link    What this step means and what to do    exact=${True}
    Live Writes Should Not Have Been Tried

Check One GLADM Page
    [Arguments]    ${width}    ${height}
    Open War Reserve    ${WR_PRACTICE}/requirements    ${width}    ${height}
    ${crumb}=    Wait For Role Element    navigation    Breadcrumb    exact=${True}
    Node Should Contain    ${crumb}    War Reserve
    # nothing in the workspace scrolls up and down on its own: the page scrolls with GLADM's (map layer lists aside)
    ${inner}=    Execute Javascript
    ...    const root = document.querySelector('${WR_WORKSPACE}');
    ...    return [root, ...root.querySelectorAll('*')].filter((el) => !el.closest('[data-slot="wr-map"], .maplibregl-map, fieldset'))
    ...    .filter((el) => { const y = getComputedStyle(el).overflowY; return (y === 'auto' || y === 'scroll') && el.scrollHeight > el.clientHeight + 1; })
    ...    .map((el) => el.tagName.toLowerCase() + '.' + (el.getAttribute('aria-label') || String(el.className).slice(0, 60)));
    Should Be Empty    ${inner}    Inner scrolling areas: ${inner}
    # the step's content runs longer than the screen, so it is the page that scrolls
    ${box}=    Element Box    ${WR_WORKSPACE}
    Should Be True    ${box}[height] > int(${height})    The workspace (${box}[height]px) is no taller than the screen.
    Live Writes Should Not Have Been Tried

Check Force From Units
    [Arguments]    ${width}    ${height}
    Open Saved Practice Assessment    ${WR_PRACTICE}/force    ${width}    ${height}
    Node Text Should Be Shown    [data-slot="wr-saved"]    Saved    exact=${True}
    ${practice}=    Wait For Role Element    radio    Practice force (STEEL RESERVE 27)
    Node Should Be Checked    ${practice}
    Click Role Element    radio    GLADM's units
    Click Role Element    button    Build from GLADM's records
    ${units}=    Wait For Role Element    table    Units from GLADM
    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    row    5    ${units}
    ${det}=    Row With Text    ${units}    3d Med Bn Det
    Node Text Count Should Be    ${det}    No data    2
    Node Text Should Be Shown    ${NONE}    /3d Med Bn Det: no people, no equipment on record: not counted as 0/
    ${equipment}=    Wait For Role Element    table    Equipment of MARFORPAC
    Node Text Should Be Shown    ${equipment}    T/E · as of 01 OCT 26

    Click Role Element    button    Change 3d Med Bn Det's Marines    within=${det}
    ${dialog}=    Wait For Role Element    dialog
    ${marines}=    Labelled Control    ${dialog}    Marines the plan uses
    Fill Field    ${marines}    120
    ${why}=    Labelled Control    ${dialog}    Why it differs from GLADM's records
    Fill Field    ${why}    S-1's manning roster, 20 Nov
    Click Role Element    button    Keep the change    within=${dialog}
    Verify Role Element Hidden    dialog
    ${changes}=    Wait For Role Element    region    Changes to the force list
    Node Text Should Be Shown    ${changes}    /no data → 120/
    Node Text Should Be Shown    ${changes}    /S-1's manning roster, 20 Nov/

    Audit    ${WR_WORKSPACE}
    Page Should Not Scroll Sideways
    Click Element    ${practice}
    Node Text Should Be Shown    ${NONE}    /4 units, 31 companies/

Check Fuel And Ammo From Force List
    [Arguments]    ${width}    ${height}
    Open Saved Practice Assessment    ${WR_PRACTICE}/force    ${width}    ${height}
    Click Role Element    radio    GLADM's units
    Click Role Element    button    Build from GLADM's records
    ${units}=    Wait For Role Element    table    Units from GLADM
    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    row    5    ${units}
    # in-app, so the mock server keeps the force list just built
    ${n}=    Count Role Elements    link    Next: Requirements
    ${last}=    Evaluate    int($n) - 1
    Click Role Element    link    Next: Requirements    index=${last}

    ${fuel}=    Node Element    [id="fuel"]
    Click Role Element    button    Calculate Class III(B)    within=${fuel}
    ${fuel_steps}=    Wait For Role Element    list    How Class III(B) was worked out    within=${fuel}
    Node Text Should Be Shown    ${fuel_steps}    /^Calculated with ONR's Class III calculator/
    Node Text Should Be Shown    ${fuel_steps}    To source: 119,700 − 3,420 \= 116,280 gal, referred to DLA Energy.    exact=${True}
    Node Text Should Be Shown    ${fuel}    /Incomplete: some units have no equipment data/
    Node Text Should Be Shown    ${fuel}    Not enough data: no equipment data

    ${ammo}=    Node Element    [id="ammo"]
    Click Role Element    button    Calculate Class V(W)    within=${ammo}
    ${ammo_steps}=    Wait For Role Element    list    How Class V(W) was worked out    within=${ammo}
    Node Text Should Be Shown    ${ammo_steps}    /^Calculated with ONR's Class V\\(W\\) calculator/
    ${dodic}=    Wait For Role Element    table    Class V(W) by DODIC    within=${ammo}
    Node Text Should Be Shown    ${dodic}    2,713,200

    Node Text Should Be Shown    ${NONE}    /Calculated from your units \\(result 1\\)\\. Calculated with ONR's Class III calculator \\(COS/
    Node Text Should Be Shown    ${NONE}    /Calculated from your units \\(result 1\\)\\. Calculated with ONR's Class V calculator \\(COS/
    Verify Role Element Visible    table    /Other programs/
    Node Text Should Be Shown    ${NONE}    III(B), V(W) are calculated; other values are practice (invented)
    Audit    ${WR_WORKSPACE}
    Page Should Not Scroll Sideways

# ==============================================================================
# war-reserve-briefs
# ==============================================================================
Open Commander's Summary
    [Documentation]    The practice scenario's commander's summary, with the browser's print stubbed (it counts the preview
    ...                frame's print) and no save-file picker (Save as… downloads instead).
    ${init}=    Catenate    ${PRINT_STUB_JS}    ${NO_SAVE_PICKER_JS}
    Open War Reserve    ${WR_PRACTICE}/summary    init_js=${init}

Save As Recorded
    [Documentation]    Save as… in ${dialog} (mock only): the audit record goes first, then the file; only a description
    ...                of the file goes to the server. Returns {record, file}.
    [Arguments]    ${dialog}
    ${button}=    Wait For Role Element    button    Save as…    within=${dialog}
    ${got}=    Record And Download    ${button}
    Should Be Equal    ${got}[record][fileName]    ${got}[file][name]
    Should Contain    ${got}[record][page]    /war-reserve/steel-reserve-27/summary
    ${extra}=    Evaluate    [k for k in $got['record'] if k not in ('what', 'fileName', 'format', 'rows', 'page', 'filters')]
    Should Be Empty    ${extra}    The audit record carries more than a description of the file: ${extra}
    RETURN    ${got}

Prints Should Be
    [Arguments]    ${count}
    ${n}=    Execute Javascript    return window.__e2ePrints || 0;
    Should Be Equal As Integers    ${n}    ${count}

Slides Should Be Marked Top And Bottom
    [Arguments]    ${dialog}
    ${counts}=    Execute Javascript
    ...    const slides = [...arguments[0].querySelectorAll('[role="region"], section')].filter((s) => /^Slide \\d+ of 13: /.test(s.getAttribute('aria-label') || ''));
    ...    return slides.map((s) => ${TEXT_NODES_JS}(s, arguments[1], true).length);
    ...    ARGUMENTS    ${dialog}    ${MARKING}
    ${n}=    Get Length    ${counts}
    Should Be Equal As Integers    ${n}    13    ${n} slides, not 13.
    FOR    ${c}    IN    @{counts}
        Should Be Equal As Integers    ${c}    2    A slide is not marked top and bottom (${c} markings).
    END

Check CG Brief Preview
    ${is_mock}=    Is Mock Mode
    Open Commander's Summary
    ${opener}=    Wait For Role Element    button    CG brief (PowerPoint)    exact=${True}
    Click Element    ${opener}
    ${dialog}=    Wait For Role Element    dialog    Preview: CG brief (PowerPoint)    exact=${True}
    ${intro}=    Node With Text    ${dialog}    /^13 slides for the Commanding General/
    Node Should Contain    ${intro}    ${MARKING}
    IF    ${is_mock}    Node Text Should Be Shown    ${dialog}    /Marked DRAFT: the plan is not yet sent for review\\./
    Wait Until Keyword Succeeds    15s    250ms    Slides Should Be Marked Top And Bottom    ${dialog}
    Verify Role Element Visible    heading    /^BLUF: /    within=${dialog}
    Wait For Role Element    table    Shortfalls with recommended actions    within=${dialog}    include_hidden=${True}

    # Print: the browser's print is stubbed, so nothing leaves the page
    Click Role Element    button    Print    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    15s    250ms    Prints Should Be    1
    Element Should Be Visible    ${dialog}

    IF    ${is_mock}
        ${got}=    Save As Recorded    ${dialog}
        Should Match Regexp    ${got}[file][name]    ^STEEL-RESERVE-27.*CG-brief.*\\.pptx$
        Should Be Equal    ${got}[record][what]    CG decision brief: STEEL RESERVE 27 (practice)
        Should Be Equal As Integers    ${got}[record][rows]    13
        Node Text Should Be Shown    ${NONE}    CG brief saved
    ELSE
        Log    Live: Save as… is not pressed (it POSTs its audit record).
    END

    Click Role Element    button    Close    exact=${True}    within=${dialog}
    Verify Role Element Hidden    dialog    Preview: CG brief (PowerPoint)    exact=${True}
    ${focused}=    Execute Javascript    return document.activeElement === arguments[0];    ARGUMENTS    ${opener}
    Should Be True    ${focused}    Focus did not go back to the CG brief button.
    Live Writes Should Not Have Been Tried

Check Executive Summary Preview
    ${is_mock}=    Is Mock Mode
    Open Commander's Summary
    Click Role Element    button    Executive summary (Word)    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Preview: Executive summary (Word)    exact=${True}
    Verify Role Element Visible    heading    EXECUTIVE SUMMARY    exact=${True}    within=${dialog}
    Wait For Role Element    heading    7. DECISION REQUESTED    exact=${True}    within=${dialog}    include_hidden=${True}
    Node With Text    ${dialog}    Page 1 of 1
    # marked top (with DRAFT until the plan is sent for review) and bottom
    IF    ${is_mock}
        Node Text Count Should Be    ${dialog}    ${MARKING}    3
    ELSE
        ${n}=    Execute Javascript    return ${TEXT_NODES_JS}(arguments[0], arguments[1], false).length;    ARGUMENTS    ${dialog}    ${MARKING}
        Should Be True    ${n} >= 2    The executive summary is not marked top and bottom (${n}).
    END
    Verify Role Element Visible    button    Print    exact=${True}    within=${dialog}
    IF    ${is_mock}
        ${got}=    Save As Recorded    ${dialog}
        Should Match Regexp    ${got}[file][name]    ^STEEL-RESERVE-27.*exec-summary.*\\.docx$
        Should Be Equal    ${got}[record][what]    Executive summary: STEEL RESERVE 27 (practice)
        Should Be Equal As Integers    ${got}[record][rows]    1
        Node Text Should Be Shown    ${NONE}    Executive summary saved
    ELSE
        Log    Live: Save as… is not pressed (it POSTs its audit record).
    END
    Press Key Combo    Escape
    Verify Role Element Hidden    dialog    Preview: Executive summary (Word)    exact=${True}
    Live Writes Should Not Have Been Tried

# ==============================================================================
# war-reserve-declutter
# ==============================================================================
Coming Step Should Say
    [Arguments]    ${steps}    ${n}    ${label}    ${does}    ${folded}
    ${index}=    Evaluate    int($n) - 1
    ${item}=    Wait For Role Element    listitem    index=${index}    within=${steps}
    Node Should Contain    ${item}    ${label}
    Node Should Contain    ${item}    Coming next
    # said in words, not greyed out
    Node Count Should Be    [aria-disabled="true"]    0    within=${item}
    ${look}=    Execute Javascript
    ...    const el = arguments[0].querySelector('[data-slot="wr-step-coming"]'); const s = getComputedStyle(el);
    ...    return {opacity: Number(s.opacity), filter: s.filter, title: el.getAttribute('title')};
    ...    ARGUMENTS    ${item}
    Should Be Equal As Numbers    ${look}[opacity]    1
    Should Be Equal    ${look}[filter]    none
    Should Be Equal    ${look}[title]    ${does}
    IF    ${folded}    Node Should Contain    ${item}    ${does}

Primaries In Bar Should Be One
    [Arguments]    ${where}
    ${n}=    Wr Primaries In Bar
    Should Be Equal As Integers    ${n}    1    ${n} primary buttons in the step bar (${where}).

Check War Reserve Declutter
    [Arguments]    ${width}    ${height}    ${content_at}    ${folded}
    ${is_mock}=    Is Mock Mode
    # ---- the header line ----
    Open War Reserve    ${WR_PRACTICE}/requirements    ${width}    ${height}
    ${top}=    Set Variable    [data-slot="wr-topbar"]
    ${crumb}=    Wait For Role Element    navigation    Breadcrumb    exact=${True}    within=${top}
    Node Should Contain    ${crumb}    War Reserve
    ${assessment}=    Wait For Role Element    combobox    Assessment    exact=${True}    within=${top}
    Field Value Should Be    ${assessment}    steel-reserve-27
    Node Should Match    [data-slot="wr-practice-chip"]    (?i)^Practice$    within=${top}
    IF    ${is_mock}
        Node Should Contain    [data-slot="wr-saved"]    Not saved    within=${top}
        Verify Role Element Visible    button    Save a copy    within=${top}
    ELSE
        Node Should Be Shown    [data-slot="wr-saved"]    ${top}
    END
    Verify Role Element Visible    link    Run plan    exact=${True}    within=${top}
    Verify Role Element Visible    button    Gunny    within=${top}
    Verify Role Element Visible    button    More    within=${top}
    # the banner, the status line and the Next row are gone: their words are in the menus
    Node Text Count Should Be    ${WR_WORKSPACE}    /no live systems connected/i    0
    Node Text Count Should Be    ${WR_WORKSPACE}    /^D-DAY /    0
    ${box}=    Element Box    ${top}
    ${most}=    Set Variable If    ${folded}    96    48
    Should Be True    ${box}[height] <= ${most}    The header is ${box}[height]px tall (at most ${most}).
    ${content}=    Wr Content Top
    Should Be True    ${content} <= int(${content_at})    The step starts at ${content}px (at most ${content_at}).
    Page Should Not Scroll Sideways

    # ---- the step bar: 8 steps, 6 and 8 coming next, Next its only primary ----
    ${steps}=    Wr Step Bar
    Primaries In Bar Should Be One    folded or not
    Node Should Match    [data-slot="wr-next-top"]    ^Next:${SPACE}    within=${steps}
    IF    ${folded}
        ${toggle}=    Node Element    [data-slot="wr-steps"]    ${steps}
        Node Should Contain    ${toggle}    Step 3 of 8: Requirements
        Node Attribute Should Be    ${toggle}    aria-expanded    false
        Click Element    ${toggle}
    END
    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    listitem    8    ${steps}
    Coming Step Should Say    ${steps}    6    Risk & mitigation    Coming next: score the shortfalls and choose mitigations.    ${folded}
    Coming Step Should Say    ${steps}    8    Execution    Coming next: request, release and distribute war reserve materiel.    ${folded}
    Primaries In Bar Should Be One    unfolded
    Page Should Not Scroll Sideways
    # a step from the list opens it (and a folded list closes again)
    Click Role Element    link    /^Sourcing/    within=${steps}
    Location Should Match    /sourcing$
    # The step bar is drawn again for the new step: found again.
    ${steps}=    Wr Step Bar
    IF    ${folded}
        Node Should Contain    [data-slot="wr-steps"]    Step 4 of 8: Sourcing    within=${steps}
        Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    listitem    0    ${steps}
    ELSE
        Node Should Contain    [data-current]    Sourcing    within=${steps}
    END

    # ---- "⋯": the last run, History's place, the app's own pages and Z / Local ----
    ${more}=    Wr More Menu
    Node Should Match    ${more}    Exercise · Last run \\d{6}Z
    IF    ${is_mock}    Node Should Contain    ${more}    D-DAY 01 MAR 27
    Verify Role Element Visible    link    /items need you$/    within=${more}
    FOR    ${name}    IN    Assessments    All data    Inventory    Factors    Compare    Help
        Verify Role Element Visible    link    ${name}    exact=${True}    within=${more}
    END
    # History needs a saved copy: the practice scenario is not saved yet
    IF    ${is_mock}
        ${n}=    Count Role Elements    button    History    exact=${True}    within=${more}
        Should Be Equal As Integers    ${n}    0
    END
    # Z / Local is kept on this device (not on the server)
    ${times}=    Wait For Role Element    group    Times shown in    exact=${True}    within=${more}
    Click Role Element    button    Local    exact=${True}    within=${times}
    ${pressed}=    Get Role Element Attribute    button    Local    aria-pressed    exact=${True}    within=${times}
    Should Be Equal    ${pressed}    true
    Click Role Element    button    Z    exact=${True}    within=${times}
    Page Should Not Scroll Sideways
    Click Role Element    link    Factors    exact=${True}    within=${more}
    Location Should Match    /war-reserve/factors$
    Node Count Should Be    [data-slot="wr-more"]    0

    # ---- the Practice menu: the testers' switches (in the page), off the planner's screens ----
    Go War Reserve    ${WR}
    ${n}=    Count Role Elements    combobox    Practice error    exact=${True}    within=${WR_WORKSPACE}
    Should Be Equal As Integers    ${n}    0
    Node Text Count Should Be    ${WR_WORKSPACE}    Practice state    0
    ${practice}=    Wr Practice Menu
    Node Should Contain    ${practice}    invented practice data
    Wr Set Practice Error    planEnd
    ${steps}=    Wr Step Bar
    Node Text Should Be Shown    ${steps}    /Error · plan dates/
    Wr Set Practice Error    none
    Node Text Count Should Be    ${steps}    /Error ·/    0
    Press Key Combo    Escape

    # the Support plan: no Proven best / Time limit among its controls; the menu still sets them
    Go War Reserve    ${WR_PRACTICE}/plan
    ${n}=    Count Role Elements    radio    Time limit    exact=${True}    within=${WR_WORKSPACE}
    Should Be Equal As Integers    ${n}    0
    Node Text Count Should Be    ${WR_WORKSPACE}    /^Practice state$/    0
    ${menu}=    Wr Practice Menu
    Click Role Element    radio    Time limit    exact=${True}    within=${menu}
    Verify Role Element Visible    radio    Time limit    exact=${True}    within=${menu}    checked=${True}
    Click Role Element    radio    Inputs changed    exact=${True}    within=${menu}
    Verify Role Element Visible    radio    Inputs changed    exact=${True}    within=${menu}    checked=${True}
    Press Key Combo    Escape
    Node Count Should Be    [data-slot="wr-practice-pop"]    0
    Page Should Not Scroll Sideways
    Live Writes Should Not Have Been Tried

# ==============================================================================
# war-reserve-guide (J73: the checks of the walk, without its pictures)
# ==============================================================================
Status Starting With Should Show
    [Arguments]    ${start}
    ${shown}=    Execute Javascript
    ...    return [...document.querySelectorAll('[role="status"], output')].some((el) => (el.textContent || '').trim().startsWith(arguments[0]) && el.getClientRects().length > 0);
    ...    ARGUMENTS    ${start}
    Should Be True    ${shown}    No status line starts with "${start}".

Classes Row
    [Documentation]    The row of the classes table whose text starts as ${pattern} (a /regex/).
    [Arguments]    ${pattern}
    ${row}=    Row With Text    [id="classes"]    ${pattern}
    RETURN    ${row}

Step Item With Text
    [Arguments]    ${text}
    ${bar}=    Wr Step Bar
    ${li}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('li')].find((li) => (li.textContent || '').includes(arguments[1])) || null;
    ...    ARGUMENTS    ${bar}    ${text}
    Should Not Be Equal    ${li}    ${None}    No step mentions ${text}.
    RETURN    ${li}

Fold Step List
    ${bar}=    Wr Step Bar
    ${toggle}=    Node    [data-slot="wr-steps"]    ${bar}
    IF    $toggle is None    RETURN
    ${expanded}=    Get Element Attribute    ${toggle}    aria-expanded
    IF    $expanded == 'true'    Click Element    ${toggle}

Create Named Assessment
    [Documentation]    Mock only (a created record): New assessment with a name, and Create assessment.
    [Arguments]    ${name}
    Fill Role Element    textbox    Name    ${name}    exact=${True}
    Click Role Element    button    Create assessment
    Location Should Match    /war-reserve/wr-\\d+/guidance

Check J73 Planner Walks Eight Steps
    [Arguments]    ${width}    ${height}
    ${name}=    Set Variable    FIRST WR PLAN 28 Nov
    # Part 1: start
    Open War Reserve    ${WR}    ${width}    ${height}    theme=light    init_js=${PRINT_STUB_JS}
    Click Role Element    link    New assessment    exact=${True}
    ${command}=    Wait For Role Element    combobox    Owning command
    Wait Until Keyword Succeeds    15s    250ms    Field Value Should Not Be Empty    ${command}
    Fill Role Element    textbox    Name    ${name}    exact=${True}
    ${marfor}=    Labelled Control    ${WR_WORKSPACE}    Supported MARFOR
    Select From List By Label    ${marfor}    MARFORPAC
    ${ccmd}=    Labelled Control    ${WR_WORKSPACE}    Supported CCMD
    Select From List By Label    ${ccmd}    INDOPACOM
    ${oplan}=    Labelled Control    ${WR_WORKSPACE}    OPLAN, CONPLAN or exercise
    Fill Field    ${oplan}    STEEL KNIGHT 27
    Click Role Element    button    Create assessment
    Location Should Match    /war-reserve/wr-\\d+/guidance
    ${saved}=    Set Variable    [data-slot="wr-saved"]
    Node Text Should Be Shown    ${saved}    Version 1    exact=${True}
    ${bar}=    Wr Step List
    Node Text Should Be Shown    ${bar}    1 class worked out

    # Part 2: step 1 Guidance
    Fill Role Element    spinbutton    /Fuel on hand at arrival/    4
    Click Role Element    button    Save Guidance
    Node Text Should Be Shown    ${saved}    /Guidance saved \\(version 2\\)/

    # step 2 Force
    Click Node    [data-slot="wr-next"]
    Location Should Match    /force$
    ${units}=    Wait For Role Element    table    Units from GLADM
    ${no_data}=    Run Keyword And Return Status    Row With Text Now    ${units}    No data
    IF    ${no_data}
        ${row}=    Row With Text    ${units}    No data
        Click Role Element    button    /Marines$/    within=${row}
        ${dialog}=    Wait For Role Element    dialog
        ${marines}=    Labelled Control    ${dialog}    Marines the plan uses
        Fill Field    ${marines}    120
        ${why}=    Labelled Control    ${dialog}    Why it differs from GLADM's records
        Fill Field    ${why}    S-1's manning roster, 28 Nov
        Click Role Element    button    Keep the change    within=${dialog}
        Verify Role Element Hidden    dialog
        ${changes}=    Wait For Role Element    region    Changes to the force list
        Node Text Should Be Shown    ${changes}    /no data → 120/
    END

    # step 3 Requirements: the force and Guidance changed since Class I was worked out at Create
    Click Node    [data-slot="wr-next"]
    Location Should Match    /requirements$
    Click Role Element    button    /^Calculate (again|Class I)$/    within=[id="rations"]
    ${class1}=    Classes Row    /^I rations/
    Node Should Contain    ${class1}    result 2
    Click Role Element    button    Calculate Class III(B)    within=[id="fuel"]
    Verify Role Element Visible    list    How Class III(B) was worked out    within=[id="fuel"]
    Click Role Element    button    Calculate Class V(W)    within=[id="ammo"]
    Verify Role Element Visible    list    How Class V(W) was worked out    within=[id="ammo"]
    # Class II/VII by CARF: Calculate, then the row with How?, then the working
    Click Role Element    button    Calculate Class II/VII    within=[id="class27"]
    Verify Role Element Visible    list    How Class II/VII was worked out    within=[id="class27"]
    ${ii}=    Classes Row    /^II\\/VII/
    # one How? on the row: it opens the working; Gunny is offered inside the working
    Node Text Count Should Be    ${ii}    How?    1    exact=${True}
    Click Role Element    link    How?    exact=${True}    within=${ii}
    Node Attribute Should Be    [id="class27-working"]    open    ${EMPTY}
    Verify Role Element Visible    button    /^Ask Gunny to explain: /    within=[id="class27"]
    # the step bar counts the classes worked out, II/VII included: no fixed "of 3"
    Wr Step List
    ${req}=    Step Item With Text    Requirements
    Node Should Contain    ${req}    4 classes worked out
    Fold Step List

    # step 4 Sourcing
    Click Node    [data-slot="wr-next"]
    Location Should Match    /sourcing$

    # step 5 Delivery: the server decides who approves
    Click Node    [data-slot="wr-next"]
    Location Should Match    /delivery$
    Node Should Contain    [data-slot="wr-approval-needs"]    ${APPROVAL_NEEDS}
    Click Role Element    button    Recommend approval
    Wait Until Keyword Succeeds    15s    250ms    Status Starting With Should Show    You recommended approval

    # Run plan on your own assessment
    Click Role Element    link    Run plan    exact=${True}
    Verify Role Element Visible    heading    Practice run: not calculated for your assessment    exact=${True}

    # step 7 Support plan
    Wr Open Step    /Support plan/
    Location Should Match    /plan$
    Verify Role Element Visible    region    Support plan: ${name}    exact=${True}

    # History, in the header's "⋯" menu
    ${more}=    Wr More Menu
    Click Role Element    button    History    exact=${True}    within=${more}
    ${history}=    Wait For Role Element    dialog    History    exact=${True}
    Node Text Should Be Shown    ${history}    First save

Field Value Should Not Be Empty
    [Arguments]    ${element}
    ${value}=    Field Value    ${element}
    Should Not Be Empty    ${value}

Check J73 G4 Approves
    [Arguments]    ${width}    ${height}
    # STEEL RESERVE 27 saved on the server by Maj R. Vance (practice); the G-4 opening it did not save it
    ${saved}=    Create Dictionary    gladm.mock.warReserve=saved
    Open War Reserve    ${WR_PRACTICE}/delivery    ${width}    ${height}    roles=${MG4_ROLES}    seeds=${saved}    theme=light
    ${approve}=    Wait For Role Element    button    Approve    exact=${True}
    Click Element    ${approve}
    Wait Until Keyword Succeeds    15s    250ms    Status Starting With Should Show    Approved by

Check J73 Practice Start To Finish
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open War Reserve    ${WR}    ${width}    ${height}    theme=light    init_js=${PRINT_STUB_JS}
    ${table}=    Wait For Role Element    table    Assessments    exact=${True}
    Row With Text    ${table}    STEEL RESERVE 27

    Go War Reserve    ${WR_PRACTICE}/guidance
    Live Practice Should Be Unsaved
    Wr Step Bar
    # the PRACTICE chip opens the Practice menu: what is invented, and the testers' switches
    Wr Practice Menu
    Press Key Combo    Escape

    Go War Reserve    ${WR_PRACTICE}/requirements
    Node Should Be Shown    [id="checks"]
    Node Should Be Shown    [id="classes"]
    Go War Reserve    ${WR}/factors
    Go War Reserve    ${WR_PRACTICE}/requirements

    Wr Open Step    /Sourcing/
    Location Should Match    /sourcing$
    Verify Role Element Visible    complementary    /what this step means/i

    ${areas}=    Wait For Role Element    navigation    Work areas    exact=${True}
    Click Role Element    link    Inventory    within=${areas}
    Location Should Match    /inventory$

    # in-app: the run lives in the page (no server record), a reload would start it over
    Click Role Element    link    Run plan    exact=${True}
    Location Should Match    /review$
    Verify Role Element Visible    heading    Before the run    exact=${True}
    ${foot}=    Wait For Role Element    region    Run plan    exact=${True}
    Click Role Element    button    Run plan    exact=${True}    within=${foot}
    Location Should Match    /run$
    Wr Open Step    /Guidance/
    Node Should Be Shown    [data-slot="wr-run-chip"]
    ${done}=    Wait For Role Element    link    Run finished · See results    timeout=30
    Click Element    ${done}
    Location Should Match    /run$

    Wr Open Step    /Delivery/
    Location Should Match    /delivery$
    Wr Open Step    /Support plan/
    Location Should Match    /plan$
    Verify Role Element Visible    button    Mark ready for review
    ${brief}=    Wait For Role Element    button    CG brief (PowerPoint)    exact=${True}
    Node Should Be Enabled    ${brief}
    Click Element    ${brief}
    ${dialog}=    Wait For Role Element    dialog    Preview: CG brief (PowerPoint)    exact=${True}
    Verify Role Element Visible    region    /^Slide 1 of 13: /    within=${dialog}
    Click Role Element    button    Close    exact=${True}    within=${dialog}

    Go War Reserve    ${WR_PRACTICE}/summary
    Verify Role Element Visible    button    Print    exact=${True}
    Go War Reserve    ${WR}/compare
    Go War Reserve    ${WR}/help
    IF    ${is_mock}
        Go War Reserve    ${WR_PRACTICE}/sourcing
        Click Role Element    button    Gunny    exact=${True}
        Verify Role Element Visible    dialog    Gunny    exact=${True}
    ELSE
        Log    Live: Gunny is not opened.
    END
    Live Writes Should Not Have Been Tried

Check J73 Narrow The Scope
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${phone}=    Evaluate    int($width) < 640
    Open War Reserve    ${WR_PRACTICE}/requirements    ${width}    ${height}    theme=light
    ${bar}=    Set Variable    [data-slot="wr-scope-bar"]
    ${classes}=    Set Variable    [data-slot="wr-scope-bar"] [data-slot="wr-scope-classes"]
    IF    ${is_mock}
        Node Should Match    ${classes}    All classes \\(21\\)
    ELSE
        Node Should Match    ${classes}    All classes \\(\\d+\\)
    END
    # the scope lives in the address (nothing is saved)
    Click Node    ${classes}
    ${pop}=    Set Variable    [data-slot="wr-scope-classes-pop"]
    Click Role Element    radio    WRP classes only    within=${pop}
    IF    ${is_mock}
        Node Should Match    ${classes}    WRP classes \\(13\\)
    ELSE
        Node Should Match    ${classes}    WRP classes \\(\\d+\\)
    END
    Press Key Combo    Escape

    Click Node    [data-slot="wr-scope-force"]    ${bar}
    ${tree}=    Set Variable If    ${phone}    [data-slot="wr-tree-sheet"]    [data-slot="wr-tree-panel"]
    Node Should Be Shown    ${tree}
    IF    not ${is_mock}
        Log    Live: the unit search and pick (the mock's tree, UIC M18890) are mock only.
        Live Writes Should Not Have Been Tried
        RETURN
    END
    Verify Role Element Visible    button    /^3d MLG/    within=${tree}
    Fill Role Element    searchbox    Find a unit by name or UIC    M18890    within=${tree}
    ${hit}=    Node Element    [data-slot="wr-tree-hit"]    ${tree}
    Node Should Contain    ${hit}    M18890
    Click Role Element    button    within=${hit}
    Node Should Contain    [data-slot="wr-scope-force"]    1st Plt, C Co    within=${bar}
    Node Should Be Shown    [data-slot="wr-scope-note"]

Check J73 Dispatcher Has No War Reserve
    [Arguments]    ${width}    ${height}
    Open Sized    protected/apps    ${width}    ${height}    touch=${False}    roles=${DISPATCHER_ROLES}    theme=light
    ...    as_role_login=${True}
    # one app (TCPT): no Apps page; Today says why in one line
    Location Should Match    /protected/today
    Node Should Be Shown    [data-slot="no-apps-notice"]
    ${n}=    Count Role Elements    link    /War Reserve/
    Should Be Equal As Integers    ${n}    0

Check J73 Archive Cleanup
    [Arguments]    ${width}    ${height}
    ${name}=    Set Variable    FIRST WR PLAN 28 Nov
    Open War Reserve    ${WR}/new    ${width}    ${height}    theme=light
    Create Named Assessment    ${name}
    Archive And Restore Should Work    ${name}

Archive And Restore Should Work
    [Documentation]    Back in the app (a reload would start the mock server's store over): Archive, confirmed, then the
    ...                archived list offers Restore.
    [Arguments]    ${name}
    ${crumb}=    Wait For Role Element    navigation    Breadcrumb    exact=${True}
    Click Role Element    link    War Reserve    exact=${True}    within=${crumb}
    ${list}=    Wait For Role Element    table    Saved assessments    exact=${True}
    Click Role Element    button    Archive ${name}    exact=${True}    within=${list}
    ${dialog}=    Wait For Role Element    alertdialog    Archive this assessment?    exact=${True}
    Click Role Element    button    Archive    exact=${True}    within=${dialog}
    Verify Role Element Hidden    alertdialog    Archive this assessment?    exact=${True}
    ${show}=    Labelled Control    ${NONE}    Filter by show
    Select From List By Label    ${show}    Archived
    ${list}=    Wait For Role Element    table    Saved assessments    exact=${True}
    Verify Role Element Visible    button    Restore ${name}    exact=${True}    within=${list}

# ==============================================================================
# war-reserve-header-layout
# ==============================================================================
Header Should Be Laid Out
    [Documentation]    The breadcrumb is never squeezed into a one-word column (at least 120 px wide, each item one line);
    ...                below 896 px every action sits under it; the Next hint never covers the steps nor sits beside cut-off
    ...                steps; nothing scrolls sideways.
    [Arguments]    ${where}
    Node Should Be Shown    [data-slot="wr-breadcrumb"]
    ${problems}=    Execute Javascript
    ...    const where = arguments[0]; const out = []; const shown = (el) => el.getClientRects().length > 0 && getComputedStyle(el).visibility !== 'hidden';
    ...    const box = (el) => el.getBoundingClientRect();
    ...    const overlaps = (a, b) => a.x < b.x + b.width - 1 && b.x < a.x + a.width - 1 && a.y < b.y + b.height - 1 && b.y < a.y + a.height - 1;
    ...    const crumb = document.querySelector('[data-slot="wr-breadcrumb"]'); const c = box(crumb);
    ...    if (c.width < 120) out.push(where + ': breadcrumb ' + Math.round(c.width) + 'px wide');
    ...    for (const li of crumb.querySelectorAll('li')) { if (box(li).height >= 32) out.push(where + ': a breadcrumb item wraps word by word'); }
    ...    const bar = box(document.querySelector('[data-slot="wr-topbar"]'));
    ...    for (const a of document.querySelectorAll('[data-slot="wr-topbar"] > :not([data-slot="wr-breadcrumb"]):not(p)')) {
    ...    if (!shown(a)) continue; const b = box(a);
    ...    if (overlaps(b, c)) out.push(where + ': an action overlaps the breadcrumb');
    ...    if (bar.width < 896 && b.y < c.y + c.height - 1) out.push(where + ': an action beside the breadcrumb below 900 px'); }
    ...    const next = document.querySelector('[data-slot="wr-next-top"]'); const stepsEl = document.querySelector('[data-slot="wr-steps"]');
    ...    if (next && stepsEl) { const n = box(next); const s = box(stepsEl);
    ...    if (overlaps(n, s)) out.push(where + ': the Next hint overlaps the steps');
    ...    if (n.y < s.y + s.height - 1 && stepsEl.scrollWidth - stepsEl.clientWidth > 1) out.push(where + ': the Next hint sits beside steps that are cut off'); }
    ...    const over = document.documentElement.scrollWidth - document.documentElement.clientWidth;
    ...    if (over > 1) out.push(where + ': sideways scroll ' + over + 'px');
    ...    return out;
    ...    ARGUMENTS    ${where}
    Should Be Empty    ${problems}    ${problems}

Check War Reserve Header Layout
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open War Reserve    ${WR_PRACTICE}/guidance    ${width}    ${height}
    FOR    ${screen}    IN    guidance    requirements    review    delivery    plan
        Go War Reserve    ${WR_PRACTICE}/${screen}
        Header Should Be Laid Out    practice ${screen} at ${width}
    END
    IF    not ${is_mock}
        Log    Live: the new assessment's Run plan is not checked (Create assessment makes a record).
        Live Writes Should Not Have Been Tried
        RETURN
    END
    # a new assessment of the planner's own: its Run plan has a Next hint (step 7 was cut by it at 1440)
    Go War Reserve    ${WR}/new
    Fill Role Element    textbox    Name    HEADER LAYOUT ${width}    exact=${True}
    ${marfor}=    Labelled Control    ${WR_WORKSPACE}    Supported MARFOR
    Select From List By Label    ${marfor}    MARFORPAC
    ${ccmd}=    Labelled Control    ${WR_WORKSPACE}    Supported CCMD
    Select From List By Label    ${ccmd}    INDOPACOM
    Click Role Element    button    Create assessment
    Location Should Match    /war-reserve/wr-\\d+/guidance
    Click Role Element    link    Run plan    exact=${True}
    Location Should Match    /run$
    Node Should Be Shown    [data-slot="wr-next-top"]
    Header Should Be Laid Out    own run at ${width}

# ==============================================================================
# war-reserve-new
# ==============================================================================
Back To The Assessments List
    [Documentation]    Inside the app (a reload would start the mock server's store over).
    ${crumb}=    Wait For Role Element    navigation    Breadcrumb    exact=${True}
    Click Role Element    link    War Reserve    exact=${True}    within=${crumb}
    Verify Role Element Visible    table    Saved assessments    exact=${True}

Check Create Blank Assessment And Copy
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open War Reserve    ${WR}/new    ${width}    ${height}
    Node Text Count Should Be    ${NONE}    Nothing entered here is kept yet    0
    # nothing is sent until the form is right, and it says what to fix (nothing is sent: safe on live)
    Click Role Element    button    Create assessment
    Node Text Should Be Shown    ${NONE}    Give the assessment a name.
    Location Should Match    /war-reserve/new
    ${owner}=    Wait For Role Element    combobox    Owning command    exact=${True}
    Wait Until Keyword Succeeds    15s    250ms    Field Value Should Not Be Empty    ${owner}
    Fill Role Element    textbox    Name    KIP WALK WR 26 Nov    exact=${True}
    ${marfor}=    Labelled Control    ${WR_WORKSPACE}    Supported MARFOR
    Select From List By Label    ${marfor}    MARFORPAC
    ${ccmd}=    Labelled Control    ${WR_WORKSPACE}    Supported CCMD
    Select From List By Label    ${ccmd}    INDOPACOM
    ${oplan}=    Labelled Control    ${WR_WORKSPACE}    OPLAN, CONPLAN or exercise
    Fill Field    ${oplan}    STEEL KNIGHT 27
    Page Should Not Scroll Sideways
    IF    not ${is_mock}
        Log    Live: the form is filled and left; Create assessment (a created record) is not pressed.
        Wr Runtime Errors Should Be None
        Live Writes Should Not Have Been Tried
        RETURN
    END
    Click Role Element    button    Create assessment

    # saved as version 1, opened on Guidance with what was typed
    Location Should Match    /war-reserve/wr-\\d+/guidance
    ${saved}=    Set Variable    [data-slot="wr-saved"]
    Node Text Should Be Shown    ${saved}    Saved    exact=${True}
    Node Text Should Be Shown    ${saved}    Version 1    exact=${True}
    ${name}=    Wait For Role Element    textbox    Name    exact=${True}
    Field Value Should Be    ${name}    KIP WALK WR 26 Nov
    ${marfor}=    Labelled Control    ${WR_WORKSPACE}    Supported MARFOR
    Field Value Should Be    ${marfor}    MARFORPAC
    ${ccmd}=    Labelled Control    ${WR_WORKSPACE}    Supported CCMD
    Field Value Should Be    ${ccmd}    INDOPACOM
    ${exercise}=    Wait For Role Element    textbox    Exercise or OPLAN    exact=${True}
    Field Value Should Be    ${exercise}    STEEL KNIGHT 27
    ${crumb}=    Wait For Role Element    navigation    Breadcrumb    exact=${True}
    Node Should Contain    ${crumb}    KIP WALK WR 26 Nov
    # what was created is what Guidance holds: nothing shows as changed and unsaved
    Node Text Count Should Be    ${NONE}    Changed, not saved    0
    Page Should Not Scroll Sideways

    # listed first, as yours; Copy starts a copy of it
    Back To The Assessments List
    ${list}=    Wait For Role Element    table    Saved assessments    exact=${True}
    ${first}=    Wait For Role Element    row    index=1    within=${list}
    Node Should Contain    ${first}    KIP WALK WR 26 Nov
    Node Should Contain    ${first}    Yours
    Node Should Contain    ${first}    Version 1
    Click Role Element    link    Copy KIP WALK WR 26 Nov    exact=${True}    within=${first}
    Location Should Match    /war-reserve/new\\?copyOf\=\\d+
    Verify Role Element Visible    radio    /Copy an assessment/    checked=${True}
    ${source}=    Labelled Control    ${WR_WORKSPACE}    Assessment to copy
    Wait Until Keyword Succeeds    15s    250ms    Field Value Should Not Be Empty    ${source}
    Fill Role Element    textbox    Name    KIP WALK WR what-if    exact=${True}
    Click Role Element    button    Create assessment
    Location Should Match    /war-reserve/wr-\\d+/guidance
    ${name}=    Wait For Role Element    textbox    Name    exact=${True}
    Field Value Should Be    ${name}    KIP WALK WR what-if
    # the copy keeps the copied Guidance's command
    ${marfor}=    Labelled Control    ${WR_WORKSPACE}    Supported MARFOR
    Field Value Should Be    ${marfor}    MARFORPAC
    Back To The Assessments List
    ${list}=    Wait For Role Element    table    Saved assessments    exact=${True}
    Node Should Contain    ${list}    Copy of KIP WALK WR 26 Nov
    Page Should Not Scroll Sideways
    Wr Runtime Errors Should Be None

Check Archive And Restore
    [Arguments]    ${width}    ${height}
    ${name}=    Set Variable    CLEANUP WR 29 Nov
    Open War Reserve    ${WR}/new    ${width}    ${height}
    Create Named Assessment    ${name}
    Back To The Assessments List
    ${list}=    Wait For Role Element    table    Saved assessments    exact=${True}
    Node Should Contain    ${list}    ${name}
    # practice rows are sample data: no Archive on them
    ${practice}=    Wait For Role Element    table    Assessments    exact=${True}
    ${n}=    Count Role Elements    button    /Archive/    within=${practice}
    Should Be Equal As Integers    ${n}    0

    Click Role Element    button    Archive ${name}    exact=${True}    within=${list}
    ${dialog}=    Wait For Role Element    alertdialog    Archive this assessment?    exact=${True}
    Node Should Contain    ${dialog}    It leaves your list; nothing is deleted. You can restore it from Archived.
    Page Should Not Scroll Sideways
    Click Role Element    button    Archive    exact=${True}    within=${dialog}
    Verify Role Element Hidden    alertdialog    Archive this assessment?    exact=${True}
    Node Text Should Be Shown    ${NONE}    Archived “${name}”.
    Node Text Count Should Be    ${NONE}    ${name}    0    exact=${True}

    ${show}=    Labelled Control    ${NONE}    Filter by show
    Select From List By Label    ${show}    Archived
    ${archived}=    Wait For Role Element    table    Saved assessments    exact=${True}
    ${row}=    Row With Text    ${archived}    ${name}
    Node Should Contain    ${row}    Archived
    Node Text Should Be Shown    ${NONE}    Practice scenarios are never archived
    Page Should Not Scroll Sideways
    Click Role Element    button    Restore ${name}    exact=${True}    within=${row}
    Node Text Should Be Shown    ${NONE}    “${name}” is back on your list.
    Node Text Should Be Shown    ${NONE}    /No archived assessments\\./
    ${show}=    Labelled Control    ${NONE}    Filter by show
    Select From List By Label    ${show}    Active
    ${list}=    Wait For Role Element    table    Saved assessments    exact=${True}
    Node Should Contain    ${list}    ${name}
    Wr Runtime Errors Should Be None

# ==============================================================================
# war-reserve-next-run
# ==============================================================================
One Next Should Say
    [Documentation]    The Next in the step bar and the one at the foot of the panel, spaces aside: one of each, both
    ...                ${words}.
    [Arguments]    ${words}
    Node Count Should Be    [data-slot="wr-next"]    1
    ${o}=    Execute Javascript
    ...    const w = (s) => (s || '').replace(/\\s+/g, ''); const top = document.querySelector('[data-slot="wr-next-top"]');
    ...    return {top: w(top ? top.textContent : ''), bottom: [...document.querySelectorAll('[data-slot="wr-next"]')].map((el) => w(el.textContent))};
    ${want}=    Evaluate    re.sub(r'\\s+', '', $words)    modules=re
    Should Be Equal    ${o}[top]    ${want}
    ${bottom}=    Create List    ${want}
    Should Be Equal    ${o}[bottom]    ${bottom}

Check One Next Per Step
    [Arguments]    ${width}    ${height}
    Open War Reserve    ${WR}/new    ${width}    ${height}
    Fill Role Element    textbox    Name    NEXT RUN ${width}    exact=${True}
    ${marfor}=    Labelled Control    ${WR_WORKSPACE}    Supported MARFOR
    Select From List By Label    ${marfor}    MARFORPAC
    ${ccmd}=    Labelled Control    ${WR_WORKSPACE}    Supported CCMD
    Select From List By Label    ${ccmd}    INDOPACOM
    Click Role Element    button    Create assessment
    Location Should Match    /war-reserve/wr-\\d+/guidance

    # one Next per step, top and bottom, followed from Guidance to Delivery
    FOR    ${pair}    IN    guidance|Next: Force    force|Next: Requirements    requirements|Next: Sourcing    sourcing|Next: Delivery
        ${screen}    ${words}=    Wr Screen Name And Path    ${pair}
        Location Should Match    /${screen}$
        Wait Until Keyword Succeeds    15s    250ms    One Next Should Say    ${words}
        Click Node    [data-slot="wr-next"]
    END
    Location Should Match    /delivery$
    Wait Until Keyword Succeeds    15s    250ms    One Next Should Say    Next: Support plan

    # Delivery: a planner is told before pressing, and recommends instead
    Node Should Contain    [data-slot="wr-approval-needs"]    ${APPROVAL_NEEDS}
    Role Count Should Be    button    0    name=Approve
    Role Count Should Be    button    0    name=Reject
    Click Role Element    button    Recommend approval
    Wait Until Keyword Succeeds    15s    250ms    Status Starting With Should Show    You recommended approval
    Node Text Count Should Be    ${NONE}    /^Not recorded/    0
    Page Should Not Scroll Sideways

    # Run plan: not calculated for your assessment, with what to do; no demo switch
    Click Role Element    link    Run plan    exact=${True}
    Location Should Match    /run$
    Verify Role Element Visible    heading    Practice run: not calculated for your assessment    exact=${True}
    Node Text Count Should Be    ${NONE}    /Practice outcome/    0
    Node Text Count Should Be    ${NONE}    /LOG MIP round 2/    0
    Wait Until Keyword Succeeds    15s    250ms    One Next Should Say    Next: Calculate on Requirements
    Page Should Not Scroll Sideways
    Wr Runtime Errors Should Be None

Check G4 Approves And Practice Demo Run
    # the mock's saved copy of STEEL RESERVE 27 (version 1 saved by Maj R. Vance); Capt Moreno approves. The actor is
    # set once, so a later sign-in as someone else keeps across the reload.
    ${saved}=    Create Dictionary    gladm.mock.warReserve=saved
    ${actor}=    Set Variable
    ...    if (!localStorage.getItem('gladm.mock.futureOps.actor')) { localStorage.setItem('gladm.mock.futureOps.actor', 'Capt Moreno'); }
    Open War Reserve    ${WR_PRACTICE}/delivery    roles=${MG4_ROLES}    seeds=${saved}    init_js=${actor}
    # the init script runs from the next load on: open again so Capt Moreno is the actor
    Go War Reserve    ${WR_PRACTICE}/delivery
    Node Text Should Be Shown    [data-slot="wr-saved"]    Saved    exact=${True}    timeout=30s
    Node Count Should Be    [data-slot="wr-approval-needs"]    0
    Click Role Element    button    Approve    exact=${True}
    Wait Until Keyword Succeeds    15s    250ms    Status Starting With Should Show    Approved by
    # the server kept it: nothing refused
    Node Text Count Should Be    ${NONE}    /^Not recorded/    0

    # the one who saved this version (Maj R. Vance) signs in: they can't approve it, and are told before pressing
    Execute Javascript    localStorage.setItem('gladm.mock.futureOps.actor', 'Maj R. Vance');
    Reload Page
    Wr Workspace Should Show
    Node Text Should Be Shown    [data-slot="wr-saved"]    Saved    exact=${True}    timeout=30s
    Role Count Should Be    button    0    name=Approve
    Node Should Contain    [data-slot="wr-approval-needs"]    ${APPROVAL_NEEDS}
    Node Should Contain    [data-slot="wr-approval-needs"]    You saved this version

    # Run plan reviews the inputs first, then the practice run keeps its demo switch
    Goto E2E App    ${WR_PRACTICE}/run
    Location Should Match    /review$    timeout=30
    ${run}=    Wait For Role Element    region    Run plan    exact=${True}
    Click Role Element    button    Run plan    exact=${True}    within=${run}
    Location Should Match    /run$
    Node Text Should Be Shown    ${NONE}    Practice outcome (for the demo: how a run can end)    timeout=30s

# ==============================================================================
# war-reserve-own-plan
# ==============================================================================
No Practice On The Page
    [Documentation]    Nothing of the practice scenario in the workspace (its name, meals, gallons, D-day, the "need you" count).
    ${text}=    Execute Javascript    return document.querySelector('${WR_WORKSPACE}').innerText;
    FOR    ${pattern}    IN    (?i)STEEL RESERVE    746,760    374,200    2,980    01 MAR 27    items need you
        Should Not Match Regexp    ${text}    ${pattern}
    END

Check Own Support Plan
    [Arguments]    ${width}    ${height}
    ${name}=    Set Variable    KIP OWN PLAN 27 Nov
    ${slug}=    Set Variable    kip-own-plan-27-nov
    # the print dialog can't be driven: the stub notes the title the PDF would be saved under
    Open War Reserve    ${WR}/new    ${width}    ${height}    init_js=${PRINT_STUB_JS}
    Fill Role Element    textbox    Name    ${name}    exact=${True}
    ${marfor}=    Labelled Control    ${WR_WORKSPACE}    Supported MARFOR
    Select From List By Label    ${marfor}    MARFORPAC
    ${ccmd}=    Labelled Control    ${WR_WORKSPACE}    Supported CCMD
    Select From List By Label    ${ccmd}    INDOPACOM
    Click Role Element    button    Create assessment
    Location Should Match    /war-reserve/wr-\\d+/guidance
    Node Text Should Be Shown    [data-slot="wr-saved"]    Version 1    exact=${True}

    # a brand-new assessment: its own state on the ribbon and the header, only itself in the picker
    ${bar}=    Wr Step List
    Node Text Should Be Shown    ${bar}    Saved · version 1
    Node Text Should Be Shown    ${bar}    1 class worked out
    Node Text Count Should Be    ${bar}    Done · 4 units    0
    Node Text Count Should Be    ${bar}    3 no stock    0
    ${more}=    Wr More Menu
    Node Text Should Be Shown    ${more}    Not run yet
    Press Key Combo    Escape
    ${picker}=    Wait For Role Element    combobox    Assessment    exact=${True}
    ${options}=    Execute Javascript    return [...arguments[0].options].map((o) => o.textContent.trim());    ARGUMENTS    ${picker}
    ${only}=    Create List    ${name}
    Should Be Equal    ${options}    ${only}

    # Force: GLADM's units only, no practice tiles or map (the step itself, not the step bar's "Next: Force")
    Wr Open Step    /^Force/
    Verify Role Element Visible    table    Units from GLADM
    Role Count Should Be    region    0    name=Force map

    # Requirements: Class III(B) worked out from the units
    Wr Open Step    /^Requirements/
    Click Role Element    button    Calculate Class III(B)    within=[id="fuel"]
    Verify Role Element Visible    list    How Class III(B) was worked out    within=[id="fuel"]
    ${class1}=    Execute Javascript
    ...    const tds = document.querySelectorAll('#rations tfoot td'); return tds.length ? tds[tds.length - 1].innerText.trim() : '';
    Should Match Regexp    ${class1}    ^\\d{1,3}(,\\d{3})*$

    # the Support plan: its own name, D-day, force and numbers
    Wr Open Step    /^Support plan/
    ${summary}=    Wait For Role Element    region    Support plan: ${name}    exact=${True}
    ${table}=    Wait For Role Element    table    Requirement by class    within=${summary}
    ${row_i}=    Row With Text    ${table}    /^I rations/
    Node Should Contain    ${row_i}    ${class1}
    ${row_iii}=    Row With Text    ${table}    /^III\\(B\\)/
    Node Should Contain    ${row_iii}    Calculated
    Verify Role Element Visible    list    Not worked out yet
    No Practice On The Page
    Page Should Not Scroll Sideways

    # the CSV (a recorded download): named after the assessment, its own rows
    ${button}=    Wait For Role Element    button    Requirement by class (CSV)
    ${got}=    Record And Download    ${button}
    Should Be Equal    ${got}[file][name]    ${slug}-requirement.csv
    ${csv}=    Downloaded Text    ${got}[file]
    Should Contain    ${csv}    Assessment,${name}
    ${quoted}=    Evaluate    '"' + $class1 + '"' if ',' in $class1 else $class1
    Should Contain    ${csv}    ${quoted}
    Should Not Match Regexp    ${csv}    (?i)STEEL RESERVE
    Should Not Contain    ${csv}    746,760

    # the PDF: the commander's summary, titled with the assessment, saved under its name (page.pdf() is not ported)
    Click Role Element    link    Support plan (PDF)
    ${doc}=    Node Element    [id="wr-summary-doc"]
    Verify Role Element Visible    heading    WRM Support Plan: ${name}    exact=${True}    within=${doc}
    Click Role Element    button    Download PDF
    ${printed_as}=    Execute Javascript    return window.__e2ePrintedAs || null;
    Should Be Equal    ${printed_as}    ${slug}-support-plan
    ${print}=    Create Dictionary    media=print
    Execute CDP Command    Emulation.setEmulatedMedia    ${print}
    ${printed}=    Execute Javascript    return arguments[0].innerText;    ARGUMENTS    ${doc}
    Should Contain    ${printed}    WRM Support Plan: ${name}
    Should Contain    ${printed}    ${class1}
    Should Not Match Regexp    ${printed}    (?i)STEEL RESERVE
    Should Not Match Regexp    ${printed}    2,980|746,760|01 MAR 27
    ${screen}=    Create Dictionary    media=screen
    Execute CDP Command    Emulation.setEmulatedMedia    ${screen}
    No Practice On The Page
    Page Should Not Scroll Sideways
    Wr Runtime Errors Should Be None

Check Practice Keeps Its Support Plan
    Open War Reserve    ${WR_PRACTICE}/summary
    Wait For Role Element    heading    WRM Support Plan: STEEL RESERVE 27 (practice)    exact=${True}    timeout=30
    Go War Reserve    ${WR_PRACTICE}/guidance
    ${bar}=    Wr Step Bar
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Node Text Should Be Shown    ${bar}    Done · 4 units    timeout=30s
    ELSE
        # live: the practice force's own count (the practice scenario may have a saved copy with another force)
        Node Text Should Be Shown    ${bar}    /Done · \\d+ units?/    timeout=30s
    END
    Live Writes Should Not Have Been Tried

# ==============================================================================
# war-reserve-scope
# ==============================================================================
Search Param Should Be Absent
    [Arguments]    ${name}
    ${value}=    Search Param    ${name}
    Should Be Equal    ${value}    ${None}    The address still has ${name}=${value}.

Check Scope Bar And Location Tree
    [Arguments]    ${width}    ${height}    ${phone}
    ${is_mock}=    Is Mock Mode
    ${content_at}=    Set Variable If    ${phone}    220    200
    Open War Reserve    ${WR_PRACTICE}/requirements    ${width}    ${height}

    # ---- one thin line under the step bar; the step still starts high on the page ----
    ${bar}=    Set Variable    [data-slot="wr-scope-bar"]
    ${classes}=    Set Variable    [data-slot="wr-scope-bar"] [data-slot="wr-scope-classes"]
    ${force}=    Set Variable    [data-slot="wr-scope-bar"] [data-slot="wr-scope-force"]
    IF    ${is_mock}
        Node Should Match    ${classes}    All classes \\(21\\)
        Node Should Contain    ${force}    MARFORPAC
    ELSE
        Node Should Match    ${classes}    All classes \\(\\d+\\)
    END
    ${periods}=    Wait For Role Element    combobox    Periods    exact=${True}    within=${bar}
    Field Value Should Be    ${periods}    ${EMPTY}
    ${box}=    Element Box    ${bar}
    ${most}=    Set Variable If    ${phone}    32    40
    Should Be True    ${box}[height] <= ${most}    The scope bar is ${box}[height]px tall (at most ${most}).
    ${top}=    Wr Content Top
    Should Be True    ${top} <= ${content_at}    The step starts at ${top}px (at most ${content_at}).
    Node Count Should Be    [data-slot="wr-scope-note"]    0
    Settle Animations
    Audit    ${WR_WORKSPACE}

    # ---- classes: WRP classes only, in the address (nothing is saved) ----
    Click Node    ${classes}
    ${pop}=    Wait For Role Element    dialog    Classes shown    exact=${True}
    Verify Role Element Visible    group    Planned here, owned by another program (refer)    exact=${True}    within=${pop}
    IF    ${is_mock}    Node Text Should Be Shown    ${pop}    Needs data: AMAL and ADAL CARFs (from Kip).
    Settle Animations
    Audit    [data-slot="wr-scope-classes-pop"]
    Click Role Element    radio    WRP classes only    within=${pop}
    Search Param Should Be    classes    wrp
    Press Key Combo    Escape
    IF    ${is_mock}
        Node Should Match    ${classes}    WRP classes \\(13\\)
    ELSE
        Node Should Match    ${classes}    WRP classes \\(\\d+\\)
    END

    # ---- force: the tree (a left panel on a laptop, a sheet on a phone) ----
    Click Node    ${force}
    ${tree_css}=    Set Variable If    ${phone}    [data-slot="wr-tree-sheet"]    [data-slot="wr-tree-panel"]
    ${tree}=    Node Element    ${tree_css}
    Node Should Be Shown    ${tree}
    Settle Animations
    Audit    ${tree_css}
    IF    not ${is_mock}
        # live: the scope in the address is kept by a reload and by another step (the unit search and pick use the
        # mock's tree)
        IF    ${phone}    Press Key Combo    Escape
        Reload Page
        Wr Workspace Should Show
        Node Should Match    ${classes}    WRP classes \\(\\d+\\)
        Click Role Element    link    Run plan    exact=${True}    within=[data-slot="wr-topbar"]
        Location Should Match    /review\\?
        Search Param Should Be    classes    wrp
        Live Writes Should Not Have Been Tried
        RETURN
    END
    # MARFOR › MEF › MSC, with people per node; the stock sites by type
    Verify Role Element Visible    button    /^3d MLG/    within=${tree}
    ${sites}=    Wait For Role Element    region    Stock sites    exact=${True}    within=${tree}
    Node Should Contain    ${sites}    MARCORLOGCOM depots
    # its search finds a unit by UIC, with its path, in 2 s or less
    ${started}=    Get Time    epoch
    Fill Role Element    searchbox    Find a unit by name or UIC    M18890    within=${tree}
    ${hit}=    Node With Text    ${tree}    M18890
    ${hit}=    Execute Javascript    return arguments[0].closest('[data-slot="wr-tree-hit"]');    ARGUMENTS    ${hit}
    Element Should Be Visible    ${hit}
    ${took}=    Evaluate    time.time() - ${started}    modules=time
    Should Be True    ${took} <= 2.5    Found by UIC in ${took}s (2 s or less, with the test's own overhead).
    Node Should Contain    ${hit}    1st Plt, C Co, 6th Bn, III MIG HQ Grp
    Node Should Contain    ${hit}    MARFORPAC › III MEF › III MIG ›
    Click Role Element    button    within=${hit}
    Search Param Should Be    force    8890
    IF    ${phone}    Node Should Be Hidden    ${tree_css}
    Node Should Contain    ${force}    1st Plt, C Co

    # ---- the numbers say they don't follow the scope yet ----
    Node Text Should Be Shown    ${NONE}    Numbers on this step: all classes and all units until the result store lands.

    # ---- a reload keeps the scope ----
    Reload Page
    Wr Workspace Should Show
    Node Should Match    ${classes}    WRP classes \\(13\\)
    Node Should Contain    ${force}    1st Plt, C Co

    # ---- and so does another screen of the assessment (Run plan's review) ----
    Click Role Element    link    Run plan    exact=${True}    within=[data-slot="wr-topbar"]
    Location Should Match    /review\\?
    Search Param Should Be    classes    wrp
    Search Param Should Be    force    8890
    Node Should Contain    ${force}    1st Plt, C Co

    # ---- back to the whole force from the tree's top ----
    ${open}=    Node Is Shown    ${tree_css}
    IF    not ${open}    Click Node    ${force}
    Click Role Element    button    /^MARFORPAC \\(all\\)/    within=${tree_css}
    Wait Until Keyword Succeeds    15s    250ms    Search Param Should Be Absent    force
