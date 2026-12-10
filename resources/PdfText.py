"""Small PDF reads for e2e checks, without a PDF library: page count, visible text and form text-field values.

Reads base64 PDF bytes as a browser download hook returns them (see "Capture Next Download" in the WP-01 suite).
Streams compressed with FlateDecode are inflated so text inside them is found too.
"""

import base64
import re
import zlib

from robot.api.deco import keyword, library


def _raw(pdf_b64: str) -> bytes:
    return base64.b64decode(pdf_b64)


def _inflated(data: bytes) -> str:
    """The file as latin-1 text with every Flate stream inflated in place."""
    parts = [data.decode("latin-1")]
    for match in re.finditer(rb"stream\r?\n(.*?)\r?\nendstream", data, re.S):
        try:
            parts.append(zlib.decompress(match.group(1)).decode("latin-1"))
        except zlib.error:
            continue
    return "\n".join(parts)


@library(scope="GLOBAL", auto_keywords=False)
class PdfText:
    @keyword("PDF Page Count")
    def pdf_page_count(self, pdf_b64: str) -> int:
        """Number of /Type /Page objects (not /Pages)."""
        return len(re.findall(r"/Type\s*/Page\b(?!s)", _inflated(_raw(pdf_b64))))

    @keyword("PDF Text")
    def pdf_text(self, pdf_b64: str) -> str:
        """Everything readable in the file (raw and inflated streams), for Should Contain checks."""
        return _inflated(_raw(pdf_b64))

    @keyword("PDF Text Field Values")
    def pdf_text_field_values(self, pdf_b64: str, name: str) -> list[str]:
        """Values (/V) of every form field whose name (/T) is exactly `name`, in file order. Fields are found as
        dictionaries wherever they are (their own objects or inside a compressed object stream); literal and hex
        strings are read, UTF-16 (FEFF) included."""
        text = _inflated(_raw(pdf_b64))
        values = []
        for match in re.finditer(r"/T\s*(\((?:\\.|[^\\)])*\)|<[0-9A-Fa-f\s]*>)", text):
            if _pdf_string(match.group(1)) != name:
                continue
            body = _own_dict(text, match.start())
            value = re.search(r"/V\s*(\((?:\\.|[^\\)])*\)|<[0-9A-Fa-f\s]*>)", body)
            values.append(_pdf_string(value.group(1)) if value else "")
        return values


def _own_dict(text: str, at: int) -> str:
    """The top level of the dictionary that holds position `at`, nested dictionaries left out."""
    depth, start = 0, at
    while start > 0:
        if text.startswith(">>", start - 2):
            depth += 1
            start -= 2
        elif text.startswith("<<", start - 2):
            start -= 2
            if depth == 0:
                break
            depth -= 1
        else:
            start -= 1
    parts, depth, i = [], 1, start + 2
    while i < len(text) and depth:
        if text.startswith("<<", i):
            depth += 1
            i += 2
        elif text.startswith(">>", i):
            depth -= 1
            i += 2
        else:
            if depth == 1:
                parts.append(text[i])
            i += 1
    return "".join(parts)


def _pdf_string(token: str) -> str:
    """A PDF string token, (literal) or <hex>, as text; UTF-16BE when it starts with the FEFF mark."""
    if token.startswith("<"):
        raw = bytes.fromhex(re.sub(r"\s", "", token[1:-1]))
    else:
        raw = re.sub(r"\\([\\()\[\]])", r"\1", token[1:-1]).encode("latin-1")
    if raw.startswith(b"\xfe\xff"):
        return raw[2:].decode("utf-16-be", "replace")
    return raw.decode("latin-1")
