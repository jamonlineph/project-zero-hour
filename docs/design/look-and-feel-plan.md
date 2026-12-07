# Look-and-feel plan: the classic 2000s military RTS (2026-12-01)

The owner asked for a plan of what the game still needs to **feel and look like Command & Conquer: Generals – Zero Hour**. This page is that plan: where the game stands, what to do, in what order, and how to tell when it's done. The tasks are in `tasks/BACKLOG.md` as **P4-11 to P4-24**.

## What "like Zero Hour" means here

Golden rule 1 (AGENTS.md) still holds. "Like Zero Hour" means its **genre feel**: fast base-building, big readable armies, loud spectacular battles, distinct factions, commander powers and superweapons, a bright sunlit battlefield and a chunky military interface.

It does **not** mean copying anything from that game:
- no names, units, buildings, powers or voice lines;
- no art, sounds, music, maps or story;
- no recreation of its screens or HUD layout.

Every item below is built from our own designs, generated or commissioned, under the licenses in `docs/06-legal-and-licensing.md`. Nothing from the game's files, and no traced screenshots, ever enters the repository.

## Where the game stands

✅ in the game · ◐ partly there · ✗ missing

### Feel: how it plays and sounds

| Area | Today | Status |
|---|---|---|
| Base building, power, supply trucks, capturable buildings | All there | ✅ |
| Commander ranks and powers, superweapons with countdowns | All there | ✅ |
| Sub-factions (Commands), heroes, veterancy | Two Commands per faction, one hero each, three veteran ranks | ✅ |
| Classic unit tricks | Garrison, transports, stealth, mines, crushing, salvage crates, stances, waypoints, control groups | ✅ |
| **Match pace** | ✅ 2026-12-05 (P4-23): targets in combat.md; computer 1v1s last 12–14 minutes, a tank dies to 3–4 equal tanks in 3–6.5 s; still to check against people | ✅ |
| **Unit voices and an announcer** | ✅ 2026-12-01 (P4-15): generated radio voices, 13 announcements and replies per faction, subtitles | ✅ |
| **Music** | ✅ 2026-12-01 (P4-16): the main theme plus a battle theme that comes in with the fighting, and victory and defeat stings | ✅ |
| **Sound effects** | ✅ 2026-12-01 (P4-14): layered weapons and explosions with terrain echoes, pitch and level variety, distance muffling, engine and rotor loops on the nearest moving vehicles, ambience per biome, building and interface sounds | ✅ |
| **Feedback moments** | ✅ 2026-12-01 (P4-22): a promotion banner and announcement, brighter top-rank marks, unit-ready cues | ✅ |
| Multiplayer staples | ✅ 2026-12-05 (P4-24): 3v3 and six-player free-for-all against computers on Long Valley, eight player colors with a choice, chat in LAN and online matches, watching LAN matches, rematch. ✅ 2026-12-07 (P4-24b): six people in LAN and online games, watchers in online rooms, joining a running match to watch | ✅ |

### Look: how it looks

| Area | Today | Status |
|---|---|---|
| Camera angle and zoom | 55° pitch, zoom, rotate | ✅ |
| **Unit models** | Generated in Blender, art pass 2: textures, baked shading, team colors. ✅ 2026-12-07 (P4-20c): every truck role has its own outline (missile racks, raised launch tube, long howitzer barrel with spades, standing canisters, twin guns, armored troop box, sensor masts), checked in a black-on-white sheet of all 86 units; every vehicle and aircraft wears its faction's insignia and its own number; armor panel and concrete block normal maps on the High preset | ✅ |
| **Buildings** | ✅ 2026-12-05 (P4-20): each faction has its own architecture (glass and parapets; leaning concrete and camouflage nets; stepped desert blocks and domes; pitched roofs and solar panels). ✅ 2026-12-07 (P4-20b): each role has its own outline on top (watchtower, gantry crane, cooling tower, control tower, tower crane, drone catapult, radome) | ✅ |
| **Animations** | ✅ 2026-12-05 (P4-20): gun recoil, aircraft banking, turning dishes, smoking stacks. ✅ 2026-12-07 (P4-20b): wheels roll, tracks run, dishes turn in place, steam from cooling towers | ✅ |
| **Battle effects** | ✅ 2026-12-01 (P4-11): textured fireballs, smoke, fire, sparks, debris, dust, scorch marks, shockwave rings; shells and missiles visible in flight with trails | ✅ |
| **Damage states** | ✅ 2026-12-01 (P4-12): smoke below half health, fire below a quarter; burning wrecks; buildings go up in stages | ✅ |
| **Deaths and wrecks** | ✅ 2026-12-07 (P4-12b): charred hulks, turrets blown off, light vehicles rolled over, aircraft crashing out of the sky, buildings collapsing into rubble; bridges collapse | ✅ |
| **Construction** | ✅ 2026-12-05 (P4-20): buildings go up inside a scaffold with sparks flying | ✅ |
| **Terrain** | ✅ 2026-12-02 (P4-17): textured layers (grass, sand or snow; dirt, rock on cliffs, wet banks), gravel roads between the bases on every skirmish map, rippling water; the editor's layer brush is still to do (P4-17b) | ✅ |
| Map dressing | ✅ 2026-12-02 (P4-19): boulder clusters and stepped mesas instead of boxes; power poles, parked and wrecked cars and yard fences in towns | ✅ |
| Lighting | ✅ 2026-12-01 (P4-18): sun, sky and exposure per biome | ✅ |
| **Interface** | ✅ 2026-12-02 (P4-21): riveted metal plates and beveled buttons skinned per faction, a resource bar with icons, portraits in the selection panel | ✅ |
| Menus and loading | ✅ 2026-12-05 (P4-21, P4-21b): the main menu on a plate over a live battle; a loading screen with the map, the sides and a tip; faction cards with pictures to pick a side | ✅ |

The game already **plays** like the genre. What's missing is mostly **sound and spectacle**: voices, music, fire and smoke, a richer battlefield and a themed interface. That's where the plan starts.

## The plan

Sizes: **S** is about one agent session, **M** two or three, **L** many. "Owner" marks what an agent can't finish alone.

### Stage 1: battles that look and sound big

| Task | What | Done when | Size |
|---|---|---|---|
| **P4-11** Effects pass 2 | Explosions with a fireball, smoke column, sparks and flying debris. Missile and rocket smoke trails. Dust behind moving vehicles. Scorch marks and craters that fade after a minute. Shockwave rings for big blasts. Quality tiers (particle caps for phones). | Side-by-side screenshots of a tank battle before and after; the perf harness stays within its limits on the Mobile tier | M |
| **P4-12** Damage states and deaths | Smoke below half health and fire below a quarter, on units and buildings. Vehicle deaths in a few variants (burning hulk, popped turret). Buildings crumble into rubble with a dust cloud. Infantry deaths. | A damaged base visibly smokes; every unit class has a death that reads at default zoom | M |
| **P4-13** Superweapon and power spectacle | Each superweapon gets its own large effect (original). A map-wide warning when one fires, and camera shake. Commander powers get distinct visuals instead of the shared explosion. | Each of the four superweapons and the strike powers looks different in a screenshot | S |
| **P4-14** Sound pass 2 | Layered weapon sounds by caliber, with near and far versions and distance falloff. Engine and rotor loops. Ambience per biome. Building sounds. Themed interface clicks. | A battle heard from far away sounds different from one up close; no sound repeats a robotic loop | M |

### Stage 2: voices and music (owner needed)

| Task | What | Done when | Size |
|---|---|---|---|
| **P4-15** Announcer and unit voices | **Agent:** a voice-set data format per faction; hooks for every event (base under attack, unit ready, building complete, low power, superweapon detected or launched, rank up, hero ready); subtitles; a volume slider; placeholder lines. **Owner:** recorded lines from voice actors, or a text-to-speech voice whose license allows it (CC0, CC-BY or CC-BY-SA, checked first). | Every event speaks; three to four acknowledgement lines per unit type and order (select, move, attack); subtitles can be turned on | M + owner |
| **P4-16** Soundtrack and dynamic music | 6–8 tracks: menu, calm build-up, battle, victory, defeat, with faction flavors. The music gets louder and faster as the fighting grows and settles when it stops. **Owner:** commissioned or licensed tracks (allowed licenses only). **Agent:** the intensity system and generated placeholders until then. | Music changes with the fighting within about 10 s; no track loops audibly in a 15-minute match | M + owner |

### Stage 3: a world that looks lived-in

| Task | What | Done when | Size |
|---|---|---|---|
| **P4-17** Terrain pass 2 | Several painted ground layers (grass, dirt, rock on slopes, sand, snow, road) mixed per cell. Cliff faces. Shorelines and better water. A paint brush for the layers in the map editor. | Every skirmish map repainted; a screenshot shows roads, rock and grass without visible tiling | L |
| **P4-18** Lighting and color per biome | Sun angle, sky, ambient light and color grading per biome, matching the "sunlit, high-contrast" art direction. Quality tiers for shadows. | Temperate, desert and winter screenshots each look distinct and bright; Mobile tier within budget | S |
| **P4-19** Map dressing | Fences, power poles, parked and wrecked civilian cars, more tree and rock variety, animated oil pumps and radar dishes, town streets. Editor brushes to scatter them. | Each map has a town or industrial area that reads as a place, not as boxes | M |

### Stage 4: units and buildings with character

| Task | What | Done when | Size |
|---|---|---|---|
| **P4-20** Models pass 3 | Each faction gets its own **building architecture** set (shapes, not only colors). Unique silhouettes for every unit. Original insignia and unit-number decals. Normal maps where phones can afford them. Animations: tread motion, gun recoil, aircraft banking, construction scaffolding, idle motion on buildings (dishes, fans, smoke stacks). | A silhouette test: every unit and building can be told apart in a black-on-white render; a construction yard visibly works | L |

### Stage 5: screens and controls

| Task | What | Done when | Size |
|---|---|---|---|
| **P4-21** Interface and menu art | Original frame art for the HUD in a rugged military style (metal, rivets, olive and sand), skinned per faction. Unit portraits rendered in Blender for the selection panel. A main menu with a live 3D battle behind it. A loading screen with the map, the factions and tips. A faction picker with art. Our own layout stays, not that game's. | Owner sign-off on screenshots of the HUD, main menu and loading screen | M |
| **P4-22** Feedback and controls | A rank-up fanfare and a visible promotion moment. Clearer veterancy chevrons and a glow at the top rank. Select every unit on screen, select all of a type across the map, follow a unit, edge scrolling on desktop, jump to the last event. | Each control listed in controls-and-ui.md with a test | S |

### Stage 6: pace and bigger matches

| Task | What | Done when | Size |
|---|---|---|---|
| **P4-23** Pace and time-to-kill tuning | Set targets: a 1v1 on Normal lasts about 12–18 minutes; a main tank dies to 3–4 equal tanks in about 4–6 s; first contact around minute 3. Measure them with computer matches, then tune build times, speeds and damage. | The targets are written in combat.md and the measurements meet them on two maps | M |
| **P4-24** Bigger matches and multiplayer staples | 6-player maps and up to 6 players in skirmish (performance permitting). In-game chat for LAN and online. Observer seats. Rematch. Player color choice. | A 6-player skirmish runs within the phone budget; chat works in smoke_lan | L |

## Order and why

1. **P4-11, P4-12, P4-13**: the biggest gap you can see in one screenshot, and agents can do all of it.
2. **P4-15**, wiring now, then voices: the biggest gap you can hear. The wiring doesn't wait for recordings.
3. **P4-17, P4-18, P4-19**: the battlefield is on screen the whole match.
4. **P4-21**: the interface is the other thing on screen the whole match.
5. **P4-20**: the longest task; it can run alongside the others.
6. **P4-14, P4-16**: sound and music, partly waiting on the owner.
7. **P4-22, P4-23, P4-24**: feel tuning and bigger matches, once it looks and sounds right.

## How we check

- **Screenshots, before and after**, for every visual task, kept in `docs/screenshots/` (the owner prefers screenshots to video). The owner compares them with their own memory of the classic games; no screenshots of other games go into the repository.
- **A look checklist** for every screenshot:
  - Can you tell each faction apart from color and shape alone?
  - Does every explosion look bigger than the unit that caused it?
  - Can you see which units are hurt?
  - Is the ground interesting, not flat color?
  - Does the interface look like equipment, not like a web page?
- **Phone budgets**: every visual task keeps `tools/run_perf.sh` within its limits and respects the triangle and texture budgets in `docs/04-art-pipeline.md`. Heavy effects get Low/Medium/High settings, not removal.
- **Playtests** for the feel tasks (P4-22, P4-23): the owner plays a skirmish on Normal and reports what felt slow, weak or confusing.

## What the owner needs to provide

- **Voices** (P4-15): voice actors or approved recordings. Without them the game ships with placeholder or text-to-speech lines.
- **Music** (P4-16): commissioned or licensed tracks.
- **Sign-off** on the interface and menu art direction (P4-21) before the full pass.
- Optionally, sound effects from CC0 libraries to replace generated ones (P4-14). Each file needs a row in `ASSET_MANIFEST.csv`.
