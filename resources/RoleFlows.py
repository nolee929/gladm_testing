"""WP-18 step 3: workflows handed between real roles. The other suites walk GLADM's workflows as demo.all, whose System
Support role passes every step rule; here each step is taken by the login GLADM's rules name for it, and the logins
next to it (the same request, the wrong side or the wrong role) are checked to be neither offered the step nor able to
force it.

Each login gets its own browser, signed in once (the local gateway allows 30 sign-ins in 15 minutes), and the calls go
through that browser's session, with GLADM's CSRF header, as the app's own do.

The TMR flow (server: requests/workflow/TmrWorkflow.kt, TmrWorkflowService.kt, RequestFlowRoles.kt):
- requester demo.dispatcher (1st DSB GDC: Dispatcher, General user), who drafts the TMR;
- demo.unitsupervisor (1-DSB, GDC's parent: Unit supervisor), the requester's Supervisor (7b: a TMR goes to the
  requester's Supervisor first, who submits it on) and, the TMR being supported by 1-DSB, the supporting unit's UMCC
  watch (R1: Reviewed for Approval, Task, Forward, Decline and Split are a Supervisor's or Manager's);
- demo.citationmanager (1-DSB: Citation manager, General user): on the supporting unit, without a watch role.

The ADLOG GTR flow (requests/workflow/GtrChain.kt, BattlespaceReviewService.kt, RequestWorkflowGuard.kt; configured
steps in workflow "ADLOG GTR"; journey J05; the seed README's "GTR review logins"):
- requester demo.generaluser (1st Marine Regiment: General user) sends it to Supervisor Review; demo.bsowner (same
  unit, + Unit supervisor) submits it to higher;
- the supporting unit's demo.mefg4manager (I MEF: MEF G-4 manager) acknowledges, reviews and sends it to the
  battlespaces;
- each battlespace on the route is decided by a Unit supervisor of its commanding unit: demo.bsowner (North),
  demo.unitsupervisor (1-DSB, South); demo.bsowner then completes the battlespace review;
- a Unit supervisor of the supporting unit sends it to the MMCC: demo.flow.mefsupervisor, a local login
  (scripts/add_local_scope_accounts.py), since no seeded login is one (J05 step 10 was blocked by that);
- the MMCC (R5: FSSE in the GTR's MMCC unit, I MEF) approves it: demo.mmcc.

The mishap report flow: demo.safetymanager and demo.mishapmanager (1-DSB) complete and reopen a GDC report (their unit
tree); demo.citationmanager may only view it; demo.scope.outside (CLB-1, both mishap roles) is outside the tree.
The LSR flow: demo.generaluser submits an LSR to 1-DSB; demo.unitsupervisor forwards it to I MEF, pulls it back,
approves it and puts it on a new TMR (J16).
Local only: the flows make their records (requests, a mission, a mishap report) and remove them at the end.
"""
from __future__ import annotations

import json
from urllib.parse import quote, urlparse

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn

GDC, DSB = 900000025, 19
REQUESTER, SUPERVISOR, NO_WATCH = "demo.dispatcher", "demo.unitsupervisor", "demo.citationmanager"
SYSTEM_SUPPORT = "demo.systemsupportpersonnel"  # removes what cannot go back to Draft
TEMPLATE = 900000304  # a seeded TMR whose places and cargo the new one copies
PURPOSE = "WP-18 role flow test (removed at the end)"
REASON = "WP-18 role flow test"
DRAFT, SUBMITTED, ACKNOWLEDGED, REVIEWED = 0, 30, 31, 40
SUPERVISOR_REVIEW, ON_MISSION, DECLINED = 32, 50, 20

# The ADLOG GTR flow (seed README "GTR review logins"; configured steps in workflows "ADLOG GTR", R5 in GtrChain.kt).
GTR_REQUESTER, GTR_SUPERVISOR = "demo.generaluser", "demo.bsowner"  # 1st Marine Regiment: General user; + Unit supervisor
MEF_G4, MMCC = "demo.mefg4manager", "demo.mmcc"  # I MEF: MEF G-4 manager (the supporting unit); FSSE (I MEF's MMCC)
SOUTH_COMMANDER = SUPERVISOR  # demo.unitsupervisor, 1-DSB: commands Camp Pendleton South
# I MEF: General user + Unit supervisor, made by scripts/add_local_scope_accounts.py (no seeded login is one: J05 step 10)
MEF_SUPERVISOR = "demo.flow.mefsupervisor"
MAR_REG, I_MEF, ADLOG = 4, 2, 1
GTR_TEMPLATE = 900000082  # a seeded Draft GTR of 1/1 (in 1st Marine Regiment, so its requester may read it)
GTR_ROUTE = [900000002, 900000004, 900000013]  # Chappo .. Margarita - Las Pulgas: both Camp Pendleton battlespaces
NORTH, SOUTH = 900000001, 900000002  # commanded by 1st Marine Regiment (demo.bsowner) and 1-DSB (demo.unitsupervisor)
IN_REVIEW, TO_BATTLESPACES, BATTLESPACES_DONE, MMCC_REVIEW, GTR_APPROVED = 35, 36, 37, 410, 430

# The mishap report flow (mishap/workflow/MishapActionsService.kt, safety/SafetyAccess.kt; workflow "MISHAP": Draft
# -> Complete -> Completed -> Reopen Mishap -> Draft, each for SAFETYMANAGER or MISHAPMANAGER(SNCO&CO)).
SAFETY, MISHAP_MANAGER = "demo.safetymanager", "demo.mishapmanager"  # 1-DSB: create and edit mishap reports
VIEW_ONLY = NO_WATCH  # demo.citationmanager, 1-DSB: may view mishap reports, not create or change them
OUTSIDE_SAFETY = "demo.scope.outside"  # CLB-1, outside GDC's tree, with both mishap roles
MISHAP_TEMPLATE = 900000003  # a seeded Draft mishap report of 1st DSB GDC (below 1-DSB)
COMPLETED = 70
DISPATCHER_OF_MISSION = REQUESTER  # demo.dispatcher, GDC: the mission's owning unit

# The LSR flow (journey J16; workflow "LSR"; RequestWorkflowGuard.kt forwardLsr): a General user of 1st Marine Regiment
# submits it to 1-DSB, whose Supervisor may forward it (and pull it back), approves it and assigns it to a TMR.
LSR_TEMPLATE = 900000598  # a seeded Submitted LSR of 1/1 (in 1st Marine Regiment)
LSR_APPROVED, LSR_FORWARDED, LSR_ON_TMR = 430, 900, 1002

# The TMR's mission (mission/workflow/MissionActionsService.kt, MissionWorkflowRoles.kt; journeys J02, J08): the GDC
# dispatcher plans and dispatches it; Approve Mission is a Unit supervisor's (MTC/MTO title, or untitled).
M_DRAFT, M_PLANNED, M_AWAITING, M_PENDING, M_EN_ROUTE, M_COMPLETE = 0, 10, 230, 240, 250, 70
CREW = "WP-18 role flow"

_FETCH = r"""
const [method, path, body, done] = [arguments[0], arguments[1], arguments[2], arguments[arguments.length - 1]];
const headers = {Accept: 'application/json, */*;q=0.5'};
const token = (window.GLADM_CONFIG || {}).csrfToken; if (token && method !== 'GET') headers['X-GLADM-CSRF'] = token;
if (body !== null) headers['Content-Type'] = 'application/json';
fetch('/sgen-tcp-api' + path, {method, credentials: 'include', headers, body: body === null ? undefined : body})
  .then(async r => done([r.status, await r.text()])).catch(e => done([0, String(e)]));
"""


@library(scope="GLOBAL")
class RoleFlows:
    def __init__(self):
        self.browsers: dict[str, str] = {}
        self.who: str | None = None
        self.made: list[tuple[str, int, str]] = []  # (kind, id, maker): removed newest first

    # ------------------------------------------------------------------ plumbing

    def _sl(self):
        return BuiltIn().get_library_instance("SeleniumLibrary")

    def _as(self, who: str):
        """Switches to ``who``'s browser, opening it and signing in the first time."""
        if self.who == who:
            return
        if who in self.browsers:
            self._sl().switch_browser(self.browsers[who])
        else:
            BuiltIn().run_keyword("Open Test Browser")
            BuiltIn().run_keyword("Sign In To GLADM As", who)
            self.browsers[who] = self._sl().get_browser_ids()[-1]
        self.who = who
        if BuiltIn().get_variable_value("${TARGET}", "live") != "local" or \
                urlparse(self._sl().driver.current_url).hostname not in ("localhost", "127.0.0.1"):
            raise AssertionError("The role flows make records: local stack only.")

    def _call(self, method: str, path: str, body=None):
        status, text = self._sl().driver.execute_async_script(_FETCH, method, path, None if body is None else json.dumps(body))
        try:
            parsed = json.loads(text) if text else None
        except ValueError:
            parsed = None
        logger.info(f"{self.who}: {method} {path} -> {status} {text[:300]}")
        return status, parsed, text

    def _tmr(self, rid: int) -> dict:
        status, body, text = self._call("GET", f"/transportation-requests/{rid}")
        if status != 200:
            raise AssertionError(f"{self.who} cannot read request {rid}: {status} {text[:200]}")
        return body

    def _offered(self, rid: int) -> dict[str, int]:
        """The steps the signed-in login is offered on the TMR, as {action: to status}."""
        status, body, text = self._call("GET", f"/transportation-requests/{rid}/workflow")
        if status != 200:
            raise AssertionError(f"{self.who} cannot read request {rid}'s steps: {status} {text[:200]}")
        return {a.get("action"): a.get("toStatusId") for a in (body or {}).get("actions") or []}

    def _put_step(self, rid: int, to: int, action: str, extra: dict | None = None):
        """Saves the TMR whole with status ``to`` and the step's name, as the app's status steps do."""
        body = dict(self._tmr(rid))
        body["status"] = {**(body.get("status") or {}), "id": to}
        body.update(workflowAction=action, reason=REASON)
        body.update(extra or {})
        return self._call("PUT", f"/transportation-requests/{rid}", body)

    def _status(self, rid: int) -> int:
        return (self._tmr(rid).get("status") or {}).get("id")

    # ------------------------------------------------------------------ checks

    def _must_take(self, who: str, rid: int, action: str, to: int, extra: dict | None = None):
        self._as(who)
        offered = self._offered(rid)
        if offered.get(action) != to:
            raise AssertionError(f"{who} is not offered {action} (to status {to}) on request {rid}: offered {offered}")
        status, _, text = self._put_step(rid, to, action, extra)
        if status >= 300:
            raise AssertionError(f"{who}'s {action} of request {rid} was refused: {status} {text[:200]}")
        now = self._status(rid)
        if now != to:
            raise AssertionError(f"{who}'s {action} of request {rid} answered {status} but its status is {now}, not {to}")

    def _must_not_take(self, who: str, rid: int, action: str, to: int, code: str | None = None, refused: int = 403):
        """``who`` is not offered ``action``, and forcing it is refused (``refused``, with ``code`` when given); the
        request stays."""
        self._as(who)
        before = self._status(rid)
        offered = self._offered(rid)
        if offered.get(action) == to:
            raise AssertionError(f"APP BUG: {who} is offered {action} on request {rid}, a step GLADM's rules give to "
                                 f"someone else: offered {offered}")
        status, body, text = self._put_step(rid, to, action)
        if 200 <= status < 300:
            raise AssertionError(f"APP BUG: {who} took {action} on request {rid} (status {before} -> {to}), a step "
                                 f"GLADM's rules give to someone else: {status} {text[:200]}")
        got = (body or {}).get("code") if isinstance(body, dict) else None
        if status != refused or (code and got != code):
            raise AssertionError(f"{who}'s forced {action} on request {rid} was refused, but not as expected "
                                 f"(expected {refused} {code or ''}, got {status} {got}): {text[:200]}")
        now = self._status(rid)
        if now != before:
            raise AssertionError(f"APP BUG: {who}'s refused {action} still moved request {rid} from {before} to {now}")
        logger.info(f"{who} may not {action} request {rid}: {status} {got}")

    # ------------------------------------------------------------------ keywords

    def _draft(self, who: str, template: int, kind: str, overrides: dict) -> int:
        """``who`` drafts a request copying seeded request ``template``'s places and cargo, with ``overrides``.
        Remembered for Remove Role Flow Records. Returns its id."""
        self._as(who)
        status, src, text = self._call("GET", f"/transportation-requests/{template}")
        if status != 200:
            raise AssertionError(f"{who} cannot read {kind} {template} to copy it: {status} {text[:200]}")
        drop = ("id", "id_uuid", "idUuid", "tmrNumber", "requestId")
        body = {k: v for k, v in src.items() if k not in drop + ("requestNumber", "createdAt", "updatedAt", "mission",
                                                                  "associatedMissions", "tmrVersionNumber",
                                                                  "battlespaces", "requestingUnitName")}
        for k in ("cargo", "lineItems"):
            if isinstance(body.get(k), list):
                body[k] = [{kk: vv for kk, vv in row.items() if kk not in drop} for row in body[k]]
        body.update(status={"id": DRAFT, "name": "Draft"}, assignedToMission=False, assignedToTmr=False,
                    acknowledgedReview=False, forwarded=False, split=False, declined=False, changeSubmitted=False,
                    commentAdded=False, purpose=PURPOSE)
        body.update(overrides)
        status, made, text = self._call("POST", "/transportation-requests", body)
        if status not in (200, 201) or not (made or {}).get("id"):
            raise AssertionError(f"{who} could not draft a {kind}: {status} {text[:300]}")
        rid = int(made["id"])
        self.made.append(("request", rid, who))
        logger.info(f"Made {kind} {rid} ({made.get('requestNumber')}) as {who}.")
        return rid

    @keyword("Requester Drafts A TMR For 1-DSB")
    def draft_tmr(self) -> int:
        """demo.dispatcher drafts a TMR for GDC, supported by 1-DSB (a copy of seeded TMR 900000304's places and
        cargo). Remembered for Remove Role Flow Records. Returns its id."""
        return self._draft(REQUESTER, TEMPLATE, "TMR", dict(
            requestingUnit={"id": GDC}, originatingUnit={"id": GDC}, createdByUnit={"id": GDC},
            supportingUnit={"id": DSB}))

    @keyword("TMR Goes To The Requester's Supervisor First")
    def supervisor_first(self, rid):
        """7b: the requester (no Supervisor role) may only send it to their Supervisor; neither they nor a login of the
        supporting unit may submit it on; the requester's Supervisor (a unit above) does."""
        rid = int(rid)
        self._must_not_take(REQUESTER, rid, "SUBMIT", SUBMITTED, "TMR_SEND_TO_SUPERVISOR")
        self._must_take(REQUESTER, rid, "SUBMIT", SUPERVISOR_REVIEW)
        self._must_not_take(REQUESTER, rid, "SUBMIT", SUBMITTED, "TMR_SEND_TO_SUPERVISOR")
        self._must_not_take(NO_WATCH, rid, "SUBMIT", SUBMITTED, "TMR_ROLE_NOT_ALLOWED")
        self._must_take(SUPERVISOR, rid, "SUBMIT", SUBMITTED)

    @keyword("Only The Supporting Unit's Watch Reviews The TMR")
    def watch_reviews(self, rid):
        """The supporting unit acknowledges (the requester may not); Reviewed for Approval and Decline are the UMCC
        watch's (R1): not the requester's (wrong side), not a supporting-unit login without a Supervisor or Manager
        role; the Supervisor reviews it."""
        rid = int(rid)
        self._must_not_take(REQUESTER, rid, "ACKNOWLEDGE", ACKNOWLEDGED, "TMR_ROLE_NOT_ALLOWED")
        self._must_take(SUPERVISOR, rid, "ACKNOWLEDGE", ACKNOWLEDGED)
        self._must_not_take(NO_WATCH, rid, "REVIEW", REVIEWED, "REQUEST_ROLE_REQUIRED")
        self._must_not_take(NO_WATCH, rid, "DECLINE", DECLINED, "REQUEST_ROLE_REQUIRED")
        self._must_not_take(REQUESTER, rid, "REVIEW", REVIEWED, "TMR_ROLE_NOT_ALLOWED")
        self._must_take(SUPERVISOR, rid, "REVIEW", REVIEWED)

    @keyword("A Dispatcher Puts The Reviewed TMR On A Mission")
    def onto_mission(self, rid):
        """A login without mission rights (the citation manager) cannot even start the mission; the requesting unit's
        dispatcher makes one with the TMR on it (the planner's step, Reviewed TMRs): the TMR is Assigned to mission,
        and the supporting unit's Supervisor can read the mission. Returns the mission's id."""
        rid = int(rid)
        self._as(NO_WATCH)
        status, _, text = self._call("GET", f"/missions/prefill?tmrIds={rid}")
        if status != 403:
            raise AssertionError(f"APP BUG: {NO_WATCH} (no mission role) got the mission form for TMR {rid}: "
                                 f"{status} {text[:200]}")
        self._as(REQUESTER)
        status, pre, text = self._call("GET", f"/missions/prefill?tmrIds={rid}")
        if status != 200:
            raise AssertionError(f"{REQUESTER} cannot start a mission for TMR {rid}: {status} {text[:200]}")
        body = {"status": {"id": 0}, "bin": {"id": 2}, "assignmentStatus": "Draft", "trackingType": {"id": 1},
                "organization": {"id": pre["organizationId"]},
                "priority": {"id": pre["priorityId"]} if pre.get("priorityId") else None,
                "departureTime": pre.get("departureTime"), "missionDuration": pre.get("missionDuration"),
                "commander": pre.get("commander"), "requestedBy": pre.get("requestedBy"),
                "reportTo": pre.get("reportTo"), "destination": pre.get("destination"), "purpose": PURPOSE,
                "fieldMissionFlag": False, "automaticClosure": False, "aDriverRequired": False, "tmrIds": [rid]}
        self._as(NO_WATCH)
        status, _, text = self._call("POST", "/missions", body)
        if status != 403:
            raise AssertionError(f"APP BUG: {NO_WATCH} (no mission role) creating a mission for TMR {rid}: "
                                 f"{status} {text[:200]}")
        self._as(REQUESTER)
        status, made, text = self._call("POST", "/missions", body)
        if status not in (200, 201):
            raise AssertionError(f"{REQUESTER} could not make a mission for TMR {rid}: {status} {text[:200]}")
        mid = int(made["id"])
        self.made.append(("mission", mid, REQUESTER))
        now = self._status(rid)
        if now != ON_MISSION:
            raise AssertionError(f"TMR {rid} is at status {now} after the mission was made, not {ON_MISSION}")
        self._as(SUPERVISOR)
        status, _, text = self._call("GET", f"/missions/{mid}")
        if status != 200:
            raise AssertionError(f"The supporting unit's {SUPERVISOR} cannot read mission {mid}: {status} {text[:160]}")
        return mid

    # ------------------------------------------------------------------ GTR

    def _battlespace_rows(self, rid: int) -> dict[int, dict]:
        """The GTR's battlespace review rows, by battlespace id."""
        status, rows, text = self._call("GET", f"/transportation-requests/{rid}/gtr-battlespaces")
        if status != 200:
            raise AssertionError(f"{self.who} cannot read GTR {rid}'s battlespace reviews: {status} {text[:200]}")
        return {int((r.get("battlespace") or {}).get("id") or r.get("battlespaceId")): r for r in rows or []}

    def _decide(self, rid: int, battlespace: int, decision: str = "APPROVED"):
        row = self._battlespace_rows(rid)[battlespace]
        return row, self._call("PUT", "/transportation-requests/battlespace-review/update",
                               {"id": row["id"], "status": decision, "reason": REASON})

    def _must_decide(self, who: str, rid: int, battlespace: int):
        self._as(who)
        row, (status, _, text) = self._decide(rid, battlespace)
        if status >= 300:
            raise AssertionError(f"{who}'s approval of battlespace {battlespace} on GTR {rid} was refused: "
                                 f"{status} {text[:200]}")
        now = self._battlespace_rows(rid)[battlespace].get("status")
        if now != "APPROVED":
            raise AssertionError(f"{who} approved battlespace {battlespace} on GTR {rid}, but the row reads {now}")

    def _must_not_decide(self, who: str, rid: int, battlespace: int, code: str):
        """``who`` is not offered the battlespace's decision (canDecide false), and forcing it is refused with ``code``,
        the row unchanged."""
        self._as(who)
        row = self._battlespace_rows(rid)[battlespace]
        if row.get("canDecide"):
            raise AssertionError(f"APP BUG: {who} is offered battlespace {battlespace}'s decision on GTR {rid}: {row}")
        _, (status, body, text) = self._decide(rid, battlespace)
        got = (body or {}).get("code") if isinstance(body, dict) else None
        if 200 <= status < 300:
            raise AssertionError(f"APP BUG: {who} decided battlespace {battlespace} on GTR {rid}: {text[:200]}")
        if status != 403 or got != code:
            raise AssertionError(f"{who}'s forced decision of battlespace {battlespace} on GTR {rid} was refused, but "
                                 f"not as expected (403 {code}, got {status} {got}): {text[:200]}")
        now = self._battlespace_rows(rid)[battlespace].get("status")
        if now != row.get("status"):
            raise AssertionError(f"APP BUG: {who}'s refused decision still moved battlespace {battlespace} on GTR "
                                 f"{rid} from {row.get('status')} to {now}")
        logger.info(f"{who} may not decide battlespace {battlespace} on GTR {rid}: {status} {got}")

    @keyword("Requester Drafts An ADLOG GTR Across Both Camp Pendleton Battlespaces")
    def draft_gtr(self) -> int:
        """demo.generaluser drafts an ADLOG GTR for 1st Marine Regiment, supported by I MEF, over a route through both
        Camp Pendleton battlespaces (a copy of seeded GTR 900000082's places and cargo). Returns its id."""
        rid = self._draft(GTR_REQUESTER, GTR_TEMPLATE, "GTR", dict(
            type="GTR", requestingUnit={"id": MAR_REG}, originatingUnit={"id": MAR_REG},
            createdByUnit={"id": MAR_REG}, supportingUnit={"id": I_MEF}, convoyClassification={"id": ADLOG},
            routeSegments=[{"id": i} for i in GTR_ROUTE]))
        # The review rows follow the route on a save (PUT; GtrMovementChange.syncReviews), not on the create.
        status, _, text = self._call("PUT", f"/transportation-requests/{rid}", self._tmr(rid))
        if status >= 300:
            raise AssertionError(f"{GTR_REQUESTER} could not save GTR {rid}: {status} {text[:200]}")
        rows = self._battlespace_rows(rid)
        if not {NORTH, SOUTH} <= set(rows):
            raise AssertionError(f"GTR {rid}'s route should need both Camp Pendleton reviews: rows {rows}")
        return rid

    @keyword("GTR Goes Through The Requester's Supervisor To I MEF")
    def gtr_to_supporting(self, rid):
        """The requester may only send it to their Supervisor, who submits it to higher; the supporting unit (I MEF
        G-4) acknowledges, reviews and sends it to the battlespaces. The requester cannot take the G-4's steps; I MEF's
        MMCC login (FSSE, no MEF G-4 role) cannot either."""
        rid = int(rid)
        self._must_take(GTR_REQUESTER, rid, "SUBMIT", SUPERVISOR_REVIEW)
        self._must_not_take(GTR_REQUESTER, rid, "SUBMIT_TO_HIGHER", SUBMITTED, "REQUEST_ROLE_REQUIRED")
        self._must_take(GTR_SUPERVISOR, rid, "SUBMIT_TO_HIGHER", SUBMITTED)
        self._must_not_take(GTR_REQUESTER, rid, "ACKNOWLEDGE", ACKNOWLEDGED, "REQUEST_ROLE_REQUIRED")
        self._must_take(MEF_G4, rid, "ACKNOWLEDGE", ACKNOWLEDGED)
        self._must_take(MEF_G4, rid, "BEGIN_REVIEW", IN_REVIEW)
        self._must_not_take(MMCC, rid, "SUBMIT_TO_BATTLESPACES", TO_BATTLESPACES, "REQUEST_ROLE_REQUIRED")
        self._must_take(MEF_G4, rid, "SUBMIT_TO_BATTLESPACES", TO_BATTLESPACES)

    @keyword("Each Battlespace Commander Approves Only Their Own Battlespace")
    def battlespaces(self, rid):
        """SV6/G2a: a battlespace's review is decided by a unit supervisor of its commanding unit: demo.bsowner (1st
        Marine Regiment) for North, demo.unitsupervisor (1-DSB) for South. Neither may decide the other's; the
        requester, in the North's commanding unit but not a unit supervisor, may decide neither. Once both are
        approved the requesting unit's supervisor completes the review. Sending it to the MMCC is then a Unit
        supervisor's of the supporting unit (I MEF; journey J05): not the requesting unit's supervisor, not the I MEF
        G-4 (no Unit supervisor role)."""
        rid = int(rid)
        self._must_not_decide(GTR_REQUESTER, rid, NORTH, "GTR_BATTLESPACE_NOT_YOUR_ROLE")
        self._must_not_decide(GTR_SUPERVISOR, rid, SOUTH, "GTR_BATTLESPACE_NOT_YOUR_UNIT")
        self._must_not_decide(SOUTH_COMMANDER, rid, NORTH, "GTR_BATTLESPACE_NOT_YOUR_UNIT")
        self._must_decide(GTR_SUPERVISOR, rid, NORTH)
        self._must_decide(SOUTH_COMMANDER, rid, SOUTH)
        self._must_not_take(GTR_REQUESTER, rid, "COMPLETE_BATTLESPACE_REVIEW", BATTLESPACES_DONE,
                            "REQUEST_ROLE_REQUIRED")
        self._must_take(GTR_SUPERVISOR, rid, "COMPLETE_BATTLESPACE_REVIEW", BATTLESPACES_DONE)
        self._must_not_take(GTR_SUPERVISOR, rid, "SUBMIT_TO_MMCC", MMCC_REVIEW, "REQUEST_PARTY_NOT_ALLOWED")
        self._must_not_take(MEF_G4, rid, "SUBMIT_TO_MMCC", MMCC_REVIEW, "REQUEST_ROLE_REQUIRED")
        self._must_take(MEF_SUPERVISOR, rid, "SUBMIT_TO_MMCC", MMCC_REVIEW)

    @keyword("Only The MMCC Approves The GTR")
    def mmcc_approves(self, rid):
        """R5: at MMCC Review, Approve and Deny are the MMCC's: FSSE in the GTR's MMCC unit (I MEF). The I MEF G-4
        (the right unit, no FSSE) and the requesting unit's supervisor are refused; demo.mmcc approves it."""
        rid = int(rid)
        self._must_not_take(MEF_G4, rid, "APPROVE", GTR_APPROVED, "REQUEST_ROLE_REQUIRED")
        self._must_not_take(MEF_G4, rid, "REJECT", 200, "REQUEST_ROLE_REQUIRED")
        self._must_not_take(GTR_SUPERVISOR, rid, "APPROVE", GTR_APPROVED, "REQUEST_PARTY_NOT_ALLOWED")
        self._must_take(MMCC, rid, "APPROVE", GTR_APPROVED)

    # ------------------------------------------------------------------ mishap report

    def _mishap(self, mid: int) -> dict:
        status, body, text = self._call("GET", f"/mishaps/{mid}")
        if status != 200:
            raise AssertionError(f"{self.who} cannot read mishap report {mid}: {status} {text[:200]}")
        return body

    def _mishap_status(self, mid: int) -> int:
        self._as(SAFETY)
        return (self._mishap(mid).get("statusType") or {}).get("id")

    def _mishap_steps(self, mid: int) -> dict[str, dict]:
        """GET /mishaps/{id}/actions as the signed-in login: the STATUS steps by label."""
        status, body, text = self._call("GET", f"/mishaps/{mid}/actions")
        if status != 200:
            raise AssertionError(f"{self.who} cannot read mishap report {mid}'s steps: {status} {text[:200]}")
        return {a["label"]: a for a in (body or {}).get("actions") or [] if a.get("action") == "STATUS"}

    def _post_mishap_step(self, mid: int, action_id: int, expected: int):
        return self._call("POST", f"/mishaps/{mid}/actions/{action_id}", {"expectedStatusId": expected})

    def _must_take_mishap(self, who: str, mid: int, label: str, to: int):
        self._as(who)
        before = self._mishap_status(mid) if who == SAFETY else None
        self._as(who)
        step = self._mishap_steps(mid).get(label)
        if not step or not step.get("enabled") or step.get("toStatusId") != to:
            raise AssertionError(f"{who} is not offered {label} (to status {to}) on mishap report {mid}: {step}")
        status, _, text = self._post_mishap_step(mid, step["workflowActionId"], before if before is not None else
                                                 (self._mishap(mid).get("statusType") or {}).get("id"))
        if status >= 300:
            raise AssertionError(f"{who}'s {label} of mishap report {mid} was refused: {status} {text[:200]}")
        now = self._mishap_status(mid)
        if now != to:
            raise AssertionError(f"{who}'s {label} of mishap report {mid} answered {status}, but its status is {now}")

    def _must_refuse(self, who: str, mid: int, what: str, call, expect: int, code: str | None = None,
                     says: str | None = None):
        """``call()`` (as ``who``) is refused with ``expect`` (and ``code``, and text ``says``) and leaves the report
        as it was."""
        before = self._mishap_status(mid)
        self._as(SAFETY)
        kept = self._mishap(mid).get("mishapDescription")
        self._as(who)
        status, body, text = call()
        got = (body or {}).get("code") if isinstance(body, dict) else None
        if 200 <= status < 300:
            raise AssertionError(f"APP BUG: {who} could {what} on mishap report {mid}: {status} {text[:200]}")
        if status != expect or (code and got != code) or (says and says not in text):
            raise AssertionError(f"{who}'s {what} on mishap report {mid} was refused, but not as expected (expected "
                                 f"{expect} {code or ''}, got {status} {got}): {text[:200]}")
        now = self._mishap_status(mid)
        self._as(SAFETY)
        if now != before or self._mishap(mid).get("mishapDescription") != kept:
            raise AssertionError(f"APP BUG: {who}'s refused {what} still changed mishap report {mid}")
        logger.info(f"{who} may not {what} on mishap report {mid}: {status} {got}")

    @keyword("Safety Manager Drafts A Mishap Report For GDC")
    def draft_mishap(self) -> int:
        """demo.citationmanager (view only) may not create a mishap report; demo.safetymanager (1-DSB, GDC's parent)
        drafts one for GDC, a copy of seeded Draft report 900000003. Returns its id."""
        self._as(SAFETY)
        src = self._mishap(MISHAP_TEMPLATE)
        drop = ("id", "mishapNumber", "createdAt", "updatedAt", "createdBy", "updatedBy", "numFiles", "statusReason")
        body = {k: v for k, v in src.items() if k not in drop}
        body.update(mishapDescription=PURPOSE, statusType={"id": DRAFT}, archived=False)
        self._as(VIEW_ONLY)
        status, _, text = self._call("POST", "/mishaps", body)
        if 200 <= status < 300:
            raise AssertionError(f"APP BUG: {VIEW_ONLY} (view only) created a mishap report: {text[:200]}")
        if status != 403:
            raise AssertionError(f"{VIEW_ONLY}'s create was refused, but not as a permission refusal: {status} "
                                 f"{text[:200]}")
        self._as(SAFETY)
        status, made, text = self._call("POST", "/mishaps", body)
        if status not in (200, 201) or not (made or {}).get("id"):
            raise AssertionError(f"{SAFETY} could not draft a mishap report: {status} {text[:300]}")
        mid = int(made["id"])
        self.made.append(("mishap", mid, SAFETY))
        logger.info(f"Made mishap report {mid} ({made.get('mishapNumber')}) as {SAFETY}.")
        return mid

    @keyword("Only A Safety Or Mishap Manager Of Its Unit Tree Completes The Mishap Report")
    def complete_mishap(self, mid):
        """The view-only login is offered Complete disabled (MISHAP_PERMISSION_REQUIRED) and forcing it is refused; a
        Safety manager of CLB-1 (outside GDC's tree) can neither see the report nor complete it; demo.safetymanager
        completes it. demo.mishapmanager, who opened it as Draft before that, then sends Complete again: 409
        MISHAP_STATUS_CHANGED (of two people acting at once only the first wins)."""
        mid = int(mid)
        self._as(SAFETY)
        complete = self._mishap_steps(mid)["Complete"]
        self._as(VIEW_ONLY)
        offered = self._mishap_steps(mid).get("Complete") or {}
        if offered.get("enabled") or (offered.get("refusal") or {}).get("code") != "MISHAP_PERMISSION_REQUIRED":
            raise AssertionError(f"{VIEW_ONLY} should see Complete refused with MISHAP_PERMISSION_REQUIRED: {offered}")
        self._must_refuse(VIEW_ONLY, mid, "Complete",
                          lambda: self._post_mishap_step(mid, complete["workflowActionId"], DRAFT), 403)
        self._as(OUTSIDE_SAFETY)
        status, _, text = self._call("GET", f"/mishaps/{mid}")
        if status not in (403, 404):
            raise AssertionError(f"APP BUG: {OUTSIDE_SAFETY} (CLB-1) can read GDC's mishap report {mid}: {status} "
                                 f"{text[:160]}")
        self._must_refuse(OUTSIDE_SAFETY, mid, "Complete",
                          lambda: self._post_mishap_step(mid, complete["workflowActionId"], DRAFT), 403,
                          says="only for your own unit and its subordinate units")
        self._must_take_mishap(SAFETY, mid, "Complete", COMPLETED)
        self._must_refuse(MISHAP_MANAGER, mid, "Complete (seen as Draft)",
                          lambda: self._post_mishap_step(mid, complete["workflowActionId"], DRAFT), 409,
                          "MISHAP_STATUS_CHANGED")

    @keyword("A Completed Mishap Report Is Changed Only By Reopening It")
    def reopen_mishap(self, mid):
        """Completed: the Safety manager's edit is refused (409 MISHAP_NOT_EDITABLE); a status change on the workflow
        override page is System Support's only (403 MISHAP_ROLE_REQUIRED for the Mishap manager); neither manager may
        delete it (System Support only). demo.mishapmanager reopens it, and the Safety manager's edit then saves."""
        mid = int(mid)
        self._as(SAFETY)
        report = self._mishap(mid)
        edited = {**report, "mishapDescription": PURPOSE + " (edited)"}
        self._must_refuse(SAFETY, mid, "edit the Completed report",
                          lambda: self._call("PUT", f"/mishaps/{mid}", edited), 409, "MISHAP_NOT_EDITABLE")
        override = [{**report, "statusType": {"id": DRAFT}, "reason": REASON}]
        self._must_refuse(MISHAP_MANAGER, mid, "override the status",
                          lambda: self._call("PUT", "/mishaps/bulk", override), 403, "MISHAP_ROLE_REQUIRED")
        for who in (SAFETY, MISHAP_MANAGER):
            self._must_refuse(who, mid, "delete the report", lambda: self._call("DELETE", f"/mishaps/{mid}/delete"), 403)
        self._must_take_mishap(MISHAP_MANAGER, mid, "Reopen Mishap", DRAFT)
        self._as(SAFETY)
        status, _, text = self._call("PUT", f"/mishaps/{mid}", {**self._mishap(mid), "mishapDescription":
                                                                 PURPOSE + " (edited)"})
        if status >= 300 or self._mishap(mid).get("mishapDescription") != PURPOSE + " (edited)":
            raise AssertionError(f"{SAFETY}'s edit of reopened mishap report {mid} did not save: {status} {text[:200]}")

    # ------------------------------------------------------------------ the TMR's mission

    def _mission(self, mid: int) -> dict:
        status, body, text = self._call("GET", f"/missions/{mid}")
        if status != 200:
            raise AssertionError(f"{self.who} cannot read mission {mid}: {status} {text[:200]}")
        return body

    def _mission_status(self, mid: int) -> int:
        return (self._mission(mid).get("status") or {}).get("id")

    def _mission_flow(self, mid: int) -> dict:
        status, body, text = self._call("GET", f"/missions/{mid}/workflow")
        if status != 200:
            raise AssertionError(f"{self.who} cannot read mission {mid}'s steps: {status} {text[:200]}")
        return body or {}

    def _mission_step(self, mid: int, kind: str, to: int, unit: int | None = None) -> dict | None:
        for a in self._mission_flow(mid).get("actions") or []:
            if a.get("action") == kind and a.get("toStatusId") == to and (unit is None or a.get("unitId") == unit):
                return a
        return None

    def _run_mission_step(self, mid: int, step: dict, extra: dict | None = None):
        body = {"expectedStatusId": self._mission_status(mid), "reason": REASON, **(extra or {})}
        if step.get("unitId"):
            body["unitId"] = step["unitId"]
        return self._call("POST", f"/missions/{mid}/actions/{step['workflowActionId']}", body)

    def _must_take_mission(self, who: str, mid: int, kind: str, to: int, expect: int | None = None,
                           unit: int | None = None, extra: dict | None = None):
        """``who`` is offered the mission step to ``to`` (enabled) and takes it; the mission is then at ``expect``."""
        self._as(who)
        step = self._mission_step(mid, kind, to, unit)
        if not step or not step.get("enabled"):
            raise AssertionError(f"{who} is not offered the {kind} step to {to} on mission {mid}: {step} "
                                 f"(all: {self._mission_flow(mid)})")
        status, _, text = self._run_mission_step(mid, step, extra)
        if status >= 300:
            raise AssertionError(f"{who}'s {step.get('label')} of mission {mid} was refused: {status} {text[:300]}")
        now = self._mission_status(mid)
        if now != (to if expect is None else expect):
            raise AssertionError(f"{who}'s {step.get('label')} of mission {mid} answered {status}, but the mission is "
                                 f"at {now}")

    def _must_not_take_mission(self, who: str, mid: int, kind: str, to: int, code: str | None = None,
                               refused: int = 403, extra: dict | None = None):
        """``who`` is offered the step disabled (or not at all), and forcing it is refused; the mission stays."""
        self._as(DISPATCHER_OF_MISSION)
        step = self._mission_step(mid, kind, to)
        before = self._mission_status(mid)
        self._as(who)
        mine = self._mission_step(mid, kind, to) if self._call("GET", f"/missions/{mid}")[0] == 200 else None
        if mine and mine.get("enabled"):
            raise AssertionError(f"APP BUG: {who} is offered {step.get('label')} on mission {mid}: {mine}")
        status, body, text = self._run_mission_step(mid, step, extra) if self._call(
            "GET", f"/missions/{mid}")[0] == 200 else self._call(
            "POST", f"/missions/{mid}/actions/{step['workflowActionId']}", {"expectedStatusId": before, **(extra or {})})
        got = (body or {}).get("code") if isinstance(body, dict) else None
        if 200 <= status < 300:
            raise AssertionError(f"APP BUG: {who} took {step.get('label')} on mission {mid}: {text[:200]}")
        if status != refused or (code and got != code):
            raise AssertionError(f"{who}'s forced {step.get('label')} on mission {mid} was refused, but not as expected "
                                 f"(expected {refused} {code or ''}, got {status} {got}): {text[:300]}")
        self._as(DISPATCHER_OF_MISSION)
        if self._mission_status(mid) != before:
            raise AssertionError(f"APP BUG: {who}'s refused {step.get('label')} still moved mission {mid}")
        logger.info(f"{who} may not {step.get('label')} mission {mid}: {status} {got}")

    @staticmethod
    def _rows(body) -> list:
        if isinstance(body, list):
            return body
        for k in ("results", "content", "items", "rows", "data"):
            if isinstance((body or {}).get(k), list):
                return body[k]
        return []

    def _crew_the_mission(self, mid: int, rid: int):
        """The dispatcher puts one load on the mission with a truck and a licensed driver of GDC and the TMR's cargo."""
        self._as(DISPATCHER_OF_MISSION)
        status, trucks, text = self._call("GET", f"/missions/{mid}/candidates/equipment?unitId={GDC}&size=5")
        truck = next(iter(self._rows(trucks)), None)
        if status != 200 or not truck:
            raise AssertionError(f"No truck to put on mission {mid}: {status} {text[:300]}")
        truck_id = truck.get("id") or truck.get("equipmentId")
        status, load, text = self._call("POST", f"/missions/{mid}/loads", {
            "organizationId": GDC, "missionId": mid, "primeMoverId": truck_id, "driverId": None, "aDriverId": None,
            "vmcId": None, "trailerId": None, "tandemId": None, "statusId": None, "dispatchStatusId": None,
            "dispatchStatusDate": None, "destination": None, "reportTo": None, "requestedBy": None, "comments": CREW})
        if status not in (200, 201):
            raise AssertionError(f"{DISPATCHER_OF_MISSION} could not add a load to mission {mid}: {status} {text[:300]}")
        load_id = int(load["id"])
        status, drivers, text = self._call("GET", f"/missions/{mid}/candidates/drivers?loadId={load_id}&size=5")
        driver = next(iter(self._rows(drivers)), None)
        if status != 200 or not driver:
            raise AssertionError(f"No driver for load {load_id} of mission {mid}: {status} {text[:300]}")
        driver_id = driver.get("id") or driver.get("personnelId")
        status, _, text = self._call("PUT", f"/missions/{mid}/loads/assignments", {
            "assignments": [{"loadId": load_id, "driverId": driver_id}], "acceptWarnings": True})
        if status >= 300:
            raise AssertionError(f"{DISPATCHER_OF_MISSION} could not crew load {load_id}: {status} {text[:300]}")
        cargo = [c for c in (self._tmr(rid).get("cargo") or self._tmr(rid).get("lineItems") or []) if c.get("id")]
        rows = [{"cargoItemId": c["id"], "quantity": c.get("cargoQuantity") or c.get("quantity") or 1} for c in cargo]
        if rows:
            # New cargo goes on with the load's own save (loadTmrCargo); lineItem only changes cargo already on it.
            status, now, text = self._call("GET", f"/missions/{mid}/loads/{load_id}")
            if status != 200:
                raise AssertionError(f"{DISPATCHER_OF_MISSION} cannot read load {load_id}: {status} {text[:200]}")
            status, _, text = self._call("PUT", f"/missions/{mid}/loads/{load_id}?overloadReason=" + quote(REASON),
                                         {**now, "loadTmrCargo": [{**r, "loadId": load_id} for r in rows]})
            if status >= 300:
                raise AssertionError(f"{DISPATCHER_OF_MISSION} could not load TMR {rid}'s cargo: {status} "
                                     f"{text[:300]}")
        logger.info(f"Mission {mid}: load {load_id}, truck {truck_id}, driver {driver_id}, cargo {rows}")

    def _master_logs(self, mid: int) -> list:
        status, body, text = self._call("GET", f"/master-logs?missionId={mid}&size=50")
        if status != 200:
            raise AssertionError(f"{self.who} cannot read mission {mid}'s Master Log entries: {status} {text[:200]}")
        return [r for r in self._rows(body) if (r.get("mission") or {}).get("id", r.get("missionId")) == mid]

    def _dispatch(self, mid: int, field: str, extra: dict) -> None:
        from datetime import datetime, timezone
        at = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        logs = self._master_logs(mid)
        if not logs:
            raise AssertionError(f"Mission {mid} has no Master Log entry to dispatch")
        for entry in logs:
            body = {"id": entry["id"], field: at, **extra}
            if entry.get("version") is not None:
                body["expectedVersion"] = entry["version"]
            status, _, text = self._call("PUT", f"/master-logs/{entry['id']}", body)
            if status >= 300:
                raise AssertionError(f"{self.who}'s dispatch ({field}) of Master Log entry {entry['id']} was refused: "
                                     f"{status} {text[:300]}")

    @keyword("The Mission Is Planned, Approved, Dispatched And Completed By Its Roles")
    def mission_life(self, mid, rid):
        """The GDC dispatcher sends the mission for resource allocation, puts a crewed truck with the TMR's cargo on
        it; the TMR's supporting unit (1-DSB, demo.unitsupervisor) finalizes its resource assignment (Awaiting approval;
        the citation manager may not). Approve Mission is a Unit supervisor's: the
        dispatcher and the citation manager are refused; demo.unitsupervisor (1-DSB, above GDC) approves it with its
        commanders. The dispatcher dispatches the load out (En route) and back in, which completes the mission and the
        TMR (J08 step 9)."""
        mid, rid = int(mid), int(rid)
        self._must_not_take_mission(NO_WATCH, mid, "MISSION", M_PLANNED)
        self._must_take_mission(DISPATCHER_OF_MISSION, mid, "MISSION", M_PLANNED)
        self._crew_the_mission(mid, rid)
        # The TMR's supporting unit (1-DSB) finalizes its own resource assignment; the last one finalized brings the
        # mission to Awaiting approval. The citation manager (1-DSB, no right to change missions) may not.
        self._as(SUPERVISOR)
        ra = next((a for a in self._mission_flow(mid).get("actions") or [] if a.get("action") == "RA"
                   and a.get("unitId") == DSB and a.get("toStatusId") == 46), None)
        if not ra or not ra.get("enabled"):
            flow = self._mission_flow(mid)
            raise AssertionError(f"{SUPERVISOR} is not offered Finalize Loads on 1-DSB's resource assignment of "
                                 f"mission {mid}: RA actions {[a for a in flow.get('actions') or [] if a.get('action') == 'RA']}"
                                 f", readiness {[c for c in flow.get('readiness') or [] if not c.get('ok')]}")
        self._as(NO_WATCH)
        status, _, text = self._run_mission_step(mid, ra)
        if 200 <= status < 300 or status != 403:
            raise AssertionError(f"{NO_WATCH}'s Finalize Loads of 1-DSB's resources on mission {mid}: expected 403, "
                                 f"got {status} {text[:200]}")
        self._as(SUPERVISOR)
        status, _, text = self._run_mission_step(mid, ra)
        if status >= 300 or self._mission_status(mid) != M_AWAITING:
            raise AssertionError(f"1-DSB's Finalize Loads did not bring mission {mid} to Awaiting approval: "
                                 f"{status} {text[:300]} (now {self._mission_status(mid)})")
        commanders = {"commander": "SSgt Flow, Test", "assistantCommander": "Sgt Flow, Test"}
        self._must_not_take_mission(DISPATCHER_OF_MISSION, mid, "MISSION", M_PENDING, extra=commanders)
        self._must_not_take_mission(NO_WATCH, mid, "MISSION", M_PENDING, extra=commanders)
        self._must_take_mission(SUPERVISOR, mid, "MISSION", M_PENDING, extra=commanders)
        # A tracking mission is dispatched only once its route is planned (G3b): the dispatcher plans it from the TMR's
        # pickup to its delivery place.
        self._as(DISPATCHER_OF_MISSION)
        tmr = self._tmr(rid)
        ends = {end: {"grid": tmr.get(f"{end}GridCoordinate"), "label": tmr.get(f"{end}Location")}
                for end in ("pickup", "delivery")}
        status, _, text = self._call("PUT", f"/missions/{mid}/route", {"from": ends["pickup"], "to": ends["delivery"],
                                                                       "stops": [], "mode": "ground"})
        if status >= 300:
            raise AssertionError(f"{DISPATCHER_OF_MISSION} could not plan mission {mid}'s route: {status} {text[:300]}")
        self._dispatch(mid, "timeOut", {"missionStatusId": M_EN_ROUTE})
        if self._mission_status(mid) != M_EN_ROUTE:
            raise AssertionError(f"Mission {mid} is at {self._mission_status(mid)} after its load went out, not En route")
        self._dispatch(mid, "timeIn", {})
        now, tmr = self._mission_status(mid), self._status(rid)
        if now != M_COMPLETE or tmr != COMPLETED:
            raise AssertionError(f"After its last load came back, mission {mid} is at {now} and TMR {rid} at {tmr}; "
                                 f"both should be Completed ({M_COMPLETE})")

    # ------------------------------------------------------------------ LSR -> TMR

    @keyword("Requester Submits An LSR To 1-DSB")
    def submit_lsr(self) -> int:
        """demo.generaluser (1st Marine Regiment) drafts an LSR supported by 1-DSB (a copy of seeded LSR 900000598) and
        submits it. Returns its id."""
        rid = self._draft(GTR_REQUESTER, LSR_TEMPLATE, "LSR", dict(
            type="LSR", requestingUnit={"id": MAR_REG}, originatingUnit={"id": MAR_REG}, createdByUnit={"id": MAR_REG},
            supportingUnit={"id": DSB}, assignedTmr=None, forwardingUnit=None))
        self._must_take(GTR_REQUESTER, rid, "SUBMIT", SUBMITTED)
        return rid

    @keyword("Only The Supporting Unit's Supervisor Forwards, Pulls Back And Approves The LSR")
    def lsr_supporting(self, rid):
        """At Submitted, Approve is the supporting unit's Supervisor's: not the requester's, not 1st Marine Regiment's
        Supervisor (the requesting side), not 1-DSB's citation manager (no Supervisor role). demo.unitsupervisor
        forwards it to I MEF; neither the requester nor I MEF (the receiving unit) may pull it back; 1-DSB does, then
        approves it."""
        rid = int(rid)
        self._must_not_take(GTR_REQUESTER, rid, "APPROVE", LSR_APPROVED, "REQUEST_ROLE_REQUIRED")
        self._must_not_take(GTR_SUPERVISOR, rid, "APPROVE", LSR_APPROVED, "REQUEST_PARTY_NOT_ALLOWED")
        self._must_not_take(NO_WATCH, rid, "APPROVE", LSR_APPROVED, "REQUEST_ROLE_REQUIRED")
        self._must_take(SUPERVISOR, rid, "FORWARD", LSR_FORWARDED, {"supportingUnit": {"id": I_MEF}})
        self._must_not_take(GTR_REQUESTER, rid, "PULL_BACK", SUBMITTED, "REQUEST_ROLE_REQUIRED")
        self._must_not_take(MEF_SUPERVISOR, rid, "PULL_BACK", SUBMITTED, "REQUEST_PARTY_NOT_ALLOWED")
        self._must_take(SUPERVISOR, rid, "PULL_BACK", SUBMITTED)
        self._as(SUPERVISOR)
        back = (self._tmr(rid).get("supportingUnit") or {}).get("id")
        if back != DSB:
            raise AssertionError(f"LSR {rid} was pulled back, but its supporting unit is {back}, not 1-DSB ({DSB})")
        self._must_take(SUPERVISOR, rid, "APPROVE", LSR_APPROVED)

    @keyword("The Supporting Unit Puts The Approved LSR On A New TMR")
    def lsr_to_tmr(self, rid) -> int:
        """Assign to TMR is offered to the supporting unit's Supervisor, not to the requester. Putting an LSR on a TMR
        is also a request link (R7, requests/links/RequestLinks.kt: "any role of a unit on the request"), so a unit on
        the LSR may make that call; a unit not on it (CLB-1, demo.scope.outside) must be refused and the LSR left
        Approved. demo.unitsupervisor puts it on a new TMR: the LSR is Assigned To TMR, the TMR is 1-DSB's Draft (the
        unit that makes it owns it, J16) and the requester can open it to follow it. Returns the TMR's id."""
        rid = int(rid)
        self._as(GTR_REQUESTER)
        number = self._tmr(rid).get("requestNumber")
        if self._offered(rid).get("ASSIGN_TO_TMR") is not None:
            raise AssertionError(f"APP BUG: {GTR_REQUESTER} (the requester) is offered Assign to TMR on LSR {rid}")
        self._as(OUTSIDE_SAFETY)
        status, _, text = self._call("POST", "/transportation-requests/assignLsr",
                                     {"requestNumber": "New TMR", "lsrRequestNumber": number})
        self._as(SUPERVISOR)
        now = self._status(rid)
        if 200 <= status < 300 or now != LSR_APPROVED:
            self._remember_lsr_tmr(rid, OUTSIDE_SAFETY)
            raise AssertionError(f"APP BUG: {OUTSIDE_SAFETY} (CLB-1, not on the LSR) put LSR {rid} on a TMR: "
                                 f"{status} {text[:200]} (LSR now {now})")
        if status != 403 or "REQUEST_UNIT_OUT_OF_SCOPE" not in text:
            raise AssertionError(f"{OUTSIDE_SAFETY}'s assignLsr on LSR {rid} was refused, but not for the unit: "
                                 f"{status} {text[:200]}")
        logger.info(f"{OUTSIDE_SAFETY} may not put LSR {rid} on a TMR: {status} {text[:160]}")
        if self._offered(rid).get("ASSIGN_TO_TMR") != LSR_ON_TMR:
            raise AssertionError(f"{SUPERVISOR} is not offered Assign to TMR on LSR {rid}: {self._offered(rid)}")
        status, _, text = self._call("POST", "/transportation-requests/assignLsr",
                                     {"requestNumber": "New TMR", "lsrRequestNumber": number})
        if status >= 300:
            raise AssertionError(f"{SUPERVISOR} could not put LSR {rid} on a new TMR: {status} {text[:200]}")
        tmr_id = self._remember_lsr_tmr(rid, SUPERVISOR)
        self._as(SUPERVISOR)
        if self._status(rid) != LSR_ON_TMR or not tmr_id:
            raise AssertionError(f"LSR {rid} is at {self._status(rid)} with TMR {tmr_id}, not Assigned To TMR")
        tmr = self._tmr(tmr_id)
        if (tmr.get("status") or {}).get("id") != DRAFT or (tmr.get("requestingUnit") or {}).get("id") != DSB:
            raise AssertionError(f"TMR {tmr_id} from LSR {rid} should be a 1-DSB Draft: status {tmr.get('status')}, "
                                 f"requesting unit {tmr.get('requestingUnit')}")
        self._as(GTR_REQUESTER)
        status, _, text = self._call("GET", f"/transportation-requests/{tmr_id}")
        if status != 200:
            raise AssertionError(f"{GTR_REQUESTER} cannot follow TMR {tmr_id} made from their LSR {rid}: {status} "
                                 f"{text[:160]}")
        return tmr_id

    def _remember_lsr_tmr(self, rid: int, maker: str) -> int | None:
        """The TMR LSR ``rid`` was put on (read as System Support), remembered for cleanup as ``maker``'s; removed
        before the LSR (newest first), since an LSR on a TMR cannot be deleted."""
        self._as(SYSTEM_SUPPORT)
        tmr = (self._tmr(rid).get("assignedTmr") or {}).get("id")
        if tmr and not any(r == tmr for _, r, _ in self.made):
            self.made.append(("request", int(tmr), maker))
        return tmr

    @keyword("Remove Role Flow Records")
    def remove(self):
        """Removes what the flows made, newest first, as the login that made it: a mission is deleted; a TMR goes back
        to Draft (Recall, with a reason) and is deleted; one that cannot is deleted by System Support. Warns, never
        fails."""
        records, self.made = list(reversed(self.made)), []
        why = "?reason=" + quote(REASON + " cleanup")
        for kind, rid, maker in records:
            try:
                self._as(maker)
                if kind == "mission":
                    if self._call("GET", f"/missions/{rid}")[0] == 404:
                        logger.info(f"Mission {rid} was already removed.")
                        continue
                    if self._mission_status(rid) not in (M_DRAFT, M_AWAITING, DECLINED, 90):
                        # Past approval only New, Awaiting approval, Declined and Canceled delete: System Support
                        # overrides it to Canceled first.
                        self._as(SYSTEM_SUPPORT)
                        self._call("POST", f"/missions/{rid}/status-override",
                                   {"statusId": 90, "reason": REASON + " cleanup"})
                    status, _, text = self._call("DELETE", f"/missions/{rid}{why}")
                elif kind == "mishap":
                    # Only System Support deletes a mishap report.
                    self._as(SYSTEM_SUPPORT)
                    status, _, text = self._call("DELETE", f"/mishaps/{rid}/delete")
                else:
                    if self._call("GET", f"/transportation-requests/{rid}")[0] == 404:
                        logger.info(f"Request {rid} was already removed.")
                        continue
                    offered = self._offered(rid)
                    back = next((a for a, to in offered.items() if to == DRAFT), None)
                    if back and self._status(rid) != DRAFT:
                        self._put_step(rid, DRAFT, back)
                    if self._status(rid) != DRAFT:
                        # Past Draft only the supporting unit or System Support may delete it: System Support does.
                        self._as(SYSTEM_SUPPORT)
                    status, _, text = self._call("DELETE", f"/transportation-requests/{rid}{why}")
                if status not in (200, 202, 204, 404):
                    raise AssertionError(f"{status} {text[:160]}")
                logger.info(f"Removed {kind} {rid}.")
            except Exception as error:
                logger.warn(f"Role flow cleanup: {kind} {rid} was not removed ({error}).")

    @keyword("Close Role Flow Browsers")
    def close(self):
        self.remove()
        BuiltIn().run_keyword("Close All Browsers")
        self.browsers, self.who = {}, None
