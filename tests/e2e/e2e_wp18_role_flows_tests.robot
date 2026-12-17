*** Settings ***
Documentation     WP-18 step 3: workflows handed between real roles. The other suites walk GLADM's workflows as demo.all,
...               whose System Support role passes every step rule; here each step is taken by the login GLADM's rules
...               name for it, and the logins next to it are checked to be neither offered the step nor able to force
...               it (a 403 with the rule's code, the record unchanged).
...               TMR: demo.dispatcher (1st DSB GDC) drafts a TMR supported by 1-DSB and may only send it to its
...               Supervisor (7b); demo.unitsupervisor (1-DSB, above GDC) submits it on and, as the supporting unit's
...               UMCC watch, acknowledges and reviews it (R1); demo.citationmanager (1-DSB, no Supervisor or Manager
...               role) may not review or decline it, nor start a mission; the requester's dispatcher puts it on a
...               mission.
...               ADLOG GTR: demo.generaluser (1st Marine Regiment) drafts it and its Supervisor demo.bsowner submits it;
...               I MEF's G-4 (demo.mefg4manager) reviews it and sends it to the battlespaces on its route, each decided
...               only by a Unit supervisor of the battlespace's commanding unit (demo.bsowner, demo.unitsupervisor);
...               an I MEF Unit supervisor (demo.flow.mefsupervisor, from scripts/add_local_scope_accounts.py) sends it
...               to the MMCC, and only the MMCC (FSSE in I MEF: demo.mmcc) approves it.
...               LSR: demo.generaluser submits it to 1-DSB, whose Supervisor (demo.unitsupervisor) alone forwards
...               it, pulls it back, approves it and puts it on a new TMR, which the requester can follow.
...               Mishap report: demo.safetymanager and demo.mishapmanager (1-DSB) complete and reopen a GDC report;
...               view-only, outside-the-tree and stale-page attempts are refused, and a Completed report changes only by
...               reopening it (no edit, no override, no delete but System Support's).
...               Each login has its own browser, signed in once. The steps are in resources/RoleFlows.py.
...               Local only: the requests and mission are made by the test and removed at the end.
Library           ../../resources/RoleFlows.py
Resource          ../../resources/common.resource
Resource          ../../resources/local_stack.resource
Resource          ../../resources/pages/login_page.resource
Suite Setup       Role Flows Suite Setup
Suite Teardown    Close Role Flow Browsers
Test Tags         e2e    e2e_wp18_role_flows    wp-18    no_split    local_only

*** Test Cases ***
A TMR Is Handed From Requester To Supervisor To Supporting Unit To Mission
    [Documentation]    One TMR walked through Draft, Supervisor Review, Submitted, Acknowledged, Reviewed and Assigned to
    ...                mission, each step by its own role, the wrong roles refused at each.
    ${tmr}=    Requester Drafts A TMR For 1-DSB
    TMR Goes To The Requester's Supervisor First    ${tmr}
    Only The Supporting Unit's Watch Reviews The TMR    ${tmr}
    ${mission}=    A Dispatcher Puts The Reviewed TMR On A Mission    ${tmr}
    The Mission Is Planned, Approved, Dispatched And Completed By Its Roles    ${mission}    ${tmr}
    [Teardown]    Remove Role Flow Records

An ADLOG GTR Is Handed Through The Battlespace Commanders And The MMCC
    [Documentation]    One ADLOG GTR walked through Supervisor Review, Submitted, Acknowledged, In Review, Submitted to
    ...                Battlespaces, Battlespace Reviews Complete, MMCC Review and Approved, each step by its own role
    ...                and unit, the wrong ones refused at each (seed README "GTR review logins").
    ${gtr}=    Requester Drafts An ADLOG GTR Across Both Camp Pendleton Battlespaces
    GTR Goes Through The Requester's Supervisor To I MEF    ${gtr}
    Each Battlespace Commander Approves Only Their Own Battlespace    ${gtr}
    Only The MMCC Approves The GTR    ${gtr}
    [Teardown]    Remove Role Flow Records

An LSR Is Approved And Put On A TMR By The Supporting Unit's Supervisor Only
    [Documentation]    One LSR submitted by 1st Marine Regiment to 1-DSB, forwarded to I MEF and pulled back, approved and
    ...                put on a new TMR by 1-DSB's Supervisor, the requesting side and the wrong roles refused (J16).
    ${lsr}=    Requester Submits An LSR To 1-DSB
    Only The Supporting Unit's Supervisor Forwards, Pulls Back And Approves The LSR    ${lsr}
    The Supporting Unit Puts The Approved LSR On A New TMR    ${lsr}
    [Teardown]    Remove Role Flow Records

A Mishap Report Is Completed And Reopened By Its Unit's Safety Roles Only
    [Documentation]    One mishap report drafted, completed and reopened by the Safety and Mishap managers above its unit,
    ...                the view-only, outside and stale-page logins refused, the report unchanged by each refusal.
    ${mishap}=    Safety Manager Drafts A Mishap Report For GDC
    Only A Safety Or Mishap Manager Of Its Unit Tree Completes The Mishap Report    ${mishap}
    A Completed Mishap Report Is Changed Only By Reopening It    ${mishap}
    [Teardown]    Remove Role Flow Records

*** Keywords ***
Role Flows Suite Setup
    Require Local Target    The role flows make records: local stack only.
    # Single-role demo logins have no parallel-slot copies (the suite is no_split).
    Set Global Variable    ${LOCAL_ACCOUNT_SUFFIX}    ${EMPTY}
