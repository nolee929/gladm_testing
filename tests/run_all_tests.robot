*** Settings ***
Documentation     Meta-suite that launches every Robot Framework test suite under tests/.
...               This suite is excluded from normal directory runs to prevent recursive execution.
Library           Process
Resource          ../variables/config.resource

*** Test Cases ***
Run All GLADM Test Suites
    [Documentation]    Runs each suite separately and creates combined, suite-level, and test-level results views.
    [Tags]    run_all_tests
    ${project_root}=    Evaluate    r'''${CURDIR}'''.replace('/tests', '')
    ${result}=          Run Process
    ...    bash
    ...    ${project_root}/run_all_tests.sh
    ...    --variable    HEADLESS:${HEADLESS}
    ...    --variable    BROWSER:${BROWSER}
    ...    --variable    OTP:${OTP}
    ...    --variable    BASE_URL:${BASE_URL}
    ...    --variable    PROXY_SERVER:${PROXY_SERVER}
    ...    --variable    IGNORE_CERT_ERRORS:${IGNORE_CERT_ERRORS}
    ...    cwd=${project_root}
    ...    stdout=PIPE
    ...    stderr=STDOUT
    ...    timeout=2h
    Log                 ${result.stdout}
    Should Be Equal As Integers
    ...    ${result.rc}
    ...    0
    ...    One or more suites failed. Open ${project_root}/results/index.html for results by suite and test.
