"""WP-18 step 8: Records > Import (personnel and equipment) fed broken files.

Each test builds a file from the import's template headings (GET /import-templates/{kind}), imports it through the page
(/protected/records/import?kind=..., the file chosen into its file field, then Import) and reads what the page says:
its "Import result" (counts and the rows skipped or changed) or the alert that refuses the file. Then it reads back
through the API what was really saved (GET /personnel?edipi=, GET /equipment/all?serialNumber=) and holds the import
to what its page promises:

- personnel: "A person already in your units (same EDIPI) is updated instead, so nobody is duplicated: only the cells
  you fill in change, and a blank cell keeps what GLADM has. ... Yes/No columns take Yes, No or blank (blank = No for a
  new person) ... any other value skips the row." Excel or CSV, at most 25 MB.
- equipment: "A serial number already in GLADM under the same TAMCN is updated instead."
- any file it cannot use is refused with words that say why, and nothing is saved.

Both are imported by demo.unitsupervisor into its unit, 1st Distribution Support Battalion (demo.dispatcher may not
create personnel). EDIPIs and serials are new each run (an archived one
stays taken). What a test saves is archived at the end (PUT /personnel/{id}/archive, PUT /equipment/{id}/archive).
"""
from __future__ import annotations

import io
import os
import random
import re
import time
from urllib.parse import quote

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn
from selenium.webdriver.common.by import By

PERSONNEL_HEADINGS = [
    "EDIPI", "First Name", "Middle Initial", "Last Name", "E-mail", "Rank", "Personnel Type", "Billet", "Birth Date",
    "M/F", "Unit UIC", "Valid Drivers License", "Driver's Improvement Card", "Incidental Driver", "AMMO License",
    "Ammo Expiration Date", "Bus License", "HAZMAT License", "Hazmat Expiration Date", "Medical Certification License",
    "Medical Certification Expiration Date", "SOFA", "Status of Forces Agreement Expiration Date",
    "Emergency Vehicle Operator Roadmaster", "Emergency Vehicle Operator Roadmaster Expiration Date", "Air Brake",
    "Tank", "EPA 608 Type I", "EPA 608 Type II", "EPA 608 Type III", "EPA 608 Universal", "EPA 609", "Note"]
EQUIPMENT_HEADINGS = ["TAMCN", "Model", "Serial Number", "Owning Unit UIC", "Attached Unit UIC", "License Plate",
                      "Radio Serial Number", "RFID", "Active", "Armor", "Include in Capacity", "Ring Mount", "Comments"]
PERSON_IMPORTER, VEHICLE_IMPORTER = "demo.unitsupervisor", "demo.unitsupervisor"
REASON = "WP-18 bad import test cleanup"

# What a refusal or a result must never show: a library's or a server's own words.
RAW = re.compile(r"Index for header|CSVRecord|Exception|java\.|kotlin\.|org\.apache|NullPointer|Internal (server )?error|"
                 r"header name is missing|\bat [a-z]+\.[a-z]+\(", re.I)


@library(scope="GLOBAL")
class BadImports:
    def __init__(self):
        self.who: str | None = None
        self.saved: list[tuple[str, int, str]] = []  # (kind, id, login)
        self.run = f"{random.randint(100, 999)}"

    def _sl(self):
        return BuiltIn().get_library_instance("SeleniumLibrary")

    def _driver(self):
        return self._sl().driver

    def _as(self, who: str):
        if self.who != who:
            BuiltIn().run_keyword("Sign In To GLADM As", who)
            self.who = who

    def _api(self, method: str, path: str, body=None):
        reply = BuiltIn().run_keyword("Api Call", method, path, body)
        return int(reply["status"]), reply["body"]

    # ------------------------------------------------------------------ rows and files

    @keyword("New EDIPI")
    def new_edipi(self) -> str:
        return "97" + "".join(random.choice("0123456789") for _ in range(8))

    @keyword("New Serial")
    def new_serial(self) -> str:
        return f"WP18-{self.run}-{random.randint(100000, 999999)}"

    @keyword("Person Row")
    def person_row(self, edipi: str, last: str, **cells) -> dict:
        """A personnel row: the template's sample filled in for ``edipi`` and ``last``, then ``cells`` by heading
        (an empty string leaves a cell blank)."""
        row = {h: "" for h in PERSONNEL_HEADINGS}
        row.update({"EDIPI": edipi, "First Name": "Test", "Last Name": last, "Rank": "Cpl",
                    "Personnel Type": "Marine Enlisted", "Birth Date": "2000-01-15", "M/F": "M",
                    "Valid Drivers License": "Yes", "Driver's Improvement Card": "No", "Note": "WP-18 import test"})
        row.update(cells)
        return row

    @keyword("Vehicle Row")
    def vehicle_row(self, serial: str, **cells) -> dict:
        row = {h: "" for h in EQUIPMENT_HEADINGS}
        row.update({"TAMCN": "D0198", "Model": "MK23A1 (RTAA)", "Serial Number": serial, "Active": "Yes",
                    "Armor": "No", "Include in Capacity": "Yes", "Ring Mount": "No", "Comments": "WP-18 import test"})
        row.update(cells)
        return row

    @staticmethod
    def _csv_text(headings: list, rows: list) -> str:
        def cell(v):
            v = "" if v is None else str(v)
            return f'"{v.replace(chr(34), chr(34) * 2)}"' if re.search(r'[",\r\n]', v) else v
        lines = [",".join(cell(h) for h in headings)]
        for r in rows:
            lines.append(",".join(cell(r.get(h, "")) for h in headings) if isinstance(r, dict)
                         else ",".join(cell(v) for v in r))
        return "\r\n".join(lines) + "\r\n"

    @keyword("CSV File")
    def csv_file(self, name: str, rows: list, kind: str = "personnel", headings: list | None = None,
                 encoding: str = "utf-8", bom: bool = False) -> str:
        """Writes a CSV of ``rows`` (dicts by heading, or lists) under the template's headings (or ``headings``), in
        ``encoding`` (with a UTF-8 BOM when ``bom``). Returns its path."""
        heads = headings or (PERSONNEL_HEADINGS if kind == "personnel" else EQUIPMENT_HEADINGS)
        data = self._csv_text(heads, rows).encode(encoding)
        if bom:
            data = b"\xef\xbb\xbf" + data
        return self._write(name, data)

    @keyword("Workbook File")
    def workbook_file(self, name: str, rows: list, kind: str = "equipment", headings: list | None = None) -> str:
        """An .xlsx of ``rows`` under ``headings`` (a None heading leaves that heading cell empty: a gap)."""
        import xlsxwriter
        heads = headings or (PERSONNEL_HEADINGS if kind == "personnel" else EQUIPMENT_HEADINGS)
        buf = io.BytesIO()
        book = xlsxwriter.Workbook(buf, {"in_memory": True})
        sheet = book.add_worksheet("Equipment" if kind == "equipment" else "Personnel")
        for c, h in enumerate(heads):
            if h is not None:
                sheet.write_string(0, c, h)
        for r, row in enumerate(rows, start=1):
            for c, h in enumerate(heads):
                value = row.get(h, "") if isinstance(row, dict) and h is not None else (
                    row[c] if not isinstance(row, dict) and c < len(row) else "")
                if value not in ("", None):
                    sheet.write_string(r, c, str(value))
        book.close()
        return self._write(name, buf.getvalue())

    @keyword("Bytes File")
    def bytes_file(self, name: str, kind: str, size: int = 0) -> str:
        """``kind``: png (a small real picture), big (a CSV of ``size`` bytes: the headings, one row, then padding
        rows), empty."""
        if kind == "png":
            data = bytes.fromhex("89504e470d0a1a0a0000000d4948445200000001000000010806000000"
                                 "1f15c4890000000d49444154789c6360000002000154a24f5d0000000049454e44ae426082")
        elif kind == "empty":
            data = b""
        else:
            head = self._csv_text(PERSONNEL_HEADINGS, []).encode()
            pad = (",".join([""] * len(PERSONNEL_HEADINGS)) + "\r\n").encode()
            data = head + pad * max(1, (int(size) - len(head)) // len(pad) + 1)
        return self._write(name, data)

    def _write(self, name: str, data: bytes) -> str:
        folder = os.path.join(BuiltIn().get_variable_value("${OUTPUT DIR}"), "wp18-import-files",
                              re.sub(r"\W+", "_", BuiltIn().get_variable_value("${TEST NAME}") or "suite"))
        os.makedirs(folder, exist_ok=True)
        path = os.path.join(folder, name)
        with open(path, "wb") as handle:
            handle.write(data)
        return path

    # ------------------------------------------------------------------ importing

    @keyword("Import Through The Page")
    def import_file(self, kind: str, path: str, who: str | None = None, timeout: float = 90) -> dict:
        """``who`` (default demo.unitsupervisor) imports ``path`` on Records > Import.
        Returns {outcome: result | refused, text, counts} (counts: added, changed, unchanged, skipped, when said)."""
        who = who or (PERSON_IMPORTER if kind == "personnel" else VEHICLE_IMPORTER)
        self._as(who)
        BuiltIn().run_keyword("Goto E2E App", f"protected/records/import?kind={kind}")
        sl = self._sl()
        sl.wait_until_page_contains_element("css:main input[type=file]", timeout="30s")
        self._driver().find_element(By.CSS_SELECTOR, "main input[type=file]").send_keys(path)
        time.sleep(1)
        refused = self._shown_refusal()
        if not refused:
            button = self._driver().find_element(
                By.XPATH, "//main//button[normalize-space()='Import' and not(@disabled)]")
            button.click()
        end, found = time.time() + float(timeout), None
        while time.time() < end and found is None:
            found = self._shown_result() or self._shown_refusal()
            if found is None:
                time.sleep(0.5)
        if found is None:
            raise AssertionError(f"Importing {os.path.basename(path)} showed no result and no refusal within "
                                 f"{timeout} s. The page: {self._main_text()[:800]!r}")
        found["file"] = os.path.basename(path)
        logger.info(f"{kind} import of {found['file']}: {found['outcome']}: {found['text'][:1200]}")
        return found

    def _main_text(self) -> str:
        return self._driver().execute_script(
            "const m = document.querySelector('main'); return m ? m.innerText : '';") or ""

    def _shown_result(self) -> dict | None:
        text = self._driver().execute_script("""
            const r = document.querySelector('main [aria-label="Import result"]');
            return r ? r.innerText : null;""")
        if not text:
            return None
        counts = {}
        for key, pattern in (("added", r"(\d+) (?:\w+ )?added"), ("changed", r"(\d+) (?:\w+ )?(?:changed|updated)"),
                             ("unchanged", r"(\d+) already up to date"), ("skipped", r"(\d+) skipped")):
            m = re.search(pattern, text)
            counts[key] = int(m.group(1)) if m else 0
        return {"outcome": "result", "text": text, "counts": counts}

    def _shown_refusal(self) -> dict | None:
        text = self._driver().execute_script("""
            const a = [...document.querySelectorAll('main [role=alert]')].map(e => e.innerText.trim()).filter(Boolean);
            return a.length ? a.join(' | ') : null;""")
        return {"outcome": "refused", "text": text, "counts": {}} if text else None

    @keyword("Import Should Be Refused Clearly")
    def refused_clearly(self, found: dict, words: str):
        """The page refused the file (an alert, or a result that saved nothing), saying ``words`` (a regex), in its
        own words, not a library's or the server's."""
        text = found["text"]
        saved = found["counts"].get("added", 0) + found["counts"].get("changed", 0)
        problems = []
        if found["outcome"] == "result" and saved:
            problems.append(f"it saved {saved} row(s)")
        if not re.search(words, text, re.I):
            problems.append(f"it does not say /{words}/")
        raw = RAW.search(text)
        if raw:
            problems.append(f"it shows the parser's own words ({raw.group(0)!r})")
        if problems:
            raise AssertionError(f"Importing {found['file']}: " + "; ".join(problems) + f". The page says: {text[:700]!r}")

    @keyword("Import Counts Should Be")
    def counts_should_be(self, found: dict, **expected):
        if found["outcome"] != "result":
            raise AssertionError(f"Importing {found['file']} was refused: {found['text'][:500]!r}")
        wrong = {k: found["counts"].get(k) for k, v in expected.items() if found["counts"].get(k) != int(v)}
        if wrong:
            raise AssertionError(f"Importing {found['file']}: the result says {found['counts']}, expected "
                                 f"{ {k: int(v) for k, v in expected.items()} }. The page says: {found['text'][:700]!r}")

    @keyword("Import Result Should Not Show Raw Words")
    def no_raw(self, found: dict):
        raw = RAW.search(found["text"])
        if raw:
            raise AssertionError(f"Importing {found['file']}: the page shows the parser's own words ({raw.group(0)!r}): "
                                 f"{found['text'][:600]!r}")

    # ------------------------------------------------------------------ what was saved

    @keyword("Saved People With EDIPI")
    def people(self, edipi: str) -> list[dict]:
        self._as(PERSON_IMPORTER)
        status, found = self._api("GET", f"/personnel?edipi={quote(str(edipi))}&size=20")
        if status != 200:
            raise AssertionError(f"GET /personnel?edipi={edipi}: {status} {found}")
        rows = found.get("results", found) if isinstance(found, dict) else found
        rows = [r for r in rows or [] if str(r.get("edipi")) == str(edipi)]
        for r in rows:
            self._remember("person", int(r["id"]), PERSON_IMPORTER)
        return rows

    @keyword("Saved Vehicles With Serial")
    def vehicles(self, serial: str) -> list[dict]:
        self._as(VEHICLE_IMPORTER)
        status, found = self._api("GET", f"/equipment/all?serialNumber={quote(serial)}&size=20")
        if status != 200:
            raise AssertionError(f"GET /equipment/all?serialNumber={serial}: {status} {found}")
        rows = found.get("results", found) if isinstance(found, dict) else found
        rows = [r for r in rows or [] if str(r.get("serialNumber")) == serial]
        for r in rows:
            self._remember("vehicle", int(r["id"]), VEHICLE_IMPORTER)
        return rows

    def _remember(self, kind: str, rid: int, who: str):
        if (kind, rid, who) not in self.saved:
            self.saved.append((kind, rid, who))

    @keyword("Archive What The Imports Saved")
    def cleanup(self):
        """Archives every person and vehicle the tests found saved. Warns, never fails."""
        records, self.saved = list(self.saved), []
        for kind, rid, who in records:
            try:
                self._as(who)
                path = f"/{'personnel' if kind == 'person' else 'equipment'}/{rid}/archive?reason={quote(REASON)}"
                status, text = self._api("PUT", path)
                if status not in (200, 204):
                    raise AssertionError(f"{status} {text}")
                logger.info(f"Archived {kind} {rid}.")
            except Exception as error:
                logger.warn(f"Bad import cleanup: {kind} {rid} was not archived ({error}).")

    @keyword("Server Answer To A Big Upload")
    def big_upload(self, path: str, size_mb: int = 26, name: str = "big.csv", who: str = PERSON_IMPORTER):
        """Sends a CSV of ``size_mb`` MB (made in the browser) straight to POST ``path`` as the page would (multipart
        "file"), skipping the page's own size check. Returns (status, text)."""
        self._as(who)
        return self._driver().execute_async_script("""
            const [path, mb, name, done] = arguments;
            const line = 'x'.repeat(1023) + '\\n';
            const parts = []; for (let i = 0; i < mb * 1024; i++) parts.push(line);
            const form = new FormData(); form.append('file', new Blob(['EDIPI,Last Name\\n', ...parts], {type: 'text/csv'}), name);
            const headers = {}; const t = (window.GLADM_CONFIG || {}).csrfToken; if (t) headers['X-GLADM-CSRF'] = t;
            fetch('/sgen-tcp-api' + path, {method: 'POST', body: form, credentials: 'include', headers})
              .then(async r => done([r.status, (await r.text()).slice(0, 500)])).catch(e => done([0, String(e)]));""",
            path, int(size_mb), name)

    @keyword("Set Bad Imports Login")
    def set_login(self, who: str | None):
        self.who = who
