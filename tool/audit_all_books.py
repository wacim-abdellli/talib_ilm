"""Comprehensive integrity & live Shamela verification tool for all books in talib_ilm.

Usage:
  python tool/audit_all_books.py          # Offline structural + metadata + ratings + Minhaj text audit
  python tool/audit_all_books.py --live   # Also verify first, middle & last page live on shamela.ws
"""

from __future__ import annotations

import argparse
import glob
import json
import re
import ssl
import sys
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

SSL_CTX = ssl.create_default_context()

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


def extract_nass_text(html: str) -> str:
    """Balanced nested-<div> extraction matching ShamelaHtmlParser."""
    m = re.search(r'<div[^>]*class=["\'][^"\']*\bnass\b[^"\']*["\'][^>]*>', html, re.I)
    if not m:
        return ""
    depth = 1
    pos = m.end()
    tag_re = re.compile(r"<(/?)div\b", re.I)
    while pos < len(html) and depth > 0:
        nxt = tag_re.search(html, pos)
        if not nxt:
            break
        pos = nxt.end()
        depth += -1 if nxt.group(1) else 1
    inner = html[m.end() : pos]
    return re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", inner)).strip()


def load_turath_catalog_books() -> list[dict]:
    books = []
    for fpath in sorted(EXPECTED_CATEGORY_BY_FILE):
        full = Path("lib/features/ilm/data/catalogs") / fpath
        txt = full.read_text(encoding="utf-8")
        for m in re.finditer(r"ShamelaBook\s*\((.*?)\n\s*\)", txt, re.S):
            blk = m.group(1)
            bid = int(re.search(r"\bid:\s*(\d+)", blk).group(1))
            title = re.search(r"\btitle:\s*'([^']*)'", blk).group(1)
            author = re.search(r"\bauthor:\s*'([^']*)'", blk).group(1)
            death_m = re.search(r"\bauthorDeath:\s*'([^']*)'", blk)
            cat_m = re.search(r"\bcategory:\s*'([^']*)'", blk)
            desc_m = re.search(r"\bdescription:\s*'([^']*)'", blk)
            cat_id = int(re.search(r"\bcategoryId:\s*(\d+)", blk).group(1))
            total_pages = int(re.search(r"\btotalPages:\s*(\d+)", blk).group(1))
            lvl_m = re.search(r"\blevel:\s*(\d+)", blk)
            pid_m = re.search(r"\bparentBookId:\s*(\d+)", blk)
            books.append(
                {
                    "id": bid,
                    "title": title,
                    "author": author,
                    "authorDeath": death_m.group(1) if death_m else "",
                    "category": cat_m.group(1) if cat_m else "",
                    "description": desc_m.group(1) if desc_m else "",
                    "categoryId": cat_id,
                    "totalPages": total_pages,
                    "level": int(lvl_m.group(1)) if lvl_m else 0,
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
        sp_m = re.search(r"\bstartPage:\s*(\d+)", blk)
        entries.append(
            {
                "id": m.group(1),
                "shamelaId": int(re.search(r"\bshamelaId:\s*(\d+)", blk).group(1)),
                "title": re.search(r"\btitle:\s*'([^']+)'", blk).group(1),
                "startPage": int(sp_m.group(1)) if sp_m else 1,
                "totalPages": int(re.search(r"\btotalPages:\s*(\d+)", blk).group(1)),
            }
        )
    return entries


def audit_curated_fihris(
    turath_pages: dict[int, int], mutun_pages: dict[int, int]
) -> list[str]:
    errs = []
    fpath = Path("lib/features/ilm/data/catalogs/shamela_curated_fihris_catalog.dart")
    txt = fpath.read_text(encoding="utf-8")
    for m in re.finditer(r"(\d+)\s*:\s*(?:const\s+)?\[(.*?)\],", txt, re.S):
        bid = int(m.group(1))
        pages = [int(x) for x in re.findall(r"pageNumber:\s*(\d+)", m.group(2))]
        if not pages:
            errs.append(f"Curated fihris book {bid} has 0 chapters")
            continue
        if bid not in turath_pages and bid not in mutun_pages:
            errs.append(f"Curated fihris orphan bookId={bid} not in Turath or Mutun")
            continue
        allowed_max = max(turath_pages.get(bid, 0), mutun_pages.get(bid, 0))
        if max(pages) > allowed_max:
            errs.append(
                f"Curated fihris book {bid} chapter page {max(pages)} > totalPages {allowed_max}"
            )
    return errs


def audit_audio_refs(turath_ids: set[int]) -> list[str]:
    errs = []
    for af in sorted(glob.glob("lib/features/ilm/data/catalogs/audio/*audio*.dart")):
        txt = Path(af).read_text(encoding="utf-8")
        for m in re.finditer(r"'shamela_(\d+)'", txt):
            bid = int(m.group(1))
            if bid not in turath_ids:
                errs.append(f"Audio catalog {Path(af).name} references unknown shamela_{bid}")
        if Path(af).name == "turath_books_audio_entries.dart":
            m_alias = re.search(r"shamelaToSyllabusAliases\s*=\s*\{(.*?)\};", txt, re.S)
            if m_alias:
                for bid_s in re.findall(r"\b(\d+)\s*:", m_alias.group(1)):
                    if int(bid_s) not in turath_ids:
                        errs.append(
                            f"shamelaToSyllabusAliases references unknown shamela ID {bid_s}"
                        )
    return errs


def _fetch_page_html(book_id: int, page: int) -> tuple[int, str]:
    url = f"https://shamela.ws/book/{book_id}/{page}"
    req = urllib.request.Request(url, headers=HEADERS)
    try:
        with urllib.request.urlopen(req, timeout=20, context=SSL_CTX) as resp:
            return resp.getcode(), resp.read(350000).decode("utf-8", errors="replace")
    except urllib.error.HTTPError as e:
        return e.code, ""
    except Exception:
        return -1, ""


def check_live_shamela_multipage(
    book_id: int,
    expected_title: str,
    start_page: int,
    total_pages: int,
) -> tuple[bool, str]:
    # 1. Start page + title check
    st, html = _fetch_page_html(book_id, start_page)
    if st != 200:
        return False, f"start p{start_page}: HTTP {st}"

    m_h1 = re.search(r"<h1[^>]*>(.*?)</h1>", html, re.S | re.I)
    web_title = re.sub(r"<[^>]+>", "", m_h1.group(1)).strip() if m_h1 else ""
    nass_txt = extract_nass_text(html)
    if len(nass_txt) < 15:
        return False, f"start p{start_page}: EMPTY nass (len={len(nass_txt)}) on '{web_title}'"

    nc = norm_ar(expected_title)
    nw = norm_ar(web_title)
    stop = {"كتاب", "شرح", "متن", "في", "من", "علي", "الي", "عن", "بن", "ابن", "للامام"}
    cw = [w for w in nc.split() if len(w) > 2 and w not in stop]
    ww = {w for w in nw.split() if len(w) > 2 and w not in stop}
    hits = sum(1 for w in cw if w in ww or w in nw)
    ratio = hits / len(cw) if cw else 1.0
    if not (nc in nw or (nw in nc and len(nw) > 3) or ratio >= 0.3 or hits >= 1):
        return False, f"TITLE_MISMATCH cat='{expected_title}' vs web='{web_title}'"

    # 2. Middle page + last page checks
    mid_page = (start_page + total_pages) // 2
    pages_to_verify = []
    if mid_page not in (start_page, total_pages):
        pages_to_verify.append(("mid", mid_page))
    if total_pages > start_page:
        pages_to_verify.append(("last", total_pages))

    for tag, pg in pages_to_verify:
        p_st, p_html = _fetch_page_html(book_id, pg)
        if p_st != 200:
            return False, f"{tag} p{pg}: HTTP {p_st}"
        p_nass = extract_nass_text(p_html)
        if len(p_nass) < 15:
            return False, f"{tag} p{pg}: EMPTY nass (len={len(p_nass)}) on '{web_title}'"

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
    if data.get("totalPages") != len(pages) or len(pages) != 439:
        errs.append(
            f"minhaj_al_muslim.json page count mismatch: totalPages={data.get('totalPages')} pages={len(pages)}"
        )
    empty = [pg["pageNumber"] for pg in pages if not (pg.get("content") or "").strip()]
    if empty:
        errs.append(f"minhaj_al_muslim.json has {len(empty)} empty pages: {empty[:10]}")
    short = [pg["pageNumber"] for pg in pages if len((pg.get("content") or "").strip()) < 100]
    if short:
        errs.append(f"minhaj_al_muslim.json has {len(short)} short(<100) pages: {short[:10]}")
    for marker in ("ممم", "سسس", "قارئ آلي", "لم أحول"):
        bad_pgs = [pg["pageNumber"] for pg in pages if marker in (pg.get("content") or "")]
        if bad_pgs:
            errs.append(f"minhaj_al_muslim.json contains {marker!r} on pages {bad_pgs[:10]}")
    latin_pgs = [
        pg["pageNumber"]
        for pg in pages
        if re.search(r"[A-Za-z]{3,}", pg.get("content") or "")
    ]
    if latin_pgs:
        errs.append(f"minhaj_al_muslim.json contains Latin words on pages {latin_pgs[:10]}")
    if len(chapters) < 20:
        errs.append(f"minhaj_al_muslim.json has too few TOC chapters: {len(chapters)}")
    ch_pages = [c["pageNumber"] for c in chapters]
    if ch_pages != sorted(ch_pages) or len(ch_pages) != len(set(ch_pages)):
        errs.append("minhaj_al_muslim.json chapters are not strictly ascending")
    return errs


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--live",
        action="store_true",
        help="Verify first, middle & last pages live on shamela.ws",
    )
    args = parser.parse_args()

    errors: list[str] = []
    books = load_turath_catalog_books()
    ids = [b["id"] for b in books]
    if len(ids) != len(set(ids)):
        dups = sorted({x for x in ids if ids.count(x) > 1})
        errors.append(f"Duplicate Turath book IDs: {dups}")

    all_id_set = set(ids)
    turath_pages: dict[int, int] = {}
    for b in books:
        turath_pages[b["id"]] = b["totalPages"]
        allowed_cats = EXPECTED_CATEGORY_BY_FILE[b["file"]]
        if b["categoryId"] not in allowed_cats:
            errors.append(
                f"Book {b['id']} ({b['file']}) invalid categoryId={b['categoryId']} (expected {allowed_cats})"
            )
        if b["totalPages"] <= 0:
            errors.append(f"Book {b['id']} non-positive totalPages={b['totalPages']}")
        if b["level"] not in (1, 2, 3):
            errors.append(f"Book {b['id']} ({b['file']}) invalid scholarly level={b['level']}")
        for req_field in ("title", "author", "authorDeath", "category", "description"):
            if not b[req_field].strip():
                errors.append(f"Book {b['id']} ({b['file']}) missing {req_field}")
        if b["parentBookId"] is not None and b["parentBookId"] not in all_id_set:
            errors.append(f"Book {b['id']} orphan parentBookId={b['parentBookId']}")

    mutun = load_mutun_digital_entries()
    mutun_pages = {m["shamelaId"]: m["totalPages"] for m in mutun}

    errors.extend(audit_minhaj_json())
    errors.extend(audit_curated_fihris(turath_pages, mutun_pages))
    errors.extend(audit_audio_refs(all_id_set))

    # Scan bundled mutun & JSON assets for OCR/encoding glitches
    for jf in sorted(glob.glob("assets/data/*.json")):
        txt = Path(jf).read_text(encoding="utf-8")
        if "the text on this page is estimated" in txt.lower():
            errors.append(f"OCR banner found in {jf}")
    for tf in sorted(glob.glob("lib/features/ilm/data/catalogs/texts/*.dart")):
        txt = Path(tf).read_text(encoding="utf-8")
        if "the text on this page" in txt.lower() or "\ufffd" in txt:
            errors.append(f"Corrupted character/OCR artifact in {tf}")

    print(
        f"Offline checks: {len(books)} Turath books, {len(mutun)} Mutun entries, 439 Minhaj pages."
    )

    if args.live:
        shamela_books = [b for b in books if b["id"] != 50001]
        print(
            f"Live verifying first/middle/last pages for {len(shamela_books)} Turath + {len(mutun)} Mutun books on shamela.ws..."
        )
        with ThreadPoolExecutor(max_workers=12) as ex:
            fut_map = {
                ex.submit(
                    check_live_shamela_multipage, b["id"], b["title"], 1, b["totalPages"]
                ): ("Turath", b["id"], b["title"])
                for b in shamela_books
            }
            for m in mutun:
                fut_map[
                    ex.submit(
                        check_live_shamela_multipage,
                        m["shamelaId"],
                        m["title"],
                        m["startPage"],
                        m["totalPages"],
                    )
                ] = ("Mutun", m["shamelaId"], m["title"])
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
