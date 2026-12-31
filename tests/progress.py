"""Exercise report progress with disposable terminals and local sample checks."""

import os
import signal
import tempfile
import termios
import time
from pathlib import Path

from terminal import expect, terminal

REPORT = """
source ./lyra.zsh || exit 2
command stty min 2 time 1 || exit 3
original=$(command stty -g) || exit 3
delay=$1
sections=(quick:First slow:Second)
check_quick() { good Ready; }
check_slow() {
  trap '' TERM
  zselect -t "$delay" || :
  good Done
}
zselect -t 500 &
sibling=$!
run_report Demo
rc=$?
kill -0 "$sibling" 2>/dev/null || exit 5
kill -TERM "$sibling"
wait "$sibling" 2>/dev/null
print -r -- FINISHED
# On macOS the first read after restoring canonical mode clears PENDIN.
IFS= read -r line && [[ $line == done ]] || exit 6
[[ $(command stty -g) == "$original" ]] || exit 4
print -r -- RESTORED
exit "$rc"
"""


def progress(action, code, dumb=False):
    # The worker deliberately ignores TERM so cancellation has to be bounded.
    delay = 35 if action == "finish" else 1000
    script = ("TERM=dumb\n" if dumb else "") + REPORT
    with tempfile.TemporaryDirectory(prefix="lyra progress ") as tmp:
        with terminal("-c", script, "demo", str(delay), tmp=tmp, code=code) as (
            fd,
            pid,
        ):
            first = expect(fd, b"q cancel")
            assert b"Checking" in first
            assert not termios.tcgetattr(fd)[3] & (termios.ECHO | termios.ICANON)
            start = time.monotonic()
            if action == "cancel":
                os.write(fd, b"q")
            elif action == "interrupt":
                os.kill(pid, signal.SIGINT)
            else:
                os.write(fd, b"x")
            rest = expect(fd, b"FINISHED")
            assert time.monotonic() - start < 2
            mask = termios.ECHO | termios.ICANON
            assert termios.tcgetattr(fd)[3] & mask == mask
            os.write(fd, b"done\r")
            expect(fd, b"RESTORED")
            if dumb:
                assert b"\x1b" not in first + rest
            else:
                assert b"\x1b[?25l" in first and b"\x1b[?25h" in rest
            assert (b"2 passed" in rest) == (action == "finish")
        assert not list(Path(tmp).iterdir()), "Left report files behind"


def redirection():
    fixture = """
    source ./lyra.zsh || exit 2
    sections=(demo:Demo)
    check_demo() { zselect -t 20 || :; good Done; }
    """
    # A piped q belongs to the caller even when the spinner is visible.
    piped = (
        fixture
        + """
    {
      run_report Demo || exit 3
      IFS= read -r line && [[ $line == q ]] || exit 4
      print -r -- PRESERVED
    } <<< q
    """
    )
    with terminal("-c", piped) as (fd, _):
        output = expect(fd, b"PRESERVED")
        assert b"Checking" in output and b"q cancel" not in output

    redirected = (
        fixture
        + """
    print -r -- START
    run_report Demo >/dev/null || exit 3
    IFS= read -r line && [[ $line == q ]] || exit 4
    print -r -- PRESERVED
    """
    )
    with terminal("-c", redirected) as (fd, _):
        expect(fd, b"START")
        os.write(fd, b"q\r")
        assert b"Checking" not in expect(fd, b"PRESERVED")


if __name__ == "__main__":
    progress("finish", 0)
    progress("cancel", 130)
    progress("interrupt", 130)
    progress("cancel", 130, dumb=True)
    redirection()
    print("Lyra progress checks passed")
