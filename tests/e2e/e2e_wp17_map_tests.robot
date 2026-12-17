*** Settings ***
Documentation     WP-17: four Operations map specs of gladm/ui e2e, at 1440, 768 and 390:
...               - map-nautical-preset: the built-in "Nautical charts" map preset (#837, #841) turns on the NRL DNC chart
...                 overlay and port facilities, draws them and loads their tiles; Configure map layers and presets lists
...                 them as on with "Not for navigation", and the preset can't be changed or deleted.
...               - map-timeline-events: events on the map's time bar (#860): mission starts and ends and TMRs due as
...                 ticks, Previous / Next event, Shift+[ / Shift+], "Events in this time range"; the hour the weather
...                 forecast starts; weather windows of the go / no-go layer.
...               - map-world-places-1135: Ctrl K and the map's Find list towns by name (GeoNames) and fly the map there.
...               - map-world-ports-836: Layers > World ports (NGA), a port's card, Ctrl K "San Diego".
...               Mock: the spec's own data (the NRL catalog seed gladm.mock.mapConfig, the mock's missions, TMRs, MK23
...               weather windows, towns and ports) and its exact numbers.
...               Local: the stack's own data. The NRL catalog (server V770 + V776), GeoNames cities1000 and the NGA World
...               Port Index ship with the server, so those tests run as on the mock, with the site's own ids and depths.
...               The time bar test checks the map's own missions and TMRs first; when they lack a mission start, a TMR
...               due, an event before now and two after it, the test makes them through the API (a TMR due in 20 h, and
...               a draft mission that started 3 h ago with another TMR on it) and the teardown deletes them. Weather
...               windows: the stack's real weather, so the checks are on the bands, key and list, not the mock's MK23.
...               Live: read-only; the Operations map's saves (the layer choice in the user's settings, presets, map
...               writes) are blocked on live and local, so a test never changes the account's map. A test skips when
...               the live site lacks the data (no NRL catalog, world places or ports, no events in the time range).
...               Not ported: the screenshots and JOURNEY_SHOTS pictures. Mock only: the 2017-edition port (Mombetsu Ko
...               "At least" depths: the bundled list is the current edition; local checks the current-edition card).
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_local_data.resource
Test Teardown     Run Keywords    Delete Created Records As Their Maker    AND    Close E2E Browser
Test Tags         e2e    e2e_wp17_map    wp-17

*** Variables ***
${TRACK_MAPS}         window.__gladmMaps = [];
# Blocked on live and local (non-GET only): the map's saves, so the account's saved layers and presets stay as they are.
${MAP_WRITES}         /operations/|/user/\\d+/settings|/map/presets
${WIDE_BAR}           [data-slot=ops-map-top] [data-slot=ops-time-bar]
${SHEET_BAR}          [data-slot=ops-time-sheet] [data-slot=ops-time-bar]
${WORDS_TIME}         \\d{2} \\w{3} \\d{4} \\d{4}Z

# map-nautical-preset: Chesapeake Bay mouth (south,west,north,east) and the mock's NRL DNC catalog (server V770 + V776).
${CHESAPEAKE}         36.85,-76.25,37.10,-75.90
${NAUTICAL_SEED}      const dnc = (legacy, group, wms) => ({id: group, role: 'overlay', overlayCategory: 'reference',
...                   name: 'NRL DNC - ' + wms, groupName: 'NRL DNC - ' + wms, wmsLayer: wms, wmsLayerKey: String(-group).padStart(24, '0'),
...                   legacyLayerId: legacy, type: 'raster', url: '/map/tiles/' + group + '/{z}/{x}/{y}?v=1&layer=' + wms, scheme: 'xyz',
...                   attribution: 'U.S. Naval Research Laboratory', minZoom: 0, maxZoom: 19, tileSize: 256});
...                   localStorage.setItem('gladm.mock.mapConfig', JSON.stringify({sources: [{name: 'OpenStreetMap', type: 'raster',
...                   url: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', scheme: 'xyz', attribution: 'OpenStreetMap contributors',
...                   minZoom: 0, maxZoom: 19, tileSize: 256, default: true}], overlays: [dnc(-488, -701, 'DNC-AIDSTONAVIGATION-OVERLAY'),
...                   dnc(-490, -702, 'DNC-BASEMAP-OVERLAY'), dnc(-497, -703, 'DNC-HYDROGRAPHY-OVERLAY'), dnc(-502, -704, 'DNC-PORTFACILITIES-OVERLAY')]}));
...                   window.__gladmMaps = [];
${NAUTICAL}           Nautical charts (built-in)

# map-world-places-1135: Twentynine Palms (GeoNames 5404198) and Kandahar (1138336), the same on the mock and the server.
${PALMS_PIN}          focus=pin(%3A|:)34\\.13556_-116\\.05417
${KANDAHAR_PIN}       focus=pin(%3A|:)31\\.61332_65\\.71013
${GEONAMES}           Place names: GeoNames (CC BY 4.0)

# map-world-ports-836: San Diego Bay (south,west,north,east); the bundled list's credit (server world-ports/nga-wpi.properties).
${SAN_DIEGO}          32.6,-117.35,32.8,-117.0
${PORT_CREDIT}        Not for navigation.Source: NGA World Port Index (Pub 150), December 2026 (public domain)
${PORT_CREDIT_2017}   Not for navigation.Source: NGA World Port Index (Pub 150), 2017 edition (public domain)
${PORT_CREDIT_RE}     ^Not for navigation\\.Source: NGA World Port Index \\(Pub 150\\), .+ \\(public domain\\)$
${DEPTH_RE}           \\d+(\\.\\d+)? m \\(\\d+ ft\\)

*** Test Cases ***
# ==============================================================================
# map-nautical-preset.spec.ts
# ==============================================================================
Operations Map Built-In Nautical Charts Preset At 1440
    [Tags]    spec:map-nautical-preset
    Check Nautical Charts Preset    1440    900

Operations Map Built-In Nautical Charts Preset At 768
    [Tags]    spec:map-nautical-preset
    Check Nautical Charts Preset    768    1024

Operations Map Built-In Nautical Charts Preset At 390
    [Tags]    spec:map-nautical-preset
    Check Nautical Charts Preset    390    844

# ==============================================================================
# map-timeline-events.spec.ts
# ==============================================================================
Mission And TMR Events On The Time Bar At 1440
    [Tags]    spec:map-timeline-events
    Check Time Bar Events    1440    900

Mission And TMR Events On The Time Bar At 768
    [Tags]    spec:map-timeline-events    needs-review
    Check Time Bar Events    768    1024

Mission And TMR Events On The Time Bar At 390
    [Tags]    spec:map-timeline-events
    Check Time Bar Events    390    844

With A Weather Layer On The Hour The Forecast Starts Is An Event At 1440
    [Tags]    spec:map-timeline-events
    Check Forecast Start Event

Weather Windows On The Time Bar At 1440
    [Tags]    spec:map-timeline-events
    Check Weather Windows    1440    900

Weather Windows On The Time Bar At 768
    [Tags]    spec:map-timeline-events
    Check Weather Windows    768    1024

Weather Windows On The Time Bar At 390
    [Tags]    spec:map-timeline-events
    Check Weather Windows    390    844

# ==============================================================================
# map-world-places-1135.spec.ts
# ==============================================================================
World Places From Ctrl K And The Map's Find Fly To A Town And Pin It At 1440
    [Tags]    spec:map-world-places-1135
    Check World Places    1440    900

World Places From Ctrl K And The Map's Find Fly To A Town And Pin It At 768
    [Tags]    spec:map-world-places-1135
    Check World Places    768    1024

World Places From Ctrl K And The Map's Find Fly To A Town And Pin It At 390
    [Tags]    spec:map-world-places-1135
    Check World Places    390    844

# ==============================================================================
# map-world-ports-836.spec.ts
# ==============================================================================
World Ports On From Layers With A Port's Card And Ctrl K At 1440
    [Tags]    spec:map-world-ports-836
    Check World Ports    1440    900

World Ports On From Layers With A Port's Card And Ctrl K At 768
    [Tags]    spec:map-world-ports-836    needs-review
    Check World Ports    768    1024

World Ports On From Layers With A Port's Card And Ctrl K At 390
    [Tags]    spec:map-world-ports-836    needs-review
    Check World Ports    390    844

*** Keywords ***
# ==============================================================================
# Shared by this suite
# ==============================================================================
Open WP17 Map
    [Documentation]    Opens the browser at a size (touch below 768 unless told), blocks the map's saves on live and
    ...                local, adds an init script (window.__gladmMaps, mock seeds) and goes to ${path}.
    [Arguments]    ${width}    ${height}    ${path}    ${touch}=${NONE}    ${init_js}=${TRACK_MAPS}
    Open Sized    ${NONE}    ${width}    ${height}    touch=${touch}
    Live Should Not Write    ${MAP_WRITES}
    Add CDP Init Script    ${init_js}
    Goto E2E App    ${path}
    Skip If Live Page Denied    the Operations map

Map Canvas Should Show
    Wait Until Element Is Visible    css:canvas.maplibregl-canvas    timeout=60s

No Sideways Scroll
    ${over}=    Execute Javascript    return document.documentElement.scrollWidth - window.innerWidth;
    Should Be True    ${over} <= 1    The page scrolls sideways by ${over}px.

Axe Clean Within
    [Arguments]    ${scope}
    Dismiss Sonner Notifications
    Run Accessibility Audit    include_selector=${scope}

First Visible
    [Documentation]    The first shown element for a CSS selector (Playwright's filter({visible: true}).first()), or fails.
    [Arguments]    ${css}    ${has_text}=${EMPTY}
    ${el}=    Execute Javascript
    ...    return [...document.querySelectorAll(arguments[0])].find((el) => el.getClientRects().length > 0 && getComputedStyle(el).visibility !== 'hidden' && (el.textContent || '').includes(arguments[1])) || null;
    ...    ARGUMENTS    ${css}    ${has_text}
    Should Not Be Equal    ${el}    ${None}    Nothing shown for ${css} ${has_text}.
    RETURN    ${el}

Wait For First Visible
    [Arguments]    ${css}    ${has_text}=${EMPTY}    ${timeout}=20s
    ${el}=    Wait Until Keyword Succeeds    ${timeout}    250ms    First Visible    ${css}    ${has_text}
    RETURN    ${el}

Is Ticked
    [Arguments]    ${box}
    ${on}=    Execute Javascript
    ...    const el = arguments[0]; return el.checked === true || el.getAttribute('aria-checked') === 'true';
    ...    ARGUMENTS    ${box}
    RETURN    ${on}

Any Role Shown
    [Documentation]    Fails until one of the role / name pairs is shown (Playwright's a.or(b).first() toBeVisible).
    [Arguments]    @{pairs}
    FOR    ${pair}    IN    @{pairs}
        ${n}=    Count Role Elements    ${pair}[0]    ${pair}[1]    exact=${True}
        IF    ${n} > 0    RETURN
    END
    Fail    None of ${pairs} is shown yet.

Role Shown
    [Arguments]    ${role}    ${name}
    ${n}=    Count Role Elements    ${role}    ${name}    exact=${True}
    RETURN    ${n} > 0

Go To Another Page Than The Map
    [Documentation]    The Watch floor's Home (protected/apps/watch opens Today). Live: Today itself, as the live account
    ...                may not have the Watch floor.
    ${is_live}=    Is Live Mode
    IF    ${is_live}
        Goto E2E App    protected/today
    ELSE
        Goto E2E App    protected/apps/watch
    END
    Wait For Url Pattern    /protected/today

Palette Search
    [Arguments]    ${text}
    Open Command Palette With Button
    ${dialog}=    Wait For Role Element    dialog    Search
    Fill Role Element    combobox    ${NONE}    ${text}    within=${dialog}
    RETURN    ${dialog}

# ==============================================================================
# map-nautical-preset
# ==============================================================================
Raster Overlays On Map
    [Documentation]    The newest map's raster overlay layers, and whether all their tiles have loaded (or failed).
    ${r}=    Execute Javascript
    ...    const map = (window.__gladmMaps || []).slice(-1)[0];
    ...    if (!map) return {layers: [], loaded: false};
    ...    const layers = map.getStyle().layers.map((l) => l.id).filter((id) => id.startsWith('gladm-raster-overlay-')).sort();
    ...    return {layers, loaded: layers.length > 0 && layers.every((id) => map.getSource(id) && map.isSourceLoaded(id))};
    RETURN    ${r}

Raster Overlays Should Be
    [Arguments]    ${expected}
    ${r}=    Raster Overlays On Map
    Should Be Equal    ${r}[layers]    ${expected}

Raster Overlays Should Be Drawn
    [Documentation]    Local and live: the site's own layer IDs; the preset turns on at most its two layers.
    ${r}=    Raster Overlays On Map
    ${n}=    Get Length    ${r}[layers]
    Should Be True    0 < ${n} <= 2    The map draws ${n} raster overlays after the preset: ${r}[layers]

Raster Overlay Tiles Should Be Loaded
    ${r}=    Raster Overlays On Map
    Should Be True    ${r}[loaded]    The overlays' tiles have not loaded yet: ${r}

Every Box Named Should Be
    [Documentation]    Every checkbox named ${name} in ${within} (shown or not) is ticked (${on}) or not.
    [Arguments]    ${name}    ${on}    ${within}
    ${n}=    Count Role Elements    checkbox    ${name}    exact=${True}    within=${within}    include_hidden=${True}
    FOR    ${i}    IN RANGE    ${n}
        ${box}=    Wait For Role Element    checkbox    ${name}    exact=${True}    within=${within}    index=${i}    include_hidden=${True}
        ${ticked}=    Is Ticked    ${box}
        Should Be Equal    ${ticked}    ${on}    ${name} (${i}) is ticked: ${ticked}, expected ${on}.
    END

Check Nautical Charts Preset
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${init}=    Set Variable If    ${is_mock}    ${NAUTICAL_SEED}    ${TRACK_MAPS}
    Open WP17 Map    ${width}    ${height}    protected/map?bbox=${CHESAPEAKE}    init_js=${init}
    Map Canvas Should Show
    # Local and live: the account's saved layers may already have raster overlays on.
    IF    ${is_mock}    Raster Overlays Should Be    ${{ [] }}

    ${quick}=    Wait For First Visible    [role=group][aria-label="Map presets"]    timeout=30s
    ${picker}=    Wait For Role Element    combobox    Map preset    exact=${True}    within=${quick}    timeout=30
    ${offered}=    Execute Javascript
    ...    return [...arguments[0].options].some((o) => o.textContent.trim() === arguments[1]);
    ...    ARGUMENTS    ${picker}    ${NAUTICAL}
    IF    not ${offered} and not ${is_mock}
        ${is_live}=    Is Live Mode
        Skip If    ${is_live}    The live site's map catalog has none of the NRL DNC layers, so the preset is not offered.
    END
    Select From List By Label    ${picker}    ${NAUTICAL}
    ${value}=    Get Selected List Value    ${picker}
    Should Be Equal    ${value}    builtin:nautical-charts

    # Drawn: the chart overlay and port facilities, nothing else, and their tiles loaded through the tile proxy.
    IF    ${is_mock}
        Wait Until Keyword Succeeds    30s    500ms    Raster Overlays Should Be
        ...    ${{ ['gladm-raster-overlay--490', 'gladm-raster-overlay--502'] }}
    ELSE
        Wait Until Keyword Succeeds    30s    500ms    Raster Overlays Should Be Drawn
    END
    # Tiles that NRL could not serve count as done (MapLibre's errored tiles): the check is that the map asked for them.
    Wait Until Keyword Succeeds    60s    500ms    Raster Overlay Tiles Should Be Loaded
    Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    css:.maplibregl-ctrl-attrib    U.S. Naval Research Laboratory

    # Listed as on in Configure map layers and presets, with what it is and "Not for navigation".
    Click Role Element    button    Configure map layers and presets    exact=${True}    within=${quick}
    ${manager}=    Wait For Role Element    region    Map layer manager    exact=${True}
    Every Box Named Should Be    NRL DNC - DNC-BASEMAP-OVERLAY    ${True}    ${manager}
    Every Box Named Should Be    NRL DNC - DNC-PORTFACILITIES-OVERLAY    ${True}    ${manager}
    Every Box Named Should Be    NRL DNC - DNC-AIDSTONAVIGATION-OVERLAY    ${False}    ${manager}
    Every Box Named Should Be    NRL DNC - DNC-HYDROGRAPHY-OVERLAY    ${False}    ${manager}
    ${presets}=    Wait For Role Element    region    Map presets    exact=${True}    within=${manager}
    Verify Role Element Visible    button    Saved preset: ${NAUTICAL}    exact=${True}    within=${presets}
    Element Should Contain    ${presets}    Not for navigation.
    Element Should Contain    ${presets}    U.S. Naval Research Laboratory
    ${update}=    Wait For Role Element    button    Update preset    exact=${True}    within=${presets}
    Element Should Be Disabled    ${update}
    ${delete}=    Wait For Role Element    button    Delete preset    exact=${True}    within=${presets}
    Element Should Be Disabled    ${delete}

    # "Enabled" lists just the two it turned on (local and live: the site's own grouping, a count in words).
    Click Role Element    radio    /^Enabled/    within=${manager}
    IF    ${is_mock}
        Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    ${manager}    2 layers
    ELSE
        Wait Until Keyword Succeeds    15s    250ms    Element Text Should Match    ${manager}    (?m)(^|\\s)[12] layers?(\\s|$)
    END
    No Sideways Scroll
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${presets}
    Settle Animations
    Axe Clean Within    [aria-label="Map layer manager"]

# ==============================================================================
# map-timeline-events
# ==============================================================================
Open The Time Bar
    [Documentation]    Wide (1024 and up): the bar on top of the map; tablet and phone: the Time chip opens the Time sheet.
    [Arguments]    ${wide}
    IF    ${wide}
        Wait Until Element Is Visible    css:${WIDE_BAR}    timeout=30s
        ${bar}=    Get WebElement    css:${WIDE_BAR}
    ELSE
        Click Role Element    button    Time: Now. Change the time    exact=${True}    timeout=30
        Wait Until Element Is Visible    css:${SHEET_BAR}    timeout=15s
        ${bar}=    Get WebElement    css:${SHEET_BAR}
    END
    RETURN    ${bar}

Slider Value
    [Arguments]    ${slider}
    ${v}=    Execute Javascript    return Number(arguments[0].value);    ARGUMENTS    ${slider}
    RETURN    ${v}

Slider Value Should Be
    [Arguments]    ${slider}    ${condition}
    ${value}=    Slider Value    ${slider}
    Should Be True    ${condition}    The time slider is at ${value}, not ${condition}.

Tick Count Should Reach
    [Arguments]    ${bar}    ${least}
    ${n}=    Execute Javascript    return arguments[0].querySelectorAll('[data-slot=ops-time-tick]').length;    ARGUMENTS    ${bar}
    Should Be True    ${n} >= ${least}    The time bar has ${n} event ticks, fewer than ${least}.

Time Bar Data Needs
    [Documentation]    What the time bar's -24 h .. +48 h lacks in the map's own data (GET /operations/map, a read): a
    ...                mission start, a TMR due, an event before now, two event hours after now. Empty when nothing.
    ${map}=    Api Call    GET    /operations/map?subUnits=true
    Should Be Equal As Integers    ${map}[status]    200    GET /operations/map answered ${map}[status]: ${map}[body]
    ${now}=    Evaluate    datetime.datetime.now(datetime.timezone.utc).replace(minute=0, second=0, microsecond=0)    modules=datetime
    ${all}=    Evaluate
    ...    [(kind, datetime.datetime.fromisoformat(at.replace('Z', '+00:00')).replace(minute=0, second=0, microsecond=0)) for kind, at in [('start', m.get('startAt')) for m in $map['body'].get('missions') or []] + [('end', m.get('endAt')) for m in $map['body'].get('missions') or []] + [('due', r.get('deliverBy')) for r in $map['body'].get('tmrs') or []] if at]
    ...    modules=datetime
    ${events}=    Evaluate    [e for now, es in [($now, $all)] for e in es if now - datetime.timedelta(hours=24) <= e[1] <= now + datetime.timedelta(hours=48)]    modules=datetime
    ${needs}=    Evaluate
    ...    [w for w, ok in [('a mission start', any(k == 'start' for k, h in $events)), ('a TMR due', any(k == 'due' for k, h in $events)), ('an event before now', any(h < now for now, es in [($now, $events)] for k, h in es)), ('two event hours after now', len({h for now, es in [($now, $events)] for k, h in es if h > now}) >= 2)] if not ok]
    RETURN    ${needs}

Make Sure The Time Bar Has Events
    [Documentation]    Mock: the mock's missions and TMRs. Local: when the map's own data lacks them, a TMR of the test's
    ...                own due in 20 h (submitted and acknowledged, so the map shows it) and a draft mission of demo.all's
    ...                unit that started 3 h ago and ends in 5 h (with another new TMR on it); the teardown deletes them.
    ...                Live: skips when the account's data lacks them.
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    Goto E2E App    protected/today
    ${needs}=    Time Bar Data Needs
    IF    not $needs    RETURN
    ${is_live}=    Is Live Mode
    Skip If    ${is_live}    The live account's map has no ${needs} in the time bar's range (-24 h to +48 h).
    Require Writable Target
    ${hour}=    Evaluate    datetime.datetime.now(datetime.timezone.utc).replace(minute=0, second=0, microsecond=0)    modules=datetime
    ${pickup}=    Evaluate    ($hour + datetime.timedelta(hours=16)).strftime('%Y-%m-%dT%H:%M:%SZ')    modules=datetime
    ${due}=    Evaluate    ($hour + datetime.timedelta(hours=20, minutes=30)).strftime('%Y-%m-%dT%H:%M:%SZ')    modules=datetime
    ${started}=    Evaluate    ($hour - datetime.timedelta(hours=3) + datetime.timedelta(minutes=30)).strftime('%Y-%m-%dT%H:%M:%SZ')    modules=datetime
    ${platoon}=    Set Variable    {"id": ${LOCAL_MY_PLATOON_ID}}
    ${tmr}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${platoon}    originatingUnit=${platoon}
    ...    createdByUnit=${platoon}    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}    pickupDateTime=${pickup}    deliveryDateTime=${due}
    Take Request Steps    ${tmr}    SUBMIT    ACKNOWLEDGE
    ${carried}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${platoon}    originatingUnit=${platoon}
    ...    createdByUnit=${platoon}    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}    pickupDateTime=${pickup}    deliveryDateTime=${due}
    Take Request Steps    ${carried}    SUBMIT    ACKNOWLEDGE
    Create Local Mission Started At    ${carried}    ${started}    8
    ${left}=    Time Bar Data Needs
    Should Be Empty    ${left}    The map still has no ${left} after the test's TMR and mission were made.

Create Local Mission Started At
    [Documentation]    As Create Local Mission For TMR (the server's prefill from the TMR, then POST /missions, a draft),
    ...                with its departure at ${start} and ${hours} hours long. Remembered for the teardown's cleanup.
    [Arguments]    ${tmr_id}    ${start}    ${hours}
    ${pre}=    Api Call    GET    /missions/prefill?tmrIds=${tmr_id}
    Should Be Equal As Integers    ${pre}[status]    200    Mission prefill for TMR ${tmr_id}: ${pre}[body]
    ${body}=    Evaluate    (lambda p, tid, start, hours: {'status': {'id': 0}, 'bin': {'id': 2}, 'assignmentStatus': 'Draft', 'trackingType': {'id': 1}, 'organization': {'id': p['organizationId']}, 'priority': {'id': p['priorityId']} if p.get('priorityId') else None, 'departureTime': start, 'missionDuration': int(hours), 'commander': p.get('commander'), 'requestedBy': p.get('requestedBy'), 'reportTo': p.get('reportTo'), 'destination': p.get('destination'), 'purpose': 'E2E test mission (time bar events)', 'fieldMissionFlag': False, 'automaticClosure': False, 'aDriverRequired': False, 'tmrIds': [tid]})($pre['body'], int($tmr_id), $start, $hours)
    ${made}=    Api Call    POST    /missions    ${body}
    Should Be Equal As Integers    ${made}[status]    201    Mission for TMR ${tmr_id} was refused: ${made}[body]
    ${id}=    Set Variable    ${made}[body][id]
    ${loc}=    Get Location
    Remember Created Record    mission    ${{ re.sub(r'/protected/.*$', '/protected/missions/' + str($id), $loc) }}
    RETURN    ${id}

Check Time Bar Events
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${wide}=    Evaluate    int($width) >= 1024
    # The spec's desktop project sets each size: no touch.
    Open Sized    ${NONE}    ${width}    ${height}    touch=${False}
    Make Sure The Time Bar Has Events
    Live Should Not Write    ${MAP_WRITES}
    Goto E2E App    protected/map?layers=assets.vehicles,missions,tmrs
    Skip If Live Page Denied    the Operations map
    ${bar}=    Open The Time Bar    ${wide}
    IF    ${wide}
        # #1375 still holds: the track keeps most of the 960px bar (it has its own row now).
        ${track}=    Wait For Role Element    slider    /Time/    within=${bar}
        ${t}=    Element Box    ${track}
        Should Be True    ${t}[width] >= 800    The time track is ${t}[width]px wide.
    END
    ${slider}=    Wait For Role Element    slider    /Time/    within=${bar}
    Attribute Should Match    ${slider}    aria-valuetext    ^Now${SPACE}
    # Missions and TMRs: ticks under the track.
    Wait Until Keyword Succeeds    15s    250ms    Tick Count Should Reach    ${bar}    3

    # Next event: a later hour that has an event; Previous: back before now.
    Click Role Element    button    /Next event/    within=${bar}
    ${after}=    Slider Value    ${slider}
    Should Be True    ${after} > 24    Next event went to hour ${after}, not after now (24).
    Attribute Should Match    ${slider}    aria-valuetext    ^(?!Now )
    Click Role Element    button    Now    exact=${True}    within=${bar}
    Click Role Element    button    /Previous event/    within=${bar}
    Slider Value Should Be    ${slider}    $value < 24

    # The list in words: each row a button that moves the time there.
    IF    ${wide}
        Role Count Should Be    list    Events in this time range    0    ${bar}
        Click Role Element    button    /^Events \\(\\d+\\)/    within=${bar}
    END
    ${list}=    Wait For Role Element    list    Events in this time range    exact=${True}    within=${bar}
    ${first}=    Wait For Role Element    button    within=${list}
    Element Text Should Match    ${first}    (starts|ends|due)
    IF    ${is_mock}
        Verify Role Element Visible    button    /^M-\\S+ starts ${WORDS_TIME}$/    within=${list}
    ELSE
        # The site's own mission numbers (a mission without one reads "Mission <id>").
        Verify Role Element Visible    button    /^\\S.* starts ${WORDS_TIME}$/    within=${list}
    END
    Verify Role Element Visible    button    / due ${WORDS_TIME}$/    within=${list}
    No Sideways Scroll

    ${last}=    Wait For Role Element    button    within=${list}    index=-1
    # Centre, as Playwright's click scrolls an obscured target: at the list's bottom edge the Time chip lies over it (768).
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', behavior: 'instant'});    ARGUMENTS    ${last}
    # Seen on local at 768 (a map with a layer manager): the bottom row (Time chip, Lists and layers) goes to z-30 and
    # lies over the open Time sheet's last list row. An app bug: reported, not worked around.
    Wait Until Keyword Succeeds    5s    250ms    Should Not Be Covered    ${last}    the Time sheet's last event row
    Click Element    ${last}
    Attribute Should Become    ${last}    aria-current    time
    Slider Value Should Be    ${slider}    $value > ${after}

    IF    ${wide}
        # Shift+] / Shift+[ from the page (not in a field); [ and ] alone still fold the panels.
        Click Role Element    button    Now    exact=${True}    within=${bar}
        Execute Javascript    if (document.activeElement) document.activeElement.blur();
        Press Keys    None    }
        Wait Until Keyword Succeeds    10s    250ms    Slider Value Should Be    ${slider}    $value == ${after}
        Press Keys    None    {
        IF    ${is_mock}
            Wait Until Keyword Succeeds    10s    250ms    Slider Value Should Be    ${slider}    $value < 24
        ELSE
            # The site's own data can have an event in the current hour (24): Next event from Now skips it (only later
            # hours), but Shift+[ from a later hour lands on it. Back to an earlier event than ${after} is the point.
            Wait Until Keyword Succeeds    10s    250ms    Slider Value Should Be    ${slider}    $value < ${after}
        END
        # Hover a tick: what happens then, in words.
        ${tick}=    Get WebElement    css:${WIDE_BAR} [data-slot=ops-time-tick]
        Mouse Over    ${tick}
        Css Text Should Match    ${WIDE_BAR} [data-slot=ops-time-tip]    (starts|ends|due) ${WORDS_TIME}
    END
    No Sideways Scroll

Check Forecast Start Event
    ${is_mock}=    Is Mock Mode
    Open WP17 Map    1440    900    protected/map?layers=weather.wind    touch=${False}
    Wait Until Element Is Visible    css:${WIDE_BAR}    timeout=30s
    ${bar}=    Get WebElement    css:${WIDE_BAR}
    ${shown}=    Run Keyword And Return Status    Wait For Role Element    button    /^Events \\(\\d+\\)/    within=${bar}    timeout=30
    IF    not ${shown} and not ${is_mock}
        ${is_live}=    Is Live Mode
        IF    not ${is_live}    Log    LOCAL STACK GAP: the local stack's weather grid gives no forecast hour, so the time bar has no events.    WARN
        Skip    The ${TARGET} site's weather grid gives no forecast hour in the time bar's range.
    END
    Click Role Element    button    /^Events \\(\\d+\\)/    within=${bar}
    ${list}=    Wait For Role Element    list    Events in this time range    exact=${True}    within=${bar}
    ${row}=    Wait For Role Element    button    /^Weather forecast starts ${WORDS_TIME}$/    within=${list}
    Click Element    ${row}
    ${slider}=    Wait For Role Element    slider    /Time/    within=${bar}
    Attribute Should Match    ${slider}    aria-valuetext    forecast$

Window Levels
    [Arguments]    ${bar}
    ${levels}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('[data-slot=ops-time-window]')].map((e) => e.getAttribute('data-level'));
    ...    ARGUMENTS    ${bar}
    RETURN    ${levels}

Window Levels Should Be
    [Arguments]    ${bar}    ${expected}
    ${levels}=    Window Levels    ${bar}
    Should Be Equal    ${levels}    ${expected}

Window Bands Should Be Drawn
    [Arguments]    ${bar}
    ${levels}=    Window Levels    ${bar}
    Should Not Be Empty    ${levels}    No weather-window bands on the time bar yet.
    ${ok}=    Evaluate    all(l in ('0', '1', '2') for l in $levels)
    Should Be True    ${ok}    Unknown go / no-go levels on the bands: ${levels}

Check Weather Windows
    [Documentation]    Mock: the MK23 (the mock's suggested vehicle) turns from go to no-go 17 h ahead over the mock's
    ...                windy fifth column. Local and live: the site's real weather and vehicle, so the bands, the key and
    ...                the list are checked, and a change of verdict when the weather gives one in the next 48 h.
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${wide}=    Evaluate    int($width) >= 1024
    Open WP17 Map    ${width}    ${height}    protected/map?layers=weather.gonogo&bbox=33.0,-117.8,34.0,-116.6    touch=${False}
    ${bar}=    Open The Time Bar    ${wide}
    # The map settles on the link's box and asks again for its own view: wait until that view's bands are drawn.
    IF    ${is_mock}
        Wait Until Keyword Succeeds    30s    500ms    Window Levels Should Be    ${bar}    ${{ ['0', '2'] }}
        Css Text Should Match    [data-slot=ops-time-bar] [data-slot=ops-time-windows-key]    Shading: worst go / no-go in view for the MK23
    ELSE
        ${drawn}=    Run Keyword And Return Status    Wait Until Keyword Succeeds    30s    500ms    Window Bands Should Be Drawn    ${bar}
        IF    not ${drawn}
            ${is_live}=    Is Live Mode
            IF    not ${is_live}    Log    LOCAL STACK GAP: no go / no-go verdicts for the local stack's weather, so no weather windows.    WARN
            Skip    The ${TARGET} site gives no go / no-go verdicts here, so the time bar has no weather windows.
        END
        Css Text Should Match    [data-slot=ops-time-bar] [data-slot=ops-time-windows-key]    Shading: worst go / no-go in view for the \\S
    END
    ${slider}=    Wait For Role Element    slider    /Time/    within=${bar}
    ${said}=    Set Variable    [data-slot=ops-time-bar] [data-slot=ops-time-said]
    IF    ${is_mock}
        # Next from now: the window closes 17 h ahead (the forecast started an hour ago, behind us).
        Click Role Element    button    /Next event/    within=${bar}
        Slider Value Should Be    ${slider}    $value == 41
        Css Text Should Match    ${said}    ^Go window closes for the MK23 \\(no-go\\) ${WORDS_TIME}$
    END
    IF    ${wide}    Click Role Element    button    /^Events \\(\\d+\\)/    within=${bar}
    ${list}=    Wait For Role Element    list    Events in this time range    exact=${True}    within=${bar}
    IF    ${is_mock}
        ${row}=    Wait For Role Element    button    /^Go window closes for the MK23 \\(no-go\\) /    within=${list}
        Element Attribute Value Should Be    ${row}    aria-current    time
    ELSE
        ${changes}=    Count Role Elements    button    /^(Go window (opens|closes)|No-go (starts|ends)) for the /    within=${list}
        IF    ${changes} == 0
            Log    The ${TARGET} weather gives no change of go / no-go verdict in view in the time bar's range; the row checks use the list's first row.
            ${row}=    Wait For Role Element    button    within=${list}
        ELSE
            ${row}=    Wait For Role Element    button    /^(Go window (opens|closes)|No-go (starts|ends)) for the /    within=${list}
        END
    END
    # Phone and tablet: each entry a full-width row at least 44px tall, not a tick to aim at.
    ${box}=    Element Box    ${row}
    Should Be True    ${box}[height] >= 44    The event row is ${box}[height]px tall.
    Click Role Element    button    Now    exact=${True}    within=${bar}
    Attribute Should Match    ${slider}    aria-valuetext    ^Now${SPACE}
    Click Element    ${row}
    IF    ${is_mock}
        Slider Value Should Be    ${slider}    $value == 41
    ELSE
        Attribute Should Become    ${row}    aria-current    time
    END
    IF    ${wide} and ${is_mock}
        ${ticks}=    Get WebElements    css:${WIDE_BAR} [data-slot=ops-time-tick]
        Mouse Over    ${ticks}[-1]
        Css Text Should Match    ${WIDE_BAR} [data-slot=ops-time-tip]    Go window closes for the MK23 \\(no-go\\)
    END
    No Sideways Scroll
    Axe Clean Within    [data-slot=ops-time-bar]

# ==============================================================================
# map-world-places-1135
# ==============================================================================
Map Centre Rounded
    [Documentation]    The newest map's centre, to one decimal.
    ${c}=    Execute Javascript
    ...    const map = (window.__gladmMaps || []).slice(-1)[0]; const c = map && map.getCenter();
    ...    return c ? {lat: Math.round(c.lat * 10) / 10, lon: Math.round(c.lng * 10) / 10} : null;
    RETURN    ${c}

Map Centre Should Be
    [Arguments]    ${lat}    ${lon}
    ${c}=    Map Centre Rounded
    Should Not Be Equal    ${c}    ${None}    No map yet.
    Should Be True    $c['lat'] == ${lat} and $c['lon'] == ${lon}    The map is centred on ${c}, not ${lat}, ${lon}.

Open The Map's Find
    [Documentation]    The map's Find box: desktop, the details panel; phone and tablet, Lists and layers > List.
    Wait Until Keyword Succeeds    30s    500ms    Any Role Shown    ${{ ['searchbox', 'Find'] }}
    ...    ${{ ['button', 'Show the details panel'] }}    ${{ ['button', 'Show the lists and layers'] }}    ${{ ['radio', 'List'] }}
    ${find}=    Role Shown    searchbox    Find
    IF    not ${find}
        ${details}=    Role Shown    button    Show the details panel
        IF    ${details}
            Click Role Element    button    Show the details panel    exact=${True}
        ELSE
            ${sheet}=    Role Shown    button    Show the lists and layers
            IF    ${sheet}    Click Role Element    button    Show the lists and layers    exact=${True}
            Click Role Element    radio    List    exact=${True}
        END
    END
    ${box}=    Wait For Role Element    searchbox    Find    exact=${True}
    RETURN    ${box}

Require World Places
    [Documentation]    Live: skips when the site has no world places (GET /world-places/search, a read).
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    ${r}=    Api Call    GET    /world-places/search?q=kandahar&limit=5
    ${n}=    Evaluate    len(($r['body'] or {}).get('places') or []) if isinstance($r['body'], dict) else 0
    Skip If    ${r}[status] != 200 or ${n} == 0    The live site has no world places (GET /world-places/search: ${r}[status]).

Option Should Be Selected
    [Arguments]    ${option}
    ${on}=    Get Element Attribute    ${option}    data-selected
    Should Be Equal    ${on}    true

Check World Places
    [Arguments]    ${width}    ${height}
    Open Sized    ${NONE}    ${width}    ${height}
    Live Should Not Write    ${MAP_WRITES}
    Add CDP Init Script    ${TRACK_MAPS}

    # Ctrl K from the Watch floor's Home (another page than the map): a typo still finds the town.
    Go To Another Page Than The Map
    Require World Places
    ${dialog}=    Palette Search    twentynine palm
    ${group}=    Wait For Role Element    group    World places    exact=${True}    within=${dialog}
    ${option}=    Wait For Role Element    option    /^Twentynine Palms/    within=${group}    timeout=15
    Element Should Contain    ${option}    California, United States
    Element Should Contain    ${group}    ${GEONAMES}
    # Below GLADM's own results: only the palette's last rows may follow it, Other apps and, on gladm, Ask Gunny.
    ${after}=    Execute Javascript
    ...    const hs = [...arguments[0].querySelectorAll('[cmdk-group-heading]')].map((h) => h.textContent.trim());
    ...    return hs.slice(hs.indexOf('World places') + 1).filter((h) => !['Other apps', 'Gunny (AI assistant)'].includes(h));
    ...    ARGUMENTS    ${dialog}
    Should Be Empty    ${after}    Groups below World places: ${after}
    No Sideways Scroll
    Settle Animations
    Axe Clean Within    [role="dialog"]
    # Keyboard: to the town's row, then Enter.
    ${combo}=    Wait For Role Element    combobox    within=${dialog}
    Execute Javascript    arguments[0].focus();    ARGUMENTS    ${combo}
    FOR    ${i}    IN RANGE    30
        ${on}=    Get Element Attribute    ${option}    data-selected
        IF    $on == 'true'    BREAK
        Press Keys    None    ARROW_DOWN
    END
    Option Should Be Selected    ${option}
    Press Keys    None    RETURN
    Verify Role Element Hidden    dialog    Search
    Wait For Url Pattern    ${PALMS_PIN}
    Wait Until Keyword Succeeds    30s    500ms    Element Should Contain    css:[data-slot="ops-pin"]    Twentynine Palms, United States
    Wait Until Keyword Succeeds    30s    500ms    Map Centre Should Be    34.1    -116.1
    No Sideways Scroll

    # The map's own Find: "kandahar" lists the Afghan city first under World places; a tap flies there.
    ${find}=    Open The Map's Find
    Input Text    ${find}    kandahar
    ${world}=    Wait For First Visible    [data-slot="ops-world-places"]    timeout=15s
    ${city}=    Wait For Role Element    button    /Kandahār/    within=${world}    timeout=15
    Wait Until Keyword Succeeds    15s    250ms    Element Should Contain    ${city}    Afghanistan
    Element Should Contain    ${world}    ${GEONAMES}
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${world}
    No Sideways Scroll
    Settle Animations
    Axe Clean Within    [data-slot="ops-world-places"]
    Click Element    ${city}
    Wait For Url Pattern    ${KANDAHAR_PIN}
    Wait Until Keyword Succeeds    30s    500ms    Element Should Contain    css:[data-slot="ops-pin"]    Kandahār, Afghanistan
    Wait Until Keyword Succeeds    30s    500ms    Map Centre Should Be    31.6    65.7
    No Sideways Scroll

# ==============================================================================
# map-world-ports-836
# ==============================================================================
Ports On Map
    [Documentation]    The newest map's port layer: shown or not, the port ids in its source, and the first one's point.
    ${r}=    Execute Javascript
    ...    const map = (window.__gladmMaps || []).slice(-1)[0];
    ...    if (!map || !map.getLayer('ops-ports-points')) return {shown: false, ids: [], at: null};
    ...    const fs = map.querySourceFeatures('ops-ports').filter((f) => typeof f.properties.id === 'string');
    ...    const ids = [...new Set(fs.map((f) => f.properties.id))];
    ...    const g = fs.length && fs[0].geometry && fs[0].geometry.coordinates;
    ...    return {shown: map.getLayoutProperty('ops-ports-points', 'visibility') === 'visible', ids, at: g ? [g[0], g[1]] : null};
    RETURN    ${r}

Ports Should Be Shown
    [Arguments]    ${ids}=${NONE}
    ${r}=    Ports On Map
    Should Be True    ${r}[shown]    The port layer is not shown yet: ${r}
    IF    $ids is None
        # Local and live: the site's own port list; San Diego Bay has one port in the bundled NGA list.
        ${n}=    Get Length    ${r}[ids]
        Should Be Equal As Integers    ${n}    1    Ports in view: ${r}[ids]
        Should Match Regexp    ${r}[ids][0]    ^port:\\d+$
    ELSE
        Should Be Equal    ${r}[ids]    ${ids}
    END
    RETURN    ${r}

Ports Row Or A Way To It Shown
    Any Role Shown    ${{ ['checkbox', 'World ports (NGA)'] }}    ${{ ['button', 'Show the layers panel'] }}
    ...    ${{ ['button', 'Show the lists and layers'] }}    ${{ ['radio', 'Layers'] }}    ${{ ['button', 'Open Places and areas'] }}

Layers Tab Should Not Be Covered
    [Documentation]    The sheet's Layers tab is what a tap at its middle reaches. Seen on local (a map with a layer
    ...                manager): the floating Map legends window (z-20, bottom right) lies over the sheet's tab row (z-10)
    ...                at 768 and 390, so a tap on Layers opens Map legends instead. An app bug: reported, not worked around.
    ${radio}=    Wait For Role Element    radio    Layers    exact=${True}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center', behavior: 'instant'});    ARGUMENTS    ${radio}
    Should Not Be Covered    ${radio}    the sheet's Layers tab

Should Not Be Covered
    [Documentation]    A tap at ${el}'s middle reaches it (nothing else lies over it there).
    [Arguments]    ${el}    ${what}
    ${over}=    Execute Javascript
    ...    const r = arguments[0].getBoundingClientRect(); const hit = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2);
    ...    if (!hit || arguments[0].contains(hit)) return null;
    ...    const box = hit.closest('[aria-label]'); return (box ? box.getAttribute('aria-label') + ': ' : '') + (hit.textContent || hit.tagName).trim().slice(0, 60);
    ...    ARGUMENTS    ${el}
    Should Be Equal    ${over}    ${None}
    ...    APP BUG: ${what} is covered by another element (${over}), so a tap on it does not reach it.    values=${False}

Open The Ports Row
    [Documentation]    Layers in the layer panel (desktop: its tab; phone and tablet: Lists and layers > Layers), the
    ...                World ports (NGA) row shown.
    Wait Until Keyword Succeeds    30s    500ms    Ports Row Or A Way To It Shown
    ${row}=    Role Shown    checkbox    World ports (NGA)
    IF    not ${row}
        ${tab}=    Role Shown    button    Show the layers panel
        IF    ${tab}
            Click Role Element    button    Show the layers panel    exact=${True}
        ELSE
            ${sheet}=    Role Shown    button    Show the lists and layers
            IF    ${sheet}    Click Role Element    button    Show the lists and layers    exact=${True}
            Wait Until Keyword Succeeds    5s    250ms    Layers Tab Should Not Be Covered
            Click Role Element    radio    Layers    exact=${True}
        END
    END
    ${row}=    Role Shown    checkbox    World ports (NGA)
    IF    not ${row}    Click Role Element    button    Open Places and areas    exact=${True}
    ${box}=    Wait For Role Element    checkbox    World ports (NGA)    exact=${True}    include_hidden=${True}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${box}
    Verify Role Element Visible    checkbox    World ports (NGA)    exact=${True}
    RETURN    ${box}

Port Credit Should Be
    [Arguments]    ${card}    ${expected}
    ${el}=    Execute Javascript    return arguments[0].querySelector('[data-slot="ops-port-credit"]');    ARGUMENTS    ${card}
    Should Not Be Equal    ${el}    ${None}    The card has no credit line.
    ${text}=    Execute Javascript    return (arguments[0].textContent || '').replace(/\\s+/g, ' ').trim();    ARGUMENTS    ${el}
    ${is_live}=    Is Live Mode
    IF    ${is_live}
        Should Match Regexp    ${text}    ${PORT_CREDIT_RE}
    ELSE
        Should Be Equal    ${text}    ${expected}
    END

Port Card Should Show
    [Documentation]    San Diego's card: its depths, largest vessel, shelter, and "Not for navigation." with the credit.
    ...                Mock: the mock's depths and services; local and live: the list's own figures.
    ${is_mock}=    Is Mock Mode
    ${card}=    Wait For First Visible    [data-slot="ops-selected"]    San Diego
    Element Should Contain    ${card}    World port (NGA)
    Element Should Contain    ${card}    Channel depth
    IF    ${is_mock}
        Element Should Contain    ${card}    14.3 m (47 ft)
        Element Should Contain    ${card}    Drinking water
    ELSE
        Element Text Should Match    ${card}    ${DEPTH_RE}
    END
    Element Should Contain    ${card}    Largest vessel
    Element Should Contain    ${card}    Shelter
    Port Credit Should Be    ${card}    ${PORT_CREDIT}
    Element Should Not Contain    ${card}    At least
    RETURN    ${card}

Require World Ports
    [Documentation]    Live: skips when the site has no world ports (GET /world-ports/search, a read).
    ${is_live}=    Is Live Mode
    IF    not ${is_live}    RETURN
    ${r}=    Api Call    GET    /world-ports/search?q=San%20Diego&limit=5
    ${n}=    Evaluate    len($r['body']) if isinstance($r['body'], list) else 0
    Skip If    ${r}[status] != 200 or ${n} == 0    The live site has no world ports (GET /world-ports/search: ${r}[status]).

Pick Port From Ctrl K
    [Documentation]    Ctrl K from another page than the map: "On the map" lists the port; picking it opens the map on it.
    ...                Mock: the first "On the map" row named ${name}; local and live: the first that is a world port
    ...                (the site may have its own places of that name).
    [Arguments]    ${search}    ${name}    ${say_kind}=${True}
    ${is_mock}=    Is Mock Mode
    Go To Another Page Than The Map
    ${dialog}=    Palette Search    ${search}
    ${group}=    Wait For Role Element    group    On the map    exact=${True}    within=${dialog}    timeout=15
    ${option}=    Wait For Role Element    option    /${name}/    within=${group}    timeout=15
    IF    not ${is_mock}
        ${option}=    Execute Javascript
        ...    return [...arguments[0].querySelectorAll('[role=option]')].find((o) => o.textContent.includes(arguments[1]) && o.textContent.includes('World port (NGA)')) || null;
        ...    ARGUMENTS    ${group}    ${name}
        Should Not Be Equal    ${option}    ${None}    "On the map" lists no world port named ${name}.
    END
    IF    ${say_kind}    Element Should Contain    ${option}    World port (NGA)
    Click Element    ${option}
    Verify Role Element Hidden    dialog    Search

Check World Ports
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open WP17 Map    ${width}    ${height}    protected/map?bbox=${SAN_DIEGO}
    Require World Ports
    Map Canvas Should Show
    ${row}=    Open The Ports Row
    ${on}=    Is Ticked    ${row}
    Should Not Be True    ${on}    World ports (NGA) is on before the test turned it on.
    ${r}=    Ports On Map
    Should Not Be True    ${r}[shown]    The port layer is shown before the row is ticked.
    Click Element    ${row}
    ${on}=    Is Ticked    ${row}
    Should Be True    ${on}    World ports (NGA) did not tick.
    IF    ${is_mock}
        ${ports}=    Wait Until Keyword Succeeds    30s    500ms    Ports Should Be Shown    ${{ ['port:9001'] }}
    ELSE
        ${ports}=    Wait Until Keyword Succeeds    30s    500ms    Ports Should Be Shown
    END
    ${port_id}=    Evaluate    $ports['ids'][0].split(':')[1]
    Wait For Url Pattern    layers=[^&]*ports\\.wpi
    No Sideways Scroll
    Settle Animations
    Axe Clean Within    [data-slot="ops-layer-tree"]

    IF    ${width} >= 1440
        # A tap on the anchor opens the port's card by it (mock: -117.18, 32.7; the site's list: the port's own point).
        ${lonlat}=    Set Variable If    ${is_mock}    ${{ [-117.18, 32.7] }}    ${ports}[at]
        ${at}=    Execute Javascript
        ...    const map = (window.__gladmMaps || []).slice(-1)[0]; const p = map.project(arguments[0]); const r = map.getCanvas().getBoundingClientRect();
        ...    return {x: r.left + p.x, y: r.top + p.y};
        ...    ARGUMENTS    ${lonlat}
        Mouse Click At Point    ${at}[x]    ${at}[y]
        Wait For Url Pattern    focus=port(%3A|:)${port_id}(&|$)
        Port Card Should Show
    END

    # Ctrl K: "San Diego" is a world port; picking it opens the map on it with its card. "On the map" is the Watch
    # floor's search (apps, 21 Oct 2026): from its Home, another page than the map.
    Pick Port From Ctrl K    San Diego    San Diego
    Wait For Url Pattern    focus=port(%3A|:)${port_id}(&|$)
    ${card}=    Port Card Should Show
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${card}
    No Sideways Scroll
    Settle Animations
    Axe Clean Within    [data-slot="ops-selected"]

    # Mock: a port of the older coded edition (2017, loaded by a feed): "At least", why, and the edition in the credit.
    # Local and live: the same port from the site's current list, exact depths and the list's own credit.
    Pick Port From Ctrl K    Mombetsu    Mombetsu Ko    say_kind=${False}
    IF    ${is_mock}
        Wait For Url Pattern    focus=port(%3A|:)9005(&|$)
    ELSE
        Wait For Url Pattern    focus=port(%3A|:)\\d+
    END
    ${old}=    Wait For First Visible    [data-slot="ops-selected"]    Mombetsu Ko
    IF    ${is_mock}
        Element Should Contain    ${old}    At least 11 m (36 ft)
        Element Should Contain    ${old}    Under 1.5 m (5 ft)
        ${note}=    Execute Javascript    return arguments[0].querySelector('[data-slot="ops-port-depth-note"]');    ARGUMENTS    ${old}
        Should Not Be Equal    ${note}    ${None}    The 2017 port's card has no depth note.
        Element Should Contain    ${note}    at least that deep
        Port Credit Should Be    ${old}    ${PORT_CREDIT_2017}
    ELSE
        Element Text Should Match    ${old}    ${DEPTH_RE}
        Element Should Not Contain    ${old}    At least
        Port Credit Should Be    ${old}    ${PORT_CREDIT}
    END
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${old}
    No Sideways Scroll
    Settle Animations
    Axe Clean Within    [data-slot="ops-selected"]
