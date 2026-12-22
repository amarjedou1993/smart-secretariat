"""Generates the app's alert chimes (assets/sounds/*.wav).

Three families, from calm to pressing:
  soft    one warm bell, for updates and answers
  call    two rising notes, for something that needs action
  urgent  a short three-note figure, before a spoken alert
Bell = a few inharmonic partials with their own decay, plus a small room.
Run: python3 tool/sound/make_chimes.py
"""
import struct, wave, pathlib
import numpy as np

SR = 44100
rng = np.random.default_rng(7)

def bell(freq, dur, bright=1.0):
    t = np.arange(int(SR * dur)) / SR
    parts = [(1.0, 1.0, 1.6), (2.0, .42 * bright, 2.4), (2.76, .26 * bright, 3.4),
             (4.07, .12 * bright, 5.0), (5.4, .06 * bright, 7.0)]
    out = np.zeros_like(t)
    for ratio, amp, decay in parts:
        out += amp * np.sin(2 * np.pi * freq * ratio * t + rng.uniform(0, 1)) * np.exp(-decay * t / dur * 2.2)
    attack = np.minimum(1, t / .004)
    return out * attack

def room(x, size=.9, mix=.18):
    n = int(SR * size)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * 6.5)
    ir[0] = 0
    wet = np.convolve(x, ir)[: len(x) + n]
    wet = np.pad(wet, (0, len(x) + n - len(wet)))
    dry = np.concatenate([x, np.zeros(n)])
    wet = wet / (np.abs(wet).max() + 1e-9) * np.abs(dry).max()
    return dry * (1 - mix) + wet * mix

def seq(notes, total):
    out = np.zeros(int(SR * total))
    for start, freq, dur, gain, bright in notes:
        b = bell(freq, dur, bright) * gain
        i = int(SR * start)
        out[i:i + len(b)] += b[: len(out) - i]
    return out

def save(name, x):
    x = room(x)
    fade = int(SR * .25)
    x[-fade:] *= np.linspace(1, 0, fade)
    x = x / np.abs(x).max() * 10 ** (-3 / 20)
    pcm = (x * 32767).astype('<i2')
    p = pathlib.Path(__file__).resolve().parents[2] / 'assets' / 'sounds' / f'{name}.wav'
    with wave.open(str(p), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(p.name, f'{len(x) / SR:.2f}s')

D5, F5, G5, A5, C6, D6 = 587.33, 698.46, 783.99, 880.0, 1046.5, 1174.66
save('soft', seq([(0, G5, 1.4, 1.0, .7)], 1.2))
save('call', seq([(0, D5, 1.2, .9, .8), (.22, A5, 1.5, 1.0, .9)], 1.6))
save('urgent', seq([(0, A5, .9, .9, 1.1), (.16, C6, .9, .9, 1.1), (.32, D6, 1.6, 1.0, 1.2),
                    (.75, A5, .9, .7, 1.0), (.91, D6, 1.6, .85, 1.1)], 2.1))


# The other sounds each person can choose from (« Sons »), calm ones first.
def wood(freq, dur):
    """A marimba bar: round attack, short, almost no metal."""
    t = np.arange(int(SR * dur)) / SR
    out = np.sin(2 * np.pi * freq * t) * np.exp(-7 * t)
    out += .28 * np.sin(2 * np.pi * freq * 3.93 * t) * np.exp(-22 * t)
    return out * np.minimum(1, t / .003)

def pluck(freq, dur):
    """A plucked string (Karplus-Strong), warm like a tidinit."""
    n = int(SR / freq)
    buf = np.convolve(rng.uniform(-1, 1, n), np.ones(6) / 6, mode='same')
    out = np.empty(int(SR * dur))
    for k in range(0, len(out), n):
        m = min(n, len(out) - k)
        out[k:k + m] = buf[:m]
        buf = .4985 * (buf + np.roll(buf, 1))
    return out * np.linspace(1, 0, len(out)) ** .5

def line(voice, notes, total):
    out = np.zeros(int(SR * total))
    for start, freq, dur, gain in notes:
        b = voice(freq, dur) * gain
        i = int(SR * start)
        out[i:i + len(b)] += b[: len(out) - i]
    return out

A4, C5, E5 = 440.0, 523.25, 659.25
save('crystal', seq([(0, D6, 1.1, .8, .5), (.12, D6 * 1.5, 1.3, .55, .4)], 1.3))
save('marimba', line(wood, [(0, C5, .7, 1), (.13, E5, .7, .95), (.26, G5, .9, 1)], 1.1))
save('carillon', seq([(0, G5, 1.3, .9, .9), (.24, E5, 1.3, .9, .9), (.48, C5, 1.8, 1, .9)], 2.0))
save('strings', line(pluck, [(0, D5 / 2, 1.0, 1), (.15, A4, 1.0, .9), (.30, D5, 1.4, 1)], 1.6))
