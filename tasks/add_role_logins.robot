*** Settings ***
Documentation     Makes a demo.<role> login on the local stack for each role in ${ROLES} (default TESTER, for
...               demo.tester), through GLADM's own Admin > Users, and keeps its password in .env. No Docker: it needs
...               only what the tests need (Robot, Chrome, the stack at https://localhost:8443), so it runs the same from
...               Windows, WSL and Linux. Run it once, and again after dev/gladm-dev.sh clean or when the passwords
...               expire (60 days):
...
...               scripts/add_role_logins.sh [ROLE ...]       (Linux, WSL)
...               .venv\\Scripts\\robot --variable TARGET:local tasks\\add_role_logins.robot   (Windows)
...
...               It signs in as ${ADMIN_USER} (System Support Personnel, who alone may manage accounts). A login that
...               exists without a password in .env gets a new one; --variable RENEW:True renews every listed one.
...               A role with no Keycloak group yet still needs scripts/add_local_role_accounts.py once. Local stack
...               only: the keyword refuses any other target. Kept out of tests/ so test runs never pick it up.
Resource          ../resources/common.resource
Resource          ../resources/pages/login_page.resource
Library           ../resources/LocalStackApi.py
Suite Setup       Open Test Browser
Suite Teardown    Close Test Browser

*** Variables ***
${ROLES}         TESTER
${ADMIN_USER}    demo.systemsupportpersonnel
${RENEW}         ${False}

*** Tasks ***
Add Local Role Logins
    IF    $TARGET != 'local'
        Fail    Logins are only made on the local stack: run with --variable TARGET:local.
    END
    Sign In To GLADM As    ${ADMIN_USER}
    FOR    ${role}    IN    @{{ $ROLES.replace(',', ' ').split() }}
        Ensure Local Role Login    ${role}    ${ENV_FILE}    renew=${RENEW}
    END
