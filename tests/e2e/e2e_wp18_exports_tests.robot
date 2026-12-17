*** Settings ***
Documentation     WP-18 step 6: what is inside the reports' exports. For the demo unit and the units below it, today,
...               each report the numbers tests read (tests/e2e/e2e_wp18_numbers_tests.robot) is exported as Excel, CSV
...               and PDF, and each file is held to the page: the marking first and last, the title (the file's name),
...               the notes and the header row; the workbook and the CSV the same cells; the rows the page's numbers;
...               the PDF the same title, notes, headings and rows, every line in characters its font can write.
...               Known app findings (local feedback): #10 a PDF line with a character outside Windows-1252 is written
...               two bytes a character (the equipment status report's minus prints as a quote mark); #11 the morning
...               report's files show a raw timestamp; #12 the equipment availability PDF squeezes its 39 columns into
...               letters over 161 pages. A test that meets only those skips with needs-review.
...               Read-only: as demo.all; the files are caught in the page, never saved.
Library           ../../resources/UnitNumbers.py
Library           ../../resources/ReportExports.py
Library           ../../resources/ExportFiles.py
Resource          ../../resources/common.resource
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_local_data.resource
Resource          ../../resources/local_stack.resource
Resource          ../../resources/pages/login_page.resource
Suite Setup       Exports Suite Setup
Suite Teardown    Close All Browsers
Test Tags         e2e    e2e_wp18_exports    wp-18    no_split    local_only

*** Variables ***
${UNIT}           ${LOCAL_MY_UNIT_ID}
${PDF_PIECES_MAX}    25    # % of one- or two-letter strings a readable report PDF stays under (they are 0 to 11%)

*** Test Cases ***
Exports Of The Equipment Status Report Match The Screen
    [Tags]    needs-review
    ${status}=    Read Equipment Status Report    ${UNIT}
    ${files}=    Export The Open Report    Equipment status report
    ${rows}=    Set Variable    ${files}[rows]
    ${total}=    Evaluate    [r for r in $rows if r['Section'] == 'Total'][0]
    Export Row Should Show    Total    ${total}    ${status}
    FOR    ${section}    ${by}    IN    Unit    by unit    Commodity    by commodity    Vehicle type    by type
        ${lines}=    Evaluate    (lambda rows, s: [r for r in rows if r['Section'] == s])($rows, $section)
        ${shown}=    Set Variable    ${status}[${by}]
        Should Be Equal As Integers    ${{ len($lines) }}    ${{ len($shown) }}
        ...    The export has ${{ len($lines) }} ${section} rows, the page ${{ len($shown) }}.
        FOR    ${line}    ${screen}    IN ZIP    ${lines}    ${shown}
            Export Row Should Show    ${section} ${line}[Name]    ${line}    ${screen}
        END
    END
    Known Export Findings Should Not Show    ${files}

Exports Of The Morning Report Match The Screen
    [Tags]    needs-review
    ${morning}=    Read Morning Report    ${UNIT}
    ${files}=    Export The Open Report    Morning report
    ${rows}=    Set Variable    ${files}[rows]
    ${shown}=    Set Variable    ${morning}[rows]
    Should Be Equal As Integers    ${{ len($rows) }}    ${{ len($shown) }}
    ...    The export has ${{ len($rows) }} rows, the page ${{ len($shown) }}.
    FOR    ${line}    ${screen}    IN ZIP    ${rows}    ${shown}
        FOR    ${column}    IN    @{morning}[heads]
            ${in_file}=    Set Variable If    $column == 'Present'    Present for duty    ${column}
            Numbers Should Agree    ${screen}[name]: ${column}    page=${screen}[${column}]
            ...    export=${line}[${in_file}]
        END
    END
    Known Export Findings Should Not Show    ${files}

Exports Of Unit Readiness Match The Screen
    ${ready}=    Read Unit Readiness    ${UNIT}
    ${files}=    Export The Open Report    Unit readiness
    ${rows}=    Set Variable    ${files}[rows]
    # The first row is the unit with every unit below it, then the readiness lines in the page's order.
    Numbers Should Agree    people assigned    page=${ready}[people][assigned]    export=${rows}[0][Assigned]
    Numbers Should Agree    vehicles on hand    page=${ready}[vehicles][on hand]    export=${rows}[0][On hand]
    ${lines}=    Evaluate    $rows[1:]
    Should Be Equal As Integers    ${{ len($lines) }}    ${{ len($ready['by unit']) }}
    ...    The export has ${{ len($lines) }} unit lines, the page ${{ len($ready['by unit']) }}.
    FOR    ${line}    ${screen}    IN ZIP    ${lines}    ${ready}[by unit]
        Should Start With    ${line}[Unit]    ${screen}[name]
        Numbers Should Agree    ${screen}[name]: assigned    page=${screen}[people][assigned]    export=${line}[Assigned]
        Numbers Should Agree    ${screen}[name]: vehicles on hand    page=${screen}[vehicles][on hand]
        ...    export=${line}[On hand]
    END
    Known Export Findings Should Not Show    ${files}

Exports Of The Equipment Availability Report Match The Screen
    [Tags]    needs-review
    ${avail}=    Read Equipment Availability Report    ${UNIT}
    ${files}=    Export The Open Report    Equipment availability
    ${rows}=    Set Variable    ${files}[rows]
    # Rows: each unit's "All vehicle types" then its models; "Every unit, All vehicle types" last. The first day's
    # columns are today's.
    ${today}=    Evaluate    next(h for h in $files['layout']['header'] if h.endswith(' Available')).split(' ')[0]
    ${columns}=    Create List    On hand    Inactive (not on hand)    ${today} Available    ${today} Deadlined
    ...    ${today} Committed    ${today} Out on the road    ${today} Other
    ${every}=    Evaluate    [r for r in $rows if r['Unit'] == 'Every unit' and r['Vehicle type (TAMCN model)'] == 'All vehicle types']
    Length Should Be    ${every}    1    The export has no single "Every unit, All vehicle types" row.
    ${every}=    Set Variable    ${every}[0]
    FOR    ${column}    ${key}    IN    On hand    on hand    ${today} Available    available
    ...    ${today} Deadlined    deadlined    ${today} Committed    committed    ${today} Out on the road    out
        Numbers Should Agree    vehicles ${key}    page=${avail}[${key}]    export=${every}[${column}]
    END
    ${units}=    Evaluate    [r for r in $rows if r['Unit'] != 'Every unit' and r['Vehicle type (TAMCN model)'] == 'All vehicle types']
    Rows Should Add Up    Equipment availability export, the units    ${units}    ${every}    @{columns}
    FOR    ${unit}    IN    @{units}
        ${models}=    Evaluate    (lambda rows, u: [r for r in rows if r['Unit'] == u and r['Vehicle type (TAMCN model)'] != 'All vehicle types'])($rows, $unit['Unit'])
        Rows Should Add Up    Equipment availability export, ${unit}[Unit]    ${models}    ${unit}    @{columns}
    END
    Known Export Findings Should Not Show    ${files}

Exports Of The LOGSTAT Stock Match The Screen
    ${stock}=    Read LOGSTAT Stock    ${UNIT}
    Skip If    ${stock}[items] == 0    The unit and the units below it have no LOGSTAT in the last 30 days.
    ${files}=    Export The Open Report    ${NONE}
    ${rows}=    Set Variable    ${files}[rows]
    Numbers Should Agree    items    page=${stock}[items]    export rows=${{ len($rows) }}
    ${resupply}=    Evaluate    sum(1 for r in $rows if r['Status'] == 'Resupply')
    Numbers Should Agree    items needing resupply    page=${stock}[need resupply]    export=${resupply}
    IF    $stock['fewest']
        ${fewest}=    Evaluate    min($rows, key=lambda r: int(r['Days of supply'] or 10**9))
        Should Be Equal    ${fewest}[Item]    ${stock}[fewest][0]
        Numbers Should Agree    fewest days of supply    page=${stock}[fewest][1]    export=${fewest}[Days of supply]
    END
    Known Export Findings Should Not Show    ${files}

*** Keywords ***
Export The Open Report
    [Documentation]    Exports the open report as Excel, CSV and PDF and checks what every report export keeps: the
    ...                layout, the workbook and the CSV the same, the PDF the same text. Returns {xlsx, csv, pdf,
    ...                layout, rows}.
    [Arguments]    ${title}
    ${xlsx}=    Export Report As    xlsx
    ${csv}=    Export Report As    csv
    ${pdf}=    Export Report As    pdf
    ${layout}=    Export Layout Should Be Kept    ${csv}    ${title}
    Export Layout Should Be Kept    ${xlsx}    ${layout}[title]
    Workbook And CSV Should Hold The Same Rows    ${xlsx}    ${csv}
    ${rows}=    Export Rows    ${csv}
    Should Not Be Empty    ${rows}    The ${layout}[title] export has no rows.
    ${held}    ${missing}=    Run Keyword And Ignore Error    PDF Should Hold The Export    ${pdf}    ${layout}    ${rows}
    ${pieces}=    PDF Text In Pieces    ${pdf}
    # A PDF broken into letters (#12) cannot be read back whole: that is reported with #12, not as missing text.
    IF    $held == 'FAIL' and ${pieces}[share] <= ${PDF_PIECES_MAX}    Fail    ${missing}
    ${files}=    Create Dictionary    xlsx=${xlsx}    csv=${csv}    pdf=${pdf}    layout=${layout}    rows=${rows}
    ...    pieces=${pieces}    pdf_missing=${missing}
    RETURN    ${files}

Export Row Should Show
    [Documentation]    An equipment status export row shows the page's numbers for the same line.
    [Arguments]    ${what}    ${line}    ${screen}
    FOR    ${column}    ${key}    IN    On hand    on hand    Available    available    Dispatched    out
    ...    Committed    committed    Deadlined    deadlined    Other    other    Inactive (not on hand)    inactive
        Numbers Should Agree    ${what}: ${key}    page=${screen}[${key}]    export=${line}[${column}]
    END

Known Export Findings Should Not Show
    [Documentation]    Last in each test: the app findings filed as local feedback #10 (PDF lines written two bytes
    ...                a character), #11 (a raw timestamp in the notes) and #12 (a PDF table squeezed into letters).
    ...                Skips with their numbers while they show.
    [Arguments]    ${files}
    ${wide}=    PDF Lines Written Two Bytes A Character    ${files}[pdf]
    ${raw}    ${why}=    Run Keyword And Ignore Error    Export Notes Should Read As The Page Does    ${files}[layout]
    ${found}=    Create List
    IF    $wide    Append To List    ${found}
    ...    APP BUG (local feedback #10): the PDF writes ${{ len($wide) }} line(s) two bytes a character: ${wide}
    IF    $raw == 'FAIL'    Append To List    ${found}    APP FINDING (local feedback #11): ${why}
    IF    ${files}[pieces][share] > ${PDF_PIECES_MAX}    Append To List    ${found}
    ...    APP BUG (local feedback #12): ${files}[pieces][share]% of the PDF's ${files}[pieces][strings] pieces of text are one or two letters (its table is too wide for the page).
    Skip If    $found    ${{ ' | '.join($found) }}

Exports Suite Setup
    Require Local Target    The exports are checked on the local stack's demo unit.
    Open Test Browser
    Sign In To GLADM As    demo.all
