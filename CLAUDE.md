# Sonechko

A cozy merge-2 game for iPhone (native Swift), made as a personal gift for one player. It is not a commercial product. The project is built AI-first: design docs and plans are written with Claude, using the skills in `.claude/skills/` and the plugins enabled in `.claude/settings.json`.

## Status

**The whole game is playable**, all five chapters. Vision and setting are approved; the other design docs describe what was built and wait for review. Next: playtest on a real iPhone, then polish. Progress is tracked in `docs/plans/2026-12-20-build-the-game.md`.

## Map

| Where | What |
|---|---|
| `project/packages/Hearth/Sources/HearthCore` | The rules. Deterministic: `perform(Action, at:)` returns `[Happening]`. No clocks, no UI |
| `…/HearthInk` | The pen that draws everything |
| `…/HearthSound` | Offline synth and mixer |
| `…/HearthLab` | Bot player and content checks |
| `…/HearthStage` | iPhone only: board scene, effects, vibration, sound playback. `Cue` names every moment worth feeling |
| `project/packages/SonechkoWorld/Sources/SonechkoContent` | Items, chapters, balance, story |
| `…/SonechkoArt` | All drawings. `Sprite` lists them |
| `…/SonechkoScore` | Sound effects and music |
| `…/studio` | Command-line tool behind most `just` recipes |
| `project/app/Sonechko` | The app. `GameStore` owns the game; screens send it actions |

Rules of the architecture: content never touches the engine; animation, sound and vibration react to happenings; every cue has one owner.

## Working on it

- `just test` after changing rules, content or story. `just sim 16` after changing numbers.
- **Look at what you draw:** `just art /tmp/a.png cloth cat`, `just room /tmp/r.png 2`, then read the image.
- **Drive the real app:** `just run`, then `just do "scene 2 6" "go board" "auto 20"`. It prints the game state. Commands are in `project/app/Sonechko/Debug/Remote.swift`. `just shots` photographs every screen.
- Take screenshots with `xcrun simctl io "iPhone 17" screenshot /tmp/s.png`.
- Always build in Release. Drawing in Debug is about 30 times slower.
- The notes' text comes from `private/notes.json`, copied into the app by `just notes`. Never print or quote it in public files.

## Hard rules

- **This is a public repo.** Never commit personal data: the player's real name, photos, voice, private jokes, addresses or dates. Put that content in `private/` (gitignored) and refer to it with placeholders like `{{NICKNAME}}`.
- **Original work only.** Merge-genre mechanics are fine. Never reproduce another game's characters, story, setting, item lists, names, UI look, art, music or sounds, Merge Mansion included.
- **No real money, no network.** No StoreKit, ads, analytics, accounts or backend. The shop is fake and playful (rules in the `merge-game-design` skill). Saves stay on the device.
- **Git:** never commit or push unless asked. This overrides any skill, including superpowers, that says to commit specs or plans. Messages follow [Conventional Commits](https://www.conventionalcommits.org), enforced by `.githooks/commit-msg`.

## Where things go

- **Code:** `project/`, split into `app`, `packages`, `prototypes` and `scripts`. The root holds only `docs/`, `project/`, `private/`, the `justfile` and config for tools and agents.
- **Design docs:** `docs/design/`, with the index and status in `docs/design/README.md`. Superpowers design docs go here too, not in `docs/superpowers/`.
- **Implementation plans:** `docs/plans/YYYY-MM-DD-<topic>.md`, not `docs/superpowers/plans/`.
- **Personal content:** `private/` (gitignored).
- **Agent skills:** `.claude/skills/`. Third-party skills are pinned in `.claude/skills/SOURCES.md`.

## Skills and plugins

| Task | Use |
|---|---|
| Brainstorming anything new, writing designs | `superpowers:brainstorming`, plus `merge-game-design` for genre knowledge |
| Merge mechanics, item chains, economy, fake shop | `merge-game-design` |
| Tuning numbers or comparing visual options interactively | `playground` plugin |
| Visual style, palettes, typography, UX rules | `ui-ux-pro-max` |
| iPhone conventions: HIG, safe areas, accessibility | `ios-design-guidelines` |
| Juice: haptics, sound, celebrations | `game-feel` |
| SpriteKit scenes, touch input, game loop | `axiom-games` |
| SwiftUI code | `swiftui-expert-skill` |
| Swift 6 concurrency | `swift-concurrency` |
| Tests | `swift-testing-expert` + `superpowers:test-driven-development` |
| Multi-step implementation | `superpowers:writing-plans`, then `superpowers:subagent-driven-development` or `superpowers:executing-plans` |
| Bugs | `superpowers:systematic-debugging` |

Swift code intelligence comes from the `swift-lsp` plugin.

## Tech

- Swift 6. SwiftUI for screens and sheets, SpriteKit for the board, the home and effects.
- iPhone, portrait, one-handed play. iOS 26 or later.
- Saves are one JSON file on the device, with a backup. Local notifications are allowed but not used.
- In-game text language: English.
- Distribution: TestFlight for one or two testers. The free Personal Team is enough during development.

## Tooling roadmap

- **Optional:** upgrade to macOS 26.6+ and Xcode 27.3, then run `claude plugin install xcode@claude-plugins-official --scope project`. Apple's plugin builds, runs and tests the app, renders SwiftUI previews, drives the simulator and searches Apple's docs. Without the upgrade, use XcodeBuildMCP (`getsentry/MobileBuildMCP`) instead.
