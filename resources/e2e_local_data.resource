*** Settings ***
Documentation     Records the WP e2e suites make for themselves on the local stack (TARGET:local, writes allowed), in
...               place of the mock's fixtures. Each is made through GLADM's own API from the signed-in page and
...               remembered, so the test teardown (Delete Created Records) recalls and deletes it.
...
...               The seeded local site mirrors the mock's names: demo.all's unit is "Group Distribution Company, 1st
...               DSB" (the mock user's unit), and "Littoral Distribution Company, 1st DSB" is there too.
Resource          ./local_stack.resource
Library           Collections
Library           OperatingSystem

*** Variables ***
# Seeded requests copied as the starting point of a test's own (their type, places, units and cargo).
${LOCAL_TMR_TEMPLATE_ID}      900000304
${LOCAL_GTR_TEMPLATE_ID}      900000080
${LOCAL_LSR_TEMPLATE_ID}      900000109
# demo.all's unit (the default local login), and another unit of the same battalion.
${LOCAL_MY_UNIT_ID}           900000025
${LOCAL_OTHER_UNIT_ID}        900000023
# 1st Distribution Support Battalion: the battalion over both companies; demo.unitsupervisor's unit, which commands two
# seeded battlespaces and approves LSRs it supports (as the mock user's unit does).
${LOCAL_BATTALION_ID}         19
${LOCAL_SUPERVISOR_LOGIN}     demo.unitsupervisor
# The mock draft TMR 6013's one cargo line: 5 pallets (Class IX, Standard Pallet), 4,500 lb for the line.
${LOCAL_PALLET_CARGO}         [{"description": "Pallets, tires and batteries", "classOfSupply": {"id": 9, "name": "Class IX"}, "cargoType": {"id": 2, "description": "Standard Pallet"}, "cargoQuantity": 5, "unitOfIssue": "EA", "weight": 4500, "length": 48, "width": 40, "height": 48}]
# The mock TMR 6001's bulk-fuel line, stored with a zero size (0 x 0 x 0 in), as bulk liquids are.
${LOCAL_ZERO_SIZE_FUEL_CARGO}    [{"description": "Diesel bulk fuel (gal)", "classOfSupply": {"id": 3, "name": "Class III"}, "cargoType": {"id": 6, "description": "Fuel"}, "cargoQuantity": 2500, "unitOfIssue": "gl", "weight": 17500, "length": 0, "width": 0, "height": 0}]
# A login with the General user role alone (the mock's role switch to GENERALUSER).
${LOCAL_GENERAL_USER_LOGIN}    demo.generaluser
# Its unit: 1st Marine Regiment.
${LOCAL_GENERAL_USER_UNIT_ID}    4
# 1st Platoon, GDC: a unit below demo.all's, so demo.all may request for it and support it from its company.
${LOCAL_MY_PLATOON_ID}        900000147
# The mock LSR 7101's one line: 40 cases of MRE.
${LOCAL_MRE_LSR_LINES}        [{"requestType": "LineItem", "description": "MRE, Meal Ready-to-Eat, 12/case", "classOfSupply": {"id": 1, "name": "Class I"}, "supplyQuantity": 40, "unitOfIssue": "CS", "nsn": "8970-00-149-1094", "weight": 1440, "length": 0, "width": 0, "height": 0, "comments": "40 cases of MRE for the FEX"}]

*** Keywords ***
Require Mock Or Local
    [Documentation]    Skips on live: the test needs data or a login only the mock or the local stack can provide.
    [Arguments]    ${reason}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock} and $TARGET != 'local'    Skip    ${reason}

Request Field
    [Documentation]    One field of request ${id} as the server returns it (GET /transportation-requests/{id}).
    [Arguments]    ${id}    ${field}
    ${reply}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    fetch(base + '/transportation-requests/' + arguments[0], {credentials: 'include'}).then((r) => r.json()).then((t) => done(t[arguments[1]] == null ? '' : String(t[arguments[1]])), (e) => done(''));
    ...    ARGUMENTS    ${id}    ${field}
    Should Not Be Empty    ${reply}    Could not read ${field} of request ${id}.
    RETURN    ${reply}

Set Request Status
    [Documentation]    Saves request ${id} whole with workflow status ${status_id} (${name}), as the app's own status steps do.
    [Arguments]    ${id}    ${status_id}    ${name}
    ${reply}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const url = base + '/transportation-requests/' + arguments[0];
    ...    (async () => {
    ...      const tmr = await (await fetch(url, {credentials: 'include'})).json();
    ...      const res = await fetch(url, {method: 'PUT', credentials: 'include', headers: {'Content-Type': 'application/json'}, body: JSON.stringify({...tmr, status: {...tmr.status, id: Number(arguments[1]), name: arguments[2]}})});
    ...      const after = await (await fetch(url, {credentials: 'include'})).json();
    ...      return {status: res.status, text: res.ok ? '' : (await res.text()).slice(0, 300), now: after.status && after.status.id};
    ...    })().then(done, (e) => done({status: 0, text: String(e), now: null}));
    ...    ARGUMENTS    ${id}    ${status_id}    ${name}
    Should Be Equal As Integers    ${reply}[status]    200    Saving request ${id} as ${name} was refused: ${reply}[text]
    Should Be Equal As Integers    ${reply}[now]    ${status_id}

Create Local Request
    [Documentation]    Makes a new request of the test's own by copying seeded request ${from} (a TMR, GTR or LSR: its
    ...                places, units and cargo, but not its number, history or mission) and saving it as a new draft, then
    ...                sets its status when ${status_id} is not 0 (Draft). Each extra named argument replaces one field
    ...                of the copy; give it as JSON (supportingUnit={"id": 900000025}) or as plain text (ruPoc=Sgt Ames).
    ...                Remembered for the teardown's Delete Created Records. Returns the new id.
    ...                ${body}: the request to copy, already read (for a login that may not read ${from}, another
    ...                unit's); ${from} then only names it in messages.
    [Arguments]    ${from}    ${status_id}=0    ${status_name}=Draft    ${body}=${NONE}    &{set}
    ${reply}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const [from, changes, given] = [arguments[0], arguments[1], arguments[2]];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const own = (row) => { const c = {...row}; for (const k of ['id', 'id_uuid', 'idUuid', 'tmrNumber', 'requestId']) delete c[k]; return c; };
    ...    (async () => {
    ...      let src = given;
    ...      if (!src) {
    ...        const got = await fetch(base + '/transportation-requests/' + from, {credentials: 'include'});
    ...        src = got.ok ? await got.json() : null;
    ...        if (!src || !src.type) return {status: got.status, id: null, number: null, text: 'this login could not read request ' + from + ' to copy it'};
    ...      }
    ...      const body = {...src};
    ...      for (const k of ['id', 'id_uuid', 'requestNumber', 'createdAt', 'updatedAt', 'mission', 'associatedMissions', 'tmrVersionNumber']) delete body[k];
    ...      Object.assign(body, {status: {id: 0, name: 'Draft'}, assignedToMission: false, assignedToTmr: false, acknowledgedReview: false, forwarded: false, split: false, declined: false, changeSubmitted: false, commentAdded: false});
    ...      for (const k of ['cargo', 'lineItems']) if (Array.isArray(body[k])) body[k] = body[k].map(own);
    ...      for (const [k, v] of Object.entries(changes)) { try { body[k] = JSON.parse(v); } catch (e) { body[k] = v; } }
    ...      const res = await fetch(base + '/transportation-requests', {method: 'POST', credentials: 'include', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(body)});
    ...      const text = await res.text();
    ...      let saved = null; try { saved = JSON.parse(text); } catch (e) {}
    ...      return {status: res.status, id: saved && saved.id, number: saved && saved.requestNumber, text: res.ok ? '' : text.slice(0, 400)};
    ...    })().then(done, (e) => done({status: 0, id: null, number: null, text: String(e)}));
    ...    ARGUMENTS    ${from}    ${set}    ${body}
    Should Be True    ${reply}[status] in (200, 201) and ${reply}[id]    Copying request ${from} as a new draft was refused (${reply}[status]): ${reply}[text]
    ${id}=    Convert To String    ${reply}[id]
    ${base}=    Get Location
    ${origin}=    Evaluate    re.match(r'(https?://[^/]+/[^/]+)/', $base).group(1)    modules=re
    Remember Created Record    request    ${origin}/protected/requests/${id}
    Log    Made request ${id} (${reply}[number]) from ${from} for this test.
    IF    int($status_id) != 0    Set Request Status    ${id}    ${status_id}    ${status_name}
    RETURN    ${id}

Note Login Switched For Cleanup
    [Documentation]    The test now acts as another login than the one that made its records: the teardown's Delete Created
    ...                Records As Their Maker signs in as the default login again first (GLADM lets the requesting unit
    ...                take a request back to Draft and delete it; a supporting unit's login may not).
    Set Test Variable    ${E2E_LOGIN_SWITCHED}    ${True}

Delete Created Records As Their Maker
    [Documentation]    Delete Created Records, as the default login (demo.all on local) when the test switched logins;
    ...                then undoes Turn On Support Section For This Test.
    ${switched}=    Get Variable Value    ${E2E_LOGIN_SWITCHED}    ${False}
    IF    ${switched}
        Close E2E Browser
        Open E2E Desktop Browser
    END
    Delete Created Records
    ${unit}=    Get Variable Value    ${E2E_SUPPORT_SECTION_TO_UNDO}    ${NONE}
    IF    $unit is not None
        ${off}=    Api Call    PUT    /units/${unit}/support-section    ${{ {'hasSupportSection': False} }}
        IF    not 200 <= ${off}[status] < 300
            Log    Test cleanup: unit ${unit}'s support section is still on (${off}[status]); turn it off on its Unit structure page.    WARN
        END
    END

Take Request Steps
    [Documentation]    Takes the offered workflow steps named in @{actions}, in order, as the signed-in login (each one a
    ...                whole-request save with the step's status, as the app does). Fails when a step is not offered.
    [Arguments]    ${id}    @{actions}
    FOR    ${action}    IN    @{actions}
        ${offered}=    Api Call    GET    /transportation-requests/${id}/actions
        ${step}=    Evaluate    (lambda acts, want: next((a for a in acts if a.get('action') == want), None))($offered['body'], $action)
        Should Not Be Equal    ${step}    ${None}    Request ${id} is not offered ${action}: ${offered}[body]
        ${now}=    Api Call    GET    /transportation-requests/${id}
        # Some steps ask for a reason (Acknowledge: TMR_REASON_REQUIRED); it goes in the request's history.
        ${body}=    Evaluate    {**$now['body'], 'status': {'id': $step['toStatusId'], 'name': $step['toStatusName']}, 'reason': 'E2E test step'}
        ${saved}=    Api Call    PUT    /transportation-requests/${id}    ${body}
        Should Be True    200 <= ${saved}[status] < 300    ${action} of request ${id} was refused (${saved}[status]): ${saved}[body]
    END

Create Local Mission For TMR
    [Documentation]    Makes a New tracking mission of the TMR's supporting unit (demo.all's) with the TMR on it, as the
    ...                app's New mission does: the server's prefill from the TMR, then POST /missions. Remembered for the
    ...                teardown's cleanup (deleted before the TMR). Returns the mission's id. ${departure}: an ISO
    ...                instant to leave at instead of the prefill's (the TMR's pickup).
    [Arguments]    ${tmr_id}    ${departure}=${NONE}
    ${pre}=    Api Call    GET    /missions/prefill?tmrIds=${tmr_id}
    Should Be Equal As Integers    ${pre}[status]    200    Mission prefill for TMR ${tmr_id}: ${pre}[body]
    IF    $departure is not None    Set To Dictionary    ${pre}[body]    departureTime=${departure}
    ${body}=    Evaluate    (lambda p, tid: {'status': {'id': 0}, 'bin': {'id': 2}, 'assignmentStatus': 'Draft', 'trackingType': {'id': 1}, 'organization': {'id': p['organizationId']}, 'priority': {'id': p['priorityId']} if p.get('priorityId') else None, 'departureTime': p.get('departureTime'), 'missionDuration': p.get('missionDuration'), 'commander': p.get('commander'), 'requestedBy': p.get('requestedBy'), 'reportTo': p.get('reportTo'), 'destination': p.get('destination'), 'purpose': 'E2E test mission', 'fieldMissionFlag': False, 'automaticClosure': False, 'aDriverRequired': False, 'tmrIds': [tid]})($pre['body'], int($tmr_id))
    ${made}=    Api Call    POST    /missions    ${body}
    Should Be Equal As Integers    ${made}[status]    201    Mission for TMR ${tmr_id} was refused: ${made}[body]
    ${id}=    Set Variable    ${made}[body][id]
    ${loc}=    Get Location
    Remember Created Record    mission    ${{ re.sub(r'/protected/.*$', '/protected/missions/' + str($id), $loc) }}
    RETURN    ${id}

Have A Mission Leaving Today On Local
    [Documentation]    Local: a mission of demo.all's unit that leaves today (Zulu) with a TMR of the test's own (its 1st
    ...                Platoon's, submitted and acknowledged) and one load on a truck of the unit, so the Run roster lists
    ...                a mission with its TMRs and loads. The mission is then overridden to En route (System Support), as
    ...                the roster lists only missions that have started. Made in a browser of its own (the test's page may block
    ...                writes), closed after; the teardown's Delete Created Records deletes the mission, then the TMR.
    ...                Live and mock: nothing (they have their own missions). Returns the mission's id, or None.
    ${is_local}=    Is Local Mode
    IF    not ${is_local}    RETURN    ${NONE}
    Open E2E Desktop Browser
    TRY
        ${platoon}=    Set Variable    {"id": ${LOCAL_MY_PLATOON_ID}}
        ${tmr}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${platoon}    originatingUnit=${platoon}
        ...    createdByUnit=${platoon}    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}
        Take Request Steps    ${tmr}    SUBMIT    ACKNOWLEDGE
        # Planned to leave now; En route below sets its start time (what the roster goes by) to now, in today's Zulu day.
        ${leaves}=    Evaluate    datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:00Z')    modules=datetime
        ${mission}=    Create Local Mission For TMR    ${tmr}    departure=${leaves}
        ${trucks}=    Api Call    GET    /missions/${mission}/candidates/equipment?unitId=${LOCAL_MY_UNIT_ID}&size=5
        ${rows}=    Evaluate    (lambda b: b if isinstance(b, list) else next((b[k] for k in ('results', 'content', 'items', 'rows', 'data') if isinstance((b or {}).get(k), list)), []))($trucks['body'])
        Should Not Be Empty    ${rows}    No truck of unit ${LOCAL_MY_UNIT_ID} to put on mission ${mission}: ${trucks}[body]
        ${truck}=    Evaluate    $rows[0].get('id') or $rows[0].get('equipmentId')
        ${load}=    Evaluate    {'organizationId': ${LOCAL_MY_UNIT_ID}, 'missionId': int($mission), 'primeMoverId': $truck, 'driverId': None, 'aDriverId': None, 'vmcId': None, 'trailerId': None, 'tandemId': None, 'statusId': None, 'dispatchStatusId': None, 'dispatchStatusDate': None, 'destination': None, 'reportTo': None, 'requestedBy': None, 'comments': 'E2E test load'}
        ${made}=    Api Call    POST    /missions/${mission}/loads    ${load}
        Should Be True    ${made}[status] in (200, 201)    Adding a load to mission ${mission} was refused: ${made}[body]
        # The roster keeps the missions that have started (start time set on Mission Pending -> En Route); demo.all is
        # System Support, so it overrides the status there instead of walking the plan, crew, approve and dispatch steps.
        FOR    ${status}    IN    240    250
            ${moved}=    Api Call    POST    /missions/${mission}/status-override    ${{ {'statusId': int($status), 'reason': 'E2E test data: a mission under way for the run roster'} }}
            Should Be Equal As Integers    ${moved}[status]    200    Overriding mission ${mission} to status ${status} was refused: ${moved}[body]
        END
        Log    Mission ${mission} left (en route) ${leaves} with TMR ${tmr} and one load, for this test.
    FINALLY
        Close E2E Browser
    END
    RETURN    ${mission}

Have Federal Catalogue Test Items On Local
    [Documentation]    Local: the federal catalogue (PUB LOG) holds every NSN of @{nsns}. A missing one (a fresh or reset
    ...                database) loads the suite's one-file edition, resources/testdata/publog-catalogue-e2e.jsonl, as
    ...                System Support does in Admin > Data feeds: upload, then "Load this edition" (the whole file: every
    ...                e2e item, so a load never takes another one out). Needs the catalogue
    ...                feed on (dev.env CATALOGUE_PUBLOG_ENABLED and FEEDS_PIPELINE_ENABLED); with it off, nothing is
    ...                loaded and the test skips as before. Loaded data stays (reference data, as the seed's).
    ...                Live and mock: nothing. Needs a signed-in page.
    [Arguments]    @{nsns}
    ${is_local}=    Is Local Mode
    IF    not ${is_local}    RETURN
    ${missing}=    Create List
    FOR    ${nsn}    IN    @{nsns}
        ${hit}=    Api Call    GET    /catalogue/items/suggest?q=${nsn}
        ${has}=    Evaluate    (lambda b, n: isinstance(b, list) and any(i.get('nsn') == n and (i.get('source') == 'catalogue' or i.get('catalogueUnitOfIssue') or i.get('catalogueId')) for i in b))($hit['body'], $nsn)
        IF    not ${has}    Append To List    ${missing}    ${nsn}
    END
    IF    not $missing    RETURN
    ${feed}=    Api Call    GET    /feeds/pipeline/catalogue/loads?limit=1
    IF    ${feed}[status] != 200
        Log    The catalogue feed is not on here (${feed}[status]): ${missing} not loaded.    WARN
        RETURN
    END
    # The test page's own write block (records pages) must not stop the set-up: lifted for the load, then put back.
    ${was}=    Execute Javascript    const b = window.__gladmE2EBlockWrites; window.__gladmE2EBlockWrites = null; return b || null;
    TRY
        ${text}=    Get File    ${CURDIR}${/}testdata${/}publog-catalogue-e2e.jsonl
        ${bytes}=    Evaluate    $text.encode('utf-8')
        ${start}=    Evaluate    {'name': 'publog-catalogue-e2e.jsonl', 'contentType': 'application/x-ndjson', 'size': len($bytes), 'sha256': hashlib.sha256($bytes).hexdigest()}    modules=hashlib
        ${up}=    Api Call    POST    /feeds/pipeline/sources/publog_catalogue/uploads    ${start}
        Should Be Equal As Integers    ${up}[status]    200    Starting the catalogue upload was refused: ${up}[body]
        ${sent}=    Execute Async Javascript
        ...    const done = arguments[arguments.length - 1];
        ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
        ...    const headers = {'Content-Type': 'application/octet-stream'};
        ...    const token = (window.GLADM_CONFIG || {}).csrfToken; if (token) headers['X-GLADM-CSRF'] = token;
        ...    fetch(base + '/feeds/pipeline/uploads/' + arguments[0] + '?offset=0', {method: 'PUT', credentials: 'include', headers, body: new TextEncoder().encode(arguments[1])})
        ...      .then(async (r) => done({status: r.status, body: await r.text()})).catch((e) => done({status: -1, body: String(e)}));
        ...    ARGUMENTS    ${up}[body][id]    ${text}
        Should Be Equal As Integers    ${sent}[status]    200    Sending the catalogue file was refused: ${sent}[body]
        ${landed}=    Api Call    POST    /feeds/pipeline/uploads/${up}[body][id]/complete
        Should Be Equal As Integers    ${landed}[status]    200    Landing the catalogue file was refused: ${landed}[body]
        ${load}=    Api Call    POST    /feeds/pipeline/catalogue/loads    ${{ {'fileId': $landed['body']['file']['id'], 'edition': '2026-12-16'} }}
        Should Be Equal As Integers    ${load}[status]    200    Starting the catalogue load was refused: ${load}[body]
        FOR    ${i}    IN RANGE    60
            ${now}=    Api Call    GET    /feeds/pipeline/catalogue/loads/${load}[body][id]
            IF    $now['body'].get('state') in ('done', 'failed')    BREAK
            Sleep    1s
        END
        Should Be Equal    ${now}[body][state]    done    The catalogue test load did not finish: ${now}[body]
    FINALLY
        IF    $was is not None
            Execute Javascript    window.__gladmE2EBlockWrites = arguments[0];    ARGUMENTS    ${was}
        END
    END
    Log    Loaded the federal catalogue test edition (${now}[body][added] added) for ${missing}.

Open Draft TMR For This Test
    [Documentation]    Mock: fixture draft TMR 6013. Local (writes allowed): a new draft TMR of the test's own, requested by
    ...                demo.all's unit, with 6013's one pallet line (or ${cargo}, JSON). Opens
    ...                protected/requests/<id>/${path} and returns the id.
    [Arguments]    ${path}=${EMPTY}    ${cargo}=${LOCAL_PALLET_CARGO}    &{open}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        ${id}=    Set Variable    6013
        Open E2E Desktop Browser    navigate_to=protected/requests/6013/${path}    &{open}
    ELSE
        Require Writable Target
        Open E2E Desktop Browser    &{open}
        ${mine}=    Set Variable    {"id": ${LOCAL_MY_UNIT_ID}}
        # A unit cannot support its own TMR: the other company of the battalion supports it.
        ${id}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${mine}    originatingUnit=${mine}    createdByUnit=${mine}
        ...    supportingUnit={"id": ${LOCAL_OTHER_UNIT_ID}}    cargo=${cargo}
        Goto E2E App    protected/requests/${id}/${path}
    END
    RETURN    ${id}

Remember New TMR From This Page
    [Documentation]    Local: the TMR the test just made (the open page is its edit or view) goes to the teardown's cleanup.
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}    Remember Created Record    request

Turn On Support Section For This Test
    [Documentation]    Local: lets ${unit} support its own TMRs (a support section, feedback #231) for this test; the
    ...                teardown's Delete Created Records As Their Maker turns it off again when it was off.
    [Arguments]    ${unit}=${LOCAL_MY_UNIT_ID}
    ${now}=    Api Call    GET    /units/${unit}/support-section
    Should Be Equal As Integers    ${now}[status]    200    Support section of unit ${unit}: ${now}[body]
    IF    ${now}[body][hasSupportSection]    RETURN
    ${set}=    Api Call    PUT    /units/${unit}/support-section    ${{ {'hasSupportSection': True} }}
    Should Be True    200 <= ${set}[status] < 300    Turning on the support section of unit ${unit} was refused: ${set}[body]
    Set Test Variable    ${E2E_SUPPORT_SECTION_TO_UNDO}    ${unit}

Local Login For Roles
    [Documentation]    The local stack's demo login for a mock role seed (JSON list, as ["GENERALUSER","MSCG4MANAGER"]): every
    ...                seeded role login is demo.<role> (lower case, letters and digits, without a "(…)" part) with that
    ...                role and General user. Fails for a seed with more than one role besides General user (no such
    ...                login); ["GENERALUSER"] alone is demo.generaluser.
    [Arguments]    ${roles}
    ${login}=    Evaluate    (lambda rs: (lambda own: ('demo.' + re.sub(r'[^a-z0-9]', '', re.sub(r'\\(.*\\)', '', own[0]).lower())) if len(own) == 1 else ('demo.generaluser' if not own else None))([r for r in rs if r != 'GENERALUSER']))(json.loads($roles))    modules=json,re
    Should Not Be Equal    ${login}    ${None}    The local stack has no one demo login with the roles ${roles}.
    RETURN    ${login}

