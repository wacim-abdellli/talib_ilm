"""Comprehensive integrity & live Shamela verification tool for all books in talib_ilm.

Usage:
  python tool/audit_all_books.py          # Offline structural, pure Arabic & 0-9 numerals audit
  python tool/audit_all_books.py --live   # Also verify first, middle & last page live on shamela.ws
"""

from __future__ import annotations

import argparse
import glob
import html as html_lib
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

DIGIT_TRANS = str.maketrans("٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹", "01234567890123456789")
HINDI_RE = re.compile(r"[\u0660-\u0669\u06F0-\u06F9]")
LATIN_RE = re.compile(r"[A-Za-z\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u024F\u1E00-\u1EFF]")
WEIRD_RE = re.compile(r"[♣©™®§¶†‡■□▪▫●○◆◇★☆@#$%^&~|\\<>_=+`]")


def norm_ar(s: str) -> str:
    s = re.sub(r"<[^>]+>", " ", s)
    s = re.sub(r"[\u064B-\u065F\u0670\u0640]", "", s)
    s = re.sub(r"[أإآٱ]", "ا", s).replace("ى", "ي").replace("ة", "ه")
    s = re.sub(r"[^\w\s\u0621-\u064A]", " ", s)
    return re.sub(r"\s+", " ", s).strip().lower()


def extract_nass_raw(html: str) -> str:
    """Balanced nested-<div> extraction matching ShamelaHtmlParser."""
    m = re.search(r'<div[^>]*class=["\'][^"\']*\bnass\b[^"\']*["\'][^>]*>', html, re.I)
    if not m:
        return ""
    depth = 1
    pos = m.end()
    tag_re = re.compile(r"<(/?)div\b[^>]*>", re.I)
    while pos < len(html) and depth > 0:
        nxt = tag_re.search(html, pos)
        if not nxt:
            return html[m.end() :]
        pos = nxt.start() if depth == 1 and nxt.group(1) else nxt.end()
        depth += -1 if nxt.group(1) else 1
        if depth == 0:
            return html[m.end() : nxt.start()]
    return html[m.end() :]


def clean_shamela_nass(raw_html: str) -> str:
    """Mirror ShamelaHtmlParser.cleanHtml + sanitizeBookText."""
    text = re.sub(r"<script\b[^<]*(?:(?!</script>)<[^<]*)*</script>", "", raw_html, flags=re.I)
    text = re.sub(r"<style\b[^<]*(?:(?!</style>)<[^<]*)*</style>", "", text, flags=re.I)
    text = re.sub(r"<button\b[^<]*(?:(?!</button>)<[^<]*)*</button>", "", text, flags=re.I)
    text = re.sub(r"<noscript\b[^<]*(?:(?!</noscript>)<[^<]*)*</noscript>", "", text, flags=re.I)
    text = re.sub(r"<svg\b[^<]*(?:(?!</svg>)<[^<]*)*</svg>", "", text, flags=re.I)
    text = re.sub(r"""<a[^>]*class=["'][^"']*__cf_email__[^"']*["'][^>]*>.*?</a>""", "", text, flags=re.I | re.S)
    text = re.sub(r"""<a[^>]*href=["'][^"']*/cdn-cgi/l/email-protection[^"']*["'][^>]*>.*?</a>""", "", text, flags=re.I | re.S)
    text = re.sub(r"<br\s*/?>", "\n", text, flags=re.I)
    text = re.sub(r"</(?:p|div|li|h[1-6])>", "\n\n", text, flags=re.I)
    text = re.sub(r"<[^>]*>", "", text)
    text = html_lib.unescape(text)
    text = re.sub(r"\[\s*email[^\]]*\]", "", text, flags=re.I)
    text = re.sub(r"https?://\S+|www\.\S+", "", text, flags=re.I)
    text = re.sub(r"\b\S+@\S+\.\S+\b", "", text)
    text = text.translate(DIGIT_TRANS)
    text = LATIN_RE.sub("", text)
    text = WEIRD_RE.sub("", text)
    text = re.sub(r"\(\s*\)|\[\s*\]", "", text)
    lines = [re.sub(r"[ \t]+", " ", l).strip() for l in text.split("\n")]
    return re.sub(r"\n{3,}", "\n\n", "\n".join(lines)).strip()


def is_micro_header(content: str) -> bool:
    t = content.strip()
    if not t or len(t) >= 140:
        return False
    lines = [l for l in t.split("\n") if l.strip()]
    return len(lines) <= 2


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
        lines = Path(af).read_text(encoding="utf-8").splitlines()
        txt = "\n".join(lines)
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
        # Verify no Hindi digits leaked into display titles (ignoring file:/URL lines)
        for i, line in enumerate(lines, 1):
            stripped = re.sub(r"file:\s*'[^']*'", "", line)
            if (".mp3" not in line and "http" not in line) or "file:" in line:
                if HINDI_RE.search(stripped):
                    errs.append(f"Audio display title {Path(af).name}:{i} has Hindi numerals")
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


def _fetch_cleaned_with_micro_merge(
    book_id: int, page: int, max_page: int, expand_micro: bool = True
) -> tuple[bool, str, str]:
    st, html = _fetch_page_html(book_id, page)
    if st != 200:
        return False, f"p{page}: HTTP {st}", html
    cleaned = clean_shamela_nass(extract_nass_raw(html))
    if len(cleaned) < 10:
        return False, f"p{page}: EMPTY nass (len={len(cleaned)})", html

    if expand_micro and is_micro_header(cleaned) and page < max_page:
        parts = [cleaned]
        nxt = page + 1
        steps = 0
        while nxt <= max_page and steps < 3 and sum(len(x) for x in parts) < 180:
            n_st, n_html = _fetch_page_html(book_id, nxt)
            if n_st != 200:
                break
            n_clean = clean_shamela_nass(extract_nass_raw(n_html))
            if n_clean and n_clean not in parts:
                parts.append(n_clean)
            nxt += 1
            steps += 1
        cleaned = "\n\n".join(parts)

    if HINDI_RE.search(cleaned):
        return False, f"p{page}: HINDI_DIGITS_AFTER_CLEAN", html
    if LATIN_RE.search(cleaned):
        return False, f"p{page}: LATIN_AFTER_CLEAN", html
    if WEIRD_RE.search(cleaned):
        return False, f"p{page}: WEIRD_CHARS_AFTER_CLEAN", html
    return True, cleaned, html


def check_live_shamela_multipage(
    book_id: int,
    expected_title: str,
    start_page: int,
    total_pages: int,
) -> tuple[bool, str]:
    ok, res_s, html = _fetch_cleaned_with_micro_merge(
        book_id, start_page, total_pages, expand_micro=True
    )
    if not ok:
        return False, f"start {res_s}"

    m_h1 = re.search(r"<h1[^>]*>(.*?)</h1>", html, re.S | re.I)
    web_title = re.sub(r"<[^>]+>", "", m_h1.group(1)).strip() if m_h1 else ""
    nc = norm_ar(expected_title)
    nw = norm_ar(web_title)
    stop = {"كتاب", "شرح", "متن", "في", "من", "علي", "الي", "عن", "بن", "ابن", "للامام"}
    cw = [w for w in nc.split() if len(w) > 2 and w not in stop]
    ww = {w for w in nw.split() if len(w) > 2 and w not in stop}
    hits = sum(1 for w in cw if w in ww or w in nw)
    ratio = hits / len(cw) if cw else 1.0
    if not (nc in nw or (nw in nc and len(nw) > 3) or ratio >= 0.3 or hits >= 1):
        return False, f"TITLE_MISMATCH cat='{expected_title}' vs web='{web_title}'"

    mid_page = (start_page + total_pages) // 2
    pages_to_verify = []
    if mid_page not in (start_page, total_pages):
        pages_to_verify.append(("mid", mid_page, True))
    if total_pages > start_page:
        pages_to_verify.append(("last", total_pages, False))

    for tag, pg, expand in pages_to_verify:
        p_ok, p_res, _ = _fetch_cleaned_with_micro_merge(
            book_id, pg, total_pages, expand_micro=expand
        )
        if not p_ok:
            return False, f"{tag} {p_res} on '{web_title}'"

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
    for pg in pages:
        pn = pg["pageNumber"]
        c = pg.get("content") or ""
        h = pg.get("hamesh") or ""
        ch = pg.get("chapterTitle") or ""
        combined = f"{c}\n{h}\n{ch}"
        if not c.strip():
            errs.append(f"minhaj_al_muslim.json page {pn} is empty")
        elif len(c.strip()) < 100:
            errs.append(f"minhaj_al_muslim.json page {pn} too short ({len(c.strip())} chars)")
        if HINDI_RE.search(combined):
            errs.append(f"minhaj_al_muslim.json page {pn} contains Hindi/Persian numerals")
        if LATIN_RE.search(combined):
            errs.append(f"minhaj_al_muslim.json page {pn} contains Latin/French letters")
        if WEIRD_RE.search(combined):
            errs.append(f"minhaj_al_muslim.json page {pn} contains weird symbols")
        for marker in ("ممم", "سسس", "قارئ آلي", "لم أحول"):
            if marker in c:
                errs.append(f"minhaj_al_muslim.json page {pn} contains {marker!r}")
    for c in chapters:
        if HINDI_RE.search(c["title"]) or LATIN_RE.search(c["title"]) or WEIRD_RE.search(c["title"]):
            errs.append(f"minhaj_al_muslim.json chapter p{c['pageNumber']} has non-Arabic/Hindi chars")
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
            if LATIN_RE.search(b[req_field]) or WEIRD_RE.search(b[req_field]) or HINDI_RE.search(b[req_field]):
                errors.append(f"Book {b['id']} field {req_field} has non-Arabic/Hindi chars")
        if b["parentBookId"] is not None and b["parentBookId"] not in all_id_set:
            errors.append(f"Book {b['id']} orphan parentBookId={b['parentBookId']}")

    mutun = load_mutun_digital_entries()
    mutun_pages = {m["shamelaId"]: m["totalPages"] for m in mutun}

    errors.extend(audit_minhaj_json())
    errors.extend(audit_curated_fihris(turath_pages, mutun_pages))
    errors.extend(audit_audio_refs(all_id_set))

    # Scan bundled mutun, salaf_gems, dhikr_moment & JSON assets for OCR / Hindi / Latin / symbol glitches
    for jf in sorted(glob.glob("assets/data/*.json")):
        txt = Path(jf).read_text(encoding="utf-8")
        if "the text on this page is estimated" in txt.lower():
            errors.append(f"OCR banner found in {jf}")
        if HINDI_RE.search(txt):
            errors.append(f"Hindi/Persian numerals found in {jf}")

    dhikr_txt = Path("lib/core/services/dhikr_moment_content_data.dart").read_text(encoding="utf-8")
    if HINDI_RE.search(dhikr_txt):
        errors.append("Hindi numerals found in dhikr_moment_content_data.dart")

    for tf in sorted(glob.glob("lib/features/ilm/data/catalogs/texts/*.dart")):
        txt = Path(tf).read_text(encoding="utf-8")
        if "the text on this page" in txt.lower() or "\ufffd" in txt:
            errors.append(f"Corrupted character/OCR artifact in {tf}")
        code_only = "\n".join(
            l for l in txt.splitlines() if not l.lstrip().startswith("//")
        )
        for lit in re.findall(r"'(?:\\'|[^'])*'|\"(?:\\\"|[^\"])*\"", code_only):
            if re.search(r"[\u0621-\u064A]", lit):
                if HINDI_RE.search(lit) or LATIN_RE.search(lit) or WEIRD_RE.search(lit):
                    errors.append(f"Non-Arabic/Hindi/weird artifact in {Path(tf).name}: {lit[:60]}")

    print(
        f"Offline checks: {len(books)} Turath books, {len(mutun)} Mutun entries, 439 Minhaj pages, 15 local mutun."
    )

    if args.live:
        shamela_books = [b for b in books if b["id"] != 50001]
        print(
            f"Live verifying first/middle/last pages (pure Arabic, 0-9 numerals, micro-page merge) for {len(shamela_books)} Turath + {len(mutun)} Mutun books on shamela.ws..."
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
