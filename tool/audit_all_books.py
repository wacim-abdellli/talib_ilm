"""Comprehensive integrity & live Shamela verification tool for all books in talib_ilm.

Usage:
  python tool/audit_all_books.py          # Offline structural + local text quality audit
  python tool/audit_all_books.py --live   # Also verify every book live on shamela.ws/book/<id>/1
"""

from __future__ import annotations

import argparse
import glob
import json
import re
import sys
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path

EXPECTED_CATEGORY_BY_FILE = {
    "aqidah_catalog.dart": {1},
    "hadith_catalog.dart": {6, 10},
    "tafsir_catalog.dart": {3},
    "fiqh_hanbali_shafii_catalog.dart": {17, 16},
    "fiqh_maliki_hanafi_catalog.dart": {15, 14},
    "usul_catalog.dart": {11},
    "arabic_catalog.dart": {31},
    "seerah_tarikh_catalog.dart": {24},
    "raqaeq_adab_catalog.dart": {23},
}

HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
        "AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
    ),
    "Accept": "text/html,application/xhtml+xml",
    "Accept-Language": "ar,en;q=0.9",
}


def norm_ar(s: str) -> str:
    s = re.sub(r"<[^>]+>", " ", s)
    s = re.sub(r"[\u064B-\u065F\u0670\u0640]", "", s)
    s = re.sub(r"[أإآٱ]", "ا", s).replace("ى", "ي").replace("ة", "ه")
    s = re.sub(r"[^\w\s\u0621-\u064A]", " ", s)
    return re.sub(r"\s+", " ", s).strip().lower()


def load_turath_catalog_books() -> list[dict]:
    books = []
    for fpath in sorted(EXPECTED_CATEGORY_BY_FILE):
        full = Path("lib/features/ilm/data/catalogs") / fpath
        txt = full.read_text(encoding="utf-8")
        for m in re.finditer(r"ShamelaBook\s*\((.*?)\)\s*,", txt, re.S):
            blk = m.group(1)
            bid = int(re.search(r"id:\s*(\d+)", blk).group(1))
            title = re.search(r"title:\s*'([^']*)'", blk).group(1)
            author = re.search(r"author:\s*'([^']*)'", blk).group(1)
            cat_id = int(re.search(r"categoryId:\s*(\d+)", blk).group(1))
            total_pages = int(re.search(r"totalPages:\s*(\d+)", blk).group(1))
            pid_m = re.search(r"parentBookId:\s*(\d+)", blk)
            books.append(
                {
                    "id": bid,
                    "title": title,
                    "author": author,
                    "categoryId": cat_id,
                    "totalPages": total_pages,
                    "parentBookId": int(pid_m.group(1)) if pid_m else None,
                    "file": fpath,
                }
            )
    return books


def load_mutun_digital_entries() -> list[dict]:
    txt = Path("lib/features/ilm/data/catalogs/mutun_digital_catalog.dart").read_text(
        encoding="utf-8"
    )
    entries = []
    for m in re.finditer(r"'(bk_[^']+)':\s*MutunDigitalEntry\((.*?)\n\s*\),", txt, re.S):
        blk = m.group(2)
        entries.append(
            {
                "id": m.group(1),
                "shamelaId": int(re.search(r"shamelaId:\s*(\d+)", blk).group(1)),
                "title": re.search(r"title:\s*'([^']+)'", blk).group(1),
                "totalPages": int(re.search(r"totalPages:\s*(\d+)", blk).group(1)),
            }
        )
    return entries


def check_live_shamela(book_id: int, expected_title: str) -> tuple[bool, str]:
    url = f"https://shamela.ws/book/{book_id}/1"
    req = urllib.request.Request(url, headers=HEADERS)
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            if resp.getcode() != 200:
                return False, f"HTTP {resp.getcode()}"
            html = resp.read(250000).decode("utf-8", errors="replace")
    except Exception as exc:
        return False, f"ERR {exc}"

    m_h1 = re.search(r"<h1[^>]*>(.*?)</h1>", html, re.S | re.I)
    web_title = re.sub(r"<[^>]+>", "", m_h1.group(1)).strip() if m_h1 else ""
    m_nass = re.search(
        r'<div[^>]*class=["\'][^"\']*\bnass\b[^"\']*["\'][^>]*>(.*?)</div>',
        html,
        re.S | re.I,
    )
    nass_txt = re.sub(r"<[^>]+>", "", m_nass.group(1)).strip() if m_nass else ""
    if len(nass_txt) < 15:
        return False, f"EMPTY nass (len={len(nass_txt)}) on '{web_title}'"

    nc = norm_ar(expected_title)
    nw = norm_ar(web_title)
    stop = {"كتاب", "شرح", "متن", "في", "من", "علي", "الي", "عن", "بن", "ابن", "للامام"}
    cw = [w for w in nc.split() if len(w) > 2 and w not in stop]
    ww = {w for w in nw.split() if len(w) > 2 and w not in stop}
    hits = sum(1 for w in cw if w in ww or w in nw)
    ratio = hits / len(cw) if cw else 1.0
    if not (nc in nw or (nw in nc and len(nw) > 3) or ratio >= 0.3 or hits >= 1):
        return False, f"TITLE_MISMATCH cat='{expected_title}' vs web='{web_title}'"

    return True, web_title


def audit_minhaj_json() -> list[str]:
    errs = []
    p = Path("assets/data/minhaj_al_muslim.json")
    if not p.exists():
        return ["assets/data/minhaj_al_muslim.json is missing"]
    raw = p.read_text(encoding="utf-8")
    if "the text on this page is estimated" in raw.lower():
        errs.append("minhaj_al_muslim.json still contains ABBYY OCR accuracy warning")
    data = json.loads(raw)
    pages = data.get("pages") or []
    chapters = data.get("chapters") or []
    if data.get("totalPages") != len(pages) or len(pages) < 400:
        errs.append(f"minhaj_al_muslim.json page count mismatch: totalPages={data.get('totalPages')} pages={len(pages)}")
    empty = [pg["pageNumber"] for pg in pages if not (pg.get("content") or "").strip()]
    if empty:
        errs.append(f"minhaj_al_muslim.json has {len(empty)} empty pages: {empty[:10]}")
    if len(chapters) < 20:
        errs.append(f"minhaj_al_muslim.json has too few TOC chapters: {len(chapters)}")
    return errs


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--live", action="store_true", help="Verify all books against shamela.ws")
    args = parser.parse_args()

    errors: list[str] = []
    books = load_turath_catalog_books()
    ids = [b["id"] for b in books]
    if len(ids) != len(set(ids)):
        dups = sorted({x for x in ids if ids.count(x) > 1})
        errors.append(f"Duplicate Turath book IDs: {dups}")

    all_id_set = set(ids)
    for b in books:
        allowed_cats = EXPECTED_CATEGORY_BY_FILE[b["file"]]
        if b["categoryId"] not in allowed_cats:
            errors.append(f"Book {b['id']} ({b['file']}) invalid categoryId={b['categoryId']} (expected {allowed_cats})")
        if b["totalPages"] <= 0:
            errors.append(f"Book {b['id']} non-positive totalPages={b['totalPages']}")
        if b["parentBookId"] is not None and b["parentBookId"] not in all_id_set:
            errors.append(f"Book {b['id']} orphan parentBookId={b['parentBookId']}")

    errors.extend(audit_minhaj_json())

    # Scan bundled mutun & JSON assets for OCR/encoding glitches
    for jf in sorted(glob.glob("assets/data/*.json")):
        txt = Path(jf).read_text(encoding="utf-8")
        if "the text on this page is estimated" in txt.lower():
            errors.append(f"OCR banner found in {jf}")
    for tf in sorted(glob.glob("lib/features/ilm/data/catalogs/texts/*.dart")):
        txt = Path(tf).read_text(encoding="utf-8")
        if "the text on this page" in txt.lower() or "\ufffd" in txt:
            errors.append(f"Corrupted character/OCR artifact in {tf}")

    mutun = load_mutun_digital_entries()

    print(f"Offline checks: {len(books)} Turath books, {len(mutun)} Mutun entries.")

    if args.live:
        shamela_books = [b for b in books if b["id"] != 50001]
        print(f"Live verifying {len(shamela_books)} Turath + {len(mutun)} Mutun books on shamela.ws...")
        with ThreadPoolExecutor(max_workers=10) as ex:
            fut_map = {
                ex.submit(check_live_shamela, b["id"], b["title"]): ("Turath", b["id"], b["title"])
                for b in shamela_books
            }
            for m in mutun:
                fut_map[ex.submit(check_live_shamela, m["shamelaId"], m["title"])] = (
                    "Mutun",
                    m["shamelaId"],
                    m["title"],
                )
            for fut in as_completed(fut_map):
                kind, bid, title = fut_map[fut]
                ok, info = fut.result()
                if not ok:
                    errors.append(f"[{kind}] ID={bid} ({title}): {info}")

    if errors:
        print(f"\nFAILED ({len(errors)} issues):")
        for e in errors:
            print("  -", e)
        return 1

    print("\nALL BOOKS AUDIT PASSED: 0 errors!")
    return 0


if __name__ == "__main__":
    sys.exit(main())
