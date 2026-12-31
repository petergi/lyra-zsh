"""Test the example with real terminal input, including an idle resize."""

import fcntl
import os
import pty
import select
import signal
import struct
import tempfile
import termios
import time
from contextlib import contextmanager
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def resize(fd, rows, cols):
    size = struct.pack("HHHH", rows, cols, 0, 0)
    fcntl.ioctl(fd, termios.TIOCSWINSZ, size)


def expect(fd, text):
    buf = b""
    deadline = time.monotonic() + 5
    while time.monotonic() < deadline:
        if not select.select([fd], [], [], 0.1)[0]:
            continue
        piece = os.read(fd, 16384)
        if not piece:
            break
        buf += piece
        if text in buf:
            return buf
    raise AssertionError(f"Did not see {text!r} in terminal output")


@contextmanager
def terminal(*args, code=0, tmp=None):
    pid, fd = pty.fork()
    if not pid:
        resize(0, 24, 90)
        os.environ.update(TERM="xterm-256color", NO_COLOR="1")
        if tmp:
            os.environ["TMPDIR"] = tmp
        os.chdir(ROOT)
        os.execvp("zsh", ["zsh", "-f", *args])
    try:
        yield fd, pid
    finally:
        # Drain the terminal to let the last frame finish on macOS.
        deadline = time.monotonic() + 5
        while time.monotonic() < deadline:
            child, status = os.waitpid(pid, os.WNOHANG)
            if child:
                break
            if select.select([fd], [], [], 0.05)[0]:
                try:
                    os.read(fd, 4096)
                except OSError:
                    pass
        else:
            os.kill(pid, signal.SIGKILL)
            os.waitpid(pid, 0)
            os.close(fd)
            raise RuntimeError("Menu did not exit")
        os.close(fd)
        assert os.waitstatus_to_exitcode(status) == code, status


def inline():
    with terminal("examples/checklist.zsh", "--inline") as (fd, _):
        transcript = expect(fd, b"Developer tools")
        os.write(fd, b"j\r")
        transcript += expect(fd, "❯ Editor".encode())
        resize(fd, 16, 58)
        transcript += expect(fd, b"Space toggle")
        os.write(fd, b"a\r")
        transcript += expect(fd, b"To install")
        assert b"\x1b[?1049" not in transcript
        assert b"\x1b[H" not in transcript and b"\x1b[J" not in transcript
        assert b"\x1b[2K" in transcript and b"\x1b[?25h" in transcript
        assert transcript.rfind(b"To install") > transcript.rfind(b"\x1b[2K")
    for cancel in (True, False):
        with terminal("examples/checklist.zsh", "--inline", code=0 if cancel else 130) as (fd, pid):
            expect(fd, b"Developer tools")
            if cancel:
                os.write(fd, b"q")
            else:
                os.kill(pid, signal.SIGINT)
            output = expect(fd, b"\x1b[?25h")
            assert b"\x1b[?1049" not in output
            mask = termios.ICANON | termios.ECHO
            assert termios.tcgetattr(fd)[3] & mask == mask


def checklist():
    with terminal("examples/checklist.zsh") as (fd, _):
        expect(fd, b"Developer tools")
        os.write(fd, b"q")
        expect(fd, b"\x1b[?1049l")
    with terminal("examples/checklist.zsh") as (fd, _):
        expect(fd, b"Developer tools")
        os.write(fd, b"j")
        expect(fd, "❯ Choose".encode())
        os.write(fd, b"\r")
        expect(fd, b"2 chosen")
        resize(fd, 17, 66)
        expect(fd, b"Space toggle")
        os.write(fd, b"a")
        expect(fd, b"4 chosen")
        os.write(fd, b"q")
        expect(fd, b"Preview recommended tools (2)")
        os.write(fd, b"j\r")
        expect(fd, b"2 chosen")
        os.write(fd, b"a\r")
        expect(fd, b"Compiler and debugger")


# A harmless callback lets us observe the handoff without installing anything.
FIXTURE = """
source ./lyra.zsh || exit 2
mode=menu dry=false title=Review install_label=Choose
add head Tools '' '' 0
add_task Demo Example missing
install_chosen() { print -r -- APPLIED; }
run_setup
"""


def consent():
    for answer in (b"\r", b"n\r", b"\x04", b"y\r"):
        with terminal("-c", FIXTURE) as (fd, _):
            expect(fd, b"Review")
            os.write(fd, b"\r")
            expect(fd, b"[y/N]")
            os.write(fd, answer)
            expect(fd, b"APPLIED" if answer == b"y\r" else b"Nothing changed.")
    with terminal("-c", FIXTURE, code=130) as (fd, pid):
        expect(fd, b"Review")
        assert not termios.tcgetattr(fd)[3] & termios.ECHO
        os.kill(pid, signal.SIGINT)
        expect(fd, b"\x1b[?1049l")
        deadline = time.monotonic() + 2
        mask = termios.ICANON | termios.ECHO
        while termios.tcgetattr(fd)[3] & mask != mask:
            assert time.monotonic() < deadline, "Terminal was not restored"
            time.sleep(0.01)


def doctor_status():
    with tempfile.TemporaryDirectory(prefix="lyra demo ") as tmp:
        doctor = Path(tmp) / "doctor.sh"
        doctor.write_text("#!/usr/bin/env zsh\nprint -r -- Checked\nexit 7\n")
        doctor.chmod(0o700)
        with terminal("-c", "here=$TMPDIR\n" + FIXTURE, code=7, tmp=tmp) as (fd, _):
            expect(fd, b"Review")
            os.write(fd, b"jj\r")
            expect(fd, b"Checked")


def reports():
    with tempfile.TemporaryDirectory(prefix="lyra tests ") as tmp:
        with terminal("examples/doctor.sh", tmp=tmp) as (fd, _):
            expect(fd, b"2 to know about")
        assert not list(Path(tmp).iterdir()), "Left report files behind"
        delayed = """
        source ./lyra.zsh || exit 2
        sections=(slow:Slow)
        check_slow() { zselect -t 1000; good Done; }
        run_report Wait
        """
        with terminal("-c", delayed, code=130, tmp=tmp) as (fd, pid):
            expect(fd, b"Checking")
            os.kill(pid, signal.SIGTERM)
            expect(fd, b"\x1b[?25h")
        assert not list(Path(tmp).iterdir()), "Interrupted report left files behind"


if __name__ == "__main__":
    checklist()
    inline()
    consent()
    doctor_status()
    reports()
    print("Lyra terminal checks passed")
