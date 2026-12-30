#!/bin/sh
# Make the Windows installer on Linux: cross-compile the game, then run Inno Setup under wine.
#   tools/windows-installer.sh    ->  installer/Output/mkpaintdry-VERSION-setup.exe
set -e
cd "$(dirname "$0")/.."
. ./game.conf
ISCC=$(ls -d "$HOME"/.wine/drive_c/Program\ Files*/Inno\ Setup*/ISCC.exe 2>/dev/null | tail -1)
[ -n "$ISCC" ] || { echo "Inno Setup not found under wine ($HOME/.wine)"; exit 1; }
mkgame/tools/build.sh . windows
(cd installer && WINEDEBUG=-all wine "$ISCC" /Qp /DMyVersion="$VERSION" mkpaintdry.iss)
echo "built installer/Output/$NAME-$VERSION-setup.exe"
