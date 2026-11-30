"""
banner.py -- the title iPod Liner Notes.bat shows when it starts.

  python banner.py "subtitle"

"podbox liner notes" beside a boxed note, in sunset colours, as wide as the
window allows; plain text when the window can't show colour or the block
characters. The notes wiki (Polytracker/podbox-notes-wiki) draws the same
title from its wiki/show.py: change both together.
"""
import os
import sys

MARK = ["##########", "#........#", "#....##..#", "#....#.#.#", "#....#...#",
        "#....#...#", "#..###...#", "#.####...#", "#..##....#", "##########"]
GLYPHS = {
    "o": ["....", "....", ".##.", "#..#", "#..#", "#..#", ".##.", "....", "...."],
    "p": ["....", "....", "###.", "#..#", "#..#", "#..#", "###.", "#...", "#..."],
    "d": ["...#", "...#", ".###", "#..#", "#..#", "#..#", ".###", "....", "...."],
    "b": ["#...", "#...", "###.", "#..#", "#..#", "#..#", "###.", "....", "...."],
    "x": ["....", "....", "#..#", "#..#", ".##.", "#..#", "#..#", "....", "...."],
    "l": ["#", "#", "#", "#", "#", "#", "#", ".", "."],
    "i": ["#", ".", "#", "#", "#", "#", "#", ".", "."],
    "n": ["....", "....", "###.", "#..#", "#..#", "#..#", "#..#", "....", "...."],
    "e": ["....", "....", ".##.", "#..#", "####", "#...", ".###", "....", "...."],
    "r": ["...", "...", "###", "#..", "#..", "#..", "#..", "...", "..."],
    "t": ["...", ".#.", "###", ".#.", ".#.", ".#.", "..#", "...", "..."],
    "s": ["....", "....", ".###", "#...", ".##.", "...#", "###.", "....", "...."],
    " ": ["..", "..", "..", "..", "..", "..", "..", "..", ".."],
}
TITLE = "podbox liner notes"
SUNSET = ((255, 200, 60), (255, 160, 40), (255, 110, 30), (240, 70, 70), (200, 50, 120))


def _pixels(text, mark=True):
    rows = [MARK[r] + "..." if mark else "" for r in range(10)]
    for i, ch in enumerate(text):
        glyph = GLYPHS[ch] + ["." * len(GLYPHS[ch][0])]
        for r in range(10):
            rows[r] += glyph[r] + ("." if i < len(text) - 1 else "")
    return rows


def banner_lines(mark=True):
    rows, out = _pixels(TITLE, mark), []
    for r in range(0, 10, 2):
        out.append("".join("\u2588" if a == b == "#" else "\u2580" if a == "#" else "\u2584" if b == "#" else " "
                           for a, b in zip(rows[r], rows[r + 1])).rstrip())
    return out


def colour_on():
    """Whether the window shows colour; on Windows, switch its colour codes on."""
    if not sys.stdout.isatty() or os.environ.get("NO_COLOR"):
        return False
    if os.name != "nt":
        return True
    try:
        import ctypes
        k = ctypes.windll.kernel32
        h, mode = k.GetStdHandle(-11), ctypes.c_uint32()
        return bool(k.GetConsoleMode(h, ctypes.byref(mode)) and k.SetConsoleMode(h, mode.value | 4))
    except Exception:
        return False


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    colour = colour_on()
    try:
        "\u2588\u2580\u2584".encode(sys.stdout.encoding or "ascii")
        fancy = True
    except (UnicodeEncodeError, LookupError):
        fancy = False
    try:
        width = os.get_terminal_size().columns
    except OSError:
        width = 100
    lines = []
    if fancy:
        for mark in (True, False):
            if width > max(map(len, banner_lines(mark))):
                lines = banner_lines(mark)
                break
    paint = (lambda t, c: f"\033[1;38;2;{c[0]};{c[1]};{c[2]}m{t}\033[0m") if colour else (lambda t, c: t)
    print()
    for n, line in enumerate(lines or [TITLE.upper()]):
        print(paint(line, SUNSET[n] if lines else SUNSET[1]))
    if argv:
        print(f"\033[90m{argv[0]}\033[0m" if colour else argv[0])
    return 0


if __name__ == "__main__":
    sys.exit(main())
