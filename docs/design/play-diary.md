# Play diary

A record of how the game is played, so that changes rest on what happened instead of on guesses. It stays on the phone until someone takes it.

## Rules

- **The game never sends it.** It leaves the phone by cable (`just diary`) or with the share button in Settings.
- **No typed text.** Names are never recorded. The only exception is a note written with the note button.
- **The player knows about it.** Settings has a switch and one sentence that says what it's for.

## What's recorded

| Part | Contents |
|---|---|
| **Header** | Game version, time zone, iPhone model, and the full game state when the session starts |
| **Moves** | Every action given to the engine, with its time, including clock ticks that changed something |
| **Fingerprints** | After every 20 moves, a short mark of the board: what's in each cell, the coins, the sunshine and the level |
| **Around the rules** | Screens and sheets opened and closed, drags that ended nowhere, skipped lines, settings changed, stutters, sessions that ended without saying goodbye (crashes), and every little scene at home, marked when she asked for it |
| **The old wall** | When an afternoon begins and ends, each new pit and each find. Not the moves in the pit: they belong to another board, so they can't be replayed |
| **Notes** | What was typed, a screenshot, and the number of the last move |

## Why moves are enough

The engine is deterministic: the same start, moves and times always give the same game. A recorded session can be replayed and every board looked at again. Tried with a whole bot game: 66,407 moves took 3.4 MB as text, 0.4 MB compressed, and ended in exactly the same state.

- A replay needs the same rules, so it runs with the tools of the version that recorded it. Release tags make that possible.
- The report says when a session was recorded by another version. It stops counting where the replay leaves the game she played: at a move the phone only sends when it's allowed, like a merge, a gift or a sale, that these rules refuse, or after the last fingerprint that the replay still matches. Only the moves themselves are counted after that.
- New numbers can't be tried on an old recording, because the moves would no longer fit. The diary is used to teach the bot to play like the real players, and the bot then tries the new numbers.
- A new day starts by the calendar, so the time zone has to be recorded.

## The note button

For saying "this is annoying" at the moment it happens.

1. A small pencil next to the settings button, on both screens.
2. Tapping it takes a screenshot first, pauses a lucky minute, and opens one text field. There's nothing else to fill in.
3. Saving returns to exactly where the game was.

It shows in versions before 1.0.0. After that it's off unless switched on in Settings.

## Getting and reading it

| Command | What it does |
|---|---|
| `just diary` | Copies all sessions and notes from the connected iPhone into `private/diaries/` and prints the report |
| `studio diary FILE` | The report for one session |
| `studio replay FILE TIME` | Draws the board as it was at that moment |

The phone keeps the newest 20 MB.

The report answers:

- How long sessions are, and what was going on in the last two minutes before each one ended.
- Moves and sunshine per minute, and how long each project and chapter took.
- Free cells and the number of item families on the board over time, and the longest time without a merge.
- Which features were never opened.
- Which little scenes at home she saw, and which ones she asked for.
- The notes, each with its screenshot.
