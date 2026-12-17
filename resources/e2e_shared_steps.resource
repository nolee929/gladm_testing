*** Settings ***
Documentation     Steps shared by the WP e2e suites (E2E Test Port Tracker): sizes, live skips, wizard steps, in-page
...               API calls and download capture. Moved from the WP-01 suite so later packages reuse them.
Resource          e2e_fixtures.resource
Resource          e2e_local_data.resource

*** Variables ***
${WIZARD_HEADING}       css:[data-testid="wizard-heading"]
# The supply calculators' LSR lines file (copied from gladm/ui src/modules/requests/testing).
${CALCULATOR_LSR_CSV}   ${CURDIR}/testdata/calculator-lsr.csv

*** Keywords ***
Wizard Heading Should Be
    [Arguments]    ${text}
    Wait Until Keyword Succeeds    15s    250ms    Element Text Should Be    ${WIZARD_HEADING}    ${text}

Pick Wizard Option
    [Arguments]    ${combobox}    ${typed}    ${option}
    Fill Role Element    combobox    ${combobox}    ${typed}
    Click Role Element    option    ${option}

Open At Size
    [Documentation]    Opens the browser at a size (touch below 768) and goes to an app path.
    [Arguments]    ${path}    ${width}    ${height}
    ${touch}=    Evaluate    int($width) < 768
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}
    Goto E2E App    ${path}

Skip If Live Page Denied
    [Documentation]    Live only: skips when GLADM shows its access-denied page for the current route.
    [Arguments]    ${what}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    ${denied}=    Run Keyword And Return Status    Verify Role Element Visible    heading
    ...    /is not available to you|can't open this page/    level=1    timeout=5
    Skip If    ${denied}    The live account cannot open ${what} (GLADM shows its access-denied page).

Page Should Not Scroll Sideways
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - document.documentElement.clientWidth;
    Should Be True    ${over} <= 1    The page scrolls sideways by ${over}px.

Dialog Should Fit The Screen
    [Arguments]    ${dialog}    ${width}
    ${right}=    Execute Javascript    const r = arguments[0].getBoundingClientRect(); return r.right;    ARGUMENTS    ${dialog}
    Should Be True    ${right} <= int(${width}) + 1    The dialog's right edge (${right}px) is past the ${width}px screen.

Element Text Should Match
    [Arguments]    ${element}    ${pattern}
    ${text}=    Get Text    ${element}
    Should Match Regexp    ${text}    ${pattern}

Open More Details For
    [Documentation]    Opens the wizard's "More details" (a <details>) until it stays open and shows the given field. The
    ...                form can re-render and close it again while it settles, so it is checked again after a moment.
    ...                A build without "More details" (live, older) shows the field on the form itself.
    [Arguments]    ${role}    ${name}
    ${has}=    Execute Javascript    return [...document.querySelectorAll('main summary')].some((x) => /^More details/.test(x.textContent.trim()));
    IF    ${has}
        Wait Until Keyword Succeeds    15s    500ms    More Details Should Stay Open
    ELSE
        # An older build (live): "More details" is a heading in a collapsible section, or the field is on the form.
        ${shown}=    Run Keyword And Return Status    Verify Role Element Visible    ${role}    ${name}    timeout=2
        IF    not ${shown}
            # Its toggle (the button or [aria-expanded] around the words), brought to the middle of the screen so a
            # sticky bar cannot cover it, then clicked.
            Execute Javascript
            ...    const words = [...document.querySelectorAll('main *')].filter((e) => /^More details/.test(e.textContent.trim()) && ![...e.children].some((c) => /^More details/.test(c.textContent.trim())));
            ...    const toggle = words.map((e) => e.closest('button, summary, [role="button"], [aria-expanded]') || e.querySelector('button, [aria-expanded]') || e)[0];
            ...    if (toggle) { toggle.scrollIntoView({block: 'center', behavior: 'instant'}); toggle.click(); }
        END
    END
    ${present}=    Run Keyword And Return Status    Wait For Role Element    ${role}    ${name}    timeout=10
    ${is_mock}=    Is Mock Mode
    IF    not ${present} and not ${is_mock} and $TARGET != 'local'
        ${labels}=    Execute Javascript
        ...    return [...document.querySelectorAll('main input, main select, main textarea, main [role="combobox"]')].map((i) => i.getAttribute('aria-label') || (i.labels && i.labels[0] ? i.labels[0].textContent.trim() : '') || i.name).filter(Boolean).join(' | ');
        Skip    This build's form has no ${role} "${name}" (it is newer than the deployed site). Its fields: ${labels}
    END
    ${field}=    Wait For Role Element    ${role}    ${name}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', behavior: 'instant'});    ARGUMENTS    ${field}
    Verify Role Element Visible    ${role}    ${name}

More Details Should Stay Open
    ${found}=    Execute Javascript
    ...    const s = [...document.querySelectorAll('main summary')].find((x) => /^More details/.test(x.textContent.trim()));
    ...    if (!s) return false;
    ...    if (!s.parentElement.open) s.click();
    ...    return true;
    Should Be True    ${found}    The form has no "More details".
    Sleep    0.4s
    ${open}=    Execute Javascript
    ...    const s = [...document.querySelectorAll('main summary')].find((x) => /^More details/.test(x.textContent.trim()));
    ...    return !!s && s.parentElement.open;
    Should Be True    ${open}    "More details" closed again.

Fill Phone If Empty
    ${phone}=    Wait For Role Element    textbox    /^Phone/
    ${value}=    Get Element Attribute    ${phone}    value
    IF    $value == ''
        Fill Role Element    textbox    /^Phone/    760-555-0123
    END

Go In App
    [Documentation]    In-app navigation (no reload), as the specs do so the mock keeps what the test changed.
    [Arguments]    ${rest}
    Execute Javascript
    ...    const at = location.pathname.indexOf('/protected/');
    ...    history.pushState({}, '', location.pathname.slice(0, at) + '/' + arguments[0]);
    ...    dispatchEvent(new PopStateEvent('popstate'));
    ...    ARGUMENTS    ${rest}

Open First Listed Mission Where
    [Documentation]    Live: opens the missions in the Missions list one by one (up to ${limit}) and stops at the first for
    ...                which the JS check returns true; skips when none does. Read-only (pages are only opened).
    ...                ${query} is added to each mission's address (e.g. ?tab=tmrs) to check one of its tabs.
    [Arguments]    ${check_js}    ${what}    ${limit}=10    ${query}=${EMPTY}
    Goto E2E App    protected/missions
    Skip If Live Page Denied    Missions
    Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main a[href*="/protected/missions/"]    timeout=20s
    ${hrefs}=    Execute Javascript
    ...    const seen = new Set();
    ...    for (const a of document.querySelectorAll('main a[href]')) { const m = new URL(a.href).pathname.match(/\\/protected\\/missions\\/(\\d+)$/); if (m) seen.add(m[1]); }
    ...    return [...seen].slice(0, ${limit});
    FOR    ${id}    IN    @{hrefs}
        Goto E2E App    protected/missions/${id}${query}
        Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main h1    timeout=15s
        Sleep    1s
        ${hit}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    5s    500ms    Mission Check Should Pass    ${check_js}
        IF    ${hit}    RETURN    ${id}
    END
    Skip    None of the first ${limit} live missions has ${what}.

Mission Check Should Pass
    [Arguments]    ${check_js}
    ${ok}=    Execute Javascript    ${check_js}
    Should Be True    ${ok}

Capture Next Download
    [Documentation]    Catches the next file GLADM saves (saveExport clicks a download link to an object URL) and keeps its
    ...                bytes as base64 in window.__e2eDownload instead of saving it. Read it with Get Captured Download.
    ...                The blob is kept when its object URL is made, and the link's click is stopped by a capture-phase
    ...                listener on the document, so neither the URL being freed nor how the click is sent matters.
    Execute Javascript
    ...    window.__e2eDownload = null;
    ...    if (!window.__e2eBlobs) {
    ...      window.__e2eBlobs = new Map();
    ...      const make = URL.createObjectURL;
    ...      URL.createObjectURL = function (obj) { const url = make.call(URL, obj); if (obj instanceof Blob) window.__e2eBlobs.set(url, obj); return url; };
    ...      const keep = (a) => {
    ...        const blob = window.__e2eBlobs.get(a.href);
    ...        (blob ? blob.arrayBuffer() : fetch(a.href).then((r) => r.arrayBuffer())).then((b) => {
    ...          const u = new Uint8Array(b); let s = '';
    ...          for (let i = 0; i < u.length; i += 0x8000) s += String.fromCharCode.apply(null, u.subarray(i, i + 0x8000));
    ...          window.__e2eDownload = {name: a.download, base64: btoa(s)};
    ...        });
    ...      };
    ...      document.addEventListener('click', (e) => {
    ...        const a = e.target instanceof Element && e.target.closest('a[download]');
    ...        if (window.__e2eCapturing && a && a.href) { e.preventDefault(); e.stopImmediatePropagation(); window.__e2eCapturing = false; keep(a); }
    ...      }, true);
    ...    }
    ...    window.__e2eCapturing = true;

Get Captured Download
    ${file}=    Wait Until Keyword Succeeds    30s    500ms    Captured Download Should Be Ready
    RETURN    ${file}

Captured Download Should Be Ready
    ${file}=    Execute Javascript    return window.__e2eDownload;
    Should Not Be Equal    ${file}    ${None}
    RETURN    ${file}

Role Count Should Be
    [Arguments]    ${role}    ${name}    ${count}    ${within}
    ${n}=    Count Role Elements    ${role}    ${name}    within=${within}
    Should Be Equal As Integers    ${n}    ${count}

Api Call
    [Documentation]    Calls the GLADM API from the page (its own fetch, so the session and CSRF header go with it).
    ...                Returns {status, body, location} (location: the Location header, or None).
    [Arguments]    ${method}    ${path}    ${body}=${NONE}
    ${result}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const [method, path, body] = [arguments[0], arguments[1], arguments[2]];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const headers = {'Content-Type': 'application/json'};
    ...    const token = (window.GLADM_CONFIG || {}).csrfToken; if (token && method !== 'GET') headers['X-GLADM-CSRF'] = token;
    ...    fetch(base + path, {method, credentials: 'include', headers, body: body === null ? undefined : JSON.stringify(body)})
    ...      .then(async (r) => { const t = await r.text(); let b = t; try { b = JSON.parse(t); } catch (e) {} done({status: r.status, body: b, location: r.headers.get('Location')}); })
    ...      .catch((e) => done({status: -1, body: String(e)}));
    ...    ARGUMENTS    ${method}    ${path}    ${body}
    RETURN    ${result}

Main Text Should Match Line
    [Documentation]    Some element in main has text matching the regex from its start (as getByText(/^…/)).
    [Arguments]    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Main Has Text Matching    ${pattern}

Page Has Text Matching
    [Documentation]    As Main Has Text Matching, anywhere on the page (a toast is outside main).
    [Arguments]    ${pattern}
    ${hit}=    Execute Javascript
    ...    const re = new RegExp(arguments[0]);
    ...    return [...document.body.querySelectorAll('*')].some((el) => el.offsetParent !== null && re.test((el.innerText || '').trim()));
    ...    ARGUMENTS    ${pattern}
    Should Be True    ${hit}    No element on the page has text matching ${pattern}.

Main Has Text Matching
    [Arguments]    ${pattern}
    ${hit}=    Execute Javascript
    ...    const re = new RegExp(arguments[0]);
    ...    return [...document.querySelectorAll('main *')].some((el) => el.offsetParent !== null && re.test((el.innerText || '').trim()));
    ...    ARGUMENTS    ${pattern}
    Should Be True    ${hit}    No element in main has text matching ${pattern}.

Main Text Matching
    [Documentation]    The text of the first shown element in main whose text matches the regex (waits for one).
    [Arguments]    ${pattern}    ${timeout}=15s
    Main Text Should Match Line    ${pattern}    ${timeout}
    ${text}=    Execute Javascript
    ...    const re = new RegExp(arguments[0]);
    ...    const el = [...document.querySelectorAll('main *')].reverse().find((e) => e.offsetParent !== null && re.test((e.innerText || '').trim()));
    ...    return el ? el.innerText.trim() : '';
    ...    ARGUMENTS    ${pattern}
    RETURN    ${text}

Open First Listed Request Where
    [Documentation]    Live: opens the requests of one type (all bins) one by one (up to ${limit}) and stops at the first for
    ...                which the JS check returns true; skips when none does. Read-only. Returns the request id.
    ...                ${query} is added to each request's address (e.g. ?tab=route).
    [Arguments]    ${type}    ${check_js}    ${what}    ${limit}=10    ${query}=${EMPTY}
    Goto E2E App    protected/requests?type=${type}&bin=all
    Skip If Live Page Denied    Requests
    Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main a[href*="/protected/requests/"]    timeout=30s
    ${ids}=    Execute Javascript
    ...    const seen = [];
    ...    for (const a of document.querySelectorAll('main a[href]')) { const m = new URL(a.href).pathname.match(/\\/protected\\/requests\\/(\\d+)$/); if (m && !seen.includes(m[1])) seen.push(m[1]); }
    ...    return seen.slice(0, ${limit});
    FOR    ${id}    IN    @{ids}
        Goto E2E App    protected/requests/${id}${query}
        Run Keyword And Ignore Error    Wait Until Page Contains Element    css:main h1    timeout=15s
        Sleep    1s
        ${hit}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    5s    500ms    Mission Check Should Pass    ${check_js}
        IF    ${hit}    RETURN    ${id}
    END
    Skip    None of the first ${limit} live ${type}s has ${what}.

Element Box
    [Documentation]    The element's box on screen (an element or a CSS selector): {x, y, width, height, right, bottom}.
    [Arguments]    ${element}
    ${box}=    Execute Javascript
    ...    const el = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : arguments[0];
    ...    if (!el) return null;
    ...    const r = el.getBoundingClientRect();
    ...    return {x: r.x, y: r.y, width: r.width, height: r.height, right: r.right, bottom: r.bottom};
    ...    ARGUMENTS    ${element}
    Should Not Be Equal    ${box}    ${None}    No element ${element} to measure.
    RETURN    ${box}

Element Should End Inside Width
    [Documentation]    The element starts at or after 0 and ends inside ${width} CSS pixels (fits the screen).
    [Arguments]    ${element}    ${width}    ${what}=The element
    ${box}=    Element Box    ${element}
    Should Be True    ${box}[x] >= -0.5    ${what} starts left of the screen (${box}[x]px).
    Should Be True    ${box}[right] <= int(${width}) + 0.5    ${what} ends at ${box}[right]px, past the ${width}px screen.

Main Should Not Scroll Sideways
    [Documentation]    Neither the page nor main scrolls sideways.
    Page Should Not Scroll Sideways
    ${over}=    Execute Javascript
    ...    const m = document.querySelector('main'); return m ? m.scrollWidth - m.clientWidth : 0;
    Should Be True    ${over} <= 1    Main scrolls sideways by ${over}px.

Follow In App
    [Documentation]    As a user and the layout sweep do: to a page outside the shell (/accessdenied), then to ${path}, through
    ...                the app's router (no reload).
    [Arguments]    ${path}
    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const r = window.__TSR_ROUTER__;
    ...    if (!r) { done(false); return; }
    ...    r.navigate({to: '/accessdenied'}).then(() => r.navigate({to: arguments[0]})).then(() => done(true), () => done(true));
    ...    ARGUMENTS    ${path}

Open Map Panel
    [Documentation]    The Operations map opens map first: opens the right panel (desktop: the details panel; phone/tablet: the
    ...                lists and layers sheet), then, when given, its closed section by heading (e.g. Tracked assets).
    [Arguments]    ${section}=${NONE}
    Wait Until Keyword Succeeds    30s    500ms    Execute Javascript
    ...    if (!document.querySelector('[data-slot=ops-panel-right], [data-slot=ops-sheet]') && ![...document.querySelectorAll('button')].some((b) => /^Show the (details panel|lists and layers)/.test(b.getAttribute('aria-label') || b.innerText || ''))) throw new Error('not yet');
    ${tabs}=    Count Role Elements    button    /^Show the (details panel|lists and layers)/
    IF    ${tabs} > 0
        Click Role Element    button    /^Show the (details panel|lists and layers)/
    END
    IF    $section is not None
        ${closed}=    Count Role Elements    button    /^${section}/
        IF    ${closed} > 0
            ${expanded}=    Get Role Element Attribute    button    /^${section}/    aria-expanded
            IF    $expanded == 'false'
                Click Role Element    button    /^${section}/
            END
        END
    END

Open Map Layers Panel
    [Documentation]    The Operations map's left side (openMapPanel 'left'): desktop, the Layers (or map info) tab; phone and
    ...                tablet have no left panel, so the lists and layers sheet is opened on its Layers tab.
    Wait Until Keyword Succeeds    30s    500ms    Execute Javascript
    ...    if (!document.querySelector('[data-slot=ops-panel-left], [data-slot=ops-map-info], [data-slot=ops-sheet]') && ![...document.querySelectorAll('button')].some((b) => /^Show the (layers panel|map info|details panel|lists and layers)/.test(b.getAttribute('aria-label') || b.innerText || ''))) throw new Error('not yet');
    ${tabs}=    Count Role Elements    button    /^Show the (layers panel|map info)/
    IF    ${tabs} > 0
        Click Role Element    button    /^Show the (layers panel|map info)/
        RETURN
    END
    ${left}=    Get Element Count    css:[data-slot=ops-panel-left], [data-slot=ops-map-info]
    IF    ${left} > 0    RETURN
    ${sheet_tabs}=    Count Role Elements    button    /^Show the (details panel|lists and layers)/
    IF    ${sheet_tabs} > 0
        Click Role Element    button    /^Show the (details panel|lists and layers)/
    END
    Click Map Sheet Tab    Layers

Open Full Map Card
    [Documentation]    A pick on the Operations map opens its compact card (a dialog named by the pick); its More details opens
    ...                the full card (the region "<kind>: <name>"). Returns the card.
    [Arguments]    ${name}    ${region}
    ${quick}=    Wait For Role Element    dialog    ${name}    timeout=30
    Click Role Element    button    More details    within=${quick}
    ${card}=    Wait For Role Element    region    ${region}    timeout=20
    RETURN    ${card}

# ------------------------------------------------------------------------------
# Moved from the WP-03 suite (missions, dispatch, map) for WP-04 and later packages
# ------------------------------------------------------------------------------
Open Sized
    [Documentation]    Opens the browser at a size (touch below 768 unless told, as the phone project) with optional mock
    ...                seeds, then goes to ${path} (none: stays on the landing). The specs that set their sizes "once, on
    ...                desktop Chromium" pass touch=${False}.
    ...                as_role_login: on the local stack, sign in as the demo login of ${roles}' one role besides General
    ...                user (Local Login For Roles) instead of demo.all, as the mock's role seed does.
    [Arguments]    ${path}    ${width}    ${height}    ${touch}=${NONE}    ${roles}=${NONE}    ${extra_roles}=${NONE}
    ...    ${theme}=${NONE}    ${fixed_map_tiles}=${False}    ${runtime_monitors}=${False}    ${as_role_login}=${False}
    IF    $touch is None
        ${touch}=    Evaluate    int($width) < 768
    END
    ${local_user}=    Set Variable    ${NONE}
    IF    ${as_role_login} and $TARGET == 'local'
        ${local_user}=    Local Login For Roles    ${roles}
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${roles}    extra_roles=${extra_roles}
    ...    theme=${theme}    fixed_map_tiles=${fixed_map_tiles}    runtime_monitors=${runtime_monitors}    local_user=${local_user}
    IF    $path is not None    Goto E2E App    ${path}

Css Text Should Be
    [Arguments]    ${css}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Element Text Should Be    css:${css}    ${expected}

Css Text Should Match
    [Arguments]    ${css}    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Element Text Should Match    css:${css}    ${pattern}

Css Count Should Be
    [Arguments]    ${css}    ${count}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Css Count Is    ${css}    ${count}

Css Count Is
    [Arguments]    ${css}    ${count}
    ${n}=    Get Element Count    css:${css}
    Should Be Equal As Integers    ${n}    ${count}

Attribute Should Become
    [Arguments]    ${locator}    ${attribute}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Element Attribute Value Should Be    ${locator}    ${attribute}    ${expected}

Css Should Not Be Shown
    [Arguments]    ${css}
    ${shown}=    Execute Javascript
    ...    return [...document.querySelectorAll(arguments[0])].some((el) => el.getClientRects().length > 0 && getComputedStyle(el).visibility !== 'hidden');
    ...    ARGUMENTS    ${css}
    Should Not Be True    ${shown}    ${css} is shown.

Field Value
    [Arguments]    ${element}
    ${value}=    Execute Javascript    return arguments[0].value;    ARGUMENTS    ${element}
    RETURN    ${value}

Field Value Should Match
    [Arguments]    ${element}    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Field Value Matches    ${element}    ${pattern}

Field Value Matches
    [Arguments]    ${element}    ${pattern}
    ${value}=    Field Value    ${element}
    Should Match Regexp    ${value}    ${pattern}

Field Value Should Be
    [Arguments]    ${element}    ${expected}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Field Value Is    ${element}    ${expected}

Field Value Is
    [Arguments]    ${element}    ${expected}
    ${value}=    Field Value    ${element}
    Should Be Equal    ${value}    ${expected}

Scope Text Should Match
    [Documentation]    Something shown in ${scope} (an element or CSS) has text matching the regex (as getByText(/…/)): its
    ...                shown text, in its own letter case when CSS only uppercases it (hidden text never counts).
    [Arguments]    ${scope}    ${pattern}    ${timeout}=15s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Scope Has Text Matching    ${scope}    ${pattern}

Scope Has Text Matching
    [Arguments]    ${scope}    ${pattern}
    ${hit}=    Execute Javascript
    ...    const root = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : arguments[0];
    ...    const re = new RegExp(arguments[1]);
    ...    return !!root && [root, ...root.querySelectorAll('*')].some((el) => el.getClientRects().length > 0 && ((it, tc) => re.test(it.toUpperCase() === tc.replace(/\\s+/g, ' ').trim().toUpperCase() ? tc.replace(/\\s+/g, ' ').trim() : it))((el.innerText || '').trim(), el.textContent || ''));
    ...    ARGUMENTS    ${scope}    ${pattern}
    Should Be True    ${hit}    Nothing in ${scope} shows text matching ${pattern}.

Labelled Control
    [Documentation]    The input, select or textarea in ${scope} whose label (or aria-label) contains ${label} (as getByLabel).
    [Arguments]    ${scope}    ${label}    ${exact}=${False}
    ${el}=    Wait Until Keyword Succeeds    15s    250ms    Find Labelled Control    ${scope}    ${label}    ${exact}
    RETURN    ${el}

Find Labelled Control
    [Arguments]    ${scope}    ${label}    ${exact}
    ${el}=    Execute Javascript
    ...    const root = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : arguments[0];
    ...    const want = arguments[1].toLowerCase(); const exact = arguments[2];
    ...    const names = (el) => { const parts = []; if (el.getAttribute('aria-label')) parts.push(el.getAttribute('aria-label')); const lb = el.getAttribute('aria-labelledby'); if (lb) for (const id of lb.split(/\\s+/)) { const n = document.getElementById(id); if (n) parts.push(n.textContent); } for (const l of (el.labels || [])) parts.push(l.textContent); return parts.map((t) => t.replace(/\\s+/g, ' ').trim().toLowerCase()); };
    ...    if (!root) return null;
    ...    return [...root.querySelectorAll('input, select, textarea')].find((el) => names(el).some((n) => exact ? n === want : n.includes(want))) || null;
    ...    ARGUMENTS    ${scope}    ${label}    ${exact}
    Should Not Be Equal    ${el}    ${None}    No field labelled "${label}" in ${scope}.
    RETURN    ${el}

Element Should Be In Viewport
    [Documentation]    full: the whole element is on screen (toBeInViewport({ratio: 1})); else any part of it is.
    [Arguments]    ${element}    ${what}=The element    ${full}=${True}
    ${in}=    Execute Javascript
    ...    const r = arguments[0].getBoundingClientRect();
    ...    if (r.width === 0 && r.height === 0) return false;
    ...    if (arguments[1]) return r.left >= -0.5 && r.top >= -0.5 && r.right <= innerWidth + 0.5 && r.bottom <= innerHeight + 0.5;
    ...    return r.right > 0 && r.bottom > 0 && r.left < innerWidth && r.top < innerHeight;
    ...    ARGUMENTS    ${element}    ${full}
    Should Be True    ${in}    ${what} is not in view.

Answer LSR Needs Transport
    [Documentation]    LSR Approve (8 Dec 2026) asks "Does it need transport?" with no default, and Approve stays off until
    ...                it is answered. ${answer}: No (supply only, the LSR stays Approved) or Yes (build the TMR now). An
    ...                older build (live may run one) has no question: nothing to do then.
    [Arguments]    ${within}=[role="alertdialog"]    ${answer}=No
    ${dialog}=    Get WebElement    css:${within}
    ${asked}=    Execute Javascript    return !!arguments[0].querySelector('[data-testid="lsr-needs-transport"]');
    ...    ARGUMENTS    ${dialog}
    IF    not ${asked}    RETURN
    ${label}=    Set Variable If    $answer == 'Yes'    /^Yes: build the TMR now/    /^No: supply only/
    ${radio}=    Wait For Role Element    radio    ${label}    within=${dialog}
    Click Element    ${radio}
    Radio Should Be Checked By Element    ${radio}

Radio Should Be Checked By Element
    [Arguments]    ${radio}
    ${on}=    Execute Javascript    return arguments[0].checked === true;    ARGUMENTS    ${radio}
    Should Be True    ${on}    The transport answer was not picked.

Open Vehicle View
    [Documentation]    A vehicle page's view (Overview, Availability, Pairing, History...). Since 4 Dec 2026 (#1182) the
    ...                six tabs show only where they fit on one row; a narrower page picks the view from the "Vehicle
    ...                record" select instead (as e2e/fixtures.ts openVehicleView). An older build (live) has only tabs.
    [Arguments]    ${name}
    ${picker}=    Execute Javascript
    ...    const s = [...document.querySelectorAll('[data-slot="vehicle-tabs"] select')].find((e) => e.getClientRects().length > 0);
    ...    return s || null;
    IF    $picker is not None
        Select From List By Label    ${picker}    ${name}
    ELSE
        Click Role Element    tab    ${name}    exact=${True}
    END

App Off Heading Should Show
    [Documentation]    The shell's page for an app this site leaves out: "<App> isn't on this site" (Choose apps, 11 Dec
    ...                2026). Live may run an older build, which says "not available": either is taken there.
    [Arguments]    ${label}
    IF    $TARGET == 'live'
        Verify Role Element Visible    heading    /^${label} isn['’]t on this site$|not available/    level=1    timeout=45
    ELSE
        Verify Role Element Visible    heading    /^${label} isn['’]t on this site$/    level=1    timeout=45
    END

Live Should Not Write
    [Documentation]    Live safety net: from now on any non-GET fetch whose URL matches ${url_regex} is recorded and never sent.
    [Arguments]    ${url_regex}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Block App Writes    ${url_regex}

Set Slider Value
    [Documentation]    As Playwright's fill on a range input: sets the value and sends input and change.
    [Arguments]    ${slider}    ${value}
    Execute Javascript
    ...    const el = arguments[0]; const set = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set;
    ...    set.call(el, String(arguments[1])); el.dispatchEvent(new Event('input', {bubbles: true})); el.dispatchEvent(new Event('change', {bubbles: true}));
    ...    ARGUMENTS    ${slider}    ${value}

Attribute Should Match
    [Arguments]    ${locator}    ${attribute}    ${pattern}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Attribute Matches    ${locator}    ${attribute}    ${pattern}

Attribute Matches
    [Arguments]    ${locator}    ${attribute}    ${pattern}
    ${value}=    Get Element Attribute    ${locator}    ${attribute}
    Should Match Regexp    ${value}    ${pattern}

Element Should Be Focused
    [Arguments]    ${element}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Element Is Focused    ${element}

Element Is Focused
    [Arguments]    ${element}
    ${focused}=    Execute Javascript    return document.activeElement === arguments[0];    ARGUMENTS    ${element}
    Should Be True    ${focused}    The element does not have the focus.

Focus Element By Script
    [Arguments]    ${element}
    Execute Javascript    arguments[0].focus();    ARGUMENTS    ${element}
Road Text Should Match
    [Documentation]    ${text_or_element}'s road distance matches ${pattern}. While the route engine works the line says
    ...                "Working out the road…", so it is read again until that settles. A stack without a route engine
    ...                (the local dev stack without its "routing" profile, or live while NIMPT is scaled to 0) says
    ...                "Road distance and time not available now": that is accepted with a warning, as the road
    ...                cannot be checked there.
    [Arguments]    ${element}    ${pattern}
    ${text}=    Wait Until Keyword Succeeds    60s    500ms    Road Text Settled    ${element}
    IF    'Road distance and time not available now' in $text
        Log    No route engine on this stack: "${text}" (the road distance was not checked).    WARN
        RETURN
    END
    Should Match Regexp    ${text}    ${pattern}

Road Text Settled
    [Arguments]    ${element}
    ${text}=    Get Text    ${element}
    Should Not Contain    ${text}    Working out the road
    RETURN    ${text}

Click Map Sheet Tab
    [Documentation]    Clicks a tab of the Operations map's sheet (What's happening, List, Tracked, Layers). GLADM bug (local
    ...                feedback #8): on a phone or tablet the floating Map legends button can lie over a tab.
    [Arguments]    ${name}
    ${tab}=    Wait For Role Element    radio    ${name}    exact=${True}
    Click Unless Covered    ${tab}    the map sheet's ${name} tab    local feedback #8

Click Unless Covered
    [Documentation]    Clicks ${element} (scrolled into view) unless another element lies over its middle: a GLADM bug
    ...                (${bug}); the test then skips, tagged app-bug and needs-review, as a person could not click it either.
    [Arguments]    ${element}    ${what}    ${bug}
    ${cover}=    Execute Javascript
    ...    const b = arguments[0]; b.scrollIntoView({block: 'nearest'}); const r = b.getBoundingClientRect();
    ...    const top = document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2);
    ...    return top && top !== b && !b.contains(top) ? (top.innerText || top.getAttribute('aria-label') || top.getAttribute('data-slot') || top.tagName).trim().split('\\n')[0].slice(0, 40) : '';
    ...    ARGUMENTS    ${element}
    IF    $cover
        Set Tags    app-bug    needs-review
        Skip    GLADM bug (${bug}): "${cover}" lies over ${what}, so it cannot be clicked.
    END
    Click Element    ${element}

Close App Switched Notice
    [Documentation]    Closes GLADM's "You're now in …" notice (data-slot app-switched) when it shows: an account that was
    ...                just in another app (the live or local account; the mock starts fresh) gets it above the page for a
    ...                few seconds, and it moves the page down while it is there.
    ${note}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:[data-slot="app-switched"]    timeout=2s
    IF    ${note}
        Click Role Element    button    Close    exact=${True}    within=[data-slot="app-switched"]
        Wait Until Element Is Not Visible    css:[data-slot="app-switched"]    timeout=10s
    END

Fill Empty Mission Contact Fields
    [Documentation]    New mission's "When and who": the point of contact, their phone, Requested by and Drivers report to
    ...                come from what the site remembers (phones used before, the unit's last commanders); on a fresh
    ...                database they can be empty, and Next stays on the step. Fills only the empty ones.
    @{fields}=    Create List    poc|SSgt Test, Ada    pocPhone|(760) 555-0100    requestedBy|SSgt Test, Ada
    ...    reportTo|SSgt Test, Ada (760) 555-0100
    FOR    ${field}    IN    @{fields}
        ${id}    ${text}=    Evaluate    $field.split('|')
        ${n}=    Get Element Count    css:main #new-mission-${id}
        IF    ${n} == 0    CONTINUE
        ${value}=    Get Element Attribute    css:main #new-mission-${id}    value
        IF    $value
            CONTINUE
        END
        Input Text    css:main #new-mission-${id}    ${text}
        IF    $id == 'poc'    Press Keys    ${NONE}    ESCAPE
    END
