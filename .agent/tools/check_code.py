#!/usr/bin/env python3
"""静态质量巡检：行数、强解包、TODO、魔法颜色、并发标注。"""
import argparse
import os
import re
import sys

SKIP_DIRS = {".git", ".agent", "DerivedData", "build", "xcuserdata"}

FORCE_UNWRAP = re.compile(r"[A-Za-z0-9_\)\]]!(?!=)")
HEX = re.compile(r"#[0-9A-Fa-f]{6}\b")
TODO = re.compile(r"\b(TODO|FIXME|HACK|XXX)\b")
TRY_BANG = re.compile(r"\btry!")
FATAL = re.compile(r"\bfatalError\s*\(")
AS_BANG = re.compile(r"\bas!\s")
UNCHECKED = re.compile(r"@unchecked\s+Sendable")


def iter_swift(root):
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for f in filenames:
            if f.endswith(".swift"):
                yield os.path.join(dirpath, f)


def strip_comment(line):
    """去掉 // 之后的内容，避免注释里的 ! 误报。"""
    idx = line.find("//")
    return line if idx < 0 else line[:idx]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("root", nargs="?", default=".")
    ap.add_argument("--max-lines", type=int, default=300)
    args = ap.parse_args()

    files = sorted(iter_swift(args.root))
    if not files:
        print("no swift files found under", args.root)
        return 1

    total_lines = 0
    big = []
    findings = {k: [] for k in ("unwrap", "hex", "todo", "try!", "fatal", "as!", "unchecked")}
    for path in files:
        rel = os.path.relpath(path, args.root)
        try:
            text = open(path, encoding="utf-8").read()
        except OSError as exc:
            print("cannot read", rel, exc)
            continue
        lines = text.splitlines()
        total_lines += len(lines)
        if len(lines) > args.max_lines:
            big.append((rel, len(lines)))
        for i, raw in enumerate(lines, 1):
            line = strip_comment(raw)
            if FORCE_UNWRAP.search(line):
                findings["unwrap"].append(f"{rel}:{i}: {raw.strip()[:120]}")
            if HEX.search(line):
                findings["hex"].append(f"{rel}:{i}: {raw.strip()[:120]}")
            if TODO.search(line):
                findings["todo"].append(f"{rel}:{i}: {raw.strip()[:120]}")
            if TRY_BANG.search(line):
                findings["try!"].append(f"{rel}:{i}: {raw.strip()[:120]}")
            if FATAL.search(line):
                findings["fatal"].append(f"{rel}:{i}: {raw.strip()[:120]}")
            if AS_BANG.search(line):
                findings["as!"].append(f"{rel}:{i}: {raw.strip()[:120]}")
            if UNCHECKED.search(line):
                findings["unchecked"].append(f"{rel}:{i}: {raw.strip()[:120]}")

    print(f"files: {len(files)}  lines: {total_lines}")
    print(f"files over {args.max_lines} lines: {len(big)}")
    for rel, n in big:
        print(f"  BIG  {rel}  ({n} lines)")

    labels = {
        "unwrap": "force unwrap (!)",
        "hex": "hex color literal",
        "todo": "TODO/FIXME",
        "try!": "try!",
        "fatal": "fatalError",
        "as!": "as!",
        "unchecked": "@unchecked Sendable",
    }
    for key, label in labels.items():
        items = findings[key]
        print(f"{label}: {len(items)}")
        for item in items[:8]:
            print("  " + item)
        if len(items) > 8:
            print(f"  ... +{len(items) - 8} more")
    return 0


if __name__ == "__main__":
    sys.exit(main())
