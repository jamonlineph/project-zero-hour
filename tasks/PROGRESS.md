# Progress log

Newest entry at the top. Every session adds one entry using the template in [AGENTS.md](../AGENTS.md) section 8.

Entries before 2026-12-11 use the old faction ids: `ae` / `ae_` (the UAE, now `ph`, the Philippines) and `kp` / `kp_` (North Korea, now `cn`, China).

---

## 2026-12-13: P3-26e1 Models and icons for China's and the Philippines' new units (Claude Code, branch claude/phase-0-wrapup)
- Done: the units and buildings that came with the faction change now have shapes of their own instead of borrowed placeholders (details in `docs/04-art-pipeline.md`, "China's and the Philippines' new models").
  - **Philippines:**
    - The light tank, lower and smaller than a main battle tank.
    - The amphibious assault vehicle, now tracked.
    - The supply jeepney (`cargo: jeepney`).
    - The coastal missile launcher on four axles (`cargo: coastal`).
    - The coastal radar truck (`cargo: radar`, its own model now).
    - The close-support turboprop (jet `prop: true`: straight wings, one fin, a propeller).
    - The Remittance Office (`sf_roles` role `remittance`: a kiosk, a team awning and sign, parcels).
  - **China:**
    - The amphibious light tank.
    - The robot squad: new archetype `robots` in `blender/sf_robots.py`, three four-legged robots on their own rig with the 9 infantry animations, so `InfantryAnimator` and `test_infantry_anims` treat them like a squad.
    - The unmanned sentry post (style `sentry`).
    - The Drone Mothership (style `mothership`, six drones on a launch deck).
  - **Amphibious vehicles:** a bow wedge, a trim vane and water jets (`sf_cargo2.amphibious_parts`).
  - New code is in `blender/sf_cargo2.py` and `blender/sf_robots.py`. `build_assets.py` treats `robots` as rigged. Every model is within its triangle budget; the robots have 1212 triangles.
  - Data for the radar truck, turboprop, robot squad, sentry post and Remittance Office points at the new models and icons. The old procurement office model stays for its test fixture.
  - Manifest rows updated.
- Tests: `tools/run_tests.sh` -> 703 tests, 0 failed; smoke main, menu, LAN and watch ok. `python3 tools/check_repo.py` -> ok. Art only: no sim or data numbers changed, so no golden replay change.
- Not verified: not looked at on a real phone. The Philippine units still use the desert colors and the old insignia (P3-26e2).
- Next: P3-26e2, invented insignia and faction colors for China and the Philippines; then e3 voices and e4 picker cards and Spanish.
- For the owner: none.

## 2026-12-12: P3-26d2 Amphibious movement (Claude Code, branch claude/phase-0-wrapup)
- Done: four units swim now: China's Amphibious Light Tank and Amphibious IFV (`cn_ifv`, renamed from Infantry Fighting Vehicle), and the Philippines' Amphibious Assault Vehicle (`ph_ifv`) and Haribon Command Vehicle (hero). Details in `docs/design/factions.md`, "Amphibious movement (P3-26d2)".
  - **Data:** units take `"amphibious": true` (`UnitDef.amphibious`, `SimEntity.amphibious`). `rules.json` gets `"amphibious": {"water_speed_percent": 50}`: afloat they move at half speed (`MovementSystem`).
  - **Their own path grid:** `SimMap` now remembers which cells `block_below` closed as deep water (`is_water`, `is_water_at`, `water_count`). `SimMap.amphibious` is a copy of the vehicles' grid (or the main one) with that water open, made by `make_amphibious()` when the first amphibious unit arrives on a map with water. Every later change (obstacles, buildings, tank obstacles, a collapsed bridge, cleared footprints) is repeated on it, the way `vehicles` works. `SimWorld.amphibious_pathfinder` runs over it, `pathfinder_for` gives it to amphibious units, and `SeparationSystem` pushes them on it. A group order mixing swimmers and tanks gives each its own route, since paths are only shared within one pathfinder.
  - **Passengers:** `GarrisonSystem.exit_point`: a transport with no open cell beside it lets passengers out on the nearest open ground within 16 cells (32 m), or keeps them aboard if there is none. That also fixes helicopters unloading over water, which used to drop squads into it. A transport destroyed in deep water sinks with everyone aboard (`WorldDamage`, like a helicopter shot down).
  - **AI:** no new code. Every unit plans its own path, so the computer's amphibious units take the water whenever it is shorter.
  - **View:** amphibious units over deep water float with the hull 0.35 m under the surface (`GameView.water_level_m`, set in `main.gd` and the menu battle).
  - Docs: factions.md, mechanics.md (new "Amphibious units" row), units-and-buildings.md, 02-architecture.md (the optional grids).
- Tests: `tools/run_tests.sh` -> 703 tests, 3 failed before regenerating: the golden replays and the determinism hash (the rules hash now includes the water speed; replays regenerated with `tools/regen_golden_replays.sh`, determinism hash 904065033), and `test_counter_drone`, broken only by a temporary screenshot scenario I added to the data while the suite was reading it. After regenerating and removing that file: `test_replays`, `test_determinism_check`, `test_counter_drone`, `test_amphibious` (11 new tests), `test_transports`, `test_air_transports` -> 32 tests, 0 failed. Smoke main, menus, LAN and watch ok. `python3 tools/check_repo.py` -> ok.
- Not verified: no AI-vs-AI balance runs with swimming units yet (P3-26f). No wake or splash effects, and the amphibious models are still placeholders (P3-26e). Not tried on a real phone.
- Next: P3-26e, art and audio for China and the Philippines (models for the new units, invented insignia, voices), or P3-26f, balance runs, campaign text and the store listing.
- For the owner: none. Design calls made under Q-9: half speed afloat; passengers can't get out more than 32 m from shore; a transport sunk in deep water takes its passengers with it.

## 2026-12-12: P3-26d1 China's roster, powers, superweapon, hero and Commands (Claude Code, branch claude/phase-0-wrapup)
- Done: China plays as China now: drones, robots and guided rockets (numbers in `docs/design/factions.md`, "In the game so far (P3-26d1)").
  - **Moved from the Philippines:** the swarm-drone truck (now built at the drone launch site), the Swarm Hunter Team (barracks) and Swarm Command, with ids renamed `ph_` → `cn_`.
  - **New units and buildings:**
    - Robot Squad (`cn_robot_squad`, 175 credits): never gains veterancy (new `"veterancy": false` in unit data, `SimEntity.no_veterancy`); its damage still raises the commander's rank.
    - Unmanned Sentry Post (`cn_sentry_post`): an automatic gun that hits infantry, light vehicles and drones within 35 m. It replaces the minefield.
    - Drone Mothership (`cn_drone_mothership`), the superweapon: 24 strike drones (`mothership_drone`) that fly from the building itself (new `"from_building": true` ability flag, `StrikeSystem.launch_from`), so air defense on the way can thin them.
    - The Philippines' Coastal Radar Truck (`ph_radar_truck`), an unarmed spotter that sees 100 m.
  - **Reworked:**
    - The assault tank became the Amphibious Light Tank.
    - The heavy rocket launcher became the Guided Rocket Launcher.
    - The long-range gun became the Long-Range Rocket System; both rocket units need a spotter.
    - The hero is the Joint Operations Commander: Precision Salvo (4 guided rockets) and Drone Swarm (6 drones).
    - Renamed: Forward Spotter Team, Transport Helicopter, Armored Logistics Truck, Fire Control Center and Rocket Ranging.
  - **Powers:** Swarm Raid (rank 1, 8 drones) and Precision Rocket Salvo (rank 3, 6 guided rockets on a spotted point) replace the reserve call-up and the 24-rocket barrage.
  - **Commands:**
    - Rocket Force Command (was the Artillery Corps).
    - Amphibious Assault Command (was the Shock Armor Corps).
    - Swarm Command. China now has three.
    - The Philippines get the Coastal Defense Command.
  - **AI presets, Gauntlet and picker:**
    - China's AI builds robot squads and swarm trucks, uses Swarm Raid and lays no mines.
    - Circuit (Gauntlet) plays China with Swarm Command; Ferryman plays the Philippines with Coastal Defense.
    - New faction-picker lines for China.
  - **Retired:** the minefield, rocket barrage, reserve call-up, heavy ballistic missile and scattering heavy rocket. The mine code and the heavy rocket stay, tested with their old data from `game/tests/fixtures/`.
  - **Tests adapted to the design change, none weakened:**
    - The mine tests load the fixture, and the AI mine test uses a test-only preset that lays three.
    - The rally tests use the Philippine hero's Bayanihan Rally.
    - The power tests cover Swarm Raid, Precision Salvo and the Philippine reservists.
    - The superweapon tests check 24 drones starting at the mothership.
    - The Command tests expect China's three Commands.
    - The turtle personality's list of China's defenses includes the sentry post.
  - **Other:**
    - Spanish for the renamed Commands, the hero and the superweapon.
    - Docs: factions (the old North Korea and UAE designs are gone; git history has them), commander, units-and-buildings, mechanics, ai-opponent and the architecture's strike notes.
    - Golden replays and the determinism check regenerated: China's units, weapons and powers changed, so the replays' hashes changed.
- Tests: new `test_china.gd` (8). `tools/run_tests.sh` -> 692 tests, 1 failed: the turtle personality's list of China's defenses now includes the sentry post, as it should. I added the post to that test's expected list; `test_personalities` -> 7 tests, 0 failed. Smoke main, menus, LAN and watch ok. `python3 tools/check_repo.py` -> ok.
- Not verified: no AI-vs-AI balance runs for China's new roster yet (P3-26f). The robot squad, sentry post, mothership and radar truck use placeholder models from other units until P3-26e. The amphibious units don't swim yet (P3-26d2).
- Next: P3-26d2, amphibious movement (a water path grid for amphibious units), or P3-26e, art and audio for both new factions.
- For the owner: none. One design call, made under Q-9: China keeps three Commands rather than dropping one, because Swarm Command came over from the UAE and the plan you approved gave China all three.

---

## 2026-12-12: P3-26c2 Philippine rules: Bayanihan, Remittance Office, Reservists, Scout Ranger stealth (Claude Code, branch claude/phase-0-wrapup)
- Done: the Philippines' own mechanics replace the UAE's (numbers in `docs/design/factions.md`, "The new rules").
  - **Bayanihan** (new `BayanihanSystem`, `bayanihan` block in rules.json):
    - Rifle squads, anti-tank teams, Scout Rangers, Marine Raiders and the engineer truck (`"bayanihan": true`) standing still within 15 m of a building being built or repaired count as one more builder each (`ConstructionSystem`).
    - Next to a damaged vehicle of their own, each repairs 0.5% of its max health a second.
    - At most 3 count; moving units and an engineer busy on its own job don't.
  - **Remittance Office** (`ph_remittance_office`): 1,200 credits, at most 2, pays 40 every 10 s (`IncomeSystem`, new `income_bonus` field); **Unlock: Larger Remittances** makes it 60.
  - **Scout Rangers** are hidden while they stand still (`stealth_when_still`). `WorldPresence` keeps the stealth system running for such units, or they would never hide again after moving.
  - **Powers:**
    - Rank 1: Bayanihan Repairs, 25% back for vehicles and finished buildings in 30 m (`repair_area` with `"buildings": true`).
    - Rank 3: Reservist Mobilization, 4 rifle squads at the HQ.
    - The AI preset uses both and builds the office.
  - **Retired:** the procurement office, cargo flight, Emergency Procurement, Laser Shield and sovereign fund (`sovereign_fund.faction` is now empty). Their code stays; their data moved to `game/tests/fixtures/`, and `test_procurement`, `test_laser_shield` and `test_fund` load it or set the fund rules themselves.
  - New faction-picker lines for the Philippines. Docs: factions, commander, economy, mechanics, units-and-buildings and the architecture tick order.
  - Golden replays and the determinism check regenerated: the rules hash changed (no fund faction, the Bayanihan rules are hashed).
- Tests: new `test_bayanihan.gd` (7) and `test_remittance.gd` (6); `tools/run_tests.sh` -> 683 tests, 0 failed; smoke main, menus, LAN and watch ok; `python3 tools/check_repo.py` -> ok.
- Not verified: no AI-vs-AI balance runs with the new rules yet (P3-26f). The Remittance Office uses the procurement office's model until P3-26e. The new power names have no Spanish yet (power texts are English-only, as before).
- Next: P3-26d, China's own content (swarm drones and Swarm Command move to China; the Philippines get the Coastal Defense Command).
- For the owner: none. CI's speed check failed twice on 58f65f3 (P3-26c1) with every test passing. It was runner noise in how the view scenes are measured, not a slowdown; recorded as P4-26.

---

## 2026-12-11: P3-26c1 Philippine names and data swaps (Claude Code, branch claude/phase-0-wrapup)
- Done: the `ph` roster now uses the Philippines' names and its simpler changes (ids kept; the id-to-name table is in `docs/design/factions.md`).
  - Units:
    - Light Tank: 800 credits, 900 hp, faster, a 105 mm gun.
    - Coastal Missile Launcher: 200 m anti-tank missiles every 12 s, needs a spotter.
    - Anti-Drone Gun Truck and Gun Turret: an airburst gun instead of the lasers.
    - Coast Watch Drone: 150 s flights.
    - Light Combat Jet: 1,600 credits.
    - Supply Jeepney: normal truck numbers.
  - The new Close-Support Turboprop (airbase): strafes with guns and rockets and rearms at home. It uses the jet's model until P3-26e.
  - Haribon Command Vehicle: Coastal Strike with 3 new `coastal_missile` strikes, plus Bayanihan Rally.
  - Powers:
    - Coast Watch Patrol.
    - Turboprop Strike: 3 new `strike_turboprop` planes.
    - Coastal Missile Salvo.
    - Unlock: Marine Raiders.
  - Renamed buildings: Geothermal Plant, Coast Watch Center, Drone Hangar, Air Strike Wing. Scout Ranger Command (was Desert Lightning).
  - The unused `standoff_missile` strike was removed. The faction picker shows the coastal launcher, Scout Rangers and light tank. The 9 Spanish strings that named removed things now translate the new names.
- Tests:
  - New `test_philippines.gd` (6 tests): the light tank is lighter and cheaper than every main tank; coastal missiles outrange every gun and need a spotter; no lasers left; the turboprop strafes a tank, runs dry, flies home and rearms; the Haribon calls 3 coastal missiles.
  - `test_pace.gd`: the main-tank rule now covers America, China and the EU. A new light-tank rule: it dies to 3–4 main tanks in 2.5–4.5 s (measured 3.1–3.3), and four light tanks kill a main tank in 4.5–7 s (measured 5.5).
  - `test_factions.gd`: the Philippine strike powers launch 3 turboprops and 4 coastal missiles.
  - `test_jets.gd`: the turboprop is in the jet checks.
  - `tools/run_tests.sh` -> 670 unit tests, 0 failed; smoke tests main, menus, LAN and watch ok. Golden replays unchanged (they use America and China).
  - `python3 tools/check_repo.py` -> ok.
- Not verified: balance. The Philippines' strength changes (cheaper light units, no main tank); the AI-vs-AI round-robins come in P3-26f. The computer doesn't build the turboprop yet (AI presets: P3-26f).
- Next: P3-26c2 (Remittance Office, Reservist Mobilization, Scout Ranger stealth while still, Bayanihan).
- For the owner: none.

## 2026-12-11: P3-26a/b China and the Philippines replace North Korea and the UAE: decision, designs and id rename (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - P3-26a: recorded the owner's change (Q-12) and the full designs and conversion tables for both new factions in `docs/design/factions.md`.
  - P3-26b: renamed the faction ids with no gameplay change: `kp` → `cn` and `ae` → `ph`.
    - Covered: data files and their contents, code, tests, AI presets, Commands, the start kits and `fund_faction` in rules.json, UI theme colors, assets (models, icons, voices, camo and insignia textures, `game/assets/ui/ph/` and `cn/`), `ASSET_MANIFEST.csv` and the `.import` files (re-imported).
    - Players now see "China" and "Philippines" (`match_config.gd`, Spanish "China" and "Filipinas").
    - Living docs updated (AGENTS.md, README, vision, legal, testing, architecture, units-and-buildings).
    - Notes at the top of BACKLOG.md, PROGRESS.md and the screenshots README explain that older entries use `ae` and `kp`.
  - Until P3-26c and P3-26d, `ph` and `cn` still play as the former UAE and North Korea rosters. The faction picker's style lines and the store listing still describe the old rosters; they change with the new content.
  - Golden replays and the determinism check were regenerated: their hashes include unit and faction id strings, so only the ids changed them.
- Tests:
  - Same three AI-vs-AI matchups (2 games each) before and after the rename, with full unit stats: byte-identical apart from the ids.
    - Riverside us vs cn: 13.1 and 14.4 min.
    - Frostwood ph vs eu: 6.9 and 11.0 min.
    - Twin Ridge cn vs ph: 5.2 and 5.4 min.
  - `tools/run_tests.sh` -> 663 unit tests, 0 failed; smoke tests main, menus, LAN and watch ok. The first run caught a smoke-menu button name that still used `kp`; fixed and re-run.
  - `python3 tools/check_repo.py` -> ok (446 assets).
- Not verified: no new screenshots (art is unchanged); not run on a phone.
- Next: P3-26c (Philippines content), then P3-26d (China), P3-26e (art and audio), P3-26f (AI, store text, balance).
- For the owner: none. The China voices are still the old generated lines until P3-26e.

## 2026-12-08: P4-01 balance pass on all nine 1v1 maps, P3-12d, P3-23e (Claude Code, branch claude/phase-0-wrapup)
- Done: balanced the four factions using AI-vs-AI round-robins: every ordered pair of factions on all nine 1v1 maps, 2 games each, 216 games per round.
  - Before: of decided games, the EU won 30%, the UAE 57%, North Korea 60% and America 53%.
  - **EU.** Class by class (hp × damage per second / cost²) the EU was last in tanks, IFVs and rifles. Its computer also built medics as a quarter of its first units: by minute 5 it had 2–4 medics and 0–1 tanks against North Korea's 3–5 tanks.
    - Tank 1,100 → 1,200 hp and 1,050 → 1,000 credits (1,250 hp would break `test_pace`'s 8-hit rule).
    - IFV 850 → 800, and its gun reloads in 0.9 s.
    - Rifle squad 230 → 250 hp.
    - A new AI rule: no healer-only units until the army has `support_after` (default 6) armed units.
    - Result: the EU at 53–54%. America dropped to 37%.
  - **America.** Its rifle squad (250 hp), missile team (210 hp, missile 150 damage and 80 m/s) and IFV gun (28) were raised to the others' cost-efficiency. That alone didn't help: 32–33% in two 108-game runs.
    - An economy and army probe found the cause. America out-earned North Korea until 2:30. Then North Korea's rank-3 barrage (24 heavy rockets) took America's army from 6,400 to 2,500 credits in one go.
    - America's computer had spent its first point on the satellite reveal, and America has no damaging rank-3 power.
    - With precision rockets bought first, America won 51% of 72 games against North Korea and the UAE. A third wingman jet only went to 56%, within noise, so it wasn't kept.
  - Final round-robin with everything, a different seed per pairing: UAE 52%, North Korea 52%, America 50%, EU 45%; west 99, east 113.
  - P3-23e, side fairness: mirror runs (America and North Korea, both orientations, 40 games per map) on Twin Ridge, Three Bridges, Riverside and Old Frontier came out west 79, east 79. The 18–6 side splits in the earlier round-robins came from every game on a map sharing two seeds.
  - The golden replays and the determinism check were regenerated: the sandbox scenario has an American rifle squad, whose health changed.
  - `docs/design/vertical-slice.md` has America's new numbers. `docs/design/ai-opponent.md` has `support_after`.
  - P3-12 (EU) is done. The BACKLOG note for P4-10 now says spoken acknowledgements came with P4-15.
- Tests: new `test_ai::test_healers_wait_for_an_armed_army`. `tools/run_tests.sh` -> 663 tests and the smoke tests pass once the replays were regenerated; `check_repo` ok.
- Not verified: human play. These are AI-vs-AI numbers at normal difficulty; a person picks powers and armies differently.
- Next: the EU is lowest (about 45% over 300 games against North Korea and the UAE); look at beta replays before changing it again. P5-02c, Command balance, on more maps.
- For the owner: none.

## 2026-12-07: P4-20d running gear cheap enough for big battles (Claude Code, branch claude/phase-0-wrapup)
- Done: CI's "Godot tests" job had failed its performance check since P4-20b: `view_300` was +66% to +100% over the baseline (3.1 ms a frame before P4-20b on CI, 7.1 ms after). The cause was the rolling wheels: every moving vehicle set the transform of each of its 14-16 wheels, sprockets and idlers every frame through `PartPivot`.
  - `UnitView` now moves the wheels and tracks every other frame (`VehicleMotion.GEAR_EVERY`, staggered by entity id), and not at all while the unit is hidden in the fog. The distance driven meanwhile rolls on at the next update, so wheels never slip.
  - Wheels of one size share a turn. Each vehicle keeps its wheels' nodes and middles in packed arrays, so a wheel costs one transform write. `PartPivot.turn_to` works the turn out directly instead of multiplying three transforms.
  - Measured in one process on 120 moving tanks and IFVs: about 2.3 ms of wheel work a frame before, 0.35 ms after, before the frame skipping halves it again. Comparing `view_300` with and without the gear, back to back, now shows no difference beyond the run-to-run noise.
  - The baseline is unchanged.
- Tests: `test_role_shapes_and_gear`:
  - the wheel test now reads the turn from `VehicleMotion.wheel_turn` and also checks that the wheel's node really turned by it;
  - new `test_skipped_and_hidden_frames_roll_on_later`.
  - `tools/run_tests.sh` -> 662 tests and the smoke tests pass; `check_repo` ok.
- Not verified: the absolute `view_300` number on this machine, where identical runs vary by 2× (the sim-only `battle_300` swung from +13% to +30% with no change); CI decides.
- Next: as below.
- For the owner: none.

## 2026-12-07: P4-25 code tidy-up: UnitModels and NetRelay (Claude Code, branch claude/phase-0-wrapup)
- Done: the two files past the 400-line guideline are split, with no behavior change.
  - `UnitView` (567 → 420 lines) now asks `UnitModels` for its nodes: the unit or building model with its look, team colors and markings; placeholders; supply crates; missiles and strike jets; and the selection and jamming rings.
  - `NetSession` (445 → 371 lines) hands the relay server's room calls (create, join, start, batch, hash, someone leaving, the player list) to `NetRelay`. It is a child named "Relay" with the same path on every machine, like Ping, Rejoin, Chat and Watch. The client side of rooms stays on the session.
  - `docs/relay-server.md` names it.
- Tests: `tools/run_tests.sh` -> 661 tests and the smoke tests pass; `check_repo` ok.
- Not verified: a real relay on the internet (loopback only, as before).
- Next: the open backlog items: P2-11f (Riverside balance), the rest of the P4-04 campaign, P5-02c (Command balance).
- For the owner: none.

## 2026-12-07: P4-20c unit outlines, markings and surface detail (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Unit silhouette audit**: `tools/silhouette_sheet.py` renders every unit's `.glb` flat black at true scale from the game camera (`blender/render_silhouettes.py`, Cycles on the CPU) into one row per faction (`art/unit_silhouettes.png`; `--kind buildings` for the building sheet). It showed most trucks as one box.
  - **Role mounts on wheeled vehicles** (`blender/sf_cargo.py`): missile racks out past the sides with a radar panel (air defense); one big tube raised over the cab (strike launcher); a long barrel with a muzzle brake and spades (howitzers); four canisters standing upright (long-range SAM); raised twin guns and a dome (counter-drone); an armored troop box with a small gun (APC); tall masts (laser, EW). Rocket pods now stand higher, the swarm launcher stands upright, supply trucks carry a stepped load under a team tarp, tracked air defense gets a radar drum on a mast and the mortar carrier's tube stands nearly upright. 59 vehicle and aircraft models and their icons were rebuilt, all within their triangle budgets.
  - **Markings** (`blender/sf_markings.py`, `Markings`): tanks, trucks, helicopters and jets carry flat plates painted with the owner's insignia and the unit's own number (01-99 from its entity id). The plates are on the turret's team band, the cab roof and doors, the fuselage, fins and wings. Materials are shared per faction and per number. The insignia are original geometric marks (America: chevron under a bar; UAE: diamond split by a bar; North Korea: sight ring; EU: hexagon with three bars) and the numbers are stencil digits, all drawn by `tools/gen_markings.py` with no font. Plates take a surface material, so wrecks char them like the hull.
  - **Surface detail**: armor-panel and concrete-block normal maps on the shared textured materials (`ModelLook.set_detail`). A new setting, "Surface detail", is on with the High preset, off with Low and Medium, and off under battery saver. Spanish translation added.
  - Fixed while checking in game:
    - Turret plates were hidden behind the team panel; they now sit on it.
    - Plates picked up the hull's baked shading, which turned them nearly black; they now use plain off-white paint.
    - The first North Korean mark (a triangle in a ring) pointed forward like a "play" icon on cab roofs; it is now a sight ring, which has no direction.
- Tests: new `test_markings_and_detail.gd` (11 tests):
  - every vehicle and aircraft has insignia and number plates, and all of them get painted;
  - drones and infantry carry no plates;
  - plates get the faction's insignia and the right number cell, with shared materials;
  - each faction has its own insignia;
  - numbers stay within 01-99 and neighboring units differ;
  - a tank in the game wears its marks, and its wreck chars them without `material_override`;
  - each truck role has its signature part;
  - role mounts break the outline (racks past the body, howitzer barrels past the cab, the strike tube over the cab, canisters upright, the radar drum above the turret);
  - surface detail follows the presets and battery saver, is saved, and toggles normal maps on the shared materials.

  `tools/run_tests.sh` -> 661 tests, 0 failed, smoke main, menu, lan and watch ok; `check_repo` ok. Screenshots: `art/unit_silhouettes.png`, `art/insignia.png`, `art/markings_in_game.png`, `art/markings_tanks.png`, `art/markings_aircraft.png` (a staged scene on the sandbox; the staging file is not committed).
- Not verified: the normal maps on a phone GPU (the screenshots run the Compatibility renderer, which picks the Low preset); how readable the numbers are at the default zoom on a small screen (they are small: real markings, not labels).
- Next: every row of the look-and-feel plan is now ✅. Clean-ups: `unit_view.gd` (567 lines) and `net_session.gd` (445) are past the 400-line guideline and worth splitting; then the open backlog items (P2-11f Riverside balance, the rest of the P4-04 campaign).
- For the owner: none.

## 2026-12-07: P4-24b online watchers and six-person network games (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Six people**: a LAN host now takes five clients (`NetSession.MAX_CLIENTS` 5) and relay rooms seat six (`RelayRooms.MAX_SEATS` 6). The LAN and Online screens count a map's seats from its starts (2, 4 or 6, `LanMenu.seats_on`), and on Long Valley the host or player 1 starts a 3v3 of people (`MatchConfig.lan_2v2`: odd players against even, each team's Command on all its players, computers in the empty seats).
  - **Online watchers**: "Watch" next to "Join" in the Online screen takes one of a room's four watch seats (`RelayRooms.watch`, `NetWatch.watch_room`). The relay sends watchers the match, every batch and hash, takeovers and handbacks, and chat; they send nothing, so nobody waits for them. When the last player leaves, the relay closes the room and tells its watchers (a notice in the match).
  - **Joining a running match to watch**, online or on a LAN: the watcher gets a snapshot from a player (online, the relay asks one) or the host, and catches up like a returning player (`MatchRejoin`, "Catching up with the match… n%") without asking for a seat at the end; the relay ignores a "ready" from a watcher.
  - Watchers can't chat any more, on a LAN either (they see every side, so a line could give one away); before, a LAN watcher could send lines as player 0.
  - Spanish for the new lines.
- Tests: new `test_watch_and_six_seats.gd` (5: a room seats six and refuses a seventh; watchers get no seat but hear everything, before and during the match; four watch seats; the room closes when its last player leaves and names the watchers left behind; a LAN 3v3 of people on Long Valley). New smoke test `smoke_watch.gd` (in `tools/run_tests.sh` and `.ps1`): six LAN players and a watcher play 10 s in step; online, an early and a late watcher stay in step with two players, the watcher can't chat, and both hear the room close. `tools/run_tests.sh` -> 650 tests, 0 failed, smoke_main/menu/lan/watch ok; `check_repo` ok.
- Not verified: six real devices on a real network, and watchers over the internet (loopback only); a late watcher on a long match (the snapshot grows with the match's commands).
- Next: P4-20c (insignia and decals, normal maps, the unit silhouette audit).
- For the owner: `net_session.gd` is about 445 lines (it was 440); splitting the relay half out is a possible clean-up.

## 2026-12-07: P4-20b building roles and running gear (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **A shape per building role** (`blender/sf_roles.py`, from the building id): barracks get a watchtower and a training yard; vehicle factories a gantry crane over the apron; power plants a cooling tower (`stack_cooling`, so it steams) and a lattice pylon, the US microreactor a transformer yard; airfields a control tower with a glass cab, runway stripes and a windsock; logistics hubs a tower crane over shipping containers; drone sites a catapult rail with a drone on it; intel, network, EW and satellite stations a radome; the EU field hospital tents. Each one rises above the roof, so the outline changes in all four factions. All 37 faction buildings and their icons were rebuilt. The North Korean EW station lost its chimneys (they made it read as a power plant).
  - **Running gear** (`VehicleMotion`): wheels, road wheels, sprockets and idlers turn about their own axles by the distance driven; tracks get a tread (`tread.gdshader`) whose links run forward on top and back underneath; reverse runs them backward.
  - **Fixed**: radar dishes swung round the middle of the building instead of turning in place, and stack smoke started near the building's middle, inside the roof. Both came from the generator putting part origins at the model's middle. `PartPivot` turns a part about the middle of its own mesh, and smoke now starts above each stack's top, wider over a cooling tower.
- Tests: new `test_role_shapes_and_gear.gd` (7: every role's part is on its building in each faction; the part clears the roof; a dish turns in place; smoke starts above each stack's middle, bigger over the cooling tower; a truck's wheels roll the distance driven and stay on their axles, and don't turn when parked; tank tracks have the tread and run forward and back; a helicopter has no running gear). `tools/run_tests.sh` -> 645 unit tests passed, smoke main, menu and lan ok; `check_repo` ok. Screenshots: `art/building_silhouettes.png` and `art/building_roles.png` (the sheet in black and in color), `art/kp_roles_in_game.png`, `art/us_roles_in_game.png` (a staged scene on the sandbox; the staging file is not committed).
- Not verified: the wheels and treads in motion (screenshots only); how the tread shader looks on a phone's GPU.
- Next: P4-24b (online watchers, six-person network games), then P4-20c (insignia and decals, normal maps, the unit silhouette audit).
- For the owner: none.

## 2026-12-07: P4-12b deaths, wrecks and flight (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Aircraft fly.** Helicopters and jets were drawn on the ground: their models sit on z = 0 and nothing lifted them (only drones were). `FlightLook` now lifts every flyer (helicopters 8 m, jets 12 m, drones 6 m), sets it down on its pad while it is parked at its airbase or launcher, and draws a soft shadow under it. Clicking and box selection (`UnitView.pick_position`), tracers, missiles (`ProjectileView.lift_at`) and hit flashes (`GameView.air_lift_at`) find flyers in the air; smoke and fire on a hurt flyer ride on its model.
  - **Deaths** (`Wreck`, chosen from the entity id): half the tanks lose their turret, half the light vehicles roll onto their side, the others burn as hulks; aircraft and drones burst in the air, spin down (jets glide on) and crash with a fireball and a scorch mark; buildings shake, sink into themselves and leave a heap of rubble for 45 s (`Wreck.make_rubble`). Wrecks are mottled charred metal (`GameView.charred_material`) instead of flat black.
  - The look-and-feel plan's "Match pace" and "Feedback moments" rows were still marked partial after P4-23 and P4-22; updated.
- Tests: new `test_deaths_and_flight.gd` (7: the style for each kind; a helicopter flies, parks and takes off, and shots find it; a turret is blown off and lands away; a light vehicle rolls; a helicopter is shot down and crashes with a scorch; a building collapses into rubble that clears later; rubble is the same every time). `tools/run_tests.sh` -> 638 unit tests passed, smoke main, menu and lan ok; `check_repo` ok. Screenshots: `art/helicopters_in_flight.png`, `art/wrecks_and_crash.png`, `art/building_rubble.png` (a staged battle on the sandbox; the staging file is not committed).
- Not verified: the falling and rolling in motion (screenshots only); the cost of a large air battle on a phone (one shadow quad per flyer).
- Next: P4-20b (a shape per building role, tread and wheel motion), then P4-24b.
- For the owner: none.

## 2026-12-05: P4-20 models pass 3 (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Faction architecture**: `blender/sf_buildings.py` gives each faction its own main block, and `sf_generators.building()` puts the shared details on it. America: glass curtain wall, parapet, sensor dome, antennas. North Korea: leaning concrete, firing slits, blast door under a lintel, sandbags, camouflage net. The UAE: stepped desert blocks, tall windows, an entrance canopy, a dome. The EU: stacked modules with ribs, a pitched team-colored roof, solar panels on an annex. All 37 faction buildings and their icons were rebuilt (`tools/build_assets.sh --only ...`, 450 to 1,250 triangles each).
  - **Motion** (view only): `VehicleMotion` makes guns recoil and ease home on each shot, and makes helicopters, jets and drones bank into turns. `BuildingMotion` puts a scaffold around a building under construction (`GameView` throws the odd spark), and once it is built, turns its radar dishes and puffs smoke from its stacks (no smoke in battery saver).
  - Fixed on the way: `GroundMarks` called `get_meta("tween", null)` on marks without the key, which logged 69 errors in `test_effects_pass2` (from P4-11); it checks `has_meta` first now.
- Tests: new `test_models_pass3.gd` (4: each faction's headquarters has its own signature part and none of the others'; a tank's gun kicks back and returns; a helicopter banks into a turn and levels out while a tank doesn't; scaffold while building, stacks found, the dish turns once built). `tools/run_tests.sh` -> 631 unit tests passed, smoke main, menu and lan ok; `check_repo` ok. Screenshots: `art/building_silhouettes.png`, `art/kp_base_scaffold.png`, `art/eu_base.png`.
- Not verified: how the new buildings look on a phone screen; the recoil and banking in motion (screenshots only).
- Next: P4-20b (a shape per building role inside each faction, a unit silhouette audit, insignia and decals, tread motion, normal maps), or P4-24b (online watchers, six-person network games).
- For the owner: the silhouette sheet shows the four factions apart, but inside a faction the barracks, factory and power plant still share one block with different details; that is P4-20b. `unit_view.gd` is now about 540 lines (it was already over 400); splitting it is a possible clean-up.

## 2026-12-05: P4-24 bigger matches and multiplayer staples (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Six players**: a new map, Long Valley (3v3), 384 m with three bases a side, roads planned. The menu's Mode button now goes 1v1, 2v2, free-for-all, 3v3, six-player free-for-all (`MenuSides.MODES`, `maps_for`); `MatchConfig.skirmish_2v2` and `skirmish_ffa` fill six seats on a six-start map. The road planner links all six bases. The editor allows six starts, and the map rules test accepts 2, 4 or 6 starts.
  - **Colors**: eight colors (and eight colorblind-safe ones); "Your color" in Skirmish options; the other players take the free ones (`TeamColors.assign`, called by main, the loading screen and the menu battle).
  - **Chat** in LAN and online matches: `NetChat` (a NetSession child like NetPing) sends lines, cut to 120 characters; LAN clients go through the host, which checks the seat; the relay checks the room seat. `ChatBox` on the HUD: Enter or the Chat button, the last six lines in their senders' colors.
  - **Watching** LAN matches: `NetWatch`; "Watch" in the LAN screen, or joining when the seats are full. A watcher has no seat, sends no batches or hashes, sees the whole map from player 1's side and gives no orders.
  - **Rematch** on the end screen of a one-machine match: the same scenario with the next seed (`MatchConfig.last_match`, `PauseMenu.rematch_of`; the scenario can carry a "seed").
- Tests: new `test_bigger_matches.gd` (5: colors, the color option, 3v3 and free-for-all on Long Valley, six computers play it, rematch). `smoke_lan` now checks chat both ways on a LAN (and refuses a line in another player's name), chat through the relay, and a watcher that stays in step. `test_skirmish_options` counts five options (Your color added); `test_maps` accepts six starts; `test_map_editor` now refuses a seventh start (it refused a fifth); `smoke_menu` steps through all five modes. Full run: 627 unit tests passed, smoke main, menu and lan ok.
- Not verified: six players on a phone (5.7 ms a tick at the peak on a desktop); chat typing on a phone keyboard.
- Next: P4-20 models pass 3; P4-24b online watchers and six-person network games.
- For the owner: none.

## 2026-12-05: P4-23 pace and time-to-kill (Claude Code, branch claude/phase-0-wrapup)
- Done: wrote the pace targets in `docs/design/combat.md` and measured them. **Tank kills** were already on target: three equal tanks kill a tank in 6.0–6.5 s and four in 3.1–3.3 s (3-second volleys), 4.6–4.9 s on average for every faction; `test_pace.gd` now keeps that. **Match length** on Riverside was short (9.9 min over 6 computer matches), so buildings now take four fifths of the damage from every weapon (the structures column of the damage matrix: 10/30/60/100/80 to 8/24/48/80/64): Riverside averages 12.0 min over 20 matches (America–North Korea both ways, UAE–EU), Old Frontier 13.8 min, and its 30-minute stalemate is gone. **First contact** is 3.5 min on Riverside and 1.6 on Old Frontier (scouts on open ground). Faction balance held: North Korea–America 4–4 with sides swapped, UAE–EU 4–4. `ai_matches.gd` prints each match's length and first contact and their averages.
- Tests: new `test_pace.gd`; golden replays and the determinism hash regenerated (intended rule change: building damage). `test_ai.gd`'s "builds an economy and an army" counted the combat units still alive at 2:30; with the change, a North Korean strike at 2:26 on Twin Ridge kills most of them, so it now counts the combat units trained, with a stricter bar (at least 6 trained, was 3 alive; it trains 16). Full run: 622 unit tests, the only failure the old count, which passes as changed; smoke main, menu and lan ok.
- Not verified: pace against people. Computers attack sooner and more often, so human matches should run longer; the owner's playtest is the real check.
- Next: P4-24 bigger matches and multiplayer staples.
- For the owner: play a 1v1 on Normal and say whether bases now feel too sturdy or still too quick to fall.

## 2026-12-05: P4-17b map editor ground tools (Claude Code, branch claude/phase-0-wrapup)
- Done: the map editor has **Paint** (drag a rectangle of dirt, rock or mud; tap the tool again for the next layer), **Road** (drag a straight road) and **Plan roads** (roads between the starts and from the towns along vehicle paths, like `tools/gen_roads.sh`). Both are mirrored, erasable, undoable and saved (`ground_paint_m`, `roads_m`); `MapGround` keeps them in `MapDoc`. The map format and `TerrainLayers` read the paint. `MatchSetup.build_on` builds a world on a map that isn't in the content, so `RoadPlanner.plan_map` works on the editor's map. Dressing (poles, cars, fences) follows roads and towns by itself, so it has no brush.
- Tests: new `test_map_ground.gd` (5: mirrored, saved and loaded; erased with its mirror and dropped by shrinking; the loader refuses an unknown layer; the terrain shows paint; roads planned between an editor map's starts). Full run below.
- Not verified: painting with a finger on a phone (it's the same drag as Rock and Water).
- Next: P4-23 pace (measuring now), P4-24 bigger matches.
- For the owner: none.

## 2026-12-05: P4-21b faction cards (Claude Code, branch claude/phase-0-wrapup)
- Done: the skirmish menu's You and Enemy buttons open `FactionPicker`: four cards, each in its faction's interface skin, with three of its units' pictures, two lines on how it plays, and a button for its standard forces and each of its Commands (the current choice is marked). Picking sets the side; Cancel or Esc changes nothing. The cycling helper `MenuSides.next` is gone. `--open=factions` shows the cards for screenshots.
- Tests: new `test_faction_picker.gd` (2); `smoke_menu` now picks a Command and America's standard forces through the cards and checks that Cancel changes nothing (it used to press the cycling button twelve times). Full run below. Screenshot: `ui/faction_cards.png`.
- Not verified: the cards on a narrow phone screen (four 290 px cards fit the 1280x720 canvas the game scales from).
- Next: P4-23 pace tuning.
- For the owner: none.

## 2026-12-02: P4-19 map dressing (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Rocks and mesas**: obstacles are no longer plain boxes. Temperate rocks are clusters of faceted boulders (three shapes from noise-bent spheres, mixed sizes, small stones between) on bare rock ground; desert mesas are three stepped sandstone tiers with scree at the foot (`RockMeshes`). Both use `rock.gdshader` (the terrain's rock layer from three sides, tinted by the biome) and are one MultiMesh per kind. What blocks is still drawn over exactly the blocked rectangles. Winter forests are unchanged.
  - **Towns** (`DressingView`): power poles with wires every 26 m along the main roads, up to six cars parked by each town's houses (a third burnt-out wrecks), and yard fences round most houses (mud-brick walls in the desert). Kept off roads, houses, obstacles, bases, supply fields and water; seeded by the map id.
- Tests: new `test_map_dressing.gd` (4: every obstacle has rock or mesa over it; boulders are lumpy and sit on the ground; towns get poles, wires, cars and fences, none in a base or a house and no pole on a road; the same every time). Views keep their placements for tests (headless MultiMeshes keep no transforms). Full run below. Screenshots: `docs/screenshots/dressing/`.
- Not verified: draw-call and triangle cost on a phone (boulders are 8x5-segment meshes in three MultiMeshes).
- Next: P4-20 models pass 3 (faction architecture, animations), P4-23 pace tuning, P4-24 bigger matches.
- For the owner: none.

## 2026-12-02: P4-17 terrain pass 2 (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Ground layers**: `tools/gen_terrain_textures.py` draws six tileable layers (grass, dirt with dried cracks, jointed rock with lichen, rippled sand, snow, a gravel road with ruts). `terrain_layers.gdshader` mixes them per vertex over the biome's base (grass, sand or snow), at two scales against tiling, with rock projected from three sides so cliffs don't smear. `TerrainLayers` decides the mix: rock on slopes, dirt in hollows, in worn patches, on base pads and round supply fields, wet earth on banks, roads, and ground patches (up to four colors). `TerrainView` uses it; the old vertex-color code is gone.
  - **Roads**: a new optional map field `roads_m` (view only; the sim never reads it). `RoadPlanner` lays them along vehicle paths between opposing bases (and allies on four-start maps) and from each town to its nearest base, over the bridges; `tools/gen_roads.sh` wrote them into all 13 skirmish maps. The map preview draws them, props keep off them and the editor keeps them when saving.
  - **Water**: `water.gdshader` ripples with sun glints and is slightly see-through; winter water is still ice.
- Tests: new `test_terrain_layers.gd` (9: textures; layers follow slope, base, road and water; patches; base layer per biome; road rows load and bad ones are refused; every skirmish map has a road between its bases; the planner uses a bridge; props off roads and the editor keeps roads; water ripples but ice doesn't). `test_maps.gd`'s salt flat test now checks the patch through `TerrainLayers` (same intent: in the middle, not at the bases, lighter than the sand). Full run below. Screenshots: `docs/screenshots/terrain/`.
- Not verified: the shader's cost on a phone GPU (nine texture samples per ground pixel); diagonal roads soften over a cell or two (vertex weights on a 2 m grid).
- Next: P4-19 map dressing, P4-17b editor brush, P4-21b faction cards.
- For the owner: none.

## 2026-12-02: P4-21 interface and menu art (Claude Code, branch claude/phase-0-wrapup)
- Done (direction chosen by the agent at the owner's word, Q-11):
  - **Plates and buttons**: `tools/gen_ui_art.py` draws riveted, chamfered steel plates and beveled buttons (normal, hover, pressed, disabled) in five skins, plus icons for credits, power, rank and time. `UiTheme` slices them with `StyleBoxTexture`; `for_faction()` gives each faction its own paint and accent (America slate and pale blue, the UAE sand and gold, North Korea olive-brown and red, the EU green-grey and teal; menus olive and amber). The HUD wears the local player's skin; `apply_to_layer` can now re-skin a layer.
  - **Top bar**: `ResourceBar` with icons (credits, power with red low power, rank, time).
  - **Portraits**: the selection panel shows the selected type's Blender-rendered icon when one type is selected (`SelectionText.portrait`); the panel is capped at 460 px wide.
  - **Main menu**: on a riveted plate over a live battle (`MenuBattle`): two random factions on Salt Flats, Old Frontier or Frostwood, waves every 12 s, a slowly circling camera, its own 3D world in a SubViewport at 60% resolution, muted (`GameSounds.muted`), skipped in battery-saver mode.
  - **Loading screen**: `LoadingScreen` shows the map from above, the sides in their colors and one of 12 tips while the match builds, then fades out; a second click doesn't start a second load. `--open=loading` holds it for screenshots.
  - Fix: `GameSounds` creates the audio buses before putting players on them (the ambience fell back to Master when no bus existed yet).
- Tests: new `test_interface_art.gd` (6: every skin's plates and icons; skins per faction and re-skinning; the top bar; portraits only for one type; the loading screen's map and sides; the menu battle fights, gets reinforcements and stays silent). Full run below. Screenshots: `ui/main_menu_battle.png`, `ui/loading_screen.png`, `ui/hud_skin_kp.png`, `ui/hud_skin_us.png`.
- Not verified: the menu battle's cost on a real phone (it renders at 60% and steps at most 3 ticks a frame; battery saver turns it off).
- Next: P4-21b faction picker cards, P4-17 terrain pass 2.
- For the owner: please look at the four screenshots in `docs/screenshots/ui/` and say if the metal style or a faction's colors should change.

## 2026-12-01: P4-14 sound pass 2 (Claude Code, branch claude/phase-0-wrapup)
- Done (sounds made by the agent at the owner's word, Q-11):
  - **Weapons and explosions** rebuilt in layers in `tools/gen_sounds.py`: a sharp crack, a body and a tail that echoes off the terrain; big blasts end with debris rattling down. Each sound now has its own random stream, so adding a sound no longer changes the others (all files were regenerated once).
  - **In the game**: every battle sound plays at a slightly different pitch and level (`AudioStreamRandomizer`), far ones are muffled as well as quieter, and a compressor on the SFX bus keeps a big fight from clipping.
  - **Engine loops** (`tools/gen_sounds_world.py`, `EngineSounds`): a diesel with track clatter, rotor slap, a jet roar and a drone's four motors, on the 4 nearest moving vehicles the player can see (chosen every 6 frames; a unit keeps its player while it stays near, and each loop starts at a random point).
  - **Ambience** per biome, quietly under everything (wind and birds; gusting wind and sand; whistling cold wind). Loops are seamless by construction.
  - **Buildings and interface**: placing (thud and clanks), selling (falling whir), the placement ghost appearing (swish), a refused spot (buzz, new `PlacementController.rejected`), and a long rolling blast for superweapons.
- Tests: new `test_sound_pass2.gd` (8: files and loops; the engine per vehicle kind; the nearest moving vehicles are heard, parked and far ones aren't; hidden enemies are silent; ambience per biome; variety, muffling and the compressor; placing and selling; a refused spot). Full run below.
- Not verified: how it sounds. I checked the files by numbers only (levels, energy per band, no clicks at the loop seams); the owner should listen to a battle and say what's too loud or too quiet.
- Next: P4-21 interface art, P4-17 terrain pass 2.
- For the owner: none.

## 2026-12-01: P4-22 feedback and controls (Claude Code, branch claude/phase-0-wrapup)
- Done: Ctrl+Q selects the army on screen, Ctrl+W every unit of the selected types across the map, Ctrl+F makes the camera follow the first selected unit (panning or the unit's death ends it; `RtsCamera.follow_target`). A promotion shows a banner pointing to the Commander panel, with the announcer's line (P4-15). Top-rank veterans show bigger, brighter pips. Edge scrolling and jump-to-last-event already existed.
- Tests: `test_controls.gd` +2 (same types map-wide; the camera lets go of a unit that's gone) -> 8 passed.
- Not verified: the follow camera on touch screens (there's no touch button for it yet).
- Next: P4-14 sound pass, P4-21 interface art, P4-17 terrain.
- For the owner: none.

## 2026-12-01: P4-15 voices, P4-16 music, P4-13 superweapon spectacle, P4-18 lighting (Claude Code, branch claude/phase-0-wrapup)
- Done (voices, music and art supplied by the agent at the owner's word, Q-11):
  - **Voices**: `tools/gen_voices.py` makes 49 lines with espeak-ng (rule-based formant synthesis, no MBROLA, no AI model) through a radio filter; all our own wording. The announcer covers 13 events: base or forces under attack, unit ready, hero ready, construction finished, low power, enemy superweapon detected, incoming strike, promotion, research complete, structure lost, victory and defeat. Each faction has three select, move and attack replies in its own voice. `VoicePlayer` (Voice bus) never lets replies overlap and spaces announcements per event; urgent ones get through. `VoiceCues` connects orders, radar alerts, low power and the end of the match. The subtitle text lives in the generated `VoiceLines` (code, so it's always exported); a new setting shows the announcer's lines, with Spanish subtitles.
  - **Music**: `tools/gen_music_battle.py` composes a battle theme (E minor, 132 BPM, 58 s loop) and victory and defeat stings with gen_music's building blocks. `MusicPlayer` raises an intensity from the hits and deaths the player can see; above 6 the battle theme fades in over the main theme, and after 10 s of quiet it fades out. At the end the loops fade and the sting plays once.
  - **Superweapons**: the aim point pulses red for every player as soon as one is launched; blasts of 10 m or more add a huge fireball, a second wide ring, a smoke column that lingers 8 s and a white screen flash.
  - **Lighting**: `Lighting` presets per biome (temperate, desert, winter); main.gd builds the environment with one call.
- Tests: new `test_voice.gd` (6); `test_audio.gd` +2 (the music follows the fighting; only visible combat counts); `test_effects_pass2.gd` +2 (superweapon aim and giant blast; light per biome). Full run: 577 passed and `test_effects_pass2` didn't load because a new class was added during the run; re-run after an import: those 7 and the voice and audio tests pass (23), smoke main/menu/lan ok; `check_repo` ok. Screenshot: `features/lighting_by_biome.png`.
- Not verified: how the generated voices and music sound to a person (no listening here): the owner should listen and say what to change.
- Next: P4-22 feedback and controls, P4-14 sound pass, P4-21 interface art, P4-17 terrain.
- For the owner: listen to the voices and the battle music in a skirmish.

## 2026-12-01: P4-11 effects pass 2, P4-12 damage states (Claude Code, branch claude/phase-0-wrapup)
- Done (the owner: "ok start doing those", and decided that the agent supplies voices, music and art, Q-11):
  - Generated effect sprites (smoke puff, flame, glow, shockwave ring, scorch mark) in `game/assets/textures/fx/` from `tools/gen_textures.py` (a separate seed, so the other textures are byte-identical).
  - `FxLook` builds every particle look; `CombatEffects` uses it and gains fire, debris, sparks and dust. Effect pools are now built at construction, so they also work before the node is in the tree (the test runner).
  - New: `GroundMarks` (scorch marks, shockwave rings), `ProjectileView` (shells and missiles visible in flight, missile smoke trails), `DamageFx` (smoke and fire on hurt vehicles, aircraft and buildings, burning wrecks, strike trails, vehicle dust), `EventEffects` (what hits and deaths look like; buildings go up in four blasts and a dust cloud).
  - Voice lines generated for the next step (P4-15, not wired yet): `tools/gen_voices.py`, 49 lines in `game/assets/audio/voice/`.
- Tests: new `test_effects_pass2.gd` (5). `tools/run_tests.sh` -> 575 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok. Screenshots: `features/effects_battle_hits.png`, `features/effects_battle_wrecks.png`.
- Performance: measured on the harness's 300-unit battle, the damage checks cost about 0.13 ms a frame and projectiles under 0.01 ms. `tools/run_perf.sh` on this machine swings ±15% between runs (sim-only scenarios too) and flags the view scenarios, which were already borderline on CI since art pass 2 (CI run of 2026-12-01 00:52: view +58%, effects +86%). Update: CI's own run of this push passed the harness easily (view_300 0.246 against a baseline of 0.298, effects_50 0.264 against 0.289), so the baseline stays as it is.
- Not verified: the effects on a phone (GPU particles; the battery saver halves them).
- Next: P4-15 voices (wire the generated lines), P4-13 superweapon spectacle, P4-16 music.
- For the owner: screenshots above; Q-11 records your decision on voices, music and art.

## 2026-12-01: look-and-feel plan (Claude Code, branch claude/phase-0-wrapup)
- Done: at the owner's request, a plan for making the game feel and look like *Generals – Zero Hour* in spirit (genre feel and classic look; nothing copied, per golden rule 1): `docs/design/look-and-feel-plan.md`. It scores where the game stands, then lists 14 tasks in six stages, each with a "done when" check and a size; they are in BACKLOG.md as P4-11 to P4-24. The game already plays like the genre; the gaps are sound and spectacle (voices, music, fire and smoke, damage states, terrain, themed interface).
- Tests: docs only; `check_repo` ok.
- Not verified: nothing to run.
- Next: P4-11 (effects pass 2), the biggest visible gap an agent can close alone.
- For the owner: voices (P4-15) and music (P4-16) need recordings or tracks under an allowed license; the interface art direction (P4-21) needs your sign-off before the full pass.

## 2026-12-01: polish: short stance labels, `--open=options`, performance check (Claude Code, branch claude/phase-0-wrapup)
- Done: the Stance button read "Stance: Aggres…" (the grid fits about 8 characters a line); it now shows "Engage", "Hold" or "No fire", with the full names in its tooltip. `--open=options` opens the Options screen for screenshots. Screenshots: `features/skirmish_options.png`, `features/stance_button.png`.
- Tests: smoke_main ok; `tools/run_perf.sh` -> ok (sim +9% in the 300-unit battle and +6% in the march against the baseline, within the 20% limit; the view numbers, with their looser limit, also pass).
- Not verified: the Spanish "Hold" label ("Mantener posición") is longer than the button and gets cut.
- Next: recorded voice lines (owner), then more maps or art as the owner prefers.
- For the owner: none.

## 2026-12-01: P4-10 free-for-all fairness (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - Four computers on each four-start map, the factions rotated through the starts (4 games a map): the southern starts (3 and 4) won all 11 decided games, whichever faction played them.
  - Diagnosis: with all four on the same faction and the player numbers swapped between north and south, the south still won, so it was the position, not the player order. The cause: computers choose building spots by trying directions in a fixed order (toward the front, then south, then north). That search was mirrored east–west for fairness (P2-11b) but not north–south, so northern bases built toward the middle (and their neighbor) and southern ones toward the edge.
  - Fix: `AiPlayer._find_spot` mirrors the search for bases on the south half too. Starts on the midline (every 1v1 map but Desert Crossroads, where both bases flip alike) lay out exactly as before. After the fix, 12 games on Pine Ridge: 2 won from the north, 3 from the south, 7 ran to the 35-minute cap (four equal computers grind each other down).
  - Tools used (not in the repo): scratch scripts running `MatchConfig.skirmish_ffa` matches headless.
- Tests: `tools/run_tests.sh` -> 570 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: the other three four-start maps after the fix (the bias had the same cause there).
- Next: spoken unit acknowledgements need recorded voices (see "For the owner").
- For the owner: voice lines need voice actors or recordings under an allowed license (CC-BY, CC-BY-SA, CC0); the selection acknowledgements are `game/assets/audio/sfx/ack.wav`, `ack_2.wav` and `ack_3.wav` (`GameSounds.play_ack` picks one), so recorded lines can replace them without code changes.

## 2026-12-01: P4-01 balance recheck after the neutral-side fix (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - Faction round-robin on Riverside with stances and heroes, after the neutral-side fix: every ordered pair, 4 computer-vs-computer games each (24 per faction). America 16, North Korea 14, EU 13, UAE 5. North Korea vs EU, the old problem pair, came out 4–4. No more "no result" games (they were the bug).
  - The UAE was the outlier. Its 2026-11-30 cuts were measured while the bug wiped the map's supply sites, so half of them went back: the contracted truck costs 575 (was 600, 500 before the cut), drives 7.7 m/s (7.5; 8.2), builds in 7.8 s (8; 7), carries 315 (300; 350) and loads in 2.85 s (3; 2.5); procurement costs +45% (50%; 30%) and arrives in 40 s (45; 30). Probes, 4 games each way against each faction: with the full revert the UAE won 16 of 24 (too strong); with these numbers 13 of 24 (4/8 against the EU, 4/8 against North Korea with one draw, 5/8 against America).
  - Salvage crates show on the minimap as gold dots (view only).
- Tests: `test_procurement.gd`'s pinned numbers follow the data (45%, 40 s). Full run: `tools/run_tests.sh` -> 570 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok. Q-8 (high ground) decided under the delegation: none for now.
- Not verified: other maps (only Riverside was measured); 4 games per pair is a small sample.
- Next: free-for-all fairness on the four-start maps (running), then other maps.
- For the owner: none.

## 2026-12-01: fix: the neutral side was "defeated", wiping supply sites and towns (Claude Code, branch claude/phase-0-wrapup)
- Found while checking why UAE matches stalled with "no result": in a UAE computer's match, every supply site, house, bridge and capturable building vanished at once (149,400 credits of supply left, then none).
- Cause: the UAE computer's Emergency Procurement check (`AiStrategy._aim`) asked `ProductionSystem.price` without a player, which defaulted to 0; the Command price lookup (`CommandRules.def_of`) called `world.get_player(0)`, which creates a player record; one second later `VictorySystem` found that "player" had no buildings and defeated it, killing everything it owned: the whole neutral side. Present since faction Commands (P5-02); it skewed every balance number for the UAE since then.
- Fixed three ways: the AI passes its own player id; `CommandRules.def_of` never creates a player by asking; `VictorySystem` never defeats player 0.
- Tests: new `test_neutral_player.gd` (2: the neutral side survives the victory check even with a player 0 record; a price check creates no player). With the related tests: 31 passed; golden replays unchanged. Full run: `tools/run_tests.sh` -> 569 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Next: the faction round-robin and free-for-all checks, rerun on the fix.
- For the owner: earlier balance notes about the UAE (P4-01, P2-11c) were measured with this bug and should be read with care.

## 2026-12-01: P4-10 replay seeking (Claude Code, branch claude/phase-0-wrapup)
- Done: "+1:00" on the replay bar jumps a minute ahead (never past the end). `ReplayViewer.skip` holds playback, `advance_skip` runs 150 ticks a frame until the target and drops the skipped ticks' events (no minute of explosions at once), then playback carries on as it was. Pause does nothing while a jump runs. Spanish for "(skipping ahead…)".
- Tests: `test_replay_viewer.gd` +1 (the jump lands on exactly the state of steady playback, spread over frames, quietly, and stops at the end) -> 6 passed; smoke_menu presses +1:00 on a watched replay -> ok. Only replay code changed, so the full suite wasn't rerun.
- Not verified: jumping back (would need a rebuild from the start; not done).
- Next: North Korea–EU balance and free-for-all fairness with the new stances and heroes (P4-10).
- For the owner: none.

## 2026-12-01: P4-10 hero units (Claude Code, branch claude/phase-0-wrapup)
- Done (design delegated by the owner, recorded as Q-10; all our own designs):
  - **Four heroes**, one per faction, commander rank 3, one at a time (alive or queued; a fallen one can be trained again): America's **Pathfinder Commander** (stealthy infantry; EMP Charge, Laser Designation), North Korea's **Artillery Marshal** (spotter officer; Rocket Barrage, Rally the Troops), the UAE's **Falcon Command Vehicle** (Drone Swarm, Field Command), the EU's **Cyber Warfare Command Vehicle** (jamming field; Blackout, Cyber Intrusion). Table in docs/design/units-and-buildings.md, "Heroes".
  - **New ability kinds** (`HeroAbilities`): `emp` stops enemy vehicles and drones in an area (no moving, no firing: `SimEntity.stunned_until`, checked by MovementSystem and CombatSystem); `rally` heals the hero's side nearby at once and speeds their reloads for a while (`rallied_until`, `rally_reload`, through `InteropSystem.reload_ticks`). Both hashed only when set. `UnitDef.hero` and `requires_rank` with the training rule in `BaseCommands` and the build button's tooltip.
  - **Computers** train their hero (`AiProduction._hero`): with half its price in hand they save for the rest, and new buildings and research wait (`hero_pending`); poorer than that, the army comes first. They fire EMPs at vehicles only and rally when an enemy is within 40 m and at least three of their units would get it (`AiTactics`). Checked in computer-vs-computer matches on Riverside: heroes out around 5:00–5:30, every ability used.
  - Ability names and descriptions of every unit and building are now translatable (the extractor reads them; the grid shows `Loc.t`), with Spanish for all of them.
  - Hero models and icons from the Blender generators (beret, shoulder boards and radio whip on the infantry heroes; command vehicles with an electronics mast).
- Tests: new `test_heroes.gd` (6: one hero per faction at rank 3 from one building; rank and one-at-a-time rules; EMP stops a tank, not infantry, and wears off; rally heals a quarter, speeds reloads and wears off; a computer trains its hero, saves for it, but not when poor; a computer rallies only in a fight). `tools/run_tests.sh` -> 566 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok. Screenshot: `docs/screenshots/features/heroes.png`.
- Not verified: hero balance in human play; whether the UAE and EU should field theirs sooner (they cost 1800).
- Next: replay seeking, North Korea–EU balance, free-for-all fairness (P4-10).
- For the owner: rename or rework the heroes any time (Q-10).

## 2026-11-30: P4-10 skirmish options and salvage crates (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Options screen** (`SkirmishOptionsMenu`, "Options" beside "Watch computers", which was shortened from "Watch computer vs computer"): Superweapons on/off, Starting force (base only, or a small army of two infantry squads, an anti-tank team and two tanks: rules `start_army`), Salvage crates on/off, Game speed 75–150%. `SkirmishOptions.apply` writes them into the scenario (`superweapons`, `salvage`, extra `spawns`, `game_speed`), so replays and saves carry them; the defaults add nothing, so older scenarios play exactly as before.
  - **Superweapons off** (`SimWorld.superweapons_off`): `BaseCommands.blocker` refuses buildings with a superweapon ability; the computers don't plan one.
  - **Salvage crates** (new `SalvageSystem`, after veterancy, before victory): a destroyed vehicle (light or heavy armor) leaves a crate worth 20% of its cost; the first ground unit of any side within 3 m collects it; crates last 90 s. Drawn as small spinning boxes where the team can see them (`CratesView`); a sound when yours picks one up.
  - **Game speed** is single player only: `SimRunner.speed`, set by main.gd when there is no network session and no replay; the rules don't change.
  - The main menu's screen openers share one `_open` helper (it was going past 400 lines); the 2v2/FFA row labels moved to `MenuSides.team_row`.
  - Hero models (art only for the next step): `us_hero`, `kp_hero` (one figure with a beret, shoulder boards and a radio whip) and `ae_hero`, `eu_hero` (command vehicles with an electronics mast and whips), from the Blender generators.
- Tests: new `test_skirmish_options.gd` (8: defaults change nothing; superweapons off for players and computers; a starting army on each side; game speed; options cycle; salvage dropped, collected and paid; crates expire and need the option; the screen's labels). smoke_menu: the Options screen opens and its Superweapons row toggles. `tools/run_tests.sh` -> 560 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: options in LAN/online games (the LAN menu doesn't apply them yet). Update 2026-12-01: the host's options now go into the LAN/online scenario too (`LanMenu.start_match`; game speed stays single player); smoke_lan ok.
- Next: hero units (P4-10).
- For the owner: none.

## 2026-11-30: P4-10 unit stances (Claude Code, branch claude/phase-0-wrapup)
- Done (the owner: "finish the missing features ... you decide what's best for the game"):
  - **Stances** (new `Stances`, `SimEntity.stance`, command `SET_STANCE`): **Aggressive** is the default. An idle ground unit goes after the nearest enemy unit its team can see within its longest range + 10 m, gives up 30 m from where it stood (or when the enemy dies or is lost from sight), then returns to its spot; structures aren't chased. **Hold ground** never moves on its own (every unit's behavior until now). **Hold fire** picks no targets of its own but fights under attack, attack-move, guard, patrol and fire-at orders. Aircraft, drones, workers and garrisoned units never chase. Any player order ends a unit's own chase.
  - The command grid's Hold slot is now a Stance button that shows the selection's stance and cycles it; Hold stays on H and in the long-press menu.
  - Golden replays regenerated: idle units now react, so the recorded matches play out differently (intended rule change). The determinism hash was updated with them.
  - `test_base_economy`'s sandbox test now puts both sandbox armies on hold ground first: they start 68 m apart, and with stances they go after the passing trucks; the test is about income.
- Tests: new `test_stances.gd` (7: chase and return, hold ground, the leash, hold fire with an attack order, an order ends the chase, default stance hashes as before, buildings take none). Full run: 551 passed, 1 failed (the sandbox economy test, then fixed and passing with `test_stances`); smoke main/menu/lan ok; `check_repo` ok.
- Not verified: how often the leash pulls units out of position in long human games; tune ALERT_MARGIN/LEASH from play.
- Next: skirmish options, hero units, salvage crates (P4-10).
- For the owner: none.

## 2026-11-30: P4-09 skirmish gaps: minimap orders, Brutal, free-for-all, replay viewer (Claude Code, branch claude/phase-0-wrapup)
- Done (the owner asked what is still missing and to start on it; skirmish is the focus):
  - **Minimap orders:** right-click the minimap with units selected to move them there (attack-move when armed, Shift queues); with only buildings selected it sets their rally point (`Minimap.order_requested`, `SmartOrder.at_point`).
  - **Brutal difficulty:** Hard, thinking twice as often, 3 more trucks, attacks 45 s sooner in smaller waves, and +20% income from every source (new `SimPlayer.income_percent`, computer players only; hashed only when not 100, so golden replays are unchanged). The menu says "Brutal (cheats: +20% income)", as `ai-opponent.md` planned.
  - **Free-for-all:** the Mode button's third choice on the four-start maps: you against three computers, each its own team; the last one with buildings wins (`MatchConfig.skirmish_ffa`). The 2v2 row's buttons pick enemies 2 and 3. `--mode=ffa` for screenshots and watching.
  - **Replay viewer:** main menu → Replays lists `user://replays/` newest first (pause menu "Save replay" or F9 make them). Picking one rebuilds the match and feeds every recorded command, the computers' too, as a spectator (`SimRunner.spectator`: no batches, no orders, stops at the last tick). No fog on the view or the minimap; a bar shows the time, Pause/Resume and 1x/2x/4x/8x (`SimRunner.speed`). Recorded state hashes are checked on the way, so a replay from another version says when it stops matching. A replay never unlocks Gauntlet or Operations progress. `--replay=<file>` and `--open=replays` for screenshots.
  - Spanish for every new text; docs: controls-and-ui, maps-and-modes, ai-opponent, mechanics, 08-testing-and-qa; screenshots in `docs/screenshots/features/` (menu_free_for_all, replays_list, replay_watching).
  - New backlog row **P4-10** with the staples still missing (stances, salvage crates, hero units, skirmish options, replay seeking, FFA fairness, spoken acknowledgements).
- Tests: new `test_brutal.gd` (4), `test_skirmish_ffa.gd` (3: four teams all enemies; last one standing wins; four computers all build), `test_replay_viewer.gd` (5: plays back to the same state hash and stops at the end without the computers thinking again; a spectator's orders are dropped; a changed checkpoint and content are reported; speed and clock; listing newest first, skipping non-replays). smoke_main: a minimap right-click sends a move. smoke_menu: the mode button goes 1v1 → 2v2 → free-for-all → 1v1; a replay saved from the pause menu is listed under Replays and plays as a spectator with no fog. `tools/run_tests.sh` -> 545 tests, 0 failed, smoke main/menu/lan ok; golden replays and determinism hash unchanged; `check_repo` ok.
- Not verified: on a phone (the replay bar's buttons are touch-sized, 88×44); a long replay (an hour) loads its whole command list at once, fine for the sizes seen so far.
- Next: P4-10 (unit stances first: the most-used of the missing controls), then the KP–EU balance (P4-01).
- For the owner: Brutal is +20% income as the design doc planned; say if you want it fairer (no bonus) or harder. A hero unit per faction needs your design call.

## 2026-11-30: art pass 2: textures, baked shading, better shapes (Claude Code, branch claude/phase-0-wrapup)
- Done (the owner called the art terrible and asked for much better 3D art, from Blender where possible; still original, see Q-9 and golden rule 1):
  - **Textures** (new `tools/gen_textures.py`):
    - nine tileable 512 px images in `game/assets/textures/`: four faction camouflages, metal, rubber, concrete, roof gravel and terrain ground
    - generated from filtered noise with a fixed seed, with manifest rows and credits
  - **Finishing pass for every model** (new `blender/sf_finish.py`): bevels on every sizeable part, and ambient occlusion baked by Cycles times a darkening toward the ground, exported as the models' vertex colors.
  - **In the game** (new `ModelLook`): the shared textures go on by material name (camouflage on vehicles and infantry, painted concrete on buildings, metal and rubber), triplanar, times the baked shading. Metalness is capped (no sky reflections). Textures are shared, not embedded, so the models stay small.
  - **Shapes redone:**
    - tanks: a low hull with sloped sides and glacis, and a big wedge-fronted turret, via a new `loft` helper
    - infantry: tapered legs and torso, boots, plate carrier, pouches, pack, helmet with brim and goggles, gloves, a detailed rifle
    - drones: a shaped quadcopter, and a fixed-wing with V-tail and pusher prop
    - bunkers, trenches, air-defense sites and tank obstacles: new `blender/sf_structures.py`
  - **Icons**: the same textures and baked shading, key/fill/rim lights, tighter framing.
  - **Terrain**: the generated ground texture is multiplied over the biome colors.
  - All 145 models and icons rebuilt. Budgets hold (tanks ~2,400 triangles, squads ~3,000; the swarm drone was cut to 344).
- Tests: new `test_model_look.gd` (4 tests: camouflage on vehicles with shading on; light painted concrete on buildings; team color left for TeamColors, which still tints it; a mod's model without baked shading left alone). `tools/run_tests.sh` -> 533 tests, 0 failed, smoke main/menu/lan ok; golden replays and determinism hash unchanged; `check_repo` ok.
- Not verified: on a phone (triplanar textures cost a little more per pixel than plain colors; to check against the Mobile renderer's budget).
- Next: hand-made final art can replace any model; the generators are a much better stand-in now. Possible next steps: decals (unit numbers, insignia of our own), building variety per faction, and normal maps.
- For the owner: screenshots in `docs/screenshots/art/`; say which parts still look worst and I'll do those next.

## 2026-11-30: art pass 2: helicopters and jets, spinning rotors (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - All 14 aircraft had used the drone generator, so helicopters looked like quadcopters. New original generators in `blender/sf_aircraft.py`:
    - `heli`: attack, transport and tiltrotor; fuselage, cockpit glass, tail boom and fin, main and tail rotors, skids; stub wings and pods on attack models.
    - `jet`: swept wings with team-colored tops, twin fins, intakes, nozzles, canopy; a stealth variant and an unmanned wingman.
  - The aircraft specs in `blender/specs/placeholders.json` now use these archetypes; the 14 models and icons were rebuilt.
  - **Rotors spin in the game**: a small `RotorSpinner` node (`game/src/view/rotor_spinner.gd`), attached by `UnitView` when a model has `rotor_*` hubs. The generator puts each hub's pivot at its center.
- Tests: new `test_rotor_spinner.gd` (3 tests, on the real helicopter model): a main and a tail rotor are found; they turn in place without moving; tanks have none. `tools/run_tests.sh` -> 529 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: on a phone.
- Next: infantry, drones and the special building styles (bunker, trench, SAM, obstacles); textures.
- For the owner: none.

## 2026-11-30: art pass on the generated models (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - The owner asked for sprites and graphics the same as the classic game. Copying its art isn't allowed (golden rule 1), so the Blender generators were reworked toward the same kind of look, from generic real-world vehicle and building anatomy (details in the art pass section of `docs/04-art-pipeline.md`):
    - All 15 **tracked vehicles** (new `blender/sf_vehicles.py`): sloped hulls, road wheels, skirts, mantlets, cupolas, smoke dischargers, stowage, barrels with fume extractors; team color on turret sides and roofs.
    - All **wheeled vehicles**: sloped cabs with windshields, grilles, lights, mirrors, hubs and fenders.
    - All 43 **block buildings**: chamfered walls, pillars, windows, awnings, parapet roofs with clutter, team-colored roof panels.
  - In all, 106 models and their build icons were rebuilt with `tools/build_assets.sh`, and the manifest rows were refreshed. Every model stays well within the mobile triangle budgets.
  - Part names and pivots are unchanged, so no game code changed.
  - Before/after sheets and an in-game base screenshot are in `docs/screenshots/art/`.
- Tests: `tools/run_tests.sh` -> 526 tests, 0 failed, smoke main/menu/lan ok; golden replays and determinism hash unchanged; `check_repo` ok.
- Not verified: how the models look on a phone screen.
- Next: infantry, aircraft and drones, the special building styles, then textures (camouflage, panel lines, baked ambient occlusion).
- For the owner: this is still procedural placeholder art, only richer; hand-made final art (P2-13, P2-14) remains open.

## 2026-11-30: P4-09 training mission; reach areas on the map (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Training**, the first entry in Operations: one mission, First Command (America, on the sandbox map). It walks a new player through:
    1. Moving the tanks into a marked area.
    2. Building a microreactor.
    3. Building a barracks.
    4. Training three rifle squads.
    5. Attack-moving the army on an outpost.
  - Each step's message explains the controls for mouse and touch, and the last one points to waypoints, fire at the ground and the alert key. The enemy has no computer player; the outpost only shoots back. Its name and summary are in Spanish; mission texts stay in English, like the other operations.
  - New objective kind **build** (`def`, `count`): the mission's side has that many units, or finished buildings, of a type. Unfinished buildings don't count.
  - **Reach areas are now drawn**: open "reach" objectives show a gold border on the ground (`MissionMarkers`, rebuilt only when the set of open areas changes) and on the minimap. This helps the existing operations' reach objectives too.
  - `test_operations`' First Light test now looks Clear Sky up by id, as Training comes first.
- Tests:
  - `test_missions.gd` gained 2 tests: build objectives count only finished things of our side; the training mission plays through (the area is marked, then unmarked once reached; power, barracks and squads complete their objectives; destroying the outpost wins).
  - `test_operations` checks the training scenario like every other (spawns fit, objectives point at something). `smoke_menu` checks Training's Play button.
  - `tools/run_tests.sh` -> 526 tests, 0 failed, smoke main/menu/lan ok; golden replays and determinism hash unchanged; `check_repo` ok.
- Not verified: a person playing the training from start to end on a phone.
- Next: a playtest of the training by someone new to the genre.
- For the owner: the training texts are a first draft; reword them freely (`game/data/scenarios/op_training_1.json`).

## 2026-11-30: P4-01 round-robin after the UAE pass; EU price trim (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - Round-robin after the UAE change (every ordered pair, 2 games each, seed 1200; wins out of 12):
    - Riverside: America 7, UAE 6, North Korea 6, EU 4 (1 draw).
    - Frostwood: America 6, UAE 5, North Korea 7, EU 4 (2 draws).
    - Before the UAE pass, the UAE had won 34 of 36 on Riverside.
  - The EU was now the weakest. Its tank cost 1,150 for 1,100 hp against America's 1,000 for 1,200 hp with the same gun. The EU tank now costs 1,050 and the rifle squad 260 (was 275), partly undoing two price nerfs from when the EU was winning.
  - The EU's matchups after the change (2 games each way per opponent):
    - Riverside 6–6, Frostwood 4–7 with 1 draw: 43% of decided games, was 33%.
    - Still behind North Korea (2–6 over both maps), ahead of America (6–2).
- Tests: `tools/run_tests.sh` -> 524 tests, 0 failed, smoke main/menu/lan ok; golden replays and determinism hash unchanged; `check_repo` ok.
- Not verified: other maps; more seeds would narrow the error bars (2 games a pairing is a coarse check).
- Next: North Korea against the EU on more maps (it also led on Old Frontier, 12 of 15 decided games, P4-01).
- For the owner: none.

## 2026-11-30: P4-09 select the army; Fire here on touch (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Select the army**: Ctrl+A (Shift+Ctrl+A adds to the selection) or the touch bar's new "Army" button selects every armed unit you have that can move and isn't inside a building. Builders and trucks stay out. The logic is `ControlGroups.army_ids`, which keeps `selection_controller.gd` small.
  - The touch long-press menu offers **"Fire here"** when the selection has area weapons (fire at the ground, above).
  - The radial menu's labels are now translatable: the extractor reads `out.append([...])`, and they are in Spanish.
- Tests: `test_controls.gd` gained a test (combat units only: no trucks, engineers, enemies or buildings); `smoke_main` presses the Army button and checks it selects the combat units. `tools/run_tests.sh` -> 524 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: on a touch device.
- Next: the round-robin on Riverside and Frostwood after the UAE pass (running).
- For the owner: none.

## 2026-11-30: P4-01 UAE balance: its trucks earned far more (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - The UAE won 34 of 36 games in the 2026-11-29 Riverside round-robin, mostly by minute 7–9. That was too early for procurement or the sovereign fund to matter.
  - The cause was its **contracted truck**: 350 per load (others 300), 2.5 s to load (others 3 s), 820 cm/s (others 600–700), and 500 credits (others 600). That is roughly 35–45% more income per truck.
  - The truck is now like the others (300 per load, 3 s, 600 credits, 8 s to build), but still a little faster (750 cm/s).
  - Also brought in line:
    - The UAE tank's autoloader reloads in 2.9 s instead of 2.6 s, the same rate of fire as America's tank; it keeps its speed edge.
    - Procurement costs +50% instead of +30% and arrives in 45 s instead of 30 s, so it stays an extra line and not a cheap second factory.
  - Tried and rolled back: rifles 14 → 13 damage and the fund 3% → 2%. Both made no difference in short games; the rifle cut overcorrected along with the truck change.
  - Riverside, seed 1200, 3 games each way against every faction:
    - Truck change with the rifle cut: 6 wins, 9 losses, 3 draws.
    - Final numbers: **7 wins, 9 losses, 2 draws** (EU 3–2–1, North Korea 2–4, America 2–3–1).
  - Docs updated (`economy.md`, `factions.md`, `units-and-buildings.md`).
- Tests:
  - `test_procurement.gd` now reads the office's premium and delivery time from its data in the mechanics tests (price charged, no early arrival, the rush halves the wait); the data test pins the new 50% and 45 s.
  - `tools/run_tests.sh` -> 523 tests, 0 failed, smoke main/menu/lan ok; golden replays and determinism hash unchanged (they don't use the UAE); `check_repo` ok.
- Not verified: other maps; matchups that don't involve the UAE weren't re-run.
- Next: re-run the full round-robin on several maps (P4-01).
- For the owner: none.

## 2026-11-30: P4-09 fire at the ground (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Force-fire on the ground**, a genre staple. Ctrl+right-click a point, or press the new "Fire at" button (it shares the jammers' slot in the command grid) and tap or click.
  - Selected units and defenses with area weapons (splash, against ground targets) then shell that point until another order, even into the fog. Out of range, they drive closer; if the point is too close for every such weapon, they wait. Their other weapons keep picking targets. Splash still hurts only enemies.
  - In the sim:
    - A new `ATTACK_GROUND` command and order (`GroundFire`). Shells are unguided and land on the point. Jets, drones and drone attacks are excluded.
    - `CombatSystem` hands such weapons to `GroundFire.handle`; `OrderSystem` moves the units.
    - A non-queued attack-ground drops a waypoint route.
  - Golden replays and the determinism hash are unchanged: nothing in them uses the new command.
- Tests: new `test_ground_fire.gd` (7 tests): a howitzer shells an empty point until stopped; hidden enemies at the point are hit; out of range it drives closer and fires only in range; units without area weapons ignore it; friendly units at the point are spared; the command round-trips; it is deterministic. `tools/run_tests.sh` -> 523 tests, 0 failed, smoke main/menu/lan ok; golden replays and determinism hash unchanged; `check_repo` ok.
- Not verified: the "Fire at" flow on a touch device.
- Next: the computer players don't use ground fire yet (they don't need it: they attack what they see).
  - Also: this session's screenshots went into `docs/screenshots/` (radar alerts, queued waypoints, the Command units, and the main menu with the map preview), listed in its README.
- For the owner: none.

## 2026-11-30: P5-02c Command balance with AI matches (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - Played each of the eight Commands against its own faction's standard Command on Riverside: 2 matches from the west, 2 from the east, with `tests/tools/ai_matches.gd ... vs=kp,kp cmd=kp_artillery_corps,` (or `cmd=,<id>` for the east).
  - Results, Command's wins–losses:
    - Shock Armor 2–2, Bastion 2–2, Precision Strike 1–1, Swarm 1–1 (west only).
    - Air Cavalry 2–0 and Desert Lightning 1–0 with 1 draw (west only).
    - Artillery Corps 0–4, Rapid Reaction 0–3 with 1 draw.
  - In these seeds the east side won most KP and EU mirror matches, so only the two that lost from both sides were changed.
  - New `ai_mix` in Command files: weight changes to a computer player's unit mix, so it leans to its Command's strengths. `CommandRules.ai_mix` merges it with the Command's own units; AiProduction applies it (never below 0).
    - Artillery Corps: +1 howitzer, +1 rocket artillery, −1 tank, Long-Range Gun weight 2. Its AI had never built that gun: expensive, low-weight units stay at the back of the AI's buying order.
    - Rapid Reaction: +2 attack helicopters, +1 transport helicopter, −1 tank.
  - Artillery Corps' tank surcharge eased from +20% to +10%, then removed (description, Spanish and the factions table updated).
  - After the change: Rapid Reaction 3–1, Artillery Corps 1–3. Artillery Corps' tank surcharge was then removed altogether (its trade-off is now only "no strike jets"): 2–2 (1–1 from each side), building 3–4 Long-Range Guns over 2 matches.
- Tests: `test_commands.gd` checks Artillery Corps' AI leans to guns and away from tanks. `tools/run_tests.sh` -> 516 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: other maps, more seeds, human play.
- Next: more seeds and maps for the Commands (P5-02c stays open).
- For the owner: none.

## 2026-11-30: P4-09 map preview in the skirmish menu (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - The skirmish menu shows **a preview of the chosen map** beside its buttons. It draws ground shaded by height in the biome's colors, water, obstacles, bridges, houses, supply sites (gold), capturable buildings (white), and the numbered start positions in their players' colors.
  - `MapPreview` draws from the map data alone (no match is built) and caches the ground picture per map.
  - The side buttons' helpers moved to `MenuSides`, keeping `main_menu.gd` under 400 lines.
- Tests: new `test_map_preview.gd` (2 tests): Riverside's river shows as water; every skirmish map gets a preview. `smoke_menu` checks the preview shows the chosen map after the map button changes it. `tools/run_tests.sh` -> 516 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: the menu with the preview at phone sizes (the menu scrolls if it doesn't fit).
- Next: Command balance (below).
- For the owner: none.

## 2026-11-30: P4-09 strong/weak hints in build tooltips (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - A unit's build tooltip now ends with **"Strong against: …. Weak to: …."**, as the genre's build menus do.
  - The line is worked out from the damage table (`UnitHints`, UI only), so it stays true when numbers change. "Strong against" lists the armor classes one of its weapons can reach at 100% effect or more. "Weak to" lists the damage types that hit its own armor class that hard, worst first.
  - The 15 new texts are in Spanish.
- Tests: new `test_unit_hints.gd` (5 tests): a tank beats vehicles and fears anti-tank weapons; riflemen beat infantry and fear thermobaric weapons most; air defense beats aircraft; every armed unit has a strength and every unit a line; an unarmed truck lists only threats. `tools/run_tests.sh` -> 514 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: how the longer tooltip reads on a small phone screen.
- Next: balance checks of the Commands against the standard ones (AI matches with `cmd=`).
- For the owner: none.

## 2026-11-30: P5-02 Commands in LAN and online games; P4-09 unit-ready cue (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Commands in network games**: the host's two Command choices from the main menu ("You" and the other side) now go into LAN and online matches.
    - 1v1: player 1 gets the host's Command, player 2 the other.
    - 2v2: both players of each team share their side's Command.
    - The whole scenario already travels to every machine, so nothing changed in the protocol.
  - **Unit ready**: a short two-pip cue (a new generated sound, `unit_ready.wav`) plays when one of your units leaves a factory, at most every 1.2 s. "Build complete" already played for buildings.
  - The README and the store text (`docs/store/listing.md`, F-Droid metadata regenerated) now mention the Commands; the README also lists waypoints, radar alerts and the score screen.
- Tests:
  - `test_commands.gd` gained a test (12 in all): LAN 1v1 and 2v2 matches carry the host's Commands to the right players; a LAN game without Commands is unchanged.
  - `test_audio.gd` gained a test: our produced units play the cue, an enemy's don't, and two at once play it once.
  - `tools/run_tests.sh` -> 509 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok (318 assets).
- Not verified: a real LAN or online match with Commands on two devices (the smoke LAN test runs without Commands).
- Next: balance passes on the Commands and their units with AI matches (P4-01); owner items in QUESTIONS.md.
- For the owner: none.

## 2026-11-30: P5-02b a unit of its own for each Command (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - Each of the eight faction Commands now has **a unit no one else can build**, the genre's sub-faction signature, with original names and designs:
    - Air Cavalry: Heavy Gunship.
    - Precision Strike: Precision Missile Launcher.
    - Swarm Command: Swarm Hunter Team.
    - Desert Lightning: Dune Hunter.
    - Artillery Corps: Long-Range Gun.
    - Shock Armor: Assault Tank.
    - Rapid Reaction: Wheeled Gun Carrier.
    - Bastion: Mortar Carrier.
  - Table with roles and numbers: `docs/design/factions.md`.
  - Data: 8 units and 6 new weapons (the Assault Tank and Heavy Gunship reuse existing guns and missiles), each added to its factory's list.
  - `CommandDef.units` names a Command's units, each with a weight that computer players with that Command add to their unit mix. `CommandRules.allowed` refuses them to every other Command, including the standard one, so the HUD hides them and production refuses them.
  - The loader checks each such unit belongs to one Command, is of its faction, and is built somewhere.
  - Each Command's description (and its Spanish translation) now ends with a sentence about its unit.
  - Placeholder models and icons were built with `tools/build_assets.sh` from new specs in `blender/specs/placeholders.json` (manifest rows added).
  - `tests/tools/ai_matches.gd` takes `cmd=<c1>,<c2>` to give the two computer players Commands.
- Tests:
  - `test_commands.gd` gained 3 tests (11 in all): every Command has exactly one unit of its own, of its faction, belonging to no other Command and with an AI weight; only Air Cavalry can queue the Heavy Gunship (the standard Command is refused and not charged); the AI mix gains the Command's unit.
  - AI matches on Riverside, 2 each: with `cmd=us_air_cavalry,kp_shock_armor` the AIs built 3 Heavy Gunships and 2 Assault Tanks (America won both). With `cmd=ae_desert_lightning,eu_bastion` they built 4 Dune Hunters and 2 Mortar Carriers; both matches were draws at the 30-minute limit (Bastion digs in).
  - `tools/run_tests.sh` -> 507 tests, 0 failed, smoke main/menu/lan ok; golden replays and determinism hash unchanged; `check_repo` ok (317 assets). Screenshot of the eight units.
- Not verified: balance of the eight units (first-pass numbers).
- Next: Commands in LAN and online games (the lobby has no Command choice yet).
- For the owner: the eight units' names and roles are in `docs/design/factions.md`; rename or retune freely.

## 2026-11-30: P4-09 queued waypoint orders (Claude Code, branch claude/phase-0-wrapup)
- Done (P4-09 is now complete: score screen, radar alerts and waypoints):
  - **Queued orders**: hold Shift with a right-click move or attack, or with an attack-move click, and the order joins the end of each selected unit's route instead of replacing it. On touch, the touch bar's new **Queue** toggle does the same.
  - In the sim (`Waypoints`, `game/src/sim/waypoints.gd`): each unit keeps up to 16 queued steps (move, attack-move or attack). When its current order ends (it arrives, or its target dies or is lost) the next step starts the same tick. Units that are idle when the order is given start it at once. An attack on a target that died or went out of sight is skipped. Any order given without Shift drops the route.
  - A group keeps its layout from step to step: each unit's slot is laid out from where its route ends, with the same rules as a normal group move. `WorldCommands.slot_offsets` is that rule, split out of `move()` with identical math (golden replays and the determinism hash are unchanged).
  - `SimCommand.queued` is written to replays and the network only when set, and a unit's route is hashed only when it has one, so older replays read, replay and hash as before.
  - **Route lines**: the selected units' routes show on the ground as green (move) and red (attack) ribbons with a diamond at each step (`WaypointLines`, view only).
  - The right-click order moved from `SelectionController` to `SmartOrder` to keep the controller under 400 lines.
  - "Queue" and its tooltip are in Spanish.
- Tests:
  - New `test_waypoints.gd` (13 tests): a queued move waits, then runs; an idle unit starts at once; stop or a new move drops the route; a queued attack follows the move and destroys its target; an attack on a dead target is skipped; a group keeps its layout; a queued attack-move runs and ends; the 16-step limit; another player can't queue for your units; `queued` round-trips through JSON and is absent when unset; routes are deterministic and change the state hash; the view draws only selected units' routes.
  - `tools/run_tests.sh` -> 504 tests, 0 failed, smoke main/menu/lan ok; golden replays and determinism hash unchanged; `check_repo` ok. Screenshot: three tanks with a move, a queued move and a queued attack-move.
- Not verified: the Queue toggle on a touch device. Queued units pop their next step one by one, so a mixed group spreads out after its first leg (no shared pace beyond the first order).
- Next: unique units per Command (the genre's sub-faction signature), then Commands in LAN and online games.
- For the owner: none.

## 2026-11-30: P4-09 radar alerts (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Radar alerts**: when the local player's units or buildings are hit or destroyed, the minimap pings the spot with a widening red ring for 4 s and the "under attack" sound plays.
  - Hits within 40 m and 6 s of an earlier alert join it, so one fight raises one alert and one sound, not dozens.
  - **Backspace**, or the touch bar's new **Alert** button (shown for 15 s after an attack), jumps the camera to the newest alert; pressing again goes back through older ones (up to 6 kept).
  - `RadarAlerts` (`game/src/ui/radar_alerts.gd`) is UI only: it compares health every 250 ms and reads the sim's "died" events for units killed in one hit.
  - The string extractor now reads touch-bar buttons made with `_make(`, which picked up five untranslated texts (Clear, Box, Deselect all and two tooltips); all are in Spanish now.
- Tests:
  - New `test_radar_alerts.gd` (4 tests): a hit raises one alert, nearby hits merge, a death raises one, the jump goes newest-first and then cycles back.
  - `tools/run_tests.sh` -> all tests passed (491), smoke main/menu/lan ok; golden replays and determinism hash unchanged; `check_repo` ok. Screenshot shows the Alert button and a ping on the minimap.
- Not verified: the alert sound and jump on a touch device.
- Next: queued waypoint orders with Shift (the last P4-09 item; a sim change with an order queue per unit).
- For the owner: none.

## 2026-11-30: P5-02 faction Commands; P4-09 score screen (Claude Code, branch claude/phase-0-wrapup)
- Done (the owner asked to finish the game and decide what makes it play like the genre's classic; recorded as Q-9, with golden rule 1 kept: genre mechanics, original content):
  - **Faction Commands**, the genre's sub-faction mechanic. Each faction has its standard Command and two more (8 in all, `game/data/commands/`, see `docs/design/factions.md`).
  - A Command grants upgrades from the start (new granted upgrades, one each), changes prices (`cost_percent`) and rules units or buildings out (`banned`).
  - `CommandRules` is the one place every price and "may they build this" check goes through: building placement, production, refunds, the HUD's menus and the AI. Ruled-out items are hidden in the HUD and skipped by the AI's mix and build order.
  - `SimPlayer.command` is hashed only when set, so golden replays are unchanged.
  - The skirmish menu's faction buttons now cycle each faction's Commands ("You: America · Air Cavalry Command", with the description as a tooltip). Six of the seven Gauntlet commanders lead a Command that fits their style.
  - The menu's developer options moved to `MenuDevArgs` (keeping `main_menu.gd` under 400 lines), with new `--command=` and `--enemy-command=`.
  - **Score screen**: the end of a match shows a table per player: units built, lost and destroyed, buildings built and lost, credits earned, powers used. `MatchStats` counts from the sim's events (UI only).
  - Command and score texts are extractable and in Spanish (the extractor now reads Command files).
- Tests:
  - New `test_commands.gd` (8 tests): two Commands per faction; prices change only for that player and are what production charges; ruled-out units and buildings are refused; upgrades apply to units built later; another faction's Command is ignored; two AIs with Commands never order a ruled-out unit; Commands change the state hash and stay deterministic.
  - New `test_match_stats.gd` (3 tests).
  - `test_gauntlet` checks the commanders' Commands reach the match. `test_upgrades`' count went from 18 to 26 for the 8 new upgrades. `smoke_menu` cycles all twelve faction choices.
  - `tools/run_tests.sh` -> 487 tests, 0 failed, smoke main/menu/lan ok; golden replays and determinism hash unchanged; `check_repo` ok.
- Not verified: Command balance (first-pass numbers); the score screen at the end of a real match (screenshot next). LAN and online games still use standard Commands.
- Next: radar alerts and queued waypoints (P4-09), then unique units per Command.
- For the owner: the eight Commands and their numbers are in `docs/design/factions.md`; rename or retune any of them freely.

## 2026-11-29: P3-23b Mill River, a fourth 2v2 map (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - Mill River (2v2), `mill_river`: temperate, 384 m, mirrored across x = 192. Two allied bases a side with a pine forest between each pair.
  - A river runs down the middle line, crossed only by three bridges (north, center and south), each blowable and repairable. A mill village of garrisonable houses and a cell tower stand at each end of the center bridge.
  - The river is four channels with gaps under the bridges, as on Riverside. Heights come from `tools/make_heightmap.py` (0.3 to 3.1 m; the steepest step is exactly the 1 m limit).
  - There are now 13 skirmish maps (9 1v1, 4 2v2). The README, store listing and F-Droid text say so, and the map name has a Spanish translation.
- Tests: `test_maps` now checks Mill River is offered and, like Riverside, can be crossed only on its bridges, each at least 10 m of open deck. The existing mirror and reachability tests cover it, and `test_skirmish_2v2` checks every start gets its base. Two computer 2v2 games (America's team against North Korea's) ended in 15 and 10 minutes, so the AI crosses the bridges. `tools/run_tests.sh` -> 476 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: played by a person.
- Next: more 2v2 maps if wanted; otherwise the owner's items (Q-2, Q-4, Q-5, Q-7, Q-8, the name check, art, device checks).
- For the owner: none.

## 2026-11-29: P3-23b "Ally: attack here" (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - In a 2v2 with a computer teammate, the power bar has "Ally: attack here". It arms the next tap or click, which sends a new command, `ALLY_CALL`, with the point. The command records the point on the calling player (`SimPlayer.ally_call_*`, hashed only once used).
  - The computer ally answers each call once, defending its own base first: it attacks the enemy nearest the point (`AiArmy.answer_call`). The caller sees "Your ally is on the way."
  - The AI's target picking moved from `AiPlayer` to `AiArmy.pick_target` with exactly the same random draws: the determinism-check hash and the golden replays are unchanged. Spanish texts added.
- Tests: new `test_ally_call.gd` (3 tests): in a 2v2, a call at an enemy HQ makes the ally target an enemy within 30 m of it and send its army there, while an enemy computer ignores the call; a call is answered once; a game with a call is deterministic. A screenshot of a 2v2 match shows the button. `tools/run_tests.sh` -> 476 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: by a person in a real match. In LAN 2v2 the call goes through lockstep like any command, so every machine's computer ally answers it alike, but this was not run over a network.
- Next: a fourth 2v2 map (the last P3-23b item).
- For the owner: none.

## 2026-11-29: P3-23b pick the ally's and second enemy's factions in 2v2 (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - In 2v2 mode the main menu shows "Ally" and "Enemy 2" buttons, which cycle the computer ally's and the second enemy's factions. Each plays its own faction's computer preset. Left alone, they follow yours and the first enemy's, as before (`MatchConfig.skirmish_2v2` takes `ally` and `enemy2`).
  - The main menu now scrolls when the window is too short (the 2v2 row makes it just fit 720p). A `_share_row` helper replaced six copies of the same sizing loop, which keeps `main_menu.gd` under 400 lines.
  - `--mode=2v2` opens the menu in 2v2 mode (for screenshots). Spanish texts added.
- Tests: `test_skirmish_2v2::test_the_ally_and_the_second_enemy_can_be_other_factions` (seats are you, enemy, ally, enemy 2; each base is its own faction's; the defaults are unchanged). `smoke_menu` checks the Ally button appears in 2v2, changes the faction, and hides in 1v1. Screenshots of both menus at 720p. `tools/run_tests.sh` -> 473 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: the menu's scrolling on a phone.
- Next: "Ally: attack here", a call the computer ally answers (the last P3-23b item besides more 2v2 maps).
- For the owner: none.

## 2026-11-29: P4-01 Riverside round-robin: the UAE wins 94% (Claude Code, branch claude/phase-0-wrapup)
- Done: measured, no numbers changed.
  - The Riverside round-robin (every ordered pair, 6 games each, seed 1200) had the UAE winning 34 of 36: 0-12 for the EU, 0-12 for North Korea, 2-10 for America against it. The others are closer to each other: America 17-19, North Korea 12-24, the EU 9-27.
  - Two causes ruled out:
    - The AI's new transport helicopters: UAE-EU was still 12-0 with them taken out of every mix.
    - Factory count alone: a second vehicle factory for the other AIs only moved UAE-EU and UAE-North Korea to 11-1. I reverted that.
  - In two UAE-EU games with `stats`, the UAE built 116 units to 94, and 42 vehicles to 19. Its procurement office works as a second vehicle line (30% premium, flown in), and the sovereign fund adds income.
  - Candidate levers for a playtest are listed in P4-01.
- Tests: none changed. The AI presets are back as committed.
- Not verified: other maps. 6 games per pair is a small sample, but 34 of 36 is far outside noise.
- Next: a playtest of the UAE's procurement premium and fund rate, or an owner call on them.
- For the owner: the UAE is far ahead in AI-vs-AI play. Before balancing by numbers, decide whether its procurement (a second production line at a premium) should be throttled. P4-01 lists the levers.

## 2026-11-29: P4-02 faster separation; P3-24 F-Droid metadata (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - Separation, still the most expensive system, does less per unit with exactly the same results: neighbor buckets are looked up once per bucket, a unit's position and size are read once into locals, the square root is skipped when only the boxes' corners touch, and pushed units are listed with a flag (`SimEntity.sep_listed`, not hashed) instead of a dictionary write per pair.
  - A first try used a per-tick stamp instead of the flag. An isolated benchmark caught it, because its checksum changed: the step ran several times at the same tick and the stamp never cleared. The flag is cleared when the push is applied, so it doesn't depend on ticks.
  - F-Droid store text (`fastlane/metadata/android/en-US/`: title, short and full description, changelog 1) is generated from `docs/store/listing.md` by `tools/gen_store_metadata.py`, and `check_repo` fails when it is stale. The listing now mentions rejoining and the editor's hills, rivers and bridges.
- Tests:
  - `tools/run_tests.sh` -> 472 tests, 0 failed, smoke main/menu/lan ok; golden replays unchanged.
  - Benchmark: frozen march and battle states, positions restored before every run, best of 15. Old against new, 5 rounds each, the checksums are equal. On this shared machine the times vary by ±15%; averaged, separation takes about 9% less in the march and 12% less in the battle.
  - `check_repo` ok. It caught the edited listing until I reran the generator.
- Not verified: on a phone. The march's cost is mostly the number of overlapping pairs (about 4 per unit in tight groups); cutting that would change behaviour and the replays, so I didn't.
- Next: the remaining P4-02 work needs a phone measurement (owner); otherwise balance (P4-01) with this session's new features.
- For the owner: when the name is cleared, F-Droid's metadata is ready apart from the screenshots and icon (placeholder art).

## 2026-11-29: P3-16 map editor hills, water and bridges; problem texts translated (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - The map editor has Hill (click: a 2 m rise, 14 m across), Water (drag: deep water, banks sloping over 6 m) and Bridge (drag a deck across water) tools, mirrored like the rest. Erase and undo cover them.
  - `MapTerrain` holds them. Saved, they become a `terrain_gen` block, `bridges_m` and a `height.r16` file, built in GDScript the same way `tools/make_heightmap.py` builds the game's own maps. The water under a bridge stays dry, as on Riverside, so the deck is the way across until it is blown. The water is also kept as drawn (`_editor_water_m`), so the map reopens as it was. A symmetric map is mirrored exactly (`mirror_x`).
  - The playability check uses the heights, so a river with no bridge shows up as starts that can't reach each other.
  - The side panel scrolls on short screens, and Undo and Redo sit on their own row.
  - Bug fix: the editor's problem messages were formatted before translation, so they always showed in English. They are now translated, then formatted, and building names come in the player's language too.
  - `--open=editor-saved` opens the editor with the first saved map (for screenshots). Spanish texts added.
- Tests: `test_map_editor` adds 4 tests: problems come in Spanish; a river cuts the starts apart and a bridge joins them (deep water impassable, the deck passable); hills raise the ground and the heights are exactly mirrored; terrain saves with its height file, the game reads the same heights the editor checked, and a skirmish on the map has its bridge. A screenshot of a match on an editor-made river map showed the water and the bridge deck rendered. `tools/run_tests.sh` -> 472 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: drawing hills and water by touch on a phone.
- Next: editing the game's own maps in the editor (their terrain uses more varied hills than the editor's), or the low-end performance pass (P4-02).
- For the owner: none.

## 2026-11-29: P3-13c the AI repairs collapsed bridges (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - With its build order done, the AI sends an idle builder to repair the collapsed bridge nearest its HQ, before laying mines or anything else (`AiArmy.repair_bridge`). Repairs are free, and the deck opens again at half health.
  - The AI itself never attacks bridges, so this matters against players who blow one. AI-vs-AI matches, the golden replays and the determinism hash are unchanged.
- Tests: `test_ai_army::test_an_idle_builder_repairs_the_collapsed_bridge_nearest_home` (on Riverside: nothing to do while both stand; with both down, the order goes to the nearer one). A manual run: an AI match on Riverside with both bridges collapsed after 6 minutes; within 2 minutes both AIs had builders repairing, and one deck had reopened. `tools/run_tests.sh` -> 468 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: against a person blowing bridges in a real match.
- Next: the map editor's problem texts in Spanish (they are formatted before translation, so they always show in English), then hills, water and bridges in the editor (P3-16).
- For the owner: none.

## 2026-11-29: P3-13c the AI uses transport helicopters (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - The UAE, EU and North Korean AIs now build a transport helicopter now and then (weight 1 in their unit mixes; America has none). Squads board it while the army gathers, as they board ground transports.
  - While the army attacks, the helicopter waits at the rally point and picks up new squads there, then stays over the army until the army's lead is within 60 m of the target. It then flies in, sets its squads down within 30 m, and flies back empty for more (`AiArmy.airlift`).
  - The rally point is now one shared function (`AiArmy.rally_point`), used by both the factories' rally points and the helicopter's home.
  - The determinism-check hash was regenerated with `tools/regen_golden_replays.sh`, because that check plays an AI match. The golden replays themselves didn't change.
- Tests: `test_ai_army` adds 5 tests: squads board a helicopter, helicopters leave the escort while attacking, a loaded one waits over the army and then drops at the target (the squads get out), an empty one flies home without being re-ordered, and one at home picks up a squad, waits for it and then goes. In AI matches: on Riverside (UAE vs North Korea) both sides built one and made 5 drops; in two shorter matches none was built before the end. `tools/run_tests.sh` -> 467 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: whether the airlifts help the AI win; no balance round was run.
- Next: the AI repairing collapsed bridges (the last P3-13c item).
- For the owner: none.

## 2026-11-29: P3-14 rejoining a LAN game (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - A LAN client whose connection dropped can get its seat back. The LAN screen remembers the host's address and the seat, and shows "Rejoin my last game (host X, player N)".
  - The host plays the relay's part and is the keeper: it reseats the client if a computer holds that seat and nobody else has it, and sends its own snapshot. Once the client has caught up, the host picks the handback tick from the latest batch it has seen or sealed (`NetRejoin._host_rejoin`, `_host_ready`). If the host leaves, the game is over, so only clients can rejoin.
  - The shared parts moved to `LanMenu` (remembering the last match, starting from a snapshot), and `OnlineMenu` overrides where the match is found (the room code) and who may come back (anyone, player 1 too). Spanish texts added.
- Tests: `smoke_lan` drops seat 3 of the three-machine 2v2, brings it back through the host, and checks all three machines agree, no desync, and no computer left in the seat. The relay rejoin runs through the same helper. A counter makes the test fail if either phase stops early. `smoke_menu` checks the LAN and Online screens have their Rejoin controls. `tools/run_tests.sh` -> 462 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: on a real LAN between devices.
- Next: the AI using transport helicopters (P3-13c).
- For the owner: none.

## 2026-11-29: P3-15 rejoining a running online match (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - A player whose connection dropped can get their seat back. The Online screen remembers the last match's room and seat and shows "Rejoin my last match (room X, player N)".
  - The relay seats them again and asks the lowest-numbered other player for a snapshot. It holds the scenario, the seed, every command run so far, the batches still waiting, and each takeover and handback with its tick (`MatchRejoin.snapshot_of`, `SimRunner.seat_events`).
  - The returning machine rebuilds the match and fast-forwards it behind a "Rejoining the match… N%" label, like loading a save (`MatchRejoin` extends `SaveLoader`). People's commands are replayed at their ticks; the computers, including the one in its own seat, think again from the same ticks; takeovers and handbacks are replayed just before their ticks.
  - Caught up, it tells the relay. The relay picks a handback tick past anything any machine has sealed (latest batch + 12 + 3 + 45 ticks) and tells everyone (`NetRejoin`). The computer seals the seat up to that tick only (`SimRunner.hand_back`), and from it on the player seals their own seat and the others wait for them. Batches for a seat a computer holds are neither sent nor accepted (`ai_holds`).
  - Sealing in `SimRunner` is split into small functions for own seats, computer seats and taken-over seats. `RelayRooms` keeps the seats left during a match. Others see "Player N is back."; Spanish texts added.
- Tests:
  - New `test_rejoin.gd` (2 tests): a dropped player comes back on a fresh machine, catches up from the snapshot while the other plays on, gets the seat back, and both machines have equal states and hash logs; the seat comes back exactly at the agreed tick.
  - `smoke_lan` does the same through a real relay. It now fails if that phase stops early: a script error first made it pass silently, which this guards. I broke the replayed takeover once (wrong computer in the seat), and the smoke test reported the mismatch and desyncs.
  - `tools/run_tests.sh` -> 462 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: a real dropped phone connection; the main.gd "Rejoining" label path ran only as code (the smoke test drives `MatchRejoin` directly). LAN games can't be rejoined yet (the host would play the relay's part).
- Next: rejoining a LAN game, or the remaining P3-13c AI items (transport helicopters, bridges).
- For the owner: none.

## 2026-11-29: P3-14/15 adaptive input delay (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - LAN and online games no longer use a fixed 200 ms input delay. The LAN host or the relay pings every player once a second (`NetPing`, a child node of the session) and sends each game the round trips.
  - Each machine sets its own player's delay from them (`DelayTuner`): half its round trip plus half the slowest other player's, plus 30 ms, in ticks, plus one. It is at least 2 ticks (133 ms) on a LAN and at most 12. It goes up at once and down one tick after 5 calm seconds.
  - No agreement between machines is needed. When a player's delay grows, the runner seals the skipped ticks as empty batches; when it shrinks, commands wait until sealing catches up (`SimRunner.local_delay`). Computer seats, which every machine runs itself, keep the fixed delay.
  - `RelayRooms.seat_maps()` tells the relay whom to ping. The `NetSession` header comment is shorter, which keeps the file under 400 lines.
- Tests: new `test_input_delay.gd` (4 tests): the delay for LAN and slow round trips, up at once and down slowly, two runners staying in step while one changes its delay up and down mid-match (no stall, no lost or doubled command, same hash), and computer seats keeping the shared delay. I disabled the gap filling once to check that the mid-match test catches it: the runners stalled at tick 23. `smoke_lan` now checks that the round-trip tables reach the players over LAN and through the relay. `tools/run_tests.sh` -> 460 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: real networks. On localhost round trips are under 1 ms, so the delay only goes down to 2; the slow-link behaviour is covered by the unit tests only.
- Next: rejoining a running match after a dropped connection (P3-14/15).
- For the owner: none.

## 2026-11-29: P3-16 map editor undo and redo (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - The map editor has Undo and Redo buttons, and Ctrl+Z, Ctrl+Y and Ctrl+Shift+Z. They step through the last 50 edits: placing, erasing (right-click too), size and look.
  - An edit that changes nothing (a fifth start, erasing empty ground) isn't a step. A new edit clears the redo steps, and opening a saved map starts a fresh history.
  - How it works: `MapHistory` keeps JSON snapshots of the map. The editor's drawing moved from an inner class to `MapCanvas` (`map_canvas.gd`), keeping `map_editor.gd` under 400 lines.
  - Spanish texts were added for the new buttons and messages.
- Tests: `test_map_editor` adds 3 tests (undo/redo through a placement and a resize, no-op edits, the 50-step limit); `smoke_menu` presses Undo and Redo on the real screen. `tools/run_tests.sh` -> 456 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: the keyboard shortcuts were not pressed in a test, only the buttons.
- Next: adaptive input delay for LAN and online games (P3-14/15).
- For the owner: none.

## 2026-11-29: P3-04b jet strafing passes; P4-08 launch checklist (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - Jets no longer hover over a target. Once it is in range they fly through and on past it (`pass_cm` in the unit data, 30 m for all four jets), turn, and come back for another pass, firing as they go (`JetPasses`).
  - This covers attack, attack-move, patrol, guard, and targets an idle jet finds by itself. An attack-move or patrol flies on to its destination once nothing is left to hit.
  - Jets got a turn rate (100 to 130 degrees a second), so they swing round at the end of a pass instead of flipping. Helicopters still stop to fire.
  - `tools/launch_check.py` (P4-08) checks the launch items it can from the repo: one name everywhere, placeholder assets, credits, store text limits and screenshots, a privacy policy, Android target API level 36 (the Godot 4.7 templates) and version, release builds. It reads the owner's boxes, now marked "(owner)", in the checklist in `docs/08-testing-and-qa.md`. `--strict` is for release day; it is not in CI.
  - A draft privacy policy for the owner (`docs/store/privacy-policy.md`): the game collects nothing; LAN and relay games exchange only game commands; the relay sees IP addresses. The check reports it as not done until the draft note and the `<...>` parts are gone.
- Tests: `test_jets` adds 5 tests: jets make at least 2 passes, fly 25 m or more past the target and never stand still a second; a helicopter still hovers; a strafing attack-move kills an IFV on the way and flies on to its destination; an idle jet strafes what it finds; every jet has a pass distance and a turn rate. `tools/run_tests.sh` -> 453 tests, 0 failed, smoke main/menu/lan ok; golden replays unchanged (they have no jets in combat); `python3 tools/check_repo.py` ok; `launch_check.py` -> 4 of 6 automated items ok (placeholder art and the draft policy are left), 5 owner items open.
- Not verified: how the passes look in the 3D view (the screenshots are stills). The AI-vs-AI balance with strafing jets wasn't rerun.
- Next: P3-14/15 rejoining a running match, P3-16 editor hills, water and undo, or a balance round (P4-01) with the strafing jets.
- For the owner: review the draft privacy policy, add a contact address, and publish it (P4-07). `REQUIRED_TARGET_SDK` in `launch_check.py` is 36; check Play's current requirement before a release.

## 2026-11-29: P3-12b air-assault squads arrive by helicopter (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - A finished EU air-assault squad doesn't walk out of the barracks. A helicopter (strike `eu_assault_helicopter`) flies it from the EU's map edge to the barracks' rally point, or the barracks without one, and drops it there.
  - Shot down on the way, the squad is lost.
  - Unit data can name such a delivery (`arrives_by`); it reuses the procurement cargo flight (`ProductionSystem._fly_in`, `StrikeSystem._drop_cargo`).
- Tests: `test_doctrines::test_air_assault_squads_arrive_by_helicopter` (a helicopter brings it, and it lands within 6 m of the rally point); `tools/run_tests.sh` -> 448 tests, 0 failed, smoke main/menu/lan ok.
- Not verified: how the AI handles squads still in the air (it doesn't count them yet).
- Next: P4 polish.
- For the owner: none.

## 2026-11-29: AI builds the tech buildings; store listing draft (P4-05) (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - Each faction's AI builds its new tech or radar building last in its build order and researches the matching range upgrade (Networked Fires, Massed Fires, Joint Fires).
    - Research stops at the first upgrade it can't start, so a new test checks that every upgrade a preset or the Tech personality wants is researched at a building its build order or start kit provides.
    - The turtle test now checks the defense filter with and without the artillery post.
  - P4-05:
    - `docs/store/listing.md`: title, short and full description, screenshot order, content-rating notes, and what's left for the owner.
    - Eight store screenshots and this session's feature, map and Operations screenshots are in `docs/screenshots/` (README updated).
    - `--hide-help` hides the HUD's help text for clean captures.
  - AI games (Riverside, 4 games each way): the UAE beat the EU 7-1; America and North Korea 4-4 (P4-01).
- Tests: `tools/run_tests.sh` -> 447 tests, 0 failed, smoke main/menu/lan ok.
- Not verified: the store text with the owner; captures from a phone.
- Next: P4-08 launch checklist review; P4-01 balance with more games.
- For the owner: the store text is a draft for you to review, and the name check (P0-10, P4-07) comes before any listing.

## 2026-11-29: UAE and EU roster completion (P3-02, P3-12) (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - UAE: wheeled howitzer `ae_howitzer` (G6-class role, fast; vehicle depot; in the AI's mix; weapon `ae_howitzer_155`), intelligence center (sees 120 m), laser turret (`pd_laser`, drones and aircraft).
  - EU: joint command center (researches Joint Fires: +15% howitzer range), satellite ground station (sees 120 m), gun-missile turret (gun plus short-range missiles), field hospital `eu_field_hospital` (heals infantry within 30 m, 3%/s).
  - The UAE's landing pad isn't needed: procurement deliveries already land by the office.
  - Placeholder art for all 7. Every role in docs/design/units-and-buildings.md is now filled for all four factions.
- Tests: `tools/run_tests.sh` -> 446 tests, 0 failed, smoke main/menu/lan ok. New: the EU field hospital has a healing aura; the upgrade count is updated.
- Not verified: balance of the new entries.
- Next: the AI using tech and radar buildings; P4 polish.
- For the owner: none.

## 2026-11-29: P3-01 America and North Korea rosters complete (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - Units:
    - America: light tactical vehicle `us_light_vehicle` (fast, roof machine gun, carries one squad; vehicle depot) and loitering munition team `us_loitering_team` (barracks).
    - North Korea: light utility truck `kp_light_truck` (cheap, carries two squads) and heavy rocket launcher `kp_rocket_artillery` (unguided, wide splash, no spotter needed; vehicle plant).
    - New weapons `vehicle_mg`, `us_loitering_munition`, `kp_heavy_rockets`.
  - Buildings:
    - America: battle network center (researches Networked Fires: +15% range for rocket artillery and loitering teams), space operations center (sees 120 m), point defense turret (drones and aircraft).
    - North Korea: artillery command post (90 m counter-battery radar; researches Massed Fires), jamming station, hardened gun position (a dug-in long-range gun), anti-aircraft gun nest.
    - Buildings can now carry a jamming field (`jammer` in building data), active while finished and powered.
  - AI:
    - America's preset builds the light vehicle and North Korea's the light truck and heavy rockets. America's loitering team stayed out of its mix: in the barracks it slowed early infantry, and the AI lost its first army in the duel test.
    - Turtles add only the defenses their build order can reach (`AiPersonality.buildable_defenses`). Otherwise the gun position, which needs an artillery post, would have stalled the order.
  - Placeholder art for all 11 (Blender); the roster table in docs/design/units-and-buildings.md is up to date, including ticks it was missing.
- Tests: `tools/run_tests.sh` -> 445 tests, 0 failed, smoke main/menu/lan ok.
  - New: a powered jamming station jams drones and an unpowered one doesn't; turtles never queue a building they can't reach.
  - Upgrade and defense lists updated for the new content. The determinism check hash is regenerated (the AI's unit mix changed).
- AI games (Riverside, normal, 12 games America vs North Korea): 6-6; the AI built 5–6 light vehicles a game.
- Not verified: balance of the new units with people.
- Next: AI use of the tech and radar buildings; the UAE and EU rosters' remaining entries.
- For the owner: none.

## 2026-11-29: P3-15 online play through a relay server (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - The relay is the game run headless: `godot --headless --path game --script res://src/main/relay_main.gd -- --port=7341` (`docs/relay-server.md`, with a systemd example).
    - It's `NetSession` in relay mode (`serve_relay`) with `RelayRooms`: rooms by 4-letter code (no I or O), the creator is player 1, then the lowest free seat up to 4.
    - Within a room only (SceneMultiplayer's own relay off), it forwards batches and hashes, each only for its sender's seat, and the match from player 1.
    - It announces a computer takeover when someone leaves mid-match.
  - Clients `join_relay`, then `create_room()` or `join_room(code)`; `human_players()` online is the room's list. Clients and relay share `NetSession`, because Godot checks both ends of a remote call have the same calls.
  - "Online game" screen (`OnlineMenu`, a `LanMenu` subclass): relay address (remembered in `user://online.cfg`), "Create a room" (shows the code), code + "Join", player 1 starts.
    - `LanMenu`'s "who starts" check became `_leads()` so both screens share the match setup.
  - The main menu has "LAN game" and "Online game" on one row. Texts in Spanish; the in-game notice says when the relay connection is lost.
- Tests: `tools/run_tests.sh` -> 444 tests, 0 failed, smoke main/menu/lan ok. `smoke_lan` now also runs a relay and two clients: a wrong code is refused, a lower-case code works, 20 s of a 1v1 in step, a computer takes over when one leaves. `smoke_menu` checks the Online screen's controls.
- Not verified: over the internet or a mobile network (only localhost); a relay running for long.
- Next: rejoining a running match and adaptive input delay.
- For the owner: online play needs a relay someone runs. The project could host a public one (a small VPS is enough), or players run their own; see docs/relay-server.md.

## 2026-11-29: P3-23e separation no longer depends on pair order (side fairness) (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - `SeparationSystem` works out every push from where the units stood at the start of the step, adds them up per unit (`SimEntity.sep_dx/sep_dy`, scratch, 0 between steps) and applies them together.
    - Before, pairs were pushed one at a time, so their order (ids, bucket direction) decided where units ended up, and mirrored fights didn't split as mirrors.
    - Push shares now round toward zero (division instead of a shift), so a push left and its mirror right are the same size.
    - A unit whose total push lands on a blocked cell stays put this tick.
  - Golden replays and the determinism hash regenerated (intended change).
- Measured, America vs North Korea (normal):
  - Riverside, same seeds: the east side won 14 of 16 before, 8 of 20 after.
  - Airfield west 7 of 12, Canyon Maze west 6 of 12.
  - North Korea still won 9 of 12 on Airfield and 12 of 12 on Canyon Maze from either side, also with its minefields off. America's AI builds about 40 rifle squads to 10 tanks there, and North Korea's tanks crush them (P4-01).
- Riverside round-robin (8 games per ordered pair, before this change): UAE 65%, EU 50%, North Korea 44%, America 40%; the east side won 58 of 95.
- Perf: separation 1.6 → 1.7 ms (battle) for the deferred apply; the harness passes (baseline not re-recorded on a noisy run).
- Tests: `tools/run_tests.sh` -> 444 tests, 0 failed, smoke main/menu/lan ok.
- Next: P4-01: America's AI mix on narrow maps, and the UAE's strength.
- For the owner: none.

## 2026-11-29: P3-23c three more maps: 12 skirmish maps (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Airfield** (1v1, temperate): an abandoned airbase. A long open runway between the bases is lined with eight garrisonable hangars; the control tower is a data center; a fence rings the airfield with gates.
  - **Canyon Maze** (1v1, desert): three canyons through a sandstone massif, linked by a narrow cleft in the middle; rocks narrow the middle canyon.
  - **Frozen Bay (2v2)** (winter, 384 m): a bay of deep water in the middle; fights happen on the north and south shores, each with a harbor village.
  - Names in Spanish. `test_maps.gd` lists them (mirror and reachability checks cover them like every skirmish map); the 2v2 start test covers Frozen Bay.
- AI games (America west vs North Korea east, normal): Airfield 0-3, Canyon Maze 0-3 (6–9 min), Frozen Bay 1-1 with one 30-minute draw. All finished.
  - The east side won every 1v1 here; see the side-bias note in P3-23e (being checked).
- Tests: `tools/run_tests.sh` -> 444 tests, 0 failed, smoke main/menu/lan ok.
- Not verified: with human players.
- Next: the America vs North Korea side check; P4-01 balance from the round-robin.
- For the owner: none.

## 2026-11-29: P3-16 map editor v1 (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - "Map editor" in the main menu (`game/src/editor/`): `MapDoc` is the model, `MapEditor` the top-down screen.
    - Tools: rock (drag a rectangle), start, supply site, neutral building (tap again for the next kind, concrete barriers included), house, erase (also right-click).
    - While "Mirror" is on, everything is copied across the middle line.
    - Size (128–384 m) and look (temperate, desert, winter).
    - "Check" lists problems: not 2 or 4 starts, something unreachable, no room for a base at a start (a skirmish is set up to find out).
    - "Save" writes the map as a mod (`user://mods/map_<id>`, docs/modding.md), and the menu reloads its content so the map is in the skirmish list at once.
    - "Play" saves and starts a skirmish (2v2 with four starts). "Open a saved map" cycles through saved ones.
  - `tools/extract_strings.py` also reads `game/src/editor`; the editor's texts are in Spanish (the check's problem texts are English only for now).
- Tests: `tools/run_tests.sh` -> 444 tests, 0 failed, smoke main/menu/lan ok.
  - `test_map_editor.gd` (5): mirroring, erasing, the checks, and a saved map that loads as a mod and hosts a skirmish.
  - smoke_menu opens the editor, places a mirrored pair of starts and supply sites, passes the check and closes, saving nothing.
- Not verified: with touch on a phone; editing a big map by hand.
- Next: the editor's later items (hills and water, undo); more maps; P4-01 balance (round-robin running).
- For the owner: none.

## 2026-11-29: P3-14b a computer takes over a player who leaves; P3-23e side-bias checks (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - When a client leaves a LAN match, a computer takes over its seat and the match goes on.
    - The host picks the tick after the last batch it got from that player and tells everyone. Clients only get each other's batches through the host, so nobody has more.
    - Each machine's runner gives the seat empty batches for input_delay + 1 ticks, then lets a computer seal them (`SimRunner.take_over`, `NetSession._take_over`).
    - Everyone sees "Player N left the game. A computer took over."; if the host leaves, the clients are told the match can't go on.
  - Side bias (P3-23e), measured:
    - On Twin Ridge, 80 mirrored AI games split 41-39.
    - Mirrored armies with no AI won by layout, not by side (east 11, west 7, 2 draws over 20 layouts, the same whichever player was west).
    - Mirrored paths are equally long on all seven 1v1 maps.
    - So the west lean seen on Riverside and Old Frontier comes from something on those maps; still open.
- Tests: `tools/run_tests.sh` -> 439 tests, 0 failed, smoke main/menu/lan ok. `smoke_lan` drops a client from the three-machine 2v2: the other two play 20 s more in step, and the computer in its seat gives orders.
- Not verified: on a real network.
- Next: rejoining a running match and adaptive input delay (P3-14); more maps.
- For the owner: none.

## 2026-11-29: P4-02 incremental vision (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - `SimVision.update` keeps, for each team, how many sight circles cover each cell. A cell is visible while its count is above zero, and explored once it has been.
  - Only units that changed cell, team or sight since the last update (or appeared, died or lost their sight) move their circle, so standing and slow units cost nothing. Circles are stamped as row spans clipped to the map.
  - The layers come out exactly as if every circle were stamped afresh: golden replays and the determinism hash, which include the vision layers, are unchanged.
- Measured (`run_perf.gd --profile`): vision 0.83 → 0.29 ms in battle_300 and 0.59 → 0.39 ms in march_300.
  - Whole tick: battle_300 median 6.2 ms (normalized 0.70, −13% against the last baseline); about 30% faster than at the start of today's P4-02 work. Baseline re-recorded.
- Tests: `tools/run_tests.sh` -> 439 tests, 0 failed, smoke main/menu/lan ok. New: `test_incremental_vision_matches_a_fresh_stamp` compares the layer with a fresh stamp every 4 s through a 60 s battle.
- Not verified: on a phone.
- Next: combat's target search, the order system; then a phone measurement (Q-7).
- For the owner: none.

## 2026-11-29: P4-02 faster square roots and angles (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - `Fx.length` starts Newton's method at |dx| + |dy|, never more than 1.42 times too big, instead of going through `isqrt`'s power-of-two start.
  - `Fx.atan2_a` starts from a 1025-entry table built once from the sine table with the same integer test, then steps up once or twice, instead of a 9-step binary search.
  - Both give exactly the old results, so golden replays and the determinism hash are unchanged.
- Measured (`run_perf.gd --profile`, battle_300): movement 1.36 → 0.63 ms, combat 2.2 → 1.3 ms, order 0.7 → 0.4 ms.
  - Whole tick: battle_300 normalized 0.877 → 0.78–0.81 (median 7.0–7.2 ms), march_300 0.811 → 0.70–0.72. Baseline re-recorded.
  - The view scenarios read up to +46% in two runs and normal (0.25) in the third, with the view code unchanged: noise.
- Tests: `tools/run_tests.sh` -> 438 tests, 0 failed, smoke main/menu/lan ok. New: `Fx.length` equals `isqrt` on 20000 random vectors; `atan2_a` equals a copy of the old search on 20000 random vectors.
- Not verified: on a phone.
- Next: combat's target search (`_acquire`, about 8 µs a call), vision, the order system.
- For the owner: none.

## 2026-11-29: P4-02 faster separation (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - `SeparationSystem` visits each nearby pair once: every occupied bucket with its own later members and its 4 forward neighbors (east, south-west, south, south-east). Before, every unit scanned all 9 buckets around it and skipped half the pairs by id.
  - The cheap box test is written out in the loops, so a function is only called for real overlaps.
  - The push writes out `Fx.mul`/`Fx.div` and uses its own exact square root (Newton's method from |dx| + |dy|, same result as `Fx.length`; a test checks 5000 random pairs).
  - Pushes now happen in a different order, so units end up in slightly different spots: golden replays and the determinism check hash are regenerated, and the perf baseline is re-recorded.
- Measured (`run_perf.gd --profile`, separation alone): battle_300 3.7 → 1.6 ms, march_300 8.0 → 3.6 ms. Whole tick (`tools/run_perf.sh`): battle_300 median 7.4 ms (normalized −9%), march_300 7.0 ms (−21%).
- Tests: `tools/run_tests.sh` -> 436 tests, 0 failed, smoke main/menu/lan ok; new: `test_separation_length_matches_fx_length`, `test_dense_blocks_spread_out_across_bucket_edges`.
- Not verified: on a phone.
- Next: combat targeting (about 2 ms in the battle), movement and vision.
- For the owner: Q-7 updated (the battle is now under 8 ms on the development machine; a phone still needs measuring).

## 2026-11-29: P3-14b LAN for up to 4 players, computers in empty seats (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - `NetSession`:
    - The host takes up to 3 clients and gives each its player number as it joins (2, 3, then 4; signal `seat_assigned`). `human_players()` lists who has joined.
    - Clients' messages to each other go through the host (SceneMultiplayer's server relay).
    - Hashes carry the sender's player number and are compared with every other player's.
  - `MatchConfig.lan_2v2`: on a four-start map, the joined players get seats 1–4 (1 and 3 against 2 and 4) and computer players (normal) fill the rest. `MatchConfig.human_ids` lists a scenario's human seats.
    - The runner waits only for those; computer seats run on every machine, so their commands never cross the network.
  - LAN screen ("LAN game (2-4 devices)"):
    - The host sees how many players have joined, and is told when there are more than the map has room for.
    - A joiner sees its player number and team.
    - Start builds a 1v1 or a 2v2 from the main menu's map. New texts are in Spanish.
- Tests: `smoke_lan` also plays a three-machine 2v2 on Pine Ridge (host and two clients, seats 2 and 3, seat 4 a computer): 20 s, all three agree, no desync, and the computer gave orders. `test_skirmish_2v2` checks the LAN 2v2 seats. `tools/run_tests.sh` -> 434 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified: on a real network with several devices (all checks run on localhost in one process).
- Next: P3-14 left: adaptive input delay and reconnecting; P4-02 performance.
- For the owner: none.

## 2026-11-29: P3-23c maps Old Frontier and Salt Flats (2v2), neutral concrete barriers (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Old Frontier** (`game/data/maps/old_frontier`; 1v1, temperate, 256×256 m, mirrored), an old fortified line:
    - A rock ridge runs north-south through the middle. Vehicles cross only through a gate in the north or the south.
    - In the middle, a 24 m stretch of six neutral concrete barriers lets infantry take the short way, past a customs village (3 houses) on each side.
    - Cell towers overlook the north gate, field hospitals the south one; oil fields and solar farms sit by the bases.
  - **Salt Flats (2v2)** (`game/data/maps/salt_flats`; desert, 384×384 m, mirrored, four starts):
    - Two allied bases a side, with a mesa between each pair.
    - The middle is a salt flat with no cover: a data center at its center and a cell tower on each edge.
    - The covered ways round are oases in the north and south, each a pond (deep water) with a small town; a field hospital and a rail depot sit by them.
  - Map option `ground_patches_m` (view only): ground colored differently over a rectangle with a soft edge. Salt Flats uses it for the white salt.
  - `concrete_barrier`: a neutral tank obstacle (P3-10b's `blocks_vehicles`), placed from a map's `neutral_buildings`, 1400 hp.
    - Like bridges, nothing shoots it on its own, but an attack order (A, then click it) targets it. `BridgeSystem.order_target` covers both.
  - Tests:
    - `test_maps.gd`: both maps are mirrored and fully reachable; Old Frontier's barriers stop vehicles (which reach the other base through a gate) but not infantry.
    - `test_skirmish_2v2.gd` checks the starts of every 2v2 map.
- Tests: `tools/run_tests.sh` -> 433 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- AI-vs-AI games (normal):
  - Old Frontier, America mirror, 32 runs both ways: west 21, east 10, 1 draw. Riverside leans west the same way (P3-23e), so the cause is probably in the AI or the sim rather than this map.
  - Old Frontier, North Korea vs the EU: North Korea won 12 of 15 decided games from either side, and the same with its AI's minefields off (noted in P4-01).
  - Salt Flats 2v2, America (west) vs North Korea (east): North Korea's team won all 6, in 8.4–9.6 min. With the sides swapped, the first two games split 1–1, one lasting 29 min. That's too few to tell a side bias from a faction edge (P3-23e).
- Not verified: the maps with human players.
- Next: P3-14b (4-player LAN and AI fill), P4-02 (performance), more maps toward 12 (high ground needs a sim rule first).
- For the owner: none.

## 2026-11-29: P3-13c AI transports, aircraft and superweapons; P3-10b tank obstacles and AI minefields (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P3-13c, AI** (`game/src/ai/ai_army.gd`, `AiArmy`):
    - While the army gathers, idle armed infantry squads within 30 m of a ground transport with room board it, so they ride into the attack protected and firing through the ports. Squads given another order in the same think (town houses, captures) stay out.
    - Squads riding in transports no longer count as "garrisoned" in town houses.
    - Aircraft flying home empty, or parked and still rearming or under 75% health, aren't sent out again until they're ready.
    - A charged superweapon aims at the enemy building whose surroundings, within the blast, hold the most enemy value (buildings and visible units; HQ, factories and superweapons count double), less twice the value of the AI's own units there. Before, it fired at the nearest building (with noise).
    - `_nearest_threat` moved from `AiPlayer` to `AiArmy` to keep `ai_player.gd` under 400 lines.
  - **P3-10b, tank obstacles:**
    - North Korea's `kp_tank_obstacles`: 150 credits, 2x2 cells, 1400 hp, built by engineers after the barracks. Placeholder art uses the new `teeth` building style.
    - New building flag `blocks_vehicles`: ground vehicles path on their own grid (`SimMap.vehicles`) with their own pathfinder (`SimWorld.vehicle_pathfinder`, picked by `pathfinder_for`).
    - That grid is made when the first obstacle goes down and mirrors every later map change, so maps without obstacles behave and hash exactly as before.
    - Separation won't push a vehicle onto an obstacle; nothing can be built on top (`SimMap.is_open`); destroying it reopens the way. Vehicle-only cells are in the state hash.
  - **P3-10b, AI minefields:** the North Korean preset (`mines` in `kp_default.json`) lays up to 3 minefields across the line from its HQ to the middle of the map, about 42 m out. It does this only after its build order and superweapon, and only with 1000 credits to spare. Rushers don't lay mines (personality `mines: false`).
  - Test runner: `run_tests.gd -- only=test_a,test_b` runs just those files.
- Tests: `tools/run_tests.sh` -> 431 tests, 0 failed, smoke main/menu/lan ok (golden replays and the determinism check hash unchanged); `check_repo` ok. New: `test_ai_army.gd` (7), `test_tank_obstacles.gd` (5).
  - AI-vs-AI on Riverside, normal: 8 games America vs North Korea before the minefields (all ended, 6.7–15.7 min; America 3, North Korea 5); 6 games North Korea vs America with them (all ended, 9.9–11.0 min; 3–3; the North Korean AI laid minefields and lost 5 of them).
- Not verified:
  - Whether boarding transports makes the AI stronger or weaker over many games; there was no balance run against the old AI.
  - Tank obstacles on a real map in a full match.
  - Placeholder art only.
- Next: P4-02 (performance; Q-7 is the owner's call), P3-23c (more maps), or P3-14b (4-player LAN).
- For the owner: none.

## 2026-11-29: P4-04d Operations for the EU, the UAE and North Korea (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - Three more operations in the same fictional 2026 crisis, two missions each (`game/data/operations.json`, `game/data/scenarios/op_*.json`):
    - **Operation Long Watch (EU):** Harbor Lights (Frostwood: hold the supply depot for eight minutes through four timed waves) and Glass Mountain (Pine Ridge: destroy the base behind the attacks).
    - **Operation Sandglass (UAE):** Oil and Water (Desert Crossroads: take an oil field, then destroy a drone launch site) and Procurement (Twin Ridge: destroy a rushing command post while the procurement office stands).
    - **Operation Homecoming (North Korea, loyal forces against a renegade command):** Ferry Crossing (Three Bridges: a small force with no base crosses the canal and silences the artillery) and The Last Gun (Riverside: destroy the renegade base).
  - `test_operations.gd` also checks that every wave a trigger sends fits on the map and that every area to reach lies on it.
  - Mission texts are in the translation template; the operation names are in Spanish.
- Play-tests: an AI (hard) played the player's side headless, with the computer enemy as written.
  - Oil and Water: won in 4 min. Procurement: won in 3.5 min.
  - The Last Gun: lost at 10000 enemy credits, so the enemy now starts with 6000; then won on both seeds tried.
  - Glass Mountain: lost at 10000; at 6000 neither side finished in 15 min (the map is big). A human should do better than the AI here.
  - Harbor Lights: lost the depot to the third wave, so the waves are smaller, the player starts with 8000 credits and one bunker; then won on all three seeds.
  - Ferry Crossing has no base, so the AI can't play it; its placement is covered by the tests.
- Tests: unit tests -> 419 tests, 0 failed before the tuning; `test_operations` again after it -> 4 tests, 0 failed; `check_repo` ok. The full `tools/run_tests.sh` run is in the next entry.
- Not verified: the missions with a human player; difficulty is tuned only against the AI.
- Next: P4-04e, play-testing every mission with a human and tuning waves and credits.
- For the owner: the story direction. North Korea's operation is loyal forces against a renegade command, so no faction is the villain; say if you want a different tone.

## 2026-11-29: P4-04a–c Operations campaign: mission system, UI and Operation Clear Sky (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P4-04a mission system (sim):**
    - A scenario's `mission` block becomes a `SimMission`, built by `MissionLoader`, which documents the format.
    - Objectives: destroy, protect, survive, reach, capture and eliminate, matched by tag or building type. Each can start after another.
    - Triggers fire at a time or after an objective: a message, credits, or tagged spawns with an optional attack-move.
    - Victory rule `mission` hands the end of the match to `MissionSystem`. Spawns can carry tags.
    - `SimWorld.state_hash` moved into `WorldHash` to keep `sim_world.gd` under 400 lines.
  - **P4-04b UI:**
    - A briefing that holds the match until "Begin", an objectives panel, and notices for messages and objectives (`MissionUi`).
    - An Operations menu with progress (`Operations`, `OperationsMenu`, `user://operations.json`).
    - HUD notices now wrap.
  - **P4-04c Operation Clear Sky** (America; a fictional 2026 canal crisis, no real people):
    - First Light: a small force, destroy an air-defense site, then hold the bridge.
    - Bridgehead: build a base and destroy an airstrip against an easy computer.
    - Clear Sky: take the data center, then destroy a turtling computer's base.
    - Mission texts are in the translation template.
- Tests: `tools/run_tests.sh` -> 418 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok.
- Not verified:
  - The missions' difficulty with a human player. Only automated checks so far: all spawns placed, objectives point at real things, and First Light can be won.
  - Bridgehead and Clear Sky have not been played to the end.
- Next: P4-04d operations for the UAE, North Korea and the EU (a story for each that fits the fictional crisis); play-test the three missions.
- For the owner: the campaign's story direction. The first operation frames the enemy as a rogue border command in a fictional crisis; say if you want a different tone.

## 2026-11-29: localization, accessibility, desync replays, scenery, performance (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P3-18 localization:** gettext with the English text as the id, `Loc.t()` for text built in code and for data names, `tools/extract_strings.py` producing `game/locale/messages.pot`, language tables in `tools/i18n/<code>.py` built into `.po` files, and a Language choice in Settings. A first Spanish translation covers the menus, settings and HUD (machine-assisted). `check_repo` keeps the template and translations current. See `docs/localization.md`.
  - **P3-20 accessibility:** a Sell button for your buildings, with "Confirm before selling" (on by default: a second tap within 3 s). Camera shake on big blasts, with a "Camera shake: Full/Reduced/Off" setting.
  - **P3-14b:** the first LAN desync saves this machine's replay and the notice says where; the LAN smoke test forces a desync and checks the file.
  - **P3-23d scenery:** procedural ground grain in the terrain shader, and props by biome (bushes, stones, palms by water, snowdrifts, firs) that keep clear of bases and buildings.
  - **P4-02 performance (started):**
    - Systems are skipped when the kind of entity they work on isn't present (`WorldPresence`); results are unchanged.
    - Integer square roots are about 2.5× faster.
    - The profiler now lists every system.
    - The Phase 1 perf baseline was re-recorded, because the check passed or failed at random in CI.
- Tests: `tools/run_tests.sh` -> 406 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok. Golden replays and the determinism check unchanged by the performance work.
- Not verified:
  - The Spanish needs a native speaker's review.
  - Performance on a real phone.
- **The sim is over its phone budget:** a 300-unit battle takes about 12.5 ms per tick on the development machine, against the 8 ms budget for a mid-range phone. Biggest costs: separation, combat, movement and vision (see P4-02).
- Next: P4-02 hot-system optimization (separation in crowds, combat target search, vision), P3-10b tank obstacles (needs a second passability grid for vehicles in the pathfinder), P3-13c AI transports.
- For the owner:
  - Whether the sim may use a float square root with an integer correction step. It would be exact, but the current rules forbid floats in the sim, so it needs an ADR (docs/decisions/).
  - A native Spanish review.

## 2026-11-28: laser shield, second doctrine, transport helicopters, balance sheets, mods, credits, Gauntlet (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P3-02f laser shield** (UAE, rank 3): for 30 s, air-defense sites in a 60 m area burn down enemy shells, rockets and missiles that come within 35 m, and hurt drones there (`LaserShield`).
  - **P3-12b second doctrine:** the EU's rank-3 unlock (power `extra_in_group`) allows a second doctrine.
  - **P3-04b transport helicopters** for all four factions. Infantry board them, ride over rivers and cliffs, and unload on open ground. Everyone aboard dies if one is shot down.
  - **P3-19 `tools/balance_sheet.py`:** units, weapons and buildings to CSV and back. A self-test runs in CI.
  - **P3-17 mods:** folders in `user://mods` with an `index.json` load on top of the game. A mod file replaces content with the same id or adds new content. Mod models and icons load at run time. LAN refuses to start when the two machines' content differs. Guide: `docs/modding.md`.
  - **P4-06 Credits screen:** asset authors and licenses, generated from the manifest by `tools/gen_credits.py`; `check_repo` fails when it's stale. It also shows the Godot Engine license and third-party notices.
  - **P4-03 Gauntlet:** seven fictional commanders, identified by call sign, each with its own faction, personality, difficulty and map. Beat one to unlock the next.
- Tests: `tools/run_tests.sh` -> 399 tests, 0 failed, smoke main/menu/lan ok; `check_repo` ok; `balance_sheet.py self-test` ok.
- Not verified:
  - Mods on Android (where `user://` lives, and file access on the device).
  - Loading a mod's `.glb` model at run time (no sample mod model was tested).
  - Gauntlet difficulty curve with a human player.
- Next: P3-18 localization, P3-20 accessibility, P3-13c AI transports, P3-10b tank obstacles, P3-23e fairness runs.
- For the owner: P4-07 (legal review of the name, privacy policy) needs you.

## 2026-11-28: P3-23b 2v2 skirmish and Pine Ridge, P3-02e UAE procurement (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P3-23b 2v2:**
    - `MatchConfig.skirmish_2v2`: you (player 1) and a computer ally of your faction (player 3) against two computers (players 2 and 4). Player n starts at start n.
    - The menu has a Mode button (1v1 / 2v2), and the map list follows it.
    - Pine Ridge is the first 2v2 map: winter, 384×384 m, four mirrored starts.
    - `ai_matches` plays 2v2 on four-start maps, and the map tests accept four starts.
  - **P3-02e procurement:**
    - The UAE's Defense Procurement Office orders tanks, IFVs, rocket artillery and attack helicopters at +30%, without using a factory.
    - 30 s after an order, a cargo flight (900 hp, can be shot down) drops the unit at the office.
    - The rank-1 power Emergency Procurement halves the next wait.
    - The build menu shows prices with the premium, refunds include it, and the UAE AI builds and uses both.
- Tests: `tools/run_tests.sh` -> 381 tests, 0 failed, smoke ok; `check_repo` ok (253 assets).
- 2v2 runs on Pine Ridge (before procurement), 20 games:
  - 3 had no result after 30 minutes; the rest ended in 7–17 minutes.
  - The east team won 11 of the 17 decided games.
  - The UAE beat the EU in 7 of 9 decided games; North Korea beat America in 5 of 8.
  - Small samples: re-measure with P3-23e.
- Not verified:
  - 2v2 played by a human (ally coordination, HUD with four players on a phone screen).
  - Procurement's effect on UAE balance.
- Next: P3-13c (AI: transports, aircraft, superweapon timing), P3-10b tank obstacles, P3-14b LAN for 4 players, P3-18 localization.
- For the owner: none.

## 2026-11-28: P3-23c two new maps, P3-04b jets, contested captures (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P3-23c maps:**
    - **Three Bridges** (desert): a canal with three destructible bridges.
    - **Old Town** (temperate): a city center of 32 garrisonable houses around a square with a data center on the middle line.
    - Both are exact mirrors. The river test now covers every map with bridges.
  - **Contested captures:** capturers of two sides at one building hold its progress. Before, the lowest entity id won the tie, which favored player 1.
  - **P3-04b jets:**
    - America's stealth fighter, the UAE's multirole fighter, the EU's air-superiority fighter, and North Korea's strike jet from a new hardened airstrip, all with placeholder art.
    - A jet flies home once its order is done and nothing is left to shoot. Parked with no order, it holds its fire.
    - A weapon out of ammo drops its target, so an attack-move closes in for the next weapon. An attack order ends when no loaded weapon can hit the target.
    - The AI presets build jets.
- Tests: `tools/run_tests.sh` -> 372 tests, 0 failed, smoke ok; `check_repo` ok (251 assets). Determinism check regenerated for the new content. The replays record the new content hash.
- Not verified:
  - Jets fly like helicopters when they fire (they stop and hover); strafing passes are left for later.
  - The jets' effect on faction balance hasn't been measured.
  - Side and player-order fairness on the new maps is noisy; see P3-23e.
- Next: P3-23e fairness with 40+ runs per mirror, P3-14b/P3-23b 2v2, P3-02e UAE procurement, P3-10b tank obstacles.
- For the owner: none.

## 2026-11-28: P3-12b doctrines, P3-12c interoperability, P3-11 bridges, P3-13b AI personalities (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P3-12b EU doctrines:** three exclusive rank-1 powers (power `group`). Each unlocks one unit (breakthrough tank, air-assault squad, long-range air-defense vehicle, with art) and grants a passive upgrade (`grants_upgrade`; upgrades marked `granted` are never researched). The AI skips units it hasn't unlocked (this was a latent bug for every `requires_unlock` unit) and doctrines another one ruled out. The commander panel shows "Ruled out" and refreshes itself when rank or choices change.
  - **P3-12c interoperability:** `InteropSystem`. Once a second, an armed EU unit with 3+ armed unit types of its own within 25 m reloads 10% faster (20% with the new rank-5 unlock). Numbers live in `rules.json`. 15% was too strong.
  - **P3-11 bridges:** map decks are neutral, walkable `bridge` buildings. Only an attack order hits one (A, then click it). At 0 hp it collapses: ground units on it fall, and the deck's cells are claimed so nothing crosses. Any side's builders repair it for free; it reopens at 50%. `BridgeModel` draws the fallen span in the river. Decks moved from `MapFeaturesView` to the bridge entities.
  - **P3-13b AI personalities:** Balanced, Rusher, Turtle, Tech and Random (`game/data/ai/personalities.json`, `AiPersonality`), with a "Style" button in the skirmish menu.
  - **Refactors:** `RulesLoader` split out of ContentDb; the difficulty overlay moved into `AiPersonality`.
  - **Test runner:** a test script with a parse error now fails the run. Before, `load()` returned an unusable script and the file was skipped silently.
- Tests: `tools/run_tests.sh` -> 364 tests, 0 failed, smoke main/menu/lan ok; `python3 tools/check_repo.py` -> ok (241 assets). Golden replays regenerated twice, on purpose: the rules hash now includes the interoperability settings, then the 15% → 10% change.
- Balance (Riverside, normal vs normal):
  - EU vs America with doctrines: EU won 9 of 20.
  - With 15% interoperability: EU won 15 of 20 vs America and 11 of 20 vs North Korea.
  - With 10%: EU won 19 of 39 vs America (49%).
- Not verified:
  - Bridge attack and repair by touch on a real phone.
  - Personalities' win rates (only their settings are tested).
  - The AI doesn't blow up or repair bridges yet.
- Next: P3-04b jets and North Korea's airstrip, P3-13c, P3-23c more 1v1 maps (one with bridges as its feature), P3-10b tank obstacles.
- For the owner: none.

## 2026-11-28: P3-04a aircraft, P3-06 transports, P3-09 stealth, P3-10a mines, P3-13a hard AI, P3-14a LAN, anti-air (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P3-04a aircraft:** attack helicopters (America, UAE, EU) from an airbase; weapons with `ammo`; empty, they fly home, rearm and repair (`AirSystem`). Rifles, machine guns and autocannons can hit aircraft. **Anti-air vehicles** for all four factions; the AI counters aircraft with them.
  - **P3-06 transports:** garrisons work in vehicles: IFVs and the EU carrier take 2 squads, who ride along, fire from inside, can't be shot, and get out with "Unload".
  - **P3-09 stealth:** `StealthSystem`: hidden unless a detector (sniper team, recon drones) or a unit within 6 m sees them, or they fired. North Korea's infiltration team (stealthy, Sabotage) and America's sniper team.
  - **P3-10a minefields:** North Korea's walkable, hidden mines that go off once under an enemy ground unit (`MineSystem`).
  - **P3-13a hard AI:** thinks faster, more trucks, attacks sooner; beat normal 14–6 in 20 runs. Menu: Easy, Normal, Hard.
  - **P3-14a LAN:** 1v1 over ENet (`NetSession`): host or join by address, the host sends the match, batches and hashes cross, desync and disconnect notices. `smoke_lan.gd` runs two sessions over localhost in `tools/run_tests.sh`.
- Tests: `tools/run_tests.sh` -> 340 tests, 0 failed, and all three smoke tests (main, menus, LAN). `python3 tools/check_repo.py` -> ok (235 assets).
- Not verified: LAN between two real devices (Wi-Fi, phones); helicopters and transports with touch controls; balance with aircraft in the mix.
- Next: P3-11 destructible bridges, P3-12b EU doctrines, P3-04b jets, P3-14b LAN for more players, P3-18 localization.
- For the owner: please try a LAN game between two of your devices (Main menu, LAN game); the address to type is shown on the host.

---

## 2026-11-28: P3-03 superweapons, P3-08 capturable buildings, P3-25, faction fixes (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P3-03 superweapons:** one per faction (5,000 credits, rank 3, one each), built on building abilities: a 4-minute charge everyone sees under the top bar, then interceptable strikes anywhere. The AI builds and fires them. `BuildingLoader` split out of `ContentDb`.
  - **P3-08 capturable buildings:** oil field, solar farm, field hospital, data center, rail depot, cell tower. Infantry capture by standing next to them; enemies take them back. Placed mirrored on Riverside, Desert Crossroads and Frostwood; the AI captures them.
  - **P3-25:** `selection_controller.gd` split (`ArmedClicks`).
  - **Why the UAE and EU lost:** their logistics hubs had no free truck (America's and North Korea's do), so their early income ran at half speed; and the AI never counted unarmed support (medics, swarm trucks, jammers) and kept building it. Both fixed, with tests. The AI also now uses field repair and cyber defense.
  - **Balance:** after those fixes the new factions were too strong; trimmed in steps. Latest Riverside runs against America and North Korea: UAE about 40%, EU about 65% (15–20 games each, noisy).
- Tests: `tools/run_tests.sh` -> 321 tests, 0 failed (+ both smoke tests). `python3 tools/check_repo.py` -> ok (209 assets).
- Not verified: four-faction balance with large samples; superweapon and capture flow by touch on a phone.
- Next: P3-04 aircraft and airbases; P3-14 LAN multiplayer; P3-13 AI v2 (hard difficulty).
- For the owner: the four superweapons and six capturable buildings are first-pass designs from the docs; say if any effect should change.

---

## 2026-11-28: P3-12a EU, UAE mechanics (P3-02b/c/f), P1-30b, balance work (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P3-12a EU:** all four factions are now playable in skirmish. 13 units (with combat medics and a patrol fighter), 8 buildings, 5 powers, 3 upgrades, `eu_default`, placeholder art. New mechanics: healing auras (`HealSystem`: medics heal infantry 3%/s, trucks repair vehicles 1%/s), `repair_area` and `cyber_defense` power kinds. The AI keeps unarmed helpers (medics) in the middle of its army. `test_eu.gd`.
  - **UAE:** sovereign fund (P3-02b, `FundSystem`), swarm-drone truck (P3-02c, `LaunchSystem`: real drone units), special-forces abilities (P3-02f: `AbilitySystem`, USE_ABILITY, "Call Strike" and "Disable Building", HUD buttons, AI use).
  - **P1-30b:** the 72 "material is null" errors came from wreck darkening stacked on team-color duplicates; wrecks now swap surface materials (0 errors); the smoke test guards it.
  - **Balance (P2-11f):** America counters infantry with rocket artillery too; mixed groups move at their slowest member's pace (`SimMover.group_speed`). US vs North Korea on the same seeds moved from 15–25 to about even.
  - **UAE balance (P3-02g, open):** units now match North Korea's cost-efficiency and the AI mix leans on tanks and missile teams; still 7 wins of 40.
- Tests: `tools/run_tests.sh` -> 303 tests, 0 failed (+ both smoke tests). `python3 tools/check_repo.py` -> ok.
- Not verified: four-faction balance beyond the runs above; the EU AI has not been measured against the others (P3-12d); a real-GPU check of the wreck fix.
- Next: P3-12d/P3-02g balance with AI runs; P3-25 split `selection_controller.gd`; P3-03 superweapons; P3-04 aircraft.
- For the owner: determinism hash is now 789762363 (group speed). The UAE wins only about 1 game in 6 against the AI factions so far.

---

## 2026-11-27: P3-02a UAE base roster, P1-30b bisect, HUD split (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P3-02 split** into a–g in the backlog. **P3-02a:** the UAE is playable in skirmish. 12 units (engineer, contracted truck, rifle squad, missile team, special forces as a spotter, presidential guard unlock, desert raider, 8x8 IFV, tank, rocket launcher, laser vehicle, recon drone), 8 buildings, 9 weapons, 3 upgrades, 4 powers (satellite pass, 24-drone swarm strike, guard unlock, 4-missile stand-off strike) and the `ae_default` AI preset. Placeholder art for all 20 from the Blender specs, including two new wheeled options: `gun` (turreted 8x8) and `hmg` (open buggy). The menu has "You" and "Enemy" side by side; any faction can face any other. `ai_matches.gd` takes `vs=<f1>,<f2>`.
  - `test_factions.gd`: every playable faction has a start kit, an AI preset that only uses its own content, a way to build every unit, and powers in tiers 1 and 3; the UAE AI builds and fights against North Korea; its strike powers launch 24 drones and 4 missiles.
  - `hud.gd` split (438 → 258 lines): `CommandMenus`, `SelectionText`.
  - **P1-30b bisect:** the 3,300-frame `ai_duel` render logs the same 72 "material is null" errors with particle effects disabled, so particles are not the cause; the count is the same both times, so it follows game events.
  - **Balance (P2-11f):** with and without crushing, all 20 paired Riverside seeds had the same winner, so crushing did not cause the North Korea lean. Since the formation fix North Korea won 58 of 80 Riverside faction games. Desert Crossroads mirror runs with crushing: west 20, east 20.
- Tests: `tools/run_tests.sh` -> 279 tests, 0 failed (+ both smoke tests). `python3 tools/check_repo.py` -> ok (143 assets).
- Not verified: UAE balance (P3-02g); the UAE AI loses its first infantry to North Korea's early raids on Twin Ridge.
- Next: P2-11f (North Korea 72% on Riverside since the formation fix), P1-30b (bisect wrecks, status bars, team colors next), P3-02b sovereign fund.
- For the owner: the UAE uses working names only ("8x8 Infantry Fighting Vehicle", "Desert Raider"); real-world class names stay out of the game.

---

## 2026-11-27: P3-23a biomes and two maps, P3-07 crushing (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P3-23 split** into a–d in the backlog. **P3-23a:** maps pick a `biome` (temperate, desert, winter). The view takes ground, water and house colors and the obstacle style from `Biomes`: rocks, sandstone mesas, or pine forests (two MultiMeshes for all trees). Obstacle drawing moved from `main.gd` to `MapFeaturesView`.
  - **Desert Crossroads** (bases in the south, a mesa block between them, an oasis town on the northern road) and **Frostwood** (forest lanes, a logging village between the northern bases, a frozen lake). Both 256 m, mirrored, offered for skirmish; `test_maps.gd` now checks reachability (including every house) on every skirmish map. Base-to-base paths are mirror images on all three maps.
  - **P3-07:** `CrushSystem` (after the spatial index, before combat): main battle tanks run down enemy infantry touching their front while they move, 100% of max hp per second (`crush_percent_per_s` in rules.json; the damage matrix's `crush` row limits it to infantry). Golden replays and the determinism hash regenerated (crushing is in the rules hash): new hash 303367140.
- Tests: `tools/run_tests.sh` -> 272 tests, 0 failed (+ both smoke tests). `python3 tools/check_repo.py` -> ok.
- AI runs on the new maps (40 each, before crushing): Frostwood west 19, east 20; America 13–7 in faction games. Desert Crossroads east 25, west 15; North Korea 15–5. Within noise for 20–40 games, but logged in P2-11f with a recheck.
- Not verified: frame rate of the forest maps on a phone (trees are MultiMeshes, so the draw-call count stays small); how crushing feels with touch controls.
- Next: P2-11f balance recheck with crushing (batch running), then P1-30b renderer errors, then P3-02 UAE.
- For the owner: the determinism hash changed again on purpose (crushing). Screenshots of the new maps: `docs/screenshots/maps/`.

---

## 2026-11-27: P2-11e, P3-22, P3-05, P3-20, P2-12b: balance, save/load, garrisons, colorblind colors, side fairness (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P2-11e:** America's rocket artillery sat idle because its recon drones hovered over the army; spotters now fly 30 m ahead toward the target while the army attacks, and America keeps 3. Riverside went from about 85% North Korea to 23–17.
  - **P3-22 (v1):** "Save game" in the pause menu and "Load game" in the main menu. A save is the replay plus the state hash; loading fast-forwards behind a progress label and warns if the hash differs.
  - **P3-05 (v1):** infantry garrison town houses (now neutral buildings), bunkers and trench lines: +5 m range inside, can't be targeted, thermobaric weapons clear them, a destroyed building throws them out hurt. Right-click to enter, "Exit all" to leave. The AI holds up to 2 houses on its half.
  - **P3-20 (part):** "Colorblind-safe team colors" setting (Okabe-Ito palette).
  - **P2-12b:** the west won about 64% of same-faction matches on Riverside. Cause: move orders filled their formation grid west to east whichever way the army went. The grid now fills from the side facing the destination; mirror runs are west 43, east 35 (55%). New determinism hash: 545746504 (golden replays regenerated for this change). `ai_matches.gd` labels sides correctly with `flip`.
- Tests: `tools/run_tests.sh` -> 267 tests, 0 failed (+ both smoke tests). `python3 tools/check_repo.py` -> ok.
- Not verified: save/load on a phone (loading a long match fast-forwards it; time it on a low-end device); garrison controls with touch.
- Next: P3-23a biomes and new maps (in progress), then P3-07 crushing, then P2-11f (faction balance re-check: North Korea 26–14 in the latest Riverside batch).
- For the owner: the determinism hash changed on purpose (formation fix); CI compares against the new value in `game/data/determinism_check.json`.

---

## 2026-11-27: P2-11d, P2-15, P2-16, P2-17, P2-18: refactor, art export, infantry animation, UI and audio passes (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P2-11d:** `sim_world.gd` (790 → 346 lines) and `content_db.gd` (710 → 412) split into helpers: `WorldCommands`, `WorldSpawn`, `WorldPlacement`, `WorldDamage`, `SpatialIndex`; `UnitLoader`, `MapLoader`, `PowerLoader`. No behavior change: golden replays, content hash and determinism hash unchanged.
  - **P2-15:** `tools/export_blend.sh` exports hand-made `art_source/<category>/<id>.blend` (+ a provenance `.json`) to the same outputs as the placeholders and records the artist in the manifest; refuses files without provenance, an allowed license or a `team_color` surface. Self-test: `tools/test_export_blend.sh` (passes with Blender 5.3).
  - **P2-16:** shared infantry rig (`blender/sf_rig.py`, armature `squad_rig`, bones per soldier) with 9 generated animations; all 7 infantry models rebuilt. `InfantryAnimator` drives an `AnimationTree` from sim state; soldiers now fall and lie still instead of flattening. Screenshots: `docs/screenshots/infantry/`.
  - **P2-17:** `UiTheme` (dark olive panels, steel-olive frames, amber highlights) with the OFL font Inter, set on the window and on the HUD layer's controls (a `CanvasLayer` stops theme inheritance). Command-grid buttons are 88×80 with icon, name, cost and an amber hotkey tag. Screenshots: `docs/screenshots/ui/`.
  - **P2-18:** 9 new generated sound effects (alerts, active protection, jamming, radio acknowledgements) wired to sim events with rate limits, and an original generated music track (`tools/gen_music.py`, 80 s loop) played by `MusicPlayer`.
  - Dev options for screenshots: `--select=<def_id>`, `--open=pause|settings|commander`.
- Tests: `tools/run_tests.sh` -> 253 tests, 0 failed. `python3 tools/check_repo.py` -> ok (103 assets).
- Not verified: the music and sounds were checked by level and length only (no listening here); the UI on a real phone; real-GPU rendering of the rig.
- Next: finish P2-11e (Riverside balance); P1-30b (renderer "material is null" errors).
- For the owner: listen to `game/assets/audio/music/main_theme.ogg` and say if the style fits; it can be regenerated with different settings.

---

## 2026-11-27: P2-12 Map "Riverside", gameplay video and phase screenshots (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Riverside** (`riverside`): a 256 m 1v1 map, exactly mirrored across x = 128. A river runs north-south through the middle with two bridges 116 m apart, a small town sits on both banks between them, and farmland with hedgerows and copses fills the rest. Per side: a safe supply site, two farm expansions and a contested site in the town square. It is the default skirmish map; the menu has a map button.
  - Map format: `terrain_gen.channels` (carved river with sloped banks), `terrain_gen.mirror_x` (exact mirrored heights), `civilian_buildings_m` (blocking houses), `bridges_m` (view-only decks), `skirmish`. The view draws water, bridge decks and houses, and turns river banks to mud.
  - AI: at most 2 unarmed recon drones at once (`max_spotters`), and an army that hasn't grown for 90 s attacks without a full wave (a Twin Ridge duel deadlocked without it).
  - Fix: the pause/end screen, settings screen, commander panel and other overlays under the HUD kept a zero size (anchors set without offsets), so the end screen sat in the top-left corner with no shade. The menu smoke test now checks their size. The main menu's spacing was tightened so the new map row fits 720p.
  - Gameplay video tools: `--director` (camera follows the fighting, tours the bases when quiet, saves a screenshot every few game seconds, quits after the end screen), `--seed=`, `--speed=`, `--side=`, `--watch=<map>`, `--camera=`, and `--reveal` (now also shows every unit). Recipe in `docs/08-testing-and-qa.md`.
  - Media: Blender rebuilt every placeholder model and icon from source; the icons came out pixel-identical and the models structurally identical, so they were not recommitted. A 2:36 gameplay video (Riverside, North Korea's side, 3× speed, phase captions) and one screenshot per phase are in `docs/screenshots/gameplay_phases/`; the video stays out of the repo (27 MB).
- Result: Riverside side fairness over 80 runs: west 42, east 38 (52.5%). North Korea won 68 of 80 there, a balance problem logged as **P2-11e** with its cause (America's vehicle depot is starved by the barracks spending first).
- Tests: `tools/run_tests.sh` -> 247 tests, 0 failed (new `test_maps.gd`, AI drone-cap and stall tests, overlay size checks). `python3 tools/check_repo.py` -> ok. The determinism check is unchanged (3445782503).
- Not verified: touch play on a phone; the houses can't be garrisoned yet; Riverside's look with real art.
- Next: P2-11e (Riverside balance; a "save for the most-needed unit" change is drafted), then P2-11d (split `sim_world.gd` and `content_db.gd`).
- For the owner: watch the video and look through `docs/screenshots/gameplay_phases/`. On Riverside the computer playing America loses most games until P2-11e is done.

---

## 2026-11-27: P2-11c Faction balance and side fairness (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - AI play: recon drones (spotters) now move with the army, so America's rocket artillery has spotters; units still in a factory queue count toward the mix; both AIs think on the same tick.
  - Mirror matches (same faction on both sides) showed America-vs-America went to the west 8 of 8, North Korea-vs-North Korea to the east 8 of 8. Two causes:
    - Buildings with an odd width (most of them) snapped 2 m east of the requested point, so the east base was never a true mirror. `footprint_origin` is now an instance method that rounds ties toward the map middle; exit-cell ties do the same.
    - The AI had no randomness, so every seed replayed nearly the same game. Each AI now has its own seeded `SimRng`: wave size ±1, first attack ±15 s, a little unit-mix and target noise.
  - `ai_matches.gd` gained `seed=<first>` and `stats` (units produced and lost per player).
- Result (Twin Ridge, normal vs normal):
  - Canonical 40 runs (seeds 1000+): America 18, North Korea 20, 2 unfinished; east side 22 of 38.
  - 120 runs (seeds 1000, 2000, 3000): America 67, North Korea 49 (58%); east 62, west 54 (53%).
  - Mirror matches after the fix: west 24 of 40.
  - A 40-run sample swings about ±8%, so the 55%/60% rules need the larger runs to judge.
- Golden replays and the determinism check were regenerated (building placement changed on purpose). The phone should now show **3445782503**.
- Tests: `tools/run_tests.sh` -> 240 tests, 0 failed (new `test_fairness.gd`). `python3 tools/check_repo.py` -> ok.
- Not verified: human play; matches mostly end in 4 to 6 minutes, so the late game (powers, upgrades) barely affects these numbers.
- Next: P2-12 (map "Riverside"); P2-11d (split `sim_world.gd`, now about 790 lines).
- For the owner: the determinism-check number is now 3445782503. America leans slightly stronger over 120 runs (58%); I left unit numbers alone, since final tuning comes from playtests (P2-20).

---

## 2026-11-26: P2-11b West-side advantage found and removed (Claude Code, branch claude/phase-0-wrapup)
- Done: tested the suspects one at a time with `ai_matches.gd`.
  - On a flat, exactly mirrored copy of the sandbox, the west player still won 20 of 26, so map asymmetry was only part of it.
  - The AI's building-spot search tried east first: toward the front for the west base, toward the map edge for the east base. It is now mirrored for a base on the east half.
  - The mirrored map became a real skirmish map, **Twin Ridge** (`twin_ridge`), now used by the skirmish menu, `skirmish_vs_ai` and `ai_duel`. The sandbox stays as the developer test map.
- Result: 40 runs on Twin Ridge, normal vs normal, half with the factions swapped. Each side won exactly 20 (passes the 55% rule). But North Korea won all 40 from either side: a faction balance issue, logged as **P2-11c** with suspects.
- The determinism check plays the AI duel, which now uses Twin Ridge, so its hash changed again: the phone should show **3797961381**.
- Tests: `tools/run_tests.sh` -> 236 tests, 0 failed.
- Next: P2-11c (balance), P2-12 (map "Riverside").
- For the owner: the determinism-check number is now 3797961381.

---

## 2026-11-26: P2-11 Skirmish AI v1 (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Difficulty:** easy and normal, chosen in the main menu ("Computer: Normal"). Easy thinks half as often, attacks a minute later with bigger waves, and doesn't counter-build or research.
  - **Counter-building:** the AI counts the enemy units it can see by armor class and adds weight to its preset's `counters` (anti-tank teams against armor, IFVs against infantry, the laser or EW vehicle against drones).
  - **Commander powers:** it spends points in `power_priority` order and aims them: strikes at the biggest visible enemy group (precision rockets only at spotted points), reveals and sweeps at the enemy base, jamming and wingmen at enemy groups, decoys in front of its own base.
  - **Research:** it buys its preset's upgrades.
  - Presets now build drone and air-defense buildings and field the wider slice roster. Code: `game/src/ai/ai_strategy.gd`.
- **Fairness fix:** fire is now simultaneous within a tick: a unit killed during combat still gets its shot, so lower entity ids (the player who spawned first) don't win every even trade. A new combat test proves it.
- **AI-vs-AI results** (`tests/tools/ai_matches.gd`, results in `build/ai/results.json`): normal vs normal, the west player won 8/8; with factions swapped, the west player still won 6/6; normal vs easy, normal won 6/6. So there is a strong **west-side bias** that is not faction balance. Logged as P2-11b with suspects (the sandbox map isn't mirrored, the AI's base layout favors the west, think order).
- The determinism check plays an AI duel, so its hash was regenerated: the phone should show **2376107880**.
- Tests: `tools/run_tests.sh` -> 236 tests, 0 failed (new AI tests for difficulty, counters, powers and research; simultaneous-fire combat test).
- Not verified: how the AI feels to play against.
- Next: P2-11b (the west-side bias), then P2-12 (map "Riverside").
- For the owner: the determinism-check number is now 2376107880.

---

## 2026-11-26: P2-10 Slice content data (Claude Code, branch claude/phase-0-wrapup)
- Done: every America and North Korea slice unit and building carries the first-pass numbers from `docs/design/vertical-slice.md`, marked "first-pass numbers" in its data. New `test_slice_data.gd` reads the doc's tables and checks every unit (cost, hp, armor, speed, weapon type, damage, splash, range, reload) and building (cost, hp, power) against `game/data`, so the two can't drift apart. The loader now also rejects a minimum range at or above the range, a splash edge outside 0–100%, endurance on non-flyers, and units without vision (except decoys).
- The test found one real mismatch: North Korea's infantry squad used America's rifles (12 damage instead of 10). It now has its own `kp_assault_rifles`. That changes fights, so the golden replays and the determinism-check hash were regenerated; the phone check now expects **122369364**.
- Tests: `tools/run_tests.sh` -> 232 tests, 0 failed.
- Not verified: balance (that's for playtests).
- Next: P2-11 skirmish AI v1.
- For the owner: the determinism-check number changed to 122369364.

---

## 2026-11-26: P2-09b Power bar and commander tree UI (Claude Code, branch claude/phase-0-wrapup)
- Done: a power bar under the top bar. Its "Commander" button shows unspent points and opens the commander panel (the faction's tree grouped by rank, with Choose buttons). Each chosen power gets a button with its cooldown; targeted powers wait for a click or tap on the map (crosshair cursor), others fire at once. While an enemy cyberattack is on, the minimap shows "SIGNAL LOST". Works with mouse and touch.
- Tests: `tools/run_tests.sh` -> 229 tests, 0 failed; smoke_main chooses a power in the panel, uses it from the bar with a map click, checks the cooldown, and checks the blinded minimap. Checked on a real render: the bar sits clear of the top bar.
- Not verified: on a phone; with many powers the bar can reach the F1 help text (P2-17 UI pass).
- Next: P2-10 slice content data, then P2-11 skirmish AI v1 (it should use powers).
- For the owner: none.

---

## 2026-11-26: P2-09a Commander powers in the sim (Claude Code, branch claude/phase-0-wrapup)
- Done: commander powers are data (`game/data/powers/`). Rank gives points (rank N = N powers); a power's tier is the rank needed to choose it. New commands CHOOSE_POWER and USE_POWER with cooldowns. Powers:
  - America: Satellite Recon Pass (reveals 35 m for 20 s and counts as a kill-chain spotter), Precision Rocket Strike (3 guided rockets, only at a spotted point), Drone-Wingman Patrol (2 armed jets patrol for 60 s), Cyberattack (enemies "blinded" for 30 s), and an unlock for the Special Recon Team.
  - North Korea: Recon Drone Sweep (a drone crosses the map through the point), Reserve Call-Up (3 free squads at the HQ), Rocket Barrage (24 scattered heavy rockets, interceptable), GPS Jamming (a 40 m jamming zone for 20 s), an unlock for the Artillery Spotter Officer, and the rank-5 Decoy Deployment (6 decoy tanks).
  - Powers build ordinary entities: strikes, units, and short-lived untargetable "sensors" for reveals, sweeps and jamming. Timed entities expire on their own.
  - Three new units with placeholder models: Wingman Drone, Special Recon Team and Artillery Spotter Officer. The two officers/teams are spotters and need their unlock before barracks can train them.
- Tests: `tools/run_tests.sh` -> 229 tests, 0 failed (new `test_powers.gd` covers every power, points, tiers, cooldowns, unlocks and determinism); golden replays unchanged.
- Not verified: there is no power bar yet, so players can't use powers in a match. That is P2-09b, next.
- For the owner: none.

---

## 2026-11-26: P2-08 Decoys (Claude Code, branch claude/phase-0-wrapup)
- Done: decoys are units with `"decoy_of"` (the unit they imitate) and 1 hp. North Korea gets an inflatable **Decoy Tank** that uses the real tank's model. Enemies see and shoot it as a real tank until one of their units comes within 15 m or one of their recon drones flies within 12 m; from then on that team ignores it. Revealing is per team and permanent. The owner sees their decoys translucent, and so does an enemy who has seen through one. New `DecoySystem`.
- Tests: `tools/run_tests.sh` -> 214 tests, 0 failed (new `test_decoys.gd`: data, enemies waste a shot and one hit kills, close units see through and stop shooting, recon flyover reveals, far drones don't, per-team reveal, determinism); golden replays unchanged.
- Not verified: nothing deploys decoys in play yet (P2-09's North Korea power will).
- Next: P2-09 commander power tree (ranks 1–3, America and North Korea), which also launches strikes and decoys.
- For the owner: none.

---

## 2026-11-26: P2-07 Interceptable strikes (Claude Code, branch claude/phase-0-wrapup)
- Done: missiles and strike jets are now sim entities (armor class "aircraft") defined in `game/data/strikes/` (guided rocket, heavy rocket, strike jet). `StrikeSystem.launch()` sends one in from the map edge on the launcher's side; on arrival it delivers its payload (a jet drops 4 bombs and flies home; a missile ends). Air-defense sites can shoot them down, but now carry a limited interceptor stock (4, one back every 15 s). Strikes can't be selected and don't keep a player alive for victory. The view draws them as simple missile and jet shapes at altitude; missiles dive at the end.
- Tests: `tools/run_tests.sh` -> 208 tests, 0 failed (new `test_strikes.gd`: data, missile hits, jet bombs and leaves, air defense shoots down and spends stock, stock runs out and refills, victory, determinism); golden replays unchanged.
- Not verified: nothing launches strikes in play yet; the commander powers in P2-09 will.
- Next: P2-08 decoys, then P2-09 commander powers.
- For the owner: none.

---

## 2026-11-26: P2-06 Active protection and cage armor (Claude Code, branch claude/phase-0-wrapup)
- Done: America's tank carries 2 active-protection charges. When a guided anti-tank missile or loitering munition comes within 12 m, a charge fires and destroys it 90% of the time (`SimRng`); charges reload one every 20 s. North Korea's tank has cage armor: the first 2 drone hits (loitering munitions, or anything fired by a drone) do 25% damage. The IFV kits from P2-05 use the same rules. Interceptions flash and make a sound. New `ProtectionSystem` (recharge after combat), `drone_attack` weapon field, `aps_charges` and `cage_hits` unit fields.
- Golden replays and the determinism-check hash were regenerated: tanks now carry protection state, which is part of the state hash. Fights in those replays use only cannons and rifles, which active protection ignores, so the outcomes are the same. The phone determinism check now expects **4002681017**.
- Tests: `tools/run_tests.sh` -> 201 tests, 0 failed (new `test_protection.gd`: data, about 90% interceptions with one charge each, no charges no interception, reload, unguided shots ignored, cage only on the first drone hits, loitering munitions count as drone hits, IFV kit, determinism).
- Not verified: balance.
- Next: P2-07 interceptable strikes.
- For the owner: the determinism-check number for the phone test changed to 4002681017.

---

## 2026-11-26: P2-05 Upgrades system (Claude Code, branch claude/phase-0-wrapup)
- Done: upgrades are data (`game/data/upgrades/`). **Global** upgrades are researched at a building (costs credits, takes time, half speed on low power) and apply to every matching unit, existing and future. **Per-unit kits** are bought for selected units. Effects: speed, health, damage, range and vision percentages, plus active-protection charges and cage hits (used by P2-06). Requirements: buildings, commander rank, faction. Six slice upgrades:
  - America: Self-Driving Logistics (rank 5), Composite Armor, and an Active Protection Kit for the IFV.
  - North Korea: Reactive Armor, Extended-Range Shells, and a Cage Armor Kit for the IFV.
- Controls and view: a selected building shows its research buttons (with progress), and selected units show kit buttons in the top row of the grid. Model parts named `upg_*` stay hidden until owned; the two IFVs were rebuilt with kit parts.
- Tests: `tools/run_tests.sh` -> 193 tests, 0 failed (new `test_upgrades.gd`: loading, research time, cost and effects on old and new units, rules, low power, kits per unit, building requirement, range, round trip, determinism); smoke_main buys a kit through the grid and checks the part appears.
- Not verified: balance and button text length on phones.
- Next: P2-06 active protection and cage armor.
- For the owner: none.

---

## 2026-11-26: P2-04 Kill chain (Claude Code, branch claude/phase-0-wrapup)
- Done: America's rocket artillery now fires guided rockets that need a spotter: beyond its own 40 m sight it only fires at targets a friendly spotter (the recon drone, for now) can see. A tank seeing the target isn't enough. If the spotter dies, is jammed or is spoofed, rockets already in the air lose guidance and fly to the last known point. New `spotter` (units) and `needs_spotter` (weapons) data fields and a `KillChainSystem`.
- Fixed along the way: jammed drones were drifting at full speed (a new drift point every time they reached the last one); they now drift one 2 m step a second and hover in between.
- Tests: `tools/run_tests.sh` -> 184 tests, 0 failed (new `test_kill_chain.gd`: data, no spotter no fire, spotted targets hit at 100 m, own sight needs no spotter, jammed spotters don't count, guidance lost when the spotter dies, determinism). The audio test now expects the missile sound for the guided rocket pod.
- Not verified: balance; there is no UI hint yet showing which targets are spotted (a P2-17 UI pass item).
- Next: P2-05 upgrades system.
- For the owner: none.

---

## 2026-11-26: P2-03 Jamming fields and spoofing (Claude Code, branch claude/phase-0-wrapup)
- Done: North Korea's EW vehicle now projects a 40 m jamming field (shown as a purple ring). Enemy drones inside lose control: they hover and drift, can't fire, ignore orders, and crash if their endurance runs out before they drift clear. Guided missiles fired at targets inside a hostile field lose lock half the time and scatter 4–10 m (deterministic `SimRng`). Fiber-optic drones are immune. The vehicle's **Spoof** button (then click a point up to 70 m away, every 30 s) sends enemy drones in a 25 m area to random points for 5 s; armed ones attack a random nearby entity, which can be their own side. New `SimJammer` component, `JammingSystem`, and a `SPOOF` command. Jammer state is hashed only where it exists, so golden replays still match.
- Tests: `tools/run_tests.sh` -> 177 tests, 0 failed (new `test_jamming.gd`: data, loss of control, own side and range, crash, no firing, fiber-optic immunity, about half of guided shots lose lock, unguided unaffected, spoof radius, range and cooldown, spoofed friendly fire, determinism, command round trip); smoke_main checks the Spoof button end to end.
- Not verified: balance; how the ring reads at phone size.
- Next: P2-04 kill chain (America's long-range weapons need spotters).
- For the owner: none.

---

## 2026-11-26: P2-02 Counter-drone weapons (Claude Code, branch claude/phase-0-wrapup)
- Done: three counter-drone weapon kinds. The laser (America's laser vehicle) is a single-target, drone-only weapon drawn as a cyan beam. A new `cone_deg` field makes microwave emitters (`hpm_emitter`) hit every drone inside a cone. An airburst gun (`cuas_airburst_gun`) uses splash against drone groups. Splash now only hurts what a weapon can target, so artillery no longer damages drones flying over its impact point. The microwave and the gun are weapon data for the Phase 3 rosters (UAE, EU); no slice unit carries them yet.
- Tests: `tools/run_tests.sh` -> 166 tests, 0 failed (new `test_counter_drone.gd`); golden replays unchanged.
- Not verified: balance.
- Next: P2-03 jamming fields and spoofing (North Korea's jamming vehicle).
- For the owner: none.

---

## 2026-11-26: P2-01 Drone flight, endurance and return (Claude Code, branch claude/phase-0-wrapup)
- Done: Phase 2 started at the owner's request. Drones now fly: they take a straight line over rocks and cliffs and don't push or get pushed by ground units. Each drone has an endurance (America's recon drone 90 s, North Korea's 120 s). At 20% it flies back to the building that made it, ignoring other orders, and recharges there (full in 10 s); docked drones settle onto the pad in the view. Without a launcher, a drone crashes when its endurance runs out. New `SimDrone` component and `DroneSystem` (after `OrderSystem`). Drone state is hashed only for drones, so the golden replays still match.
- Tests: `tools/run_tests.sh` -> 161 tests, 0 failed (new `test_drones.gd`: data, straight flight over a wall, no pushing, crash, return and recharge, returning drones ignore orders, produced drones remember their launcher, determinism).
- Not verified: how it feels in play; the endurance isn't shown in the HUD yet (comes with the P2-17 UI pass).
- Next: P2-02 counter-drone weapons, then P2-03 jamming.
- For the owner: none.

---

## 2026-11-26: Owner decisions applied: name, factions, art direction (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **Name:** the game is now **Project Zero Hour** everywhere (menu, project, Android package `io.github.jamonlineph.projectzerohour`, build file names, docs, credits). A trademark and store-name check (P0-10) is still required before any store release, because "Zero Hour" is also the name of the game this one is inspired by (see Q-1).
  - **Factions:** America (`us`), the UAE (`ae`), North Korea (`kp`) and the EU (`eu`) replace the China, Russia and Irregulars drafts. New faction designs, rosters, buildings, superweapons and power trees in `docs/design/`. The Russia slice roster became North Korea's (`ru_*` ids renamed to `kp_*`, models and icons rebuilt with the new palette), so the vertical slice is **America vs North Korea**. The UAE and the EU are designed and scheduled for Phase 3 (P3-02, P3-12).
  - **Art direction:** "classic 2000s military RTS look" in `docs/04-art-pipeline.md`, with the originality boundary spelled out (nothing traced or recreated from other games).
  - Golden replays and the determinism-check hash were regenerated, because unit ids are part of the state hash. Behavior did not change; only the ids did.
- Tests: `tools/run_tests.sh` -> 153 tests, 0 failed; `python3 tools/check_repo.py` -> ok.
- Not verified: the in-game menu title on a real screen.
- Next: same as before: device checks (owner), then Phase 2.
- For the owner: Q-2, Q-4, Q-5 and Q-7 are still open. The determinism check's expected value changed with the ids: the phone should now show the hash in `game/data/determinism_check.json`.

---

## 2026-11-26: P1-36 and P1-37 code parts (Claude Code, branch claude/phase-0-wrapup)
- Done:
  - **P1-36:** the project falls back to the OpenGL (Compatibility) renderer on devices without Vulkan (`rendering_device/fallback_to_opengl3`). Settings has a quality preset (Low: 67% resolution, no shadows, 30 fps; Medium; High). On first run, devices on the fallback renderer or with under about 4.5 GB of memory start on Low.
  - **P1-37:** Settings > Developer > "Determinism check" plays a fixed AI-vs-AI match (`data/determinism_check.json`: ai_duel, seed 7, 1,800 ticks) and shows whether its final state hash equals the desktop's (2876121879). A unit test keeps the stored hash honest; `tools/regen_golden_replays.sh` updates it with the golden replays.
- Tests: `tools/run_tests.sh` -> 153 tests, 0 failed; smoke_menu runs the in-game determinism check and gets "Match".
- Not verified, and how the owner can finish both tasks:
  1. Install the debug APK from the latest CI run (Actions > newest run > artifact "android-debug-apk") on a phone.
  2. Open Settings > Developer > Determinism check > Run. "Match: 2876121879" means P1-37 passes; write the phone model and result in PROGRESS. "MISMATCH" means the sim differs on ARM; open an issue with the number shown.
  3. On a low-end phone, play a skirmish for 5 minutes on the Low preset and note whether it stays smooth (30 fps or better). That is P1-36's check.
- Next: P0-12, P0-13 and P0-15 device checks (owner), then P1-EXIT. Device-free Phase 2 work can start meanwhile.
- For the owner: the device steps above, plus Q-1 to Q-7.

---

## 2026-11-26: P1-24b Guard and patrol orders (Claude Code, branch claude/phase-0-wrapup)
- Done: two new sim orders and commands. PATROL attack-moves to the far end and back, forever; each unit patrols between its own start and the place it reached, and stops to fight on the way. GUARD keeps armed units within 6 m of an own or allied unit or building, attacks the nearest visible enemy within 25 m of it (chasing only inside that radius), and ends when the ward dies. Controls: G then click (or the Guard button) to guard; the Patrol button then click; radial menu "Patrol here" and "Guard this"; right-click cancels a pending order. The patrol's far end only enters the state hash while a unit patrols, so golden replays recorded earlier still match.
- Tests: `tools/run_tests.sh` -> 150 tests, 0 failed (new `test_orders.gd`: back and forth, fights on the way, guard follows, guard attacks only near its ward, ends when the ward dies, can't guard an enemy, command round trip, determinism); smoke_main orders a guard and a patrol through the real click path.
- Not verified: on a phone.
- Next: P1-30b (renderer errors under software OpenGL); then the Phase 1 checks only the owner can do.
- For the owner: none.

---

## 2026-11-26: P1-30 Terrain and map format v1 (Claude Code, branch claude/phase-0-wrapup)
- Done: maps are folders (`game/data/maps/<id>/map.json` plus `height.r16`, raw 16-bit heights, one per 2 m cell). The sim gets integer heights; a cell more than `max_step_cm` above a neighbor is an impassable cliff edge, and cells under `water_level_cm` are water. `TerrainView` builds the ground mesh from the same heights (colored by slope and height, darkened by fog). Units, rocks, effects, move markers and the placement ghost sit on the terrain, and mouse and touch picking follow the hills. The sandbox is now a map folder with gentle hills and raised rocks inside its obstacle rectangles, so passability is unchanged (golden replays still match). `tools/make_heightmap.py` builds `height.r16` from `terrain_gen` in `map.json`.
- Tests: `tools/run_tests.sh` -> 142 tests, 0 failed (new `test_terrain.gd`: loader, exact scaling, bad file size, cliffs, water, sandbox passability unchanged, terrain mesh equals sim heights); smoke_main checks every unit stands on the drawn terrain.
- Not verified: hills steep enough to matter in play (the sandbox's are gentle on purpose); splat textures and props are not in yet.
- Found while rendering: renderer errors "material is null" late in long matches under software OpenGL. Logged as P1-30b with reproduction steps.
- Next: P1-24b guard and patrol, P1-30b, then the owner-only Phase 1 checks (P0-12, P0-13, P0-15, P1-36, P1-37, P1-EXIT).
- For the owner: none new.

---

## 2026-11-26: First real renders; P1-28 Effects; P1-29 Audio (Claude Code, branch claude/phase-0-wrapup)
- **First real look at the game.** A Godot build with OpenGL now runs on this machine through a virtual display and Mesa's software renderer, so the game was rendered for the first time (`docs/screenshots/`). New `--screenshot=<file>` option (`DevCapture`); how-to in `docs/08-testing-and-qa.md`. What it showed, and the fixes:
  - Colors were washed out to near white. Blender palette colors were being treated as linear; `sf_common.get_material` now converts them from sRGB, and all 35 models were rebuilt. Scene ambient light and sun were also turned down.
  - The camera started away from the base; it now starts on the player's HQ.
  - The F1 help ran off the screen; it now wraps.
  - Since P1-32, `-- --scenario=<id>` no longer skipped the menu (the menu became the main scene). The menu now honors it again.
  - A custom-cursor texture leaked at exit; it is released when the match closes.
- **P1-28 effects:** `CombatEffects` keeps pools of particle effects (muzzle flash, explosion sized by splash radius, smoke, death blast) and tracers for instant weapons, driven by sim events. Nothing plays where the player can't see. Battery saver halves particle counts. New perf scenario `effects_50` (50 explosions a second).
- **P1-29 audio:** audio buses (Master, Music, SFX, UI, Voice), a pool of 3D sound players with a per-sound rate limit, and 11 original placeholder sounds synthesized by `tools/gen_sounds.py` (weapons by type, explosions, UI click, unit acknowledgement, construction complete). The Settings volume sliders now work.
- Tests: `tools/run_tests.sh` -> 134 tests, 0 failed (new `test_audio.gd`); smoke_main checks that combat plays effects and sounds.
- Not verified: effects and sounds on a phone; how the synthesized sounds feel (they are rough placeholders); lighting under the Mobile renderer (the screenshots use Compatibility).
- Next: P1-30 terrain and map format, then P1-24b guard and patrol.
- For the owner: look at `docs/screenshots/` and say whether the look is heading the right way (Q-6).

---

## 2026-11-26: P1-24 Touch controls (Claude Code, branch claude/phase-0-wrapup)
- Done: a touch bar above the minimap with Clear, a Box toggle (one-finger drag selects instead of panning) and group buttons 1–5 (tap selects, tap twice jumps the camera, hold 0.5 s stores; each shows its size). Holding a finger still for 0.6 s opens a radial menu with the orders that fit the selection: attack-move here, move here, stop, hold, rally here. Touch gestures moved out of `SelectionController` into `TouchGestures`. Guard and patrol need new sim orders, so they became P1-24b.
- Tests: `tools/run_tests.sh` -> 129 tests, 0 failed; smoke_main drives the group buttons, Clear, box mode, the long press and the radial menu through the real code paths.
- Not verified: on a real phone (button sizes, the 0.6 s hold, notches). That check belongs to P0-12.
- Next: P1-28 effects, P1-29 audio, P1-30 terrain.
- For the owner: when you try the APK, check that the touch bar is reachable with your thumb and that the long press feels right.

---

## 2026-11-26: P1-35 Settings (Claude Code, branch claude/phase-0-wrapup)
- Done: a Settings screen, reached from the main menu and the pause menu, with render scale, frame-rate limit (30/60/unlimited), shadows, battery saver (30 fps, lower resolution, no shadows), interface size, edge panning, key rebinding (a key already in use is swapped) and volume sliders. Every change applies at once and is saved in `user://settings.cfg` (`GameSettings`). Tests use scratch files, never the player's settings.
- Tests: `tools/run_tests.sh` -> 129 tests, 0 failed (new `test_settings.gd`); smoke_menu opens Settings from both menus and checks that battery saver applies and is saved.
- Not verified: how the screen looks on a phone; volume sliders do nothing until the audio buses exist (P1-29).
- Next: P1-24 touch controls, then P1-28 effects and P1-29 audio.
- For the owner: none.

---

## 2026-11-26: P1-23 Desktop controls (Claude Code, branch claude/phase-0-wrapup)
- Done: control groups (Ctrl+1–9 store, 1–9 select, twice quickly centers the camera, Shift+1–9 adds), camera bookmarks (Ctrl+F5–F8 save, F5–F8 return), Space + left-drag panning for trackpads, a hover ring on the unit under the mouse (red on enemies), and cursor shapes for select, move, attack (a red crosshair drawn in code) and valid or invalid placement. The F1 help lists the new keys.
- Tests: `tools/run_tests.sh` -> 123 tests, 0 failed (new `test_controls.gd`); smoke_main drives groups, bookmarks (real key events), Space-drag, cursor states and hover; smoke_menu ok.
- Not verified: how the cursors look on a real desktop.
- Next: P1-35 settings (rebinding, render scale, fps cap), then P1-24 touch controls.
- For the owner: none.

---

## 2026-11-26: P1-33 Performance harness (Claude Code, branch claude/phase-0-wrapup)
- Done: `tools/run_perf.sh` runs three fixed scenarios headless (two 150-unit armies fighting; 300 vehicles marching through the sandbox ridge gap; the view syncing 300 entities) and writes `build/perf/latest.json`. CI fails when a scenario's normalized median (ms per tick ÷ a calibration workload) is more than 20% above `game/tests/perf/perf_baseline.json`. `--profile` prints ms per tick for each sim system.
- The harness found the sim far over budget, so I optimized it without changing any result (golden replays still match bit for bit):
  - Target search skips friendly units through a per-team spatial index, and distance checks use exact squared comparisons instead of square roots.
  - Separation inlines its cheap overlap test and reads the padded walk grid.
  - Vision stamps each (team, cell, sight radius) circle once.
  - Result on this desktop: battle 34 → about 9 ms per tick, march 79 → about 12 ms.
- Tests: `tools/run_tests.sh` -> 118 tests, 0 failed (golden replays unchanged); smoke tests ok.
- Not verified: phone speed. The phone budget is 8 ms per tick at 300 units and a mid-range phone is roughly 3× slower than this desktop, so we are probably still over. That is P1-33b, and Q-7 asks the owner whether native code is allowed.
- Next: P1-23 desktop controls.
- For the owner: Q-7 (native code for the sim's hot spots).

---

## 2026-11-26: P1-27 Fog rendering (Claude Code, branch claude/phase-0-wrapup)
- Done: `FogOfWar` turns the local team's vision into a texture after every sim tick; a terrain shader (`fog_terrain.gdshader`) draws unexplored ground nearly black and explored-but-unseen ground at 45% brightness, with soft edges. Ground and rocks use it. Supply sites appear once explored. The minimap already had fog.
- Tests: `tools/run_tests.sh` -> 118 tests, 0 failed; smoke_main now checks that every enemy view is hidden exactly when the player can't see it, and that the fog texture matches the sim's grid.
- Not verified: the shader has not been compiled on a GPU yet (the headless build skips shaders). Checking it next with a software-OpenGL build.
- Next: P1-33 performance harness.
- For the owner: none.

---

## 2026-11-26: P1-22 Unit views v2 (Claude Code, branch claude/phase-0-wrapup)
- Done: health bars (shown when damaged or selected; green, yellow, red), veterancy pips, turrets that turn toward their target and barrels that rise for artillery, shots that flash at the model's `muzzle_0`, and wrecks: destroyed vehicles and buildings turn dark, stay 20 s and sink away; infantry and drones vanish. Death flashes in the fog are no longer drawn. Blender models now have `turret`/`barrel` pivots (rocket pods, the laser mount and SAM launchers too), and all 35 assets were rebuilt.
- Tests: `tools/run_tests.sh` -> 118 tests, 0 failed; smoke_main (now also checks turret aim, health bar rules, pips and wrecks) ok; smoke_menu ok.
- Not verified: no screenshot yet, because this machine has no screen. Bar sizes and colors may need tuning once someone looks (P0-15).
- Next: P1-27 fog rendering, then P1-33 performance harness.
- For the owner: none.

---

## 2026-11-26: P1-04b to P1-34 (Claude Code, branch claude/phase-0-wrapup)

**Done:**
- **Pathfinding (P1-04b):** Jump Point Search with precomputed straight-run tables. Worst case 2.4 ms, typical 0.09 ms (was 22 ms worst).
- **Movement (P1-05, P1-06):** one shared path per group; compact groups keep their layout, spread groups form a grid. Bucket-grid separation stops units overlapping.
- **Combat (P1-07 to P1-10):** health and death, damage matrix and weapons from data, instant, ballistic and guided projectiles, splash. Attack, attack-move, hold and stop.
- **Vision (P1-11):** per-team 8 m vision grid with explored memory. Units only target what their team sees.
- **Base and economy (P1-12 to P1-16):** construction by engineers, production queues with rally points, prerequisites, supply trucks and supply sites, power (low power halves production and shuts down armed buildings).
- **Progression (P1-17 to P1-19):** veterancy, commander rank, victory and defeat rules.
- **Replays and lockstep (P1-20, P1-21):** replays with golden replay tests; a lockstep scheduler with input delay and hash checks.
- **AI (P1-31):** skirmish AI v0 from presets in `game/data/ai`. An AI-vs-AI duel ends at about 5:00 game time.
- **UI (P1-25, P1-26, P1-32):** HUD with minimap and a 3×4 command grid (Q-W-E-R / A-S-D-F / Z-X-C-V); building placement ghost; main menu, skirmish setup, pause menu and end screen.
- **Roster (P1-34):** every unit and building in `docs/design/vertical-slice.md` has data, a Blender placeholder model and an icon (35 assets). New generator options are listed in `docs/04-art-pipeline.md`.

**Tests:** `tools/run_tests.sh` → 118 tests, 0 failed; `smoke_main: ok`; `smoke_menu: ok`. `python3 tools/check_repo.py` → ok.

**Not verified:**
- Nothing seen on a real screen. The test machine has no GPU; the owner check is P0-15.
- Not run on an Android phone or a Googlebook (P0-12, P0-13).
- The new units' special rules are not in yet: EW jamming, transports, drone endurance, active protection and cage armor come in Phase 2 (P2-01 to P2-04). Drones still path on the ground in the sim; the view lifts them 6 m.

**Next:** P1-22 (unit views v2), P1-27 (fog rendering), P1-23/P1-24 (controls), P1-33 (performance harness).

**For the owner:** play a skirmish from the menu and say how it feels; answer Q-1 to Q-6 in `tasks/QUESTIONS.md`.

---

## 2026-11-25: P1-02, P1-03, P1-04 (Claude Code, branch claude/phase-0-wrapup)

**Done:**
- **P1-02 facing and turn rate:**
  - Units have a sim facing, and turn at `turn_rate_deg_per_s` from data (missing = instant, as for infantry).
  - They creep at 25% speed until they face within 22.5° of their heading.
  - The view draws the sim facing, interpolated between ticks.
  - The two sides now spawn facing each other.
- **P1-03 map grid:**
  - `SimMap` uses 2 m cells, with a terrain layer and a building-footprint layer (claim/release, all-or-nothing).
  - Maps are content: `game/data/maps/sandbox.json` has a ridge with a gap plus rocks.
  - The sandbox draws its rocks from the map, so what you see is what blocks.
- **P1-04 pathfinding:**
  - Deterministic A* with 8 directions, no corner cutting, (f, h, index) tie-breaks and a 5/4-weighted octile heuristic.
  - Line-of-sight smoothing into a few waypoints.
  - A blocked or unreachable goal sends the unit to the nearest reachable cell.
  - `PathingSystem` plans at most 3 searches per tick, and units follow their waypoints.

**Tests:** `tools/run_tests.sh` → 58 tests, 0 failed; `smoke_main: ok`. A unit ordered across the sandbox goes through the ridge gap without ever entering a rock cell.

**Measured (desktop, GDScript):**
- About 1 ms per typical 20–60 m search.
- About 22 ms per worst-case search across a maze of walls on a 256 m map (it was 91 ms before optimizing).
- The P1-04 speed target isn't met yet, so I added **P1-04b**, with options (Jump Point Search, or C++ per ADR 0004).

**Not verified:**
- Nothing seen on screen yet (P0-15).
- Units still overlap each other, and big tanks can clip rock corners: they follow cell centers without accounting for their radius. Avoidance and clearance come in P1-06.

**Next:**
- P1-04b (pathfinding speed), P1-05 (group movement: one shared path per group also cuts searches), P1-06 (separation).
- Owner: merge the branch, try the APK, answer Q-1 to Q-6.

---

## 2026-11-25: P0-07 to P0-09, P0-11, P0-14, P1-01 (Claude Code, branch claude/phase-0-wrapup)

**Done:**
- The repo is on GitHub (jamonlineph/project-zero-hour). The first CI run on `main` passed both jobs.
- **Builds:** `game/export_presets.cfg` (Android debug APK, Linux, Windows). A new CI job exports all three after the tests pass and uploads them as artifacts (APK about 54 MB). On `v*` tags it attaches them to a GitHub release. CI now also runs on `claude/**` and `task/**` branches.
- **Housekeeping:** GitHub labels (phases, areas, good-first-task) and issue templates. Branch-protection steps for the owner are in `docs/07-ai-workflow.md`.
- **P1-01 fixed-point trigonometry:** binary angles (4096 per turn), a generated quarter-wave sine table (`tools/gen_trig_table.py` → `game/src/sim/trig_table.gd`), and `Fx.sin_a`, `cos_a`, `atan2_a`, `angle_diff`, `angle_from_degrees`. atan2 is within 1 unit (0.09°) in all 4096 directions.
- Roadmap rule clarified: device-free sim tasks may start while the previous phase only waits on the owner's device checks.

**Tests:**
- `tools/run_tests.sh` → 32 tests, 0 failed; `smoke_main: ok` (Godot 4.7.2, headless).
- GitHub Actions on the branch: repo checks, Godot tests and builds all green.

**Not verified:**
- The APK hasn't been installed on a phone or Googlebook yet (P0-12, P0-13).
- macOS export not added (P0-14 stays 🔄). The Gradle/AAB preset moved to P2-19.

**Next:**
- Owner: download the APK from Actions and try it (P0-12), merge this branch, set branch protection.
- Agents: P1-02 (facing and turn rate), then P1-03 (map grid).

**For the owner:** questions Q-1 to Q-6 in `tasks/QUESTIONS.md` are still open.

---

## 2026-11-25: P0-01 to P0-06, project setup (Claude Code)

**Done:**
- **The plan:**
  - Vision with the IP boundary, and a roadmap for phases 0–5 with exit checks.
  - Architecture (deterministic lockstep-ready sim) and coding standards (including the Godot 3→4 pitfall table).
  - Art, platform, legal, AI-workflow and testing docs.
  - The full game design: mechanics, four original factions, role × faction rosters, combat matrix, economy, commander trees, controls, maps and modes, AI, and the vertical slice with first-pass numbers.
  - 7 ADRs.
- **Agent setup:** `AGENTS.md` as the single source of truth, plus pointers for Claude Code, Gemini CLI, Cursor and Copilot. Backlog with detailed Phase 0–2 tasks and Phase 3–5 epics; questions file.
- **Godot 4.7 project:**
  - The sim core: `Fx` 16.16 fixed point, `SimRng` xorshift32, `SimHash`, `SimWorld` with 15 Hz ticks, canonical command order and ownership validation, `SimEntity`/`SimMover`/`MovementSystem`, `SimCommand` with a replay-ready dict round trip, and formation offsets.
  - `ContentDb` JSON loader with validation.
  - The sandbox scene: RTS camera, mouse and touch selection and move orders, team colors, move markers, and a debug HUD with a state hash.
- **Tests:** a headless unit-test runner (24 tests; script errors count as failures) and a main-scene smoke test. The smoke test checks selection, movement, Blender models loading with team colors, and that no errors are logged.
- **Blender 5 pipeline:**
  - 5 archetype generators (tracked, wheeled, infantry, drone, building).
  - glTF export, 256 px icons, 8-direction sprite sheets, and automatic manifest rows.
  - 7 placeholder assets generated: US and RU tanks and squads, a US logistics truck, an RU recon drone and a US HQ.
- **Repo hygiene:** `check_repo.py` (provenance, banned file types, size), a CI workflow, licenses (GPL-3.0-or-later, CC BY-SA 4.0), contributing guide, code of conduct, PR template.

**Tests:**
- `tools/run_tests.sh` → 24 tests, 0 failed; `smoke_main: ok`. Run on Godot 4.7.2-stable built from the official source tag, headless, on Linux x86_64.
- `python3 tools/check_repo.py` → ok (16 assets in the manifest).
- `tools/build_assets.sh` (all assets with icons, and `--sheets`) → ok on Blender 5.3.0.

**Not verified:**
- **Nothing has been seen on a screen yet.** Camera framing, model orientation, colors and overlay positions are untested visually (P0-15).
- Not run on Android or a Googlebook (P0-11 to P0-13).
- The GitHub Actions workflow hasn't run yet; it needs the repo on GitHub (P0-07, P0-08).

**Next:**
- P0-07: the owner publishes the repo.
- P0-08: green CI.
- P0-15: visual check on a desktop.
- P0-11 to P0-13: Android and Googlebook builds.

**For the owner:** please answer Q-1 to Q-6 in `tasks/QUESTIONS.md` when you can. Q-2 (licenses) and Q-4 (public or private) matter before P0-07.
