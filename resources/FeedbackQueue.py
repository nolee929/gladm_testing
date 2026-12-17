"""GLADM feedback from confirmed test findings: drafted on the local stack, approved there, then forwarded to live.

The flow (README "Feedback from test findings"):

1. **Draft** (local stack only). For a failure confirmed to be GLADM's fault (a bug) or a usability problem, never
   one caused by the test, its setup, timing or a local-stack gap, ``File Local Feedback Draft`` files a feedback item
   in the local stack's Feedback section: what went wrong as perceived, how to recreate it, possible remedies, the
   page and viewport, and a screenshot. Filing the same title twice adds nothing.
2. **Approve** (a person, in the local app). Admin > Feedback (/sgen-tcp/protected/admin/feedback) shows each draft
   with its screenshot. Set **Triaged** to approve it for live, **Won't do** to drop it. Nothing else is sent.
3. **Forward** (``scripts/forward_feedback.sh``). Exports the approved (Triaged, not yet forwarded) drafts, shows
   them and asks once more, sends each to live as the ``.env`` account with its screenshots, then marks the local
   draft Done with the live item's address (its External issue link), so it is never sent twice.

All calls are the Feedback section's own (POST /feedback, POST /feedback/{id}/attachments, GET /feedback/mine,
PATCH /feedback/{id}), sent with fetch() from the signed-in GLADM page.
"""

from __future__ import annotations

import base64
import json
import re
import shutil
from pathlib import Path
from urllib.parse import quote, urlencode, urlparse

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn

_API = "/sgen-tcp-api"
_KINDS = {"bug": "bug", "usability": "other", "question": "question"}
# The description's headings: a question asks what GLADM should do, so it reads as a question, not a defect.
_HEADINGS = {"question": ("The question", "What the tests saw, and how to see it", "Possible answers")}
_DEFECT = ("What went wrong", "How to recreate it", "Possible remedies")
_MARK = "Found by the taf-gladm e2e tests"

_FETCH = r"""
const [method, path, body, file, done] = [arguments[0], arguments[1], arguments[2], arguments[3], arguments[arguments.length - 1]];
const init = {method, credentials: 'include', headers: {Accept: 'application/json'}};
if (file) {
  const bytes = Uint8Array.from(atob(file.b64), c => c.charCodeAt(0));
  const form = new FormData();
  form.append('file', new Blob([bytes], {type: file.type}), file.name);
  init.body = form;
} else if (body !== null && body !== 'binary') {
  init.headers['Content-Type'] = 'application/json';
  init.body = body;
}
fetch(path, init)
  .then(async r => {
    if (body === 'binary') {
      const buf = new Uint8Array(await r.arrayBuffer());
      let s = ''; for (let i = 0; i < buf.length; i += 0x8000) s += String.fromCharCode(...buf.subarray(i, i + 0x8000));
      done({status: r.status, text: '', b64: btoa(s), type: r.headers.get('content-type') || ''});
    } else {
      done({status: r.status, text: await r.text()});
    }
  })
  .catch(e => done({status: 0, text: String(e)}));
"""


@library(scope="GLOBAL")
class FeedbackQueue:

    def _selenium(self):
        return BuiltIn().get_library_instance("SeleniumLibrary")

    def _driver(self):
        return self._selenium().driver

    def _host(self) -> str:
        return urlparse(self._driver().current_url).hostname or ""

    def _require_local(self):
        target = BuiltIn().get_variable_value("${TARGET}", "live")
        if target != "local" or self._host() not in ("localhost", "127.0.0.1"):
            raise AssertionError(
                f"Feedback drafts are filed and approved on the local stack only (TARGET={target}, page host="
                f"{self._host() or 'none'}). Forward approved ones with scripts/forward_feedback.sh."
            )

    def _call(self, method: str, path: str, body=None, file=None, binary=False) -> dict:
        driver = self._driver()
        previous = driver.timeouts.script
        driver.set_script_timeout(120)
        try:
            payload = "binary" if binary else (None if body is None else json.dumps(body))
            result = driver.execute_async_script(_FETCH, method, _API + path, payload, file)
        finally:
            driver.set_script_timeout(previous)
        try:
            result["json"] = json.loads(result["text"]) if result.get("text") else None
        except ValueError:
            result["json"] = None
        logger.info(f"{method} {path} -> {result['status']}")
        return result

    def _check(self, reply: dict, what: str, ok=(200, 201, 204)):
        if reply["status"] not in ok:
            raise AssertionError(f"{what} failed ({reply['status']}): {reply.get('text', '')[:400]}")
        return reply["json"]

    def _mine(self, **query) -> list[dict]:
        query = {"page": 0, "size": 100, **query}
        found = self._check(self._call("GET", "/feedback/mine?" + urlencode(query)), "Listing my feedback")
        return (found or {}).get("results", [])

    def _existing(self, title: str) -> dict | None:
        for item in self._mine(q=title):
            if item.get("title") == title and item.get("status") not in ("wont_do", "duplicate"):
                return item
        return None

    def _attach(self, feedback_id: int, png: Path):
        data = base64.b64encode(png.read_bytes()).decode()
        reply = self._call("POST", f"/feedback/{feedback_id}/attachments", file={"b64": data, "type": "image/png", "name": png.name})
        self._check(reply, f"Attaching {png.name} to feedback #{feedback_id}")

    # ------------------------------------------------------------------ 1. draft (local)

    @keyword("File Local Feedback Draft")
    def file_local_feedback_draft(self, title: str, perceived: str, steps: str, remedies: str,
                                  kind: str = "bug", screenshot: str | None = None, test: str | None = None):
        """Files one feedback draft on the local stack for a CONFIRMED app finding, with a screenshot of the open page.

        ``kind`` is ``bug`` (GLADM does the wrong thing), ``usability`` (it works as built but is hard to use) or
        ``question`` (the tests found GLADM's rules, docs or data disagreeing and need its owners to say which is
        meant; ``perceived`` is then the question, ``steps`` what was seen, ``remedies`` the possible answers).
        Never use it for a failure caused by the test, its setup, timing or a local-stack gap. ``steps`` and
        ``remedies`` may hold several lines. Returns the draft's id; filing the same title again returns the first.
        """
        self._require_local()
        if kind not in _KINDS:
            raise AssertionError(f"kind must be one of {sorted(_KINDS)}, not {kind!r}")
        title = title.strip()[:200]
        existing = self._existing(title)
        if existing:
            logger.info(f"Feedback draft #{existing['id']} already has this title; nothing filed.")
            return existing["id"]
        builtin = BuiltIn()
        test = test or builtin.get_variable_value("${TEST NAME}", None)
        if screenshot:
            png = Path(screenshot)
        else:
            out = Path(builtin.get_variable_value("${OUTPUT DIR}", "."))
            slug = re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-")[:60] or "finding"
            png = out / f"feedback-{slug}.png"
            self._selenium().capture_page_screenshot(str(png))
        url = self._driver().current_url
        parsed = urlparse(url)
        page = parsed.path + (f"?{parsed.query}" if parsed.query else "")
        width, height = self._driver().execute_script("return [innerWidth, innerHeight]")
        said, seen, fixes = _HEADINGS.get(kind, _DEFECT)
        description = "\n\n".join([
            f"**{said}**\n{perceived.strip()}",
            f"**{seen}**\n{steps.strip()}",
            f"**{fixes}**\n{remedies.strip()}",
            f"_{_MARK}{f' (test: {test})' if test else ''}, at {width}x{height}._",
        ])[:10000]
        body = {
            "type": _KINDS[kind],
            "title": title,
            "description": description,
            "pageUrl": page[:2048],
            "context": {"roles": [], "viewport": f"{width}x{height}", "recentErrors": []},
        }
        item = self._check(self._call("POST", "/feedback", body), "Filing the feedback draft")
        self._attach(item["id"], png)
        logger.console(f"\n[feedback] Draft #{item['id']} filed on the local stack: {title}")
        return item["id"]

    # ------------------------------------------------------------------ 3. forward: export, send, mark

    @keyword("Export Approved Feedback")
    def export_approved_feedback(self, outbox: str):
        """Copies every approved draft (Triaged, no External issue link yet) and its pictures into ``outbox``/<id>/."""
        self._require_local()
        root = Path(outbox)
        root.mkdir(parents=True, exist_ok=True)
        count = 0
        for summary in self._mine(status="triaged"):
            item = self._check(self._call("GET", f"/feedback/{summary['id']}"), f"Reading feedback #{summary['id']}")
            if item.get("externalIssueUrl"):
                continue
            folder = root / str(item["id"])
            folder.mkdir(exist_ok=True)
            pictures = []
            for att in item.get("attachments") or []:
                if not str(att.get("contentType", "")).startswith("image/"):
                    continue
                blob = self._call("GET", f"/feedback/{item['id']}/attachments/{att['id']}", binary=True)
                self._check(blob, f"Downloading {att.get('filename')}")
                name = re.sub(r"[^\w.-]+", "_", att.get("filename") or f"picture-{att['id']}.png")
                (folder / name).write_bytes(base64.b64decode(blob["b64"]))
                pictures.append(name)
            (folder / "item.json").write_text(json.dumps({
                "localId": item["id"], "type": item["type"], "title": item["title"],
                "description": item["description"], "pageUrl": item.get("pageUrl"),
                "context": item.get("context") or {}, "pictures": pictures,
            }, indent=2))
            count += 1
        logger.console(f"\n[feedback] {count} approved draft(s) exported to {root}")
        return count

    @keyword("Send Feedback Outbox")
    def send_feedback_outbox(self, outbox: str):
        """Sends each exported draft not sent yet to the site the browser is signed in to, with its pictures.

        Writes sent.json beside it. A title already filed by this account there is not filed again.
        """
        base = BuiltIn().get_variable_value("${BASE_URL}")
        sent = 0
        for folder in sorted(p for p in Path(outbox).iterdir() if (p / "item.json").exists()):
            if (folder / "sent.json").exists():
                continue
            draft = json.loads((folder / "item.json").read_text())
            existing = self._existing(draft["title"])
            if existing:
                new_id = existing["id"]
                logger.warn(f"Feedback '{draft['title']}' is already #{new_id} on {base}; not filed again.")
            else:
                context = draft.get("context") or {}
                body = {
                    "type": draft["type"], "title": draft["title"],
                    "description": draft["description"].replace(_MARK, f"{_MARK} and reviewed before sending"),
                    "context": {"roles": context.get("roles") or [], "viewport": context.get("viewport") or "",
                                "recentErrors": context.get("recentErrors") or []},
                }
                if draft.get("pageUrl"):
                    body["pageUrl"] = draft["pageUrl"]
                new_id = self._check(self._call("POST", "/feedback", body), f"Sending '{draft['title']}'")["id"]
                for name in draft.get("pictures") or []:
                    self._attach(new_id, folder / name)
                sent += 1
            link = f"{base}/sgen-tcp/protected/feedback/mine?q={quote('#' + str(new_id))}"
            (folder / "sent.json").write_text(json.dumps({"id": new_id, "url": link, "site": base}, indent=2))
            logger.console(f"\n[feedback] Local #{draft['localId']} -> #{new_id} on {base}: {draft['title']}")
        return sent

    @keyword("Mark Forwarded Feedback")
    def mark_forwarded_feedback(self, outbox: str, archive: str):
        """Marks each sent draft Done on the local stack, with the new item's address, and moves it to ``archive``."""
        self._require_local()
        Path(archive).mkdir(parents=True, exist_ok=True)
        for folder in sorted(p for p in Path(outbox).iterdir() if (p / "sent.json").exists()):
            draft = json.loads((folder / "item.json").read_text())
            sent = json.loads((folder / "sent.json").read_text())
            local_id = draft["localId"]
            self._check(self._call("PATCH", f"/feedback/{local_id}", {"status": "done", "externalIssueUrl": sent["url"]}),
                        f"Marking local feedback #{local_id} Done")
            self._call("POST", f"/feedback/{local_id}/comments",
                       {"body": f"Sent to {sent['site']} as #{sent['id']}: {sent['url']}", "internal": True})
            target = Path(archive) / folder.name
            if target.exists():
                shutil.rmtree(target)
            shutil.move(str(folder), str(target))
            logger.console(f"\n[feedback] Local #{local_id} marked Done (sent as #{sent['id']}).")
