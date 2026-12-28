"""Builds Jigsaw Cards' bundled sound effects (W5-P7) from the untouched
ElevenLabs MP3 masters in audio_src/sfx_w5p7/.

Usage (from the repository root):
    python3 tool/process_sfx.py [MASTERS_DIR] [OUT_DIR]
Defaults: audio_src/sfx_w5p7 -> app/assets/sounds

For each master it:
  1. checks its SHA-256 against SFX_MANIFEST.tsv (stops on a mismatch);
  2. decodes it to mono 44.1 kHz with ffmpeg (left and right averaged);
  3. finds the sound: its onset is the first sample within 24 dB of the
     file's peak, its natural end the last sample within 36 dB of the peak
     (and at least 10 dB over the noise floor after the onset) plus a 30 ms
     release. A sound longer than its cap keeps the loudest window of the
     cap's length. 4 ms of pre-roll are kept, with a 3 ms fade-in, so the
     lead-in before the sound's first sample within 40 dB of its peak is
     under 2 ms;
  4. fades the end out over 20 % of the length (30-120 ms);
  5. levels it: the gain brings its loudest 50 ms RMS window (measured
     after the fades) to the sound's target (board sounds quieter than
     rewards), but never lets the sample peak above -1 dBFS (no clipping);
  6. encodes mono OGG Vorbis 44.1 kHz (quality 3, bit-exact, no metadata)
     with ffmpeg, so the same inputs and tools give the same bytes.
It then decodes every result again and writes PROCESSED.tsv next to the
masters (length, peak, loudness, size, SHA-256).

Needs ffmpeg (with libvorbis) on PATH, Python 3 and numpy."""
import hashlib
import os
import subprocess
import sys

import numpy as np

SR = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "audio_src", "sfx_w5p7")
OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(ROOT, "app", "assets", "sounds")

# name: (cap in seconds, target loudness = loudest 50 ms RMS in dBFS).
# Board and interface sounds first (quieter), rewards last (louder).
SOUNDS = {
    "10_button": (0.6, -30.0),
    "11_pause_page_turn": (0.6, -30.0),
    "01_tile_pickup": (0.6, -28.0),
    "02_tile_drop": (0.6, -26.0),
    "12_card_deal": (1.5, -26.0),
    "03_tile_snap": (0.6, -23.0),
    "04_group_join": (0.6, -21.0),
    "05_milestone_face": (0.6, -19.0),
    "07_coins": (1.0, -18.0),
    "06_star_pop": (0.8, -17.0),
    "09_hard_intro": (1.6, -16.0),
    "08_level_complete": (1.4, -16.0),
}
ONSET_DB, END_DB, FLOOR_MARGIN_DB = -24.0, -36.0, 10.0
LEAD, RELEASE, FADE_IN = 0.004, 0.030, 0.003
PEAK_CEILING_DB = -1.0
VORBIS_QUALITY = "3"


def db(v):
    return 20 * np.log10(max(float(v), 1e-12))


def decode(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(SR),
         "-f", "f32le", "-"],
        capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype="<f4").astype(np.float64)


def loudness(x):
    """Loudest 50 ms RMS window, dBFS."""
    w = int(0.05 * SR)
    if len(x) <= w:
        return db(np.sqrt(np.mean(x ** 2)))
    return db(np.sqrt(np.convolve(x ** 2, np.ones(w) / w, "valid").max()))


def sha256(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def manifest():
    rows = {}
    with open(os.path.join(SRC, "SFX_MANIFEST.tsv"), encoding="utf-8") as f:
        head = f.readline().rstrip("\n").split("\t")
        for line in f:
            r = dict(zip(head, line.rstrip("\n").split("\t")))
            rows[r["name"]] = r
    return rows


def noise_floor(x):
    """The quietest fifth of the 50 ms windows of [x] (RMS, linear)."""
    w = int(0.05 * SR)
    rms = [np.sqrt(np.mean(x[i:i + w] ** 2)) for i in range(0, len(x) - w, w)]
    return float(np.percentile(rms, 20)) if rms else 0.0


def segment(x, cap):
    a = np.abs(x)
    peak = a.max()
    onset_level = peak * 10 ** (ONSET_DB / 20)
    on = int(np.argmax(a >= onset_level))
    end_level = max(peak * 10 ** (END_DB / 20),
                    noise_floor(x[on:]) * 10 ** (FLOOR_MARGIN_DB / 20))
    loud = np.nonzero(a >= end_level)[0]
    end = min(len(x), int(loud[-1] + RELEASE * SR))
    n = int(cap * SR)
    if end - on > n:
        # Keep the loudest window of the cap's length, starting at its
        # first loud sample.
        e = np.cumsum(np.concatenate([[0.0], x ** 2]))
        step = int(0.005 * SR)
        best = max(range(on, end - n + 1, step), key=lambda s: e[s + n] - e[s])
        on = best + int(np.argmax(a[best:] >= onset_level))
    start = max(0, on - int(LEAD * SR))
    end = min(end, start + n)
    return start, end


def envelope(n, fade):
    """The fade-in and fade-out gains (as ffmpeg's linear afade)."""
    g = np.ones(n)
    i = min(n, int(FADE_IN * SR))
    g[:i] = np.linspace(0, 1, i, endpoint=False)
    o = min(n, int(fade * SR))
    g[n - o:] *= np.linspace(1, 0, o)
    return g


def main():
    os.makedirs(OUT, exist_ok=True)
    rows = manifest()
    report = ["name\tfile\tformat\tseconds\tpeak_dbfs\tloudness_dbfs_rms50\t"
              "target_dbfs\tgain_db\tbytes\tsha256"]
    for name, (cap, target) in SOUNDS.items():
        src = os.path.join(SRC, name + ".mp3")
        want = rows[name]["sha256"]
        got = sha256(src)
        if got != want:
            sys.exit(f"{name}: SHA-256 {got} does not match the manifest {want}")
        x = decode(src)
        s, e = segment(x, cap)
        dur = (e - s) / SR
        fade = min(0.12, max(0.03, 0.2 * dur))
        seg = x[s:e] * envelope(e - s, fade)
        gain = min(target - loudness(seg),
                   PEAK_CEILING_DB - db(np.abs(seg).max()))
        out = os.path.join(OUT, name + ".ogg")
        flt = (f"atrim=start_sample={s}:end_sample={e},asetpts=N/SR/TB,"
               f"afade=t=in:st=0:d={FADE_IN},"
               f"afade=t=out:st={dur - fade:.6f}:d={fade:.6f},"
               f"volume={gain:.3f}dB")
        subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-i", src, "-ac", "1", "-ar", str(SR),
             "-af", flt, "-map_metadata", "-1", "-fflags", "+bitexact",
             "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", VORBIS_QUALITY,
             "-f", "ogg", out],
            check=True)
        y = decode(out)
        report.append("\t".join([
            name, os.path.basename(out), "OGG Vorbis mono 44.1 kHz",
            f"{len(y) / SR:.3f}", f"{db(np.abs(y).max()):.1f}",
            f"{loudness(y):.1f}", f"{target:.1f}", f"{gain:+.1f}",
            str(os.path.getsize(out)), sha256(out)]))
        print(report[-1])
    with open(os.path.join(SRC, "PROCESSED.tsv"), "w", encoding="utf-8") as f:
        f.write("\n".join(report) + "\n")


if __name__ == "__main__":
    main()
