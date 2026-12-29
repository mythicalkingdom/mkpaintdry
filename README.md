# Watching Paint Dry

You are a painter. Get each level's area painted **and dry** before the time runs out, while animals walk across it.
Built on the [mkgame](mkgame) engine (a git submodule), for desktop and Android.

    git submodule update --init            # after a fresh clone
    mkgame/tools/build.sh . run            # desktop
    mkgame/tools/build.sh . install        # Android: build, install and start

## Playing

Arrows, gamepad or the left half of a touch screen to walk. Space or the right half uses the tool you carry.

- You keep to the paths. Bends are followed for you; at a junction, choose your way.
- The brush drags behind you. Each stretch from one junction to the next counts only when all of it
  is painted and dry, with no paw prints or mess on it.
- A coat goes purple, blue, teal, then yellow when dry. Animals cannot harm dry paint, and you can
  walk over your own paint without disturbing it.
- The cat comes after you or after your wet paint, as the fancy takes it. Walk into it and it runs
  back to a junction.
- The bird flies over everything and leaves messes. Only the noisemaker moves it.
- You carry one tool; picking up another leaves the first in its place.

## Making levels

Each level is a text file, `assets/level1.txt`, `level2.txt` and so on, played in order. Its top lines set
the time, drying time, speeds and brush for that level, and the map is drawn in letters; both are explained
at the top of the first. A new adversary is one class in `src/upests.pas`, listed in `Kinds` there.

`tools/test.sh` checks the rules and every level file, and reports how long a simple simulated painter
takes on each. `tools/make-art.py` redraws the placeholder pictures.

GPL-3.0-or-later (see `LICENSE`).
