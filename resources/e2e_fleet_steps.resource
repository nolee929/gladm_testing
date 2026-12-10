*** Settings ***
Documentation     Fleet and War Reserve steps for the WP-07 suite (tests/e2e/e2e_fleet_war_reserve_tests.robot): MEU/ARG's
...               amphibious fleet schedule and ARG presence (/protected/naval/...), ONR's launchers on the Apps page, and
...               War Reserve (/protected/war-reserve/...). The first section reads the page as Playwright does (textContent,
...               spaces collapsed; a target is a CSS selector or an element, looked for inside ${within} when given).
...               Mock mode: the spec's roles through the mock's role seeds (gladm.mock.roles, gladm.mock.extraRoles), the
...               fleet specs' pinned today (page.clock.setFixedTime 26 Oct 2026, 1600Z) and their gladm.mock.* seeds.
...               Live mode: the account's own roles; the page's writes are blocked (Block App Writes) and a test ends with
...               Live Writes Should Not Have Been Tried. The fleet pages skip when the site has no fleet schedule
...               (GET /system/links fleetScheduleEnabled false, as on the testers' site); War Reserve skips when it does
...               not open for the account.
Library           OperatingSystem
Resource          e2e_fixtures.resource
Resource          e2e_shared_steps.resource

*** Variables ***
${G4_EXTRA}             ["MEFG4MANAGER"]
${G4_ROLES}             ["GENERALUSER","MEFG4MANAGER"]
${PLANNER_ROLES}        ["GENERALUSER","UNITSUPERVISOR"]
# Live backstops (non-GET only). Fleet: every MEU/ARG naval write (schedules, edits, what-ifs, fixes, applies, ARGs,
# presence plans and their what-ifs) and the export audit record. War Reserve: its assessments, decisions, force,
# calculations and stock sites, and the export audit record. POST /routing/distance (Delivery's legs) is a calculation
# and is let through.
${FLEET_WRITES}         /naval/|/exports/record
${WR_WRITES}            /war-reserve/|/exports/record
${APPS_WRITES}          /exports/record|/user/\\d+/settings
# page.clock.setFixedTime(new Date('2026-10-26T16:00:00Z')): Date.now() and new Date() read that moment; timers run.
${FLEET_TODAY_JS}       (function () { const fixed = Date.parse('2026-10-26T16:00:00Z'); const Real = Date;
...                     class Fixed extends Real { constructor() { if (arguments.length === 0) { super(fixed); } else { super(...arguments); } }
...                     static now() { return fixed; } } Fixed.parse = Real.parse; Fixed.UTC = Real.UTC; window.Date = Fixed; })();
# Print can't be driven: window.print notes the title it would print under, and the briefs' print frame ("Print
# preview") counts its print instead of opening the browser's dialog.
${PRINT_STUB_JS}        (function () { window.__e2ePrints = 0; window.print = function () { window.__e2ePrintedAs = document.title; window.__e2ePrints++; };
...                     const d = Object.getOwnPropertyDescriptor(HTMLIFrameElement.prototype, 'contentWindow');
...                     Object.defineProperty(HTMLIFrameElement.prototype, 'contentWindow', { configurable: true, get: function () {
...                     const w = d.get.call(this); if (w && this.title === 'Print preview') { try { w.print = function () { window.__e2ePrints++; }; } catch (e) {} }
...                     return w; } }); })();
# No save-file picker (as Firefox and Safari): Save as… downloads the file instead.
${NO_SAVE_PICKER_JS}    Object.defineProperty(window, 'showSaveFilePicker', { value: undefined, configurable: true });
${WR}                   protected/war-reserve
${WR_PRACTICE}          protected/war-reserve/steel-reserve-27
${WR_WORKSPACE}         [data-slot="wr-workspace"]
${WR_STEPS}             Steps to build a war reserve plan
${NODE_JS}              (function (t, w) { const root = (w === null || w === undefined) ? document : (typeof w === 'string' ? document.querySelector(w) : w);
...                     if (t === null || t === undefined) { return root === document ? null : root; } if (typeof t !== 'string') { return t; }
...                     return root ? root.querySelector(t) : null; })
${NODES_JS}             (function (t, w) { const root = (w === null || w === undefined) ? document : (typeof w === 'string' ? document.querySelector(w) : w);
...                     return root ? [...root.querySelectorAll(t)] : []; })
${SHOWN_JS}             (function (el) { return !!el && el.getClientRects().length > 0 && getComputedStyle(el).visibility !== 'hidden'; })
${NORM_JS}              (function (el) { return (el.textContent || '').replace(/\\s+/g, ' ').trim(); })
# getByText: the innermost elements in a scope whose text (spaces collapsed) matches: /regex/flags, exact, or (default)
# contains, case aside. Shown ones first.
${TEXT_NODES_JS}        (function (scope, text, exact) { const root = ${NODE_JS}(null, scope) || document; const norm = ${NORM_JS}; const shown = ${SHOWN_JS};
...                     const m = /^\\/(.*)\\/([a-z]*)$/.exec(text); const re = m ? new RegExp(m[1], m[2]) : null;
...                     const hit = function (el) { const t = norm(el); return re ? re.test(t) : (exact ? t === text : t.toLowerCase().includes(text.toLowerCase())); };
...                     const all = [...root.querySelectorAll('*')].filter(function (el) { return hit(el) && ![...el.children].some(hit); });
...                     return all.filter(shown).concat(all.filter(function (el) { return !shown(el); })); })

*** Keywords ***
# ==============================================================================
# Reading the page as Playwright does
# ==============================================================================
Node
    [Documentation]    The element for a target now (a CSS selector, inside ${within} when given; or an element), or None.
    [Arguments]    ${target}    ${within}=${NONE}
    ${el}=    Execute Javascript    return ${NODE_JS}(arguments[0], arguments[1]);    ARGUMENTS    ${target}    ${within}
    RETURN    ${el}

Node Element
    [Documentation]    The element for a target (waits for it).
    [Arguments]    ${target}    ${within}=${NONE}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Now    ${target}    ${within}
    RETURN    ${el}

Node Now
    [Arguments]    ${target}    ${within}=${NONE}
    ${el}=    Node    ${target}    ${within}
    Should Not Be Equal    ${el}    ${None}    Nothing matches ${target}.
    RETURN    ${el}

Node Text
    [Documentation]    The target's textContent, spaces collapsed (None when there is none).
    [Arguments]    ${target}    ${within}=${NONE}
    ${text}=    Execute Javascript
    ...    const el = ${NODE_JS}(arguments[0], arguments[1]); return el ? ${NORM_JS}(el) : null;
    ...    ARGUMENTS    ${target}    ${within}
    RETURN    ${text}

Node Should Contain
    [Documentation]    toContainText.
    [Arguments]    ${target}    ${expected}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Contains    ${target}    ${expected}    ${within}

Node Contains
    [Arguments]    ${target}    ${expected}    ${within}=${NONE}
    ${text}=    Node Text    ${target}    ${within}
    Should Not Be Equal    ${text}    ${None}    Nothing matches ${target}.
    Should Contain    ${text}    ${expected}

Node Should Not Contain
    [Documentation]    not.toContainText (also true when there is no such element).
    [Arguments]    ${target}    ${unexpected}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Lacks    ${target}    ${unexpected}    ${within}

Node Lacks
    [Arguments]    ${target}    ${unexpected}    ${within}=${NONE}
    ${text}=    Node Text    ${target}    ${within}
    IF    $text is not None    Should Not Contain    ${text}    ${unexpected}

Node Should Match
    [Documentation]    toContainText(/regex/) or toHaveText(/regex/): a regex search on the text.
    [Arguments]    ${target}    ${pattern}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Matches    ${target}    ${pattern}    ${within}

Node Matches
    [Arguments]    ${target}    ${pattern}    ${within}=${NONE}
    ${text}=    Node Text    ${target}    ${within}
    Should Not Be Equal    ${text}    ${None}    Nothing matches ${target}.
    Should Match Regexp    ${text}    ${pattern}

Node Text Should Be
    [Documentation]    toHaveText('…').
    [Arguments]    ${target}    ${expected}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Text Is    ${target}    ${expected}    ${within}

Node Text Is
    [Arguments]    ${target}    ${expected}    ${within}=${NONE}
    ${text}=    Node Text    ${target}    ${within}
    Should Be Equal    ${text}    ${expected}

Node Count
    [Arguments]    ${css}    ${within}=${NONE}
    ${n}=    Execute Javascript    return ${NODES_JS}(arguments[0], arguments[1]).length;    ARGUMENTS    ${css}    ${within}
    RETURN    ${n}

Node Count Should Be
    [Documentation]    toHaveCount on CSS (attached elements; ':scope > li' counts direct children of ${within}).
    [Arguments]    ${css}    ${count}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Count Is    ${css}    ${count}    ${within}

Node Count Is
    [Arguments]    ${css}    ${count}    ${within}=${NONE}
    ${n}=    Node Count    ${css}    ${within}
    Should Be Equal As Integers    ${n}    ${count}    ${css} matches ${n}, not ${count}.

Node Is Shown
    [Arguments]    ${target}    ${within}=${NONE}
    ${shown}=    Execute Javascript    return ${SHOWN_JS}(${NODE_JS}(arguments[0], arguments[1]));    ARGUMENTS    ${target}    ${within}
    RETURN    ${shown}

Node Should Be Shown
    [Arguments]    ${target}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Shown Now    ${target}    ${within}

Node Shown Now
    [Arguments]    ${target}    ${within}=${NONE}
    ${shown}=    Node Is Shown    ${target}    ${within}
    Should Be True    ${shown}    ${target} is not shown.

Node Should Be Hidden
    [Documentation]    toBeHidden: not shown, or not there.
    [Arguments]    ${target}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Hidden Now    ${target}    ${within}

Node Hidden Now
    [Arguments]    ${target}    ${within}=${NONE}
    ${shown}=    Node Is Shown    ${target}    ${within}
    Should Not Be True    ${shown}    ${target} is still shown.

Node Attribute Should Be
    [Arguments]    ${target}    ${attribute}    ${expected}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Attribute Is    ${target}    ${attribute}    ${expected}    ${within}

Node Attribute Is
    [Arguments]    ${target}    ${attribute}    ${expected}    ${within}=${NONE}
    ${value}=    Execute Javascript
    ...    const el = ${NODE_JS}(arguments[0], arguments[1]); return el ? el.getAttribute(arguments[2]) : '__none__';
    ...    ARGUMENTS    ${target}    ${within}    ${attribute}
    Should Be Equal    ${value}    ${expected}    ${target} has ${attribute}="${value}", not "${expected}".

Node Attribute Should Match
    [Arguments]    ${target}    ${attribute}    ${pattern}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Attribute Matches    ${target}    ${attribute}    ${pattern}    ${within}

Node Attribute Matches
    [Arguments]    ${target}    ${attribute}    ${pattern}    ${within}=${NONE}
    ${value}=    Execute Javascript
    ...    const el = ${NODE_JS}(arguments[0], arguments[1]); return el ? el.getAttribute(arguments[2]) : null;
    ...    ARGUMENTS    ${target}    ${within}    ${attribute}
    Should Not Be Equal    ${value}    ${None}    ${target} has no ${attribute}.
    Should Match Regexp    ${value}    ${pattern}

Node Should Be Disabled
    [Arguments]    ${target}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Disabled Is    ${target}    ${True}    ${within}

Node Should Be Enabled
    [Arguments]    ${target}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Disabled Is    ${target}    ${False}    ${within}

Node Disabled Is
    [Arguments]    ${target}    ${disabled}    ${within}=${NONE}
    ${now}=    Execute Javascript
    ...    const el = ${NODE_JS}(arguments[0], arguments[1]); if (!el) return null;
    ...    return !!el.disabled || el.getAttribute('aria-disabled') === 'true';
    ...    ARGUMENTS    ${target}    ${within}
    Should Not Be Equal    ${now}    ${None}    Nothing matches ${target}.
    Should Be Equal    ${now}    ${disabled}    ${target}: disabled is ${now}.

Node Should Be Checked
    [Documentation]    toBeChecked (checked=${False}: not.toBeChecked).
    [Arguments]    ${target}    ${within}=${NONE}    ${checked}=${True}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Checked Is    ${target}    ${checked}    ${within}

Node Checked Is
    [Arguments]    ${target}    ${checked}    ${within}=${NONE}
    ${now}=    Execute Javascript
    ...    const el = ${NODE_JS}(arguments[0], arguments[1]); if (!el) return null;
    ...    return el.checked === true || el.getAttribute('aria-checked') === 'true';
    ...    ARGUMENTS    ${target}    ${within}
    Should Not Be Equal    ${now}    ${None}    Nothing matches ${target}.
    Should Be Equal    ${now}    ${checked}    ${target}: checked is ${now}.

Click Node
    [Documentation]    Scrolls the target into view and clicks it.
    [Arguments]    ${target}    ${within}=${NONE}    ${timeout}=15s
    ${el}=    Node Element    ${target}    ${within}    ${timeout}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${el}
    Click Element    ${el}

Node With Text
    [Documentation]    getByText('…').first() in ${scope} (CSS or element; None: the page): /regex/flags, exact, or contains.
    [Arguments]    ${scope}    ${text}    ${exact}=${False}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Node With Text Now    ${scope}    ${text}    ${exact}
    RETURN    ${el}

Node With Text Now
    [Arguments]    ${scope}    ${text}    ${exact}=${False}
    ${els}=    Execute Javascript    return ${TEXT_NODES_JS}(arguments[0], arguments[1], arguments[2]);
    ...    ARGUMENTS    ${scope}    ${text}    ${exact}
    Should Not Be Empty    ${els}    Nothing in ${scope} has the text ${text}.
    RETURN    ${els}[0]

Node Text Should Be Shown
    [Documentation]    getByText('…') is visible.
    [Arguments]    ${scope}    ${text}    ${exact}=${False}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Text Shown Now    ${scope}    ${text}    ${exact}

Node Text Shown Now
    [Arguments]    ${scope}    ${text}    ${exact}=${False}
    ${shown}=    Execute Javascript
    ...    const shown = ${SHOWN_JS}; return ${TEXT_NODES_JS}(arguments[0], arguments[1], arguments[2]).some(shown);
    ...    ARGUMENTS    ${scope}    ${text}    ${exact}
    Should Be True    ${shown}    Nothing shown in ${scope} has the text ${text}.

Node Text Count Should Be
    [Documentation]    getByText('…') toHaveCount (innermost matches).
    [Arguments]    ${scope}    ${text}    ${count}    ${exact}=${False}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Text Count Is    ${scope}    ${text}    ${count}    ${exact}

Node Text Count Is
    [Arguments]    ${scope}    ${text}    ${count}    ${exact}=${False}
    ${n}=    Execute Javascript    return ${TEXT_NODES_JS}(arguments[0], arguments[1], arguments[2]).length;
    ...    ARGUMENTS    ${scope}    ${text}    ${exact}
    Should Be Equal As Integers    ${n}    ${count}    ${n} elements in ${scope} have the text ${text}, not ${count}.

Click Node Text
    [Documentation]    getByText('…').first().click(): a fold's summary or a choice by its words.
    [Arguments]    ${scope}    ${text}    ${exact}=${False}    ${timeout}=15s
    ${el}=    Node With Text    ${scope}    ${text}    ${exact}    ${timeout}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${el}
    Click Element    ${el}

Section With Heading
    [Documentation]    page.locator('section', {has: getByRole('heading', {name})}): the first section with that heading.
    [Arguments]    ${name}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Section With Heading Now    ${name}
    RETURN    ${el}

Section With Heading Now
    [Arguments]    ${name}
    ${el}=    Execute Javascript
    ...    return [...document.querySelectorAll('section')].find((s) => [...s.querySelectorAll('h1, h2, h3, h4, h5, h6, [role=heading]')].some((h) => (h.textContent || '').includes(arguments[0]))) || null;
    ...    ARGUMENTS    ${name}
    Should Not Be Equal    ${el}    ${None}    No section has the heading ${name}.
    RETURN    ${el}

Row With Text
    [Documentation]    getByRole('row').filter({hasText}): the first row in ${scope} whose text has ${text} (/regex/: matches).
    [Arguments]    ${scope}    ${text}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Row With Text Now    ${scope}    ${text}
    RETURN    ${el}

Row With Text Now
    [Arguments]    ${scope}    ${text}
    ${el}=    Execute Javascript
    ...    const root = ${NODE_JS}(null, arguments[0]) || document; const norm = ${NORM_JS}; const t = arguments[1];
    ...    const m = /^\\/(.*)\\/([a-z]*)$/.exec(t); const re = m ? new RegExp(m[1], m[2]) : null;
    ...    return [...root.querySelectorAll('tr, [role=row]')].find((r) => re ? re.test(norm(r)) : norm(r).includes(t)) || null;
    ...    ARGUMENTS    ${scope}    ${text}
    Should Not Be Equal    ${el}    ${None}    No row in ${scope} has ${text}.
    RETURN    ${el}

Row With Header
    [Documentation]    The row in ${scope} that has a row header (th or rowheader) whose text has ${header} (/regex/: matches).
    [Arguments]    ${scope}    ${header}    ${timeout}=15s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Row With Header Now    ${scope}    ${header}
    RETURN    ${el}

Row With Header Now
    [Arguments]    ${scope}    ${header}
    ${el}=    Execute Javascript
    ...    const root = ${NODE_JS}(null, arguments[0]) || document; const norm = ${NORM_JS}; const t = arguments[1];
    ...    const m = /^\\/(.*)\\/([a-z]*)$/.exec(t); const re = m ? new RegExp(m[1], m[2]) : null;
    ...    return [...root.querySelectorAll('tr, [role=row]')].find((r) => [...r.querySelectorAll('th, [role=rowheader]')].some((h) => re ? re.test(norm(h)) : norm(h).includes(t))) || null;
    ...    ARGUMENTS    ${scope}    ${header}
    Should Not Be Equal    ${el}    ${None}    No row in ${scope} has the row header ${header}.
    RETURN    ${el}

Toast Should Show
    [Documentation]    page.locator('[data-sonner-toast]').filter({hasText}) is visible.
    [Arguments]    ${text}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Toast Shown Now    ${text}

Toast Shown Now
    [Arguments]    ${text}
    ${hit}=    Execute Javascript
    ...    const shown = ${SHOWN_JS};
    ...    return [...document.querySelectorAll('[data-sonner-toast]')].some((t) => shown(t) && (t.textContent || '').includes(arguments[0]));
    ...    ARGUMENTS    ${text}
    Should Be True    ${hit}    No toast says ${text}.

Fill Field
    [Documentation]    locator.fill: the field's text replaced by ${text} (typed, so React sees it).
    [Arguments]    ${field}    ${text}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', inline: 'nearest'});    ARGUMENTS    ${field}
    Press Keys    ${field}    CTRL+a    BACKSPACE
    IF    $text != ''    Input Text    ${field}    ${text}    clear=${False}

Type Date
    [Documentation]    typeDate: a date typed into a date field, then Tab (the field reads typing on leaving).
    [Arguments]    ${field}    ${text}
    Fill Field    ${field}    ${text}
    Press Keys    ${field}    TAB

Select Option Containing
    [Documentation]    selectOption({label: the first option whose text has ${part}}).
    [Arguments]    ${select}    ${part}
    ${label}=    Execute Javascript
    ...    const o = [...arguments[0].options].find((x) => x.textContent.includes(arguments[1])); return o ? o.textContent.trim() : null;
    ...    ARGUMENTS    ${select}    ${part}
    Should Not Be Equal    ${label}    ${None}    No option has ${part}.
    Select From List By Label    ${select}    ${label}
    RETURN    ${label}

Select By Value Or Label
    [Documentation]    selectOption('…'): the option with that value, else that label.
    [Arguments]    ${select}    ${text}
    ${by_value}=    Run Keyword And Return Status    Select From List By Value    ${select}    ${text}
    IF    not ${by_value}    Select From List By Label    ${select}    ${text}

Audit
    [Documentation]    axeClean: WCAG 2.1 A/AA on ${scope}.
    [Arguments]    ${scope}=main
    Run Accessibility Audit    include_selector=${scope}

Location Should Match
    [Documentation]    expect(page).toHaveURL(/…/) (waits).
    [Arguments]    ${pattern}    ${timeout}=20
    Wait For Url Pattern    ${pattern}    timeout=${timeout}

Location Should Not Match
    [Arguments]    ${pattern}
    ${url}=    Get Location
    Should Not Match Regexp    ${url}    ${pattern}

Search Param
    [Documentation]    new URL(page.url()).searchParams.get(name) (None when absent).
    [Arguments]    ${name}
    ${value}=    Execute Javascript    return new URL(location.href).searchParams.get(arguments[0]);    ARGUMENTS    ${name}
    RETURN    ${value}

Search Param Should Be
    [Arguments]    ${name}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Search Param Is    ${name}    ${expected}

Search Param Is
    [Arguments]    ${name}    ${expected}
    ${value}=    Search Param    ${name}
    Should Be Equal    ${value}    ${expected}

Should Be In View
    [Documentation]    toBeInViewport (any part on screen).
    [Arguments]    ${element}    ${what}=The element    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Element Should Be In Viewport    ${element}    ${what}    full=${False}

Window Count Should Exceed
    [Arguments]    ${before}
    ${now}=    Get Window Handles
    ${n}=    Get Length    ${now}
    ${was}=    Get Length    ${before}
    Should Be True    ${n} > ${was}    No new tab opened.

Address Of New Tab After Click
    [Documentation]    Clicks ${element}, waits for the new tab it opens and returns the address that tab was sent to (its
    ...                navigation entry, so an origin that doesn't answer on a test machine still shows), then closes it.
    [Arguments]    ${element}
    ${before}=    Get Window Handles
    Click Element    ${element}
    Wait Until Keyword Succeeds    15s    250ms    Window Count Should Exceed    ${before}
    ${after}=    Get Window Handles
    ${new}=    Evaluate    (lambda a, b: [h for h in a if h not in b][0])($after, $before)
    Switch Window    ${new}
    ${url}=    Wait Until Keyword Succeeds    15s    250ms    Tab Address
    Close Window
    Switch Window    MAIN
    RETURN    ${url}

Tab Address
    ${history}=    Execute CDP Command    Page.getNavigationHistory
    ${url}=    Evaluate    $history['entries'][$history['currentIndex']]['url']
    Should Not Be Equal    ${url}    about:blank    The new tab has not gone anywhere yet.
    RETURN    ${url}

# ==============================================================================
# Live safety
# ==============================================================================
Live Writes Should Not Have Been Tried
    [Documentation]    Live: the page tried no write that the backstop stopped (what the test did stayed in the page).
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${all}=    Get Captured Fetch Requests
    ${tried}=    Evaluate
    ...    (lambda a: [f.get('method', '') + ' ' + f.get('url', '') for f in a if f.get('status') == -2 or f.get('error') == 'BlockedByTest'])($all)
    Should Be Empty    ${tried}    The page tried to write on the live site (stopped by the test's backstop): ${tried}

Live Site Link
    [Documentation]    Live: a field of GET /system/links (None when the site leaves it out).
    [Arguments]    ${field}
    ${links}=    Api Call    GET    /system/links
    ${value}=    Evaluate    $links['body'].get($field) if isinstance($links['body'], dict) else None
    RETURN    ${value}

Export Records Since
    [Arguments]    ${count}
    ${hits}=    Get Captured Fetch Requests    url_substring=/exports/record    method=POST
    ${n}=    Get Length    ${hits}
    Should Be True    ${n} > ${count}    No new POST /exports/record yet.
    RETURN    ${hits}

Record And Download
    [Documentation]    Mock only (the audit record is a write; needs the runtime monitors): presses ${button} and returns
    ...                {record, file}: the body of the POST /exports/record it sends first, and the file (name, base64).
    [Arguments]    ${button}
    ${before}=    Get Captured Fetch Requests    url_substring=/exports/record    method=POST
    ${n}=    Get Length    ${before}
    Capture Next Download
    Click Element    ${button}
    ${file}=    Get Captured Download
    ${records}=    Wait Until Keyword Succeeds    15s    250ms    Export Records Since    ${n}
    ${record}=    Evaluate    json.loads($records[-1]['body'])    modules=json
    ${result}=    Create Dictionary    record=${record}    file=${file}
    RETURN    ${result}

Downloaded Text
    [Arguments]    ${file}
    ${text}=    Evaluate    base64.b64decode($file['base64']).decode('utf-8')    modules=base64
    RETURN    ${text}

Save Download To Disk
    [Documentation]    Writes a captured download to ${OUTPUT DIR} (to choose it again in a file field); returns its path.
    [Arguments]    ${file}
    ${path}=    Set Variable    ${OUTPUT DIR}${/}${file}[name]
    ${bytes}=    Evaluate    base64.b64decode($file['base64'])    modules=base64
    Create Binary File    ${path}    ${bytes}
    RETURN    ${path}

# ==============================================================================
# The fleet schedule and ARG presence (MEU/ARG > Amphibious)
# ==============================================================================
Open Fleet
    [Documentation]    Opens ${path} at a size set on desktop Chromium (no touch). Mock: MEF G-4 manager added to the mock
    ...                user, today pinned (${pin_today}) and the given gladm.mock.* seeds. Live: the account's own roles,
    ...                naval writes blocked; with ${gate}, skips when the site has no fleet schedule or (${page}) the account
    ...                is sent away from it.
    [Arguments]    ${path}    ${width}    ${height}    ${pin_today}=${True}    ${seeds}=${NONE}    ${page}=${True}
    ...    ${gate}=${True}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    extra_roles=${G4_EXTRA}    runtime_monitors=${True}
        IF    ${pin_today}    Add CDP Init Script    ${FLEET_TODAY_JS}
        IF    $seeds is not None
            FOR    ${key}    ${value}    IN    &{seeds}
                Set LocalStorage On Init    ${key}    ${value}
            END
        END
    ELSE
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    runtime_monitors=${True}
        Block App Writes    ${FLEET_WRITES}
    END
    Goto E2E App    ${path}
    IF    ${gate}    Live Fleet Schedule Gate    ${page}

Live Fleet Schedule Gate
    [Documentation]    Live: skips when the site has no fleet schedule (fleetScheduleEnabled false, or none imported) or, with ${page}, when
    ...                the account was sent away from the naval page (no MEU/ARG naval-planning role).
    [Arguments]    ${page}=${True}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    Skip If Live Page Denied    the fleet schedule
    ${on}=    Live Site Link    fleetScheduleEnabled
    Skip If    not $on    The live site has no amphibious fleet schedule (GET /system/links fleetScheduleEnabled is false).
    # The fleet schedule is on but none was imported yet (the local dev stack: ONR's scheduler files are not there).
    ${list}=    Api Call    GET    /naval/fleet-schedules
    ${none}=    Evaluate    200 <= $list['status'] < 300 and isinstance($list.get('body'), list) and len($list['body']) == 0
    Skip If    ${none}    The site has no fleet schedule yet (GET /naval/fleet-schedules is empty: none imported).
    IF    ${page}
        Sleep    1s
        ${at}=    Execute Javascript    return location.pathname;
        Skip If    '/naval/' not in $at    The live account can't open the fleet schedule (GLADM sent it to ${at}).
    END

Fleet Heading Should Show
    [Arguments]    ${name}=Fleet schedule    ${timeout}=60
    Verify Role Element Visible    heading    ${name}    level=1    timeout=${timeout}

Radio Should Be On
    [Documentation]    A radio (by name, in ${within}) has aria-checked="true" (or is checked).
    [Arguments]    ${name}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Radio Is On    ${name}    ${within}

Radio Is On
    [Arguments]    ${name}    ${within}=${NONE}
    ${radio}=    Wait For Role Element    radio    ${name}    within=${within}    timeout=2
    Node Checked Is    ${radio}    ${True}

Nth Node Should Contain
    [Documentation]    locator.nth(${index}) toContainText.
    [Arguments]    ${css}    ${index}    ${expected}    ${within}=${NONE}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Nth Node Contains    ${css}    ${index}    ${expected}    ${within}

Nth Node Contains
    [Arguments]    ${css}    ${index}    ${expected}    ${within}=${NONE}
    ${text}=    Execute Javascript
    ...    const el = ${NODES_JS}(arguments[0], arguments[1])[arguments[2]]; return el ? ${NORM_JS}(el) : null;
    ...    ARGUMENTS    ${css}    ${within}    ${index}
    Should Not Be Equal    ${text}    ${None}    No ${css} number ${index}.
    Should Contain    ${text}    ${expected}

Pick The What-If Schedule
    [Documentation]    The Schedule list's "What-if: …" (the mock's gladm.mock.fleetWhatIf copy), picked.
    ${pick}=    Wait For Role Element    combobox    Schedule    exact=${True}    timeout=60
    Select Option Containing    ${pick}    What-if:${SPACE}
    Wait For Loader Dismissed

Fleet Schedule Action
    [Documentation]    One of the schedule's file actions: on a phone in the Schedule menu, else a button.
    [Arguments]    ${name}    ${width}
    IF    int(${width}) < 640
        Click Role Element    button    Schedule    exact=${True}    within=[data-slot="schedule-menu"]
        Click Role Element    menuitem    ${name}
    ELSE
        Click Role Element    button    ${name}    within=[data-slot="fleet-file-actions"]
    END

First Listed Ship
    [Documentation]    The hull of the first ship in the Ships list (mock: LHA-6, the spec's ship).
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN    LHA-6
    ${ships}=    Wait For Role Element    list    Ships    exact=${True}    timeout=30
    ${ship}=    Execute Javascript
    ...    const li = arguments[0].querySelector('[data-ship]'); return li ? li.getAttribute('data-ship') : null;
    ...    ARGUMENTS    ${ships}
    Skip If    $ship is None    The live fleet schedule lists no ship.
    RETURN    ${ship}

Open Amphibious Flyout
    [Documentation]    The MEU/ARG menu's Amphibious section, opened and unfolded (live: skips when the account has none).
    ${is_mock}=    Is Mock Mode
    ${has}=    Run Keyword And Return Status    Verify Role Element Visible    button    Amphibious    exact=${True}
    ...    within=nav[aria-label="Main"] [data-slot="rail"]    timeout=15
    Skip If    not ${is_mock} and not ${has}    The live account's menu has no Amphibious section (no MEU/ARG).
    Open Desktop Rail Flyout    Amphibious
    Expand All Flyout Groups

# ==============================================================================
# War Reserve
# ==============================================================================
Open War Reserve
    [Documentation]    Opens War Reserve at a size set on desktop Chromium (no touch). Mock: ${roles} through the mock's role
    ...                seed, the given gladm.mock.* seeds. Live: the account's own roles; War Reserve writes and the export
    ...                record blocked. ${init_js}: run before each load in both modes. Goes to ${path}; skips on live when
    ...                War Reserve does not open.
    [Arguments]    ${path}    ${width}=1440    ${height}=900    ${roles}=${PLANNER_ROLES}    ${seeds}=${NONE}
    ...    ${theme}=${NONE}    ${init_js}=${NONE}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    roles=${roles}    theme=${theme}    runtime_monitors=${True}
        IF    $seeds is not None
            FOR    ${key}    ${value}    IN    &{seeds}
                Set LocalStorage On Init    ${key}    ${value}
            END
        END
    ELSE
        Open Sized    ${NONE}    ${width}    ${height}    touch=${False}    theme=${theme}    runtime_monitors=${True}
        Block App Writes    ${WR_WRITES}
    END
    IF    $init_js is not None    Add CDP Init Script    ${init_js}
    Go War Reserve    ${path}

Go War Reserve
    [Documentation]    gotoApp and the workspace shown (a reload: the mock server's store starts over).
    [Arguments]    ${path}
    Goto E2E App    ${path}
    Skip If Live Page Denied    War Reserve
    Wr Workspace Should Show
    Close App Switched Notice

Wr Workspace Should Show
    ${is_mock}=    Is Mock Mode
    ${shown}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:${WR_WORKSPACE}    timeout=30s
    Skip If    not ${is_mock} and not ${shown}    War Reserve does not open on the live site for this account.
    Should Be True    ${shown}    War Reserve's workspace did not open.

Wr Step Bar
    ${bar}=    Wait For Role Element    navigation    ${WR_STEPS}    exact=${True}
    RETURN    ${bar}

Wr Step List
    [Documentation]    stepList: the step bar, unfolded first when it is folded to "Step N of 8 ▾".
    ${bar}=    Wr Step Bar
    ${folded}=    Get Element Attribute    ${bar}    data-folded
    IF    $folded is not None
        ${toggle}=    Node Element    [data-slot="wr-steps"]    ${bar}
        ${expanded}=    Get Element Attribute    ${toggle}    aria-expanded
        IF    $expanded != 'true'    Click Element    ${toggle}
    END
    RETURN    ${bar}

Wr Open Step
    [Documentation]    openStep: a step of the bar pressed in the app (a reload would start the mock server's store over).
    [Arguments]    ${name}
    ${bar}=    Wr Step List
    Click Role Element    link    ${name}    within=${bar}

Wr Practice Menu
    [Documentation]    The header's Practice menu, opened. Returns its CSS.
    ${pop}=    Set Variable    [data-slot="wr-practice-pop"]
    ${open}=    Node Is Shown    ${pop}
    IF    not ${open}    Click Node    [data-slot="wr-practice-chip"]
    Node Should Be Shown    ${pop}
    RETURN    ${pop}

Wr More Menu
    [Documentation]    The header's "⋯" menu, opened. Returns its CSS.
    ${pop}=    Set Variable    [data-slot="wr-more"]
    ${open}=    Node Is Shown    ${pop}
    IF    not ${open}    Click Role Element    button    More    exact=${True}    within=[data-slot="wr-topbar"]
    Node Should Be Shown    ${pop}
    RETURN    ${pop}

Wr Set Practice Error
    [Arguments]    ${value}
    ${menu}=    Wr Practice Menu
    ${list}=    Wait For Role Element    combobox    Practice error    exact=${True}    within=${menu}
    Select From List By Value    ${list}    ${value}

Live Practice Should Be Unsaved
    [Documentation]    Live: what the test changes on the practice scenario stays in the page only while it has no saved copy
    ...                ("Not saved"); skips otherwise.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${saved}=    Node Text    [data-slot="wr-saved"]
    ${unsaved}=    Evaluate    $saved is not None and 'Not saved' in $saved
    Skip If    not ${unsaved}    The live practice scenario has a saved copy (${saved}): a change would be saved to it.

Wr Content Top
    [Documentation]    Where the step's own content starts, from the top of the page.
    ${top}=    Execute Javascript
    ...    const el = document.querySelector('section[aria-label="Step content"]'); return el ? Math.round(el.getBoundingClientRect().top) : 9999;
    RETURN    ${top}

Wr Primaries In Bar
    [Documentation]    The buttons and links in the step bar styled as the primary action.
    ${bar}=    Wr Step Bar
    ${n}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('a, button')].filter((el) => String(el.className).includes('gl:bg-primary')).length;
    ...    ARGUMENTS    ${bar}
    RETURN    ${n}

Wr Screen Should Fit
    [Documentation]    The step's own scrolling area, the page and the shell's main scroll sideways by at most 1 px; on a
    ...                phone (${phone}) no table is wider than the screen.
    [Arguments]    ${name}    ${phone}=${False}
    ${o}=    Execute Javascript
    ...    const ws = document.querySelector('${WR_WORKSPACE}'); const vw = window.innerWidth;
    ...    const content = ws.querySelector('[aria-label="Step content"]'); const doc = document.documentElement; const main = document.querySelector('main');
    ...    return {content: content ? content.scrollWidth - content.clientWidth : null, page: doc.scrollWidth - doc.clientWidth,
    ...    main: main ? main.scrollWidth - main.clientWidth : 0,
    ...    tables: [...ws.querySelectorAll('table')].filter((t) => t.getBoundingClientRect().width > vw + 1).map((t) => t.getAttribute('aria-label') || ((t.querySelector('th') || {}).textContent) || 'table')};
    Should Not Be Equal    ${o}[content]    ${None}    ${name} has no step content.
    Should Be True    ${o}[content] <= 1    ${name} scrolls sideways (${o}[content]px).
    Should Be True    ${o}[page] <= 1    ${name} makes the page scroll sideways (${o}[page]px).
    Should Be True    ${o}[main] <= 1    ${name} makes the shell's main scroll sideways (${o}[main]px).
    IF    ${phone}    Should Be Empty    ${o}[tables]    ${name}: tables wider than the phone: ${o}[tables]

Wr Runtime Errors Should Be None
    [Documentation]    No uncaught errors or console errors, the WebKit beacon note aside.
    ${errors}=    Get Runtime Errors
    ${left}=    Evaluate
    ...    (lambda a: [e for e in a if not re.search(r'/sgen-tcp-api/activity/engagement due to access control checks|Failed to load resource', e)])($errors)
    ...    modules=re
    Should Be Empty    ${left}    ${left}
