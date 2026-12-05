# Maps and modes

## Map format (P1-30)

- A map is a folder: `game/data/maps/<id>/`, listed in `game/data/index.json` as `res://data/maps/<id>/map.json`. The folder name is the map id.
- `map.json` holds:
  - `width_m`, `height_m`; `obstacles_m` (blocked rectangles `[x, y, w, h]` in meters); `start_positions_m`; `supply_sites_m` (`[x, y, credits]`)
  - `height` (the height file, normally `height.r16`) and `height_scale_cm` (the height that the file's maximum value 65535 means)
  - `max_step_cm` (default 100): a cell more than this above one of its four neighbors is an impassable cliff edge. Only the upper cell is blocked, so the ground below a cliff stays open.
  - `water_level_cm` (optional): cells lower than this are deep water and impassable; the view draws a water surface over them
  - `terrain_gen` (optional): hills, raised rocks and carved river `channels` that `tools/make_heightmap.py` turns into `height.r16`. `mirror_x: true` copies the west half onto the east, so a 1v1 map's heights are exactly mirrored
  - `civilian_buildings_m` (optional): town houses `[x, y, w, h, roof_height]` in meters. MatchSetup places them as neutral `civilian_house` buildings infantry can garrison (P3-05); `HouseModel` draws them at their size
  - `bridges_m` (optional): bridge decks `[x, y, w, h]` over river crossings. The crossing itself is ground the channels leave uncarved; MatchSetup puts a neutral `bridge` building on each deck (P3-11), so make the deck cover the whole dry gap: when the bridge collapses, its deck's cells are what gets blocked
  - `skirmish` (optional, default false): offered in the skirmish menu
  - `neutral_buildings` (optional): capturable buildings `[building_id, x, y]` in meters, placed neutral and centered on the point (P3-08a). The same list places map barriers (`concrete_barrier`, P3-23c), which aren't capturable. On a mirrored map, give each one its mirror, or put it on the middle line with an even footprint width so it mirrors onto itself
  - `biome` (optional, default `temperate`): `temperate`, `desert` or `winter` (`MapDef.BIOMES`). View only (P3-23): `Biomes` holds each one's ground, water and house colors and how obstacles are drawn (temperate rocks and hedges, desert sandstone mesas, winter pine forests). Obstacles are drawn at exactly their rectangles, so what you see still blocks
  - `ground_patches_m` (optional): ground colored differently, `[x, y, w, h, "#rrggbb"]` in meters, such as Salt Flats' white salt. View only (P3-23c): `TerrainView` blends each one in over a 14 m soft edge (up to four colors per map since P4-17).
  - `ground_paint_m` (optional, P4-17b): painted ground, `[x, y, w, h, "dirt"|"rock"|"mud"]` in meters, from the map editor's Paint tool. View only: `TerrainLayers` mixes each in over a 3 m soft edge.
  - `roads_m` (optional, P4-17): gravel roads, `[width, x1, y1, x2, y2, ...]` in meters. View only: the terrain paints them with ruts along the road and props keep off them; the sim never reads them. `tools/gen_roads.sh` plans them on every skirmish map (`RoadPlanner`: between opposing bases, between allies on four-start maps, and from each town to its nearest base, along vehicle paths over the bridges); re-run it after moving starts, rocks, houses or bridges. The map editor keeps a map's roads when it saves.
- `height.r16`: raw 16-bit little-endian heights, one sample per 2 m cell, row by row from the map's (0, 0) corner. Raw bytes rather than a PNG, because Godot re-encodes imported images (to 8-bit textures); raw data is read exactly the same on every platform, which the deterministic sim needs.
- The sim gets integer heights (`SimMap.height_at`) and the passability grid; `TerrainView` builds the ground mesh from the same heights, so what you see is what the sim uses.
- Scenery (P3-23d, view only): the terrain shader adds procedural grain and patches, and `PropsView` scatters props by biome (temperate bushes and stones; desert stones, dry shrubs and palms by water; winter snowdrifts and young firs), seeded by the map id, never in a base (42 m), on water, or on buildings, obstacles, bridges and supply sites. Units drive through them.
- Later: `splat.png` (terrain texture weights) and hand-placed `props.json` decorations with the final art.
- Sizes: 256×256 m (1v1), 384×384 m (2v2), 512×512 m (4 players). The sandbox is 128×128 m.
- **2v2 skirmish (P3-23b):** the menu's Mode button switches between 1v1 maps (two start positions) and 2v2 maps (four). In a 2v2 you (player 1, blue) and a computer ally (player 3, yellow) face two computers (players 2 and 4). By default the ally plays your faction and both enemies the enemy's; the "Ally" and "Enemy 2" buttons, shown in 2v2 only, pick the ally's and the second enemy's factions (each plays its own faction's computer preset). In the match, "Ally: attack here" (next to the Commander button) and a tap on the map send the computer ally's army at the enemy nearest that point (SimCommand `ALLY_CALL`, answered once by `AiArmy.answer_call`); defending its own base still comes first. Allies share vision; a team loses when all its players are defeated. On a 2v2 map, each odd start must mirror the one before it (`test_maps.gd`).
- **Free-for-all (P4-09):** the Mode button's third choice, on the four-start maps. You (player 1) face three computers (players 2, 3 and 4), each its own team, so every player is everyone's enemy; the last one with buildings wins. The enemy's faction plays player 2, and the same row's buttons pick players 3 and 4 ("Enemy 2", "Enemy 3"). Watching works too: four computers (`MatchConfig.skirmish_ffa`). Fairness (2026-12-01): the four-start maps are mirrored both ways, and computers lay out their bases mirrored both ways too (`AiPlayer._find_spot`); before that, southern starts won every decided free-for-all.
- Maps today:
  - **Riverside** (`riverside`, 256×256 m, the vertical-slice map and the default skirmish map): farmland on both sides of a river running north-south through the middle, two bridges 116 m apart, and a small town on both banks between them. Per side: a safe supply site by the base, two farm expansions (north and south) and a contested site in the town square.
  - **Desert Crossroads** (`desert_crossroads`, 256×256 m, desert): both bases in the south with a block of mesas between them, so armies meet on the northern road through an oasis town (8 houses round a pond) or on the narrow southern track. Per side: a safe site by the base, a west expansion behind a ridge, a north-west one and a contested one at the oasis.
  - **Frostwood** (`frostwood`, 256×256 m, winter): pine forests split the ground into lanes; a logging village (6 houses) sits between the northern bases, and a frozen lake whose thin ice holds no one fills the south middle. Per side: a safe site by the base, a south-west expansion, one on the south shore and a contested one by the village.
  - **Three Bridges** (`three_bridges`, 256×256 m, desert, P3-23c): an irrigation canal runs north-south through the middle with three destructible bridges (P3-11). The middle one is the short road between the bases, past a canal village (4 houses a side); the north and south bridges are the long flanks, with a data center and a field hospital near them. Blowing a bridge closes a lane until engineers repair it. Per side: a safe supply site, north-west and south-west expansions, and a contested one at the village.
  - **Old Town** (`old_town`, 256×256 m, temperate, P3-23c): a city center. 32 town houses infantry can garrison stand in a grid of 8 m streets around a central square, where a data center (capturable: its owner sees 120 m around it) sits on the middle line. A 24 m road runs east-west through the square; the streets favor infantry. Per side: a safe supply site, north-west and south-west expansions, and a contested one on the square, plus a field hospital, a cell tower, a solar farm, an oil field and a rail depot to capture.
  - **Old Frontier** (`old_frontier`, 256×256 m, temperate, P3-23c): an old fortified line. A rock ridge runs north-south through the middle; vehicles cross only through a gate in the north or the south, while in the middle a 24 m stretch of neutral concrete barriers (`concrete_barrier`, tank obstacles that stop vehicles only, P3-10b) lets infantry take the short way past a customs village on each side. Like bridges, the barriers are neutral, so only an attack order targets one (1400 hp each); blowing one open makes a short road for vehicles too. Cell towers overlook the north gate, field hospitals the south one.
  - **Airfield** (`airfield`, 256×256 m, temperate, P3-23c): an abandoned airbase in the middle. A long open runway runs between the bases, lined with eight hangars infantry can hold, and the old control tower (a data center) watches over it; a fence rings the airfield, open at the runway's ends and at gates north and south.
  - **Canyon Maze** (`canyon_maze`, 256×256 m, desert, P3-23c): a sandstone massif cut by three canyons, north, middle and south; a narrow cleft through the middle of the massif links them, so armies can switch canyons out of sight, and rocks narrow the middle canyon near both ends. A data center sits in the north canyon.
  - **Pine Ridge (2v2)** (`pine_ridge`, 384×384 m, winter, P3-23b): two allied bases on the west, two on the east. Pine forests split the ground into a northern and a southern lane and a central valley with a logging village and a data center on the middle line. Allies share a supply site between their bases. Start positions are listed west north, east north, west south, east south, so player n starts at start n.
  - **Salt Flats (2v2)** (`salt_flats`, 384×384 m, desert, P3-23c): two allied bases on the west, two on the east, a mesa between each pair. The middle is a salt flat with no cover at all, a data center at its center and a cell tower on each edge that spots across it; the covered ways round are the oases in the north and south, each a pond (deep water) with a small town of garrisonable houses, a field hospital by the northern one and a rail depot by the southern one.
  - **Frozen Bay (2v2)** (`frozen_bay`, 384×384 m, winter, P3-23c): two allied bases a side with a pine forest between each pair. The middle is a bay of deep water under thin ice that holds no one, so armies meet on the north or the south shore, each with a harbor village of garrisonable houses; a data center on the north shore and a cell tower on the south shore.
  - **Mill River (2v2)** (`mill_river`, 384×384 m, temperate, P3-23b): two allied bases a side with a pine forest between each pair, like Frozen Bay. A river runs down the middle line, deep water crossed only by three bridges (north, center and south) that can be blown and repaired (P3-11); a mill village of garrisonable houses guards each end of the center bridge, with a cell tower beside it. Field hospitals and rail depots sit a little back on each side.
  - **Twin Ridge** (`twin_ridge`, 128×128 m): a small, fast map; the `ai_duel` and determinism-check scenario.
  - **sandbox**: developer test map, not mirrored, not offered for skirmish.
- Every skirmish map is checked by `test_maps.gd` to be an exact mirror (heights, passability, starts, obstacles, houses and supply sites) and to have every base, supply site and house reachable from both starts.

## Map editor (P3-16)

Main menu, "Map editor" (desktop first; taps work too). A top-down view of the map with these tools:

- **Rock:** drag a rectangle of impassable rock or forest.
- **Start:** a start position, numbered; players 1 and 3 are one team.
- **Supply:** a supply site of 20,000 credits.
- **Building:** a neutral building; tap the button again to change the kind (oil field, solar farm, field hospital, data center, cell tower, rail depot, concrete barrier).
- **House:** a garrisonable town house.
- **Hill:** a gentle rise of 2 m, 14 m across (`MapTerrain`). Units see and drive over it.
- **Water:** drag a rectangle of deep water: a river or a lake. Nothing crosses it on the ground, and its banks slope down over 6 m.
- **Bridge:** drag a deck across water. The water under it isn't carved, so the deck is a way across, until someone blows the bridge (P3-11; builders repair it for free).
- **Paint** (P4-17b): drag a rectangle of dirt, rock or mud on the ground; tap the button again for the next one. Scenery only: units drive over it as before.
- **Road** (P4-17b): drag a straight gravel road. Scenery only.
- **Erase:** removes what you tap (painted ground and roads too); a right-click also erases.

**Plan roads** (P4-17b) lays roads between the starts and from each town to its nearest start along the paths a vehicle would drive, in place of the map's roads, like `tools/gen_roads.sh` does for the game's own maps.

While **Mirror** is on, everything is copied across the middle line, so the map is fair for 1v1 and 2v2. **Size** (128 to 384 m) and **Look** (temperate, desert, winter) cycle through their choices.

**Undo** and **Redo** (also Ctrl+Z, and Ctrl+Y or Ctrl+Shift+Z) step back and forward through the last 50 edits: placing, erasing, size and look. Opening a saved map starts a fresh history.

**Check** lists what would spoil a match: not 2 or 4 starts, a start, supply site, building or house that can't be reached, or no room for a base at a start. **Save** writes the map as a mod in `user://mods/map_<id>/` (docs/modding.md), so it appears in the skirmish map list at once and on every later start; copy that folder to share the map. **Play** checks, saves and starts a skirmish on it, or a 2v2 with four starts. **Open a saved map** cycles through the maps saved so far.

A map with hills or water is saved with a height file (`height.r16`) built from its `terrain_gen` block, the same way `tools/make_heightmap.py` builds the game's own maps, and the check above uses those heights, so a river with no bridge shows up as starts that can't reach each other. The model is `MapDoc` (`game/src/editor/map_doc.gd`) with `MapTerrain` (hills, water, bridges) and `MapGround` (painted ground and roads), the undo history `MapHistory` (snapshots of the map's JSON), the screen `MapEditor` and its drawing `MapCanvas`; tested by `test_map_editor.gd` and `smoke_menu.gd`.

## Map design rules

- Each base starts with 1 safe supply site and a natural expansion.
- 2–4 contested supply sites, plus neutral buildings that make the middle worth fighting for.
- At least two attack paths into every base. No unreachable areas.
- Garrisonable civilian buildings and bridges in the middle create tactical choices.
- 1v1 maps must be mirror-fair. Check them with AI-vs-AI runs: neither start position may win more than 55% of the time.
- Biomes for 1.0: temperate farmland, desert town, winter forest.

## Modes

| Mode | Description | Phase |
|---|---|---|
| Sandbox | Developer scene (current) | 0 |
| Skirmish | You against 1–3 AI players; choose faction, color, team, difficulty, starting credits | 1 |
| Multiplayer | LAN (direct) and online (relay); 1v1 to 2v2, then up to 4 players; replays saved automatically | 3 |
| Gauntlet | Beat a ladder of 7 original AI commanders. Each has a personality (for example "Artillery Grinder", "Drone Swarmer") and fights on its own map. ✅ v1 (P4-03): `game/data/gauntlet.json` lists seven fictional commanders by call sign (Viper, Bastion, Circuit, Glacier, Ferryman, Hammer, Zero), each a faction, an AI personality, a difficulty (easy to hard) and a map. You fight them in order with the menu's faction and credits; a win unlocks the next (progress in `user://gauntlet.json`) | 4 |
| Operations | Short scripted missions per faction with objectives and briefings; original story set in a fictional 2026 crisis. Missions are scenarios with a `mission` block (P4-04a, `MissionLoader` documents the format): objectives (destroy, protect, survive, reach, capture, eliminate, and build: have `count` of a unit or finished building, P4-09; by tag or building type; each can start after another; open "reach" areas are drawn in gold on the ground and the minimap, P4-09), and triggers (at a time or after an objective) that show a message, pay credits or spawn tagged units, optionally on an attack-move. The mission ends when every required objective is done (protect objectives must just not fail), or when a required one fails. Before a mission the briefing shows its story and first objectives and the match waits for "Begin"; during it an objectives panel and notices follow them. `game/data/operations.json` lists the operations, played in order from the Operations menu (P4-04b). **Training** comes first (P4-09, America, on the sandbox): one mission, First Command, that walks through moving units, building power and a barracks, training troops and attack-moving on an outpost, with a tip at each step (mouse and touch). Operations, one per faction in the same fictional crisis (P4-04c/d): **Operation Clear Sky** (America, spring 2026: a coalition task force reopens a canal corridor that a rogue border command has closed to aircraft): First Light, Bridgehead, Clear Sky. **Operation Long Watch** (EU, winter 2026: the coalition's supply depot at a frozen harbor): Harbor Lights (hold the depot through timed waves), Glass Mountain (destroy the base behind the attacks). **Operation Sandglass** (UAE, spring 2026: drones from the desert hit the coast's water plants): Oil and Water (take an oil field, then destroy a drone launch site), Procurement (destroy a rushing command post while keeping a procurement office standing). **Operation Homecoming** (North Korea, spring 2026: loyal forces against a renegade border command): Ferry Crossing (a small force with no base crosses a canal and silences artillery), The Last Gun (destroy the renegade base) | 4 (may slip past 1.0) |

## Victory conditions

- Default: destroy all enemy buildings and builders.
- Options: destroy the HQ only; hold the center for a set time.
