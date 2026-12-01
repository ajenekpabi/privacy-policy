"""Synthesizes the game's sound effects (no samples, no licensing issues).

    python3 tools/make_sounds.py

Writes 16-bit mono 44.1 kHz WAV files to assets/sounds/. Replace any file with
your own recording of the same name if you like; the game just plays them.
"""
import os
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sounds")
rng = np.random.default_rng(7)  # fixed seed: same files every run


def t(dur):
    return np.arange(int(SR * dur)) / SR


def bell(freq, dur, tau, amp=1.0):
    """A soft bell/chime: a few decaying partials."""
    x = t(dur)
    sig = np.zeros_like(x)
    for mult, level, decay in ((1.0, 1.0, 1.0), (2.0, 0.35, 0.6), (3.01, 0.15, 0.4), (4.2, 0.06, 0.3)):
        sig += level * np.sin(2 * np.pi * freq * mult * x) * np.exp(-x / (tau * decay))
    return amp * sig


def place(buf, sig, at):
    i = int(at * SR)
    end = min(len(buf), i + len(sig))
    buf[i:end] += sig[: end - i]


def finish(x, peak=0.85):
    x = x.copy()
    n_in, n_out = int(0.003 * SR), int(0.012 * SR)
    x[:n_in] *= np.linspace(0, 1, n_in)
    x[-n_out:] *= np.linspace(1, 0, n_out)
    m = np.max(np.abs(x))
    return x * (peak / m if m > 0 else 1)


def save(name, x):
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"{name:14s} {len(pcm) / SR:5.2f}s  {os.path.getsize(path) / 1024:5.1f} KB")


def tap():
    x = t(0.07)
    sig = np.sin(2 * np.pi * 760 * x) * np.exp(-x / 0.018) + 0.3 * np.sin(2 * np.pi * 1520 * x) * np.exp(-x / 0.01)
    return finish(sig, 0.55)


def _resonator(x, f0, q):
    """Band-pass filter whose centre frequency f0[n] can change every sample."""
    y = np.zeros_like(x)
    x1 = x2 = y1 = y2 = 0.0
    for n in range(len(x)):
        w = 2 * np.pi * f0[n] / SR
        alpha = np.sin(w) / (2 * q)
        a0 = 1 + alpha
        b0 = alpha / a0
        a1 = -2 * np.cos(w) / a0
        a2 = (1 - alpha) / a0
        yn = b0 * (x[n] - x2) - a1 * y1 - a2 * y2
        x2, x1 = x1, x[n]
        y2, y1 = y1, yn
        y[n] = yn
    return y


def _smooth_noise(n, cutoff_hz):
    """Slowly wandering values in 0..1 (gives the water its irregular life)."""
    raw = rng.standard_normal(n)
    k = max(1, int(SR / cutoff_hz))
    sm = np.convolve(raw, np.ones(k) / k, mode="same")
    sm = (sm - sm.min()) / (sm.max() - sm.min() + 1e-9)
    return sm


def pour():
    """Liquid filling a bottle: a smooth stream whose pitch rises as it fills,
    with a soft body underneath and a few gentle bubbles. Kept deliberately
    quiet and dark (no hiss) so it never gets tiring."""
    dur = 0.72
    x = t(dur)
    n = len(x)
    progress = x / dur

    # stream: noise through a resonance that sweeps upward (the "filling" sound)
    noise = rng.standard_normal(n)
    sweep = 420 * (1500 / 420) ** progress  # 420 Hz -> 1500 Hz, exponential
    stream = _resonator(noise, sweep, q=3.0)
    stream /= np.max(np.abs(stream)) + 1e-9

    # body: a lower resonance that rises more slowly, for warmth
    body = _resonator(rng.standard_normal(n), 190 + 160 * progress, q=2.0)
    body /= np.max(np.abs(body)) + 1e-9

    # the water never flows perfectly evenly
    wobble = 0.65 + 0.35 * _smooth_noise(n, 22)
    env = np.minimum(1, x / 0.07) * np.minimum(1, (dur - x) / 0.16)
    sig = (0.8 * stream + 0.5 * body) * wobble * env

    # a few soft bubbles, mostly late, as the bottle gets fuller
    for at in np.sort(rng.uniform(0.18, 0.62, 5)):
        f0 = rng.uniform(520, 900)
        d = rng.uniform(0.045, 0.07)
        bt = t(d)
        f = f0 * (1 + 0.8 * bt / d)
        phase = 2 * np.pi * np.cumsum(f) / SR
        place(sig, 0.13 * np.sin(phase) * np.exp(-bt / (d * 0.4)), at)

    # tame anything harsh above ~5 kHz (simple one-pole low-pass, twice)
    for _ in range(2):
        a = np.exp(-2 * np.pi * 5000 / SR)
        out = np.zeros_like(sig)
        prev = 0.0
        for i in range(n):
            prev = (1 - a) * sig[i] + a * prev
            out[i] = prev
        sig = out
    return finish(sig, 0.6)


def complete():
    buf = np.zeros(int(SR * 0.7))
    place(buf, bell(880, 0.6, 0.18), 0.0)
    place(buf, bell(1318.5, 0.55, 0.16), 0.08)
    place(buf, bell(1760, 0.5, 0.14, 0.7), 0.16)
    return finish(buf)


def win():
    buf = np.zeros(int(SR * 2.0))
    for i, f in enumerate((523.25, 659.25, 783.99, 1046.5)):
        place(buf, bell(f, 0.9, 0.3), i * 0.13)
    for f in (523.25, 659.25, 783.99, 1046.5):
        place(buf, bell(f, 1.3, 0.55, 0.55), 0.55)
    return finish(buf)


def hint():
    buf = np.zeros(int(SR * 0.45))
    place(buf, bell(660, 0.4, 0.14, 0.8), 0.0)
    place(buf, bell(990, 0.35, 0.12, 0.8), 0.1)
    return finish(buf, 0.7)


def coin():
    buf = np.zeros(int(SR * 0.35))
    place(buf, bell(1318.5, 0.3, 0.06), 0.0)
    place(buf, bell(1975.5, 0.25, 0.08), 0.07)
    return finish(buf, 0.7)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, fn in (("tap.wav", tap), ("pour.wav", pour), ("complete.wav", complete),
                     ("win.wav", win), ("hint.wav", hint), ("coin.wav", coin)):
        save(name, fn())
