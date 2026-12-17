*** Settings ***
Documentation     WP-12 Feedback, assistant, Gunny and help (E2E Test Port Tracker, tag wp-12). Ported from gladm/ui/e2e:
...               - assistant-actions, assistant-analytics, assistant-answers, assistant-chats, comments-reply,
...                 feedback-copy-starts, feedback-dialog-keep, feedback-icons-screenshot, feedback-last-updated-people,
...                 feedback-overview, feedback-refs, feedback-sent-by, feedback-whats-new, feedback-works-as-designed,
...                 feedback-wp77, gunny-explain, gunny-files, gunny-guide, gunny-off, help-capabilities, help-glossary,
...                 my-feedback-find-verify-edit, wp104-feedback-records
...               One test per Playwright test per size and theme: the spec's sizes and themes when it sets them, else 1440,
...               and 390 too when the test has a phone branch. The steps the tests share are in
...               resources/e2e_feedback_help_steps.resource.
...               The journeys J30/J34 (What Gunny can do opens; the Gunny panel opens when Gunny is on) and J35 (What's new
...               searched for chat) in tests/journeys/j30_j34_j35_gunny_chat_tests.robot only open those pages; J15's
...               Help pages and J17's My feedback and Admin › Feedback likewise. These tests check what the specs check
...               and do not repeat the journeys' steps. J71 (j71-guide.spec.ts) is not ported: it only saves the guide's
...               pictures (J71_GUIDE_SHOTS=1), with no check; so are the "screenshots" tests of assistant-analytics,
...               help-capabilities and help-glossary and gunny-files' "J30 step 19 pictures", and the specs' optional
...               SHOT_DIR / JOURNEY_SHOT pictures.
...               Gunny: the local stack has no AI assistant (GET /ai/status: turned off by an administrator), so the
...               tests that need Gunny's answers (assistant-*, gunny-explain, gunny-files, gunny-guide's Try it and tour,
...               gunny-off's "on" and "off for the role") skip there with that reason; they are mock-only, as their
...               answers are the mock's scripted stream (src/modules/assistant/testing/handlers.ts). gunny-off's "off for
...               the site" runs on the local stack (and on live when Gunny is off there).
...               Feedback on the local stack: Admin › Feedback is opened as demo.feedbackmanager; the items a test needs
...               are its own, titled "E2E test item (WP-12, closed after the test): …", and closed (Won't do) when it
...               ends, as GLADM cannot delete feedback. The test findings filed earlier (#4-#14) are never changed.
...               Answers come from demo.feedbackresponder (scripts/add_role_logins.sh FEEDBACKRESPONDER). GLADM takes
...               at most 20 items an hour from one person: a full local run files 18 as demo.feedbackmanager
...               (the linked-change items are demo.all's), so two full runs within the hour get 429s.
...               Counts are read from the page (the mock's fixed counts are checked in mock mode only).
...               Live mode is read-only: pages, menus and dialogs are opened, walked and left with Cancel or Escape before
...               their write. No feedback is sent (POST /feedback), no file attached, no status, priority, assignee or
...               answer changed, nothing verified, reopened, edited or put away, no comment, watch log entry or Gunny
...               question sent, and no file downloaded. Every live test blocks these pages' writes as a backstop
...               (${FB_WRITES}, non-GET only) and ends by checking that none was tried (Fb Writes Should Not Have Been
...               Tried). Admin › Feedback skips when the live account may not triage.
...               Mock-only (tag mock_only, 31 tests): Gunny's scripted answers, cards, charts, saved chats, files and the
...               on / off-for-the-role states (no AI on the local stack; the model's own answers on live). Mock and local
...               only (8 tests: they write on local): Copy starts a New item, the verified item in the Overview, the
...               answered-report pop-up and Works as designed. What Gunny can do checks its off page where Gunny is off.
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_local_data.resource
Resource          ../../resources/e2e_fleet_steps.resource
Resource          ../../resources/e2e_records_steps.resource
Resource          ../../resources/e2e_reports_steps.resource
Resource          ../../resources/e2e_supply_steps.resource
Resource          ../../resources/e2e_feedback_help_steps.resource
Test Teardown     Local Feedback Teardown
Test Tags         e2e    e2e_feedback_help    wp-12

*** Variables ***
${ASSIST_ACTIONS_REASON}    the confirm cards of Gunny's action tools (scripted proposals; Confirm cancels GTR 26-00031)
${ASSIST_ANALYTICS_REASON}    Gunny's analytics answers (scripted bars, line and table)
${ASSIST_ANSWERS_REASON}    Gunny's record cards, stuck notice and Retry (scripted answers)
${ASSIST_CHATS_REASON}      Gunny's saved chats (the mock's four seeded chats; deleting them is a write)
${GUNNY_EXPLAIN_REASON}     Explain this (the answer is worded by the mock from what the page sent)
${GUNNY_FILES_REASON}       Gunny reading files (POST /ai/conversations/{id}/files and the mock's SECRET check)
${GUNNY_TRY_REASON}         Gunny's panel opened from Try it
${GUNNY_TOUR_REASON}        Gunny's first-run tour
${GUNNY_ROLE_OFF_REASON}    Gunny off for the role only (the mock's gladm.mock.gunnyOff=role)
${GUNNY_ON_REASON}          Gunny on, How? and Why? answering
${ANSWERS_POPUP_REASON}     The answered-report pop-up of the mock's #99 (gladm.mock.feedbackAnswers) linked to What's new 2026-10-27-603.
${PLANNER_SEED}             localStorage.setItem('gladm.mock.roles', JSON.stringify(['GENERALUSER', 'UNITSUPERVISOR']));
${WR_PRACTICE}              protected/war-reserve/steel-reserve-27
${GUNNY_ROLE_LINE}          Gunny isn't turned on for your role. Ask your System Support to add it.
${GUNNY_SITE_LINE}          Gunny isn't switched on for this site.
${WAD_ANSWER}               Copying is on the request page: open last week’s TMR and choose Start from this.
${CAPABILITIES}             protected/help/capabilities
${GLOSSARY}                 protected/help/glossary
# The layout-shift total since the page began (Chromium's layout-shift entries).
${CLS_JS}                   (function () { window.__cls = 0; new PerformanceObserver((list) => { for (const e of list.getEntries()) { if (!e.hadRecentInput) window.__cls += e.value; } }).observe({ type: 'layout-shift', buffered: true }); })();
# The scrolled main area: a blue block at its top, a red one at its foot, scrolled to the foot (#90).
${TALL_PAGE_JS}             const main = arguments[0]; const block = (c) => { const d = document.createElement('div'); d.style.cssText = 'height:400px;background:' + c; return d; };
...                         main.prepend(block('rgb(0, 0, 255)')); const spacer = document.createElement('div'); spacer.style.height = '3000px';
...                         main.append(spacer, block('rgb(255, 0, 0)')); main.scrollTop = main.scrollHeight;
${SHOT_COLOURS_JS}          const done = arguments[arguments.length - 1]; const image = new Image(); image.src = arguments[0].src;
...                         image.decode().then(() => { const c = document.createElement('canvas'); c.width = image.naturalWidth; c.height = image.naturalHeight;
...                         const ctx = c.getContext('2d'); ctx.drawImage(image, 0, 0); const d = ctx.getImageData(0, 0, c.width, c.height).data; let red = 0, blue = 0;
...                         for (let i = 0; i < d.length; i += 4) { const r = d[i], g = d[i + 1], b = d[i + 2]; if (r > 240 && g < 15 && b < 15) red++; if (b > 240 && r < 15 && g < 15) blue++; }
...                         done({red, blue}); }, (e) => done({red: -1, blue: -1, error: String(e)}));

*** Test Cases ***
# ==============================================================================
# assistant-actions.spec.ts (Gunny's action tools: confirm cards)
# ==============================================================================
A Step That Cannot Be Undone Shows A Confirm Card At 1440
    [Tags]    spec:assistant-actions    mock_only
    Require Mock Gunny    ${ASSIST_ACTIONS_REASON}
    Check Cancel Confirm Card    1440    900

A Step That Cannot Be Undone Shows A Confirm Card At 768
    [Tags]    spec:assistant-actions    mock_only
    Require Mock Gunny    ${ASSIST_ACTIONS_REASON}
    Check Cancel Confirm Card    768    1024

A Step That Cannot Be Undone Shows A Confirm Card At 390
    [Tags]    spec:assistant-actions    mock_only
    Require Mock Gunny    ${ASSIST_ACTIONS_REASON}
    Check Cancel Confirm Card    390    844

A Comment Card Offers Confirm And Cancel With Nothing Changed Before At 1440
    [Tags]    spec:assistant-actions    mock_only
    Require Mock Gunny    ${ASSIST_ACTIONS_REASON}
    Check Comment Confirm Card

# ==============================================================================
# assistant-analytics.spec.ts
# ==============================================================================
Draws Analytics Answers As Bars A Line And A Table Inside The Panel At 1440
    [Tags]    spec:assistant-analytics    mock_only
    Require Mock Gunny    ${ASSIST_ANALYTICS_REASON}
    Check Analytics Answers    1440    900

Draws Analytics Answers As Bars A Line And A Table Inside The Panel At 390
    [Tags]    spec:assistant-analytics    mock_only
    Require Mock Gunny    ${ASSIST_ANALYTICS_REASON}
    Check Analytics Answers    390    844

# ==============================================================================
# assistant-answers.spec.ts
# ==============================================================================
Answers The TMR Question With Record Cards And A Link To The Full List At 1440
    [Tags]    spec:assistant-answers    mock_only
    Require Mock Gunny    ${ASSIST_ANSWERS_REASON}
    Check Tmr Answer Cards    1440    900

Answers The TMR Question With Record Cards And A Link To The Full List At 390
    [Tags]    spec:assistant-answers    mock_only
    Require Mock Gunny    ${ASSIST_ANSWERS_REASON}
    Check Tmr Answer Cards    390    844

Says Calmly When The Model Got Stuck And Offers Retry After A Failure At 1440
    [Tags]    spec:assistant-answers    mock_only
    Require Mock Gunny    ${ASSIST_ANSWERS_REASON}
    Check Stuck And Retry    1440    900

Says Calmly When The Model Got Stuck And Offers Retry After A Failure At 390
    [Tags]    spec:assistant-answers    mock_only
    Require Mock Gunny    ${ASSIST_ANSWERS_REASON}
    Check Stuck And Retry    390    844

Pin Keeps Gunny Beside The Page While You Click Through GLADM At 1440
    [Documentation]    Feedback #37. Pin is offered from desktop width only.
    [Tags]    spec:assistant-answers    mock_only
    Require Mock Gunny    ${ASSIST_ANSWERS_REASON}
    Check Pin Keeps Gunny

Open The Map Gives A Page Card And The Page Opens Only From Its Link At 1440
    [Documentation]    Feedback #71.
    [Tags]    spec:assistant-answers    mock_only
    Require Mock Gunny    ${ASSIST_ANSWERS_REASON}
    Check Open The Map Card    1440    900

Open The Map Gives A Page Card And The Page Opens Only From Its Link At 390
    [Tags]    spec:assistant-answers    mock_only
    Require Mock Gunny    ${ASSIST_ANSWERS_REASON}
    Check Open The Map Card    390    844

# ==============================================================================
# assistant-chats.spec.ts
# ==============================================================================
Lists Saved Chats Newest First And Searches As You Type At 1440
    [Tags]    spec:assistant-chats    mock_only
    Require Mock Gunny    ${ASSIST_CHATS_REASON}
    Check Chats List And Search    1440    900

Lists Saved Chats Newest First And Searches As You Type At 390
    [Tags]    spec:assistant-chats    mock_only
    Require Mock Gunny    ${ASSIST_CHATS_REASON}
    Check Chats List And Search    390    844

Reopens A Chat And Continues It At 1440
    [Tags]    spec:assistant-chats    mock_only
    Require Mock Gunny    ${ASSIST_CHATS_REASON}
    Check Chat Reopened    1440    900

Reopens A Chat And Continues It At 390
    [Tags]    spec:assistant-chats    mock_only
    Require Mock Gunny    ${ASSIST_CHATS_REASON}
    Check Chat Reopened    390    844

Deletes A Chat At Once And Undo Brings It Back At 1440
    [Tags]    spec:assistant-chats    mock_only
    Require Mock Gunny    ${ASSIST_CHATS_REASON}
    Check Chat Delete And Undo    1440    900

Deletes A Chat At Once And Undo Brings It Back At 390
    [Tags]    spec:assistant-chats    mock_only
    Require Mock Gunny    ${ASSIST_CHATS_REASON}
    Check Chat Delete And Undo    390    844

Select Deletes Several Chats At Once At 1440
    [Documentation]    #749: none picked at first, Select all, one Undo.
    [Tags]    spec:assistant-chats    mock_only
    Require Mock Gunny    ${ASSIST_CHATS_REASON}
    Check Chats Select Delete    1440    900

Select Deletes Several Chats At Once At 390
    [Tags]    spec:assistant-chats    mock_only
    Require Mock Gunny    ${ASSIST_CHATS_REASON}
    Check Chats Select Delete    390    844

# ==============================================================================
# comments-reply.spec.ts (feedback #79, #160, #187, #1145)
# ==============================================================================
A Reply Goes Under Its Comment And Four Comments Show Three Until Show All At 1440
    [Documentation]    Mock: mission 7001. Local: a draft TMR and a mission of the test's own (deleted after). Live: the
    ...                account's first listed mission; stops before Add comment.
    [Tags]    spec:comments-reply
    Check Comments Reply

# ==============================================================================
# feedback-copy-starts.spec.ts
# ==============================================================================
Copy Moves A New Item To In Progress And Undo Puts It Back To New At 1440
    [Documentation]    Mock: #101. Local: a New item of the test's own. Not on live: Copy moves a real item's status.
    [Tags]    spec:feedback-copy-starts
    Require Mock Or Local    Copy moves a New item to In progress (PATCH /feedback/{id}): a real item's status on live.
    Check Copy Starts A New Item

An Item Already Past New Is Only Copied At 1440
    [Documentation]    Mock: #99 (Done). Local: a Done item of the test's own. Live: the first listed item past New.
    [Tags]    spec:feedback-copy-starts
    Check Copy Leaves A Started Item

# ==============================================================================
# feedback-dialog-keep.spec.ts (#1142, #1012, #1119)
# ==============================================================================
Send Feedback From A Side Panel Over It And Nothing Typed Is Lost At 1440
    [Documentation]    Nothing is sent on any target: the form is cancelled and discarded.
    [Tags]    spec:feedback-dialog-keep
    Check Feedback Kept Over A Panel    1440    900

Send Feedback From A Side Panel Over It And Nothing Typed Is Lost At 390
    [Tags]    spec:feedback-dialog-keep
    Check Feedback Kept Over A Panel    390    844

# ==============================================================================
# feedback-icons-screenshot.spec.ts (#262, #90)
# ==============================================================================
Type And Copy Icons Keep Their Size In The Triage List At 1440
    [Tags]    spec:feedback-icons-screenshot
    Check Triage Icon Sizes

The Screenshot Shows The Scrolled Part Of The Page At 1440
    [Documentation]    The form is cancelled; nothing is sent.
    [Tags]    spec:feedback-icons-screenshot
    Check Screenshot Shows Scrolled Part

# ==============================================================================
# feedback-last-updated-people.spec.ts (#1001)
# ==============================================================================
Last Updated Ignores Feedback Bot At 1440
    [Documentation]    Mock: #98, whose last change was feedback.bot's note. Local and live have no feedback.bot notes: an
    ...                item's two times and the sort by Last updated are checked there.
    [Tags]    spec:feedback-last-updated-people
    Check Last Updated Ignores Bot    1440    900

Last Updated Ignores Feedback Bot At 768
    [Tags]    spec:feedback-last-updated-people
    Check Last Updated Ignores Bot    768    1024

Last Updated Ignores Feedback Bot At 390
    [Tags]    spec:feedback-last-updated-people
    Check Last Updated Ignores Bot    390    844

# ==============================================================================
# feedback-overview.spec.ts (Admin › Feedback › Overview; #1009)
# ==============================================================================
Overview The Numbers Open Their Items In The Queue At 1440
    [Documentation]    Local: an open item of the test's own, so Open now is not 0.
    [Tags]    spec:feedback-overview
    Check Overview Numbers Open Items

Overview A Number That Counts A Verified Item Lists It And Archived Shows It After At 1440
    [Documentation]    Mock: #99 marked Verified. Local: a Done item of the test's own, marked Verified by its reporter. Not
    ...                on live: marking Verified is a write.
    [Tags]    spec:feedback-overview
    Require Mock Or Local    The reporter marks a Done item Verified (PUT /feedback/{id}/verified): a write.
    Check Overview Counts A Verified Item

Overview The Queue Used Last Is The Tab That Opens Next At 1440
    [Tags]    spec:feedback-overview
    Check Overview Remembers Queue

Overview The Overview Used Last Is The Tab That Opens Next At 1440
    [Tags]    spec:feedback-overview
    Check Overview Remembers Overview

Overview A Filter Narrows Every Panel And Goes Into The URL At 1440
    [Tags]    spec:feedback-overview
    Check Overview Filter In Url

Overview Several Types Priorities And Assignees Carried Into The Queue At 1440
    [Documentation]    Mock: the fixed items (#101, #100, #98...). Local and live: the counts the page shows.
    [Tags]    spec:feedback-overview
    Check Overview Several Choices    1440    900

Overview Several Types Priorities And Assignees Carried Into The Queue At 390
    [Tags]    spec:feedback-overview
    Check Overview Several Choices    390    844

Overview Several Assignees On The URL's Filters Then Clear Filters At 1440
    [Tags]    spec:feedback-overview
    Check Overview Assignees And Clear    1440    900

Overview Several Assignees On The URL's Filters Then Clear Filters At 390
    [Tags]    spec:feedback-overview
    Check Overview Assignees And Clear    390    844

# ==============================================================================
# feedback-refs.spec.ts (Report this from Help > Testing; answered reports)
# ==============================================================================
Report This From Help Testing Links The Ticket To The Guide Step At 1440
    [Documentation]    Mock: the mock user given TESTER. Local: demo.tester; the item sent is titled as a test item and
    ...                closed after. Live: stops before Send feedback (skips without the Tester role).
    [Tags]    spec:feedback-refs
    Check Report This From Testing    1440    900

Report This From Help Testing Links The Ticket To The Guide Step At 768
    [Tags]    spec:feedback-refs
    Check Report This From Testing    768    1024

Report This From Help Testing Links The Ticket To The Guide Step At 390
    [Tags]    spec:feedback-refs
    Check Report This From Testing    390    844

Answered Reports Pop Up With The Answer See What Changed Show Me And The Bell At 1440
    [Documentation]    Mock: #99 (gladm.mock.feedbackAnswers). Local: a report of demo.feedbackmanager's own answered with
    ...                What's new 2026-10-27-603.
    [Tags]    spec:feedback-refs
    Require Mock Or Local    ${ANSWERS_POPUP_REASON} Live has no answered report of the account's own to show.
    Check Answered Reports    1440    900

Answered Reports Pop Up With The Answer See What Changed Show Me And The Bell At 768
    [Tags]    spec:feedback-refs
    Require Mock Or Local    ${ANSWERS_POPUP_REASON} Live has no answered report of the account's own to show.
    Check Answered Reports    768    1024

Answered Reports Pop Up With The Answer See What Changed Show Me And The Bell At 390
    [Tags]    spec:feedback-refs
    Require Mock Or Local    ${ANSWERS_POPUP_REASON} Live has no answered report of the account's own to show.
    Check Answered Reports    390    844

# ==============================================================================
# feedback-sent-by.spec.ts
# ==============================================================================
Sent By Filters To One Person's Feedback And Their Name On A Row Does Too At 1440
    [Documentation]    Mock: Cpl Sam Kim's three items. Local and live: the first sender the type-ahead offers.
    [Tags]    spec:feedback-sent-by
    Check Sent By Filter    1440    900

Sent By Filters To One Person's Feedback And Their Name On A Row Does Too At 768
    [Tags]    spec:feedback-sent-by
    Check Sent By Filter    768    1024

Sent By Filters To One Person's Feedback And Their Name On A Row Does Too At 390
    [Tags]    spec:feedback-sent-by
    Check Sent By Filter    390    844

# ==============================================================================
# feedback-whats-new.spec.ts (server V679)
# ==============================================================================
Triage Sees What Answered Each Item And Filters On It At 1440
    [Documentation]    Mock: #99. Local: an item of the test's own answered with What's new 2026-10-27-603. Live: the
    ...                first item with a linked change (skips when none has one).
    [Tags]    spec:feedback-whats-new
    Check Linked Change Filter    1440    900

Triage Sees What Answered Each Item And Filters On It At 768
    [Tags]    spec:feedback-whats-new
    Check Linked Change Filter    768    1024

Triage Sees What Answered Each Item And Filters On It At 390
    [Tags]    spec:feedback-whats-new
    Check Linked Change Filter    390    844

# ==============================================================================
# feedback-works-as-designed.spec.ts
# ==============================================================================
Works As Designed Resolve Design Review Excel My Feedback Reopen At 1440
    [Documentation]    Mock: #100. Local: a Triaged item of demo.feedbackmanager's own (its reporter and manager). Not on
    ...                live: resolving, the Excel and reopening are writes (the Excel records the export first).
    [Tags]    spec:feedback-works-as-designed
    Require Mock Or Local    Resolves an item as works as designed and reopens it (PATCH /feedback/{id}): writes.
    Check Works As Designed    1440    900

Works As Designed Resolve Design Review Excel My Feedback Reopen At 768
    [Tags]    spec:feedback-works-as-designed
    Require Mock Or Local    Resolves an item as works as designed and reopens it (PATCH /feedback/{id}): writes.
    Check Works As Designed    768    1024

Works As Designed Resolve Design Review Excel My Feedback Reopen At 390
    [Tags]    spec:feedback-works-as-designed
    Require Mock Or Local    Resolves an item as works as designed and reopens it (PATCH /feedback/{id}): writes.
    Check Works As Designed    390    844

# ==============================================================================
# feedback-wp77.spec.ts (#766, #767, #780, #791, #788)
# ==============================================================================
Activity Log Says Refreshed And Suggests People From The Log At 1440
    [Tags]    spec:feedback-wp77
    Check Activity Log Refreshed And Person    1440    900

Activity Log Says Refreshed And Suggests People From The Log At 390
    [Tags]    spec:feedback-wp77
    Check Activity Log Refreshed And Person    390    844

Add An Entry To The Watch Log Has A Way Back And Routine Is A Square R At 1440
    [Documentation]    Local: the entry is titled as a test entry and deleted after. Live: stops before Add to the log.
    [Tags]    spec:feedback-wp77
    Check Watch Entry Back And Routine Mark    1440    900

Add An Entry To The Watch Log Has A Way Back And Routine Is A Square R At 390
    [Tags]    spec:feedback-wp77
    Check Watch Entry Back And Routine Mark    390    844

Add An Entry To The Watch Log Back Goes To The Log Without Adding Anything At 1440
    [Tags]    spec:feedback-wp77
    Check Watch Entry Back Link    1440    900

Add An Entry To The Watch Log Back Goes To The Log Without Adding Anything At 390
    [Tags]    spec:feedback-wp77
    Check Watch Entry Back Link    390    844

A Secondary Button Changes Color Under The Pointer In Dark Mode At 1440
    [Tags]    spec:feedback-wp77
    Check Secondary Button Hover

# ==============================================================================
# gunny-explain.spec.ts (Explain this, owner 28 Nov)
# ==============================================================================
Future Ops Where You Are Explains The Approval Waiting At 1440
    [Tags]    spec:gunny-explain    mock_only
    Require Mock Gunny    ${GUNNY_EXPLAIN_REASON}
    Check Explain Future Ops Approval    1440    900

Future Ops Where You Are Explains The Approval Waiting At 390
    [Tags]    spec:gunny-explain    mock_only
    Require Mock Gunny    ${GUNNY_EXPLAIN_REASON}
    Check Explain Future Ops Approval    390    844

War Reserve A Class Row's How And A Shortfall's Why With Practice Said At 1440
    [Tags]    spec:gunny-explain    mock_only
    Require Mock Gunny    ${GUNNY_EXPLAIN_REASON}
    Check Explain War Reserve    1440    900

War Reserve A Class Row's How And A Shortfall's Why With Practice Said At 390
    [Tags]    spec:gunny-explain    mock_only
    Require Mock Gunny    ${GUNNY_EXPLAIN_REASON}
    Check Explain War Reserve    390    844

# ==============================================================================
# gunny-files.spec.ts (Gunny reads files)
# ==============================================================================
Attaches A File As A Chip The Next Question Goes On In That Chat A SECRET File Is Refused At 1440
    [Tags]    spec:gunny-files    mock_only
    Require Mock Gunny    ${GUNNY_FILES_REASON}
    Check Gunny Files    1440    900

Attaches A File As A Chip The Next Question Goes On In That Chat A SECRET File Is Refused At 390
    [Tags]    spec:gunny-files    mock_only
    Require Mock Gunny    ${GUNNY_FILES_REASON}
    Check Gunny Files    390    844

# ==============================================================================
# gunny-guide.spec.ts (Help > What Gunny can do; the first-run tour)
# ==============================================================================
What Gunny Can Do Lists What This User Can Do By Job With The Safety Rules At 1440
    [Tags]    spec:gunny-guide
    Check What Gunny Can Do

Try It Opens Gunny With The Question Filled In Not Sent At 1440
    [Documentation]    Live: only when Gunny is on for the account; nothing is sent.
    [Tags]    spec:gunny-guide
    Check Try It Fills The Question

The Tour Shows The First Time Gunny Opens And Not Again Once Skipped At 1440
    [Documentation]    Live: only when Gunny is on for the account.
    [Tags]    spec:gunny-guide
    Check Gunny Tour    1440    900

The Tour Shows The First Time Gunny Opens And Not Again Once Skipped At 390
    [Tags]    spec:gunny-guide
    Check Gunny Tour    390    844

# ==============================================================================
# gunny-off.spec.ts (guide walk 29 Nov 2026)
# ==============================================================================
Off For The Role No How Or Why That Refuse And One Line In The Gunny Panel At 1440
    [Tags]    spec:gunny-off    mock_only
    Require Mock Gunny    ${GUNNY_ROLE_OFF_REASON}
    Check Gunny Off For Role    1440    900

Off For The Role No How Or Why That Refuse And One Line In The Gunny Panel At 390
    [Tags]    spec:gunny-off    mock_only
    Require Mock Gunny    ${GUNNY_ROLE_OFF_REASON}
    Check Gunny Off For Role    390    844

Off For The Site The Site Line And The Same Words At 1440
    [Documentation]    Local: Gunny is off for the site (turned off by an administrator). Live: skips when Gunny is on there.
    [Tags]    spec:gunny-off
    Check Gunny Off For Site    1440    900

Off For The Site The Site Line And The Same Words At 390
    [Tags]    spec:gunny-off
    Check Gunny Off For Site    390    844

On How And Why Are There And Answer With The Header On One Line At 1440
    [Tags]    spec:gunny-off    mock_only
    Require Mock Gunny    ${GUNNY_ON_REASON}
    Check Gunny On Answers    1440    900

On How And Why Are There And Answer With The Header On One Line At 390
    [Tags]    spec:gunny-off    mock_only
    Require Mock Gunny    ${GUNNY_ON_REASON}
    Check Gunny On Answers    390    844

# ==============================================================================
# help-capabilities.spec.ts (Help > What GLADM does)
# ==============================================================================
What GLADM Does Leads With AI Shows Every Area And Is Axe Clean At 1440
    [Documentation]    Mock: the fixed counts (15 areas, 2 partly, 82 to come). The data browser words-not-a-link check
    ...                needs a user without System Support: demo.generaluser on local; not checked on live.
    [Tags]    spec:help-capabilities
    Check Capabilities Page

Future Ops And War Reserve Are Listed Today Partly Where It Is Each With Its Guide At 1440
    [Tags]    spec:help-capabilities
    Check Capabilities Future Ops And War Reserve

A Today Link Opens Its Page And The Area Buttons Jump To Their Area At 1440
    [Tags]    spec:help-capabilities
    Check Capabilities Jump And Link    1440    900

A Today Link Opens Its Page And The Area Picker Jumps To Its Area At 390
    [Tags]    spec:help-capabilities
    Check Capabilities Jump And Link    390    844

On A Phone The Jump To An Area Picker Stays In View And Follows The Area At 390
    [Documentation]    Feedback #1232.
    [Tags]    spec:help-capabilities
    Check Capabilities Phone Picker

The Palette Finds What GLADM Does By Roadmap At 1440
    [Tags]    spec:help-capabilities
    Check Palette Finds Capabilities

The Account Menu Lists What GLADM Does Next To What's New At 1440
    [Tags]    spec:help-capabilities
    Check Menu Lists Capabilities    1440    900

The More Sheet Lists What GLADM Does At 390
    [Tags]    spec:help-capabilities
    Check Menu Lists Capabilities    390    844

What GLADM Does Does Not Shift Once Drawn At 1440
    [Tags]    spec:help-capabilities
    Check Capabilities Do Not Shift

# ==============================================================================
# help-glossary.spec.ts (Help > Glossary)
# ==============================================================================
The Glossary Lists The Terms A-Z Searches And Is Axe Clean At 1440
    [Tags]    spec:help-glossary
    Check Glossary Page    1440    900

The Glossary Lists The Terms A-Z Searches And Is Axe Clean At 390
    [Tags]    spec:help-glossary
    Check Glossary Page    390    844

On A Phone The Jump To A Letter Picker Stays In View And Follows The Letter At 390
    [Documentation]    Feedback #1233.
    [Tags]    spec:help-glossary
    Check Glossary Phone Picker

A Starter Term Jumps To Its Entry And Show Me Where Opens Its Page At 1440
    [Tags]    spec:help-glossary
    Check Glossary Starter Term

Ctrl K What Is A TMR Offers The Glossary Entry First And Opens It At 1440
    [Tags]    spec:help-glossary
    Check Palette What Is A TMR

Ctrl K Finds The Glossary Page By Acronyms At 1440
    [Tags]    spec:help-glossary
    Check Palette Finds Glossary

The Account Menu Lists The Glossary At 1440
    [Tags]    spec:help-glossary
    Check Menu Lists Glossary    1440    900

The More Sheet Lists The Glossary At 390
    [Tags]    spec:help-glossary
    Check Menu Lists Glossary    390    844

A Word's Tip On The Requests List Links To Its Glossary Entry At 1440
    [Tags]    spec:help-glossary
    Check Requests Term Tip

# ==============================================================================
# my-feedback-find-verify-edit.spec.ts (WP-72: #795, #794, #891, #739, #748, #1051)
# ==============================================================================
My Feedback Find Verify And Edit At 1440
    [Documentation]    Mock: #100 and #99. Local: two items of demo.feedbackmanager's own (Triaged and Done). Live: the
    ...                search, filters and sort on the account's own items; stops before Verified (a write).
    [Tags]    spec:my-feedback-find-verify-edit
    Check My Feedback Find Verify Edit    1440    900

My Feedback Find Verify And Edit At 390
    [Tags]    spec:my-feedback-find-verify-edit
    Check My Feedback Find Verify Edit    390    844

# ==============================================================================
# wp104-feedback-records.spec.ts (#797, #804)
# ==============================================================================
My Feedback Opened Again In The App Lists The Items At Once At 1440
    [Documentation]    Mock: #100. Local and live: the login's first listed item (live skips when it sent none).
    [Tags]    spec:wp104-feedback-records
    Check My Feedback Lists At Once    1440    900

My Feedback Opened Again In The App Lists The Items At Once At 390
    [Tags]    spec:wp104-feedback-records
    Check My Feedback Lists At Once    390    844

Admin Feedback Shows When Each Item Was Last Updated Sorts And Filters By It At 1440
    [Tags]    spec:wp104-feedback-records
    Check Last Updated Column    1440    900

Admin Feedback Shows When Each Item Was Last Updated Sorts And Filters By It At 390
    [Tags]    spec:wp104-feedback-records
    Check Last Updated Column    390    844

*** Keywords ***
# ==============================================================================
# assistant-actions
# ==============================================================================
Open Mock Gunny
    [Arguments]    ${width}    ${height}    ${by_menu}=${NONE}
    Open Fb Page    ${LANDING_PATH}    ${width}    ${height}
    ${dialog}=    Open Gunny Panel    ${by_menu}
    RETURN    ${dialog}

Gunny Panel Fits And Is Accessible
    [Arguments]    ${dialog}
    Nothing Wider Than Panel    ${dialog}
    Settle Animations
    Run Accessibility Audit    include_selector=[data-slot="assistant-panel"]

Check Cancel Confirm Card
    [Arguments]    ${width}    ${height}
    ${dialog}=    Open Mock Gunny    ${width}    ${height}
    Ask Gunny    ${dialog}    Cancel my GTR for Tuesday
    ${card}=    Wait For Role Element    region    Cancel GTR 26-00031    exact=${True}    within=${dialog}    timeout=30
    Node Text Should Be Shown    ${card}    Proposed change: not done yet
    Verify Role Element Visible    textbox    Type CANCEL to confirm    within=${card}
    Visible Text Count Should Be    ${dialog}    Based on    0
    Gunny Panel Fits And Is Accessible    ${dialog}
    Fill Role Element    textbox    Type CANCEL to confirm    CANCEL    within=${card}
    Click Role Element    button    Cancel GTR    exact=${True}    within=${card}
    ${status}=    Wait For Role Element    status    within=${card}
    Element Text Should Match Now    ${status}    GTR 26-00031 is canceled\\.
    Verify Role Element Visible    link    Open GTR 26-00031    within=${card}
    Gunny Panel Fits And Is Accessible    ${dialog}

Check Comment Confirm Card
    ${dialog}=    Open Mock Gunny    1440    900
    Ask Gunny    ${dialog}    Add a comment to TMR 26-00012 that the truck is ready at 0600
    ${card}=    Wait For Role Element    region    Add a comment to TMR 26-00012    exact=${True}    within=${dialog}    timeout=30
    Verify Role Element Visible    button    Add comment    exact=${True}    within=${card}
    Verify Role Element Visible    button    Cancel    exact=${True}    within=${card}
    Gunny Panel Fits And Is Accessible    ${dialog}

# ==============================================================================
# assistant-analytics
# ==============================================================================
Check Analytics Answers
    [Arguments]    ${width}    ${height}
    # The spec opens Gunny from the account menu on a phone, else the top bar when shown.
    ${phone}=    Evaluate    int($width) < 768
    ${dialog}=    Open Mock Gunny    ${width}    ${height}    by_menu=${phone}
    FOR    ${q}    ${chart}    IN
    ...    What was the most common mission cancellation reason in the last 90 days?    bar
    ...    How has truck readiness looked over the last 90 days?    line
    ...    Requests submitted by unit and month for Aug and Sep    table
        Ask Gunny    ${dialog}    ${q}
        ${block}=    Wait Until Keyword Succeeds    30s    500ms    Last Analytics Block    ${dialog}    ${chart}
        Verify Role Element Visible    link    Open the records    exact=${True}    within=${block}
    END
    Node Text Should Be Shown    ${dialog}    Weather    exact=${True}
    ${counted}=    Node With Text    ${dialog}    What was counted
    Click Element    ${counted}
    Node Text Should Be Shown    ${dialog}    /Counted: missions moved to Canceled/
    Nothing Wider Than Panel    ${dialog}    [data-slot^="assistant-"], [data-slot^="analytics-"]    (el) => el.closest('[role="region"]') !== null
    Settle Animations
    Run Accessibility Audit    include_selector=[data-slot="assistant-panel"]

Last Analytics Block
    [Arguments]    ${dialog}    ${chart}
    ${block}=    Execute Javascript
    ...    const all = arguments[0].querySelectorAll('[data-slot="assistant-analytics"][data-chart="' + arguments[1] + '"]'); const b = all[all.length - 1];
    ...    return b && b.getClientRects().length > 0 ? b : null;
    ...    ARGUMENTS    ${dialog}    ${chart}
    Should Not Be Equal    ${block}    ${None}    No ${chart} answer shown yet.
    RETURN    ${block}

# ==============================================================================
# assistant-answers
# ==============================================================================
Check Tmr Answer Cards
    [Arguments]    ${width}    ${height}
    ${phone}=    Evaluate    int($width) < 768
    ${dialog}=    Open Mock Gunny    ${width}    ${height}    by_menu=${phone}
    Ask Gunny    ${dialog}    what TMRs are waiting approval
    ${list}=    Wait For Role Element    list    Requests: 2    exact=${True}    within=${dialog}    timeout=30
    ${link}=    Wait For Role Element    link    /TMR-2026-000041/    within=${list}
    Attribute Should Become    ${link}    href    ${MOCK_BASE_URL}/sgen-tcp/protected/requests/41
    Node Text Should Be Shown    ${dialog}    Based on: requests
    Verify Role Element Visible    link    Open the list in Requests    exact=${True}    within=${dialog}
    Nothing Wider Than Panel    ${dialog}    skip_js=(el) => el.getAttribute('data-slot') === 'assistant-table'
    Settle Animations
    Run Accessibility Audit    include_selector=[data-slot="assistant-panel"]

Check Stuck And Retry
    [Arguments]    ${width}    ${height}
    ${phone}=    Evaluate    int($width) < 768
    ${dialog}=    Open Mock Gunny    ${width}    ${height}    by_menu=${phone}
    Ask Gunny    ${dialog}    stuck: what TMRs are waiting approval
    Node Text Should Be Shown    ${dialog}    The AI model got stuck while writing that answer.    timeout=30s
    Verify Role Element Visible    list    Requests: 2    exact=${True}    within=${dialog}
    Ask Gunny    ${dialog}    fail
    ${alert}=    Wait For Role Element    alert    within=${dialog}    timeout=30
    Element Text Should Contain Now    ${alert}    The AI model did not answer in time.
    Verify Role Element Visible    button    Retry    exact=${True}    within=${dialog}
    Nothing Wider Than Panel    ${dialog}    skip_js=(el) => el.getAttribute('data-slot') === 'assistant-table'

Check Pin Keeps Gunny
    ${dialog}=    Open Mock Gunny    1440    900    by_menu=${False}
    Ask Gunny    ${dialog}    what TMRs are waiting approval
    Verify Role Element Visible    list    Requests: 2    exact=${True}    within=${dialog}    timeout=30
    Click Role Element    button    Pin    exact=${True}    within=${dialog}
    ${docked}=    Wait For Role Element    dialog    Gunny    exact=${True}
    ${unpin}=    Wait For Role Element    button    Unpin    exact=${True}    within=${docked}
    Attribute Should Become    ${unpin}    aria-pressed    true
    Settle Animations
    # The page makes room: nothing of it is under the panel, and no dimmed backdrop.
    ${panel}=    Element Box    ${docked}
    ${main}=    Element Box    main#main-content
    Should Be True    ${main}[right] <= ${panel}[x] + 1    Main (to ${main}[right]px) is under the pinned panel (from ${panel}[x]px).
    Css Count Should Be    [data-slot="sheet-overlay"]    0
    Click Role Element    link    Open the list in Requests    exact=${True}    within=${docked}
    Location Should Match    /protected/requests
    ${m}=    Element Box    main#main-content
    Mouse Click At Point    ${m}[x] + 20    ${m}[y] + 20
    ${docked}=    Wait For Role Element    dialog    Gunny    exact=${True}
    ${log}=    Wait For Role Element    log    Conversation    exact=${True}    within=${docked}
    Element Text Should Contain Now    ${log}    what TMRs are waiting approval
    # Unpin: the usual panel again, which an outside click closes; the page gets its width back.
    Click Role Element    button    Unpin    exact=${True}    within=${docked}
    ${dialog}=    Wait For Role Element    dialog    Gunny    exact=${True}
    Verify Role Element Visible    button    Pin    exact=${True}    within=${dialog}
    Mouse Click At Point    10    300
    Verify Role Element Hidden    dialog    Gunny    exact=${True}
    ${docked_var}=    Execute Javascript    return document.documentElement.style.getPropertyValue('--gl-assistant-docked');
    Should Be Equal    ${docked_var}    ${EMPTY}

Check Open The Map Card
    [Arguments]    ${width}    ${height}
    ${phone}=    Evaluate    int($width) < 768
    ${dialog}=    Open Mock Gunny    ${width}    ${height}    by_menu=${phone}
    ${before}=    Get Location
    Ask Gunny    ${dialog}    Open the map
    ${link}=    Wait For Role Element    link    Operations map    exact=${True}    within=${dialog}    timeout=30
    Node Text Should Be Shown    ${dialog}    Home › Operations map
    ${now}=    Get Location
    Should Be Equal    ${now}    ${before}
    Click Element    ${link}
    Location Should Match    /protected/map

# ==============================================================================
# assistant-chats
# ==============================================================================
Open Mock Chats
    [Arguments]    ${width}    ${height}
    ${phone}=    Evaluate    int($width) < 768
    ${dialog}=    Open Mock Gunny    ${width}    ${height}    by_menu=${phone}
    Click Role Element    button    Chats    exact=${True}    within=${dialog}
    ${list}=    Wait For Role Element    list    Your chats    exact=${True}    within=${dialog}
    RETURN    ${dialog}    ${list}

Chat Items Should Be
    [Arguments]    ${list}    ${count}
    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    listitem    ${NONE}    ${count}    ${list}

Check Chats List And Search
    [Arguments]    ${width}    ${height}
    ${dialog}    ${list}=    Open Mock Chats    ${width}    ${height}
    Chat Items Should Be    ${list}    4
    ${first}=    Wait For Role Element    listitem    within=${list}
    Element Text Should Contain Now    ${first}    How many trucks are available today?
    Node Text Should Be Shown    ${dialog}    Only you can see these. Kept for 1 year after last use.
    # Matches an answer's words, not only titles.
    Fill Role Element    searchbox    Search chats    bumper    within=${dialog}
    Chat Items Should Be    ${list}    1
    Element Text Should Contain Now    ${list}    How many trucks are available today?
    Fill Role Element    searchbox    Search chats    nothing like this    within=${dialog}
    Node Text Should Be Shown    ${dialog}    No chats match "nothing like this".

Check Chat Reopened
    [Arguments]    ${width}    ${height}
    ${dialog}    ${list}=    Open Mock Chats    ${width}    ${height}
    Click Role Element    button    /^How many trucks are available today\\?/    within=${list}
    ${log}=    Wait For Role Element    log    Conversation    exact=${True}    within=${dialog}
    Node Text Should Be Shown    ${log}    Which of those are LVSRs?
    Node Text Should Be Shown    ${log}    /bumper numbers 21, 22, 24, 27 and 30/
    ${n}=    Fetch Count
    Fill Role Element    textbox    Your question    And tomorrow?    within=${dialog}
    Click Role Element    button    Send    exact=${True}    within=${dialog}
    ${sent}=    Wait Until Keyword Succeeds    15s    250ms    First Fetch Since    ${n}    /ai/chat    POST
    ${body}=    Evaluate    json.loads($sent['body'])    modules=json
    Should Be Equal    ${body}[conversationId]    7d2f1c3a-0001-4a5e-9b1d-000000000001
    ${contents}=    Evaluate    [m['content'] for m in $body['messages']]
    List Should Contain Value    ${contents}    Which of those are LVSRs?
    Click Role Element    button    Chats    exact=${True}    within=${dialog}
    ${list}=    Wait For Role Element    list    Your chats    exact=${True}    within=${dialog}
    Verify Role Element Visible    button    /Open now/    within=${list}

Check Chat Delete And Undo
    [Arguments]    ${width}    ${height}
    ${dialog}    ${list}=    Open Mock Chats    ${width}    ${height}
    Click Role Element    button    More for Open missions for Camp Wilson this week    exact=${True}    within=${list}
    Click Role Element    menuitem    Delete    exact=${True}
    Chat Items Should Be    ${list}    3
    Element Text Should Not Contain    ${list}    Open missions for Camp Wilson this week
    Click Role Element    button    Undo    exact=${True}
    Chat Items Should Be    ${list}    4
    Element Text Should Contain Now    ${list}    Open missions for Camp Wilson this week

Check Chats Select Delete
    [Arguments]    ${width}    ${height}
    ${dialog}    ${list}=    Open Mock Chats    ${width}    ${height}
    Click Role Element    button    Select    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    checkbox    ${NONE}    4    ${list}
    ${checked}=    Execute Javascript    return [...arguments[0].querySelectorAll('input[type=checkbox], [role=checkbox]')].filter((b) => b.checked || b.getAttribute('aria-checked') === 'true').length;    ARGUMENTS    ${list}
    Should Be Equal As Integers    ${checked}    0
    ${del}=    Wait For Role Element    button    Delete selected    exact=${True}    within=${dialog}
    Element Should Be Disabled Now    ${del}
    Click Role Element    checkbox    /Open missions for Camp Wilson this week/    within=${list}
    Click Role Element    checkbox    /Distance from Camp Wilson/    within=${list}
    ${del}=    Wait For Role Element    button    Delete 2 selected    exact=${True}    within=${dialog}
    Element Should Be Enabled Now    ${del}
    Click Element    ${del}
    Chat Items Should Be    ${list}    2
    Element Text Should Not Contain    ${list}    Open missions for Camp Wilson this week
    Click Role Element    button    Undo    exact=${True}
    Chat Items Should Be    ${list}    4
    Click Role Element    button    Select    exact=${True}    within=${dialog}
    Click Role Element    checkbox    Select all (4)    exact=${True}    within=${dialog}
    Click Role Element    button    Delete 4 selected    exact=${True}    within=${dialog}
    Node Text Should Be Shown    ${dialog}    /No saved chats yet/

Element Text Should Not Contain
    [Arguments]    ${element}    ${text}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Node Lacks    ${element}    ${text}

# ==============================================================================
# comments-reply
# ==============================================================================
Check Comments Reply
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    IF    ${is_mock}
        Open Fb Page    protected/missions/7001?tab=activity    what=the mission
    ELSE IF    ${is_live}
        Open Fb Page    ${NONE}
        ${id}=    Open First Listed Mission Where    return !!document.querySelector('main');    a page    1
        Go Fb Page    protected/missions/${id}?tab=activity    the mission
    ELSE
        Require Writable Target
        Open Fb Page    ${NONE}
        Goto E2E App    ${LANDING_PATH}
        # A TMR of demo.all's platoon that demo.all's company supports (acknowledged), on a mission of the test's own.
        ${platoon}=    Set Variable    {"id": ${LOCAL_MY_PLATOON_ID}}
        ${tmr}=    Create Local Request    ${LOCAL_TMR_TEMPLATE_ID}    requestingUnit=${platoon}    originatingUnit=${platoon}
        ...    createdByUnit=${platoon}    supportingUnit={"id": ${LOCAL_MY_UNIT_ID}}
        Take Request Steps    ${tmr}    SUBMIT    ACKNOWLEDGE
        ${id}=    Create Local Mission For TMR    ${tmr}
        Go Fb Page    protected/missions/${id}?tab=activity    the mission
    END
    Dismiss Sonner Notifications
    ${comments}=    Wait For Role Element    region    /^Comments \\(\\d+\\)$/    timeout=30
    ${box}=    Wait For Role Element    textbox    /Add a comment/    within=${comments}
    Fb Live Stops Here    Add comment (POST /missions/{id}/comments)
    FOR    ${words}    IN    Gate 3 closes at 2200.    Two trucks are down.    Fuel at 0600.    Brief at 0700.
        Fill Field    ${box}    ${words}
        Click Role Element    button    Add comment    exact=${True}    within=${comments}
        Toast Should Show    Comment added. Every unit on this mission can read it.
        Dismiss Sonner Notifications
        Wait Until Keyword Succeeds    15s    250ms    Comment Text Shown    ${comments}    ${words}
    END
    Dismiss Sonner Notifications
    ${list}=    Wait For Role Element    list    Comments    exact=${True}    within=${comments}
    # The newest three; the oldest waits behind Show all.
    Wait Until Keyword Succeeds    15s    250ms    Comment Texts Should Be    ${list}    Brief at 0700.    Fuel at 0600.    Two trucks are down.
    Click Role Element    button    Show all 4 comments    exact=${True}    within=${comments}
    Wait Until Keyword Succeeds    15s    250ms    Css Count Is    [aria-label="Comments"] [data-testid="comment-text"]    4
    ${first}=    Comment Item With Text    ${list}    Brief at 0700.
    Click Role Element    button    /^Reply to /    within=${first}
    ${form}=    Wait For Role Element    form    /^Reply to /    within=${comments}
    ${reply_box}=    Wait For Role Element    textbox    within=${form}
    Element Should Be Focused    ${reply_box}
    Fill Field    ${reply_box}    Brief moved to 0730.
    Click Role Element    button    Send reply    exact=${True}    within=${form}
    ${first}=    Comment Item With Text    ${list}    Brief at 0700.
    ${replies}=    Wait For Role Element    list    /^Replies to /    within=${first}
    Wait Until Keyword Succeeds    15s    250ms    Comment Texts Should Be    ${replies}    Brief moved to 0730.
    # #1145: a reply has Reply too; the answer goes under the same comment with a quote of the reply it answers.
    Click Role Element    button    /’s reply$/    within=${replies}
    ${answer}=    Wait For Role Element    form    /’s reply$/    within=${comments}
    Node Text Should Be Shown    ${answer}    /^Replying to .+: “Brief moved to 0730\\.”$/
    ${answer_box}=    Wait For Role Element    textbox    within=${answer}
    Fill Field    ${answer_box}    0730 works.
    Click Role Element    button    Send reply    exact=${True}    within=${answer}
    Wait Until Keyword Succeeds    15s    250ms    Comment Texts Should Be    ${replies}    Brief moved to 0730.    0730 works.
    Node Text Should Be Shown    ${replies}    /^Replying to .+: “Brief moved to 0730\\.”$/
    Verify Role Element Visible    region    Comments (4)    exact=${True}
    Audit Serious Or Critical    [aria-label="Comments"]

Comment Text Shown
    [Arguments]    ${comments}    ${words}
    ${hit}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('[data-testid="comment-text"]')].some((e) => e.getClientRects().length > 0 && (e.textContent || '').includes(arguments[1]));
    ...    ARGUMENTS    ${comments}    ${words}
    Should Be True    ${hit}    No comment "${words}" shown.

Comment Texts Should Be
    [Arguments]    ${scope}    @{texts}
    ${now}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('[data-testid="comment-text"]')].filter((e) => e.getClientRects().length > 0 && (arguments[0].getAttribute('aria-label') || '').startsWith('Replies') === !!e.closest('[aria-label^="Replies to"]')).map((e) => e.textContent.trim());
    ...    ARGUMENTS    ${scope}
    Lists Should Be Equal    ${now}    ${texts}

Comment Item With Text
    [Arguments]    ${list}    ${text}
    ${item}=    Execute Javascript
    ...    return [...arguments[0].children].find((li) => [...li.querySelectorAll('[data-testid="comment-text"]')].some((e) => e.textContent.includes(arguments[1]))) || null;
    ...    ARGUMENTS    ${list}    ${text}
    Should Not Be Equal    ${item}    ${None}    No comment "${text}" in the list.
    RETURN    ${item}

Audit Serious Or Critical
    [Documentation]    AxeBuilder (all rules) on ${scope}: no serious or critical finding.
    [Arguments]    ${scope}
    Settle Animations
    ${found}=    Run Keyword And Ignore Error    Run Accessibility Audit    include_selector=${scope}    tags=wcag2a,wcag2aa,wcag21a,wcag21aa,best-practice
    IF    $found[0] == 'FAIL'
        ${bad}=    Evaluate    [l for l in str($found[1]).splitlines() if '[serious]' in l or '[critical]' in l]
        Should Be Empty    ${bad}    Serious or critical axe findings: ${bad}
    END

# ==============================================================================
# feedback-copy-starts
# ==============================================================================
Copied Text
    ${t}=    Execute Javascript    return (window.__copied || []).join('');
    RETURN    ${t}

Check Copy Starts A New Item
    ${is_mock}=    Is Mock Mode
    Open Triage Page    scripts=${CLIPBOARD_STUB_JS}
    IF    ${is_mock}
        ${id}=    Set Variable    101
    ELSE
        ${item}=    Create Local Feedback Item    Copy moves a New item to In progress
        ${id}=    Set Variable    ${item}[id]
        Go Fb Page    ${FB_TRIAGE}?tab=queue
    END
    ${status}=    Wait For Role Element    combobox    Status of #${id}    exact=${True}    timeout=30
    Select Value Should Be    ${status}    new
    Click Role Element    button    /^Copy #${id} /
    Node Text Should Be Shown    ${NONE}    Copied. #${id} moved to In progress
    Select Value Should Be    ${status}    in_progress
    ${copied}=    Copied Text
    Should Contain    ${copied}    \# GLADM feedback item #${id}
    # b69 F6: the text says the status the copy moved it to.
    Should Contain    ${copied}    - Status: In progress
    Should Not Contain    ${copied}    - Status: New
    Click Role Element    button    Undo    exact=${True}
    Node Text Should Be Shown    ${NONE}    \#${id} is New again
    Select Value Should Be    ${status}    new

Check Copy Leaves A Started Item
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    Open Triage Page    scripts=${CLIPBOARD_STUB_JS}
    IF    ${is_mock}
        ${id}=    Set Variable    99
        ${value}=    Set Variable    done
    ELSE IF    ${is_live}
        Go Fb Page    ${FB_TRIAGE}?tab=queue
        ${found}=    Wait Until Keyword Succeeds    30s    1s    First Status Select Past New
        Skip If    $found is None    The live feedback queue's first page has no item past New.
        ${id}=    Set Variable    ${found}[id]
        ${value}=    Set Variable    ${found}[value]
    ELSE
        ${item}=    Create Local Feedback Item    An item past New is only copied    status=done
        ${id}=    Set Variable    ${item}[id]
        ${value}=    Set Variable    done
        Go Fb Page    ${FB_TRIAGE}?tab=queue
    END
    ${status}=    Wait For Role Element    combobox    Status of #${id}    exact=${True}    timeout=30
    Select Value Should Be    ${status}    ${value}
    Click Role Element    button    /^Copy #${id} /
    Node Text Should Be Shown    ${NONE}    Copied #${id}    exact=${True}
    Select Value Should Be    ${status}    ${value}
    ${label}=    Execute Javascript    return arguments[0].selectedOptions[0].textContent.trim();    ARGUMENTS    ${status}
    ${copied}=    Copied Text
    Should Contain    ${copied}    - Status: ${label}
    Fb Writes Should Not Have Been Tried

First Status Select Past New
    [Documentation]    Live: the first row's status box whose value is past New: {id, value}; None when the list has rows
    ...                and none is; fails while the list is still loading.
    ${found}=    Execute Javascript
    ...    const boxes = [...document.querySelectorAll('main select')].filter((s) => /^Status of #\\d+$/.test((s.labels && s.labels[0] ? s.labels[0].textContent : s.getAttribute('aria-label')) || ''));
    ...    if (!boxes.length) return 'loading';
    ...    const s = boxes.find((b) => b.value !== 'new'); if (!s) return null;
    ...    const name = (s.labels && s.labels[0] ? s.labels[0].textContent : s.getAttribute('aria-label'));
    ...    return {id: name.match(/#(\\d+)/)[1], value: s.value};
    Should Not Be Equal    ${found}    loading    The queue has not listed its items yet.
    RETURN    ${found}

# ==============================================================================
# feedback-dialog-keep
# ==============================================================================
Check Feedback Kept Over A Panel
    [Arguments]    ${width}    ${height}
    Open Fb Page    protected/records/equipment    ${width}    ${height}    what=Equipment
    Click Role Element    button    /^Account menu/
    Click Role Element    menuitem    Display settings    exact=${True}
    Verify Role Element Visible    dialog    Display settings    exact=${True}
    # Found by its markup, not its role: while the feedback form is over it, the panel is aria-hidden.
    ${panel}=    Node With Text    [role="dialog"][data-side]    Display settings
    ${panel}=    Execute Javascript    return arguments[0].closest('[role="dialog"][data-side]');    ARGUMENTS    ${panel}
    ${from_panel}=    Node Element    [data-slot="overlay-feedback"]    ${panel}
    Accessible Name Should Be    ${from_panel}    Send feedback
    Click Element    ${from_panel}
    ${form}=    Wait For Role Element    dialog    Send feedback    exact=${True}
    Node Should Be Shown    ${panel}
    # The form is drawn over the panel: its middle near the top is the form (toasts left out).
    ${on_top}=    Execute Javascript
    ...    const el = arguments[0]; const r = el.getBoundingClientRect();
    ...    const hit = document.elementsFromPoint(r.left + r.width / 2, r.top + 40).find((e) => !e.closest('[data-sonner-toaster]'));
    ...    return hit !== undefined && el.contains(hit);
    ...    ARGUMENTS    ${form}
    Should Be True    ${on_top}    The Send feedback form is not drawn over the panel.
    # The screenshot is taken with the panel still open (#1012).
    Click Role Element    checkbox    Include a screenshot of this page    exact=${True}    within=${form}
    Verify Role Element Visible    img    Screenshot of this page    exact=${True}    within=${form}    timeout=20
    Node Should Be Shown    ${panel}
    # With something typed, a click outside does nothing (#1119).
    ${title}=    Wait For Role Element    textbox    Title    exact=${True}    within=${form}
    Fill Field    ${title}    Distances in km
    Mouse Click At Point    5    60
    Node Should Be Shown    ${form}
    Field Value Should Be    ${title}    Distances in km
    # Escape closes the form (only the form), keeps the text, and puts focus back in the panel.
    Press Keys    ${NONE}    ESCAPE
    Verify Role Element Hidden    dialog    Send feedback    exact=${True}
    Node Should Be Shown    ${panel}
    Element Should Be Focused    ${from_panel}
    Node Text Should Be Shown    ${NONE}    Your feedback is kept
    # The next Send feedback starts from it.
    Click Element    ${from_panel}
    ${form}=    Wait For Role Element    dialog    Send feedback    exact=${True}
    ${title}=    Wait For Role Element    textbox    Title    exact=${True}    within=${form}
    Field Value Should Be    ${title}    Distances in km
    Node Text Should Be Shown    ${form}    /feedback you started and didn't send/
    # Cancel asks; Discard clears it.
    Click Role Element    button    Cancel    exact=${True}    within=${form}
    ${confirm}=    Wait For Role Element    alertdialog    Discard this feedback?    exact=${True}
    Click Role Element    button    Discard    exact=${True}    within=${confirm}
    Verify Role Element Hidden    dialog    Send feedback    exact=${True}
    Node Should Be Shown    ${panel}
    Click Element    ${from_panel}
    ${form}=    Wait For Role Element    dialog    Send feedback    exact=${True}
    ${title}=    Wait For Role Element    textbox    Title    exact=${True}    within=${form}
    Field Value Should Be    ${title}    ${EMPTY}
    # Empty, a click outside closes it as before, and the panel stays.
    Mouse Click At Point    5    60
    Verify Role Element Hidden    dialog    Send feedback    exact=${True}
    Node Should Be Shown    ${panel}
    Fb Writes Should Not Have Been Tried

Accessible Name Should Be
    [Arguments]    ${element}    ${expected}    ${timeout}=10s
    Wait Until Keyword Succeeds    ${timeout}    250ms    Accessible Name Is    ${element}    ${expected}

Accessible Name Is
    [Arguments]    ${element}    ${expected}
    ${name}=    Execute Javascript
    ...    const el = arguments[0]; const lb = el.getAttribute('aria-labelledby');
    ...    const t = el.getAttribute('aria-label') || (lb ? lb.split(/\\s+/).map((id) => (document.getElementById(id) || {}).textContent || '').join(' ') : el.textContent) || el.getAttribute('title') || '';
    ...    return t.replace(/\\s+/g, ' ').trim();
    ...    ARGUMENTS    ${element}
    Should Be Equal    ${name}    ${expected}

# ==============================================================================
# feedback-icons-screenshot
# ==============================================================================
Check Triage Icon Sizes
    Open Triage Page    ?tab=queue    touch=${False}
    Wait Until Keyword Succeeds    30s    500ms    Table Has Rows
    ${sizes}=    Execute Javascript
    ...    const t = document.querySelector('main table');
    ...    return [...t.querySelectorAll('td svg')].map((svg) => { const r = svg.getBoundingClientRect(); return [Math.round(r.width), Math.round(r.height)]; });
    ${n}=    Get Length    ${sizes}
    Should Be True    ${n} > 0    The triage list shows no icons.
    ${bad}=    Evaluate    [s for s in $sizes if s != [16, 16]]
    Should Be Empty    ${bad}    Icons not 16 x 16 in the triage list: ${bad}
    Fb Writes Should Not Have Been Tried

Table Has Rows
    ${n}=    Table Rows
    Should Be True    ${n} > 1    The table lists nothing yet.

Check Screenshot Shows Scrolled Part
    Open Triage Page    ?tab=queue    touch=${False}
    Wait Until Keyword Succeeds    30s    500ms    Table Has Rows
    ${main}=    Node Element    main#main-content
    Execute Javascript    ${TALL_PAGE_JS}    ARGUMENTS    ${main}
    Click Role Element    button    Feedback    exact=${True}
    ${dialog}=    Wait For Role Element    dialog    Send feedback    exact=${True}
    Click Role Element    checkbox    Include a screenshot of this page    exact=${True}    within=${dialog}
    ${shot}=    Wait For Role Element    img    Screenshot of this page    exact=${True}    within=${dialog}    timeout=20
    ${colours}=    Execute Async Javascript    ${SHOT_COLOURS_JS}    ARGUMENTS    ${shot}
    Should Be True    ${colours}[red] > 10000    The screenshot has ${colours}[red] red pixels: it does not show the scrolled foot of the page.
    Should Be Equal As Integers    ${colours}[blue]    0    The screenshot shows the top of the page (${colours}[blue] blue pixels).
    # The page is put back as it was.
    ${translate}=    Execute Javascript    return document.querySelector('main#main-content > *').style.translate;
    Should Be Equal    ${translate}    ${EMPTY}
    Close Dialog With Cancel Or Escape    ${dialog}
    Fb Writes Should Not Have Been Tried

# ==============================================================================
# feedback-last-updated-people
# ==============================================================================
Check Last Updated Ignores Bot
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Triage Page    ?tab=queue    ${width}    ${height}    reduced_motion=${True}
    ${main}=    Wait For Role Element    main
    IF    ${is_mock}
        ${row}=    Wait Until Keyword Succeeds    20s    250ms    Row With Button    /^Dark mode: mission tracker/
    ELSE
        Wait Until Keyword Succeeds    30s    500ms    Table Has Rows
        ${row}=    Execute Javascript    return document.querySelectorAll('main table tbody tr')[0];
    END
    Wait Until Keyword Succeeds    10s    250ms    Css Count In Is    ${row}    time    2
    ${times}=    Execute Javascript    return [...arguments[0].querySelectorAll('time')].map((t) => t.getAttribute('datetime'));    ARGUMENTS    ${row}
    Should Not Be Empty    ${times}[0]
    IF    ${is_mock}
        # Sent and Last updated are the same moment: the bot's later note did not move it.
        Should Be Equal    ${times}[1]    ${times}[0]
    ELSE
        Should Not Be Empty    ${times}[1]
        Log    No feedback.bot on this site: the two times of the first row are read; the bot's note is checked in mock mode.
    END
    # Sorting by Last updated still works (the server sorts by the same time, sortField=activityAt).
    ${header}=    Wait For Role Element    columnheader    /Last updated/    within=${main}
    Click Role Element    button    Last updated    exact=${True}    within=${header}
    Location Should Match    sort=updated
    Attribute Should Become    ${header}    aria-sort    descending
    No Side Scroll
    Fb Writes Should Not Have Been Tried

Row With Button
    [Arguments]    ${name}
    ${button}=    Wait For Role Element    button    ${name}    within=main table    timeout=1
    ${row}=    Execute Javascript    return arguments[0].closest('tr');    ARGUMENTS    ${button}
    RETURN    ${row}

Css Count In Is
    [Arguments]    ${scope}    ${css}    ${count}
    ${n}=    Execute Javascript    return arguments[0].querySelectorAll(arguments[1]).length;    ARGUMENTS    ${scope}    ${css}
    Should Be Equal As Integers    ${n}    ${count}

# ==============================================================================
# feedback-overview
# ==============================================================================
Open Overview
    [Arguments]    ${query}=${EMPTY}    ${width}=1440    ${height}=900
    Open Triage Page    ?tab=overview${query}    ${width}    ${height}    touch=${False}
    Wait For Role Element    list    Summary    exact=${True}    timeout=30

Status Cell
    [Documentation]    The status table's button "Show the N items: <status> now"; returns it and N.
    [Arguments]    ${status}
    ${table}=    Wait For Role Element    region    Items by status and type    exact=${True}
    ${cell}=    Wait For Role Element    button    /^Show the \\d+ items?: ${status} now$/    within=${table}
    ${n}=    Execute Javascript    return Number(arguments[0].textContent.trim());    ARGUMENTS    ${cell}
    RETURN    ${cell}    ${n}

Check Overview Numbers Open Items
    ${is_mock}=    Is Mock Mode
    Open Overview
    IF    not ${is_mock}
        ${is_live}=    Is Live Mode
        IF    not ${is_live}
            Create Local Feedback Item    An open item for the Overview's numbers    status=triaged
            Go Fb Page    ${FB_TRIAGE}?tab=overview
        END
    END
    ${tiles}=    Wait For Role Element    list    Summary    exact=${True}    timeout=30
    Verify Role Element Visible    heading    Every status, by type    exact=${True}
    Verify Role Element Visible    heading    Sent and closed    exact=${True}
    Verify Role Element Visible    heading    How old the open items are    exact=${True}
    Node Text Should Be Shown    ${NONE}    /Updated \\d{4}( local \\(\\d{4}Z\\)|Z)\\./
    # Open now: the mocks have one new, one triaged and one in progress item.
    ${open_n}=    Summary Tile Number    Open now
    IF    ${is_mock}    Should Be Equal As Integers    ${open_n}    3
    Skip If    ${open_n} == 0    Nothing is open on this site's feedback (Open now: 0), so its number opens nothing.
    Click Role Element    button    /^Open now: ${open_n}\\./    within=${tiles}
    Location Should Match    tab=queue
    Location Should Match    slice=open
    ${words}=    Items From Overview Text    ${open_n}
    Slice Banner Should Contain    ${words}
    Slice Banner Should Contain    Open now
    ${rows}=    Evaluate    min(${open_n}, 25) + 1
    Table Rows Should Be    ${rows}
    # Back, then a cell of the status table: Won't do now.
    Click Role Element    button    Back to the Overview    exact=${True}    within=[data-slot=feedback-slice]
    Wait For Role Element    list    Summary    exact=${True}
    ${cell}    ${count}=    Status Cell    Won't do
    IF    ${count} == 0
        Log    No Won't do item on this site: the Done cell is used instead.
        ${cell}    ${count}=    Status Cell    Done
    END
    Skip If    ${count} == 0    Neither Won't do nor Done has an item on this site.
    Click Element    ${cell}
    ${rows}=    Evaluate    min(${count}, 25) + 1
    Table Rows Should Be    ${rows}
    ${words}=    Items From Overview Text    ${count}
    Slice Banner Should Contain    ${words}
    # Show all feedback leaves the drill-down: every item again.
    Click Role Element    button    Show all feedback    exact=${True}    within=[data-slot=feedback-slice]
    Wait Until Element Is Not Visible    css:[data-slot=feedback-slice]    timeout=15s
    IF    ${is_mock}
        Table Rows Should Be    6
    ELSE
        ${all}=    Api Call    GET    /feedback?page=0&size=1
        ${total}=    Evaluate    min(int($all['body'].get('total', 0)), 25) + 1
        Table Rows Should Be    ${total}
    END
    Fb Writes Should Not Have Been Tried

Check Overview Counts A Verified Item
    ${is_mock}=    Is Mock Mode
    Open Overview
    IF    ${is_mock}
        ${id}=    Set Variable    99
        ${title}=    Set Variable    Where do I change my unit?
    ELSE
        ${item}=    Create Local Feedback Item    A verified item the Done number counts    status=done
        ${id}=    Set Variable    ${item}[id]
        ${title}=    Set Variable    ${item}[title]
    END
    # The reporter marks it Verified: Active feedback then hides it, but the drill-down still lists it.
    ${verified}=    Api Call    PUT    /feedback/${id}/verified
    Should Be Equal As Integers    ${verified}[status]    200
    Click Role Element    button    Refresh    exact=${True}
    ${cell}    ${done}=    Status Cell    Done
    Should Be True    ${done} > 0
    Click Element    ${cell}
    ${words}=    Items From Overview Text    ${done}
    Slice Banner Should Contain    ${words}
    ${rows}=    Evaluate    min(${done}, 25) + 1
    Table Rows Should Be    ${rows}
    IF    ${done} <= 25
        Verify Role Element Visible    button    ${title}    exact=${True}    within=main table
    END
    # Leaving the drill-down: the views apply again, and Archived lists the verified item.
    Click Role Element    button    Show all feedback    exact=${True}    within=[data-slot=feedback-slice]
    Wait Until Element Is Not Visible    css:[data-slot=feedback-slice]    timeout=15s
    Click Role Element    radio    Archived    exact=${True}
    IF    ${is_mock}
        Table Rows Should Be    2
    END
    Verify Role Element Visible    button    ${title}    exact=${True}    within=main table    timeout=20

Check Overview Remembers Queue
    Open Overview
    Click Role Element    tab    Queue    exact=${True}
    Location Should Match    tab=queue
    Go Fb Page    ${FB_TRIAGE}
    Attribute Should Become    xpath://*[@role='tab' and normalize-space(.)='Queue']    aria-selected    true
    Fb Writes Should Not Have Been Tried

Check Overview Remembers Overview
    Open Triage Page    ?tab=queue    touch=${False}
    Attribute Should Become    xpath://*[@role='tab' and normalize-space(.)='Queue']    aria-selected    true
    Click Role Element    tab    Overview    exact=${True}
    Location Should Match    tab=overview
    Go Fb Page    ${FB_TRIAGE}
    Attribute Should Become    xpath://*[@role='tab' and normalize-space(.)='Overview']    aria-selected    true
    Verify Role Element Visible    list    Summary    exact=${True}    timeout=20
    Fb Writes Should Not Have Been Tried

Check Overview Filter In Url
    Open Overview
    Pick Filter Choices    Type    Bug
    Location Should Match    oType=bug
    Verify Role Element Visible    region    Items by status and type    exact=${True}
    Pick Filter Choices    Type    Bug
    Wait Until Keyword Succeeds    10s    250ms    Location Should Not Match    oType=
    Fb Writes Should Not Have Been Tried

Check Overview Several Choices
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Overview    ${EMPTY}    ${width}    ${height}
    ${tiles}=    Wait For Role Element    list    Summary    exact=${True}
    IF    $TARGET == 'local'
        # An open bug with no priority of the test's own, so Open now counts at least one.
        Create Local Feedback Item    An open bug with no priority for the Overview's filters
        Go Fb Page    ${FB_TRIAGE}?tab=overview${EMPTY}
        ${tiles}=    Wait For Role Element    list    Summary    exact=${True}    timeout=30
    END
    IF    ${is_mock}
        Verify Role Element Visible    button    /^Open now: 3\\./    within=${tiles}
    END
    # Bugs or features, of High priority or none set (mock: #101 and #98; #100 is Medium).
    Pick Filter Choices    Type    Bug    Feature request
    Verify Role Element Visible    button    /^Type Bug, Feature request$/
    Pick Filter Choices    Priority    High    Not set
    Location Should Match    oType=bug(%2C|,)feature
    Location Should Match    oPriority=high(%2C|,)none
    ${open_n}=    Summary Tile Number    Open now
    IF    ${is_mock}    Should Be Equal As Integers    ${open_n}    2
    Skip If    ${open_n} == 0    No open bug or feature request of High or no priority on this site, so Open now opens nothing.
    # The number opens the queue with exactly those items: the lists go with it in the slice's query.
    # The summary is drawn again for the filters: the list found before is gone.
    ${tiles}=    Wait For Role Element    list    Summary    exact=${True}
    Click Role Element    button    /^Open now: ${open_n}\\./    within=${tiles}
    Location Should Match    slice=open
    ${url}=    Get Location
    ${slice}=    Evaluate    urllib.parse.unquote(urllib.parse.parse_qs(urllib.parse.urlparse($url).query).get('sliceQuery', [''])[0])    modules=urllib.parse
    Should Contain    ${slice}    type=bug,feature
    Should Contain    ${slice}    priority=high,none
    ${words}=    Items From Overview Text    ${open_n}
    Slice Banner Should Contain    ${words}
    IF    int($width) >= 768
        ${rows}=    Evaluate    min(${open_n}, 25) + 1
        Table Rows Should Be    ${rows}
    END
    Click Role Element    button    Back to the Overview    exact=${True}    within=[data-slot=feedback-slice]
    Verify Role Element Visible    button    /^Priority High, Not set$/
    Fb Writes Should Not Have Been Tried

Assignee Names
    [Documentation]    The Assignee filter's named people (not Not assigned), from its menu.
    ${trigger}=    Wait For Role Element    button    /^Assignee /
    Click Element    ${trigger}
    Wait For Role Element    menuitemcheckbox
    ${names}=    Get Role Elements Text    menuitemcheckbox
    Press Keys    ${NONE}    ESCAPE
    Attribute Should Become    ${trigger}    aria-expanded    false
    ${names}=    Evaluate    [n.strip() for n in $names if n.strip() and n.strip() != 'Not assigned']
    RETURN    ${names}

Check Overview Assignees And Clear
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Overview    &oType=bug,feature&oPriority=high,none    ${width}    ${height}
    ${tiles}=    Wait For Role Element    list    Summary    exact=${True}
    IF    $TARGET == 'local'
        # An open bug with no priority of the test's own, so Open now counts at least one.
        Create Local Feedback Item    An open bug with no priority for the Overview's filters
        Go Fb Page    ${FB_TRIAGE}?tab=overview&oType=bug,feature&oPriority=high,none
        ${tiles}=    Wait For Role Element    list    Summary    exact=${True}    timeout=30
    END
    Verify Role Element Visible    button    /^Type Bug, Feature request$/
    Verify Role Element Visible    button    /^Priority High, Not set$/
    ${before}=    Summary Tile Number    Open now
    IF    ${is_mock}    Should Be Equal As Integers    ${before}    2
    # Assignee takes several people too (mock: Not assigned is one open item; Not assigned or SSgt Ortiz is none).
    Pick Filter Choices    Assignee    Not assigned
    Location Should Match    oAssignee=
    ${unassigned}=    Summary Tile Number    Open now
    IF    ${is_mock}
        Should Be Equal As Integers    ${unassigned}    1
        Pick Filter Choices    Assignee    Not assigned    SSgt Jo Ortiz
        Node Text Should Be Shown    ${NONE}    No feedback matches these filters
    ELSE
        Should Be True    ${unassigned} <= ${before}    Not assigned (${unassigned}) counts more than every assignee (${before}).
        # Not assigned off, a named person on instead: on this site's data that usually matches nothing.
        ${people}=    Assignee Names
        IF    $people
            Pick Filter Choices    Assignee    Not assigned    ${people}[0]
        END
    END
    # Clear filters (the empty state's) turns every Overview filter off.
    ${empty}=    Run Keyword And Return Status    Node Text Should Be Shown    ${NONE}    No feedback matches these filters    timeout=5s
    IF    ${empty} or ${is_mock}
        Click Role Element    button    Clear filters    exact=${True}
    ELSE
        Log    The assignee filters still match items here, so the empty state's Clear filters is not offered; the filters are taken off by the address instead.    WARN
        Go Fb Page    ${FB_TRIAGE}?tab=overview
    END
    ${after}=    Summary Tile Number    Open now
    IF    ${is_mock}    Should Be Equal As Integers    ${after}    3
    Should Be True    ${after} >= ${before}
    Wait Until Keyword Succeeds    10s    250ms    Location Should Not Match    oType=|oPriority=|oAssignee=
    Verify Role Element Visible    button    /^Type All types$/
    Fb Writes Should Not Have Been Tried

# ==============================================================================
# feedback-refs
# ==============================================================================
Check Report This From Testing
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    IF    $TARGET == 'local'
        # No test round is open on the local stack: one of the test's own gives demo.tester the J01 guide. The tester
        # signs in first, so a fresh database lists it among the testers (in a parallel run, the slot's own copy).
        Open Fb Page    ${NONE}    1440    900    login=${FB_TESTER_LOGIN}    touch=${False}
        Close E2E Browser
        Open Fb Page    ${LANDING_PATH}
        Open Local Test Round For Tester    J01-tmr-submit-approve    ${FB_TESTER_LOGIN}${LOCAL_ACCOUNT_SUFFIX}
        Close E2E Browser
    END
    Open Fb Page    ${NONE}    ${width}    ${height}    login=${FB_TESTER_LOGIN}    extra_roles=["TESTER"]    touch=${False}
    Go Fb Page    protected/testing    Help › Testing
    ${guides}=    Run Keyword And Return Status    Wait Until Page Contains Element    css:[data-slot="testing-guide"]    timeout=30s
    Skip If    not ${is_mock} and not ${guides}    Help › Testing lists no guide for this account (it needs the Tester role).
    ${j01}=    Node With Text    [data-slot="testing-guide"]    J01
    ${j01}=    Execute Javascript    return arguments[0].closest('[data-slot="testing-guide"]');    ARGUMENTS    ${j01}
    Click Element    ${j01}
    Verify Role Element Visible    heading    /J01/    level=1    timeout=30
    ${s1}=    Node Element    [data-slot="testing-step"][data-step="step-1"]
    Fb Live Stops Here    answering a step (the testing guide saves each answer, PUT /testing/...)
    Click Role Element    radio    Matches    exact=${True}    within=${s1}
    Wait Until Keyword Succeeds    10s    250ms    Role Count Should Be    button    Report this    0    ${s1}
    # Feedback #1192: a step that matches offers Send a suggestion instead.
    Verify Role Element Visible    button    Send a suggestion    exact=${True}    within=${s1}
    # The next step answered on its own (the real J01 starts some steps with sub-steps, which take their answers).
    ${s2}=    Execute Javascript
    ...    const s1 = arguments[0];
    ...    return [...document.querySelectorAll('[data-slot="testing-step"]')].find((s) => s !== s1 && !s1.contains(s)
    ...      && !s.querySelector('[data-slot="testing-step"]') && [...s.querySelectorAll('[role=radio],input[type=radio]')].length > 0) || null;
    ...    ARGUMENTS    ${s1}
    Should Not Be Equal    ${s2}    ${None}    No second step with answers of its own in the guide.
    ${step_key}=    Get Element Attribute    ${s2}    data-step
    ${step_n}=    Evaluate    $step_key.removeprefix('step-')
    Click Role Element    radio    Doesn't match    exact=${True}    within=${s2}
    ${note}=    Labelled Control    ${s2}    What is different or unclear?
    Fill Field    ${note}    The button says Send, not Submit.
    Node Text Should Be    [data-slot="testing-save"]    Saved    within=${s2}
    ${report}=    Wait For Role Element    button    Report this    exact=${True}    within=${s2}
    Fb Checks    main
    # 1b. A requirement answered Not met offers Report this, linked to the requirement.
    ${req}=    Node Element    [data-slot="testing-requirement"]
    Click Role Element    radio    Not met    exact=${True}    within=${req}
    Click Role Element    button    Report this    exact=${True}    within=${req}
    ${dialog}=    Node Element    [data-feedback-dialog]
    ${title}=    Labelled Control    ${dialog}    Title
    Field Value Should Match    ${title}    ^R\\d+ \\(Not met\\):
    ${req_title}=    Get Value    ${title}
    ${req_id}=    Evaluate    $req_title.split(' ')[0]
    IF    ${is_mock}    Should Be Equal    ${req_id}    R001
    Node Should Contain    [data-slot="feedback-refs"]    ${req_id}    within=${dialog}
    Click Role Element    button    Cancel    exact=${True}    within=${dialog}
    Wait Until Keyword Succeeds    10s    250ms    Css Count Is    [data-feedback-dialog]    0
    # 2. Send feedback opens filled in: the title, the note, Linked to J01 · step 2 · R002.
    # The guide's sticky step picker can cover a button near the top (768): centre it first.
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${report}
    Click Element    ${report}
    ${dialog}=    Node Element    [data-feedback-dialog]
    ${title}=    Labelled Control    ${dialog}    Title
    IF    ${is_mock}
        Field Value Should Be    ${title}    J01 step 2 (Doesn't match): Fill in the move
    ELSE
        Field Value Should Match    ${title}    ^J01 step ${step_n} \\(Doesn't match\\):
    END
    ${step_title}=    Get Value    ${title}
    ${description}=    Labelled Control    ${dialog}    Description
    Field Value Should Match    ${description}    The button says Send, not Submit\\.
    ${linked}=    Node Element    [data-slot="feedback-refs"]    ${dialog}
    Node Should Contain    ${linked}    From guide
    Node Should Contain    ${linked}    J01 · step ${step_n}
    IF    ${is_mock}    Node Should Contain    ${linked}    R002
    Fb Checks    [data-feedback-dialog]
    # 3. Send: the item carries the refs. Local: titled as a test item first (it is closed after the test).
    ${sent_title}=    Set Variable    ${step_title}
    IF    not ${is_mock}
        ${sent_title}=    Set Variable    ${FB_TEST_MARK} ${step_title}
        Fill Field    ${title}    ${sent_title}
    END
    ${n}=    Fetch Count
    Click Role Element    button    Send feedback    exact=${True}    within=${dialog}
    ${sent}=    Wait Until Keyword Succeeds    20s    250ms    First Fetch Since    ${n}    /feedback$    POST
    ${body}=    Evaluate    json.loads($sent['body'])    modules=json
    Should Be Equal    ${body}[type]    bug
    Should Be Equal    ${body}[guideKey]    J01-tmr-submit-approve
    Should Be Equal    ${body}[stepId]    ${step_key}
    IF    ${is_mock}
        ${want}=    Create List    R002
        Lists Should Be Equal    ${body}[requirementIds]    ${want}
    END
    Wait Until Keyword Succeeds    15s    250ms    Css Count Is    [data-feedback-dialog]    0
    IF    not ${is_mock}    Remember Sent Feedback    ${sent_title}
    # 4. My feedback (from the "sent" message): "From guide J01 · step 2 · R002" (mock), the step a link to the manual.
    ${mine}=    Get Webelements    xpath://button[normalize-space(.)='My feedback']
    Click Element    ${mine}[-1]
    Verify Role Element Visible    heading    My feedback    exact=${True}    level=1    timeout=20
    Click Role Element    button    /J01 step ${step_n} /    within=main
    ${line}=    Node Element    main [data-slot="feedback-refs"]
    Node Should Contain    ${line}    J01 · step ${step_n}
    ${link}=    Wait For Role Element    link    /J01 · step ${step_n}\\b/    within=${line}
    Attribute Should Match    ${link}    href    docs/journeys/J01-tmr-submit-approve/index\\.html#${step_key}$
    Fb Checks    main

Remember Sent Feedback
    [Documentation]    Local: the item the test sent from the page (found by its title on GET /feedback/mine) is closed by
    ...                the teardown.
    [Arguments]    ${title}
    ${r}=    Api Call    GET    /feedback/mine?page=0&size=100
    ${ids}=    Evaluate    [i['id'] for i in rows if i.get('title') == title and i.get('status') not in ('wont_do', 'done')]
    ...    namespace=${{ {'rows': ($r['body'] or {}).get('results', []), 'title': $title} }}
    ${items}=    Get Variable Value    ${FB_LOCAL_ITEMS}    ${{ [] }}
    FOR    ${id}    IN    @{ids}
        Append To List    ${items}    ${id}
    END
    Set Test Variable    ${FB_LOCAL_ITEMS}    ${items}
    Set Test Variable    ${FB_ITEMS_NEED_MANAGER}    ${True}

Only This Answer Unseen
    [Documentation]    Local: the reporter opens (GET) every other answered item it has not opened yet, so the pop-up counts
    ...                only item ${id} (another run's answer would make it "2 of your reports were answered", See answers).
    [Arguments]    ${id}
    ${r}=    Api Call    GET    /feedback/mine/answers
    Should Be Equal As Integers    ${r}[status]    200
    FOR    ${other}    IN    @{r}[body][ids]
        IF    ${other} != ${id}    Api Call    GET    /feedback/${other}
    END

Check Answered Reports
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}
        Open Fb Page    ${NONE}    ${width}    ${height}    touch=${False}    seeds=localStorage.setItem('gladm.mock.feedbackAnswers', '1');
        ${title}=    Set Variable    Where do I change my unit?
        ${id}=    Set Variable    99
    ELSE
        # Local: demo.feedbackmanager's own question, answered (Done) with What's new 2026-10-27-603; the answered-report
        # check is not stubbed (ambient=False) and the once-per-session mark is cleared.
        Open Fb Page    ${LANDING_PATH}    login=${FB_MANAGER_LOGIN}
        ${item}=    Create Local Feedback Item    Where do I change my unit?    type=question
        ${id}=    Set Variable    ${item}[id]
        ${title}=    Set Variable    ${item}[title]
        Answer As Responder    ${id}    To change your unit, open your account menu and choose Change unit.    done    2026-10-27-603
        Open Fb Page    ${LANDING_PATH}    ${width}    ${height}    login=${FB_MANAGER_LOGIN}    touch=${False}    ambient=${False}
        Only This Answer Unseen    ${id}
        Execute Javascript    Object.keys(sessionStorage).filter((k) => k.startsWith('gladm.feedback.answersPrompt')).forEach((k) => sessionStorage.removeItem(k));
    END
    # 1. GLADM opens: after a moment, the pop-up.
    Go Fb Page    protected/today
    ${prompt}=    Wait Until Keyword Succeeds    15s    250ms    Node Now    [data-slot="feedback-answers-prompt"]
    Node Should Be Shown    ${prompt}
    IF    ${is_mock}
        Verify Role Element Visible    heading    1 of your reports was answered    exact=${True}    within=${prompt}
    ELSE
        Verify Role Element Visible    heading    /^\\d+ of your reports (was|were) answered$/    within=${prompt}
    END
    Fb Checks    [data-slot="feedback-answers-prompt"]
    # 2. See the answer: My feedback with that report open, the answer first, then See what changed.
    Click Role Element    button    See the answer    exact=${True}    within=${prompt}
    Verify Role Element Visible    heading    My feedback    exact=${True}    level=1    timeout=20
    Location Should Match    feedback/mine\\?id=${id}
    ${first}=    Node Element    main li
    Node Should Contain    ${first}    ${title}
    ${answer}=    Node Element    [data-slot="feedback-answer-note"]
    Node Should Contain    ${answer}    choose Change unit
    ${changed}=    Node Element    [data-slot="feedback-what-changed"]    ${answer}
    Verify Role Element Visible    heading    See what changed    exact=${True}    within=${changed}
    Node Should Contain    ${changed}    Changing your unit shows the new unit straight away
    Node Should Contain    ${changed}    Why it helps
    Node Should Contain    ${changed}    Try it
    Verify Role Element Visible    link    Open the guide    exact=${True}    within=${changed}
    Node Should Not Contain    ${first}    New answer
    Fb Checks    main
    # 3. The bell has the notice in plain words.
    Click Role Element    button    /^Notifications/
    Node Text Should Be Shown    ${NONE}    Your feedback '${title}' was answered: it's done
    Press Keys    ${NONE}    ESCAPE
    # 4. Show me goes straight to the page the change is on.
    Click Role Element    link    /Show me: Changing your unit/    within=${changed}
    Location Should Match    protected/today\\?account=change-unit
    # 5. Once per session: going on in GLADM never brings the pop-up back.
    Go Fb Page    protected/today
    Sleep    3s
    Css Count Should Be    [data-slot="feedback-answers-prompt"]    0

# ==============================================================================
# feedback-sent-by
# ==============================================================================
Check Sent By Filter
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Triage Page    ?tab=queue    ${width}    ${height}    touch=${False}
    IF    ${is_mock}
        Verify Role Element Visible    button    Capacity board shows 0 trucks for Tuesday    exact=${True}    within=main table
        Table Rows Should Be    6
        ${typed}=    Set Variable    kim
        ${name}=    Set Variable    Cpl Sam Kim
        ${count}=    Set Variable    3
        ${sender_id}=    Set Variable    57
        ${all_rows}=    Set Variable    6
    ELSE
        Wait Until Keyword Succeeds    30s    500ms    Table Has Rows
        # Of the senders on the queue's first page, the one with the fewest items (so the filter narrows the list
        # and their name is on a row to click).
        ${people}=    Api Call    GET    /feedback/submitters
        Should Be Equal As Integers    ${people}[status]    200
        ${page}=    Api Call    GET    /feedback?page=0&size=25&order=desc
        Should Be Equal As Integers    ${page}[status]    200
        ${shown}=    Evaluate    {i['submittedById'] for i in $page['body'].get('results', [])}
        ${on_page}=    Evaluate    sorted([p for p in people if p['id'] in shown], key=lambda p: (p['count'], p['name']))
        ...    namespace=${{ {'people': $people['body'], 'shown': $shown} }}
        Skip If    not $on_page    No one has sent feedback on this site.
        ${pick}=    Set Variable    ${on_page}[0]
        ${name}=    Set Variable    ${pick}[name]
        ${count}=    Set Variable    ${pick}[count]
        ${sender_id}=    Set Variable    ${pick}[id]
        ${typed}=    Evaluate    $name[-4:].lower()
        ${all_rows}=    Evaluate    min(int($page['body'].get('total', 0)), 25) + 1
        Table Rows Should Be    ${all_rows}
    END
    ${rows}=    Evaluate    min(int(${count}), 25) + 1
    ${sent_by}=    Wait For Role Element    combobox    Sent by    exact=${True}
    Click Element    ${sent_by}
    Fill Field    ${sent_by}    ${typed}
    ${listbox}=    Wait For Role Element    listbox    timeout=20
    ${person}=    Wait For Role Element    option    /${name}/    within=${listbox}    timeout=20
    ${n_words}=    Set Variable If    int(${count}) == 1    item    items
    Element Text Should Contain Now    ${person}    ${count} ${n_words}
    Click Element    ${person}
    Table Rows Should Be    ${rows}
    Location Should Match    sentBy=${sender_id}
    # A reload keeps it.
    Reload Page
    Wait For App Shell
    ${sent_by}=    Wait For Role Element    combobox    Sent by    exact=${True}    timeout=20
    Field Value Should Be    ${sent_by}    ${name}
    Table Rows Should Be    ${rows}    timeout=30s
    # Empty the box: everyone's again. Then a sender's name on a row filters to theirs.
    Fill Field    ${sent_by}    ${EMPTY}
    Table Rows Should Be    ${all_rows}    timeout=30s
    Verify Role Element Visible    option    /${name}/    within=[role="listbox"]    timeout=20
    ${on_row}=    Wait For Role Element    button    Show everything ${name} sent    exact=${True}    within=main table    timeout=20
    Click Element    ${on_row}
    Location Should Match    sentBy=${sender_id}
    Table Rows Should Be    ${rows}
    ${sent_by}=    Wait For Role Element    combobox    Sent by    exact=${True}
    Field Value Should Be    ${sent_by}    ${name}
    Fb Writes Should Not Have Been Tried

# ==============================================================================
# feedback-whats-new
# ==============================================================================
Check Linked Change Filter
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    ${title}=    Set Variable    Where do I change my unit?
    IF    not ${is_mock} and not ${is_live}
        # Filed by demo.all: demo.feedbackmanager files most of the suite's items, up to GLADM's 20 an hour each.
        Open Fb Page    ${LANDING_PATH}
        ${item}=    Create Local Feedback Item    Where do I change my unit? (linked change)    type=question
        ${title}=    Set Variable    ${item}[title]
        Answer As Responder    ${item}[id]    To change your unit, choose Change unit in the account menu.    done    2026-10-27-603
    END
    Open Triage Page    ?tab=queue    ${width}    ${height}    touch=${False}
    Wait Until Keyword Succeeds    30s    500ms    Table Has Rows
    ${linked}=    Wait For Role Element    combobox    Linked change    exact=${True}
    Choose Option Value    ${linked}    yes
    Location Should Match    linked=yes
    IF    ${is_mock}
        Table Rows Should Be    2
    ELSE
        Wait Until Keyword Succeeds    20s    500ms    Location Should Match    linked=yes
        Sleep    1s
        ${rows}=    Table Rows
        Skip If    ${is_live} and ${rows} < 2    No live feedback item is linked to a What's new entry.
    END
    ${line}=    Node Element    main table [data-slot="feedback-answered-by"]
    IF    ${is_live}
        Node Should Contain    ${line}    Answered by: What's new
        ${title}=    Execute Javascript    return arguments[0].closest('tr').querySelector('td button').textContent.trim();    ARGUMENTS    ${line}
        ${entry}=    Execute Javascript    return arguments[0].querySelector('a') ? arguments[0].querySelector('a').textContent.trim() : '';    ARGUMENTS    ${line}
    ELSE
        ${row}=    Row With Button    ${title}
        ${line}=    Node Element    [data-slot="feedback-answered-by"]    ${row}
        Node Should Contain    ${line}    Answered by: What's new Changing your unit shows the new unit straight away
        ${entry}=    Set Variable    Changing your unit shows the new unit straight away
    END
    Run Accessibility Audit    include_selector=main
    Document Should Not Scroll Sideways
    # The item says it too, with a link to the entry on What's new.
    Click Role Element    button    ${title}    exact=${True}    within=main table
    ${sheet}=    Node Element    [data-slot="feedback-detail"]    timeout=20s
    ${answered_by}=    Node Element    [data-slot="feedback-answered-by"]    ${sheet}
    Node Should Contain    ${answered_by}    Answered by:
    ${link}=    Wait For Role Element    link    ${entry}    exact=${True}    within=${answered_by}
    Attribute Should Match    ${link}    href    whats-new#release-
    IF    not ${is_live}    Attribute Should Match    ${link}    href    whats-new#release-2026-10-27-603
    Press Keys    ${NONE}    ESCAPE
    # No linked change: the others.
    ${linked}=    Wait For Role Element    combobox    Linked change    exact=${True}
    Choose Option Value    ${linked}    no
    Location Should Match    linked=no
    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    button    ${title}    0    main table
    Fb Writes Should Not Have Been Tried

# ==============================================================================
# feedback-works-as-designed
# ==============================================================================
Check Works As Designed
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Triage Page    ?tab=queue    ${width}    ${height}
    IF    ${is_mock}
        ${id}=    Set Variable    100
        ${title}=    Set Variable    Let me copy last week’s TMR
    ELSE
        ${item}=    Create Local Feedback Item    Let me copy last week’s TMR    type=feature    status=triaged
        ${id}=    Set Variable    ${item}[id]
        ${title}=    Set Variable    ${item}[title]
    END
    # The app first, then the item's link (a reload would reset the mock's items).
    Go In App    protected/admin/feedback?id=${id}
    ${panel}=    Wait For Role Element    dialog    /#${id}\\b/    timeout=20
    ${status}=    Wait For Role Element    combobox    Status    exact=${True}    within=${panel}
    Select Value Should Be    ${status}    triaged
    Choose Option Value    ${status}    works_as_designed
    ${resolve}=    Wait For Role Element    dialog    Resolved – works as designed    exact=${True}
    Click Role Element    button    Resolve and send the answer    exact=${True}    within=${resolve}
    Node Text Should Be Shown    ${resolve}    Tell the reporter why it works this way.
    Fill Role Element    textbox    Why it works this way    ${WAD_ANSWER}    within=${resolve}
    Click Role Element    button    Resolve and send the answer    exact=${True}    within=${resolve}
    Verify Role Element Hidden    dialog    Resolved – works as designed    exact=${True}
    Select Value Should Be    ${status}    works_as_designed
    Node Text Should Be Shown    ${panel}    ${WAD_ANSWER}
    Press Keys    ${NONE}    ESCAPE
    Element Should Be Gone Within    ${panel}
    # Design review: the item with the answer, the reporter's roles and unit; nothing sideways.
    Click Role Element    radio    Design review    exact=${True}
    ${row}=    Wait Until Keyword Succeeds    20s    250ms    Node With Text Now    [data-slot="design-review-row"]    ${title}
    ${row}=    Execute Javascript    return arguments[0].closest('[data-slot="design-review-row"]') || arguments[0];    ARGUMENTS    ${row}
    Node Text Should Be Shown    ${row}    ${WAD_ANSWER}
    IF    ${is_mock}
        Node Text Should Be Shown    ${row}    GENERALUSER, DISPATCHER, UNITSUPERVISOR
        Node Text Should Be Shown    ${row}    1st TSB
    ELSE
        # Who sent it (the roles the reporter held when sending are what the item recorded, or "Not recorded").
        Node Text Should Be Shown    ${row}    ${FB_MANAGER_LOGIN}
    END
    Document Should Not Scroll Sideways
    ${excel}=    Wait For Role Element    button    Download for the meeting (Excel)    exact=${True}
    Capture Next Download
    Click Element    ${excel}
    ${file}=    Get Captured Download
    Should Match Regexp    ${file}[name]    ^gladm-design-review-\\d{4}-\\d{2}-\\d{2}T\\d{4}Z\\.xlsx$
    IF    ${is_mock}
        Node Text Should Be Shown    ${NONE}    Downloaded 1 item for the design review
    ELSE
        Node Text Should Be Shown    ${NONE}    /^Downloaded \\d+ items? for the design review/
    END
    # The reporter (the same login) reads why, first.
    ${title_re}=    Evaluate    re.escape($title)    modules=re
    Go In App    protected/feedback/mine
    Click Role Element    button    /${title_re}/    within=main
    ${note}=    Wait For Role Element    region    Resolved – works as designed    exact=${True}
    Verify Role Element Visible    heading    This works as designed    exact=${True}    within=${note}
    Node Text Should Be Shown    ${note}    ${WAD_ANSWER}
    ${mine}=    Wait For Role Element    button    /${title_re}/    within=main
    Element Text Should Contain Now    ${mine}    Resolved – works as designed
    # The meeting changes the design: Reopen puts it back in the work queue.
    Go In App    protected/admin/feedback
    Click Role Element    radio    Design review    exact=${True}
    ${row}=    Wait Until Keyword Succeeds    20s    250ms    Node With Text Now    [data-slot="design-review-row"]    ${title}
    ${row}=    Execute Javascript    return arguments[0].closest('[data-slot="design-review-row"]') || arguments[0];    ARGUMENTS    ${row}
    Click Role Element    button    Reopen    exact=${True}    within=${row}
    ${confirm}=    Wait For Role Element    alertdialog    Reopen #${id} to change the design?    exact=${True}
    ${move}=    Wait For Role Element    combobox    Move it to    exact=${True}    within=${confirm}
    Choose Option Value    ${move}    in_progress
    Click Role Element    button    Reopen    exact=${True}    within=${confirm}
    IF    ${is_mock}
        Node Text Should Be Shown    ${NONE}    Nothing waiting for a design review
    ELSE
        Wait Until Keyword Succeeds    15s    250ms    Css Text Count Is    [data-slot="design-review-row"]    ${title}    0
    END
    Click Role Element    radio    Active feedback    exact=${True}
    ${s}=    Wait For Role Element    combobox    Status of #${id}    exact=${True}    timeout=20
    Select Value Should Be    ${s}    in_progress

Css Text Count Is
    [Arguments]    ${css}    ${text}    ${count}
    ${n}=    Execute Javascript
    ...    return [...document.querySelectorAll(arguments[0])].filter((e) => (e.textContent || '').includes(arguments[1])).length;
    ...    ARGUMENTS    ${css}    ${text}
    Should Be Equal As Integers    ${n}    ${count}

# ==============================================================================
# feedback-wp77
# ==============================================================================
Check Activity Log Refreshed And Person
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Fb Page    protected/units/activityLogs    ${width}    ${height}    what=the Activity Log
    Node Text Should Be Shown    ${NONE}    /^Refreshed \\d{4}Z$/    timeout=30s
    Visible Text Count Should Be    ${NONE}    ^Updated \\d{4}Z$    0
    ${person}=    Wait For Role Element    combobox    Person    exact=${True}
    ${typed}=    Set Variable If    ${is_mock}    supervisor    demo
    ${want}=    Set Variable If    ${is_mock}    demo\\.supervisor    demo\\.
    IF    not ${is_mock} and $TARGET != 'local'
        # Live: the first letters of a person the log lists.
        ${typed}=    Set Variable    a
        ${want}=    Set Variable    .
    END
    Fill Field    ${person}    ${typed}
    ${option}=    Wait For Role Element    option    /${want}/    timeout=20
    ${value}=    Execute Javascript    return arguments[0].textContent.trim();    ARGUMENTS    ${option}
    Click Element    ${option}
    Location Should Match    user=
    IF    ${is_mock}    Location Should Match    user=demo\\.supervisor
    Fb Writes Should Not Have Been Tried

Check Watch Entry Back And Routine Mark
    [Arguments]    ${width}    ${height}
    Open Fb Page    protected/watchlog/create    ${width}    ${height}    what=the watch log
    ${back}=    Wait For Role Element    link    24-hour watch log    exact=${True}    timeout=20
    ${box}=    Element Box    ${back}
    Should Be True    ${box}[height] >= 44    The way back is ${box}[height]px tall (under 44).
    # Add a Routine entry (the default priority), then look at its mark on the log.
    ${form}=    Wait For Role Element    form    Add to the log    exact=${True}
    ${is_mock}=    Is Mock Mode
    ${stamp}=    Evaluate    __import__('time').strftime('%H%M%S')
    ${subject}=    Set Variable If    ${is_mock}    Routine check WP77    E2E test WP-12 routine check ${stamp}
    Fill Role Element    textbox    /Subject/    ${subject}    within=${form}
    Fb Live Stops Here    Add to the log (POST /units/{id}/watchlogs)
    IF    not ${is_mock}    Remember Local Watch Entry    ${subject}
    Click Role Element    button    Add to the log    exact=${True}    within=${form}
    Location Should Match    /protected/watchlog/view$
    ${card}=    Wait For Role Element    article    ${subject}    exact=${True}    timeout=30
    ${pill}=    Node With Text    ${card}    Routine    exact=${True}
    ${pill}=    Execute Javascript    return arguments[0].parentElement;    ARGUMENTS    ${pill}
    Css Count In Is    ${pill}    svg.lucide-routine-square    1
    Css Count In Is    ${pill}    svg.lucide-info    0

Check Watch Entry Back Link
    [Arguments]    ${width}    ${height}
    Open Fb Page    protected/watchlog/create    ${width}    ${height}    what=the watch log
    Click Role Element    link    24-hour watch log    exact=${True}    timeout=20
    Location Should Match    /protected/watchlog/view$
    Fb Writes Should Not Have Been Tried

Check Secondary Button Hover
    Open Fb Page    protected/watchlog/view    1440    900    theme=dark    what=the watch log    touch=${False}
    ${button}=    Wait For Role Element    button    Refresh    exact=${True}    timeout=20
    Page Hovers Like A Mouse
    Mouse Move To Point    0    0
    ${before}=    Button Look    ${button}
    ${box}=    Element Box    ${button}
    Mouse Move To Point    ${{ $box["x"] + $box["width"] / 2 }}    ${{ $box["y"] + $box["height"] / 2 }}
    Wait Until Keyword Succeeds    5s    100ms    Button Background Changed    ${button}    ${before}[bg]
    ${after}=    Button Look    ${button}
    Should Not Be Equal    ${after}[border]    ${before}[border]
    Should Be Equal    ${after}[cursor]    pointer
    Fb Writes Should Not Have Been Tried

Button Look
    [Arguments]    ${button}
    ${look}=    Execute Javascript
    ...    const s = getComputedStyle(arguments[0]); return {bg: s.backgroundColor, border: s.borderColor, cursor: s.cursor};
    ...    ARGUMENTS    ${button}
    RETURN    ${look}

Button Background Changed
    [Arguments]    ${button}    ${before}
    ${look}=    Button Look    ${button}
    Should Not Be Equal    ${look}[bg]    ${before}

# ==============================================================================
# gunny-explain
# ==============================================================================
Explain In Place
    [Documentation]    explain(): presses the Explain button by name in ${scope} and returns its answer panel once answered.
    [Arguments]    ${scope}    ${name}
    ${button}=    Wait For Role Element    button    ${name}    within=${scope}    timeout=30
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${button}
    Click Element    ${button}
    Attribute Should Become    ${button}    aria-expanded    true
    ${answer}=    Node Element    [data-slot="gunny-explain-panel"]    timeout=30s
    Node Should Be Shown    [data-slot="gunny-explain-answer"]    within=${answer}    timeout=30s
    RETURN    ${answer}

Ask Gunny More
    [Arguments]    ${answer}    ${question}
    Click Role Element    button    Ask Gunny more    exact=${True}    within=${answer}
    ${dialog}=    Wait For Role Element    dialog    Gunny    exact=${True}
    Node Text Should Be Shown    ${dialog}    ${question}
    Click Role Element    button    /^Close/    within=${dialog}

Check Explain Future Ops Approval
    [Arguments]    ${width}    ${height}
    ${config}=    Set Variable    (function () { let config; Object.defineProperty(window, 'GLADM_CONFIG', { configurable: true, get: () => config, set: (v) => { config = Object.assign({}, v, { apps: { fops: { external: true } } }); } }); })();
    ${seed}=    Set Variable    ${PLANNER_SEED} localStorage.setItem('gladm.mock.futureOps.actor', 'LCpl Diaz'); ${config}
    Open Fb Page    protected/future-ops?scenario=test-task-force    ${width}    ${height}    touch=${False}    seeds=${seed}
    ${panel}=    Node Element    [data-slot="fops-side-panel"]    timeout=60s
    Node Attribute Should Be    ${panel}    data-step    gunny
    Plan Tools Open
    Click Role Element    button    Start a new plan    exact=${True}    within=[data-slot="fops-plan-bar"]
    ${dialog}=    Wait For Role Element    dialog    New plan    exact=${True}
    Fill Role Element    textbox    Name    E2E explain    exact=${True}    within=${dialog}
    Click Role Element    button    Start the plan    exact=${True}    within=${dialog}
    Node Text Should Be Shown    ${NONE}    Saved as E2E explain
    Plan Tools Close
    ${steps}=    Node Element    [data-slot="fops-step-bar"]
    IF    int($width) < 1024
        ${phase}=    Labelled Control    ${steps}    Phase    exact=${True}
        Choose Option Value    ${phase}    1
        ${step}=    Labelled Control    ${steps}    Step    exact=${True}
        Choose Option Value    ${step}    supplies
    ELSE
        Click Node    button[data-phase="1"]    ${steps}
        Click Node    button[data-step="supplies"]    ${steps}
    END
    ${where}=    Node Element    [data-slot="fops-where"]    ${panel}
    Node Attribute Should Be    ${where}    data-gate-n    1
    ${answer}=    Explain In Place    ${where}    /^Why is it waiting\\?: Approval 1 of 6/
    Node Should Contain    ${answer}    Approval 1 waits for a second person.
    Node Should Contain    ${answer}    Based on: the plan's six approvals
    No Side Scroll
    Ask Gunny More    ${answer}    /^Explain this: Approval 1 of 6/

Plan Tools Open
    [Documentation]    planTools(): the plan bar's tools (a More menu on a narrow plan bar) open.
    ${more}=    Count Role Elements    button    /^Plan tools|^More/    within=[data-slot="fops-plan-bar"]
    IF    ${more} > 0
        ${start}=    Count Role Elements    button    Start a new plan    exact=${True}
        IF    ${start} == 0    Click Role Element    button    /^Plan tools|^More/    within=[data-slot="fops-plan-bar"]
    END

Plan Tools Close
    Run Keyword And Ignore Error    Press Keys    ${NONE}    ESCAPE

Check Explain War Reserve
    [Arguments]    ${width}    ${height}
    Open Fb Page    ${WR_PRACTICE}/requirements    ${width}    ${height}    touch=${False}
    ${how}=    Explain In Place    \#classes    /^How\\?: How Class I rations is worked out/
    Node Should Contain    ${how}    How Class I rations is worked out.
    Node Should Contain    ${how}    These figures are practice (invented).
    Node Should Contain    ${how}    WRMR (war reserve):
    No Side Scroll
    Ask Gunny More    ${how}    /^Explain this: How Class I rations is worked out/
    Go Fb Page    ${WR_PRACTICE}/sourcing
    ${why}=    Explain In Place    \#cover    /^Why\\?: Shortfall – no stock: /
    Node Should Contain    ${why}    is short.
    Node Should Contain    ${why}    No stock:
    Node Should Contain    ${why}    These figures are practice (invented).
    No Side Scroll

# ==============================================================================
# gunny-files
# ==============================================================================
Check Gunny Files
    [Arguments]    ${width}    ${height}
    ${dialog}=    Open Mock Gunny    ${width}    ${height}
    ${dir}=    Set Variable    ${OUTPUT DIR}${/}wp12-files${/}${TEST NAME}
    Create Directory    ${dir}
    Create File    ${dir}${/}OPORD-03-26-practice.txt    OPERATION ORDER 03-26 (PRACTICE)\nUNCLASSIFIED\n1. SITUATION.\n2. MISSION.\n
    Create File    ${dir}${/}plan.txt    SECRET//NOFORN\nOPORD 9\n
    ${n}=    Fetch Count
    ${input}=    Node Element    [data-slot="assistant-file-input"]    ${dialog}
    Choose File    ${input}    ${dir}${/}OPORD-03-26-practice.txt
    ${sent}=    Wait Until Keyword Succeeds    15s    250ms    First Fetch Since    ${n}    /files$    POST
    ${chat_id}=    Evaluate    re.search(r'/ai/conversations/([^/]+)/files$', $sent['url']).group(1)    modules=re
    ${chips}=    Wait For Role Element    list    Files Gunny can read in this chat    exact=${True}    within=${dialog}
    Node Text Should Be Shown    ${chips}    OPORD-03-26-practice.txt
    Element Text Should Contain Now    ${chips}    UNCLASSIFIED
    ${n}=    Fetch Count
    Ask Gunny    ${dialog}    What is the mission?
    ${asked}=    Wait Until Keyword Succeeds    15s    250ms    First Fetch Since    ${n}    /ai/chat    POST
    ${body}=    Evaluate    json.loads($asked['body'])    modules=json
    Should Be Equal    ${body}[conversationId]    ${chat_id}
    ${input}=    Node Element    [data-slot="assistant-file-input"]    ${dialog}
    Choose File    ${input}    ${dir}${/}plan.txt
    Node Should Contain    [data-slot="assistant-file-error"]    This file is marked SECRET.    within=${dialog}
    Click Role Element    button    Remove OPORD-03-26-practice.txt from this chat    exact=${True}    within=${dialog}
    Node Text Should Be Shown    ${dialog}    /Gunny no longer reads it/
    Click Role Element    button    Undo    exact=${True}    within=${dialog}
    Node Text Should Be Shown    ${chips}    OPORD-03-26-practice.txt
    No Side Scroll

# ==============================================================================
# gunny-guide
# ==============================================================================
Check What Gunny Can Do
    Open Fb Page    protected/help/gunny    gunny_tour_seen=${False}    what=What Gunny can do
    Verify Role Element Visible    heading    What Gunny can do    exact=${True}    level=1    timeout=20
    ${is_mock}=    Is Mock Mode
    ${status}=    Run Keyword If    not ${is_mock}    Gunny Status
    IF    not ${is_mock} and ($status is None or not $status.get('available'))
        # Gunny off (the local stack): the page says so in the off words, with no list and no Try it.
        Node Text Should Be Shown    ${NONE}    Gunny isn't available to you
        Role Count Should Be    region    How Gunny keeps you safe    0    ${NONE}
        Role Count Should Be    button    /^Try it/    0    ${NONE}
        Run Accessibility Audit
        Fb Writes Should Not Have Been Tried
        Pass Execution    Gunny is off here (GET /ai/status: ${status}): the off page was checked; the list needs Gunny on.
    END
    Verify Role Element Visible    region    How Gunny keeps you safe    exact=${True}
    Verify Role Element Visible    region    Requests    exact=${True}
    Node Text Should Be Shown    ${NONE}    Asks you to Confirm
    Run Accessibility Audit
    Fb Writes Should Not Have Been Tried

Gunny Must Be On Here
    [Documentation]    Live: skips unless GET /ai/status says Gunny answers for the account. Local: Gunny is off.
    [Arguments]    ${what}
    ${is_mock}=    Is Mock Mode
    IF    ${is_mock}    RETURN
    IF    $TARGET == 'local'    Skip    ${GUNNY_LOCAL_OFF} ${what} cannot be checked here.
    ${status}=    Gunny Status
    ${on}=    Evaluate    $status is not None and bool($status.get('available'))
    Skip If    not ${on}    Gunny is not on for the live account (GET /ai/status), so ${what} cannot be checked.

Check Try It Fills The Question
    Open Fb Page    protected/help/gunny    gunny_tour_seen=${False}    what=What Gunny can do
    Gunny Must Be On Here    ${GUNNY_TRY_REASON}
    Click Role Element    button    Try it: How do I submit a TMR?    exact=${True}    timeout=20
    ${panel}=    Wait For Role Element    dialog    Gunny    exact=${True}
    ${box}=    Wait For Role Element    textbox    Your question    exact=${True}    within=${panel}
    Field Value Should Be    ${box}    How do I submit a TMR?
    Element Should Be Focused    ${box}
    Css Count Should Be    [data-slot="assistant-question"]    0
    Fb Writes Should Not Have Been Tried

Check Gunny Tour
    [Arguments]    ${width}    ${height}
    Open Fb Page    ${LANDING_PATH}    ${width}    ${height}    gunny_tour_seen=${False}
    Gunny Must Be On Here    ${GUNNY_TOUR_REASON}
    ${is_mock}=    Is Mock Mode
    IF    not ${is_mock}
        # The tour is offered once per person on this browser: its key for the signed-in account is cleared first.
        Execute Javascript    Object.keys(localStorage).filter((k) => k.startsWith('gladm.gunnyTour.seen')).forEach((k) => localStorage.removeItem(k));
        Go Fb Page    ${LANDING_PATH}
    END
    IF    int($width) < 768
        Click Role Element    button    /^Account menu/
        Click Role Element    menuitem    Gunny (AI assistant)    exact=${True}
    ELSE
        Click Role Element    button    Gunny (AI assistant)    exact=${True}
    END
    ${panel}=    Wait For Role Element    dialog    Gunny    exact=${True}
    Node Text Should Be Shown    ${panel}    Step 1 of 4
    ${heading}=    Wait For Role Element    heading    Ask in plain words    exact=${True}    within=${panel}
    Element Should Be Focused    ${heading}
    Click Role Element    button    Next    exact=${True}    within=${panel}
    Verify Role Element Visible    heading    Try one for your job    exact=${True}    within=${panel}
    Click Role Element    button    Skip tour    exact=${True}    within=${panel}
    ${box}=    Wait For Role Element    textbox    Your question    exact=${True}    within=${panel}
    Element Should Be Focused    ${box}
    ${seen}=    Execute Javascript    return Object.keys(localStorage).some((k) => k.startsWith('gladm.gunnyTour.seen') && localStorage.getItem(k) !== null);
    Should Be True    ${seen}    Skipping the tour did not remember it.
    Fb Writes Should Not Have Been Tried

# ==============================================================================
# gunny-off
# ==============================================================================
Open Wr Gunny Dock
    ${top}=    Node Element    [data-slot="wr-topbar"]    timeout=30s
    Click Role Element    button    Gunny    exact=${True}    within=${top}
    ${dock}=    Wait For Role Element    dialog    Gunny    exact=${True}    timeout=20
    RETURN    ${dock}

Header Should Be On One Line
    [Documentation]    The header's "AI assistant" sits on one line inside the panel, level with the title.
    [Arguments]    ${dock}
    ${m}=    Execute Javascript
    ...    const dock = arguments[0]; const header = dock.querySelector('[data-slot="wr-gunny-header"]'); if (!header) return null;
    ...    const leaf = (re) => [...header.querySelectorAll('*')].find((e) => re.test((e.textContent || '').trim()) && ![...e.children].some((c) => re.test((c.textContent || '').trim())));
    ...    const title = leaf(/^Gunny$/); const sub = leaf(/^AI assistant$/); if (!title || !sub) return null;
    ...    const b = (e) => e.getBoundingClientRect(); const d = b(dock), h = b(header), t = b(title), s = b(sub);
    ...    return {dy: d.y, hy: h.y, hb: h.y + h.height, th: t.height, sy: s.y, sb: s.y + s.height, sh: s.height, ws: getComputedStyle(sub).whiteSpace};
    ...    ARGUMENTS    ${dock}
    Should Not Be Equal    ${m}    ${None}    Gunny's panel has no header with "Gunny" and "AI assistant".
    Should Be True    ${m}[hy] >= ${m}[dy]    The header starts above the panel.
    Should Be True    ${m}[sy] >= ${m}[hy]
    Should Be True    ${m}[sb] <= ${m}[hb]
    Should Be True    ${m}[sh] <= ${m}[th] + 2    "AI assistant" wraps (${m}[sh]px tall, the title ${m}[th]px).
    Should Be Equal    ${m}[ws]    nowrap

Open Gunny Off Page
    [Arguments]    ${path}    ${width}    ${height}    ${off}
    ${seed}=    Set Variable    ${PLANNER_SEED}
    IF    $off is None
        ${seed}=    Set Variable    ${seed} localStorage.removeItem('gladm.mock.gunnyOff');
    ELSE
        ${seed}=    Set Variable    ${seed} localStorage.setItem('gladm.mock.gunnyOff', '${off}');
    END
    Open Fb Page    ${NONE}    ${width}    ${height}    touch=${False}    theme=light    seeds=${seed}
    Go War Reserve    ${path}

Check Gunny Off For Role
    [Arguments]    ${width}    ${height}
    Open Gunny Off Page    ${WR_PRACTICE}/requirements    ${width}    ${height}    role
    Node Should Be Shown    \#classes    timeout=30s
    ${dock}=    Open Wr Gunny Dock
    Node Text Should Be Shown    ${dock}    ${GUNNY_ROLE_LINE}    exact=${True}
    Visible Text Count Should Be    ${dock}    ^${GUNNY_ROLE_LINE}$    1
    Visible Text Count Should Be    ${dock}    switched on for this site|Admin ›|for your roles    0
    Node Text Should Be Shown    ${dock}    /^Practice example \\(not a real answer\\)/
    Header Should Be On One Line    ${dock}
    Run Accessibility Audit    include_selector=[data-slot="wr-gunny"]
    Press Keys    ${NONE}    ESCAPE
    Verify Role Element Hidden    dialog    Gunny    exact=${True}
    Css Count Should Be    [data-slot="gunny-explain"]    0
    Visible Text Count Should Be    ${NONE}    can't explain this for you    0
    No Side Scroll
    Run Accessibility Audit    include_selector=main
    Go War Reserve    ${WR_PRACTICE}/sourcing
    Node Should Be Shown    \#cover    timeout=30s
    Css Count Should Be    [data-slot="gunny-explain"]    0
    Role Count Should Be    button    /^Why\\?/    0    \#cover

Check Gunny Off For Site
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    Open Gunny Off Page    ${WR_PRACTICE}/sourcing    ${width}    ${height}    site
    IF    ${is_live}
        ${status}=    Gunny Status
        ${site_off}=    Evaluate    $status is None or $status.get('setUp') is False or (not $status.get('available') and $status.get('reason') not in ('ROLE_NOT_ALLOWED', 'UNIT_NOT_ALLOWED'))
        Skip If    not ${site_off}    Gunny is not off for the whole live site (GET /ai/status: ${status}).
    END
    Node Should Be Shown    \#cover    timeout=30s
    ${dock}=    Open Wr Gunny Dock
    Node Text Should Be Shown    ${dock}    ${GUNNY_SITE_LINE}    exact=${True}
    Css Count Should Be    [data-slot="gunny-explain"]    0
    Fb Writes Should Not Have Been Tried

Check Gunny On Answers
    [Arguments]    ${width}    ${height}
    Open Gunny Off Page    ${WR_PRACTICE}/sourcing    ${width}    ${height}    ${NONE}
    ${why}=    Wait For Role Element    button    /^Why\\?: Shortfall – no stock: /    within=\#cover    timeout=30
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${why}
    Click Element    ${why}
    Node Should Be Shown    [data-slot="gunny-explain-answer"]    timeout=30s
    ${dock}=    Open Wr Gunny Dock
    Visible Text Count Should Be    ${dock}    ^${GUNNY_ROLE_LINE}$    0
    Visible Text Count Should Be    ${dock}    ^${GUNNY_SITE_LINE}$    0
    Header Should Be On One Line    ${dock}
    Run Accessibility Audit    include_selector=[data-slot="wr-gunny"]

# ==============================================================================
# help-capabilities
# ==============================================================================
Check Capabilities Page
    ${is_mock}=    Is Mock Mode
    # Local: a login without System Support, as the mock user (the data browser is then words, not a link).
    Open Fb Page    ${CAPABILITIES}    login=${LOCAL_GENERAL_USER_LOGIN}    what=What GLADM does
    Verify Role Element Visible    heading    What GLADM does    exact=${True}    level=1    timeout=20
    ${line}=    Main Text Matching    ^\\d+ areas live today · \\d+ things? partly there · \\d+ to come \\(
    ${areas_n}=    Evaluate    int(re.match(r'(\\d+) areas', $line).group(1))    modules=re
    IF    ${is_mock}    Should Match Regexp    ${line}    ^15 areas live today · 2 things partly there · 82 to come \\(
    Node Text Should Be Shown    ${NONE}    /plans, not commitments/
    Css Count Should Be    [data-slot=capability-area]    ${areas_n}
    Node Attribute Should Be    [data-slot=capability-area]    data-featured    true
    ${first}=    Node Element    [data-slot=capability-area]
    ${h2}=    Wait For Role Element    heading    level=2    within=${first}
    Element Text Should Become    ${h2}    AI planning and decision support
    Node Text Should Be Shown    ${first}    AI    exact=${True}
    ${reports}=    Wait For Role Element    region    Reports, data and integration    exact=${True}
    Node Text Should Be Shown    ${reports}    Data browser, with every look recorded
    IF    ${is_mock} or $TARGET == 'local'
        Role Count Should Be    link    /Data browser/    0    ${reports}
    ELSE
        Log    Live: the account's roles decide whether the data browser is a link; not checked.
    END
    No Side Scroll
    Run Accessibility Audit
    Fb Writes Should Not Have Been Tried

Check Capabilities Future Ops And War Reserve
    Open Fb Page    ${CAPABILITIES}    what=What GLADM does
    ${c2}=    Wait For Role Element    region    Logistics command and control    exact=${True}    timeout=20
    Node Text Should Be Shown    ${c2}    /^War-game the COAs/
    Wait Until Keyword Succeeds    10s    250ms    Css Count In Is    ${c2}    [data-slot=capability-today][data-partly=true]    1
    ${decide}=    Node Element    [data-slot=capability-today][data-partly=true]    ${c2}
    Node Text Should Be Shown    ${decide}    Partly    exact=${True}
    Node Text Should Be Shown    ${decide}    /^Not there yet: the staff ranking the COAs/
    ${guide}=    Wait For Role Element    link    Guide: Future ops    exact=${True}    within=${decide}
    Attribute Should Match    ${guide}    href    docs/journeys/J71-future-ops/index\\.html$
    Attribute Should Become    ${guide}    target    _blank
    ${supply}=    Wait For Role Element    region    Supply and sustainment    exact=${True}
    ${wr}=    Node Element    [data-slot=capability-today][data-partly=true]    ${supply}
    Node Text Should Be Shown    ${wr}    /^Not there yet: practice data only/
    ${wr_guide}=    Wait For Role Element    link    Guide: War Reserve    exact=${True}    within=${wr}
    Attribute Should Match    ${wr_guide}    href    J73-war-reserve
    # Explain this is listed today in the AI area, with the Gunny guide.
    ${ai}=    Wait For Role Element    region    AI planning and decision support    exact=${True}
    ${explain}=    Today Item Starting    ${ai}    Explain this
    ${g}=    Wait For Role Element    link    Guide: Using Gunny    exact=${True}    within=${explain}
    Attribute Should Match    ${g}    href    J30-using-gunny
    # The data feeds and imports guides are links for everyone; the feed connectors have one too.
    ${reports}=    Wait For Role Element    region    Reports, data and integration    exact=${True}
    ${connectors}=    Today Item Starting    ${reports}    Data feed connectors
    ${g}=    Wait For Role Element    link    Guide: Data feeds    exact=${True}    within=${connectors}
    Attribute Should Match    ${g}    href    J27-data-feeds
    Role Count Should Be    link    Guide: Data feeds    2    ${reports}
    ${g}=    Wait For Role Element    link    Guide: Imports    exact=${True}    within=${reports}
    Attribute Should Match    ${g}    href    J17-admin-feeds-imports-feedback
    Execute Javascript    arguments[0].scrollIntoView({block: 'nearest'});    ARGUMENTS    ${guide}
    No Side Scroll
    Fb Writes Should Not Have Been Tried

Today Item Starting
    [Arguments]    ${scope}    ${text}
    ${items}=    Execute Javascript
    ...    return [...arguments[0].querySelectorAll('[data-slot=capability-today]')].filter((e) => (e.textContent || '').replace(/\\s+/g, ' ').trim().startsWith(arguments[1]));
    ...    ARGUMENTS    ${scope}    ${text}
    ${n}=    Get Length    ${items}
    Should Be Equal As Integers    ${n}    1    ${n} items start "${text}" (one expected).
    RETURN    ${items}[0]

Check Capabilities Jump And Link
    [Arguments]    ${width}    ${height}
    Open Fb Page    ${CAPABILITIES}    ${width}    ${height}    what=What GLADM does
    IF    int($width) < 768
        ${picker}=    Wait For Role Element    combobox    Jump to an area    exact=${True}    timeout=20
        Choose Option Label    ${picker}    Watch and safety
    ELSE
        Click Role Element    button    Watch and safety    exact=${True}    timeout=20
    END
    ${h}=    Wait For Role Element    heading    Watch and safety    exact=${True}    level=2
    Element Should Be Focused    ${h}
    ${region}=    Wait For Role Element    region    Capacity and readiness    exact=${True}
    ${link}=    Wait For Role Element    link    /Capacity board/    within=${region}
    Execute Javascript    arguments[0].scrollIntoView({block: 'center'});    ARGUMENTS    ${link}
    Click Element    ${link}
    Wait Until Keyword Succeeds    20s    250ms    Location Should Not Match    /help/capabilities
    Verify Role Element Visible    heading    level=1    timeout=30
    Fb Writes Should Not Have Been Tried

Check Capabilities Phone Picker
    Open Fb Page    ${CAPABILITIES}    390    844    what=What GLADM does
    ${picker}=    Wait For Role Element    combobox    Jump to an area    exact=${True}    timeout=20
    Verify Role Element Hidden    navigation    Areas on this page    exact=${True}
    Field Value Should Be    ${picker}    capability-ai-title
    ${region}=    Wait For Role Element    region    Capacity and readiness    exact=${True}
    ${h}=    Wait For Role Element    heading    level=2    within=${region}
    Execute Javascript    arguments[0].scrollIntoView({block: 'start'});    ARGUMENTS    ${h}
    Wait Until Keyword Succeeds    10s    250ms    Element Should Be In Viewport    ${picker}    the picker    ${False}
    Checked Option Text Should Match    ${picker}    ^Capacity and readiness$
    # Picked by hand: the heading lands below the sticky picker, not under it.
    Choose Option Label    ${picker}    Watch and safety
    ${heading}=    Wait For Role Element    heading    Watch and safety    exact=${True}    level=2
    Element Should Be Focused    ${heading}
    Sleep    0.5s
    ${pb}=    Element Bottom Of    ${picker}
    ${hb}=    Element Box    ${heading}
    Should Be True    ${hb}[y] >= ${pb}    The heading (at ${hb}[y]px) is under the picker (to ${pb}px).
    Checked Option Text Should Match    ${picker}    ^Watch and safety$
    # The last area never reaches the top at the foot of the page: picked by hand, it still shows as picked.
    Choose Option Label    ${picker}    Security, access and deployment
    ${last}=    Wait For Role Element    heading    Security, access and deployment    exact=${True}    level=2
    Element Should Be Focused    ${last}
    Execute Javascript    document.querySelector('main').scrollBy(0, -40);
    Checked Option Text Should Match    ${picker}    ^Security, access and deployment$
    Fb Writes Should Not Have Been Tried

Check Palette Finds Capabilities
    Open Fb Page    ${LANDING_PATH}
    Open Command Palette With Button
    ${palette}=    Wait For Role Element    dialog    Search
    Fill Role Element    combobox    ${NONE}    roadmap    within=${palette}
    Click Role Element    option    /What GLADM does/    within=${palette}    timeout=20
    Location Should Match    /protected/help/capabilities$
    Fb Writes Should Not Have Been Tried

Check Menu Lists Capabilities
    [Arguments]    ${width}    ${height}
    Open Fb Page    ${LANDING_PATH}    ${width}    ${height}
    IF    int($width) < 768
        Click Role Element    button    More    exact=${True}    within=nav[aria-label="Main"]
        Verify Role Element Visible    dialog    Menu    exact=${True}
        Click Role Element    link    What GLADM does    exact=${True}    within=[data-slot=nav-sheet]
    ELSE
        Click Role Element    button    /^Account menu/
        ${menu}=    Wait For Role Element    menu
        ${items}=    Get Role Elements Text    menuitem    within=${menu}
        ${at}=    Evaluate    [t.strip() for t in $items].index("What's new")
        ${next}=    Evaluate    $items[${at} + 1].strip()
        Should Be Equal    ${next}    What GLADM does
        Click Role Element    menuitem    What GLADM does    exact=${True}
    END
    Location Should Match    /protected/help/capabilities$
    Fb Writes Should Not Have Been Tried

Check Capabilities Do Not Shift
    Open Fb Page    ${NONE}    scripts=${CLS_JS}
    Go Fb Page    ${CAPABILITIES}    What GLADM does
    Wait Until Keyword Succeeds    20s    250ms    Css Has Some    [data-slot=capability-area]
    Sleep    1s
    ${before}=    Execute Javascript    return window.__cls;
    Sleep    1.5s
    ${after}=    Execute Javascript    return window.__cls;
    Should Be True    ${after} - ${before} < 0.001    The page shifted by ${after} - ${before} after it was drawn.

Css Has Some
    [Arguments]    ${css}
    ${n}=    Get Element Count    css:${css}
    Should Be True    ${n} > 0

# ==============================================================================
# help-glossary
# ==============================================================================
Glossary Entry
    [Arguments]    ${id}
    RETURN    [data-slot=glossary-entry][data-term="${id}"]

Check Glossary Page
    [Arguments]    ${width}    ${height}
    Open Fb Page    ${GLOSSARY}    ${width}    ${height}    what=the Glossary
    Verify Role Element Visible    heading    Glossary    exact=${True}    level=1    timeout=20
    Node Text Should Be Shown    ${NONE}    /^\\d{3} terms$/
    # Letters: wrapped buttons from 768 px; on a phone a picker (feedback #1233).
    IF    int($width) < 768
        Verify Role Element Visible    combobox    Jump to a letter    exact=${True}
        Verify Role Element Hidden    navigation    Jump to a letter    exact=${True}
    ELSE
        Verify Role Element Visible    navigation    Jump to a letter    exact=${True}
        Verify Role Element Hidden    combobox    Jump to a letter    exact=${True}
    END
    No Side Scroll
    Run Accessibility Audit
    Fill Role Element    searchbox    Search the glossary    7-ton
    Node Attribute Should Be    [data-slot=glossary-entry]    data-term    MTVR
    Node Text Should Be Shown    ${NONE}    /terms? found$/
    Fb Writes Should Not Have Been Tried

Check Glossary Phone Picker
    Open Fb Page    ${GLOSSARY}    390    844    what=the Glossary
    ${picker}=    Wait For Role Element    combobox    Jump to a letter    exact=${True}    timeout=20
    Choose Option Value    ${picker}    glossary-letter-M
    ${m}=    Wait For Role Element    heading    M    exact=${True}    level=2
    Element Should Be Focused    ${m}
    Element Should Be In Viewport    ${picker}    the picker    ${False}
    Sleep    0.5s
    ${pb}=    Element Bottom Of    ${picker}
    ${hb}=    Element Box    ${m}
    Should Be True    ${hb}[y] >= ${pb}    The heading (at ${hb}[y]px) is under the picker (to ${pb}px).
    Checked Option Text Should Match    ${picker}    ^M \\(
    ${t}=    Wait For Role Element    heading    T    exact=${True}    level=2
    Execute Javascript    arguments[0].scrollIntoView({block: 'start'});    ARGUMENTS    ${t}
    Checked Option Text Should Match    ${picker}    ^T \\(
    # A search hides the letters; clearing it brings the picker back, still following the list.
    Fill Role Element    searchbox    Search the glossary    convoy
    Verify Role Element Hidden    combobox    Jump to a letter    exact=${True}
    ${search}=    Wait For Role Element    searchbox    Search the glossary
    Fill Field    ${search}    ${EMPTY}
    ${d}=    Wait For Role Element    heading    D    exact=${True}    level=2
    Execute Javascript    arguments[0].scrollIntoView({block: 'start'});    ARGUMENTS    ${d}
    ${picker}=    Wait For Role Element    combobox    Jump to a letter    exact=${True}
    Checked Option Text Should Match    ${picker}    ^D \\(
    Fb Writes Should Not Have Been Tried

Check Glossary Starter Term
    Open Fb Page    ${GLOSSARY}    what=the Glossary
    Click Role Element    link    TMR    exact=${True}    within=[data-slot=glossary-starters]    timeout=20
    ${tmr}=    Glossary Entry    TMR
    Node Attribute Should Be    ${tmr}    data-target    true
    ${h3}=    Wait For Role Element    heading    level=3    within=${tmr}
    Element Should Be Focused    ${h3}
    Location Should Match    \#term-tmr$
    Click Role Element    link    Show me where: Requests    exact=${True}    within=${tmr}
    Location Should Match    /protected/requests/?$
    Fb Writes Should Not Have Been Tried

Check Palette What Is A TMR
    Open Fb Page    ${LANDING_PATH}
    Open Command Palette With Button
    ${palette}=    Wait For Role Element    dialog    Search
    Fill Role Element    combobox    ${NONE}    what is a TMR    within=${palette}
    ${first}=    Wait For Role Element    option    within=${palette}    timeout=20
    Element Text Should Contain Now    ${first}    TMR: Transportation Movement Request
    Element Text Should Contain Now    ${first}    A request to move cargo or passengers by truck
    Press Keys    ${NONE}    RETURN
    Location Should Match    /protected/help/glossary\#term-tmr$
    ${tmr}=    Glossary Entry    TMR
    Node Attribute Should Be    ${tmr}    data-target    true
    Fb Writes Should Not Have Been Tried

Check Palette Finds Glossary
    Open Fb Page    ${LANDING_PATH}
    Open Command Palette With Button
    ${palette}=    Wait For Role Element    dialog    Search
    Fill Role Element    combobox    ${NONE}    acronyms    within=${palette}
    Click Role Element    option    /^Glossary/    within=${palette}    timeout=20
    Location Should Match    /protected/help/glossary$
    Fb Writes Should Not Have Been Tried

Check Menu Lists Glossary
    [Arguments]    ${width}    ${height}
    Open Fb Page    ${LANDING_PATH}    ${width}    ${height}
    IF    int($width) < 768
        Click Role Element    button    More    exact=${True}    within=nav[aria-label="Main"]
        Verify Role Element Visible    dialog    Menu    exact=${True}
        Click Role Element    link    Glossary    exact=${True}    within=[data-slot=nav-sheet]
    ELSE
        Click Role Element    button    /^Account menu/
        Click Role Element    menuitem    Glossary    exact=${True}
    END
    Location Should Match    /protected/help/glossary$
    Fb Writes Should Not Have Been Tried

Check Requests Term Tip
    Open Fb Page    protected/requests?type=GTR    what=Requests
    Click Role Element    button    /^GTRs: convoy or bus request/    timeout=20
    ${tip}=    Wait For Role Element    dialog    /^GTRs: convoy or bus request/
    Element Text Should Contain Now    ${tip}    A request for road transport on a set route
    Click Role Element    link    GTR in the glossary    exact=${True}    within=${tip}
    Location Should Match    /protected/help/glossary\#term-gtr$
    ${gtr}=    Glossary Entry    GTR
    Node Attribute Should Be    ${gtr}    data-target    true
    Fb Writes Should Not Have Been Tried

# ==============================================================================
# my-feedback-find-verify-edit
# ==============================================================================
Mine Item Button
    [Documentation]    The My feedback item's button by its title (getByRole('heading', {name}).getByRole('button') when
    ...                ${in_heading}).
    [Arguments]    ${title}    ${in_heading}=${False}
    IF    ${in_heading}
        ${h}=    Wait For Role Element    heading    /${title}/    within=main
        ${b}=    Wait For Role Element    button    within=${h}
        RETURN    ${b}
    END
    ${b}=    Wait For Role Element    button    /${title}/    within=main
    RETURN    ${b}

Mine Item Shown
    [Arguments]    ${title}    ${shown}=${True}    ${timeout}=15
    IF    ${shown}
        Verify Role Element Visible    button    /${title}/    within=main    timeout=${timeout}
    ELSE
        Wait Until Keyword Succeeds    ${timeout}    250ms    Role Count Should Be    button    /${title}/    0    main
    END

Check My Feedback Find Verify Edit
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    ${is_live}=    Is Live Mode
    IF    ${is_mock}
        Open Fb Page    ${FB_MINE}    ${width}    ${height}    theme=light    what=My feedback
        ${tmr_t}=    Set Variable    Let me copy last week’s TMR
        ${unit_t}=    Set Variable    Where do I change my unit\\?
        ${tmr_id}=    Set Variable    100
        ${unit_id}=    Set Variable    99
        ${word}=    Set Variable    unit
    ELSE IF    ${is_live}
        Open Fb Page    ${FB_MINE}    ${width}    ${height}    theme=light    what=My feedback
        Check My Feedback Filters On Live
        RETURN
    ELSE
        # demo.feedbackmanager is the reporter of two items of the test's own (a Triaged feature from Requests, a Done
        # question) and may triage, as the mock user.
        Open Fb Page    ${LANDING_PATH}    ${width}    ${height}    login=${FB_MANAGER_LOGIN}    theme=light
        ${stamp}=    Evaluate    __import__('time').strftime('%H%M%S')
        ${a}=    Create Local Feedback Item    Let me copy last week’s TMR ${stamp}    type=feature    status=triaged    page_url=/protected/requests
        ${b}=    Create Local Feedback Item    Where do I change my unit zq${stamp}?    type=question    status=done    page_url=/protected/today
        ${tmr_t}=    Evaluate    re.escape($a['title'])    modules=re
        ${unit_t}=    Evaluate    re.escape($b['title'])    modules=re
        ${tmr_id}=    Set Variable    ${a}[id]
        ${unit_id}=    Set Variable    ${b}[id]
        ${word}=    Set Variable    zq${stamp}
        Go Fb Page    ${FB_MINE}    My feedback
    END
    # #748: the area each item came from.
    ${tmr}=    Mine Item Button    ${tmr_t}    ${True}
    Element Text Should Contain Now    ${tmr}    Requests ›
    # #795: search by words, by number, then filters and sort.
    ${filters}=    Node Element    [data-slot="feedback-mine-filters"]
    ${box}=    Wait For Role Element    searchbox    Search    exact=${True}    within=${filters}
    Fill Field    ${box}    ${word}
    Press Keys    ${box}    RETURN
    Mine Item Shown    ${tmr_t}    ${False}
    Mine Item Shown    ${unit_t}
    Fb Checks
    Fill Field    ${box}    \#${tmr_id}
    Press Keys    ${box}    RETURN
    Mine Item Shown    ${tmr_t}
    Mine Item Shown    ${unit_t}    ${False}
    Click Role Element    button    Clear search    exact=${True}    within=${filters}
    ${status}=    Wait For Role Element    combobox    Status    exact=${True}    within=${filters}
    Choose Option Value    ${status}    done
    Mine Item Shown    ${tmr_t}    ${False}
    ${type}=    Wait For Role Element    combobox    Type    exact=${True}    within=${filters}
    Choose Option Value    ${type}    bug
    Node Text Should Be Shown    ${NONE}    None of your feedback matches these filters
    Click Role Element    button    Clear search and filters    exact=${True}
    Mine Item Shown    ${tmr_t}
    ${sort}=    Wait For Role Element    combobox    Sort    exact=${True}    within=${filters}
    Choose Option Value    ${sort}    reply
    ${tmr}=    Mine Item Button    ${tmr_t}
    # Sorted by reply, each row says when the last reply was (the test's own item has none yet: "no reply yet").
    ${reply_words}=    Set Variable If    ${is_mock}    last reply    no reply yet
    Element Text Should Contain Now    ${tmr}    ${reply_words}
    # #794: Verified, works for me on the Done item: its own section at the bottom; Undo takes it back.
    ${unit}=    Mine Item Button    ${unit_t}
    Click Element    ${unit}
    ${verify}=    Wait For Role Element    button    Verified, works for me    exact=${True}
    Click Element    ${verify}
    ${section}=    Wait For Role Element    region    /Put away by you \\(1\\)/    timeout=20
    ${in}=    Wait For Role Element    button    /${unit_t}/    within=${section}
    Element Text Should Contain Now    ${in}    Verified
    Node Text Should Be Shown    ${section}    /You marked this verified/
    Fb Checks
    # #795: Status › Verified or put away shows only the items marked verified; All statuses brings the rest back.
    ${status}=    Wait For Role Element    combobox    Status    exact=${True}    within=${filters}
    Choose Option Value    ${status}    verified
    Mine Item Shown    ${tmr_t}    ${False}
    # The list is drawn again for the filter: the section found before is gone.
    ${section}=    Wait For Role Element    region    /Put away by you/    timeout=20
    Verify Role Element Visible    button    /${unit_t}/    within=${section}
    Choose Option Value    ${status}    ${EMPTY}
    Mine Item Shown    ${tmr_t}
    ${section}=    Wait For Role Element    region    /Put away by you \\(1\\)/
    ${row}=    Wait For Role Element    button    /${unit_t}/    within=${section}
    Click Element    ${row}
    Click Element    ${row}
    Click Role Element    button    Undo    exact=${True}    within=${section}
    Verify Role Element Hidden    region    /Put away by you/
    # #1051: Still not working, with a reply, sends the Done item back to In progress.
    Click Role Element    button    Still not working    exact=${True}
    ${back}=    Node Element    [data-slot="feedback-still-not-working"]
    Fill Role Element    textbox    /What still goes wrong\\?/    The unit list is still empty    within=${back}
    Fb Checks
    Click Role Element    button    Send it back    exact=${True}    within=${back}
    ${unit}=    Mine Item Button    ${unit_t}
    Element Text Should Contain Now    ${unit}    In progress
    Node Text Should Be Shown    ${NONE}    The unit list is still empty
    # #739: a New item's words can be changed (the login may triage: #tmr back to New first).
    Go In App    protected/admin/feedback?id=${tmr_id}
    ${panel}=    Wait For Role Element    dialog    /#${tmr_id}\\b/    timeout=20
    ${s}=    Wait For Role Element    combobox    Status    exact=${True}    within=${panel}
    Choose Option Value    ${s}    new
    Sleep    0.5s
    Press Keys    ${NONE}    ESCAPE
    Element Should Be Gone Within    ${panel}
    Go In App    protected/feedback/mine
    Verify Role Element Visible    heading    My feedback    exact=${True}    timeout=20
    ${tmr}=    Mine Item Button    ${tmr_t}    ${True}
    Click Element    ${tmr}
    Click Role Element    button    Edit your report    exact=${True}
    ${form}=    Node Element    [data-slot="feedback-edit"]
    ${new_title}=    Set Variable If    ${is_mock}    Copy a TMR from last week    ${FB_TEST_MARK} Copy a TMR from last week ${tmr_id}
    Fill Role Element    textbox    /Title/    ${new_title}    within=${form}
    Fb Checks
    Click Role Element    button    Save changes    exact=${True}    within=${form}
    ${new_re}=    Evaluate    re.escape($new_title)    modules=re
    Verify Role Element Visible    button    /${new_re}/    within=main    timeout=20
    Element Should Be Gone Within    ${form}
    # #891: closed as Won't do (set from triage), the reporter puts it away: Got it, nothing more to do.
    Go In App    protected/admin/feedback?id=${unit_id}
    ${panel}=    Wait For Role Element    dialog    /#${unit_id}\\b/    timeout=20
    ${s}=    Wait For Role Element    combobox    Status    exact=${True}    within=${panel}
    Choose Option Value    ${s}    wont_do
    Sleep    0.5s
    Press Keys    ${NONE}    ESCAPE
    Element Should Be Gone Within    ${panel}
    Go In App    protected/feedback/mine
    Verify Role Element Visible    heading    My feedback    exact=${True}    timeout=20
    ${unit}=    Mine Item Button    ${unit_t}    ${True}
    Click Element    ${unit}
    Verify Role Element Hidden    button    Verified, works for me    exact=${True}
    Verify Role Element Hidden    button    Still not working    exact=${True}
    ${got}=    Wait For Role Element    button    Got it, nothing more to do    exact=${True}
    Fb Checks
    Click Element    ${got}
    ${away}=    Wait For Role Element    region    /Put away by you \\(1\\)/    timeout=20
    Node Text Should Be Shown    ${away}    /You put this away \\(nothing more to do\\)/
    Fb Checks

Check My Feedback Filters On Live
    [Documentation]    Live: the search, the filters and the sort on the account's own items, read-only; stops before
    ...                Verified (a write).
    ${first}=    Run Keyword And Return Status    Wait Until Page Contains Element    css:main li button    timeout=20s
    Skip If    not ${first}    The live account has sent no feedback, so My feedback lists nothing to find.
    ${filters}=    Node Element    [data-slot="feedback-mine-filters"]
    ${box}=    Wait For Role Element    searchbox    Search    exact=${True}    within=${filters}
    ${status}=    Wait For Role Element    combobox    Status    exact=${True}    within=${filters}
    ${type}=    Wait For Role Element    combobox    Type    exact=${True}    within=${filters}
    Choose Option Value    ${status}    done
    Choose Option Value    ${type}    bug
    Click Role Element    button    Clear search and filters    exact=${True}    timeout=10
    ${sort}=    Wait For Role Element    combobox    Sort    exact=${True}    within=${filters}
    Choose Option Value    ${sort}    reply
    Fb Checks
    Fb Live Stops Here    Verified, works for me (PUT /feedback/{id}/verified)

# ==============================================================================
# wp104-feedback-records
# ==============================================================================
Check My Feedback Lists At Once
    [Arguments]    ${width}    ${height}
    ${is_mock}=    Is Mock Mode
    Open Fb Page    ${FB_MINE}    ${width}    ${height}    reduced_motion=${True}    what=My feedback
    IF    ${is_mock}
        ${title}=    Set Variable    Let me copy last week’s TMR
        ${id}=    Set Variable    100
    ELSE
        ${r}=    Api Call    GET    /feedback/mine?page=0&size=1
        ${n}=    Evaluate    len(($r['body'] or {}).get('results', []))
        Skip If    ${n} == 0    This login has sent no feedback, so My feedback lists nothing.
        ${title}=    Evaluate    re.escape($r['body']['results'][0]['title'][:40])    modules=re
        ${id}=    Set Variable    ${r}[body][results][0][id]
    END
    Verify Role Element Visible    button    /${title}/    within=main    timeout=20
    # Away and back in the app (the list is cached now), as the bell's "see the answer" link does.
    Go In App    protected/today
    Wait Until Keyword Succeeds    15s    250ms    Role Count Should Be    heading    My feedback    0    ${NONE}
    Go In App    protected/feedback/mine?id=${id}
    Verify Role Element Visible    button    /${title}/    within=main    timeout=20
    Visible Text Count Should Be    main    You haven't sent any feedback yet    0
    No Side Scroll
    Fb Writes Should Not Have Been Tried

Check Last Updated Column
    [Arguments]    ${width}    ${height}
    Open Triage Page    ?tab=queue&ufrom=2026-01-01&uto=2026-12-31    ${width}    ${height}    touch=${False}    reduced_motion=${True}
    ${main}=    Wait For Role Element    main
    Verify Role Element Visible    textbox    Updated from    exact=${True}    within=${main}    timeout=20
    Verify Role Element Visible    textbox    Updated to    exact=${True}    within=${main}
    Go Fb Page    ${FB_TRIAGE}?tab=queue
    ${header}=    Wait For Role Element    columnheader    /Last updated/    within=main    timeout=20
    Click Role Element    button    Last updated    exact=${True}    within=${header}
    Location Should Match    sort=updated
    Attribute Should Become    ${header}    aria-sort    descending
    ${sent}=    Wait For Role Element    columnheader    /^Sent/    within=main
    Attribute Should Become    ${sent}    aria-sort    none
    No Side Scroll
    Fb Writes Should Not Have Been Tried
