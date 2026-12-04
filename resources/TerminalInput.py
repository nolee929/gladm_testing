"""Read a line typed in the terminal, with a time limit, on Linux, macOS and Windows.

Linux and macOS: reads /dev/tty, or standard input when there is no /dev/tty, and waits with
select(). Windows: select() only works on sockets there, so a background thread reads the
console (CONIN$), or standard input when there is no console, and hands each line over
through a queue. Reading CONIN$ reaches the keyboard even when standard input is redirected,
for example when TAF starts Robot. Characters typed before a wait times out are kept, so a
code typed across several short waits still arrives whole once Enter is pressed.
"""

import os
import queue
import select
import sys
import threading

from robot.api.deco import keyword, library
from robot.utils import timestr_to_secs

_WINDOWS = os.name == "nt"

NO_TERMINAL = (
    "No OTP code is set and there is no terminal to type it in. Run with --variable HEADLESS:False "
    "to enter it in the browser, or pass --variable OTP:123456."
)


@library(scope="GLOBAL")
class TerminalInput:

    def __init__(self):
        self._source = None  # Linux/macOS: the open terminal or stdin; False once there is none
        self._lines = None  # Windows: queue filled by the reader thread; False once there is none

    @keyword("Terminal Input Is Available")
    def terminal_input_is_available(self) -> bool:
        """Returns whether there is a terminal or standard input to read a typed line from."""
        return bool(self._windows_lines() if _WINDOWS else self._posix_source())

    @keyword("Read Terminal Line")
    def read_terminal_line(self, timeout: str = "0s") -> str:
        """Waits up to ``timeout`` for a line typed in the terminal and returns it without spaces.

        Returns an empty string when nothing is entered in time. Fails when there is no
        terminal or standard input, or when standard input has ended.
        """
        seconds = timestr_to_secs(timeout)
        if _WINDOWS:
            return self._read_windows(seconds)
        return self._read_posix(seconds)

    # Linux and macOS

    def _posix_source(self):
        if self._source is None:
            try:
                self._source = open("/dev/tty", "r")
            except OSError:
                stdin = sys.__stdin__
                self._source = stdin if stdin is not None and not stdin.closed else False
        return self._source

    def _read_posix(self, seconds: float) -> str:
        source = self._posix_source()
        if not source:
            raise RuntimeError(NO_TERMINAL)
        ready, _, _ = select.select([source], [], [], seconds)
        if not ready:
            return ""
        line = source.readline()
        if not line:  # end of input: nothing more will ever arrive
            self._source = False
            raise RuntimeError(NO_TERMINAL)
        return line.strip()

    # Windows

    def _windows_lines(self):
        if self._lines is None:
            try:
                source = open("CONIN$", "r")
            except OSError:
                stdin = sys.__stdin__
                source = stdin if stdin is not None and not stdin.closed else None
            if source is None:
                self._lines = False
            else:
                self._lines = queue.Queue()
                threading.Thread(target=_pump, args=(source, self._lines), daemon=True).start()
        return self._lines

    def _read_windows(self, seconds: float) -> str:
        lines = self._windows_lines()
        if not lines:
            raise RuntimeError(NO_TERMINAL)
        try:
            line = lines.get(timeout=seconds)
        except queue.Empty:
            return ""
        if line is None:  # the reader thread reached the end of input
            self._lines = False
            raise RuntimeError(NO_TERMINAL)
        return line.strip()


def _pump(source, lines: queue.Queue) -> None:
    """Reader thread: puts each line from ``source`` on ``lines``, then None at the end of input."""
    while True:
        try:
            line = source.readline()
        except (OSError, ValueError):
            line = ""
        if not line:
            lines.put(None)
            return
        lines.put(line)
