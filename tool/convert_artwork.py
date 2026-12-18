#!/usr/bin/env python3
"""Converts approved master PNGs to production WebP (PRD VI-11).

Usage: python3 -I tool/convert_artwork.py <master.png> <out.webp> [quality]

Native resolution only: no resizing, cropping or upscaling (W4-R2 decision).
Default quality 90 (initial production candidate). Requires Pillow.
Prints the output size and SHA-256 for the provenance record.
"""
import hashlib
import os
import sys

from PIL import Image


def main() -> int:
    if len(sys.argv) not in (3, 4):
        print(__doc__)
        return 2
    src, out = sys.argv[1], sys.argv[2]
    quality = int(sys.argv[3]) if len(sys.argv) == 4 else 90
    im = Image.open(src)
    if im.width != im.height:
        print(f'error: {src} is not square ({im.width}x{im.height})')
        return 1
    im.convert('RGB').save(out, 'WEBP', quality=quality, method=6)
    data = open(out, 'rb').read()
    print(f'{out}\t{im.width}x{im.height}\tq{quality}\t{len(data)} bytes\t'
          f'sha256 {hashlib.sha256(data).hexdigest()}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
