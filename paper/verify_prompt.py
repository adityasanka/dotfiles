#!/usr/bin/env python3
"""Prompt and htop verify for the Paper theme.

Resolves the starship config in this checkout (starship print-config, with
STARSHIP_CONFIG pointed here), collects every colour the prompt's modules use
and checks each is at least 4.5:1 on paper. Also checks htop's scheme setting.
Then renders the prompt in throwaway git repositories and checks what it shows:
the repository name deep inside a repository, a merge conflict, ahead and
behind counts, and a long branch name.
Prints one line per failed expectation and exits 1 on any.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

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


def git(cwd, *args):
    env = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_SYSTEM=os.devnull,
               GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.invalid",
               GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@example.invalid")
    return subprocess.run(["git", "-c", "init.defaultBranch=main", "-c", "commit.gpgsign=false"]
                          + list(args), cwd=cwd, env=env, capture_output=True, text=True)


def render(path):
    """The prompt starship draws in path: (plain text, raw text with colour codes)."""
    env = dict(os.environ, STARSHIP_CONFIG=STARSHIP, GIT_CONFIG_GLOBAL=os.devnull,
               GIT_CONFIG_SYSTEM=os.devnull, TERM="xterm-256color", PWD=path)
    for name in ("STARSHIP_SHELL", "SHLVL", "NO_COLOR"):
        env.pop(name, None)
    raw = subprocess.run(["starship", "prompt", "--path", path, "--terminal-width", "200"],
                         cwd=path, env=env, capture_output=True, text=True).stdout
    return re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", raw), raw


def commit(repo, name, text):
    with open(os.path.join(repo, name), "w") as f:
        f.write(text)
    git(repo, "add", name)
    git(repo, "commit", "-qm", name)


def behaviour(failures):
    def need(what, wanted, text, present=True):
        if (wanted in text) != present:
            failures.append(f"prompt {what}: expected {'' if present else 'no '}{wanted!r}, "
                            f"actual {text.strip()!r}")

    with tempfile.TemporaryDirectory() as tmp:
        tmp = os.path.realpath(tmp)
        # deep inside a repository the repository name stays
        repo = os.path.join(tmp, "co")
        deep = os.path.join(repo, "src", "internal", "handlers", "v2", "users")
        os.makedirs(deep)
        git(repo, "init", "-q")
        commit(repo, "a.txt", "one\n")
        plain, _ = render(deep)
        need("deep in a repository", "co/src/internal/handlers/v2/users", plain)
        need("a clean tree", "conflict", plain, present=False)

        # a branch name is cut at 40 characters
        long_name = "feature/" + "x" * 60
        git(repo, "checkout", "-qb", long_name)
        plain, _ = render(repo)
        need("long branch name", long_name[:40] + "…", plain)
        need("long branch name", long_name[:41], plain, present=False)
        git(repo, "checkout", "-q", "main")

        # ahead, behind and diverged carry their counts
        origin = os.path.join(tmp, "origin.git")
        git(tmp, "clone", "-q", "--bare", repo, origin)
        git(repo, "remote", "add", "origin", origin)
        git(repo, "fetch", "-q", "origin")
        git(repo, "branch", "-q", "--set-upstream-to=origin/main", "main")
        commit(repo, "b.txt", "two\n")
        commit(repo, "c.txt", "three\n")
        need("two commits ahead", "⇡2", render(repo)[0])
        git(repo, "push", "-q", "origin", "main")
        git(repo, "reset", "-q", "--hard", "HEAD~1")
        need("one commit behind", "⇣1", render(repo)[0])
        commit(repo, "d.txt", "four\n")
        need("diverged", "⇡1⇣1", render(repo)[0])

        # a merge conflict is the word "conflict", in bright red
        git(repo, "checkout", "-qb", "other", "HEAD~1")
        commit(repo, "a.txt", "theirs\n")
        git(repo, "checkout", "-q", "main")
        commit(repo, "a.txt", "ours\n")
        git(repo, "merge", "other")
        plain, raw = render(repo)
        need("merge conflict", "conflict", plain)
        if not re.search(r"\x1b\[[0-9;]*91m[^\x1b]*conflict", raw):
            failures.append("prompt merge conflict colour: expected bright red (SGR 91) "
                            f"before 'conflict', actual {raw!r}")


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
        behaviour(failures)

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
