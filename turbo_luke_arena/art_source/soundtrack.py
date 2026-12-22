#!/usr/bin/env python3
"""Plays, mixes and saves the opening film's soundtrack -> turbo_luke/art/intro.ogg
Every sound is made here from scratch at 130 beats a minute; the cuts in intro.gd land on the beat.
Prints the mouth shapes for SPEECH in intro.gd as well."""
import os, sys
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "..", "turbo_luke", "art", "intro.ogg")
SR = 44100; B = 60 / 130; END = 31 * B; LONG = END + 3.6; N = int(LONG * SR); rng = np.random.default_rng(7)
CUTS = [0, 7 * B, 14 * B, 19 * B, 23 * B]; GOGGLES = 15 * B; CREST = CUTS[4] + .30; WALL = CREST + 1.17; LAND = CREST + 2.6
SPOKEN = [("stella_1", .16), ("stella_2", 7 * B + .14), ("luke_1", GOGGLES + .30)]
hz = lambda n: 440 * 2 ** ((n - 69) / 12)

class Track:
    def __init__(s): s.a = np.zeros((N, 2))
    def put(s, at, x, vol=1.0, pan=0.0):
        i = int(round(at * SR)); x = np.asarray(x, float)
        if x.ndim == 1: g = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)]) * 1.4142; x = x[:, None] * g
        if i < 0: x = x[-i:]; i = 0
        k = min(len(x), N - i)
        if k > 0: s.a[i:i + k] += x[:k] * vol
def filt(x, kind, f, order=2): return sosfilt(butter(order, np.asarray(f) / (SR / 2), kind, output="sos"), x, axis=0)
def T(d): return np.arange(int(d * SR)) / SR
def saw(f, d=0.0, ph=0.0):
    """band-limited, so high notes stay clean. f can be a glide, sample by sample"""
    f = np.full(int(d * SR), float(f)) if np.isscalar(f) else np.asarray(f, float); dt = f / SR; p = (ph + np.cumsum(dt)) % 1; y = 2 * p - 1
    a = p < dt; y = y - np.where(a, 2 * p / dt - (p / dt) ** 2 - 1, 0); b = p > 1 - dt; q = (p - 1) / dt; return y - np.where(b, q * q + 2 * q + 1, 0)
def pulse(f, d=0.0, w=.5, ph=0.0): return (saw(f, d, ph) - saw(f, d, ph + w)) * .5
def adsr(d, a, dc, s, r):
    t = T(d + r); e = np.interp(t, [0, a, a + dc, max(d, a + dc + 1e-4), d + r], [0, 1, s, s, 0]); return e
def noise(d, stereo=False): return rng.standard_normal((int(d * SR), 2)) if stereo else rng.standard_normal(int(d * SR))
def sweep(x, f0, f1, width=.8, bits=48):
    """noise pushed through a moving band"""
    n = len(x); o = np.zeros_like(x); st = None; k = max(n // bits, 1); w = np.hanning(2 * k)
    for i in range(-1, n // k + 1):
        a, b = max(i * k, 0), min((i + 2) * k, n)
        if b - a < 64: continue
        f = f0 * (f1 / f0) ** (np.clip((i + 1) * k / n, 0, 1)); y = filt(x[max(a - 600, 0):b], "band", [f / (1 + width), min(f * (1 + width), SR * .45)], 1)[-(b - a):]; g = w[a - i * k:b - i * k]; o[a:b] += y * (g[:, None] if x.ndim > 1 else g)
    return o

# ---------------------------------------------------------------- drums
def kick(hard=1.0): t = T(.42); return np.tanh(np.sin(2 * np.pi * np.cumsum(46 + 150 * np.exp(-t * 34)) / SR) * np.exp(-t * 7.5) * 1.8 * hard) + filt(noise(.42), "high", 2500) * np.exp(-t * 260) * .25
def snare(gate=.20):
    """the big gated one"""
    t = T(.6); body = np.sin(2 * np.pi * np.cumsum(185 + 90 * np.exp(-t * 40)) / SR) * np.exp(-t * 18) * .9; n = noise(.6, True); n = filt(n, "band", [900, 9500]) * (np.exp(-t * 9) * .8 + .28 * (t < gate) * np.interp(t, [0, gate - .02, gate], [1, .8, 0]))[:, None]; return body[:, None] + n * .85
def tom(n): t = T(.5); return np.tanh(np.sin(2 * np.pi * np.cumsum(hz(n) * (1 + .9 * np.exp(-t * 26))) / SR) * np.exp(-t * 7) * 1.5) + filt(noise(.5), "band", [300, 3000]) * np.exp(-t * 30) * .25
def hat(open_=False): t = T(.22 if open_ else .06); return filt(noise(len(t) / SR), "high", 7500) * np.exp(-t * (16 if open_ else 75))
def crash(d=2.6): t = T(d); return filt(noise(d, True), "high", 3800) * (np.exp(-t * 2.0) * .8 + np.exp(-t * 14) * .5)[:, None]
def boom(d=2.0, f=38): t = T(d); return np.tanh(np.sin(2 * np.pi * np.cumsum(f + 70 * np.exp(-t * 9)) / SR) * np.exp(-t * 2.1) * 2.0) + filt(noise(d), "low", 260) * np.exp(-t * 4.5) * 2.2
def rush(d, f0, f1, shape): x = sweep(noise(d, True), f0, f1); x /= np.abs(x).max() + 1e-9; return x * shape(np.linspace(0, 1, len(x)))[:, None]

def chord_at(b):
    for at, root, notes in reversed(SONG):
        if b >= at - 1e-6: return root, notes
SONG = [(0, 33, [45, 52, 57, 59, 60, 64]), (7, 29, [41, 48, 57, 60, 64]), (10.5, 31, [43, 50, 55, 59, 62]), (14, 33, [45, 52, 57, 62]), (19, 33, [45, 52, 57, 60, 64]), (21, 29, [41, 48, 57, 60, 65]), (22, 31, [43, 50, 59, 62, 67]), (23, 29, [41, 48, 55, 57, 60, 64]), (26.4, 31, [43, 50, 55, 59, 62, 64]), (31, 33, [45, 52, 57, 61, 64, 69])]

def main():
    pad, bass, arp, lead, drums, fx, talk = (Track() for _ in range(7)); wet = Track(); q = B / 4
    # ---- pad: seven voices a note, drifting against each other
    for i, (b0, root, notes) in enumerate(SONG):
        b1 = SONG[i + 1][0] if i + 1 < len(SONG) else b0 + 6.0; d = (b1 - b0) * B; r = .35 if b0 < 31 else 1.6; v = {0: .55, 7: .85, 10.5: .95, 14: .38, 19: .85, 21: .85, 22: .9, 23: 1.15, 26.4: 1.2, 31: 1.25}[b0]; e = adsr(d, {0: .9, 14: .5}.get(b0, .06), .4, .82, r)
        x = np.zeros((len(e), 2))
        for n in notes:
            for k in range(5): det = (k - 2) * .0042 + rng.normal(0, .0007); y = saw(np.full(len(e), hz(n) * (1 + det)), 0, rng.random()); pn = (k - 2) / 2.4; x += y[:, None] * np.array([1 - max(pn, 0), 1 + min(pn, 0)]) * .06
        t = np.linspace(0, 1, len(e))[:, None]; dark, bright = filt(x, "low", 700), filt(x, "low", 4200); open_ = {0: .15 + .3 * t, 7: .4 + .2 * t, 10.5: .5 + .5 * t, 14: .10 + 0 * t}.get(b0, .75 + 0 * t); x = dark * (1 - open_) + bright * open_
        if b0 in (23, 26.4): voice = sum(filt(x, "band", [f * .88, f * 1.12]) * g for f, g in ((620, 1.6), (1080, 1.2), (2500, .5))); x = x * .55 + voice * 1.2  # a choir, more or less
        pad.put(b0 * B, x * e[:, None], v)
    # ---- bass: sixteenths
    for i in range(int(31 * 4)):
        b = i / 4
        if 14 <= b < 17 or 23 <= b < 29.25: continue
        root, _ = chord_at(b); oct_ = 12 if i % 4 == 2 and b >= 7 else 0; d = q * .92; x = saw(hz(root + oct_), d) * .6 + pulse(hz(root - 12 + oct_), d, .5) * .45 + saw(hz(root + oct_) * 1.006, d, .3) * .5; t = T(d)[:len(x)]; push = np.interp(b, [0, 7, 14, 17, 19, 23, 29.25, 31], [.25, .55, .8, .2, .8, 1, .5, 1]); e = np.exp(-t * 15) * push
        y = filt(x, "low", 240) * (1 - e) + filt(x, "low", 1900) * e; y *= np.interp(t, [0, .003, d - .012, d], [0, 1, .75, 0]); bass.put(b * B, y, np.interp(b, [0, 2, 7, 14, 17, 19, 29.25, 31], [.30, .5, .75, .8, .35, .95, .45, .95]))
    for b0, d, n, v in ((14, 3.0, 33, .5), (23, 3.4, 29, .8), (26.4, 2.85, 31, .8), (31, 5.0, 33, 1.0)): t = T(d * B + .5); f = hz(n); x = (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f / 2 * t) + .25 * filt(saw(np.full(len(t), f)), "low", 500)) * np.interp(t, [0, .03, d * B, d * B + .5], [0, 1, .8 if b0 < 31 else .2, 0]); bass.put(b0 * B, x, v * .8)
    # ---- arpeggio
    for i in range(int(31 * 4)):
        b = i / 4
        if 14 <= b < 19 or b >= 29.25: continue
        slow = 23.65 <= b < 29.25
        if slow and i % 2: continue
        _, notes = chord_at(b); s = [n + 12 for n in notes[-4:]] + [notes[-1] + 24, notes[-3] + 24]; n = s[(i * (5 if i % 8 > 4 else 1)) % len(s)]; d = .16 if not slow else .5; x = filt(pulse(hz(n), d, .32) + .4 * pulse(hz(n) * 1.004, d, .2), "low", 5200 if not slow else 2600) * np.exp(-T(d) * (17 if not slow else 7)); arp.put(b * B, x, np.interp(b, [0, 7, 14, 19, 23], [.16, .34, .55, .5, .42]) * (1 if i % 4 else 1.25), .55 * np.sin(i * 1.7))
    # ---- the tune: an octave's leap, saved for the jump
    TUNE = [(19, .5, 69), (19.5, 1.0, 76), (20.5, .25, 74), (20.75, .25, 72), (21, .75, 72), (21.75, .25, 69), (22, .5, 71), (22.5, .5, 74), (23, 3.4, 81), (26.4, 1.6, 79), (28.0, 1.25, 83), (29.25, .25, 74), (29.5, .25, 76), (29.75, .25, 79), (30, .25, 81), (30.25, .25, 79), (30.5, .5, 83), (31, 4.0, 81), (7, 1.5, 64), (8.5, 2.0, 65), (10.5, 1.5, 67), (12, 2.0, 71)]
    was = 69
    for b0, d, n in TUNE:
        D = d * B; t = T(D + .25); g = hz(was) * (hz(n) / hz(was)) ** np.clip(t / .05, 0, 1) if b0 > 19 else hz(n) * np.ones(len(t)); vib = 1 + .006 * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - .25) / .5, 0, 1); f = g * vib; x = saw(f) + saw(f * 1.007, 0, .4) + .6 * pulse(f * .5, 0, .4)
        soft = b0 < 14; x = filt(x, "low", 1500 if soft else 4600); e = np.interp(t, [0, .012 if not soft else .15, D * .9, D + .25], [0, 1, .85 if b0 < 31 else .35, 0]); lead.put(b0 * B, x * e, .13 if soft else .30); was = n
        if b0 == 31: lead.put(b0 * B, filt(saw(hz(76) * (1 + .005 * np.sin(2 * np.pi * 5.2 * t))), "low", 4000) * e, .20)
    # ---- drums
    D = drums.put; K, S, H, O = kick(), snare(), hat(), hat(True)
    for b in range(0, 7): D(b * B, filt(K, "low", 900), .34 + .03 * b)
    for i in range(6, 28): D(i * B / 2, H, .10 if i < 14 else .17, .35)
    for b in range(7, 14): D(b * B, K, .72)
    for b in (8, 10, 12): D(b * B, S, .46)
    for i, n in enumerate([50, 50, 47, 47, 43, 43, 40, 40]): D((13 + i / 8) * B, tom(n), .42, .5 - i * .14)
    for i in range(16): u = i / 16; D((17 + u * 2) * B, snare(.09), .06 + .30 * u ** 1.6)
    for i in range(8): D((18.5 + i / 16) * B, snare(.06), .16 + .02 * i)
    for b in (19, 19.75, 20.5, 21, 21.75, 22.5, 22.75): D(b * B, K, .95)
    for b in (20, 22): D(b * B, S, .80)
    for i in range(16): D((19 + i / 4) * B, O if i % 4 == 2 else H, .26 if i % 4 == 2 else .20, .3)
    for i, n in enumerate([52, 52, 50, 47, 47, 45, 43]): D((29.25 + i / 4) * B, tom(n), .55 + .05 * i, .6 - i * .2)
    for b in (30, 30.5, 30.75): D(b * B, S, .5)
    for b, v in ((7, .30), (19, .55), (23, .45), (31, .75)): D(b * B, crash(3.4 if b == 31 else 2.2), v)
    D(31 * B, kick(1.4), 1.1); D(31 * B, snare(.32), .95); D(31.5 * B, tom(40), .6, -.3); D(31.75 * B, tom(38), .7, .3); D(32 * B, kick(1.3), .9); D(32 * B, S, .55)
    # ---- noises off
    F = fx.put; F(0, boom(2.4), .50); F(14 * B, boom(2.0, 34), .45); F(19 * B, boom(1.4), .55); F(CREST, boom(3.0, 30), .85); F(WALL, boom(3.0, 34), 1.05); F(LAND, boom(1.2, 44), .55); F(31 * B, boom(3.2, 36), .95)
    for c in CUTS[1:]: F(c - .24, rush(.55, 700, 5200, lambda u: np.sin(np.pi * u ** .8) ** 2), .30)
    F(17 * B, rush(2 * B, 300, 7000, lambda u: u ** 2.6), .42); F(LAND - .55, rush(.62, 500, 6000, lambda u: u ** 3), .45)
    # her radio
    t = T(.09); chirp = np.sin(2 * np.pi * 1800 * t) * np.hanning(len(t)); F(.02, chirp, .16); F(.12, np.sin(2 * np.pi * 2400 * T(.05)) * np.hanning(len(T(.05))), .13); F(14 * B - .16, filt(noise(.16), "band", [900, 4200]) * np.linspace(1, .2, int(.16 * SR)), .10)
    st = filt(noise(14 * B), "band", [700, 3600]) * (.5 + .5 * np.abs(filt(rng.standard_normal(int(14 * B * SR)), "low", 3)) / .02).clip(0, 1.4); F(0, st * np.interp(np.arange(len(st)) / SR, [0, .2, 14 * B - .2, 14 * B], [0, 1, 1, 0]), .012)
    # goggles: a snap, a ring of glass and steel
    t = T(.9); ping = sum(np.sin(2 * np.pi * f * t + 1.2 * np.sin(2 * np.pi * f * .37 * t)) * np.exp(-t * d) * a for f, d, a in ((1420, 9, .5), (2310, 13, .4), (3870, 18, .3), (640, 22, .7))); F(GOGGLES, ping, .24); F(GOGGLES, filt(noise(.08), "band", [1500, 7000]) * np.exp(-T(.08) * 60), .5); F(GOGGLES, kick(.8), .55)
    # turbines winding up, howling, then dragged down into slow motion and let go again
    def engine(t0, t1, pitch, loud, rough):
        t = np.arange(int((t1 - t0) * SR)) / SR; f = np.interp(t + t0, *pitch); ph = 2 * np.pi * np.cumsum(f) / SR; w = sum(np.sin(ph * k + p) * a for k, p, a in ((1, 0, .5), (2.01, 1, .30), (3.02, 2, .16), (5.03, 3, .08))); w = w * (1 + .12 * np.sin(2 * np.pi * 31 * t)); r = rng.standard_normal((len(t), 2)); lo, hi = filt(r, "low", 220) * 5.0, filt(r, "band", [350, 2600]) * .9; flutter = 1 + .35 * filt(rng.standard_normal(len(t)), "low", 18) / .03 * .3; x = w[:, None] * .22 + (lo + hi) * np.clip(flutter, .4, 1.7)[:, None] * np.interp(t + t0, *rough)[:, None]; return x * np.interp(t + t0, *loud)[:, None]
    X = CUTS[3]; F(GOGGLES + .15, engine(GOGGLES + .15, LAND + 3.2, ([GOGGLES, X, X + .8, CUTS[4], CREST, CREST + .5, LAND - .25, LAND, LAND + .7, LAND + 3], [160, 1150, 1500, 1750, 1900, 520, 480, 1700, 1500, 620]), ([GOGGLES, GOGGLES + .5, X - .05, X, CUTS[4], CREST, CREST + .5, WALL + .6, LAND - .25, LAND, END, END + .5, END + 3.0], [0, .05, .20, .40, .46, .55, .28, .26, .24, .62, .46, .16, 0]), ([GOGGLES, X, CREST, CREST + .5, LAND, END], [.10, .55, .75, .60, .85, .7])), .80)
    for i in range(7): F(WALL + i * .058 + rng.uniform(0, .02), filt(noise(.9), "band", [120, 2200 - i * 120]) * np.exp(-T(.9) * 6), .30, rng.uniform(-.6, .1))  # their bikes, piling in
    # ---- voices
    said, said_fast = {}, {}; duck = np.zeros(N)
    for name, at in SPOKEN:
        p = f"{HERE}/voices/{name}.wav"
        if not os.path.exists(p): continue
        x, sr = sf.read(p); x = x.mean(1) if x.ndim > 1 else x; g = np.gcd(sr, SR); x = resample_poly(x, SR // g, sr // g); x = x / np.abs(x).max(); env = np.sqrt(filt(x ** 2, "low", 14).clip(0)); said[name] = (at, env); said_fast[name] = np.sqrt(filt(x ** 2, "low", 24).clip(0)); k = int(at * SR); duck[k:k + len(env)] = np.maximum(duck[k:k + len(env)], np.clip(env[:N - k] * 6, 0, 1))
        x = np.tanh(x * 2.2) / np.tanh(2.2); radio = filt(filt(np.tanh(x * 3) * .6, "high", 380), "low", 3600, 3); x = filt(x, "high", 110); x = radio * .62 + x * .55 if name.startswith("stella") else x * 1.0 + filt(x, "band", [120, 320]) * .35
        talk.put(at, x, .82 if name.startswith("stella") else .86)
    duck = filt(np.concatenate([duck, np.zeros(4000)]), "low", 6)[1800:1800 + N].clip(0, 1)[:, None]
    # ---- the mix: everything breathes with the kick, and gives way to the voices
    pump = np.ones(N)
    for b in list(range(7, 14)) + [19, 19.75, 20.5, 21, 21.75, 22.5]: i = int(b * B * SR); k = int(.24 * SR); pump[i:i + k] = np.minimum(pump[i:i + k], np.linspace(.42, 1, k) ** .8)
    pump = pump[:, None]; slow = (np.interp(np.arange(N) / SR, [CREST, CREST + .25, LAND - .3, LAND], [0, 1, 1, 0]))[:, None]
    def under(x): return x * (1 - slow) + filt(x, "low", 750) * slow * 1.15  # the world goes under water while he hangs there
    ir = noise(2.6, True) * np.exp(-T(2.6) * 2.7)[:, None]; ir = filt(filt(ir, "low", 6500), "high", 260); ir[:int(.018 * SR)] = 0; ir /= np.sqrt((ir ** 2).sum(0)); echo = lambda x, d, g, n=4: sum(np.roll(np.pad(x, ((0, 0), (0, 0))), int(d * SR) * (i + 1), axis=0) * (np.arange(N) >= int(d * SR) * (i + 1))[:, None] * g ** (i + 1) * np.array([1, .6] if i % 2 else [.6, 1]) for i in range(n))
    arp_ = under(arp.a) * pump; arp_ = arp_ + echo(arp_, B * .75, .42); lead_ = lead.a + echo(lead.a, B * .75, .34); send = lead_ * .34 + pad.a * .16 + arp_ * .22 + drums.a * .13 + fx.a * .05 + talk.a * .035; room = np.stack([fftconvolve(send[:, c], ir[:, c])[:N] for c in (0, 1)], 1)
    gave = 1 - .64 * duck; music = (pad.a * pump * 1.15 + under(bass.a) * pump * .66 + arp_ * .76 + lead_ * .74 + room * .80) * gave + drums.a * .60 * (1 - .62 * duck)
    m = music * 1.0 + fx.a * .62 * (1 - .50 * duck) + talk.a * 1.22; m = filt(m, "high", 28); m = np.tanh(m * 1.05 * .82) / .92; m[-int(1.2 * SR):] *= np.linspace(1, 0, int(1.2 * SR))[:, None] ** 1.5; m *= .89 / np.abs(m).max()
    sf.write("/tmp/intro.wav", m, SR, subtype="PCM_16"); os.makedirs(os.path.dirname(OUT), exist_ok=True)
    if os.system(f"ffmpeg -loglevel error -y -i /tmp/intro.wav -c:a libvorbis -q:a 6 '{OUT}'"): sys.exit("ffmpeg failed")
    rms = lambda a, b: 20 * np.log10(np.sqrt((m[int(a * SR):int(b * SR)] ** 2).mean()) + 1e-9); names = ["her 1", "her 2", "goggles", "chase", "leap", "title"]; ed = CUTS + [END, LONG]
    print(f"{LONG:.2f}s, cuts at", [round(c, 3) for c in CUTS + [END]], "goggles", round(GOGGLES, 3), "crest", round(CREST, 3)); print({n: round(float(rms(ed[i], ed[i + 1])), 1) for i, n in enumerate(names)}, os.path.getsize(OUT) // 1024, "KB")
    for c, k in ((pad.a * pump * 1.15, "pad"), (bass.a * .66, "bass"), (arp_ * .76, "arp"), (lead_ * .74, "lead"), (drums.a * .60, "drums"), (fx.a * .62, "fx"), (talk.a * 1.12, "voice"), (room * .8, "room")): print(f"  {k:6}", [round(float(20 * np.log10(np.sqrt((c[int(a * SR):int(b * SR)] ** 2).mean()) + 1e-6)), 1) for a, b in zip(ed[:-1], ed[1:])])
    # ---- which mouth, 24 times a second: 0 shut, 1 half, 2 open
    for name, (at, env) in said.items():
        e2 = said_fast[name]; s = np.array([e2[int(i * SR / 24):int((i + 1) * SR / 24)].mean() for i in range(int(len(e2) / SR * 24))]); top = np.percentile(s, 92); near = np.array([s[max(i - 5, 0):i + 6].max() for i in range(len(s))]); was_ = -1; m_ = [0 if v < top * .14 or v < n_ * .30 else 1 if v < n_ * .74 else 2 for v, n_ in zip(s, near)]
        for i in range(1, len(m_) - 1): m_[i] = m_[i - 1] if m_[i] != m_[i - 1] and m_[i] != m_[i + 1] else m_[i]  # nothing shorter than two frames
        run = 0
        for i in range(1, len(m_)):  # a held vowel still moves
            run = run + 1 if m_[i] == was_ else 0
            was_ = m_[i]
            if was_ and run % 5 in (3, 4): m_[i] = 1 if was_ == 2 else (0 if run % 10 < 5 else 2)
        print(f'\t[{at:.2f}, "{"".join(map(str, m_))}"], # {name}')
if __name__ == "__main__": main()
