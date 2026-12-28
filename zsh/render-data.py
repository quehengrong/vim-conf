#!/usr/bin/env python3
"""Bounded JSON formatting and CSV tables for terminal previews."""
import csv
from itertools import islice
import json
import os
from pathlib import Path
import sys
import unicodedata


def width(text):
    return sum(0 if unicodedata.combining(c) else
               2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in text)


def clean(text):
    text = text.replace("\r\n", "\n").replace("\r", "\n").replace("\n", " ↵ ").replace("\t", " ")
    return "".join(c for c in text if not unicodedata.category(c).startswith("C"))


def fit(text, limit):
    if width(text) <= limit:
        return text + " " * (limit - width(text))
    result = ""
    for char in text:
        if width(result + char) > limit - 1:
            break
        result += char
    return result + "…" + " " * (limit - width(result) - 1)


def render_csv(path):
    with path.open("rb") as stream:
        encoding = "utf-16" if stream.read(2) in (b"\xff\xfe", b"\xfe\xff") else "utf-8-sig"
    with path.open(encoding=encoding, errors="replace", newline="") as stream:
        sample = stream.read(8192)
        stream.seek(0)
        try:
            dialect = csv.Sniffer().sniff(sample, delimiters=",;\t|")
        except csv.Error:
            dialect = csv.excel_tab if path.suffix.lower() == ".tsv" else csv.excel
        rows = list(islice(csv.reader(stream, dialect), 52))
    if not rows:
        print("Empty CSV file")
        return
    truncated = len(rows) > 51
    rows = rows[:51]  # header plus at most 50 data rows
    columns = min(200, max(20, int(os.environ.get("FZF_PREVIEW_COLUMNS", "80"))))
    total_fields = max(map(len, rows))
    count = min(total_fields, 10, max(1, (columns + 3) // 7))
    if not count:
        print("Empty CSV records")
        return
    cells = [[clean(row[i]) if i < len(row) else "" for i in range(count)] for row in rows]
    widths = [max(4, min(30, max(width(row[i]) for row in cells))) for i in range(count)]
    while sum(widths) + 3 * (count - 1) > columns and max(widths) > 4:
        index = widths.index(max(widths))
        widths[index] -= 1
    print(" | ".join(fit(value, size) for value, size in zip(cells[0], widths)))
    print("-+-".join("-" * size for size in widths))
    for row in cells[1:]:
        print(" | ".join(fit(value, size) for value, size in zip(row, widths)))
    if truncated:
        print("… showing the first 50 data rows")
    if count < total_fields:
        print(f"… showing {count} of {total_fields} columns")


def render_json(path):
    if path.stat().st_size > 2 * 1024 * 1024:
        raise ValueError("JSON exceeds the 2 MiB formatting limit")
    with path.open(encoding="utf-8-sig") as stream:
        value = json.load(stream)
    lines = json.dumps(value, ensure_ascii=False, indent=2).splitlines()
    print("\n".join(lines[:200]))
    if len(lines) > 200:
        print("… showing the first 200 formatted lines")


if __name__ == "__main__":
    try:
        if len(sys.argv) != 3 or sys.argv[1] not in ("json", "csv"):
            raise ValueError("Usage: render-data.py {json|csv} FILE")
        {"json": render_json, "csv": render_csv}[sys.argv[1]](Path(sys.argv[2]))
    except (OSError, ValueError, csv.Error, RecursionError) as error:
        print(f"Structured preview unavailable: {error}", file=sys.stderr)
        sys.exit(1)
