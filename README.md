# Sonechko 🐞

A cozy merge game for iPhone: a personal gift project, built AI-first with [Claude Code](https://claude.com/claude-code).

*Sonechko* (Ukrainian *сонечко*) means "little sun", and it's also the word for a ladybug.

**Status:** designing the game. There is no app yet.

## How it's built

1. **Design first.** Everything about the game is decided in [`docs/design/`](docs/design/README.md) before any code is written.
2. **Claude Code with project plugins and skills:**
   - Plugins from the official marketplace, enabled in [`.claude/settings.json`](.claude/settings.json): `superpowers` (brainstorm → design → plan → TDD), `playground` (interactive tuning explorers), `swift-lsp` (Swift code intelligence).
   - Skills in [`.claude/skills/`](.claude/skills/): a custom `merge-game-design` skill, plus pinned third-party skills for UI/UX, Apple's design guidelines, game feel, SpriteKit, SwiftUI, Swift concurrency and Swift Testing. Sources and licenses are listed in [`.claude/skills/SOURCES.md`](.claude/skills/SOURCES.md).
3. **Native Swift app** (later): SwiftUI and maybe SpriteKit. No backend, no real payments.

Run `claude` in this folder. When you trust the folder, Claude Code offers to install the project plugins.

Commits follow [Conventional Commits](https://www.conventionalcommits.org). After cloning, turn on the hook that checks them:

```sh
git config core.hooksPath .githooks
```

## License

The game itself is all rights reserved. The bundled third-party skills keep their own MIT licenses (see `LICENSE.txt` in each skill folder).
