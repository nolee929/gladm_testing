*** Settings ***
Documentation     One phase of forwarding approved feedback drafts (resources/FeedbackQueue.py). Run through
...               scripts/forward_feedback.sh, which runs export (local), send (live) and mark (local) in turn
...               and asks before sending. Kept out of tests/ so test runs never pick it up.
Resource          ../resources/common.resource
Resource          ../resources/pages/login_page.resource
Library           ../resources/FeedbackQueue.py
Suite Setup       Open Test Browser
Suite Teardown    Close Test Browser

*** Variables ***
${FEEDBACK_PHASE}      export
${FEEDBACK_OUTBOX}     ${CURDIR}/../feedback/outbox
${FEEDBACK_ARCHIVE}    ${CURDIR}/../feedback/sent

*** Tasks ***
Forward Feedback Phase
    Sign In To GLADM With Env Credentials
    IF    $FEEDBACK_PHASE == 'export'
        Export Approved Feedback    ${FEEDBACK_OUTBOX}
    ELSE IF    $FEEDBACK_PHASE == 'send'
        Send Feedback Outbox    ${FEEDBACK_OUTBOX}
    ELSE IF    $FEEDBACK_PHASE == 'mark'
        Mark Forwarded Feedback    ${FEEDBACK_OUTBOX}    ${FEEDBACK_ARCHIVE}
    ELSE
        Fail    FEEDBACK_PHASE must be export, send or mark, not '${FEEDBACK_PHASE}'.
    END
