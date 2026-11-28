"""Procedural sound effects for Wrenhaven: rain layers, fire, wind, thunder and small foley.

Everything is synthesised from noise, filters and simple physical models, so every file is
original and free to use. Output: assets/audio/<group>/<name>.ogg (and a WAV master if
WAV=1 is set in the environment).

Needs NumPy, SciPy and ffmpeg.   python3 scripts/make_sounds.py
"""
import os
import subprocess
import numpy as np
from scipy import signal

SR = 44100
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(20261128)
MANIFEST = []


# ---------- building blocks ----------

def secs(n):
    return int(n * SR)


def white(n):
    return rng.standard_normal(n)


def pink(n):
    """Pink noise via the Voss-McCartney-like FFT method."""
    f = np.fft.rfft(white(n))
    k = np.arange(len(f)); k[0] = 1
    return norm(np.fft.irfft(f / np.sqrt(k), n))


def brown(n):
    b = np.cumsum(white(n)); b -= signal.savgol_filter(b, 4001 if n > 4001 else (n // 2) * 2 - 1, 1)
    return norm(b)


def norm(x, peak=1.0):
    m = np.max(np.abs(x))
    return x * (peak / m) if m > 0 else x


def bp(x, lo, hi, order=2):
    sos = signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos")
    return signal.sosfilt(sos, x, axis=0)


def lp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, fs=SR, output="sos"), x, axis=0)


def hp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, btype="high", fs=SR, output="sos"), x, axis=0)


def reson(x, f, q):
    """Two-pole resonator, for woody and ceramic bodies."""
    b, a = signal.iirpeak(f, q, fs=SR)
    return signal.lfilter(b, a, x)


def env_exp(n, tau):
    return np.exp(-np.arange(n) / (tau * SR))


def adsr(n, a, r):
    e = np.ones(n); na, nr = secs(a), secs(r)
    if na: e[:na] = np.linspace(0, 1, na) ** 2
    if nr: e[-nr:] *= np.linspace(1, 0, nr) ** 2
    return e


def smooth_rand(n, rate, lo=0.0, hi=1.0):
    """A slowly wandering control signal (for gusts and swells)."""
    k = max(2, int(n / SR * rate) + 2)
    pts = rng.random(k)
    y = np.interp(np.linspace(0, k - 1, n), np.arange(k), pts)
    y = signal.savgol_filter(y, min(n - 1 - (n % 2 == 0), 2 * (SR // 4) + 1), 2) if n > SR else y
    return lo + (hi - lo) * np.clip(y, 0, 1)


def room(x, decay=0.35, wet=0.18, size=0.02):
    """Cheap convolution reverb with a synthetic stereo impulse response."""
    n = secs(decay * 3)
    ir = np.stack([white(n), white(n)], 1) * env_exp(n, decay / 6.9)[:, None]
    ir[:secs(size)] *= np.linspace(0, 1, secs(size))[:, None]
    ir = lp(ir, 6000)
    ir /= np.sqrt(np.sum(ir ** 2, 0))
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    w = np.stack([signal.fftconvolve(x[:, c], ir[:, c])[:len(x)] for c in range(2)], 1)
    return x * (1 - wet) + w * wet * 3


def pan(x, p):
    """p from -1 (left) to 1 (right), equal power."""
    a = (p + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1)


def stereo(x):
    return x if x.ndim == 2 else np.stack([x, x], 1)


def scatter(n, rate, make, spread=1.0, jitter=1.0):
    """Drop `make()` events at random times (Poisson, `rate` per second), panned randomly."""
    out = np.zeros((n, 2))
    # a bank of variants keeps dense rain fast; each use gets its own gain
    bank = [make() for _ in range(min(240, max(8, int(rate * n / SR))))]
    t = 0.0
    while True:
        t += rng.exponential(1 / rate) * jitter + (1 - jitter) / rate
        i = int(t * SR)
        if i >= n:
            break
        ev = bank[rng.integers(len(bank))] * rng.uniform(0.6, 1.0)
        ev = pan(ev, rng.uniform(-spread, spread)) if ev.ndim == 1 else ev
        m = min(len(ev), n - i)
        out[i:i + m] += ev[:m]
    return out


def loopify(x, xfade=2.0):
    """Make x loop seamlessly: crossfade its tail into its head and drop the tail."""
    k = secs(xfade)
    head, body, tail = x[:k], x[k:-k], x[-k:]
    f = np.sqrt(np.linspace(0, 1, k))[:, None] if x.ndim == 2 else np.sqrt(np.linspace(0, 1, k))
    joined = tail * (1 - f) + head * f
    return np.concatenate([body, joined])


def save(group, name, x, desc, loop=False, peak=0.89):
    x = stereo(norm(x, peak))
    d = os.path.join(ROOT, group)
    os.makedirs(d, exist_ok=True)
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    path = os.path.join(d, name + ".ogg")
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2",
                    "-i", "-", "-c:a", "libvorbis", "-q:a", "5", path], input=pcm, check=True)
    if os.environ.get("WAV") == "1":
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2",
                        "-i", "-", path[:-4] + ".wav"], input=pcm, check=True)
    MANIFEST.append((f"{group}/{name}.ogg", round(len(x) / SR, 2), "loop" if loop else "one-shot", desc))
    print(f"  {group}/{name}.ogg  {len(x) / SR:5.1f}s")


# ---------- rain ----------

INTENSITY = {"drizzle": 0.25, "steady": 0.6, "storm": 1.0}


def drop_slate():
    """A raindrop on slate: a short, crisp tick with a little body."""
    n = secs(0.03)
    x = white(n) * env_exp(n, rng.uniform(0.0015, 0.004))
    x = bp(x, rng.uniform(1500, 2600), rng.uniform(5000, 9000))
    return x * rng.lognormal(-0.6, 0.6)


def drop_glass():
    """A drop on glass: a bright tick plus a tiny ringing partial."""
    n = secs(0.05)
    x = hp(white(n) * env_exp(n, 0.0012), 2500)
    f = rng.uniform(3500, 6500)
    x += 0.25 * np.sin(2 * np.pi * f * np.arange(n) / SR) * env_exp(n, 0.006)
    return x * rng.lognormal(-0.9, 0.7)


def drip_sill():
    """A heavier drip from the lintel onto a wooden sill: a soft thud with a bubble."""
    n = secs(0.12)
    t = np.arange(n) / SR
    f0 = rng.uniform(700, 1300)
    bub = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 2.5 * t / 0.12)) / SR) * env_exp(n, 0.02)
    thud = lp(white(n), 900) * env_exp(n, 0.008)
    return (0.6 * bub + thud) * rng.uniform(0.3, 0.8)


def copper_ping():
    n = secs(0.6)
    t = np.arange(n) / SR
    f = rng.uniform(1700, 2400)
    parts = [(1.0, 1.0), (2.76, 0.5), (5.40, 0.25), (8.93, 0.12)]
    x = sum(a * np.sin(2 * np.pi * f * r * t + rng.uniform(0, 6)) * env_exp(n, 0.18 / r) for r, a in parts)
    return x * rng.uniform(0.15, 0.35)


def rain_roof(level, dur=40):
    n = secs(dur + 2)
    k = INTENSITY[level]
    body = lp(pink(n), 900 + 1500 * k) * (0.35 + 0.4 * k)
    body = stereo(body) + 0.15 * stereo(lp(brown(n), 200))
    drops = scatter(n, 400 + 3600 * k, drop_slate, spread=1.0)
    gust = smooth_rand(n, 0.15, 0.75, 1.0)[:, None] if level == "storm" else 1.0
    mix = (0.9 * norm(drops) + 0.6 * norm(body)) * gust
    return loopify(room(mix, decay=0.4, wet=0.15))


def rain_window(level, dur=40):
    n = secs(dur + 2)
    k = INTENSITY[level]
    drops = scatter(n, 40 + 500 * k, drop_glass, spread=0.8)
    drips = scatter(n, 0.6 + 3 * k, drip_sill, spread=0.6)
    pings = scatter(n, 0.15 + 0.5 * k, copper_ping, spread=0.7)
    wash = stereo(bp(pink(n), 2000, 9000)) * 0.08 * k
    mix = norm(drops) + 0.55 * norm(drips) + 0.3 * norm(pings) + wash
    if level == "storm":
        mix *= smooth_rand(n, 0.25, 0.6, 1.0)[:, None]
    return loopify(room(mix, decay=0.3, wet=0.2))


def rain_ambient(level, dur=40):
    n = secs(dur + 2)
    k = INTENSITY[level]
    l, r = pink(n), pink(n)
    x = np.stack([l, r], 1)
    x = lp(hp(x, 120), 2500 + 4000 * k)
    swell = smooth_rand(n, 0.1, 0.8, 1.0)[:, None]
    x = x * swell
    if level != "drizzle":
        x += 0.2 * stereo(lp(brown(n), 150)) * k
    return loopify(x)


# ---------- fire, wind, thunder ----------

def crackle():
    n = secs(rng.uniform(0.004, 0.02))
    x = white(n) * env_exp(n, rng.uniform(0.0008, 0.003))
    return bp(x, rng.uniform(800, 2000), rng.uniform(4000, 10000)) * rng.lognormal(-0.5, 0.8)


def pop():
    n = secs(0.08)
    x = white(n) * env_exp(n, 0.006)
    x = reson(x, rng.uniform(300, 900), 4) + 0.5 * hp(white(n) * env_exp(n, 0.002), 3000)
    return x * rng.uniform(0.6, 1.2)


def fire_loop(dur=30, size="hearth"):
    n = secs(dur + 2)
    roar = lp(brown(n), 350) * smooth_rand(n, 0.8, 0.6, 1.0)
    hiss = bp(pink(n), 2000, 7000) * 0.04
    cr = scatter(n, 25 if size == "hearth" else 10, crackle, spread=0.5)
    # crackles come in little bursts, as a log flares up
    cr *= smooth_rand(n, 1.5, 0.2, 1.0)[:, None] ** 2
    pops = scatter(n, 0.5, pop, spread=0.4)
    mix = 0.7 * stereo(norm(roar)) + stereo(hiss) + 0.8 * norm(cr) + 0.6 * norm(pops)
    return loopify(room(mix, decay=0.35, wet=0.12))


def log_settle():
    n = secs(1.6)
    t = np.arange(n) / SR
    thump = lp(white(n), 300) * env_exp(n, 0.06)
    rattle = scatter(n, 40, crackle, spread=0.3)[:, 0] * np.clip(1 - t / 1.2, 0, 1)
    embers = bp(white(n), 3000, 9000) * env_exp(n, 0.5) * 0.05
    return room(norm(thump) + 0.5 * norm(rattle) + embers, wet=0.2)


def wind_loop(dur=40):
    n = secs(dur + 2)
    out = np.zeros((n, 2))
    for c in range(2):
        x = pink(n)
        gust = smooth_rand(n, 0.2, 0.15, 1.0) ** 1.5
        centre = 250 + 700 * smooth_rand(n, 0.12)
        # a moving resonance gives the chimney moan
        y = np.zeros(n); block = 2048
        for i in range(0, n, block):
            f = centre[i]
            y[i:i + block] = bp(x[max(0, i - 4096):i + block], f * 0.8, f * 1.25)[-len(x[i:i + block]):]
        out[:, c] = y * gust + 0.3 * lp(x, 400) * gust
    return loopify(out)


def thunder(kind):
    dur = {"near": 9, "mid": 11, "far": 12}[kind]
    n = secs(dur)
    t = np.arange(n) / SR
    rumble = np.zeros(n)
    for _ in range(rng.integers(3, 6)):
        c = rng.uniform(0.3, dur * 0.5)
        w = rng.uniform(0.6, 2.2)
        rumble += np.exp(-((t - c) / w) ** 2) * rng.uniform(0.5, 1)
    rumble = np.maximum(rumble, 0) * np.exp(-t / (dur * 0.35))
    body = lp(brown(n), {"near": 400, "mid": 220, "far": 120}[kind]) * rumble
    x = norm(body)
    if kind == "near":
        crack = hp(white(secs(0.5)), 800) * env_exp(secs(0.5), 0.05)
        x[:len(crack)] += crack * 0.9
    rolls = np.stack([lp(brown(n), 90) * rumble, lp(brown(n), 90) * rumble], 1)
    return room(stereo(x) + 0.4 * norm(rolls), decay=2.5, wet=0.35)


# ---------- candles, matches, paper ----------

def match_strike():
    n = secs(2.4)
    t = np.arange(n) / SR
    scratch_n = secs(0.18)
    st = np.linspace(0, 1, scratch_n)
    scratch = bp(white(scratch_n), 1500, 7000) * (np.sin(np.pi * st) ** 0.5) * (1 + 0.8 * np.sin(2 * np.pi * 140 * st))
    flare_n = secs(0.5)
    ft = np.linspace(0, 1, flare_n)
    flare = lp(white(flare_n), 2500) * (ft ** 0.3) * np.exp(-ft * 4)
    hiss = bp(white(n), 2000, 6000) * env_exp(n, 0.8) * 0.06
    x = np.zeros(n)
    x[:scratch_n] += scratch
    i = secs(0.12); x[i:i + flare_n] += 1.3 * flare
    x[i:] += hiss[:n - i]
    x += lp(white(n), 300) * env_exp(n, 0.4) * 0.15 * (t > 0.12)
    return room(x * adsr(n, 0.002, 0.3), decay=0.3, wet=0.15)


def wick_catch():
    n = secs(0.9)
    tt = np.linspace(0, 1, n)
    puff = lp(white(n), 380) * np.sin(np.pi * np.clip(tt * 3, 0, 1)) * np.exp(-tt * 5)
    fizz = bp(white(n), 2500, 8000) * env_exp(n, 0.15) * 0.08
    return room(puff + fizz, decay=0.25, wet=0.15)


def candle_blow():
    n = secs(0.9)
    tt = np.linspace(0, 1, n)
    breath = bp(white(n), 300, 3000) * np.sin(np.pi * tt) ** 1.5
    return room(breath * 0.8, decay=0.25, wet=0.15)


def page_turn():
    n = secs(rng.uniform(0.55, 0.8))
    tt = np.linspace(0, 1, n)
    lift = smooth_rand(n, 25, 0.0, 1.0) ** 2 * np.sin(np.pi * tt) ** 0.7
    x = bp(white(n), 700, 9000) * lift
    crinkle = scatter(n, 60, lambda: hp(white(secs(0.004)) * env_exp(secs(0.004), 0.0008), 3000), spread=0.2)[:, 0]
    flap_i = int(n * rng.uniform(0.6, 0.75))
    flap = lp(white(secs(0.05)), 900) * env_exp(secs(0.05), 0.01)
    x[flap_i:flap_i + len(flap)] += 1.2 * flap[:n - flap_i]
    return room(x + 0.4 * crinkle * np.sin(np.pi * tt), decay=0.25, wet=0.12)


def book_close():
    n = secs(0.7)
    whoosh = lp(white(secs(0.12)), 1500) * np.linspace(0, 1, secs(0.12)) ** 2
    thump = reson(white(n) * env_exp(n, 0.004), 180, 3) + lp(white(n), 600) * env_exp(n, 0.015)
    x = np.zeros(n + len(whoosh)); x[:len(whoosh)] = 0.4 * whoosh; x[len(whoosh):] += norm(thump)
    return room(x, decay=0.3, wet=0.15)


def paper_handle():
    """Picking up a letter or note."""
    n = secs(0.9)
    tt = np.linspace(0, 1, n)
    x = bp(white(n), 1200, 9000) * smooth_rand(n, 18) ** 3 * np.sin(np.pi * tt)
    return room(x, decay=0.2, wet=0.1)


# ---------- body, furniture, castle ----------

def footstep(surface):
    n = secs(0.35)
    t = np.arange(n) / SR
    if surface == "fir":
        f = rng.uniform(85, 130)
        heel = np.sin(2 * np.pi * f * t) * env_exp(n, 0.025)
        board = reson(white(n) * env_exp(n, 0.006), rng.uniform(250, 420), 6)
        tick = hp(white(n) * env_exp(n, 0.0015), 2000) * 0.25
        x = heel + 0.6 * norm(board) + tick
        if rng.random() < 0.35:  # an old board answers back
            c = np.zeros(n); k = secs(0.06); cr = norm(creak_core(secs(0.25), rng.uniform(500, 800), 70))
            c[k:k + len(cr)] = cr[:n - k]
            x += 0.25 * c
    else:  # wool rug
        x = lp(white(n), 500) * env_exp(n, 0.04) + 0.2 * bp(white(n), 1500, 4000) * env_exp(n, 0.03)
    x = np.concatenate([np.zeros(secs(0.005)), x])
    return room(x * rng.uniform(0.8, 1.0), decay=0.3, wet=0.14)


def creak_core(n, f_body, rate):
    """Stick-slip friction: a train of tiny clicks at a wandering rate, through a woody body."""
    x = np.zeros(n)
    i = 0.0
    r = rate * smooth_rand(n, 3, 0.6, 1.4)
    while int(i) < n:
        k = int(i)
        x[k] = rng.uniform(0.5, 1.0)
        i += SR / max(10, r[k])
    x = reson(x, f_body, 8) + 0.5 * reson(x, f_body * 2.3, 10) + 0.2 * reson(x, f_body * 4.1, 12)
    return x * adsr(n, 0.04, 0.08)


def chair_creak():
    n = secs(rng.uniform(0.7, 1.1))
    x = creak_core(n, rng.uniform(380, 520), rng.uniform(90, 160))
    knock = lp(white(secs(0.06)), 400) * env_exp(secs(0.06), 0.01)
    x[-len(knock):] += 0.4 * norm(knock) * np.max(np.abs(x))
    return room(x, decay=0.35, wet=0.18)


def beam_creak():
    n = secs(rng.uniform(1.4, 2.4))
    x = creak_core(n, rng.uniform(160, 240), rng.uniform(30, 60))
    return room(lp(x, 1800), decay=0.9, wet=0.3)


def cloth(kind):
    dur = {"blanket": 1.6, "sheets": 1.2, "pillow": 0.6}[kind]
    n = secs(dur)
    tt = np.linspace(0, 1, n)
    shape = np.sin(np.pi * tt) ** 1.2 * smooth_rand(n, 6, 0.4, 1.0)
    lo, hi = {"blanket": (200, 2500), "sheets": (600, 7000), "pillow": (150, 1800)}[kind]
    x = bp(white(n), lo, hi) * shape
    if kind == "pillow":
        x += lp(white(n), 250) * env_exp(n, 0.06) * (tt < 0.5)
    return room(x, decay=0.25, wet=0.1)


def foghorn():
    n = secs(9)
    t = np.arange(n) / SR
    f = 98 * (1 + 0.004 * np.sin(2 * np.pi * 0.3 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = sum(np.sin(k * ph) / k ** 1.2 for k in range(1, 9))
    shape = np.clip(t / 0.8, 0, 1) ** 2 * np.clip((3.6 - t) / 0.6, 0, 1)
    x = lp(tone * shape, 700)
    return room(x, decay=4.0, wet=0.6, size=0.15)


def clock_tick(dur=16):
    n = secs(dur)
    out = np.zeros(n)
    for i, start in enumerate(np.arange(0, dur, 0.5)):
        k = secs(start)
        m = secs(0.05)
        f = 3200 if i % 2 == 0 else 2700
        tick = reson(white(m) * env_exp(m, 0.0015), f, 12) + 0.4 * reson(white(m) * env_exp(m, 0.002), 900, 6)
        out[k:k + m] += tick[:n - k]
    return room(out, decay=0.4, wet=0.25)


# ---------- tea and kitchen ----------

def ceramic(f0, decay=0.35):
    n = secs(1.2)
    t = np.arange(n) / SR
    ratios = [(1.0, 1.0), (1.93, 0.6), (2.81, 0.35), (4.17, 0.2), (5.6, 0.1)]
    x = sum(a * np.sin(2 * np.pi * f0 * r * t + rng.uniform(0, 6)) * env_exp(n, decay / r ** 0.8) for r, a in ratios)
    x += 0.4 * hp(white(n) * env_exp(n, 0.002), 3000)
    return x


def cup_clink():
    x = ceramic(rng.uniform(2300, 2800))
    if rng.random() < 0.7:
        i = secs(rng.uniform(0.07, 0.12))
        x[i:] += 0.5 * ceramic(rng.uniform(2300, 2800))[:len(x) - i]
    return room(x, decay=0.3, wet=0.15)


def spoon_stir():
    n = secs(2.2)
    out = np.zeros(n)
    for k in np.arange(0.1, 2.0, rng.uniform(0.28, 0.34)):
        i = secs(k + rng.uniform(-0.02, 0.02))
        c = ceramic(rng.uniform(3200, 3800), decay=0.08) * rng.uniform(0.25, 0.6)
        out[i:i + len(c)] += c[:n - i]
    out += bp(white(n), 400, 1800) * 0.05 * np.sin(np.pi * np.linspace(0, 1, n))
    return room(out, decay=0.3, wet=0.15)


def bubble(f_lo=400, f_hi=1400):
    n = secs(rng.uniform(0.02, 0.06))
    t = np.arange(n) / SR
    f0 = rng.uniform(f_lo, f_hi)
    f = f0 * (1 + 3 * t / (n / SR))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * env_exp(n, n / SR / 4) * rng.uniform(0.3, 1.0)


def tea_pour():
    n = secs(4.0)
    tt = np.linspace(0, 1, n)
    shape = np.clip(tt / 0.08, 0, 1) * np.clip((1 - tt) / 0.15, 0, 1)
    stream = bp(white(n), 500, 5000) * 0.25
    # as the cup fills the bubbles rise in pitch
    out = np.zeros(n); t = 0.0
    while t < 4.0:
        t += rng.exponential(1 / 90)
        i = secs(t)
        b = bubble(350 + 900 * t / 4, 900 + 1800 * t / 4)
        m = min(len(b), n - i)
        if m > 0:
            out[i:i + m] += b[:m]
    return room((stream + 0.6 * norm(out)) * shape, decay=0.3, wet=0.15)


def kettle(dur=10):
    n = secs(dur)
    t = np.arange(n) / SR
    rumble = lp(brown(n), 300) * np.clip(t / 4, 0, 1)
    bubbles = np.zeros(n); tb = 0.0
    while tb < dur:
        tb += rng.exponential(1 / (5 + 60 * min(1, tb / 6)))
        i = secs(tb)
        b = bubble(200, 700) * 0.5
        m = min(len(b), n - i)
        if m > 0:
            bubbles[i:i + m] += b[:m]
    w_on = np.clip((t - dur * 0.55) / 1.5, 0, 1)
    f = 1900 + 500 * w_on + 15 * np.sin(2 * np.pi * 5.5 * t)
    whistle = np.sin(2 * np.pi * np.cumsum(f) / SR) * w_on * (0.6 + 0.4 * smooth_rand(n, 4))
    breath = bp(white(n), 1600, 2800) * w_on * 0.3
    x = 0.5 * norm(rumble) + 0.4 * norm(bubbles) + 0.5 * whistle + breath
    return room(x * adsr(n, 0.5, 0.6), decay=0.35, wet=0.15)


# ---------- the run ----------

def main():
    print("rain")
    for lv in INTENSITY:
        save("rain", f"rain_roof_slate_{lv}", rain_roof(lv), f"Rain drumming on the slate roof overhead ({lv}). Top-floor rooms.", loop=True)
        save("rain", f"rain_window_{lv}", rain_window(lv), f"Rain on the bay window: glass ticks, sill drips, copper pings ({lv}).", loop=True)
        save("rain", f"rain_ambient_{lv}", rain_ambient(lv), f"General rain wash, the ambient bed ({lv}).", loop=True)
    print("weather")
    save("weather", "wind_storm", wind_loop(), "Storm wind with a chimney moan.", loop=True)
    for k in ("near", "mid", "far"):
        save("weather", f"thunder_{k}", thunder(k), f"Thunder, {k}. Play 3 to 10 s after a flash.")
    print("fire")
    save("fire", "fire_hearth", fire_loop(), "A small hearth fire: roar, crackle and the odd pop.", loop=True)
    save("fire", "fire_small", fire_loop(size="small"), "A quieter, settling fire.", loop=True)
    save("fire", "log_settle", log_settle(), "A log shifting and settling, with embers.")
    print("candles and paper")
    save("candle", "match_strike", match_strike(), "Strike a match: scratch, flare, hiss.")
    save("candle", "wick_catch", wick_catch(), "The soft whump of a wick catching.")
    save("candle", "candle_blow_out", candle_blow(), "Blowing a candle out.")
    for i in range(1, 4):
        save("paper", f"page_turn_{i}", page_turn(), "Turning a book page.")
    save("paper", "book_close", book_close(), "Closing a book.")
    save("paper", "paper_handle", paper_handle(), "Picking up a letter or note.")
    print("foley")
    for i in range(1, 5):
        save("foley", f"footstep_fir_{i}", footstep("fir"), "Footstep on fir floorboards, sometimes with a creak.")
    for i in range(1, 5):
        save("foley", f"footstep_rug_{i}", footstep("rug"), "Footstep on the thick wool rug.")
    for kind in ("blanket", "sheets", "pillow"):
        for i in range(1, 3):
            save("foley", f"cloth_{kind}_{i}", cloth(kind), f"Cloth rustle: {kind}.")
    for i in range(1, 4):
        save("foley", f"rocking_chair_creak_{i}", chair_creak(), "One rock of the bentwood chair.")
    for i in range(1, 3):
        save("castle", f"beam_creak_{i}", beam_creak(), "An old rafter settling.")
    save("castle", "foghorn_distant", foghorn(), "The lighthouse foghorn, far off across the water.")
    save("castle", "clock_tick", clock_tick(), "A mantel clock ticking.", loop=True)
    print("tea")
    for i in range(1, 3):
        save("tea", f"cup_clink_{i}", cup_clink(), "Teacup set down on its saucer.")
    save("tea", "spoon_stir", spoon_stir(), "A spoon stirring a cup.")
    save("tea", "tea_pour", tea_pour(), "Pouring tea into a cup; the pitch rises as it fills.")
    save("tea", "kettle_boil_whistle", kettle(), "A kettle coming to the boil and starting to whistle.")

    with open(os.path.join(ROOT, "MANIFEST.md"), "w") as f:
        f.write("# Sound manifest\n\nAll sounds are original, synthesised by `scripts/make_sounds.py`. "
                "No third-party material: yours to use however you like (see assets/CREDITS.md). 44.1 kHz stereo Ogg Vorbis.\n\n")
        f.write("| File | Seconds | Type | What it is |\n| --- | --- | --- | --- |\n")
        for p, s, kind, d in MANIFEST:
            f.write(f"| `{p}` | {s} | {kind} | {d} |\n")


if __name__ == "__main__":
    main()
