*** Settings ***
Documentation     Global configuration variables for the GLADM test suite.
...
...               TARGET picks the GLADM the tests run against (pass it with --variable TARGET:<name>):
...               - live  (default) https://gladm.defconai.dev, signed in with the .env account and a one-time code.
...                       Read-only by default: tests that create records skip unless ALLOW_WRITES:True.
...               - local the developer stack from gladm/seed (dev/gladm-dev.sh up) at https://localhost:8443,
...                       signed in as a demo.* account whose password is imported into .env from the seed's
...                       accounts.txt (python3 resources/EnvCredentials.py import-local-accounts).
...                       Used only for testing: tests may write to it and reset its database.
...               - mock  the UI's MSW mock server (npm run dev:mock) at http://localhost:5190.
...               --variable MOCK_MODE:True still works and means TARGET:mock.
...
...               ALLOW_WRITES decides whether tests that create records (draft requests, missions) run. It defaults to
...               on for local and mock and off for live; --variable ALLOW_WRITES:True runs them on live too. They
...               delete what they created at the end of their suite (resources/TestRecords.py).

*** Variables ***
${TARGET}               live
${MOCK_MODE}            ${{ $TARGET == 'mock' }}
${ALLOW_WRITES}         ${{ $TARGET in ('local', 'mock') }}
${LIVE_BASE_URL}        https://gladm.defconai.dev
${LOCAL_BASE_URL}       https://localhost:8443
${BASE_URL}             ${{ $LOCAL_BASE_URL if $TARGET == 'local' else $LIVE_BASE_URL }}
${APP_URL}              ${BASE_URL}/sgen-tcp
${DOCS_URL}             ${BASE_URL}/sgen-tcp/docs/index.html
${MOCK_BASE_URL}        http://localhost:5190
${MOCK_APP_URL}         ${MOCK_BASE_URL}/sgen-tcp
# Local stack: the gladm/seed checkout (override with the GLADM_SEED_DIR environment variable or
# --variable GLADM_SEED_DIR:<path>), the demo account the tests sign in as, and where its password
# comes from: "env" (default) reads the LOCAL_PASSWORD_<ACCOUNT> lines copied into .env with
#   python3 resources/EnvCredentials.py import-local-accounts
# "accounts" reads the seed's demo/.secrets/accounts.txt directly at run time.
# The password never passes through a Robot variable.
${GLADM_SEED_DIR}       %{GLADM_SEED_DIR=%{HOME=.}/gladm/seed}
${LOCAL_USER}           demo.all
${LOCAL_ACCOUNTS_FILE}  ${GLADM_SEED_DIR}/demo/.secrets/accounts.txt
${LOCAL_PASSWORD_SOURCE}    env
# Parallel runs (scripts/run_parallel.sh) give each slot its own copies of the demo accounts on the local stack:
# slot 1 signs in as demo.all.w1, demo.tester.w1..., so Test as, notices and other per-user state in one run never
# reach another. Every local sign-in adds this suffix (scripts/add_local_worker_accounts.py makes the copies).
# Empty: the demo accounts themselves.
${LOCAL_ACCOUNT_SUFFIX}    ${EMPTY}
${E2E_DESKTOP_WIDTH}    1440
${E2E_DESKTOP_HEIGHT}   900
${E2E_MOCK_USER}        mock.user
${BROWSER}              chrome
${HEADLESS}             ${True}
${PROXY_SERVER}         ${EMPTY}
# Live keeps its saved session in auth_session.json; each local demo account gets its own file.
${AUTH_DIR}             ${CURDIR}/../.auth
${AUTH_SESSION_FILE}    ${{ $AUTH_DIR + ('/local_' + $LOCAL_USER + '.json' if $TARGET == 'local' else '/auth_session.json') }}
# The saved-session file of the account signed in last (Sign In To GLADM As sets it): save there, not to AUTH_SESSION_FILE.
${CURRENT_SESSION_FILE}    ${AUTH_SESSION_FILE}
${IGNORE_CERT_ERRORS}   ${True}
${IMPLICIT_WAIT}        5s
${EXPLICIT_WAIT}        15s
${SELENIUM_TIMEOUT}     15s
${OTP}                  ${EMPTY}
${OTP_TIMEOUT}          120s
${ENV_FILE}             ${CURDIR}/../.env
