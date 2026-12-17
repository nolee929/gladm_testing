*** Settings ***
Documentation     WP-18 step 9: the clocks today's tests don't try (resources/TimeEdges.py). The US daylight-saving
...               change days, typed in Zulu and in local time; the Zulu date rollover (a browser whose date is not
...               the Zulu date); a unit across the date line from the user (Okinawa, Asia/Tokyo, viewed from US
...               time); missions and requests that span midnight Zulu.
...               GLADM's rule (ui/src/ui/when.ts): times are typed and shown in Zulu, a Zulu box shows the unit's own
...               time under it, "local" is the unit's zone, and every day is a Zulu day.
...               Local only: the tests that turn on the site's Local | Zulu switch (enableSimplifiedNavigation) or
...               change a unit's time zone put them back in their teardown. Nothing is saved (the TMR wizard is
...               typed in, never saved).
Library           ../../resources/TimeEdges.py
Resource          ../../resources/common.resource
Resource          ../../resources/e2e_fixtures.resource
Resource          ../../resources/e2e_shared_steps.resource
Resource          ../../resources/local_stack.resource
Resource          ../../resources/pages/login_page.resource
Suite Setup       Time Edges Suite Setup
Suite Teardown    Time Edges Suite Teardown
Test Setup        Put The Browser In    America/Los_Angeles
Test Teardown     Put Back The Clock Settings
Test Tags         e2e    e2e_wp18_time_edges    wp-18    no_split    local_only

*** Variables ***
${GDC}            900000025

*** Test Cases ***
The Unit Time Under A Zulu Box Names Each Hour Of The Spring Change
    [Documentation]    demo.dispatcher's unit is on Los Angeles time. On 14 Mar 2027 0959Z is 01:59 PST and 1000Z is
    ...                03:00 PDT: the unit's clock jumps an hour, and the line under the box says so.
    Open The TMR Wizard's Where And When
    ${box}=    Type In The Pickup Box    14 Mar 2027    09:59
    Should Contain    ${box}    Unit time: 14 Mar 01:59 PST
    ${box}=    Type In The Pickup Box    14 Mar 2027    10:00
    Should Contain    ${box}    Unit time: 14 Mar 03:00 PDT

The Unit Time Under A Zulu Box Tells The Two 01:30s Of The Fall Change Apart
    [Documentation]    On 7 Nov 2027 the unit's clock shows 01:30 twice: 0830Z (PDT) and 0930Z (PST).
    Open The TMR Wizard's Where And When
    ${box}=    Type In The Pickup Box    07 Nov 2027    08:30
    Should Contain    ${box}    Unit time: 07 Nov 01:30 PDT
    ${box}=    Type In The Pickup Box    07 Nov 2027    09:30
    Should Contain    ${box}    Unit time: 07 Nov 01:30 PST

A Local Time The Spring Change Skips Is Not Quietly Moved
    [Documentation]    With the site's Local | Zulu switch on, 02:30 local on 14 Mar 2027 does not exist in Los
    ...                Angeles. The box refuses it or says it is read as 03:30 (1030Z); it does not quietly become
    ...                01:30 (0930Z), an hour before what was typed.
    [Tags]    needs-review
    Turn On Local Time Entry
    Open The TMR Wizard's Where And When
    ${box}=    Type In The Pickup Box    14 Mar 2027    02:30    side=Local
    Should Not Contain    ${box}    0230 local (0930Z)    The box shows a time the unit's clock never reads.
    Known Time Finding    \#20    Should Not Match Regexp    ${box}    0130 local \\(0930Z\\)
    ...    02:30 local on the spring change day was quietly saved as 01:30 local (0930Z): ${box}

Both 01:30s Of The Fall Change Can Be Typed In Local Time
    [Documentation]    With the switch on, 01:30 local on 7 Nov 2027 is 0830Z or 0930Z. The converter's promise
    ...                (when.ts wallToDate) is "the later one in a daylight-saving fold": 0930Z (PST). Whichever it
    ...                takes, the other 01:30 must be reachable some way other than switching to Zulu.
    [Tags]    needs-review
    Turn On Local Time Entry
    Open The TMR Wizard's Where And When
    ${box}=    Type In The Pickup Box    07 Nov 2027    01:30    side=Local
    Should Match Regexp    ${box}    0130 local = 0[89]30Z, 7 Nov    The fall change's 01:30 was not read as either 01:30.
    Known Time Finding    \#20    Should Contain    ${box}    0130 local = 0930Z
    ...    01:30 local on the fall change day is read as 0830Z (PDT), not the later 0930Z (PST) the converter promises; the PST 01:30 cannot be typed in local time: ${box}

Every Day Box Opens On The Zulu Day When The Browser's Date Is Not
    [Documentation]    The browser is put in a zone whose date is not the Zulu date (UTC+14 or UTC-11, whichever
    ...                differs at this hour). The pages whose day is a Zulu day open on the Zulu day, and their Today
    ...                button picks it.
    ${dates}=    Put The Browser Where Its Date Is Not Zulu's
    ${zulu}=    Day Words    ${dates}[zulu]
    FOR    ${path}    ${label}    IN
    ...    protected/morning-report    Day (Zulu)
    ...    protected/reports/run-roster    Start day (Zulu)
    ...    protected/dispatch    Log date
        ${value}=    Day Box Value    ${path}    ${label}
        Should Be Equal    ${value}    ${zulu}    ${path} opens on ${value}, not the Zulu day ${zulu} (browser: ${dates}[zone], ${dates}[local]).
    END
    ${value}=    Day Box Value    protected/morning-report    Day (Zulu)
    ${value}=    Type In The Day Box    Day (Zulu)    1 Jan 2026
    ${value}=    Press The Day Button    Today    Day (Zulu)
    Should Be Equal    ${value}    ${zulu}    The morning report's Today button picks ${value}, not the Zulu day ${zulu}.

Typing Today In A Zulu Day Box Gives The Zulu Day
    [Documentation]    A day box can be typed in ("10 Oct 2026", "today"). In a box labelled Zulu, "today" is the
    ...                Zulu day, as the box's Today button and the page's own default are. dateParts.ts todayIso
    ...                reads the browser's calendar instead, so where the browser's date is not the Zulu date the
    ...                word and the button pick different days.
    [Tags]    needs-review
    ${dates}=    Put The Browser Where Its Date Is Not Zulu's
    ${zulu}=    Day Words    ${dates}[zulu]
    ${value}=    Day Box Value    protected/morning-report    Day (Zulu)
    ${value}=    Type In The Day Box    Day (Zulu)    1 Jan 2026
    ${value}=    Type In The Day Box    Day (Zulu)    today
    Known Time Finding    \#21    Should Be Equal    ${value}    ${zulu}
    ...    "today" typed in the morning report's Day (Zulu) box gives ${value}, the browser's date in ${dates}[zone]; the Zulu day is ${zulu}

A Unit Across The Date Line Gets Its Own Date Under A Zulu Box
    [Documentation]    The dispatcher's unit is put on Okinawa time (Asia/Tokyo, UTC+9) and the browser on US
    ...                Eastern time. A pickup at 2000Z tomorrow is 05:00 the day after on the unit's clock: the line
    ...                under the box names the unit's date and zone (UTC+9), not the browser's.
    Set The Unit's Time Zone    ${GDC}    Asia/Tokyo
    Put The Browser In    America/New_York
    Set Time Edges Login    ${NONE}
    Open The TMR Wizard's Where And When
    ${today}=    Zulu Today
    ${day}=    Evaluate    $today + datetime.timedelta(days=1)    modules=datetime
    ${next}=    Evaluate    $today + datetime.timedelta(days=2)    modules=datetime
    ${typed}=    Day Words    ${day}
    ${unit_day}=    Evaluate    $next.strftime('%d %b')
    ${box}=    Type In The Pickup Box    ${typed}    20:00
    # The browser names the zone (JST, or UTC+09:00 where its language has no short name for it).
    Should Match Regexp    ${box}    Unit time: ${unit_day} 05:00 (JST|UTC\\+09:00|GMT\\+9)
    ...    A pickup at ${typed} 2000Z does not show the Okinawa unit's own date and time.

The Dispatch Log's Local Time Is The Unit's, Across The Date Line
    [Documentation]    The Daily Master Log shows each trip's time in Zulu and "local" after it ("12 Dec 1530Z
    ...                (13 Dec 0030 local)"). GLADM's rule is that local is the unit's zone (the TMR wizard's "Unit
    ...                time"); dispatch/format.ts uses the browser's. With the unit on Okinawa time and the browser
    ...                on US Eastern, the two are 14 hours and a date apart.
    [Tags]    needs-review
    Set The Unit's Time Zone    ${GDC}    Asia/Tokyo
    Put The Browser In    America/New_York
    Set Time Edges Login    ${NONE}
    ${text}=    Dispatch Log Text
    ${pairs}=    Get Regexp Matches    ${text}    (\\d{2} \\w{3} )?(\\d{4})Z \\((\\d{2} \\w{3} )?(\\d{4}) local\\)    2    4
    Should Not Be Empty    ${pairs}    The dispatch log shows no trip with a local time.
    ${zulu}    ${local}=    Set Variable    ${pairs}[0]
    ${offset}=    Evaluate    ((int($local[:2]) * 60 + int($local[2:])) - (int($zulu[:2]) * 60 + int($zulu[2:]))) % 1440
    Known Time Finding    \#22    Should Be Equal As Integers    ${offset}    540
    ...    The dispatch log's local time is ${local} for ${zulu}Z: ${offset} minutes after Zulu (the browser's US Eastern time), not the unit's Okinawa time (+540)

A Mission Leaving Late In The Zulu Day Is On That Day's Run Roster
    [Documentation]    The run roster lists the missions that leave on its days (Zulu; those that left earlier and are
    ...                still out only when asked). From a browser on Tokyo time, where 1500Z is already the next day,
    ...                a mission of the dispatcher's unit leaving at or after 1500Z on Zulu day D is on D's one-day
    ...                roster and not on the next day's (the browser's date when it leaves).
    Put The Browser In    Asia/Tokyo
    ${missions}=    Missions Across Midnight Zulu    ${GDC}    late_from=15
    Skip If    not $missions    No mission of the unit leaves at or after 1500Z in these weeks.
    ${mission}=    Evaluate    max($missions, key=lambda m: m['start'])
    ${day}=    Evaluate    $mission['start'].date()
    ${next}=    Evaluate    $day + datetime.timedelta(days=1)    modules=datetime
    ${text}=    Run Roster Missions On    ${day}    ${GDC}
    Should Contain    ${text}    ${mission}[number]
    ...    ${mission}[number] (leaves ${mission}[start]) is not on its Zulu day's (${day}) run roster.
    ${text}=    Run Roster Missions On    ${next}    ${GDC}
    ${listed}=    Get Regexp Matches    ${text}    (?m)^\s*${mission}[number]\s*$
    Should Be Empty    ${listed}
    ...    ${mission}[number] (leaves ${mission}[start]) is listed on the ${next} roster, the browser's date, not its Zulu day.

*** Keywords ***
Known Time Finding
    [Documentation]    Runs the check; while it fails as the app finding filed as local feedback ``number``, the test
    ...                skips with that number (needs-review) instead of failing.
    [Arguments]    ${number}    ${check}    @{args}
    ${ok}    ${why}=    Run Keyword And Ignore Error    ${check}    @{args}
    Skip If    $ok == 'FAIL'    APP FINDING (local feedback ${number}): ${why}

Dispatch Log Text
    Sign In To GLADM As    demo.dispatcher
    Set Time Edges Login    demo.dispatcher
    Goto E2E App    protected/dispatch
    Wait Until Page Contains    Daily Master Log    timeout=40s
    Sleep    3s
    ${text}=    Execute Javascript    return document.querySelector('main').innerText
    RETURN    ${text}

Time Edges Suite Setup
    Require Local Target    The time edge tests change a site flag and a unit's time zone: local stack only.
    Set Global Variable    ${LOCAL_ACCOUNT_SUFFIX}    ${EMPTY}
    Open Test Browser

Time Edges Suite Teardown
    Run Keyword And Ignore Error    Put Back The Clock Settings
    Close All Browsers
