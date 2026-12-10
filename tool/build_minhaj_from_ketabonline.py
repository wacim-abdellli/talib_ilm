"""Build clean, vocalized assets/data/minhaj_al_muslim.json (bookId: 50001)
from KetabOnline verified Dar Al-Salam edition (ID: 67718).

Replaces the legacy corrupted Internet Archive ABBYY OCR dump while preserving
sequential 1..439 pagination, structured TOC chapters, and separated footnotes.
"""

from __future__ import annotations

import html
import io
import json
import re
import urllib.request
import zipfile
from pathlib import Path

SCRATCH_JSON = Path(
    r"C:/Users/pc/.gemini/antigravity/brain/0c819129-1b98-4f83-a2ed-9f524be3d71a/scratch/ketab_67718/67718.data.json"
)
OUT_JSON = Path("assets/data/minhaj_al_muslim.json")
TASHKEEL_RE = re.compile(r"[\u064B-\u065F\u0670\u0640]")


def load_source_data() -> dict:
    if SCRATCH_JSON.exists():
        return json.loads(SCRATCH_JSON.read_text(encoding="utf-8"))
    headers = {"User-Agent": "Mozilla/5.0", "Accept": "application/json"}
    meta_req = urllib.request.Request(
        "https://backend.ketabonline.com/api/v2/books/67718", headers=headers
    )
    meta = json.loads(urllib.request.urlopen(meta_req, timeout=30).read().decode("utf-8"))
    zip_url = meta["data"]["files"]["data"]["url"]
    zbytes = urllib.request.urlopen(
        urllib.request.Request(zip_url, headers=headers), timeout=60
    ).read()
    with zipfile.ZipFile(io.BytesIO(zbytes)) as zf:
        for name in zf.namelist():
            if name.endswith(".json"):
                return json.loads(zf.read(name).decode("utf-8"))
    raise RuntimeError("Could not locate 67718 JSON payload in archive")


def html_to_clean_text(fragment: str) -> str:
    if not fragment:
        return ""
    s = re.sub(r"<br\s*/?>", "\n", fragment, flags=re.I)
    s = re.sub(r"</(?:p|div|li|tr|h[1-6])>", "\n", s, flags=re.I)
    s = re.sub(r"<[^>]+>", "", s)
    s = html.unescape(s)
    # Clean stray footnote back-links or control chars while preserving Arabic & punctuation
    s = s.replace("\u00a0", " ")
    lines = []
    for line in s.splitlines():
        cleaned = re.sub(r"[ \t]+", " ", line).strip()
        if cleaned:
            lines.append(cleaned)
    return "\n".join(lines).strip()


def split_body_and_hamesh(raw_html: str) -> tuple[str, str | None]:
    sep_match = re.search(
        r'<div[^>]*class=["\'][^"\']*g-page-(?:separator|footer)[^"\']*["\'][^>]*>|<hr[^>]*g-page-separator[^>]*>',
        raw_html,
        flags=re.I,
    )
    if sep_match:
        body_html = raw_html[: sep_match.start()]
        footer_html = raw_html[sep_match.start() :]
        body = html_to_clean_text(body_html)
        hamesh = html_to_clean_text(footer_html)
        if not body and hamesh:
            body, hamesh = hamesh, None
        return body, (hamesh if hamesh else None)
    return html_to_clean_text(raw_html), None


def normalize_ar(s: str) -> str:
    return re.sub(r"[أإآٱ]", "ا", TASHKEEL_RE.sub("", s))


def extract_chapters(raw_pages: list[dict], source_index: list[dict], page_id_to_seq: dict[int, int]) -> list[dict]:
    chapters_by_page: dict[int, str] = {}

    # 1. Authoritative top-level index entries from KetabOnline
    for idx in source_index:
        pid = idx.get("page") or idx.get("page_id")
        seq = page_id_to_seq.get(pid)
        if seq is None and isinstance(pid, int) and 1 <= pid <= len(raw_pages):
            seq = pid
        title = html_to_clean_text(idx.get("title") or "")
        title = re.sub(r"\s+", " ", title).strip()
        if seq and title:
            chapters_by_page[seq] = title

    chapters_by_page.setdefault(1, "مقدمة الكتاب")

    # 2. Extract structured sub-chapters (الفصل ... / مقدمة ...) using tashkeel-stripped matching
    for seq_idx, p in enumerate(raw_pages, 1):
        if seq_idx in chapters_by_page or seq_idx == 1:
            continue
        raw_html = p.get("content") or ""
        for blk in re.split(r"</?(?:p|div)[^>]*>", raw_html):
            clean = re.sub(r"\(\s*[٠-٩0-9]+\s*\)", "", html_to_clean_text(blk))
            clean = re.sub(r"\s+", " ", clean).replace(":.", ":").strip()
            bare = TASHKEEL_RE.sub("", clean)
            if re.match(r"^(الفصل |مقدمة الطبعة)", bare) and 5 <= len(bare) <= 85:
                prefix = "  - " if bare.startswith("الفصل ") else ""
                chapters_by_page[seq_idx] = f"{prefix}{clean}"
                break

    return [
        {"title": chapters_by_page[pnum], "pageNumber": pnum}
        for pnum in sorted(chapters_by_page)
    ]


def main() -> None:
    data = load_source_data()
    raw_pages = data.get("pages") or []
    source_index = data.get("index") or []
    assert len(raw_pages) == 439, f"Expected 439 pages, got {len(raw_pages)}"

    page_id_to_seq: dict[int, int] = {}
    for seq_idx, p in enumerate(raw_pages, 1):
        if isinstance(p.get("page"), int):
            page_id_to_seq[p["page"]] = seq_idx
        if isinstance(p.get("id"), int):
            page_id_to_seq.setdefault(p["id"], seq_idx)

    chapters = extract_chapters(raw_pages, source_index, page_id_to_seq)
    chapter_map = {c["pageNumber"]: c["title"].strip() for c in chapters}

    built_pages: list[dict] = []
    current_chapter = "مقدمة الكتاب"
    for seq_idx, p in enumerate(raw_pages, 1):
        if seq_idx in chapter_map:
            current_chapter = chapter_map[seq_idx].lstrip("- ").strip()
        content, hamesh = split_body_and_hamesh(p.get("content") or "")
        assert content.strip(), f"Page {seq_idx} produced empty content!"
        lower_c = content.lower()
        assert "accurate" not in lower_c and "the text on this page" not in lower_c, (
            f"OCR warning leaked into page {seq_idx}"
        )
        built_pages.append(
            {
                "pageNumber": seq_idx,
                "chapterTitle": current_chapter,
                "content": content,
                "hamesh": hamesh,
            }
        )

    # Verify page 6/7 Iman bil-Lah & Surah Al-A'raf 54 integrity
    sample_combined = normalize_ar(
        " ".join(p["content"] for p in built_pages[4:9])
    )
    assert "خلق السماوات والارض في ستة ايام" in sample_combined, (
        "Failed Quran verse sanity check on pages 5-9!"
    )

    out = {
        "bookId": 50001,
        "title": "منهاج المسلم",
        "author": "أبو بكر جابر الجزائري",
        "totalPages": len(built_pages),
        "chapters": chapters,
        "pages": built_pages,
    }
    OUT_JSON.write_text(
        json.dumps(out, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print(
        f"OK: Wrote {OUT_JSON} ({len(built_pages)} pages, {len(chapters)} chapters, 0 empty, 0 OCR warnings)"
    )


if __name__ == "__main__":
    main()
