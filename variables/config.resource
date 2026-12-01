*** Settings ***
Documentation     Global configuration variables for the GLADM test suite.

*** Variables ***
${BASE_URL}             https://gladm.defconai.dev
${APP_URL}              ${BASE_URL}/sgen-tcp
${DOCS_URL}             ${BASE_URL}/sgen-tcp/docs/index.html
${BROWSER}              chrome
${HEADLESS}             ${False}
${PROXY_SERVER}         http://127.0.0.1:8899
${AUTH_SESSION_FILE}    /tmp/opencode/auth_session.json
${IGNORE_CERT_ERRORS}   ${True}
${IMPLICIT_WAIT}        5s
${EXPLICIT_WAIT}        15s
${SELENIUM_TIMEOUT}     15s
${OTP}                  ${EMPTY}
${OTP_TIMEOUT}          120s
${ENV_FILE}             ${CURDIR}/../.env
