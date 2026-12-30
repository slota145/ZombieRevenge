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


def battle():
    def t(sec):
        return np.arange(int(RATE * sec)) / RATE

    x = t(.22)  # the staff through the air
    save("swing", band(len(x), 500, 2600) * np.sin(np.pi * x / .22) ** 2, .35)
    x = t(.2)  # wood against somebody
    save("hit", np.sin(2 * np.pi * (150 * x - 180 * x ** 2)) * np.exp(-x * 26) + band(len(x), 400, 3000) * np.exp(-x * 60) * .7, .6)
    x = t(.55)  # "aaaa!"
    f = 430 + 260 * np.exp(-((x - .16) / .12) ** 2) + 18 * np.sin(2 * np.pi * 11 * x)
    ph = 2 * np.pi * np.cumsum(f) / RATE
    save("scream", sum(np.sin(ph * k) / k * (np.exp(-((f * k - 1000) / 420) ** 2) + .25) for k in range(1, 12)) * np.sin(np.pi * x / .55) ** .5, .4)
    x = t(.5)  # somebody falls into the grass
    save("fall", np.sin(2 * np.pi * (95 * x - 60 * x ** 2)) * np.exp(-x * 14) + band(len(x), 200, 1200) * np.exp(-x * 20) * .5, .55)
    x = t(.45)  # bones fall apart
    save("bones", sum(np.sin(2 * np.pi * f * np.maximum(x - d, 0)) * np.exp(-np.maximum(x - d, 0) * 70) * (x > d)
                      for f, d in [(900, 0), (1300, .06), (760, .13), (1600, .19), (1050, .27), (820, .33)]), .45)
    x = t(1.0)  # the wave of souls
    save("wave", band(len(x), 150, 1600) * np.exp(-x * 4) * np.minimum(x / .03, 1) + np.sin(2 * np.pi * (170 * x - 60 * x ** 2)) * np.exp(-x * 4) * .8, .65)
    x = t(1.5)  # they rise: a cold choir going up
    save("raise", sum(np.sin(2 * np.pi * hz(n) * (x + .012 * x ** 2) + np.sin(2 * np.pi * 5 * x) * .3) * np.clip((x - i * .12) / .15, 0, 1)
                      for i, n in enumerate([50, 57, 62, 65, 69])) * np.sin(np.pi * np.minimum(x / 1.5, 1)) ** .6, .5)
    x = t(.35)  # the lord is hit
    save("lord_hurt", np.sin(2 * np.pi * (210 * x - 190 * x ** 2)) * np.exp(-x * 12) + band(len(x), 900, 4000) * np.exp(-x * 40) * .6, .6)
    x = t(.9)  # a guard blows his horn
    f = np.where(x < .3, 220, 293.7)
    save("alarm", np.tanh(2 * sum(np.sin(2 * np.pi * np.cumsum(f) / RATE * k) / k for k in (1, 2, 3))) * np.minimum(x / .04, 1) * np.minimum((.9 - x) / .2, 1), .3)

    x = t(.35)  # the bow
    save("shot", np.sin(2 * np.pi * (320 * x - 330 * x ** 2)) * np.exp(-x * 22) + band(len(x), 1500, 6000) * np.exp(-((x - .1) / .06) ** 2) * .5, .55)
    x = t(.4)  # a trap closes
    save("trap", sum(np.sin(2 * np.pi * f * x) for f in (1870, 2630, 3410, 930)) * np.exp(-x * 24) * .3 + band(len(x), 600, 6000) * np.exp(-x * 70), .6)
    x = t(1.1)  # he catches his breath, twice
    save("puff", band(len(x), 350, 1500) * (np.exp(-((x - .25) / .13) ** 2) + np.exp(-((x - .8) / .15) ** 2)), .5)
    x = t(.8)  # a whistle for help
    f = 1500 + 700 * np.clip((x - .3) / .12, 0, 1) + 30 * np.sin(2 * np.pi * 28 * x)
    save("whistle", np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.minimum(x / .03, 1) * np.minimum((.8 - x) / .1, 1), .3)
    x = t(.8)  # a zombie explodes
    save("boom", np.tanh(3 * np.sin(2 * np.pi * (85 * x - 45 * x ** 2)) * np.exp(-x * 6)) + band(len(x), 60, 1800) * np.exp(-x * 9), .7)
    x = t(.22)  # the head comes off
    save("pop", np.sin(2 * np.pi * (300 * x + 1900 * x ** 2)) * np.exp(-x * 20), .5)
    x = t(1.2)  # a chest, or something new learned
    save("chest", sum(np.sin(2 * np.pi * hz(n) * np.maximum(x - i * .09, 0)) * np.exp(-np.maximum(x - i * .09, 0) * 5) * (x > i * .09) for i, n in enumerate([62, 65, 69, 74])), .45)

    x = t(2.0)  # a bell in a village
    save("bell", sum(a * np.sin(2 * np.pi * 330 * f * x) * np.exp(-x * d) for f, a, d in [(.5, .5, 1.6), (1, 1, 2), (1.19, .6, 2.6), (1.5, .4, 3), (2, .7, 3.4), (2.74, .35, 5), (3.8, .2, 8)]) * np.minimum((2.0 - x) / .3, 1), .5)
    x = t(.3)  # a blow against a shield
    save("clang", sum(np.sin(2 * np.pi * f * x) for f in (1240, 1990, 2870, 3730)) * np.exp(-x * 20) + band(len(x), 1500, 7000) * np.exp(-x * 60), .35)
    x = t(.7)  # a hammer into the ground
    save("slam", np.tanh(3 * np.sin(2 * np.pi * (95 * x - 55 * x ** 2)) * np.exp(-x * 7)) + band(len(x), 80, 900) * np.exp(-x * 12), .7)
    x = t(.22)  # a small bow
    save("bow", np.sin(2 * np.pi * (460 * x - 500 * x ** 2)) * np.exp(-x * 30) + band(len(x), 2000, 7000) * np.exp(-((x - .07) / .04) ** 2) * .4, .35)
    x = t(.5)  # a frying pan meets a head
    save("bonk", sum(np.sin(2 * np.pi * f * x) * np.exp(-x * d) for f, d in [(520, 9), (1130, 12), (1720, 18), (2650, 26)]) * .5 + np.sin(2 * np.pi * 140 * x) * np.exp(-x * 35), .5)
    x = t(.6)  # a great axe flies around
    save("whirl", band(len(x), 250, 2200) * np.sin(np.pi * x / .6) ** 2 * (1 + .6 * np.sin(2 * np.pi * 7 * x)), .6)
    x = t(.35)  # and comes down on a block of wood
    save("chop", np.sin(2 * np.pi * (170 * x - 160 * x ** 2)) * np.exp(-x * 20) + band(len(x), 500, 3500) * np.exp(-x * 45), .6)
    x = t(.7)  # old bones put themselves together: a rattle of dry knocks
    save("skeleton", sum(np.sin(2 * np.pi * f * np.maximum(x - d, 0)) * np.exp(-np.maximum(x - d, 0) * 55) * (x > d)
                      for f, d in [(620, 0), (840, .07), (560, .13), (980, .2), (700, .25), (1150, .33), (640, .38), (900, .46), (1300, .5)]), .4)
    x = t(.5)  # somebody freezes to the bone
    save("freeze", sum(np.sin(2 * np.pi * f * np.maximum(x - d, 0)) * np.exp(-np.maximum(x - d, 0) * 30) * (x > d) for f, d in [(2100, 0), (2700, .05), (3300, .09), (2450, .15), (3900, .2)])
         + band(len(x), 3000, 8000) * np.exp(-x * 14) * .6, .4)
    x = t(.35)  # a breath drawn in out of fear
    save("gasp", band(len(x), 900, 3600) * (x / .35) ** 1.5 * np.minimum((.35 - x) / .03, 1), .35)


os.makedirs(OUT, exist_ok=True)
music()
click()
groan()
battle()
