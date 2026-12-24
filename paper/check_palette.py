#!/usr/bin/env python3
"""Palette check for the Paper theme.

Reads palette.json (or the file given as the first argument) and prints one
line per failed expectation: what, expected, actual. Exits 1 on any failure.
"""
import itertools
import json
import os
import sys

MIN_INK = 7.0        # foreground on background (WCAG AAA)
MIN_ACCENT = 4.5     # ANSI 1-6, 9-14 and grey 8 on background (WCAG AA)
# OKLab distance between two accents under simulated colour vision deficiency.
# Six hues of near-equal lightness cannot all stay far apart for a dichromat,
# so the hard floor is "not the same colour"; the pair that carries meaning on
# its own (red against green: diffs, pass and fail) gets a real margin, and
# any other pair closer than CVD_WARN is printed as a warning without failing.
MIN_CVD_DE = 0.01
MIN_CVD_RED_GREEN = 0.08
CVD_WARN = 0.04
RED_GREEN = {(1, 2), (9, 10)}
ACCENTS = (1, 2, 3, 4, 5, 6)
BRIGHT = (9, 10, 11, 12, 13, 14)

# Machado, Oliveira and Fernandes (2009), severity 1.0, applied to linear RGB.
CVD = {
    "protanopia": ((0.152286, 1.052583, -0.204868),
                   (0.114503, 0.786281, 0.099216),
                   (-0.003882, -0.048116, 1.051998)),
    "deuteranopia": ((0.367322, 0.860646, -0.227968),
                     (0.280085, 0.672501, 0.047413),
                     (-0.011820, 0.042940, 0.968881)),
    "tritanopia": ((1.255528, -0.076749, -0.178779),
                   (-0.078411, 0.930809, 0.147602),
                   (0.004733, 0.691367, 0.303900)),
}


def linear(hex_colour):
    h = hex_colour.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return out


def luminance(hex_colour):
    r, g, b = linear(hex_colour)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def oklab(rgb):
    r, g, b = rgb
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def simulate(hex_colour, kind):
    rgb = linear(hex_colour)
    return [min(1.0, max(0.0, sum(k * c for k, c in zip(row, rgb))))
            for row in CVD[kind]]


def cvd_distance(a, b, kind):
    la, lb = oklab(simulate(a, kind)), oklab(simulate(b, kind))
    return sum((x - y) ** 2 for x, y in zip(la, lb)) ** 0.5


def check(palette, warnings=None):
    failures = []
    warnings = [] if warnings is None else warnings
    bg, fg, ansi = palette["background"], palette["foreground"], palette["ansi"]

    def need_contrast(what, colour, minimum):
        ratio = contrast(colour, bg)
        if ratio < minimum:
            failures.append(
                f"{what} {colour} on background {bg}: "
                f"expected contrast >= {minimum}:1, actual {ratio:.2f}:1")

    if len(ansi) != 16:
        failures.append(f"ansi: expected 16 colours, actual {len(ansi)}")
        return failures
    need_contrast("foreground", fg, MIN_INK)
    # 7 too: tools written for dark terminals print secondary text in white.
    for i in ACCENTS + BRIGHT + (7, 8):
        need_contrast(f"ansi {i}", ansi[i], MIN_ACCENT)
    # Status bars sit on the tint; every colour used as text there must hold.
    tint = palette.get("surfaces", {}).get("tint")
    if tint:
        for what, colour in [("foreground", fg)] + [
                (f"ansi {i}", ansi[i]) for i in ACCENTS + (8,)]:
            ratio = contrast(colour, tint)
            if ratio < MIN_ACCENT:
                failures.append(
                    f"{what} {colour} on tint {tint}: "
                    f"expected contrast >= {MIN_ACCENT}:1, actual {ratio:.2f}:1")
    for group in (ACCENTS, BRIGHT):
        for i, j in itertools.combinations(group, 2):
            for kind in CVD:
                d = cvd_distance(ansi[i], ansi[j], kind)
                minimum = MIN_CVD_RED_GREEN if (i, j) in RED_GREEN else MIN_CVD_DE
                line = (f"ansi {i} {ansi[i]} vs ansi {j} {ansi[j]} under {kind}: "
                        f"expected OKLab distance >= {{}}, actual {d:.3f}")
                if d < minimum:
                    failures.append(line.format(minimum))
                elif d < CVD_WARN:
                    warnings.append(line.format(CVD_WARN))
    return failures


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "palette.json")
    with open(path) as f:
        palette = json.load(f)
    warnings = []
    failures = check(palette, warnings)
    for line in warnings:
        print("WARN " + line)
    for line in failures:
        print("FAIL " + line)
    if failures:
        print(f"palette: {len(failures)} failure(s)")
        return 1
    print("palette: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main())
