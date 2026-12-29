#!/usr/bin/env python3
"""Make the animals' calls as WAV files in assets/ (22050 Hz, mono, 16 bit).
Record real ones over them if you like; running this again replaces them."""
import math, os, random, struct

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")


def note(ms, pitch, vol=0.3, harm=(1.0,), noise=0.0, trem=0.0, attack=0.15, seed=1):
    """pitch: points in Hz, slid through in turn.  harm: strength of each overtone.
    noise: share of hiss.  trem: wobble in volume, Hz."""
    r = random.Random(seed)
    n = int(RATE * ms / 1000)
    out, phase, held = [], 0.0, 0.0
    for i in range(n):
        t = i / n
        k = t * (len(pitch) - 1)
        j = min(int(k), len(pitch) - 2)
        hz = pitch[j] + (pitch[j + 1] - pitch[j]) * (k - j)
        phase += hz / RATE
        v = sum(a * math.sin(2 * math.pi * phase * (h + 1)) for h, a in enumerate(harm)) / sum(harm)
        if noise:
            held += (r.uniform(-1, 1) - held) * min(1, hz / 2000)
            v = v * (1 - noise) + held * noise
        env = min(1, t / attack) * min(1, (1 - t) / 0.3)
        if trem:
            env *= 0.55 + 0.45 * math.sin(2 * math.pi * trem * i / RATE)
        out.append(v * env * vol)
    return out


def gap(ms):
    return [0.0] * int(RATE * ms / 1000)


def save(name, *parts):
    data = [s for p in parts for s in p]
    raw = b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in data)
    head = struct.pack("<4sI4s4sIHHIIHH4sI", b"RIFF", 36 + len(raw), b"WAVE", b"fmt ", 16, 1, 1,
                       RATE, RATE * 2, 2, 16, b"data", len(raw))
    open(os.path.join(OUT, "snd-" + name + ".wav"), "wb").write(head + raw)


cat = (1, .7, .5, .25, .1)
save("meow", note(380, (520, 820, 760, 480), .3, cat))
save("purr", note(550, (75, 68), .45, (1, .6, .3), noise=.25, trem=24))
save("yowl", note(420, (600, 1100, 900, 380), .36, cat, noise=.1, trem=14))
save("woof", note(120, (380, 190), .45, cat, noise=.35, attack=.05), gap(90),
     note(150, (420, 170), .5, cat, noise=.35, attack=.05))
save("bleat", note(520, (430, 470, 390), .3, (1, .8, .7, .4, .3), trem=11))
save("munch", *[x for k in range(4) for x in (note(60, (900, 500), .35, noise=.85, seed=k), gap(70))])
save("quack", note(130, (620, 430), .3, (1, .2, .9, .2, .6), noise=.1), gap(60),
     note(150, (600, 400), .3, (1, .2, .9, .2, .6), noise=.1))
save("ook", note(90, (330, 560), .35, (1, .5, .3)), gap(70), note(90, (360, 620), .35, (1, .5, .3)),
     gap(50), note(160, (520, 900), .38, (1, .6, .4), trem=30))
save("snuffle", *[x for k in range(3) for x in (note(70, (1500, 1100), .25, noise=.9, seed=k), gap(50))])
save("squeak", note(160, (1500, 2400, 1900), .22, (1, .3)))
save("scrape", note(350, (240, 200), .35, (1, .5), noise=.8, trem=38))
save("rumble", note(700, (60, 95, 55), .5, (1, .7), noise=.6, trem=13))
save("caw", note(170, (760, 560), .3, (1, .9, .8, .5), noise=.3), gap(80),
     note(220, (720, 480), .3, (1, .9, .8, .5), noise=.3))
