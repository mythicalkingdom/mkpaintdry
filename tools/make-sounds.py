#!/usr/bin/env python3
"""Make the animals' calls as WAV files in assets/ (22050 Hz, mono, 16 bit).

The voices work like a cartoon throat: a buzz at the voice's pitch, rung through three moving
"mouth" resonances, so that a meow really goes mee-ow and a monkey goes oo-oo-ah-ah.  The other
noises are built from pulses and grains.  Record real ones over them if you like; running this
again replaces them."""
import math, os, random, struct

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")


def at(points, t):
    """the value t (0..1) of the way through evenly spaced points"""
    if not isinstance(points, (tuple, list)):
        return points
    if len(points) == 1:
        return points[0]
    k = t * (len(points) - 1)
    j = min(int(k), len(points) - 2)
    return points[j] + (points[j + 1] - points[j]) * (k - j)


class Ring:
    """one resonance, retuned as it goes"""
    def __init__(self):
        self.y1 = self.y2 = 0.0

    def __call__(self, x, freq, width):
        c = -math.exp(-2 * math.pi * width / RATE)
        b = 2 * math.exp(-math.pi * width / RATE) * math.cos(2 * math.pi * freq / RATE)
        y = (1 - b - c) * x + b * self.y1 + c * self.y2
        self.y1, self.y2 = y, self.y1
        return y


def envelope(t, attack, release):
    return max(0.0, min(1.0, t / attack, (1 - t) / release))


def level(data, peak):
    top = max(map(abs, data)) or 1.0
    return [s * peak / top for s in data]


def voice(ms, pitch, mouth, peak=0.6, breath=0.05, rough=0.0, wobble=(0, 0.0), flutter=(0, 0.0),
          attack=0.08, release=0.25, seed=1):
    """pitch: Hz points.  mouth: (Hz points, width, strength) for each resonance.
    breath: share of hiss.  rough: unevenness from one beat of the voice to the next.
    wobble: (Hz, depth) of the pitch.  flutter: (Hz, depth) of the loudness."""
    r = random.Random(seed)
    n = int(RATE * ms / 1000)
    rings = [Ring() for _ in mouth]
    out, phase, jit, shim, last = [], 0.0, 1.0, 1.0, 0.0
    for i in range(n):
        t = i / n
        hz = at(pitch, t) * (1 + wobble[1] * math.sin(2 * math.pi * wobble[0] * i / RATE)) * jit
        phase += hz / RATE
        if phase >= 1:
            phase -= 1
            jit = 1 + rough * r.uniform(-.35, .35)
            shim = 1 - rough * r.random()
        # the flow of air through the throat: opens, shuts sharply, stays shut
        flow = .5 - .5 * math.cos(math.pi * phase / .4) if phase < .4 else \
            math.cos(math.pi * (phase - .4) / .32) if phase < .56 else 0.0
        buzz, last = (flow - last) * shim, flow
        x = buzz * 8 + breath * r.uniform(-1, 1)
        v = sum(g * ring(x, at(f, t), w) for ring, (f, w, g) in zip(rings, mouth))
        loud = 1 - flutter[1] * (.5 - .5 * math.cos(2 * math.pi * flutter[0] * i / RATE))
        out.append(v * loud * envelope(t, attack, release))
    return level(out, peak)


def hiss(ms, centre, width, peak=0.5, attack=0.1, release=0.4, seed=1):
    """a puff of noise about one pitch: sniffs, breaths, crunches"""
    r = random.Random(seed)
    n = int(RATE * ms / 1000)
    ring = Ring()
    return level([ring(r.uniform(-1, 1), at(centre, i / n), width) * envelope(i / n, attack, release)
                  for i in range(n)], peak)


def grains(ms, rate, centre, width, peak=0.5, seed=1, ring_hz=0.0, swell=True):
    """lots of little knocks: gravel, chewing, earth shifting"""
    r = random.Random(seed)
    n = int(RATE * ms / 1000)
    a, b = Ring(), Ring()
    out, amp = [], 0.0
    for i in range(n):
        t = i / n
        if r.random() < rate / RATE:
            amp = r.uniform(.3, 1)
        amp *= .992
        x = r.uniform(-1, 1) * amp
        v = a(x, at(centre, t), width)
        if ring_hz:
            v += .8 * b(x, ring_hz, 60)
        out.append(v * (envelope(t, .2, .35) if swell else envelope(t, .01, .1)))
    return level(out, peak)


def purr(ms, peak=0.75):
    """a slow motor: soft thumps of rumbling air, breathing in, then out"""
    r = random.Random(7)
    n = int(RATE * ms / 1000)
    low, high = Ring(), Ring()
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        inward = t < .45
        phase = (phase + (29 if inward else 24) / RATE) % 1
        thump = math.exp(-phase * 7) * min(1, phase * 30)
        x = r.uniform(-1, 1) * thump
        v = low(x, 190 if inward else 150, 120) + .35 * high(x, 700 if inward else 520, 300)
        breath = math.sin(math.pi * (t / .45 if inward else (t - .45) / .55))
        out.append(v * max(0.0, breath) ** .5 * (.7 if inward else 1.0))
    return level(out, peak)


def mix(*parts):
    n = max(map(len, parts))
    return [max(-1.0, min(1.0, sum(p[i] for p in parts if i < len(p)))) for i in range(n)]


def gap(ms):
    return [0.0] * int(RATE * ms / 1000)


def save(name, *parts, folder=OUT):
    data = [s for p in parts for s in p]
    raw = b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in data)
    head = struct.pack("<4sI4s4sIHHIIHH4sI", b"RIFF", 36 + len(raw), b"WAVE", b"fmt ", 16, 1, 1,
                       RATE, RATE * 2, 2, 16, b"data", len(raw))
    open(os.path.join(folder, "snd-" + name + ".wav"), "wb").write(head + raw)


def meow(ms, pitch, f1, f2, peak=0.65):
    """a cat's voice added up harmonic by harmonic.  A buzz through filters has too few harmonics
    at this pitch for the vowels to be heard; here each is given the loudness its vowel would:
    a closed "m", then "ee", "a", "oh", "oo" as the mouth moves."""
    r = random.Random(3)
    n = int(RATE * ms / 1000)
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        hz = at(pitch, t) * (1 + .012 * math.sin(2 * math.pi * 6 * i / RATE) * t)
        phase += hz / RATE
        one, two = at(f1, t), at(f2, t)
        hum = max(0.0, 1 - t / .14)                  # lips still shut
        v = 0.0
        for k in range(1, int(8000 / hz) + 1):
            f = k * hz
            gain = 1 / (1 + ((f - one) / 170) ** 2) + .8 / (1 + ((f - two) / 220) ** 2) \
                + .25 / (1 + ((f - 3100) / 350) ** 2) + .02
            if k > 1:
                gain *= 1 - .9 * hum
            v += gain / k ** .35 * math.sin(2 * math.pi * k * phase)
        v += .03 * r.uniform(-1, 1) * (1 - hum)
        loud = .3 + .7 * min(1.0, max(0.0, (t - .08) / .12))
        out.append(v * loud * envelope(t, .07, .3))
    return level(out, peak)


# chosen by ear: "b", then drawn out further into meee-oww.  at() spaces the points evenly, so a
# vowel is held by giving it more than one.
MEOWS = {
    "b": meow(950, (430, 600, 620, 500, 330), (320, 400, 850, 600, 350), (1100, 2100, 1500, 950, 750)),
    # a longer "eee" and a clearer "ow"
    "b2": meow(1150, (430, 560, 610, 630, 600, 520, 420, 330),
               (320, 330, 340, 550, 900, 750, 500, 370), (1100, 2300, 2400, 1900, 1400, 1100, 850, 750)),
    # more of both
    "b3": meow(1350, (420, 570, 620, 630, 640, 610, 540, 450, 370, 310),
               (320, 310, 320, 330, 600, 950, 850, 600, 420, 360),
               (1100, 2400, 2500, 2400, 1800, 1400, 1100, 900, 750, 700)),
}
MEOW = "b2"
save("meow", MEOWS[MEOW])
tries = os.path.join(OUT, "..", "build", "meows")
if os.path.isdir(tries):
    for key, data in MEOWS.items():
        save("meow-" + key, data, folder=tries)
save("yowl", voice(560, (600, 1150, 1050, 800, 380), [
    ((500, 1100, 1000, 500), 120, 1.0), ((2400, 1900, 1400, 1000), 160, .8), (3300, 300, .4)],
    breath=.12, rough=.3, wobble=(13, .05), attack=.04, release=.3, peak=.65))
save("purr", purr(1100))


def bark(ms, up, seed):
    return voice(ms, (260 * up, 430 * up, 330 * up, 180 * up), [
        ((380, 800, 650, 350), 130, 1.0), ((900, 1350, 1100, 750), 180, .7), (2500, 300, .25)],
        breath=.3, rough=.45, attack=.04, release=.35, peak=.8, seed=seed)


save("woof", bark(150, 1.0, 2), gap(110), bark(190, 1.06, 3))
save("bleat", voice(720, (430, 450, 430, 370), [
    ((450, 700, 650), 110, 1.0), ((1900, 1750, 1600), 150, .7), (2700, 250, .35)],
    breath=.08, rough=.15, wobble=(8.5, .07), flutter=(8.5, .7), attack=.05, release=.2))


def quack(ms, hz, seed):
    return voice(ms, (hz, hz * 1.08, hz * .82), [
        ((600, 950, 800), 90, 1.0), ((1300, 1600, 1250), 110, 1.0), (2900, 200, .5)],
        breath=.05, rough=.2, attack=.08, release=.3, seed=seed)


save("quack", quack(160, 330, 1), gap(60), quack(150, 310, 2), gap(50), quack(190, 280, 3))


def oo(hz, seed):
    return voice(120, (hz, hz * 1.5, hz * 1.4), [((330, 380), 90, 1.0), ((750, 850), 110, .6), (2400, 300, .1)],
                 attack=.2, release=.3, peak=.45, seed=seed)


def ah(ms, hz, seed):
    return voice(ms, (hz, hz * 1.55, hz * 1.2), [((800, 950, 850), 120, 1.0), ((1300, 1500, 1350), 140, .9),
                                                 (2800, 300, .3)],
                 breath=.1, rough=.2, attack=.08, release=.3, peak=.65, seed=seed)


save("ook", oo(300, 1), gap(50), oo(350, 2), gap(60), ah(120, 500, 3), gap(30), ah(120, 580, 4),
     gap(30), ah(210, 620, 5))


def caw(ms, seed):
    return voice(ms, (520, 580, 470), [((800, 1150, 950), 140, 1.0), ((1700, 1900, 1650), 180, .9),
                                       (3000, 350, .4)],
                 breath=.35, rough=.8, attack=.06, release=.3, seed=seed)


save("caw", caw(230, 1), gap(90), caw(300, 2))
# a rubber-toy eek
save("squeak", voice(200, (1100, 1900, 2100, 1500), [
    ((1500, 2200, 1900), 200, 1.0), ((3200, 4200, 3600), 300, .5), (5000, 500, .2)],
    breath=.03, wobble=(28, .05), attack=.1, release=.3, peak=.5))


def sniff(seed, hz, ms):
    return hiss(ms, (hz * .7, hz), 900, peak=.45, attack=.5, release=.15, seed=seed)


def grunt(seed):
    return voice(110, (170, 210, 140), [(500, 150, 1.0), (1100, 220, .5)], breath=.4, rough=.6,
                 peak=.35, seed=seed)


save("snuffle", sniff(1, 1900, 70), gap(40), sniff(2, 2200, 70), gap(40), sniff(3, 2500, 90), gap(90),
     grunt(4))


def chomp(seed):
    return mix(grains(110, 500, (1800, 900), 900, peak=.6, seed=seed, swell=False),
               hiss(110, (500, 250), 200, peak=.3, attack=.05, release=.6, seed=seed + 20))


save("munch", chomp(1), gap(80), chomp(2), gap(80), chomp(3), gap(100), chomp(4))
# stone dragged over stone, and set down
save("scrape", mix(grains(420, 900, (650, 850, 600), 350, peak=.6, seed=5, ring_hz=1900),
                   hiss(420, (300, 380), 120, peak=.25, attack=.2, release=.2, seed=6)),
     mix(hiss(90, (160, 90), 80, peak=.7, attack=.02, release=.8, seed=8), gap(90)))
# earth on the move
save("rumble", mix(grains(800, 120, (220, 320, 200), 140, peak=.5, seed=9),
                   hiss(800, (70, 110, 60), 50, peak=.6, attack=.3, release=.3, seed=10)))
# a cardboard sign giving up
save("clatter", grains(260, 260, (1100, 600), 500, peak=.6, seed=11, swell=False),
     hiss(130, (260, 140), 120, peak=.5, attack=.03, release=.7, seed=12))


def note(midi, ms, peak=0.3, pulse=0.5):
    """one note of a tune: a softened square wave that dies away (None is a rest)"""
    n = int(RATE * ms / 1000)
    if midi is None:
        return [0.0] * n
    hz = 440 * 2 ** ((midi - 69) / 12)
    out, phase, soft = [], 0.0, 0.0
    for i in range(n):
        t = i / n
        phase = (phase + hz * (1 + .006 * math.sin(2 * math.pi * 6 * i / RATE) * t) / RATE) % 1
        soft += .35 * ((1.0 if phase < pulse else -1.0) - soft)
        out.append(soft * peak * envelope(t, .03, .3) * (1 - .4 * t))
    return out


def part(notes, **how):
    return [s for midi, ms in notes for s in note(midi, ms, **how)]


# a level won: a skip up, a little turn, and home
save("won", mix(
    part([(67, 110), (72, 110), (76, 110), (79, 220), (76, 110), (77, 110), (81, 110), (79, 110), (83, 110),
          (84, 520)], pulse=.5),
    part([(48, 330), (55, 220), (52, 110), (53, 220), (55, 220), (48, 520)], peak=.2, pulse=.25)))
