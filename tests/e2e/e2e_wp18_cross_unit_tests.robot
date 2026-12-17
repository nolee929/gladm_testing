*** Settings ***
Documentation     WP-18 step 2: another unit cannot change a unit's records, even with the same roles.
...               Three local logins hold the same 23 roles (demo.all's, less System Support, Change unit, Any
...               subordinate unit and the test roles; scripts/add_local_scope_accounts.py): demo.scope.inside at
...               1st DSB GDC, demo.scope.outside at CLB-1 (a sibling branch, outside GDC's unit tree) and
...               demo.scope.above at 1-DSB (GDC's parent). For a GDC vehicle, person, mission, request (LSR), LOGSTAT,
...               watch log entry, master log trip and Draft mishap report, CLB-1 changes one text field and sends it
...               (also through its own unit's path where the route has a unit in it) and deletes the record where
...               a delete exists: every call must be refused (403 or 404) and the record left as it was. Then GDC and
...               1-DSB make the same change, which must work (so the refused change was a valid one; GLADM lets
...               higher headquarters act on the units below it), and the field is put back.
...               Reads follow GLADM's rules too: CLB-1 sees another unit's record only when it is tied to CLB-1's own
...               work (the vehicle, on a mission CLB-1 is party to), else 403 or 404; 1-DSB, as higher headquarters,
...               sees and changes every GDC record. The calls and steps are in resources/CrossUnit.py.
...               Local only: it writes GDC records (and puts them back). Records: the seed's (ids 9000000xx); the
...               LOGSTAT is made by GDC for the test and deleted after it.
Library           ../../resources/CrossUnit.py
Resource          ../../resources/common.resource
Resource          ../../resources/local_stack.resource
Resource          ../../resources/pages/login_page.resource
Suite Setup       Cross Unit Suite Setup
Suite Teardown    Close Test Browser
Test Tags         e2e    e2e_wp18_cross_unit    wp-18    no_split    local_only

*** Variables ***
${EDIT_BUTTON}      xpath://main//button[normalize-space()='Edit']
${REMOVE_BUTTON}    xpath://main//button[starts-with(normalize-space(), 'Remove')]

*** Test Cases ***
Another Unit Cannot Change A Vehicle
    # On a mission CLB-1 is party to: GLADM shows it to CLB-1, read only.
    Another Unit Cannot Change    vehicle    900000001    outside_sees=${True}

Another Unit Cannot Change A Person
    Another Unit Cannot Change    person    900000001

Another Unit Cannot Change A Mission
    Another Unit Cannot Change    mission    900000092

Another Unit Cannot Change A Request
    Another Unit Cannot Change    request    900000571

Another Unit Cannot Change A LOGSTAT
    ${id}=    Make GDC Logstat For The Check
    TRY
        Another Unit Cannot Change    logstat    ${id}
    FINALLY
        Remove GDC Logstat    ${id}
    END

Another Unit Cannot Change A Watch Log Entry
    Another Unit Cannot Change    watch log entry    900000150

Another Unit Cannot Change A Master Log Trip
    Another Unit Cannot Change    master log trip    900000391

Another Unit Cannot Change A Mishap Report
    Another Unit Cannot Change    mishap report    900000003

Another Unit Cannot Add Records To GDC
    [Documentation]    CLB-1 creates a watch log entry, LOGSTAT, person, mission, master log trip, mishap report and
    ...                request for GDC (bodies copied from GDC's own records): each must be refused for the unit.
    Another Unit Cannot Add To GDC

Another Unit Sees A Tied Vehicle Read Only In The App
    [Documentation]    GDC vehicle 900000001 is on a mission CLB-1 is party to, so CLB-1 may open its page: it shows
    ...                the vehicle without Edit or Remove (and its permissions say so); GDC's own login gets both.
    Use Scope Login    outside
    Open Vehicle Page    900000001
    ${p}=    Vehicle Permissions For Signed In Login    900000001
    Should Not Be True    ${p}[canEdit]    The server tells CLB-1 it may edit GDC's vehicle: ${p}
    Should Not Be True    ${p}[canDelete]    The server tells CLB-1 it may remove GDC's vehicle: ${p}
    Page Should Not Contain Element    ${EDIT_BUTTON}    CLB-1 is offered Edit on GDC's vehicle.
    Page Should Not Contain Element    ${REMOVE_BUTTON}    CLB-1 is offered Remove on GDC's vehicle.
    Use Scope Login    inside
    Open Vehicle Page    900000001
    Wait Until Element Is Visible    ${EDIT_BUTTON}    timeout=20s    error=GDC's own login is not offered Edit on its vehicle.
    Page Should Contain Element    ${REMOVE_BUTTON}    GDC's own login is not offered Remove on its vehicle.

*** Keywords ***
Open Vehicle Page
    [Arguments]    ${id}
    Go To    ${BASE_URL}/sgen-tcp/protected/records/equipment/${id}
    Wait Until Element Is Visible    xpath://main//h1    timeout=30s
    # The buttons follow GET /equipment/{id}/permissions: let it answer.
    Sleep    2s

Cross Unit Suite Setup
    Require Local Target    The cross-unit checks write GDC records (and put them back): local stack only.
    # The three scope logins are signed in as themselves (no parallel-slot copies; the suite is no_split).
    Set Global Variable    ${LOCAL_ACCOUNT_SUFFIX}    ${EMPTY}
    Open Test Browser
