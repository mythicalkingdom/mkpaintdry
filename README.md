# Watching Paint Dry

You are a painter. Get each level's area painted **and dry** before the time runs out, while animals walk across it.
Built on the [mkgame](mkgame) engine (a git submodule), for Linux, Windows and Android.

    git submodule update --init            # after a fresh clone
    mkgame/tools/build.sh . run            # desktop
    mkgame/tools/build.sh . install        # Android: build, install and start
    mkgame/tools/build.sh . windows        # Windows zip, cross-compiled from Linux

## Playing

Arrows, gamepad or the left half of a touch screen to walk. Space or the right half uses the tool you carry.

Each level has two parts. First **paint** every path before the time runs out; the animals are lazy
while you do, a good moment to learn their ways. Then **guard** it until your last coat is dry.
Paint dries from the moment it is laid, so what you paint first is safe soonest, and everything must
be clean at the end.

- You keep to the paths. Bends are followed for you; at a junction, choose your way.
- The brush drags behind you. Each stretch from one junction to the next counts only when all of it
  is painted, with no paw prints or mess on it.
- A coat goes purple, blue, teal, then yellow when dry. Animals cannot harm dry paint.
  Touched-up paint needs a little time to dry, so damage near the end is costly.
- A cat sits down often. Before it takes off it stands, then points like a gun dog, while the `!`
  and a target show where it is bound. The grey one mostly follows
  you; the ginger one goes for wet paint and keeps away from the grey. Walk into either and it runs
  back to a junction.
- **Wet paint signs** (X, gamepad B, or upper right of the screen) stop cats. Press where you stand to
  set one down, and again beside it to pick it up. Push a cat into one and it is trapped for a few
  seconds: it stays put, stars and all.
- The bird flies over everything and leaves messes. Only the noisemaker moves it, and it takes a while
  to recharge (Space, gamepad A, or lower right of the screen).

## Making levels

Each level is a text file, `assets/level1.txt`, `level2.txt` and so on, played in order. Its top lines set
the time, drying time, speeds and brush for that level, and the map is drawn in letters; both are explained
at the top of the first. A new adversary is one class in `src/upests.pas`, listed in `Kinds` there.

`tools/test.sh` checks the rules and every level file, and reports how long a simple simulated painter
takes on each. `tools/make-art.py` redraws the placeholder pictures.

GPL-3.0-or-later (see `LICENSE`).
