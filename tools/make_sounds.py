"""Makes the sounds of the menu from nothing (numpy, ffmpeg): python3 tools/make_sounds.py -> assets/sounds/*.ogg
menu_music: a slow, creepy waltz on a music box over plucked bass and wind; its end runs into its beginning."""
import os, subprocess, wave
import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sounds")
rng = np.random.default_rng(13)


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    path = os.path.join(OUT, name)
    with wave.open(path + ".wav", "wb") as w:
        w.setnchannels(x.shape[1] if x.ndim > 1 else 1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path + ".wav", "-c:a", "libvorbis", "-q:a", "4",
                    "-map_metadata", "-1", path + ".ogg"], check=True)
    os.remove(path + ".wav")


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def band(n, low, high):
    """Noise between two frequencies, without a seam when repeated."""
    f = np.fft.rfft(rng.normal(size=n))
    k = np.fft.rfftfreq(n, 1 / RATE)
    f *= np.exp(-((np.log(k + 1) - np.log((low * high) ** 0.5)) / np.log(high / low)) ** 2 * 4)
    x = np.fft.irfft(f, n)
    return x / np.abs(x).max()


def box(f):
    t = np.arange(int(RATE * 3.0)) / RATE
    return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * d)
               for m, a, d in [(1, 1, 1.6), (2.0, .3, 2.6), (3.01, .22, 5), (5.4, .12, 11)]) * np.minimum(t / .003, 1)


def pluck(f):
    t = np.arange(int(RATE * 1.4)) / RATE
    return sum(np.sin(2 * np.pi * f * m * t) / m ** 1.4 * np.exp(-t * (2.5 + m)) for m in range(1, 7)) * np.minimum(t / .004, 1)


def music():
    beat = 60 / 84
    # bars of three beats: bass, two notes of the chord, melody as (beat, note)
    dm, gm, a7, bb, eo = (38, 57, 65), (43, 58, 62), (45, 55, 61), (46, 58, 65), (40, 58, 67)
    bars = [
        (dm, [(0, 74), (1, 77), (2, 76)]), (dm, [(0, 74), (2, 69)]), (gm, [(0, 70), (1, 74), (2, 73)]), (a7, [(0, 69)]),
        (dm, [(0, 74), (1, 77), (2, 81)]), (bb, [(0, 82), (1.5, 81), (2, 77)]), (eo, [(0, 79), (1, 76), (2, 70)]), (a7, [(0, 73), (2, 69)]),
        (gm, [(0, 79), (1, 82), (2, 81)]), (dm, [(0, 77), (2, 74)]), (eo, [(0, 76), (1, 79), (2, 82)]), (a7, [(0, 81), (1.5, 79), (2, 76)]),
        (bb, [(0, 77), (1, 74), (2, 70)]), (gm, [(0, 67), (1, 70), (2, 74)]), (a7, [(0, 73), (1, 76), (2, 73)]), (dm, [(0, 74)]),
    ]
    n = int(len(bars) * 3 * beat * RATE)
    x = np.zeros((n, 2))

    def add(at, s, gain, pan):
        i = (int(at * RATE) + np.arange(len(s))) % n  # over the end = back at the start
        x[i, 0] += s * gain * (1 - pan)
        x[i, 1] += s * gain * pan

    for b, (chord, tune) in enumerate(bars):
        at = b * 3 * beat
        add(at, pluck(hz(chord[0])), .9, .5)
        for k in (1, 2):
            for note in chord[1:]:
                add(at + k * beat + .012 * k, pluck(hz(note)), .2, .35)
        for when, note in tune:
            add(at + when * beat + rng.uniform(0, .02), box(hz(note)), .33, .62)
    for delay, gain in [(.31, .28), (.62, .15), (.93, .08)]:  # a crypt has an echo
        x += np.roll(x[:, ::-1], int(delay * RATE), axis=0) * gain
    t = np.arange(n) / n
    for side in (0, 1):
        x[:, side] += band(n, 180, 700) * (.10 + .07 * np.sin(2 * np.pi * (3 * t + side * .2)))
    save("menu_music", x, .7)


def click():
    t = np.arange(int(RATE * .16)) / RATE  # one bone against another
    save("click", sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, d in [(620, 60), (1410, 90), (2300, 130)]), .5)


def groan():
    n = int(RATE * 1.3)
    t = np.arange(n) / RATE
    f = 92 + 22 * np.sin(np.pi * t / 1.3) + 5 * np.sin(2 * np.pi * 6 * t) + rng.normal(size=n).cumsum() * .01
    phase = 2 * np.pi * np.cumsum(f) / RATE
    mouth = 380 + 420 * np.sin(np.pi * t / 1.3)  # "uuuaaauu"
    x = sum(np.sin(phase * k) / k ** .5 * (np.exp(-((f * k - mouth) / 170) ** 2) + .4 * np.exp(-((f * k - 1100) / 250) ** 2) + .05)
            for k in range(1, 22))
    x = x + band(n, 500, 1800) * .25
    save("groan", x * np.sin(np.pi * t / 1.3) ** .7, .6)


os.makedirs(OUT, exist_ok=True)
music()
click()
groan()
