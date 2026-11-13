#!/usr/bin/env python3
"""UI 巡检：抽样出主色 / 逐区域色值 / 与设计 Token 的最近匹配，可生成并排对比图。

用法:
  check_ui.py --shot .agent/shots/today.png [--ref mockups/shots/today.png]
"""
import argparse
import os
import sys
from collections import Counter

from PIL import Image, ImageDraw

TOKENS = {
    "bg": (0xF5, 0xF3, 0xEF),
    "card": (0xFF, 0xFF, 0xFF),
    "ink": (0x14, 0x14, 0x14),
    "muted": (0x7A, 0x75, 0x6B),
    "faint": (0xA9, 0xA3, 0x99),
    "dark": (0x16, 0x16, 0x16),
    "mint": (0xBC, 0xEB, 0xD8),
    "butter": (0xF6, 0xE6, 0xB6),
    "sky": (0xC2, 0xDF, 0xF2),
    "peach": (0xFA, 0xD8, 0xC2),
    "lilac": (0xDF, 0xD6, 0xF4),
    "rose": (0xF8, 0xD4, 0xDE),
    "success": (0x3E, 0x9E, 0x6E),
    "danger": (0xC2, 0x41, 0x2D),
}


def nearest(rgb):
    best, bestd = None, 10**9
    for name, tok in TOKENS.items():
        d = sum((a - b) ** 2 for a, b in zip(rgb, tok)) ** 0.5
        if d < bestd:
            best, bestd = name, d
    return best, bestd


def hexof(rgb):
    return "#%02X%02X%02X" % rgb[:3]


def dominant(img, k=8):
    small = img.convert("RGB").resize((160, 320))
    counts = Counter(small.getdata())
    total = sum(counts.values())
    return [(rgb, n * 100.0 / total) for rgb, n in counts.most_common(k)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--shot", required=True)
    ap.add_argument("--ref")
    ap.add_argument("--out", default=None, help="并排对比图输出路径")
    ap.add_argument("--cols", type=int, default=6)
    ap.add_argument("--rows", type=int, default=12)
    args = ap.parse_args()

    shot = Image.open(args.shot).convert("RGB")
    print(f"shot: {args.shot}  {shot.size[0]}x{shot.size[1]}")
    W, H = shot.size

    print("\n-- dominant colors --")
    for rgb, pct in dominant(shot):
        name, d = nearest(rgb)
        print(f"  {hexof(rgb)}  {pct:5.1f}%   ~= {name} (d={d:.0f})")

    print("\n-- grid sample (nearest token) --")
    for r in range(args.rows):
        y = int(H * (r + 0.5) / args.rows)
        row = []
        for c in range(args.cols):
            x = int(W * (c + 0.5) / args.cols)
            rgb = shot.getpixel((x, y))
            name, d = nearest(rgb)
            mark = name if d < 26 else f"{hexof(rgb)}"
            row.append(f"{mark:>7}")
        print(f"y={y:4d} " + " ".join(row))

    if args.ref and os.path.exists(args.ref):
        ref = Image.open(args.ref).convert("RGB")
        print(f"\nref: {args.ref}  {ref.size[0]}x{ref.size[1]}")
        print("\n-- ref dominant --")
        for rgb, pct in dominant(ref, 6):
            name, d = nearest(rgb)
            print(f"  {hexof(rgb)}  {pct:5.1f}%   ~= {name} (d={d:.0f})")

        target_h = 900
        def fit(im):
            w = int(im.size[0] * target_h / im.size[1])
            return im.resize((w, target_h))
        a, b = fit(shot), fit(ref)
        canvas = Image.new("RGB", (a.size[0] + b.size[0] + 30, target_h + 40), (240, 240, 240))
        canvas.paste(a, (0, 40))
        canvas.paste(b, (a.size[0] + 30, 40))
        d = ImageDraw.Draw(canvas)
        d.text((10, 12), "SHOT", fill=(0, 0, 0))
        d.text((a.size[0] + 40, 12), "REF", fill=(0, 0, 0))
        out = args.out or os.path.join(".agent", "shots", "compare.png")
        os.makedirs(os.path.dirname(out), exist_ok=True)
        canvas.save(out)
        print(f"\ncompare image: {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
