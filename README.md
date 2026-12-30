# Watching Paint Dry

You are a painter. Get each level's area painted **and dry** before the time runs out, while animals walk across it.
Built on the [mkgame](mkgame) engine (a git submodule), for Linux, Windows and Android.

    git submodule update --init            # after a fresh clone
    mkgame/tools/build.sh . run            # desktop
    mkgame/tools/build.sh . install        # Android: build, install and start
    mkgame/tools/build.sh . windows        # Windows zip, cross-compiled from Linux
    tools/windows-installer.sh             # Windows installer (needs Inno Setup under wine)

## Playing

On a phone, walk with the arrow pad at the lower left; tap the lower right to use a tool and the
upper right for a sign.

Before your first game you choose **easy**, **medium** or **hard**: easy has slower animals and more
time, hard the reverse. Change it from the level screen. Winning a level unlocks the next. Leave the
title screen alone to watch a demonstration, or press HELP there. The first time an animal, tool or
kind of sign turns up, a card says what it does.

Arrows, gamepad or the left half of a touch screen to walk. Space or the right half uses the tool you carry.

Each level has two parts. First **paint** every path before the time runs out; the animals are lazy
while you do, a good moment to learn their ways. Then **guard** it until your last coat is dry.
Paint dries from the moment it is laid, so what you paint first is safe soonest, and everything must
be clean at the end. It is only passed once no paint is wet at all.

- You keep to the paths. Bends are followed for you; at a junction, choose your way.
- From level 7 some signs are **cardboard**: they sag and fall apart after a while, and that one is
  gone for the level. Pick one up before then and set it again to make it good.
- The course is walled, with exits. Cats wander out on the grass and come back in through them, and
  you can follow. A cat you push past an exit bolts out of it and sulks there a while. Set a sign while standing at an exit
  to shut it.
- The brush drags behind you. Each stretch from one junction to the next counts only when all of it
  is painted, with no paw prints or mess on it.
- A coat goes purple, blue, teal, then yellow when dry. Animals cannot harm dry paint.
  Touched-up paint needs a little time to dry, so damage near the end is costly.
- A cat sits down often. Before it takes off it stands, then points like a gun dog, and that is
  all the warning you get. The grey one mostly follows
  you; the ginger one goes for wet paint and keeps away from the grey. Walk into either and it runs
  back to a junction.
- **Wet paint signs** (X, gamepad B, or upper right of the screen) stop cats. Press where you stand to
  set one down, and again beside it to pick it up. Push a cat into one and it is trapped for a few
  seconds: it stays put, stars and all.
- **Tools** may lie out on the grass, so fetching one costs you time. You carry one; picking up
  another leaves the first in its place.
- A **saucer of milk** (level 2) is set down with Space. Cats that smell it go and drink, which keeps
  them out of the way. Once empty it turns up again where you found it.
- **The dog** (level 3) adores you and cannot be pushed. It follows you about, leaving big prints, and
  cats will not stay near it. A play bow means it is about to set off. A **bone** keeps it busy, and
  a wet paint sign blocks its way.
- **Later animals.** The **goat** eats wet paint signs. The **ducklings** follow exactly where their
  mother has been, so push her and they all go. The **monkey** climbs the outer wall, slowly, and a
  push beside the wall tips it over; you have to go round. The **hedgehog** is slow, cannot be pushed
  and leaves a wide smear; the noisemaker curls it up. A **mole** stirs a mound before it pops up:
  stamp on it. The **garden gnome** only moves while you walk away from it.
- The bird (level 4) flies over everything and leaves messes. Only the noisemaker moves it, and it takes a while
  to recharge (Space, gamepad A, or lower right of the screen).

## Making levels

To try one out, start the built game on it: `build/desktop/mkpaintdry --level 3` (on Windows,
`mkpaintdry.exe --level 3`).

Each level is a text file, `assets/level1.txt`, `level2.txt` and so on, played in order. Its top lines set
the time, drying time, speeds and brush for that level, and the map is drawn in letters; both are explained
at the top of the first. A new adversary is one class in `src/upests.pas`, listed in `Kinds` there.

`tools/test.sh` checks the rules and every level file, and reports how long a simple simulated painter
takes on each. `tools/make-art.py` redraws the placeholder pictures and
`tools/make-sounds.py` the animals' calls.

GPL-3.0-or-later (see `LICENSE`).
