*** Settings ***
Documentation     Global configuration variables for the GLADM test suite.

*** Variables ***
${MOCK_MODE}            ${False}
${BASE_URL}             https://gladm.defconai.dev
${APP_URL}              ${BASE_URL}/sgen-tcp
${DOCS_URL}             ${BASE_URL}/sgen-tcp/docs/index.html
${MOCK_BASE_URL}        http://localhost:5190
${MOCK_APP_URL}         ${MOCK_BASE_URL}/sgen-tcp
${E2E_DESKTOP_WIDTH}    1440
${E2E_DESKTOP_HEIGHT}   900
${E2E_MOCK_USER}        mock.user
${BROWSER}              chrome
${HEADLESS}             ${True}
${PROXY_SERVER}         http://127.0.0.1:8899
${AUTH_SESSION_FILE}    /tmp/opencode/auth_session.json
${IGNORE_CERT_ERRORS}   ${True}
${IMPLICIT_WAIT}        5s
${EXPLICIT_WAIT}        15s
${SELENIUM_TIMEOUT}     15s
${OTP}                  ${EMPTY}
${OTP_TIMEOUT}          120s
${ENV_FILE}             ${CURDIR}/../.env
