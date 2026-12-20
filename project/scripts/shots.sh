#!/bin/sh
# shots.sh SIMULATOR FOLDER   walks through the game and photographs every screen
set -e
here=$(dirname "$0")
sim=$1; out=$2; mkdir -p "$out"
say() { "$here/remote.sh" "$sim" "$@" > /dev/null; }
shot() { xcrun simctl io "$sim" screenshot "$out/$1.png" > /dev/null 2>&1; echo "$out/$1.png"; }
say skip "go home" "wait 1"
for c in ${CHAPTERS:-0 1 2 3 4}; do
  say "scene $c 0" "go home" "room $c" "wait 1.5"; shot "home-$c-before"
  say "scene $c 9" "room $c" "wait 2"; shot "home-$c-after"
  say "go board" "wait 1" "auto 14" "wait 0.5"; shot "board-$c"
  say "go home" "wait 0.6"
done
say overview "wait 1.2"; shot overview
for s in "legend cloth.4" album shop energy settings family daily "project swing"; do
  say "sheet $s" "wait 0.8"; shot "sheet-$(echo "$s" | tr ' .' '--')"
done
say "sheet none" "wait 0.3"
for m in title "create b" "create cat" "level" "finale 4" "note 4"; do
  say "moment $m" "wait 2"; shot "moment-$(echo "$m" | tr ' ' '-')"; say next "wait 0.4" skip
done
say "scene 1 3" "wall open" "wait 2"; shot "wall-choose"
say "wall out a cat" "wait 4"; shot "wall-talk"
say "wall next" "wait 1" "wall auto 12" "wait 2"; shot "wall-dig"
say "wall find 3" "wait 2"; shot "wall-find"
say "wall rub all" "wait 1" "wall mend" "wait 1" "wall seam 30" "wait 2"; shot "wall-seam"
say "wall end" "wait 2" "wall next" "wait 5"; shot "wall-goodbye"
say "wall done" "wait 3" "sheet album" "wait 1" "tab 4" "wait 1"; shot "wall-album"
