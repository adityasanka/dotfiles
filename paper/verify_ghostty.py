#!/usr/bin/env python3
"""Ghostty verify for the Paper theme.

Runs Ghostty's own config validation, then reads Ghostty's resolved config,
both against this checkout: XDG_CONFIG_HOME points at the checkout's ghostty
package, so the config and the theme come from here and nothing under
~/.config is read. Prints one line per failed expectation and exits 1 on any.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
PACKAGE = os.path.join(REPO, "ghostty", ".config")
CONFIG = os.path.join(PACKAGE, "ghostty", "config")
MASTER_REF = os.environ.get("PAPER_MASTER_REF", "origin/master")

sys.path.insert(0, HERE)
from check_palette import contrast as colour_contrast  # noqa: E402

failures = []


def xterm(i):
    """The standard colour of 256-colour entry i (16 to 255), as #RRGGBB."""
    if i >= 232:
        v = 8 + 10 * (i - 232)
        return "#%02X%02X%02X" % (v, v, v)
    i -= 16
    levels = (0, 95, 135, 175, 215, 255)
    return "#%02X%02X%02X" % (levels[i // 36], levels[i // 6 % 6], levels[i % 6])


def fail(what, expected, actual):
    failures.append(f"FAIL {what}: expected {expected}, actual {actual}")


def ghostty_bin():
    for candidate in (os.environ.get("GHOSTTY_BIN"), shutil.which("ghostty"),
                      "/Applications/Ghostty.app/Contents/MacOS/ghostty"):
        if candidate and os.path.exists(candidate):
            return candidate
    sys.exit("FAIL ghostty binary: expected one on PATH or in /Applications, actual none")


def run(binary, args, config_home):
    env = dict(os.environ, XDG_CONFIG_HOME=config_home)
    return subprocess.run([binary] + args, env=env, capture_output=True, text=True)


def parse(text):
    """Config text -> {key: [values]} with repeated keys kept in order."""
    out = {}
    for line in text.splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        out.setdefault(key.strip(), []).append(value.strip())
    return out


def resolved(binary, config_home):
    """Defaults overlaid with what the config changes."""
    merged = parse(run(binary, ["+show-config", "--default", "--no-pager"], config_home).stdout)
    merged.update(parse(run(binary, ["+show-config", "--no-pager"], config_home).stdout))
    return merged


def one(config, key):
    values = config.get(key, [])
    return values[-1] if values else "(unset)"


def expect(config, key, expected, what=None):
    actual = one(config, key)
    if actual.lower() != str(expected).lower():
        fail(what or key, expected, actual)


def expect_percent(config, key, expected):
    actual = one(config, key)
    try:
        ok = abs(float(actual.rstrip("%")) - expected) < 0.01 and actual.endswith("%")
    except ValueError:
        ok = False
    if not ok:
        fail(key, f"{expected}%", actual)


def main():
    binary = ghostty_bin()
    with open(os.path.join(HERE, "palette.json")) as f:
        palette = json.load(f)

    # 1. Ghostty's own validation.
    v = run(binary, ["+validate-config"], PACKAGE)
    if v.returncode != 0:
        detail = " | ".join((v.stdout + v.stderr).split("\n")).strip(" |")
        fail("ghostty +validate-config", "exit 0", f"exit {v.returncode}: {detail}")

    cfg = resolved(binary, PACKAGE)

    # 2. Colours against the palette source.
    expect(cfg, "theme", "Paper")
    expect(cfg, "background", palette["background"])
    expect(cfg, "foreground", palette["foreground"])
    entries = dict(v.split("=", 1) for v in cfg.get("palette", []) if "=" in v)
    for i, colour in enumerate(palette["ansi"]):
        actual = entries.get(str(i), "(unset)")
        if actual.lower() != colour.lower():
            fail(f"palette {i}", colour, actual)
    expect(cfg, "selection-background", palette["selection"])
    expect(cfg, "selection-foreground", "cell-foreground")
    expect(cfg, "cursor-color", palette["foreground"])
    # the letter under the cursor takes the colour of its own cell, so the
    # minimum-contrast lift cannot hide it on a coloured cell
    expect(cfg, "cursor-text", "cell-background")

    # 3. Decided settings.
    expect_percent(cfg, "adjust-cell-height", 20)
    expect_percent(cfg, "adjust-cursor-height", 20)
    expect(cfg, "window-padding-x", "8")
    expect(cfg, "window-padding-y", "8")
    expect(cfg, "window-padding-color", "extend-always")
    # linear-corrected blending: 0.8 measured 3.9:1 on paper, 0.93 gives 7.7:1
    expect(cfg, "faint-opacity", "0.93")
    expect(cfg, "alpha-blending", "linear-corrected")
    expect(cfg, "font-size", "14")

    # 3b. 256-colour entries: every one that is weak as text on paper by
    # default (at or above the minimum-contrast lift, below 4.5:1) is
    # redefined, and every redefined one reaches 4.5:1.
    bg = palette["background"]
    for i in range(16, 256):
        default, actual = xterm(i), entries.get(str(i), "(unset)")
        if actual == "(unset)":
            fail(f"palette {i}", "a colour", actual)
            continue
        weak = 2.5 <= colour_contrast(default, bg) < 4.5
        changed = actual.lower() != default.lower()
        if weak and not changed:
            fail(f"palette {i} (default {default} is {colour_contrast(default, bg):.2f}:1 on paper)",
                 "redefined to >= 4.5:1", "left at the default")
        if changed and colour_contrast(actual, bg) < 4.5:
            fail(f"palette {i} {actual} on {bg}", "contrast >= 4.5:1",
                 f"{colour_contrast(actual, bg):.2f}:1")
    expect(cfg, "cursor-style", "block")
    expect(cfg, "cursor-style-blink", "false")
    expect(cfg, "font-thicken", "false")
    synthetic = set(one(cfg, "font-synthetic-style").split(","))
    if synthetic != {"no-bold", "no-italic", "no-bold-italic"}:
        fail("font-synthetic-style", "no-bold,no-italic,no-bold-italic",
             one(cfg, "font-synthetic-style"))
    try:
        contrast = float(one(cfg, "minimum-contrast"))
    except ValueError:
        contrast = None
    if contrast is None or not 2.4 <= contrast <= 2.6:
        fail("minimum-contrast", "about 2.5 (2.4 to 2.6)", one(cfg, "minimum-contrast"))
    features = set(one(cfg, "shell-integration-features").split(","))
    if "no-cursor" not in features:
        fail("shell-integration-features", "no-cursor (the prompt keeps the block cursor)",
             one(cfg, "shell-integration-features"))

    # 4. No GitHub Dark left in the package.
    for root, _, files in os.walk(os.path.join(REPO, "ghostty")):
        for name in files:
            path = os.path.join(root, name)
            with open(path, errors="replace") as f:
                text = f.read().lower()
            if "github-dark" in text or "github dark" in text:
                fail(f"{os.path.relpath(path, REPO)}", "no GitHub Dark reference", "found one")

    # 5. Unchanged from master: font family, keybinds, window size, shell integration, option-as-alt.
    show = subprocess.run(["git", "-C", REPO, "show", f"{MASTER_REF}:ghostty/.config/ghostty/config"],
                          capture_output=True, text=True)
    if show.returncode != 0:
        fail(f"git show {MASTER_REF} config", "readable", show.stderr.strip())
    else:
        with tempfile.TemporaryDirectory() as tmp:
            os.makedirs(os.path.join(tmp, "ghostty"))
            with open(os.path.join(tmp, "ghostty", "config"), "w") as f:
                f.write(show.stdout)
            master = resolved(binary, tmp)
        for key in ("font-family", "font-style-italic", "keybind",
                    "window-height", "window-width", "macos-option-as-alt",
                    "macos-titlebar-proxy-icon", "title"):
            if cfg.get(key) != master.get(key):
                fail(f"{key} (unchanged from {MASTER_REF})", master.get(key), cfg.get(key))
        # Unbinds do not show in the resolved config: compare the source lines too.
        with open(CONFIG) as f:
            here_binds = sorted(parse(f.read()).get("keybind", []))
        master_binds = sorted(parse(show.stdout).get("keybind", []))
        if here_binds != master_binds:
            fail(f"keybind lines (unchanged from {MASTER_REF})", master_binds, here_binds)
        kept = set(one(master, "shell-integration-features").split(",")) - {"cursor"}
        if not kept <= features:
            fail(f"shell-integration-features (kept from {MASTER_REF})",
                 ",".join(sorted(kept)), ",".join(sorted(features)))

    for line in failures:
        print(line)
    if failures:
        print(f"ghostty: {len(failures)} failure(s)")
        return 1
    print("ghostty: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
