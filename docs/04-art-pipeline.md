# Art pipeline: Blender to Godot

## Tools

- **Blender 5.x** (scripts tested with 5.3.0) for models, rendered icons and sprite sheets.
- **Godot 4.7** imports `.glb` (glTF 2.0 binary) automatically. Commit the `.import` files Godot creates next to each asset; never commit `game/.godot/`.

## The game is 3D. Blender also makes the 2D sprites.

Units and buildings are low-poly 3D models, so the camera can zoom and rotate and terrain can have height. Blender renders every 2D image from those same models:

| Output | Size | Where it's used |
|---|---|---|
| Build icon | 256×256 PNG, transparent | Build menus, production queue, selection panel |
| 8-direction sprite sheet | 8 frames × 128 px | Minimap and far-zoom impostors on low-end phones (optional) |
| Portrait (later) | 512×512 | Commander powers, unit info cards |

`tools/build_assets.sh` does all of this headless (see [blender/README.md](../blender/README.md)).

## Art direction: classic 2000s military RTS look

The owner's direction (2026-11-26): the game should feel like the military RTS games of the early 2000s. In practice that means:

- **Sunlit, high-contrast battlefields:** warm daylight, clear shadows, saturated but believable terrain colors (sand, scrub, farmland, concrete). Every unit pops against the ground.
- **Chunky, readable military hardware:** semi-realistic vehicles with slightly oversized guns, turrets, wheels and rotors (about 20–40%), and infantry about 30% larger than real scale. Recognizable at a glance from the 3/4 top-down camera.
- **Strong team colors** on large, top-facing panels (`team_color` material): turret sides, roofs, vests, the band around buildings.
- **Detailed but clean surfaces:** panel lines, hatches and stowage modeled or painted large enough to read on a phone; baked ambient occlusion; no noisy micro-detail.
- **Big, punchy effects:** bright muzzle flashes, chunky explosions, lingering smoke and dark wreck hulks (P1-28 effects already follow this).
- **One key light from the top left** in icons, to match the in-game sun direction.

**Originality boundary (golden rule 1 in AGENTS.md):** this is a look and feel shared by a whole genre, not a copy of any one game. Never trace, recreate or "modernize" models, textures, icons, portraits, UI layouts, logos, fonts or faction insignia from *Command & Conquer: Generals / Zero Hour* or any other game, and never use their files as references in AI image prompts. Units are designed from real-world 2026 hardware (the "X-class" references) and our own sketches.

- **Faction looks:**

| Faction | Shapes | Colors |
|---|---|---|
| America | Angular, sensor domes, antennas | Sand and olive |
| UAE | Clean modern wheeled vehicles, smooth panels | Desert sand and pale grey |
| North Korea | Boxy, older hulls with add-on armor and cages | Dark olive green |
| EU | Crisp modern tracked vehicles, sharp edges | Grey-green |

## Conventions (scripts and humans both follow these)

| Rule | Value |
|---|---|
| Scale | 1 Blender unit = 1 meter. Ground is z = 0. Origin = footprint center. |
| Facing | The model's **front faces −Y** in Blender, which becomes **+Z** in Godot (`Vector3.MODEL_FRONT`). |
| Team color | A material named exactly `team_color`. Godot recolors it per player (`TeamColors.apply`). |
| Moving parts | Separate objects named `turret`, `barrel`, `rotor_main`, `wheel_l0` and so on, parented in a hierarchy (turret → hull). Put each part's origin at its pivot: the game turns `turret` about its vertical axis and tilts `barrel` about its X axis from their rest pose (`set_origin` in `sf_common.py` does this for generated models). |
| Effect points | Empties named `muzzle_0`, `muzzle_1`, `fx_exhaust`, `fx_smoke` |
| Upgrade parts | Parts that appear only once an upgrade is owned go under an object named `upg_<name>` (for example `upg_aps`, `upg_cage`); the upgrade's data names it in `attachment`. The generator option is `upgrade_parts` |
| Materials | Principled BSDF only (that's what glTF exports). Base color, roughness, metallic, optional normal map. Colors in `blender/specs/placeholders.json` are sRGB (as picked in an image editor); `sf_common.get_material` converts them to linear. |
| File names | `<faction>_<role>[_<variant>]`: `us_mbt`, `ru_ew_vehicle`, `cn_command_hq` |
| Paths | `game/assets/models/<units|buildings|props>/<id>.glb`, `game/assets/icons/<category>/<id>.png`, `game/assets/sprites/<category>/<id>_8dir.png` |

## Mobile budgets

| Asset | Triangles (LOD0) | Texture |
|---|---|---|
| Infantry squad (3–4 figures) | 1,500–3,200 | 256² shared atlas |
| Drone | 300–800 | 256² |
| Light vehicle | 800–2,000 | 512² |
| Tank / heavy vehicle | 1,500–3,000 | 512² |
| Helicopter / aircraft | 1,500–3,000 | 512² |
| Building | 1,000–5,000 | 1024² |
| Superweapon building | ≤ 6,000 | 1024² |

- Godot generates lower-detail LODs on import automatically.
- Textures compress to ASTC/ETC2 for mobile (`import_etc2_astc=true` in the project).
- Each asset should have one material plus `team_color`.

## Placeholder generator options

`blender/sf_generators.py` has one function per archetype. Options go in the asset's spec line.

| Archetype | Options |
|---|---|
| `tracked` | `length`, `width`, `height`; `turret` (false for engineers), `turret_scale`, `turret_offset`, `barrel_length` (0 = none), `barrel_radius`; `aps`, `cage`; `extras`: `dozer_blade`, `crane`, `antennas`, `rear_door`; `turret_extras`: `missile_box`, `sight` |
| `wheeled` | `length`, `width`, `height`, `axles`; `cargo`: `crates`, `armored`, `launcher`, `pods`, `laser`, `ew`, `gun` (turret and autocannon; `barrel_length`, `barrel_radius`), `hmg` (open buggy: roll cage and machine gun); `extras` as for tracked |
| `infantry` | `figures`, `scale`; `weapon`: `rifle`, `launcher`, `drone_case` |
| `drone` | `size`; `wing` (true = small fixed-wing instead of a quadcopter) |
| `building` | `width`, `depth`, `height`; `style`: `block` (default), `bunker`, `trench`, `sam`; `details` for blocks: `mast`, `vents`, `garage`, `reactor`, `stacks`, `tanks`, `pad`, `dish`, `flag` |

Every model needs at least one `team_color` surface; the smoke test checks this. Drones are modeled at ground level, and the view lifts them 6 m.

## Workflow for one asset

1. **Spec:** add it to `blender/specs/placeholders.json` (size, archetype, options).
2. **Placeholder:** `tools/build_assets.sh --only <id>`. The generator builds a grey-box model, its icon and its manifest row.
3. **Hook it up:** point `game/data/units/<id>.json` → `visual.model` and `visual.icon` at the outputs. Run the tests.
4. **Final art:** an artist makes `art_source/<category>/<id>.blend` following the conventions above, plus `art_source/<category>/<id>.json` with `author`, `license` and `source`. `tools/export_blend.sh --only <id>` checks it, writes the same outputs as the placeholder and records the artist in the manifest (details in `blender/README.md`).
5. **Animation:**
   - Vehicles animate in Godot code (turret yaw, barrel pitch, wheels, rotors).
   - Infantry share one rig and animation set (P2-16, `blender/sf_rig.py`). Each infantry model has one armature, `squad_rig`, with bones `s<i>_hips`, `s<i>_spine`, `s<i>_head`, `s<i>_arm_l`, `s<i>_arm_r`, `s<i>_leg_l`, `s<i>_leg_r` for every soldier `i`. The animations are `idle`, `walk`, `run`, `aim`, `fire`, `prone` (loops) and `death_1`, `death_2`, `enter_building` (play once). Placeholders bind body parts rigidly to bones; final art may skin a mesh to the same bones and must keep the bone and animation names.
   - In the game, `InfantryAnimator` picks the animation from the sim state through an `AnimationTree` (dead → a death, hold → prone, moving → run, or walk on attack-move, just fired → fire, has a target → aim, else idle). `enter_building` waits for garrisons.
   - Hand-made animations must be original or CC0; record every source in the manifest.
6. **Provenance:** every output file gets a row in `ASSET_MANIFEST.csv`. The script adds rows for generated files; add rows yourself for hand-made or third-party files.
7. **Check in the game:** run the sandbox and look at it at real zoom levels, on a phone if you can.

## Sources of art that are OK

- Original work by contributors (license CC BY-SA 4.0).
- CC0 packs (for example Kenney or Quaternius), logged with their source URL.
- CC BY 4.0 assets, logged with attribution.
- AI-generated assets only under the rules in [06-legal-and-licensing.md](06-legal-and-licensing.md): disclose the tool, check its terms allow this license, never prompt with "in the style of" an existing game or artist, and have a human review the result.

**Never use:** files from game installs or mods, ripped models, Mixamo or other assets whose terms forbid redistribution in an open repository, or real company logos.

## Art pass on the generated models (2026-11-30)

The owner asked for art that looks like the classic games. Their art can't be copied (golden rule 1), so the procedural generators were reworked toward the same *kind* of look, from generic real-world vehicle and building anatomy:

- **Tracked vehicles** (`blender/sf_vehicles.py`, 15 models): a hull with a sloped glacis and rear deck, fenders over the tracks, road wheels with a drive sprocket and an idler, skirt plates, engine grille, exhausts, fender stowage, headlights and tow hooks. Turrets have a sloped front, gun mantlet, commander's cupola and hatches, smoke dischargers, a rear stowage basket and an antenna. Barrels have a fume extractor and a muzzle ring. Team color goes on the turret sides and a roof panel.
- **Wheeled vehicles** (`wheeled` in `sf_generators.py`): a chamfered body, a sloped cab with a windshield, grille, headlights and mirrors, tires with hubs, and fenders over every axle.
- **Block buildings** (`_block_details`): a chamfered apron and walls, corner pillars, window strips, an awning over the door, a parapet roof with AC units and a hatch, and a large team-colored roof panel, since the RTS camera mostly sees roofs.
- **Aircraft** (new `blender/sf_aircraft.py`, 14 models). They used the drone generator before, so helicopters looked like quadcopters. Now:
  - Archetype `heli`: attack and transport helicopters (`kind`: `attack`, `transport` or `tiltrotor`). They have a fuselage with cockpit glass, tail boom, fin and stabilizer, main and tail rotors, skids, and an engine deck with a team-colored roof. Attack helicopters add stub wings with weapon pods and a chin gun; transports add cabin windows and a ramp; the tiltrotor has a high wing with nacelles and wingtip rotors.
  - Archetype `jet`: fighters and strike jets (`stealth` for a flatter, more swept shape; `canopy: false` for the unmanned wingman). They have swept wings with team-colored tops, stabilizers, twin fins, intakes, nozzles and a canopy.
  - Rotor hubs are named `rotor_main`, `rotor_tail`, `rotor_l` and `rotor_r`, with their pivots at their centers. The game spins them (`RotorSpinner`, Godot side).
- New shape helpers in `sf_common.py`: `prism_x` (a side profile extruded across the width, for sloped hulls, cabs and turret fronts) and `chamfer_box` (a box with cut edges that catch the light).
- Part names, pivots and options are unchanged (`turret`, `barrel`, `muzzle_0`, `upg_*`), so the game needs no changes. Everything stays well inside the mobile budgets: 800–1,500 triangles per tracked vehicle, 500–750 per truck or building.
- Rebuild with `tools/build_assets.sh` (all assets) or `--only <ids>`.

Still to do: infantry, drones, the special building styles (bunker, trench, SAM, obstacles), textures (camouflage, panel lines, baked ambient occlusion) and unit portraits.

## Art pass 2: textures, baked shading, better shapes (2026-11-30)

The owner found the first pass still poor. The second pass changes how every generated model is finished, and redoes the shapes that looked worst:

- **Shared textures** (`tools/gen_textures.py`, numpy and Pillow, fixed seed): tileable 512 px images in `game/assets/textures/`:
  - a camouflage per faction (`camo_us`, `camo_ph`, `camo_cn`, `camo_eu`), with grime, faint panel seams and a few chips
  - `metal`, `rubber` (with tread), `concrete` and `roof`
  - `ground`, the terrain's detail layer
- **The finishing pass** (`blender/sf_finish.py`, run by `build_assets.py` on every model):
  - a bevel on every part big enough to show it
  - ambient occlusion baked by Cycles into the `shade` color attribute, limited to nearby surfaces, with buried corners ignored, times a darkening toward the ground; exported as the model's vertex colors
- **In the game** (`ModelLook`, `game/src/view/model_look.gd`):
  - Each generated material gets its shared texture, mapped from all sides (triplanar, one tile per 4 m) and multiplied by the baked shading.
  - Vehicles' `<faction>_body` gets the faction camouflage; `_accent` gets the same, darker.
  - Buildings' `<faction>_body` gets concrete painted halfway between the faction color and light concrete.
  - `metal` and `dark` get scratched metal and rubber.
  - `team_color` and `glass` keep their color, with the shading.
  - Models without baked shading (mods, hand-made art) are left as they are.
  - Textures aren't embedded in the .glb files, so every model stays small.
- **Icons** use the same textures and rules (box projection in Blender), with key, fill and rim lights and tighter framing.
- **Shapes redone:**
  - tanks: `loft` (a solid between two outlines) gives a low hull with sloped sides and a long glacis, and a bigger wedge-fronted turret
  - infantry: tapered legs and torso, boots, plate carrier, pouches, backpack, helmet with brim and goggles, gloves, a detailed rifle; same rig and animations
  - drones: a quadcopter with a shaped body, angled arms, motors and legs; a fixed-wing with V-tail and pusher prop
  - bunkers, trenches, air-defense sites and tank obstacles: new `blender/sf_structures.py`
- **Terrain:** the `ground` texture is multiplied over the biome colors (`fog_terrain.gdshader`, one tile per 5 m).

Rebuild everything with `python3 tools/gen_textures.py`, then `tools/build_assets.sh`. Budgets still hold: tanks about 2,400 triangles, squads about 3,000, buildings 900–1,300.

## Effects pass 2 (2026-12-01, P4-11 and P4-12)

- **Sprites:** `tools/gen_textures.py` also writes `game/assets/textures/fx/`: a smoke puff, a flame, a soft glow, a shockwave ring and a scorch mark, generated from noise (white or colored, with alpha; the particle color ramps tint them).
- **Looks:** `game/src/view/fx_look.gd` builds every particle system: one-shot bursts for `CombatEffects` (muzzle, explosion, smoke, death, fire, debris, sparks, dust), and looping smoke and fire for damage and missile trails. Puffs turn at random and grow over their life. Looping looks share their materials (built once).
- **Ground:** `GroundMarks`: pooled scorch marks that fade after 45 s and shockwave rings for big blasts (splash of 4 m or more, destroyed vehicles and buildings).
- **In flight:** `ProjectileView` draws the sim's projectiles: artillery shells on a high arc as hot slugs, guided missiles on a low arc with a smoke trail.
- **Damage:** `DamageFx`: smoke below half health and fire below a quarter on vehicles, aircraft and buildings (checked every 4th frame per unit, at most 60 emitters), burning wrecks, trails on strike missiles and jets, dust behind moving vehicles.
- **Events:** `EventEffects` turns hits and deaths into these: a building goes up in four blasts across its footprint over a second, then a dust cloud.
- **Budget:** the battery-saver setting halves particle counts. Measured on the perf harness's 300-unit battle: about 0.13 ms a frame for the damage checks and under 0.01 ms for projectiles.

## Sound pass 2 (2026-12-01, P4-14)

- **Weapons and explosions** (`tools/gen_sounds.py`) are built in layers: a sharp crack, a body (a falling low tone and filtered noise), and a darker tail that echoes back as if off hills and buildings. Big blasts end with debris rattling down. Each sound has its own random stream, so adding one doesn't change the others.
- **In the game** (`GameSounds`), each battle sound plays a little higher or lower and louder or softer every time, far ones are muffled as well as quieter, and a compressor on the SFX bus keeps a large fight from clipping.
- **Loops** (`tools/gen_sounds_world.py`) are seamless by construction: noise is filtered in the frequency domain, pulses wrap around the end, and every tone and swell makes a whole number of cycles over the loop. Engines: a diesel with track clatter, rotor slap, a jet's roar and a drone's four motors. `EngineSounds` gives them to the 4 nearest moving vehicles the player can see.
- **Ambience** per biome, about 17 dB under the battle: wind and birds (temperate), gusting wind and blowing sand (desert), a whistling cold wind (winter).
- **Interface and buildings:** a swish when the placement ghost appears, a buzz for a refused spot, a thud and clanks when a building is placed, a falling whir when one is sold, and a long rolling blast for superweapons.

## Interface art (2026-12-02, P4-21)

- **Plates and buttons** (`tools/gen_ui_art.py`): painted steel plates with chamfered corners, a beveled rim, an engraved inner line and corner rivets; buttons are raised plates lit from the top left, with a lighter face and an accent rim on hover and a sunk face when pressed. Drawn at four times the size from shapes and seeded noise, then scaled down. `UiTheme` slices them with `StyleBoxTexture` (14 px margins for plates, 7 px for buttons) and falls back to flat boxes if they're missing.
- **Skins:** menus use olive and amber. In a match the HUD wears the local player's faction: slate and pale blue (America), sand and gold (the UAE), olive-brown and red (North Korea), green-grey and teal (the EU). The palettes live in the generator and `UiTheme.ACCENTS`; keep them in step.
- **Icons:** credits (bullion bars), power (a bolt), rank (a star) and time (a stopwatch), white with a dark outline so the accent color tints them.
- **Portraits:** the selection panel reuses the Blender-rendered build icons (`assets/icons/`) when one type is selected.
- **Menus:** the main menu sits on a plate over a live battle (`MenuBattle`: its own 3D world in a SubViewport at 60% resolution, muted, off in battery-saver mode); `LoadingScreen` shows the map, the sides and a tip while the match builds.

## Terrain pass 2 (2026-12-02, P4-17)

- **Layers** (`tools/gen_terrain_textures.py`, `game/assets/textures/terrain/`): grass, dirt with dried cracks, layered rock with joints and lichen, rippled sand, snow with drifts, and a gravel road with two wheel ruts. Each is tileable (noise made in frequency space; cracks from a wrapping cell pattern).
- **Mixing** (`terrain_layers.gdshader`, `TerrainLayers`): the biome's base layer (grass, sand or snow) with dirt, rock, road and wet earth weighted per 2 m vertex. Every layer is sampled at two scales mixed by slow noise so the repeat doesn't show; rock is projected from three sides so cliff faces don't smear. Biomes tint the shared layers (reddish dirt and sandstone in the desert, cold in winter).
- **Roads** follow the map's `roads_m`: the across coordinate keeps the ruts in the middle of the road, the along coordinate runs them along it. The edge is sharpened in the shader, but diagonal roads still soften over a cell or two; a finer road mask is a possible later step.
- **Water** (`water.gdshader`): two drifting ripple layers bend the normal for sun glints, slightly see-through over the wet banks; frozen water in winter is still and glossy.
- **Cost:** building the ground takes about 0.4 s on a 384 m map on a desktop CPU, once at load; the shader takes nine texture samples per pixel.

## Map dressing (2026-12-02, P4-19)

- **Rocks** (`RockMeshes`): three boulder shapes, each a low-poly sphere bent by noise and flattened underneath, scattered over an obstacle on a loose grid with small stones between, on bare rock ground (`TerrainLayers`). **Mesas**: three stepped tiers of sandstone with scree. Both use `rock.gdshader`, the terrain's rock layer projected from three sides and tinted with the biome's obstacle color.
- **Towns** (`DressingView`): wooden poles with crossarms and wires along roads 8 m wide or more, cars (body, cabin, dark skirt; each its own color through MultiMesh instance colors, wrecks charred and askew) by the houses, and yard fences (wood, or mud brick in the desert).
- Everything is one MultiMesh per kind, seeded by the map id, and darkened by the fog like the ground.

## Models pass 3 (2026-12-05, P4-20)

- **Faction architecture** (`blender/sf_buildings.py`): the block-style buildings of each faction start from that faction's own main block, and the shared details (mast, dish, stacks, garage doors) sit on top of it. Our own designs from generic building anatomy:
  - America: an angular block with a dark glass curtain wall, a parapet roof, a sensor dome and an antenna cluster.
  - North Korea: heavy concrete with leaning walls, firing slits, a blast door under a thick lintel, sandbags at the corners and a camouflage net on the roof.
  - The UAE: stepped desert blocks, tall narrow windows, a shade canopy on slim posts over the entrance and a dome on the upper tier.
  - The EU: stacked modules with ribbed sides, a pitched team-colored roof and solar panels on a low annex.
  - Every style keeps a team-colored band and roof panel where the camera sees them. The bands stop just inside the roof, or the roof renders black where they overlap.
  - A faction without a style falls back to the shared chamfered block, so mods still work.
- **Silhouette check**: `docs/screenshots/art/building_silhouettes.png` is eight buildings per faction in black on white, one row per faction. The four rows read differently; inside a row several buildings still look alike, which is P4-20b.
- **Motion** (view only, `game/src/view/`):
  - `VehicleMotion`: a gun's barrel kicks back 0.35 m (0.25 m for small guns) on each shot and eases home; helicopters, jets and drones bank into turns from the change in facing and level out after. Tanks and trucks don't bank.
  - `BuildingMotion`: a scaffold of poles and rails around a building under construction (with sparks from `GameView` now and then); once built, nodes named `dish*` turn and nodes named `stack_*` puff smoke. Battery saver drops the smoke.
  - Name new parts the same way (`dish`, `stack_0`, `barrel`) and they move by themselves.

## Building roles and running gear (2026-12-07, P4-20b)

- **Role shapes** (`blender/sf_roles.py`): on top of the faction's architecture, each kind of building gets a part that rises above its roof, so the outline says what it is in any faction. The role comes from the building id (`role_of`), so specs need no new field:
  - barracks: a watchtower on four open legs with a team-colored roof, a yard wall and hurdles;
  - vehicle factory: a gantry crane over the front apron (team-colored beam, trolley, hook);
  - power plant: a cooling tower named `stack_cooling` (so it steams) and a lattice pylon; the US microreactor gets a transformer yard and a pylon;
  - airfield: a control tower with a wide glass cab and a team cap, runway stripes, a windsock;
  - logistics hub: a tower crane over stacked shipping containers;
  - drone site: a catapult rail at 40° with a fixed-wing drone on it;
  - intel, network, EW and satellite stations: a radome on a drum;
  - EU field hospital: two tents (no cross or crescent emblem: those are protected).
- **Silhouette check**: `docs/screenshots/art/building_silhouettes.png` (black) and `building_roles.png` (color) are eight buildings per faction, one row per faction, columns HQ, barracks, factory, power, logistics, drones, airfield, tech. The columns read the same across the rows, and the rows still read as four factions.
- **Pivots** (`PartPivot`): the generator puts every vertex where it sits on the model, so most parts have their origin at the model's middle. Rotating a part node would swing it round the model. `PartPivot` keeps the part's rest transform and the middle of its mesh and turns it about an axis through that middle. Dishes and wheels use it; a part made with `set_origin` (turrets, barrels, the drone rail) already has its own pivot.
- **Running gear** (`VehicleMotion`): nodes named `wheel_*`, `road_wheel_*`, `sprocket_*` and `idler_*` turn about their axles by the distance driven (speed from the entity's previous and current positions, negative in reverse). Nodes named `track_*` get `tread.gdshader`: plates every 0.32 m that run forward above the track's middle and back below it. One tread material per vehicle. To keep big battles cheap (P4-20d), `UnitView` moves the gear every `GEAR_EVERY` (2) frames and not at all while the unit is hidden; the distance driven meanwhile rolls on at the next update. Wheels of one size share a turn, and each vehicle keeps its wheels' nodes and middles in packed arrays, so a wheel costs one transform write.
- **Stack smoke** starts just above the top middle of each `stack_*` part (with its children), and is wider over a wide stack, so a cooling tower steams and a chimney puffs.

## Unit outlines, markings and surface detail (2026-12-07, P4-20c)

- **Unit silhouette audit**: `python3 tools/silhouette_sheet.py` (set `BLENDER=`) imports every unit's `.glb`, the file the game shows, and renders it flat black at true scale from the game camera's 55° pitch, mostly side-on (`blender/render_silhouettes.py`, Cycles on the CPU, so no GPU is needed). It stitches one labeled row per faction into `docs/screenshots/art/unit_silhouettes.png`. Use `--kind buildings` for the building sheet and `--out` for another path; the frames go to `build/silhouettes/`.
- **Role mounts on wheeled vehicles** (`blender/sf_cargo.py`, picked by the spec's `cargo`). The audit showed most trucks as the same box, so each role now gets a mount that changes the outline:
  - `sam`: missile racks out past the sides and a radar panel on a mast;
  - `tube`: one big launch tube raised over the cab;
  - `howitzer`: a long barrel past the cab, a muzzle brake and spades at the back;
  - `vls`: four canisters standing upright at the back;
  - `cuas`: raised twin guns and a radar dome;
  - `apc`: a sloped armored troop box with a small remote gun;
  - `laser`: a tall mast with the laser head;
  - `ew`: a shelter, a dome and a tall mast with an array.
  
  Rocket pods now stand high, the swarm launcher stands upright at the back, supply trucks carry a stepped load under a team tarp, and tracked air defense gets a radar drum on a mast (`turret_extras: radar_mast`). A spec's `barrel_pitch` raises a tracked gun (the mortar carrier's tube stands almost upright). Every part that rotates is given its own origin first (`set_origin`), or it swings round the model's middle.
- **Markings** (`blender/sf_markings.py`, `game/src/view/markings.gd`): tracked, wheeled, helicopter and jet models carry flat plates 2.5 cm off the surface:
  - tanks: on the turret sides (on the skirts when there is no turret);
  - trucks: on the cab roof, the doors and the back of the body;
  - helicopters: on the fuselage and the tail fin;
  - jets: on top of the wings and on the fins.
  
  Plates named `insignia*` get the owner's insignia and plates named `number_*` get the unit's own number, 01 to 99 from its entity id (`Markings.number_of`). Materials are shared, one per faction and one per number, so a hundred tanks add no materials. Drones and infantry carry none, because they are too small to read. The icons hide the plates.
- **Insignia** (`tools/gen_markings.py`): plain geometric marks of our own, white with a dark rim. America has a chevron under a bar, the UAE a diamond split by a bar, North Korea a sight ring (four ticks and a dot), and the EU a hexagon with three bars. They are not flags, stars, roundels or protected emblems (`docs/design/factions.md`). Numbers are stencil digits drawn from bars, with no font involved, ten to a row in `unit_numbers.png`. A top plate reads with its top toward the vehicle's front, and a side plate reads left to right from that side.
- **Surface detail** (`ModelLook`, Settings → "Surface detail"): adds a tileable normal map to the shared textured materials, armor panels and rivets (`panels_n.png`) on vehicles and concrete blocks (`blocks_n.png`) on buildings. It costs a texture read per pixel, so only the High preset turns it on, and battery saver turns it off. Switching it changes every material already made.

## China's and the Philippines' new models (2026-12-13, P3-26e1)

The faction change (P3-26) brought units and buildings that had no shape of their own. Each now has one, so it reads apart from the others in its faction (specs in `blender/specs/placeholders.json`):

- **Philippines:**
  - light tank (`ph_mbt`): smaller and lower than a main battle tank, with a short gun;
  - amphibious assault vehicle (`ph_ifv`): a tall tracked box with a small turret near the back and a rear door;
  - supply jeepney (`ph_logistics_truck`, `cargo: jeepney`): an open passenger body on posts, a roof with a visor, crates on top, team bands, lamps and a grab rail;
  - coastal missile launcher (`ph_rocket_artillery`, `cargo: coastal`): four axles and a raised frame of two missile canisters on a turntable, with outriggers;
  - coastal radar truck (`ph_radar_truck`, `cargo: radar`): a shelter, a mast and a tilted flat array;
  - close-support turboprop (`ph_turboprop`, jet `prop: true`): straight wings with pods, one central fin and a four-bladed propeller at the nose;
  - Remittance Office (`ph_remittance_office`, role `remittance` in `sf_roles.py`): a service kiosk with a team awning and sign board, and a pallet of parcels.
- **China:**
  - amphibious light tank (`cn_amphibious_tank`): long and low with a big turret;
  - robot squad (`cn_robot_squad`, archetype `robots`, `blender/sf_robots.py`): three four-legged robots with a gun on the back, on a rig of their own (`robot_rig`, one body bone and four leg bones per robot). They carry the same 9 animations as infantry (a diagonal trot to walk and run, a crouch to go prone, a roll and a nose drop to die), so `InfantryAnimator` drives them like a squad;
  - unmanned sentry post (`cn_sentry_post`, style `sentry`): a post with a turret, a sensor housing, a camera ball and a solar panel;
  - Drone Mothership (`cn_drone_mothership`, style `mothership`): a launch deck on pillars with six drones on team landing circles, a control cabin and an antenna mast.
- **Amphibious vehicles** (spec `"amphibious": true`, `sf_cargo2.amphibious_parts`): a bow wedge under the front, a trim vane and two water jets at the back. They show on the amphibious tank, both IFVs and the Haribon.

The Philippine units still wear the desert colors inherited from the UAE; faction colors and new insignia are P3-26e2.

## Flight and deaths (2026-12-07, P4-12b)

- **Flying height** (`FlightLook`): the sim keeps every unit on the ground plane, and the models sit on z = 0, so the view lifts flyers. Helicopters fly at 8 m, jets at 12 m, drones at 6 m. Parked aircraft (rearming at their airbase) and docked drones settle onto the pad at 4 m/s and climb again when they leave. A soft round shadow on the ground marks where a flyer is. Picking, box selection, tracers, missiles and hit flashes use the flying height (`UnitView.pick_position`, `GameView.air_lift_at`).
- **Deaths** (`Wreck`, one per dead unit, chosen from the entity id so a death always looks the same):
  - heavy vehicles with a turret: half burn as hulks, half lose the turret, which is thrown up and lands beside the hull;
  - light vehicles: half roll onto their side;
  - aircraft and drones: a burst in the air, then they spin down (jets glide on forward) and crash with a fireball and a scorch mark;
  - buildings: shake and sink into themselves over 1.6 s, then a heap of concrete and charred chunks on a dark slab stays for 45 s (`Wreck.make_rubble`, seeded by the id).
- **Wreck material** (`GameView.charred_material`): soot-to-rust noise projected from three sides, so a wreck's shape reads instead of a flat black blob.

