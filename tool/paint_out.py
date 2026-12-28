#!/usr/bin/env python3
"""Paints out a small rectangle of a master PNG for production (W6-P3).

Usage: python3 -I tool/paint_out.py <master.png> <out.png> <x0> <y0> <x1> <y1>

Fills the box x0 <= x < x1, y0 <= y < y1 (pixels) by harmonic diffusion
from the one-pixel ring around it: every pixel inside becomes the average of
its four neighbours, repeated a fixed number of times (ITERATIONS), then
rounded. Nothing outside the box changes. Deterministic: the same master and
box always give the same pixels. Writes a lossless RGB PNG for
tool/convert_artwork.py and never touches the master.

Used for approved, recorded retouches only, such as the stray grid label
"1" in Enchanted Forest levels 2 and 3. Requires Pillow.
"""
import hashlib
import sys

from PIL import Image

ITERATIONS = 2000


def paint_out(im: Image.Image, x0: int, y0: int, x1: int, y1: int) -> Image.Image:
    if not (0 < x0 < x1 < im.width and 0 < y0 < y1 < im.height):
        raise ValueError('the box and its one-pixel ring must lie inside the image')
    im = im.convert('RGB')
    px = im.load()
    # Working grid including the fixed ring: (x1 - x0 + 2) x (y1 - y0 + 2).
    w, h = x1 - x0 + 2, y1 - y0 + 2
    grid = [[list(map(float, px[x0 - 1 + i, y0 - 1 + j])) for i in range(w)]
            for j in range(h)]
    # Start the inside at the ring's mean colour.
    ring = [grid[j][i] for j in range(h) for i in range(w)
            if i in (0, w - 1) or j in (0, h - 1)]
    mean = [sum(c[k] for c in ring) / len(ring) for k in range(3)]
    for j in range(1, h - 1):
        for i in range(1, w - 1):
            grid[j][i] = list(mean)
    for _ in range(ITERATIONS):
        nxt = [row[:] for row in grid]
        for j in range(1, h - 1):
            for i in range(1, w - 1):
                nxt[j][i] = [(grid[j - 1][i][k] + grid[j + 1][i][k] +
                              grid[j][i - 1][k] + grid[j][i + 1][k]) / 4
                             for k in range(3)]
        grid = nxt
    out = im.copy()
    opx = out.load()
    for j in range(1, h - 1):
        for i in range(1, w - 1):
            opx[x0 - 1 + i, y0 - 1 + j] = tuple(
                int(min(255, max(0, round(v)))) for v in grid[j][i])
    return out


def main() -> int:
    if len(sys.argv) != 7:
        print(__doc__)
        return 2
    src, out = sys.argv[1], sys.argv[2]
    x0, y0, x1, y1 = (int(v) for v in sys.argv[3:7])
    paint_out(Image.open(src), x0, y0, x1, y1).save(out, 'PNG')
    data = open(out, 'rb').read()
    print(f'{out}\tbox x {x0}-{x1 - 1}, y {y0}-{y1 - 1}\t{len(data)} bytes\t'
          f'sha256 {hashlib.sha256(data).hexdigest()}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
