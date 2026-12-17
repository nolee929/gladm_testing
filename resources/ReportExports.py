"""WP-18 step 6: what is inside a report's Excel, CSV and PDF exports, against what the page shows.

A report page's Export menu (UI modules/shared/report/ExportMenu.tsx, files built in the browser by exportAll.ts)
writes the same layout in all three formats: the site's marking first and last, the title (also the file's name), the
notes (scope, day, how it counts, "Exported ..."), a header row, then the rows. ``Export Report As`` presses Export and
a format, catches the file (the "Capture Next Download" of e2e_shared_steps.resource) and reads it:

- csv and xlsx: the rows as text (the workbook's first sheet; numbers as the cells show them);
- pdf: every string the PDF writes, in order, with lines jsPDF wrote two bytes a character (a character its built-in
  font cannot write; local feedback #10) decoded and listed apart.

The checks a test needs: ``Export Layout Should Be Kept`` (marking, title, notes, header), ``Workbook And CSV Should
Hold The Same Rows``, ``Export Rows`` (the rows under the header, by header), ``PDF Should Hold The Export`` (title,
notes, headings and every row's first cell are in the PDF) and ``Export Notes Should Read As The Page Does``.
"""
from __future__ import annotations

import base64
import re

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn

FORMATS = {"xlsx": "Excel workbook (.xlsx)", "csv": "CSV file (.csv)", "pdf": "PDF (.pdf)"}
_RAW_TIME = re.compile(r"\d{4}-\d\d-\d\dT\d\d:\d\d(:\d\d(\.\d+)?)?Z?")


def _plain(text) -> str:
    return re.sub(r"\s+", " ", str(text if text is not None else "")).strip()


def _trimmed(row: list) -> list[str]:
    cells = [_plain(c) for c in row]
    while cells and cells[-1] == "":
        cells.pop()
    return cells


def _pdf_strings(data: bytes) -> tuple[list[str], list[str]]:
    """Every "(...) Tj" string of the PDF in order, and those written two bytes a character (decoded)."""
    import zlib
    chunks = [data]
    for match in re.finditer(rb"stream\r?\n(.*?)\r?\nendstream", data, re.S):
        try:
            chunks.append(zlib.decompress(match.group(1)))
        except zlib.error:
            continue
    strings, wide = [], []
    for chunk in chunks:
        for raw in re.findall(rb"\(((?:[^()\\]|\\.)*)\) Tj", chunk, re.S):
            raw = re.sub(rb"\\(.)", rb"\1", raw)
            if raw.count(b"\x00") * 2 >= len(raw) - 2 and len(raw) > 2:
                body = raw[1:] if len(raw) % 2 else raw
                text = body.decode("utf-16-be", errors="replace")
                wide.append(text)
                strings.append(text)
            else:
                strings.append(raw.decode("cp1252", errors="replace"))
    return strings, wide


@library(scope="GLOBAL")
class ReportExports:
    def _sl(self):
        return BuiltIn().get_library_instance("SeleniumLibrary")

    @keyword("Export Report As")
    def export_as(self, fmt: str) -> dict:
        """Presses the page's Export and ``fmt`` (xlsx, csv or pdf) and reads the file: {name, format, rows} for xlsx
        and csv, {name, format, strings, wide} for pdf."""
        builtin = BuiltIn()
        builtin.run_keyword("Capture Next Download")
        sl = self._sl()
        sl.wait_until_element_is_enabled("css:main button[data-export-menu]", timeout="30s")
        sl.click_element("css:main button[data-export-menu]")
        item = f"xpath://*[@role='menuitem'][normalize-space()='{FORMATS[fmt]}']"
        sl.wait_until_element_is_visible(item, timeout="10s")
        sl.click_element(item)
        file = builtin.run_keyword("Get Captured Download")
        data = base64.b64decode(file["base64"])
        found = {"name": file["name"], "format": fmt}
        if fmt == "pdf":
            found["strings"], found["wide"] = _pdf_strings(data)
            logger.info(f"{file['name']}: {len(found['strings'])} strings, {len(found['wide'])} written two bytes a "
                        f"character: {found['wide']}")
        elif fmt == "csv":
            found["rows"] = [_trimmed(r) for r in builtin.run_keyword("CSV Rows", file["base64"])]
            # As written (CSV Rows takes off the ' that keeps a spreadsheet from running a cell as a formula).
            found["raw"] = data.decode("utf-8-sig", errors="replace")
        else:
            sheets = builtin.run_keyword("XLSX Sheets", file["base64"])
            import io
            import zipfile
            with zipfile.ZipFile(io.BytesIO(data)) as book:
                # Formula cells (<f>): a report workbook writes every cell as a value, never a formula.
                found["formulas"] = sum(len(re.findall(rb"<f[ >/]", book.read(n)))
                                        for n in book.namelist() if n.startswith("xl/worksheets/"))
            found["sheets"] = list(sheets)
            found["rows"] = [_trimmed(r) for r in next(iter(sheets.values()))]
        if "rows" in found:
            logger.info(f"{file['name']}: {len(found['rows'])} rows; the first {found['rows'][:12]}")
        return found

    # ------------------------------------------------------------------ layout

    @staticmethod
    def _header_index(rows: list[list[str]]) -> int:
        """The header row: the first row after the title with three cells or more."""
        for i, row in enumerate(rows[2:], start=2):
            if len(row) >= 3:
                return i
        raise AssertionError(f"No header row in the export: {rows[:10]}")

    @keyword("Export Layout Should Be Kept")
    def layout(self, export: dict, title: str | None = None) -> dict:
        """The marking is the first and the last row (one cell, not empty), the title is the second row and the file's
        name, then notes, then the header row. Returns {marking, title, notes, header}."""
        rows = export["rows"]
        name = re.sub(r"\.(csv|xlsx|pdf)$", "", export["name"])
        wrong = []
        if not rows or len(rows[0]) != 1 or not rows[0][0]:
            wrong.append(f"the first row is not the marking: {rows[:1]}")
        elif rows[-1] != rows[0]:
            wrong.append(f"the last row {rows[-1:]} is not the marking {rows[0]}")
        if len(rows) < 2 or rows[1] != [name]:
            wrong.append(f"the title row {rows[1:2]} is not the file's name {name!r}")
        if title is not None and name != title:
            wrong.append(f"the title is {name!r}, not {title!r}")
        if wrong:
            raise AssertionError(f"{export['name']}: " + "; ".join(wrong))
        h = self._header_index(rows)
        notes = [r[0] for r in rows[2:h] if r]
        if not any(n.startswith("Exported ") for n in notes):
            raise AssertionError(f"{export['name']}: no \"Exported ...\" note among {notes}")
        return {"marking": rows[0][0], "title": name, "notes": notes, "header": rows[h]}

    @keyword("Workbook And CSV Should Hold The Same Rows")
    def same_rows(self, xlsx: dict, csv: dict):
        """The workbook's first sheet and the CSV hold the same cells, row by row."""
        a, b = xlsx["rows"], csv["rows"]
        diffs = [f"row {i + 1}: workbook {x}, CSV {y}" for i, (x, y) in enumerate(zip(a, b)) if x != y]
        if len(a) != len(b):
            diffs.insert(0, f"{len(a)} rows in the workbook, {len(b)} in the CSV")
        if diffs:
            raise AssertionError(f"{xlsx['name']} and {csv['name']} differ: " + "; ".join(diffs[:8]))
        logger.info(f"{xlsx['name']} and {csv['name']}: the same {len(a)} rows")

    @keyword("Export Rows")
    def export_rows(self, export: dict) -> list[dict]:
        """The rows under the header row (the marking left out), each by its header."""
        rows = export["rows"]
        h = self._header_index(rows)
        header = rows[h]
        body = [r for r in rows[h + 1:-1] if any(r)]
        return [{header[i]: (r[i] if i < len(r) else "") for i in range(len(header))} for r in body]

    @keyword("Export Notes Should Read As The Page Does")
    def notes_plain(self, layout: dict):
        """No note shows a machine timestamp ("2026-12-16T17:53:33.239Z"): the pages write "16 Dec 2026 1753Z"."""
        raw = [n for n in layout["notes"] if _RAW_TIME.search(n)]
        if raw:
            raise AssertionError(f"{layout['title']}: a note shows a raw timestamp: {raw}")

    # ------------------------------------------------------------------ pdf

    @keyword("PDF Should Hold The Export")
    def pdf_holds(self, pdf: dict, layout: dict, rows: list[dict]):
        """The PDF writes the title, every note but "Exported ..." (its time can be a minute apart), every heading and
        every row's first cell (spaces collapsed: a long cell may wrap)."""
        text = _plain(" ".join(pdf["strings"]))
        squeezed = re.sub(r"\s+", "", text)
        missing = []
        wants = [layout["title"], *[n for n in layout["notes"] if not n.startswith("Exported ")], *layout["header"]]
        first = layout["header"][0]
        wants += sorted({r[first] for r in rows if r.get(first)})
        for want in wants:
            if re.sub(r"\s+", "", want) not in squeezed:
                missing.append(want)
        if missing:
            raise AssertionError(f"{pdf['name']} does not write: {missing[:10]}"
                                 + (f" (and {len(missing) - 10} more)" if len(missing) > 10 else ""))
        logger.info(f"{pdf['name']}: holds the title, {len(layout['notes'])} notes, {len(layout['header'])} headings "
                    f"and {len(rows)} rows' first cells")

    @keyword("PDF Text In Pieces")
    def pdf_pieces(self, pdf: dict) -> dict:
        """How broken up the PDF's text is: the share of the strings it writes that are one or two letters (numbers
        left out), and its pages. A table too wide for the page wraps every cell a letter or two a line (local
        feedback #12: 57% on the equipment availability PDF; the other report PDFs are 0 to 11%)."""
        strings = pdf["strings"]
        letters = sum(1 for x in strings if len(x.strip()) <= 2 and not re.fullmatch(r"\s*\d+%?\s*", x))
        share = round(100 * letters / max(1, len(strings)))
        logger.info(f"{pdf['name']}: {len(strings)} strings, {letters} of one or two letters ({share}%)")
        return {"share": share, "strings": len(strings), "letters": letters}

    @keyword("PDF Lines Written Two Bytes A Character")
    def pdf_wide(self, pdf: dict) -> list[str]:
        """The PDF's lines its font cannot write as they are (jsPDF wrote them two bytes a character), decoded."""
        return list(pdf["wide"])
