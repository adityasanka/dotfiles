#!/usr/bin/env python3
"""Claude Code verify for the Paper theme.

Reads the custom theme in this checkout and checks that it builds on the
terminal's own colours and that its overrides hold on paper. Colours are given
as ANSI names or 256-colour numbers only: inside tmux Claude Code rounds hex
values to the 256-colour table, which turned a grey tint pale yellow.
Prints one line per failed expectation and exits 1 on any.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
from check_palette import contrast  # noqa: E402

THEME = os.path.join(REPO, "claude", ".claude", "themes", "paper.json")
NAMES = ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"]
TEXT = ("permission", "warning", "inactive")
BACKGROUNDS = ("userMessageBackground", "userMessageBackgroundHover",
               "bashMessageBackgroundColor", "memoryBackgroundColor", "selectionBg")


def xterm(i):
    if i >= 232:
        v = 8 + 10 * (i - 232)
        return "#%02X%02X%02X" % (v, v, v)
    i -= 16
    levels = (0, 95, 135, 175, 215, 255)
    return "#%02X%02X%02X" % (levels[i // 36], levels[i // 6 % 6], levels[i % 6])


def main():
    failures = []
    with open(os.path.join(HERE, "palette.json")) as f:
        palette = json.load(f)
    bg, ink, ansi = palette["background"], palette["foreground"], palette["ansi"]

    def resolve(value):
        m = re.fullmatch(r"ansi:(\w+?)(Bright)?", value)
        if m and m.group(1) in NAMES:
            return ansi[NAMES.index(m.group(1)) + (8 if m.group(2) else 0)]
        m = re.fullmatch(r"ansi256\((\d+)\)", value)
        if m and 16 <= int(m.group(1)) <= 255:
            return xterm(int(m.group(1)))
        return None

    try:
        with open(THEME) as f:
            theme = json.load(f)
    except (OSError, ValueError) as e:
        print(f"FAIL claude theme {os.path.relpath(THEME, REPO)}: expected valid JSON, actual {e}")
        print("claude: 1 failure(s)")
        return 1
    if theme.get("base") != "light-ansi":
        failures.append(f"base: expected light-ansi, actual {theme.get('base')}")
    overrides = theme.get("overrides", {})
    for key in TEXT + BACKGROUNDS:
        if key not in overrides:
            failures.append(f"override {key}: expected set, actual missing")
    for key, value in overrides.items():
        colour = resolve(value)
        if colour is None:
            failures.append(f"override {key}: expected ansi:<name> or ansi256(16..255), actual {value}")
        elif key in TEXT and contrast(colour, bg) < 4.5:
            failures.append(f"override {key} {value} {colour} on {bg}: expected contrast >= 4.5:1, "
                            f"actual {contrast(colour, bg):.2f}:1")
        elif key in BACKGROUNDS:
            if contrast(ink, colour) < 7:
                failures.append(f"override {key} {value} {colour} under ink: expected contrast >= 7:1, "
                                f"actual {contrast(ink, colour):.2f}:1")
            r, g, b = (int(colour[i:i + 2], 16) for i in (1, 3, 5))
            if key != "selectionBg" and max(r, g, b) - min(r, g, b) > 8:
                failures.append(f"override {key} {value} {colour}: expected a neutral grey tint, "
                                "actual a tinted colour")

    for line in failures:
        print("FAIL claude " + line)
    if failures:
        print(f"claude: {len(failures)} failure(s)")
        return 1
    print("claude: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
