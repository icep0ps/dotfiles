#!/usr/bin/env python3
"""Turn JetBrains Mono Nerd Font into a Linux console font (PSF2).

    make-font.py jbmono.psfu.gz [preview.png]

The console only takes 1-bit bitmap fonts. This one has 256 glyphs on purpose:
with 512 the console loses the 8 bright colours.
"""

import gzip
import struct
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

WIDTH, HEIGHT, SIZE, BASELINE = 8, 16, 13, 12

# code page 437: ASCII, accented letters, box drawing and blocks
GRAPHICS = "\ufffd☺☻♥♦♣♠•◘○◙♂♀♪♫☼►◄↕‼¶§▬↨↑↓→←∟↔▲▼"
CHARS = list(GRAPHICS + bytes(range(32, 127)).decode() + "⌂" + bytes(range(128, 256)).decode("cp437"))
# characters that reuse another one's picture
ALIASES = {"\u2019": "'", "\u2018": "'", "\u201c": '"', "\u201d": '"',
           "\u2013": "-", "\u2014": "─", "\u2212": "-", "\u00ad": "-"}


def block(char):
    """Block elements are drawn by hand so that neighbours join exactly."""
    half_w, half_h = WIDTH // 2, HEIGHT // 2
    shades = {
        "░": lambda x, y: x % 2 == 0 and y % 2 == 0,
        "▒": lambda x, y: (x + y) % 2 == 0,
        "▓": lambda x, y: x % 2 == 0 or y % 2 == 0,
        "█": lambda x, y: True,
        "▀": lambda x, y: y < half_h,
        "▄": lambda x, y: y >= half_h,
        "▌": lambda x, y: x < half_w,
        "▐": lambda x, y: x >= half_w,
    }
    if char not in shades:
        return None
    image = Image.new("1", (WIDTH, HEIGHT), 0)
    image.putdata([int(shades[char](x, y)) for y in range(HEIGHT) for x in range(WIDTH)])
    return image


# which edges of the cell each single line reaches: left, right, up, down
LINES = {"─": "lr", "│": "ud", "┌": "rd", "┐": "ld", "└": "ru", "┘": "lu",
         "├": "udr", "┤": "udl", "┬": "lrd", "┴": "lru", "┼": "lrud"}


def line(char):
    """Single box lines, drawn so that borders have no gaps."""
    if char not in LINES:
        return None
    image = Image.new("1", (WIDTH, HEIGHT), 0)
    draw = ImageDraw.Draw(image)
    x, y = WIDTH // 2 - 1, HEIGHT // 2 - 1
    t = 0 if WIDTH < 10 else 1  # extra thickness
    arms = {"l": (0, y, x + t, y + t), "r": (x, y, WIDTH - 1, y + t),
            "u": (x, 0, x + t, y + t), "d": (x, y, x + t, HEIGHT - 1)}
    for arm in LINES[char]:
        draw.rectangle(arms[arm], fill=1)
    return image


def glyph(font, char):
    if (image := block(char) or line(char)) is not None:
        return image
    image = Image.new("1", (WIDTH, HEIGHT), 0)
    draw = ImageDraw.Draw(image)
    draw.fontmode = "1"  # FreeType's 1-bit hinting
    draw.text((0, BASELINE), char, font=font, fill=1, anchor="ls")
    return image


def rows(image):
    """One glyph as PSF bytes: each row padded to whole bytes."""
    stride = (WIDTH + 7) // 8
    out = bytearray()
    for y in range(HEIGHT):
        bits = 0
        for x in range(WIDTH):
            bits = bits << 1 | bool(image.getpixel((x, y)))
        out += (bits << (stride * 8 - WIDTH)).to_bytes(stride, "big")
    return bytes(out)


def preview(glyphs, path):
    """A mock of the themed ly screen at 1366x768, using only these glyphs."""
    bg, fg, teal = "#101010", "#c0d4dd", "#3ddbd9"
    screen = Image.new("RGB", (1366, 768), bg)

    def put(col, row, text, colour=fg):
        for i, char in enumerate(text):
            mask = glyphs[CHARS.index(ALIASES.get(char, char))]
            screen.paste(Image.new("RGB", mask.size, colour), ((col + i) * WIDTH, row * HEIGHT), mask)

    cols, lines = 1366 // WIDTH, 768 // HEIGHT
    put(0, 0, "BAT0: 87%")
    put(cols - 10, 0, "Sat 26 Dec")
    digits = {"1": ["  █  ", " ██  ", "  █  ", "  █  ", " ███ "],
              "0": [" ███ ", "█   █", "█   █", "█   █", " ███ "],
              ":": ["     ", "  █  ", "     ", "  █  ", "     "],
              "4": ["█   █", "█   █", "█████", "    █", "    █"],
              "2": [" ███ ", "    █", " ███ ", "█    ", "█████"]}
    width, height = 48, 9
    left, top = (cols - width) // 2, (lines - height) // 2
    for row in range(5):
        put(left + 9, top - 6 + row, " ".join(digits[c][row] for c in "10:42"))
    put(left, top, "┌" + "─" * (width - 2) + "┐", teal)
    for row in range(1, height - 1):
        put(left, top + row, "│" + " " * (width - 2) + "│", teal)
    put(left, top + height - 1, "└" + "─" * (width - 2) + "┘", teal)
    put(left + 21, top + 1, "mainframe")
    put(left + 17, top + 3, "< sway >")
    put(left + 5, top + 5, "login       overlord")
    put(left + 5, top + 6, "password    ********")
    put(2, lines - 2, "ABCDEFGHIJKLM abcdefghijklm 0123456789 {}[]()<>|/\\ @#$%&*!?;:'\"")
    screen.save(path)


def main():
    path = subprocess.run(["fc-match", "-f", "%{file}", "JetBrainsMono Nerd Font:style=Regular"],
                          capture_output=True, text=True, check=True).stdout
    assert "JetBrains" in path, f"JetBrains Mono not found, fc-match gave {path}"
    font = ImageFont.truetype(path, SIZE)
    assert len(CHARS) == 256
    glyphs = [glyph(font, c) for c in CHARS]

    charsize = (WIDTH + 7) // 8 * HEIGHT
    data = bytearray(struct.pack("<IIIIIIII", 0x864AB572, 0, 32, 1, len(glyphs), charsize, HEIGHT, WIDTH))
    for image in glyphs:
        data += rows(image)
    for char in CHARS:  # unicode table: which characters each glyph stands for
        names = char + "".join(a for a, target in ALIASES.items() if target == char)
        data += names.encode() + b"\xff"
    with open(sys.argv[1], "wb") as out:
        out.write(gzip.compress(bytes(data), mtime=0))
    if len(sys.argv) > 2:
        preview(glyphs, sys.argv[2])


if __name__ == "__main__":
    main()
