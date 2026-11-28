#!/usr/bin/env python3
"""Studio soft-mastering & cross-platform packaging for talib_ilm Adhan audio.

Upgrades muffled/clipping Adhan tracks, synthesizes a gentle acoustic chime
for `PrayerNotificationMode.tone`, applies 2-pass EBU R128 loudness leveling
(-18.5 LUFS, -2.0 dBTP headroom), de-harshing warmth EQ, and smooth cosine
fade-in/fade-out, then syncs Android `res/raw/` MP3s and iOS `NotificationSounds/*.caf`.
"""

import json
import math
import os
import re
import shutil
import struct
import subprocess
import tempfile
import wave

import imageio_ffmpeg

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS_DIR = os.path.join(ROOT, "assets", "audio")
RAW_DIR = os.path.join(ROOT, "android", "app", "src", "main", "res", "raw")
IOS_DIR = os.path.join(ROOT, "ios", "Runner", "NotificationSounds")
CACHE_HQ_DIR = (
    r"C:\Users\pc\.gemini\antigravity\brain\0c819129-1b98-4f83-a2ed-9f524be3d71a"
    r"\scratch\adhan_audit"
)

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()

# Output name -> (source path generator, fade_in_sec, fade_out_sec, bitrate, ios_max_sec)
# Prefer clean high-bitrate sources in CACHE_HQ_DIR where available; otherwise remaster bundled MP3.
TRACK_SPECS = [
    ("adhan_qatami", os.path.join(CACHE_HQ_DIR, "Nasser_Al_Qatami_1_-_Saudi_Arabia.mp3"), 1.8, 2.5, "24k", 22.0),
    ("adhan_dosari", os.path.join(CACHE_HQ_DIR, "Yasser_Al-Dosari_-_Saudi_Arabia.mp3"), 1.8, 2.5, "24k", 22.0),
    ("adhan_islam_sobhi", os.path.join(ASSETS_DIR, "adhan_islam_sobhi.mp3"), 1.8, 2.5, "24k", 22.0),
    ("adhan_alafasy", os.path.join(CACHE_HQ_DIR, "Mishary_Rashid_Alafasy_1_-_Kuwait.mp3"), 1.8, 2.5, "24k", 22.0),
    ("adhan_zahrani", os.path.join(CACHE_HQ_DIR, "Mansur_Al_Zahrane.mp3"), 1.8, 2.5, "24k", 22.0),
    ("adhan_makkah", os.path.join(CACHE_HQ_DIR, "Ali_Ibn_Ahmad_Mala_HQ.mp3.mp3"), 1.8, 2.5, "24k", 22.0),
    ("adhan_madinah", os.path.join(ASSETS_DIR, "adhan_madinah.mp3"), 1.8, 2.5, "24k", 22.0),
    ("adhan_abdulbasit", os.path.join(CACHE_HQ_DIR, "Abdulbasit_Abdusamad_3_-_Egypt.mp3"), 1.8, 2.5, "24k", 22.0),
    ("adhan_aqsa", os.path.join(CACHE_HQ_DIR, "Najee_Qazaz_-_Al_Aqsa_Jerusalem.mp3"), 1.8, 2.5, "24k", 22.0),
    # New softer & serene additions (appended safely to AdhanSound enum indices 11..13)
    ("adhan_alafasy_fajr", os.path.join(CACHE_HQ_DIR, "Mishary_Rashid_Alafasy_4_-_Fajr_Kuwait.mp3"), 2.0, 2.5, "24k", 22.0),
    ("adhan_nafees", os.path.join(CACHE_HQ_DIR, "Ahmad_Al_Nafees.mp3"), 2.0, 2.5, "24k", 22.0),
    ("adhan_surehi", os.path.join(CACHE_HQ_DIR, "Abdul_Majid_Al_Surehi_3.mp3"), 2.0, 2.5, "24k", 22.0),
    # Short Quranic, Takbeer & Announcements
    ("adhan_maryam_ayah", os.path.join(ASSETS_DIR, "adhan_maryam_ayah.mp3"), 0.8, 1.2, "32k", 22.0),
    ("adhan_takbeer", os.path.join(ASSETS_DIR, "adhan_takbeer.mp3"), 1.2, 2.0, "32k", 22.0),
    ("adhan_announcement_fajr", os.path.join(ASSETS_DIR, "adhan_announcement_fajr.mp3"), 0.8, 1.5, "28k", 22.0),
    ("adhan_announcement_dhuhr", os.path.join(ASSETS_DIR, "adhan_announcement_dhuhr.mp3"), 0.8, 1.5, "28k", 22.0),
    ("adhan_announcement_asr", os.path.join(ASSETS_DIR, "adhan_announcement_asr.mp3"), 0.8, 1.5, "28k", 22.0),
    ("adhan_announcement_maghrib", os.path.join(ASSETS_DIR, "adhan_announcement_maghrib.mp3"), 0.8, 1.5, "28k", 22.0),
    ("adhan_announcement_isha", os.path.join(ASSETS_DIR, "adhan_announcement_isha.mp3"), 0.8, 1.5, "28k", 22.0),
    ("adhan_announcement_general", os.path.join(ASSETS_DIR, "adhan_announcement_general.mp3"), 0.8, 1.5, "28k", 22.0),
]


def run_ffmpeg(args: list[str]) -> str:
    res = subprocess.run(
        [FFMPEG, "-hide_banner", "-y", *args],
        capture_output=True,
        encoding="utf-8",
        errors="replace",
    )
    if res.returncode != 0:
        raise RuntimeError(f"FFmpeg failed ({res.returncode}):\n{res.stderr}")
    return res.stderr


def probe_duration(path: str) -> float:
    res = subprocess.run(
        [FFMPEG, "-i", path],
        capture_output=True,
        encoding="utf-8",
        errors="replace",
    )
    m = re.search(r"Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)", res.stderr)
    if not m:
        raise RuntimeError(f"Could not read duration for {path}")
    h, mins, sec = int(m.group(1)), int(m.group(2)), float(m.group(3))
    return h * 3600 + mins * 60 + sec


def measure_loudness(path: str) -> tuple[float, float, float]:
    stderr = run_ffmpeg(["-i", path, "-af", "volumedetect", "-f", "null", "-"])
    mean_m = re.search(r"mean_volume:\s*([-\d.]+)\s*dB", stderr)
    max_m = re.search(r"max_volume:\s*([-\d.]+)\s*dB", stderr)
    dur = probe_duration(path)
    return (
        dur,
        float(mean_m.group(1)) if mean_m else -99.0,
        float(max_m.group(1)) if max_m else -99.0,
    )


def synthesize_soft_tone_wav(out_wav: str) -> None:
    """Creates a serene two-note warm acoustic chime (~3.8s) with zero harsh spikes."""
    sr = 32000
    duration = 3.8
    total_samples = int(sr * duration)

    def strike(t: float, onset: float, freq: float, amp: float, decay: float) -> float:
        dt = t - onset
        if dt < 0:
            return 0.0
        # Soft curved attack prevents any click/transient startle
        attack = 0.5 * (1.0 - math.cos(math.pi * min(dt / 0.055, 1.0)))
        env = attack * math.exp(-dt / decay)
        # Pure fundamental + very gentle warm octave partial only
        return amp * env * (
            0.88 * math.sin(2.0 * math.pi * freq * dt)
            + 0.12 * math.sin(2.0 * math.pi * freq * 2.0 * dt) * math.exp(-dt / (decay * 0.45))
        )

    samples = []
    for i in range(total_samples):
        t = i / sr
        val = (
            strike(t, 0.12, 523.25, 0.34, 1.15)   # C5 soft onset
            + strike(t, 0.72, 783.99, 0.38, 1.45)  # G5 warm open fifth
            + strike(t, 1.38, 1046.50, 0.16, 1.25) # C6 subtle halo
        )
        # Gentle tail fade over final 0.5s
        if t > duration - 0.5:
            tail = max(0.0, (duration - t) / 0.5)
            val *= 0.5 * (1.0 - math.cos(math.pi * tail))
        clamped = max(-0.92, min(0.92, val))
        samples.append(int(clamped * 32767))

    with wave.open(out_wav, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(struct.pack("<" + "h" * len(samples), *samples))


def master_track(
    name: str,
    src_path: str,
    fade_in: float,
    fade_out: float,
    bitrate: str,
    ios_max_sec: float,
    tmp_dir: str,
) -> None:
    if not os.path.exists(src_path):
        raise FileNotFoundError(f"Missing source track: {src_path}")

    # Copy local assets to temp first if src == target destination
    src_copy = os.path.join(tmp_dir, f"{name}_src{os.path.splitext(src_path)[1]}")
    shutil.copy2(src_path, src_copy)

    trimmed_wav = os.path.join(tmp_dir, f"{name}_pre.wav")
    eq_chain = (
        "silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.12,"
        "highpass=f=75,"
        "lowshelf=f=220:g=1.2,"
        "equalizer=f=3400:width_type=o:width=1.4:g=-2.8,"
        "lowpass=f=14500"
    )
    run_ffmpeg(["-i", src_copy, "-vn", "-ac", "1", "-ar", "32000", "-af", eq_chain, trimmed_wav])

    # Pass 1: measure true EBU R128 loudness stats
    p1 = run_ffmpeg([
        "-i", trimmed_wav,
        "-af", "loudnorm=I=-18.5:TP=-2.0:LRA=9:print_format=json",
        "-f", "null", "-",
    ])
    json_match = re.search(r"\{[^{}]*\"input_i\"[^{}]*\}", p1, re.S)
    if not json_match:
        raise RuntimeError(f"loudnorm analysis failed for {name}:\n{p1}")
    stats = json.loads(json_match.group(0))

    dur = probe_duration(trimmed_wav)
    safe_fade_in = min(fade_in, max(0.3, dur * 0.2))
    safe_fade_out = min(fade_out, max(0.5, dur * 0.2))
    fade_out_start = max(0.1, dur - safe_fade_out)

    # Pass 2: linear loudness normalization + cosine fade envelope + hard safety ceiling -2.0 dBTP
    pass2_filter = (
        f"loudnorm=I=-18.5:TP=-2.0:LRA=9:linear=true"
        f":measured_I={stats['input_i']}"
        f":measured_TP={stats['input_tp']}"
        f":measured_LRA={stats['input_lra']}"
        f":measured_thresh={stats['input_thresh']}"
        f":offset={stats['target_offset']},"
        f"afade=t=in:st=0:d={safe_fade_in:.2f}:curve=hsin,"
        f"afade=t=out:st={fade_out_start:.2f}:d={safe_fade_out:.2f}:curve=hsin,"
        f"alimiter=limit=0.794:attack=5:release=60:level=disabled"
    )

    master_wav = os.path.join(tmp_dir, f"{name}_master.wav")
    run_ffmpeg(["-i", trimmed_wav, "-ac", "1", "-ar", "32000", "-af", pass2_filter, master_wav])

    out_mp3 = os.path.join(ASSETS_DIR, f"{name}.mp3")
    raw_mp3 = os.path.join(RAW_DIR, f"{name}.mp3")
    ios_caf = os.path.join(IOS_DIR, f"{name}.caf")

    run_ffmpeg([
        "-i", master_wav,
        "-ac", "1", "-ar", "24000",
        "-c:a", "libmp3lame", "-compression_level", "0", "-b:a", bitrate,
        "-map_metadata", "-1",
        out_mp3,
    ])
    shutil.copy2(out_mp3, raw_mp3)

    # iOS NotificationSounds must stay strictly <= 30s (use 27.5s with smooth fade-out)
    ios_dur = min(dur, ios_max_sec)
    ios_fade_out = min(2.5, max(0.5, ios_dur * 0.25))
    ios_fade_start = max(0.1, ios_dur - ios_fade_out)
    ios_filter = (
        f"atrim=0:{ios_dur:.2f},"
        f"afade=t=out:st={ios_fade_start:.2f}:d={ios_fade_out:.2f}:curve=hsin"
    )
    run_ffmpeg([
        "-i", master_wav,
        "-ac", "1", "-ar", "22050",
        "-af", ios_filter,
        "-c:a", "adpcm_ima_qt",
        ios_caf,
    ])


def main() -> None:
    os.makedirs(ASSETS_DIR, exist_ok=True)
    os.makedirs(RAW_DIR, exist_ok=True)
    os.makedirs(IOS_DIR, exist_ok=True)

    with tempfile.TemporaryDirectory() as tmp_dir:
        # 1. Master all 20 vocal tracks
        for name, src, fi, fo, br, ios_max in TRACK_SPECS:
            master_track(name, src, fi, fo, br, ios_max, tmp_dir)

        # 2. Generate & master soft tone chime
        soft_wav = os.path.join(tmp_dir, "adhan_soft_tone_raw.wav")
        synthesize_soft_tone_wav(soft_wav)
        soft_mp3 = os.path.join(ASSETS_DIR, "adhan_soft_tone.mp3")
        soft_raw = os.path.join(RAW_DIR, "adhan_soft_tone.mp3")
        soft_caf = os.path.join(IOS_DIR, "adhan_soft_tone.caf")
        run_ffmpeg([
            "-i", soft_wav,
            "-af", "loudnorm=I=-20.0:TP=-3.5:LRA=7,lowpass=f=2400",
            "-ac", "1", "-ar", "24000", "-c:a", "libmp3lame", "-compression_level", "0", "-b:a", "32k",
            soft_mp3,
        ])
        shutil.copy2(soft_mp3, soft_raw)
        run_ffmpeg([
            "-i", soft_mp3,
            "-ac", "1", "-ar", "22050", "-c:a", "adpcm_ima_qt",
            soft_caf,
        ])

    # 3. Audit every generated output file
    print("=== Remastered Adhan Audio Audit ===")
    all_names = [spec[0] for spec in TRACK_SPECS] + ["adhan_soft_tone"]
    total_bytes = 0
    for name in all_names:
        mp3_path = os.path.join(ASSETS_DIR, f"{name}.mp3")
        raw_path = os.path.join(RAW_DIR, f"{name}.mp3")
        caf_path = os.path.join(IOS_DIR, f"{name}.caf")
        assert os.path.exists(mp3_path) and os.path.exists(raw_path) and os.path.exists(caf_path)
        assert os.path.getsize(mp3_path) == os.path.getsize(raw_path)

        dur, mean_db, max_db = measure_loudness(mp3_path)
        caf_dur, _, caf_max = measure_loudness(caf_path)
        sz_kb = os.path.getsize(mp3_path) // 1024
        total_bytes += os.path.getsize(mp3_path)
        print(
            f"  {name:30s} {sz_kb:4d}KB | mp3={dur:5.1f}s mean={mean_db:5.1f}dB max={max_db:5.1f}dB | "
            f"caf={caf_dur:4.1f}s caf_max={caf_max:5.1f}dB"
        )
        if max_db > -0.8:
            raise AssertionError(f"{name}.mp3 peak too hot ({max_db} dB)!")
        if caf_dur > 29.0:
            raise AssertionError(f"{name}.caf exceeds iOS 30s limit ({caf_dur}s)!")

    print(f"Total assets/audio footprint: {total_bytes / 1024 / 1024:.2f} MB across {len(all_names)} files.")


if __name__ == "__main__":
    main()
