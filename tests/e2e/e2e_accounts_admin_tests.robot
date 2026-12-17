*** Settings ***
Documentation     WP-13 Accounts, sessions, admin and settings (E2E Test Port Tracker, tag wp-13). Ported from gladm/ui/e2e:
...               - account-change-notices, account-disable-lock, account-request-api-limit, account-request-email-limit,
...                 add-sign-in-device, admin-hub-imports, admin-job-toggle, admin-old-pages-graduate,
...                 admin-units-give-a-place, admin-wp76, also-email, cac-request-access, idle-notice-setting,
...                 inactive-account, last-login-strip, late-back, mail-outbox, notices-email, notices-export,
...                 notices-to-units-below, quick-settings, request-account-type, session-cap, session-ended,
...                 sign-out-back, site-announcements, site-app-switches, stored-state-upgrade, system-alerts,
...                 system-features-in-settings, system-settings-one-page, system-settings-server,
...                 system-settings-thresholds, unit-settings-save-all, unit-settings-zone-search
...               One test per Playwright test per size and theme. The steps are in resources/e2e_accounts_admin_steps.resource.
...               quick-settings overlaps journey J10, which only opens Display settings; these tests check what the spec
...               checks (over the page, saved as you go, closed back to it).
...               Live mode is read-only: pages, forms, menus and dialogs are opened, filled and left before their write.
...               Every live test blocks the writes of these pages (${AA_WRITES}) and ends by checking that none was tried. No
...               account, account request, access request, notice, announcement or e-mail is made on live; the mail outbox
...               is only read. Site-wide settings (system settings, thresholds, app switches, announcements, system alerts,
...               jobs, Knowledge Base sync, unit moves and merges, Scan and Fix) are shared with the other test runs: live
...               never saves them, and local saves one only inside a test that puts it back (unit profile and colors,
...               distances, a valid model combination, a route segment's name) with the teardown as a backstop; the rest
...               stop before the write on local too (Shared Site Stops Here).
...               Account requests and notices on local: the public request form and the notice forms send for real only
...               where the test can clean up; otherwise the write is held back in the page (Hold Back Writes To) and its
...               body checked, as the per-IP and per-address request limits and every person's e-mail are shared.
...               Sessions: demo.all's sessions are never ended, capped or signed out. The session tests (session-cap,
...               session-ended, sign-out-back, add-sign-in-device, last-login-strip) sign in on local as
...               ${AA_SESSION_LOGIN} with a saved session of their own (${AA_SESSION_FILE}), or fresh browsers; live
...               skips them.
...               Disable and lock (account-disable-lock, inactive-account; tag account-lock): local only, never live or
...               mock. The test makes an account of its own, disables and locks it, enables and unlocks it again within the
...               test, checks it can sign in, and the teardown enables, unlocks and deletes it as a backstop. Never demo.all
...               or a role login other tests use. inactive-account skips when no account is disabled for inactivity (the
...               nightly check is off on the local stack).
...               Mock-only (tag mock_only): the waiting-announcement dialogs of site-announcements, which need announcements
...               already waiting in the mock's store and the mock's role switch.
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/e2e_accounts_admin_steps.resource
Test Teardown     Aa Teardown
Test Tags         e2e    e2e_accounts_admin    wp-13

*** Variables ***
${AA_WAITING_REASON}    Opens GLADM with announcements already waiting in the mock's store (gladm.mock.announcements) as a TCPT-only dispatcher (the mock's role switch); posting them on the shared site would open them over everyone's pages.

*** Test Cases ***
# ==============================================================================
# request-account-type.spec.ts (feedback 2026-11-26, J11 step 19)
# ==============================================================================
Request An Account A Contractor Asks Without A Unit At 1440
    [Documentation]    Live and local: the request is held back in the page and its body checked (not sent).
    [Tags]    spec:request-account-type
    Check Contractor Asks Without A Unit    1440    900

Request An Account A Contractor Asks Without A Unit At 390
    [Tags]    spec:request-account-type
    Check Contractor Asks Without A Unit    390    844

Request An Account Military Still Give Their Unit At 1440
    [Tags]    spec:request-account-type
    Check Military Still Give Their Unit    1440    900

Request An Account Military Still Give Their Unit At 390
    [Tags]    spec:request-account-type
    Check Military Still Give Their Unit    390    844

# ==============================================================================
# unit-settings-save-all.spec.ts (#1140)
# ==============================================================================
Unit Settings Save All Changes Saves Every Unsaved Section At 1440
    [Documentation]    Local: saves the unit's MCC and capacity colors and puts them back at once (and in the teardown).
    ...                Live: stops before Save all changes.
    [Tags]    spec:unit-settings-save-all
    Check Save All Changes    1440    900

Unit Settings Save All Changes Saves Every Unsaved Section At 390
    [Tags]    spec:unit-settings-save-all
    Check Save All Changes    390    844

# ==============================================================================
# unit-settings-zone-search.spec.ts (#1194)
# ==============================================================================
Unit Settings Find A Time Zone By Typing At 1440
    [Tags]    spec:unit-settings-zone-search
    Check Find A Time Zone    1440    900

Unit Settings Find A Time Zone By Typing At 390
    [Tags]    spec:unit-settings-zone-search
    Check Find A Time Zone    390    844

# ==============================================================================
# system-features-in-settings.spec.ts (#925, #927)
# ==============================================================================
The Feature Switches Are On System Settings Not System Instances At 1440
    [Tags]    spec:system-features-in-settings
    Check Feature Switches On System Settings    1440    900

The Feature Switches Are On System Settings Not System Instances At 390
    [Tags]    spec:system-features-in-settings
    Check Feature Switches On System Settings    390    844

# ==============================================================================
# system-settings-one-page.spec.ts (#924)
# ==============================================================================
The Old System Settings Address Forwards With Its Search Params At 1440
    [Tags]    spec:system-settings-one-page
    Check Old System Settings Address Forwards    1440    900

The Old System Settings Address Forwards With Its Search Params At 390
    [Tags]    spec:system-settings-one-page
    Check Old System Settings Address Forwards    390    844

System Settings Has One Menu Entry Found By Ctrl K At 1440
    [Tags]    spec:system-settings-one-page
    Check One System Settings Menu Entry    1440    900

System Settings Has One Menu Entry Found By Ctrl K At 390
    [Tags]    spec:system-settings-one-page
    Check One System Settings Menu Entry    390    844

A General User Is Refused System Settings At Both Addresses At 1440
    [Documentation]    Local: demo.generaluser. Live: skips when the account is System Support.
    [Tags]    spec:system-settings-one-page
    Check General User Refused System Settings    1440    900

A General User Is Refused System Settings At Both Addresses At 390
    [Tags]    spec:system-settings-one-page
    Check General User Refused System Settings    390    844

# ==============================================================================
# system-settings-server.spec.ts (#922)
# ==============================================================================
The Server Block Comes First With System Name Version And UUID At 1440
    [Documentation]    Mock: the mock site's name GLADM. Live and local: the site's own name, which is not changed.
    [Tags]    spec:system-settings-server
    Check Server Block Comes First    1440    900

The Server Block Comes First With System Name Version And UUID At 390
    [Tags]    spec:system-settings-server
    Check Server Block Comes First    390    844

# ==============================================================================
# system-settings-thresholds.spec.ts (#923)
# ==============================================================================
Thresholds Show From And Up To And Stay In Order With No Gaps At 1440
    [Documentation]    Mock: the mock site's 0/50/75. Live and local: the site's own limits; Black is moved past Red in the
    ...                form and never saved.
    [Tags]    spec:system-settings-thresholds
    Check Thresholds Stay In Order    1440    900

Thresholds Show From And Up To And Stay In Order With No Gaps At 390
    [Tags]    spec:system-settings-thresholds
    Check Thresholds Stay In Order    390    844

# ==============================================================================
# system-alerts.spec.ts (ASD STIG V-222480, -483, -484, -485, -616, -617, -668)
# ==============================================================================
System Support's Bell Says Storage Is Filling Up And Opens System Health At 1440
    [Documentation]    Live and local: the site's own bell and readings; when the bell has no storage alert, System health
    ...                is opened from its address.
    [Tags]    spec:system-alerts
    Check Storage Alert And System Health    1440    900

System Support's Bell Says Storage Is Filling Up And Opens System Health At 390
    [Tags]    spec:system-alerts
    Check Storage Alert And System Health    390    844

# ==============================================================================
# admin-hub-imports.spec.ts (#453)
# ==============================================================================
Connections And Imports Links Import TMRs For System Support Who Is A Unit Supervisor At 1440
    [Documentation]    Local: demo.all. Live: runs when the account is System Support and a unit supervisor.
    [Tags]    spec:admin-hub-imports
    Check Hub Imports With Supervisor

Connections And Imports Has No Import TMRs For System Support Alone At 1440
    [Documentation]    Local: demo.systemsupportpersonnel. Live: runs when the account is System Support without unit
    ...                supervisor.
    [Tags]    spec:admin-hub-imports
    Check Hub Imports For System Support Alone

The Connections And Imports Menu Lists Import TMRs Beside Import GTR At 1440
    [Tags]    spec:admin-hub-imports
    Check Imports Menu With Supervisor

The Connections And Imports Menu Has No Import TMRs For System Support Alone At 1440
    [Tags]    spec:admin-hub-imports
    Check Imports Menu For System Support Alone

# ==============================================================================
# site-app-switches.spec.ts (owner 28 Nov 2026)
# ==============================================================================
With All Three Site Apps Off There Is No Tile At 1440
    [Documentation]    Mock: the testers' site (the three switched off). Live and local: the site's own switches (GET
    ...                /system/links); runs where all three are off (the testers' site), skips where any is on (local).
    [Tags]    spec:site-app-switches
    Check All Three Off No Tile

With All Three Site Apps Off Future Ops Is Not On This Site At 1440
    [Tags]    spec:site-app-switches
    Check App Off Is Not On This Site    protected/future-ops    fops    Future ops

With All Three Site Apps Off War Reserve Is Not On This Site At 1440
    [Tags]    spec:site-app-switches
    Check App Off Is Not On This Site    protected/war-reserve    warreserve    War Reserve

With All Three Site Apps Off ItemEyes Is Not On This Site At 1440
    [Tags]    spec:site-app-switches
    Check App Off Is Not On This Site    protected/itemeyes    itemeyes    ItemEyes

With One Site App On Only That App Comes Back At 1440
    [Tags]    spec:site-app-switches
    Check One On Only That One

With The Site Apps On All Three Show At 1440
    [Documentation]    Live and local: runs where the site turns all three on (local), for the apps the account's roles give.
    [Tags]    spec:site-app-switches
    Check All Three On Show

# ==============================================================================
# stored-state-upgrade.spec.ts (7-app split, 21 Oct 2026)
# ==============================================================================
System Support With Stored State From Before The Apps Gets A Full Menu At 1440
    [Documentation]    Local: demo.systemsupportpersonnel; demo.all for the S-4 and G-4 case. Live: the case that fits the
    ...                account's roles runs. The stored state is the signed-in user's own (gladm.*.<user name>).
    [Tags]    spec:stored-state-upgrade
    Check Stored State Gets Full Menu    ${AA_SSP_ROLES}    ${False}    ${False}

System Support With Stored State From Before The Apps Has Admin One Switch Away At 1440
    [Tags]    spec:stored-state-upgrade
    Check Stored State Admin One Switch Away    ${AA_SSP_ROLES}    ${False}    ${False}

System Support With S-4 And G-4 Roles With Stored State From Before The Apps Gets A Full Menu At 1440
    [Tags]    spec:stored-state-upgrade
    Check Stored State Gets Full Menu    ${AA_STAFF_ROLES}    ${True}    ${False}

System Support With S-4 And G-4 Roles With Stored State From Before The Apps Has Admin One Switch Away At 1440
    [Tags]    spec:stored-state-upgrade
    Check Stored State Admin One Switch Away    ${AA_STAFF_ROLES}    ${True}    ${False}

System Support With Stored State From The First Build With Apps Gets A Full Menu At 1440
    [Tags]    spec:stored-state-upgrade
    Check Stored State Gets Full Menu    ${AA_SSP_ROLES}    ${False}    ${True}

System Support With Stored State From The First Build With Apps Has Admin One Switch Away At 1440
    [Tags]    spec:stored-state-upgrade
    Check Stored State Admin One Switch Away    ${AA_SSP_ROLES}    ${False}    ${True}

System Support With S-4 And G-4 Roles With Stored State From The First Build With Apps Gets A Full Menu At 1440
    [Tags]    spec:stored-state-upgrade
    Check Stored State Gets Full Menu    ${AA_STAFF_ROLES}    ${True}    ${True}

System Support With S-4 And G-4 Roles With Stored State From The First Build With Apps Has Admin One Switch Away At 1440
    [Tags]    spec:stored-state-upgrade
    Check Stored State Admin One Switch Away    ${AA_STAFF_ROLES}    ${True}    ${True}

# ==============================================================================
# also-email.spec.ts (TCPT R454, V9099)
# ==============================================================================
Also E-mail Me Ticks One Notice To Also Come By E-mail And Unticks It At 1440
    [Documentation]    Local: demo.all's own preference, ticked and put back. Live: stops before the tick.
    [Tags]    spec:also-email
    Check Also Email Me    1440    900

Also E-mail Me Ticks One Notice To Also Come By E-mail And Unticks It At 390
    [Tags]    spec:also-email
    Check Also Email Me    390    844

# ==============================================================================
# mail-outbox.spec.ts (V9096)
# ==============================================================================
Mail Outbox Turns Notices By E-mail Off In My Own Settings At 1440
    [Documentation]    Local: demo.all's own switch, off and back on. Live: stops before the switch.
    [Tags]    spec:mail-outbox
    Check Notices By Email Off In My Settings    1440    900

Mail Outbox Turns Notices By E-mail Off In My Own Settings At 390
    [Tags]    spec:mail-outbox
    Check Notices By Email Off In My Settings    390    844

Mail Outbox System Support Sees The Outgoing E-mail Card At 1440
    [Documentation]    Live and local: the site's own counts (read only).
    [Tags]    spec:mail-outbox
    Check Outgoing Email Card    1440    900

Mail Outbox System Support Sees The Outgoing E-mail Card At 390
    [Tags]    spec:mail-outbox
    Check Outgoing Email Card    390    844

Mail Outbox The Card Is Not Offered To Anyone Else At 1440
    [Documentation]    Local: demo.generaluser. Live: skips when the account is System Support.
    [Tags]    spec:mail-outbox
    Check Outgoing Email Card Not Offered    1440    900

Mail Outbox The Card Is Not Offered To Anyone Else At 390
    [Tags]    spec:mail-outbox
    Check Outgoing Email Card Not Offered    390    844

# ==============================================================================
# idle-notice-setting.spec.ts (#307)
# ==============================================================================
The Sign-Out Warning Outside GLADM Is Opt-In At 1440
    [Documentation]    The choice stays in the browser (a stand-in Notification API answers). Local: the suite's own
    ...                session login (demo.masterlogreview), not demo.all.
    [Tags]    spec:idle-notice-setting
    Check Sign Out Warning Opt In    1440    900

The Sign-Out Warning Outside GLADM Is Opt-In At 768
    [Tags]    spec:idle-notice-setting
    Check Sign Out Warning Opt In    768    1024

The Sign-Out Warning Outside GLADM Is Opt-In At 390
    [Tags]    spec:idle-notice-setting
    Check Sign Out Warning Opt In    390    844

A Browser That Refuses Keeps The Sign-Out Warning Off And Says How To Allow It At 1440
    [Tags]    spec:idle-notice-setting
    Check Browser Refuses Sign Out Warning

# ==============================================================================
# quick-settings.spec.ts (#197, O10)
# ==============================================================================
Display Settings Open Over The Page Save As You Go And Close Back To It At 1440
    [Documentation]    J10 (tests/journeys) only opens Display settings; this checks what the spec checks. Local: as
    ...                demo.masterlogreview, whose distance unit is changed and put back. Live: no setting is changed.
    [Tags]    spec:quick-settings
    Check Display Settings Over The Page    1440    900

Display Settings Open Over The Page Save As You Go And Close Back To It At 768
    [Tags]    spec:quick-settings
    Check Display Settings Over The Page    768    1024

Display Settings Open Over The Page Save As You Go And Close Back To It At 390
    [Tags]    spec:quick-settings
    Check Display Settings Over The Page    390    844

# ==============================================================================
# notices-email.spec.ts (TCPT R155, R178, R327, R448)
# ==============================================================================
A Unit Notice Is E-mailed To The Unit And The Units Below At 1440
    [Documentation]    Live and local: the post is held back in the page and its address checked (a notice reaches every
    ...                person of the unit and below, the other test runs' logins included).
    [Tags]    spec:notices-email
    Check Unit Notice Emailed To Unit And Below    1440    900

A Unit Notice Is E-mailed To The Unit And The Units Below At 390
    [Tags]    spec:notices-email
    Check Unit Notice Emailed To Unit And Below    390    844

A System Notice Is E-mailed To Everyone On The Site At 1440
    [Documentation]    Live and local: the post is held back in the page and its address checked (it would pop up for
    ...                everyone on the site).
    [Tags]    spec:notices-email
    Check System Notice Emailed To Everyone    1440    900

A System Notice Is E-mailed To Everyone On The Site At 390
    [Tags]    spec:notices-email
    Check System Notice Emailed To Everyone    390    844

# ==============================================================================
# notices-to-units-below.spec.ts (#1196, R448)
# ==============================================================================
Unit Notices Post To The Units Below Too At 1440
    [Documentation]    Live and local: the post is held back in the page and its address checked.
    [Tags]    spec:notices-to-units-below
    Check Unit Notice To Units Below    1440    900    desktop

Unit Notices Post To The Units Below Too At 390
    [Tags]    spec:notices-to-units-below
    Check Unit Notice To Units Below    390    844    phone

# ==============================================================================
# notices-export.spec.ts (#1156-#1163, #930)
# ==============================================================================
Every Notices Board Has Export With Excel CSV And PDF At 1440
    [Tags]    spec:notices-export
    Check Every Notices Board Has Export

GTR Notices Export Is Recorded First Then Saved With The Marking At 1440
    [Documentation]    Local: recorded and downloaded. Live: stops before the download.
    [Tags]    spec:notices-export
    Check GTR Notices Export    1440    900

GTR Notices Export Is Recorded First Then Saved With The Marking At 390
    [Tags]    spec:notices-export
    Check GTR Notices Export    390    844

# ==============================================================================
# account-request-api-limit.spec.ts (ASD STIG V-222594, V-222667)
# ==============================================================================
System Support Sees Who The Request Limit Holds Back And Clears It At 1440
    [Documentation]    Mock: demo.dispatcher held back, cleared. Live and local: the section, and a held-back row when
    ...                there is one (its Clear limit is not pressed); demo logins are exempt from the limit on local.
    [Tags]    spec:account-request-api-limit
    Check Request Limit Holds Back    1440    900

System Support Sees Who The Request Limit Holds Back And Clears It At 390
    [Tags]    spec:account-request-api-limit
    Check Request Limit Holds Back    390    844

# ==============================================================================
# account-request-email-limit.spec.ts (security review 1 Dec 2026)
# ==============================================================================
System Support Sees An E-mail Address At Its Daily Request Limit And Clears It At 1440
    [Documentation]    Mock: Dee Park's address, cleared. Live and local: a request at its limit when there is one (read
    ...                only); skips when none is (a test cannot send the 10 requests: the site allows 3 a client an hour).
    [Tags]    spec:account-request-email-limit
    Check Email Limit Card    1440    900

System Support Sees An E-mail Address At Its Daily Request Limit And Clears It At 390
    [Tags]    spec:account-request-email-limit
    Check Email Limit Card    390    844

# ==============================================================================
# account-change-notices.spec.ts (ASD STIG V-222417 to -422)
# ==============================================================================
System Support's Bell Tells Of An Account Change And Opens Users At 1440
    [Documentation]    Mock: the mock's notice. Live and local: an account notice in the Admin bell, when there is one.
    [Tags]    spec:account-change-notices
    Check Account Change Notice In The Bell    1440    900

System Support's Bell Tells Of An Account Change And Opens Users At 390
    [Tags]    spec:account-change-notices
    Check Account Change Notice In The Bell    390    844

# ==============================================================================
# late-back.spec.ts (ui!5)
# ==============================================================================
Master Log Late Back Only And Include Sub-Units At 1440
    [Documentation]    Live and local: the site's own Master Log; skips when no trip is late back now.
    [Tags]    spec:late-back
    Check Late Back Across Sub Units    1440    900

Master Log Late Back Only And Include Sub-Units At 768
    [Tags]    spec:late-back
    Check Late Back Across Sub Units    768    1024

Master Log Late Back Only And Include Sub-Units At 390
    [Tags]    spec:late-back
    Check Late Back Across Sub Units    390    844

# ==============================================================================
# admin-job-toggle.spec.ts (owner 2026-11-21)
# ==============================================================================
A Job Under Give A Job Is A Toggle At 1440
    [Documentation]    Live and local: the first listed person without Safety manager; nothing is saved.
    [Tags]    spec:admin-job-toggle
    Check Job Is A Toggle    1440    900

A Job Under Give A Job Is A Toggle At 768
    [Tags]    spec:admin-job-toggle
    Check Job Is A Toggle    768    1024

A Job Under Give A Job Is A Toggle At 390
    [Tags]    spec:admin-job-toggle
    Check Job Is A Toggle    390    844

# ==============================================================================
# account-disable-lock.spec.ts (owner decision 3 Dec 2026). Tagged spec:account-lock, as the test sets leave out
# every tag with "disable" in it.
# ==============================================================================
Disable Locks The GLADM Account Too And Enable Leaves A Separate Lock At 1440
    [Documentation]    Local only: an account the test makes for itself (never demo.all or a shared login) is disabled,
    ...                enabled, locked, disabled and enabled again, then unlocked; it ends usable (checked) and the
    ...                teardown enables, unlocks and deletes it.
    [Tags]    spec:account-lock    account-lock
    Check Disable Locks And Enable Leaves A Separate Lock    1440    900

Disable Locks The GLADM Account Too And Enable Leaves A Separate Lock At 390
    [Tags]    spec:account-lock    account-lock
    Check Disable Locks And Enable Leaves A Separate Lock    390    844

# ==============================================================================
# inactive-account.spec.ts (ASD STIG V-222411)
# ==============================================================================
Admin Users Shows An Account Disabled For Inactivity And Enable Turns It Back On At 1440
    [Documentation]    Local only: an account the nightly inactivity check disabled, when one is listed (the check is off on
    ...                the local stack, so it skips there); Enable puts it back and it is checked usable.
    [Tags]    spec:inactive-account    account-lock
    Check Inactive Account Enable    1440    900

Admin Users Shows An Account Disabled For Inactivity And Enable Turns It Back On At 390
    [Tags]    spec:inactive-account    account-lock
    Check Inactive Account Enable    390    844

# ==============================================================================
# cac-request-access.spec.ts (MCHMR, 30 Nov - 1 Dec 2026)
# ==============================================================================
A CAC Sign-In Without Access Asks From Its Own Sign-In And Is Approved Onto That Account At 1440
    [Documentation]    Local: demo.nologin asks; System Support opens Approve and cancels; the request is declined again.
    ...                Live: skipped (no sign-in without access).
    [Tags]    spec:cac-request-access
    Check CAC Sign In Asks For Access    1440    900

A CAC Sign-In Without Access Asks From Its Own Sign-In And Is Approved Onto That Account At 390
    [Tags]    spec:cac-request-access
    Check CAC Sign In Asks For Access    390    844

# ==============================================================================
# add-sign-in-device.spec.ts (#769, J11 step 20a)
# ==============================================================================
The Account Menu's Add A Sign-In Device Goes To The Gateway At 1440
    [Documentation]    Runs where the site turns it on (mock: pinned config); live stops before the click.
    [Tags]    spec:add-sign-in-device
    Check Add A Sign In Device    1440    900

The Account Menu's Add A Sign-In Device Goes To The Gateway At 768
    [Tags]    spec:add-sign-in-device
    Check Add A Sign In Device    768    1024

The Account Menu's Add A Sign-In Device Goes To The Gateway At 390
    [Tags]    spec:add-sign-in-device
    Check Add A Sign In Device    390    844

Where The Site Left It Off The Account Menu Has No Add A Sign-In Device At 1440
    [Tags]    spec:add-sign-in-device
    Check No Add A Sign In Device Where Off

# ==============================================================================
# session-ended.spec.ts (2026-11-13)
# ==============================================================================
A 401 From The API Stops The App Asking And Offers Sign In Back To The Page At 1440
    [Documentation]    Local: the suite's own session login; its browser forgets the sign-in. Live: skipped.
    [Tags]    spec:session-ended
    Check Session Ended Stops Asking    1440    900

A 401 From The API Stops The App Asking And Offers Sign In Back To The Page At 768
    [Tags]    spec:session-ended
    Check Session Ended Stops Asking    768    1024

A 401 From The API Stops The App Asking And Offers Sign In Back To The Page At 390
    [Tags]    spec:session-ended
    Check Session Ended Stops Asking    390    844

# ==============================================================================
# sign-out-back.spec.ts (#228, J11 step 10)
# ==============================================================================
Back After Sign Out Lands On Sign-In And Shows No GLADM Page At 1440
    [Documentation]    Local only: the suite's own session login signs out through the real gateway.
    [Tags]    spec:sign-out-back
    Check Back After Sign Out    1440    900

Back After Sign Out Lands On Sign-In And Shows No GLADM Page At 768
    [Tags]    spec:sign-out-back
    Check Back After Sign Out    768    1024

Back After Sign Out Lands On Sign-In And Shows No GLADM Page At 390
    [Tags]    spec:sign-out-back
    Check Back After Sign Out    390    844

A Page Shown Again From The Back Forward Cache After The Session Ended Goes To Sign-In At 1440
    [Tags]    spec:sign-out-back
    Check Cached Page After Session Ended

A Page Shown Again From The Back Forward Cache While Still Signed In Stays As It Was At 1440
    [Tags]    spec:sign-out-back
    Check Cached Page While Signed In

# ==============================================================================
# session-cap.spec.ts (ASD STIG APSC-DV-000010)
# ==============================================================================
A 4th Sign-In Signs Out The Oldest Session In One Click At 1440
    [Documentation]    Local only: four browsers sign in as the suite's own session login (never demo.all).
    [Tags]    spec:session-cap
    Check Fourth Sign In Signs Out The Oldest    1440    900

A 4th Sign-In Signs Out The Oldest Session In One Click At 390
    [Tags]    spec:session-cap
    Check Fourth Sign In Signs Out The Oldest    390    844

# ==============================================================================
# last-login-strip.spec.ts (ASD STIG APSC-DV-000580)
# ==============================================================================
Last Login Has Its Own Line Above The Bottom Of The Frame At 390x844
    [Documentation]    Local only (the spec runs these in WebKit only: Chromium never signs in on mocks).
    [Tags]    spec:last-login-strip
    Check Last Login Strip    390    844

Last Login Has Its Own Line Above The Bottom Of The Frame At 844x390
    [Tags]    spec:last-login-strip
    Check Last Login Strip    844    390

Last Login Has Its Own Line Above The Bottom Of The Frame At 768x1024
    [Tags]    spec:last-login-strip
    Check Last Login Strip    768    1024

On A Phone The First Link Of A Page Opens While The Notice Shows At 390
    [Tags]    spec:last-login-strip
    Check First Link Opens While Notice Shows

On A Phone A Toast Sits Above The Notice Not Over It At 390
    [Documentation]    Local: a toast that saves nothing (Copy link) instead of the spec's comment.
    [Tags]    spec:last-login-strip
    Check Toast Sits Above The Notice

On A Computer Last Login Is The Toast Bottom Right At 1440
    [Tags]    spec:last-login-strip
    Check Desktop Last Login Toast

# ==============================================================================
# admin-old-pages-graduate.spec.ts (old-pages admin slice 3, UX audit 2026-10-14 #19)
# ==============================================================================
Export VMC Forwards And Search And Export Work At 1440
    [Documentation]    Local: the site's own combinations; the export is recorded and downloaded. Live: stops before it.
    [Tags]    spec:admin-old-pages-graduate
    Check Export Vmc Forwards    1440    900

Export VMC Forwards And Search And Export Work At 390
    [Tags]    spec:admin-old-pages-graduate
    Check Export Vmc Forwards    390    844

Valid Model Combinations Forwards And A Combination Is Added Then Removed At 1440
    [Documentation]    Local: MK36 + M967A2 added and removed again (teardown backstop). Live: stops before Add.
    [Tags]    spec:admin-old-pages-graduate
    Check Vmc Add Then Remove    1440    900

Valid Model Combinations Forwards And A Combination Is Added Then Removed At 390
    [Tags]    spec:admin-old-pages-graduate
    Check Vmc Add Then Remove    390    844

Import Knowledge Base Forwards And A Run Is Checked Started And Followed At 1440
    [Documentation]    Live and local: stops before Run sync now (a site-wide import).
    [Tags]    spec:admin-old-pages-graduate
    Check Knowledge Base Sync    1440    900

Import Knowledge Base Forwards And A Run Is Checked Started And Followed At 390
    [Tags]    spec:admin-old-pages-graduate
    Check Knowledge Base Sync    390    844

# ==============================================================================
# admin-units-give-a-place.spec.ts (#622, #957)
# ==============================================================================
Give It A Place Opens Move For The Unit And Places It At 1440
    [Documentation]    Live and local: a unit waiting under Unassigned, when there is one; Move is cancelled (it cannot be
    ...                undone).
    [Tags]    spec:admin-units-give-a-place
    Check Give It A Place

Merge Asks For The Merged Unit's Name And Downloads The Moved Rows List At 1440
    [Documentation]    Live and local: walked up to the confirm, then cancelled (a merge cannot be undone).
    [Tags]    spec:admin-units-give-a-place
    Check Merge Asks For The Name

# ==============================================================================
# admin-wp76.spec.ts (#764, #735-#741)
# ==============================================================================
The Header Save Of Edit Route Segment Stores The Change At 1440
    [Documentation]    Local: the first segment's name saved changed and saved back. Live: stops before Save.
    [Tags]    spec:admin-wp76
    Check Route Segment Header Save    1440    900

The Header Save Of Edit Route Segment Stores The Change At 390
    [Tags]    spec:admin-wp76
    Check Route Segment Header Save    390    844

System Tools Actions On The Right Jump Tabs Scan Tables And System Events Page At 1440
    [Documentation]    Live and local: the scans read; Scan and Fix (a site-wide correction) runs in mock mode only.
    [Tags]    spec:admin-wp76
    Check System Tools    1440    900

System Tools Actions On The Right Jump Tabs Scan Tables And System Events Page At 390
    [Tags]    spec:admin-wp76
    Check System Tools    390    844

# ==============================================================================
# site-announcements.spec.ts (owner 2026-10-21, #635, #945)
# ==============================================================================
System Support Posts An Announcement A Dispatcher Reads It Once The Count Goes Up At 1440
    [Documentation]    Live and local: filled in and previewed with the clock pinned, never posted (it would open over
    ...                every signed-in person's pages, the other test runs' included); the rest in mock mode.
    [Tags]    spec:site-announcements
    Check Post An Announcement Read Once    1440    900

System Support Posts An Announcement A Dispatcher Reads It Once The Count Goes Up At 390
    [Tags]    spec:site-announcements
    Check Post An Announcement Read Once    390    844

A Long Note Keeps I've Read This And Later In View At 1440
    [Tags]    spec:site-announcements    mock_only
    Require Mock Mode    ${AA_WAITING_REASON}
    Check Long Note Keeps Actions In View    1440    900

A Long Note Keeps I've Read This And Later In View At 390
    [Tags]    spec:site-announcements    mock_only
    Require Mock Mode    ${AA_WAITING_REASON}
    Check Long Note Keeps Actions In View    390    844

Several Waiting Open In One Dialog Outage First At 1440
    [Tags]    spec:site-announcements    mock_only
    Require Mock Mode    ${AA_WAITING_REASON}
    Check Several Waiting In One Dialog    1440    900

Several Waiting Open In One Dialog Outage First At 390
    [Tags]    spec:site-announcements    mock_only
    Require Mock Mode    ${AA_WAITING_REASON}
    Check Several Waiting In One Dialog    390    844

An Outage Typed In The Hour The Clocks Go Back Names EDT And EST At 1440
    [Documentation]    Live and local: filled in and previewed with the clock pinned at 0016 EDT, 1 Nov 2026; never posted.
    [Tags]    spec:site-announcements
    Check Outage Across The Clock Change    1440    900

An Outage Typed In The Hour The Clocks Go Back Names EDT And EST At 390
    [Tags]    spec:site-announcements
    Check Outage Across The Clock Change    390    844
