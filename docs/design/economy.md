# Economy

All numbers are in `World.balance` and `Balance` (HearthCore). `just sim 16` lets a bot play the whole game and prints the pacing. Change one number at a time and run it again.

| Currency | Comes from | Goes to |
|---|---|---|
| **Sunshine** (energy) | 1 every 2 min up to 100, levels, sunbeams, parcels, the hug counter | Tapping producers |
| **Coins** | Wishes, projects, selling, levels | Market, bubbles, cupboard shelves, swapping wishes, wallpaper and floors |
| **Dewdrops** | Levels, harder projects, first finds | Sunshine, skipping a rest, later shelves |
| **Stars** (experience) | Wishes, projects, big merges | Levels |

## What the bot found (16 games, December 2026)

| | |
|---|---|
| Finished | 16 of 16 |
| Chapters done on day | 4, 6, 9, 13, 16 |
| Play time | 10.9 hours. The bot never hesitates, so expect two to three times as much |
| Session | 12 minutes (median) |
| First project | after 31 seconds |
| Free cells while playing | 11 (median), almost never fewer than 3 |
| Longest stretch without a project | 71 minutes of play, late in the game |

## Decisions

- **Wishes refund about 30%** of what they cost. An early version gave back more than it took and the game played itself.
- **Coins pile up** for anyone who doesn't decorate. The wallpapers and floors cost about 25,000 in total, which is the point of having them.
- **Never blocked:** an empty day still gives 100 sunshine, and the hug counter always has more.
