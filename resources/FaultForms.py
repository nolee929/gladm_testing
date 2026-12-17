"""WP-18 step 4: the forms the network-fault tests save, as a table (``FORMS``), and the steps they share.

Each form says how to open it (login, page), where to type the test's marker, how to save, the create call, how to tell
the save went through, and how to remove what it made. The tests (tests/e2e/e2e_wp18_network_faults_tests.robot) make
the save misbehave with resources/NetworkFaults.py and check what GLADM promises (UI src/api/ApiError.ts,
src/app/auth/sessionEnded.ts, src/app/auth/leaveGuard.ts):

- a 5xx: a clear message (the app's own words, "The server is unavailable. Try again in a moment.", or the server's
  plain-words refusal; never a raw body or a stack), the typing kept, nothing saved; saving again saves once;
- no network: "Can't reach the server. Check your connection and try again.", the typing kept, nothing saved;
- a slow answer: Save cannot send the same save again while the first is on its way;
- an answer lost after the server saved: saving again must not leave a second record;
- the session ending mid-edit: "Your session ended" with Sign in, nothing saved; after signing in again the typing is
  back where the form keeps a draft (the request wizard and LOGSTAT keep one in the tab).

Local only: each form's records are the test's own, removed at the end.
"""
from __future__ import annotations

import re
import time
import uuid
from urllib.parse import quote

from robot.api import logger
from robot.api.deco import keyword, library
from robot.libraries.BuiltIn import BuiltIn
from selenium.webdriver.common.by import By

REASON = "WP-18 network fault test cleanup"

FORMS = {
    "TMR wizard": dict(
        login="demo.dispatcher",
        page="protected/requests/new?copyFrom=900000304",  # a GDC TMR's places and cargo, prefilled (Duplicate)
        field="#wizard-what-subject",
        save="//main//button[normalize-space()='Save draft']",
        create=("POST", r"^/sgen-tcp-api/transportation-requests$"),
        saved=r"/protected/requests/\d+/edit",
        remove="/transportation-requests/{id}" + "?reason=" + quote(REASON),
    ),
    "mishap report": dict(
        login="demo.safetymanager",
        page="protected/safety/mishaps/new",
        # Its required fields, by label (the ids are generated): a value to type, None for a list's first choice, or
        # ("pick", text) for a person picker; ("button", its text) presses a button. Values from the seeded mishap MSH-D-0003.
        fill=[
            (r"^Category", None), (r"^Cause", None), (r"^Incident type", None),
            (r"^Where it happened", "Chappo (22 Area), MCB Camp Pendleton"), (r"^Grid \*", "11S MS 69674 86055"),
            (r"^Weather", None), (r"^Traffic", None),
            ("button", "Not in GLADM? Type the name"), (r"^Investigator", "SSgt WP18 Investigator"),
            (r"^Who owns the damaged property", None),
        ],
        field="label:^What happened",
        save="//main//button[normalize-space()='Save as Draft']",
        create=("POST", r"^/sgen-tcp-api/mishaps$"),
        saved=r"/protected/safety/mishaps/\d+$",
        remove="/mishaps/{id}/delete",
        remove_as="demo.systemsupportpersonnel",  # J14 F7: deleting a mishap report is System Support's alone
    ),
}

# The field a label (a regex on its first line, without the "*") belongs to, on the open form.
_BY_LABEL = """
const want = new RegExp(arguments[0]);
const name = (el) => ((el.labels && el.labels[0] ? el.labels[0].innerText : el.getAttribute('aria-label')) || '')
  .split('\\n')[0].trim();
return [...document.querySelectorAll('main input, main textarea, main select')].find((el) => want.test(name(el))) || null;
"""

# What the app says, by what went wrong (src/api/ApiError.ts), and the session-ended prompt.
SERVER_DOWN = "The server is unavailable"
NO_NETWORK = "Can't reach the server"
SESSION_ENDED = "session ended"
RAW = re.compile(r"Internal Server Error|Exception|\{\s*\"|at [a-z]+\.[a-z]+\(|stack", re.I)


@library(scope="GLOBAL")
class FaultForms:
    def __init__(self):
        self.form: dict | None = None
        self.name: str | None = None
        self.marker: str | None = None
        self.made: list[tuple[str, int]] = []  # (form, id)

    def _sl(self):
        return BuiltIn().get_library_instance("SeleniumLibrary")

    def _driver(self):
        return self._sl().driver

    def _faults(self):
        return BuiltIn().get_library_instance("NetworkFaults")

    def _api(self, method: str, path: str):
        return self._driver().execute_async_script(
            """const [m, p, done] = arguments; const t = (window.GLADM_CONFIG || {}).csrfToken;
               const h = {Accept: 'application/json'}; if (t && m !== 'GET') h['X-GLADM-CSRF'] = t;
               fetch('/sgen-tcp-api' + p, {method: m, credentials: 'include', headers: h})
                 .then(async r => done([r.status, await r.text()])).catch(e => done([0, String(e)]));""",
            method, path)

    # ------------------------------------------------------------------ the form

    @keyword("Open Form For Faults")
    def open_form(self, name: str):
        """Signs in as the form's login (once per browser), puts the fault wrapper in, opens the form empty of faults and
        waits for the field the marker goes in."""
        self.name, self.form = name, FORMS[name]
        builtin = BuiltIn()
        if builtin.get_variable_value("${FAULT_LOGIN}") != self.form["login"]:
            builtin.run_keyword("Sign In To GLADM As", self.form["login"])
            builtin.set_global_variable("${FAULT_LOGIN}", self.form["login"])
        self._faults().install()
        builtin.run_keyword("Goto E2E App", self.form["page"])
        self._faults().clear()
        end = time.time() + 30
        while self._field() is None:
            if time.time() > end:
                raise AssertionError(f"The {name} did not open: no field {self.form['field']} on "
                                     f"{self._driver().current_url}")
            time.sleep(0.3)
        self._fill()

    def _field(self, spec: str | None = None):
        """The form's marker field (or ``spec``): ``label:<regex>`` or a CSS selector; None when not on the page."""
        spec = spec or self.form["field"]
        if spec.startswith("label:"):
            return self._driver().execute_script(_BY_LABEL, spec[len("label:"):])
        found = self._driver().find_elements(By.CSS_SELECTOR, spec)
        return found[0] if found else None

    def _fill(self):
        from selenium.webdriver.support.ui import Select
        for label, value in self.form.get("fill", []):
            if label == "button":
                self._driver().find_element(By.XPATH, f"//main//button[normalize-space()=\"{value}\"]").click()
                continue
            field = self._field(f"label:{label}")
            if field is None:
                raise AssertionError(f"The {self.name} has no field labelled /{label}/")
            if field.tag_name.lower() == "select":
                options = [o for o in Select(field).options if o.get_attribute("value")]
                Select(field).select_by_value(options[0].get_attribute("value"))
            elif isinstance(value, tuple):
                field.click()
                field.send_keys(value[1])
                option = None
                end = time.time() + 10
                while option is None and time.time() < end:
                    found = self._driver().find_elements(By.CSS_SELECTOR, "[role=listbox] [role=option]")
                    option = found[0] if found else None
                    time.sleep(0.3)
                if option is None:
                    raise AssertionError(f"The {self.name}'s /{label}/ offered no one for {value[1]!r}")
                option.click()
            else:
                self._driver().execute_script("arguments[0].scrollIntoView({block: 'center'})", field)
                field.clear()
                field.send_keys(value)

    @keyword("Type The Marker")
    def type_marker(self) -> str:
        """Types a unique marker into the form's field (what a person typed and must not lose). Returns it."""
        from selenium.webdriver.common.keys import Keys
        self.marker = f"WP18 fault {uuid.uuid4().hex[:8]}"
        field = self._field()
        # Replace what is there (a form may bring back an earlier draft it kept), as a person would: select all, type.
        field.click()
        field.send_keys(Keys.CONTROL, "a")
        field.send_keys(Keys.DELETE)
        field.send_keys(self.marker)
        if field.get_attribute("value") != self.marker:
            raise AssertionError(f"Could not type the marker into the {self.name}: it holds {field.get_attribute('value')!r}")
        return self.marker

    @keyword("Make The Save")
    def make_the_save(self, mode: str, **options):
        """The form's next create call misbehaves as ``mode`` (error, offline, delay or lost: resources/NetworkFaults.py)."""
        method, path = self.form["create"]
        self._faults().make_calls_fail(method, path, mode=mode, **options)

    @keyword("Press Save")
    def press_save(self):
        self._sl().click_element(f"xpath:{self.form['save']}")

    @keyword("Save Button Should Not Send Again")
    def save_not_again(self):
        """While a save is on its way, pressing Save again sends nothing more: the button is disabled or busy, or the
        press is ignored (checked by the call count afterwards)."""
        buttons = self._driver().find_elements(By.XPATH, self.form["save"])
        if not buttons:
            logger.info("Save is not on the page while the first save is on its way (replaced by a busy state).")
            return
        button = buttons[0]
        state = {"disabled": button.get_attribute("disabled"), "aria-disabled": button.get_attribute("aria-disabled"),
                 "aria-busy": button.get_attribute("aria-busy"), "text": button.text}
        logger.info(f"Save while the first save is on its way: {state}")
        try:
            self._driver().execute_script("arguments[0].click()", button)
        except Exception as error:  # a button gone from the page cannot be pressed
            logger.info(f"Save could not be pressed again: {error}")

    # ------------------------------------------------------------------ checks

    def _shown(self) -> str:
        return self._driver().execute_script(
            "return [...document.querySelectorAll('[role=alert], [role=alertdialog], [role=status], [data-sonner-toast]"
            ", .toast, [aria-live]')].map(e => e.innerText.trim()).filter(Boolean).join(' | ');")

    @keyword("Page Should Say")
    def page_should_say(self, words: str, timeout: float = 15):
        """Within ``timeout`` s an alert, status or toast on the page says ``words`` (case ignored), and none shows a raw
        server body or stack."""
        end, shown = time.time() + float(timeout), ""
        while time.time() < end:
            shown = self._shown()
            if words.lower() in shown.lower():
                break
            time.sleep(0.3)
        else:
            raise AssertionError(f"The {self.name} page did not say \"{words}\" within {timeout} s; it shows: {shown!r}")
        raw = RAW.search(shown)
        if raw:
            raise AssertionError(f"The {self.name} page shows a raw server answer ({raw.group(0)!r}): {shown!r}")
        logger.info(f"{self.name}: {shown}")

    @keyword("The Typing Should Be Kept")
    def typing_kept(self, timeout: float = 15):
        """The form is still open (not left for the saved record) and the marker is still in its field."""
        end = time.time() + float(timeout)
        value = None
        while time.time() < end:
            field = self._field()
            value = field.get_attribute("value") if field is not None else None
            if value == self.marker:
                return
            time.sleep(0.3)
        raise AssertionError(f"The {self.name} lost the typing: its field holds {value!r}, not {self.marker!r} "
                             f"(page {self._driver().current_url})")

    @keyword("The Save Should Go Through")
    def save_through(self, timeout: float = 30):
        """The page moves on to the saved record (the form's ``saved`` address) within ``timeout`` s."""
        end = time.time() + float(timeout)
        while time.time() < end:
            if re.search(self.form["saved"], self._driver().current_url):
                return
            time.sleep(0.3)
        raise AssertionError(f"The {self.name}'s save did not go through within {timeout} s: the page is "
                             f"{self._driver().current_url}; it shows {self._shown()!r}")

    @keyword("Records Saved Should Be")
    def records_saved(self, expected: int):
        """The server made exactly ``expected`` records through the form's create call since it was opened (its 2xx
        answers, seen or lost). They are remembered for removal."""
        method, path = self.form["create"]
        ids = self._faults().records_made(method, path)
        for rid in ids:
            if rid and (self.name, int(rid)) not in self.made:
                self.made.append((self.name, int(rid)))
        if len(ids) != int(expected):
            raise AssertionError(f"The {self.name}'s save made {len(ids)} record(s) on the server, expected "
                                 f"{expected}: ids {ids}")

    # ------------------------------------------------------------------ cleanup

    @keyword("Remove Fault Records")
    def remove(self):
        """Deletes what the tests saved, as the form's login (signs in again if the session was ended). Warns, never
        fails."""
        if self.form:
            # Whatever the test saved, also when it failed before counting: the server's 2xx answers in the call log.
            try:
                for rid in self._faults().records_made(*self.form["create"]):
                    if rid and (self.name, int(rid)) not in self.made:
                        self.made.append((self.name, int(rid)))
            except Exception as error:
                logger.info(f"No call log to read the saves from ({error}).")
        records, self.made = list(self.made), []
        BuiltIn().run_keyword_and_ignore_error("Clear Network Faults")
        for name, rid in records:
            try:
                remover = FORMS[name].get("remove_as", FORMS[name]["login"])
                if BuiltIn().get_variable_value("${FAULT_LOGIN}") != remover:
                    BuiltIn().run_keyword("Sign In To GLADM As", remover)
                    BuiltIn().set_global_variable("${FAULT_LOGIN}", remover)
                status, text = self._api("DELETE", FORMS[name]["remove"].format(id=rid))
                if status == 401:
                    BuiltIn().run_keyword("Sign In To GLADM As", remover)
                    status, text = self._api("DELETE", FORMS[name]["remove"].format(id=rid))
                if status not in (200, 202, 204, 404):
                    raise AssertionError(f"{status} {text[:160]}")
                logger.info(f"Removed {name} record {rid}.")
            except Exception as error:
                logger.warn(f"Network fault cleanup: {name} record {rid} was not removed ({error}).")
