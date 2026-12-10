"""Reads of the files Future ops builds in the browser (results CSV, PowerPoint brief, PDF brief), standard library only.

Takes the base64 bytes "Get Captured Download" returns. Ported from the helpers of gladm/ui e2e/fops-brief-match.spec.ts
(briefText) and e2e/fops-exports-browser.spec.ts (csvRows, slideTexts).
"""

import base64
import io
import re
import zipfile

from robot.api.deco import keyword, library


def _plain(text: str, arrows: bool = False) -> str:
    if arrows:
        text = text.replace("≥", ">=").replace("→", "->")
    return re.sub(r"\s+", " ", text).strip()


def _shown_strings(data: bytes) -> list[str]:
    """Every string a PDF writes with Tj, in order (the file read as windows-1252, as the specs do)."""
    raw = data.decode("cp1252", errors="replace")
    found = re.findall(r"\(((?:[^()\\]|\\.)*)\) Tj", raw)
    return [re.sub(r"\\(.)", r"\1", s) for s in found]


@library(scope="GLOBAL", auto_keywords=False)
class ExportFiles:
    @keyword("Plain Line")
    def plain_line(self, text: str, arrows: bool = False) -> str:
        """Spaces collapsed; with arrows, the ≥ and → the PDF's font cannot write become >= and ->."""
        return _plain(str(text), bool(arrows))

    @keyword("PDF Shown Strings")
    def pdf_shown_strings(self, pdf_b64: str) -> list[str]:
        """Every string the PDF writes (its "(...) Tj" operators), escapes taken off."""
        return _shown_strings(base64.b64decode(pdf_b64))

    @keyword("Results Brief Text")
    def results_brief_text(self, pdf_b64: str) -> str:
        """briefText: the brief's strings joined, without each page's furniture (the marking at the top and the bottom
        and "Future ops results brief · Page n of m"). Fails when fewer than three furniture strings are found."""
        shown = _shown_strings(base64.b64decode(pdf_b64))
        furniture: set[int] = set()
        for i, s in enumerate(shown):
            if re.match(r"^Future ops results brief · Page \d+ of \d+$", s):
                furniture.add(i)
                if i >= 2 and shown[i - 1] == shown[i - 2] and "UNCLASSIFIED" in shown[i - 1]:
                    furniture.update({i - 1, i - 2})
        if len(furniture) < 3:
            raise AssertionError(f"The brief has no marking and page number on every page ({len(furniture)} found).")
        return _plain(" ".join(s for i, s in enumerate(shown) if i not in furniture), arrows=True)

    @keyword("CSV Rows")
    def csv_rows(self, csv_b64: str) -> list[list[str]]:
        """csvRows: the CSV's cells (RFC 4180, CRLF rows, a leading BOM dropped), the apostrophe that defuses a
        formula taken off."""
        body = base64.b64decode(csv_b64).decode("utf-8")
        if body.startswith("﻿"):
            body = body[1:]
        rows: list[list[str]] = []
        row: list[str] = []
        cell = ""
        quoted = False
        i = 0
        while i < len(body):
            ch = body[i]
            if quoted:
                if ch == '"' and i + 1 < len(body) and body[i + 1] == '"':
                    cell += '"'
                    i += 1
                elif ch == '"':
                    quoted = False
                else:
                    cell += ch
            elif ch == '"':
                quoted = True
            elif ch == ",":
                row.append(cell)
                cell = ""
            elif ch == "\r" and i + 1 < len(body) and body[i + 1] == "\n":
                row.append(cell)
                rows.append(row)
                row = []
                cell = ""
                i += 1
            else:
                cell += ch
            i += 1
        return [[re.sub(r"^'(?=[=+\-@])", "", c) for c in r] for r in rows]

    @keyword("CSV Value")
    def csv_value(self, rows: list[list[str]], label: str, case_insensitive: bool = False) -> str | None:
        """The second cell of the first row whose first cell is the label (None when there is none)."""
        want = _plain(label).lower() if case_insensitive else label
        for r in rows:
            first = r[0] if r else ""
            if (_plain(first).lower() if case_insensitive else first) == want:
                return r[1] if len(r) > 1 else None
        return None

    @keyword("XLSX Sheets")
    def xlsx_sheets(self, xlsx_b64: str) -> dict[str, list[list[str]]]:
        """An Excel workbook's sheets in order, {name: rows}: every row from 1 to the last one used (an empty row is
        []), each row's cells from column A to its last one used, as text (shared and inline strings, numbers as
        written). As ExcelJS reads them in users-export.spec.ts (worksheet names, getRow(n).getCell(c).value)."""
        import xml.etree.ElementTree as ET

        ns = {"m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}
        rel_ns = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
        archive = zipfile.ZipFile(io.BytesIO(base64.b64decode(xlsx_b64)))
        names = archive.namelist()
        shared: list[str] = []
        if "xl/sharedStrings.xml" in names:
            for si in ET.fromstring(archive.read("xl/sharedStrings.xml")).findall("m:si", ns):
                shared.append("".join(t.text or "" for t in si.iter(f"{{{ns['m']}}}t")))
        rels = {}
        for rel in ET.fromstring(archive.read("xl/_rels/workbook.xml.rels")):
            rels[rel.get("Id")] = rel.get("Target")
        out: dict[str, list[list[str]]] = {}
        for sheet in ET.fromstring(archive.read("xl/workbook.xml")).find("m:sheets", ns):
            target = rels[sheet.get(f"{{{rel_ns}}}id")].lstrip("/")
            path = target if target.startswith("xl/") else f"xl/{target}"
            rows: dict[int, dict[int, str]] = {}
            for row in ET.fromstring(archive.read(path)).iter(f"{{{ns['m']}}}row"):
                cells: dict[int, str] = {}
                for c in row.findall("m:c", ns):
                    col = 0
                    for ch in re.match(r"[A-Z]+", c.get("r", "A1")).group(0):
                        col = col * 26 + (ord(ch) - 64)
                    kind = c.get("t")
                    v = c.find("m:v", ns)
                    if kind == "s" and v is not None:
                        text = shared[int(v.text)]
                    elif kind == "inlineStr":
                        text = "".join(t.text or "" for t in c.iter(f"{{{ns['m']}}}t"))
                    else:
                        text = v.text if v is not None and v.text is not None else ""
                    cells[col] = text
                if cells:
                    rows[int(row.get("r"))] = cells
            last = max(rows) if rows else 0
            out[sheet.get("name")] = [
                [rows[r].get(c, "") for c in range(1, max(rows[r]) + 1)] if r in rows else [] for r in range(1, last + 1)
            ]
        return out

    @keyword("PPTX Slide Texts")
    def pptx_slide_texts(self, pptx_b64: str) -> list[str]:
        """slideTexts: each slide's text runs (<a:t>) in slide order, entities decoded, one string per slide (runs
        joined by new lines)."""
        archive = zipfile.ZipFile(io.BytesIO(base64.b64decode(pptx_b64)))
        names = [n for n in archive.namelist() if re.match(r"^ppt/slides/slide\d+\.xml$", n)]
        names.sort(key=lambda n: int(re.search(r"(\d+)\.xml$", n).group(1)))

        def decode(s: str) -> str:
            return (
                s.replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", '"').replace("&apos;", "'")
                .replace("&amp;", "&")
            )

        out = []
        for n in names:
            xml = archive.read(n).decode("utf-8")
            out.append("\n".join(decode(m) for m in re.findall(r"<a:t>([^<]*)</a:t>", xml)))
        return out
