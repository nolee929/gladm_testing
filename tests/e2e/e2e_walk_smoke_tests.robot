*** Settings ***
Documentation     WP-17 walk smoke: the local stack's signed-in walk (gladm/seed dev/walk.mjs, which dev/gladm-dev.sh verify
...               runs) as Robot tests, so it runs with the suites, on every target and in the merged results.
...               Signed in (local: demo.all, as walk.mjs; live: the .env account; mock: the mock user) at 1440 x 900, it
...               loads every static /protected page of the app's route tree from scratch (the staticRoutes of
...               resources/testdata/layout_sweep.json, made from src/routeTree.gen.ts by scripts/gen_layout_sweep_data.py),
...               in ${WALK_PARTS} parts so that scripts/run_parallel.sh can spread them.
...               A page fails, as in walk.mjs, on an uncaught error in the page, an API answer of 500 or more, the app's
...               "Something went wrong" screen or a sign-out; and on a page that renders nothing within 20 s (twice), as
...               the layout sweep. Console errors and API 4xx answers are counted and logged, not failed. A page the
...               account may not open, or one not in the site's build, is a warning.
...               Not ported from walk.mjs: GET /user after sign-in (the sign-in itself is the J11 and auth-session
...               tests) and the route engine checks (ROUTING=1 only; the route planner tests cover the engine).
...               Read-only: pages are only opened. Live blocks the pages' writes as a backstop (${UI_WRITES}) and
...               pauses ${WALK_PAUSE} s between pages for the gateway's limit. The report (walk-smoke-part<n>.json) and
...               a screenshot of each failed page are in the output folder's walk-smoke directory.
...               WALK_ONLY=<regex>: walk only the matching routes (as walk.mjs's WALK_ONLY).
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_cross_cutting_ui_steps.resource
Test Teardown     Close E2E Browser
Test Tags         e2e    e2e_walk_smoke    wp-17    smoke

*** Variables ***
${WALK_PARTS}     4
${WALK_ONLY}      ${EMPTY}
${WALK_PAUSE}     ${{ 1.0 if $TARGET == 'live' else 0 }}

*** Test Cases ***
Every Static Page Opens Without A Crash Part 1 Of 4
    Walk Smoke    1

Every Static Page Opens Without A Crash Part 2 Of 4
    Walk Smoke    2

Every Static Page Opens Without A Crash Part 3 Of 4
    Walk Smoke    3

Every Static Page Opens Without A Crash Part 4 Of 4
    Walk Smoke    4

*** Keywords ***
Walk Smoke
    [Documentation]    One part of the walk (Walk Smoke Part in resources/LayoutSweep.py).
    [Arguments]    ${part}
    ${routes}=    Walk Smoke Routes    ${SWEEP_DATA}    ${part}    ${WALK_PARTS}    ${WALK_ONLY}
    Skip If    not $routes    No route of part ${part} matches WALK_ONLY (${WALK_ONLY}).
    Open E2E Desktop Browser    runtime_monitors=${True}
    IF    $TARGET == 'live'    Block App Writes    ${UI_WRITES}
    Goto E2E App    protected/today
    ${result}=    Walk Smoke Part    ${SWEEP_DATA}    ${part}    ${WALK_PARTS}    only=${WALK_ONLY}
    ...    pause=${WALK_PAUSE}    output_dir=${OUTPUT DIR}${/}walk-smoke
    Log    ${result}[pages] pages, ${result}[console_errors] console errors, ${result}[api_4xx] API 4xx answers.
    IF    $TARGET == 'live'    Ui Writes Should Not Have Been Tried
    Should Be Empty    ${result}[failed]    Pages that failed the walk: ${result}[failed]
