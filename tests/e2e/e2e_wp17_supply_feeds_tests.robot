*** Settings ***
Documentation     WP-17: gladm/ui e2e specs of supply, readiness and data feeds, ported at the specs' sizes:
...               - clc2s-batch-23 (1440, 768, 390): C006, Home › All areas › GCSS status comparison opens the GCSS
...                 report (TAMCN category, colour legend, the day each status began); C370, Reports › Equipment deadline
...                 report (deadlined vehicles, days down, cause, readiness by vehicle type, CSV export).
...               - clc2s-logstat-simulate (1440, 768, 390): LOGSTAT › Simulate at 150% use, one item's use and resupply
...                 changed, run, back to as counted; only the simulate read is POSTed.
...               - clc2s-readiness-simulate (1440, 768, 390): Unit readiness › Simulate with breakdowns, late repairs and
...                 replacements, back to as recorded; only the simulate read is POSTed.
...               - clc2s-send-supplies (1440, 768, 390): a fuel point's card on the Operations map › Send to another
...                 unit's fuel point; the card and its Recent changes show the send.
...               - feeds-blank-cells (1440, 768; phones are read only): a source's Settings "Blank cells keep what's
...                 stored" and "Treat these as blank" saved and read back; the wizard's check says what blank cells do
...                 and checks again after a change.
...               Mock: the specs as written (their fixture names and numbers: 600220, 2 of 4 vehicles, D1062, JP-8, Fuel
...               point Las Pulgas and Horno, Unit phone list).
...               Local (demo.all, home unit 1st DSB GDC): the same steps on the site's own data. GCSS: the summary, the
...               readiness table and the export are checked against each other (percent, sums, each type's line, days
...               deadlined from the date deadlined); the local stack holds no GCSS-MC extract, so no SR numbers are
...               checked. LOGSTAT Simulate uses 1st DSB GDC's prepared LOGSTAT history (diesel; Prepare Local Test Data).
...               Send supplies adds two fuel points of the test's own (E2E WP-17 fuel point <stamp> A at 1st DSB GDC with
...               4,000 of a JP-8 item, B at a platoon below it with 600) through the map's API, sends 1,500 and checks
...               both, and removes both in the teardown. Blank cells adds a published phone list of the test's own (E2E
...               WP-17 phone list) and the wizard a draft (from e2e-wp17-phones.csv); the teardown retires and deletes
...               every feed named so. Nothing the site had is changed.
...               Live: read-only. Pages are walked and simulations run (they are reads); writes are blocked as a backstop
...               (${SUPPLY_WRITES}, ${DT_WRITES}, non-GET only) and checked untried. The deadline export (it records an
...               export first) is opened and left; Send supplies is filled in and cancelled; the blank cells settings are
...               filled in and the test passes before Save; the wizard stops before the upload (it makes a draft). A test
...               skips when the live account has no such data (no supply point to send from, no data source, no LOGSTAT).
...               Not ported: the journey pictures (JOURNEY_SHOTS, J18_SHOTS, J12_SHOTS, J31_SHOTS, JOURNEY_SHOT).
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_supply_steps.resource
Resource          ../../resources/e2e_reports_steps.resource
Resource          ../../resources/e2e_data_testing_steps.resource
Test Teardown     Run Keywords    Clean Up WP17 Local Data    AND    Close E2E Browser
Test Tags         e2e    e2e_wp17_supply_feeds    wp-17

*** Variables ***
${FEEDS}                protected/admin/feeds
# The spec's one-row phone list (feeds-blank-cells.spec.ts CSV).
@{PHONE_CSV}            Name,Rank,Unit,Phone,Email    Ana Diaz,SSgt,1st MLG,760-555-0142,ana.diaz@usmc.mil
# The phone list the local Settings test adds (two people), as the WP-14 suite's.
@{LOCAL_FEED_CSV}       Name,Rank,Unit,Phone,Email    Ana Diaz,SSgt,1st MLG,760-555-0142,ana.diaz@usmc.mil
...                     Cy Lee,Cpl,CLB-5,760-555-0199,cy.lee@usmc.mil
${LOCAL_FEED_NAME}      E2E WP-17 phone list
# What this suite's local feeds are called (name or key): the teardown removes only these.
${WP17_FEED_RE}         (?i)e2e[ -]?wp-?17
# Live backstop of the readiness page: every write but the simulate read.
${READINESS_WRITES}     ${SUPPLY_WRITES}|/unit-readiness(?!/simulate)
${LOCAL_LOGSTAT_SIM_ITEM}    Diesel fuel, bulk

*** Test Cases ***
# ==============================================================================
# clc2s-batch-23.spec.ts
# ==============================================================================
Home Opens The GCSS Status Comparison With Category, Legend And Status Dates At 1440
    [Documentation]    C006. Mock: category D – Delta · Motor Transport, and 600220's Admin deadline dated 9 days ago.
    ...                Local and live: the first category offered, and every status date shown is a real day, not
    ...                after today.
    [Tags]    spec:clc2s-batch-23
    Check GCSS Comparison From Home    1440    900

Home Opens The GCSS Status Comparison With Category, Legend And Status Dates At 768
    [Tags]    spec:clc2s-batch-23
    Check GCSS Comparison From Home    768    1024

Home Opens The GCSS Status Comparison With Category, Legend And Status Dates At 390
    [Tags]    spec:clc2s-batch-23
    Check GCSS Comparison From Home    390    844

The Deadline Report Lists Deadlined Vehicles With Days Down, Cause And Readiness, And Exports At 1440
    [Documentation]    C370. Mock: 2 of 4 vehicles deadlined, 600220 (GLADM only, its cause and remarks) and 600112
    ...                (GCSS-MC only, SR-26-0441, AWP), D1062 1 (33%), and the CSV's lines. Local: the summary's percent and
    ...                sources add up, the readiness table sums to it, the list has every deadlined vehicle (up to a page)
    ...                with where it is deadlined and days down matching its date, and the CSV carries the first type's
    ...                readiness line and the first serial. Live: the same reads; the export menu is opened and left.
    [Tags]    spec:clc2s-batch-23
    Check Deadline Report    1440    900

The Deadline Report Lists Deadlined Vehicles With Days Down, Cause And Readiness, And Exports At 768
    [Tags]    spec:clc2s-batch-23
    Check Deadline Report    768    1024

The Deadline Report Lists Deadlined Vehicles With Days Down, Cause And Readiness, And Exports At 390
    [Tags]    spec:clc2s-batch-23
    Check Deadline Report    390    844

# ==============================================================================
# clc2s-logstat-simulate.spec.ts
# ==============================================================================
LOGSTAT Simulate Runs The Newest LOGSTAT With More Use And A Resupply, Writing Nothing At 1440
    [Documentation]    Mock: JP-8. Local: 1st DSB GDC's diesel (its prepared history). Live: the first item listed;
    ...                skips when the account's unit has no LOGSTAT. Every target: only POST /logstat/simulate is sent.
    [Tags]    spec:clc2s-logstat-simulate
    Check Logstat Simulate    1440    900

LOGSTAT Simulate Runs The Newest LOGSTAT With More Use And A Resupply, Writing Nothing At 768
    [Tags]    spec:clc2s-logstat-simulate
    Check Logstat Simulate    768    1024

LOGSTAT Simulate Runs The Newest LOGSTAT With More Use And A Resupply, Writing Nothing At 390
    [Tags]    spec:clc2s-logstat-simulate
    Check Logstat Simulate    390    844

# ==============================================================================
# clc2s-readiness-simulate.spec.ts
# ==============================================================================
Readiness Simulate Runs Marines And Vehicles With Breakdowns And Replacements, Writing Nothing At 1440
    [Documentation]    Every target: the account's unit (local: 1st DSB GDC). "Went down" is checked when the unit has
    ...                vehicles to count (local and live); only POST /unit-readiness/simulate is sent.
    [Tags]    spec:clc2s-readiness-simulate
    Check Readiness Simulate    1440    900

Readiness Simulate Runs Marines And Vehicles With Breakdowns And Replacements, Writing Nothing At 768
    [Tags]    spec:clc2s-readiness-simulate
    Check Readiness Simulate    768    1024

Readiness Simulate Runs Marines And Vehicles With Breakdowns And Replacements, Writing Nothing At 390
    [Tags]    spec:clc2s-readiness-simulate
    Check Readiness Simulate    390    844

# ==============================================================================
# clc2s-send-supplies.spec.ts
# ==============================================================================
A Fuel Point Sends JP-8 To Another Unit's Fuel Point And Both Keep It At 1440
    [Documentation]    Mock: Fuel point Las Pulgas (4,000 gal) sends 1,500 to Fuel point Horno · 1/5 (600 gal). Local: the
    ...                test's own two fuel points (made and removed by the test), the same amounts. Live: the account's first
    ...                supply point with stock and another one; the form is filled in and cancelled (no send).
    [Tags]    spec:clc2s-send-supplies
    Check Send Supplies    1440    900

A Fuel Point Sends JP-8 To Another Unit's Fuel Point And Both Keep It At 768
    [Tags]    spec:clc2s-send-supplies
    Check Send Supplies    768    1024

A Fuel Point Sends JP-8 To Another Unit's Fuel Point And Both Keep It At 390
    [Tags]    spec:clc2s-send-supplies
    Check Send Supplies    390    844

# ==============================================================================
# feeds-blank-cells.spec.ts
# ==============================================================================
A Feed Keeps What Is Stored When A Cell Is Blank And Lists What Counts As Blank At 1440
    [Documentation]    Mock: Unit phone list. Local: the test's own published phone list (removed after). Live: the first
    ...                data source with Settings; filled in, passes before Save.
    [Tags]    spec:feeds-blank-cells
    Check Feed Blank Cell Settings    1440    900

A Feed Keeps What Is Stored When A Cell Is Blank And Lists What Counts As Blank At 768
    [Tags]    spec:feeds-blank-cells
    Check Feed Blank Cell Settings    768    1024

The Check Before Saving Says What Blank Cells Do And Changing It Checks Again At 1440
    [Documentation]    Mock and local: the spec's one-row phone list (local: a draft of the test's own, removed after).
    ...                Live: passes before the upload.
    [Tags]    spec:feeds-blank-cells
    Check Wizard Blank Cells    1440    900

The Check Before Saving Says What Blank Cells Do And Changing It Checks Again At 768
    [Tags]    spec:feeds-blank-cells
    Check Wizard Blank Cells    768    1024

*** Keywords ***
# ==============================================================================
# clc2s-batch-23: GCSS report
# ==============================================================================
Check GCSS Comparison From Home
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    Open Reports Page    protected/today?view\=areas    ${width}    ${height}    what=Home
    ${tile}=    Set Variable    [data-slot=area-tile][data-tile="equipment-status-comparison"]
    ${shown}=    Run Keyword And Return Status    Wait Until Element Is Visible    css:${tile}    timeout=20s
    IF    ${is_live} and not ${shown}
        Reports Writes Should Not Have Been Tried
        Skip    Home's All areas has no GCSS status comparison tile for the live account.
    END
    Element Should Be Visible    css:${tile}
    Element Should Contain    css:${tile}    GCSS status comparison
    Click Role Element    link    /GCSS status comparison/    within=${tile}
    Location Should Match    /protected/reports/gcss(\\?|$)
    Main Heading Should Be    GCSS report    exact=${True}
    Node Text Should Be Shown    main    /with no GCSS record/    timeout=20s
    ${legend}=    Wait For Role Element    region    Colour legend    exact=${True}    within=main
    Element Text Should Contain Now    ${legend}    Yellow: verify the status in your local standard operating procedures
    Show Report Filters
    ${category}=    Labelled Control    main    TAMCN category
    IF    ${is_mock}
        ${n}=    Execute Javascript
        ...    return [...arguments[0].options].filter((o) => o.textContent.includes('D – Delta · Motor Transport')).length;
        ...    ARGUMENTS    ${category}
        Should Be Equal As Integers    ${n}    1
        ${value}=    Set Variable    D
        ${designation}=    Set Variable    Delta · Motor Transport
    ELSE
        # The site's own categories: Motor Transport (D) when the unit holds any, else the first one offered.
        ${option}=    Wait Until Keyword Succeeds    20s    500ms    First Category Option    ${category}
        Skip Live If    ${{ $option is None }}    The live account's unit holds no vehicle types (no TAMCN category).
        Should Not Be Equal    ${option}    ${None}    The local unit holds no vehicle types (no TAMCN category offered).
        ${value}=    Set Variable    ${option}[value]
        ${designation}=    Evaluate    $option['text'].split(' – ', 1)[-1]
    END
    Select From List By Value    ${category}    ${value}
    Location Should Match    [?&]cat\=${value}(&|$)
    ${escaped}=    Evaluate    re.escape($designation)    modules=re
    Node Text Should Be Shown    main    /TAMCN category ${escaped}/
    Page Overflow Should Be At Most    0
    IF    ${width} > 390
        IF    ${is_mock}
            # The admin deadline began 9 days ago in the practice data: its status date is that day, not today.
            ${day}=    Evaluate
            ...    (lambda d: f"{d.day} {d.strftime('%b')} {d.year}")(datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(days=9))
            ...    modules=datetime
            ${row}=    Row With Row Header    main    600220
            Element Text Should Contain Now    ${row}    Admin deadline
            Element Text Should Contain Now    ${row}    Admin deadline${day}
        ELSE
            Status Dates Should Be Past Days
        END
    END
    Reports Writes Should Not Have Been Tried

First Category Option
    [Documentation]    The category select's Motor Transport option (D) or its first real one, as {value, text}; None when
    ...                the select offers none (once the unit's vehicle types have loaded).
    [Arguments]    ${select}
    ${option}=    Execute Javascript
    ...    const s = arguments[0]; if (s.disabled) throw new Error('still loading');
    ...    const real = [...s.options].filter((o) => o.value !== '');
    ...    const o = real.find((x) => x.value === 'D') || real[0];
    ...    return o ? {value: o.value, text: o.textContent.trim()} : null;
    ...    ARGUMENTS    ${select}
    RETURN    ${option}

Row With Row Header
    [Documentation]    getByRole('row').filter({has: getByRole('rowheader', {name})}) in ${scope} (waits).
    [Arguments]    ${scope}    ${name}    ${timeout}=15s
    ${row}=    Wait Until Keyword Succeeds    ${timeout}    250ms    Row With Row Header Now    ${scope}    ${name}
    RETURN    ${row}

Row With Row Header Now
    [Arguments]    ${scope}    ${name}
    ${row}=    Execute Javascript
    ...    const root = typeof arguments[0] === 'string' ? document.querySelector(arguments[0]) : arguments[0];
    ...    if (!root) return null;
    ...    return [...root.querySelectorAll('tr')].find((r) => r.getClientRects().length > 0 && [...r.querySelectorAll('th[scope="row"], [role="rowheader"]')].some((h) => (h.textContent || '').replace(/\\s+/g, ' ').trim() === arguments[1])) || null;
    ...    ARGUMENTS    ${scope}    ${name}
    Should Not Be Equal    ${row}    ${None}    No row headed ${name} in ${scope}.
    RETURN    ${row}

Status Dates Should Be Past Days
    [Documentation]    Local and live (C006 status date): every Op. Status Date the status table shows is a real day, not
    ...                after today (the day the status began, which an older status shows as an earlier day).
    ${problems}=    Wait Until Keyword Succeeds    20s    500ms    Execute Javascript
    ...    const t = [...document.querySelectorAll('main table')].find((x) => [...x.querySelectorAll('thead th')].some((h) => (h.textContent || '').trim().startsWith('Op. Status Date')));
    ...    if (!t) throw new Error('no status table yet');
    ...    const i = [...t.querySelectorAll('thead th')].findIndex((h) => (h.textContent || '').trim().startsWith('Op. Status Date'));
    ...    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    ...    const n = new Date(); const today = Date.UTC(n.getUTCFullYear(), n.getUTCMonth(), n.getUTCDate());
    ...    const out = [];
    ...    for (const r of t.querySelectorAll('tbody tr')) { const s = ((r.children[i] || {}).textContent || '').trim(); if (!s) continue;
    ...      const m = /^(\\d{1,2}) ([A-Z][a-z]{2}) (\\d{4})$/.exec(s); if (!m || months.indexOf(m[2]) < 0) { out.push('unreadable: ' + s); continue; }
    ...      if (Date.UTC(+m[3], months.indexOf(m[2]), +m[1]) > today) out.push('after today: ' + s); }
    ...    return out;
    Should Be Empty    ${problems}    Op. Status Date: ${problems}

Check Deadline Report
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    # Local: the export's audit record (POST /exports/record) is let through; live blocks it.
    Open Reports Page    protected/reports?q\=deadline    ${width}    ${height}    what=the Report library    local_writes=${True}
    Click Role Element    link    /Equipment deadline report/    within=main    timeout=20
    Location Should Match    /protected/reports/gcss\\?tab\=deadline
    ${radio}=    Wait For Role Element    radio    Deadline report    exact=${True}    within=main    timeout=20
    Element Checked Should Be    ${radio}    ${True}    20s
    IF    ${is_mock}
        Node Text Should Be Shown    main    /2 of 4 vehicles deadlined, 50% mission capable/    timeout=20s
        Node Text Should Be Shown    main    /1 in GLADM only, 1 in GCSS-MC only/
        ${readiness}=    Wait For Role Element    table    Readiness by vehicle type    exact=${True}    within=main
        ${d1062}=    Row With Row Header    ${readiness}    D1062
        Element Text Should Match Now    ${d1062}    1 \\(33%\\)
        ${dead}=    Set Variable    ${2}
        ${first_line}=    Set Variable    D1062 Truck, Cargo, MTVR: 3 possessed, 2 deadlined, 1 mission capable (33%)
    ELSE
        ${summary}=    Deadline Summary Should Add Up
        ${dead}=    Set Variable    ${summary}[dead]
        ${first_line}=    Set Variable    ${summary}[first_line]
    END
    Page Overflow Should Be At Most    0
    IF    not ${is_mock} and ${dead} == 0
        Node Text Should Be Shown    main    /No vehicle is deadlined in GLADM or GCSS-MC/
        Reports Writes Should Not Have Been Tried
        Skip    No vehicle of the account's unit is deadlined, so the report lists none (nothing to export).
    END
    ${shown}=    Evaluate    min(int($dead), 50)
    ${serial}=    Set Variable    ${EMPTY}
    IF    ${width} > 390
        ${list}=    Wait For Role Element    table    /Deadlined vehicles/    within=main
        IF    ${is_mock}
            Role Count Should Reach    row    ${NONE}    3    within=${list}
            ${admin}=    Row With Row Header    ${list}    600220
            Element Text Should Contain Now    ${admin}    GLADM only
            Element Text Should Contain Now    ${admin}    Admin (records, inspection due)
            Element Text Should Contain Now    ${admin}    Awaiting LTI paperwork from the battalion
            ${gcss}=    Row With Row Header    ${list}    600112
            Element Text Should Contain Now    ${gcss}    GCSS-MC only
            Element Text Should Contain Now    ${gcss}    SR-26-0441
            Element Text Should Contain Now    ${gcss}    AWP
            ${serial}=    Set Variable    600220
        ELSE
            Role Count Should Reach    row    ${NONE}    ${{ $shown + 1 }}    within=${list}
            ${serial}=    First Deadline Row Should Add Up    ${list}
        END
    ELSE
        ${cards}=    Wait For Role Element    list    Vehicles    exact=${True}    within=main
        IF    ${is_mock}
            Role Count Should Reach    listitem    ${NONE}    2    within=${cards}
            ${admin}=    Item With Text    ${cards}    li    600220
            Element Text Should Contain Now    ${admin}    GLADM only
            Element Text Should Contain Now    ${admin}    Days Deadlined
        ELSE
            Role Count Should Reach    listitem    ${NONE}    ${shown}    within=${cards}
            ${first}=    Wait For Role Element    listitem    within=${cards}
            Element Text Should Match Now    ${first}    GLADM only|GCSS-MC only|GLADM and GCSS-MC
            Element Text Should Match Now    ${first}    Date Deadlined|Days Deadlined|Cause
        END
    END
    # The export is the same rows with the readiness lines on top.
    Click Role Element    button    /^Export/    within=main
    ${csv}=    Wait For Role Element    menuitem    /CSV/
    IF    ${is_live}
        # The export records itself first (POST /exports/record, a write): the menu is only opened and left.
        Press Escape
        Reports Writes Should Not Have Been Tried
        RETURN
    END
    Capture Next Download
    Click Element    ${csv}
    ${file}=    Get Captured Download
    ${text}=    Downloaded Text    ${file}
    Should Contain    ${text}    Equipment Deadline Report
    Should Contain    ${text}    ${first_line}
    Should Contain    ${text}    Days Deadlined
    IF    $serial    Should Contain    ${text}    ${serial}

Deadline Summary Should Add Up
    [Documentation]    Local and live: "<a> of <b> vehicles deadlined, <p>% mission capable; <x> in GLADM and GCSS-MC, <y> in
    ...                GLADM only, <z> in GCSS-MC only": p is the mission capable share of b, x + y + z is a, and the
    ...                Readiness by vehicle type table sums to b possessed and a deadlined, each line's mission capable
    ...                being possessed less deadlined with its percent. Returns {dead, total, first_line} (first_line: the
    ...                table's first type as the export writes it).
    ${line}=    Wait Until Keyword Succeeds    30s    500ms    Deadline Summary Line
    ${empty}=    Evaluate    $line.startswith('EMPTY:')
    Skip Live If    ${empty}    The live account's unit has no vehicles: ${line}
    Should Not Be True    ${empty}    The deadline report shows no vehicles: ${line}
    ${m}=    Evaluate
    ...    re.search(r'(\\d[\\d,]*) of (\\d[\\d,]*) vehicles? deadlined, (\\d+)% mission capable; (\\d[\\d,]*) in GLADM and GCSS-MC, (\\d[\\d,]*) in GLADM only, (\\d[\\d,]*) in GCSS-MC only', $line)
    ...    modules=re
    Should Not Be Equal    ${m}    ${None}    The deadline summary reads: ${line}
    ${n}=    Evaluate    [int(g.replace(',', '')) for g in $m.groups()]
    ${want}=    Evaluate    0 if $n[1] == 0 else math.floor(($n[1] - $n[0]) * 100 / $n[1] + 0.5)    modules=math
    Should Be Equal As Integers    ${n}[2]    ${want}    Mission capable: ${line}
    Should Be Equal As Integers    ${{ $n[3] + $n[4] + $n[5] }}    ${n}[0]    Where they are deadlined does not add up: ${line}
    ${table}=    Wait For Role Element    table    Readiness by vehicle type    exact=${True}    within=main
    ${rows}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('tbody tr')].map((r) => [...r.children].map((c) => (c.textContent || '').replace(/\\s+/g, ' ').trim()));
    ...    ARGUMENTS    ${table}
    Should Not Be Empty    ${rows}    The readiness table has no vehicle type.
    ${parsed}=    Evaluate
    ...    [(r[0], r[1], int(r[2].replace(',', '')), int(r[3].replace(',', '')), re.match(r'([\\d,]+) \\((\\d+)%\\)', r[4])) for r in $rows]
    ...    modules=re
    Should Be Equal As Integers    ${{ sum(p[2] for p in $parsed) }}    ${n}[1]    Possessed does not sum to the summary's vehicles.
    Should Be Equal As Integers    ${{ sum(p[3] for p in $parsed) }}    ${n}[0]    Deadlined does not sum to the summary's.
    ${bad}=    Evaluate
    ...    [r for r, p in zip($rows, $parsed) if not p[4] or int(p[4].group(1).replace(',', '')) != p[2] - p[3] or int(p[4].group(2)) != (0 if p[2] == 0 else math.floor((p[2] - p[3]) * 100 / p[2] + 0.5))]
    ...    modules=math
    Should Be Empty    ${bad}    Readiness lines that do not add up: ${bad}
    ${p}=    Set Variable    ${parsed}[0]
    ${first_line}=    Evaluate
    ...    '{}{}: {:,} possessed, {:,} deadlined, {:,} mission capable ({}%)'.format($p[0], ' ' + $p[1] if $p[1] else '', $p[2], $p[3], $p[2] - $p[3], $p[4].group(2))
    ${out}=    Create Dictionary    dead=${n}[0]    total=${n}[1]    first_line=${first_line}
    RETURN    ${out}

Deadline Summary Line
    [Documentation]    The report's totals line (aria-live, "... mission capable; ..."), or "EMPTY: <words>" when the unit
    ...                has no vehicles; fails while the report loads.
    ${line}=    Execute Javascript
    ...    const main = document.querySelector('main');
    ...    const p = [...main.querySelectorAll('p[aria-live="polite"]')].find((x) => /mission capable;/.test(x.textContent || ''));
    ...    if (p) return p.textContent.replace(/\\s+/g, ' ').trim();
    ...    const m = /No vehicles in this unit[^.]*\\./.exec(main.innerText || ''); return m ? 'EMPTY: ' + m[0] : null;
    Should Not Be Equal    ${line}    ${None}    The deadline report has not loaded yet.
    RETURN    ${line}

First Deadline Row Should Add Up
    [Documentation]    Local and live: the deadlined list's first row says where it is deadlined, and its Days Deadlined is
    ...                the whole Zulu days from its Date Deadlined to today. Returns its serial.
    [Arguments]    ${table}
    ${r}=    Execute Javascript
    ...    const t = arguments[0]; const heads = [...t.querySelectorAll('thead th')].map((h) => (h.textContent || '').trim());
    ...    const row = t.querySelector('tbody tr'); if (!row) return {problem: 'no row'};
    ...    const cell = (w) => { const i = heads.findIndex((h) => h.startsWith(w)); return i < 0 || !row.children[i] ? '' : (row.children[i].textContent || '').replace(/\\s+/g, ' ').trim(); };
    ...    const src = cell('Deadlined In'); const day = cell('Date Deadlined'); const days = cell('Days Deadlined');
    ...    const serial = cell('Serial Number');
    ...    if (!/^(GLADM only|GCSS-MC only|GLADM and GCSS-MC)$/.test(src)) return {problem: 'Deadlined In reads "' + src + '"', serial};
    ...    if (!day) return {problem: '', serial};
    ...    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    ...    const m = /^(\\d{1,2}) ([A-Z][a-z]{2}) (\\d{4})$/.exec(day); if (!m) return {problem: 'Date Deadlined reads "' + day + '"', serial};
    ...    const n = new Date(); const today = Date.UTC(n.getUTCFullYear(), n.getUTCMonth(), n.getUTCDate());
    ...    const want = Math.max(0, Math.round((today - Date.UTC(+m[3], months.indexOf(m[2]), +m[1])) / 86400000));
    ...    return {problem: Number(days.replace(/,/g, '')) === want ? '' : 'Days Deadlined ' + days + ' for ' + day + ' (want ' + want + ')', serial};
    ...    ARGUMENTS    ${table}
    Should Be Empty    ${r}[problem]    The first deadlined vehicle: ${r}[problem]
    ${serial}=    Evaluate    '' if $r.get('serial') in (None, 'No serial') else $r['serial']
    RETURN    ${serial}

# ==============================================================================
# clc2s-logstat-simulate
# ==============================================================================
Check Logstat Simulate
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    # Local: Open Supply Page gives 1st DSB GDC its LOGSTAT history first (a LOGSTAT page).
    Open Supply Page    protected/logstat?tab\=simulate    ${width}    ${height}    what=LOGSTAT
    ${box}=    Set Variable    [data-slot="logstat-simulate"]
    Wait Until Element Is Visible    css:${box}    timeout=30s
    ${state}=    Wait Until Keyword Succeeds    30s    500ms    Simulation State    ${box}
    Skip Live If    ${{ $state == 'empty' }}    The live account's unit has no LOGSTAT to simulate.
    Should Be Equal    ${state}    ready    The simulation shows ${state} (local: 1st DSB GDC's LOGSTAT history should be there).
    Scope Text Should Match    ${box}    Nothing is saved\\.$    timeout=20s
    Verify Role Element Visible    table    /Each class over the next 14 days/    within=${box}
    ${use}=    Wait For Role Element    combobox    Daily use of every item    exact=${True}    within=${box}
    Select From List By Value    ${use}    150
    Scope Text Should Match    ${box}    every other item at 150% of its daily use
    IF    ${is_mock}
        ${pick}=    Set Variable    JP-8
    ELSE IF    ${is_local}
        ${pick}=    Set Variable    ${LOCAL_LOGSTAT_SIM_ITEM}
    ELSE
        ${pick}=    Set Variable    ${EMPTY}
    END
    ${item}=    Item With Text    ${box}    [data-slot="simulate-item"]    ${pick}    timeout=20s
    Fill Role Element    textbox    /Use a day/    500    within=${item}
    Fill Role Element    textbox    /Resupply on day/    3    within=${item}
    Fill Role Element    textbox    /Resupply amount/    2,000    within=${item}
    Click Role Element    button    Run with my changes    exact=${True}    within=${box}    index=0
    Scope Text Should Match    ${box}    with 1 item changed    timeout=20s
    ${item}=    Item With Text    ${box}    [data-slot="simulate-item"][data-changed]    ${pick}    timeout=20s
    Element Text Should Contain Now    ${item}    changed
    Document Should Not Scroll Sideways
    Axe Clean In    [data-slot="logstat-simulate"]
    Click Role Element    button    Back to as counted    exact=${True}    within=${box}
    Wait Until Keyword Succeeds    20s    250ms    Scope Shows No Text Matching    ${box}    with 1 item changed
    Only The Simulate Read Was Sent    /logstat    /logstat/simulate
    Supply Writes Should Not Have Been Tried

Simulation State
    [Documentation]    ready (the class table is drawn), empty (No LOGSTAT to start from) or error; fails while it runs.
    [Arguments]    ${box}
    ${state}=    Execute Javascript
    ...    const b = document.querySelector(arguments[0]); if (!b) return null; const t = b.textContent || '';
    ...    if (b.querySelector('[data-slot="simulate-classes"] table, [data-slot="simulate-strip"] table')) return 'ready';
    ...    if (/No LOGSTAT to start from/.test(t)) return 'empty';
    ...    if (/didn.t run|Could not|couldn.t/i.test(t) && !b.querySelector('[aria-busy="true"]')) return 'error';
    ...    return null;
    ...    ARGUMENTS    ${box}
    Should Not Be Equal    ${state}    ${None}    The simulation has not run yet.
    RETURN    ${state}

Scope Shows No Text Matching
    [Arguments]    ${scope}    ${pattern}
    ${hit}=    Run Keyword And Return Status    Scope Has Text Matching    ${scope}    ${pattern}
    Should Not Be True    ${hit}    ${scope} still shows ${pattern}.

Only The Simulate Read Was Sent
    [Documentation]    The spec's write watch: no request but GET to an address with ${part}, except the simulate read
    ...                (an address ending ${allowed}).
    [Arguments]    ${part}    ${allowed}
    ${all}=    Get Captured Fetch Requests
    ${writes}=    Evaluate
    ...    [f.get('method', '') + ' ' + f.get('url', '') for part, allowed, every in [($part, $allowed, $all)] for f in every if f.get('method', 'GET').upper() not in ('GET', 'HEAD') and part in f.get('url', '') and not f.get('url', '').split('?')[0].endswith(allowed)]
    Should Be Empty    ${writes}    The simulation sent writes: ${writes}

# ==============================================================================
# clc2s-readiness-simulate
# ==============================================================================
Check Readiness Simulate
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Supply Page    protected/readiness?view\=simulate    ${width}    ${height}    what=Unit readiness
    Live Should Not Write    ${READINESS_WRITES}
    ${box}=    Set Variable    [data-slot="readiness-simulate"]
    Wait Until Element Is Visible    css:${box}    timeout=30s
    Scope Text Should Match    ${box}    Nothing is saved\\.$    timeout=20s
    ${state}=    Wait Until Keyword Succeeds    30s    500ms    Simulation State    ${box}
    Skip Live If    ${{ $state != 'ready' }}    The live simulation did not run for the account's unit (${state}).
    Verify Role Element Visible    table    /Marines and vehicles over the next 30 days/    within=${box}
    ${breakdowns}=    Wait For Role Element    combobox    Breakdowns    exact=${True}    within=${box}
    Select From List By Value    ${breakdowns}    5
    ${late}=    Wait For Role Element    combobox    Repairs already booked finish    exact=${True}    within=${box}
    Select From List By Value    ${late}    7
    Wait Until Element Contains    css:${box} [data-slot="simulate-summary"]    With the changes    timeout=20s
    ${vehicles}=    Get Text    css:${box} [data-slot="simulate-vehicles"]
    IF    ${is_mock} or 'None to count.' not in $vehicles
        Wait Until Element Contains    css:${box} [data-slot="simulate-vehicles"]    Went down    timeout=20s
    ELSE
        Log    The unit has no vehicles to count, so none goes down ("Went down" is not shown).    WARN
    END
    Fill Role Element    textbox    /Replacements joining/    10    within=${box}
    Fill Role Element    textbox    /On day/    7    within=${box}
    Wait Until Element Contains    css:${box} [data-slot="simulate-people"]    As recorded:    timeout=20s
    Document Should Not Scroll Sideways
    Axe Clean In    [data-slot="readiness-simulate"]
    Click Role Element    button    Back to as recorded    exact=${True}    within=${box}
    Wait Until Keyword Succeeds    20s    250ms    Element Should Not Contain
    ...    css:${box} [data-slot="simulate-summary"]    With the changes
    Only The Simulate Read Was Sent    /unit-readiness    /unit-readiness/simulate
    Supply Writes Should Not Have Been Tried

# ==============================================================================
# clc2s-send-supplies
# ==============================================================================
Check Send Supplies
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    ${is_live}=    Is Live Mode
    ${touch}=    Evaluate    int($width) < 768
    # Not Open Supply Page: it blocks the supply point writes on local too, and this test sends on local.
    Open E2E Desktop Browser    width=${width}    height=${height}    touch=${touch}    runtime_monitors=${True}
    IF    ${is_live}    Block App Writes    ${SUPPLY_WRITES}
    IF    ${is_mock}
        ${s}=    Create Dictionary    from_id=601    name=Fuel point Las Pulgas    had=4,000 gal    typed=1/5
        ...    option=/Fuel point Horno · 1\\/5/    to_has=600 gal    after=2,500 gal    qty=1500
        ...    sent=Sent 1,500 gal of Turbine fuel, aviation, JP-8 to 1/5
        ...    body=${{ [{'itemId': 6001, 'quantity': 1500, 'toPointId': 651, 'reason': 'Push for the move'}] }}
    ELSE
        Goto E2E App    protected/apps
        IF    ${is_local}
            ${s}=    Local Send Supply Points
        ELSE
            ${s}=    Live Send Supply Points
        END
    END
    Goto E2E App    protected/map?focus\=supply%3A${s}[from_id]
    Skip If Live Page Denied    the Operations map
    ${card}=    Wait For Role Element    region    Supply point: ${s}[name]    exact=${True}    timeout=30
    Element Text Should Contain Now    ${card}    ${s}[had]    timeout=20s
    IF    ${is_live}
        ${can}=    Count Role Elements    button    Send    exact=${True}    within=${card}
        IF    ${can} == 0
            Supply Writes Should Not Have Been Tried
            Skip    The live account may not change this supply point (no Send on its card).
        END
    END
    Click Role Element    button    Send    exact=${True}    within=${card}
    ${title}=    Set Variable    Send supplies from ${s}[name]
    ${form}=    Wait For Role Element    form    ${title}    exact=${True}    timeout=20
    Verify Role Element Focused    heading    ${title}    exact=${True}    within=${form}
    Fill Role Element    textbox    /How many/    ${s}[qty]    within=${form}
    Fill Role Element    combobox    /Send to/    ${s}[typed]    within=${form}
    ${option}=    Wait For Role Element    option    ${s}[option]    timeout=20
    IF    ${is_live}
        Element Text Should Match Now    ${option}    has \\S|no .+ yet
    ELSE
        Element Text Should Contain Now    ${option}    has ${s}[to_has]
    END
    Click Element    ${option}
    IF    ${is_live}
        Element Text Should Match Now    ${form}    It has .+ now; this adds to it\\.|It has no .+ yet\\.
    ELSE
        Element Text Should Contain Now    ${form}    It has ${s}[to_has] now; this adds to it.
    END
    Fill Role Element    textbox    /Why/    Push for the move    within=${form}
    Axe Clean In    [data-slot="ops-send-form"]
    Page Overflow Should Be At Most    1
    IF    ${is_live}
        Click Role Element    button    Cancel    exact=${True}    within=${form}
        Wait Until Keyword Succeeds    10s    250ms    Element Gone Or Detached    ${form}
        Supply Writes Should Not Have Been Tried
        RETURN
    END
    ${before}=    Get Captured Fetch Requests    url_substring=/operations/supply-points/    method=POST
    Click Role Element    button    Send    exact=${True}    within=${form}
    Wait Until Keyword Succeeds    20s    250ms    Element Gone Or Detached    ${form}
    ${all}=    Get Captured Fetch Requests    url_substring=/operations/supply-points/    method=POST
    ${sends}=    Evaluate    [json.loads(f['body']) for f in $all[len($before):] if f.get('body')]    modules=json
    Should Be Equal    ${sends}    ${s}[body]
    ${card}=    Wait For Role Element    region    Supply point: ${s}[name]    exact=${True}    timeout=20
    Element Text Should Contain Now    ${card}    ${s}[after]    timeout=20s
    IF    ${is_mock}
        ${escaped}=    Evaluate    re.escape($s['sent'])    modules=re
        Scope Text Should Match    ${card}    ${escaped}    timeout=20s
    ELSE
        Scope Text Should Match    ${card}    ${s}[sent]    timeout=20s
        # The receiving point keeps it too (its Recent changes and its stock).
        ${to}=    Api Call    GET    /operations/supply-points/${s}[to_id]
        ${got}=    Evaluate    [i.get('quantityWords') for i in $to['body']['point']['items']]
        Should Contain    ${got}    ${s}[to_after]    The receiving point holds ${got}, not ${s}[to_after].
        ${kept}=    Evaluate    any(c.get('words', '').startswith('Received ') for c in $to['body']['changes'])
        Should Be True    ${kept}    The receiving point's Recent changes have no "Received ..." line.
    END
    Page Overflow Should Be At Most    1

Local Send Supply Points
    [Documentation]    Local: the test's own two fuel points (Make Local Send Supply Points: A at the user's unit with
    ...                4,000 of a JP-8 item, B at a unit below it with 600), remembered for the teardown, and what the test
    ...                types and expects about them (the spec's numbers; the words the server gives them).
    ${made}=    Make Local Send Supply Points    JP-8    4000    600
    Set Test Variable    ${WP17_SUPPLY_POINTS}    ${{ [$made['from']['id'], $made['to']['id']] }}
    ${from}=    Set Variable    ${made}[from]
    ${to}=    Set Variable    ${made}[to]
    ${line}=    Set Variable    ${from}[items][0]
    # "4,000 gal": the unit of issue after the number, as the server words it.
    ${uoi}=    Evaluate    $line['quantityWords'][len('4,000'):] if $line['quantityWords'].startswith('4,000') else ''
    ${pick}=    Evaluate    ' · '.join(x for x in [$to.get('name') or $to.get('label'), $to.get('unitName')] if x)
    ${option}=    Evaluate    '/' + re.escape($pick).replace('/', '\\\\/') + '/'    modules=re
    ${sent}=    Evaluate    'Sent 1,500' + re.escape($uoi) + ' of ' + re.escape($line['nomenclature']) + ' to '    modules=re
    ${s}=    Create Dictionary    from_id=${from}[id]    to_id=${to}[id]    name=${from}[name]
    ...    had=${line}[quantityWords]    typed=${made}[stamp] B    option=${option}    qty=1500
    ...    to_has=${to}[items][0][quantityWords]    after=2,500${uoi}    to_after=2,100${uoi}    sent=${sent}
    ...    body=${{ [{'itemId': $line['id'], 'quantity': 1500, 'toPointId': $to['id'], 'reason': 'Push for the move'}] }}
    RETURN    ${s}

Live Send Supply Points
    [Documentation]    Live (read-only): the account's first supply point with stock and another supply point to pick; skips
    ...                when it has fewer than two. Nothing is sent.
    ${r}=    Api Call    GET    /operations/supply-points
    ${points}=    Evaluate    $r['body'] if $r['status'] == 200 and isinstance($r['body'], list) else []
    ${from}=    Evaluate    next((p for p in $points if p.get('items') and p['items'][0].get('quantity', 0) >= 1), None)
    Skip If    $from is None or len($points) < 2    The live account has no supply point with stock and another to send to.
    ${to}=    Evaluate    next(p for fid, pts in [($from['id'], $points)] for p in pts if p['id'] != fid)
    ${name}=    Evaluate    $from.get('name') or $from.get('label')
    ${pick}=    Evaluate    ' · '.join(x for x in [$to.get('name') or $to.get('label'), $to.get('unitName')] if x)
    ${option}=    Evaluate    '/' + re.escape($pick).replace('/', '\\\\/') + '/'    modules=re
    ${s}=    Create Dictionary    from_id=${from}[id]    name=${name}    had=${from}[items][0][quantityWords]
    ...    typed=${{ ($to.get('name') or $to.get('label') or '')[:20] }}    option=${option}    qty=1
    RETURN    ${s}

# ==============================================================================
# feeds-blank-cells
# ==============================================================================
Open Feeds As System Support
    [Arguments]    ${width}    ${height}
    # Mock: the spec's extra role (gladm.mock.extraRoles); local: demo.all is System Support.
    Open Data Page    ${FEEDS}    ${width}    ${height}    extra_roles=${DT_SSP_EXTRA}    theme=light    what=Data feeds
    Main Heading Should Be    Data feeds

Check Feed Blank Cell Settings
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    ${is_live}=    Is Live Mode
    Open Feeds As System Support    ${width}    ${height}
    IF    ${is_mock}
        ${name}=    Set Variable    Unit phone list
    ELSE IF    ${is_local}
        ${name}=    Set Variable    ${LOCAL_FEED_NAME}
        Create WP17 Phone Feed    ${name}    e2e-wp17-list.csv    @{LOCAL_FEED_CSV}
        Reload Page
        Wait For App Shell
    ELSE
        ${name}=    First Live Feed Name
    END
    ${escaped}=    Evaluate    re.escape($name)    modules=re
    Click Role Element    button    /^${escaped}\\. /    timeout=20
    ${sheet}=    Wait For Role Element    dialog    ${name}    exact=${True}    timeout=20
    IF    ${is_live}
        ${tabs}=    Count Role Elements    tab    Settings    exact=${True}    within=${sheet}
        IF    ${tabs} == 0
            Data Writes Should Not Have Been Tried
            Skip    The live data source ${name} has no Settings tab for this account.
        END
    END
    Click Role Element    tab    Settings    exact=${True}    within=${sheet}
    ${form}=    Wait For Role Element    form    Settings    exact=${True}    within=${sheet}
    ${keep}=    Wait For Role Element    switch    Blank cells keep what's stored    exact=${True}    within=${form}
    # On by default: the spec's source and the local test's new one (a live source keeps its own setting).
    IF    not ${is_live}    Element Checked Should Be    ${keep}    ${True}
    Fill Role Element    textbox    Treat these as blank    null, N/A, 0.0    exact=${True}    within=${form}
    Data Checks
    Live Stops Before    Save settings (PUT /feeds/{id})
    Click Role Element    button    Save settings    exact=${True}    within=${form}
    Toast Should Show    Settings saved.
    # Saved: the sheet opened again shows the list as it was stored.
    Press Escape
    Wait Until Keyword Succeeds    10s    250ms    Element Gone Or Detached    ${sheet}
    Click Role Element    button    /^${escaped}\\. /
    ${again}=    Wait For Role Element    dialog    ${name}    exact=${True}    timeout=20
    Click Role Element    tab    Settings    exact=${True}    within=${again}
    ${list}=    Wait For Role Element    textbox    Treat these as blank    exact=${True}    within=${again}
    Field Value Should Be    ${list}    null, N/A, 0.0

First Live Feed Name
    [Documentation]    Live: the name of the first data source card that is not an unfinished draft; skips when there is none.
    ${name}=    Execute Javascript
    ...    const list = [...document.querySelectorAll('ul, ol, [role=list]')].find((l) => (l.getAttribute('aria-label') || '') === 'Data sources');
    ...    if (!list) return null;
    ...    const b = [...list.querySelectorAll('button')].find((x) => x.getClientRects().length > 0 && !/^Delete draft/.test(x.getAttribute('aria-label') || '') && !/not finished|draft/i.test(x.getAttribute('aria-label') || ''));
    ...    return b ? (b.getAttribute('aria-label') || '').split('. ')[0] : null;
    IF    $name is None
        Data Writes Should Not Have Been Tried
        Skip    The live site lists no finished data source to open.
    END
    RETURN    ${name}

Check Wizard Blank Cells
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_local}=    Is Local Mode
    Open Feeds As System Support    ${width}    ${height}
    Click Role Element    button    Add data    exact=${True}
    ${wizard}=    Set Variable    [role="dialog"]
    Verify Role Element Visible    dialog    Add data    exact=${True}    timeout=20
    Click Role Element    radio    /People & phone numbers/    within=${wizard}
    Click Role Element    button    Next    exact=${True}    within=${wizard}
    Wizard Progress Should Be    Step 2 of 5
    Live Stops Before    the upload (a file chosen makes a draft data feed, POST /feeds)
    # Local: the draft is named after the file (People & phone numbers from e2e-wp17-phones.csv): the teardown removes it.
    ${file}=    Set Variable If    ${is_mock}    phones.csv    e2e-wp17-phones.csv
    IF    ${is_local}    Set Test Variable    ${WP17_FEEDS_MADE}    ${True}
    Choose Data File    css:[role="dialog"] input[type="file"]    ${file}    @{PHONE_CSV}
    Scope Text Should Match    ${wizard}    We found 1 row    timeout=30s
    Click Role Element    button    Next    exact=${True}    within=${wizard}
    Wizard Progress Should Be    Step 3 of 5
    Click Role Element    button    Next    exact=${True}    within=${wizard}
    Wizard Progress Should Be    Step 4 of 5
    ${blanks}=    Wait For Role Element    region    Blank cells    exact=${True}    within=${wizard}    timeout=30
    Element Text Should Contain Now    ${blanks}    Blank cells keep what's stored
    Click Role Element    button    Change how blank cells are handled    exact=${True}    within=${blanks}
    Fill Role Element    textbox    Treat these as blank    N/A    exact=${True}    within=${blanks}
    Data Checks
    Click Role Element    button    Save and check again    exact=${True}    within=${blanks}
    # Saving re-checks the file and draws the Blank cells box again: find it afresh each try.
    Wait Until Keyword Succeeds    20s    500ms    Blank Cells Box Says    ${wizard}    Also treated as blank: "N/A".
    ${next}=    Wait For Role Element    button    Next    exact=${True}    within=${wizard}
    Element Should Be Enabled Now    ${next}
    Data Checks

Blank Cells Box Says
    [Arguments]    ${wizard}    ${expected}
    ${blanks}=    Wait For Role Element    region    Blank cells    exact=${True}    within=${wizard}    timeout=5
    Element Text Contains    ${blanks}    ${expected}

Create WP17 Phone Feed
    [Documentation]    Local: a published People & phone numbers feed of the test's own, called ${name}, made through the API
    ...                as the Add data wizard makes it (draft, upload, automap, mapping, dry run, name, publish), with a key
    ...                e2e-wp17-*. The teardown retires and deletes it.
    [Arguments]    ${name}    ${file_name}    @{csv}
    Set Test Variable    ${WP17_FEEDS_MADE}    ${True}
    ${text}=    Evaluate    '\\n'.join($csv)
    ${reply}=    Execute Async Javascript
    ...    const done = arguments[arguments.length - 1];
    ...    const [name, fileName, text] = [arguments[0], arguments[1], arguments[2]];
    ...    const base = ((window.GLADM_CONFIG || {}).apiBase || '/sgen-tcp-api').replace(/\\/+$/, '');
    ...    const token = (window.GLADM_CONFIG || {}).csrfToken;
    ...    const h = (json) => { const x = json ? {'Content-Type': 'application/json'} : {}; if (token) x['X-GLADM-CSRF'] = token; return x; };
    ...    const call = async (method, path, body, json = true) => { const r = await fetch(base + path, {method, credentials: 'include', headers: h(json && body !== undefined), body: body === undefined ? undefined : (json ? JSON.stringify(body) : body)}); const t = await r.text(); let b = t; try { b = JSON.parse(t); } catch (e) {} if (!r.ok) throw new Error(method + ' ' + path + ' ' + r.status + ' ' + t.slice(0, 300)); return b; };
    ...    (async () => {
    ...      const feed = await call('POST', '/feeds', {draft: true, name: 'People & phone numbers from ' + fileName, feedKey: 'e2e-wp17-' + Date.now().toString(36), canonicalType: 'contact', connectorKind: 'file', connectorConfig: {}});
    ...      const form = new FormData(); form.append('file', new File([text], fileName, {type: 'text/csv'}));
    ...      const up = await call('POST', '/feeds/' + feed.id + '/uploads', form, false);
    ...      const auto = await call('POST', '/feeds/' + feed.id + '/automap?uploadId=' + up.id);
    ...      await call('POST', '/feeds/' + feed.id + '/mappings', {mapping: auto.mapping || auto});
    ...      const run = await call('POST', '/feeds/' + feed.id + '/dry-run?uploadId=' + up.id);
    ...      await call('PUT', '/feeds/' + feed.id, {name, schedule: null, enabled: true});
    ...      await call('POST', '/feeds/' + feed.id + '/publish?fromRun=' + (run.id || (run.run && run.run.id)));
    ...      return {id: feed.id};
    ...    })().then(done, (e) => done({error: String(e)}));
    ...    ARGUMENTS    ${name}    ${file_name}    ${text}
    Should Not Contain    ${reply}    error    Making the local feed ${name} failed: ${reply}
    RETURN    ${reply}[id]

# ==============================================================================
# Local cleanup
# ==============================================================================
Clean Up WP17 Local Data
    [Documentation]    Teardown, local only: removes the fuel points the test made (Remove Local Supply Points) and every data
    ...                feed whose name or key says E2E WP-17 (retired first when published). Nothing else is touched.
    ${is_local}=    Is Local Mode
    IF    not ${is_local}    RETURN
    ${points}=    Get Variable Value    ${WP17_SUPPLY_POINTS}    ${EMPTY}
    IF    $points    Run Keyword And Ignore Error    Remove Local Supply Points    ${points}
    ${feeds}=    Get Variable Value    ${WP17_FEEDS_MADE}    ${False}
    IF    ${feeds}    Run Keyword And Ignore Error    Delete Local WP17 Feeds

Delete Local WP17 Feeds
    ${list}=    Api Call    GET    /feeds
    IF    ${list}[status] != 200
        Log    Cleanup: could not list the data feeds (${list}[status]); remove the E2E WP-17 feeds by hand.    WARN
        RETURN
    END
    FOR    ${feed}    IN    @{list}[body]
        ${mine}=    Evaluate    bool(re.search($WP17_FEED_RE, ($feed.get('name') or '') + ' ' + ($feed.get('feedKey') or '')))
        ...    modules=re
        IF    not ${mine}    CONTINUE
        ${draft}=    Evaluate    $feed.get('status') == 'draft'
        ${retired}=    Evaluate    bool(($feed.get('summary') or {}).get('retired'))
        IF    not ${draft} and not ${retired}
            ${r}=    Api Call    POST    /feeds/${feed}[id]/retire
            Log    Cleanup: feed ${feed}[id] (${feed}[name]) retired (${r}[status]).
        END
        ${d}=    Api Call    DELETE    /feeds/${feed}[id]
        IF    not 200 <= ${d}[status] < 300
            Log    Cleanup: feed ${feed}[id] (${feed}[name]) was not deleted (${d}[status]): ${d}[body]    WARN
        END
    END
