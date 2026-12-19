# Sonechko

A cozy merge-2 game for iPhone (native Swift), made as a personal gift for one player. It is not a commercial product. The project is built AI-first: design docs and plans are written with Claude, using the skills in `.claude/skills/` and the plugins enabled in `.claude/settings.json`.

## Status

Phase 1: **game design**. There is no Xcode project or app code yet. The vision and setting are approved. Next step: design the core loop. Progress is tracked in `docs/design/README.md`.

## Hard rules

- **This is a public repo.** Never commit personal data: the player's real name, photos, voice, private jokes, addresses or dates. Put that content in `private/` (gitignored) and refer to it with placeholders like `{{NICKNAME}}`.
- **Original work only.** Merge-genre mechanics are fine. Never reproduce another game's characters, story, setting, item lists, names, UI look, art, music or sounds, Merge Mansion included.
- **No real money, no network.** No StoreKit, ads, analytics, accounts or backend. The shop is fake and playful (rules in the `merge-game-design` skill). Saves stay on the device.
- **Git:** never commit or push unless asked. This overrides any skill, including superpowers, that says to commit specs or plans. Messages follow [Conventional Commits](https://www.conventionalcommits.org), enforced by `.githooks/commit-msg`.

## Where things go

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

## Tech direction (tentative, settled in tech design)

- Swift 6. SwiftUI for screens. SpriteKit or SwiftUI for the merge board, decided in tech design.
- iPhone, portrait, one-handed play. Minimum iOS version decided later (depends on the player's phone).
- Saves stored on the device only (SwiftData or Codable files). Local notifications are allowed.
- In-game text language: English.
- Distribution: TestFlight for one or two testers. The free Personal Team is enough during development.

## Tooling roadmap

- **Before coding:** upgrade to macOS 26.6+ and Xcode 27.3, then run `claude plugin install xcode@claude-plugins-official --scope project`. Apple's plugin builds, runs and tests the app, renders SwiftUI previews, drives the simulator and searches Apple's docs. Without the upgrade, use XcodeBuildMCP (`getsentry/MobileBuildMCP`) instead.
- **Art pipeline** (image generation, asset workflow): decided after the art direction doc exists.
