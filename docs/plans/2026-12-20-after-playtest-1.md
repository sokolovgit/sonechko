# After the first playtest: the plan

> Spoilers for the player, like the design it builds.

**Goal:** answer every note from the first playtest, and make the game deep enough to come back to. The rules are in [`docs/design/after-playtest-1.md`](../design/after-playtest-1.md).

**How it's built:** small steps from a game that always works. Tests come first for rules, saves and content. The bot plays whole games after every change of numbers. Every picture is looked at in the simulator at its real size. Bigger pieces are built side by side in their own worktrees, checked by somebody who didn't build them, and merged one at a time.

## Their notes, and what answers them

| Note | Answer | Step |
|---|---|---|
| Undo for a merge or a tap | Ten steps back, free. At home, everything | 1, 4 |
| A temporary auto-merge booster | Helping paws: the cat merges up to 40 pairs | 2 |
| Pop bubbles for coins | Keep or pop, both on the info bar | 1 |
| Producers change slowly, with pieces from chests or rarely from long chains | Eight looks, three different pieces for each. From big parcels, ribbons and the first level 10 | 2, 5 |
| Make things that can merge stand out | Twins glow on touch, a button counts and shows pairs, one pair hops after four quiet seconds | 1 |
| A switch for double energy | Two suns for a tap, everything one level better | 2 |
| Families share colours, the whole board has to be searched | One colour per family on half of every thing, a sage tray, six families at most | 2, 5 |
| A road map of levels with rewards | The lane home | 2 |
| The house hides the postbox | It stands in front, and now brings cards from town | 1, 2 |
| The melody gets boring | Eight themes in four forms, with rests, and a programme that follows the game | 6 |
| 8 levels are too few | 12 for six families, 10 for four | 2, 5 |
| Twisted mechanics: the packet that leaves its wrapper, the lantern that needs a free cell and activity nearby | Warmth. Paper patterns that become eight pieces, a garment and a scrap. The cat that moves into an empty parcel if a cell beside it is free | 2, 8 |
| Side events with their own boards, collections, cards, archaeology | The Old Wall, its twelve finds and postcards with their own two people | 7 |
| Few variations of things | Shape, wood, paint and cloth one by one. Things can be recoloured at home | 4, 5 |
| It lacks personalisation: house, things, clothes | The brush, the front of the house, things that move in, outfits | 4, 8 |
| Animation as smooth as in the cat game they like | Skeletons dressed in solids, drawn by our own pen | 8 |
| How does it grow when the house can't? | Rooms change, people grow, the town opens a little. One frame for every chapter and every later Book | Design |
| The best parts of other games and genres | Decorating, dressing up, cooking and digging, each starting with a merge and ending at home | 4, 7, 8 |
| Local analytics | The play diary and the note button | 1 |

## Steps

| # | What | State |
|---|---|---|
| 1 | **Nothing gets lost.** Saves that upgrade, play diary, undo, twins, bubbles, postbox | Done, in the first commits after 0.0.1 |
| 2 | **The calm board.** New engine with warmth, four tricks, pieces, the van, supper, one list of families per chapter, belt, double, paws, lane, cards from town. Old saves came along at first; then we decided to start from a clean page | Done |
| 3 | **Design and plan** written down, approved lines changed | Done |
| 4 | **Her house.** Paint box, brush, walls painted by finger, sliding, things that move in. Then shapes for every piece, the front of the house, recoloured things | Base done, the rest in progress |
| 5 | **New pictures.** Every item in its family's colour, new levels, eight looks for every producer, mats in colour | In progress |
| 6 | **Music that rests.** Eight themes, the programme, effects for the new moments | In progress |
| 7 | **The Old Wall.** Its own engine, a bot, drawings, the afternoon from invitation to shelf | In progress |
| 8 | **They're alive.** The cat and people on the new skeletons, memories, habits, scenes for two, everybody at supper, outfits and paper patterns | Figures in progress |
| 9 | **One album.** Things, patterns, finds, suppers, evenings kept as they were | Open |
| 10 | **First and last minutes.** A merge within the first minute, silence after every note, the last note closed until 1.0.0 | Open |
| 11 | **Polish.** The bot's numbers, every screen photographed, real touches in the simulator, speed, small bugs, topic docs brought up to date | Open |

## Checks before it's called done

- [ ] All tests green, `just check` clean. An old save is put aside, and a new house starts from the first box
- [ ] 16 of 16 bot games finish for each of three kinds of players (careful, practical, generous), in short sittings and in long evenings, and nobody waits longer than 25 minutes for a piece
- [ ] An hour of play without a hug doesn't empty the jar
- [ ] 400 of 400 afternoons at the wall finish
- [ ] Every screen photographed on an iPhone 17 and looked at
- [ ] Every new trick, picture and outing compared with known games
- [ ] No hint at the mystery outside `private/`, no personal data anywhere
- [ ] The board scrolls, drags and merges at full speed with the new pictures

## What only the two of them can decide

- The five notes in `private/notes.json` are drafts and need their own words.
- Whether the gift goes through TestFlight, which needs a paid Apple membership, or from the cable, which stops opening after seven days.
- ~~Whether she keeps her house.~~ Decided on 20 December: the next version starts from a clean page.
- What she loves about archaeology, and whether the wall is it.
- Which chapters stay closed until they've been played by somebody else.
