# Economy and pacing

Set targets first (session length, sessions per day, how many weeks the game should last), then derive numbers. Every number below is a starting point to tune, not a rule.

## Tier math (merge-2)

One tier-n item needs 2^(n-1) tier-1 items.

| Tier | Tier-1 items | Energy if every spawn is tier 1 (1 energy each) |
|---|---|---|
| 1 | 1 | 1 |
| 2 | 2 | 2 |
| 3 | 4 | 4 |
| 4 | 8 | 8 |
| 5 | 16 | 16 |
| 6 | 32 | 32 |
| 7 | 64 | 64 |
| 8 | 128 | 128 |

Doubling gets steep fast. Ways to soften it:
- **Tier-2 spawn chance p:** each spawn is worth (1 + p) tier-1 items on average, so the energy for tier n ≈ 2^(n-1) / (1 + p).
- **Upgraded generators** spawn higher base tiers.
- **Lucky merges:** a small chance that a merge gives a bonus item.
- **Rewards** (chests, level-ups, orders) that hand out mid-tier items directly.

**Board space:** building one tier-n item from tier-1 spawns needs about n free cells at peak (one of each lower tier, plus the new spawn). Space pressure comes from working on several chains and orders at the same time, plus the cells generators occupy.

## Energy pacing

- Active play spawns roughly 10 to 20 items per minute when energy allows (measure in the prototype).
- Energy per full session ≈ session minutes × spawns per minute. 8 minutes × 12 ≈ 100.
- **Cap:** about one full session's worth (for example 100).
- **Refill time** = cap × seconds per energy point. 1 point every 2 min → 100 refills in 3h20m. 1 point per minute → 1h40m.
- **Gift edition default:** cap 100, 1 point per minute, a full refill on level-up, and free refills in the fake shop. The first session must not hit an energy wall.

## Orders and rewards

- An item's value ≈ the energy it costs to make.
- Order coins ≈ k × total energy cost of the requested items, with k between 0.5 and 1.5.
- XP and stars per order grow with energy cost. Stars per order: 1 to 3.
- Starting difficulty mix: about 60% easy (tiers 2 to 4), 30% medium (4 to 6), 10% hard (6+).

## Progression

- XP for level L: a hand-tuned table, or base × L^1.5 as a first draft.
- Level-ups give energy, gems and unlocks (new generators, chains, storage).
- Tasks cost stars. Aim for 1 to 2 tasks per session so every session moves the story forward.

## Sources and sinks

Fill this table in `docs/design/economy.md`. Every currency needs both columns, and the sinks must matter.

| Currency | Sources | Sinks |
|---|---|---|
| Energy | regen, level-ups, chests, fake shop | generator taps |
| Coins | orders, selling items | storage slots, buying items, upgrades |
| Gems (free) | level-ups, fake shop, achievements | speed-ups, energy refills, chests |
| Stars | orders | tasks |

## Content length

Total play time ≈ Σ over areas (tasks × stars per task) ÷ stars earned per hour.

Example: 3 areas × 12 tasks × 3 stars = 108 stars. At 15 stars an hour that's about 7 hours, or roughly 6 weeks of 10-minute daily sessions. Prefer a small first release and later updates through TestFlight over a huge first scope.

## Tuning checklist

- Targets written down before any numbers.
- Model it in a sheet or an interactive playground (`playground` plugin), changing one lever at a time.
- Play the first 10 minutes yourself: no energy wall, no dead board, at least one order done.
- Record every numbers change, with the reason, in `docs/design/economy.md`.
