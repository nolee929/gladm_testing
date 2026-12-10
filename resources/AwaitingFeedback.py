"""An "awaiting feedback" result for checks the live site does not meet yet, kept apart from passes and failures.

Robot Framework has only PASS, FAIL and SKIP. A test that calls ``Awaiting Feedback`` keeps running; if nothing else
fails, it ends as SKIP with the message "Awaiting feedback: ..." and the ``awaiting-feedback`` tag, so the report's
tag statistics count these tests on their own row. A test that also fails stays FAIL, with the notes added to its
message.

Use it for a difference already raised (or to be raised) with the GLADM team, such as the live build lagging the
gladm/ui source; not for a missing record or a refused page, which still skip as before.
"""

from robot.api import logger
from robot.api.deco import keyword, library

TAG = "awaiting-feedback"
PREFIX = "Awaiting feedback: "


@library(scope="GLOBAL", auto_keywords=False, listener="SELF")
class AwaitingFeedback:
    ROBOT_LISTENER_API_VERSION = 3

    def __init__(self) -> None:
        self._notes: list[str] = []

    @keyword("Awaiting Feedback")
    def awaiting_feedback(self, message: str) -> None:
        """Records a live-site difference awaiting feedback; the test goes on. Logged as a warning."""
        self._notes.append(message)
        logger.warn(PREFIX + message)

    def start_test(self, data, result) -> None:
        self._notes = []

    def end_test(self, data, result) -> None:
        if not self._notes:
            return
        notes = "; ".join(dict.fromkeys(self._notes))
        self._notes = []
        result.tags.add(TAG)
        if result.passed:
            result.status = "SKIP"
            result.message = PREFIX + notes
        elif result.failed:
            result.message = f"{result.message}\n\n{PREFIX}{notes}"
