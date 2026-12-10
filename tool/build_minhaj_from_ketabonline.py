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

# Verbatim Dar Al-Salam printed pages missing from KetabOnline's crowd-typed dump
PAGE_OVERRIDES: dict[int, dict[str, str | None]] = {
    19: {
        "content": (
            "لجبريلَ أمينِ الوحيِ عليه السلام إذْ كانَ يأتي أحيانًا في صورةِ دحيةَ الكلبيِّ "
            "فيشاهدونهُ، ومِنْ أشهرِ ذلكَ حديثُ عمرَ بنِ الخطَّابِ رضي الله عنه في مسلمٍ، "
            "وفيهِ قولُ الرَّسولِ صلى الله عليه وسلم: «أتدرونَ مَنْ السَّائلُ؟» قالُوا: اللهُ "
            "ورسولُهُ أعلمُ، قالَ: «هذا جبريلُ أتاكُمْ يعلِّمكُمْ أمرَ دينكُمْ» (١).\n\n"
            "٤ - إيمانُ آلافِ الملايينِ منَ المؤمنينَ أتباعِ الرُّسلِ في كلِّ زمانٍ ومكانٍ "
            "بالملائكةِ وتصديقهمْ بمَا أخبرتْ عنهمُ الرُّسلُ مِنْ غيرِ شكٍّ ولَا تردُّدٍ.\n\n"
            "الأدلَّةُ العقليَّةُ:\n\n"
            "١ - إنَّ العقلَ لَا يحيلُ وجودَ الملائكةِ ولَا ينفيهِ؛ لأنَّ العقلَ لَا يحيلُ "
            "ولَا ينفي إلَّا مَا كانَ مستلزمًا لاجتماعِ الضِّدَّينِ ككونِ الشَّيءِ موجودًا "
            "ومعدومًا في آنٍ واحدٍ، أوِ النَّقيضينِ، كوجودِ الظُّلمةِ والنُّورِ معًا مثلًا، "
            "والإيمانُ بوجودِ الملائكةِ لَا يستلزمُ شيئًا مِنْ ذلكَ أبدًا.\n\n"
            "٢ - إذَا كانَ منَ المسلَّمِ بهِ لدَى كافةِ العقلاءِ أنَّ أثرَ الشَّيءِ يدلُّ "
            "علَى وجودِهِ، فإنَّ للملائكةِ آثارًا كثيرةً تقضي بوجودهمْ وتؤكِّدهُ، ومِنْ ذلكَ:\n\n"
            "أولًا - وصولُ الوحيِ إلَى الأنبياءِ والمرسلينَ، إذْ كانَ غالبًا مَا يصلهمْ "
            "بواسطةِ الرُّوحِ الأمينِ جبريلَ عليه السلام الملكِ الموكَّلِ بالوحيِ، وهذَا "
            "أثرٌ ظاهرٌ لَا ينكرُ، وهوَ مثبتٌ ومؤكِّدٌ لوجودِ الملائكةِ.\n\n"
            "ثانيًا - وفاةُ الخلائقِ بقبضِ أرواحهمْ، فإنَّهُ أثرٌ ظاهرٌ كذلكَ دالٌّ علَى "
            "وجودِ ملكِ الموتِ وأعوانِهِ، قالَ تعالَى: ﴿قُلْ يَتَوَفَّاكُمْ مَلَكُ الْمَوْتِ "
            "الَّذِي وُكِّلَ بِكُمْ﴾ [السجدة: ١١].\n\n"
            "ثالثًا - حفظُ الإنسانِ مِنْ أذَى الجانِّ والشَّيطانِ وشرورهمَا طولَ حياتِهِ، "
            "وهوَ يعيشُ بينهمَا ويريانهِ ولَا يراهمَا، ويقدرانِ علَى أذيَّتِهِ ولَا يقدرُ "
            "علَى أذاهمَا، أوْ حتَّى دفعِ شرِّهمَا دليلٌ علَى وجودِ حفظةٍ للإنسانِ "
            "يحفظونهُ ويدفعونَ عنهُ، قالَ تعالَى: ﴿لَهُ مُعَقِّبَاتٌ مِنْ بَيْنِ يَدَيْهِ "
            "وَمِنْ خَلْفِهِ يَحْفَظُونَهُ مِنْ أَمْرِ اللَّهِ﴾ [الرعد: ١١].\n\n"
            "٣ - عدمُ رؤيةِ الشَّيءِ لضعفِ البصرِ أوْ لفقدِ الاستعدادِ الكاملِ لرؤيةِ الشَّيءِ "
            "لَا ينفي وجودَهُ؛ إذْ هناكَ أشياءُ كثيرةٌ منَ المادِّيَّاتِ في عالمِ الشَّهادةِ "
            "كانتْ تقصرُ عنهَا الرُّؤيةُ بالعينِ المجرَّدةِ وأصبحتِ الآنَ ترَى بوضوحٍ "
            "وذلكَ بواسطةِ المكبِّراتِ للنَّظرِ."
        ),
        "hamesh": "(١) رواه مسلم (٣٨/١) كتاب الإيمان.",
    },
    20: {
        "content": (
            "الفصلُ السَّادسُ: الإيمانُ بكتبِ اللهِ تعالَى\n\n"
            "يؤمنُ المسلمُ بجميعِ مَا أنزلَ اللهُ تعالَى مِنْ كتابٍ، ومَا آتَى بعضَ رسلِهِ "
            "مِنْ صحفٍ، وأنَّهَا كلامُ اللهِ أوحاهُ إلَى رسلِهِ ليبلِّغُوا عنهُ شرعَهُ ودينَهُ، "
            "وأنَّ أعظمَ هذهِ الكتبِ، الكتبُ الأربعةُ: «القرآنُ الكريمُ» المنزَّلُ علَى نبيِّنَا "
            "محمَّدٍ صلى الله عليه وسلم، و«التَّوراةُ» المنزَّلةُ علَى نبيِّ اللهِ موسَى عليه "
            "السلام، و«الزَّبورُ» المنزَّلُ علَى نبيِّ اللهِ داودَ عليه السلام، و«الإنجيلُ» "
            "المنزَّلُ علَى عبدِ اللهِ ورسولِهِ عيسَى عليه السلام. وأنَّ «القرآنَ الكريمَ» "
            "أعظمُ هذهِ الكتبِ والمهيمنُ عليهَا والنَّاسخُ لجميعِ شرائعهَا وأحكامهَا وذلكَ "
            "للأدلَّةِ النَّقليَّةِ السَّمعيَّةِ، والأدلَّةِ العقليَّةِ الآتيةِ:\n\n"
            "الأدلَّةُ النَّقليَّةُ:\n\n"
            "١ - أمرُ اللهِ تعالَى بالإيمانِ بهَا في قولِهِ: ﴿يَا أَيُّهَا الَّذِينَ آمَنُوا "
            "آمِنُوا بِاللَّهِ وَرَسُولِهِ وَالْكِتَابِ الَّذِي نَزَّلَ عَلَى رَسُولِهِ "
            "وَالْكِتَابِ الَّذِي أَنْزَلَ مِنْ قَبْلُ﴾ [النساء: ١٣٦].\n\n"
            "٢ - إخبارُهُ - تعالَى - عنهَا في قولِهِ: ﴿اللَّهُ لَا إِلَهَ إِلَّا هُوَ الْحَيُّ "
            "الْقَيُّومُ * نَزَّلَ عَلَيْكَ الْكِتَابَ بِالْحَقِّ مُصَدِّقًا لِمَا بَيْنَ يَدَيْهِ "
            "وَأَنْزَلَ التَّوْرَاةَ وَالْإِنْجِيلَ * مِنْ قَبْلُ هُدًى لِلنَّاسِ وَأَنْزَلَ "
            "الْفُرْقَانَ﴾ [آل عمران: ٢ - ٤]. وفي قولِهِ سبحانَهُ وتعالَى: ﴿وَأَنْزَلْنَا "
            "إِلَيْكَ الْكِتَابَ بِالْحَقِّ مُصَدِّقًا لِمَا بَيْنَ يَدَيْهِ مِنَ الْكِتَابِ "
            "وَمُهَيْمِنًا عَلَيْهِ﴾ [المائدة: ٤٨]. وفي قولِهِ جلَّتْ قدرتُهُ: ﴿وَآتَيْنَا "
            "دَاوُدَ زَبُورًا﴾ [النساء: ١٦٣]. وفي قولِهِ: ﴿وَإِنَّهُ لَتَنْزِيلُ رَبِّ "
            "الْعَالَمِينَ * نَزَلَ بِهِ الرُّوحُ الْأَمِينُ * عَلَى قَلْبِكَ لِتَكُونَ مِنَ "
            "الْمُنْذِرِينَ * بِلِسَانٍ عَرَبِيٍّ مُبِينٍ * وَإِنَّهُ لَفِي زُبُرِ الْأَوَّلِينَ﴾ "
            "[الشعراء: ١٩٢ - ١٩٦]. وفي قولِهِ: ﴿إِنَّ هَذَا لَفِي الصُّحُفِ الْأُولَى * "
            "صُحُفِ إِبْرَاهِيمَ وَمُوسَى﴾ [الأعلى: ١٨ - ١٩].\n\n"
            "٣ - إخبارُ الرَّسولِ صلى الله عليه وسلم بذلكَ في أحاديثَ كثيرةٍ، منهَا قولُهُ "
            "صلى الله عليه وسلم: «إنَّمَا بقاؤُكُمْ فيمنْ سلفَ، كمَا بينَ صلاةِ العصرِ إلَى "
            "غروبِ الشَّمسِ، أوتيَ أهلُ التَّوراةِ التَّوراةَ فعملُوا بهَا حتَّى انتصفَ النَّهارُ، "
            "ثمَّ عجزُوا فأُعطُوا قيراطًا قيراطًا، ثمَّ أوتيَ أهلُ الإنجيلِ الإنجيلَ فعملُوا بهِ "
            "حتَّى صُلِّيَتِ العصرُ، ثمَّ عجزُوا فأُعطُوا قيراطًا قيراطًا، ثمَّ أوتيتُمُ القرآنَ "
            "فعملتُمْ بهِ حتَّى غربتِ الشَّمسُ فأُعطيتُمْ قيراطينِ قيراطينِ، فقالَ أهلُ الكتابِ: "
            "أقلُّ منَّا عملًا وأكثرُ أجرًا؟ قالَ اللهُ: هلْ ظلمتكُمْ مِنْ حقِّكُمْ مِنْ شيءٍ؟ "
            "قالُوا: لَا، قالَ: هوَ فضلي أوتيهِ مَنْ أشاءُ» (١). وفي قولِهِ صلى الله عليه وسلم: "
            "«خُفِّفَ علَى داودَ عليه السلام القرآنُ (القراءةُ) فكانَ يأمرُ بدوابِّهِ فتسرجُ "
            "فيقرأُ القرآنَ (التَّوراةَ أوِ الزَّبورَ) قبلَ أنْ تسرجَ دوابُّهُ؛ ولَا يأكلُ إلَّا "
            "مِنْ عملِ يديهِ» (٢)."
        ),
        "hamesh": "(١) رواه البخاري (١٤٦/١).\n(٢) رواه البخاري (١٩٤/٤).",
    },
}

PLACEHOLDER_RE = re.compile(r"(?:(?<=\s)|^)(?:ممم|سسس)(?=\s|$|[.,:؛،])")
DIGIT_TRANS = str.maketrans("٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹", "01234567890123456789")
HINDI_RE = re.compile(r"[\u0660-\u0669\u06F0-\u06F9]")
LATIN_RE = re.compile(r"[A-Za-z\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u024F\u1E00-\u1EFF]")
WEIRD_RE = re.compile(r"[♣©™®§¶†‡■□▪▫●○◆◇★☆@#$%^&~|\\<>_=+`]")


def to_western_digits(text: str) -> str:
    return text.translate(DIGIT_TRANS)


def clean_typist_placeholders(text: str) -> str:
    """Strip leftover typist table/layout markers ('ممم', 'سسس') while keeping paragraph structure."""
    paragraphs = []
    for para in text.split("\n\n"):
        cleaned_lines = []
        for line in para.splitlines():
            line = PLACEHOLDER_RE.sub("", line)
            line = re.sub(r"[ \t]+([:.,؛،])", r"\1", line)
            line = re.sub(r"[ \t]{2,}", " ", line).strip()
            if line:
                cleaned_lines.append(line)
        if cleaned_lines:
            paragraphs.append("\n".join(cleaned_lines))
    return "\n\n".join(paragraphs).strip()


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
    s = re.sub(r"</(?:p|div|li|tr|h[1-6])>", "\n\n", s, flags=re.I)
    s = re.sub(r"<[^>]+>", "", s)
    s = html.unescape(s)
    # Clean stray footnote back-links or control chars while preserving Arabic paragraph breaks
    s = s.replace("\u00a0", " ")
    paragraphs = []
    for para in re.split(r"\n{2,}", s):
        lines = []
        for line in para.splitlines():
            cleaned = re.sub(r"[ \t]+", " ", line).strip()
            if cleaned:
                lines.append(cleaned)
        if lines:
            paragraphs.append("\n".join(lines))
    return "\n\n".join(paragraphs).strip()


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
    chapters_by_page[20] = "  - الفصلُ السَّادسُ: الإيمانُ بكتبِ اللهِ تعالَى"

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
        {"title": to_western_digits(chapters_by_page[pnum]), "pageNumber": pnum}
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
            current_chapter = to_western_digits(chapter_map[seq_idx].lstrip("- ").strip())
        if seq_idx in PAGE_OVERRIDES:
            content = PAGE_OVERRIDES[seq_idx]["content"] or ""
            hamesh = PAGE_OVERRIDES[seq_idx]["hamesh"]
        else:
            content, hamesh = split_body_and_hamesh(p.get("content") or "")
            content = clean_typist_placeholders(content)
            if hamesh:
                hamesh = clean_typist_placeholders(hamesh) or None
        content = to_western_digits(WEIRD_RE.sub("", content)).strip()
        if hamesh:
            hamesh = to_western_digits(WEIRD_RE.sub("", hamesh)).strip() or None
        assert len(content.strip()) >= 100, (
            f"Page {seq_idx} unexpectedly short ({len(content.strip())} chars)!"
        )
        lower_c = content.lower()
        assert "accurate" not in lower_c and "the text on this page" not in lower_c, (
            f"OCR warning leaked into page {seq_idx}"
        )
        assert not HINDI_RE.search(content) and not (hamesh and HINDI_RE.search(hamesh)), (
            f"Hindi/Persian digits leaked into page {seq_idx}"
        )
        assert not LATIN_RE.search(content) and not (hamesh and LATIN_RE.search(hamesh)), (
            f"Latin/French characters leaked into page {seq_idx}"
        )
        assert not WEIRD_RE.search(content) and not (hamesh and WEIRD_RE.search(hamesh)), (
            f"Weird symbols leaked into page {seq_idx}"
        )
        for bad in ("ممم", "سسس", "قارئ آلي", "لم أحول", "34.61%"):
            assert bad not in content, f"Artifact {bad!r} leaked into page {seq_idx}"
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
