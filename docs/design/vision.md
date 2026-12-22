# Vision

## The feeling

**Coming home to a place you built, full of people you made up and grew fond of.**

## The game in short

A cozy merge-2 game for iPhone. Two people move into a tiny one-room house. The player merges scraps into furniture, furnishes the house room by room, and watches the family and the house grow together. The story and setting are in [`setting-and-story.md`](setting-and-story.md).

## Who it's for

One player, `{{NICKNAME}}`, who loves building and decorating homes in life-sim games, creating families and following their lives. The game is a gift. It has no other audience, so when a choice is between "good for players in general" and "good for this player", the second wins.

## Pillars

1. **What you merge is what you place.** Merging makes the furniture that ends up in the room. Nothing important is a tool that gets used up and disappears.
2. **Her home, her family.** She creates every family member and chooses how every room, piece and outfit looks. Colour is always free, and choices can always be changed later.
3. **Someone is always glad you did it.** Every finished wish changes the room, and somebody in the family uses the new thing and reacts. Progress is seen in the home, not only in a progress bar.

## What we learn from the genre

From published teardowns and an 88-minute Merge Mansion gameplay recording, sampled every 20 seconds without sound. We take principles only, never content.

| Principle | Evidence | Our version |
|---|---|---|
| Start fast | Recording: first merge at about 2:05, first finished task at 2:48 | First merge within the first minute |
| A finished task is a 10-second show | Recording: the item flies in, the scene transforms, rewards pop, the camera moves to the next task | Furniture lands, the room changes, a family member uses it, the next wish appears |
| Curiosity carries the game | [Study of 1,699 players](https://spiral.imperial.ac.uk/entities/publication/253c32f5-d124-4a23-88b5-9aaaf114608d) of an action RPG: the strongest predictor of enjoyment and the only one of playtime (abstract only) | Hidden cells, unknown next tiers, the next arrival, the ladybug's notes |
| Effects must be earned | Same study: simply amplifying feedback lowered motivation | Small feedback for small merges, big moments only for finished pieces, rooms and chapters |
| Board space is the puzzle | [Love & Pies teardown](https://naavik.co/deep-dives/deep-dive-love-and-pies-merge2/): 31 tier-1 items take five cells, 32 take one | Keep the tidying-up tension, but with a roomier board |
| Long waits kill the mood | Recording: the first area sat at 91% for the last 26 minutes, and energy ran out or nearly out four times | No wish blocks a room for long, and energy rarely ends a session |
| No say in how it looks is a gap | [Merge Mansion teardown](https://naavik.co/deep-dives/merge-mansion-future-of-merge/): players can't choose decorations | Shape, wood, paint and cloth of every piece are chosen separately |

## What success looks like

- A 5 to 10 minute session finishes at least one wish and visibly changes the home.
- She repaints something just because she feels like it.
- She talks about the family members by the names she gave them.
- She wants to know who writes the notes, and the answer lands.

## What would make it a failure, even if it works

- It feels like chores: meters to fill, things that decay, missed days that cost something.
- Progress stalls while she waits for one rare item.
- It feels like a copy of another game, or like a game made for anyone.
- She finds out the secret before the game tells her.

## Out of scope

- Moving furniture between rooms. A piece starts in a good spot and can slide inside its room.
- Needs, hunger or mood meters.
- Several homes or families.
- Real money, network, ads, accounts, multiplayer.
- Timed events and streaks.
- Mini-games, with one exception: an outing, a small merge board with a rule of its own. No clock, no cost, and the story never needs it.

## Constraints

- iPhone, portrait, playable with one hand. Saves stay on the device.
- All in-game text is in English.
- Original characters, names, art, items and sounds. Nothing recognisable from The Sims, Merge Mansion or any other game.
- This repo is public. Personal content and the answer to the mystery live in `private/`.

## Approaches considered

| Decision | Options | Chosen |
|---|---|---|
| What the game follows | One family over time, or a series of homes for different families | **One family over time**, because the player follows her families' lives |
| Decorating freedom | Free placement, set spots with style choices, or no choice | First **set spots with three styles**. After the playtest: **free colours and shapes, and pieces that slide inside their room** |
| Release | Chapter by chapter, or the whole story at once | **The whole story before it's given.** There is no deadline, so the last note can land in a complete game |

## Biggest risk: the amount of art

Every style choice multiplies the art. As an example, 5 rooms × 10 pieces × 3 styles is 150 furniture images, before board items and characters. Ways to keep it under control:

- Finish chapter 1 completely, with final-quality art, before starting chapter 2. It shows what a chapter really costs.
- Let some styles be recolours or pattern changes of the same shape.
- If it's still too much, cut pieces per room first, then chapters. Keep the style choice.
