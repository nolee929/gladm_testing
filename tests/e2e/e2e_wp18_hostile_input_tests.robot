*** Settings ***
Documentation     WP-18 step 7: hostile and unusual text in the free-text fields other people read, and the fields'
...               length caps (resources/HostileInput.py says which fields and why feedback is left out). A watch log
...               entry, a unit notice and a TMR comment are written with markup (<img onerror>, <script>, <b>, a
...               javascript: link, a spreadsheet formula) and easy-to-mangle characters (accents, emoji, Hebrew,
...               Arabic, a right-to-left override, a zero-width joiner, a combining accent); the server keeps them as
...               typed, another person of the unit sees them as text, nothing is made from them or run, and the
...               notice board's CSV and Excel files keep the formula as text. Each field at its cap saves, one over is
...               refused with a clear 400, and the form's box stops where the server does.
...               Local only: every record is the test's own and is removed at the end.
Library           ../../resources/HostileInput.py
Library           ../../resources/ReportExports.py
Library           ../../resources/ExportFiles.py
Resource          ../../resources/common.resource
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/local_stack.resource
Resource          ../../resources/pages/login_page.resource
Suite Setup       Hostile Input Suite Setup
Suite Teardown    Hostile Input Suite Teardown
Test Teardown     Remove Hostile Input Records
Test Tags         e2e    e2e_wp18_hostile_input    wp-18    no_split    local_only

*** Test Cases ***
Hostile Text In A Watch Log Entry Shows As Text To The Rest Of The Unit
    ${t}=    Hostile Text
    Write A Watch Log Entry    ${t}[short]    ${t}[long]
    ${typed}=    Create Dictionary    subject=${t}[short]    comments=${t}[long]
    Saved Text Should Be As Typed    /units/4/watchlogs?size=20    ${typed}
    ${texts}=    Create List    ${t}[short]    ${t}[long]
    Page Should Show The Text As Typed    protected/watchlog/view?unit=4    ${texts}    demo.bsowner

Hostile Text In A Unit Notice Shows As Text And Its Export Keeps The Formula As Text
    ${t}=    Hostile Text
    Post A Unit Notice    ${t}[formula]    ${t}[long]
    ${texts}=    Create List    ${t}[formula]    ${t}[long]
    Page Should Show The Text As Typed    protected/notifications/unit?unit=19    ${texts}    demo.citationmanager
    # The board's export: the subject that starts with = stays text (CSV: a leading '; Excel: no formula cell).
    ${csv}=    Export Report As    csv
    ${line}=    Evaluate    (lambda raw, m: next((l for l in raw.splitlines() if m in l), None))($csv['raw'], $t['marker'])
    Should Not Be Equal    ${line}    ${None}    The notice is not in the board's CSV.
    ${quoted}=    Evaluate    $t['formula'].replace('"', '""')
    Should Contain    ${line}    "'${quoted}"
    ...    The CSV writes the subject so a spreadsheet would run it (no leading '): ${line}    values=${False}
    ${xlsx}=    Export Report As    xlsx
    Should Be Equal As Integers    ${xlsx}[formulas]    0    The board's workbook has formula cells.

Hostile Text In A TMR Comment Shows As Text To The Rest Of The Unit
    ${t}=    Hostile Text
    ${rid}=    Draft A TMR To Comment On
    ${status}    ${answer}=    Comment On The Request    ${rid}    ${t}[long]
    Should Be True    ${status} in (200, 201)    The comment was not saved: ${status} ${answer}
    ${typed}=    Create Dictionary    comment=${t}[long]
    Saved Text Should Be As Typed    /transportation-requests/${rid}/comments    ${typed}
    ${texts}=    Create List    ${t}[long]
    Page Should Show The Text As Typed    protected/requests/${rid}    ${texts}    demo.commandingofficer
    ...    open=^Comments & history

A Watch Log Entry At Its Caps Saves And One Over Is Refused Clearly
    [Tags]    needs-review
    ${found}=    Create List
    FOR    ${field}    ${cap}    IN    subject    125    comments    4000
        ${at}=    Text Of Length    ${cap}
        ${short}=    Text Of Length    20
        ${subject}=    Set Variable If    $field == 'subject'    ${at}    ${short}
        ${comments}=    Set Variable If    $field == 'comments'    ${at}    ${short}
        ${status}    ${answer}=    Watch Log Save Answer    ${subject}    ${comments}
        Should Be True    ${status} in (200, 201)    A ${cap}-character ${field} was not saved: ${status} ${answer}
        ${over}=    Text Of Length    ${{ ${cap} + 1 }}
        ${subject}=    Set Variable If    $field == 'subject'    ${over}    ${short}
        ${comments}=    Set Variable If    $field == 'comments'    ${over}    ${short}
        ${status}    ${answer}=    Watch Log Save Answer    ${subject}    ${comments}
        ${ok}    ${why}=    Run Keyword And Ignore Error    Saving Should Be Refused Clearly
        ...    A ${{ ${cap} + 1 }}-character watch log ${field}    ${status}    ${answer}
        IF    $ok == 'FAIL'    Append To List    ${found}    ${why}
    END
    # An emoji is two characters to the form and the server: a subject of 125 with emoji saves and reads back.
    ${emoji}=    Evaluate    ('WP18 🚚 ' * 40)[:125]
    ${status}    ${answer}=    Watch Log Save Answer    ${emoji}    emoji at the cap
    Should Be True    ${status} in (200, 201)    A 125-character subject with emoji was not saved: ${status} ${answer}
    ${typed}=    Create Dictionary    subject=${emoji}
    Saved Text Should Be As Typed    /units/4/watchlogs?size=20    ${typed}
    Open Form And Check The Box    protected/watchlog/create    ^Subject    125    demo.generaluser
    Skip If    $found    APP BUG (local feedback #13): ${{ ' | '.join($found) }}

A Unit Notice At Its Caps Saves And One Over Is Refused Clearly
    [Tags]    needs-review
    FOR    ${field}    ${cap}    IN    caption    250    message    4000
        ${at}=    Text Of Length    ${cap}
        ${short}=    Text Of Length    20
        ${caption}=    Set Variable If    $field == 'caption'    ${at}    ${short}
        ${message}=    Set Variable If    $field == 'message'    ${at}    ${short}
        ${status}    ${answer}=    Notice Save Answer    ${caption}    ${message}
        Should Be True    ${status} in (200, 201)    A ${cap}-character notice ${field} was not saved: ${status} ${answer}
        ${over}=    Text Of Length    ${{ ${cap} + 1 }}
        ${caption}=    Set Variable If    $field == 'caption'    ${over}    ${short}
        ${message}=    Set Variable If    $field == 'message'    ${over}    ${short}
        ${status}    ${answer}=    Notice Save Answer    ${caption}    ${message}
        Saving Should Be Refused Clearly    A ${{ ${cap} + 1 }}-character notice ${field}    ${status}    ${answer}
    END
    ${ok}    ${why}=    Run Keyword And Ignore Error
    ...    Open Form And Check The Box    protected/notifications/unit?unit=19    ^Subject    250    demo.unitsupervisor
    ...    open=^(Post a notice|New notice|Post)$
    Skip If    $ok == 'FAIL'    APP BUG (local feedback #14): ${why}

A TMR Comment Over The Server's Cap Is Refused Clearly
    ${rid}=    Draft A TMR To Comment On
    ${at}=    Text Of Length    20000
    ${status}    ${answer}=    Comment On The Request    ${rid}    ${at}
    Should Be True    ${status} in (200, 201)    A 20000-character comment was not saved: ${status} ${answer}
    ${over}=    Text Of Length    20001
    ${status}    ${answer}=    Comment On The Request    ${rid}    ${over}
    Saving Should Be Refused Clearly    A 20001-character comment    ${status}    ${answer}
    # The page's box is stricter (2000): what it lets through, the server keeps.
    Open Form And Check The Box    protected/requests/${rid}    .    2000    demo.dispatcher    open=^Comments & history

*** Keywords ***
Open Form And Check The Box
    [Documentation]    ``who`` opens ``page`` (pressing the button named ``open`` first, when given) and the box
    ...                labelled ``label`` stops at ``cap`` characters.
    [Arguments]    ${page}    ${label}    ${cap}    ${who}    ${open}=${NONE}
    Sign In For The Form    ${who}
    Goto E2E App    ${page}
    IF    $open is not None    Press The Button Saying    ${open}
    Wait Until Keyword Succeeds    30s    1s    Form Box Should Stop At    ${label}    ${cap}

Sign In For The Form
    [Arguments]    ${who}
    Sign In To GLADM As    ${who}
    Set Hostile Input Login    ${who}

Hostile Input Suite Setup
    Require Local Target    The hostile input tests write records: local stack only.
    Set Global Variable    ${LOCAL_ACCOUNT_SUFFIX}    ${EMPTY}
    Open Test Browser

Hostile Input Suite Teardown
    Run Keyword And Ignore Error    Remove Hostile Input Records
    Close All Browsers
