#!/usr/bin/env python3
"""Pack the public-domain KJV, WEB, and ASV into zlib JSON resources.

Downloads the USFM zips from eBible.org, keeps the Protestant 66-book canon,
strips Strong's numbers, footnotes, and cross-references, and writes
Sources/BibleText/Resources/{kjv,web,asv}.zlib.

The verse text is not modified beyond removing that markup and collapsing
whitespace. Nothing in this script is copied from another presentation app.
"""

import json
import re
import sys
import urllib.request
import zipfile
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "Sources" / "BibleText" / "Resources"

SOURCES = [
    {
        "id": "kjv",
        "name": "King James Version",
        "abbreviation": "KJV",
        "url": "https://ebible.org/Scriptures/eng-kjv_usfm.zip",
        "edition": "1769 standardized text (eBible.org eng-kjv). Apocrypha files in the zip are skipped.",
    },
    {
        "id": "web",
        "name": "World English Bible",
        "abbreviation": "WEB",
        "url": "https://ebible.org/Scriptures/engwebp_usfm.zip",
        "edition": "2020 stable text, 66-book protocanon (eBible.org engwebp).",
    },
    {
        "id": "asv",
        "name": "American Standard Version",
        "abbreviation": "ASV",
        "url": "https://ebible.org/Scriptures/eng-asv_usfm.zip",
        "edition": "1901 text (eBible.org eng-asv).",
    },
]

BOOKS = [
    ("GEN", "Genesis"),
    ("EXO", "Exodus"),
    ("LEV", "Leviticus"),
    ("NUM", "Numbers"),
    ("DEU", "Deuteronomy"),
    ("JOS", "Joshua"),
    ("JDG", "Judges"),
    ("RUT", "Ruth"),
    ("1SA", "1 Samuel"),
    ("2SA", "2 Samuel"),
    ("1KI", "1 Kings"),
    ("2KI", "2 Kings"),
    ("1CH", "1 Chronicles"),
    ("2CH", "2 Chronicles"),
    ("EZR", "Ezra"),
    ("NEH", "Nehemiah"),
    ("EST", "Esther"),
    ("JOB", "Job"),
    ("PSA", "Psalms"),
    ("PRO", "Proverbs"),
    ("ECC", "Ecclesiastes"),
    ("SNG", "Song of Solomon"),
    ("ISA", "Isaiah"),
    ("JER", "Jeremiah"),
    ("LAM", "Lamentations"),
    ("EZK", "Ezekiel"),
    ("DAN", "Daniel"),
    ("HOS", "Hosea"),
    ("JOL", "Joel"),
    ("AMO", "Amos"),
    ("OBA", "Obadiah"),
    ("JON", "Jonah"),
    ("MIC", "Micah"),
    ("NAM", "Nahum"),
    ("HAB", "Habakkuk"),
    ("ZEP", "Zephaniah"),
    ("HAG", "Haggai"),
    ("ZEC", "Zechariah"),
    ("MAL", "Malachi"),
    ("MAT", "Matthew"),
    ("MRK", "Mark"),
    ("LUK", "Luke"),
    ("JHN", "John"),
    ("ACT", "Acts"),
    ("ROM", "Romans"),
    ("1CO", "1 Corinthians"),
    ("2CO", "2 Corinthians"),
    ("GAL", "Galatians"),
    ("EPH", "Ephesians"),
    ("PHP", "Philippians"),
    ("COL", "Colossians"),
    ("1TH", "1 Thessalonians"),
    ("2TH", "2 Thessalonians"),
    ("1TI", "1 Timothy"),
    ("2TI", "2 Timothy"),
    ("TIT", "Titus"),
    ("PHM", "Philemon"),
    ("HEB", "Hebrews"),
    ("JAS", "James"),
    ("1PE", "1 Peter"),
    ("2PE", "2 Peter"),
    ("1JN", "1 John"),
    ("2JN", "2 John"),
    ("3JN", "3 John"),
    ("JUD", "Jude"),
    ("REV", "Revelation"),
]

FOOTNOTE = re.compile(r"\\f .*?\\f\*", re.S)
ENDNOTE = re.compile(r"\\fe .*?\\fe\*", re.S)
XREF = re.compile(r"\\x .*?\\x\*", re.S)
WORD = re.compile(r"\\([+]?)w\s+([^|\\]+?)\|strong=\"[^\"]*\"\\\1w\*")
WORD_PLAIN = re.compile(r"\\([+]?)w\s+([^\\]+?)\\\1w\*")
ADD = re.compile(r"\\([+]?)add\s*(.*?)\\\1add\*", re.S)
ND = re.compile(r"\\nd\s*(.*?)\\nd\*", re.S)
QS = re.compile(r"\\([+]?)qs\s*(.*?)\\\1qs\*", re.S)
MARKER = re.compile(r"\\[+]?[A-Za-z0-9]+\*?")


def download(url: str, dest: Path) -> None:
    if dest.exists() and dest.stat().st_size > 1000:
        return
    dest.parent.mkdir(parents=True, exist_ok=True)
    request = urllib.request.Request(url, headers={"User-Agent": "presentation-app-bible-pack"})
    with urllib.request.urlopen(request, timeout=120) as response:
        dest.write_bytes(response.read())


def plain_verse(chunk: str) -> str:
    text = FOOTNOTE.sub("", chunk)
    text = ENDNOTE.sub("", text)
    text = XREF.sub("", text)
    previous = None
    while previous != text:
        previous = text
        text = WORD.sub(r"\2", text)
        text = WORD_PLAIN.sub(r"\2", text)
        text = ADD.sub(r"\2", text)
        text = ND.sub(r"\1", text)
        text = QS.sub(r"\2", text)
    text = MARKER.sub("", text)
    text = text.replace("¶", " ")
    text = text.replace("\u00a0", " ")
    text = re.sub(r"\s+", " ", text).strip()
    return text


def book_id(usfm: str) -> str:
    for line in usfm.splitlines():
        if line.startswith("\\id "):
            return line.split()[1].upper()
    return ""


def parse_usfm(usfm: str) -> list[list[str]]:
    cleaned = FOOTNOTE.sub("", usfm)
    cleaned = ENDNOTE.sub("", cleaned)
    cleaned = XREF.sub("", cleaned)
    chapters: list[list[str]] = []
    parts = re.split(r"\\c\s+(\d+)\s*", cleaned)
    # parts[0] is front matter. Then number, body, number, body...
    for index in range(1, len(parts), 2):
        body = parts[index + 1]
        verses: dict[int, str] = {}
        bits = re.split(r"\\v\s+(\d+)\s*", body)
        for verse_index in range(1, len(bits), 2):
            number = int(bits[verse_index])
            text = plain_verse(bits[verse_index + 1])
            if number > 0 and text:
                verses[number] = text
        if not verses:
            chapters.append([])
            continue
        last = max(verses)
        chapters.append([verses.get(number, "") for number in range(1, last + 1)])
    return chapters


def load_translation(source: dict, cache: Path) -> dict:
    zip_path = cache / f"{source['id']}.zip"
    download(source["url"], zip_path)
    found: dict[str, list[list[str]]] = {}
    with zipfile.ZipFile(zip_path) as archive:
        for name in archive.namelist():
            if not name.endswith(".usfm"):
                continue
            usfm = archive.read(name).decode("utf-8-sig")
            ident = book_id(usfm)
            if ident:
                found[ident] = parse_usfm(usfm)
    missing = [code for code, _ in BOOKS if code not in found]
    if missing:
        raise SystemExit(f"{source['id']} is missing books: {', '.join(missing)}")
    books = [{"n": name, "c": found[code]} for code, name in BOOKS]
    return {
        "id": source["id"],
        "name": source["name"],
        "abbreviation": source["abbreviation"],
        "books": books,
    }


def verse(payload: dict, book: str, chapter: int, number: int) -> str:
    for item in payload["books"]:
        if item["n"] == book:
            return item["c"][chapter - 1][number - 1]
    raise KeyError(book)


def main() -> None:
    cache = Path("/tmp/bibles/pack-cache")
    cache.mkdir(parents=True, exist_ok=True)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    total = 0
    for source in SOURCES:
        payload = load_translation(source, cache)
        raw = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
        packed = zlib.compress(raw, 9)
        dest = OUT_DIR / f"{source['id']}.zlib"
        dest.write_bytes(packed)
        total += len(packed)
        count = sum(1 for book in payload["books"] for chapter in book["c"] for text in chapter if text)
        empties = sum(1 for book in payload["books"] for chapter in book["c"] for text in chapter if not text)
        print(f"{source['abbreviation']}: {count} verses, {empties} empty slots, json {len(raw)} bytes, zlib {len(packed)} bytes")
        print("  John 3:16:", verse(payload, "John", 3, 16))
        print("  Psalms 23:1:", verse(payload, "Psalms", 23, 1))
        print("  Genesis 1:1:", verse(payload, "Genesis", 1, 1))
        leaked = raw.decode("utf-8").count("\\")
        if leaked:
            raise SystemExit(f"{source['id']} still contains {leaked} backslashes")
        if "strong=" in raw.decode("utf-8"):
            raise SystemExit(f"{source['id']} still contains Strong's markup")
    print(f"total zlib bytes: {total}")


if __name__ == "__main__":
    sys.exit(main())
