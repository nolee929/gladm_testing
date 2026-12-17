"""WP-18 step 7: hostile and unusual text in the free-text fields other people read, and the fields' length caps.

The fields (local stack; each record is the test's own and is removed at the end):

- a watch log entry's subject and comments (1st Marine Regiment: written by demo.generaluser, read by demo.bsowner);
- a unit notice's subject (caption) and message (1-DSB: posted by demo.unitsupervisor, read by demo.citationmanager);
- a comment on a TMR (a GDC draft: written by demo.dispatcher, read by demo.commandingofficer).

Feedback is left out: it has no delete, and the local feedback queue is what goes to live.

The text holds markup that would run or draw if a page used it as HTML (an <img onerror>, a <script>, <b>, a
javascript: link in Markdown form, a spreadsheet formula), and characters that are easy to mangle: accents, emoji
(two UTF-16 units each), Hebrew and Arabic, a right-to-left override, a zero-width joiner, a combining accent. A page
must show it exactly as typed, as text: no element made from it, nothing run (window.__wp18xss stays unset), no link to
javascript:.

The caps (UI src: watchlog/forms.tsx LIMITS, notifications/notices/NoticeBoard.tsx CAPTION_MAX/MESSAGE_MAX,
requests/detail/CommentsSection.tsx COMMENT_MAX; server: the DTOs' @Size and the database columns): at the cap the
save works, one over it is refused with a 400 that says so (never a 500), and the form's box stops at the cap the
server keeps.
"""
from __future__ import annotations

import json
import re
import time
import uuid
from urllib.parse import quote

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn

MARKUP = ('<img src=x onerror="window.__wp18xss=1"><script>window.__wp18xss=1</script><b>wp18bold</b> '
          '[click](javascript:window.__wp18xss=1)')
UNUSUAL = ("Zoë Ångström – naïve café · 🚚🪖 · שלום עולם · مرحبا · ‮RTL override‬ · é · "
           "👩‍🔧")
FORMULA = '=HYPERLINK("https://example.invalid","wp18")'
REASON = "WP-18 hostile input test cleanup"

WATCH_UNIT, WATCH_WRITER, WATCH_READER = 4, "demo.generaluser", "demo.bsowner"
NOTICE_UNIT, NOTICE_WRITER, NOTICE_READER = 19, "demo.unitsupervisor", "demo.citationmanager"
GDC, DSB, TEMPLATE = 900000025, 19, 900000304
COMMENT_WRITER, COMMENT_READER = "demo.dispatcher", "demo.commandingofficer"
SYSTEM_SUPPORT = "demo.systemsupportpersonnel"  # deletes watch log entries (a General user may not)

# Is anything on the page made from the text, or run by it?
_SAFE = """
const out = [];
if (window.__wp18xss !== undefined) out.push('window.__wp18xss was set: script from the text ran');
for (const img of document.querySelectorAll('img')) {
  if (img.getAttribute('src') === 'x' || img.hasAttribute('onerror')) out.push('an <img> made from the text: ' + img.outerHTML.slice(0, 120));
}
for (const b of document.querySelectorAll('b')) {
  if (b.textContent === 'wp18bold') out.push('a <b> made from the text');
}
for (const s of document.querySelectorAll('script')) {
  if ((s.textContent || '').includes('__wp18xss')) out.push('a <script> made from the text');
}
for (const a of document.querySelectorAll('a[href]')) {
  if (/^\\s*javascript:/i.test(a.getAttribute('href'))) out.push('a javascript: link: ' + a.outerHTML.slice(0, 120));
}
return out;
"""


def _squeeze(text: str) -> str:
    return re.sub(r"\s+", " ", text or "").strip()


@library(scope="GLOBAL")
class HostileInput:
    def __init__(self):
        self.who: str | None = None
        self.made: list[tuple[str, int, str]] = []  # (kind, id, extra)

    def _sl(self):
        return BuiltIn().get_library_instance("SeleniumLibrary")

    def _driver(self):
        return self._sl().driver

    def _as(self, who: str):
        if self.who != who:
            BuiltIn().run_keyword("Sign In To GLADM As", who)
            self.who = who

    def _api(self, method: str, path: str, body=None) -> tuple[int, object]:
        reply = BuiltIn().run_keyword("Api Call", method, path, body)
        return int(reply["status"]), reply["body"]

    # ------------------------------------------------------------------ the text

    @keyword("Hostile Text")
    def hostile_text(self, cap: int | None = None) -> dict:
        """A fresh marker and the texts built on it: ``short`` (markup and the marker, for a subject), ``long`` (markup,
        the unusual characters and the marker, for a message) and ``formula`` (a subject a spreadsheet would run)."""
        marker = f"WP18-{uuid.uuid4().hex[:6]}"
        found = {"marker": marker, "short": f"{marker} <img src=x onerror=\"window.__wp18xss=1\"><b>wp18bold</b>",
                 "long": f"{marker} {MARKUP} {UNUSUAL}", "formula": f"{FORMULA} {marker}"}
        return found

    # ------------------------------------------------------------------ records

    @keyword("Write A Watch Log Entry")
    def watch_entry(self, subject: str, comments: str, who: str = WATCH_WRITER, unit: int = WATCH_UNIT) -> int:
        self._as(who)
        status, made = self._api("POST", f"/units/{unit}/watchlogs", {
            "priorityType": 3, "subject": subject, "comments": comments, "section": "WATCH_OFFICER"})
        if status not in (200, 201):
            raise AssertionError(f"{who} could not write a watch log entry: {status} {made}")
        self.made.append(("watchlog", int(made["id"]), str(unit)))
        return int(made["id"])

    @keyword("Post A Unit Notice")
    def notice(self, caption: str, message: str, who: str = NOTICE_WRITER, unit: int = NOTICE_UNIT) -> int:
        """Posts a Routine unit notice as the board does (with its uuid)."""
        self._as(who)
        status, made = self._api("POST", f"/units/{unit}/messages", {
            "unitId": unit, "caption": caption, "message": message, "messageType": {"id": 10},
            "priorityType": {"id": 3}, "uuid": str(uuid.uuid4())})
        if status not in (200, 201):
            raise AssertionError(f"{who} could not post a notice: {status} {made}")
        self.made.append(("notice", int(made["id"]), str(unit)))
        return int(made["id"])

    @keyword("Draft A TMR To Comment On")
    def draft_tmr(self, who: str = COMMENT_WRITER) -> int:
        """``who`` drafts a GDC TMR (a copy of seeded TMR 900000304's places and cargo). Removed at the end."""
        self._as(who)
        status, src = self._api("GET", f"/transportation-requests/{TEMPLATE}")
        if status != 200:
            raise AssertionError(f"{who} cannot read TMR {TEMPLATE}: {status} {src}")
        drop = ("id", "id_uuid", "idUuid", "tmrNumber", "requestId")
        body = {k: v for k, v in src.items() if k not in drop + (
            "requestNumber", "createdAt", "updatedAt", "mission", "associatedMissions", "tmrVersionNumber",
            "battlespaces", "requestingUnitName")}
        for k in ("cargo", "lineItems"):
            if isinstance(body.get(k), list):
                body[k] = [{kk: vv for kk, vv in row.items() if kk not in drop} for row in body[k]]
        body.update(status={"id": 0, "name": "Draft"}, assignedToMission=False, assignedToTmr=False,
                    acknowledgedReview=False, forwarded=False, split=False, declined=False, changeSubmitted=False,
                    commentAdded=False, purpose="WP-18 hostile input test (removed at the end)",
                    requestingUnit={"id": GDC}, originatingUnit={"id": GDC}, createdByUnit={"id": GDC},
                    supportingUnit={"id": DSB})
        status, made = self._api("POST", "/transportation-requests", body)
        if status not in (200, 201):
            raise AssertionError(f"{who} could not draft a TMR: {status} {made}")
        self.made.append(("request", int(made["id"]), who))
        return int(made["id"])

    @keyword("Comment On The Request")
    def comment(self, rid: int, text: str, who: str = COMMENT_WRITER) -> tuple[int, object]:
        """Adds ``text`` as a comment on request ``rid``, as the request page does. Returns (status, answer)."""
        self._as(who)
        return self._api("POST", f"/transportation-requests/{int(rid)}/comments",
                         {"typeId": int(rid), "comment": {"comment": text}})

    @keyword("Saved Text Should Be As Typed")
    def saved_as_typed(self, path: str, fields: dict, who: str | None = None):
        """GET ``path`` (a record, or a list whose ``results`` hold it) and each field is exactly as typed: the
        server keeps the text, it does not strip or change it."""
        if who:
            self._as(who)
        status, found = self._api("GET", path)
        if status != 200:
            raise AssertionError(f"GET {path}: {status} {found}")
        records = found.get("results", [found]) if isinstance(found, dict) else found
        first = next(iter(fields.values()))
        record = next((r for r in records if isinstance(r, dict) and first in r.values()), None)
        if record is None:
            for r in records if isinstance(records, list) else []:
                inner = r.get("comment") if isinstance(r, dict) else None
                if isinstance(inner, dict) and first in inner.values():
                    record = inner
        if record is None:
            raise AssertionError(f"GET {path}: no record holds {first!r} as typed. Got: {json.dumps(found)[:600]}")
        wrong = {k: record.get(k) for k, v in fields.items() if record.get(k) != v}
        if wrong:
            raise AssertionError(f"GET {path}: changed by the server: {wrong} (typed: { {k: fields[k] for k in wrong} })")

    # ------------------------------------------------------------------ reading it back

    @keyword("Page Should Show The Text As Typed")
    def shows_as_typed(self, page: str, texts: list, who: str, timeout: float = 30, open: str | None = None):
        """``who`` opens ``page`` (and presses the button whose text matches ``open``, e.g. a collapsed section):
        every text in ``texts`` is on it as text, exactly as typed (spaces collapsed), nothing is made from it and
        nothing runs."""
        self._as(who)
        BuiltIn().run_keyword("Goto E2E App", page)
        if open:
            self.press(open)
        wants = [_squeeze(t) for t in texts]
        end, seen = time.time() + float(timeout), ""
        while time.time() < end:
            seen = _squeeze(self._driver().execute_script("return document.body.textContent;"))
            if all(w in seen for w in wants):
                break
            time.sleep(0.5)
        else:
            missing = [w for w in wants if w not in seen]
            near = [seen[max(0, seen.find(w[:10]) - 40): seen.find(w[:10]) + len(w) + 40] for w in missing
                    if seen.find(w[:10]) >= 0]
            raise AssertionError(f"{who} on {page} does not see the text as typed: {missing}. "
                                 f"Nearest on the page: {near}")
        time.sleep(1)  # an onerror or a script would have run by now
        problems = self._driver().execute_script(_SAFE)
        if problems:
            raise AssertionError(f"{page} as {who}: " + "; ".join(problems))
        logger.info(f"{who} on {page}: the text shows as typed, nothing made from it")

    # ------------------------------------------------------------------ caps

    @keyword("Saving Should Be Refused Clearly")
    def refused_clearly(self, what: str, status: int, answer):
        """A save one over the cap: a 400 whose message says what is too long, not a 500 or a success."""
        text = json.dumps(answer) if not isinstance(answer, str) else answer
        if int(status) == 400 and re.search(r"at most|too long|longer than|shorten|characters", text, re.I):
            logger.info(f"{what}: refused clearly ({status} {text[:200]})")
            return
        raise AssertionError(f"{what}: answered {status} {text[:300]} (expected a 400 saying it is too long)")

    @keyword("Watch Log Save Answer")
    def watch_answer(self, subject: str, comments: str, who: str = WATCH_WRITER, unit: int = WATCH_UNIT):
        """POSTs a watch log entry and returns (status, answer); a saved one is remembered for removal."""
        self._as(who)
        status, made = self._api("POST", f"/units/{unit}/watchlogs", {
            "priorityType": 3, "subject": subject, "comments": comments, "section": "WATCH_OFFICER"})
        if status in (200, 201) and isinstance(made, dict) and made.get("id"):
            self.made.append(("watchlog", int(made["id"]), str(unit)))
        return status, made

    @keyword("Notice Save Answer")
    def notice_answer(self, caption: str, message: str, who: str = NOTICE_WRITER, unit: int = NOTICE_UNIT):
        self._as(who)
        status, made = self._api("POST", f"/units/{unit}/messages", {
            "unitId": unit, "caption": caption, "message": message, "messageType": {"id": 10},
            "priorityType": {"id": 3}, "uuid": str(uuid.uuid4())})
        if status in (200, 201) and isinstance(made, dict) and made.get("id"):
            self.made.append(("notice", int(made["id"]), str(unit)))
        return status, made

    @keyword("Text Of Length")
    def text_of_length(self, n: int, marker: str = "WP18cap") -> str:
        """``n`` characters (UTF-16 units, as the UI and the server count): the marker, then x."""
        n = int(n)
        return (marker + " " + "x" * n)[:n]

    @keyword("Form Box Should Stop At")
    def box_stops_at(self, label: str, cap: int):
        """The open form's box labelled ``label`` (its first line, a regex) takes at most ``cap`` characters (its
        maxLength)."""
        found = self._driver().execute_script("""
            const want = new RegExp(arguments[0]);
            const name = (el) => ((el.labels && el.labels[0] ? el.labels[0].innerText : el.getAttribute('aria-label')) || '').split('\\n')[0].trim();
            const el = [...document.querySelectorAll('input, textarea')].find((e) => want.test(name(e)));
            return el ? {max: el.maxLength, label: name(el)} : null;""", label)
        if not found:
            raise AssertionError(f"No box labelled /{label}/ on the open form")
        if int(found["max"]) != int(cap):
            raise AssertionError(f"The {found['label']} box takes {found['max'] if found['max'] >= 0 else 'any number of'} "
                                 f"characters; the server keeps {cap}")

    @keyword("Press The Button Saying")
    def press(self, text: str, timeout: float = 30):
        """Presses the first button in main whose text matches the regex ``text`` (waits for it)."""
        end = time.time() + float(timeout)
        while time.time() < end:
            button = self._driver().execute_script("""
                const want = new RegExp(arguments[0]);
                return [...document.querySelectorAll('main button, main summary')].find((e) => want.test(e.innerText.trim())) || null;""",
                text)
            if button is not None:
                # A real click: Radix tabs switch on pointer-down, which a script's click() does not send.
                if button.get_attribute("aria-expanded") != "true" and button.get_attribute("aria-selected") != "true":
                    self._driver().execute_script("arguments[0].scrollIntoView({block: 'center'})", button)
                    button.click()
                time.sleep(0.5)
                return
            time.sleep(0.5)
        raise AssertionError(f"No button matching /{text}/ on {self._driver().current_url}")

    @keyword("Set Hostile Input Login")
    def set_login(self, who: str):
        """The suite signed in as ``who`` itself."""
        self.who = who

    # ------------------------------------------------------------------ cleanup

    @keyword("Remove Hostile Input Records")
    def remove(self):
        """Deletes what the tests made (newest first). Warns, never fails."""
        records, self.made = list(reversed(self.made)), []
        for kind, rid, extra in records:
            try:
                if kind == "watchlog":
                    self._as(SYSTEM_SUPPORT)
                    status, text = self._api("DELETE", f"/units/{extra}/watchlogs/{rid}?reason={quote(REASON)}")
                elif kind == "notice":
                    self._as(NOTICE_WRITER)
                    status, text = self._api("DELETE", f"/units/{extra}/messages?reason={quote(REASON)}", [rid])
                else:
                    self._as(extra)
                    status, text = self._api("DELETE", f"/transportation-requests/{rid}?reason={quote(REASON)}")
                if status not in (200, 202, 204, 404):
                    raise AssertionError(f"{status} {text}")
                logger.info(f"Removed {kind} {rid}.")
            except Exception as error:
                logger.warn(f"Hostile input cleanup: {kind} {rid} was not removed ({error}).")
