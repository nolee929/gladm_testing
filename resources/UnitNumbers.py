"""WP-18 step 5: a unit's numbers, read off every page that shows them, so the tests can say they agree.

Each ``Read ...`` keyword opens one page for a unit (and the units below it, today) and returns what it shows as plain
numbers. Only pages that count by the same rule are compared (tests/e2e/e2e_wp18_numbers_tests.robot); the rules come
from the server (``tcp.vehicle_states``, MorningReportService, StockMaths) and the pages' own explanations:

- vehicles: on hand = with the unit (attached, else owner) and in use; one state each per Zulu day (available, out,
  committed, deadlined, other); ready = on hand - deadlined. Same on the equipment status report, the equipment
  availability report, unit readiness and the equipment list opened from a report number (``counted=onHand``).
  Not compared: the Capacity board and Today's truck figures (trucks needing a driver, matched to a free driver), the
  T/E and allowance list (owned vehicles with a TAMCN), the motor pool (parked vehicles; committed counted as
  dispatched).
- people: assigned = Marines whose unit it is (attached ones count at their own unit); the morning report's columns and
  the personnel list opened from one of its numbers (``duty=``). Readiness's assigned is the same rule; its "available"
  is not (each availability type's include-in-capacity flag, not the morning report's present-for-duty columns), so it
  is only logged beside "Present for duty".
- supply: each item's newest LOGSTAT count in the last 30 days; the LOGSTAT Stock tab and Supply's Home glance use the
  same reads and maths. Readiness's Supplies card is not compared (only items with a stock target, newest LOGSTAT only).

Read-only: the pages are opened and read, nothing is changed.
"""
from __future__ import annotations

import re
import time

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn

_N = r"(\d[\d,]*)"

# Every table of the open page whose caption matches: {header: [cells]} rows, header cells read from its thead.
_TABLES = r"""
const want = new RegExp(arguments[0], 'i');
const text = (el) => (el ? el.innerText : '').replace(/\s+/g, ' ').trim();
const out = [];
for (const table of document.querySelectorAll('main table')) {
  const caption = text(table.querySelector('caption')) || table.getAttribute('aria-label') || '';
  if (!want.test(caption)) continue;
  const heads = [...table.querySelectorAll('thead th')].map((th) => text(th));
  const rows = [...table.querySelectorAll('tbody tr, tfoot tr')].map((tr) => {
    const cells = [...tr.querySelectorAll('th, td')];
    const row = {};
    cells.forEach((cell, i) => {
      row[heads[i] || ('col' + i)] = text(cell);
      const link = cell.querySelector('a[href]');
      if (link) row['link:' + (heads[i] || ('col' + i))] = link.href;
    });
    return row;
  });
  out.push({caption, heads, rows});
}
return out;
"""


def _int(text: str | None) -> int:
    match = re.search(r"-?\d[\d,]*", text or "")
    if not match:
        raise AssertionError(f"No number in {text!r}")
    return int(match.group(0).replace(",", ""))


@library(scope="GLOBAL")
class UnitNumbers:
    def _sl(self):
        return BuiltIn().get_library_instance("SeleniumLibrary")

    def _driver(self):
        return self._sl().driver

    def _open(self, page: str, ready: str, timeout: float = 30) -> str:
        """Opens ``page`` (under the app) and waits until its main text matches ``ready``; returns that text."""
        BuiltIn().run_keyword("Goto E2E App", page)
        end, words = time.time() + float(timeout), ""
        while time.time() < end:
            words = self._driver().execute_script(
                "const m = document.querySelector('main'); return m ? m.innerText : '';") or ""
            if re.search(ready, words):
                # Some pages fill in stages (LOGSTAT's figures come before its stock targets): wait until the text
                # holds still for a second and a half.
                steady = time.time() + 1.5
                while time.time() < min(steady, end):
                    time.sleep(0.5)
                    again = self._driver().execute_script(
                        "const m = document.querySelector('main'); return m ? m.innerText : '';") or ""
                    if again != words:
                        words, steady = again, time.time() + 1.5
                if re.search(ready, words):
                    return words
            time.sleep(0.5)
        raise AssertionError(f"{page} did not show /{ready}/ within {timeout} s. It shows: {words[:600]!r}")

    def _find(self, pattern: str, words: str, what: str) -> re.Match:
        match = re.search(pattern, words, re.S)
        if not match:
            raise AssertionError(f"{what}: /{pattern}/ is not on the page. It shows: {words[:1200]!r}")
        return match

    def _tables(self, caption: str) -> list[dict]:
        return self._driver().execute_script(_TABLES, caption) or []

    def _table(self, caption: str) -> dict:
        tables = self._tables(caption)
        if not tables:
            raise AssertionError(f"No table captioned /{caption}/ on {self._driver().current_url}")
        return tables[0]

    def _listed(self, page: str) -> int:
        """The list's total ("1–25 of N · as of ...") on ``page``; 0 for an empty list."""
        words = self._open(page, r"of \d[\d,]* · as of|\bNo (vehicles|equipment|Marines|people|personnel)\b|"
                                 r"Nothing (matches|to show)")
        match = re.search(r"of (\d[\d,]*) · as of", words)
        return int(match.group(1).replace(",", "")) if match else 0

    # ------------------------------------------------------------------ vehicles

    @keyword("Read Equipment Status Report")
    def equipment_status(self, unit: int) -> dict:
        """The equipment status report of ``unit`` and the units below it, today: its caption and legend, its inactive
        note, and its tables by unit, commodity and vehicle type (each row's numbers by column)."""
        words = self._open(f"protected/reports/equipment-status?unit={unit}&sub=true", r"vehicles not deadlined")
        caption = self._find(rf"{_N}% ready: {_N} of {_N} vehicles not deadlined", words, "Status report caption")
        legend = {}
        for state in ("Available", "Dispatched", "Committed", "Deadlined", "Other"):
            match = re.search(rf"\n{state}\s+{_N}\n", words)
            legend[state] = _int(match.group(1)) if match else 0
        inactive = re.search(rf"{_N} inactive vehicles? (is|are) not on hand", words)
        found = {
            "on hand": _int(caption.group(3)), "ready": _int(caption.group(2)), "ready %": _int(caption.group(1)),
            "available": legend["Available"], "out": legend["Dispatched"], "committed": legend["Committed"],
            "deadlined": legend["Deadlined"], "other": legend["Other"],
            "inactive": _int(inactive.group(1)) if inactive else 0,
        }
        for key, caption_re in (("by unit", r"by unit"), ("by commodity", r"by commodity"),
                                ("by type", r"by vehicle type")):
            table = self._table(rf"Equipment status {caption_re}")
            found[key] = [self._vehicle_row(row, table["heads"][0]) for row in table["rows"]]
        logger.info(f"Equipment status report: { {k: v for k, v in found.items() if not k.startswith('by ')} }")
        return found

    @staticmethod
    def _vehicle_row(row: dict, first: str) -> dict:
        def col(*names):
            for name in names:
                for key, value in row.items():
                    if not key.startswith("link:") and key.lower().startswith(name.lower()):
                        return _int(value)
            return 0
        name = row.get(first, "")  # the row's first column (the browser hands the row's keys back sorted)
        return {"name": name, "on hand": col("On hand"), "available": col("Available"),
                "out": col("Dispatched", "Out"), "committed": col("Committed"), "deadlined": col("Deadlined"),
                "other": col("Other"), "inactive": col("Inactive")}

    @keyword("Read Equipment Availability Report")
    def equipment_availability(self, unit: int) -> dict:
        """Today's summary of the equipment availability report of ``unit`` and the units below it."""
        words = self._open(f"protected/reports/equipment-availability?unit={unit}&sub=true", r"vehicles available on")
        day = self._find(rf"{_N} of {_N} vehicles available on [^:]*\(\d+%\): {_N} deadlined, {_N} committed, "
                         rf"{_N} out on the road", words, "Availability report summary")
        ready = self._find(rf"Readiness {_N}%: {_N} of {_N} vehicles not deadlined", words, "Availability report")
        found = {"available": _int(day.group(1)), "on hand": _int(day.group(2)), "deadlined": _int(day.group(3)),
                 "committed": _int(day.group(4)), "out": _int(day.group(5)), "ready": _int(ready.group(2)),
                 "ready on hand": _int(ready.group(3)), "ready %": _int(ready.group(1))}
        logger.info(f"Equipment availability report: {found}")
        return found

    @keyword("Read Unit Readiness")
    def readiness(self, unit: int) -> dict:
        """Unit readiness of ``unit`` today: the total's People and Vehicles cards, and each line of Readiness by unit
        (the unit on its own, then each unit below it with everything under it)."""
        words = self._open(f"protected/readiness?unit={unit}", r"of \d[\d,]* ready")
        vehicles = self._find(rf"{_N} of {_N} ready\s+{_N} deadlined, {_N} out, {_N} committed", words,
                              "Readiness Vehicles card")
        people = self._find(rf"{_N} of {_N} available", words, "Readiness People card")
        found = {"vehicles": {"ready": _int(vehicles.group(1)), "on hand": _int(vehicles.group(2)),
                              "deadlined": _int(vehicles.group(3)), "out": _int(vehicles.group(4)),
                              "committed": _int(vehicles.group(5))},
                 "people": {"available": _int(people.group(1)), "assigned": _int(people.group(2))},
                 "by unit": []}
        for row in self._table(r"^Readiness by unit")["rows"]:
            name = row.get("Unit", "")
            v = re.search(rf"{_N} of {_N} ready\s*{_N} deadlined, {_N} out, {_N} committed", row.get("Vehicles", ""))
            p = re.search(rf"{_N} of {_N} available", row.get("People", ""))
            found["by unit"].append({
                "name": re.sub(r", on its own$", "", name), "own": name.endswith(", on its own"),
                "vehicles": {"ready": _int(v.group(1)), "on hand": _int(v.group(2)), "deadlined": _int(v.group(3)),
                             "out": _int(v.group(4)), "committed": _int(v.group(5))} if v else None,
                "people": {"available": _int(p.group(1)), "assigned": _int(p.group(2))} if p else None})
        logger.info(f"Unit readiness: {found}")
        return found

    @keyword("Read Readiness Vehicles By Type")
    def readiness_by_type(self, unit: int) -> list[dict]:
        """Unit readiness's Vehicles view of ``unit`` today: each vehicle type's numbers."""
        self._open(f"protected/readiness?unit={unit}&view=vehicles", r"Vehicles by type")
        table = self._table(r"^Vehicles by type")
        rows = [self._vehicle_row(row, table["heads"][0]) for row in table["rows"]]
        logger.info(f"Readiness vehicles by type: {len(rows)} types")
        return rows

    @keyword("Count Listed Vehicles")
    def listed_vehicles(self, unit: int, state: str | None = None) -> int:
        """The equipment list opened from a report number: the vehicles of ``unit`` and the units below it on hand
        (``state``: one state only, AVAILABLE, OUT, COMMITTED, DEADLINED, OTHER or INACTIVE)."""
        page = f"protected/records/equipment?unit={unit}&counted=onHand" + (f"&cstate={state}" if state else "")
        n = self._listed(page)
        logger.info(f"Equipment list {state or 'on hand'}: {n}")
        return n

    # ------------------------------------------------------------------ people

    @keyword("Read Morning Report")
    def morning_report(self, unit: int) -> dict:
        """The morning report of ``unit`` (always with the units below it), now: its totals, and its table by unit
        (each row's numbers by column, and each Total-row number's list link)."""
        words = self._open(f"protected/morning-report?unit={unit}", r"Morning report by unit")
        totals = {}
        for label in ("Assigned", "Present for duty", "JPERSTAT", "Other"):
            match = re.search(rf"\n{label}\n{_N}\n", words)
            totals[label] = _int(match.group(1)) if match else None
        table = self._table(r"^Morning report by unit")
        rows, links = [], {}
        for row in table["rows"]:
            numbers = {k: _int(v) for k, v in row.items()
                       if not k.startswith("link:") and k != "Unit" and re.fullmatch(r"\d[\d,]*", v or "")}
            rows.append({"name": row.get("Unit", ""), **numbers})
            if row.get("Unit", "") == "Total":
                links = {k[5:]: v for k, v in row.items() if k.startswith("link:")}
        found = {"totals": totals, "heads": [h for h in table["heads"] if h != "Unit"], "rows": rows,
                 "links": links}
        logger.info(f"Morning report: totals {totals}; rows {rows}")
        return found

    @keyword("Count Listed People")
    def listed_people(self, link: str) -> int:
        """The personnel list a morning report number opens (its own link)."""
        page = re.sub(r"^.*?/sgen-tcp/", "", link)
        n = self._listed(page)
        logger.info(f"Personnel list {page}: {n}")
        return n

    # ------------------------------------------------------------------ supply

    @keyword("Read LOGSTAT Stock")
    def logstat_stock(self, unit: int) -> dict:
        """The LOGSTAT Stock tab of ``unit`` and the units below it: its figures and its two list counts."""
        words = self._open(f"protected/logstat?unit={unit}&sub=true&tab=stock", r"Items reported|No LOGSTAT")
        if not re.search(r"Items reported", words):
            return {"items": 0, "need resupply": 0, "fewest": None}
        items = self._find(rf"Items reported\n{_N}", words, "LOGSTAT figures")
        need = self._find(rf"Need resupply\n{_N}", words, "LOGSTAT figures")
        fewest = re.search(rf"Fewest days of supply: ([^\n]+)\n{_N} days?", words)
        all_items = self._find(rf"All items \({_N}\)", words, "LOGSTAT list")
        need_list = self._find(rf"Need resupply \({_N}\)", words, "LOGSTAT list")
        found = {"items": _int(items.group(1)), "need resupply": _int(need.group(1)),
                 "fewest": (fewest.group(1).strip(), _int(fewest.group(2))) if fewest else None,
                 "listed": _int(all_items.group(1)), "listed need resupply": _int(need_list.group(1))}
        logger.info(f"LOGSTAT stock: {found}")
        return found

    @keyword("Read Supply Glance")
    def supply_glance(self, unit: int) -> dict:
        """Supply's Home, Stock at a glance, for ``unit`` and the units below it: its figures and its class table."""
        words = self._open(f"protected/apps/supply?unit={unit}&sub=1&view=areas", r"Stock at a glance")
        need = self._find(rf"Items that need resupply\n{_N} of {_N}", words, "Supply glance")
        fewest = re.search(rf"Fewest days of supply: ([^\n]+)\n{_N} days?", words)
        classes = []
        tables = self._tables(r"class of supply")
        for row in tables[0]["rows"] if tables else []:
            classes.append({"class": row.get("Class of supply", ""), "items": _int(row.get("Items")),
                            "need resupply": _int(row.get("Need resupply")),
                            "fewest": _int(row["Fewest days"]) if re.search(r"\d", row.get("Fewest days", "")) else None})
        found = {"need resupply": _int(need.group(1)), "items": _int(need.group(2)),
                 "fewest": (fewest.group(1).strip(), _int(fewest.group(2))) if fewest else None, "classes": classes}
        logger.info(f"Supply glance: {found}")
        return found

    # ------------------------------------------------------------------ checks

    @keyword("Numbers Should Agree")
    def numbers_should_agree(self, what: str, **shown):
        """Every page in ``shown`` (page=number) shows the same ``what``; the failure lists them all."""
        values = {page: int(n) for page, n in shown.items()}
        if len(set(values.values())) != 1:
            listed = "; ".join(f"{page}: {n}" for page, n in values.items())
            raise AssertionError(f"{what} differs between pages: {listed}")
        logger.info(f"{what}: {next(iter(values.values()))} on {', '.join(values)}")

    @keyword("Rows Should Add Up")
    def rows_should_add_up(self, what: str, rows: list, total: dict, *keys: str):
        """Each of ``keys`` summed over ``rows`` is ``total``'s (the page's own total, or its total elsewhere)."""
        wrong = []
        for key in keys:
            summed = sum(int(row.get(key) or 0) for row in rows)
            if summed != int(total.get(key) or 0):
                wrong.append(f"{key}: rows add up to {summed}, the total says {total.get(key)}")
        if wrong:
            raise AssertionError(f"{what}: " + "; ".join(wrong) + f". Rows: {rows}")
        logger.info(f"{what}: {len(rows)} rows add up for {', '.join(keys)}")

    @keyword("Unit Lines Should Agree")
    def unit_lines_should_agree(self, status: dict, readiness: dict, morning: dict):
        """Each unit's own line agrees across the status report (vehicles), unit readiness (vehicles, people assigned)
        and the morning report (people assigned). The top unit's line is its own vehicles and Marines ("Its own
        vehicles", "on its own", "own Marines"); every unit below it counts everything under it."""
        def key(name: str) -> str:
            name = re.sub(r"\s*(Its own vehicles|, on its own|, own Marines)\s*$", "", name).strip()
            return name

        report = {key(r["name"]): r for r in status["by unit"]}
        morning_rows = [r for r in morning["rows"] if r["name"] != "Total"]
        wrong = []
        for line in readiness["by unit"]:
            name = line["name"]
            row = report.get(name)
            if row is None:
                wrong.append(f"{name}: on unit readiness, not on the status report's units {list(report)}")
                continue
            v = line["vehicles"] or {}
            for k in ("on hand", "deadlined", "out", "committed"):
                if v.get(k) != row[k]:
                    wrong.append(f"{name} vehicles {k}: readiness {v.get(k)}, status report {row[k]}")
            if v.get("ready") != row["on hand"] - row["deadlined"]:
                wrong.append(f"{name} vehicles ready: readiness {v.get('ready')}, status report on hand - deadlined "
                             f"{row['on hand'] - row['deadlined']}")
            # The morning report names units by short name: matched by position (the same order: the unit's own,
            # then the units below it), and the count of lines must agree.
        if len(morning_rows) != len(readiness["by unit"]):
            wrong.append(f"{len(readiness['by unit'])} units on readiness, {len(morning_rows)} on the morning report")
        else:
            for line, row in zip(readiness["by unit"], morning_rows):
                assigned = (line["people"] or {}).get("assigned")
                if assigned != row.get("Assigned"):
                    wrong.append(f"{line['name']} people assigned: readiness {assigned}, morning report "
                                 f"({row['name']}) {row.get('Assigned')}")
                logger.info(f"{line['name']}: readiness available {(line['people'] or {}).get('available')}, "
                            f"morning report present {row.get('Present')} (counted by different rules; not compared)")
        if wrong:
            raise AssertionError("Unit lines differ: " + "; ".join(wrong))
