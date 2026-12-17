*** Settings ***
Documentation     WP-18 step 5: a unit's numbers are the same on every page that counts them the same way. One unit and
...               the units below it (local: the demo unit ${LOCAL_MY_UNIT_ID}, Group Distribution Company, 1st DSB),
...               today: its vehicles (equipment status report, equipment availability report, unit readiness, the
...               equipment list a report number opens), its people (morning report, unit readiness, the personnel
...               list a morning report number opens) and its supply (LOGSTAT Stock, Supply's Home glance). Each page's
...               own rows must also add up to its own total. Pages that count by another rule on purpose are left out
...               (resources/UnitNumbers.py says which and why).
...               Read-only: as demo.all (System Support, sees every unit); pages are opened and read.
Library           ../../resources/UnitNumbers.py
Resource          ../../resources/common.resource
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_local_data.resource
Resource          ../../resources/local_stack.resource
Resource          ../../resources/pages/login_page.resource
Suite Setup       Numbers Suite Setup
Suite Teardown    Close All Browsers
Test Tags         e2e    e2e_wp18_numbers    wp-18    no_split    local_only

*** Variables ***
${UNIT}           ${LOCAL_MY_UNIT_ID}

*** Test Cases ***
A Unit's Vehicles Are Counted The Same On Every Page
    ${status}=    Read Equipment Status Report    ${UNIT}
    # The report adds up: its states make its on hand, and its rows (by unit, commodity, type) make its totals.
    ${states}=    Evaluate    $status['available'] + $status['out'] + $status['committed'] + $status['deadlined'] + $status['other']
    Numbers Should Agree    on hand    status report total=${status}[on hand]    sum of its states=${states}
    ${ready}=    Evaluate    $status['on hand'] - $status['deadlined']
    Numbers Should Agree    ready    status report=${status}[ready]    on hand - deadlined=${ready}
    FOR    ${by}    IN    by unit    by commodity    by type
        Rows Should Add Up    Status report ${by}    ${status}[${by}]    ${status}
        ...    on hand    available    out    committed    deadlined    other    inactive
    END
    ${avail}=    Read Equipment Availability Report    ${UNIT}
    ${ready_view}=    Read Unit Readiness    ${UNIT}
    ${rv}=    Set Variable    ${ready_view}[vehicles]
    Numbers Should Agree    vehicles on hand    status report=${status}[on hand]    availability report=${avail}[on hand]
    ...    availability readiness=${avail}[ready on hand]    unit readiness=${rv}[on hand]
    Numbers Should Agree    vehicles available    status report=${status}[available]    availability report=${avail}[available]
    Numbers Should Agree    vehicles ready    status report=${status}[ready]    availability report=${avail}[ready]
    ...    unit readiness=${rv}[ready]
    Numbers Should Agree    vehicles deadlined    status report=${status}[deadlined]    availability report=${avail}[deadlined]
    ...    unit readiness=${rv}[deadlined]
    Numbers Should Agree    vehicles out    status report=${status}[out]    availability report=${avail}[out]
    ...    unit readiness=${rv}[out]
    Numbers Should Agree    vehicles committed    status report=${status}[committed]
    ...    availability report=${avail}[committed]    unit readiness=${rv}[committed]
    ${types}=    Read Readiness Vehicles By Type    ${UNIT}
    Rows Should Add Up    Unit readiness vehicles by type    ${types}    ${status}
    ...    on hand    available    out    committed    deadlined    other
    # The list a report number opens holds exactly what the report counted.
    ${listed}=    Count Listed Vehicles    ${UNIT}
    Numbers Should Agree    vehicles on hand    status report=${status}[on hand]    equipment list=${listed}
    FOR    ${state}    ${key}    IN    AVAILABLE    available    OUT    out    COMMITTED    committed
    ...    DEADLINED    deadlined    OTHER    other    INACTIVE    inactive
        ${listed}=    Count Listed Vehicles    ${UNIT}    ${state}
        Numbers Should Agree    vehicles ${key}    status report=${status}[${key}]    equipment list=${listed}
    END
    Set Suite Variable    ${STATUS}    ${status}
    Set Suite Variable    ${READINESS}    ${ready_view}

A Unit's People Are Counted The Same On Every Page
    ${morning}=    Read Morning Report    ${UNIT}
    ${total}=    Evaluate    [r for r in $morning['rows'] if r['name'] == 'Total'][0]
    ${units}=    Evaluate    [r for r in $morning['rows'] if r['name'] != 'Total']
    # The report adds up: its tiles are its Total row, its unit rows make the Total row, and each row's statuses
    # (every column after JPERSTAT) make its Assigned.
    Numbers Should Agree    people assigned    tile=${morning}[totals][Assigned]    Total row=${total}[Assigned]
    Numbers Should Agree    people present for duty    tile=${morning}[totals][Present for duty]    Total row=${total}[Present]
    Numbers Should Agree    people on the JPERSTAT    tile=${morning}[totals][JPERSTAT]    Total row=${total}[JPERSTAT]
    ${columns}=    Evaluate    (lambda heads, total: [h for h in heads if h in total])($morning['heads'], $total)
    Rows Should Add Up    Morning report by unit    ${units}    ${total}    @{columns}
    ${statuses}=    Evaluate    $morning['heads'][$morning['heads'].index('JPERSTAT') + 1:]
    FOR    ${row}    IN    @{units}    ${total}
        ${summed}=    Evaluate    (lambda row, heads: sum(row.get(h, 0) for h in heads))($row, $statuses)
        Numbers Should Agree    ${row}[name]: assigned    Assigned=${row}[Assigned]    its statuses=${summed}
    END
    # Unit readiness: the same Marines assigned (its available is another rule: logged, not compared).
    ${ready_view}=    Read Unit Readiness    ${UNIT}
    Numbers Should Agree    people assigned    morning report=${total}[Assigned]
    ...    unit readiness=${ready_view}[people][assigned]
    Log    Present for duty ${total}[Present] (morning report); available ${ready_view}[people][available] (unit readiness, include-in-capacity rule).
    # The list each Total-row number opens holds exactly the Marines it counted.
    FOR    ${column}    ${link}    IN    &{morning}[links]
        ${listed}=    Count Listed People    ${link}
        Numbers Should Agree    people ${column}    morning report=${total}[${column}]    personnel list=${listed}
    END

Each Unit's Line Is The Same On Every Page
    [Documentation]    The status report's, unit readiness's and the morning report's line for the unit on its own and
    ...                for each unit below it.
    ${status}=    Get Variable Value    ${STATUS}    ${NONE}
    IF    $status is None
        ${status}=    Read Equipment Status Report    ${UNIT}
    END
    ${ready_view}=    Get Variable Value    ${READINESS}    ${NONE}
    IF    $ready_view is None
        ${ready_view}=    Read Unit Readiness    ${UNIT}
    END
    ${morning}=    Read Morning Report    ${UNIT}
    Unit Lines Should Agree    ${status}    ${ready_view}    ${morning}

A Unit's Supply Is Counted The Same On Every Page
    ${stock}=    Read LOGSTAT Stock    ${UNIT}
    Skip If    ${stock}[items] == 0    The unit and the units below it have no LOGSTAT in the last 30 days.
    Numbers Should Agree    items reported    figure=${stock}[items]    All items list=${stock}[listed]
    Numbers Should Agree    items needing resupply    figure=${stock}[need resupply]
    ...    Need resupply list=${stock}[listed need resupply]
    ${glance}=    Read Supply Glance    ${UNIT}
    Numbers Should Agree    items reported    LOGSTAT=${stock}[items]    Supply glance=${glance}[items]
    Numbers Should Agree    items needing resupply    LOGSTAT=${stock}[need resupply]    Supply glance=${glance}[need resupply]
    Should Be Equal    ${stock}[fewest]    ${glance}[fewest]
    ...    The fewest days of supply differ: LOGSTAT ${stock}[fewest], Supply glance ${glance}[fewest].    values=${False}
    # The glance's class table adds up to its figures, and its fewest days is the fewest of any class.
    ${sums}=    Create Dictionary    items=${glance}[items]    need resupply=${glance}[need resupply]
    Rows Should Add Up    Supply glance by class    ${glance}[classes]    ${sums}    items    need resupply
    IF    $glance['fewest']
        ${fewest}=    Evaluate    min(c['fewest'] for c in $glance['classes'] if c['fewest'] is not None)
        Numbers Should Agree    fewest days of supply    figure=${glance}[fewest][1]    class table=${fewest}
    END

*** Keywords ***
Numbers Suite Setup
    Require Local Target    The numbers are checked on the local stack's demo unit.
    Open Test Browser
    Sign In To GLADM As    demo.all
