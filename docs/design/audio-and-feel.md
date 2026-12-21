# Sound and feel

Every moment worth feeling is a `Cue` (HearthStage). Code names the moment, and one table says what it sounds and feels like. Each cue is fired by whatever drives its animation, so picture, sound and vibration land together.

## Vibration

The patterns from the first prototype are kept, because they were the best part of it.

- **Merges grow:** one tap at first. From the third in a run an echo, from the fourth a hum, from the sixth a little roll. Big items add a low hum of their own.
- **Rarity:** touch < drop < merge < wish < growing a producer < level < finished project < finished chapter.
- **A full board doesn't scold,** and neither does a parcel that isn't warm yet: one light tap and a soft note that doesn't fall, at most every 1.5 seconds, because late taps come a few a second. Other refusals keep their two dull taps.
- The cat's purr is 75 tiny taps that swell like breathing.

## Sounds

66 short sounds, all synthesised when the app starts. Merges climb a C pentatonic scale on a kalimba.

## Music

Three pieces in C, F and G major, so merge notes always fit on top: *board* (82 BPM, light), *home* (72 BPM, strings and an open window), *evening* (a slow waltz). They rest 18 seconds between pieces.

The notes are written out by hand in `Music.swift`. `just music` renders them into the app. Sound follows the silent switch and mixes with whatever else is playing.
