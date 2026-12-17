*** Settings ***
Documentation     Future ops steps for the WP-05 and WP-06 suites (tests/e2e/e2e_future_ops_tests.robot): Kip's FOPS planner
...               in GLADM's Future ops (/protected/future-ops). The first section ports gladm/ui e2e/fopsPlanTools.ts
...               (shared with WP-06); the rest are the steps the fops-*.spec.ts files repeat (switchOn, openStep,
...               noSideways, savePlan, signInAs, Add a move, Add enemy) and text checks read as Playwright reads them
...               (textContent, spaces collapsed).
...               Mock mode: the spec's roles through the mock's role seed, and Kip's planner switched on whatever config.js
...               says (apps.fops.external), as every fops spec does. Live mode: the account's own roles and the site's own
...               switch; every Future ops write is blocked (backstop) and the test skips when the account cannot open
...               Future ops or the site does not show Kip's planner.
Library           OperatingSystem
Library           ./ExportFiles.py
Resource          e2e_fixtures.resource
Resource          e2e_shared_steps.resource

*** Variables ***
${FOPS_PANEL}                [data-slot="fops-side-panel"]
${FOPS_STEP_BAR}             [data-slot="fops-step-bar"]
${FOPS_PLAN_TOOLS_SHEET}     [data-slot="fops-plan-tools-sheet"]
${FOPS_PLAN_TOOLS_BUTTON}    [data-slot="fops-plan-tools"]
${FOPS_PLAN_BAR}             [data-slot="fops-plan-bar"]
${FOPS_MAP}                  [data-slot="fops-map"]
${FOPS_TIMELINE}             [data-slot="fops-timeline"]
# fopsPlanTools.ts PHONE_MAX: 640 px and narrower keeps the plan's tools in one "Plan tools" sheet.
${FOPS_PHONE_MAX}            640
${FOPS_TEST_SCENARIO}        protected/future-ops?scenario=test-task-force
${FOPS_TEST_SCENARIO_LABEL}  TEST Task Force (synthetic)
${FOPS_S4}                   ["GENERALUSER","UNITSUPERVISOR"]
# Kip's steps (store.ts VIEWS) by id, with their MCPP phase (the specs' PHASE maps, together).
&{FOPS_PHASE}                orders=1    org=1    red=1    maneuver=1    supplies=1    assume=1    validate=2    run=2
...                          results=2    coa=2    wargame=3    decide=4    products=5    transition=6    execute=7
...                          network=1    movement=5
# switchOn: Kip's planner on, on every load, whatever config.js says (the specs' addInitScript).
${FOPS_SWITCH_ON_JS}         (function () { let config; Object.defineProperty(window, 'GLADM_CONFIG', { configurable: true,
...                          get: function () { return config; }, set: function (value) { config = Object.assign({}, value,
...                          { apps: { fops: { external: true } } }); } }); })();
# Live backstop (non-GET only): GLADM's Future ops API (plans, COAs, runs, decisions, outputs, hand-off, assumptions),
# FOPS's bridges (solves) except mip_validation's check, the export audit record, LogC2 (orders, task organization,
# phases), the calculated demand choice, threat areas, the Watch log, the user's saved settings and (WP-06) GLADM's Plan
# the move solve and comparison (POST /plans/mip, /plans/mip/compare: Kip's Run solves through it). Treated as a read:
# POST <base>/apps/fops/api/mipval/validate (mip_validation only checks whether the input can be solved).
${FOPS_WRITES}               (?<!/apps)/fops/|/apps/fops/api/(?!mipval/validate)|/exports/record|/logc2/|/supply/cos/demand/plan/use|/routing/threat-areas|/watch-?logs?(\\?|/|$)|/user/\\d+/settings|/plans/mip(/compare)?(\\?|$)
# A target: a CSS selector, an element, or "coa:N [css]" (COA N's card on COAs, or something in it; the specs'
# panel.locator('[data-slot="fops-coa-title"]', {hasText: /^COA N/}).locator('xpath=../..')).
${FOPS_RESOLVE}              (function (t) { if (t === null || t === undefined) return null; if (typeof t !== 'string') return t;
...                          const m = /^coa:(\\d+)(?:\\s+([\\s\\S]*))?$/.exec(t); if (!m) return document.querySelector(t);
...                          const title = [...document.querySelectorAll('[data-slot="fops-side-panel"] [data-slot="fops-coa-title"]')]
...                          .find(function (e) { return e.textContent.trim().startsWith('COA ' + m[1]); });
...                          const card = title && title.parentElement && title.parentElement.parentElement;
...                          if (!card) return null; return m[2] ? card.querySelector(m[2]) : card; })
${FOPS_RESOLVE_ALL}          (function (t, within) { const one = ${FOPS_RESOLVE};
...                          if (within !== null && within !== undefined) { const root = one(within); return root ? [...root.querySelectorAll(t)] : []; }
...                          const m = /^coa:(\\d+)\\s+([\\s\\S]*)$/.exec(t);
...                          if (m) { const card = one('coa:' + m[1]); return card ? [...card.querySelectorAll(m[2])] : []; }
...                          return [...document.querySelectorAll(t)]; })
# WP-06 (fops-map-pick, fops-ring-visibility): each map GLADM makes (GladmMap pushes it into window.__gladmMaps), marked
# once it has loaded. A test hook, not a switch: run before each load in both modes (Open Future Ops page_js=).
${FOPS_MAPS_HOOK_JS}         (function () { const made = []; made.push = function () { for (const m of arguments) {
...                          m.once('load', function () { m.__loaded = true; }); Array.prototype.push.call(made, m); }
...                          return made.length; }; window.__gladmMaps = made; })();
${FOPS_SHOWN}                (function (el) { return !!el && el.getClientRects().length > 0 && getComputedStyle(el).visibility !== 'hidden'; })

*** Keywords ***
# ==============================================================================
# fopsPlanTools (shared with WP-06): e2e/fopsPlanTools.ts. On a phone (640 px and narrower) the plan bar (Your plans,
# Start a new plan, Save, Revisions, the approvals waiting), the scenario, the section and Guided / Workspace sit in one
# "Plan tools" sheet; wider screens keep them on the step bar. These return CSS (use them as within=).
# ==============================================================================
Fops Is Phone Size
    [Documentation]    isPhoneSize: the window is 640 px wide or narrower.
    ${phone}=    Execute Javascript    return window.innerWidth <= ${FOPS_PHONE_MAX};
    RETURN    ${phone}

Fops Plan Tools
    [Documentation]    planTools: where the plan's tools are: the open Plan tools sheet on a phone (opened if it is shut),
    ...                else the step bar. Returns its CSS.
    ${phone}=    Fops Is Phone Size
    IF    not ${phone}    RETURN    ${FOPS_STEP_BAR}
    ${open}=    Fops Is Shown    ${FOPS_PLAN_TOOLS_SHEET}
    IF    not ${open}
        Fops Click    ${FOPS_PLAN_TOOLS_BUTTON}
        Fops Should Be Shown    ${FOPS_PLAN_TOOLS_SHEET}
    END
    RETURN    ${FOPS_PLAN_TOOLS_SHEET}

Close Fops Plan Tools
    [Documentation]    closePlanTools: shuts the Plan tools sheet on a phone (nothing to do on wider screens or when it is
    ...                shut).
    ${phone}=    Fops Is Phone Size
    IF    not ${phone}    RETURN
    ${open}=    Fops Is Shown    ${FOPS_PLAN_TOOLS_SHEET}
    IF    not ${open}    RETURN
    Click Role Element    button    Close    exact=${True}    within=${FOPS_PLAN_TOOLS_SHEET}
    Fops Should Be Hidden    ${FOPS_PLAN_TOOLS_SHEET}

Fops Plan Bar
    [Documentation]    planBar: the open plan's bar (Your plans, Start a new plan, Save, …), in the Plan tools sheet on a
    ...                phone. Returns its CSS.
    ${tools}=    Fops Plan Tools
    RETURN    ${tools} ${FOPS_PLAN_BAR}

# ==============================================================================
# Opening Future ops and moving between steps
# ==============================================================================
Open Future Ops
    [Documentation]    Opens Future ops at a size set on desktop Chromium (no touch), as the specs do. Mock: ${roles}
    ...                through the mock's role seed (none: leave it to ${seed_js}), Kip's planner switched on, and
    ...                ${seed_js} run before each load (${page_js}: in both modes). Live: the account's own roles; Future ops
...                writes blocked; skips when
    ...                the account is refused or no step panel opens. ${step}: the step it should open on (mock only;
    ...                live opens on whatever step the planner keeps).
    [Arguments]    ${width}    ${height}    ${path}=${FOPS_TEST_SCENARIO}    ${roles}=${FOPS_S4}    ${seed_js}=${NONE}
    ...    ${step}=${NONE}    ${runtime_monitors}=${False}    ${page_js}=${NONE}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    roles=${roles}    runtime_monitors=${runtime_monitors}
        Add CDP Init Script    ${FOPS_SWITCH_ON_JS}
        IF    $seed_js is not None    Add CDP Init Script    ${seed_js}
    ELSE
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    runtime_monitors=${True}
        Block App Writes    ${FOPS_WRITES}
        # The local dev stack builds the planner into the UI but leaves its switch (gateway GLADM_FOPS_EXTERNAL,
        # config.js apps.fops.external) off and has no FOPS back end: the switch is set in the browser, as the mock does.
        IF    $TARGET == 'local'    Add CDP Init Script    ${FOPS_SWITCH_ON_JS}
    END
    # ${page_js}: a test hook run before each load in both modes (e.g. ${FOPS_MAPS_HOOK_JS})
    IF    $page_js is not None    Add CDP Init Script    ${page_js}
    Goto E2E App    ${path}
    Skip If Live Page Denied    Future ops
    Wait For Fops Step    ${step}

Wait For Fops Step
    [Documentation]    The side panel shows a step (${step} in mock mode when given; any on live). Live: skips when none
    ...                opens (Future ops there is not Kip's planner, or not for this account).
    [Arguments]    ${step}=${NONE}    ${timeout}=60s
    ${is_mock}=    Is Mock Mode
    ${want}=    Set Variable If    ${is_mock}    ${step}    ${NONE}
    ${shown}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    ${timeout}    500ms
    ...    Fops Panel Step Is    ${want}
    IF    not ${shown} and not ${is_mock}
        Skip    Future ops on the live site shows no step of Kip's planner for this account (apps.fops.external off, or the account has no Future ops).
    END
    Should Be True    ${shown}    Future ops did not open on a step (${step}).

Fops Panel Step Is
    [Arguments]    ${step}=${NONE}
    ${at}=    Execute Javascript
    ...    const p = document.querySelector('${FOPS_PANEL}'); return p ? p.getAttribute('data-step') : null;
    Should Not Be Equal    ${at}    ${None}    No Future ops side panel yet.
    IF    $step is None
        Should Not Be Empty    ${at}
    ELSE
        Should Be Equal    ${at}    ${step}
    END

Open Fops Step
    [Documentation]    openStep: from 1024 px the step bar's phase and step buttons; narrower, its Phase and Step lists. Retried
    ...                (the specs' toPass) until the side panel is on the step.
    [Arguments]    ${step}    ${timeout}=60s
    ${phase}=    Get From Dictionary    ${FOPS_PHASE}    ${step}
    Wait Until Keyword Succeeds    ${timeout}    1s    Try Fops Step    ${step}    ${phase}

Try Fops Step
    [Arguments]    ${step}    ${phase}
    ${wide}=    Execute Javascript    return window.innerWidth >= 1024;
    IF    ${wide}
        Fops Click    ${FOPS_STEP_BAR} button[data-phase="${phase}"]    timeout=5s
        Fops Click    ${FOPS_STEP_BAR} button[data-step="${step}"]    timeout=5s
    ELSE
        ${phase_list}=    Labelled Control    ${FOPS_STEP_BAR}    Phase    exact=${True}
        Select From List By Value    ${phase_list}    ${phase}
        ${step_list}=    Labelled Control    ${FOPS_STEP_BAR}    Step    exact=${True}
        Select From List By Value    ${step_list}    ${step}
    END
    Wait Until Keyword Succeeds    5s    250ms    Fops Panel Step Is    ${step}

Fops No Sideways Scroll
    [Documentation]    noSideways: documentElement.scrollWidth - innerWidth is at most ${max} (the specs use 0 or 1).
    [Arguments]    ${max}=1
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= ${max}    The page scrolls sideways by ${over}px.

Fops Select Scenario
    [Documentation]    Picks a scenario by its label in the Scenario list (in ${within}: the step bar or the Plan tools sheet).
    ...                Live: skips when the site does not offer it.
    [Arguments]    ${label}=${FOPS_TEST_SCENARIO_LABEL}    ${within}=${NONE}
    ${list}=    Wait For Role Element    combobox    Scenario    within=${within}    timeout=30
    # The options' own text: Selenium reads only shown text, empty while the phone's Plan tools sheet is still opening.
    ${labels}=    Execute Javascript    return [...arguments[0].options].map(function (o) { return o.textContent.trim(); });
    ...    ARGUMENTS    ${list}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Skip If    $label not in $labels    The live site's Future ops does not offer the scenario ${label}.
    END
    # On a phone-sized window Chrome will not click a select's option (not interactable): picked by script then.
    ${picked}=    Run Keyword And Return Status    Select From List By Label    ${list}    ${label}
    IF    not ${picked}
        Execute Javascript
        ...    const sel = arguments[0]; const o = [...sel.options].find((x) => x.textContent.trim() === arguments[1]);
        ...    Object.getOwnPropertyDescriptor(HTMLSelectElement.prototype, 'value').set.call(sel, o.value);
        ...    sel.dispatchEvent(new Event('change', {bubbles: true}));
        ...    ARGUMENTS    ${list}    ${label}
    END

# ==============================================================================
# Text and state checks, read as Playwright reads them (textContent with spaces collapsed; a target is CSS, an element,
# or "coa:N [css]")
# ==============================================================================
Fops Node
    [Documentation]    The element for a target now (None when there is none).
    [Arguments]    ${target}
    ${el}=    Execute Javascript    return ${FOPS_RESOLVE}(arguments[0]);    ARGUMENTS    ${target}
    RETURN    ${el}

Fops Element
    [Documentation]    The element for a target (waits for it).
    [Arguments]    ${target}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Element Now    ${target}
    RETURN    ${el}

Fops Element Now
    [Arguments]    ${target}
    ${el}=    Fops Node    ${target}
    Should Not Be Equal    ${el}    ${None}    Nothing matches ${target}.
    RETURN    ${el}

Fops Text
    [Documentation]    The target's textContent, spaces collapsed (None when there is no such element).
    [Arguments]    ${target}
    ${text}=    Execute Javascript
    ...    const el = ${FOPS_RESOLVE}(arguments[0]); return el ? (el.textContent || '').replace(/\\s+/g, ' ').trim() : null;
    ...    ARGUMENTS    ${target}
    RETURN    ${text}

Fops Text Should Be
    [Arguments]    ${target}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Text Is    ${target}    ${expected}

Fops Text Is
    [Arguments]    ${target}    ${expected}
    ${text}=    Fops Text    ${target}
    Should Be Equal    ${text}    ${expected}

Fops Text Should Match
    [Arguments]    ${target}    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Text Matches    ${target}    ${pattern}

Fops Text Matches
    [Arguments]    ${target}    ${pattern}
    ${text}=    Fops Text    ${target}
    Should Not Be Equal    ${text}    ${None}    Nothing matches ${target}.
    Should Match Regexp    ${text}    ${pattern}

Fops Text Should Contain
    [Arguments]    ${target}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Text Contains    ${target}    ${expected}

Fops Text Contains
    [Arguments]    ${target}    ${expected}
    ${text}=    Fops Text    ${target}
    Should Not Be Equal    ${text}    ${None}    Nothing matches ${target}.
    Should Contain    ${text}    ${expected}

Fops Text Should Not Contain
    [Arguments]    ${target}    ${unexpected}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Text Lacks    ${target}    ${unexpected}

Fops Text Lacks
    [Arguments]    ${target}    ${unexpected}
    ${text}=    Fops Text    ${target}
    Should Not Be Equal    ${text}    ${None}    Nothing matches ${target}.
    Should Not Contain    ${text}    ${unexpected}

Fops Texts Should Be
    [Documentation]    toHaveText([...]): every element matching ${css} (in order) has the text given; an item that
    ...                starts with ^ is a regex.
    [Arguments]    ${css}    @{expected}
    Wait Until Keyword Succeeds    15s    250ms    Fops Texts Are    ${css}    @{expected}

Fops Texts Are
    [Arguments]    ${css}    @{expected}
    ${texts}=    Execute Javascript
    ...    return ${FOPS_RESOLVE_ALL}(arguments[0], null).map(function (e) { return (e.textContent || '').replace(/\\s+/g, ' ').trim(); });
    ...    ARGUMENTS    ${css}
    ${n}=    Get Length    ${expected}
    Length Should Be    ${texts}    ${n}
    FOR    ${text}    ${want}    IN ZIP    ${texts}    ${expected}
        IF    $want.startswith('^')
            Should Match Regexp    ${text}    ${want}
        ELSE
            Should Be Equal    ${text}    ${want}
        END
    END

Fops Is Shown
    [Arguments]    ${target}
    ${shown}=    Execute Javascript    return ${FOPS_SHOWN}(${FOPS_RESOLVE}(arguments[0]));    ARGUMENTS    ${target}
    RETURN    ${shown}

Fops Should Be Shown
    [Arguments]    ${target}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Shown Now    ${target}

Fops Shown Now
    [Arguments]    ${target}
    ${shown}=    Fops Is Shown    ${target}
    Should Be True    ${shown}    ${target} is not shown.

Fops Should Be Hidden
    [Documentation]    toBeHidden: not shown, or not there at all.
    [Arguments]    ${target}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Hidden Now    ${target}

Fops Hidden Now
    [Arguments]    ${target}
    ${shown}=    Fops Is Shown    ${target}
    Should Not Be True    ${shown}    ${target} is still shown.

Fops Count
    [Documentation]    How many elements match ${css} (in ${within} when given; "coa:N css" for COA N's card).
    [Arguments]    ${css}    ${within}=${NONE}
    ${n}=    Execute Javascript    return ${FOPS_RESOLVE_ALL}(arguments[0], arguments[1]).length;    ARGUMENTS    ${css}    ${within}
    RETURN    ${n}

Fops Count Should Be
    [Arguments]    ${css}    ${count}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Count Is    ${css}    ${count}    ${within}

Fops Count Is
    [Arguments]    ${css}    ${count}    ${within}=${NONE}
    ${n}=    Fops Count    ${css}    ${within}
    Should Be Equal As Integers    ${n}    ${count}    ${css}: ${n}, not ${count}.

Fops Attribute Should Be
    [Arguments]    ${target}    ${attribute}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Attribute Is    ${target}    ${attribute}    ${expected}

Fops Attribute Is
    [Arguments]    ${target}    ${attribute}    ${expected}
    ${value}=    Execute Javascript
    ...    const el = ${FOPS_RESOLVE}(arguments[0]); return el ? el.getAttribute(arguments[1]) : null;
    ...    ARGUMENTS    ${target}    ${attribute}
    Should Be Equal    ${value}    ${expected}    ${target} ${attribute}: ${value}, not ${expected}.

Fops Attribute Should Match
    [Arguments]    ${target}    ${attribute}    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Attribute Matches    ${target}    ${attribute}    ${pattern}

Fops Attribute Matches
    [Arguments]    ${target}    ${attribute}    ${pattern}
    ${value}=    Execute Javascript
    ...    const el = ${FOPS_RESOLVE}(arguments[0]); return el ? el.getAttribute(arguments[1]) : null;
    ...    ARGUMENTS    ${target}    ${attribute}
    Should Not Be Equal    ${value}    ${None}    ${target} has no ${attribute}.
    Should Match Regexp    ${value}    ${pattern}

Fops Value Should Be
    [Documentation]    toHaveValue on a field (an element or a target).
    [Arguments]    ${target}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Value Is    ${target}    ${expected}

Fops Value Is
    [Arguments]    ${target}    ${expected}
    ${value}=    Execute Javascript
    ...    const el = ${FOPS_RESOLVE}(arguments[0]); return el ? el.value : null;
    ...    ARGUMENTS    ${target}
    Should Be Equal    ${value}    ${expected}

Fops Should Be Enabled
    [Arguments]    ${target}    ${enabled}=${True}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Enabled Is    ${target}    ${enabled}

Fops Enabled Is
    [Arguments]    ${target}    ${enabled}
    ${off}=    Execute Javascript
    ...    const el = ${FOPS_RESOLVE}(arguments[0]); if (!el) return null; return el.disabled === true || el.getAttribute('aria-disabled') === 'true';
    ...    ARGUMENTS    ${target}
    Should Not Be Equal    ${off}    ${None}    Nothing matches ${target}.
    IF    ${enabled}
        Should Not Be True    ${off}    ${target} is disabled.
    ELSE
        Should Be True    ${off}    ${target} is enabled.
    END

Scope Should Show Text
    [Documentation]    getByText('…') is visible: something shown in ${scope} (CSS, element or "coa:N") has the text in its
    ...                own shown text.
    [Arguments]    ${scope}    ${text}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Scope Shows Text    ${scope}    ${text}    ${False}

Scope Should Not Show Text
    [Documentation]    getByText(…) has count 0 (shown or not): nothing in ${scope} has the text (regex=${True}: matches the
    ...                regex).
    [Arguments]    ${scope}    ${text}    ${regex}=${False}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Scope Lacks Text    ${scope}    ${text}    ${regex}

Scope Shows Text
    [Documentation]    Matches an element's shown text, in its own letter case when CSS only uppercases it (as Playwright's
    ...                getByText: "Planned moves · 1" shows as PLANNED MOVES · 1). Hidden text (a closed details) never counts.
    [Arguments]    ${scope}    ${text}    ${regex}
    ${hit}=    Execute Javascript
    ...    const root = ${FOPS_RESOLVE}(arguments[0]); const shown = ${FOPS_SHOWN};
    ...    const want = arguments[1]; const re = arguments[2] ? new RegExp(want) : null;
    ...    if (!root) return false;
    ...    return [root, ...root.querySelectorAll('*')].some(function (el) { if (!shown(el)) return false; const norm = function (x) { return (x || '').replace(/\\s+/g, ' ').trim(); }; const it = norm(el.innerText), tc = norm(el.textContent); const t = it.toUpperCase() === tc.toUpperCase() ? tc : it; return re ? re.test(t) : t.includes(want); });
    ...    ARGUMENTS    ${scope}    ${text}    ${regex}
    Should Be True    ${hit}    Nothing shown in ${scope} has the text ${text}.

Scope Lacks Text
    [Arguments]    ${scope}    ${text}    ${regex}
    ${hit}=    Execute Javascript
    ...    const root = ${FOPS_RESOLVE}(arguments[0]); const want = arguments[1]; const re = arguments[2] ? new RegExp(want) : null;
    ...    if (!root) return false;
    ...    return [root, ...root.querySelectorAll('*')].some(function (el) { const t = (el.textContent || '').replace(/\\s+/g, ' ').trim(); return re ? re.test(t) : t.includes(want); });
    ...    ARGUMENTS    ${scope}    ${text}    ${regex}
    Should Not Be True    ${hit}    ${scope} still has the text ${text}.

Exact Text Count
    [Documentation]    getByText('…', {exact: true}).count(): the innermost elements in ${scope} whose text is exactly ${text}.
    [Arguments]    ${scope}    ${text}
    ${n}=    Execute Javascript
    ...    const root = ${FOPS_RESOLVE}(arguments[0]); const want = arguments[1]; if (!root) return 0;
    ...    const norm = function (e) { return (e.textContent || '').replace(/\\s+/g, ' ').trim(); };
    ...    return [...root.querySelectorAll('*')].filter(function (el) { return norm(el) === want && ![...el.children].some(function (c) { return norm(c) === want; }); }).length;
    ...    ARGUMENTS    ${scope}    ${text}
    RETURN    ${n}

Scope Should Not Show Visible Text
    [Documentation]    getByText(…) is hidden: nothing shown in ${scope} has the text (regex=${True}: matches the regex);
    ...                it may be there unshown (a closed fold) or gone.
    [Arguments]    ${scope}    ${text}    ${regex}=${False}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Scope Hides Text    ${scope}    ${text}    ${regex}

Scope Hides Text
    [Arguments]    ${scope}    ${text}    ${regex}
    ${shown}=    Run Keyword And Return Status    Scope Shows Text    ${scope}    ${text}    ${regex}
    Should Not Be True    ${shown}    ${scope} still shows ${text}.

Fops Child
    [Documentation]    The first element matching ${css} inside an element (waits for it).
    [Arguments]    ${element}    ${css}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Child Now    ${element}    ${css}
    RETURN    ${el}

Fops Child Now
    [Arguments]    ${element}    ${css}
    ${el}=    Execute Javascript    return arguments[0].querySelector(arguments[1]);    ARGUMENTS    ${element}    ${css}
    Should Not Be Equal    ${el}    ${None}    Nothing matches ${css} in the element.
    RETURN    ${el}

Fops Parent
    [Documentation]    locator('xpath=..'): the target's parent element.
    [Arguments]    ${target}
    ${el}=    Fops Element    ${target}
    ${parent}=    Execute Javascript    return arguments[0].parentElement;    ARGUMENTS    ${el}
    RETURN    ${parent}

Fops Item With Text Should Contain
    [Documentation]    locator(css).filter({hasText}) toContainText: the first element matching ${css} whose text has ${has}
    ...                also has ${expected}.
    [Arguments]    ${css}    ${has}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Item With Text Contains    ${css}    ${has}    ${expected}

Fops Item With Text Contains
    [Arguments]    ${css}    ${has}    ${expected}
    ${text}=    Execute Javascript
    ...    const norm = function (e) { return (e.textContent || '').replace(/\\s+/g, ' ').trim(); };
    ...    const want = arguments[1]; const hit = ${FOPS_RESOLVE_ALL}(arguments[0], null).find(function (e) { return norm(e).includes(want); });
    ...    return hit ? norm(hit) : null;
    ...    ARGUMENTS    ${css}    ${has}
    Should Not Be Equal    ${text}    ${None}    No ${css} has the text ${has}.
    Should Contain    ${text}    ${expected}

Fops Item With Text
    [Documentation]    The first element matching ${css} whose text has ${has} (waits for it).
    [Arguments]    ${css}    ${has}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Item With Text Now    ${css}    ${has}
    RETURN    ${el}

Fops Item With Text Now
    [Arguments]    ${css}    ${has}
    ${el}=    Execute Javascript
    ...    const want = arguments[1];
    ...    return ${FOPS_RESOLVE_ALL}(arguments[0], null).find(function (e) { return (e.textContent || '').replace(/\\s+/g, ' ').includes(want); }) || null;
    ...    ARGUMENTS    ${css}    ${has}
    Should Not Be Equal    ${el}    ${None}    No ${css} has the text ${has}.
    RETURN    ${el}

Fops Nth Text Should Be
    [Documentation]    locator(css).nth(i) toHaveText (an index of -1 is the last).
    [Arguments]    ${css}    ${index}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Nth Text Is    ${css}    ${index}    ${expected}    ${False}

Fops Nth Text Should Match
    [Arguments]    ${css}    ${index}    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Nth Text Is    ${css}    ${index}    ${pattern}    ${True}

Fops Nth Text Is
    [Arguments]    ${css}    ${index}    ${expected}    ${regex}
    ${text}=    Execute Javascript
    ...    const all = ${FOPS_RESOLVE_ALL}(arguments[0], null); const i = Number(arguments[1]);
    ...    const el = i < 0 ? all[all.length + i] : all[i];
    ...    return el ? (el.textContent || '').replace(/\\s+/g, ' ').trim() : null;
    ...    ARGUMENTS    ${css}    ${index}
    Should Not Be Equal    ${text}    ${None}    No ${css} number ${index}.
    IF    ${regex}
        Should Match Regexp    ${text}    ${expected}
    ELSE
        Should Be Equal    ${text}    ${expected}
    END

Fops Count Matching Should Be
    [Documentation]    locator(css, {hasText: /…/}) toHaveCount: the elements matching ${css} whose text matches ${pattern}.
    [Arguments]    ${css}    ${pattern}    ${count}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Count Matching Is    ${css}    ${pattern}    ${count}

Fops Count Matching Is
    [Arguments]    ${css}    ${pattern}    ${count}
    ${n}=    Execute Javascript
    ...    const re = new RegExp(arguments[1]);
    ...    return ${FOPS_RESOLVE_ALL}(arguments[0], null).filter(function (e) { return re.test((e.textContent || '').replace(/\\s+/g, ' ').trim()); }).length;
    ...    ARGUMENTS    ${css}    ${pattern}
    Should Be Equal As Integers    ${n}    ${count}

Fops Accessible Name Should Match
    [Documentation]    toHaveAccessibleName(/…/), read from aria-label, else aria-labelledby, else the text.
    [Arguments]    ${target}    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Accessible Name Matches    ${target}    ${pattern}

Fops Accessible Name Matches
    [Arguments]    ${target}    ${pattern}
    ${name}=    Execute Javascript
    ...    const el = ${FOPS_RESOLVE}(arguments[0]); if (!el) return null;
    ...    const norm = function (s) { return (s || '').replace(/\\s+/g, ' ').trim(); };
    ...    if (el.getAttribute('aria-label')) return norm(el.getAttribute('aria-label'));
    ...    const ids = el.getAttribute('aria-labelledby');
    ...    if (ids) return norm(ids.split(/\\s+/).map(function (id) { const n = document.getElementById(id); return n ? n.textContent : ''; }).join(' '));
    ...    return norm(el.textContent);
    ...    ARGUMENTS    ${target}
    Should Not Be Equal    ${name}    ${None}    Nothing matches ${target}.
    Should Match Regexp    ${name}    ${pattern}

Role Should Be Gone
    [Documentation]    toHaveCount(0) on a role query.
    [Arguments]    ${role}    ${name}    ${within}=${NONE}    ${exact}=${False}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Role Count Is    ${role}    ${name}    0    ${within}    ${exact}

Role Count Is
    [Arguments]    ${role}    ${name}    ${count}    ${within}=${NONE}    ${exact}=${False}
    ${n}=    Count Role Elements    ${role}    ${name}    exact=${exact}    within=${within}
    Should Be Equal As Integers    ${n}    ${count}    ${role} "${name}": ${n}, not ${count}.

Fops Top Of
    [Documentation]    The target's top on screen, rounded (None when there is no such element).
    [Arguments]    ${target}
    ${top}=    Execute Javascript
    ...    const el = ${FOPS_RESOLVE}(arguments[0]); return el ? Math.round(el.getBoundingClientRect().top) : null;
    ...    ARGUMENTS    ${target}
    RETURN    ${top}

# ==============================================================================
# Actions
# ==============================================================================
Fops Click
    [Documentation]    Scrolls the target to the middle and clicks it.
    [Arguments]    ${target}    ${timeout}=15s
    ${el}=    Fops Element    ${target}    ${timeout}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${el}
    Click Element    ${el}

Fill Field
    [Documentation]    As Playwright's fill on a field element: empties it and types the text.
    [Arguments]    ${field}    ${text}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${field}
    Click Element    ${field}
    Press Keys    ${field}    CTRL+a    BACKSPACE
    # A number box can keep its value through select-all and Backspace: emptied by script then (typing would append).
    ${left}=    Execute Javascript    return arguments[0].value;    ARGUMENTS    ${field}
    IF    $left    Fill By Script    ${field}    ${EMPTY}
    IF    $text != ''    Input Text    ${field}    ${text}    clear=${False}

Fill By Script
    [Documentation]    Sets a long text (a pasted order) in a field at once and sends input and change.
    [Arguments]    ${field}    ${text}
    Execute Javascript
    ...    const el = arguments[0]; const proto = el.tagName === 'TEXTAREA' ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
    ...    Object.getOwnPropertyDescriptor(proto, 'value').set.call(el, arguments[1]);
    ...    el.dispatchEvent(new Event('input', {bubbles: true})); el.dispatchEvent(new Event('change', {bubbles: true}));
    ...    ARGUMENTS    ${field}    ${text}

Fops Select Option Containing
    [Documentation]    selectOption by the value of the first option whose text contains ${text}.
    [Arguments]    ${select}    ${text}
    ${value}=    Execute Javascript
    ...    const want = arguments[1]; const hit = [...arguments[0].options].find(function (x) { return x.textContent.includes(want); });
    ...    return hit ? hit.value : null;
    ...    ARGUMENTS    ${select}    ${text}
    Should Not Be Equal    ${value}    ${None}    No option with ${text}.
    Select From List By Value    ${select}    ${value}

Fops Switch Section
    [Documentation]    One press to work as another staff section (Switch to G-2 on Red, G-3 on Maneuver), in ${within}.
    [Arguments]    ${section}    ${within}=${FOPS_PANEL}
    Click Role Element    button    Switch to ${section}    within=${within}

Fops Fill Move
    [Documentation]    Add a move as G-3: TEST Battalion 1/1 to Langsa, the reason when given. Returns the Add a move card.
    [Arguments]    ${why}=${NONE}
    ${mv}=    Fops Element    ${FOPS_PANEL} [data-slot="fops-add-move"]
    Fops Switch Section    G-3    within=${mv}
    Fill Role Element    combobox    /^Unit/    Battalion 1/1    within=${mv}
    Click Role Element    option    /TEST Battalion 1\\/1/    within=${mv}
    Fill Role Element    combobox    /^To/    Langsa    within=${mv}
    Click Role Element    option    /Langsa/    within=${mv}
    IF    $why is not None
        ${box}=    Labelled Control    ${mv}    Why
        Fill Field    ${box}    ${why}
    END
    RETURN    ${mv}

Fops Add Move
    [Documentation]    Fops Fill Move, then Add move: "Added to the timeline." Returns the Add a move card.
    [Arguments]    ${why}=${NONE}
    ${mv}=    Fops Fill Move    ${why}
    Click Role Element    button    Add move    within=${mv}
    Fops Text Should Contain    ${FOPS_PANEL} [data-slot="fops-add-move-done"]    Added to the timeline.
    RETURN    ${mv}

Fops Add Enemy Form
    [Documentation]    The Add enemy form on Red (as G-2); on a phone (or below ${sheet_below} px) its "＋ Add enemy" press
    ...                opens it first.
    [Arguments]    ${sheet_below}=${641}
    ${narrow}=    Execute Javascript    return window.innerWidth < ${sheet_below};
    IF    ${narrow}    Click Role Element    button    ＋ Add enemy    within=${FOPS_PANEL}
    ${form}=    Fops Element    ${FOPS_PANEL} [data-slot="fops-add-enemy"]
    Fops Should Be Shown    ${form}
    RETURN    ${form}

Fops Pick Enemy Type
    [Documentation]    Types in What is it? and picks the suggestion.
    [Arguments]    ${form}    ${typed}    ${option}
    Fill Role Element    combobox    What is it?    ${typed}    within=${form}
    ${list}=    Wait For Role Element    listbox    What is it? suggestions    within=${form}
    Click Role Element    option    ${option}    within=${list}

Fops Pick Red On Timeline
    [Documentation]    Picks the Red force on GLADM's timeline (its ◆ mark), as a planner does on any step.
    Wait Until Page Contains Element    css:[data-slot="plan-lane-mark"][aria-label^="Red · "]    timeout=15s
    Execute Javascript
    ...    document.querySelector('[data-slot="plan-lane-mark"][aria-label^="Red · "]').dispatchEvent(new MouseEvent('click', {bubbles: true}));

Fops Run COA
    [Documentation]    Run: Plan the deliveries for COA ${coa} (mock only: a solve is a server-side record).
    [Arguments]    ${coa}=${EMPTY}
    Click Role Element    button    /^Plan the deliveries for COA ${coa}/    within=${FOPS_PANEL}

Fops Save Plan As
    [Documentation]    savePlan (mock only): the plan tools' Save, the plan's name, Save; the dialog closes.
    [Arguments]    ${name}
    ${tools}=    Fops Plan Tools
    Click Role Element    button    Save    within=${tools}
    ${dialog}=    Wait For Role Element    dialog    Save the plan
    Fill Role Element    textbox    Name    ${name}    within=${dialog}
    Click Role Element    button    Save    within=${dialog}
    Role Should Be Gone    dialog    Save the plan
    Close Fops Plan Tools

Fops Start New Plan
    [Documentation]    Start a new plan (mock only): its name, the LogC2 operation when given; "Saved as <name>".
    [Arguments]    ${name}    ${operation}=${NONE}
    ${bar}=    Fops Plan Bar
    Click Role Element    button    Start a new plan    within=${bar}
    ${dialog}=    Wait For Role Element    dialog    New plan
    IF    $operation is not None
        ${op}=    Labelled Control    ${dialog}    Operation
        Fops Select Option Containing    ${op}    ${operation}
    END
    Fill Role Element    textbox    Name    ${name}    within=${dialog}
    Click Role Element    button    Start the plan    within=${dialog}
    Scope Should Show Text    body    Saved as ${name}

Fops Sign In As
    [Documentation]    signInAs (mock only): the mock API answers as this person from now on; with focus, the page reads the
    ...                server again (as coming back to the window).
    [Arguments]    ${name}    ${roles}    ${focus}=${True}
    Execute Javascript
    ...    localStorage.setItem('gladm.mock.futureOps.actor', arguments[0]);
    ...    localStorage.setItem('gladm.mock.roles', arguments[1]);
    ...    if (arguments[2]) window.dispatchEvent(new Event('focus'));
    ...    ARGUMENTS    ${name}    ${roles}    ${focus}

Fops DTG Plus Hours
    [Documentation]    A DTG (DDHHMMZ MON YY) moved by ${hours} hours (the specs' toDtg(fromDtg(…) ± …)).
    [Arguments]    ${dtg}    ${hours}
    ${out}=    Evaluate
    ...    (datetime.datetime.strptime($dtg.upper(), '%d%H%MZ %b %y') + datetime.timedelta(hours=float($hours))).strftime('%d%H%MZ %b %y').upper()
    ...    modules=datetime
    RETURN    ${out}

Fops Results Figures
    [Documentation]    The figures on Results (the specs' texts()): lines (verdict, short classes, failing items, force
    ...                closure and its short pairs; with ${headline_lines} also "label: value" for each headline), each
    ...                without its glyph and with ". Every other class: …" and the end stop taken off; headline
    ...                [[label, value]]; classes (each class row's share); joined (the screen's lines, new lines between).
    [Arguments]    ${arrows}=${False}    ${headline_lines}=${False}
    ${figures}=    Execute Javascript
    ...    const arrows = arguments[0]; const withHeadline = arguments[1];
    ...    const p = document.querySelector('${FOPS_PANEL}');
    ...    const plain = function (t) { let s = t || ''; if (arrows) s = s.replace(/≥/g, '>=').replace(/→/g, '->'); return s.replace(/\\s+/g, ' ').trim(); };
    ...    const texts = function (id) { return [...p.querySelectorAll('[data-testid="' + id + '"]')].map(function (e) { return plain(e.innerText).replace(/^[✕!✓i•] /, ''); }).filter(Boolean); };
    ...    const screen = [].concat(texts('fops-verdict'), texts('fops-short-classes').flatMap(function (t) { return t.split(' · '); }), texts('fops-failing-item'), texts('fops-closure'), texts('fops-closure-short'));
    ...    const headline = [...p.querySelectorAll('[data-testid="fops-headline"]')].map(function (h) { const k = h.querySelector('.k'); const b = h.querySelector('.big'); return [plain(k ? k.textContent : ''), plain(b ? b.textContent : '')]; });
    ...    const all = withHeadline ? screen.concat(headline.map(function (h) { return h[0] + ': ' + h[1]; })) : screen;
    ...    const lines = all.map(function (t) { return t.replace(/\\. Every other class: .*$/, '').replace(/\\.$/, ''); });
    ...    const classes = texts('fops-class-row').map(function (t) { return (/^(.+?) ([\\d.]+%|—)/.exec(t) || [])[2]; }).filter(Boolean);
    ...    return {lines: lines, headline: headline, classes: classes, joined: all.join('\\n')};
    ...    ARGUMENTS    ${arrows}    ${headline_lines}
    RETURN    ${figures}

Fops Captured Writes
    [Documentation]    The captured fetches with this method whose URL matches the regex.
    [Arguments]    ${method}    ${url_regex}
    ${all}=    Get Captured Fetch Requests    method=${method}
    ${hits}=    Evaluate    (lambda a, r: [f for f in a if re.search(r, f.get('url', ''))])($all, $url_regex)    modules=re
    RETURN    ${hits}

Fops Download
    [Documentation]    Presses an export button and returns {record, file}: the export's audit record (the body of the
    ...                POST /exports/record it sends first) and the file (Get Captured Download: name, base64). Mock only
    ...                (the audit record is a write); needs the runtime monitors.
    [Arguments]    ${button}
    ${before}=    Fops Captured Writes    POST    /exports/record$
    ${n}=    Get Length    ${before}
    Capture Next Download
    Click Element    ${button}
    ${file}=    Get Captured Download
    ${records}=    Wait Until Keyword Succeeds    15s    250ms    Fops More Writes Than    POST    /exports/record$    ${n}
    ${record}=    Evaluate    json.loads($records[-1]['body'])    modules=json
    ${result}=    Create Dictionary    record=${record}    file=${file}
    RETURN    ${result}

Fops More Writes Than
    [Arguments]    ${method}    ${url_regex}    ${count}
    ${hits}=    Fops Captured Writes    ${method}    ${url_regex}
    ${n}=    Get Length    ${hits}
    Should Be True    ${n} > ${count}    No new ${method} ${url_regex} yet.
    RETURN    ${hits}

Live Fops Writes Should Not Have Been Tried
    [Documentation]    Live: the page tried no Future ops write that the backstop stopped (it shows what the test did stayed
    ...                in the page). The user's own saved settings are not counted.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${all}=    Get Captured Fetch Requests
    ${tried}=    Evaluate
    ...    (lambda a: [f.get('method', '') + ' ' + f.get('url', '') for f in a if f.get('error') == 'BlockedByTest' and not re.search(r'/user/\\d+/settings', f.get('url', ''))])($all)
    ...    modules=re
    Should Be Empty    ${tried}    The page tried to write on the live site (stopped by the test's backstop): ${tried}

# ==============================================================================
# WP-06: text presses, exact text, widths and the page check
# ==============================================================================
Fops Text Element
    [Documentation]    getByText('…'): the first innermost element in ${scope} whose text (spaces collapsed) is ${text}.
    [Arguments]    ${scope}    ${text}
    ${el}=    Execute Javascript
    ...    const root = ${FOPS_RESOLVE}(arguments[0]); const want = arguments[1]; if (!root) return null;
    ...    const norm = function (e) { return (e.textContent || '').replace(/\\s+/g, ' ').trim(); };
    ...    return [...root.querySelectorAll('*')].find(function (el) { return norm(el) === want && ![...el.children].some(function (c) { return norm(c) === want; }); }) || null;
    ...    ARGUMENTS    ${scope}    ${text}
    Should Not Be Equal    ${el}    ${None}    Nothing in ${scope} has the text ${text}.
    RETURN    ${el}

Fops Click Text
    [Documentation]    getByText('…').first().click(): a fold's summary (Advanced settings, Details, How we got this) or a
    ...                choice by its words.
    [Arguments]    ${scope}    ${text}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Text Element    ${scope}    ${text}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${el}
    Click Element    ${el}

Exact Text Should Be Shown
    [Documentation]    getByText('…', {exact: true}) is visible: an innermost element in ${scope} with exactly that text is shown.
    [Arguments]    ${scope}    ${text}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Exact Text Shown Now    ${scope}    ${text}

Exact Text Shown Now
    [Arguments]    ${scope}    ${text}
    ${hit}=    Execute Javascript
    ...    const root = ${FOPS_RESOLVE}(arguments[0]); const want = arguments[1]; const shown = ${FOPS_SHOWN}; if (!root) return false;
    ...    const norm = function (e) { return (e.textContent || '').replace(/\\s+/g, ' ').trim(); };
    ...    return [...root.querySelectorAll('*')].some(function (el) { return norm(el) === want && shown(el) && ![...el.children].some(function (c) { return norm(c) === want; }); });
    ...    ARGUMENTS    ${scope}    ${text}
    Should Be True    ${hit}    Nothing shown in ${scope} has exactly the text ${text}.

Fops Width Of
    [Documentation]    The target's width on screen, rounded (0 when there is none).
    [Arguments]    ${target}
    ${w}=    Execute Javascript
    ...    const el = ${FOPS_RESOLVE}(arguments[0]); return el ? Math.round(el.getBoundingClientRect().width) : 0;
    ...    ARGUMENTS    ${target}
    RETURN    ${w}

Fops Width Should Be
    [Arguments]    ${target}    ${width}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Width Is    ${target}    ${width}

Fops Width Is
    [Arguments]    ${target}    ${width}
    ${w}=    Fops Width Of    ${target}
    Should Be Equal As Integers    ${w}    ${width}    ${target} is ${w}px wide, not ${width}px.

Fops Width Should Exceed
    [Arguments]    ${target}    ${width}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Fops Width Exceeds    ${target}    ${width}

Fops Width Exceeds
    [Arguments]    ${target}    ${width}
    ${w}=    Fops Width Of    ${target}
    Should Be True    ${w} > ${width}    ${target} is ${w}px wide, not more than ${width}px.

Fops Page Checked
    [Documentation]    The specs' checked(page): axe (WCAG 2.1 AA) on main, and nothing scrolls sideways.
    Run Accessibility Audit    include_selector=main
    Fops No Sideways Scroll    0

Fops New Plan Dialog
    [Documentation]    newPlanDialog: the plan tools' Start a new plan; returns the New plan dialog (nothing is started).
    ${bar}=    Fops Plan Bar
    Click Role Element    button    Start a new plan    within=${bar}
    ${dialog}=    Wait For Role Element    dialog    New plan
    RETURN    ${dialog}

# ==============================================================================
# WP-06: GLADM's map in Future ops (window.__gladmMaps: open with page_js=${FOPS_MAPS_HOOK_JS})
# ==============================================================================
Show Fops Map
    [Documentation]    scrollIntoViewIfNeeded on the map.
    Execute Javascript
    ...    const m = document.querySelector('${FOPS_MAP}'); if (m) m.scrollIntoView({block: 'nearest', inline: 'nearest'});

Fops Map Loaded
    ${loaded}=    Execute Javascript    const m = (window.__gladmMaps || []).slice(-1)[0]; return !!(m && m.__loaded);
    Should Be True    ${loaded}    GLADM's map has not loaded yet.

Fops Map Settled
    [Documentation]    The map has loaded and drawn once more (idle after a repaint), so what is read from it holds.
    Wait Until Keyword Succeeds    60s    250ms    Fops Map Loaded
    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1]; const m = window.__gladmMaps.slice(-1)[0];
    ...    m.once('idle', function () { done(true); }); m.triggerRepaint();

Fops Map Point
    [Documentation]    mapPoint: a point on the map's canvas (page pixels, {x, y, label}): 'ground' (open ground, no FOPS
    ...                symbol within 28 px), 'unit' (a unit's symbol) or 'place' (a place's symbol with no unit near it).
    ...                Only points the canvas itself is on top of.
    [Arguments]    ${what}
    Sleep    600ms
    Fops Map Settled
    ${at}=    Execute Javascript
    ...    const kind = arguments[0]; const map = (window.__gladmMaps || []).slice(-1)[0]; if (!map) return null;
    ...    const canvas = map.getCanvas(); const r = canvas.getBoundingClientRect();
    ...    const onTop = function (x, y) { return document.elementFromPoint(r.left + x, r.top + y) === canvas; };
    ...    const fops = function (x, y, d) { d = d || 28; return map.queryRenderedFeatures([[x - d, y - d], [x + d, y + d]]).filter(function (f) { return /^fops-(units|red|locations|events|assets|handles|drawings)(-|$)/.test(f.layer.id); }); };
    ...    if (kind === 'ground') { for (const fy of [0.55, 0.45, 0.65, 0.35, 0.75]) { for (const fx of [0.5, 0.4, 0.6, 0.3, 0.7, 0.2, 0.8]) { const x = r.width * fx; const y = r.height * fy; if (onTop(x, y) && !fops(x, y).length) return {x: r.left + x, y: r.top + y, label: ''}; } } return null; }
    ...    const layer = kind === 'unit' ? 'fops-units' : 'fops-locations';
    ...    for (const f of map.queryRenderedFeatures(undefined, {layers: [layer]})) { const p = map.project(f.geometry.coordinates);
    ...    if (p.x < 20 || p.y < 20 || p.x > r.width - 20 || p.y > r.height - 20 || !onTop(p.x, p.y)) continue;
    ...    if (kind === 'place' && fops(p.x, p.y, 30).some(function (g) { return g.layer.id.startsWith('fops-units'); })) continue;
    ...    return {x: r.left + p.x, y: r.top + p.y, label: String(f.properties.label || f.properties.name || '')}; }
    ...    return null;
    ...    ARGUMENTS    ${what}
    Should Not Be Equal    ${at}    ${None}    No ${what} on the map.
    RETURN    ${at}

# ==============================================================================
# WP-06: GLADM's native Future ops pages (the future-ops*.spec.ts files: the site switch off, plan 501 on the mock)
# ==============================================================================
Open Native Future Ops
    [Documentation]    Opens GLADM's native Future ops at a size set on desktop Chromium (no touch). Mock: ${roles} through
    ...                the mock's role seed (Kip's planner left as config.js has it: off). Live: the account's own roles;
    ...                Future ops writes blocked. Goes to ${path}. as_role_login: on the local stack, sign in as the demo login
    ...                of ${roles} (Local Login For Roles), as the mock's role seed does.
    [Arguments]    ${width}    ${height}    ${path}    ${roles}=${FOPS_S4}    ${runtime_monitors}=${False}    ${as_role_login}=${False}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    roles=${roles}    runtime_monitors=${runtime_monitors}
    ELSE
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    runtime_monitors=${True}
        ...    roles=${roles}    as_role_login=${as_role_login}
        Block App Writes    ${FOPS_WRITES}
    END
    Goto E2E App    ${path}
    Skip If Live Page Denied    Future ops

Native Future Ops Should Show
    [Documentation]    A native Future ops heading (level ${level}, exactly ${title}) shows. Live: skips when the site runs
    ...                Kip's planner at Future ops instead (apps.fops.external on: the native pages are not shown).
    [Arguments]    ${level}    ${title}    ${timeout}=45s
    ${seen}=    Wait Until Keyword Succeeds    ${timeout}    500ms    Native Or Kip    ${level}    ${title}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        Skip If    $seen == 'kip'    The live site runs Kip's planner at Future ops (apps.fops.external on): GLADM's native Future ops pages are not shown.
    END
    Should Be Equal    ${seen}    native    Future ops shows Kip's planner, not the native page "${title}".

Native Or Kip
    [Arguments]    ${level}    ${title}
    ${seen}=    Execute Javascript
    ...    if (document.querySelector('${FOPS_PANEL}')) return 'kip';
    ...    const want = arguments[1];
    ...    const hit = [...document.querySelectorAll('h' + arguments[0])].some(function (h) { return h.getClientRects().length > 0 && (h.textContent || '').replace(/\\s+/g, ' ').trim() === want; });
    ...    return hit ? 'native' : null;
    ...    ARGUMENTS    ${level}    ${title}
    Should Not Be Equal    ${seen}    ${None}    No heading "${title}" yet.
    RETURN    ${seen}

Open Native Plan Step
    [Documentation]    A native plan's step page (${slug}, its heading ${title}). Mock: the practice STONE ANVIL plan (501).
    ...                Live: the first plan on the account's Future ops list (skips when there is none). Returns the plan id.
    [Arguments]    ${width}    ${height}    ${slug}    ${title}    ${roles}=${FOPS_S4}    ${runtime_monitors}=${False}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Native Future Ops    ${width}    ${height}    protected/future-ops/501/${slug}    roles=${roles}
        ...    runtime_monitors=${runtime_monitors}
        ${id}=    Set Variable    501
    ELSE
        Open Native Future Ops    ${width}    ${height}    protected/future-ops
        Native Future Ops Should Show    1    Future ops
        Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main a[href*="/protected/future-ops/"]    timeout=15s
        ${id}=    Execute Javascript
        ...    for (const a of document.querySelectorAll('main a[href]')) { const m = new URL(a.href).pathname.match(/\\/protected\\/future-ops\\/(\\d+)(\\/|$)/); if (m) return m[1]; }
        ...    return null;
        Skip If    $id is None    The live account has no Future ops plan on its list to read.
        Goto E2E App    protected/future-ops/${id}/${slug}
    END
    Native Future Ops Should Show    2    ${title}
    RETURN    ${id}

Open Native Plan Step In App
    [Documentation]    The specs' openStep: plan 501's step by its address, in the app (no reload: the mock API lives in
    ...                the page). Waits for its heading.
    [Arguments]    ${slug}    ${title}
    Execute Javascript
    ...    history.pushState({}, '', location.pathname.replace(/\\/future-ops.*$/, '/future-ops') + '/501/' + arguments[0]);
    ...    dispatchEvent(new PopStateEvent('popstate'));
    ...    ARGUMENTS    ${slug}
    Verify Role Element Visible    heading    ${title}    exact=${True}    level=${2}    timeout=45
