# Sonechko 🐞

A cozy merge game for iPhone: a personal gift project, built AI-first with [Claude Code](https://claude.com/claude-code).

*Sonechko* (Ukrainian *сонечко*) means "little sun", and it's also the word for a ladybug.

Two people move into a tiny one-room house. Merge scraps into furniture, choose how everything looks, and watch the family and the house grow together over five chapters.

**Status:** the whole game is playable, from the first empty room to the last party.

## How it's built

1. **Design first.** What the game is and why is in [`docs/design/`](docs/design/README.md).
2. **Claude Code with project plugins and skills:**
   - Plugins from the official marketplace, enabled in [`.claude/settings.json`](.claude/settings.json): `superpowers` (brainstorm → design → plan → TDD), `playground` (interactive tuning explorers), `swift-lsp` (Swift code intelligence).
   - Skills in [`.claude/skills/`](.claude/skills/): a custom `merge-game-design` skill, plus pinned third-party skills for UI/UX, Apple's design guidelines, game feel, SpriteKit, SwiftUI, Swift concurrency and Swift Testing. Sources and licenses are listed in [`.claude/skills/SOURCES.md`](.claude/skills/SOURCES.md).
3. **Native Swift**, with no image or sound files: every picture, sound and tune is made by code. No backend, no real payments.

```
docs/                        what the game is and why, and the build plan
project/
  app/                       the iPhone app
  packages/Hearth/           our merge-game engine: rules, ink drawing, sound synthesis, a bot player, the board
  packages/SonechkoWorld/    this game's world: items, story, art, music, and the `studio` tool
  prototypes/                the first experiment with how merging feels
  scripts/                   what the `just` recipes call
justfile                     every command
```

Run `just` to see everything it can do. You need Xcode 26, [`just`](https://just.systems) and `jq`. Then:

```sh
just run        # build and start in the simulator
just test       # rules, content, story, and a bot that plays the whole game
just sim 16     # how the pacing feels, in numbers
```

To put it on an iPhone, create `project/app/Local.xcconfig` with `DEVELOPMENT_TEAM = XXXXXXXXXX`, connect the phone and run `just install`.

Run `claude` in this folder. When you trust the folder, Claude Code offers to install the project plugins.

Commits follow [Conventional Commits](https://www.conventionalcommits.org). After cloning, turn on the hook that checks them:

```sh
git config core.hooksPath .githooks
```

## License

The game itself is all rights reserved. The typefaces Shantell Sans and Caveat are under the SIL Open Font License (see `project/app/Sonechko/Resources/Fonts`). The bundled third-party skills keep their own MIT licenses (see `LICENSE.txt` in each skill folder).
