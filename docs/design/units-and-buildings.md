# Units and buildings

Rosters as **role × faction** tables. Every faction fills the same roles in its own way.

- Names here are working names. "X-class" marks a real-world reference and **never appears in the game**.
- IDs (`us_mbt` and so on) are the data file names in `game/data/units/` and `game/data/buildings/`. Prefixes: `us_` America, `ph_` the Philippines, `cn_` China, `eu_` EU (before 2026-12-11: `ae_` UAE and `kp_` North Korea). The Philippine roster came in P3-26c and China's in P3-26d1 (2026-12-12); [factions.md](factions.md) has the designs and lists what changed.
- First-pass numbers for the Phase 2 matchup (America vs North Korea) are in [vertical-slice.md](vertical-slice.md). Ids marked ✓ already exist with placeholder art.
- The UAE's first roster (P3-02a) is in `game/data/` with first-pass numbers: fewer, pricier, faster units. Its raider is simply fast until terrain types exist (P3-02d); the swarm-drone truck came in P3-02c; procurement (the Defense Procurement Office) in P3-02e, retired in P3-26c2 for the Philippines' Remittance Office.
- The EU's first roster (P3-12a) is in `game/data/` too: tough, well-rounded units, combat medics and logistics trucks with healing auras (`heal_aura`), and a patrol fighter for the air-policing power. Its three doctrine units arrived in P3-12b (below); the interoperability bonus comes in P3-12c.

## Units

| Role | America (`us_`) | Philippines (`ph_`, P3-26c) | China (`cn_`, P3-26d1) | EU (`eu_`) |
|---|---|---|---|---|
| Builder | Armored engineer vehicle `engineer` ✓ | Combat engineer truck `engineer` ✓ | Combat engineer vehicle `engineer` ✓ (also digs trenches) | Engineer tank `engineer` ✓ (repairs faster) |
| Gatherer | Logistics truck `logistics_truck` ✓ (self-driving upgrade) | Supply jeepney `logistics_truck` ✓ (normal truck numbers) | Armored logistics truck `logistics_truck` ✓ | Logistics truck `logistics_truck` ✓ (repairs vehicles nearby) |
| Basic infantry | Rifle squad `rifle_squad` ✓ | Rifle squad `rifle_squad` ✓ | Infantry squad `infantry_squad` ✓ (cheap, mass); robot squad `robot_squad` ✓ (P3-26d1: armed four-legged robots from the drone launch site, never gain veterancy) | Rifle squad `rifle_squad` ✓ |
| Anti-tank infantry | Top-attack missile team `at_team` ✓ | Anti-tank team `at_team` ✓ | Missile team `at_team` ✓ (Bulsae-class) | Missile team `at_team` ✓ |
| Specialist | Sniper team `sniper_team` ✓: spots for the kill chain, detects stealth | Scout Ranger team `sf_team` ✓: calls precision strikes, disables buildings | Infiltration team `infiltrators` ✓: stealthy, sabotage | Combat medic team `medics` ✓: heals infantry |
| Elite (limit 1) | Special recon team `recon_team` ✓: marks targets for every long-range weapon | Marine Raider team `guard_unit` ✓: elite assault infantry | Forward spotter team `spotter_officer` ✓: doubles artillery accuracy nearby | Doctrine unit (see below) |
| Light vehicle | JLTV-class `light_vehicle` ✓ (roof machine gun, carries one squad; P3-01) | Jungle patrol vehicle `raider` ✓ (fast off-road) | Light utility truck `light_truck` ✓ (cheap, carries two squads; P3-01) | Boxer-class 8×8 `apc` ✓ |
| Armored transport | Bradley-class IFV `ifv` ✓ | Amphibious assault vehicle `ifv` ✓ (swims, P3-26d2) | Amphibious IFV `ifv` ✓ (swims, P3-26d2) | CV90-class IFV `ifv` ✓ |
| Main battle tank | Abrams-class `mbt` ✓ + active protection | Light tank `mbt` ✓ (P3-26c: cheaper, lighter, faster; no main battle tank) | Main battle tank `mbt` ✓ + cage armor; amphibious light tank `amphibious_tank` ✓ (Amphibious Assault Command's unit, P3-26d1; swims, P3-26d2) | Leopard 2A8-class `mbt` ✓ |
| Artillery | HIMARS-class `rocket_artillery` ✓ (shoot and scoot) | Coastal missile launcher `rocket_artillery` ✓ (P3-26c: few very long-range missiles, 200 m, hard on vehicles, needs a spotter); truck-mounted howitzer `howitzer` ✓ | Self-propelled howitzer `howitzer` ✓; guided rocket launcher `rocket_artillery` ✓ (P3-26d1: guided rockets, 160 m, need a spotter); long-range rocket system `long_range_rockets` ✓ (Rocket Force Command's unit, 260 m) | CAESAR-class truck howitzer `howitzer` ✓ (fast to deploy) |
| Anti-air | M-SHORAD-class `shorad` ✓ | Air defense vehicle `shorad` ✓ | Pongae-class missile vehicle `shorad` ✓ | IRIS-T-class `shorad` ✓ |
| Counter-drone | Laser vehicle `laser_cuas` ✓ | Anti-drone gun truck `laser_cuas` ✓ (P3-26c: an airburst gun, no laser) | Jamming vehicle `ew_vehicle` ✓ (jamming field) | Gun-drone interceptor truck `cuas_truck` ✓ |
| Recon drone | Small recon drone `recon_drone` ✓ | Coast watch drone `recon_drone` ✓ (longer flights, wider view) | Recon drone `recon_drone` ✓ | Eurodrone-class MALE drone `recon_drone` ✓ |
| Strike drones | Loitering munition team `loitering_team` ✓ (from the barracks; P3-01) | — (the swarm-drone truck moved to China in P3-26d1) | Loitering munition team `loitering_team` ✓; swarm-drone truck `swarm_launcher` ✓ (from the drone launch site, P3-26d1) | Loitering munition team `loitering_team` ✓ |
| Attack helicopter | Apache-class `attack_heli` ✓ | Apache-class `attack_heli` ✓ | — | Tiger-class `attack_heli` ✓ |
| Air transport | MV-75-class tiltrotor `tiltrotor` ✓ | Utility helicopter `transport_heli` ✓ | Transport helicopter `transport_heli` ✓ | NH90-class `transport_heli` ✓ |
| Fighter / strike | F-35-class `stealth_fighter` ✓ + drone wingmen `wingman_drone` | Light combat jet `fighter` ✓; close-support turboprop `turboprop` ✓ (P3-26c: slow, cheap, strafes with guns and rockets, rearms at the airbase) | Old strike jet `strike_jet` ✓ (cheap, fragile; from the hardened airstrip `cn_airstrip`) | Eurofighter-class `fighter` ✓ |
| Deception | — | — | Inflatable decoys: the Decoy Deployment power ✓ (`cn_decoy_tank`) | — |

**EU doctrine units** (one per doctrine, chosen at match start): Heavy Armor → breakthrough tank `heavy_mbt`; Air Mobile → air-assault squad `air_assault` (dropped by helicopter: a finished squad is flown from the map edge to the barracks' rally point, P3-12b); Integrated Air Defense → long-range air-defense vehicle `lr_sam` (SAMP/T-class). In the game since P3-12b: `eu_heavy_mbt` (1,700 hp, 130 mm gun, crushes, 1,800 credits), `eu_air_assault` (rifles and anti-tank missiles, 450; walks until air transports exist) and `eu_lr_sam` (120 m anti-air missiles, 1,600). Each needs its doctrine (`requires_unlock`). **Transport helicopters (P3-04b):** each faction's airfield builds one (America and the Philippines carry 3 squads, the EU 3, China 2). Infantry board it like an IFV, ride over rivers and cliffs, and get out on the nearest open ground with Unload; shot down, everyone aboard is lost. The EU's air-assault squads ride theirs into battle.

## Buildings

| Role | America | Philippines (P3-26c) | China (P3-26d1) | EU |
|---|---|---|---|---|
| HQ | Command HQ `command_hq` ✓ | Command HQ `command_hq` ✓ | Command HQ `command_hq` ✓ | Coalition HQ `command_hq` ✓ |
| Power | Microreactor `microreactor` ✓ | Geothermal plant `power_plant` ✓ | Power plant `power_plant` ✓ | Power station `power_station` ✓ |
| Infantry | Barracks `barracks` ✓ | Barracks `barracks` ✓ | Barracks `barracks` ✓ | Barracks `barracks` ✓ |
| Supply drop-off | Logistics hub `logistics_hub` ✓ | Logistics hub `logistics_hub` ✓ | Logistics hub `logistics_hub` ✓ | Logistics hub `logistics_hub` ✓ |
| Vehicles | Vehicle depot `vehicle_depot` ✓ | Vehicle depot `vehicle_depot` ✓ | Vehicle plant `vehicle_plant` ✓ | Vehicle works `vehicle_works` ✓ |
| Air | Airbase `airbase` ✓ (rearm pads) | Airbase `airbase` ✓ | Hardened airstrip `airstrip` ✓ | Airbase `airbase` ✓ |
| Drones | Drone operations center `drone_center` ✓ | Drone hangar `drone_complex` ✓ (coast watch drones) | Drone launch site `drone_launch_site` ✓ (recon drones, loitering teams, robot squads, swarm-drone trucks) | Drone center `drone_center` ✓ |
| Tech and upgrades | Battle network center `network_center` ✓ (researches Networked Fires: +15% range for rocket artillery and loitering teams) | Remittance office `remittance_office` ✓ (40 credits every 10 s, at most 2; P3-26c2) | Fire control center `artillery_post` ✓ (90 m counter-battery radar; researches Rocket Ranging: +15% range for guided rocket launchers) | Joint command center `joint_command` ✓ (researches Joint Fires: +15% range for howitzers) |
| Radar and intel | Space operations center `space_ops` ✓ (sees 120 m) | Coast watch center `intel_center` ✓ (sees 120 m) | Jamming station `ew_station` ✓ (jams drones within 50 m while powered; sees 80 m) | Satellite ground station `sat_station` ✓ (sees 120 m) |
| Special | — | — (the UAE's procurement office is retired, P3-26c2) | Hardened gun position `gun_position` ✓ (a dug-in long-range gun, 2,600 hp) | Field hospital `eu_field_hospital` ✓ (heals infantry within 30 m) |
| Ground defense | Hardened bunker `bunker` ✓ (can be garrisoned) | Fortified post `fortified_post` ✓ | Trench line `trench_line` ✓, tank obstacles `tank_obstacles` ✓, unmanned sentry post `sentry_post` ✓ (P3-26d1: an automatic gun, 35 m, hits infantry, light vehicles and drones; it replaced the minefields) | Bunker `bunker` ✓ |
| Air defense | Long-range air-defense site `sam_site` ✓ | THAAD-class site `sam_site` ✓ (best against missiles) | Air-defense site `sam_site` ✓ | SAMP/T-class site `sam_site` ✓ (shares targets) |
| Close-in defense | Gun turret `point_defense` ✓ (drones and aircraft) | Gun turret `point_defense` ✓ (airburst gun) | Anti-aircraft gun nest `aa_guns` ✓ | Gun-missile turret `point_defense` ✓ |
| Superweapon | Hypersonic battery `hypersonic_battery` ✓ | Air Strike Wing `strike_package` ✓ | Drone Mothership `drone_mothership` ✓ | Cruise missile battery `cruise_battery` ✓ |

## Heroes (P4-10, one per faction; our own designs)

A hero is a single elite unit: commander rank 3 to train, one per player at a time (alive or queued; a fallen hero can be trained again), two abilities each. Two ability kinds are new with them: **EMP** (enemy vehicles and drones in an area can neither move nor fire for a while, shown by a blue "EMP" over them; infantry, aircraft and buildings aren't affected) and **Rally** (the hero's side nearby gets health back at once and reloads faster for a while; used at once, no target). Computers train their hero when they can afford it and use both abilities (`HeroAbilities`, `AiProduction._hero`, `AiTactics`).

| Faction | Hero | Trained at | Cost | Abilities |
|---|---|---|---|---|
| America | Pathfinder Commander (infantry; stealthy, sees stealth, carbine and anti-tank missile) | Barracks | 1500 | EMP Charge (12 m, up to 30 m away, 12 s); Laser Designation (3 guided rockets, 90 m) |
| China | Joint Operations Commander (infantry officer; spotter) | Barracks | 1400 | Precision Salvo (4 guided rockets, 150 m); Drone Swarm (6 strike drones, 100 m) |
| Philippines | Haribon Command Vehicle (fast wheeled; machine gun and counter-drone gun) | Vehicle depot | 1800 | Coastal Strike (3 coastal missiles, 120 m); Bayanihan Rally (25 m: +30% health, reloads 20% faster, 15 s) |
| EU | Cyber Warfare Command Vehicle (wheeled; machine gun, jamming field) | Vehicle works | 1800 | Blackout (EMP, 18 m, up to 70 m away, 10 s); Cyber Intrusion (hacks a building within 60 m for 30 s) |

## Superweapons (one per faction, countdown visible to everyone)

All conventional. Each resolves as sim entities that can be intercepted where that makes sense.

In the game (P3-03): each is a building (5,000 credits, commander rank 3, one per player: `limit`, `requires_rank`) with a `superweapon` ability. Its 4-minute charge starts when it is finished and again after each launch; every player sees each superweapon's countdown under the top bar. It fires anywhere on the map, needs no sight, and can't fire while disabled. America: one `hypersonic_missile` (1,600 damage, 400 hp, very fast); the Philippines: 4 `strike_package_jet` (3 bombs each); China (P3-26d1): 24 `mothership_drone` (20 hp each) that fly from the Drone Mothership itself to the target; EU: 12 `cruise_missile`. The AI builds its superweapon after its build order once it reaches rank 3, and fires it at its attack target.

| Faction | Effect | Counterplay |
|---|---|---|
| America | One heavy, precise hit with a short warning | Hard to intercept; destroy the battery, or spread out |
| Philippines | The Air Strike Wing: four light attack jets fly in from off-map and bomb a target area | Fighters and air-defense sites can shoot down the jets |
| China | The Drone Mothership releases 24 strike drones that fly from the building to the target area and dive on it | Air defense between the mothership and the target thins the swarm; spread out |
| EU | Twelve low-flying cruise missiles, hard to see until close | Short-range air defense near the target |

## Neutral buildings (capturable)

| Building | Effect |
|---|---|
| Oil field | Income |
| Field hospital | Heals nearby infantry |
| Data center | Reveals an area |
| Rail depot | Faster vehicle production |
| Solar farm | Free power |
| Cell tower | Extends the kill-chain spotting range |

In the game (P3-08a): `oil_field` (60 credits every 10 s), `solar_farm` (6 power), `field_hospital` (heals its owner's infantry within 25 m by 3% a second) and `data_center` (120 m of sight). Infantry capture one by standing next to it for 6–8 s (`capture_s`); leaving, or another side's capturer arriving first, starts it over, and enemies take it back the same way. Captured buildings don't keep a player alive and turn neutral again when their owner is defeated. The skirmish maps place them mirrored (`neutral_buildings` in map.json). P3-08b adds the `rail_depot` (its owner's vehicles build 25% faster: `vehicle_build_bonus_percent`) and the `cell_tower` (a kill-chain spotter with 80 m of sight: `"spotter": true` on a building).
