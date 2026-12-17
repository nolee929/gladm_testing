"""WP-18 step 9: the clocks today's tests don't try. US daylight-saving change days, the Zulu date rollover (the
browser's date not the Zulu date), a unit across the date line from the user (Okinawa, Asia/Tokyo) and records
spanning midnight Zulu.

GLADM's convention (ui/src/ui/when.ts): times are typed and shown in Zulu; a Zulu box shows the unit's own time
under it ("Unit time: 17 Dec 00:00 PST"); "local" is the unit's zone, never the device's; every "day" is a Zulu day.
The browser's zone is set with CDP (Emulation.setTimezoneOverride); the clocks are real (the server's is not faked).

What a test changes on the local stack is put back in its teardown: the site flag enableSimplifiedNavigation (its
Local | Zulu switch on every Zulu box) and a unit's time zone.
"""
from __future__ import annotations

import datetime as dt
import re
import time
from urllib.parse import urlencode
from zoneinfo import ZoneInfo

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn
from selenium.webdriver.common.by import By
from selenium.webdriver.common.keys import Keys

MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
FLAG = "enableSimplifiedNavigation"
WIZARD = "protected/requests/new?copyFrom=900000304"  # a GDC TMR to copy (step 4's wizard)


def day_words(day: dt.date) -> str:
    """'16 Dec 2026', as GLADM's date boxes show a day."""
    return f"{day.day:02d} {MONTHS[day.month - 1]} {day.year}"


@library(scope="GLOBAL")
class TimeEdges:
    def __init__(self):
        self.who: str | None = None
        self.zone_restore: list[tuple[int, dict]] = []
        self.flag_was: bool | None = None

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

    def _go(self, path: str, wait_text: str | None = None, settle: float = 2.0):
        BuiltIn().run_keyword("Goto E2E App", path)
        if wait_text:
            self._sl().wait_until_page_contains(wait_text, timeout="40s")
        time.sleep(settle)

    def _main(self) -> str:
        return self._driver().execute_script(
            "const m = document.querySelector('main'); return m ? m.innerText : '';") or ""

    # ------------------------------------------------------------------ clocks and zones

    @keyword("Zulu Today")
    def zulu_today(self) -> dt.date:
        return dt.datetime.now(dt.timezone.utc).date()

    @keyword("Day Words")
    def day_words_kw(self, day) -> str:
        return day_words(day if isinstance(day, dt.date) else dt.date.fromisoformat(str(day)))

    @keyword("Put The Browser Where Its Date Is Not Zulu's")
    def zone_off_zulu(self) -> dict:
        """Sets the browser's zone to one whose date differs from the Zulu date right now: UTC+14 (Kiritimati) from
        10:00Z, UTC-11 (Pago Pago) before 11:00Z. Returns {zone, local, zulu} (dates)."""
        now = dt.datetime.now(dt.timezone.utc)
        zone = "Pacific/Kiritimati" if now.hour >= 10 else "Pacific/Pago_Pago"
        local = now.astimezone(ZoneInfo(zone)).date()
        if local == now.date():
            raise AssertionError(f"{zone} has the Zulu date at {now:%H%MZ}: the choice of zones is wrong.")
        self.set_zone(zone)
        logger.info(f"Browser in {zone}: its date {local}, the Zulu date {now.date()} ({now:%H%MZ}).")
        return {"zone": zone, "local": local, "zulu": now.date()}

    @keyword("Put The Browser In")
    def set_zone(self, zone: str):
        self._driver().execute_cdp_cmd("Emulation.setTimezoneOverride", {"timezoneId": zone})

    @keyword("Browser Date")
    def browser_date(self) -> str:
        return self._driver().execute_script("return new Date().toString()")

    # ------------------------------------------------------------------ site flag and unit zone (put back)

    @keyword("Turn On Local Time Entry")
    def flag_on(self):
        """System Support turns on the site flag that gives every Zulu box a Local | Zulu switch. Put back by
        Put Back The Clock Settings."""
        self._as("demo.all")
        status, flags = self._api("GET", "/system/features")
        if self.flag_was is None:
            self.flag_was = any(f.get("name") == FLAG and f.get("enabled") for f in flags or [])
        status, text = self._api("PUT", f"/system/features/{FLAG}", {"enabled": True})
        if status != 200:
            raise AssertionError(f"Turning on {FLAG}: {status} {text}")

    @keyword("Set The Unit's Time Zone")
    def set_unit_zone(self, unit_id: int, zone: str):
        """System Support sets unit ``unit_id``'s time zone (Unit settings > Time zone). Put back by Put Back The
        Clock Settings."""
        self._as("demo.all")
        status, before = self._api("GET", f"/units/{int(unit_id)}/unitsettings")
        if status != 200:
            raise AssertionError(f"GET /units/{unit_id}/unitsettings: {status} {before}")
        settings = (before or {}).get("settings") or {}
        self.zone_restore.append((int(unit_id), {k: settings.get(k) for k in ("timeZone", "timeZoneConfirmed",
                                                                              "timeZoneSource")}))
        status, text = self._api("PUT", f"/units/{int(unit_id)}/unitsettings", {"settings": {"timeZone": zone}})
        if status not in (200, 204):
            raise AssertionError(f"Setting unit {unit_id}'s zone to {zone}: {status} {text}")

    @keyword("Put Back The Clock Settings")
    def put_back(self):
        """The site flag as it was, and each changed unit's zone (from its grid when it came from there). Warns,
        never fails."""
        if self.flag_was is None and not self.zone_restore:
            return
        try:
            self._as("demo.all")
        except Exception as error:  # noqa: BLE001
            logger.warn(f"Clock settings not put back: sign-in failed ({error}).")
            return
        if self.flag_was is not None:
            status, text = self._api("PUT", f"/system/features/{FLAG}", {"enabled": bool(self.flag_was)})
            if status != 200:
                logger.warn(f"{FLAG} not put back to {self.flag_was}: {status} {text}")
            self.flag_was = None
        for unit_id, was in reversed(self.zone_restore):
            if was.get("timeZoneSource") == "location":
                status, text = self._api("POST", f"/units/{unit_id}/time-zone/from-location")
            else:
                status, text = self._api("PUT", f"/units/{unit_id}/unitsettings",
                                         {"settings": {"timeZone": was.get("timeZone")}})
            if status not in (200, 204):
                logger.warn(f"Unit {unit_id}'s zone not put back to {was}: {status} {text}")
                continue
            self._api("PUT", f"/units/{unit_id}/unitsettings",
                      {"settings": {"timeZoneConfirmed": bool(was.get("timeZoneConfirmed"))}})
            status, now = self._api("GET", f"/units/{unit_id}/unitsettings")
            zone = ((now or {}).get("settings") or {}).get("timeZone")
            if zone != was.get("timeZone"):
                logger.warn(f"Unit {unit_id}'s zone reads {zone}, it was {was.get('timeZone')}.")
        self.zone_restore = []

    # ------------------------------------------------------------------ the TMR wizard's Zulu boxes

    @keyword("Open The TMR Wizard's Where And When")
    def open_wizard(self, who: str = "demo.dispatcher"):
        self._as(who)
        self._go(WIZARD, "Copied", settle=3)
        self._driver().find_element(By.XPATH, "//main//button[normalize-space()='Next']").click()
        self._sl().wait_until_page_contains("Pickup/Departure (", timeout="30s")
        time.sleep(1.5)

    @keyword("Type In The Pickup Box")
    def type_pickup(self, date: str, clock: str, side: str | None = None) -> str:
        """Types ``date`` ("14 Mar 2027") and ``clock`` ("02:30") in the Pickup/Departure box, on the ``side`` of its
        Local | Zulu switch when given. Returns the box's text (its label and the lines under it)."""
        d = self._driver()
        if side:
            switch = d.find_element(By.XPATH, "//main//fieldset[legend[starts-with(normalize-space(), "
                                              "'Type Pickup/Departure in')]]//button[normalize-space()=$s]"
                                    .replace("$s", f"'{side}'"))
            if switch.get_attribute("aria-pressed") != "true":
                switch.click()
                time.sleep(0.5)
        for part, text in (("date", date), ("time", clock)):
            box = d.find_element(By.XPATH, f"//main//input[contains(@aria-label, 'Pickup/Departure') and "
                                           f"contains(@aria-label, ', {part}')]")
            box.send_keys(Keys.CONTROL, "a")
            box.send_keys(text, Keys.TAB)
            time.sleep(0.4)
        time.sleep(0.8)
        text = self._main()
        start = text.find("Pickup/Departure (")
        block = text[start:start + 420]
        end = block.find("Pickup/Departure POC")
        block = block[:end] if end > 0 else block
        logger.info(f"Typed {date} {clock} ({side or 'as it opens'}): {block!r}")
        return block

    # ------------------------------------------------------------------ the day pages

    @keyword("Day Box Value")
    def day_box(self, path: str, label: str, who: str = "demo.dispatcher") -> str:
        """Opens ``path`` and returns the value of its day box labelled ``label`` (e.g. "Day (Zulu)")."""
        self._as(who)
        self._go(path, label)
        return self._box(label).get_attribute("value")

    def _box(self, label: str):
        return self._driver().execute_script("""
            const want = arguments[0];
            return [...document.querySelectorAll('main input')].find(i => {
              const l = (i.getAttribute('aria-label') || (i.labels && i.labels[0] ? i.labels[0].innerText : '')).trim();
              return l === want || l.split('\\n')[0].trim() === want;
            }) || null;""", label)

    @keyword("Type In The Day Box")
    def type_day(self, label: str, text: str) -> str:
        box = self._box(label)
        if box is None:
            raise AssertionError(f"No day box labelled {label!r} on the page.")
        box.send_keys(Keys.CONTROL, "a")
        box.send_keys(text, Keys.TAB)
        time.sleep(1.5)
        return self._box(label).get_attribute("value")

    @keyword("Press The Day Button")
    def press_day_button(self, name: str, label: str) -> str:
        self._driver().find_element(By.XPATH, f"//main//button[normalize-space()='{name}']").click()
        time.sleep(1.5)
        return self._box(label).get_attribute("value")

    # ------------------------------------------------------------------ records across midnight Zulu

    @keyword("Missions Across Midnight Zulu")
    def missions_across(self, unit_id: int = 900000025, days: int = 14, who: str = "demo.dispatcher",
                        late_from: int | None = None) -> list[dict]:
        """The unit's missions in the coming and past ``days`` whose start and finish (start + duration hours) fall
        on different Zulu days: [{number, start, end}] (datetimes, UTC). With ``late_from`` (an hour), those that
        leave at or after that Zulu hour instead."""
        self._as(who)
        today = self.zulu_today()
        start = dt.datetime.combine(today - dt.timedelta(days=int(days)), dt.time(), dt.timezone.utc)
        end = start + dt.timedelta(days=2 * int(days))
        query = {"organizationId": int(unit_id), "includeSubordinateUnits": "true",
                 "dateRangeStart": start.strftime("%Y-%m-%dT%H:%M:%SZ"),
                 "dateRangeEnd": end.strftime("%Y-%m-%dT%H:%M:%SZ"),
                 "sortField": "missionNumber", "sortOrder": "asc", "page": 0, "size": 200}
        status, page = self._api("GET", "/missions?" + urlencode(query))
        if status != 200:
            raise AssertionError(f"GET /missions: {status} {page}")
        rows = page.get("results", page.get("content", [])) if isinstance(page, dict) else page
        found = []
        for m in rows or []:
            begin, hours = m.get("startDateTime") or m.get("startDatetime"), m.get("missionDuration")
            if not begin or hours in (None, ""):
                continue
            at = dt.datetime.fromisoformat(str(begin).replace("Z", "+00:00")).astimezone(dt.timezone.utc)
            finish = at + dt.timedelta(hours=float(hours))
            if late_from is not None:
                if at.hour >= int(late_from):
                    found.append({"number": m.get("missionNumber"), "start": at, "end": finish})
            elif finish.date() != at.date() and finish > at:
                found.append({"number": m.get("missionNumber"), "start": at, "end": finish})
        logger.info(f"{len(rows or [])} missions read; chosen: "
                    + "; ".join(f"{f['number']} {f['start']:%d %b %H%MZ} - {f['end']:%d %b %H%MZ}" for f in found))
        return found

    @keyword("Run Roster Missions On")
    def roster_on(self, day: dt.date, unit_id: int = 900000025, who: str = "demo.dispatcher") -> str:
        """The run roster for unit ``unit_id`` and its sub-units, one Zulu ``day``: the page's text."""
        self._as(who)
        self._go(f"protected/reports/run-roster?unit={int(unit_id)}&sub=true&start={day.isoformat()}&days=1",
                 "Start day (Zulu)", settle=1)
        end = time.time() + 30
        while time.time() < end:
            text = self._main()
            if re.search(r"\d+ missions?, ", text):
                break
            time.sleep(0.5)
        return text

    @keyword("Set Time Edges Login")
    def set_login(self, who: str | None):
        self.who = who
