---
name: merge-game-design
description: Merge-2 game design knowledge for Sonechko - board, item chains, generators, energy, orders, currencies, the renovation meta layer, economy pacing and the fake shop. Use when brainstorming or writing game design docs, designing item chains or generators, tuning economy or energy numbers, choosing which mechanics to build, or reviewing a design for fun, fairness and originality.
---

# Merge Game Design

Genre knowledge for designing Sonechko, a cozy merge-2 game for iPhone made for one player. Use it to steer brainstorming, to write design docs in `docs/design/`, and to review designs. Decisions belong in the design docs, not in this skill.

## Ground rules

1. **Mechanics yes, copies no.** Merge-2, generators, energy, orders and renovation are shared by the whole genre. Never reproduce a specific game's characters, story, setting, item lists, names, UI look, art or audio, Merge Mansion included. When a reference game comes up, name the principle it shows and design our own version of it.
2. **Made for one person.** Every system exists for the player's enjoyment. There is nothing to sell, so drop every retention trick that only exists to drive spending.
3. **The shop is a joke, not a trap.** See "The fake shop" below.
4. **Public repo.** Personal details (real names, photos, private jokes, dates) live in `private/` and appear in docs only as placeholders such as `{{NICKNAME}}`.

## The loops

- **Board loop (seconds to minutes):** tap a generator (costs energy) → an item appears → drag two identical items together → next tier → deliver items to an order → rewards.
- **Meta loop (sessions to weeks):** rewards (stars) pay for story tasks → tasks fix up an area and play a small scene → new areas, generators and chains unlock.

The board loop must be satisfying on its own with placeholder art. The meta loop gives it meaning. Design and prototype the board loop first.

## Building blocks

| Element | What it is | Questions to answer |
|---|---|---|
| Board | Portrait grid of cells (around 7×9 is a common start). Items and generators occupy cells. Some cells start locked or hidden and open when you merge next to them. | Size? How many cells open at start? How tight should space feel? |
| Item chain | A family of items with tiers. Two identical items merge into the next tier. | Theme per chain? How many tiers? Which tiers do orders use? What does the top tier give? |
| Generator | A tappable item that spawns tier-1 (sometimes tier-2) items of one or more chains. Has charges that recharge over time, or costs energy per tap. Generators can be a chain too: merge two to upgrade. | Which chains does each produce? Charges, cooldown, odds? Can it be upgraded? |
| Energy | Global, capped, regenerates over time, spent per generator tap. The main pacing valve. | Cap, regen rate, refill sources? |
| Orders | Characters ask for 1 to 3 specific items. 2 to 4 orders visible at once. | Who asks? How are items chosen? Reward size? |
| Currencies | Soft (coins), premium (gems: free here), progression (stars, XP). | Does each one have a clear source and a sink that matters? Can we cut one? |
| Tasks & areas | Spend stars to complete renovation tasks. Each task plays a short scene and changes the area. Finishing an area unlocks the next. | How many areas and tasks? What changes visually? |
| Board-pressure tools | Sell an item, storage slots, chests that open over time, items that need time to finish, surprise bonus items. | Which ones does this game need? (see `references/mechanics.md`) |
| Player level | XP from orders. Levels give rewards and unlocks. | Curve? What does each level give? |

## Design levers

Change one lever at a time and write the reason in `docs/design/economy.md`.

| Lever | Turn it up | Turn it down |
|---|---|---|
| Energy cap / regen | Longer sessions, less waiting | Shorter sessions, more returning |
| Open board cells | Relaxed, less sorting | Tense, more space puzzles |
| Chain length | Bigger goals, more merging | Faster payoffs |
| Generator charges / odds | Abundance | Scarcity |
| Order difficulty mix | Challenge | Flow |
| Reward size | Faster progress | Content lasts longer |

## Gift-edition principles

- **Generous by default.** Energy should rarely end a session the player wants to continue. Waiting is never longer than a coffee break.
- **Short sessions feel complete.** 5 to 10 minutes should finish at least one order and visibly move something forward.
- **No pressure.** No expiring events with penalties, no streaks that punish missed days, no "last chance" timers. Seasonal surprises are fine when they never expire harshly.
- **Room for personal touches.** Orders and characters can echo things the player loves. Some rewards can unlock small messages or memories (content in `private/`).
- **Cozy over grindy.** Clear goals, gentle feedback, satisfying sound and haptics (see the `game-feel` skill).
- **Offline and private.** No network, no accounts. Play is recorded only in the play diary, which stays on the device until someone takes it (`docs/design/play-diary.md`).

## The fake shop

- It looks and feels like a shop: packs, bundles, "best value" badges, a satisfying purchase moment.
- "Prices" are playful (hugs, kisses, compliments) or simply free. Never show real money.
- Never use StoreKit. Never imitate Apple's payment sheet, Face ID or Apple Pay confirmation UI.
- Purchases give real in-game rewards: it is the player's cheat code. A funny confirmation line is a plus.

## From idea to design docs

1. **Vision:** who it's for, the feeling in one sentence, 3 design pillars, what's out of scope.
2. **Setting & story → characters → areas and tasks.**
3. **Item chains:** themes come from the setting. Each chain gets a table (format below).
4. **Generators:** which chains each one produces, and how they upgrade.
5. **Orders & rewards.**
6. **Economy:** set targets first, then numbers, using `references/economy.md`. Use the `playground` plugin to build an interactive tuning explorer.
7. **Scope:** tag every mechanic MVP, later or never, using the build costs in `references/mechanics.md`.

One topic per file in `docs/design/`. Update the status column in `docs/design/README.md` whenever a doc changes.

## Chain table format

```markdown
### Chain: <name>  (generator: <generator name>)
| Tier | Item | Notes |
|---|---|---|
| 1 | <item> | spawned by <generator> L1 |
| 2 | <item> | |
| ... | | |
| 8 | <item> | top tier: what it unlocks or sells for |
```

Rules of thumb:
- Each tier must read as a clear step up at a glance (size, detail, sparkle). Neighbouring tiers must not look alike.
- Item names are short and concrete.
- Core chains: 6 to 10 tiers. One-off or story chains: 3 to 5.
- Early orders never require top tiers.

## Design review checklist

- Is the first minute fun without reading any tutorial text?
- Can every currency be both earned and spent, and does the spending matter?
- How often does a session end with "nothing to do" because of energy or space?
- Is anything copied from an existing game beyond genre mechanics?
- Is anything punishing, pressuring or confusing?
- Can we build it in reasonable time? (build costs in `references/mechanics.md`)

## References

- `references/economy.md`: tier math, energy pacing, rewards, progression, content length, tuning checklist.
- `references/mechanics.md`: catalog of core and optional mechanics with purpose, feel and build cost.
