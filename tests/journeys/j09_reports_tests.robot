*** Settings ***
Documentation     J09: Reports & Exports — Report library, transportation, equipment, driver, and data summary reports.
...               Covers R147, R176, R231, R232, R234, R264, R266, R287, R288, R289, R349, R350, R359, R367, R371, R372, R374, R443.
Resource          ../../resources/common.resource
Resource          ../../resources/pages/login_page.resource
Resource          ../../resources/pages/navigation_page.resource
Resource          ../../resources/pages/reports_page.resource

Suite Setup       Open Authenticated Reports Session
Suite Teardown    Close Test Browser
Test Setup        Close Site Announcement If Open

*** Keywords ***
Open Authenticated Reports Session
    [Documentation]    Opens the browser, logs in once, dismisses popups, and switches to Unit supervisor (S-4).
    Open Test Browser
    Sign In To GLADM With Env Credentials
    Dismiss Post Login Popups If Present
    Start Test As Position           Unit supervisor (S-4)

*** Test Cases ***
Step 1 To 3: Report Library Categories And Search Filter Work
    [Documentation]    J09 Steps 1-3: Open the Report library (/protected/reports), verify Transportation, Equipment,
    ...                and Personnel categories render, and filter reports via 'Find a report'.
    [Tags]    J09    reports    library    requires_login
    Open Report Library Page
    Verify Report Library Categories And Search
    Filter Report Library By Keyword    license
    Open Report Library Page

Step 4 To 9: Comptroller And Cargo Reports Render
    [Documentation]    J09 Steps 4-9 (R231, R232, R234): Open Comptroller report, Cargo by class of supply,
    ...                Unit cargo, fuel and mileage, and Vehicle cargo, fuel and mileage reports.
    [Tags]    J09    R231    R232    R234    reports    transportation    cargo    requires_login
    Open Comptroller Report Page
    Page Should Contain    Comptroller report
    Open Cargo By Class Report Page
    Page Should Contain    Cargo by class of supply
    Open Unit Cargo Fuel Mileage Report Page
    Page Should Contain    Unit cargo, fuel and mileage
    Open Vehicle Cargo Fuel Mileage Report Page
    Page Should Contain    Vehicle cargo, fuel and mileage

Step 10 To 13: Equipment Availability Utilization And GCSS Reports Render
    [Documentation]    J09 Steps 10-13 (R266, R287): Open Equipment availability, Equipment utilization,
    ...                and GCSS report (operational status and time codes).
    [Tags]    J09    R266    R287    reports    equipment    gcss    requires_login
    Open Equipment Availability Report Page
    Page Should Contain    Equipment availability
    Open Equipment Utilization Report Page
    Page Should Contain    Equipment utilization
    Open GCSS Report Page
    Page Should Contain    GCSS report

Step 19 To 21: Individual Operator Rollup And Driver Log Reports Render
    [Documentation]    J09 Steps 19-21 (R264, R288, R289, R367, R371, R372): Open Individual operator rollup
    ...                and Driver log reports and verify their headings and filter controls.
    [Tags]    J09    R264    R288    R289    R367    R371    R372    reports    drivers    requires_login
    Open Individual Operator Rollup Page
    Page Should Contain    Individual operator rollup
    Open Driver Log Report Page
    Page Should Contain    Driver log

Step 22 To 24: Run Roster Master Log Dispatch And Data Summary Render
    [Documentation]    J09 Steps 22-24 (R147, R374, R443): Open Run roster, Master Log dispatch report,
    ...                and Unit Data summary pages.
    [Tags]    J09    R147    R374    R443    reports    run_roster    data_summary    requires_login
    Open Run Roster Report Page
    Page Should Contain    Run roster
    Open Master Log Dispatch Report Page
    Page Should Contain    Master Log dispatch report
    Open Data Summary Report Page
    Page Should Contain    Data summary

Step 11b: GCSS Status Comparison By TAMCN Category With Its Colour Legend
    [Documentation]    J09 Step 11b (8 Dec, CLC2S C006, R473): All areas › Records and tools has GCSS status comparison;
    ...                it opens GCSS report on Operational status. TAMCN category D narrows Vehicle TAMCN to D types,
    ...                and What the colours mean explains Green, Yellow, Red and No colour. Read only.
    [Tags]    J09    R473    wp-17    reports    gcss    requires_login
    Go To                            ${BASE_URL}/sgen-tcp/protected/today?view=areas
    Wait Until Element Is Visible    xpath://main//a[contains(normalize-space(), 'GCSS status comparison')]    timeout=20s
    Click Element                    xpath://main//a[contains(normalize-space(), 'GCSS status comparison')]
    Wait Until Element Is Visible    xpath://h1[normalize-space()='GCSS report']    timeout=20s
    Location Should Contain          /protected/reports/gcss
    Wait Until Element Is Visible    xpath://label[normalize-space()='TAMCN category']/following::select[1]    timeout=20s
    Wait Until Element Is Enabled    xpath://label[normalize-space()='TAMCN category']/following::select[1]    timeout=30s
    Select From List By Value        xpath://label[normalize-space()='TAMCN category']/following::select[1]    D
    Wait Until Location Contains     cat=D    timeout=10s
    Wait Until Element Is Visible    xpath://section[@aria-label='Colour legend']    timeout=30s
    ${legend}=    Get Text           xpath://section[@aria-label='Colour legend']
    FOR    ${line}    IN    What the colours mean    Green    the statuses coincide    Yellow
    ...    verify the status in your local standard operating procedures    Red    the statuses do not coincide    No colour
        Should Contain    ${legend}    ${line}
    END
    # Every TAMCN still offered for the vehicle type starts with D.
    ${others}=    Execute Javascript
    ...    const s = [...document.querySelectorAll('label')].find((l) => l.textContent.trim() === 'Vehicle TAMCN');
    ...    const box = s && (document.getElementById(s.htmlFor) || s.parentElement.querySelector('select, input'));
    ...    if (!box || box.tagName !== 'SELECT') return [];
    ...    return [...box.options].map((o) => o.value).filter((v) => v && !v.startsWith('D'));
    Should Be Empty    ${others}    Vehicle TAMCN still offers other categories: ${others}

Step 11c: Equipment Deadline Report Shows Readiness By Vehicle Type
    [Documentation]    J09 Step 11c (8 Dec, CLC2S C370, R837): Reports › Equipment deadline report opens GCSS report on
    ...                its Deadline report tab for your unit and sub-units. It shows the deadlined count line and either
    ...                Readiness by vehicle type with one line per deadlined vehicle, or says every vehicle is mission
    ...                capable. Read only.
    [Tags]    J09    R837    wp-17    reports    gcss    deadline    requires_login
    Open Report Library Page
    Filter Report Library By Keyword    deadline
    Wait Until Element Is Visible    xpath://main//a[contains(normalize-space(), 'Equipment deadline report')]    timeout=20s
    Click Element                    xpath://main//a[contains(normalize-space(), 'Equipment deadline report')]
    Wait Until Element Is Visible    xpath://h1[normalize-space()='GCSS report']    timeout=20s
    Wait Until Location Contains     tab=deadline    timeout=10s
    Wait Until Page Contains Element
    ...    xpath://main//p[@aria-live='polite'][contains(., ' deadlined in ')]    timeout=30s
    ${none}=    Run Keyword And Return Status    Page Should Contain    are mission capable.
    IF    not ${none}
        Page Should Contain Element    xpath://*[@aria-label='Readiness by vehicle type']
        Page Should Contain    mission capable
    END
