#!/usr/bin/env python3
"""Draw the placeholder art as 24 bit BMP files in assets/ (magenta is clear).  32 x 32 per frame
(128 x 128 for the title's painter).
Edit the pictures in any paint program instead if you like; running this again replaces them."""
import math, os, random, struct

N = 32
KEY = (255, 0, 255)
INK = (30, 24, 34)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")


class Img:
    def __init__(self, fill=None, n=N):
        self.n = n
        self.p = [[fill] * n for _ in range(n)]

    def dot(self, x, y, c):
        if 0 <= x < self.n and 0 <= y < self.n:
            self.p[y][x] = c

    def rect(self, x, y, w, h, c):
        for j in range(y, y + h):
            for i in range(x, x + w):
                self.dot(i, j, c)

    def oval(self, cx, cy, rx, ry, c):
        for j in range(self.n):
            for i in range(self.n):
                if ((i + .5 - cx) / rx) ** 2 + ((j + .5 - cy) / ry) ** 2 <= 1:
                    self.p[j][i] = c

    def line(self, x0, y0, x1, y1, c, w=1):
        steps = max(abs(x1 - x0), abs(y1 - y0), 1)
        for s in range(steps + 1):
            self.rect(round(x0 + (x1 - x0) * s / steps), round(y0 + (y1 - y0) * s / steps), w, w, c)

    def outline(self):
        n = self.n
        edge = [(x, y) for y in range(n) for x in range(n) if self.p[y][x] is None and any(
            0 <= x + a < n and 0 <= y + b < n and self.p[y + b][x + a] not in (None, INK)
            for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
        for x, y in edge:
            self.p[y][x] = INK
        return self


def save(name, *frames):
    n = frames[0].n
    w = n * len(frames)
    pad = b"\0" * (-w * 3 % 4)
    rows = b""
    for y in range(n - 1, -1, -1):
        for f in frames:
            for c in f.p[y]:
                r, g, b = c or KEY
                rows += bytes((b, g, r))
        rows += pad
    head = struct.pack("<2sIHHIIiiHHIIiiII", b"BM", 54 + len(rows), 0, 0, 54, 40, w, n, 1, 24, 0,
                       len(rows), 2835, 2835, 0, 0)
    open(os.path.join(OUT, name + ".bmp"), "wb").write(head + rows)


def painter(step):
    a = Img()
    skin, cap, shirt, legs, shoe = (240, 192, 160), (232, 232, 224), (70, 120, 200), (210, 210, 200), (80, 60, 50)
    a.rect(11 - step, 24, 4, 5, legs); a.rect(17 + step, 24, 4, 5, legs)
    a.rect(10 - step, 28, 5, 3, shoe); a.rect(17 + step, 28, 5, 3, shoe)
    a.oval(16, 20, 7.5, 6.5, shirt); a.rect(12, 20, 8, 6, (235, 235, 228))     # overalls
    a.rect(7, 17, 3, 7, skin); a.rect(22, 17, 3, 6, skin)
    a.oval(16, 10, 6.5, 6.5, skin)
    a.oval(16, 6, 7, 4, cap); a.rect(9, 7, 16, 2, cap)
    a.rect(13, 10, 2, 2, INK); a.rect(18, 10, 2, 2, INK); a.rect(13, 14, 6, 1, (170, 90, 80))
    return a.outline()


CAT_N = 20          # the cats are smaller than the painter
GINGER = dict(fur=(232, 150, 60), dark=(180, 100, 40), pale=(250, 225, 190))
EYE, NOSE = (60, 140, 60), (200, 90, 90)


def cat_head(a, x, y, fur, pale):
    """head with its middle at (x, y), looking right"""
    a.oval(x, y, 4.3, 3.8, fur)
    for ex in (x - 4, x + 2):
        a.rect(int(ex), int(y) - 4, 2, 2, fur); a.dot(int(ex) + (ex > x), int(y) - 5, fur)
    a.oval(x + 1, y + 1.8, 2.6, 1.6, pale)
    for ex in (x - 2, x + 2):
        a.rect(int(ex), int(y) - 1, 1, 2, EYE)
    a.dot(int(x) + 1, int(y) + 1, NOSE)


def cat(step, fur, dark, pale):
    a = Img(n=CAT_N)
    a.line(3, 11, 2, 5 + step * 2, fur, 2)
    a.oval(9, 12.5, 6.2, 3.8, fur)
    for x in (6, 9):
        a.rect(x, 9, 1, 3, dark)
    for x, up in ((4, step), (7, 1 - step), (11, step), (13, 1 - step)):
        a.rect(x, 15, 2, 3 - up, fur)
    cat_head(a, 14.5, 9, fur, pale)
    return a.outline()


def cat_sit(fur, dark, pale):
    a = Img(n=CAT_N)
    a.line(6, 17, 2, 16, fur, 2); a.line(2, 16, 2, 13, fur, 2)           # tail curled out behind
    a.oval(8.5, 14, 4.5, 4.8, fur)
    a.oval(11.5, 12, 3.8, 5, fur)
    for y in (11, 14):
        a.rect(5, y, 3, 1, dark)
    for x in (11, 14):                                                    # straight front legs
        a.rect(x, 13, 2, 5, fur); a.rect(x, 18, 3, 1, pale)
    cat_head(a, 13.5, 7, fur, pale)
    return a.outline()


def cat_point(fur, dark, pale):
    """stretched out like a gun dog: tail straight back, nose forward, one paw up"""
    a = Img(n=CAT_N)
    a.line(1, 10, 5, 11, fur, 2); a.rect(1, 10, 2, 2, pale)              # tail, dead straight
    a.oval(9, 12.5, 5.5, 3.2, fur)
    for x in (6, 9):
        a.rect(x, 10, 1, 3, dark)
    a.line(5, 14, 3, 17, fur, 2); a.line(8, 15, 8, 17, fur, 2)           # hind legs braced
    a.line(11, 15, 11, 17, fur, 2)                                       # one front leg down
    a.line(13, 14, 16, 15, fur, 2); a.rect(16, 17, 2, 1, pale)           # the other crooked up
    cat_head(a, 14.5, 10, fur, pale)
    return a.outline()


def bird(step):
    a = Img()
    body, wing, beak = (90, 100, 130), (60, 68, 96), (240, 180, 50)
    a.oval(16, 17, 7, 5.5, body)
    a.line(9, 17, 3, 20, wing, 3)
    a.oval(23, 13, 4.5, 4.5, body)
    a.rect(27, 13, 4, 2, beak); a.rect(27, 15, 2, 1, beak)
    a.rect(23, 11, 2, 2, (255, 255, 255)); a.dot(24, 12, INK)
    if step:
        a.oval(13, 22, 5, 7, wing)
    else:
        a.oval(13, 10, 5, 8, wing)
    return a.outline()


def noisemaker():
    a = Img()
    a.line(16, 20, 12, 29, (150, 100, 60), 3)
    a.oval(18, 13, 9, 9, (220, 70, 70))
    a.oval(18, 13, 4, 4, (250, 210, 80))
    for x, y in ((4, 6), (4, 14), (29, 4)):
        a.line(x, y, x + 2, y + 2, (250, 250, 250))
    return a.outline()


def milk():
    """a saucer of it, seen a little from above"""
    a = Img(n=20)
    a.oval(10, 12, 9, 6, (120, 150, 210))
    a.oval(10, 11, 8, 4.8, (190, 210, 244))
    a.oval(10, 11, 6, 3.4, (252, 252, 248))
    a.rect(7, 9, 3, 1, (255, 255, 255))
    return a.outline()


DOG_N = 24
COAT, PATCH, MUZZLE, TONGUE = (196, 148, 96), (112, 72, 48), (240, 222, 190), (228, 110, 120)


def dog_head(a, x, y):
    """head with its middle at (x, y), looking right: long nose, one ear hanging"""
    a.oval(x, y, 4.6, 4.2, COAT)
    a.oval(x + 3.5, y + 1.6, 3.2, 2.4, MUZZLE)
    a.rect(int(x) + 5, int(y), 2, 2, INK)
    a.rect(int(x) + 1, int(y) - 2, 1, 2, INK)
    a.oval(x - 2.6, y + 1, 2.2, 4.4, PATCH)


def dog(step):
    a = Img(n=DOG_N)
    a.line(3, 13, 1, 7 + step * 2, COAT, 2)
    a.oval(10, 15, 7.5, 4.6, COAT)
    a.oval(8, 13.5, 3.4, 2.8, PATCH)
    for x, up in ((4, step), (7, 1 - step), (12, step), (15, 1 - step)):
        a.rect(x, 18, 2, 4 - up, COAT)
    dog_head(a, 17, 10)
    a.rect(20, 13 + step, 2, 2, TONGUE)
    return a.outline()


def dog_lie():
    """flopped down, chin up, very pleased"""
    a = Img(n=DOG_N)
    a.line(4, 18, 1, 20, COAT, 2)
    a.oval(10, 18.5, 8, 3.8, COAT)
    a.oval(7, 17.5, 3.4, 2.4, PATCH)
    a.rect(13, 20, 9, 2, COAT); a.rect(20, 20, 2, 2, MUZZLE)
    dog_head(a, 16, 13)
    a.rect(19, 16, 2, 3, TONGUE)
    return a.outline()


def dog_bow():
    """the play bow: rump up, tail high, elbows down"""
    a = Img(n=DOG_N)
    a.line(4, 9, 2, 2, COAT, 2); a.rect(2, 2, 2, 2, MUZZLE)
    a.oval(7, 12, 4.8, 4.8, COAT)
    a.line(9, 13, 14, 18, COAT, 5)
    a.oval(6.5, 11, 2.6, 2.4, PATCH)
    for x in (4, 8):
        a.rect(x, 15, 2, 7, COAT)
    a.rect(13, 20, 10, 2, COAT); a.rect(21, 20, 2, 2, MUZZLE)
    dog_head(a, 16.5, 15.5)
    return a.outline()


def bone():
    a = Img(n=20)
    white, shade = (244, 236, 214), (206, 194, 168)
    a.line(5, 12, 13, 7, white, 3)
    for x, y in ((4, 11), (6, 15), (14, 6), (16, 9)):
        a.oval(x, y, 2.4, 2.4, white)
    a.line(7, 13, 12, 10, shade, 1)
    return a.outline()


def goat(step, pose=None):
    a = Img(n=20)
    coat, shade, horn, hoof = (232, 228, 214), (188, 182, 166), (150, 120, 80), (70, 60, 60)
    a.oval(8.5, 11, 6, 3.8, coat)
    a.rect(2, 7, 2, 3, coat)
    for x, up in ((3, step), (6, 1 - step), (10, step), (12, 1 - step)):
        a.rect(x, 14, 2, 5 - up, shade)
        a.rect(x, 18 - up, 2, 1, hoof)
    hx, hy = (15.5, 14) if pose == "chew" else (15, 7)
    a.line(12, 10, int(hx) - 1, int(hy), coat, 3)
    a.oval(hx, hy, 3.6, 3.2, coat)
    a.oval(hx + 2.5, hy + 1.5, 2, 1.6, shade)
    a.dot(int(hx) + 1, int(hy) - 1, INK)
    a.line(int(hx) - 1, int(hy) - 3, int(hx) - 4, int(hy) - 6, horn, 2)
    a.rect(int(hx) + 2, int(hy) + 3, 1, 3 if pose != "chew" else 1, shade)     # beard
    return a.outline()


def duck(step, pose=None):
    a = Img(n=20)
    body, wing, bill = (250, 246, 232), (206, 196, 170), (240, 160, 40)
    a.oval(8.5, 12.5, 7, 4.4, body)
    a.oval(7.5, 12, 4, 2.4, wing)
    a.rect(1, 8, 3, 3, body)
    hy = 9 if pose == "rest" else 6
    a.rect(12, hy, 3, 12 - hy, body)
    a.oval(14, hy, 3.4, 3.2, body)
    a.rect(16, hy, 4, 2, bill)
    a.dot(14, hy - 1, INK)
    if pose != "rest":
        for x, up in ((6, step), (10, 1 - step)):
            a.rect(x, 16, 1, 3 - up, bill)
            a.rect(x, 18 - up, 3, 1, bill)
    return a.outline()


def duckling(step):
    a = Img(n=12)
    down, bill = (250, 214, 70), (236, 140, 40)
    a.oval(5, 7.5, 3.6, 2.8, down)
    a.oval(8, 4.5, 2.6, 2.6, down)
    a.rect(10, 5, 2, 1, bill)
    a.dot(8, 4, INK)
    a.rect(4 + step, 10, 2, 1, bill)
    return a.outline()


def hedgehog(step, pose=None):
    a = Img(n=20)
    spine, tip, face = (112, 86, 66), (196, 170, 136), (226, 196, 160)
    if pose == "ball":
        a.oval(10, 12, 7, 6.5, spine)
        for x, y in ((6, 9), (10, 7), (14, 9), (5, 13), (9, 11), (13, 13), (8, 16), (12, 16), (15, 12)):
            a.rect(x, y, 1, 2, tip)
        return a.outline()
    up = 3 if pose == "sniff" else 0
    a.oval(8.5, 12.5, 7, 4.8, spine)
    for x, y in ((3, 11), (6, 9), (9, 8), (12, 10), (5, 13), (8, 12), (11, 13)):
        a.rect(x, y, 1, 2, tip)
    a.oval(15, 14 - up, 3, 2.6, face)
    a.rect(17, 14 - up, 2, 1, face)
    a.rect(18, 13 - up, 2, 2, INK)
    a.dot(15, 13 - up, INK)
    for x, lift in ((5, step), (9, 1 - step), (12, step)):
        a.rect(x, 17, 2, 2 - lift, face)
    return a.outline()


def gnome(step, still=False):
    a = Img(n=20)
    hat, coat, skin, beard, boot = (208, 60, 56), (70, 110, 180), (240, 192, 160), (244, 244, 238), (90, 64, 48)
    for i in range(7):
        a.rect(10 - i // 2 - 1, 1 + i, i + 2, 1, hat)
    a.oval(10, 10, 3.4, 2.6, skin)
    a.rect(8, 9, 1, 2, INK); a.rect(11, 9, 1, 2, INK)
    a.rect(6, 12, 9, 5, coat)
    a.oval(10, 13, 3, 3, beard)
    if still:
        a.rect(6, 17, 4, 2, boot); a.rect(11, 17, 4, 2, boot)
    else:
        a.rect(5 - step, 17, 4, 2, boot); a.rect(11 + step, 17 - step, 4, 2, boot)
    return a.outline()


def mole(frame):
    a = Img(n=20)
    earth, clod, fur, pink = (132, 96, 60), (166, 126, 82), (70, 62, 78), (232, 150, 150)
    if frame < 2:
        a.oval(10, 14 - frame, 7 + frame, 4 + frame, earth)
        for x, y in ((6, 12), (11, 10), (14, 13), (8, 15)):
            a.rect(x + frame * (1 if x > 10 else -1), y - frame, 2, 2, clod)
    else:
        a.oval(10, 16, 9, 3.6, earth)
        a.oval(10, 10, 5, 6, fur)
        a.oval(10, 11, 2.4, 2, pink)
        a.rect(7, 8, 1, 1, INK); a.rect(12, 8, 1, 1, INK)
        a.rect(3, 13, 4, 2, pink); a.rect(13, 13, 4, 2, pink)
    return a.outline()


def monkey(step, pose=None):
    a = Img(n=20)
    fur, dark, face = (138, 96, 64), (100, 68, 46), (240, 204, 168)
    a.line(3, 14, 1, 7, dark, 2); a.line(1, 7, 4, 5, dark, 2)             # tail with a curl
    if pose == "sit":
        a.oval(9, 14, 4.6, 4.6, fur); a.rect(6, 17, 9, 2, dark)
        hx, hy = 11, 7
    elif pose == "climb":
        a.line(9, 8, 9, 15, fur, 5)
        a.line(8, 9, 4, 2, fur, 2); a.line(12, 9, 16, 2, fur, 2)          # arms up
        a.line(8, 15, 5, 18, dark, 2); a.line(12, 15, 15, 17, dark, 2)
        hx, hy = 11, 7
    else:
        a.oval(9, 12.5, 5.6, 3.8, fur)
        for x, up in ((4, step), (7, 1 - step), (11, step), (14, 1 - step)):
            a.rect(x, 14, 2, 5 - up, dark)
        hx, hy = 14, 8
    a.oval(hx - 4, hy, 1.8, 2, face)                                      # ear
    a.oval(hx, hy, 4.2, 4, fur)
    a.oval(hx + 1, hy + 1, 3, 2.8, face)
    a.dot(hx, hy, INK); a.dot(hx + 2, hy, INK)
    a.rect(hx, hy + 2, 3, 1, dark)
    return a.outline()


def grass(seed):
    """scenery squares are 16 x 16, so that barriers can be fine"""
    r = random.Random(seed)
    a = Img((86, 148, 76), 16)
    for _ in range(11):
        x, y = r.randrange(16), r.randrange(14)
        a.rect(x, y, 1, 2, r.choice(((72, 132, 66), (104, 168, 88))))
    return a


# ---- the title screen's painter: four times the detail, with smooth edges --------------
TITLE_N, TITLE_SS = 128, 4                 # pixels a side; samples each way in a pixel
TITLE_BG = (32, 32, 48)                    # what the title screen clears to, for the soft edges


def ell(cx, cy, rx, ry):
    return (cx - rx, cy - ry, cx + rx, cy + ry,
            lambda x, y, g: ((x - cx) / (rx + g)) ** 2 + ((y - cy) / (ry + g)) ** 2 <= 1)


def box(x0, y0, x1, y1, r):                # rounded rectangle
    def inside(x, y, g):
        dx = max(x0 + r - x, 0, x - (x1 - r))
        dy = max(y0 + r - y, 0, y - (y1 - r))
        return dx * dx + dy * dy <= (r + g) ** 2
    return (x0, y0, x1, y1, inside)


def cap(x0, y0, x1, y1, r):                # thick line with round ends
    vx, vy = x1 - x0, y1 - y0
    def inside(x, y, g):
        t = max(0, min(1, ((x - x0) * vx + (y - y0) * vy) / (vx * vx + vy * vy or 1)))
        return math.hypot(x - x0 - t * vx, y - y0 - t * vy) <= r + g
    return (min(x0, x1) - r, min(y0, y1) - r, max(x0, x1) + r, max(y0, y1) + r, inside)


class Fine:
    def __init__(self, scale=1.0, ox=0.0, oy=0.0):
        self.scale, self.ox, self.oy = scale, ox, oy
        self.n = TITLE_N * TITLE_SS
        self.p = [[None] * self.n for _ in range(self.n)]

    def fill(self, shape, c, grow=0):
        x0, y0, x1, y1, inside = shape
        k, s, ox, oy = TITLE_SS, self.scale, self.ox, self.oy
        x0, x1, y0, y1 = x0 * s + ox, x1 * s + ox, y0 * s + oy, y1 * s + oy
        for j in range(max(0, int((y0 - grow) * k)), min(self.n, int((y1 + grow) * k) + 1)):
            for i in range(max(0, int((x0 - grow) * k)), min(self.n, int((x1 + grow) * k) + 1)):
                if inside(((i + .5) / k - ox) / s, ((j + .5) / k - oy) / s, grow / s):
                    self.p[j][i] = c

    def part(self, c, *shapes):
        """shapes of one colour with one outline round the lot"""
        for s in shapes:
            self.fill(s, INK, 1.8)
        for s in shapes:
            self.fill(s, c)

    def shrink(self):
        a = Img(n=TITLE_N)
        k = TITLE_SS
        for y in range(TITLE_N):
            for x in range(TITLE_N):
                got = [self.p[y * k + j][x * k + i] for j in range(k) for i in range(k)]
                if any(got):
                    a.p[y][x] = tuple(sum((c or TITLE_BG)[n] for c in got) // len(got) for n in range(3))
        return a


def title_painter(step):
    f = Fine()
    skin, blush, cap_, shade = (240, 192, 160), (228, 150, 130), (238, 238, 230), (200, 200, 196)
    shirt, bib, fold = (70, 120, 200), (236, 236, 228), (196, 196, 188)
    shoe, wood, metal = (92, 66, 52), (176, 122, 72), (192, 194, 206)
    paint, gleam = (116, 56, 168), (168, 120, 214)
    b = step * 2                                   # the body bobs; the feet stay put
    f.part(bib, box(43, 92, 59, 118, 6), box(69, 92, 85, 118, 6))
    f.part(shoe, box(36, 111, 60, 123, 6), box(68, 111, 92, 123, 6))
    f.part(shirt, ell(64, 80 + b, 28, 25))
    f.part(bib, box(49, 77 + b, 79, 104 + b, 6))
    f.fill(cap(53, 64 + b, 53, 81 + b, 3), bib); f.fill(cap(75, 64 + b, 75, 81 + b, 3), bib)
    f.fill(ell(53, 81 + b, 2.5, 2.5), (232, 180, 60)); f.fill(ell(75, 81 + b, 2.5, 2.5), (232, 180, 60))
    f.fill(box(55, 89 + b, 73, 99 + b, 3), fold); f.fill(box(56.5, 90.5 + b, 71.5, 97.5 + b, 2), bib)
    f.fill(ell(59, 101 + b, 3, 2), paint)          # a painter's overalls are never clean
    # his free arm
    f.part(shirt, cap(42, 70 + b, 33, 80 + b, 8))
    f.part(skin, cap(32, 83 + b, 30, 93 + b, 5), ell(30, 96 + b, 6, 6))
    # head
    f.part(skin, ell(39, 42 + b, 5, 6), ell(89, 42 + b, 5, 6))
    f.part(skin, ell(64, 41 + b, 25, 24))
    f.part(cap_, ell(64, 23 + b, 27, 17), box(36, 24 + b, 92, 32 + b, 4))
    f.fill(box(39, 29 + b, 89, 31 + b, 1), shade)
    f.fill(ell(72, 17 + b, 4, 3), paint)
    for x in (54, 74):
        f.fill(ell(x, 42 + b, 3.4, 4.4), INK); f.fill(ell(x + 1.2, 40.4 + b, 1.2, 1.4), (255, 255, 255))
        f.fill(cap(x - 4, 34.5 + b, x + 4, 34 + b, 1.2), (130, 84, 60))
    f.fill(ell(47, 51 + b, 4.5, 3), blush); f.fill(ell(81, 51 + b, 4.5, 3), blush)
    f.fill(ell(64, 49 + b, 4, 3.2), (224, 164, 136))
    half = ell(64, 55 + b, 9, 6)
    f.fill(half[:4] + (lambda x, y, g: y >= 55 + b and half[4](x, y, g),), (150, 70, 66))
    # brush arm, and the brush held up
    f.part(wood, cap(98, 82 + b, 108, 44 + b, 3.5))
    f.part(metal, box(99, 32 + b, 119, 45 + b, 3))
    f.part(paint, box(99, 13 + b, 119, 31 + b, 6), cap(103, 30 + b, 103, 37 + b, 2.5))
    f.fill(cap(105, 18 + b, 105, 26 + b, 1.8), gleam)
    f.part(shirt, cap(86, 70 + b, 96, 79 + b, 8))
    f.part(skin, ell(100, 76 + b, 7.5, 7))
    return f.shrink()


def tri(a, b, c):                           # a triangle, corners clockwise on the screen
    def inside(x, y, g):
        return all(((q[0] - p[0]) * (y - p[1]) - (q[1] - p[1]) * (x - p[0])) /
                   math.hypot(q[0] - p[0], q[1] - p[1]) >= -g for p, q in ((a, b), (b, c), (c, a)))
    xs, ys = (a[0], b[0], c[0]), (a[1], b[1], c[1])
    return (min(xs), min(ys), max(xs), max(ys), inside)


def title_cat(step):
    """sitting, all smiles: butter would not melt"""
    size = .65                       # a cat beside a man; feet on the same line as the painter's
    f = Fine(size, 64 * (1 - size), 123 - 121 * size)
    fur, dark, pale, pink = (232, 150, 60), (184, 104, 42), (252, 232, 200), (232, 132, 136)
    # the tail swishes
    tip = (112 - step * 8, 62 - step * 2)
    f.part(fur, cap(86, 108, 108, 100, 7), cap(108, 100, 116, 82, 7), cap(116, 82, tip[0], tip[1], 6.5))
    f.fill(ell(tip[0], tip[1], 5.5, 5.5), pale)
    f.part(fur, ell(64, 94, 29, 28), ell(44, 106, 14, 16), ell(84, 106, 14, 16))
    f.fill(ell(64, 92, 16, 22), pale)
    for x in (55, 73):                      # front legs and paws
        f.part(fur, box(x - 7, 90, x + 7, 119, 7))
        f.part(pale, ell(x, 117, 9, 6))
        f.fill(cap(x - 3, 116, x - 3, 120, .7), dark); f.fill(cap(x + 3, 116, x + 3, 120, .7), dark)
    f.part(fur, ell(64, 48, 33, 28), tri((34, 38), (33, 8), (58, 22)), tri((70, 22), (95, 8), (94, 38)))
    f.fill(tri((39, 30), (38, 16), (51, 23)), pink); f.fill(tri((77, 23), (90, 16), (89, 30)), pink)
    for x0, y0, x1, y1 in ((64, 22, 64, 32), (54, 23, 56, 31), (74, 23, 72, 31),
                           (33, 47, 42, 49), (34, 56, 42, 56), (95, 47, 86, 49), (94, 56, 86, 56)):
        f.fill(cap(x0, y0, x1, y1, 2), dark)
    f.fill(ell(56, 61, 11, 9), pale); f.fill(ell(72, 61, 11, 9), pale)
    for x in (49, 79):                      # eyes shut in contentment
        f.fill(cap(x - 7, 48, x, 42, 2), INK); f.fill(cap(x, 42, x + 7, 48, 2), INK)
    f.fill(ell(43, 58, 5, 3), (240, 140, 100)); f.fill(ell(85, 58, 5, 3), (240, 140, 100))
    f.fill(tri((59, 54), (69, 54), (64, 60)), pink)
    mouth = ell(64, 65, 7, 7)
    f.fill(mouth[:4] + (lambda x, y, g: y >= 65 and mouth[4](x, y, g),), (130, 50, 60))
    f.fill(ell(64, 69.5, 4, 2.5), pink)
    for a, b in (((64, 60), (64, 64)), ((64, 64), (57, 65)), ((64, 64), (71, 65))):
        f.fill(cap(a[0], a[1], b[0], b[1], 1), INK)
    for x0, y0, x1, y1 in ((47, 61, 22, 57), (47, 65, 23, 68), (81, 61, 106, 57), (81, 65, 105, 68)):
        f.fill(cap(x0, y0, x1, y1, .9), (255, 250, 236))
    return f.shrink()


os.makedirs(OUT, exist_ok=True)
save("painter", painter(0), painter(1))
save("title-painter", title_painter(0), title_painter(1))
save("title-cat", title_cat(0), title_cat(1))
save("cat", cat(0, **GINGER), cat(1, **GINGER), cat_sit(**GINGER), cat_point(**GINGER))
grey = dict(fur=(150, 152, 166), dark=(96, 98, 114), pale=(226, 228, 236))
save("cat-grey", cat(0, **grey), cat(1, **grey), cat_sit(**grey), cat_point(**grey))
save("bird", bird(0), bird(1))
save("noisemaker", noisemaker())
save("milk", milk())
save("goat", goat(0), goat(1), goat(0, "chew"), goat(1))
save("duck", duck(0), duck(1), duck(0, "rest"), duck(0))
save("duckling", duckling(0), duckling(1))
save("hedgehog", hedgehog(0), hedgehog(1), hedgehog(0, "ball"), hedgehog(0, "sniff"))
save("gnome", gnome(0), gnome(1), gnome(0, True), gnome(0, True))
save("mole", mole(0), mole(1), mole(2))
save("monkey", monkey(0), monkey(1), monkey(0, "sit"), monkey(0, "climb"))
save("bone", bone())
save("dog", dog(0), dog(1), dog_lie(), dog_bow())
save("grass", grass(1))
