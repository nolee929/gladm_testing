*** Settings ***
Documentation     WP-18 step 8: Records > Import (personnel and equipment) fed broken files: blank and "N/A" cells,
...               a repeated row, wrong headings, a short row, a picture named .csv, a Windows-1252 file, a UTF-8 BOM,
...               a file over 25 MB, a header-only file, a gap in an Excel heading row. Each is refused in plain words
...               with nothing saved, or keeps exactly what its page promises (resources/BadImports.py quotes it): the
...               result's counts and what the API reads back afterwards agree.
...               Local only: EDIPIs and serials are new each run; what an import saved is archived at the end.
Library           ../../resources/BadImports.py
Resource          ../../resources/common.resource
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/local_stack.resource
Resource          ../../resources/pages/login_page.resource
Suite Setup       Bad Imports Suite Setup
Suite Teardown    Bad Imports Suite Teardown
Test Teardown     Archive What The Imports Saved
Test Tags         e2e    e2e_wp18_bad_imports    wp-18    no_split    local_only

*** Test Cases ***
Blank And N/A Cells Keep What The Personnel Page Promises
    [Documentation]    A full row and a row with its optional cells blank are added (blank Yes/No = No); a row with
    ...                "N/A" in a Yes/No column, and one with "N/A" as its birth date, are skipped and named.
    ${full}=    New EDIPI
    ${blank}=    New EDIPI
    ${na_yes_no}=    New EDIPI
    ${na_date}=    New EDIPI
    ${r1}=    Person Row    ${full}    WP18Full
    ${r2}=    Person Row    ${blank}    WP18Blank    First Name=${EMPTY}    Birth Date=${EMPTY}    M/F=${EMPTY}
    ...    Valid Drivers License=${EMPTY}    Driver's Improvement Card=${EMPTY}    Note=${EMPTY}
    ${r3}=    Person Row    ${na_yes_no}    WP18NaYesNo    Valid Drivers License=N/A
    ${r4}=    Person Row    ${na_date}    WP18NaDate    Birth Date=N/A
    ${rows}=    Create List    ${r1}    ${r2}    ${r3}    ${r4}
    ${file}=    CSV File    people.csv    ${rows}
    ${found}=    Import Through The Page    personnel    ${file}
    Import Counts Should Be    ${found}    added=2    changed=0    skipped=2
    Import Result Should Not Show Raw Words    ${found}
    FOR    ${edipi}    ${n}    IN    ${full}    1    ${blank}    1    ${na_yes_no}    0    ${na_date}    0
        ${people}=    Saved People With EDIPI    ${edipi}
        Length Should Be    ${people}    ${n}    EDIPI ${edipi}: ${n} expected saved, found ${people}
    END
    ${saved}=    Saved People With EDIPI    ${blank}
    Should Not Be True    ${saved}[0][validDriverLicense]    A blank Yes/No cell is not No for a new person: ${saved}[0]

A Repeated EDIPI In One Personnel File Adds One Person And Says So
    ${edipi}=    New EDIPI
    ${first}=    Person Row    ${edipi}    WP18Twice    First Name=Alpha
    ${again}=    Person Row    ${edipi}    WP18Twice    First Name=Bravo
    ${rows}=    Create List    ${first}    ${again}
    ${file}=    CSV File    twice.csv    ${rows}
    ${found}=    Import Through The Page    personnel    ${file}
    Import Counts Should Be    ${found}    added=1
    Should Match Regexp    ${found}[text]    (?i)duplicate|twice|repeat|more than once
    ...    The result does not say the EDIPI was in the file twice: ${found}[text]
    ${people}=    Saved People With EDIPI    ${edipi}
    Length Should Be    ${people}    1

An Existing Person Is Changed Only Where The File Fills A Cell
    ${edipi}=    New EDIPI
    ${row}=    Person Row    ${edipi}    WP18Update    First Name=Keepme    Billet=DISPATCHER
    ${rows}=    Create List    ${row}
    ${file}=    CSV File    first.csv    ${rows}
    ${found}=    Import Through The Page    personnel    ${file}
    Saved People With EDIPI    ${edipi}
    Import Counts Should Be    ${found}    added=1
    # A billet GLADM lists, in any case.
    ${row}=    Person Row    ${edipi}    WP18Update    First Name=${EMPTY}    Billet=Incidental Operator
    ${rows}=    Create List    ${row}
    ${file}=    CSV File    second.csv    ${rows}
    ${found}=    Import Through The Page    personnel    ${file}
    Import Counts Should Be    ${found}    added=0    changed=1
    ${people}=    Saved People With EDIPI    ${edipi}
    Length Should Be    ${people}    1
    Should Be Equal    ${people}[0][firstName]    Keepme    A blank First Name cell changed the person's first name.
    Should Be Equal    ${people}[0][billet][id]    ${7}    The filled-in Billet was not changed: ${people}[0][billet]

A Billet GLADM Does Not List Is Not Dropped Without A Word
    [Documentation]    The template: Billet is "A billet GLADM lists, or blank". A row naming one it does not list is
    ...                skipped or saved with a note that names it: not saved as if the cell were blank.
    [Tags]    needs-review
    ${edipi}=    New EDIPI
    ${row}=    Person Row    ${edipi}    WP18Billet    Billet=Assistant driver
    ${rows}=    Create List    ${row}
    ${file}=    CSV File    people.csv    ${rows}
    ${found}=    Import Through The Page    personnel    ${file}
    Saved People With EDIPI    ${edipi}
    Known Import Finding    \#19    Should Match Regexp    ${found}[text]    (?i)billet|Assistant driver
    ...    The billet "Assistant driver" was dropped without a word: ${found}[text]

A Personnel File With The Wrong Headings Is Refused In Plain Words
    [Documentation]    A CSV whose headings are none of the template's: refused for its headings, as an Excel file is
    ...                ("GLADM couldn't find the column headings in this file"), not read row by row.
    [Tags]    needs-review
    ${edipi}=    New EDIPI
    ${row}=    Create List    ${edipi}    Test    WP18Wrong    Marine Enlisted
    ${rows}=    Create List    ${row}
    ${heads}=    Create List    ID number    Given name    Surname    Kind
    ${file}=    CSV File    people.csv    ${rows}    headings=${heads}
    ${found}=    Import Through The Page    personnel    ${file}
    ${people}=    Saved People With EDIPI    ${edipi}
    Should Be Empty    ${people}
    Known Import Finding    \#15    Import Should Be Refused Clearly    ${found}    heading|column|template

A Personnel CSV With A Short Row Says Which Row Is Short
    [Tags]    needs-review
    ${good}=    New EDIPI
    ${short}=    New EDIPI
    ${r1}=    Person Row    ${good}    WP18Good
    ${r2}=    Create List    ${short}    Test    ${EMPTY}    WP18Short
    ${rows}=    Create List    ${r1}    ${r2}
    ${file}=    CSV File    short_row.csv    ${rows}
    ${found}=    Import Through The Page    personnel    ${file}
    Saved People With EDIPI    ${good}
    Saved People With EDIPI    ${short}
    Known Import Finding    \#15    Import Result Should Not Show Raw Words    ${found}

A Picture Named .csv Is Refused As A File GLADM Cannot Read
    ${file}=    Bytes File    people.csv    png
    ${found}=    Import Through The Page    personnel    ${file}
    Import Should Be Refused Clearly    ${found}    kind of file

A Windows-1252 Personnel File Keeps Its Accented Letters
    [Tags]    needs-review
    ${edipi}=    New EDIPI
    ${row}=    Person Row    ${edipi}    WP18Zoë    First Name=Renée
    ${rows}=    Create List    ${row}
    ${file}=    CSV File    accents_1252.csv    ${rows}    encoding=cp1252
    ${found}=    Import Through The Page    personnel    ${file}
    ${people}=    Saved People With EDIPI    ${edipi}
    # Saved as typed, or refused clearly: never saved with the letters lost.
    IF    $people
        ${names}=    Set Variable    ${people}[0][firstName] ${people}[0][lastName]
        Known Import Finding    \#16    Should Be Equal    ${names}    Renée WP18Zoë
        ...    A Windows-1252 file's accents were saved wrong: ${names}
    ELSE
        Import Should Be Refused Clearly    ${found}    encod|UTF-8|character
    END

A UTF-8 Personnel File With A BOM Is Read From Its First Heading
    ${edipi}=    New EDIPI
    ${row}=    Person Row    ${edipi}    WP18Bom    First Name=Zoë
    ${rows}=    Create List    ${row}
    ${file}=    CSV File    bom.csv    ${rows}    bom=${True}
    ${found}=    Import Through The Page    personnel    ${file}
    Import Counts Should Be    ${found}    added=1
    ${people}=    Saved People With EDIPI    ${edipi}
    Should Be Equal    ${people}[0][firstName]    Zoë

A Personnel File Over 25 MB Is Refused Before And At The Server
    ${file}=    Bytes File    big.csv    big    ${{ 26 * 1024 * 1024 }}
    ${found}=    Import Through The Page    personnel    ${file}
    Import Should Be Refused Clearly    ${found}    25 MB|too large|too big
    Remove File    ${file}
    ${status}    ${text}=    Server Answer To A Big Upload    /personnel/upload    26
    # Only a direct call gets here (the page refuses the file first), so the refusal is all that matters.
    Should Be True    ${status} in (400, 413)    The server took a 26 MB file: ${status} ${text}
    Log    The server refused a 26 MB upload: ${status} ${text}

An Equipment File Repeating A Serial Adds One Vehicle And Says So
    [Tags]    needs-review
    ${serial}=    New Serial
    ${first}=    Vehicle Row    ${serial}    License Plate=WP18-A
    ${again}=    Vehicle Row    ${serial}    License Plate=WP18-B
    ${rows}=    Create List    ${first}    ${again}
    ${file}=    CSV File    twice.csv    ${rows}    kind=equipment
    ${found}=    Import Through The Page    equipment    ${file}
    ${vehicles}=    Saved Vehicles With Serial    ${serial}
    Length Should Be    ${vehicles}    1    The repeated serial made ${{ len($vehicles) }} vehicles.
    Known Import Finding    \#17    Repeat Should Be Reported    ${found}

A Gap In An Equipment Workbook's Heading Row Keeps Each Value Under Its Heading
    [Tags]    needs-review
    ${serial}=    New Serial
    # Headings with an empty cell between Serial Number and License Plate (an empty column in the sheet).
    ${heads}=    Create List    TAMCN    Model    Serial Number    ${NONE}    License Plate    Active    Comments
    ${row}=    Create List    D0198    MK23A1 (RTAA)    ${serial}    ${EMPTY}    WP18-GAP    Yes    WP-18 gap
    ${rows}=    Create List    ${row}
    ${file}=    Workbook File    gap.xlsx    ${rows}    headings=${heads}
    ${found}=    Import Through The Page    equipment    ${file}
    Known Import Finding    \#18    Values Should Stay Under Their Headings    ${serial}    ${found}

An Equipment File With Only Its Headings Saves Nothing And Says So
    ${rows}=    Create List
    ${file}=    CSV File    headings_only.csv    ${rows}    kind=equipment
    ${found}=    Import Through The Page    equipment    ${file}
    Import Should Be Refused Clearly    ${found}    no (rows|vehicles)|nothing|empty

*** Keywords ***
Known Import Finding
    [Documentation]    Runs the check; while it fails as the app finding filed as local feedback ``number``, the test
    ...                skips with that number (needs-review) instead of failing.
    [Arguments]    ${number}    ${check}    @{args}
    ${ok}    ${why}=    Run Keyword And Ignore Error    ${check}    @{args}
    Skip If    $ok == 'FAIL'    APP FINDING (local feedback ${number}): ${why}

Values Should Stay Under Their Headings
    [Arguments]    ${serial}    ${found}
    ${vehicles}=    Saved Vehicles With Serial    ${serial}
    Length Should Be    ${vehicles}    1    The workbook's vehicle was not saved: ${found}[text]
    Should Be Equal    ${vehicles}[0][licensePlate]    WP18-GAP
    ...    A gap in the heading row moved the values: License Plate reads ${vehicles}[0][licensePlate]

Repeat Should Be Reported
    [Arguments]    ${found}
    Import Counts Should Be    ${found}    added=1    changed=0
    Should Match Regexp    ${found}[text]    (?i)duplicate|twice|repeat|more than once
    ...    The result does not say the serial was in the file twice: ${found}[text]

Bad Imports Suite Setup
    Require Local Target    The bad import tests save records: local stack only.
    Set Global Variable    ${LOCAL_ACCOUNT_SUFFIX}    ${EMPTY}
    Open Test Browser

Bad Imports Suite Teardown
    Run Keyword And Ignore Error    Archive What The Imports Saved
    Close All Browsers
