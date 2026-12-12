# Mechanics checklist

Every mechanic in the game, its status, and the backlog task that builds it. These are genre mechanics; the content that uses them is original (see [../00-vision.md](../00-vision.md)).

Status: ✅ built · 🔄 in progress · ⬜ planned

## Economy and base building

| Mechanic | Spec | Task | Status |
|---|---|---|---|
| Builder units | Builders construct structures anywhere on valid ground (no build radius) and repair them (mine clearing: P3-10) | P1-12 | ✅ |
| Construction | Placing a building reserves its footprint and charges its cost. Builders drive next to it and it rises over `build_time`; extra builders add half speed each | P1-12 | ✅ |
| Supply harvesting | Logistics trucks load 300 from finite supply sites and unload at drop-off buildings (logistics hubs, which come with a free truck) | P1-15 | ✅ |
| Capturable neutral buildings | Infantry capture neutral structures: oil field (income), field hospital (heals infantry), data center (reveals area), rail depot (faster vehicles), solar farm (power) | P3-08 | ✅ (P3-08a: capturing, oil field, solar farm, field hospital, data center; P3-08b: rail depot, cell tower) |
| Power grid | Buildings produce or use power. Low power halves production speed and switches off armed structures (radar effect comes with the minimap) | P1-16 | ✅ |
| Production | Per-building queues (up to 9, paid up front), rally points, cancel with full refund | P1-13 | ✅ |
| Tech tree | Units and buildings list `requires` building ids (checked in the sim; references validated at load). Rank requirements: P2-09 | P1-14 | ✅ |
| Sell and repair | Sell for 50% (scaled by health); builders repair 1%/s for half the price per 100% | P1-12 | ✅ |
| Upgrades | Global (researched at a building, applies to all matching units, now and later) and per-unit kits. Upgrades show on the model (`upg_*` nodes) | P2-05 | ✅ |

## Combat

| Mechanic | Spec | Task | Status |
|---|---|---|---|
| Movement | Fixed-point movement toward a target | P0 | ✅ |
| Group movement | One route per group (leader), followers copy it; compact groups keep their layout, spread groups form a grid | P1-05 | ✅ |
| Turning | Units turn at `turn_rate` (data: `turn_rate_deg_per_s`, missing = instant); they creep at 25% speed until facing within 22.5° of their heading | P1-02 | ✅ |
| Pathfinding | Grid A* (8 directions, no corner cutting, deterministic tie-breaks, weighted heuristic), line-of-sight smoothing, nearest reachable spot for blocked goals. Flow fields for big groups come in P1-05; speed-up in P1-04b | P1-04 | ✅ (speed: P1-04b) |
| Avoidance | Units push apart deterministically; moving units nudge idle ones aside; rocks and buildings block pushes | P1-06 | ✅ |
| Health and death | hp, death at 0, removal at the end of the tick, `died` events (wrecks come with P1-22) | P1-07 | ✅ |
| Weapons | Range, reload, instant / ballistic / guided projectiles, splash (enemies only), min range, target categories | P1-08 | ✅ |
| Damage types × armor classes | Damage multiplier table (`game/data/damage_matrix.json`, [combat.md](combat.md)) | P1-09 | ✅ |
| Attack orders | Attack unit, attack-move, stop, hold position (guard later) | P1-10 | ✅ |
| Heroes | One elite unit per faction from commander rank 3, one at a time; EMP (enemy vehicles and drones stop) and Rally (heal, faster reloads) abilities (`HeroAbilities`; units-and-buildings.md) | P4-10 | ✅ |
| Salvage crates (skirmish option) | A destroyed vehicle leaves a crate worth 20% of its cost; the first ground unit of any side to reach it collects the credits; crates last 90 s (`SalvageSystem`) | P4-10 | ✅ |
| Stances | Aggressive (default: idle units engage enemies that come near and return to their spot, within a 30 m leash), hold ground, hold fire (`Stances`) | P4-10 | ✅ |
| Queued orders | A move, attack-move or attack given with Shift waits for the unit's current order to end, then starts; a group keeps its layout from step to step; an attack on a target that died or went out of sight is skipped; any other order drops the queue (`Waypoints`, in the sim and the replay) | P4-09 | ✅ |
| Fire at the ground | Area weapons (splash, against ground targets; not drone attacks, jets or drones) shell a chosen point until another order, even where nothing is seen; units close in until it is in range and wait if it is too close for every such weapon. Their other weapons keep choosing targets. Splash hurts only enemies (`GroundFire`) | P4-09 | ✅ |
| Vision and fog of war | Per-team visibility on 8 m cells (updated every 3 ticks), explored memory, shared allied vision; only visible enemies can be targeted or clicked. Fog rendering: P1-27 | P1-11 | ✅ |
| Veterancy | Three ranks from cost-weighted damage dealt (1x/2x/4x own cost): +damage, +armor, self-repair at rank 3 (`rules.json`) | P1-17 | ✅ |
| Garrisoning | Infantry enter buildings and fire from them; flame/thermobaric weapons clear them. v1: town houses (neutral, 2 squads, belong to whoever is inside), bunkers and trench lines (2 squads); +5 m range from inside; can't be shot directly, splash stopped except thermobaric (50%), which also hits occupants when it hits the building; "Exit all" lets them out; a destroyed building throws them out hurt (25% of max hp). The AI keeps up to 2 squads in town houses on its half | P3-05 | ✅ v1 |
| Transports | Vehicles carry infantry; some have firing ports. In the game (P3-06): IFVs and the EU's 8x8 carrier take 2 squads (`transport_capacity`); right-click your transport with infantry to board, "Unload" to get out; passengers ride along, fire from inside (firing ports, +5 m like a bunker), can't be shot, and come out hurt if it is destroyed | P3-06 | ✅ v1 |
| Crushing | Main battle tanks (`"crusher": true`) run down enemy infantry they drive into: 100% of the victim's max hp per second while it touches the front of a moving tank (`CrushSystem`, `crush_percent_per_s` in rules.json, the `crush` row of the damage matrix). Parked tanks, side brushes, friends, vehicles and garrisoned units are safe. Light obstacles (fences, wrecks) come with map props (P3-23d) | P3-07 | ✅ |
| Stealth and detection | Stealthed units are invisible until they fire or a detector is near In the game (P3-09): stealthy units (North Korea's infiltration team) are hidden and can't be targeted unless an enemy detector has them in range (America's sniper team 45 m, every recon drone 30 m), an enemy unit is within 6 m, or they fired in the last 3 s (`StealthSystem`). | P3-09 | ✅ v1 |
| Mines and obstacles | Engineers lay mines, trenches and tank obstacles In the game (P3-10a): North Korea's engineers lay minefields (250 credits): units walk over them, enemies can't see them until a detector is near, and the first enemy ground unit within 2.5 m sets one off (420 anti-tank damage, 4 m splash). Tank obstacles (P3-10b): North Korea's engineers build rows of concrete blocks (`cn_tank_obstacles`, 150 credits, 2×2 cells, 1400 hp) that stop every ground vehicle while infantry walk between them. Vehicles path on a grid of their own, made when the first obstacle goes down (`SimMap.vehicles`, `SimWorld.vehicle_pathfinder`), so maps without obstacles cost nothing extra; nothing can be built on top of them, and destroying them reopens the way. The North Korean computer lays up to three minefields ahead of its base, across the way an attack comes in, once its build order is done and it has money to spare (rushers don't). Since P3-26d1 no faction lays mines: China's unmanned sentry post took their place. The mine code and the AI's `mines` preset setting stay, tested with the old minefield (`game/tests/fixtures/cn_minefield.json`). | P3-10 | ✅ |
| Bridges | Destructible; builders repair them | P3-11 | ✅ v1: each map deck is a neutral, walkable `bridge` (3,000 hp). Only an attack order hits one (A, then click it); at 0 hp it collapses: ground units on it fall, the crossing is blocked, and any side's builders repair it for free, reopening at 50% (`BridgeSystem`) |
| Amphibious units | Some vehicles cross deep water | P3-26d2 | ✅ Units with `"amphibious": true` (China's amphibious light tank and IFV, the Philippines' amphibious assault vehicle and the Haribon hero) path over deep water on a grid of their own (`SimMap.amphibious`, `SimWorld.amphibious_pathfinder`), made when the first one arrives on a map with water; tank obstacles and buildings still stop them. Afloat they move at 50% speed (`rules.json` `amphibious`). Passengers unloaded on the water get out on the nearest open ground within 32 m, or stay aboard; a transport destroyed in deep water sinks with them (factions.md "Amphibious movement") |
| Aircraft | Limited ammo, return to the airbase to rearm; helicopters hover. In the game (P3-04a): attack helicopters for America, the UAE and the EU (missiles and a cannon with `ammo`), built at an airbase; empty, they fly home, rearm and repair there (`AirSystem`). Rifles, machine guns and autocannons can shoot at aircraft (small arms do 10%). Jets (P3-04b): America's stealth fighter, the UAE's multirole fighter and the EU's air-superiority fighter from their airbases, North Korea's strike jet from its hardened airstrip. Jets can't loiter: when an order is done and nothing is left to shoot, they fly home, even with ammo left; parked with no order, they hold their fire. A weapon out of ammo lets go of its target, so an attack-move closes in for the next weapon. Jets don't hover to fire: they make strafing passes (`JetPasses`), flying through and on past the target (`pass_cm`, 30 m), then turning back (they have a turn rate) for another pass, firing as they go; an attack-move or patrol flies on once nothing is left to hit. Helicopters still stop to fire | P3-04 | ✅ |

## 2026 systems (what makes this game different)

| Mechanic | Spec | Task | Status |
|---|---|---|---|
| Drone endurance | Drones fly for `endurance_s`, then return to their launcher or crash | P2-01 | ✅ |
| Counter-drone | Lasers (single target, unlimited shots), microwave (cone, area), airburst guns; jammers come with P2-03 | P2-02 | ✅ |
| Jamming fields | Areas where enemy drones lose control and guided weapons lose accuracy; fiber-optic drones are immune | P2-03 | ✅ |
| Spoofing | Ability: enemy drones in an area retarget randomly (deterministic RNG) | P2-03 | ✅ |
| Kill chain | Long-range weapons can only fire at targets a friendly spotter has marked. Losing the spotter breaks the shot | P2-04 | ✅ |
| Active protection | Tanks carry N charges that intercept incoming missiles or drones, then reload slowly | P2-06 | ✅ |
| Cage armor | The first drone hits on a caged vehicle do a quarter of their damage | P2-06 | ✅ |
| Interceptable strikes | Strategic missiles and air strikes fly visibly; air-defense sites with interceptor stock can shoot them down | P2-07 | ✅ |
| Decoys | Inflatable decoys look real to the enemy (shown as real units) until scouted at close range | P2-08 | ✅ |

## Commander and strategy

| Mechanic | Spec | Task | Status |
|---|---|---|---|
| Commander XP and ranks | XP from cost-weighted damage dealt plus a building-kill bonus; ranks 1–5 (`rules.json`). Points and powers: P2-09 | P1-18 | ✅ (points: P2-09) |
| Power tree | Spend points on powers and unlocks per faction ([commander.md](commander.md)) | P2-09 | ⬜ |
| Superweapon | One per faction; a countdown visible to all players; can be intercepted or destroyed | P3-03 | ⬜ |
| Sub-faction variants | Commands: the standard one and two more per faction, picked before a match; starting upgrades, price changes and ruled-out units (`docs/design/factions.md`, `CommandRules`) | P5-02 | ✅ |
| Procurement and sovereign fund (the UAE's; retired) | Off-map unit orders delivered by air; interest on banked credits | P3-02 | ✅ (fund P3-02b, procurement P3-02e); no faction has them since P3-26c2, code kept and tested (`docs/design/economy.md`) |
| Remittance offices and Bayanihan (Philippines) | A flat income per office (at most 2); still infantry help build and repair | P3-26c2 | ✅ (`docs/design/economy.md`, `docs/design/factions.md`) |

## Modes and meta

| Mechanic | Task | Status |
|---|---|---|
| Skirmish vs AI (difficulties, personalities) | P1-31, P2-11, P3-13 | ⬜ |
| Replays (recorded since P1-20; watched from the main menu since P4-09) | P1-20, P4-09 | ✅ |
| LAN and online multiplayer (lockstep + relay) | P3-14, P3-15 | ⬜ |
| Gauntlet mode (ladder of AI commanders) | P4-03 | ⬜ |
| Operations campaign | P4-04 | ⬜ |
| Map editor and mods | P3-16, P3-17 | ⬜ |
| Victory conditions ("buildings": all buildings and builders; "units": everything; "none") | P1-19 | ✅ |
