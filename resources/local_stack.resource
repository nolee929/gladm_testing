*** Settings ***
Documentation     Target checks and the local developer stack's database reset (TARGET:local).
...
...               The local stack (gladm/seed, dev/gladm-dev.sh up) is used only for testing: tests may submit, save,
...               approve and edit there, and may put its database back to the freshly seeded state with
...               Reset Local Database. A test that creates records calls Require Writable Target first: it runs
...               when ALLOW_WRITES is on (default on local and mock, off on live) and deletes what it made afterwards.
...
...               --variable RESET_DB:True resets the local database once per run, before the first sign-in.
Library           OperatingSystem
Library           Process
Library           ./LocalStackApi.py
Library           ./TestRecords.py
Resource          ../variables/config.resource

*** Variables ***
${RESET_DB}               ${False}
${RESET_DB_TIMEOUT}       10 min
# The practice unit local runs add for Test as: "15th Marine Expeditionary Unit (practice)" from the arg-meu-workup
# test scenario (a scenario's unit needs no reason, unlike a real one).
${LOCAL_PRACTICE_UNIT_ID}         957000001
${LOCAL_PRACTICE_UNIT_SCENARIO}   arg-meu-workup
# The LOGSTAT local runs report for Supply > LOGSTAT and Bulk fuel: demo.all's unit, "Group Distribution Company, 1st
# DSB" (1st DSB GDC), with one line of "Diesel fuel, bulk" (Class III).
${LOCAL_LOGSTAT_UNIT_ID}          900000025
${LOCAL_LOGSTAT_ITEM}             Diesel fuel, bulk

*** Keywords ***
Is Local Mode
    [Documentation]    Returns True when running against the local developer stack (TARGET:local).
    ${val}=    Evaluate    $TARGET == 'local'
    RETURN    ${val}

Is Live Mode
    [Documentation]    Returns True when running against the live site (TARGET:live, no MOCK_MODE).
    ${mock}=    Convert To Boolean    ${MOCK_MODE}
    ${val}=    Evaluate    $TARGET == 'live' and not $mock
    RETURN    ${val}

Require Local Target
    [Documentation]    Skips the current test unless it runs against the local developer stack.
    [Arguments]        ${reason}=Requires TARGET:local (the gladm/seed developer stack).
    ${is_local}=    Is Local Mode
    IF    not ${is_local}    Skip    ${reason}

Writes Allowed
    [Documentation]    True when tests may create records: ALLOW_WRITES, which defaults to on for local and mock and
    ...                off for live (pass --variable ALLOW_WRITES:True to write on live).
    ${allowed}=    Evaluate    str($ALLOW_WRITES).strip().lower() in ('true', '1', 'yes', 'on')
    RETURN    ${allowed}

Require Writable Target
    [Documentation]    Skips the current test unless writes are allowed (see Writes Allowed). The same test runs on
    ...                every target; only this switch decides whether it may create records there.
    [Arguments]        ${reason}=Creates records: runs when ALLOW_WRITES is on (default on local and mock; pass --variable ALLOW_WRITES:True on live).
    ${allowed}=    Writes Allowed
    IF    not ${allowed}    Skip    ${reason}

Reset Local Database
    [Documentation]    Puts the local stack's database back to the freshly migrated and seeded state
    ...                (dev/gladm-dev.sh reset-db). Keycloak logins are kept. Takes about a minute or two.
    ...                Fails on any other target, so it can never touch the live site.
    ${is_local}=    Is Local Mode
    IF    not ${is_local}    Fail    Reset Local Database only runs with TARGET:local.
    ${script}=    Set Variable    ${GLADM_SEED_DIR}/dev/gladm-dev.sh
    File Should Exist    ${script}    The local stack script was not found at ${script}. Point GLADM_SEED_DIR at the gladm/seed checkout.
    Log To Console    \n[local] Resetting the local GLADM database (dev/gladm-dev.sh reset-db)...
    ${result}=    Run Process    ${script}    reset-db    cwd=${GLADM_SEED_DIR}
    ...    timeout=${RESET_DB_TIMEOUT}    on_timeout=terminate    stderr=STDOUT
    Log    ${result.stdout}
    Should Be Equal As Integers    ${result.rc}    0
    ...    msg=dev/gladm-dev.sh reset-db failed (rc ${result.rc}): ${result.stdout}
    ${last_line}=    Evaluate    ($result.stdout.strip().splitlines() or ['reset-db finished'])[-1]
    Log To Console    [local] ${last_line}

Reset Local Database Once Per Run If Requested
    [Documentation]    With --variable RESET_DB:True on TARGET:local, resets the database the first time it is called in
    ...                a run (all suites share one marker file in the output folder); otherwise does nothing.
    ${wanted}=    Convert To Boolean    ${RESET_DB}
    ${is_local}=    Is Local Mode
    IF    not (${wanted} and ${is_local})    RETURN
    ${marker}=    Set Variable    ${OUTPUT DIR}/.local_db_reset_done
    ${done}=    Run Keyword And Return Status    File Should Exist    ${marker}
    IF    ${done}    RETURN
    Reset Local Database
    Create File    ${marker}    reset

Prepare Local Test Data
    [Documentation]    On TARGET:local, loads each named test scenario (Admin > System > Test data) that is not loaded yet
    ...                and, with practice_unit=${True}, makes the ARG-MEU workup's practice 15th MEU a practice unit for
    ...                Test as, and with logstat=${True} reports a LOGSTAT (diesel fuel) for 1st DSB GDC if it has none.
    ...                On any other target it prepares nothing: live has its own real data, and the tests' own checks
    ...                report anything missing. (Test scenarios and practice units are developer-stack tools, so this
    ...                never creates them on live, whatever ALLOW_WRITES says.) Needs a signed-in GLADM page.
    ...                logstat_history=${True}: 1st DSB GDC also gets a few days of LOGSTATs and a water target (Ensure
    ...                Local Logstat History), for Supply's run-out estimates and red lines.
    [Arguments]    @{scenarios}    ${practice_unit}=${False}    ${logstat}=${False}    ${logstat_history}=${False}
    ${is_local}=    Is Local Mode
    IF    not ${is_local}
        Log    Test data: using the site's own data on TARGET:${TARGET}; nothing prepared.
        RETURN
    END
    FOR    ${scenario}    IN    @{scenarios}
        Ensure Local Test Scenario Loaded    ${scenario}
    END
    IF    ${practice_unit}
        Ensure Local Practice Unit    ${LOCAL_PRACTICE_UNIT_ID}    ${LOCAL_PRACTICE_UNIT_SCENARIO}
    END
    IF    ${logstat}
        Ensure Local Logstat    ${LOCAL_LOGSTAT_UNIT_ID}    ${LOCAL_LOGSTAT_ITEM}
    END
    IF    ${logstat_history}
        Ensure Local Logstat History    ${LOCAL_LOGSTAT_UNIT_ID}
    END
