# Backlog

**How to use this file:** follow [AGENTS.md](../AGENTS.md) section 4. Take the first ⬜ task in the current phase whose dependencies ("Needs") are ✅. Mark it 🔄 with your tool name and date while you work, then ✅ when done. ⛔ means blocked, with the reason on the status line.

Every task has:
- **Goal:** what it achieves
- **Do:** steps and hints
- **Accept:** the acceptance criteria
- **Files:** where the work happens
- **Needs:** dependencies

Split big tasks into `P1-04a`, `P1-04b`, … before starting.

**Old faction ids:** entries written before 2026-12-11 use `ae_` / `ae` (the UAE, now `ph_`, the Philippines) and `kp_` / `kp` (North Korea, now `cn_`, China). The data, code and assets were renamed in P3-26b; this file and PROGRESS.md keep the old ids as history.

**Current phase: 0 (foundations), with device-free Phase 1 sim tasks allowed while the owner's device checks (P0-12, P0-13, P0-15) are pending.**

---

## Phase 0: Foundations

### P0-01 · Repo, plan docs and agent instructions — ✅ 2026-11-25 (Claude Code)
- **Accept:** `AGENTS.md`, tool pointer files, `docs/` (vision, roadmap, architecture, standards, pipelines, design, ADRs), `tasks/` exist and agree with each other.

### P0-02 · Deterministic sim core — ✅ 2026-11-25 (Claude Code)
- **Accept:**
  - `Fx` (16.16), `SimRng` (xorshift32), `SimHash`, `SimEntity` + `SimMover`, `MovementSystem`, `SimCommand` (move/stop, dict round trip), `SimWorld` (fixed tick, canonical command order, ownership validation, formation offsets).
  - Unit tests and determinism tests pass.

### P0-03 · Sandbox scene with camera, selection and orders — ✅ 2026-11-25 (Claude Code)
- **Accept:**
  - `main.tscn` spawns US vs RU placeholder units.
  - `RtsCamera` handles keys, wheel, middle-drag, edge pan and gestures.
  - `SelectionController` handles mouse (click, box, shift, double-click, right-click move, S stop) and touch (tap, tap-move, drag-pan, long-press box, double-tap type, pinch/twist/two-finger pan).
  - The HUD shows a status line.
  - The smoke test passes.

### P0-04 · Headless tests and smoke test — ✅ 2026-11-25 (Claude Code)
- **Accept:**
  - `tools/run_tests.sh` / `.ps1` import, run unit tests (script errors count as failures), then run the main-scene smoke test.
  - The smoke test checks that Blender models load with team colors.

### P0-05 · Blender placeholder pipeline — ✅ 2026-11-25 (Claude Code)
- **Accept:**
  - `tools/build_assets.sh` generates 7 placeholder `.glb` models, 256 px icons and optional 8-direction sprite sheets.
  - It updates `ASSET_MANIFEST.csv`.
  - Tested with Blender 5.3.0.

### P0-06 · Repo checks and CI workflow — ✅ 2026-11-25 (Claude Code)
- **Accept:**
  - `tools/check_repo.py` (banned file types, provenance, file size) passes.
  - `.github/workflows/ci.yml` runs the repo checks and the Godot tests on push and PR.
- **Note:** not yet run on GitHub (see P0-08).

### P0-07 · Publish the repo on GitHub — ✅ 2026-11-25 (owner + Claude Code: jamonlineph/project-zero-hour)
- **Goal:** the repo lives on GitHub so every AI tool can clone it.
- **Do (owner):**
  1. Create an **empty** repository (no README, license or .gitignore), private or public.
  2. Push this repo to it, or ask Claude Code in the original session to push.
  3. Set the default branch to `main`.
- **Accept:** `main` on GitHub matches the local history.

### P0-08 · First green CI run — ✅ 2026-11-25 (Claude Code: run 1 on main passed both jobs)
- **Needs:** P0-07
- **Do:**
  - Open the Actions tab and check that both jobs pass.
  - If the Godot download URL changed, fix `.github/workflows/ci.yml`.
  - If a job fails, reproduce it with `tools/run_tests.sh` and fix it.
- **Accept:** both CI jobs are green on `main`. Add a CI badge to `README.md`.

### P0-09 · GitHub housekeeping — 🔄 2026-11-25 (Claude Code: labels + issue templates done; branch protection needs the owner, steps in docs/07-ai-workflow.md)
- **Needs:** P0-08
- **Do:**
  - Protect `main` so CI must pass before merging (owner clicks; agent writes the steps).
  - Add issue templates (bug, task) under `.github/ISSUE_TEMPLATE/`.
  - Add labels: phase-0…5, sim, view, input, ui, art, audio, docs, good-first-task.
- **Accept:** templates committed; protection steps documented in `docs/07-ai-workflow.md`.

### P0-10 · Pick the final name — ⬜ (needs the owner's decision)
- **Do:**
  - The agent proposes 8 original names and, for each, checks:
    - existing games and Play Store apps with similar names
    - US and EU trademark databases (public search pages)
    - domain availability
  - The agent records its findings in `tasks/QUESTIONS.md`.
  - The owner picks one.
- **Accept:** the name is recorded in `docs/00-vision.md`. The project name in `game/project.godot` and README is updated (the folder and repo can keep the codename).

### P0-11 · Android export preset — 🔄 2026-11-25 (Claude Code: preset + CI debug APK; Gradle/AAB moved to P2-19)
- **Do:**
  - Write `game/export_presets.cfg` with an Android preset, following [docs/05-platforms.md](../docs/05-platforms.md):
    - Gradle build
    - `arm64-v8a` and `x86_64`
    - target SDK 36
    - non-resource include filter `data/*`
    - landscape orientation, resizable
    - app category game
  - Write exact owner steps in `docs/05-platforms.md`: install the Android SDK and JDK 17, Godot export templates, set the paths in Editor Settings, create a debug keystore.
  - No passwords or keystores in the repo.
- **Accept:** the preset exists. An agent with the SDK installed can export a debug APK headless with `godot --headless --path game --export-debug "Android" ../build/project-zero-hour-debug.apk`.

### P0-12 · Run on a real Android phone — ⬜ (owner + agent)
- **Needs:** P0-11
- **Do:**
  - Install the debug APK (USB, `adb install`, or by downloading it).
  - Test every touch gesture in `docs/design/controls-and-ui.md`.
  - Note the FPS shown in the HUD.
- **Accept:**
  - Sandbox runs. Every implemented touch gesture works.
  - Problems are logged as new tasks. Results are in `tasks/PROGRESS.md`.

### P0-13 · Googlebook check — ⬜ (owner + agent)
- **Needs:** P0-11
- **Do:**
  - On a Googlebook, or the Android Studio desktop emulator: resize the window during play, use the trackpad (tap, two-finger scroll, pinch), mouse and keyboard keys.
  - Confirm the HUD reflows and edge panning works.
- **Accept:** results are recorded and issues are filed as tasks.

### P0-14 · Desktop exports and build artifacts — 🔄 2026-11-25 (Claude Code: Linux + Windows presets, CI artifacts, release on v* tags; macOS still to do)
- **Do:**
  - Add Windows, Linux and macOS presets to `export_presets.cfg`.
  - Add a CI job that exports Linux and Windows builds on tags `v*` and uploads them as release artifacts. It must download the export templates matching `GODOT_VERSION`.
- **Accept:** pushing tag `v0.0.1` produces downloadable desktop builds.

### P0-15 · Visual check of the sandbox — ⬜ (needs a machine with a screen)
- **Goal:** The first session could only test headless, so check what the scene looks like.
- **Do:**
  - Run the game on a desktop. Check that:
    - the camera framing at the start shows both armies' approach
    - models face their direction of travel (front = +Z)
    - team colors appear on turret panels, vests and building bands
    - the selection rings are visible
    - the box-select overlay draws in the right place at different window sizes
  - Fix anything wrong.
  - Take a screenshot with the in-game F12 key (add it) and put it at `docs/img/sandbox.png` for the README.
- **Accept:** a screenshot is in the README; any fixes are covered by the smoke test where possible.

---

## Phase 1: Core RTS systems (placeholder art)

### P1-01 · Fixed-point angles and trigonometry — ✅ 2026-11-25 (Claude Code)
- **Goal:** angles in the sim without floats.
- **Do:**
  - Binary angles with 4096 units per turn.
  - `tools/gen_trig_table.py` generates `game/src/sim/trig_table.gd`: a constant quarter-wave sine table in Fx, 1025 entries.
  - `Fx.sin_a`, `Fx.cos_a`, `Fx.atan2_a(dy, dx)` (integer, error < 1 angle unit), `Fx.angle_diff`.
- **Accept:** tests compare against Python reference values for 64 sample angles; maximum errors are documented.
- **Files:** `game/src/sim/fx.gd`, `trig_table.gd`, `tools/gen_trig_table.py`, `game/tests/unit/test_fx_trig.gd`.

### P1-02 · Facing and turn rate — ✅ 2026-11-25 (Claude Code)
- **Needs:** P1-01
- **Do:**
  - `SimEntity.facing` (binary angle).
  - `SimMover.turn_rate` (data: `turn_rate_deg_per_s`).
  - Units turn toward their heading before moving faster than 25% speed. Infantry turn instantly.
  - The view uses sim facing (remove the view-only facing).
- **Accept:** tests for turn direction, arrival and no overshoot; determinism test still green.

### P1-03 · Map grid and passability — ✅ 2026-11-25 (Claude Code)
- **Do:**
  - `SimMap`: 2 m cells, passable flags, a building footprint layer, integer height (flat for now).
  - A temporary test map with rock obstacles, shared by the sandbox and tests.
- **Accept:**
  - Tests for cell lookups, footprint block/unblock, and conversion from world (Fx) to cell.
  - The sandbox rocks become sim obstacles (the view reads them from the map).

### P1-04 · Grid pathfinding — ✅ 2026-11-25 (Claude Code; the speed target is not met yet, see P1-04b)
- **Needs:** P1-03
- **Do:**
  - A* on the grid, 8 directions, no corner cutting, deterministic tie-breaking (f, then h, then cell index).
  - Path smoothing by line of sight.
  - A per-tick budget for searches, with queued requests.
  - `SimMover` follows waypoints.
- **Accept:**
  - Tests: around a wall, unreachable target (go to the nearest reachable cell), identical paths across runs.
  - Performance test: 50 paths per second on a 256×256 m map within 2 ms per tick on desktop.

### P1-04b · Faster pathfinding — ✅ 2026-11-26 (Claude Code: JPS + JPS+ tables; 2.4 ms worst, 0.09 ms typical on desktop)
- **Needs:** P1-04
- **Why:** measured in P1-04 (GDScript, desktop, Godot 4.7.2):
  - About 1 ms per typical 20–60 m search.
  - About 22 ms per worst-case search (corner to corner through a maze of walls on a 256 m map, ~1,800 cells expanded).
  - The P1-04 target was 50 searches per second within 2 ms per tick. Phones are 3–5× slower than desktops.
  - Until this lands, `PathingSystem.MAX_SEARCHES_PER_TICK` is 3.
- **Do:** pick one, measure, and record the result:
  - **(a)** Jump Point Search on the same grid (same rules: no corner cutting, deterministic tie-breaks).
  - **(b)** Move `Pathfinder._search` to a C++ GDExtension. Per ADR 0004 this needs a new ADR and must keep the integer rules and the same results.

  Also add a per-tick expansion budget so a single worst-case search is spread over several ticks.
- **Accept:**
  - `test_pathfinder` passes unchanged.
  - The worst-case search is under 3 ms on desktop.
  - A tick with 3 typical searches stays under 2 ms on desktop.
  - Numbers are recorded in PROGRESS.

### P1-05 · Group movement — ✅ 2026-11-26 (Claude Code: leader path shared by followers; layout kept within 12 m, grid otherwise; no flow field needed yet)
- **Needs:** P1-04
- **Do:**
  - Groups keep their relative layout: one path for the group, slot offsets.
  - Units arriving at the destination fan out.
  - Large groups (more than 12) may use a flow field.
- **Accept:** tests show units end in distinct slots near the target and don't stack.

### P1-06 · Separation and collision — ✅ 2026-11-26 (Claude Code)
- **Needs:** P1-04
- **Do:**
  - A deterministic separation pass using a spatial hash; pairs processed in sorted id order.
  - Buildings block movement.
  - Moving units nudge idle allies aside.
- **Accept:** tests: two units never overlap by more than 10% of their radius after 30 ticks; determinism test.

### P1-07 · Health, damage and death — ✅ 2026-11-26 (Claude Code)
- **Do:**
  - `SimWorld.apply_damage()`. Units die at hp ≤ 0 and are removed at the end of the tick.
  - `world.events` per tick (`died`, `fired`, `hit`) for the view and audio. The view must not mutate them.
  - Wreck props live in the view only.
- **Accept:** tests for death, removal order and events; the view removes dead units (smoke test extended).

### P1-08 · Weapons v1 — ✅ 2026-11-26 (Claude Code: splash hits enemies only; weapons act as turrets)
- **Needs:** P1-07, P1-09
- **Do:**
  - `game/data/weapons/*.json` (fields in [docs/design/combat.md](../docs/design/combat.md)) and a `SimWeapon` component.
  - Deterministic auto-targeting.
  - Reload timers.
  - Instant-hit and projectile entities (ballistic, guided) with travel time and splash.
- **Accept:** tests for range, reload, splash falloff, a target dying mid-flight, and determinism.

### P1-09 · Damage matrix and armor classes — ✅ 2026-11-26 (Claude Code)
- **Do:** `game/data/damage_matrix.json` with the values from `combat.md`. The loader validates that every pair exists. Damage goes through the matrix.
- **Accept:** tests for several pairs, and for a missing pair producing an error.

### P1-10 · Attack orders — ✅ 2026-11-26 (Claude Code: attack, attack-move, hold, stop; guard and the touch command bar moved to P1-24)
- **Needs:** P1-08
- **Do:**
  - Commands: attack target, attack-move, hold position, guard.
  - Input: A + click, H, G, and right-click on an enemy = attack.
  - Touch: a command bar placeholder.
- **Accept:** tests for each command; the smoke test orders an attack and sees damage.

### P1-11 · Vision and fog of war — ✅ 2026-11-26 (Claude Code: 8 m vision cells, teams share vision; enemy units hidden in the view; fog rendering is P1-27)
- **Needs:** P1-03
- **Do:**
  - A per-player visibility grid (visible, explored) updated every 3 ticks, with vision radius from data.
  - Targeting only hits visible enemies (except kill-chain rules later).
- **Accept:** tests for visibility, shared allied vision and the targeting restriction; determinism test.

### P1-12 · Buildings and construction — ✅ 2026-11-26 (Claude Code)
- **Needs:** P1-03, P1-07
- **Do:**
  - `game/data/buildings/*.json`. A builder component.
  - A place-building command that checks footprint, cost and prerequisites.
  - Construction progress, with several builders working together.
  - Sell for a 50% refund. Repair.
- **Accept:** tests for each rule. Sandbox: the player can build a barracks with the engineer, using a temporary debug key until P1-26.

### P1-13 · Production queues and rally points — ✅ 2026-11-26 (Claude Code)
- **Needs:** P1-12
- **Do:** queue up to 9 items, build time from data, cancel with a refund, rally point command, units spawn at the exit cell.
- **Accept:** tests for queue order, timing, cancel and rally.

### P1-14 · Tech prerequisites — ✅ 2026-11-26 (Claude Code)
- **Needs:** P1-12
- **Do:**
  - `requires` lists in data (buildings and later rank).
  - Validation in commands.
  - `ContentDb` checks that references exist.
- **Accept:** tests; data errors are reported clearly.

### P1-15 · Supply economy — ✅ 2026-11-26 (Claude Code)
- **Needs:** P1-12
- **Do:**
  - Supply sites (map data).
  - The gatherer loop as a state machine (go, load, return, unload).
  - Drop-off buildings and player credits; costs charged and refunded.
- **Accept:** tests for income, a depleted site, and gatherer retargeting; 10-minute determinism run.

### P1-16 · Power — ✅ 2026-11-26 (Claude Code)
- **Needs:** P1-12
- **Do:** `power` in building data; low-power effects (slower production; powered defenses off).
- **Accept:** tests.

### P1-17 · Veterancy — ✅ 2026-11-26 (Claude Code: pips in the view come with P1-22)
- **Needs:** P1-08
- **Do:** XP from cost-weighted damage, three ranks with bonuses (see [combat.md](../docs/design/combat.md)), and pips in the view.
- **Accept:** tests.

### P1-18 · Commander XP and rank — ✅ 2026-11-26 (Claude Code: thresholds in game/data/rules.json, to tune)
- **Needs:** P1-08
- **Do:** per-player XP and ranks 1–5 with the [commander.md](../docs/design/commander.md) pacing; HUD shows the rank. No powers yet.
- **Accept:** tests.

### P1-19 · Victory and defeat — ✅ 2026-11-26 (Claude Code: simple banner; full end screen with P1-32)
- **Needs:** P1-12
- **Do:** default rule (all buildings and builders destroyed), plus match-end events and an end screen.
- **Accept:** tests for both outcomes and for simultaneous elimination.

### P1-20 · Replays and golden replay tests — ✅ 2026-11-26 (Claude Code: F9 saves a replay; playback UI comes with P1-32)
- **Needs:** P1-08
- **Do:**
  - Replay file format: game version, content hash, seed, map, players, command log.
  - Save every match to `user://replays/`, with a playback mode.
  - `game/tests/replays/` with expected hashes; the test runner verifies them.
  - A regeneration tool.
- **Accept:** 3 golden replays pass; documented in `docs/08-testing-and-qa.md`.

### P1-21 · Lockstep scheduler (local) — ✅ 2026-11-26 (Claude Code)
- **Needs:** P1-20
- **Do:**
  - Refactor `SimRunner`: commands collect into per-tick batches per player, and tick T runs only when every player's batch for T exists (local players and AI fill theirs immediately).
  - Log a state hash every 15 ticks.
- **Accept:** tests with two simulated players and delayed batches.

### P1-22 · Unit views v2 — ✅ 2026-11-26 (Claude Code: smoke-tested headless; the screenshot from a machine with a screen is still owed, see P0-15)
- **Needs:** P1-02, P1-07
- **Do:**
  - Health bars (only when damaged or selected).
  - Veterancy pips.
  - Turret and barrel aiming using node names (`turret`, `barrel`).
  - Muzzle points (`muzzle_0`).
  - A death effect and a wreck.
- **Accept:** smoke test extended; screenshot in PROGRESS from a machine with a screen.

### P1-23 · Desktop controls complete — ✅ 2026-11-26 (Claude Code: control groups, Space+drag, bookmarks, hover and cursors; cursor images not yet seen on a screen)
- **Do:**
  - Control groups (Ctrl+1–9, 1–9, double-tap to jump).
  - Space + drag pan.
  - Camera bookmarks (F5–F8).
  - Hover highlight; cursor states for move and attack.
- **Accept:** behavior matches [controls-and-ui.md](../docs/design/controls-and-ui.md); tests where possible (controller-level).

### P1-24 · Touch controls complete — ✅ 2026-11-26 (Claude Code: touch bar, box mode, long-press radial menu; driven in the smoke test, not yet tried on a phone; guard and patrol split into P1-24b)
- **Do:**
  - Command bar (attack-move, stop, hold).
  - Group buttons (tap to select, long-press to assign).
  - Box-select toggle.
  - Long-press radial menu.
  - Deselect button.
- **Accept:** on a phone, every action in the touch table works; documented in PROGRESS.

### P1-24b · Guard and patrol orders — ✅ 2026-11-26 (Claude Code)
- **Needs:** P1-10, P1-24
- **Do:**
  - Sim: a GUARD order (stay near a unit or building, attack enemies that come close, return) and a PATROL order (move back and forth between two points, attack-moving).
  - Keys: G for guard (then click the target), and a "Patrol" entry in the radial menu and the command grid.
- **Accept:** tests for both orders, including determinism; docs/design/controls-and-ui.md updated.

### P1-25 · HUD v1 — ✅ 2026-11-26 (Claude Code: not yet checked on a real screen; phone tabs/collapsing come with P1-24)
- **Needs:** P1-13, P1-15, P1-16
- **Do:**
  - Credits, power and rank bar.
  - Selection panel with icons.
  - 3×4 build menu from data, with the grid hotkeys.
  - Production queue display.
  - A minimap drawn from sim data.
  - The phone, tablet and laptop layouts from `controls-and-ui.md`.
- **Accept:** works at 1280×720, 2400×1080 (phone) and in a resized window.

### P1-26 · Building placement UI — ✅ 2026-11-26 (Claude Code)
- **Needs:** P1-12, P1-25
- **Do:** a ghost preview with valid/invalid tint. On touch: place the ghost, drag to adjust, then confirm or cancel buttons.
- **Accept:** works with mouse and touch; tests for the validity rules (sim side).

### P1-27 · Fog rendering — ✅ 2026-11-26 (Claude Code: terrain shader plus minimap; smoke test checks hidden enemies and the fog texture)
- **Needs:** P1-11
- **Do:**
  - Feed the visibility grid to a texture and a terrain shader: black for unexplored, darkened for explored.
  - Hide enemy units outside vision.
  - Apply fog to the minimap.
- **Accept:** visual check plus a smoke test that enemy views are hidden when not visible.

### P1-28 · Effects v1 — ✅ 2026-11-26 (Claude Code: pooled particles and tracers; `effects_50` perf scenario; frame time on a phone not measured yet)
- **Needs:** P1-07
- **Do:** pooled `GPUParticles3D` for muzzle flash, tracer, explosion, smoke and death, within the mobile budget.
- **Accept:** no frame drop below budget in the performance harness with 50 explosions per second.

### P1-29 · Audio v1 — ✅ 2026-11-26 (Claude Code: 11 synthesized placeholder sounds from `tools/gen_sounds.py`; no music yet)
- **Needs:** P1-07
- **Do:**
  - Audio buses (master, sfx, ui, voice, music).
  - Pooled 3D players.
  - CC0 or original placeholder sounds for weapons, explosions and selection; log them in the manifest.
- **Accept:** sounds play on events; volume settings work.

### P1-30 · Terrain and map format v1 — ✅ 2026-11-26 (Claude Code: map folders with raw 16-bit heights, cliffs and water in the sim, terrain mesh in the view; splat textures and props come later)
- **Needs:** P1-03
- **Do:**
  - Map folder format ([maps-and-modes.md](../docs/design/maps-and-modes.md)).
  - Heightmap → terrain mesh (view) and integer heights/passability (sim).
  - One test map.
  - The sandbox loads it.
- **Accept:** tests for the loader; the view terrain matches sim heights.

### P1-30b · "material is null" errors under software OpenGL — ✅ 2026-11-28 (Claude Code: 72 → 0 errors in the 3,300-frame run; a real-GPU check is still for the owner)
- **Seen:** rendering an `ai_duel` match for about 3:40 of game time with the Compatibility renderer on Mesa llvmpipe (Xvfb) logs 24–48 `Parameter "material" is null` errors (from `material_casts_shadows`, `material_is_animated`, `material_get_instance_shader_parameters`, `material_update_dependency`, in that order). They start soon after the first vehicle wrecks and right after new unit views are created. The game keeps running; nothing visibly breaks. Not seen in the first 1,500 frames.
- **Reproduce:** `xvfb-run -a godot --rendering-driver opengl3 --path game -- --scenario=ai_duel --screenshot=/tmp/x.png --screenshot-frames=3300`, then grep the output.
- **Suspects:** a material override or surface override material (wreck darkening in `UnitView.become_wreck`, team-color duplicates in `TeamColors.apply`, `UnitStatus` materials) reaching the renderer before it exists or after it was freed.
- **Accept:** the run above logs no such errors; check it on a real GPU too (Mobile renderer).
- **Found (bisect, 3,300 frames each):** all effects off → 72 errors (particles are not it); no wreck darkening → 0; no team-color duplicates → 0. The errors came from the two together: `UnitView.become_wreck` set `material_override` on meshes whose surfaces held team-color duplicates (`TeamColors.apply`). The wreck look now swaps each surface's material instead (`set_surface_override_material`), which releases the duplicates cleanly → 0 errors. `smoke_main.gd` checks that wreck parts use no `material_override`.

### P1-31 · Skirmish AI v0 — ✅ 2026-11-26 (Claude Code: AI duel ends at about 5:00 game time; play it with `godot --path game -- --scenario=skirmish_vs_ai`)
- **Needs:** P1-13, P1-15, P1-10
- **Do:**
  - AI player in the sim using `SimRng` and commands only.
  - Build order from `game/data/ai/*.json`.
  - Gather, produce and attack in waves.
- **Accept:** a headless AI-vs-AI match reaches victory within 30 minutes of game time, with no errors, deterministically.

### P1-32 · Main menu, skirmish setup, pause — ✅ 2026-11-26 (Claude Code: one map and normal AI for now; more choices arrive with P2-11/P2-12)
- **Do:** scene flow: menu → setup (faction, color, AI, map, credits) → match → end screen → menu. Pause menu.
- **Accept:** smoke test drives the flow headless.

### P1-33 · Performance harness — ✅ 2026-11-26 (Claude Code: battle, march and view scenarios; CI gate on normalized medians; optimizations cut the sim from 34–79 ms to about 9–12 ms per tick on desktop, see P1-33b)
- **Do:**
  - `game/tests/perf/` scenes that spawn N units moving and fighting.
  - Record sim ms per tick and frame time.
  - CI fails on more than 20% regression against `perf_baseline.json`.
- **Accept:** baseline committed; documented.

### P1-33b · Sim within the phone budget at 300 units — ⛔ (waiting on Q-7 and a phone measurement)
- **Needs:** P1-33, P0-12
- **Do:**
  - Measure `tools/run_perf.sh` numbers on a mid-range phone (an export with the perf scenes, or the phone test from P1-37).
  - If over 8 ms per tick: follow the owner's answer to Q-7 (C++ GDExtension for separation and movement through a new ADR, or rule and scale changes).
- **Accept:** ≤ 8 ms per tick at 300 entities on the mid-range test phone; golden replays unchanged unless the owner approved a rule change.

### P1-34 · Placeholder art for the vertical-slice roster — ✅ 2026-11-26 (Claude Code: 35 models and icons; special abilities such as jamming, transport and endurance come with Phase 2)
- **Do:**
  - Add specs and data for every unit and building in [vertical-slice.md](../docs/design/vertical-slice.md).
  - Add archetypes if needed: a launcher truck, a helicopter for later.
  - Build them and hook them into `game/data`.
- **Accept:** all slice IDs have a model, an icon and a data file; tests pass.

### P1-35 · Settings — ✅ 2026-11-26 (Claude Code: from the main and pause menus; volumes take effect once P1-29 adds the audio buses)
- **Do:**
  - Settings: render scale, fps cap (30/60/unlimited), shadows, UI scale, key rebinding, edge-pan toggle, battery-saver preset.
  - Saved in `user://settings.cfg`.
- **Accept:** settings persist and apply live.

### P1-36 · Low-end renderer fallback — ⛔ code done 2026-11-26 (Claude Code); waiting on a low-end phone test (owner)
- **Do:**
  - Detect weak or Vulkan-less devices and use the Compatibility renderer.
  - A low-quality preset.
  - Test on a low-end phone.
- **Accept:** runs at 30 fps or better on the low-end test device.

### P1-37 · Cross-device determinism check — ⛔ code done 2026-11-26 (Claude Code); waiting on a phone run (owner, P0-12)
- **Needs:** P1-20, P0-12
- **Do:** a debug menu entry plays a golden replay and shows the final hash. Compare a phone (ARM) with a desktop (x86).
- **Accept:** identical hashes, recorded in PROGRESS.

### P1-EXIT · Phase 1 exit check — ⬜ (owner)
- **Accept:** a full 1v1 skirmish against AI v0 on a mid-range phone; 30 fps or better with 300 units; golden replays and the cross-device hash match.

---

## Phase 2: Vertical slice (America vs North Korea)

*Started 2026-11-26 at the owner's request, in parallel with the Phase 1 device checks (P1-EXIT).*

### P2-01 · Drone endurance and return to launcher — ✅ 2026-11-26 (Claude Code: drones also fly now: straight paths over any terrain)
- **Needs:** P1-08, P1-04
- **Accept:** drones have `endurance_s`, return at 20%, and crash at 0; tests.

### P2-02 · Counter-drone weapons — ✅ 2026-11-26 (Claude Code: microwave and airburst gun exist as weapon data for the Phase 3 rosters)
- **Needs:** P2-01
- **Accept:** laser (single target, unlimited ammo), microwave (cone area) and gun variants follow `combat.md`; tests.

### P2-03 · Jamming fields and spoofing — ✅ 2026-11-26 (Claude Code)
- **Needs:** P2-01
- **Accept:** fields affect drones and guided weapons as specified; fiber-optic immunity; spoofing uses `SimRng`; tests, including determinism.

### P2-04 · Kill chain — ✅ 2026-11-26 (Claude Code: recon drones spot; sniper and recon teams and satellite passes join when they exist)
- **Needs:** P1-11
- **Accept:** `needs_spotter` weapons fire beyond their own vision only at spotted targets; losing the spotter breaks guided shots; tests.

### P2-05 · Upgrades system — ✅ 2026-11-26 (Claude Code)
- **Needs:** P1-14
- **Accept:** global and per-unit upgrades from data; models show upgrade attachments by node name; tests.

### P2-06 · Active protection and cage armor — ✅ 2026-11-26 (Claude Code)
- **Needs:** P2-05
- **Accept:** charges, interception chance, reload; cage reduces drone damage for the first N hits; tests.

### P2-07 · Interceptable strikes — ✅ 2026-11-26 (Claude Code: strikes are launched by commander powers in P2-09)
- **Needs:** P1-08
- **Accept:** missiles and strike aircraft are entities; air-defense sites spend interceptor stock; tests.

### P2-08 · Decoys — ✅ 2026-11-26 (Claude Code: North Korea's decoy tank; deployed by its commander power in P2-09)
- **Needs:** P1-11
- **Accept:** enemies see decoys as real units until close or scouted; decoys die in one hit; tests.

### P2-09a · Commander powers in the sim — ✅ 2026-11-26 (Claude Code: power data, points, every rank 1–3 power for America and North Korea, plus North Korea's rank-5 decoys)

### P2-09b · Power bar and commander tree UI — ✅ 2026-11-26 (Claude Code: the bar may crowd the F1 help text on small screens; P2-17 UI pass)
- **Needs:** P2-09a
- **Accept:** a power bar (mouse and touch) with cooldowns; a commander panel to spend points; targeted powers aim with a click or tap; the minimap goes dark while blinded by a cyberattack.

### P2-09 · Commander power tree (ranks 1–3, America and North Korea) — ✅ 2026-11-26 (done as P2-09a and P2-09b)
- **Needs:** P1-18, P2-07
- **Accept:** a tree from data; spend points; power bar UI (mouse and touch); every rank 1–3 power from `commander.md` works; tests.

### P2-10 · Slice content data — ✅ 2026-11-26 (Claude Code: a test keeps data and doc in sync)
- **Needs:** P1-34
- **Accept:** all slice units and buildings have final first-pass numbers from `vertical-slice.md` in JSON; `ContentDb` validates them.

### P2-11 · Skirmish AI v1 — ✅ 2026-11-26 (Claude Code: results logged with `tests/tools/ai_matches.gd`; found a west-side advantage, see P2-11b)
- **Needs:** P1-31, P2-09
- **Accept:** easy and normal difficulty for America and North Korea; counter-building; uses powers; AI-vs-AI results logged.

### P2-11b · Find and remove the west-side advantage — ✅ 2026-11-26 (Claude Code: on Twin Ridge each side won 20 of 40; see P2-11c for faction balance)
- **Seen (2026-11-26, `ai_matches.gd`, normal vs normal on the sandbox map):** player 1 (west) won 8 of 8 as America and 6 of 6 when the factions were swapped (North Korea west), so it is a side bias, not faction balance. Making fire simultaneous within a tick (a real fairness fix, done in P2-11) did not change it.
- **Suspects:** the sandbox map is not mirrored (rocks, one contested supply site at x 86 instead of 88, the ridge centered at x 65); the AI's building-spot search tries east first, which is toward the front for the west player and toward the map edge for the east player; player 1's AI thinks one tick earlier.
- **Do:** test each suspect with `godot --headless --path game --script res://tests/tools/ai_matches.gd -- 10 normal normal [swap]`; fix the cause; P2-12's mirror-fair map will be judged with the same tool.
- **Accept:** on a mirrored map, neither side wins more than 55% of 40 runs.

### P2-11c · Faction balance: North Korea beats America in AI-vs-AI — ✅ 2026-11-27 (Claude Code: America won 18 and North Korea 20 of the 40 canonical runs; over 120 runs America 58%, east side 53%)
- **Seen (2026-11-26, Twin Ridge, normal vs normal, 40 runs):** North Korea won all 40, from either side. Side fairness is fine (P2-11b); this is balance or AI play.
- **Suspects:** America's preset spends on rocket artillery that needs spotters and on recon drones the AI doesn't use well; North Korea's cheaper squads, cage armor and Reserve Call-Up snowball; America's composite armor arrives later than North Korea's reactive armor.
- **Do:** try one change at a time and measure with `ai_matches.gd` (20 runs each way); prefer AI preset fixes before changing unit numbers (those must stay in sync with `vertical-slice.md`, see P2-10).
- **Accept:** neither faction wins more than 60% of 40 normal-vs-normal runs on Twin Ridge; final tuning comes from human playtests (P2-20).
- **Found:** the US AI never built recon drones (unarmed units weren't counted in its army), so its spotter-guided rocket artillery had no spotters; the AI also didn't count queued units and kept queueing the same type. Mirror matches (same faction on both sides) then showed two side biases: buildings with an odd width snapped 2 m east of the mirror point, and the AI had no randomness, so every seed replayed nearly the same game and tiny order effects decided all of them.
- **Fixed:** spotters join the army; queued units count; both AIs think on the same tick; footprint snapping and exit-cell ties go toward the map middle (mirror-fair); the AI has its own seeded rng (wave size ±1, first attack ±15 s, unit-mix and target noise). Tests: `test_fairness.gd`.

### P2-11e · Faction balance on Riverside — ✅ 2026-11-27 (Claude Code: Riverside North Korea 23 – America 17; Twin Ridge America 23 – North Korea 17; see P2-12b for a possible side effect)
- **Seen (2026-11-27, Riverside, normal vs normal, `ai_matches.gd ... map=riverside stats`):** sides are even, but North Korea won 29 of 39 runs, then 68 of 80 after the recon-drone cap. Matches last about 11 minutes (Twin Ridge: 5).
- **Found so far:** America's vehicle depot almost never builds. Its most-needed unit is usually rocket artillery (1300 credits); the depot waits to afford it while the barracks spend the credits first, so in 8 games America built 1 rocket artillery and 16 tanks against North Korea's 39 tanks (over 20 later games: 1 rocket artillery, 74 tanks against 147). Recon drones are still lost and replaced about 33 times a game even with at most 2 alive; check whether they crash at the end of their endurance while following attack-moves. North Korea's units cost 10–20% less, so its plant gets through more often.
- **Do:** make the AI save for its most-needed unit (choose for every idle factory first, then buy in order of need and stop when the top choice is unaffordable); then re-measure. Also check Reserve Call-Up (3 free squads every 3 minutes) over long games.
- **Accept:** neither faction wins more than 60% of 40 Riverside runs, and Twin Ridge stays within 60% too.
- **Done so far (2026-11-27):** factories save for the most-needed unit (`AiProduction`); recon drones stay over the army instead of leading it; America's preset attacks with the same wave as North Korea's (7 units, from 200 s). Powers are not the cause: with powers off for both, North Korea still won 16 of 19.
- **Measured:** Riverside 40 runs: North Korea 26, America 14 (65%); Twin Ridge 40 runs: 20–20. Every North Korean unit is 8–20% more cost-efficient on paper (hp × dps / cost²); cheaper American units (tank 900, squad 225, anti-tank team 375) gave 65% in a 20-run test. In the same 40 Riverside runs the west won 26 (player 1 is always west in these runs), so a player-order bias was checked with same-faction mirror matches on Riverside: west 21, east 18 over 39 (54%), so there is no side bias; the 65% was noise on top of the faction gap.
- **Cause found:** America's rocket artillery needs a spotter to fire beyond its own sight, and the AI's 2 recon drones hovered over the army's center. Tests (20 runs each): rockets without the spotter rule → America 13–7; unguided rockets with the rule (immune to jamming) → North Korea 15–5; so the spotter rule, not jamming, held America back. Cheaper American units broke Twin Ridge (America 30–10) and were rejected; no artillery for either side still left North Korea at 12–7.
- **Fix:** the AI's spotters fly 30 m ahead of the army toward its target while attacking (forward observers), and America's preset keeps 3 instead of 2 (`max_spotters`). 40 runs each: Riverside North Korea 23, America 17 (57.5%); Twin Ridge America 23, North Korea 17 (57.5%).

### P2-12b · Check Riverside side fairness with the new AI — ✅ 2026-11-27 (Claude Code: cause was the move formation always filling west to east; now it fills from the side facing the destination. Mirror runs west 43, east 35 over 78 (55%), from 100 of 157 (64%) before)
- **Seen (2026-11-27):** with the P2-11e AI, faction matches on Riverside went to the west 29 of 40 (65% and 72% in two batches), while same-faction mirror matches with the earlier AI were even (west 21, east 18). Player 1 is always west in `ai_matches.gd`.
- **Do:** run 40+ mirror matches per faction with the current AI (`ai_matches.gd` can't do mirrors yet; add a `mirror` option); if the west still wins more than 55%, find the cause as in P2-11b (mirror diffs) before changing the map.
- **Accept:** mirror and swapped faction runs both within 55% for either side.
- **Found:** a `mirror=<faction>` option and a `flip` option (player 1 in the east) in `ai_matches.gd`. Before the fix: mirror runs west 52 of 77, flipped west 48 of 80. Paths were symmetric (both sides use the same bridge), so the cause was elsewhere: `Formation.grid_offsets` filled the grid west to east for every move order, so a westward army formed up differently from an eastward one. `WorldCommands.move` now flips the grid toward the destination; `test_mirrored_groups_get_mirrored_formations` checks it. Golden replays and the determinism hash were regenerated (new hash 545746504).
- **After (20 runs per batch):** mirror America 10–9 (one draw), mirror North Korea 12–8, flipped America west 12–7, flipped North Korea west 9–11: west 43, east 35 (55%, inside the noise for 78 games).
- **Faction runs after the fix** (40, America against North Korea, both ways round): west 18, east 22; North Korea 26–14 (65%), against 23–17 in P2-11e. See P2-11f.

### P2-11f · Riverside faction balance after the formation fix — ⬜
- **Seen (2026-11-27):** after P2-12b, 40 Riverside runs went North Korea 26, America 14 (65%); P2-11e had 23–17. Over both batches North Korea won 49 of 80 (61%).
- **Also seen:** Desert Crossroads (40 runs) east 25, west 15, and North Korea 15–5 in faction games; Frostwood America 13–7 with even sides.
- **Do:** after P3-07 (crushing changes tank-versus-infantry fights), run 80 faction matches on Riverside and 40 on Twin Ridge and the new maps, and 40 more mirror matches on Desert Crossroads; if one faction wins more than 58% overall, find which unit pairing decides it (as in P2-11e) before touching prices.
- **Accept:** each faction within 42–58% over 80 Riverside runs, and no map beyond 60%.
- **2026-11-28 (Claude Code):** stats over 12 runs: both sides spend about the same, but North Korea builds far more tanks (108 vs 66 in 6 runs) while America answers North Korean infantry only with IFVs, which the tanks eat. North Korea also counters infantry with howitzers (splash). America's preset now counters infantry with IFVs and rocket artillery. Paired on the same 40 seeds: North Korea 25–15 before, 22–18 after (55%). Crushing changed no winner in 20 paired seeds.
- **Unarmed support (2026-11-28):** the AI only counted armed units and spotters as army, so it never counted medics, swarm trucks or jammers and kept building them (an EU AI had 10 medics by 5:00; the UAE overbuilt 1,300-credit swarm trucks). Everything built that moves now counts; unarmed support travels in the middle of the army.
- **Group speed (2026-11-28):** a mixed group now moves at its slowest ground member's pace (`SimMover.group_speed`, set by group move orders), so fast units no longer arrive alone. Same 20 seeds: America 8–12 before, 12–8 after. Still to do: 80-run check on all maps.

### P2-11d · Split `sim_world.gd` — ✅ 2026-11-27 (Claude Code: sim_world.gd 346 lines, content_db.gd 412; golden replays and the determinism hash unchanged)
- **Seen (2026-11-27):** `game/src/sim/sim_world.gd` is about 790 lines, almost twice the 400-line guideline.
- **Do:** move cohesive parts (spawning, placement and footprints, the spatial queries) into helper scripts without changing behavior; golden replays must stay unchanged.
- **Accept:** each file under about 400 lines; all tests pass with no replay regeneration.
- **Also:** `game/src/data/content_db.gd` is about 710 lines; split its loaders the same way.

### P2-12 · Map "Riverside" — ✅ 2026-11-27 (Claude Code: west 42, east 38 of 80 runs; North Korea dominates there, see P2-11e)
- **Needs:** P1-30
- **Accept:** a map per `vertical-slice.md` that is fair in AI-vs-AI runs (neither side wins more than 55% of 40 runs).
- **Result:** first 40 runs: west 22, east 17, 1 unfinished (56%, inside a 40-run sample's ±8% noise); after the AI's recon-drone cap and stall fix, 80 runs: west 42, east 38 (52.5%). Every skirmish map is an exact mirror (`test_maps.gd`).

### P2-13 · Final art: US slice set — ⬜ (artist or agent + owner review). 2026-11-30 (Claude Code): an art pass on the procedural generators (every tracked and wheeled vehicle and every block building, all factions; see the art pass section of docs/04-art-pipeline.md) moved the placeholders toward the classic look; hand-made final art is still to do
- **Needs:** P2-15
- **Accept:** each US slice asset follows `04-art-pipeline.md`; icons rendered; manifest updated. Split into one task per asset if needed.

### P2-14 · Final art: North Korea slice set — ⬜
- **Needs:** P2-15
- **Accept:** as P2-13.

### P2-15 · Export script for hand-made `.blend` files — ✅ 2026-11-27 (Claude Code: `tools/export_blend.sh`, provenance sidecar per file, self-test `tools/test_export_blend.sh`)
- **Accept:** `blender/export_blend.py` exports `art_source/**/<id>.blend` to `.glb` and renders icons and sheets with the same settings as the placeholders, then updates the manifest.

### P2-16 · Infantry skeleton and animations — ✅ 2026-11-27 (Claude Code: shared `squad_rig` with 9 generated animations in every infantry model; `InfantryAnimator` drives an AnimationTree from sim state; poses in `docs/screenshots/infantry/`)
- **Accept:** a shared rig plus an animation set (idle, walk, run, aim, fire, prone, 2 deaths, enter building) from CC0 or original sources; a Godot `AnimationTree` hooks them to sim states.

### P2-17 · UI art pass — ✅ 2026-11-27 (Claude Code: `UiTheme` with the OFL font Inter, framed panels and buttons, bigger command-grid buttons with icons and hotkey tags; screenshots in `docs/screenshots/ui/`)
- **Accept:** a Godot `Theme`, an OFL font, framed icons, readable at phone size.

### P2-18 · Audio pass — ✅ 2026-11-27 (Claude Code: 9 new generated effects, alerts wired to sim events, an original generated music track; all CC BY-SA, in the manifest)
- **Accept:** weapons, explosions, UI, acknowledgements, one music track; all in the manifest.

### P2-19 · Google Play internal testing — ⬜ (owner + agent)
- **Needs:** P0-11
- **Accept:**
  - A Gradle-build Android preset exports an AAB (`--install-android-build-template`), targeting SDK 36.
  - The owner has a Play developer account and the app is created with Play App Signing.
  - The first AAB is uploaded by hand.
  - A CI job uploads later builds to the internal track using repository secrets the owner sets up. No keys in the repo.

### P2-20 · Playtest program — ⬜ (owner)
- **Accept:** 5 or more testers, a feedback form, and bugs triaged into the backlog.

### P2-EXIT · Vertical slice exit check — ⬜ (owner)
- **Accept:** see [vertical-slice.md](../docs/design/vertical-slice.md).

---

## Phase 3: Production (epics: break into tasks before starting)

| ID | Epic |
|---|---|
| P3-01 | Complete America and North Korea rosters ([units-and-buildings.md](../docs/design/units-and-buildings.md)) — ✅ 2026-11-29, started 2026-11-28 (Claude Code): anti-air vehicles for all four factions (`shorad`, guided anti-air missiles, from the vehicle factory; the AI counters aircraft with them); sniper team and infiltrators came with P3-09. ✅ 2026-11-29 (Claude Code): light vehicles (America's light tactical vehicle, carries one squad; North Korea's light utility truck, carries two), North Korea's heavy rocket launcher, America's loitering munition team (barracks), and the remaining buildings: America's battle network center (Networked Fires), space operations center, point defense turret; North Korea's artillery command post (Massed Fires), jamming station (buildings can carry a `jammer` now), hardened gun position, anti-aircraft gun nest. The AI builds the light vehicles and heavy rockets; turtles add only the defenses their build order can reach. Placeholder art. Later: AI use of the tech and radar buildings |
| P3-02 | UAE faction: roster, mechanics (procurement, sovereign fund, swarm drones, desert raiders), art, AI preset — 🔄 split 2026-11-27 (Claude Code): **P3-02a** ✅ playable base roster (11 units, 8 buildings, weapons, 3 upgrades, rank 1/3/5 powers that use existing power kinds, placeholder art, `ae_default` AI preset, any-faction-vs-any skirmish menu); **P3-02b** ✅ sovereign fund (3% of unspent credits a minute, at most 300; `ae_unlock_fund` doubles the cap; `FundSystem`, `test_fund.gd`); **P3-02c** ✅ swarm-drone truck (`SimLauncher`, `LaunchSystem`: 5 drones at a visible ground enemy within 90 m every 40 s; `test_swarm.gd`); **P3-02d** ⛔ desert raiders' off-road speed (waiting on Q-8: terrain types; needs road/terrain types; until then raiders are simply fast); **P3-02e** ✅ procurement (2026-11-28, Claude Code: the Defense Procurement Office orders top-tier units at +30%, a cargo flight drops each off 30 s later and can be shot down; the "Emergency procurement" power (rank 1) halves the next wait; the UAE AI builds and uses both; `test_procurement.gd`); **P3-02f** 🔄 special-forces abilities ✅ (`AbilityDef`, USE_ABILITY, `AbilitySystem`: "Call Strike" and "Disable Building", HUD buttons, AI use; `test_abilities.gd`); the "Laser shield" power ✅ (2026-11-28, Claude Code: `LaserShield`, `test_laser_shield.gd`); **P3-02g** 🔄 balance the UAE with AI runs (2026-11-28: the real cause of its losses was a missing free truck on its logistics hub; after that fix the UAE won 74%, so its earlier buffs were rolled back in steps. Riverside, 20 runs against North Korea and America each: 74% → 20% → 35% → 55% (20 runs, 2026-11-28, before helicopters). Measure again with 40+ runs on all maps); roster completion ✅ 2026-11-29 (Claude Code): wheeled howitzer `ae_howitzer` (in the AI mix), intelligence center, laser turret; the landing pad isn't needed (deliveries land by the procurement office) |
| P3-03 | Superweapons for all factions, with countdowns and counterplay — ✅ v1 2026-11-28 (Claude Code): one building per faction (rank 3, limit 1) with a `superweapon` ability (4-minute charge, interceptable strikes anywhere), countdowns for everyone (`SuperweaponTimers`), "Launch" button, AI builds and fires them; `BuildingLoader` split out of `ContentDb`; `test_superweapons.gd`. Later: warning sounds and a target marker for the victim, a power-cut pause of the charge |
| P3-04 | Aircraft and airbases (ammo, rearming, helicopters) — ✅ 2026-11-29 split 2026-11-28 (Claude Code): **P3-04a** ✅ attack helicopters (America, UAE, EU) and airbases, weapon `ammo`, `SimAircraft` + `AirSystem` (fly home empty, rearm, repair), small arms and autocannons can hit aircraft, AI builds an airbase and one helicopter; `test_aircraft.gd`; **P3-04b** ✅ jets ✅ 2026-11-28 (Claude Code: `jet` aircraft fly home when their order is done and nothing is left to shoot, hold fire while parked; America's stealth fighter, the UAE and EU fighters, North Korea's strike jet and hardened airstrip; empty ammo weapons drop their targets; AI presets build them; `test_jets.gd`); transport helicopters ✅ (2026-11-28: one per faction; infantry board, fly over rivers and cliffs, unload on open ground, and are lost if it is shot down; `test_air_transports.gd`); strafing passes ✅ 2026-11-29 (Claude Code: `JetPasses`: jets fly through and `pass_cm` past their target, turn and come back, for attack, attack-move, patrol, guard and targets an idle jet finds; attack-moves and patrols fly on afterwards; jets have a turn rate now) |
| P3-05 | Garrisoning buildings, and clearing them — ✅ v1 2026-11-27 (Claude Code): `GarrisonSystem`, GARRISON/UNLOAD commands, town houses as neutral buildings, bunkers and trenches hold 2, thermobaric clearing, right-click to enter, "Exit all", house flags, AI holds town houses; `test_garrison.gd`. Later: a garrison indicator on the minimap, transports (P3-06) |
| P3-06 | Transports and firing ports — ✅ v1 2026-11-28 (Claude Code): garrisons extended to own ground vehicles: IFVs (all factions) and the EU carrier hold 2 squads, passengers ride along, fire from inside, can't be shot, UNLOAD next to it, thrown out hurt when it dies; "Unload" button; `test_transports.gd`. Later: transport helicopters (with P3-04b), the AI using transports (P3-13c) |
| P3-07 | Crushing — ✅ 2026-11-27 (Claude Code): `CrushSystem`; main battle tanks (`"crusher": true`) run down enemy infantry touching their front while they move (100% max hp per second, `crush_percent_per_s`, damage type `crush` in the matrix); `test_crushing.gd`. Light obstacles wait for map props (P3-23d) |
| P3-08 | Neutral capturable buildings — ✅ 2026-11-28, split (Claude Code): **P3-08a** ✅ (`CaptureSystem`, `IncomeSystem`, CAPTURE command, building heal auras, `neutral_buildings` on Riverside, Desert Crossroads and Frostwood, AI `AiTactics.capture`, recolor on capture; `test_capture.gd`) capturing (infantry stand next to it for a few seconds; enemies can take it back), oil field (income), solar farm (power), field hospital (heals infantry), data center (sight), placed on the skirmish maps, AI captures; **P3-08b** ✅ rail depot (vehicles 25% faster) and cell tower (kill-chain spotter, 80 m), on all three big maps |
| P3-09 | Stealth and detection — ✅ v1 2026-11-28 (Claude Code): `StealthSystem` (detectors, 6 m proximity, 3 s after firing), targeting and view honor it; North Korea's infiltration team (stealthy, Sabotage = disable ability) and America's sniper team (45 m detection, spotter); recon drones detect at 30 m; `test_stealth.gd`. Not yet in the AI's unit mixes |
| P3-10 | Mines, trenches and obstacles — ✅ 2026-11-29 (Claude Code): **P3-10a** ✅ North Korea's minefield (walkable, stealthy, goes off once under an enemy ground unit; `MineSystem`; buildings can be `walkable`; `test_mines.gd`); **P3-10b** ✅ tank obstacles (`kp_tank_obstacles`, building flag `blocks_vehicles`: ground vehicles path on their own grid `SimMap.vehicles` with `SimWorld.vehicle_pathfinder`, made with the first obstacle; infantry walk through; nothing is built on top; `test_tank_obstacles.gd`) and the North Korean AI laying up to 3 minefields ahead of its base (preset `mines`, `AiArmy.mine_spot`). Later: tank obstacles as neutral map props (P3-23d), the AI building tank obstacles at chokepoints it doesn't need |
| P3-11 | Bridges (destructible, repairable) — ✅ v1 2026-11-28 (Claude Code): map decks are neutral walkable `bridge` buildings; only attack orders hit them; at 0 hp they collapse (units on the deck fall, the deck's cells are claimed so nothing crosses), and any side's builders repair them for free, reopening at 50% (`BridgeSystem`, `BridgeModel`, `test_bridges.gd`). Later: the AI doesn't blow or repair bridges yet |
| P3-12 | EU faction — ✅ 2026-12-08 split 2026-11-28 (Claude Code): **P3-12a** ✅ playable base roster (13 units incl. combat medics and a patrol fighter, 8 buildings, 7 weapons, 3 upgrades, 5 powers incl. the new `repair_area` and `cyber_defense` kinds, healing auras (`HealSystem`), placeholder art, `eu_default` AI preset with medics kept in the middle of the army; `test_eu.gd`); **P3-12b** ✅ battlegroup doctrine (2026-11-28, Claude Code: three exclusive rank-1 doctrine powers (power `group`), each unlocks one unit and grants a passive upgrade (`grants_upgrade`, upgrades marked `granted`); the AI skips units it hasn't unlocked; `test_doctrines.gd`. The rank-3 unlock for a second doctrine ✅ 2026-11-28 (power `extra_in_group`). the air-assault helicopter drop ✅ 2026-11-29: a finished squad is flown from the EU's map edge to the barracks' rally point and dropped (`arrives_by` in unit data, strike `eu_assault_helicopter`); shot down, the squad is lost); **P3-12c** ✅ interoperability (2026-11-28, Claude Code: `InteropSystem` once a second: an armed EU unit with 3+ armed unit types of its own within 25 m reloads 10% faster, 20% with `eu_unlock_interop` (rank 5; 15% made the EU win 75% against America); numbers in `rules.json`; selection panel hint; `test_interop.gd`); **P3-12d** ✅ balance the EU with AI runs (2026-11-28: 85% after the free-truck fix → 80% → 60% after trimming health, medics (3%/s → 2%/s) and its range edge (tank 52 → 50 m, missiles 48 → 45 m); the tank is now 1,100 hp → 70% (20 runs); then the tank costs 1,150 and rifles 275. Measure again with 40+ runs on all maps; ✅ 2026-12-08: measured on all nine maps, see P4-01: tank 1,200 hp for 1,000, the EU won 45% of decided games in a 216-game round-robin) (old row: EU faction: roster, battlegroup doctrines, interoperability, field repair, art, AI preset); roster completion ✅ 2026-11-29 (Claude Code): joint command center (Joint Fires), satellite ground station, gun-missile turret, field hospital (`eu_field_hospital`) |
| P3-13 | AI v2: all factions, hard difficulty, personalities — ✅ 2026-11-29, split 2026-11-28 (Claude Code): **P3-13a** ✅ "Hard" computer (no cheating on sight or income: thinks every 10 ticks instead of 15, runs 2 more trucks, attacks 30 s sooner with a slightly smaller first wave); Riverside, America and North Korea both ways, 20 runs: hard beat normal 14–6. A variant without the earlier attack won only 11–9. Menu cycles Easy, Normal, Hard; **P3-13b** ✅ personalities (2026-11-28, Claude Code: Balanced, Rusher, Turtle, Tech and Random in `game/data/ai/personalities.json`, applied by `AiPersonality` over any faction preset; "Style" in the skirmish menu; `test_personalities.gd`); **P3-13c** ✅ 2026-11-29 (Claude Code): infantry board ground transports while the army gathers, aircraft rearm and repair before flying out again, superweapons aim at the most valuable cluster without hitting the AI's own army (`AiArmy`, `test_ai_army.gd`); transport helicopters ✅ 2026-11-29 (Claude Code: UAE, EU and North Korean AIs build one now and then; squads board at the rally point, ride over the army and are set down at the target, the empty helicopter returns for more; `AiArmy.airlift`, tests in `test_ai_army.gd`); mines ✅ (P3-10b, the North Korean AI lays minefields); repairing collapsed bridges ✅ 2026-11-29 (Claude Code: an idle builder repairs the one nearest the HQ once the build order is done; `AiArmy.repair_bridge`); later: the AI blowing bridges to stop an attack |
| P3-14 | LAN multiplayer (lockstep over ENet, input delay, desync reports) — 🔄 split 2026-11-28 (Claude Code): **P3-14a** ✅ 1v1 over ENet (`NetSession`: host/join, the host sends the match, batches and hashes cross, desync and disconnect notices), "LAN game" screen, `smoke_lan.gd` in `tools/run_tests.sh`; **P3-14b** 🔄 a replay saved on desync ✅ 2026-11-28 (Claude Code: `NetSession.last_desync_replay`, the first desync saves this machine's replay to `user://replays/`; the notice says where; `smoke_lan` forces one); up to 4 players and AI fill ✅ 2026-11-29 (Claude Code: the host seats clients as players 2, 3, 4; 2v2 maps take up to 4 humans, computers fill empty seats and run on every machine; hashes compared with every player; `MatchConfig.lan_2v2`, `human_ids`; `smoke_lan` plays a three-machine 2v2); a computer takes over a player who leaves mid-match ✅ 2026-11-29 (`SimRunner.take_over`, the host picks the tick; `smoke_lan` drops a client); adaptive input delay ✅ 2026-11-29 (with P3-15); rejoining a LAN game ✅ 2026-11-29 (Claude Code: "Rejoin my last game" on the LAN screen; the host plays the relay's part and sends the snapshot; `smoke_lan` drops seat 3 of the 2v2 and brings it back); left: a check on a real network with two phones |
| P3-15 | Online multiplayer via a small open-source relay server (`server/`), lobby, reconnect — ✅ v1 2026-11-29 (Claude Code): the relay is the game run headless (`src/main/relay_main.gd`, `NetSession.serve_relay`, `RelayRooms`): rooms by 4-letter code, seats, forwarding within a room, computer takeovers; "Online game" screen (`OnlineMenu`); `smoke_lan` plays through a relay; guide in `docs/relay-server.md`. Adaptive input delay ✅ 2026-11-29 (Claude Code: the host or relay pings everyone once a second, `NetPing`; each player's delay follows the round trips, `DelayTuner`, 2 to 12 ticks; the runner fills or waits out a change, `SimRunner.local_delay`; `test_input_delay.gd`, `smoke_lan` checks the tables arrive). Rejoining a running match ✅ 2026-11-29 (Claude Code: "Rejoin my last match" on the Online screen; another player's snapshot, a fast-forward that replays takeovers and handbacks, and a handback tick the relay picks; `MatchRejoin`, `NetRejoin`, `SimRunner.hand_back`; `test_rejoin.gd`, `smoke_lan` rejoins through a relay and checks both machines agree). Left: a public relay run by the project (owner), encryption |
| P3-16 | Map editor v1 (desktop-first) — ✅ v1 2026-11-29 (Claude Code): "Map editor" in the main menu (`MapEditor`, model `MapDoc`): rocks, starts, supply sites, neutral buildings and houses, erase; mirrored placement; size and look; a check for start count, reachability and room for every base; saves as a mod (`user://mods/map_<id>`) that shows up in the skirmish list at once; "Play" starts a skirmish on it; `test_map_editor.gd`, smoke_menu opens it. Undo and redo ✅ 2026-11-29 (Claude Code: `MapHistory`, 50 steps, buttons and Ctrl+Z / Ctrl+Y / Ctrl+Shift+Z; the canvas moved to `MapCanvas`). Hills, water and bridges ✅ 2026-11-29 (Claude Code: Hill, Water and Bridge tools, mirrored; `MapTerrain` writes `terrain_gen` and the height file, and the check uses the heights; the panel scrolls on short screens); the problem texts in the player's language ✅ 2026-11-29. Later: editing the game's own maps |
| P3-17 | Mod support (data packs that override JSON and assets) — ✅ v1 2026-11-28 (Claude Code): folders in `user://mods` with an `index.json` load on top of the game's data in name order (same id replaces, new id adds; `ModLoader`, `ContentDb.load_all(index, mod_dirs)`); mod models and icons load at run time from `user://` (`ModAssets`); the main menu lists loaded mods; LAN refuses to start on different content; guide in `docs/modding.md`; `test_mods.gd`. Later: turning mods on and off in the menu, a mod browser |
| P3-18 | Localization through translation keys and Weblate — ✅ v1 2026-11-28 (Claude Code): gettext with English text as the id; `Loc.t()` for built text and data names; `tools/extract_strings.py` writes `game/locale/messages.pot`; languages as tables in `tools/i18n/<code>.py` built into `.po` files (`build_po.py`); both checked by `check_repo`; Language in Settings; Spanish for the menus, settings and HUD (needs a native review); `test_localization.gd`; guide in `docs/localization.md`. Later: unit and power texts in Spanish, more languages, a Weblate project |
| P3-19 | Spreadsheet → JSON balance import tool — ✅ 2026-11-28 (Claude Code): `tools/balance_sheet.py` exports units, weapons and buildings to CSV and imports edited sheets back, touching only the tuned columns and only files whose values changed; `self-test` round trip runs in CI |
| P3-20 | Accessibility options ([controls-and-ui.md](../docs/design/controls-and-ui.md)) — 🔄 colorblind-safe team colors done 2026-11-27 (Claude Code); UI scale and key remapping exist; 2026-11-28: a Sell button with "Confirm before selling" and camera shake with "Camera shake: Full/Reduced/Off" ✅. Subtitles wait for voice lines |
| P3-25 | Split `selection_controller.gd` (423 lines after P3-02f; guideline about 400): move armed-click handling (attack-move, patrol, guard, spoof, power, ability) into its own script — ✅ 2026-11-28 (Claude Code): `ArmedClicks` (absorbs `AbilityInput`); 394 lines |
| P3-21 | Turn on DCO sign-off once outside contributors join |
| P3-22 | Save and load — ✅ v1 2026-11-27 (Claude Code): a save is the replay plus the state hash; loading fast-forwards and checks the hash (`SaveGame`, `SaveLoader`, "Save game" in the pause menu, "Load game" in the main menu). Later: true snapshots if loading long matches is too slow on phones |
| P3-23 | Maps 2–12 (three biomes) — 🔄 split 2026-11-27 (Claude Code): **P3-23a** ✅ biomes in the view (`Biomes`, map `biome` field, obstacles drawn as rocks / mesas / pine forests, MultiMesh trees) and two 1v1 maps, Desert Crossroads and Frostwood (mirrored, every site and house reachable, `test_maps.gd`; 40 AI runs each before crushing: Frostwood sides 19–20, America 13–7 in faction games; Desert Crossroads east 25–15 and North Korea 15–5, rechecked in P2-11f); **P3-23b** 🔄 2v2 (2026-11-28, Claude Code: ✅ skirmish takes 4 players: you and a computer ally against two computers (`MatchConfig.skirmish_2v2`, Mode button in the menu, `ai_matches` plays 2v2 on four-start maps), ✅ first 2v2 map Pine Ridge (winter, 384×384 m); `test_skirmish_2v2.gd`. Choosing the ally's and second enemy's factions ✅ 2026-11-29 (Claude Code: "Ally" and "Enemy 2" buttons in 2v2; the menu scrolls on short windows). "Ally: attack here" ✅ 2026-11-29 (Claude Code: a power-bar button and a map tap send `ALLY_CALL`; the computer ally attacks the enemy nearest the point, `AiArmy.answer_call`; `test_ally_call.gd`). A fourth 2v2 map ✅ 2026-11-29: Mill River (temperate, a river down the middle with three bridges and mill villages by the center one; 13 skirmish maps now, 9 1v1 and 4 2v2). Later: more 2v2 maps); **P3-23c** 🔄 more 1v1 maps toward 12 in all, one feature each (2026-11-28, Claude Code: ✅ Three Bridges (desert, a canal with three destructible bridges) and ✅ Old Town (temperate, a city center of 32 garrisonable houses around a square with a data center); ✅ Old Frontier (2026-11-29: temperate, a rock ridge with a north and a south gate for vehicles and a stretch of neutral concrete barriers, `concrete_barrier`, that only infantry cross unless an attack order blows them open); ✅ Salt Flats (2v2) (2026-11-29: desert, 384 m, an open salt flat with no cover in the middle and oasis towns on the flanks); ✅ Airfield, Canyon Maze and Frozen Bay (2v2) (2026-11-29): 12 skirmish maps (9 1v1, 3 2v2); later: a high-ground map once the sim has a height rule, ⛔ waiting on Q-8); **P3-23e** ✅ 2026-12-08 side and player-order fairness on the new maps: mirror runs on Three Bridges had player 1 winning 37 of 58 (64%; the UAE mirror 16 of 20 in both orientations), Old Town's North Korea mirror went 9-1 to the west before contested captures (P3-23c fix), and flipped Riverside runs had the west winning 14 of 20. After the fix: Old Town west 11 of 26 (UAE 5-5, EU 4-4, North Korea 2-7), the Three Bridges UAE mirror 6-4. 10-run batches swing a lot (North Korea's mirror went 9-1, then 2-7), so measure with 40+ runs per mirror and `flip` before changing anything. Old Frontier (2026-11-29), America mirror, 32 runs both ways: west 21, east 10, 1 draw. Riverside leaned west the same way, so this may be in the AI or the sim rather than the maps. Checked 2026-11-29: it isn't general. On Twin Ridge 80 mirrored AI games split 41-39 (America 21-19, North Korea 20-20); mirrored armies with no AI won by layout, not by side (east 11, west 7, 2 draws over 20 layouts, the same whichever player was west); and mirrored paths are equally long on every map. So the lean on Riverside and Old Frontier comes from something on those maps, still unknown. Found and fixed 2026-11-29: separation pushed pairs one at a time, so the order pairs came up in (ids, bucket direction) decided where units ended up, and mirrored fights didn't split as mirrors. Pushes are now worked out from the positions at the start of the step and applied together. Riverside, America vs North Korea, same seeds: east 14 of 16 before, 8 of 20 after; Airfield west 7 of 12, Canyon Maze west 6 of 12. What's left there is faction strength (North Korea won 9 of 12 on Airfield and 12 of 12 on Canyon Maze, with or without its minefields, against an American AI that builds mostly infantry; see P4-01). Measured 2026-12-08 (Claude Code), after the P4-01 balance pass: America and North Korea mirrors, 10 games in each orientation (`mirror=`, `flip`), so 40 per map. Twin Ridge west 19, east 21; Three Bridges 20–19 (1 draw); Riverside 21–19; Old Frontier 19–20 (1 draw). That is 79–79 over the four maps, and player 1 won 84 to player 2's 74. The 18–6 side splits seen in round-robins came from every game on a map sharing two seeds, not from the maps); **P3-23d** ✅ v1 props and ground detail (2026-11-28, Claude Code: procedural grain in the terrain shader, and `PropsView`: bushes and stones, desert stones, shrubs and palms by water, winter drifts and firs, seeded by map id and clear of bases, buildings and water; `test_props.gd`). Later: real textures and a splat map with the final art |
| P3-24 | Open beta: Play open testing, F-Droid metadata, GitHub releases — 🔄 2026-11-29 (Claude Code): F-Droid's title, descriptions and changelog in `fastlane/metadata/android/en-US/`, generated from `docs/store/listing.md` by `tools/gen_store_metadata.py` (`check_repo` fails when they're stale); GitHub releases were already attached to `v*` tags by CI. Left: screenshots and icon for F-Droid once the final art is in, the F-Droid merge request and Play open testing (owner, after the name check) |
| P3-26 | Factions: China and the Philippines replace North Korea and the UAE (owner, 2026-12-11, [Q-12](QUESTIONS.md); designs and conversion tables in [factions.md](../docs/design/factions.md)) — 🔄 2026-12-11 (Claude Code): **P3-26a** ✅ record the decision and the designs. **P3-26b** ✅ rename the ids with no gameplay change: `kp` → `cn` and `ae` → `ph` in data, code, tests, assets (models, icons, voices), the manifest and translations; faction names in the interface; golden replays regenerated. **P3-26c** ✅ 2026-12-12 Philippines, in two parts. **P3-26c1** ✅ 2026-12-11: new names (ids kept; table in factions.md); light tank instead of the main battle tank; coastal missile launcher; anti-drone gun truck and gun turret (no lasers); coast watch drone; light combat jet; supply jeepney with normal numbers; the new close-support turboprop; the Haribon hero (Coastal Strike, Bayanihan Rally); Coast Watch Patrol, Turboprop Strike, Coastal Missile Salvo and Unlock: Marine Raiders; Scout Ranger Command; tests (`test_philippines.gd`, `test_pace.gd`). **P3-26c2** ✅ 2026-12-12 (Claude Code) the new rules: Remittance Office instead of the procurement office and sovereign fund, Reservist Mobilization instead of the Laser Shield, Unlock: Larger Remittances, Emergency Procurement removed (the old mechanics' code and tests stay, with test-only data); Scout Rangers invisible while standing still; Bayanihan (infantry and engineers near a damaged or unfinished building or vehicle speed its repair); the faction picker's style lines; tests for each rule (`test_bayanihan.gd`, `test_remittance.gd`; numbers in factions.md "The new rules"). The Coastal Defense Command arrived in P3-26d1, when Swarm Command moved to China. **P3-26d** ✅ 2026-12-12 China, in two parts. **P3-26d1** ✅ 2026-12-12 (Claude Code): swarm-drone truck, Swarm Hunter Team and Swarm Command moved from the Philippines; robot squad (no veterancy of its own, `"veterancy": false`); unmanned sentry post instead of minefields; Swarm Raid and Precision Rocket Salvo instead of the reserve call-up and the scattering barrage; guided rocket launcher and long-range rocket system instead of the heavy rockets and the long-range gun; amphibious light tank instead of the assault tank; Drone Mothership superweapon (its drones fly from the building, `"from_building": true`); Joint Operations Commander hero (Precision Salvo, Drone Swarm); Rocket Force and Amphibious Assault Commands; the Philippines' Coastal Defense Command and Coastal Radar Truck; AI presets, Gauntlet commanders (Circuit, Ferryman) and the faction picker; the minefield and heavy rocket kept as test fixtures; tests (`test_china.gd`; numbers in factions.md "In the game so far"). The infantry discount per barracks was design text only, never in the game. **P3-26d2** ✅ 2026-12-12 (Claude Code) amphibious movement: units marked `"amphibious": true` (China's amphibious light tank and IFV, the Philippines' amphibious assault vehicle and the Haribon) cross deep water on a path grid of their own (`SimMap.amphibious`, `SimWorld.amphibious_pathfinder`), the way vehicles have one for tank obstacles; half speed afloat (`rules.json` `amphibious`); passengers unloaded on the water get out on the nearest shore within 32 m or stay aboard, and sink with a transport destroyed in deep water; China's IFV renamed Amphibious IFV; the view floats them on the water; the computer's units take water routes on their own, since every unit paths for itself; tests (`test_amphibious.gd`). **P3-26e** 🔄 art and audio, in four parts. **P3-26e1** ✅ 2026-12-13 (Claude Code) models and icons: light tank, amphibious assault vehicle, supply jeepney, coastal missile launcher, coastal radar truck, close-support turboprop and Remittance Office for the Philippines; amphibious light tank, robot squad (its own rig with the 9 infantry animations), unmanned sentry post and Drone Mothership for China; bow, trim vane and water jets on amphibious vehicles (`blender/sf_cargo2.py`, `sf_robots.py`; docs/04-art-pipeline.md). **P3-26e2** ⬜ new invented insignia (no sun or stars for the Philippines, no star for China) and faction colors (the Philippines still wear the UAE's desert colors). **P3-26e3** ⬜ voices (Mandarin for China; English with Filipino words for the Philippines if espeak-ng says them well). **P3-26e4** ⬜ faction picker cards and Spanish strings. **P3-26f** ⬜ AI presets, Gauntlet commanders, campaign and briefing text (fictional islands), store listing and credits; then the balance round-robins and mirrors of P4-01 again. |

## Phase 4: Polish (epics)

| ID | Epic |
|---|---|
| P4-01 | Balance passes using AI-vs-AI statistics and beta replays. Seen so far (2026-11-29): on Old Frontier North Korea beat the EU 12 of 15 decided games from either side, and 12 of 15 again with its AI's minefields turned off, so the mines aren't the cause; on Riverside North Korea and America went 3-3 with the minefields. Check North Korea vs the EU on the other maps before changing numbers. After the tech buildings joined the AI's build orders (2026-11-29), Riverside, 4 games each way: the UAE beat the EU 7-1, America and North Korea 4-4. 2v2, America's team vs North Korea's: on Salt Flats North Korea won 8, America 1, 1 draw, over 10 games from both sides; on Pine Ridge 2-2 with 2 draws (games of 30 min end as draws). Riverside round-robin 2026-11-29 (Claude Code; every ordered pair, 6 games each, seed 1200, after strafing jets and AI transport helicopters): the UAE won 34 of 36 (EU 0-12, North Korea 0-12, America 2-10 against it); America 17-19, North Korea 12-24, the EU 9-27; America-EU 6-6, America-North Korea 9-3, North Korea-EU 9-3. Checked: not the AI's transport helicopters (UAE-EU still 12-0 without them in any mix); not factory count alone (giving the other AIs a second vehicle factory only moved UAE-EU and UAE-North Korea to 11-1 each; reverted). In 2 UAE-EU games with `stats`, the UAE built 116 units to the EU's 94, and 42 vehicles to 19 (14 battle tanks to 6): the procurement office is a second vehicle line (30% premium, flown in), and the sovereign fund adds income. Candidate levers for a playtest: a higher procurement premium or longer delivery, a lower fund rate, or a lower procurement cap; no numbers changed yet. **2026-11-30 (Claude Code):** the real cause was the UAE's contracted truck (+17% load, faster loading, +17–26% speed, cheaper: about 35–45% more income per truck); it is now like the others but a little faster, the UAE tank reloads like America's (2.9 s), and procurement costs +50% and takes 45 s. Riverside, seed 1200, 3 games each way: the UAE went 7–9 with 2 draws (was 34–2). Round-robin after it (every ordered pair, 2 games each, seed 1200): Riverside America 7/12, UAE 6/12, North Korea 6/12, EU 4/12 (1 draw); Frostwood America 6/12, UAE 5/12, North Korea 7/12, EU 4/12 (2 draws). The EU lost to North Korea 2–6 and the UAE 1–6 over both maps; its tank (1,150 for 1,100 hp) was strictly worse than America's (1,000 for 1,200 hp, same gun). EU tank 1,150 → 1,050 and rifle squad 275 → 260: the EU's matchups (2 games each way per opponent) went 6–6 on Riverside and 4–7 with a draw on Frostwood (43% of decided games, was 33%); still behind North Korea (2–6). Next: more maps and seeds 2026-12-01 (Claude Code): after the neutral-side fix (a computer price check wiped the map's supply sites; earlier UAE numbers were skewed by it) and with stances and heroes, Riverside round-robin, 24 games per faction: America 16, North Korea 14, EU 13, UAE 5; North Korea vs EU 4–4. Half of the UAE's 2026-11-30 cuts went back (truck and procurement); the UAE then won 13 of 24. **2026-12-08 (Claude Code), round-robins on all nine 1v1 maps** (every ordered pair of factions, 2 games each, 216 games): before, the EU won 30% of decided games (UAE 57%, North Korea 60%, America 53%). Class by class (hp × damage per second / cost²) the EU was last in tanks, IFVs and rifles, and its computer built medics as a quarter of its first units. EU tank 1,100 → 1,200 hp and 1,050 → 1,000 credits, IFV 850 → 800 with its gun reloading in 0.9 s, rifle squad 230 → 250 hp; the AI builds units that only heal once it has 6 armed units (`support_after`, `test_healers_wait_for_an_armed_army`). The EU went to 53–54%, and America dropped to 37%. America's core units were then raised to the others' cost-efficiency (rifle squad 250 hp, missile team 210 hp, missile 150 damage and faster, IFV gun 28), which on its own didn't help (32–33% in two 108-game runs). The cause was its commander powers: its computer spent its first point on the satellite reveal, and America has no damaging rank-3 power, while North Korea's barrage drops 24 heavy rockets (one cut America's army from 6,400 to 2,500 credits at 3:00). With precision rockets bought first, America won 51% of 72 games against North Korea and the UAE (a third wingman jet added nothing measurable, so it wasn't kept). Final round-robin with every change, a different seed per pairing: UAE 52%, North Korea 52%, America 50%, EU 45% of decided games; west 99, east 113. Next: the EU is the lowest (about 45% over 300 games against North Korea and the UAE); watch it in beta replays before touching it again. Note for these runs: give every pairing its own seed; when all games on a map share two seeds, side counts swing to 18–6 by chance. |
| P4-02 | Low-end performance pass — 🔄 started 2026-11-29 (Claude Code): systems are skipped when the kind of entity they work on isn't there (`WorldPresence`, about 3% in a tank battle); the profiler lists every system. **The sim is over budget:** on the development machine a 300-unit battle takes 12.5 ms a tick (9.0 ms at the P1-33 baseline, which had fewer systems and units that died sooner) against the 8 ms phone budget (`docs/05-platforms.md`). The perf baseline was re-recorded at this state so CI catches new regressions; the gap to the budget remains. Biggest costs: separation 2.5 ms, combat 1.5, movement 1.3, vision 0.9, order 0.6 (`run_perf.gd --profile`). 2026-11-29 (Claude Code): separation checks each nearby pair once (a bucket with itself and 4 of its 8 neighbors) with the box test written out and a faster exact square root: in the profiler 3.7 → 1.6 ms (battle) and 8.0 → 3.6 ms (march); the harness's normalized times fell 9% (battle_300, median now 7.4 ms on the development machine) and 21% (march_300); golden replays regenerated, baseline re-recorded. Then `Fx.length` starts its square root at |dx| + |dy| and `Fx.atan2_a` starts from a table guess instead of a 9-step binary search, both with exactly the same results (no replay changes): movement 1.4 → 0.6 ms, combat 2.2 → 1.3 ms in the battle; battle_300 normalized −7 to −11% more (median about 7.0 ms). Vision updates incrementally (per-team counts of the sight circles covering each cell; only units that changed cell, team or sight move their circle, stamped as row spans): 0.83 → 0.29 ms in the battle, same results. Since the start of P4-02's 2026-11-29 work the whole tick is about 30% faster (battle_300 normalized 1.00 → 0.70, median 6.2 ms on the development machine; march_300 1.06 → 0.73). Next: combat's target search (`_acquire`, about 8 µs a call), the order system; then measure on a real mid-range phone 2026-11-29 later (Claude Code): separation looks up the neighbor buckets once per bucket instead of once per unit, keeps a unit's position in locals, skips the square root when only the boxes' corners touch, and lists pushed units with a flag instead of a dictionary write per pair; identical results (golden replays unchanged); an isolated benchmark on frozen states shows about 9% (march) and 12% (battle) less separation time, averaged over 5 noisy runs each. |
| P4-03 | Gauntlet mode (7 AI commanders with personalities) — ✅ v1 2026-11-28 (Claude Code): seven commanders in `game/data/gauntlet.json` (faction, personality, difficulty, map, intro), the Gauntlet screen from the main menu, wins recorded at the end of a match (`Gauntlet`, `GauntletMenu`, `test_gauntlet.gd`). Later: faction-flavored personalities of their own, a reward screen |
| P4-04 | Operations campaign (original story) — 🔄 split 2026-11-29 (Claude Code): **P4-04a** ✅ mission system in the sim (scenario `mission` block: objectives destroy, protect, survive, reach, capture, eliminate, by tag or building type, starting in order; triggers on time or objective with messages, credits and spawns; victory rule `mission`; `MissionSystem`, `MissionLoader`, `test_missions.gd`); **P4-04b** ✅ briefing (the match waits until "Begin"), objectives panel, notices for messages and objectives, the Operations menu with progress in `user://operations.json` (`MissionUi`, `Operations`, `OperationsMenu`); **P4-04c** ✅ Operation Clear Sky for America: First Light (Riverside, a small force with no base), Bridgehead (Three Bridges, build a base and destroy an airstrip), Clear Sky (Old Town, take the data center, then destroy a turtling computer's base) (`game/data/operations.json`, `test_operations.gd`); **P4-04d** ✅ operations for the other factions in the same crisis: Long Watch (EU: Harbor Lights on Frostwood, Glass Mountain on Pine Ridge), Sandglass (UAE: Oil and Water on Desert Crossroads, Procurement on Twin Ridge), Homecoming (North Korea against a renegade command: Ferry Crossing on Three Bridges, The Last Gun on Riverside); `test_operations.gd` also checks that every wave fits; **P4-04e** ⬜ play-test every mission with a human and tune waves and credits; a mission-select screen with the briefing's map preview |
| P4-05 | Store listing assets: screenshots, trailer captured in-game — 🔄 2026-11-29 (Claude Code): draft listing text, screenshot order and content-rating notes in `docs/store/listing.md`; eight screenshots in `docs/screenshots/`; `--hide-help` hides the HUD's help text for clean captures. Left: captures from a phone with the final art, a feature graphic and icon, a trailer, and the name check (owner) |
| P4-06 | Credits screen and legal notices — ✅ v1 2026-11-28 (Claude Code): Credits in the main menu (`CreditsMenu`): the game, its licenses, every asset author and license from `game/data/credits.json` (generated from the manifest by `tools/gen_credits.py`; `check_repo` fails when it is stale), and the Godot Engine license and third-party notices. Left for the owner: a privacy policy (P4-07) |
| P4-07 | Legal review of the name and trademarks; privacy policy |
| P4-09 | Genre staples the classic games have (owner's direction 2026-11-30, Q-9; our own designs) — ✅ 2026-11-30 (Claude Code): a score screen at the end of a match ✅ (`MatchStats`: units built, lost and destroyed, buildings built and lost, credits earned, powers used, per player, under Victory/Defeat; `test_match_stats.gd`); radar alerts ✅ (`RadarAlerts`: minimap pings where our units or buildings are hit, the "under attack" sound, Backspace or the touch bar's Alert button jumps there and then back through older alerts; `test_radar_alerts.gd`); queued waypoint orders ✅ (`Waypoints`: Shift or the touch bar's Queue toggle adds a move, attack-move or attack to the end of each unit's route; routes drawn on the ground for the selection by `WaypointLines`; `test_waypoints.gd`); later in the same pass: a unit-ready cue, strong/weak hints in build tooltips (`UnitHints`) and a map preview in the skirmish menu (`MapPreview`) ✅; fire at the ground with Ctrl+right-click or the "Fire at" button (`GroundFire`, `test_ground_fire.gd`) ✅; select the army (Ctrl+A, Army button) ✅; a training mission (Operations → Training, `op_training_1`, with the new "build" objective) and gold markers for reach areas ✅; right-click on the minimap to move, attack-move or set rally points ✅; Brutal difficulty (+20% income, labeled as cheating) ✅; free-for-all skirmish on the four-start maps ✅; a replay viewer (main menu → Replays, spectator playback at 1x–8x, `ReplayViewer`) ✅ |
| P4-10 | More skirmish staples, all our own designs (found 2026-11-30 while checking what skirmish still lacks) — ✅ 2026-12-01 (spoken acknowledgements with P4-15): ✅ unit stances 2026-11-30 (`Stances`: aggressive by default with a 30 m leash, hold ground, hold fire; the grid's Stance button); ✅ salvage crates from destroyed vehicles, a skirmish option (`SalvageSystem`, 2026-11-30); ✅ one hero unit per faction 2026-12-01 (the owner delegated the design, Q-10: `HeroAbilities`, EMP and Rally abilities, computers train and use them); ✅ skirmish options: superweapons off, a small starting army, game speed, salvage crates (`SkirmishOptions`, Options next to "Watch computers", 2026-11-30); ✅ replay seeking 2026-12-01 (+1:00 on the replay bar, `ReplayViewer.skip`); ✅ free-for-all fairness 2026-12-01 (southern starts won 11 of 11 decided games: the computers laid out their bases mirrored east–west only; now mirrored north–south too: then 2 north, 3 south, 7 undecided of 12); ✅ spoken unit acknowledgements, done by P4-15 (generated radio voices: select, move and attack replies per faction; recorded lines can replace them) |
| P4-11 | Effects pass 2: fireballs, smoke columns, sparks and debris; missile trails; vehicle dust; scorch marks and craters; shockwaves; particle caps per quality tier (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-01 (Claude Code): generated sprites (`tools/gen_textures.py`, `assets/textures/fx/`), textured and growing particles in `FxLook`, new fire, debris, sparks and dust; scorch marks and shockwave rings (`GroundMarks`); shells and missiles drawn in flight with smoke trails (`ProjectileView`); hit and death effects in `EventEffects` |
| P4-12 | Damage states and deaths: smoke below half health, fire below a quarter (units and buildings); vehicle death variants; buildings crumble into rubble with dust; infantry deaths (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-01 (Claude Code): `DamageFx`: smoke below half health and fire below a quarter on vehicles, aircraft and buildings, burning wrecks, smoke trails on strike missiles, dust behind moving vehicles; buildings go up in stages with a dust cloud; infantry keep their fall animations |
| P4-12b | Deaths and wrecks, the rest of P4-12 (vehicle death variants, buildings that crumble into rubble), and aircraft that fly (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-07 (Claude Code): **aircraft fly**: helicopters, jets and drones were drawn on the ground; now `FlightLook` lifts them (helicopters 8 m, jets 12 m, drones 6 m), sets them down on their pad while parked, and puts a soft shadow under them; clicks, box selection, tracers, missiles and hit flashes find them in the air. **Deaths** (`Wreck`): half the tanks lose their turret, half the light vehicles roll onto their side, the rest burn as hulks; aircraft and drones burst in the air, spin down and crash with a fireball and a scorch mark; buildings shake and sink into themselves and leave a heap of rubble for 45 s. Wrecks are mottled charred metal, not flat black |
| P4-13 | Superweapon and power spectacle: a distinct large effect per superweapon, a map-wide warning and camera shake; distinct visuals for strike powers (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-01 (Claude Code): the aim point pulses red for everyone at launch (`GroundMarks.target`); blasts of 10 m or more get a huge fireball, a second wide ring, a lingering smoke column and a white screen flash (`EventEffects._giant`, `GameView.flash`); the four superweapons already differ by pattern (one 15 m blast, six warheads, bomb runs, twelve cruise missiles) |
| P4-14 | Sound pass 2: layered weapon sounds with near/far versions and distance falloff; engine and rotor loops; biome ambience; building and interface sounds (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-01 (Claude Code, Q-11): weapons and explosions rebuilt in layers (crack, body, a tail that echoes off the terrain; debris rattling down), each sound with its own random stream; battle sounds vary in pitch and level each time (`AudioStreamRandomizer`), far ones are muffled (`attenuation_filter_*`), a compressor on the SFX bus; `tools/gen_sounds_world.py`: seamless engine, rotor, jet and drone loops (`EngineSounds`: the 4 nearest moving vehicles the player can see), ambience per biome, a superweapon blast, placing and selling buildings, a panel swish and a refused-spot buzz |
| P4-15 | Announcer and unit voices: voice-set format per faction, every event hooked up, subtitles, volume; placeholder lines until the owner supplies recordings or an approved text-to-speech voice (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-01 (Claude Code, Q-11): 49 lines from `tools/gen_voices.py` (espeak-ng through a radio filter, our own wording): the announcer (13 events) and select/move/attack replies per faction; `VoicePlayer` (no talking over, per-event gaps), `VoiceCues` (orders, attacks, low power, end of match), subtitles setting (on by default), Spanish subtitles |
| P4-16 | Soundtrack and dynamic music: 6–8 tracks (owner: commissioned or licensed), intensity that follows the fighting; generated placeholders meanwhile (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-01 (Claude Code, Q-11): `tools/gen_music_battle.py`: a battle theme (E minor, 132 BPM) and victory and defeat stings; `MusicPlayer` fades the battle theme in when the fighting the player sees passes an intensity level and back out after 10 s of quiet; the sting plays once at the end |
| P4-17 | Terrain pass 2: painted ground layers (grass, dirt, rock on slopes, sand, snow, road), cliff faces, shorelines and water, a layer brush in the map editor; repaint every skirmish map (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-02 (Claude Code): `tools/gen_terrain_textures.py` makes six tileable layers (grass, dirt, rock, sand, snow, a rutted gravel road); `terrain_layers.gdshader` mixes them per vertex over the biome's base (two scales against tiling, rock projected from three sides on cliffs); `TerrainLayers` puts rock on slopes, dirt in hollows, worn patches, base pads and supply fields, wet earth on banks, roads with their ruts along them, and ground patches; roads in the map format (`roads_m`), planned on all 13 skirmish maps by `RoadPlanner` (`tools/gen_roads.sh`), drawn in the map preview, kept by the editor, props kept off them; rippling water with sun glints (`water.gdshader`), still ice in winter. The editor brush moved to P4-17b |
| P4-17b | Map editor: a ground-layer brush (dirt, rock, sand, road) saved per cell, a road tool, "plan roads" for new maps, and brushes to scatter dressing (from P4-17 and P4-19) — ✅ 2026-12-05 (Claude Code): Paint (drag a rectangle of dirt, rock or mud; tap again for the next) and Road (drag a straight road) tools, both mirrored and erasable; "Plan roads" (`RoadPlanner.plan_map`, any map, through the new `MatchSetup.build_on`); `MapGround` holds them in `MapDoc`; saved as `ground_paint_m` and `roads_m`; `TerrainLayers` shows the paint. Painting is by rectangle, like the other editor tools, rather than per cell. Dressing needs no brush: poles follow the roads and cars and fences the towns (P4-19) |
| P4-18 | Lighting and color per biome: sun, sky, ambient and color grading per biome to the sunlit high-contrast direction; shadow quality tiers (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-01 (Claude Code): `Lighting` presets per biome (sun color, height and strength, sky, ambient, exposure): a bright temperate day, a hard high desert sun, a low cool winter sun with long shadows |
| P4-19 | Map dressing: fences, poles, civilian and wrecked cars, more trees and rocks, animated oil pumps and dishes, town streets; editor scatter brushes (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-02 (Claude Code): rock obstacles are clusters of faceted boulders on bare rock, desert mesas stepped sandstone tiers with scree (`RockMeshes`, `rock.gdshader`, the terrain's rock layer from three sides), one MultiMesh per kind; towns get power poles with wires along the main roads, cars parked by the houses (a third of them burnt-out wrecks) and yard fences, mud-brick walls in the desert (`DressingView`), kept off roads, houses, bases and water, the same every time. Town streets are the planned roads (P4-17). Animated oil pumps and dishes belong with the building models (P4-20); scatter brushes with the editor brush (P4-17b) |
| P4-20 | Models pass 3: a building architecture set per faction, unique unit silhouettes, original insignia and number decals, normal maps where affordable; tread motion, recoil, aircraft banking, construction scaffolding, idle building motion (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-05 (Claude Code): **architecture per faction** (`blender/sf_buildings.py`): America angular blocks with a glass curtain wall, parapet, sensor dome and antennas; North Korea leaning concrete with firing slits, a blast door under a lintel, sandbags and a camouflage net; the UAE stepped desert blocks with tall windows, an entrance canopy and a dome; the EU stacked modules with ribs, a pitched team-colored roof and solar panels on an annex. All 37 faction buildings rebuilt; the four factions' bases tell apart in a black-on-white render (`art/building_silhouettes.png`). **Motion** (view only): guns kick back and ease home on every shot (`VehicleMotion`), helicopters, jets and drones bank into turns; buildings go up inside a scaffold with sparks flying, radar dishes turn and smoke stacks puff once built (`BuildingMotion`). Left for P4-20b: shapes per building role inside a faction, a unit silhouette audit, insignia and number decals, tread motion, normal maps |
| P4-20b | Models pass 3b (from P4-20): give each building role its own shape inside a faction (barracks, factory, power and airfield still share one block per faction), tread motion on tracked vehicles — ✅ 2026-12-07 (Claude Code): **role shapes** (`blender/sf_roles.py`, picked from the building id): a barracks has a watchtower on open legs and a walled yard with hurdles; a vehicle factory a gantry crane over its front apron; a power plant a cooling tower (with steam) and a lattice pylon, the US microreactor a transformer yard; an airfield a control tower with a glass cab, runway stripes and a windsock; a logistics hub a tower crane over shipping containers; a drone site a catapult rail with a drone on it; an intel, network, EW or satellite station a radome; the EU field hospital tents. Each one rises above the roof, so it changes the outline in every faction (`art/building_silhouettes.png`, `art/building_roles.png`). The North Korean EW station lost its chimneys (they made it read as a power plant). **Motion**: wheels, road wheels, sprockets and idlers turn about their own axles by the distance driven, tracks get a tread whose links run forward on top and back underneath (`tread.gdshader`), all in reverse too; radar dishes now turn in place (they swung round the building's middle) and stack smoke rises from the stack top, wide over a cooling tower (`PartPivot`). Moved to P4-20c: insignia and decals, normal maps, the unit silhouette audit |
| P4-20c | Models pass 3c (from P4-20b): original insignia and unit-number decals on vehicles and aircraft, normal maps where phones can afford them, and an audit that every unit has a silhouette of its own (a black-on-white sheet per faction, like the building one) — ✅ 2026-12-07 (Claude Code): **silhouette audit** (`tools/silhouette_sheet.py`, `blender/render_silhouettes.py`): every unit's `.glb` rendered black at true scale from the game camera, one row per faction (`art/unit_silhouettes.png`). It showed most trucks as one box, so wheeled vehicles now take a **role mount** (`blender/sf_cargo.py`): missile racks out past the sides with a radar panel (air defense), one big tube over the cab (strike launcher), a long barrel with a muzzle brake and spades (howitzers), canisters standing upright (long-range SAM), raised twin guns (counter-drone), an armored troop box (APC), tall masts (laser, EW). Rocket pods stand higher, the swarm launcher stands upright, supply trucks carry a stepped load, tracked air defense gets a radar drum on a mast and the mortar carrier's tube stands almost upright. 59 vehicle and aircraft models rebuilt. **Markings** (`blender/sf_markings.py`, `Markings`): plates on turrets, cabs, doors, fuselages, fins and wings, painted with the owner's insignia and the unit's own number (01-99, from its id; shared materials). Original insignia and stencil digits drawn by `tools/gen_markings.py` (no flags, stars or emblems). **Surface detail**: armor-panel and concrete-block normal maps on the shared materials, a new setting on by the High preset only and off under battery saver. Left: the EU APC is still a plain armored box from above; infantry and drones are too small for markings |
| P4-20d | Running-gear cost (found by CI's performance check after P4-20b): turning every wheel of every moving vehicle each frame doubled `view_300` (+66% to +100% over the baseline on CI) — ✅ 2026-12-07 (Claude Code): `UnitView` moves wheels and tracks every other frame and not while the unit is hidden (the distance driven meanwhile rolls on at the next update); wheels of one size share a turn, and each vehicle keeps its wheels in packed arrays, so a wheel is one transform write (120 moving tanks: about 2.3 ms of wheel work a frame before, 0.35 ms after, before the frame skipping); `PartPivot.turn_to` works the turn out directly. Done when `view_300` is back within its limit on CI and wheels still roll the distance driven (tests) |
| P4-21 | Interface and menu art: original rugged military frame art skinned per faction, Blender-rendered unit portraits, a main menu over a live battle, a loading screen, a faction picker (our own layout; owner signs off the direction first) (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-02 (Claude Code, Q-11: the agent chose the direction): `tools/gen_ui_art.py` draws riveted, chamfered steel plates and beveled buttons in five skins (olive and amber for menus; slate and pale blue for America, sand and gold for the UAE, olive-brown and red for North Korea, green-grey and teal for the EU) and the top bar's icons; `UiTheme.for_faction` slices them (`StyleBoxTexture`) and the HUD wears the local player's skin; `ResourceBar` (credits, power, rank, time with icons); the selection panel shows the selected type's Blender-rendered icon as a portrait; `MenuBattle` runs a live, silent battle (random factions, map and biome; waves every 12 s; circling camera) behind the main menu, off in battery-saver mode; `LoadingScreen` (map, sides, a tip) while the match builds. The faction picker with art moved to P4-21b |
| P4-21b | Faction picker with art: cards for the four factions (signature units' portraits, colors, a line on how each plays) in place of the cycling side buttons (from P4-21) — ✅ 2026-12-05 (Claude Code): `FactionPicker`: the You and Enemy buttons open four cards, each in its faction's interface skin, with three signature units' pictures, two lines on how it plays and a button for its standard forces and each Command; Cancel or Esc changes nothing; `--open=factions` for screenshots |
| P4-22 | Feedback and controls: rank-up fanfare, clearer veterancy marks, select all on screen, select a type across the map, follow a unit, desktop edge scrolling, jump to the last event (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-01 (Claude Code): Ctrl+Q army on screen, Ctrl+W selected types map-wide, Ctrl+F follow; promotion banner and announcer; brighter top-rank pips. Edge scrolling (P1-23) and jump to the last event (Backspace, P4-09) were already in |
| P4-23 | Pace and time-to-kill: write targets in combat.md (1v1 Normal about 12–18 min, first contact about minute 3), measure with computer matches on two maps, then tune (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-05 (Claude Code): targets and measurements in combat.md ("Pace targets"). Tank kills were already on target (three or four equal tanks: 4.6–4.9 s on average, `test_pace.gd`); matches were short on Riverside (9.9 min), so buildings now take four fifths of the damage from every weapon (damage matrix, structures column): Riverside 12.0 min over 20 matches in three faction pairings, Old Frontier 13.8 min with no stalemate; first contact 3.5 min on Riverside, 1.6 on Old Frontier (scouts). Faction balance held (4–4 and 4–4 with sides swapped). `ai_matches.gd` prints each match's length and first contact. Golden replays regenerated for the matrix change |
| P4-24 | Bigger matches and multiplayer staples: 6-player maps and skirmish (performance permitting), in-game chat, observers, rematch, player color choice (look-and-feel plan, [look-and-feel-plan.md](../docs/design/look-and-feel-plan.md)) — ✅ 2026-12-05 (Claude Code): **six players**: Long Valley (3v3), a 384 m map with three bases a side; the menu's Mode button adds 3v3 with allies and six-player free-for-all (`MenuSides.MODES`); `MatchConfig` builds both; six computers cost at most 5.7 ms a tick on a desktop (minute 4 of a free-for-all); the editor allows six starts. **Colors**: eight per palette (and eight colorblind-safe), "Your color" in Skirmish options, the others take the free ones (`TeamColors.assign`). **Chat** in LAN and online matches (`NetChat`, `ChatBox`: Enter or the Chat button; the host or relay checks the sender's seat). **Watching** a LAN match (`NetWatch`: "Watch" in the LAN screen, or every seat taken): no seat, the fog lifted, no orders, nothing sent, in step with the players. **Rematch** on the end screen for matches on one machine (the next seed). Online watchers and six-player LAN rooms are P4-24b |
| P4-24b | Online watchers (relay rooms with watch seats) and LAN or online matches of up to six people (from P4-24) — ✅ 2026-12-07 (Claude Code): **six people**: a LAN host takes five clients (`NetSession.MAX_CLIENTS`) and relay rooms seat six (`RelayRooms.MAX_SEATS`); on a six-start map the host or player 1 starts a 3v3 of people (`MatchConfig.lan_2v2`, odd players against even, the two Commands per team), computers in the empty seats. **Watchers online**: "Watch" with a room code takes one of four watch seats (`RelayRooms.watch`, `NetWatch.watch_room`); the relay sends watchers the match, every batch, hash, takeover and chat line, and they send nothing. **Joining a running match to watch** (online or LAN): a player's snapshot, then MatchRejoin catches up without asking for a seat. Watchers can't chat (they see every side). When the last player leaves, the relay closes the room and tells its watchers. New `smoke_watch.gd` plays both |
| P4-25 | Code tidy-up (found in P4-20c and P4-24b): `unit_view.gd` (567 lines) and `net_session.gd` (445) were past the 400-line guideline in AGENTS.md — ✅ 2026-12-07 (Claude Code): the model making moved out of `UnitView` into `UnitModels` (the unit or building model with its look, team colors and markings, placeholders, supply crates, missiles and strike jets, the selection and jamming rings); the relay server's room calls moved out of `NetSession` into `NetRelay`, a child named "Relay" like Ping, Rejoin, Chat and Watch. No behavior change: 420 and 371 lines now |
| P4-26 | CI speed check fails at random on the view scenes (found 2026-12-12 in P3-26c2): `run_perf.gd` divides each scene's time by a GDScript calibration workload, but `view_300` and `effects_50` are mostly engine (C++) and GPU-less rendering time, which doesn't follow that workload. On a runner whose calibration came out fast, the same raw time reads as a regression: commit 58f65f3 (Philippine data only; the perf scenes use American and Chinese units) failed `view_300` at +73% (raw 4.12 ms, the same as the run before, calibration 8.0 vs 14.8 ms), and its re-run failed `effects_50` at +126% while `view_300` passed. Fix: normalize the view scenes by an engine-side calibration (for example a fixed batch of MultiMesh or node updates), or compare their raw medians against a wider band, so CI only fails on real regressions. Don't raise the tolerance until nothing would ever fail. |
| P4-08 | Launch checklist ([08-testing-and-qa.md](../docs/08-testing-and-qa.md)) — 🔄 2026-11-29 (Claude Code): `tools/launch_check.py` checks what it can from the repo (one name everywhere, placeholder assets, credits, store text limits and screenshots, privacy policy, Android target API level and version, release builds) and reads the owner's boxes in the checklist; `--strict` for release day. A draft privacy policy for the owner to review (`docs/store/privacy-policy.md`). Left: the final art (296 placeholder assets), the owner's items (name, policy, Play console, F-Droid, beta crash rate) |

## Phase 5: Launch and live (epics)

| ID | Epic |
|---|---|
| P5-01 | 1.0 release on Google Play, F-Droid, GitHub and itch.io |
| P5-02 | Sub-faction variants — ✅ v1 2026-11-30 (Claude Code, at the owner's request to make the game play like the genre's classic): faction Commands, two per faction besides the standard one (`game/data/commands/`, `CommandDef`, `CommandRules`): starting upgrades, price changes, ruled-out units and buildings; the skirmish menu's faction buttons cycle through them; the AI and the Gauntlet's commanders use them; `test_commands.gd`. Commands in LAN and online games ✅ (the host's two choices, one per team) |
| P5-02b | A unit of its own for each Command — ✅ 2026-11-30 (Claude Code): eight Command-only units with placeholder models (Heavy Gunship, Precision Missile Launcher, Swarm Hunter Team, Dune Hunter, Long-Range Gun, Assault Tank, Wheeled Gun Carrier, Mortar Carrier; table in [factions.md](../docs/design/factions.md)); `CommandDef.units` names them with an AI mix weight, `CommandRules.allowed` refuses them to every other Command, the loader checks each is built somewhere and belongs to one Command; `test_commands.gd`. First-pass numbers |
| P5-02c | Command balance with AI matches — 🔄 2026-11-30 (Claude Code): each Command against its own faction's standard one on Riverside, from both sides. Artillery Corps (0–4) and Rapid Reaction (0–3, 1 draw) lost every match; the others broke even. Added `ai_mix` (a Command's computer players lean to its strengths) and removed Artillery Corps' tank surcharge: now Artillery Corps 2–2, Rapid Reaction 3–1. More maps and seeds still to do |
| P5-03 | New nation design (candidates in [factions.md](../docs/design/factions.md)) |
| P5-04 | Community maps and tournaments |
