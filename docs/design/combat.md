# Combat

## Armor classes and damage types

**Armor classes** (the `armor_class` field in unit and building data):
- `infantry`
- `light_vehicle`
- `heavy_armor`
- `aircraft` (helicopters included)
- `drone`
- `structure`

**Damage types:**
- `small_arms`
- `autocannon`
- `anti_tank`
- `high_explosive` (artillery, bombs)
- `anti_air`
- `counter_drone` (lasers, microwave, jamming damage)
- `thermobaric` (clears garrisons)
- `crush` (tanks driving over infantry, P3-07; not a weapon)

### Damage multipliers (starting values, tuned in playtests)

These go into `game/data/damage_matrix.json` in P1-09.

| Damage ↓ / Armor → | Infantry | Light vehicle | Heavy armor | Aircraft | Drones | Structures |
|---|---|---|---|---|---|---|
| Small arms | 100% | 30% | 5% | 10% | 60% | 8% |
| Autocannon | 70% | 100% | 20% | 60% | 100% | 24% |
| Anti-tank | 25% | 100% | 100% | 0% | 0% | 48% |
| High explosive | 100% | 70% | 35% | 0% | 20% | 80% |
| Anti-air | 0% | 0% | 0% | 100% | 80% | 0% |
| Counter-drone | 0% | 0% | 0% | 10% | 150% | 0% |
| Thermobaric | 150% | 60% | 20% | 0% | 0% | 64% (+ clears garrisons) |
| Crush | 100% | 0% | 0% | 0% | 0% | 0% |

**Design rule:** every unit has **one clear job** and **at least two counters**. Check every new unit against this table before adding it.

The structures column was cut to four fifths on 2026-12-05 (P4-23, pace below): bases last longer, fights between units don't change.

## Pace targets (P4-23)

| Target | Measured (2026-12-05) | How |
|---|---|---|
| A 1v1 on Normal lasts about **12–18 minutes** | Computer vs computer, Normal: Riverside (America vs North Korea) 12.0 min on average over 6 matches (9.8–17.1), Old Frontier (UAE vs EU) 13.8 min (7.2–20.0). Before the change: 9.9 and 15.4 (one 30-minute stalemate) | `tests/tools/ai_matches.gd`, which prints each match's length and first contact and their averages |
| A main tank dies to **3–4 equal tanks in about 4–6 s** | 6.0–6.5 s with three, 3.1–3.3 s with four (the shots land in 3-second volleys): 4.6–4.9 s on average for every faction's tank | `test_pace.gd` keeps it there |
| The Philippines' **light tank** (P3-26c) dies to 3–4 main tanks in **about 2.5–4.5 s**; **four light tanks kill a main tank in about 4.5–7 s** | 3.1–3.3 s; 5.5 s (2026-12-11) | `test_pace.gd` |
| **First contact around minute 3** | Riverside 3.5 min (the river and its two bridges), Old Frontier 1.6 min (scouts meet on the open ground; the main armies meet later) | `ai_matches.gd`: the first shot either side fires |

Computer players attack sooner and more often than most people, so a match against a person runs longer than these. The lever used was the damage buildings take (all damage types alike), because unit fights were already on target and the economy is tied to faction balance; the faction balance was checked after the change (PROGRESS, 2026-12-05).

## Weapons (data fields, P1-08)

| Field | Meaning |
|---|---|
| `damage` | Damage per hit |
| `damage_type` | One of the damage types above |
| `range_cm`, `min_range_cm` | Maximum and minimum range |
| `reload_ms` | Time between shots (the EU's interoperability bonus shortens it, P3-12c) |
| `projectile` | `instant`, `ballistic`, `guided` or `drone` |
| `projectile_speed_cm_per_s` | Projectile speed |
| `splash_radius_cm`, `splash_edge_percent` | Area damage. Splash only hurts what the weapon can `target` (artillery doesn't hit drones overhead) |
| `cone_deg` | Cone weapons (microwave emitters): every valid target inside a cone of this width toward the aimed target is hit. Instant weapons only |
| `targets` | Which armor classes it can target, e.g. `["ground"]`, `["air"]`, `["drone"]` |
| `needs_spotter` | Kill-chain weapons (P2-04) |
| `guided` | Affected by jamming (P2-03) |

## Veterancy (P1-17)

Units earn XP equal to the cost-weighted damage they deal.

| Rank | Bonus |
|---|---|
| 1 | +10% damage |
| 2 | +10% damage, +10% armor |
| 3 | +20% damage, +20% armor, slow self-repair |

Thresholds scale with the unit's cost: 1×, 2× and 4× its cost in XP.

## Targeting (deterministic, P1-08 and P1-10)

- **Auto-target:** the nearest valid enemy in range. Ties are broken by lower entity id.
- **Priority:** units that are attacking us > units > buildings.
- **Attack-move:** move, and engage anything met on the way.
- **Hold position:** never move, only fire.
- **Stances (P4-10, `Stances`):** what an idle unit does on its own. **Aggressive** (default): a ground unit goes after the nearest enemy unit its team can see within its longest range + 10 m (structures aren't chased), gives up 30 m from where it stood or when the enemy dies or is lost from sight, then returns to that spot. Any order ends such a chase. **Hold ground:** never moves on its own (what every unit did before P4-10). **Hold fire:** doesn't pick its own targets; it still fires under an attack, attack-move, guard, patrol or fire-at order. Aircraft, drones, workers and garrisoned units never chase.

## 2026 systems (Phase 2)

| System | Rule |
|---|---|
| Kill chain | A weapon with `needs_spotter` may fire beyond its owner's own sight range only at targets that a friendly spotter (recon drone, sniper, recon team, satellite pass, cell tower bonus) currently sees. If the spotter dies or is jammed, guided shots in flight lose accuracy |
| Jamming field | A circle in which enemy `drone` units lose control: they hover, drift and crash when their endurance ends. Enemy `guided` weapons get −50% accuracy. Fiber-optic drones and unguided weapons are immune. Fields don't stack: the strongest wins |
| Spoofing | Ability: enemy drones in a radius pick a new random target (via `SimRng`) for 5 s, which can include their own side |
| Jammer data | Units (and later buildings) with `"jammer": {radius_cm, strength, spoof_radius_cm, spoof_range_cm, spoof_cooldown_s}`. North Korea's EW vehicle: 40 m field, spoofs a 25 m area up to 70 m away every 30 s. Jammed drones hover, drift and can't fire; guided shots into the field lose lock 50% of the time and scatter 4–10 m |
| Drone endurance | Every drone has `endurance_s`. At 20% it returns to its launcher if one exists; at 0 it crashes |
| Active protection | `aps_charges` intercept incoming `anti_tank` guided missiles and drones with 90% success. One charge reloads every 20 s |
| Cage armor | `cage_hits`: the first hits from drones (`drone_attack` weapons such as loitering munitions, or any weapon fired by a drone unit) do 25% damage. America's tank has 2 APS charges; North Korea's has 2 cage hits; IFVs get them from kits (P2-05) |
| Interception | Strategic missiles and strike aircraft are entities with hp. Air-defense sites spend interceptors (stock + reload) to shoot them down |
| Strikes (data) | `game/data/strikes/<id>.json`: `kind` (missile or aircraft), `max_hp`, `speed_cm_per_s`, and a `payload` (`damage`, `damage_type`, splash, `count` impacts scattered within `spread_cm`). They fly in from the map edge on the launcher's side. Weapons with `stock` (interceptors) fire at most that many shots, regaining one every `restock_s` |
| Decoys | Shown to enemies as the real unit type until an enemy unit comes within 15 m or a recon drone flies over. Decoys die in one hit |
| Healing auras | Units with `"heal_aura": {radius_cm, percent_per_s, classes}` heal friendly units of those armor classes within the radius by that percent of their max hp once a second; auras don't stack (P3-12a, `HealSystem`). EU combat medics heal infantry 3%/s, EU logistics trucks repair vehicles 1%/s |
| Stealth | `"stealth": true` units can't be seen or targeted by a team unless one of its detectors (`detection_cm`) has them in range, any of its units is within 6 m, or they fired in the last 3 s (P3-09, `StealthSystem`, `SimWorld.is_detected`) |
| Abilities | Units with an `"abilities"` list (`id`, `kind`, `name`, `description`, `range_cm`, `cooldown_s`, plus `strike` and `count` for `strike`, `duration_s` for `disable`) use them with a USE_ABILITY command. `strike` calls interceptable strikes on a point the player can see in range; `disable` shuts an enemy building down (no production, research, power or fire) when the unit is within range of its walls (P3-02f, `AbilitySystem`) |
| Aircraft ammo | A weapon with `"ammo": n` (instead of `stock` and `restock_s`) fires n times and refills only while its aircraft is parked at its airbase (`"rearm_s"` on the unit: empty to full). Empty aircraft with a living airbase fly home on their own and repair 2% a second while parked (P3-04a, `AirSystem`). Jets (`"jet": true`) also need `"pass_cm"`: how far past the target a strafing pass flies (P3-04b, `JetPasses`) |
| Swarm launchers | Units with `"launcher": {unit, count, range_cm, cooldown_s}` launch `count` drones of that unit at the nearest ground enemy they can see within range, then wait out the cooldown. The drones are ordinary units with endurance and no launcher building, so they crash when it runs out (P3-02c, `LaunchSystem`) |
| Crushing | Units with `"crusher": true` (both main battle tanks) deal `crush` damage, `crush_percent_per_s` (rules.json, 100) of the victim's max hp per second, to enemies touching their front while they move. The `crush` row of the damage matrix limits it to infantry. A squad that keeps getting pushed by a driving tank dies in about a second; one brushed from the side, or walking past a parked tank, is safe. Decoy tanks don't crush (P3-07) |
