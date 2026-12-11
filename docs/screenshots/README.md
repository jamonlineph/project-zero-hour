# Screenshots

Captured on a machine without a GPU, through a virtual display and software OpenGL (see "Screenshots without a screen" in [../08-testing-and-qa.md](../08-testing-and-qa.md)). They use the Compatibility renderer, so lighting can differ slightly from phones.

Screenshots taken before 2026-12-11 show the former factions: the UAE (now the `ph` id, the Philippines) and North Korea (now `cn`, China). Their commands use the old ids `ae` and `kp`; use `ph` and `cn` today.

| File | What |
|---|---|
| `main_menu.png` | Main menu |
| `skirmish_start.png` | Start of a skirmish against the computer (United States side) |
| `ai_duel.png` | Computer vs computer, a few minutes in |
| `sandbox_terrain.png` | The sandbox with terrain heights (P1-30) |
| `riverside_town.png` | Riverside (P2-12): the town on both banks of the river (`--watch=riverside --camera=128,128,90 --reveal`) |
| `riverside_bridge.png` | Riverside: the north bridge (`--camera=128,72,45`) |

## Factions (`factions/`, P3-02a, P3-12a)

| File | What |
|---|---|
| `uae_base.png` | A UAE base on Desert Crossroads at 1:40, computer vs computer (`--watch=desert_crossroads --side=ae --enemy=kp`) |
| `uae_icons.png` | UAE build icons: 8x8 fighting vehicle, desert raider, tank, special forces, HQ, drone industry complex |
| `eu_base.png` | An EU base on Frostwood at 2:00, computer vs computer (`--watch=frostwood --side=eu --enemy=ae`, P3-12a) |
| `eu_icons.png` | EU build icons: tank, 8x8 carrier, truck howitzer, combat medics, MALE recon drone, vehicle works |

## Maps and biomes (`maps/`, P3-23a)

| File | What |
|---|---|
| `desert_crossroads_mesas.png` | Desert Crossroads: the west base and the sandstone mesas between the bases (`--watch=desert_crossroads --camera=96,180,90 --reveal`) |
| `desert_crossroads_oasis.png` | Desert Crossroads: the oasis town round its pond (`--camera=128,96,90`) |
| `frostwood_forest_lake.png` | Frostwood: pine forests, the village and the frozen lake (`--watch=frostwood --camera=128,120,170 --reveal`) |
| `frostwood_village.png` | Frostwood: the logging village between the northern bases (`--camera=128,80,90`) |

## Features (`features/`)

| File | What |
|---|---|
| `captured_data_center.png` | Frostwood, 2:19: North Korea's computer player has captured the data center in the middle of the map (red stripe) (P3-08a) |
| `garrisoned_town_house.png` | Riverside, 0:49: North Korea's computer player holds an east-bank town house (red flag) (P3-05) |

## Infantry animations (`infantry/`, P2-16)

| File | What |
|---|---|
| `animation_poses.png` | The 9 shared animations on the rifle squad, rendered in Blender |
| `in_game_closeup.png` | Soldiers in a Riverside match: North Korean squads idle by the HQ, American soldiers aiming and running (enlarged crop) |

## UI art pass (`ui/`, P2-17)

| File | What |
|---|---|
| `main_menu.png` | Main menu in the new theme (Inter font, framed buttons, amber title); since P3-02a with "You" and "Enemy" side by side, since P3-14a with "LAN game", since P4-09 with the map preview |
| `hud_engineer_selected.png` | In-game HUD with an engineer selected: framed top bar, minimap and selection panel, command grid with icons, costs and hotkey tags (`--select=us_engineer`) |
| `lan_game.png` | The LAN game screen: host, or join by address (P3-14a, `--open=lan`) |
| `pause_menu.png`, `settings.png`, `commander_panel.png` | Overlays (`--open=pause`, `--open=settings`, `--open=commander`) |
| `load_game.png` | The load screen with two saves (P3-22, `--open=load`) |

## Interface and menu art (`ui/`, P4-21, 2026-12-02)

| File | What |
|---|---|
| `main_menu_battle.png` | The main menu on a riveted plate over a live computer battle (`MenuBattle`) |
| `loading_screen.png` | The loading screen: the map from above, the sides and a tip (`--open=loading`) |
| `hud_skin_kp.png` | The HUD in North Korea's skin (brown plates, red accents), the HQ selected with its portrait (`--watch=salt_flats --side=kp --enemy=us --select=kp_command_hq`) |
| `faction_cards.png` | The faction cards (P4-21b, `--open=factions`) |
| `hud_skin_us.png` | The HUD in America's skin (slate plates, pale blue accents) and the top bar's icons |

## Terrain pass 2 (`terrain/`, P4-17, 2026-12-02)

| File | What |
|---|---|
| `riverside_road.png` | Grass, the base's worn pad and the gravel road with its ruts to the bridge (`--watch=riverside --camera=90,165,80 --reveal`) |
| `riverside_water.png` | The rippling river under the north bridge (`--camera=128,72,50`) |
| `desert_crossroads_roads.png` | Rippled sand, reddish worn ground and roads between the mesas (`--watch=desert_crossroads --camera=96,180,90`) |
| `canyon_maze_rock.png` | Rock at the foot of the canyon walls and the road through the middle (`--watch=canyon_maze --camera=128,128,110`) |
| `frostwood_roads.png` | Snow with plowed roads through the village (`--watch=frostwood --camera=128,80,90`) |

## Map dressing (`dressing/`, P4-19, 2026-12-02)

| File | What |
|---|---|
| `old_town_dressing.png` | Old Town: power poles and wires along the road, yard fences, parked cars and burnt-out wrecks (`--watch=old_town --camera=128,128,70 --reveal`) |
| `old_frontier_boulders.png` | Old Frontier: the middle ridge as faceted boulders on bare rock (`--watch=old_frontier --camera=128,70,80`) |
| `desert_crossroads_mesas.png` | Desert Crossroads: stepped sandstone mesas (`--watch=desert_crossroads --camera=96,180,90`) |

## Bigger matches (`multiplayer/`, P4-24, 2026-12-05)

| File | What |
|---|---|
| `long_valley_3v3.png` | A 3v3 of computers on Long Valley at 0:17: six bases in six colors on the minimap (`--watch=long_valley --reveal`) |
| `options_your_color.png` | Skirmish options with "Your color" (`--open=options`) |

## Gameplay phases (`gameplay_phases/`, 2026-11-27)

One computer-vs-computer match on Riverside, seen from North Korea's side (`--watch=riverside --side=kp --director --reveal --seed=1020 --speed=3`, recorded with Godot's movie writer; see `docs/08-testing-and-qa.md`). The video itself is not in the repo (27 MB); rebuild it with that command.

| File | Phase |
|---|---|
| `00_blender_models.png` | The art pipeline's start: every slice model built by `blender/build_assets.py`, lined up in Blender (America on top, North Korea below) |
| `01_main_menu.png` | Main menu with the map choice |
| `02_opening.png` | 0:05, opening: HQ, engineer and a supply truck (America's base) |
| `03_base_building.png` | 1:15, base building: power plants, barracks, vehicle plant |
| `04_army_gathers.png` | 3:15, the army gathers at the rally point |
| `05_river_crossing.png` | 3:45, crossing at the north bridge |
| `06_battle_at_the_river.png` | 4:30, a rocket barrage over the river |
| `07_assault_on_enemy_base.png` | 6:00, assault on America's base; the minimap reads "SIGNAL LOST" from America's cyberattack |
| `08_victory.png` | 7:23, victory screen |

All placeholder art: Blender grey-box models from `blender/build_assets.py`.

## Operations (`operations/`, P4-04)

| File | What |
|---|---|
| `operations_menu.png` | The Operations screen with all four factions' operations (`--open=operations`) |
| `briefing_oil_and_water.png` | The briefing of the UAE mission Oil and Water (`--scenario=op_sandglass_1`) |
| `ferry_crossing.png` | North Korea's Ferry Crossing under way, objectives on the left |

## More features and maps (2026-11-29)

| File | What |
|---|---|
| `features/salt_flats_battle.png` | A tank battle on the salt flat (a staged scene, `--hide-help`) |
| `features/tank_obstacles.png` | Concrete tank obstacles: infantry walk through, tanks drive round (P3-10b; a staged scene) |
| `features/map_editor.png` | The map editor with a sample map (P3-16) |
| `features/online_game.png` | The Online game screen (P3-15) |
| `features/online_rejoin.png` | The Online screen offering to rejoin the last match after a dropped connection (P3-15) |
| `features/jet_strafing.png` | North Korean strike jets on strafing passes over US vehicles: one fires as it passes, one turns back (P3-04b; a staged scene) |
| `features/map_editor_terrain.png` | The map editor with a river, two bridges and mirrored hills (P3-16) |
| `features/editor_river_match.png` | A match on that editor-made map: the river and a bridge deck in the game (P3-16; a staged scene) |
| `maps/old_frontier.png` | Old Frontier: the barrier line and customs village (P3-23c) |
| `maps/salt_flats_2v2.png` | Salt Flats (2v2): the data center on the white salt |
| `maps/airfield.png` | Airfield: hangars along the runway |
| `maps/canyon_maze.png` | Canyon Maze: the cleft between the canyons |
| `maps/frozen_bay_2v2.png` | Frozen Bay (2v2): the ice of the bay between the shores |
| `maps/mill_river_2v2.png` | Mill River (2v2): the center bridge with a mill village on each bank (P3-23b) |
| `factions/roster_units_p3_01.png`, `factions/roster_buildings_p3_01.png` | The units and buildings that completed America's and North Korea's rosters (P3-01) |

## Genre staples and Commands (2026-11-30)

| File | What |
|---|---|
| `ui/main_menu.png` | The main menu with the chosen map's preview beside it (P4-09) |
| `features/radar_alerts.png` | Radar alerts: a red ping on the minimap where the fight is, and the touch bar's Alert button (P4-09; a staged scene) |
| `features/queued_waypoints.png` | Queued waypoints: three tanks with a move (green), a queued move and a queued attack-move (red) (P4-09; a staged scene) |
| `features/command_units.png` | The eight Command-only units, placeholder art. Back: Heavy Gunship, Precision Missile Launcher, Swarm Hunter Team, Dune Hunter. Front: Long-Range Gun, Assault Tank, Wheeled Gun Carrier, Mortar Carrier (P5-02b) |
| `operations/training_first_command.png` | The training mission's first step: the message, the objectives and the gold area to reach, on the ground and the minimap (P4-09; shot from a copy without the briefing) |
| `features/menu_free_for_all.png` | The skirmish menu in free-for-all: three computer enemies, each faction picked on its own button; the four-start map's preview (P4-09, `--mode=ffa`) |
| `features/replays_list.png` | Main menu → Replays: saved replays, newest first, with map and length (P4-09, `--open=replays`) |
| `features/effects_battle_hits.png` | Effects pass 2 (P4-11/12), 8 s into a staged battle: artillery and missile hits on the American tanks with fireballs and shockwave rings; the hurt North Korean tanks trail smoke (`--reveal`) |
| `features/effects_battle_wrecks.png` | The same battle at 15 s: destroyed tanks go up in fireballs with debris, their wrecks burn, scorch marks darken the ground |
| `features/lighting_by_biome.png` | Lighting per biome (P4-18), the same base at 0:03: temperate (Riverside), desert (Salt Flats), winter (Frostwood) |
| `features/skirmish_options.png` | The skirmish Options screen (P4-10): superweapons, starting force, salvage crates, game speed (`--open=options`) |
| `features/stance_button.png` | Three tanks selected on the sandbox; the command grid's Stance button (D) shows "Engage", the default aggressive stance (P4-10) |
| `features/heroes.png` | The four heroes (P4-10), with a squad on each side for scale: America's Pathfinder Commander (blue beret) and North Korea's Artillery Marshal (red) at the back; the UAE's Falcon Command Vehicle and the EU's Cyber Warfare Command Vehicle in front (a staged scene) |
| `features/replay_watching.png` | Watching a recorded four-player free-for-all: the replay bar (time, Pause, speed), no fog, all four players on the minimap (P4-09, `--replay=<file>`) |

## Art pass (`art/`, 2026-11-30)

| File | What |
|---|---|
| `art/tanks_before_after.png` | Build icons before (top) and after (bottom) the tracked-vehicle redesign: America's, North Korea's, the EU's and the UAE's tanks and America's IFV |
| `art/trucks_buildings_before_after.png` | Before and after: a truck, a raider, rocket artillery, a command HQ, barracks, power plant and vehicle depot |
| `art/base_after_art_pass.png` | An American base on Riverside at 2:00 with the new models, computer vs computer (`--watch=riverside --camera=50,128,70`) |
| `art/aircraft_before_after.png` | Aircraft before (top, all on the drone generator) and after: attack helicopter, heavy gunship, transport helicopter, tiltrotor, stealth fighter, strike jet and wingman drone |
| `art/aircraft_in_game.png` | The new helicopters in flight on the sandbox, with spinning rotors (a staged scene, `--reveal`) |
| `art/base_art_pass_2.png`, `art/close_art_pass_2.png` | Art pass 2 in a computer-vs-computer match on Riverside: camouflaged vehicles, textured buildings, the new infantry (`--watch=riverside`) |
| `art/infantry_drones_structures_before_after.png` | Before (top) and after (bottom): rifle squad, missile team, two recon drones, bunker, air-defense site, trench line, tank obstacles |
| `art/textures.png` | The generated textures: four faction camouflages, metal, rubber, concrete, roof gravel |
| `art/building_silhouettes.png` | Models pass 3b (P4-20b): eight buildings per faction in black on white, one row each for America, North Korea, the UAE and the EU; columns HQ, barracks, factory, power, logistics, drones, airfield, tech. Each column has its own outline (watchtower, gantry crane, cooling tower, tower crane, drone catapult, control tower, radome) |
| `art/building_roles.png` | The same sheet in color |
| `art/kp_base_scaffold.png` | A North Korean base on Old Frontier at 0:19: leaning concrete, the power plant's stacks, and a building going up inside its scaffold (`--watch=old_frontier --side=kp --enemy=eu --camera=44,128,60 --reveal`) |
| `art/eu_base.png` | The EU base in the same match at 0:17: pitched red roofs on stacked modules (`--camera=212,128,60`) |
| `art/helicopters_in_flight.png` | Flight and deaths (P4-12b): American attack helicopters flying over their tanks, health bars above them; on the right a North Korean vehicle explodes and loses its turret (a staged battle on the sandbox) |
| `art/wrecks_and_crash.png` | The same battle at 0:11: charred hulks, a shot-down helicopter on the ground (left of middle), a turret lying beside its hull (bottom right) |
| `art/building_rubble.png` | A barracks that has just collapsed into rubble, still burning, beside the wrecks |
| `art/kp_roles_in_game.png` | Building roles in the game (P4-20b): a North Korean base on the sandbox. Top row: barracks with its watchtower, vehicle plant under its gantry crane, power plant steaming from its cooling tower. Bottom row: logistics hub with its tower crane, drone site with a drone on its catapult, airstrip with its control tower (a staged scene, `--reveal`; the staging file is not committed) |
| `art/us_roles_in_game.png` | The same for America: barracks, vehicle depot, microreactor with its pylon; logistics hub, drone center, airbase |
| `art/unit_silhouettes.png` | Unit silhouette audit (P4-20c, `tools/silhouette_sheet.py`): every unit model in black at true scale from the game camera's pitch, one row each for America, the UAE, North Korea and the EU. Each truck role has its own outline: rocket pods raised over the cab, the swarm launcher standing up, air-defense racks and radar, howitzers with long barrels and spades, standing missile canisters, twin guns, tall sensor masts |
| `art/insignia.png` | The four faction insignia (America, the UAE, North Korea, the EU) and four of the stencil unit numbers, all drawn by `tools/gen_markings.py` |
| `art/markings_in_game.png` | Markings in the game (P4-20c): tanks of North Korea, the UAE and the EU with their number and insignia on the turret's team band; a North Korean rocket truck with the insignia on its cab roof and a UAE howitzer with it on the roof and door (a staged scene on the sandbox, `--reveal`; the staging file is not committed) |
| `art/markings_tanks.png` | A closer look: North Korean tank 07 and UAE tank 08 |
| `art/markings_aircraft.png` | Helicopters with their markings: the North Korean transport with its insignia on the fuselage, an American attack helicopter; tanks below |
