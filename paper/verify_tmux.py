#!/usr/bin/env python3
"""Verify command for the Paper tmux config.

Loads this checkout's tmux.conf in throwaway servers (private socket directory,
empty HOME), attaches a real client inside a second throwaway tmux acting as the
terminal, and checks options and what is actually drawn. Prints one line per
failed expectation and exits 1 on any failure. A running tmux is never touched.
"""
import atexit
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CONF_REL = "tmux/.config/tmux/tmux.conf"
CONF = os.path.join(ROOT, CONF_REL)
BASE_REF = "origin/master"
WIDTH, HEIGHT = 160, 40
GLYPH = "\uebc8"  # Nerd Font tmux logo

# Options that are styling and may differ from master. Everything else must not.
STYLING = re.compile(r"""^(
    @paper_\w+ | theme | light-theme-[\w-]+
  | status-(style|bg|fg|left|right|justify)
  | window-status-(current-)?(format|style)
  | pane-border-(lines|style|status|indicators) | pane-active-border-style
  | window(-active)?-style
  | display-panes-(colour|active-colour|border-style) | clock-mode-colour
  | mode-style | copy-mode-[\w-]+-style
  | tree-mode-(selection|border|preview)-style | switch-mode-match-style
  | message-(command-)?style | prompt-(command-)?cursor-colour
  | menu-(style|selected-style|border-style|border-lines)
  | popup-(style|border-style|border-lines)
)$""", re.X)

# The one behaviour option that differs from master on purpose, with the exact
# value it must have: windows named after their directory or program.
RENAME = ("#{?#{m/r:^-?(zsh|bash|sh|fish)$,#{pane_current_command}},"
          "#{b:pane_current_path},#{pane_current_command}}")
DELIBERATE = {"-gw automatic-rename-format": RENAME}

failures = []


def expect(what, expected, actual):
    if expected != actual:
        failures.append(f"{what}: expected {expected}, actual {actual}")
        return False
    return True


# --- throwaway servers -------------------------------------------------------

tmp = tempfile.mkdtemp(prefix="pt-")
home = os.path.join(tmp, "home")
os.mkdir(home)
env = {k: v for k, v in os.environ.items() if k not in ("TMUX", "TMUX_PANE")}
env.update(HOME=home, TMUX_TMPDIR=tmp, SHELL="/bin/sh", PS1="$ ", ENV="",
           TERM="xterm-256color", LANG="en_US.UTF-8", LC_ALL="en_US.UTF-8")


class Server:
    all = []

    def __init__(self, name, conf):
        self.name, self.conf = name, conf
        Server.all.append(self)

    def run(self, *args):
        return subprocess.run(
            ["tmux", "-L", self.name, "-f", self.conf, *args], env=env,
            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            encoding="utf-8", errors="replace", timeout=20)

    def out(self, *args):
        """Output of a command that has to work."""
        r = self.run(*args)
        if r.returncode:
            failures.append(f"tmux {' '.join(args)}: expected success, "
                            f"actual {(r.stderr or r.stdout).strip()}")
        return r.stdout.rstrip("\n")

    def fmt(self, text, target="wiki:"):
        return self.out("display-message", "-p", "-t", target, text)


def cleanup():
    for server in Server.all:
        try:
            server.run("kill-server")
        except (OSError, subprocess.SubprocessError):
            pass
    shutil.rmtree(tmp, ignore_errors=True)


def wait(read, ok, seconds=4):
    """Poll read() until ok(value); returns the last value either way."""
    end = time.time() + seconds
    while True:
        value = read()
        if ok(value) or time.time() > end:
            return value
        time.sleep(0.05)


# --- reading a rendered screen -----------------------------------------------

class Cell:
    __slots__ = ("ch", "fg", "bg", "bold")

    def __init__(self, ch, fg, bg, bold):
        self.ch, self.fg, self.bg, self.bold = ch, fg, bg, bold


def cells(raw):
    """Parse the output of `capture-pane -e` into rows of cells.

    Colours carry over from one line to the next, as they do in the output.
    """
    rows, fg, bg, bold, i = [[]], None, None, False, 0
    while i < len(raw):
        m = re.match(r"\x1b\[([\d;:]*)m", raw[i:])
        if not m:
            skip = re.match(r"\x1b\][^\x07\x1b]*(\x07|\x1b\\)|\x1b[()].|[\x0e\x0f]",
                            raw[i:])
            if skip:
                i += skip.end()
                continue
            if raw[i] == "\n":
                rows.append([])
            else:
                rows[-1].append(Cell(raw[i], fg, bg, bold))
            i += 1
            continue
        i += m.end()
        p = [int(x) if x else 0 for x in re.split("[;:]", m.group(1))]
        while p:
            c = p.pop(0)
            if c == 0:
                fg, bg, bold = None, None, False
            elif c == 1:
                bold = True
            elif c == 22:
                bold = False
            elif c in (38, 48) and p:
                if p[0] == 2:
                    colour, p = "#%02X%02X%02X" % tuple(p[1:4]), p[4:]
                else:
                    colour, p = f"colour{p[1]}", p[2:]
                if c == 38:
                    fg = colour
                else:
                    bg = colour
            elif c == 39:
                fg = None
            elif c == 49:
                bg = None
            elif 30 <= c <= 37 or 90 <= c <= 97:
                fg = f"ansi{c - 30 if c < 90 else c - 82}"
            elif 40 <= c <= 47 or 100 <= c <= 107:
                bg = f"ansi{c - 40 if c < 100 else c - 92}"
    return rows


def text(row):
    return "".join(c.ch for c in row)


def look(row):
    """The distinct looks in a run of cells, for comparing and printing.

    A cleared cell has a background and no text colour. It only counts when
    its background is not already there on a cell with text.
    """
    seen = []
    drawn = {c.bg for c in row if c.fg}
    for c in row:
        if c.ch == " " and not c.fg and c.bg in drawn:
            continue
        s = f"{c.fg} on {c.bg}{' bold' if c.bold else ''}"
        if s not in seen:
            seen.append(s)
    return " / ".join(seen) or "nothing"


def style(fg, bg, bold=False):
    return f"{fg} on {bg}{' bold' if bold else ''}"


def expect_run(what, row, needle, expected):
    """needle is drawn in row and every cell of it has the expected look."""
    at = text(row).find(needle)
    if at < 0:
        failures.append(f"{what}: expected {needle!r} drawn, "
                        f"actual {text(row).strip()!r}")
        return None
    expect(f"{what} look", expected, look(row[at:at + len(needle)]))
    return at


# --- checks ------------------------------------------------------------------

def options(server):
    found = {}
    for flag in ("-s", "-g", "-gw"):
        for line in server.out("show-options", flag).splitlines():
            name, _, value = line.partition(" ")
            found[f"{flag} {name}"] = value
    return found


def check_unchanged(paper):
    r = subprocess.run(["git", "-C", ROOT, "show", f"{BASE_REF}:{CONF_REL}"],
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                       encoding="utf-8")
    if r.returncode:
        failures.append(f"{BASE_REF} config: expected readable, "
                        f"actual {r.stderr.strip()}")
        return
    base_conf = os.path.join(tmp, "master.conf")
    with open(base_conf, "w", encoding="utf-8") as f:
        f.write(r.stdout)
    base = Server("master", base_conf)
    base.out("new-session", "-d", "-x", str(WIDTH), "-y", str(HEIGHT),
             "-s", "wiki", "cat")

    old = base.out("list-keys").splitlines()
    new = paper.out("list-keys").splitlines()
    for line in old:
        if line not in new:
            failures.append(f"key binding: expected {line!r}, actual missing")
    for line in new:
        if line not in old:
            failures.append(f"key binding: expected none, actual {line!r}")

    before, after = options(base), options(paper)
    for key in sorted(before.keys() | after.keys()):
        if not STYLING.match(key.split(" ", 1)[1]):
            # show-options quotes values; the format has no quotes of its own.
            actual = after.get(key, "unset")
            if key in DELIBERATE:
                actual = actual.strip('"')
            expect(f"behaviour option {key}",
                   DELIBERATE.get(key, before.get(key, "unset")), actual)

    def plugins(conf):
        return re.findall(r"^\s*set\s.*@plugin\s+(\S+)", conf, re.M)
    with open(CONF, encoding="utf-8") as f:
        expect("plugin list", plugins(r.stdout), plugins(f.read()))


def check_colours(paper, palette):
    names = {n: palette["ansi"][i] for n, i in palette["names"].items()}
    names.update(paper=palette["background"], ink=palette["foreground"],
                 selection=palette["selection"],
                 cursorline=palette["cursorline"],
                 **{n: palette["surfaces"][n]
                    for n in ("search", "pale", "tint", "float")})
    # The config declares exactly the colours it uses, with palette values.
    with open(CONF, encoding="utf-8") as f:
        conf = re.sub(r"^\s*#.*$", "", f.read(), flags=re.M)
    declared = set(re.findall(r"^\s*set -g @paper_(\w+)", conf, re.M))
    used = set(re.findall(r"#\{@paper_(\w+)\}", conf))
    expect("declared colours that nothing uses", [], sorted(declared - used))
    expect("used colours that are not declared", [], sorted(used - declared))
    for name in sorted(declared):
        expect(f"@paper_{name}", names.get(name, "no such palette colour"),
               paper.fmt(f"#{{@paper_{name}}}"))

    known = {c.upper() for c in palette["ansi"]}
    known |= {c.upper() for c in palette["surfaces"].values()}
    known |= {palette[k].upper() for k in
              ("background", "foreground", "selection", "cursorline")}
    with open(CONF, encoding="utf-8") as f:
        for number, line in enumerate(f, 1):
            for colour in re.findall(r"#[0-9A-Fa-f]{6}\b", line):
                if colour.upper() not in known:
                    failures.append(f"{CONF_REL}:{number}: expected a palette "
                                    f"colour, actual {colour}")
                elif not re.match(r"\s*set -g @paper_", line):
                    failures.append(f"{CONF_REL}:{number}: expected a @paper_ "
                                    f"reference, actual literal {colour}")
    return names


def check_options(paper, c):
    def on(fg, bg, extra=""):
        return f"bg={bg},fg={fg}{extra}"
    table = {
        "theme": "light",
        "light-theme-black": c["paper"],
        "light-theme-white": c["ink"],
        "light-theme-light-grey": c["grey"],
        "light-theme-dark-grey": c["cursorline"],
        "light-theme-red": c["red"],
        "light-theme-green": c["green"],
        "light-theme-yellow": c["ochre"],
        "light-theme-blue": c["blue"],
        "light-theme-magenta": c["purple"],
        "light-theme-cyan": c["teal"],
        "status": "on",
        "status-position": "top",
        "status-justify": "absolute-centre",
        "status-style": on(c["ink"], c["paper"]),
        "window-status-style": on(c["grey"], c["paper"]),
        "window-status-current-style": on(c["blue"], c["paper"], ",bold"),
        "pane-border-lines": "single",
        "pane-border-status": "off",
        "pane-border-indicators": "arrows",
        "pane-border-style": f"fg={c['pale']}",
        "pane-active-border-style": f"fg={c['blue']}",
        "window-style": "default",
        "window-active-style": "default",
        "display-panes-colour": c["grey"],
        "display-panes-active-colour": c["blue"],
        "display-panes-border-style": on(c["pale"], c["paper"]),
        "clock-mode-colour": c["blue"],
        "mode-style": "noattr," + on(c["ink"], c["selection"]),
        "copy-mode-selection-style":
            "noattr," + on(c["ink"], c["selection"]),
        "copy-mode-position-style": on(c["grey"], c["paper"]),
        "copy-mode-match-style": on(c["ink"], c["search"]),
        "copy-mode-current-match-style": on(c["paper"], c["ochre"]),
        "copy-mode-mark-style": on(c["ink"], c["pale"]),
        "tree-mode-selection-style": on(c["ink"], c["selection"], ",bold"),
        "tree-mode-border-style": f"fg={c['pale']}",
        "switch-mode-match-style": on(c["ink"], c["search"]),
        "message-style": on(c["ink"], c["search"], f",fill={c['search']}"),
        "message-command-style":
            on(c["ink"], c["selection"], f",fill={c['selection']}"),
        "prompt-cursor-colour": c["blue"],
        "prompt-command-cursor-colour": c["blue"],
        "menu-border-lines": "single",
        "menu-border-style": on(c["pale"], c["float"]),
        "menu-style": on(c["ink"], c["float"]),
        "menu-selected-style": on(c["ink"], c["selection"], ",bold"),
        "popup-border-lines": "single",
        "popup-border-style": on(c["pale"], c["float"]),
        "popup-style": on(c["ink"], c["float"]),
    }
    # The preview style picks a colour by what it labels, so take its text.
    preview = paper.out("show-options", "-gwv", "tree-mode-preview-style")
    expect("tree-mode-preview-style colours", ["blue", "grey"],
           re.findall(r"@paper_(\w+)", preview))
    for name, value in table.items():
        # E: expands the @paper_ references the option is written with.
        expect(name, value, paper.fmt(f"#{{E:{name}}}"))


def check_window_names(paper):
    """Windows without a name of their own: directory in a shell, else program."""
    def named(what, target, expected):
        # tmux looks at most twice a second, and only when the pane has output.
        expect(f"window name {what}", expected,
               wait(lambda: paper.fmt("#{window_name}", target),
                    lambda n: n == expected, 8))

    dirs = [os.path.join(tmp, "place", d) for d in ("first-dir", "second-dir")]
    for d in dirs:
        os.makedirs(d)

    def window(*command):
        return paper.out("new-window", "-d", "-P", "-F", "#{window_id}",
                         "-t", "wiki:", "-c", dirs[0], *command)

    # A program that prints after it starts and then stays. A silent one, like
    # sleep, can keep the name from the moment before it started.
    note = os.path.join(tmp, "place", "note")
    with open(note, "w", encoding="utf-8") as f:
        f.write("text\n")
    program = f"tail -f '{note}'"

    # The default shell, followed through a cd, a program and back.
    w = window()
    named("in a shell", w, "first-dir")
    paper.out("send-keys", "-t", w, f"cd '{dirs[1]}'", "Enter")
    named("after cd", w, "second-dir")
    paper.out("send-keys", "-t", w, program, "Enter")
    named("while tail runs in the shell", w, "tail")
    paper.out("send-keys", "-t", w, "C-c")
    named("once tail has ended", w, "second-dir")
    paper.out("kill-window", "-t", w)

    w = window(f"exec {program}")
    named("of a window started with tail", w, "tail")
    paper.out("kill-window", "-t", w)

    # Each shell in the format that this machine has.
    for shell in ("zsh", "bash", "sh", "fish"):
        if shutil.which(shell):
            w = window(f"exec {shell}")
            named(f"in {shell}", w, "first-dir")
            paper.out("kill-window", "-t", w)


def terminal(name, inner, width=WIDTH):
    """A second tmux that is the terminal, with a client of inner in it."""
    screen = Server(name, "/dev/null")
    screen.out("new-session", "-d", "-x", str(width), "-y", str(HEIGHT),
               "-s", "screen", "cat")
    screen.out("set-option", "-g", "status", "off")
    screen.out("set-option", "-s", "escape-time", "0")
    screen.out("respawn-pane", "-k", "-t", "screen:",
               f"TMUX= TERM=xterm-256color exec tmux -L {inner.name} "
               "attach-session -t wiki")
    return screen


def resize(screen, width):
    screen.out("resize-window", "-t", "screen:", "-x", str(width),
               "-y", str(HEIGHT))


def justify(server, expected, session="wiki"):
    """status-justify in force for a session, given time to become expected."""
    return wait(lambda: server.out("show-options", "-A", "-v", "-t", session,
                                   "status-justify"),
                lambda value: value == expected)


def check_hooks():
    """Each hook on its own moves the window list when a client is narrow."""
    hooks = ("client-resized", "client-attached", "client-session-changed")
    for number, hook in enumerate(hooks):
        inner = Server(f"hook{number}", CONF)
        for session in ("wiki", "other"):
            inner.out("new-session", "-d", "-x", str(WIDTH), "-y", str(HEIGHT),
                      "-s", session, "cat")
        for other in hooks:
            if other != hook:
                inner.out("set-hook", "-gu", other)
        attached = hook == "client-attached"
        screen = terminal(f"hookterm{number}", inner, 80 if attached else WIDTH)
        expect(f"client width with only {hook}", "80" if attached else str(WIDTH),
               wait(lambda: inner.out("list-clients", "-F", "#{client_width}"),
                    bool))
        session = "wiki"
        if not attached:
            resize(screen, 80)
            wait(lambda: inner.out("list-clients", "-F", "#{client_width}"),
                 lambda w: w == "80")
        if hook == "client-session-changed":
            session = "other"
            inner.out("switch-client", "-t", "other")
        expect(f"status-justify at 80 columns from {hook} alone", "centre",
               justify(inner, "centre", session))
        screen.out("kill-server")
        inner.out("kill-server")


def check_rendered(paper, c):
    screen = terminal("terminal", paper)

    def capture():
        raw = screen.out("capture-pane", "-e", "-p", "-N", "-t", "screen:")
        return cells(raw)

    def bar():
        return capture()[0]

    def bar_until(ok):
        return wait(bar, lambda row: ok(text(row)))

    def keys(*names):
        screen.out("send-keys", "-t", "screen:", *names)

    # The whole bar, all of it text on paper: glyph and session name on the left
    # with any words after them, windows centred on the full width, time and
    # date on the right.
    name = f" {GLYPH}  wiki "
    windows = " 1: shell   2: nvim   3: claude "

    def bar_lines(words="", listed=windows, width=WIDTH):
        """The bar as it may be now: it redraws every 10 seconds, so its clock
        can be that far behind."""
        narrow = width < 120
        possible = []
        for t in (time.time(), time.time() - 12):
            right = time.strftime(" %I:%M %p " if narrow else
                                  " %I:%M %p, %d-%m-%Y ", time.localtime(t))
            left = name + words
            middle = (len(left) + width - len(right)) // 2 - len(listed) // 2 \
                if narrow else (width - len(listed)) // 2
            line = left.ljust(middle) + listed
            possible.append(line.ljust(width - len(right)) + right)
        return possible

    def expect_line(what, r, words="", listed=windows, width=WIDTH):
        possible, line = bar_lines(words, listed, width), text(r)
        expect(what, line if line in possible else possible[0], line)
        expect(f"{what}, backgrounds", {c["paper"]}, {x.bg for x in r})

    row = bar_until(lambda t: "wiki" in t and "claude" in t)
    expect("mode of the pane after start (config errors open one)", "",
           paper.fmt("#{pane_mode}"))
    if not expect("status line width", WIDTH, len(row)):
        return
    expect_line("status line", row)

    current, other = style(c["blue"], c["paper"], True), \
        style(c["grey"], c["paper"])
    expect_run("current window", row, " 1: shell ", current)
    expect_run("window 2", row, " 2: nvim ", other)
    expect_run("window 3", row, " 3: claude ", other)

    def expect_name(what, r):
        expect(f"session glyph and name {what}, look", current,
               look(r[:len(name)]))
    expect_name("at rest", row)
    right = text(row).rfind(":") - 3
    clock, date = " 00:00 AM,", "00-00-0000 "
    expect("time look", style(c["ink"], c["paper"], True),
           look(row[right:right + len(clock)]))
    expect("date look", style(c["grey"], c["paper"]), look(row[-len(date):]))

    # Bold blue follows the selected window.
    paper.out("select-window", "-t", "wiki:2")

    def second(r):
        i = text(r).find(" 2: nvim ")
        return look(r[i:i + len(" 2: nvim ")])
    r = wait(bar, lambda r: second(r) == current)
    expect("window 2 look once selected", current, second(r))
    expect_run("window 1 once left", r, "1: shell", other)
    expect_line("status line with window 2 selected", r)
    paper.out("select-window", "-t", "wiki:1")
    wait(bar, lambda r: second(r) == other)

    # Prefix held: a bold blue ^A after the name, and nothing else changes.
    keys("C-a")
    r = bar_until(lambda t: "^A" in t)
    expect_line("status line while the prefix is held", r, "  ^A ")
    expect_run("prefix word", r, " ^A ", current)
    expect_name("while the prefix is held", r)
    expect_run("current window while the prefix is held", r, " 1: shell ",
               current)
    keys("Escape")
    r = bar_until(lambda t: "^A" not in t)
    expect_line("status line after the prefix", r)
    expect_name("after the prefix", r)

    # Two panes: the whole shared border is blue, with one arrow pointing at
    # the active pane.
    for flag, plain, arrows in (("-h", "│", "←→"), ("-v", "─", "↑↓")):
        paper.out("split-window", flag, "-t", "wiki:1", "cat")
        side = "pane_left" if flag == "-h" else "pane_top"
        at = int(paper.fmt(f"#{{{side}}}", "wiki:1.2")) - 1

        def shared():
            rows = capture()[1:]  # below the bar
            return [r[at] for r in rows] if flag == "-h" else rows[at]
        for number, arrow in enumerate(arrows, 1):
            paper.out("select-pane", "-t", f"wiki:1.{number}")
            line = wait(shared, lambda b: arrow in text(b))
            what = f"border of two panes ({flag}) with pane {number} active"
            expect(f"{what}, length", HEIGHT - 1 if flag == "-h" else WIDTH,
                   len(line))
            expect(f"{what}, characters", {plain: len(line) - 1, arrow: 1},
                   {ch: text(line).count(ch) for ch in text(line)})
            expect(f"{what}, look", f"{c['blue']} on None", look(line))
        paper.out("kill-pane", "-t", "wiki:1.2")

    # Pane borders: single lines, blue next to the active pane, pale elsewhere.
    # Three panes: 1 on the left, 2 above 3 on the right; 3 is active.
    paper.out("split-window", "-h", "-t", "wiki:1", "cat")
    paper.out("split-window", "-v", "-t", "wiki:1.2", "cat")
    x = int(paper.fmt("#{pane_left}", "wiki:1.2")) - 1
    y = int(paper.fmt("#{pane_top}", "wiki:1.3"))  # +1 for the bar, -1 up

    def borders():
        rows = capture()
        return rows[y - 5][x], rows[y][x + 10], rows[y + 5][x]
    drawn = wait(borders, lambda b: b[1].ch == "─" and b[1].fg == c["blue"])
    for what, cell, char, colour in (
            ("border away from the active pane", drawn[0], "│", c["pale"]),
            ("border above the active pane", drawn[1], "─", c["blue"]),
            ("border left of the active pane", drawn[2], "│", c["blue"])):
        expect(what, f"{char} {colour} on None", f"{cell.ch} {look([cell])}")

    # Badges: each alone after the session name, and gone afterwards.
    badges = ("COPY", "ZOOM", "SYNC")
    pane = "wiki:1.3"

    def badge_case(word, colour, enter, leave):
        r = bar_until(lambda t: not any(b in t for b in badges))
        expect_line(f"status line before {word}", r)
        paper.out(*enter)
        r = bar_until(lambda t: word in t)
        expect_line(f"status line while {word}", r, f"  {word} ")
        expect_run(f"{word} badge", r, f" {word} ",
                   style(colour, c["paper"], True))
        expect_name(f"while {word}", r)
        paper.out(*leave)
        r = bar_until(lambda t: word not in t)
        expect_line(f"status line after {word}", r)
    badge_case("COPY", c["ochre"], ("copy-mode", "-t", pane),
               ("send-keys", "-t", pane, "-X", "cancel"))
    badge_case("ZOOM", c["purple"], ("resize-pane", "-Z", "-t", pane),
               ("resize-pane", "-Z", "-t", pane))
    badge_case("SYNC", c["red"],
               ("set-option", "-w", "-t", "wiki:1", "synchronize-panes", "on"),
               ("set-option", "-w", "-t", "wiki:1", "-u", "synchronize-panes"))
    paper.out("kill-pane", "-a", "-t", "wiki:1.1")

    # All three on, then the prefix too: in order, window list untouched.
    paper.out("split-window", "-h", "-t", "wiki:1", "cat")
    paper.out("set-option", "-w", "-t", "wiki:1", "synchronize-panes", "on")
    paper.out("resize-pane", "-Z", "-t", "wiki:1.2")
    paper.out("copy-mode", "-t", "wiki:1.2")
    every = "  COPY   ZOOM   SYNC "
    r = bar_until(lambda t: all(b in t for b in badges))
    expect_line("status line with every badge on", r, every)
    keys("C-a")
    r = bar_until(lambda t: "^A" in t)
    expect_line("status line with every badge on and the prefix held", r,
                "  ^A " + every)
    for word, colour in zip(("^A",) + badges,
                            (c["blue"], c["ochre"], c["purple"], c["red"])):
        expect_run(f"{word} among every badge", r, f" {word} ",
                   style(colour, c["paper"], True))
    expect_name("with every badge on and the prefix held", r)
    keys("Escape")
    bar_until(lambda t: "^A" not in t)
    paper.out("send-keys", "-t", "wiki:1.2", "-X", "cancel")
    paper.out("set-option", "-w", "-t", "wiki:1", "-u", "synchronize-panes")
    paper.out("kill-pane", "-t", "wiki:1.2")

    # A window list that nearly reaches the time is drawn whole and centred.
    many = windows
    for number in range(4, 10):
        paper.out("new-window", "-d", "-t", f"wiki:{number}", "-n", "window",
                  "cat")
        many += f"  {number}: window "
    room = WIDTH - 2 * len(clock + " " + date)
    expect("long window list nearly fills the room", True,
           room - 13 < len(many) <= room)
    r = bar_until(lambda t: "9: window" in t)
    expect_line("status line with a long window list", r, listed=many)
    for number in range(9, 3, -1):  # highest first: windows are renumbered
        paper.out("kill-window", "-t", f"wiki:{number}")

    # A window with a long name: cut to 20 characters at full width. Below 120
    # columns names are cut to 10, the date goes, and the list is centred
    # between the two sides, so that it covers neither them nor the words.
    long = "a-directory-name-of-32-character"
    expect("length of the long window name", 32, len(long))
    paper.out("new-window", "-d", "-t", "wiki:4", "-n", long, "cat")
    cut = windows + f"  4: {long[:20]}… "
    short = windows + f"  4: {long[:10]}… "

    def expect_narrow(what, width, r, word=""):
        expect_line(what, r, f"  {word} " if word else "", short, width)
        # Each part again by itself, so that a failure names what is lost.
        line = text(r)
        for part, pattern in (("session name", re.escape(name)),
                              ("time", r" \d\d:\d\d [AP]M $"),
                              (f"word {word}", re.escape(word))):
            expect(f"{what}, {part} drawn", True,
                   bool(re.search(pattern, line)))
        expect(f"{what}, date", None, re.search(r"\d-\d\d-\d", line))
        if word:
            expect_run(f"{what}, look", r, f" {word} ", words[word][0])

    words = {
        "^A": (current, lambda: keys("C-a"), lambda: keys("Escape")),
        "COPY": (style(c["ochre"], c["paper"], True),
                 lambda: paper.out("copy-mode", "-t", "wiki:1.1"),
                 lambda: paper.out("send-keys", "-t", "wiki:1.1", "-X",
                                   "cancel")),
        "ZOOM": (style(c["purple"], c["paper"], True),
                 lambda: paper.out("resize-pane", "-Z", "-t", "wiki:1.1"),
                 lambda: paper.out("resize-pane", "-Z", "-t", "wiki:1.1")),
        "SYNC": (style(c["red"], c["paper"], True),
                 lambda: paper.out("set-option", "-w", "-t", "wiki:1",
                                   "synchronize-panes", "on"),
                 lambda: paper.out("set-option", "-w", "-t", "wiki:1", "-u",
                                   "synchronize-panes")),
    }

    def at_width(width):
        """Resize the terminal; the bar once the client has followed."""
        resize(screen, width)
        wanted = "absolute-centre" if width >= 120 else "centre"
        expect(f"status-justify at {width} columns", wanted,
               justify(paper, wanted))
        listed = cut if width >= 120 else short
        return bar_until(lambda t: t in bar_lines("", listed, width))

    def expect_long_active(width, listed):
        """The long name is cut the same way in the current window's format."""
        label = listed[listed.index(" 4: "):]
        paper.out("select-window", "-t", "wiki:4")
        r = wait(bar, lambda r: look(r[text(r).find(label):][:len(label)])
                 == current)
        what = f"long window name at {width} columns once selected"
        expect_line(what, r, listed=listed, width=width)
        expect_run(what, r, label, current)
        paper.out("select-window", "-t", "wiki:1")
        wait(bar, lambda r: look(r[text(r).find(label):][:len(label)])
             == other)

    r = bar_until(lambda t: cut in t)
    expect_line("status line with a long window name", r, listed=cut)
    expect_long_active(WIDTH, cut)
    paper.out("split-window", "-h", "-t", "wiki:1", "cat")
    paper.out("select-pane", "-t", "wiki:1.1")
    for width in (100, 80):
        expect_narrow(f"status line at {width} columns", width,
                      at_width(width))
        expect_long_active(width, short)
        for word, (_, enter, leave) in words.items():
            enter()
            r = bar_until(lambda t: word in t)
            expect_narrow(f"status line at {width} columns with {word}",
                          width, r, word)
            leave()
            bar_until(lambda t: word not in t)
    # The layout changes at 120 columns exactly.
    expect_narrow("status line at 119 columns", 119, at_width(119))
    expect_line("status line at 120 columns", at_width(120), listed=cut,
                width=120)
    expect_line("status line back at full width", at_width(WIDTH), listed=cut)
    paper.out("kill-pane", "-t", "wiki:1.2")
    paper.out("kill-window", "-t", "wiki:4")

    # Copy mode: selection, position counter, matches.
    paper.out("respawn-pane", "-k", "-t", "wiki:1.1",
              "printf 'alpha beta\\nalpha beta\\n'; exec cat")
    wait(lambda: text(capture()[2]), lambda t: "alpha beta" in t)
    paper.out("copy-mode", "-t", "wiki:1.1")
    for command in (("history-top",), ("start-of-line",), ("begin-selection",),
                    ("end-of-line",)):
        paper.out("send-keys", "-t", "wiki:1.1", "-X", *command)
    chosen = style(c["ink"], c["selection"])
    expect_run("copy-mode selection",
               wait(lambda: capture()[1],
                    lambda r: look(r[:10]) == chosen), "alpha beta", chosen)
    expect_run("copy-mode position", capture()[1], "[0/0]",
               style(c["grey"], c["paper"]))
    paper.out("send-keys", "-t", "wiki:1.1", "-X", "clear-selection")
    paper.out("send-keys", "-t", "wiki:1.1", "-X", "search-backward", "beta")
    found = {style(c["ink"], c["search"]), style(c["paper"], c["ochre"])}

    def matches():
        rows = capture()
        return {look(r[6:10]) for r in rows[1:3]}
    expect("copy-mode match looks", sorted(found),
           sorted(wait(matches, lambda m: m == found)))
    paper.out("send-keys", "-t", "wiki:1.1", "-X", "cancel")

    # Tree mode: selected row in the selection tint, pale lines round the
    # preview.
    paper.out("choose-tree", "-s", "-t", "wiki:1.1")
    picked = style(c["ink"], c["selection"], True)

    def tree():
        rows = capture()[1:]
        row = next((r for r in rows if "wiki: 3 windows" in text(r)), [])
        lines = [x for r in rows for x in r if x.ch in "┌┐└┘─│"]
        return row, look(lines)
    row, lines = wait(tree, lambda t: look(t[0]) == picked)
    expect_run("tree mode selected row", row, "wiki: 3 windows", picked)
    expect("tree mode border look", f"{c['pale']} on None", lines)

    # Labels in the preview: the active window, then the active pane, is blue.
    active, idle = f"{c['blue']} on None bold", f"{c['grey']} on None bold"

    def labels(what, wanted):
        def drawn():
            found = {}
            for r in capture()[1:]:
                for label in wanted:
                    at = text(r).find(f"│ {label} │")
                    if at >= 0:
                        found[label] = look(r[at + 2:at + 2 + len(label)])
            return found
        expect(f"tree mode {what} labels", wanted,
               wait(drawn, lambda found: found == wanted))
    labels("window", {"1:shell": active, "2:nvim": idle, "3:claude": idle})
    paper.out("send-keys", "-t", "wiki:1.1", "q")
    paper.out("split-window", "-h", "-t", "wiki:1", "cat")
    for number, title in enumerate(("one", "two"), 1):
        paper.out("select-pane", "-t", f"wiki:1.{number}", "-T", title)
    paper.out("choose-tree", "-w", "-t", "wiki:1.2")
    labels("pane", {"1:one": idle, "2:two": active})
    paper.out("send-keys", "-t", "wiki:1.2", "q")
    paper.out("kill-pane", "-t", "wiki:1.2")
    expect("mode of the pane after the tree", "",
           wait(lambda: paper.fmt("#{pane_mode}", "wiki:1.1"),
                lambda m: not m))

    # Messages and the command prompt fill the whole bar.
    client = paper.out("list-clients", "-F", "#{client_name}")
    paper.out("display-message", "-c", client, "-d", "3000", "hello paper")
    r = bar_until(lambda t: "hello paper" in t)
    if expect("message", "hello paper", text(r).strip()):
        expect("message line look", style(c["ink"], c["search"]), look(r))
    keys("Escape")
    bar_until(lambda t: "wiki" in t)
    keys("C-a", ":")
    r = bar_until(lambda t: t.startswith(":"))
    if expect("command prompt", ":", text(r).strip()):
        expect("command prompt background", {c["search"]}, {x.bg for x in r})
    keys("C-c")
    bar_until(lambda t: "wiki" in t)

    # Menu and popup borders.
    def corner(char):
        for r in capture():
            for cell in r:
                if cell.ch == char:
                    return f"{char} {look([cell])}"
        return f"no {char}"
    edge = style(c["pale"], c["float"])
    body = style(c["ink"], c["float"])

    def overlay(what, char, args, close):
        # These commands block until the overlay closes.
        p = subprocess.Popen(["tmux", "-L", paper.name, *args], env=env,
                             stdout=subprocess.DEVNULL,
                             stderr=subprocess.DEVNULL)
        expect(f"{what} corner", f"{char} {edge}",
               wait(lambda: corner(char), lambda s: not s.startswith("no")))
        rows = capture()
        close()
        try:
            p.wait(5)
        except subprocess.TimeoutExpired:
            p.kill()
        return rows
    rows = overlay("menu", "┌", ("display-menu", "-c", client, "-t", "wiki:",
                                 "-C", "0", "-x", "C", "-y", "C",
                                 "first item", "a", "", "second item", "b", ""),
                   lambda: keys("q"))
    for item, wanted in (("first item", style(c["ink"], c["selection"], True)),
                         ("second item", body)):
        r = next((r for r in rows if item in text(r)), [])
        expect_run(f"menu {item}", r, item, wanted)
    rows = overlay("popup", "┌", ("display-popup", "-c", client, "-t", "wiki:",
                                  "-E", "echo popup text; exec cat"),
                   lambda: paper.out("display-popup", "-c", client, "-C"))
    r = next((r for r in rows if "popup text" in text(r)), [])
    expect_run("popup text", r, "popup text", body)


def main():
    if not shutil.which("tmux"):
        failures.append("tmux: expected on PATH, actual missing")
        return
    with open(os.path.join(HERE, "palette.json"), encoding="utf-8") as f:
        palette = json.load(f)

    paper = Server("paper", CONF)
    start = paper.run("new-session", "-d", "-x", str(WIDTH), "-y", str(HEIGHT),
                      "-s", "wiki", "-n", "shell", "cat")
    expect("starting with the config", (0, ""),
           (start.returncode, (start.stderr + start.stdout).strip()))
    if start.returncode:
        return
    # Errors at start only reach the message log or the first client, so load
    # the file a second time in a server of its own, where they are reported.
    check = Server("check", "/dev/null")
    check.out("new-session", "-d", "cat")
    load = check.run("source-file", CONF)
    for line in (load.stderr + load.stdout).strip().splitlines():
        failures.append(f"config error: expected none, actual {line}")
    if load.returncode and not (load.stderr + load.stdout).strip():
        failures.append(f"config load: expected exit 0, "
                        f"actual {load.returncode}")
    for line in paper.out("show-messages").splitlines():
        if CONF in line or "tmux.conf:" in line or " returned " in line:
            failures.append(f"config message: expected none, actual {line}")

    paper.out("new-window", "-d", "-t", "wiki:", "-n", "nvim", "cat")
    paper.out("new-window", "-d", "-t", "wiki:", "-n", "claude", "cat")

    colours = check_colours(paper, palette)
    check_options(paper, colours)
    check_unchanged(paper)
    check_window_names(paper)
    check_rendered(paper, colours)
    check_hooks()


if __name__ == "__main__":
    atexit.register(cleanup)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
    try:
        main()
    except Exception as error:  # a crash is a failure, not a pass
        failures.append(f"verify run: expected to finish, "
                        f"actual {type(error).__name__}: {error}")
    for failure in failures:
        print("FAIL " + failure)
    print(f"tmux: {len(failures)} failure(s)" if failures else "tmux: ok")
    sys.exit(1 if failures else 0)
