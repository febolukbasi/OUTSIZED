#!/usr/bin/env python3
"""Bakes every binary asset in the game from scratch: noise texture, sound effects, music stems.
Needs numpy, scipy, pillow and ffmpeg. Output is original work (CC0)."""
import os, subprocess, sys, tempfile
import numpy as np
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
from scipy.signal import butter, sosfilt

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
SR = 44100
rng = np.random.default_rng(7)


def noise_png():
    n = 512
    f = np.fft.fftfreq(n) * n
    r = np.hypot(*np.meshgrid(f, f))
    r[0, 0] = 1
    out = []
    for lo, hi, p in ((2, 24, 1.6), (6, 90, 1.2), (30, 256, .5), (3, 256, 1.0)):
        s = np.fft.fft2(rng.standard_normal((n, n))) * ((r >= lo) & (r <= hi)) / r ** p
        x = np.real(np.fft.ifft2(s))
        x = (x.argsort(axis=None).argsort().reshape(n, n)) / n / n  # equalised: uniform 0..1
        out.append(x)
    Image.fromarray((np.stack(out, -1) * 255).astype("uint8"), "RGBA").save(f"{ROOT}/noise.png")


def t(d): return np.arange(int(d * SR)) / SR
def filt(x, f, kind="low", o=2): return sosfilt(butter(o, f, kind, fs=SR, output="sos"), x)
def white(d): return rng.standard_normal(int(d * SR))
def env(d, a=.005, k=5.0): x = t(d); return np.minimum(x / a, 1) * np.exp(-k * x / d)
def sweep(d, f0, f1, k=1.0): x = t(d); f = f1 + (f0 - f1) * np.exp(-k * x / d * 5); return np.sin(2 * np.pi * np.cumsum(f) / SR)
def add(a, b, at=0.0):
    i = int(at * SR); n = max(len(a), i + len(b)); o = np.zeros(n); o[:len(a)] += a; o[i:i + len(b)] += b; return o


def verb(x, d=1.2, wet=.25, loop=False):
    ir = white(d) * np.exp(-6 * t(d) / d); ir = filt(ir, 5000); ir /= np.sqrt((ir ** 2).sum())
    n = len(x) + len(ir)
    w = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    if loop:
        y = w[:len(x)].copy(); y[:len(ir)] += w[len(x):]; return x * (1 - wet) + y * wet
    return np.concatenate([x, np.zeros(len(ir))]) * (1 - wet) + w * wet


def save(name, x, loop=False, peak=.85):
    x = x / (np.abs(x).max() + 1e-9) * peak
    if not loop:
        k = min(len(x), 400); x[-k:] *= np.linspace(1, 0, k)
    p = (x * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", f"{ROOT}/audio/{name}.ogg"], input=p, check=True)


def sfx():
    S = {}
    # WHOMP: silence happens in the game; this is the deep hit, body and dust tail.
    w = sweep(1.6, 120, 27, 1.4) * env(1.6, .003, 4.5) * 1.3
    w = np.tanh(add(w, filt(white(.12), 900) * env(.12, .001, 6) * .9) * 1.8)
    S["whomp"] = verb(add(w, filt(white(1.4), 500) * env(1.4, .05, 5) * .35), 1.4, .22)
    S["whomp_small"] = verb(add(sweep(.35, 900, 260) * env(.35, .002, 6), filt(white(.1), 3000, "high") * env(.1) * .2), .5, .25)
    x = t(.9); S["charge"] = np.sin(2 * np.pi * np.cumsum(70 + 420 * (x / .9) ** 2) / SR) * (x / .9) + filt(white(.9), 1800) * (x / .9) ** 3 * .25
    S["step"] = filt(white(.12), 700) * env(.12, .002, 6)
    S["boom_step"] = add(sweep(.9, 75, 28) * env(.9, .004, 5), filt(white(.7), 350) * env(.7, .01, 5) * .5)
    S["jump"] = filt(white(.18), (400, 1500), "band") * env(.18, .02, 4)
    S["land"] = add(filt(white(.2), 420) * env(.2, .002, 6), sweep(.2, 110, 50) * env(.2) * .8)
    S["grapple"] = sweep(.22, 2400, 500) * env(.22) * .5 + filt(white(.22), 3000, "high") * env(.22) * .4
    S["pocket"] = sweep(.2, 300, 1100, .4) * env(.2, .01, 4)
    S["unpocket"] = sweep(.2, 1100, 300, .4) * env(.2, .01, 4)
    S["ui"] = np.sin(2 * np.pi * 880 * t(.06)) * env(.06)
    S["ping"] = verb(np.sin(2 * np.pi * 1318 * t(.5)) * env(.5, .002, 6), .6, .3)
    S["deny"] = np.sign(np.sin(2 * np.pi * 150 * t(.18))) * env(.18, .01, 2) * .5
    h = sum(np.sign(np.sin(2 * np.pi * f * t(.45))) for f in (392, 494)); S["honk"] = filt(h, 2200) * np.minimum(1, (.45 - t(.45)) * 20)
    x = t(.55); coo = np.sin(2 * np.pi * np.cumsum(330 + 60 * np.sin(2 * np.pi * 2.2 * x) + 9 * np.sin(2 * np.pi * 26 * x)) / SR)
    S["coo"] = coo * np.sin(np.pi * x / .55) ** .6
    x = t(1.1); f = 480 + 260 * np.sin(np.pi * x / 1.1); m = sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR) / k for k in (1, 2, 3, 4))
    S["meow"] = filt(m, 2600) * np.sin(np.pi * x / 1.1) ** .7
    S["flap"] = filt(white(.22), 600) * np.sin(np.pi * t(.22) / .22) ** 2
    S["splash"] = filt(white(.7), (500, 4000), "band") * env(.7, .01, 5)
    S["crash"] = add(filt(white(.8), 2500) * env(.8, .001, 6), sum(np.sin(2 * np.pi * f * t(.8)) for f in (523, 817, 1271, 1733)) * env(.8, .001, 8) * .2)
    S["thunder"] = verb(filt(white(2.6), 180, o=3) * env(2.6, .01, 4), 2.0, .4)
    S["squeak"] = np.sin(2 * np.pi * np.cumsum(1300 + 500 * np.sin(np.pi * t(.22) / .22)) / SR) * np.sin(np.pi * t(.22) / .22)
    x = t(.8); S["trombone"] = filt(sum(np.sin(2 * np.pi * np.cumsum((233 - 60 * x) * k) / SR) / k for k in range(1, 9)), 1800) * np.minimum(1, (.8 - x) * 12) * np.minimum(1, x * 40)
    S["cash"] = add(np.sin(2 * np.pi * 1568 * t(.5)) * env(.5, .001, 7), np.sin(2 * np.pi * 2093 * t(.6)) * env(.6, .001, 7), .09)
    S["laser"] = sweep(.15, 1800, 900) * env(.15, .002, 4) * .5
    S["strike"] = verb(sum(np.roll(filt(white(.4), (700, 2600), "band") * env(.4, .001, 14), int(SR * d)) for d in (0, .03, .05, .09, .13)), .8, .3)
    S["bell"] = verb(sum(np.sin(2 * np.pi * 220 * r * t(3)) * env(3, .002, 4 + r) / r for r in (1, 2.0, 2.4, 3.0, 4.5)), 1.5, .3)
    # Interface and trick sounds: soft, short and pitched, so menus feel like toys.
    tick = lambda f, d: np.sin(2 * np.pi * f * t(d)) * env(d, .002, 7)
    def tune(notes, gap, d, wet=.25):
        out = np.zeros(1)
        for i, n in enumerate(notes): out = add(out, tick(440 * 2 ** ((n - 69) / 12), d) + .3 * tick(880 * 2 ** ((n - 69) / 12), d), i * gap)
        return verb(out, .9, wet)
    S["hover"] = tick(620, .035) * .5
    S["pop"] = sweep(.09, 260, 900, .5) * env(.09, .003, 4)
    S["blip"] = (tick(520, .07) + .4 * tick(1040, .07))
    S["boing"] = np.sin(2 * np.pi * np.cumsum(180 + 160 * t(.45) / .45 + 45 * np.sin(2 * np.pi * 14 * t(.45)) * np.exp(-6 * t(.45))) / SR) * env(.45, .004, 4)
    S["sparkle"] = tune([84, 88, 91, 96], .05, .35, .35)
    S["fanfare"] = tune([67, 72, 76, 79, 84], .09, .6, .3)
    S["trick"] = tune([76, 83], .06, .3)
    S["levelup"] = tune([60, 64, 67, 72, 76, 79, 84], .07, .7, .35)
    S["dash"] = sweep(.28, 1200, 200, .6) * env(.28, .01, 4) * .6
    S["slam"] = np.tanh(sweep(.6, 160, 34) * env(.6, .002, 5) * 1.8)
    x = t(4.2); gl = 150 + 70 * np.sin(2 * np.pi * x / 4.2) - 45 * (x / 4.2) ** 2 + 5 * np.sin(2 * np.pi * 5 * x)
    S["whale"] = verb(sum(np.sin(2 * np.pi * np.cumsum(gl * k) / SR) / k ** 1.7 for k in (1, 2, 3)) * np.sin(np.pi * x / 4.2) ** 1.3, 2.5, .45)
    x = t(8 * .5); beat = np.zeros(len(x))
    for i in range(8):
        beat = add(beat, sweep(.22, 140, 45) * env(.22, .002, 6), i * .5)
        beat = add(beat, filt(white(.06), 6000, "high") * env(.06, .001, 7) * .35, i * .5 + .25)
        beat = add(beat, tick(440 * 2 ** (([50, 50, 53, 50, 55, 55, 53, 48][i] - 69) / 12), .24) * .55, i * .5 + .125)
    S["party"] = beat[:4 * SR]
    L = {}  # seamless loops: noise made periodic by filtering in the frequency domain
    def pnoise(d, lo, hi, p=0.0):
        n = int(d * SR); f = np.fft.rfftfreq(n, 1 / SR); s = np.fft.rfft(rng.standard_normal(n))
        s *= ((f > lo) & (f < hi)) / np.maximum(f, 1) ** p; y = np.fft.irfft(s, n); return y / np.abs(y).max()
    L["wind"] = pnoise(6, 60, 900, .9); L["rain"] = pnoise(5, 900, 12000, .25)
    L["city"] = pnoise(8, 40, 500, .8) + pnoise(8, 200, 1800, .7) * .3
    n4 = 4 * SR; x = np.arange(n4) / SR
    L["engine"] = sum(np.sin(2 * np.pi * 55 * k * x + k) / k for k in range(1, 9)) * (1 + .3 * np.sin(2 * np.pi * 13.75 * x)) + pnoise(4, 50, 900, .5) * .6
    L["water"] = pnoise(6, 200, 3500, .6) * (1 + .4 * np.sin(2 * np.pi * x[:0].size + 2 * np.pi * np.arange(6 * SR) / SR / 3))
    return S, L


NOTE = lambda m: 440 * 2 ** ((m - 69) / 12)
BPM = 96; BEAT = 60 / BPM; BARS = 8; LEN = int(BARS * 4 * BEAT * SR)
CH = [(50, (62, 65, 69, 72)), (46, (58, 62, 65, 69)), (53, (60, 65, 69, 72)), (48, (60, 64, 67, 71)),
      (50, (62, 65, 69, 76)), (43, (58, 62, 67, 70)), (46, (58, 62, 65, 72)), (45, (57, 61, 64, 67))]


def put(buf, x, beat):
    i = int(beat * BEAT * SR); idx = (i + np.arange(len(x))) % LEN; np.add.at(buf, idx, x)


def tone(m, beats, kind):
    d = beats * BEAT; x = t(d + .25); f = NOTE(m); rel = np.clip((d + .25 - x) / .25, 0, 1)
    if kind == "strings":
        y = sum(filt(((x * f * dt) % 1) * 2 - 1, 1500) for dt in (.996, 1, 1.004)); return y * np.minimum(x / .5, 1) * rel * .25
    if kind == "brass":
        y = sum(np.sin(2 * np.pi * f * k * x) / k * np.minimum(1, x * 14 / k) for k in range(1, 10)); return y * rel * .5
    if kind == "bass": return np.tanh(sum(np.sin(2 * np.pi * f * k * x) / k for k in (1, 2, 3)) * 1.4) * np.exp(-2.2 * x) * rel
    if kind == "pluck": return (np.sin(2 * np.pi * f * x) + .4 * np.sin(4 * np.pi * f * x)) * np.exp(-6 * x) * np.minimum(x * 400, 1)
    if kind == "box": return (np.sin(2 * np.pi * f * x) + .5 * np.sin(2 * np.pi * f * 2.76 * x) * np.exp(-9 * x) + .25 * np.sin(2 * np.pi * f * 5.4 * x) * np.exp(-16 * x)) * np.exp(-4.5 * x) * np.minimum(x * 900, 1)
    if kind == "choir":
        vib = 1 + .004 * np.sin(2 * np.pi * 5 * x); y = sum(np.sin(2 * np.pi * np.cumsum(f * k * vib) / SR) * a for k, a in ((1, 1), (2, .5), (3, .35), (4, .1))); return y * np.minimum(x / .7, 1) * rel * .5


MEL = [(0, 74, 1.5), (1.5, 77, .5), (2, 81, 2), (4, 79, 1.5), (5.5, 77, .5), (6, 74, 2), (8, 72, 1), (9, 74, 1), (10, 77, 2), (12, 76, 3),
       (16, 74, 1.5), (17.5, 77, .5), (18, 84, 2), (20, 82, 1.5), (21.5, 79, .5), (22, 77, 2), (24, 74, 1), (25, 77, 1), (26, 81, 2), (28, 79, 1.5), (29.5, 76, .5), (30, 73, 2)]


def music():
    M = {k: np.zeros(LEN) for k in ("pad", "bass", "pluck", "drums", "brass", "choir", "box")}
    for b, (root, ch) in enumerate(CH):
        for m in ch: put(M["pad"], tone(m - 0, 4, "strings"), b * 4)
        for k in (0, 1.5, 2.5, 3.5): put(M["bass"], tone(root - 12, .9, "bass"), b * 4 + k)
        for i in range(8): put(M["pluck"], tone(ch[(i * 3) % 4] + (12 if i % 3 == 0 else 0), .5, "pluck") * (.6 + .4 * (i % 2 == 0)), b * 4 + i * .5)
        for m in (root - 12, root, ch[1], ch[2]): put(M["brass"], tone(m, 1.4, "brass"), b * 4); put(M["brass"], tone(m, .4, "brass") * .7, b * 4 + 2.5)
        for m in ch[:3]: put(M["choir"], tone(m + 12, 4, "choir"), b * 4)
        for i in range(8): put(M["box"], tone(ch[i % 4] + 12, .5, "box") * .35, b * 4 + i * .5)
        for q in range(4):
            if q in (0, 2): put(M["drums"], sweep(.4, 130, 42) * env(.4, .002, 6) * 1.2, b * 4 + q)
            if q in (1, 3): put(M["drums"], filt(white(.2), (900, 6000), "band") * env(.2, .001, 6) * .5, b * 4 + q)
            for e in (0, .5): put(M["drums"], filt(white(.05), 7000, "high") * env(.05) * .22, b * 4 + q + e)
        put(M["drums"], sweep(.7, 85, 45) * env(.7, .002, 5), b * 4 + 3.5)
    for bt, m, d in MEL: put(M["box"], tone(m + 12, d, "box"), bt); put(M["brass"], tone(m - 12, d, "brass") * .8, bt)
    return {k: verb(x, 1.6, .28, True) for k, x in M.items()}


if __name__ == "__main__":
    os.makedirs(f"{ROOT}/audio", exist_ok=True)
    noise_png(); S, L = sfx(); M = music()
    with ThreadPoolExecutor(4) as ex:
        jobs = [ex.submit(save, k, x) for k, x in S.items()] + [ex.submit(save, k, x, True, .6) for k, x in L.items()]
        jobs += [ex.submit(save, "mus_" + k, x, True, .7) for k, x in M.items()]
        [j.result() for j in jobs]
    print(len(S) + len(L) + len(M), "sounds baked")
