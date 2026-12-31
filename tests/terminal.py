"""Test the example with real terminal input, including an idle resize."""

import fcntl
import os
import pty
import select
import struct
import termios
import time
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


def check(quit_early):
    pid, fd = pty.fork()
    if not pid:
        resize(0, 24, 90)
        os.environ.update(TERM="xterm-256color", NO_COLOR="1")
        os.execv(ROOT / "examples/checklist.zsh", ["checklist.zsh"])
    try:
        expect(fd, b"Developer tools")
        if quit_early:
            os.write(fd, b"q")
            expect(fd, b"\x1b[?1049l")
        else:
            os.write(fd, b"j")
            expect(fd, "❯ Choose".encode())
            os.write(fd, b"\r")
            expect(fd, b"2 chosen")
            resize(fd, 17, 66)
            expect(fd, b"Space toggle")
            os.write(fd, b"a")
            expect(fd, b"4 chosen")
            os.write(fd, b"\r")
            expect(fd, b"Compiler and debugger")
    finally:
        # Let the child flush its last frame before waiting on macOS.
        deadline = time.monotonic() + 3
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
            os.close(fd)
            os.waitpid(pid, 0)
            raise RuntimeError("Menu did not exit")
        os.close(fd)
        assert status == 0


if __name__ == "__main__":
    check(True)
    check(False)
    print("Lyra terminal checks passed")
