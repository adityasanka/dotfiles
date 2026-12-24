#!/usr/bin/env python3
"""Prompt and htop verify for the Paper theme.

Resolves the starship config in this checkout (starship print-config, with
STARSHIP_CONFIG pointed here), collects every colour the prompt's modules use
and checks each is at least 4.5:1 on paper. Also checks htop's scheme setting.
Prints one line per failed expectation and exits 1 on any.
"""
import json
import os
import re
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
from check_palette import contrast  # noqa: E402

STARSHIP = os.path.join(REPO, "starship", ".config", "starship.toml")
HTOPRC = os.path.join(REPO, "htop", ".config", "htop", "htoprc")
MINIMUM = 4.5
HTOP_SCHEME = "3"  # Light Terminal
NAMES = ["black", "red", "green", "yellow", "blue", "purple", "cyan", "white"]
ATTRIBUTES = {"bold", "italic", "underline", "dimmed", "inverted", "blink",
              "hidden", "strikethrough", "none"}


def main():
    failures = []
    with open(os.path.join(HERE, "palette.json")) as f:
        palette = json.load(f)
    bg, ansi = palette["background"], palette["ansi"]

    def colour_of(word):
        """A starship colour word -> hex, or None if it is not a colour."""
        word = word.lower()
        bright = word.startswith("bright-")
        name = word[7:] if bright else word
        if name in NAMES:
            return ansi[NAMES.index(name) + (8 if bright else 0)]
        if re.fullmatch(r"#[0-9a-f]{6}", word):
            return word.upper()
        if word.isdigit() and int(word) < 16:
            return ansi[int(word)]
        return None

    if not shutil.which("starship"):
        failures.append("starship: expected on PATH, actual missing")
    else:
        with open(STARSHIP) as f:
            modules = re.findall(r"^\$(\w+)", f.read(), re.M)
        modules = [m for m in modules if m != "line_break"]
        out = subprocess.run(["starship", "print-config"] + modules, capture_output=True, text=True,
                             env=dict(os.environ, STARSHIP_CONFIG=STARSHIP)).stdout
        section = "?"
        seen = set()
        for line in out.splitlines():
            m = re.match(r"\[(\w+)\]", line)
            if m:
                section = m.group(1)
                continue
            if "=" not in line:
                continue
            key, value = (part.strip() for part in line.split("=", 1))
            styles = []
            if key.endswith("style"):
                styles.append(value.strip("'\""))
            styles += re.findall(r"\]\(([^)$]+)\)", value)  # [text](style) inside symbols
            for style in styles:
                for word in style.split():
                    if word.startswith(("bg:", "fg:")):
                        word = word[3:]
                    if word.lower() in ATTRIBUTES or (section, key, word) in seen:
                        continue
                    seen.add((section, key, word))
                    colour = colour_of(word)
                    if colour is None:
                        failures.append(f"prompt {section}.{key} colour {word}: "
                                        f"expected a palette colour, actual unknown")
                    elif contrast(colour, bg) < MINIMUM:
                        failures.append(f"prompt {section}.{key} colour {word} {colour} on {bg}: "
                                        f"expected contrast >= {MINIMUM}:1, actual {contrast(colour, bg):.2f}:1")
        if not seen:
            failures.append("prompt colours: expected some, actual none found")

    scheme = "(no htoprc)"
    if os.path.exists(HTOPRC):
        with open(HTOPRC) as f:
            found = re.search(r"^color_scheme=(\d+)", f.read(), re.M)
        scheme = found.group(1) if found else "(unset)"
    if scheme != HTOP_SCHEME:
        failures.append(f"htop color_scheme: expected {HTOP_SCHEME} (Light Terminal), actual {scheme}")

    for line in failures:
        print("FAIL " + line)
    if failures:
        print(f"prompt: {len(failures)} failure(s)")
        return 1
    print("prompt: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
