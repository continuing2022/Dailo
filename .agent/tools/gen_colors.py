#!/usr/bin/env python3
"""Generate the Swift color facade from Assets.xcassets color sets."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys


ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "Dailo" / "Resources" / "Assets.xcassets"
OUTPUT = ROOT / "Dailo" / "DesignSystem" / "DailoColor.swift"

COLOR_API = (
    ("bg", "dailoBg"),
    ("card", "dailoCard"),
    ("ink", "dailoInk"),
    ("muted", "dailoMuted"),
    ("faint", "dailoFaint"),
    ("line", "dailoLine"),
    ("line2", "dailoLine2"),
    ("heatmapEmpty", "dailoHeatmapEmpty"),
    ("dark", "dailoDark"),
    ("mint", "dailoMint"),
    ("butter", "dailoButter"),
    ("sky", "dailoSky"),
    ("peach", "dailoPeach"),
    ("lilac", "dailoLilac"),
    ("rose", "dailoRose"),
    ("success", "dailoSuccess"),
    ("danger", "dailoDanger"),
    ("backgroundGreenGlow", "dailoBackgroundGreenGlow"),
    ("backgroundPeachGlow", "dailoBackgroundPeachGlow"),
)


def components(name: str) -> tuple[float, float, float, float]:
    path = ASSETS / f"{name}.colorset" / "Contents.json"
    payload = json.loads(path.read_text(encoding="utf-8"))
    values = payload["colors"][0]["color"]["components"]
    return tuple(float(values[key]) for key in ("red", "green", "blue", "alpha"))


def render() -> str:
    lines = [
        "// GENERATED from Assets.xcassets by .agent/tools/gen_colors.py — 不要手改",
        "import SwiftUI",
        "",
        "extension Color {",
    ]
    for asset_name, api_name in COLOR_API:
        red, green, blue, alpha = components(asset_name)
        lines.append(
            f"    static let {api_name} = Color(.sRGB, red: {red:.6f}, "
            f"green: {green:.6f}, blue: {blue:.6f}, opacity: {alpha:.6f})"
        )
    lines.extend(
        [
            "",
            "    static func dailoTaskColor(named name: String) -> Color {",
            "        switch name {",
            '        case "mint": .dailoMint',
            '        case "butter": .dailoButter',
            '        case "sky": .dailoSky',
            '        case "peach": .dailoPeach',
            '        case "lilac": .dailoLilac',
            '        case "rose": .dailoRose',
            "        default: .dailoFaint",
            "        }",
            "    }",
            "}",
            "",
        ]
    )
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    expected = render()
    if args.check:
        current = OUTPUT.read_text(encoding="utf-8") if OUTPUT.exists() else ""
        if current != expected:
            print(f"OUT OF DATE: {OUTPUT.relative_to(ROOT)}", file=sys.stderr)
            return 1
        print(f"OK: {OUTPUT.relative_to(ROOT)}")
        return 0
    OUTPUT.write_text(expected, encoding="utf-8")
    print(f"GENERATED: {OUTPUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
