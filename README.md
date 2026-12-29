# Watching Paint Dry

You are a painter. Get each level's area painted **and dry** before the time runs out, while animals walk across it.
Built on the [mkgame](mkgame) engine (a git submodule), for desktop and Android.

    git submodule update --init            # after a fresh clone
    mkgame/tools/build.sh . run            # desktop
    mkgame/tools/build.sh . install        # Android: build, install and start

## Playing

Arrows, gamepad or the left half of a touch screen to walk. Space or the right half uses the tool you carry.

- The brush drags behind you, whichever way you walk, and is narrower than a square: watch for missed strips.
  You can walk back over your own paint, wet or dry, without disturbing it. A square counts once
  three quarters of it is dry and no paws or mess are on it; when nearly done, what is still to do blinks.
- A coat goes purple, blue, teal, then yellow when dry. Animals cannot harm dry paint.
- The cat comes after you or after your wet paint, as the fancy takes it. Walk into it to push it away.
- The bird flies over everything and leaves messes. Only the noisemaker moves it.
- You carry one tool; picking up another leaves the first in its place.

## Making levels

Each level is a text file, `assets/level1.txt`, `level2.txt` and so on; the letters are explained at the top of the
first. A new adversary is one class in `src/upests.pas`, listed in `Kinds` there.

`tools/test.sh` checks the paint rules and every level file. `tools/make-art.py` redraws the placeholder pictures.

GPL-3.0-or-later (see `LICENSE`).
