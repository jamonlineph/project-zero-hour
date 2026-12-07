# Project Zero Hour

[![CI](https://github.com/jamonlineph/project-zero-hour/actions/workflows/ci.yml/badge.svg)](https://github.com/jamonlineph/project-zero-hour/actions/workflows/ci.yml)

An open-source, modern-warfare **real-time strategy** game for **Android phones and tablets, Googlebook, Chromebooks and PC**, built with **Godot 4** and **Blender**.

It uses the classic 2000s base-building formula (builders, supply trucks, power, tech trees, veterancy, commander powers, superweapons) with original content built around what defines warfare in 2026: drones, electronic warfare and sensor networks.

**Factions:** America, the United Arab Emirates, North Korea and the European Union, all four playable, each with three Commands to choose from (sub-faction variants with their own bonuses, limits and a unit of their own).

> **Status: the game is playable end to end with placeholder art (Phases 1–3 done in code, Phase 4 polish under way); waiting on device checks, the final art and the owner's launch items.** See [tasks/PROGRESS.md](tasks/PROGRESS.md) for the latest state and [docs/screenshots/](docs/screenshots/) for how it looks.

**In the game today:**

- Skirmish against the computer on 13 maps (9 for 1v1, 4 for 2v2), three difficulties and five commander styles; or watch two computer players.
- A training mission, Operations (a short story campaign per faction) and the Gauntlet (seven computer commanders in a row).
- LAN games for up to four players, and online games through a small relay server; computer players fill empty seats, and a player whose connection drops can rejoin.
- A map editor with hills, rivers and bridges, and mods made of plain data files.
- Touch and mouse/keyboard controls with control groups, select-army, queued waypoints (Shift), fire at the ground (Ctrl+right-click) and radar alerts; a map preview before and a score screen after each match; colorblind-safe team colors, English and Spanish.

## Quick start

1. Install **Godot 4.7.x** (the standard build, not .NET) from <https://godotengine.org/download> and **Blender 5.x** from <https://www.blender.org/download/> (tested with 5.3).
2. Clone this repository.
3. Open `game/project.godot` in Godot and press **F5**. The main menu has skirmish, Operations, the Gauntlet, LAN and online games, the map editor and the developer sandbox.
4. Run the tests: `tools/run_tests.sh` (Windows: `tools\run_tests.ps1`). If Godot isn't on your PATH, set `GODOT` to its full path first.
5. Rebuild the placeholder art: `tools/build_assets.sh` (Windows: `tools\build_assets.ps1`). Set `BLENDER` to Blender's full path if needed.

## Built with AI coding agents

An owner directs this project, and AI coding agents (Claude Code, Codex, Gemini CLI, Cursor, Copilot and others) write most of the code.

- **Agents:** start with [AGENTS.md](AGENTS.md).
- **Humans:** [docs/07-ai-workflow.md](docs/07-ai-workflow.md) explains the day-to-day loop and has prompts you can copy and paste.

## The plan

| Document | What's in it |
|---|---|
| [docs/00-vision.md](docs/00-vision.md) | The game in one page, design pillars, 1.0 scope, the IP boundary |
| [docs/01-roadmap.md](docs/01-roadmap.md) | Phases 0–5, from foundations to launch, each with an exit check |
| [docs/02-architecture.md](docs/02-architecture.md) | Deterministic simulation, view, input, data, multiplayer design |
| [docs/03-coding-standards.md](docs/03-coding-standards.md) | GDScript style, Godot 3→4 pitfalls, determinism checklist |
| [docs/04-art-pipeline.md](docs/04-art-pipeline.md) | Blender → glTF models, rendered icons and sprites, budgets, naming |
| [docs/05-platforms.md](docs/05-platforms.md) | Android, Googlebook, Chromebook, desktop, Play Store requirements |
| [docs/06-legal-and-licensing.md](docs/06-legal-and-licensing.md) | Licenses, asset provenance, AI-generated content, real-world naming |
| [docs/07-ai-workflow.md](docs/07-ai-workflow.md) | How to run the project with several AI tools |
| [docs/08-testing-and-qa.md](docs/08-testing-and-qa.md) | Tests, determinism checks, device testing, performance |
| [docs/design/](docs/design/) | Game design: mechanics, factions, units and buildings, combat, economy, commander powers, controls, maps, AI |
| [docs/decisions/](docs/decisions/) | Why we chose Godot, 3D, lockstep, GDScript, JSON data and these licenses |
| [tasks/BACKLOG.md](tasks/BACKLOG.md) | Every task, in order, with acceptance criteria |

## License

- Code: **GPL-3.0-or-later** ([LICENSE](LICENSE)).
- Art, audio, data and other assets: **CC BY-SA 4.0** ([ASSETS_LICENSE.md](ASSETS_LICENSE.md)).

This is an independent fan-made project. It is not affiliated with or endorsed by Electronic Arts, the *Command & Conquer* series or any other game publisher, and it contains no content from other games.
