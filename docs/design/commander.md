# Commander progression and powers

## Ranks (P1-18, P2-09)

- Players earn **commander XP** from damage dealt (cost-weighted), buildings destroyed and objectives.
- XP raises the commander from **rank 1 to rank 5**. Approximate times in a normal match:

| Rank | Reached at about |
|---|---|
| 2 | 4 minutes |
| 3 | 8 minutes |
| 4 | 13 minutes |
| 5 | 19 minutes |

- Every rank gives **1 point**, and rank 1 starts with 1 point. Points are spent in the faction's **power tree**.
- Tiers: rank-1 options, rank-3 options and rank-5 options. Higher tiers need the commander to have reached that rank.
- **Powers** go on a power bar and have cooldowns (2–6 minutes).
- Some tree entries **unlock units or upgrades** instead of powers. For example, the elite unit unlocks at rank 3.
- Powers that create aircraft or missiles create real sim entities that can be intercepted (P2-07).

In the game (P2-09): powers are data in `game/data/powers/`; the Commander button opens the tree, and chosen powers appear on the power bar. A satellite pass also counts as a kill-chain spotter. Powers that need a target point are used with a click or tap on the map after pressing their button.

## Power trees (first draft, original)

### America

| Tier | Options |
|---|---|
| Rank 1 | Satellite recon pass (reveal an area for 20 s) · Precision rocket strike (3 guided rockets; needs a spotted target) |
| Rank 3 | Drone-wingman patrol (2 unmanned jets guard an area for 60 s) · Cyberattack (enemy minimap and radar off for 30 s) · Unlock: special recon team |
| Rank 5 | Stealth-bomber glide-bomb strike (line of 6 bombs; interceptable) · Unlock: self-driving logistics upgrade |

### China (the former North Korean tree, P3-26d1)

| Tier | Options |
|---|---|
| Rank 1 | Recon Drone Sweep (a drone flies a path revealing the ground) · Swarm Raid (8 strike drones dive on a point; interceptable) |
| Rank 3 | Precision Rocket Salvo (6 guided rockets on a point your drones or spotters see; interceptable) · GPS Jamming (enemy guided weapons scatter in an area for 20 s) · Unlock: Forward Spotter Team |
| Rank 5 | Decoy Deployment (6 decoy tanks at a point) · Unlock: hardened gun position (design only, not in the game yet) |

In the game (P3-26d1): `cn_swarm_raid` (8 `swarm_drone` strikes from your side of the map, every 150 s) and `cn_precision_salvo` (6 `guided_rocket` strikes, `needs_spotted`, every 180 s) took the places of North Korea's reserve call-up (3 free squads) and rocket barrage (24 scattering heavy rockets), which are gone: the barrage was too close to another game's China. `cn_drone_sweep`, `cn_gps_jamming`, `cn_unlock_spotter_officer` (the Forward Spotter Team) and `cn_decoy_deployment` stay.

### Philippines (the former UAE tree, P3-26c)

| Tier | Options |
|---|---|
| Rank 1 | Coast Watch Patrol (a patrol plane reveals an area for 20 s and spots for it) · Bayanihan Repairs (your vehicles and buildings in an area get 25% of their health back) |
| Rank 3 | Turboprop Strike (3 turboprops strafe a line) · Reservist Mobilization (4 free rifle squads at the HQ) · Unlock: Marine Raiders |
| Rank 5 | Coastal Missile Salvo (4 coastal missiles, hard on vehicles; interceptable) · Unlock: Larger Remittances (remittance offices pay 50% more) |

In the game (P3-26c1): `ph_coast_watch_patrol` (reveal), `ph_turboprop_strike` (3 `strike_turboprop` aircraft, 6 hits each along the run), `ph_unlock_marines` (unit `ph_guard_unit`), `ph_coastal_salvo` (4 `coastal_missile` strikes from the map edge). Since P3-26c2: `ph_bayanihan_repairs` (kind `repair_area` with `"buildings": true`: 25% back for your vehicles and finished buildings within 30 m), `ph_reservists` (kind `reinforce`: 4 `ph_rifle_squad` at the HQ, every 180 s) and `ph_unlock_remittances` (unlock, used by `ph_remittance_office`). They replaced the UAE's emergency procurement, laser shield and fund unlock, which are test-only data now (`game/tests/fixtures/`). Before P3-26c these were the UAE's satellite pass, 24-drone swarm strike, presidential guard unlock and stand-off missile strike.

### EU

| Tier | Options |
|---|---|
| Rank 1 | Air policing patrol (2 fighters guard an area for 45 s) · Field repair (vehicles in an area repair over 15 s) |
| Rank 3 | Coalition artillery strike (an off-map battery fires 12 precision shells) · Cyber defense (your units ignore jamming and spoofing for 30 s) · Unlock: second doctrine unit |
| Rank 5 | Stealth cruise strike (4 low-flying missiles at one target; interceptable) · Unlock: interoperability bonus doubled |

In the game (P3-12a): air policing (`eu_air_policing`: 2 `eu_patrol_fighter` for 45 s), field repair (`eu_field_repair`, kind `repair_area`: own vehicles in a 30 m area get 40% of their health back at once), the coalition artillery strike (`eu_coalition_artillery`: 12 `precision_shell` strikes), cyber defense (`eu_cyber_defense`, kind `cyber_defense`: for 30 s jamming and spoofing don't affect your drones and guided weapons) and the stealth cruise strike (`eu_cruise_strike`: 4 `cruise_missile` strikes). The rank-5 unlock (`eu_unlock_interop`, P3-12c) doubles the interoperability bonus (10% → 20% faster reload); the rank-3 unlock (`eu_unlock_second_doctrine`, `extra_in_group: "doctrine"`) allows a second doctrine, with its unit and its bonus.

**Doctrines (P3-12b).** The EU also has three rank-1 doctrine powers in the group `doctrine`: choosing one (it costs the starting point, so it is a match-start choice) rules the other two out for the match, and the panel shows them as "Ruled out". Each is kind `unlock` (its unit) and has `grants_upgrade`, a global upgrade marked `granted` that is never researched and applies at once to units on the field and every later one:

| Doctrine | Unlocks | Passive bonus |
|---|---|---|
| Heavy Armor (`eu_doctrine_heavy_armor`) | breakthrough tank `eu_heavy_mbt` (vehicle works) | tanks and IFVs +10% health |
| Air Mobile (`eu_doctrine_air_mobile`) | air-assault squad `eu_air_assault` (barracks) | helicopters and infantry +15% speed |
| Integrated Air Defense (`eu_doctrine_air_defense`) | long-range air-defense vehicle `eu_lr_sam` (vehicle works) | air-defense vehicles +20% range |

Spending the starting point on a doctrine means rank 1's other powers wait for rank 2. The EU AI takes Heavy Armor and builds the breakthrough tank. Air-assault squads walk for now; the helicopter drop waits for air transports.

## Superweapons (P3-03)

- Each faction has one superweapon: see [units-and-buildings.md](units-and-buildings.md).
- It needs its building (5,000 credits) and rank 3 or higher.
- Its 4-minute countdown is visible to **all players**.
- The effect resolves as interceptable sim entities where that makes sense.
- Building a second superweapon site is not allowed (limit 1).
- In the game since P3-03; see [units-and-buildings.md](units-and-buildings.md#superweapons-one-per-faction-countdown-visible-to-everyone).
- China's Drone Mothership (P3-26d1) launches its 24 strike drones from the building itself (`"from_building": true` on the ability, `StrikeSystem.launch_from`), not from the map edge, so air defense between the mothership and the target can thin the swarm.
