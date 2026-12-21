"""Synthesises Jigsaw Cards' original sound effects (W5-P2). Pure maths:
sine bells, filtered noise clicks and envelopes; no samples, no third-party
audio. Output: 22,050 Hz mono 16-bit WAV."""
import sys, wave, struct, math, random
import numpy as np
SR = 22050
out = sys.argv[1]
rng = np.random.default_rng(7)

def t(d): return np.arange(int(SR * d)) / SR
def env(n, attack=0.004, decay=0.08):
    x = np.arange(n) / SR
    a = np.clip(x / attack, 0, 1)
    return a * np.exp(-x / decay)
def bell(freq, d, decay, partials=((1, 1.0), (2.0, 0.35), (3.01, 0.12))):
    x = t(d)
    s = sum(a * np.sin(2 * np.pi * freq * m * x) for m, a in partials)
    return s * env(len(x), 0.003, decay)
def click(d=0.03, hp=0.6, decay=0.006):
    n = rng.standard_normal(int(SR * d))
    f = np.copy(n)
    for i in range(1, len(f)): f[i] = hp * (f[i - 1] + n[i] - n[i - 1])  # high-pass
    return f * env(len(f), 0.0005, decay)
def mix(parts, total):
    buf = np.zeros(int(SR * total))
    for start, sig in parts:
        i = int(SR * start); buf[i:i + len(sig)] += sig[: len(buf) - i]
    return buf
def save(name, sig, peak):
    sig = sig / (np.max(np.abs(sig)) + 1e-9) * peak
    fade = min(len(sig), int(SR * 0.01)); sig[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(f"{out}/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(v * 32767)) for v in sig))

N = lambda f: 440 * 2 ** ((f - 69) / 12)  # MIDI note -> Hz
save("pickup", mix([(0, click(0.03, 0.7, 0.004) * 0.6), (0, bell(1800, 0.03, 0.006, ((1, 1),)) * 0.3)], 0.04), 0.35)
tok = mix([(0, bell(420, 0.09, 0.02, ((1, 1), (2.7, 0.25)))), (0, click(0.04, 0.5, 0.008) * 0.5)], 0.1)
save("swap", tok, 0.5)
snap = mix([(0, click(0.02, 0.8, 0.003)), (0.012, bell(N(81), 0.16, 0.05, ((1, 1), (2, 0.3))))], 0.18)
save("correct", snap, 0.55)
save("connection", mix([(0, bell(N(76), 0.3, 0.12)), (0.09, bell(N(83), 0.35, 0.14))], 0.45), 0.6)
save("big_connection", mix([(0, bell(N(76), 0.35, 0.12)), (0.08, bell(N(81), 0.35, 0.13)),
                            (0.16, bell(N(88), 0.5, 0.2))], 0.68), 0.65)
arp = [(0.0, N(72)), (0.09, N(76)), (0.18, N(79)), (0.27, N(84))]
comp = mix([(s, bell(f, 0.9, 0.28)) for s, f in arp] + [(0.27, bell(N(88), 0.9, 0.35) * 0.5)], 1.25)
save("complete", comp, 0.7)
save("star", mix([(0, bell(N(91), 0.35, 0.1, ((1, 1), (2.01, 0.4), (4.02, 0.1)))),
                  (0.03, bell(N(96), 0.25, 0.07) * 0.4)], 0.4), 0.5)
save("coin", mix([(0, bell(N(95), 0.12, 0.04)), (0.07, bell(N(100), 0.25, 0.08))], 0.33), 0.45)
