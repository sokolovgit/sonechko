# Merge Feel

A throwaway iPhone prototype. It answers two questions before `core-loop.md` is written:

1. Does merging feel good in the hand, with animation, sound and vibration together?
2. Do the board pressure, energy and Lucky Minute have the right rhythm?

We keep what we learn, not this code. The art is drawn in code and isn't the final style.

## Run it

1. Create `Local.xcconfig` here with `DEVELOPMENT_TEAM = <your team id>` (gitignored).
2. Connect an iPhone with Developer Mode on, then run `./install.sh`.

Turn silent mode off to hear the sound. With a free Apple account the app stops opening after 7 days; run `./install.sh` again.

## Use it

The slider button at the top right opens the tuning panel. "Try it now" jumps straight to the moments worth judging: a full 1→7 run, finishing the armchair, the ladybug, a crowded board. "Copy these settings" copies every value as text.

`./typecheck.sh` checks the code without building.
