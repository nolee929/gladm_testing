*** Settings ***
Documentation     WP-17: gladm/ui e2e specs on what a page asks the server when it opens, how much it draws, and presses
...               that the page moves (UI HEAD 7fed08c4f):
...               - cold-start: who, session and access asked together, each once (Today, Requests, Display settings);
...                 nothing of the page shows or is asked until the session check answers; a session that ran out (401)
...                 or a disabled account (403) sees no page and no menu; a General user never sees an admin page.
...               - page-weight: the Equipment and Personnel availability charts and Capacity availability stay light
...                 (elements in main counted, never timed); the Operations map reads its pictures from memory and draws
...                 none again on a second visit. Desktop Chromium only, as the spec.
...               - requests-one-read, shared-reads-one-read: each distinct read goes out once per page load (counted per
...                 method + address + body from the runtime monitors' fetch capture, which sees every API call the app
...                 makes: it uses fetch only).
...               - sync-watch-log: Admin > System > System health > Sync watch log.
...               - press-kept: the press guard (System settings > Features, enableKeptPresses).
...               - press-steady: buttons stay where they first show; a press on something that loads says Opening.
...               One test per Playwright test per size. The spec's fetch wrappers and page watchers are init scripts here
...               (Add CDP Init Script), as page.addInitScript; presses and taps are Chrome DevTools input events.
...               Mock: the spec's numbers and records (TMR 6007, asset 905, the sync log's T08 and T07, requests 0001
...               and 0003 for the planner).
...               Local (demo.all unless named): the same rules against the local site's own data. Counts that are the
...               mock's (125 day charts, 62 trucks) become the same limit per chart or per row. The press guard's switch
...               is answered in the page (a script around fetch answers GET /system/features with enableKeptPresses on
...               or off; the site's own switch is never changed). The TMR the press tests save is a Submitted TMR of
...               the test's own (copied from the seeded template, so its edit offers Save changes as 6007's does) and is
...               deleted in the teardown. demo.generaluser is the General user. The sync log is checked as it is on the
...               site: with sync off, its one card; with entries, the filters, counts, details and Taken down.
...               Live: read-only. Reads are counted on the account's own pages and the press guard tests that write
...               nothing run there (World clocks, Approve drawn again, the map card, the press check); the TMR saves
...               are mock and local only. Writes are blocked as a backstop (${PRESS_WRITES}). Skips when the account
...               cannot open a page or has no data for it.
...               Mock-only (tag mock_only): press-steady's Save changes while the route arrives (the local stack has no
...               route engine, so no route is asked for) and Accept plan while the weather check ends (the planner).
...               Not ported: cold-start's E2E_PREVIEW script count (a built preview only) and the JOURNEY_SHOT pictures.
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_local_data.resource
Test Teardown     Run Keywords    Delete Created Records As Their Maker    AND    Close E2E Browser
Test Tags         e2e    e2e_wp17_reads_press    wp-17

*** Variables ***
# Live backstop (non-GET only): request and mission saves (not their searches), settings, admin and system writes.
${PRESS_WRITES}         /transportation-requests(?!/search)|/missions(?!/search)|/user/\\d+|/admin/|/system/|/feedback|/me/|/plans
${NO_ROUTE_REASON}      The local stack has no route engine: no route is asked for, so there is no answer to hold until the press.
${NO_PLANNER_REASON}    Runs the planner (the MIP solver, which the local stack lacks) on the mock's requests 0001 and 0003.
${SAVED_RE}             ^Saved (T|the TMR)
${COUNT_RE}             ^(?:(?:At least )?\\d+ change groups? · page \\d+ of \\d+|Nothing matches (?:these filters|in the newest groups looked at)\\.)$
# The API path of a URL, without the site's API base (GLADM_CONFIG.apiBase, else /sgen-tcp-api); null for others.
${API_PATH_JS}          const apiPath = (u) => { const base = new URL(((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api'), location.href).pathname.replace(/[/]+$/, ''); return u.pathname.startsWith(base + '/') ? u.pathname.slice(base.length) : null; };
# cold-start's watch(): notes each API call (window.__asked); __HOLD__ holds the sign-in check (GET /session or
# /login) until window.__letGo(); __REFUSE__ (0 or a status) answers every API call with it. window.__seen: every
# page heading and the menu that was ever on the page, however briefly.
${COLD_WATCH_JS}        (() => { const w = window; w.__asked = []; w.__seen = []; const hold = __HOLD__; const refuse = __REFUSE__;
...                     ${API_PATH_JS}
...                     const own = window.fetch.bind(window); const open = new Promise((r) => { w.__letGo = r; });
...                     window.fetch = async (input, init) => {
...                     const url = new URL(input instanceof Request ? input.url : String(input), window.location.href);
...                     const api = apiPath(url);
...                     if (api) { w.__asked.push(api);
...                     if (hold && (api === '/session' || api === '/login')) { await open; }
...                     if (refuse) { return new Response(refuse === 403 ? '{"code":"NO_ACCESS_YET"}' : '', { status: refuse }); } }
...                     return own(input, init); };
...                     new MutationObserver(() => { for (const el of document.querySelectorAll('main h1, nav[aria-label="Main"]')) {
...                     const what = el.tagName === 'NAV' ? 'menu' : (el.textContent || '').trim();
...                     if (what && !w.__seen.includes(what)) { w.__seen.push(what); } } })
...                     .observe(document, { subtree: true, childList: true, characterData: true }); })();
# The press guard's switch as the page reads it: GET /system/features answered with enableKeptPresses __ON__ (a script
# in the page around fetch; the site's own switch is not changed).
${KEPT_FEATURES_JS}     (function () { const real = window.fetch.bind(window); window.fetch = async function (input, init) {
...                     const res = await real(input, init); const url = typeof input === 'string' ? input : (input instanceof URL ? input.href : input.url);
...                     if (!/[/]system[/]features([?]|$)/.test(url) || !res.ok) return res;
...                     let list = []; try { list = await res.clone().json(); } catch (e) { return res; }
...                     if (!Array.isArray(list)) return res;
...                     const out = list.filter((f) => f.name !== 'enableKeptPresses').concat([{ id: 9998, name: 'enableKeptPresses', enabled: __ON__ }]);
...                     return new Response(JSON.stringify(out), { status: 200, headers: { 'Content-Type': 'application/json' } }); }; })();
# page-weight's canvas watch: every getImageData, and those from a canvas not made willReadFrequently (on the card).
${CANVAS_READS_JS}      (() => { const kept = new WeakSet(); const counts = { reads: 0, slow: 0 }; window.__reads = counts;
...                     const getContext = HTMLCanvasElement.prototype.getContext;
...                     HTMLCanvasElement.prototype.getContext = function (...args) { const ctx = getContext.apply(this, args);
...                     if (ctx && args[0] === '2d' && args[1] && args[1].willReadFrequently) { kept.add(ctx); } return ctx; };
...                     const read = CanvasRenderingContext2D.prototype.getImageData;
...                     CanvasRenderingContext2D.prototype.getImageData = function (...args) { counts.reads += 1;
...                     if (!kept.has(this)) { counts.slow += 1; } return read.apply(this, args); }; })();
# press-steady: where the bottom bar's clock ends, each time it changes (window.clockAt).
${CLOCK_WATCH_JS}       (() => { const w = window; w.clockAt = []; const look = () => {
...                     const el = document.querySelector('[data-slot=bottom-bar-clock]'); const right = el ? el.getBoundingClientRect().right : undefined;
...                     if (right !== undefined && right !== w.clockAt[w.clockAt.length - 1]) { w.clockAt.push(right); }
...                     requestAnimationFrame(look); }; look(); })();
# press-steady: the route's answer is held back until window.arrives() (Save changes touched); window.arrived after.
${HOLD_ROUTE_JS}        (() => { const w = window; const touched = new Promise((done) => { w.arrives = done; }); w.arrived = false;
...                     const real = window.fetch.bind(window); window.fetch = async (...args) => { const answer = await real(...args);
...                     const url = args[0] instanceof Request ? args[0].url : String(args[0]);
...                     if (/route-choices/.test(url)) { await touched; w.arrived = true; } return answer; }; })();
# The control's box and whether it is on top at its middle, as JSON (scrolled back into view when it left it).
${STILL_JS}             const el = arguments[0]; let b = el.getBoundingClientRect();
...                     if (b.top < 0 || b.bottom > innerHeight || b.left < 0 || b.right > innerWidth) { el.scrollIntoView({ block: 'center' }); b = el.getBoundingClientRect(); }
...                     const top = document.elementFromPoint(b.x + b.width / 2, b.y + b.height / 2);
...                     return JSON.stringify([b.x, b.y, b.width, b.height, top !== null && el.contains(top)]);
# press-kept's movesWhenTouched: when the control is next touched, a block of ${px} arrives in front of ${above}.
${MOVES_JS}             const [el, place, px] = [arguments[0], arguments[1], arguments[2]];
...                     el.addEventListener('pointerdown', () => { const late = document.createElement('div');
...                     const row = place && place.parentElement ? getComputedStyle(place.parentElement) : null;
...                     const beside = row && row.display.includes('flex') && row.flexDirection.startsWith('row');
...                     Object.assign(late.style, { flex: '0 0 ' + px + 'px', height: beside ? '1px' : px + 'px', width: px + 'px' });
...                     if (place) { place.before(late); } }, { once: true });

*** Test Cases ***
# ==============================================================================
# cold-start.spec.ts
# ==============================================================================
Today Asks Who, Session And Access Together, Each Once At 1440
    [Tags]    spec:cold-start
    Check Sign In Reads Once    protected/today    \\S    1440    900

Requests Asks Who, Session And Access Together, Each Once At 1440
    [Tags]    spec:cold-start
    Check Sign In Reads Once    protected/requests    (?i)request    1440    900

Display Settings Asks Who, Session And Access Together, Each Once At 1440
    [Tags]    spec:cold-start
    Check Sign In Reads Once    protected/settings/display    (?i)display    1440    900

Until The Session Is Confirmed Nothing Of The Page Shows Or Is Asked At 1440
    [Tags]    spec:cold-start
    Check Nothing Before The Session    1440    900

A Session That Ran Out Sees No Page And No Menu At 1440
    [Tags]    spec:cold-start
    Check Refused Sees No Page    401    1440    900

A Disabled Account Sees No Page And No Menu At 1440
    [Tags]    spec:cold-start
    Check Refused Sees No Page    403    1440    900

A General User Who Opens An Admin Page Never Sees It At 1440
    [Tags]    spec:cold-start
    Check General User Never Sees Admin    1440    900

Today Asks Who, Session And Access Together, Each Once At 768
    [Tags]    spec:cold-start
    Check Sign In Reads Once    protected/today    \\S    768    1024

Requests Asks Who, Session And Access Together, Each Once At 768
    [Tags]    spec:cold-start
    Check Sign In Reads Once    protected/requests    (?i)request    768    1024

Display Settings Asks Who, Session And Access Together, Each Once At 768
    [Tags]    spec:cold-start
    Check Sign In Reads Once    protected/settings/display    (?i)display    768    1024

Until The Session Is Confirmed Nothing Of The Page Shows Or Is Asked At 768
    [Tags]    spec:cold-start
    Check Nothing Before The Session    768    1024

A Session That Ran Out Sees No Page And No Menu At 768
    [Tags]    spec:cold-start
    Check Refused Sees No Page    401    768    1024

A Disabled Account Sees No Page And No Menu At 768
    [Tags]    spec:cold-start
    Check Refused Sees No Page    403    768    1024

A General User Who Opens An Admin Page Never Sees It At 768
    [Tags]    spec:cold-start
    Check General User Never Sees Admin    768    1024

Today Asks Who, Session And Access Together, Each Once At 390
    [Tags]    spec:cold-start
    Check Sign In Reads Once    protected/today    \\S    390    844

Requests Asks Who, Session And Access Together, Each Once At 390
    [Tags]    spec:cold-start
    Check Sign In Reads Once    protected/requests    (?i)request    390    844

Display Settings Asks Who, Session And Access Together, Each Once At 390
    [Tags]    spec:cold-start
    Check Sign In Reads Once    protected/settings/display    (?i)display    390    844

Until The Session Is Confirmed Nothing Of The Page Shows Or Is Asked At 390
    [Tags]    spec:cold-start
    Check Nothing Before The Session    390    844

A Session That Ran Out Sees No Page And No Menu At 390
    [Tags]    spec:cold-start
    Check Refused Sees No Page    401    390    844

A Disabled Account Sees No Page And No Menu At 390
    [Tags]    spec:cold-start
    Check Refused Sees No Page    403    390    844

A General User Who Opens An Admin Page Never Sees It At 390
    [Tags]    spec:cold-start
    Check General User Never Sees Admin    390    844

# ==============================================================================
# page-weight.spec.ts (perf-availability, perf-opsmap; desktop Chromium)
# ==============================================================================
Equipment Availability Chart Stays Light, Under 2,500 Elements At 1440
    [Tags]    spec:page-weight
    Check Availability Chart Stays Light    protected/availability/equipment/chart

Personnel Availability Chart Stays Light, Under 2,500 Elements At 1440
    [Tags]    spec:page-weight
    Check Availability Chart Stays Light    protected/availability/personnel/chart

Capacity Availability Stays Light And A Row Far Down Still Offers Every Status At 1440
    [Tags]    spec:page-weight
    Check Capacity Availability Stays Light

Operations Map Reads Its Pictures From Memory And Draws None Again On A Second Visit At 1440
    [Tags]    spec:page-weight
    Check Map Reads Pictures From Memory

# ==============================================================================
# requests-one-read.spec.ts (requests-dup-reads)
# ==============================================================================
Requests Sends Each Distinct Read Once On Load At 1440
    [Tags]    spec:requests-one-read
    Check Each Distinct Read Once    protected/requests    ${False}    1440    900

Requests With More Filters Sends Each Distinct Read Once On Load At 1440
    [Tags]    spec:requests-one-read
    Check Each Distinct Read Once    protected/requests?late=true    ${True}    1440    900

Today Sends Each Distinct Read Once On Load At 1440
    [Tags]    spec:requests-one-read
    Check Each Distinct Read Once    protected/today?view=today    ${True}    1440    900

Requests Sends Each Distinct Read Once On Load At 768
    [Tags]    spec:requests-one-read
    Check Each Distinct Read Once    protected/requests    ${False}    768    1024

Requests With More Filters Sends Each Distinct Read Once On Load At 768
    [Tags]    spec:requests-one-read
    Check Each Distinct Read Once    protected/requests?late=true    ${True}    768    1024

Today Sends Each Distinct Read Once On Load At 768
    [Tags]    spec:requests-one-read
    Check Each Distinct Read Once    protected/today?view=today    ${True}    768    1024

Requests Sends Each Distinct Read Once On Load At 390
    [Tags]    spec:requests-one-read
    Check Each Distinct Read Once    protected/requests    ${False}    390    844

Requests With More Filters Sends Each Distinct Read Once On Load At 390
    [Tags]    spec:requests-one-read
    Check Each Distinct Read Once    protected/requests?late=true    ${True}    390    844

Today Sends Each Distinct Read Once On Load At 390
    [Tags]    spec:requests-one-read
    Check Each Distinct Read Once    protected/today?view=today    ${True}    390    844

# ==============================================================================
# shared-reads-one-read.spec.ts (shared-reads)
# ==============================================================================
Today Reads The User, Their Settings And Their Units Once At 1440
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/today    1440    900

Requests Reads The User, Their Settings And Their Units Once At 1440
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/requests    1440    900

Missions Reads The User, Their Settings And Their Units Once At 1440
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/missions    1440    900

Dispatch Reads The User, Their Settings And Their Units Once At 1440
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/dispatch    1440    900

Records Reads The User, Their Settings And Their Units Once At 1440
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/records/personnel    1440    900

Today Reads The User, Their Settings And Their Units Once At 768
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/today    768    1024

Requests Reads The User, Their Settings And Their Units Once At 768
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/requests    768    1024

Missions Reads The User, Their Settings And Their Units Once At 768
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/missions    768    1024

Dispatch Reads The User, Their Settings And Their Units Once At 768
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/dispatch    768    1024

Records Reads The User, Their Settings And Their Units Once At 768
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/records/personnel    768    1024

Today Reads The User, Their Settings And Their Units Once At 390
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/today    390    844

Requests Reads The User, Their Settings And Their Units Once At 390
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/requests    390    844

Missions Reads The User, Their Settings And Their Units Once At 390
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/missions    390    844

Dispatch Reads The User, Their Settings And Their Units Once At 390
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/dispatch    390    844

Records Reads The User, Their Settings And Their Units Once At 390
    [Tags]    spec:shared-reads-one-read
    Check Shared Reads Once    protected/records/personnel    390    844

# ==============================================================================
# sync-watch-log.spec.ts (queue item 516, tcpt-gaps-1213)
# ==============================================================================
The Sync Watch Log Shows What Boxes Sent Up And Took Down, Filtered, With Details At 1440
    [Tags]    spec:sync-watch-log
    Check Sync Watch Log    1440    900

The Sync Watch Log Shows What Boxes Sent Up And Took Down, Filtered, With Details At 768
    [Tags]    spec:sync-watch-log
    Check Sync Watch Log    768    1024

The Sync Watch Log Shows What Boxes Sent Up And Took Down, Filtered, With Details At 390
    [Tags]    spec:sync-watch-log
    Check Sync Watch Log    390    844

# ==============================================================================
# press-kept.spec.ts (the press guard)
# ==============================================================================
World Clocks Opens Though The Bar Moves It While Pressed At 1440
    [Tags]    spec:press-kept
    Check Kept Press Opens World Clocks

Save Changes On A TMR Saves It Once Though It Moves While Pressed At 1440
    [Tags]    spec:press-kept
    Check Kept Press Saves Once

With The Guard Off, As On Every Site Until Turned On, It Is Not Loaded And The Press Is Lost At 1440
    [Tags]    spec:press-kept
    Check Guard Off Press Lost

Approve, Drawn Again Under The Finger, Is Never Pressed For The User At 1440
    [Tags]    spec:press-kept
    Check Redrawn Approve Never Pressed

A Press Dragged Off A Control That Moved Stays Undone At 1440
    [Tags]    spec:press-kept
    Check Dragged Press Stays Undone

More Details On The Map Card Opens The Full Card For A Finger At 390
    [Tags]    spec:press-kept
    Check Tap On Map Card More Details

A Tap Counts When The Row Above The Button Arrives Under The Finger At 390
    [Tags]    spec:press-kept
    Check Tap Counts When Row Arrives

The Press Check In Display Settings Counts A Sliding Button Once And A Replaced One Never At 390
    [Tags]    spec:press-kept
    Check Display Settings Press Check

# ==============================================================================
# press-steady.spec.ts (dead presses)
# ==============================================================================
The Bottom Bar Clock Stays Where It First Shows When The Session Countdown Arrives At 1440
    [Tags]    spec:press-steady
    Check Clock Stays When Countdown Arrives

Save Changes On A TMR Keeps Its Place When The Route Arrives While It Is Pressed At 1440
    [Tags]    spec:press-steady    mock_only
    Check Save Keeps Place When Route Arrives

Accept Plan Stays Where It Is When The Weather Check Ends At 1440
    [Tags]    spec:press-steady    mock_only
    Check Accept Plan Stays Put

A Press On Something That Loads Slowly Says It Is Opening, And Opens At 1440
    [Tags]    spec:press-steady
    Check Slow Load Says Opening

*** Keywords ***
# ==============================================================================
# Shared
# ==============================================================================
Open Wp17 Browser
    [Documentation]    Opens the browser at a size (no touch unless told: the specs set their sizes on desktop Chromium),
    ...                with mock roles (mock only), local_user (local only), the runtime monitors when asked, and on live
    ...                the write backstop (${PRESS_WRITES}).
    [Arguments]    ${width}=1440    ${height}=900    ${touch}=${False}    ${roles}=${NONE}    ${extra_roles}=${NONE}
    ...    ${local_user}=${NONE}    ${monitors}=${False}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        ${roles}=    Set Variable    ${NONE}
        ${extra_roles}=    Set Variable    ${NONE}
    END
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    roles=${roles}
    ...    extra_roles=${extra_roles}    local_user=${local_user}    runtime_monitors=${monitors}
    ${is_live}=    Is Live Mode
    IF    ${is_live}    Block App Writes    ${PRESS_WRITES}

Seconds Since
    [Arguments]    ${start}
    ${now}=    Evaluate    time.monotonic() - ${start}    modules=time
    RETURN    ${now}

Main Heading Should Match
    [Documentation]    The first main h1 has text matching ${pattern} (Python regex).
    [Arguments]    ${pattern}    ${timeout}=30s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Main Heading Matches    ${pattern}

Main Heading Matches
    [Arguments]    ${pattern}
    ${text}=    Execute Javascript    const h = document.querySelector('main h1'); return h ? h.textContent.trim() : null;
    Should Not Be Equal    ${text}    ${None}    No main h1 yet.
    Should Match Regexp    ${text}    ${pattern}

# ==============================================================================
# cold-start
# ==============================================================================
Watch Cold Start
    [Documentation]    cold-start's watch(): from the next page load, every API call is noted and the headings and menu
    ...                seen are kept. ${hold}: the sign-in check waits for Let The Sign In Go. ${refuse}: that status
    ...                for every API call (0: none).
    [Arguments]    ${hold}=${False}    ${refuse}=0
    ${on}=    Set Variable If    ${hold}    true    false
    ${script}=    Replace String    ${COLD_WATCH_JS}    __HOLD__    ${on}
    ${script}=    Replace String    ${script}    __REFUSE__    ${refuse}
    Add CDP Init Script    ${script}

Asked
    ${calls}=    Execute Javascript    return window.__asked || [];
    RETURN    ${calls}

Seen
    ${shown}=    Execute Javascript    return window.__seen || [];
    RETURN    ${shown}

Seen Should Contain
    [Arguments]    ${heading}
    ${shown}=    Seen
    Should Contain    ${shown}    ${heading}

Asked Should Be
    [Arguments]    ${expected}
    ${calls}=    Asked
    Should Be Equal    ${calls}    ${expected}

Asked Should Contain One Of
    [Arguments]    @{wanted}
    ${calls}=    Asked
    ${hit}=    Evaluate    any(w in cs for cs, ws in [($calls, $wanted)] for w in ws)
    Should Be True    ${hit}    None of ${wanted} was asked yet: ${calls}

Check Sign In Reads Once
    [Documentation]    Opens ${path} fresh: the first three API calls are GET /session, /me/access and /user (in any order;
    ...                Chromium keeps the session cookie), and each goes out once. Every target: the account's own pages.
    [Arguments]    ${path}    ${heading}    ${width}    ${height}
    Open Wp17 Browser    ${width}    ${height}
    Watch Cold Start
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${path}
    Main Heading Should Match    ${heading}
    # The shell's own reads (notices, menus, the account) all start within this.
    Sleep    1.5s
    ${calls}=    Asked
    ${first}=    Evaluate    sorted($calls[:3])
    ${want}=    Create List    /me/access    /session    /user
    Should Be Equal    ${first}    ${want}    The first three API calls were not the sign-in reads: ${calls}
    FOR    ${once}    IN    @{want}
        ${n}=    Evaluate    $calls.count($once)
        Should Be Equal As Integers    ${n}    1    ${once} went out ${n} times: ${calls}
    END

Check Nothing Before The Session
    [Documentation]    The sign-in check (GET /session) is held: only the three sign-in reads go out, no heading or menu
    ...                shows for a second and "Loading GLADM" is there; let go, the Requests page opens. Every target.
    [Arguments]    ${width}    ${height}
    Open Wp17 Browser    ${width}    ${height}
    Watch Cold Start    hold=${True}
    ${url}=    Build App URL    protected/requests
    Go To    ${url}
    ${before}=    Create List    /session    /me/access    /user
    Wait Until Keyword Succeeds    15s    250ms    Asked Should Be    ${before}
    Sleep    1s
    ${shown}=    Seen
    Should Be Empty    ${shown}    The page showed ${shown} before the session was confirmed.
    Asked Should Be    ${before}
    ${loading}=    Execute Javascript    return document.body.textContent.includes('Loading GLADM');
    Should Be True    ${loading}    "Loading GLADM" is not on the page while the session is checked.
    Execute Javascript    window.__letGo && window.__letGo();
    Wait For App Shell
    Skip If Live Page Denied    Requests
    Main Heading Should Match    (?i)request

Check Refused Sees No Page
    [Documentation]    Every API call answered ${status} in the page (401: a session that ran out; 403: a disabled
    ...                account): the sign-in is asked again (GET /login), and no menu and no Requests heading ever shows.
    ...                Every target (the answers are made in the page; nothing is sent). Live may sign in another way:
    ...                there GET /session counts as the sign-in check too.
    [Arguments]    ${status}    ${width}    ${height}
    Open Wp17 Browser    ${width}    ${height}
    Watch Cold Start    refuse=${status}
    ${url}=    Build App URL    protected/requests
    Go To    ${url}
    ${is_live}=    Is Live Mode
    IF    ${is_live}
        Wait Until Keyword Succeeds    15s    250ms    Asked Should Contain One Of    /login    /session
    ELSE
        Wait Until Keyword Succeeds    15s    250ms    Asked Should Contain One Of    /login
    END
    Sleep    1.5s
    ${shown}=    Seen
    Should Not Contain    ${shown}    menu    The menu showed for ${status}: ${shown}
    ${requests}=    Evaluate    [h for h in $shown if re.search(r'(?i)request', h)]    modules=re
    Should Be Empty    ${requests}    The Requests page showed for ${status}: ${shown}

Check General User Never Sees Admin
    [Documentation]    A General user opens protected/admin/users: GLADM goes to access denied, only "Users is not
    ...                available to you" shows (never the Users page) and GET /user/all is never asked. Mock: the
    ...                GENERALUSER role; local: demo.generaluser; live: the account, skipped when it may open Users.
    [Arguments]    ${width}    ${height}
    Open Wp17 Browser    ${width}    ${height}    roles=["GENERALUSER"]    local_user=${LOCAL_GENERAL_USER_LOGIN}
    Watch Cold Start
    ${url}=    Build App URL    protected/admin/users
    Go To    ${url}
    Wait For Loader Dismissed
    ${is_live}=    Is Live Mode
    IF    ${is_live}
        ${denied}=    Run Keyword And Return Status    Wait For Url Pattern    accessdenied    10
        Skip If    not ${denied}    The live account may open Users, so it is not a General user here.
    ELSE
        Wait For Url Pattern    accessdenied    20
    END
    Sleep    0.5s
    # The refusal's heading can land a moment after the address changes (seen at 390 on local): wait for it.
    Wait Until Keyword Succeeds    10s    250ms    Seen Should Contain    Users is not available to you
    ${shown}=    Seen
    ${users}=    Evaluate    [h for h in $shown if re.match(r'(?i)users', h) and not re.search(r'(?i)not available to you', h)]    modules=re
    Should Be Empty    ${users}    The Users page showed: ${shown}
    Should Contain    ${shown}    Users is not available to you
    ${calls}=    Asked
    ${all}=    Evaluate    [c for c in $calls if c.startswith('/user/all')]
    Should Be Empty    ${all}    GET /user/all was asked: ${calls}

# ==============================================================================
# page-weight
# ==============================================================================
Elements In Main
    ${n}=    Execute Javascript    const m = document.querySelector('main#main-content'); return m ? m.querySelectorAll('*').length : -1;
    RETURN    ${n}

Settled Count
    [Documentation]    The count of ${css} once it is above 0 and the same for a second (0 after ${timeout} s).
    [Arguments]    ${css}    ${timeout}=20
    ${start}=    Evaluate    time.monotonic()    modules=time
    ${last}=    Set Variable    -1
    WHILE    True    limit=200
        ${n}=    Get Element Count    css:${css}
        IF    ${n} > 0 and ${n} == ${last}    RETURN    ${n}
        ${took}=    Seconds Since    ${start}
        IF    ${took} > ${timeout}    RETURN    ${n}
        ${last}=    Set Variable    ${n}
        Sleep    1s
    END

Check Availability Chart Stays Light
    [Documentation]    With sub-units, the chart draws a day chart per row and day (mock: 25 rows x 5 days = 125) and main
    ...                holds under 2,500 elements; the hour under the mouse says its entry and goes when the mouse leaves
    ...                the day (#640). Local and live: the site's own rows, under the same 20 elements per day chart
    ...                (2,500 for 125), never less than 2,500; skipped when there are no rows.
    [Arguments]    ${path}
    Open Wp17 Browser
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${path}
    ${box}=    Wait For Role Element    checkbox    Include sub-units    exact=${True}    timeout=30
    ${checked}=    Execute Javascript    const e = arguments[0]; return e.checked === true || e.getAttribute('aria-checked') === 'true';    ARGUMENTS    ${box}
    IF    not ${checked}    Click Element    ${box}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Css Count Should Be    [data-slot="hour-dots-chart"]    125    timeout=20s
        ${charts}=    Set Variable    125
    ELSE
        ${charts}=    Settled Count    [data-slot="hour-dots-chart"]
        Skip If    ${charts} == 0    This site's chart has no rows to draw.
    END
    ${limit}=    Evaluate    max(2500, 2500 * ${charts} / 125)
    ${n}=    Elements In Main
    Should Be True    ${n} < ${limit}    Main holds ${n} elements for ${charts} day charts (limit ${limit}).
    ${first}=    Element Box    [data-slot="hour-dots-chart"]
    ${x}=    Evaluate    ${first}[x] + 40
    ${y}=    Evaluate    ${first}[y] + 50
    Mouse Move To Point    ${x}    ${y}
    Wait Until Keyword Succeeds    10s    250ms    Element Text Should Match    css:[data-slot="hour-tooltip"]    Available|Status:${SPACE}
    ${away}=    Evaluate    ${first}[y] - 60
    Mouse Move To Point    ${x}    ${away}
    Css Count Should Be    [data-slot="hour-tooltip"]    0

Capacity Selects Css
    RETURN    main#main-content table[aria-label="Vehicle availability, next 5 days"] select[data-grid-cell]

Option Count
    [Arguments]    ${select}
    ${n}=    Execute Javascript    return arguments[0].querySelectorAll('option').length;    ARGUMENTS    ${select}
    RETURN    ${n}

Option Count Should Be Above
    [Arguments]    ${select}    ${floor}
    ${n}=    Option Count    ${select}
    Should Be True    ${n} > ${floor}    The far row offers ${n} statuses.

Check Capacity Availability Stays Light
    [Documentation]    Capacity availability with sub-units: main holds under 4,900 elements (mock: about 62 trucks x 5
    ...                days); a row far down offers its one chosen status until it is near the screen, then every status,
    ...                its value kept. Local and live: the same limit per day cell (4,900 for 310), never less; skipped
    ...                when there are no trucks.
    Open Wp17 Browser
    Goto E2E App    protected/capacity?view=availability&sub=true
    Skip If Live Page Denied    Capacity
    ${table}=    Wait For Role Element    table    Vehicle availability, next 5 days    exact=${True}    within=main#main-content    timeout=30
    ${css}=    Capacity Selects Css
    ${has}=    Run Keyword And Return Status    Wait Until Page Contains Element    css:${css}    timeout=20s
    ${is_mock}=    Is Mock Mode
    IF    not ${has} and not ${is_mock}    Skip    This site has no trucks in Capacity availability.
    Wait Until Element Is Enabled    css:${css}    timeout=20s
    ${cells}=    Get Element Count    css:${css}
    ${limit}=    Evaluate    4900 if ${is_mock} else max(4900, 4900 * ${cells} / 310)
    ${n}=    Elements In Main
    Should Be True    ${n} < ${limit}    Main holds ${n} elements for ${cells} day cells (limit ${limit}).
    ${all}=    Get WebElements    css:${css}
    ${far}=    Set Variable    ${all}[-1]
    ${value}=    Field Value    ${far}
    ${options}=    Option Count    ${far}
    Should Be Equal As Integers    ${options}    1    The far row offers ${options} statuses before it is near the screen.
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${far}
    Wait Until Keyword Succeeds    10s    250ms    Option Count Should Be Above    ${far}    5
    ${after}=    Field Value    ${far}
    Should Be Equal    ${after}    ${value}

Canvas Reads
    ${reads}=    Execute Javascript    return Object.assign({}, window.__reads || {reads: 0, slow: 0});
    RETURN    ${reads}

Go In The App
    [Documentation]    Away inside the app (history, not a reload): ${path} under the site's app path.
    [Arguments]    ${path}
    Execute Javascript
    ...    const app = location.pathname.replace(/[/]protected([/].*)?$/, '');
    ...    window.history.pushState({}, '', app + '/' + arguments[0]);
    ...    window.dispatchEvent(new PopStateEvent('popstate'));
    ...    ARGUMENTS    ${path}

Check Map Reads Pictures From Memory
    [Documentation]    perf-opsmap: once the markers are drawn and nothing more is read for a second, no picture was read
    ...                from a canvas on the graphics card; away (Me) and back inside the app the map is made again but
    ...                its pictures are not read again. Local and live: the site's own markers; skipped when the map
    ...                draws no picture.
    Open Wp17 Browser
    Add CDP Init Script    ${CANVAS_READS_JS}
    Goto E2E App    protected/map
    Skip If Live Page Denied    the Operations map
    Wait Until Element Is Visible    css:.maplibregl-canvas    timeout=30s
    ${is_mock}=    Is Mock Mode
    ${start}=    Evaluate    time.monotonic()    modules=time
    ${settled}=    Canvas Reads
    WHILE    True    limit=40
        Sleep    1s
        ${now}=    Canvas Reads
        IF    ${now}[reads] > 0 and ${now}[reads] == ${settled}[reads]    BREAK
        ${settled}=    Set Variable    ${now}
        ${took}=    Seconds Since    ${start}
        IF    ${took} > 30 and ${now}[reads] == 0 and not ${is_mock}
            Skip    The map drew no picture on this site (no markers).
        END
        IF    ${took} > 30    Fail    The map's picture reads did not settle: ${now}
    END
    ${settled}=    Set Variable    ${now}
    Should Be Equal As Integers    ${settled}[slow]    0    ${settled}[slow] of ${settled}[reads] picture reads came from a canvas on the graphics card.
    Go In The App    protected/me
    Wait Until Page Does Not Contain Element    css:.maplibregl-canvas    timeout=15s
    Go In The App    protected/map
    Wait Until Element Is Visible    css:.maplibregl-canvas    timeout=30s
    Sleep    2s
    ${again}=    Canvas Reads
    Should Be Equal As Integers    ${again}[reads]    ${settled}[reads]    The second visit read ${again}[reads] pictures, the first ${settled}[reads].

# ==============================================================================
# requests-one-read, shared-reads-one-read
# ==============================================================================
Api Reads
    [Documentation]    Every API call the page sent (the runtime monitors' capture), as "METHOD /path?query body" with the
    ...                site's API base left out.
    ${reads}=    Execute Javascript
    ...    ${API_PATH_JS}
    ...    return ((window.__gladmE2E && window.__gladmE2E.fetches) || []).map((f) => {
    ...      const u = new URL(f.url, location.href); const p = apiPath(u);
    ...      return p === null ? null : (f.method + ' ' + p + u.search + ' ' + (f.body == null ? '' : f.body)).trim();
    ...    }).filter((r) => r !== null);
    RETURN    ${reads}

Reads Once Settled
    [Documentation]    The page's API calls once none has gone out for 1.5 s and one matches ${needed} (a regex): live pages
    ...                settle in waves, and the shell can be up before the page's own reads start.
    ...                ${counted} (a regex on the address, as the requests-one-read spec's OWNED): only those reads count
    ...                toward the quiet (other pages' polls, such as the shell's, keep going); empty: every read counts.
    [Arguments]    ${needed}    ${timeout}=25    ${counted}=${EMPTY}
    ${start}=    Evaluate    time.monotonic()    modules=time
    ${seen}=    Set Variable    ${-1}
    WHILE    True    limit=100
        Sleep    1.5s
        ${reads}=    Api Reads
        ${n}=    Evaluate    len([r for c, rs in [($counted, $reads)] for r in rs if not c or re.search(c, r.split(' ')[1].split('?')[0])])    modules=re
        ${has}=    Evaluate    any(re.search(n, r) for n, rs in [($needed, $reads)] for r in rs)    modules=re
        IF    ${n} == ${seen} and ${has}    RETURN    ${reads}
        ${seen}=    Set Variable    ${n}
        ${took}=    Seconds Since    ${start}
        IF    ${took} > ${timeout}    Fail    The page's reads did not settle in ${timeout} s: ${reads}
    END

Check Each Distinct Read Once
    [Documentation]    The reads the Requests and Today pages own (requests: list, search, counts, lookups; and GET /units)
    ...                go out once each on load, counted per method + address + body; GET /units once; the list from
    ...                POST /transportation-requests/search (more than one distinct search) when ${search}, else none.
    ...                Every target: the account's own pages. Today opens as protected/today?view=today: Home shows the
    ...                brief or All areas by the user's last choice or their job (demo.all: All areas), the spec's Today
    ...                is the brief.
    [Arguments]    ${path}    ${search}    ${width}    ${height}
    Open Wp17 Browser    ${width}    ${height}    monitors=${True}
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${path}
    ${all}=    Reads Once Settled    /transportation-requests    counted=^/(transportation-requests|units$)
    # The reads these pages own (the spec's OWNED): any under /transportation-requests, and /units itself.
    ${reads}=    Evaluate    [r for r in $all if (lambda p: p.startswith('/transportation-requests') or p == '/units')(r.split(' ')[1].split('?')[0])]
    ${repeated}=    Evaluate    sorted(f'{rs.count(r)}x {r}' for rs in [$reads] for r in set(rs) if rs.count(r) > 1)
    ${listed}=    Evaluate    '\\n'.join($reads)
    Should Be Empty    ${repeated}    Reads sent more than once:\n${listed}
    ${units}=    Evaluate    [r for r in $reads if r.startswith('GET /units')]
    Length Should Be    ${units}    1    GET /units went out ${units}
    ${searches}=    Evaluate    [r for r in $reads if r.startswith('POST /transportation-requests/search')]
    ${n}=    Get Length    ${searches}
    IF    ${search}
        Should Be True    ${n} > 1    The page sent ${n} searches (more than one distinct one expected):\n${listed}
    ELSE
        Should Be Empty    ${searches}    The page searched though no filter asks for it:\n${listed}
    END

Check Shared Reads Once
    [Documentation]    Who the user is (GET /user), their settings (GET /user/{id}/settings) and their units (GET /units)
    ...                go out once each per page load, whoever on the page reads them. Every target: the account's pages.
    [Arguments]    ${path}    ${width}    ${height}
    Open Wp17 Browser    ${width}    ${height}    monitors=${True}
    Goto E2E App    ${path}
    Skip If Live Page Denied    ${path}
    ${calls}=    Reads Once Settled    /user/\\d+/settings
    ${counts}=    Evaluate
    ...    (lambda keys: {k: keys.count(k) for k in set(keys)})([re.sub(r'^/user/\\d+/settings$', '/user/{id}/settings', c.split(' ')[1]) for c in $calls if c.split(' ')[0] == 'GET' and re.fullmatch(r'/(user|user/\\d+/settings|units)', c.split(' ')[1])])
    ...    modules=re
    ${want}=    Create Dictionary    /user=${1}    /user/{id}/settings=${1}    /units=${1}
    ${listed}=    Evaluate    '\\n'.join($calls)
    Should Be Equal    ${counts}    ${want}    Shared reads per page load:\n${listed}

# ==============================================================================
# sync-watch-log
# ==============================================================================
Sync Count Text
    ${text}=    Execute Javascript    const p = document.querySelector('[data-slot="sync-watch-count"]'); return p ? p.textContent.trim() : '';
    RETURN    ${text}

Sync Count Should Be
    [Arguments]    ${expected}
    Wait Until Keyword Succeeds    15s    250ms    Css Text Should Be    [data-slot="sync-watch-count"]    ${expected}

Sync Count Should Match
    Wait Until Keyword Succeeds    15s    250ms    Css Text Should Match    [data-slot="sync-watch-count"]    ${COUNT_RE}

Sync Select
    [Arguments]    ${section}    ${label}
    ${select}=    Labelled Control    ${section}    ${label}    exact=${True}
    RETURN    ${select}

Sync Log State
    [Documentation]    What the opened log shows: count (its list), off (the "Sync is off" card), refused (403) or none yet.
    ${state}=    Execute Javascript
    ...    const s = document.querySelector('[data-slot="sync-watch-log"]'); if (!s) return 'none';
    ...    if (s.querySelector('[data-slot="sync-watch-count"]')) return 'count';
    ...    if ([...s.querySelectorAll('h3')].some((h) => h.textContent.trim() === 'Sync is off on this site')) return 'off';
    ...    const alert = s.querySelector('[role="alert"]'); if (alert) return 'alert: ' + alert.textContent.trim();
    ...    return 'none';
    Should Not Be Equal    ${state}    none    The sync watch log has not loaded.
    RETURN    ${state}

Should Fit The Screen
    [Arguments]    ${element}    ${width}    ${what}
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${element}
    Element Should End Inside Width    ${element}    ${width}    ${what}

Check Sync Watch Log
    [Documentation]    A System Support admin opens System health's Sync watch log. Mock: what boxes sent up (MEDEVAC first,
    ...                page 1 of 2, the patient-details note), the summary by box and kind (a table, a card per line on a
    ...                phone) whose Show narrows the list to T08's unit notice, MEDEVAC only, one box, everything inside
    ...                the screen and axe clean, group T08 #12's details, and Taken down (2 groups, delivered to T07).
    ...                Local (demo.all, System Support) and live (the account; skipped without System Support): the
    ...                site's own log. With sync off, its one card (no filters) fits and is axe clean; with entries, the
    ...                count's wording, the Kind filter, the filters inside the screen, axe, the first group's details
    ...                and Taken down. Read-only.
    [Arguments]    ${width}    ${height}
    ${phone}=    Evaluate    int($width) < 640
    ${touch}=    Evaluate    int($width) < 768
    Open Wp17 Browser    ${width}    ${height}    touch=${touch}    extra_roles=["SystemSupportPersonnel"]
    Goto E2E App    protected/admin/system/health
    Skip If Live Page Denied    System health
    ${section}=    Wait For Role Element    region    Sync watch log    exact=${True}    timeout=30
    Click Role Element    button    Show the sync watch log    exact=${True}    within=${section}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Check Mock Sync Watch Log    ${section}    ${width}    ${phone}
    ELSE
        Check Site Sync Watch Log    ${section}    ${width}
    END

Check Mock Sync Watch Log
    [Arguments]    ${section}    ${width}    ${phone}
    ${list}=    Wait For Role Element    list    Change groups    exact=${True}    within=${section}    timeout=20
    ${first}=    Wait For Role Element    listitem    within=${list}
    Wait Until Element Contains    ${first}    MEDEVAC
    Scope Text Should Match    ${section}    change groups · page 1 of 2
    Element Should Contain    ${section}    its patient details stay on the box for now
    IF    ${phone}
        ${summary}=    Wait For Role Element    list    Sent up by box and kind    exact=${True}    within=${section}
    ELSE
        ${summary}=    Wait For Role Element    region    Sent up by box and kind    exact=${True}    within=${section}
    END
    Element Should Be Visible    ${summary}
    Element Should Contain    ${summary}    Content not known
    ${show_t08}=    Wait For Role Element    button    Show Unit notice from T08    exact=${True}    within=${summary}
    Should Fit The Screen    ${show_t08}    ${width}    Show Unit notice from T08
    Element Should End Inside Width    ${summary}    ${width}    The summary by box and kind
    Click Element    ${show_t08}
    Sync Count Should Be    1 change group · page 1 of 1
    ${kind}=    Sync Select    ${section}    Kind
    ${box}=    Sync Select    ${section}    Box
    Field Value Should Be    ${kind}    UNIT_NOTICE
    Field Value Should Be    ${box}    T08
    Select From List By Value    ${box}    ${EMPTY}

    # MEDEVAC only.
    Select From List By Value    ${kind}    MEDEVAC
    Sync Count Should Be    1 change group · page 1 of 1

    # One box.
    Select From List By Value    ${kind}    ${EMPTY}
    Select From List By Value    ${box}    T08
    Sync Count Should Be    1 change group · page 1 of 1
    ${list}=    Wait For Role Element    list    Change groups    exact=${True}    within=${section}
    ${first}=    Wait For Role Element    listitem    within=${list}
    Wait Until Element Contains    ${first}    Unit notice

    # Every row and filter fits the screen.
    ${when}=    Sync Select    ${section}    When
    Should Fit The Screen    ${kind}    ${width}    The Kind filter
    Should Fit The Screen    ${when}    ${width}    The When filter
    Should Fit The Screen    ${first}    ${width}    The first change group
    Run Accessibility Audit    include_selector=[data-slot="sync-watch-log"]

    # The group in full.
    Click Role Element    button    within=${first}
    ${sheet}=    Wait For Role Element    dialog    /Change group T08 #12/
    Verify Role Element Visible    heading    What it carried    exact=${True}    within=${sheet}
    Wait Until Element Contains    ${sheet}    Unit notice (unit_messages)
    Element Should Contain    ${sheet}    never the records' contents
    Press Keys    None    ESCAPE
    Verify Role Element Hidden    dialog    /Change group T08 #12/

    # What boxes took down.
    Select From List By Value    ${box}    ${EMPTY}
    Click Role Element    radio    Taken down by boxes    exact=${True}    within=${section}
    Sync Count Should Be    2 change groups · page 1 of 1
    ${list}=    Wait For Role Element    list    Change groups    exact=${True}    within=${section}
    ${first}=    Wait For Role Element    listitem    within=${list}
    Wait Until Element Contains    ${first}    Delivered
    Element Should Contain    ${first}    to T07

Check Site Sync Watch Log
    [Arguments]    ${section}    ${width}
    ${state}=    Wait Until Keyword Succeeds    20s    500ms    Sync Log State
    IF    $state.startswith('alert')
        ${is_live}=    Is Live Mode
        Skip If    ${is_live} and 'System Support' in $state    The live account is not System Support Personnel: ${state}
        Fail    The sync watch log did not load: ${state}
    END
    IF    $state == 'off'
        # Sync off and nothing ever logged: one card says so and what fills it, instead of filters that match nothing.
        Verify Role Element Visible    link    How sync works (guide)    exact=${True}    within=${section}
        ${filters}=    Get Element Count    css:[data-slot="sync-watch-filters"]
        Should Be Equal As Integers    ${filters}    0    Sync is off but the log shows its filters.
        Should Fit The Screen    ${section}    ${width}    The sync watch log
        Run Accessibility Audit    include_selector=[data-slot="sync-watch-log"]
        Pass Execution    Sync is off on this site: its one card was checked (the mock's boxes and groups are not here).
    END
    Sync Count Should Match
    ${kind}=    Sync Select    ${section}    Kind
    ${when}=    Sync Select    ${section}    When
    Select From List By Value    ${kind}    MEDEVAC
    Sync Count Should Match
    Select From List By Value    ${kind}    ${EMPTY}
    Sync Count Should Match
    Should Fit The Screen    ${kind}    ${width}    The Kind filter
    Should Fit The Screen    ${when}    ${width}    The When filter
    ${items}=    Get Element Count    css:[data-slot="sync-watch-entries"] > li
    IF    ${items} > 0
        ${first}=    Get WebElement    css:[data-slot="sync-watch-entries"] > li
        Should Fit The Screen    ${first}    ${width}    The first change group
    END
    Run Accessibility Audit    include_selector=[data-slot="sync-watch-log"]
    IF    ${items} > 0
        Click Role Element    button    within=[data-slot="sync-watch-entries"] > li
        ${sheet}=    Wait For Role Element    dialog    /^Change group/
        Verify Role Element Visible    heading    What it carried    exact=${True}    within=${sheet}    timeout=20
        Press Keys    None    ESCAPE
        Verify Role Element Hidden    dialog    /^Change group/
    END
    Click Role Element    radio    Taken down by boxes    exact=${True}    within=${section}
    Sync Count Should Match
    ${down}=    Get Element Count    css:[data-slot="sync-watch-entries"] > li
    IF    ${down} > 0
        Wait Until Element Contains    css:[data-slot="sync-watch-entries"] > li    Delivered
    END

# ==============================================================================
# press-kept, press-steady
# ==============================================================================
Kept Presses Switch
    [Documentation]    The press guard's switch for every page load from now: the mock's own (gladm.mock.features, on only;
    ...                off is its default) or, on local and live, GET /system/features answered in the page.
    [Arguments]    ${on}=${True}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        IF    ${on}    Set LocalStorage On Init    gladm.mock.features    {"enableKeptPresses": true}
    ELSE
        ${value}=    Set Variable If    ${on}    true    false
        ${script}=    Replace String    ${KEPT_FEATURES_JS}    __ON__    ${value}
        Add CDP Init Script    ${script}
    END

Guard Should Be Loaded
    Wait Until Keyword Succeeds    15s    250ms    Element Attribute Value Should Be    css:html    data-press-guard    on

Control Middle When Still
    [Documentation]    press-kept's middleOf(): waits until ${control} is in view, stays in one place for 400 ms and nothing
    ...                lies over its middle; returns that middle [x, y].
    [Arguments]    ${control}
    ${start}=    Evaluate    time.monotonic()    modules=time
    ${last}=    Set Variable    ${EMPTY}
    WHILE    True    limit=200
        ${now}=    Execute Javascript    ${STILL_JS}    ARGUMENTS    ${control}
        IF    $now == $last and $now.endswith('true]')    BREAK
        ${last}=    Set Variable    ${now}
        ${took}=    Seconds Since    ${start}
        IF    ${took} > 25    Fail    The control did not stay in one place with nothing over it: ${now}
        Sleep    0.4s
    END
    ${box}=    Element Box    ${control}
    ${x}=    Evaluate    ${box}[x] + ${box}[width] / 2
    ${y}=    Evaluate    ${box}[y] + ${box}[height] / 2
    RETURN    ${x}    ${y}

Moves When Touched
    [Arguments]    ${control}    ${above}=${NONE}    ${px}=160
    IF    $above is None
        ${above}=    Set Variable    ${control}
    END
    Execute Javascript    ${MOVES_JS}    ARGUMENTS    ${control}    ${above}    ${px}

Press At
    [Arguments]    ${x}    ${y}
    Mouse Move To Point    ${x}    ${y}
    Mouse Down At Point    ${x}    ${y}
    Mouse Up At Point    ${x}    ${y}

Tap At
    [Documentation]    A finger's tap (touch start and end) at a point, as Playwright's touchscreen.tap.
    [Arguments]    ${x}    ${y}
    Execute CDP Command    Input.dispatchTouchEvent    ${{ {'type': 'touchStart', 'touchPoints': [{'x': float($x), 'y': float($y)}]} }}
    Execute CDP Command    Input.dispatchTouchEvent    ${{ {'type': 'touchEnd', 'touchPoints': []} }}

Press As It Moves
    [Documentation]    In the middle of the view, the control moves from under the pointer as it is pressed, then let go.
    [Arguments]    ${control}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${control}
    Moves When Touched    ${control}
    ${x}    ${y}=    Control Middle When Still    ${control}
    Press At    ${x}    ${y}

Saved Note Should Show
    Wait Until Keyword Succeeds    20s    250ms    Page Has Text Matching    ${SAVED_RE}

Saved Note Should Not Show
    ${shown}=    Run Keyword And Return Status    Page Has Text Matching    ${SAVED_RE}
    Should Not Be True    ${shown}    A save was made.

Open TMR Edit Where
    [Documentation]    Mock: TMR 6007's edit, Where step (Supporting: its edit offers Save changes). Local: a Submitted
    ...                TMR of the test's own (demo.all's unit requests it, the other company supports it), deleted in the
    ...                teardown. Live: skipped (the press saves it).
    [Arguments]    ${width}=1440    ${height}=900    ${touch}=${False}
    Require Mock Or Local    The press saves the TMR; the live site is read-only.
    ${is_mock}=    Is Mock Mode
    Open Wp17 Browser    ${width}    ${height}    touch=${touch}
    IF    ${is_mock}
        ${id}=    Set Variable    6007
    ELSE
        Require Writable Target
        ${mine}=    Set Variable    {"id": ${LOCAL_MY_UNIT_ID}}
        ${id}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    30    Submitted    requestingUnit=${mine}
        ...    originatingUnit=${mine}    createdByUnit=${mine}    supportingUnit={"id": ${LOCAL_OTHER_UNIT_ID}}
    END
    RETURN    ${id}

Goto TMR Edit Where
    [Arguments]    ${id}
    Goto E2E App    protected/requests/${id}/edit?step=where
    ${save}=    Wait For Role Element    button    Save changes    exact=${True}    timeout=30
    RETURN    ${save}

Fastest Route Should Arrive
    [Documentation]    Mock: the route for the place arrives (a moment later, moving the buttons by itself). Local has no
    ...                route engine, so nothing arrives to wait for.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    Verify Role Element Visible    cell    Fastest route    exact=${True}    timeout=20

Check Kept Press Opens World Clocks
    [Documentation]    Guard on: the bottom bar's clock is pressed, the bar moves it from under the pointer, and World
    ...                clocks still opens. Every target (nothing is saved).
    Open Wp17 Browser
    Kept Presses Switch    ${True}
    Goto E2E App    protected/today
    Wait Until Element Is Visible    css:[data-slot=bottom-bar-clock]    timeout=15s
    ${clock}=    Get WebElement    css:[data-slot=bottom-bar-clock]
    Wait Until Keyword Succeeds    30s    250ms    Element Text Should Match    css:button[data-slot=session-countdown]    ^Session: \\d
    Guard Should Be Loaded
    ${x}    ${y}=    Control Middle When Still    ${clock}
    Execute Javascript
    ...    arguments[0].addEventListener('pointerdown', () => { const bar = arguments[0].closest('[data-slot=bottom-bar]'); if (bar) { bar.style.paddingRight = '300px'; } });
    ...    ARGUMENTS    ${clock}
    Press At    ${x}    ${y}
    Verify Role Element Visible    dialog    World clocks    exact=${True}

Count Save Clicks
    Execute Javascript
    ...    window.saves = 0;
    ...    document.addEventListener('click', (e) => { const b = e.target instanceof Element ? e.target.closest('button') : null; if (b && b.textContent.trim() === 'Save changes') { window.saves += 1; } });

Check Kept Press Saves Once
    [Documentation]    Guard on: a new place on the TMR's Where step, then Save changes is pressed as it moves from under the
    ...                pointer: it saves, once. Mock: TMR 6007 (the route arrives first); local: the test's own TMR.
    ${id}=    Open TMR Edit Where
    Kept Presses Switch    ${True}
    ${save}=    Goto TMR Edit Where    ${id}
    ${grid}=    Wait For Role Element    textbox    Delivery/Destination Coordinate    exact=${True}    timeout=30
    Input Text    ${grid}    11SMT1000020000
    Execute Javascript    arguments[0].blur();    ARGUMENTS    ${grid}
    Fastest Route Should Arrive
    Guard Should Be Loaded
    Count Save Clicks
    ${save}=    Wait For Role Element    button    Save changes    exact=${True}
    Press As It Moves    ${save}
    Saved Note Should Show
    ${saves}=    Execute Javascript    return window.saves;
    Should Be Equal As Integers    ${saves}    1    Save changes was clicked ${saves} times.

Check Guard Off Press Lost
    [Documentation]    Guard off (the mock's default; local: the switch answered off in the page): the guard is not loaded,
    ...                and Save changes pressed as it moves saves nothing.
    ${id}=    Open TMR Edit Where
    Kept Presses Switch    ${False}
    ${save}=    Goto TMR Edit Where    ${id}
    # The switches are read with the page's first data: long in by the time its form stands still.
    Sleep    2s
    Press As It Moves    ${save}
    Sleep    0.5s
    Saved Note Should Not Show
    ${guard}=    Execute Javascript    return document.documentElement.hasAttribute('data-press-guard');
    Should Not Be True    ${guard}    The press guard is loaded though the switch is off.

Check Redrawn Approve Never Pressed
    [Documentation]    Guard on: a plain list whose Approve is drawn again on every press: the press is never turned into
    ...                a click for the user. Mock: over TMR 6007's edit; local and live: over Today (the page under the
    ...                list does not matter; nothing is saved).
    ${is_mock}=    Is Mock Mode
    Open Wp17 Browser
    Kept Presses Switch    ${True}
    IF    ${is_mock}
        Goto E2E App    protected/requests/6007/edit?step=where
    ELSE
        Goto E2E App    protected/today
    END
    Guard Should Be Loaded
    Execute Javascript
    ...    window.approved = [];
    ...    const list = document.createElement('ul');
    ...    Object.assign(list.style, {position: 'fixed', inset: '200px auto auto 200px', zIndex: '99999', background: '#fff'});
    ...    const draw = () => { list.innerHTML = '<li>TMR 1 <button style="height:44px;width:120px">Approve</button></li>'; list.querySelector('button').addEventListener('click', () => window.approved.push('TMR 1')); };
    ...    draw(); list.addEventListener('pointerdown', draw); document.body.append(list);
    ${approve}=    Wait For Role Element    button    Approve    exact=${True}
    ${x}    ${y}=    Control Middle When Still    ${approve}
    Press At    ${x}    ${y}
    Sleep    0.5s
    ${approved}=    Execute Javascript    return window.approved;
    Should Be Empty    ${approved}    Approve was pressed for the user.

Check Dragged Press Stays Undone
    [Documentation]    Guard on: Save changes moves as it is pressed and the pointer is dragged 40 px off before it is let
    ...                go: nothing is saved, and Save changes stays enabled.
    ${id}=    Open TMR Edit Where
    Kept Presses Switch    ${True}
    ${save}=    Goto TMR Edit Where    ${id}
    Guard Should Be Loaded
    Moves When Touched    ${save}
    ${x}    ${y}=    Control Middle When Still    ${save}
    Mouse Down At Point    ${x}    ${y}
    ${off}=    Evaluate    ${x} + 40
    Mouse Move To Point    ${off}    ${y}    pressed=${True}
    Mouse Up At Point    ${off}    ${y}
    # Longer than the guard waits for the browser's own click.
    Sleep    0.3s
    Element Should Be Enabled    ${save}
    Saved Note Should Not Show

Map Focus Asset
    [Documentation]    Local and live: a vehicle the Operations map draws for the account (the first asset of its own
    ...                GET /operations/map answer), as "asset:<id>"; skips when there is none.
    Goto E2E App    protected/map
    Skip If Live Page Denied    the Operations map
    Wait Until Keyword Succeeds    30s    500ms    Execute Javascript
    ...    if (!((window.__gladmE2E && window.__gladmE2E.fetches) || []).some((f) => /[/]operations[/]map([?]|$)/.test(f.url))) throw new Error('not yet');
    ${id}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const f = window.__gladmE2E.fetches.filter((x) => /[/]operations[/]map([?]|$)/.test(x.url)).pop();
    ...    fetch(f.url, {credentials: 'include'}).then((r) => r.json()).then((d) => { const a = ((d && d.assets) || []).find((x) => x.lat != null && x.lon != null && x.equipmentId); done(a ? a.equipmentId : null); }, () => done(null));
    ${is_live}=    Is Live Mode
    ${gap}=    Set Variable If    ${is_live}    ${EMPTY}    LOCAL STACK GAP: the seed has no equipment positions (asset_positions holds only trackables).${SPACE}
    Skip If    $id is None    ${gap}The Operations map draws no vehicle for this account.
    RETURN    ${id}

Check Tap On Map Card More Details
    [Documentation]    Guard on, a finger at 390: a short line arrives above More details on the map's compact card as it
    ...                is tapped; the full card still opens. Mock: asset 905; local and live: a vehicle the map draws for
    ...                the account (nothing is saved).
    ${is_mock}=    Is Mock Mode
    Open Wp17 Browser    390    844    touch=${True}    monitors=${True}
    Kept Presses Switch    ${True}
    IF    ${is_mock}
        ${id}=    Set Variable    905
    ELSE
        ${id}=    Map Focus Asset
    END
    Goto E2E App    protected/map?focus=asset%3A${id}
    ${more}=    Set Variable    css:[data-slot=ops-quick-sheet] [data-slot=ops-quick-more]
    Wait Until Element Is Visible    ${more}    timeout=20s
    Guard Should Be Loaded
    ${button}=    Get WebElement    ${more}
    ${head}=    Get WebElement    css:[data-slot=ops-quick-head]
    # A short line arriving above it: 160 px could push More details below the screen's edge (the guard leaves it).
    Moves When Touched    ${button}    ${head}    64
    ${x}    ${y}=    Control Middle When Still    ${button}
    Tap At    ${x}    ${y}
    Verify Role Element Visible    region    /^Vehicle: /    timeout=20

Check Tap Counts When Row Arrives
    [Documentation]    Guard on, a finger at 390: a row arrives above Save changes as it is tapped; it still saves.
    ${id}=    Open TMR Edit Where    390    844    ${True}
    Kept Presses Switch    ${True}
    ${save}=    Goto TMR Edit Where    ${id}
    Fastest Route Should Arrive
    Guard Should Be Loaded
    Moves When Touched    ${save}
    ${x}    ${y}=    Control Middle When Still    ${save}
    Tap At    ${x}    ${y}
    Saved Note Should Show

Check Display Settings Press Check
    [Documentation]    Guard on, a finger at 390: Account menu > Display settings, its press check: the sliding button
    ...                counts each of three taps once, the redrawn one counts none of two, and no list row was pressed.
    ...                Every target (the check is on the page only).
    Open Wp17 Browser    390    844    touch=${True}
    Kept Presses Switch    ${True}
    Goto E2E App    protected/today
    Click Role Element    button    /^Account menu/
    Click Role Element    menuitem    Display settings    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Display settings    exact=${True}
    Wait Until Element Is Visible    css:[role=dialog] [data-slot=press-check]    timeout=15s
    Guard Should Be Loaded
    FOR    ${n}    IN    1    2    3
        ${button}=    Get WebElement    css:[data-slot=press-check-moves] button
        Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${button}
        ${x}    ${y}=    Control Middle When Still    ${button}
        Tap At    ${x}    ${y}
        Css Text Should Be    [data-slot=press-check-moves] [role=status]    Tapped ${n}, counted ${n}: good.
    END
    FOR    ${n}    IN    1    2
        ${button}=    Get WebElement    css:[data-slot=press-check-redrawn] button
        ${x}    ${y}=    Control Middle When Still    ${button}
        Tap At    ${x}    ${y}
        Css Text Should Be    [data-slot=press-check-redrawn] [role=status]    Tapped ${n}, counted 0: good.
    END
    Css Text Should Be    [data-slot=press-check-list] [role=status]    No row was pressed: good.

Press Care Loaded
    [Documentation]    The press care loads beside the first page, not with it; its listeners follow its import.
    Wait Until Keyword Succeeds    20s    250ms    Execute Javascript
    ...    if (!performance.getEntriesByType('resource').some((r) => /[/]pressCare[^/]*[.][jt]s/.test(r.name))) throw new Error('not yet');
    Sleep    0.05s

Check Clock Stays When Countdown Arrives
    [Documentation]    The bottom bar's clock stays where it first shows when the session countdown arrives beside it
    ...                (its right edge never changes). Every target.
    Open Wp17 Browser
    Add CDP Init Script    ${CLOCK_WATCH_JS}
    Goto E2E App    protected/today
    Wait Until Element Is Visible    css:[data-slot=bottom-bar-clock]    timeout=15s
    Wait Until Keyword Succeeds    30s    250ms    Element Text Should Match    css:button[data-slot=session-countdown]    ^Session: \\d
    ${at}=    Execute Javascript    return window.clockAt;
    Length Should Be    ${at}    1    The clock moved: its right edge was at ${at}.

Check Save Keeps Place When Route Arrives
    [Documentation]    Mock only (${NO_ROUTE_REASON}): TMR 6007's route answer is held until Save changes is pressed; it
    ...                arrives while pressed, Save changes keeps its place then and moves only after.
    Require Mock Mode    ${NO_ROUTE_REASON}
    Open Wp17 Browser
    Add CDP Init Script    ${HOLD_ROUTE_JS}
    Goto E2E App    protected/requests/6007/edit?step=where
    Press Care Loaded
    ${save}=    Wait For Role Element    button    Save changes    exact=${True}
    Wait Until Element Is Visible    css:[data-slot=route-choice-loading]    timeout=20s
    Execute Javascript
    ...    const el = arguments[0]; window.__moves = null;
    ...    el.addEventListener('pointerdown', () => { const was = el.getBoundingClientRect().top; window.arrives();
    ...      setTimeout(() => { const now = {arrived: window.arrived, whilePressed: el.getBoundingClientRect().top - was};
    ...        setTimeout(() => { window.__moves = Object.assign({}, now, {after: el.getBoundingClientRect().top - was}); }, 1500); }, 300); }, {once: true});
    ...    ARGUMENTS    ${save}
    ${box}=    Element Box    ${save}
    ${x}=    Evaluate    ${box}[x] + ${box}[width] / 2
    ${y}=    Evaluate    ${box}[y] + ${box}[height] / 2
    Mouse Move To Point    ${x}    ${y}
    Mouse Down At Point    ${x}    ${y}
    Wait Until Keyword Succeeds    10s    100ms    Execute Javascript    if (!window.__moves) throw new Error('not yet');
    ${seen}=    Execute Javascript    return window.__moves;
    Mouse Up At Point    ${x}    ${y}
    Should Be True    ${seen}[arrived]    The answer did not come while Save changes was pressed.
    Should Be Equal As Numbers    ${seen}[whilePressed]    0    Save changes moved while it was pressed.
    Should Not Be Equal As Numbers    ${seen}[after]    0    The answer was not shown after (it moves Save changes).

Check Accept Plan Stays Put
    [Documentation]    Mock only (${NO_PLANNER_REASON}): requests 0001 and 0003 planned; Accept plan keeps its place when
    ...                the plan's weather check goes from CHECKING to DONE.
    Require Mock Mode    ${NO_PLANNER_REASON}
    Open Wp17 Browser
    Goto E2E App    protected/requests?bin=all
    FOR    ${seq}    IN    0001    0003
        Click Role Element    checkbox    /^Select T\\d{6}-${seq}$/
    END
    Click Role Element    link    Plan these moves    exact=${True}
    Verify Role Element Visible    heading    Plan moves    level=1    exact=${True}    timeout=20
    Click Role Element    button    Plan    exact=${True}
    Verify Role Element Visible    heading    Your plan    level=1    exact=${True}    timeout=30
    ${accept}=    Wait For Role Element    button    Accept plan    exact=${True}
    Attribute Should Become    css:[data-slot=plan-weather]    data-status    CHECKING
    ${before}=    Element Box    ${accept}
    Attribute Should Become    css:[data-slot=plan-weather]    data-status    DONE    timeout=20s
    Verify Role Element Visible    button    Check again    exact=${True}    within=[data-slot=plan-weather]
    ${after}=    Element Box    ${accept}
    Should Be Equal As Numbers    ${after}[y]    ${before}[y]    Accept plan moved when the weather check ended.

Check Slow Load Says Opening
    [Documentation]    World clocks' code is slowed (Chrome DevTools network conditions: 3 s latency, from after the page
    ...                and its press care loaded, as the spec holds its download back): a press on the bottom bar's clock
    ...                shows "Opening…" until it is there, then World clocks opens and the note goes. Every target
    ...                (nothing is saved). The spec holds the download with a route; Selenium cannot, so the network is
    ...                slowed instead (World clocks is never fetched ahead, so its code is not in yet).
    Open Wp17 Browser
    Goto E2E App    protected/today
    Press Care Loaded
    Wait Until Element Is Visible    css:[data-slot=bottom-bar-clock]    timeout=15s
    Execute CDP Command    Network.enable
    Execute CDP Command    Network.emulateNetworkConditions    ${{ {'offline': False, 'latency': 3000, 'downloadThroughput': -1, 'uploadThroughput': -1} }}
    TRY
        Click Element    css:[data-slot=bottom-bar-clock]
        Wait Until Keyword Succeeds    2.5s    100ms    Element Text Should Be    css:#gl-opening    Opening…
    FINALLY
        Execute CDP Command    Network.emulateNetworkConditions    ${{ {'offline': False, 'latency': 0, 'downloadThroughput': -1, 'uploadThroughput': -1} }}
    END
    Verify Role Element Visible    dialog    World clocks    exact=${True}    timeout=20
    Wait Until Page Does Not Contain Element    css:#gl-opening    timeout=10s
