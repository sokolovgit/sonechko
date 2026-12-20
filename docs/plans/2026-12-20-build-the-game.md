# Build the game

Goal: turn the approved vision and setting into a finished, polished game. The prototype in `project/prototypes/merge-feel/` proved the merge feel (vibration especially). Verdict on it as a game: too easy, missing depth, producers hard to tell apart, needs life and animation.

## Shape

```
project/packages/Hearth/         our merge engine, knows nothing about Sonechko
  HearthCore                     rules: content model, state, actions in → happenings out, seeded random, timers
  HearthInk                      drawing in code: Pen, fabrics, sticker outlines, rasterising (Mac and iPhone)
  HearthSound                    offline synth: instruments, reverb, sequencing, file writing
  HearthLab                      bot player, pacing reports, content checks
  HearthStage                    SpriteKit board, effects, haptics and sound playback (iPhone only)
project/packages/SonechkoWorld/  the game's content: chains, chapters, story, art, music; plus the `studio` tool
project/app/                     the iPhone app: screens, home scene, saves
justfile                         every command, for people and agents
```

Rules of the architecture:
- **The engine is deterministic.** Same state + action + time + seed = same result. No clocks, no global random, no UI in HearthCore.
- **Actions in, happenings out.** Screens send an `Action`; the engine returns `[Happening]`. Animation, sound and vibration react to happenings, so each has one owner.
- **Content is data.** Adding a chain, a project or a chapter never touches the engine.
- **Everything can be checked without a human:** rules by tests, content by `studio check`, pacing by `studio sim`, art by `studio art`, screens by `just shots`.

## Steps

- [x] 1. HearthCore with tests
- [x] 2. All content as data; validator; bot; pacing tuned
- [x] 3. Item art, producers that stand out
- [x] 4. App shell, board scene, feedback, all board systems (legend, storage, levels, parcels, shop)
- [x] 5. Home scene: the dollhouse, family figures, projects, styles, story
- [x] 6. Music and sound
- [x] 7. Debug remote control and screenshot tour
- [ ] 8. Polish passes on chapter 1, then chapters 2 to 5
- [x] 9. Design docs brought up to date (done), installed on the iPhone (done)

## Log

- 2026-12-20: engine rules and all content (5 chapters, 45 projects, 21 chains) written. Research adopted: producers are merge chains; four wishes sized easy/medium/medium/hard; stars thrown by tier-5+ merges; legend sources highlight on the board; hint after idle seconds; bubbles cost coins; room light warms with each project; style buttons show the real furniture; never two pop-ups in a row.
- 2026-12-20: user asked for a soft hand-painted look like Cats & Soup (qualities only, nothing copied): thin rough brown ink, flat dusty fills, one soft shade, chubby shapes, tiny faces, frame-by-frame loops at ~10 fps with line boil. The family stays people, with a cat; characters are kept apart from the rules.
- 2026-12-20: parts feed producers (our own mechanic) after the bot showed boards drowning in parts. Coins buy wallpapers and floors. Bot: 16/16 games finish, about 15 bot-days, 10 h of perfect play, median 11 free cells.
- User allowed local commits on this branch. No pushing. Test in the simulator; the iPhone isn't connected.
- 2026-12-20 (night): all art, the app, the living house, story, music and tools built and checked in the simulator. Hidden cells became moving boxes instead of blankets, which read as ghosts and fit the story less. Story endings set their own light. Placing a project resumes after the app is killed.
- Checked: 27 tests, 16 of 16 bot games finish, 640 automatic moves without a crash, layout on iPhone SE, 17 and 17 Pro Max, device build compiles.
- Not checked yet: vibration, sound and speed on a real iPhone, and `just touch`, which needs a normal terminal.
- 2026-12-20 (early morning): walked through all four chapter changes and the ending in the simulator. Fixed the finale flashing up before the last piece was placed, and the title sitting on the roof after a cold start. Build products moved out of `~/Documents`, because `simctl install` hung on apps stored there.
- 2026-12-20: installed on the iPhone, playtest started. Code moved into `project/`: `app`, `packages`, `prototypes`, `scripts`.
