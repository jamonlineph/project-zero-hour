# Factions

Four sides: **America, China, the Philippines and the European Union**. The owner chose America, the United Arab Emirates, North Korea and the EU on 2026-11-26, then replaced North Korea with China and the UAE with the Philippines on 2026-12-11 ([Q-12](../../tasks/QUESTIONS.md), backlog P3-26). The ids changed with them: `kp` → `cn`, `ae` → `ph`. Each has a distinct way to win. Rosters are in [units-and-buildings.md](units-and-buildings.md); powers are in [commander.md](commander.md).

"X-class" in these docs names the real-world system a unit is based on, for the designers' reference. **In-game names are always generic or invented** ([../06-legal-and-licensing.md](../06-legal-and-licensing.md)). No real political leaders, no real flags or emblems on units (team colors instead), no nuclear weapons.

| ID | Faction | In one line | Playable |
|---|---|---|---|
| `us` | America | Expensive and precise: see first, strike from far away | Now (vertical slice) |
| `cn` | China | Scale and systems: drones, unmanned vehicles, precision rockets, jamming | Now (vertical slice); China's roster since P3-26d1; amphibious movement since P3-26d2 |
| `ph` | Philippines | Defenders of the islands: light forces, coastal missiles, Bayanihan | Now; the Philippine roster since P3-26c |
| `eu` | European Union | A coalition: well-rounded, tough, adapts its doctrine | Playable since P3-12a (base roster); doctrines since P3-12b; interoperability since P3-12c |

## America (`us`): expensive and precise

- **Fantasy:** a small, networked force that sees everything and strikes from far away.
- **Strengths:** sensors, precision long-range fires, stealth aircraft, drone wingmen.
- **Weaknesses:** expensive units, a slow economy early on, and heavy dependence on spotters.
- **Signature mechanics:**
  - **Kill chain:** long-range weapons fire only at targets a spotter has marked (recon drone, sniper team, satellite pass). Kill or jam the spotter and the shot is lost.
  - **Active protection** on tanks: a few charges that shoot down incoming missiles and drones.
  - **Shoot and scoot:** rocket artillery relocates automatically after firing.
  - **Drone wingmen:** unmanned jets that escort each fighter.
- **Economy flavor:** logistics trucks can be upgraded to drive themselves (faster, no crew needed).
- **Look:** angular hulls, sensor domes, sand and olive.

## China (`cn`): scale and systems

Replaces North Korea (owner, 2026-12-11, [Q-12](../../tasks/QUESTIONS.md)). The conversion is backlog task P3-26d: China's roster, powers, superweapon, hero and Commands are in the game since P3-26d1 (2026-12-12; see "In the game so far" below). Amphibious movement followed in P3-26d2 (see "Amphibious movement" below). Still to come: China's own art and sounds (P3-26e).

- **Fantasy:** a huge, modern military-industrial machine that fields more drones and unmanned vehicles than anyone else, and hits from far away once its sensors find you.
- **Strengths:**
  - mass-produced drones and unmanned ground vehicles
  - precision long-range rockets
  - electronic warfare
  - amphibious armor
  - cheap numbers
- **Weaknesses:**
  - its units are individually weaker than America's or the EU's;
  - its long-range fires depend on its sensors: kill the drones and spotters and the rockets go quiet;
  - few heavy tanks.
- **Signature mechanics:**
  - **Swarm drones:** swarm-drone trucks launch groups of small drones that hunt together (moved from the UAE).
  - **Unmanned forces:** robot squads (armed four-legged robots): cheap and expendable, and they don't gain veterancy.
  - **Rocket force:** guided long-range rockets that fire only at targets its drones or spotters can see.
  - **Jamming:** electronic-warfare vehicles and GPS jamming blind enemy drones and guided weapons (kept from North Korea).
  - **Decoys:** decoy vehicles draw fire (kept).
  - **Amphibious assault:** amphibious light tanks and IFVs.
- **Superweapon:** the **Drone Mothership**, a large launcher that releases a huge drone swarm over a target area after a countdown.
- **Hero:** the **Joint Operations Commander**, an infantry officer and spotter. Abilities: Precision Salvo and Drone Swarm.
- **Commands:**
  - **Swarm Command**, from the UAE.
  - **Rocket Force Command**, which was the Artillery Corps.
  - **Amphibious Assault Command**, which was the Shock Armor Corps. Its own unit is an amphibious light tank.
- **Kept clear of *Generals*' China** (golden rule 1):
  - no minefields;
  - no power that scatters a barrage of unguided rockets;
  - no infantry discount for having more barracks;
  - no giant multi-gun tank;
  - nothing nuclear;
  - no propaganda buildings or units;
  - no hackers that steal money.
- **Economy flavor:** armored logistics trucks, slower but they survive raids (kept).
- **Look:** modern angular hulls, grey-green digital camouflage, and an invented insignia (no stars).

What changes from North Korea's roster (P3-26d):

| North Korea today | China | Why |
|---|---|---|
| Minefields (and the AI's mines) | **Unmanned Sentry Post**, an automatic gun | stay clear of *Generals*' China mines |
| Rocket Barrage power and the hero's barrage (24 or 8 scattering rockets) | **Precision Rocket Salvo**: fewer guided rockets on a spotted point | stay clear of *Generals*' artillery barrage |
| Infantry cheaper per barracks | removed | stay clear of *Generals*' horde infantry |
| Assault Tank (Shock Armor Corps) | **Amphibious Light Tank** (Amphibious Assault Command) | no giant-tank look-alike |
| Heavy Missile Site superweapon | **Drone Mothership** | modern and original |
| Reserve Call-Up power | moves to the Philippines | |
| (UAE swarm drones) | swarm-drone truck, Swarm Command, a new **Robot Squad** | China's drone identity |
| Artillery Marshal (hero) | **Joint Operations Commander** | |
| Artillery Corps | **Rocket Force Command** | |
| IFV, electronic-warfare vehicle, decoys, drone sweep, howitzer, trenches, air defense | kept, with new names and look | |

**In the game so far (P3-26d1, 2026-12-12).** Most ids stayed; the ones that changed are listed with their old id. Placeholder art (North Korea's and the UAE's models) stays until P3-26e.

| id | Name now | What it is |
|---|---|---|
| `cn_swarm_launcher` (was `ph_swarm_launcher`) | Swarm-Drone Truck | built at the drone launch site; launches 5 swarm drones (`cn_swarm_drone`: 30 hp, 30 s of flight) at the nearest ground enemy it sees within 90 m, every 40 s. The drones are real flying units, so lasers, guns and rifles can shoot them down |
| `cn_swarm_hunters` (was `ph_swarm_hunters`) | Swarm Hunter Team | barracks; Swarm Command's own unit |
| `cn_robot_squad` (new) | Robot Squad | drone launch site, 175 credits, 180 hp, quick; never gains veterancy (`"veterancy": false`), but its kills still raise the commander's rank |
| `cn_amphibious_tank` (was `cn_assault_tank`) | Amphibious Light Tank | Amphibious Assault Command's unit: 750 credits, 850 hp, 9 m/s, a light tank gun (`cn_light_tank_gun`) and a machine gun that also hits drones. Swims across deep water at half speed (P3-26d2) |
| `cn_long_range_rockets` (was `cn_long_range_gun`) | Long-Range Rocket System | Rocket Force Command's unit: guided rockets (`cn_long_range_rocket`), 260 m, every 16 s, need a spotter |
| `cn_rocket_artillery` | Guided Rocket Launcher | guided rockets (`cn_guided_rockets`), 160 m, every 12 s, need a spotter; no more scattering heavy rockets |
| `cn_spotter_officer` | Forward Spotter Team | name (still unlocked at rank 3) |
| `cn_hero` | Joint Operations Commander | Precision Salvo (4 guided rockets within 150 m, every 90 s) and Drone Swarm (6 swarm drones within 100 m, every 80 s), on points the team can see |
| `cn_transport_heli`, `cn_logistics_truck` | Transport Helicopter, Armored Logistics Truck | names |
| `cn_sentry_post` (new) | Unmanned Sentry Post | 450 credits, 2×2, needs the barracks and power: a machine gun on a mast that hits infantry, light vehicles and drones within 35 m. It took the minefield's place |
| `cn_artillery_post` | Fire Control Center | name; researches Rocket Ranging (`cn_massed_fires`: guided rocket launchers +15% range) |
| `cn_drone_mothership` (was `cn_heavy_missile_site`) | Drone Mothership | the superweapon: needs the drone launch site; after its 4-minute charge it releases 24 strike drones (`mothership_drone`) that fly from the building itself to the target, so air defense on the way gets its chance (`"from_building": true`) |
| `cn_rocket_force` (was `cn_artillery_corps`) | Rocket Force Command | guided rocket launchers −15%, fire control center −25%; rocket launchers and howitzers +15% range (`cn_rocket_targeting`); no strike jets |
| `cn_amphibious_assault` (was `cn_shock_armor`) | Amphibious Assault Command | IFVs −15%, main battle tanks +15%; IFVs and amphibious light tanks +15% health (`cn_assault_plating`); no infiltrators |
| `cn_swarm_command` (was `ph_swarm_command`) | Swarm Command | swarm trucks, recon drones and the drone launch site −25%; swarm drones +20% damage (`cn_swarm_tuning`); main battle tanks +20% |

### Amphibious movement (P3-26d2)

Four units are marked `"amphibious": true`: China's **Amphibious Light Tank** and **Amphibious IFV** (`cn_ifv`, renamed from Infantry Fighting Vehicle), and the Philippines' **Amphibious Assault Vehicle** (`ph_ifv`) and the **Haribon Command Vehicle** hero. They cross deep water (the cells below a map's water level) on a path grid of their own, so a river is a shortcut for them while everyone else goes round by a bridge or a ford. Afloat they move at half their land speed (`rules.json` `amphibious.water_speed_percent`). Tank obstacles and buildings still stop them, and a collapsing bridge still takes them down with it.

- **Passengers:** an amphibious IFV carries its two squads across. Unloading on the water puts them on the nearest open ground within 32 m; with no shore that close they stay aboard. A transport destroyed in deep water sinks with everyone aboard, like a helicopter shot down.
- **The computer** needs no new orders: every unit finds its own route, so its amphibious units take the water when it is shorter.
- **Look:** they float with the hull just under the surface. Wakes and splashes come with the art pass (P3-26e).


- **Commander powers:** Swarm Raid (`cn_swarm_raid`, rank 1: 8 `swarm_drone` strikes from your side of the map) and Precision Rocket Salvo (`cn_precision_salvo`, rank 3: 6 `guided_rocket` strikes on a point your spotters or drones can see) took the places of the reserve call-up and the rocket barrage. Recon Drone Sweep, GPS Jamming, the spotter unlock and Decoy Deployment stay.
- **Retired:** the minefield, the rocket barrage, the reserve call-up, the heavy ballistic missile and the scattering heavy rocket. The mine code and the scattering-rocket strike stay, tested with their old data from `game/tests/fixtures/`; no faction lays mines now, so the AI's `mines` preset setting is unused.
- **The computer player** (`cn_default`) builds robot squads and swarm trucks, uses Swarm Raid first, and no longer lays mines.
- **The faction picker** reads "Scale and systems: drones, robots and guided rockets." / "Swarm drones, robot squads, jamming, rockets that hit what drones see. Few heavy tanks."
- **The Gauntlet:** Circuit now plays China with Swarm Command; Ferryman plays the Philippines with the Coastal Defense Command.

## Philippines (`ph`): defenders of the islands

Replaces the United Arab Emirates (owner, 2026-12-11, [Q-12](../../tasks/QUESTIONS.md)). The conversion was backlog task P3-26c (done 2026-12-12). China's swarm drones left the Philippines and the Coastal Defense Command arrived with P3-26d1. Still to come: the Philippines' own art and sounds (P3-26e).

- **Fantasy:** a lean, resilient island defense force. It has jungle-wise light infantry, fast light armor and coastal missiles, and a whole community that rebuilds whatever gets knocked down.
- **Strengths:**
  - cheap, tough light forces
  - stealthy Scout Rangers
  - long-range coastal missiles
  - fast repair and rebuilding
  - a cheap, quick light air arm
- **Weaknesses:**
  - no heavy tanks;
  - limited air superiority;
  - little high-tech gear: no lasers and few drones.
- **Signature mechanics:**
  - **Bayanihan:** infantry and engineers near a damaged or unfinished building or vehicle help repair or build it faster.
  - **Remittance Office:** a steady flat income per office, at most 2 offices, whether you save or spend. It replaces the UAE's sovereign fund, which paid interest on saved money.
  - **Scout Rangers:** invisible while standing still; they keep the "Call Strike" ability.
  - **Coastal missiles:** truck-mounted launchers fire a few very long-range missiles that hit vehicles hard. They need a spotter.
  - **Reservist Mobilization:** a power that brings free reservist squads to the barracks (moved from North Korea's call-up).
  - **Light tanks:** instead of a main battle tank, a cheaper, lighter, faster tank fielded in numbers. The real Philippine Army has light tanks, not heavy ones.
- **Superweapon:** the **Air Strike Wing**, a combined raid of light combat jets and turboprops. It uses the UAE's strike-package mechanic.
- **Hero:** the **Haribon Command Vehicle** (amphibious; the haribon is the Philippine eagle). Abilities: Bayanihan Rally and Coastal Strike.
- **Commands:**
  - **Scout Ranger Command**, which was Desert Lightning. Its own unit is a tank destroyer.
  - **Coastal Defense Command**, new: longer-range coastal missiles and air defense.
- **Economy flavor:** the **Supply Jeepney**, a normal logistics truck built like a jeepney.
- **Look:** jungle greens and olive drab, with an invented insignia (no sun or stars).

What changes from the UAE's roster (P3-26c):

| UAE today | Philippines | What changes |
|---|---|---|
| Rifle Squad | Rifle Squad | same |
| Missile Team | Anti-Tank Team | same |
| Special Forces Team | **Scout Ranger Team** | invisible while standing still; keeps "Call Strike" |
| Presidential Guard (power unlock) | **Marine Raider Team** | elite rifles and anti-tank missiles, unlocked the same way |
| Desert Raider | **Jungle Patrol Vehicle** | fast light vehicle with a machine gun |
| 8×8 IFV | **Amphibious Assault Vehicle** | same role, marine look |
| Main Battle Tank | **Light Tank** | cheaper, lighter and faster |
| Wheeled Howitzer | Truck-Mounted Howitzer | same |
| Rocket Launcher | **Coastal Missile Launcher** | few, very long-range missiles that hit vehicles hard; needs a spotter |
| Laser Vehicle | **Anti-Drone Gun Truck** | a gun instead of a laser; cheaper |
| Gun-Missile Air Defense | Air Defense Vehicle | same |
| Swarm-Drone Truck | **Close-Support Turboprop** (airbase) | swarm drones go to China; a slow, cheap plane that circles and strafes |
| Recon Drone | **Coast Watch Drone** | longer flight time, wider view |
| Multirole Fighter | **Light Combat Jet** | cheaper and lighter |
| Attack Helicopter, Transport Helicopter | Attack Helicopter, **Utility Helicopter** | same |
| Engineering Vehicle | Combat Engineer Truck | same, plus Bayanihan |
| Contracted Truck | **Supply Jeepney** | normal truck numbers (no "contracted" bonus) |
| Falcon Command Vehicle (hero) | **Haribon Command Vehicle** | Bayanihan Rally (heal and faster reload) and **Coastal Strike** (3 coastal missiles) instead of the drone swarm |
| Solar-Gas Power Plant | **Geothermal Plant** | same |
| Defense Procurement Office and sovereign fund | **Remittance Office** | flat income per office (at most 2) |
| Intelligence Center | **Coast Watch Center** | same |
| Laser Turret | Gun Turret | a gun instead of a laser |
| Strike Package Airfield | **Air Strike Wing** | same raid, jets and turboprops |
| Satellite Recon Pass | Coast Watch Patrol | same reveal |
| Drone Swarm Strike | **Turboprop Strike** | a strafing run instead of drones |
| Laser Shield | **Reservist Mobilization** | free reservist squads |
| Stand-off Missile Strike | **Coastal Missile Salvo** | same idea, coastal missiles |
| Emergency Procurement | removed | no procurement |
| Unlock: Larger Sovereign Fund | **Unlock: Larger Remittances** | offices pay more |
| Swarm Command | moves to China | |
| Desert Lightning Command | **Scout Ranger Command** | light infantry and patrol vehicles |
| (new) | **Coastal Defense Command** | coastal missiles and air defense |


**In the game so far (P3-26c1, 2026-12-11).** The ids stay as they were, so replays, art and tests keep working; only names and numbers changed. Placeholder art (the UAE's models) stays until P3-26e.

| id | Name now | What changed |
|---|---|---|
| `ph_at_team` | Anti-Tank Team | name |
| `ph_sf_team` | Scout Ranger Team | name; hidden while standing still (`stealth_when_still`, P3-26c2) |
| `ph_guard_unit` | Marine Raider Team | name; unlocked by `ph_unlock_marines` |
| `ph_raider` | Jungle Patrol Vehicle | name |
| `ph_ifv` | Amphibious Assault Vehicle | name |
| `ph_mbt` | Light Tank | 800 credits, 900 hp, 9.5 m/s, a 105 mm gun (`ph_light_tank_gun`) |
| `ph_howitzer` | Truck-Mounted Howitzer | name |
| `ph_rocket_artillery` | Coastal Missile Launcher | `ph_coastal_missile`: 330 anti-tank damage, 200 m, every 12 s, needs a spotter |
| `ph_laser_cuas` | Anti-Drone Gun Truck | the airburst gun instead of the laser; 700 credits |
| `ph_shorad` | Air Defense Vehicle | name |
| `ph_recon_drone` | Coast Watch Drone | 150 s flights, 80 m view |
| `ph_fighter` | Light Combat Jet | 1,600 credits, 600 hp |
| `ph_turboprop` (new) | Close-Support Turboprop | airbase, 900 credits, strafes with guns and rockets, rearms at home |
| `ph_transport_heli` | Utility Helicopter | name |
| `ph_engineer` | Combat Engineer Truck | name; Bayanihan (P3-26c2) |
| `ph_logistics_truck` | Supply Jeepney | the normal truck numbers |
| `ph_dune_hunter` | Ranger Tank Hunter | name (Scout Ranger Command's unit) |
| `ph_hero` | Haribon Command Vehicle | Coastal Strike (3 `coastal_missile`) and Bayanihan Rally |
| `ph_power_plant`, `ph_intel_center`, `ph_point_defense`, `ph_strike_package` | Geothermal Plant, Coast Watch Center, Gun Turret (airburst gun), Air Strike Wing | names; the turret's gun |
| `ph_drone_complex` | Drone Hangar | name; builds the coast watch drone (the swarm truck moved to China in P3-26d1) |
| `ph_desert_lightning` | Scout Ranger Command | name and text; same bonuses |

**The new rules (P3-26c2, 2026-12-12).**

- **Bayanihan** (`BayanihanSystem`, `bayanihan` in rules.json): units with `"bayanihan": true` (rifle squads, anti-tank teams, Scout Rangers, Marine Raiders, the engineer truck) that stand still within 15 m of a building a builder is working on count as one more builder each; next to a damaged vehicle of their own, each repairs 0.5% of its max health a second. At most 3 count for one building or vehicle; moving units and an engineer busy on its own job don't count. Infantry don't repair each other.
- **Remittance Office** (`ph_remittance_office`): 1,200 credits, needs the logistics hub, at most 2. Each pays 40 credits every 10 s (`IncomeSystem`), 60 with **Unlock: Larger Remittances** (`ph_unlock_remittances`, rank 5).
- **Scout Rangers:** hidden (as stealthy units are, P3-09) while they stand still; seen as soon as they move or fire.
- **Commander powers:**
  - Rank 1: **Bayanihan Repairs** (`ph_bayanihan_repairs`, kind `repair_area` with `"buildings": true`) gives your vehicles and finished buildings in a 30 m area 25% of their health back. It takes Emergency Procurement's place.
  - Rank 3: **Reservist Mobilization** (`ph_reservists`) brings 4 rifle squads to the HQ every 3 minutes. It takes the Laser Shield's place.
- **Retired:** the procurement office, its cargo flight, Emergency Procurement, the Laser Shield and the sovereign fund (no faction has it: `sovereign_fund.faction` is empty). Their code stays, tested with their old data from `game/tests/fixtures/`.
- **The faction picker** now reads "Defenders of the islands: light, quick and hard to pin down." / "Light tanks, coastal missiles, Scout Rangers, Bayanihan repairs. No heavy tanks."

**Since P3-26d1 (2026-12-12)** the swarm-drone truck, the Swarm Hunter Team and Swarm Command are China's, and the Philippines have the **Coastal Defense Command** (`ph_coastal_defense`): coastal missile launchers and air-defense vehicles cost 15% less and the missiles reach 15% farther (`ph_coastal_ranging`); jungle patrol vehicles cost 25% more. Its own unit is the **Coastal Radar Truck** (`ph_radar_truck`, vehicle depot, 700 credits): unarmed, it sees 100 m and is a spotter for the coastal missiles.

## European Union (`eu`): a coalition that adapts

- **Fantasy:** a coalition army of many nations, well equipped and well supplied, that chooses how it fights.
- **Strengths:** tough, well-rounded units, the best repair and medical support, strong air defense, excellent tanks.
- **Weaknesses:** no single overwhelming strength; slow to mass up; units are costly to replace.
- **Signature mechanics:**
  - **Battlegroup doctrine:** at the start of a match, pick one of three doctrines (Heavy Armor, Air Mobile, Integrated Air Defense). Each unlocks one unique unit and a passive bonus. In the game since P3-12b (`docs/design/commander.md`).
  - **Interoperability:** groups that mix three or more unit types fight better together (faster reload). In the game since P3-12c: an armed EU unit with 3+ different armed unit types of its own (itself included) within 25 m reloads 10% faster, 20% with the rank-5 unlock (15% was too strong: the EU then beat America 75% of the time) (`rules.json` `interoperability`, `InteropSystem`; the selection panel says "mixed group: faster reload").
  - **Field repair and medics:** damaged units heal near repair vehicles and field hospitals.
  - **Sovereign airspace:** air-defense sites share targets with each other and with fighters.
- **Economy flavor:** logistics trucks repair nearby vehicles while they drive.
- **Look:** clean, modern tracked vehicles, grey-green with crisp edges.

## Hard rules for all factions

- Real nations are fine. Their leaders, flags and emblems don't appear; team colors mark sides. Vehicles and aircraft wear an invented tactical insignia per faction instead (P4-20c, `tools/gen_markings.py`): America a chevron under a bar, the Philippines (for now the UAE's) a diamond split by a bar, China (for now North Korea's) a sight ring; P3-26e gives China and the Philippines marks of their own, the EU a hexagon with three bars. They are plain geometric marks, not stars, roundels, crosses or crescents.
- No nuclear, chemical or biological weapons.
- No attacks on civilians, no terror tactics, no suicide infantry.
- Story and mission text (Phase 4) is a fictional 2026 crisis, not a real war.
- China and the Philippines (since 2026-12-11): story, missions and maps stay fictional. They use invented islands and places, with no real incidents, disputes, leaders, flags or emblems.

## Commands: sub-faction variants (P5-02, done 2026-11-30)

The tables below describe the Commands as they are in the game since P3-26d1 (2026-12-12). China has three: Swarm Command came over from the UAE when the factions changed.

Before a match each side picks its faction's standard Command or one of two others, the way the genre's sub-faction commanders work (all names and content original). The faction button in the skirmish menu cycles through them ("You: America · Air Cavalry Command"); computer opponents and the Gauntlet's commanders use them too. In LAN and online games the host's two choices apply: "You" to the host's side, the other to the other side (in 2v2, to both players of each team). A Command (`game/data/commands/<id>.json`, `CommandRules`) grants upgrades from the start, changes some prices and rules some units out:

| Faction | Command | Strengths | Costs |
|---|---|---|---|
| America | Air Cavalry Command | attack helicopters, tiltrotors and stealth fighters −20% price and +20% health; airbases −20% | main battle tanks +20%; no rocket artillery |
| America | Precision Strike Command | rocket artillery and loitering teams +20% range, +15% damage; recon drones and teams, network center −25% | no attack helicopters |
| China | Swarm Command | swarm-drone trucks, recon drones and the drone launch site −25%; swarm drones +20% damage | main battle tanks +20% |
| China | Rocket Force Command | rocket launchers and howitzers +15% range; guided rocket launchers −15%; fire control center −25% | no strike jets |
| China | Amphibious Assault Command | IFVs and amphibious light tanks +15% health; IFVs −15% | main battle tanks +15%; no infiltrators |
| Philippines | Scout Ranger Command | patrol vehicles, amphibious assault vehicles and Scout Rangers +15% speed; patrol vehicles −25% | no howitzers or coastal missile launchers |
| Philippines | Coastal Defense Command | coastal missile launchers and air-defense vehicles −15%; coastal missiles +15% range | jungle patrol vehicles +25% |
| EU | Rapid Reaction Force | air-assault squads, transport and attack helicopters −20%; helicopters +15% speed | no heavy breakthrough tanks |
| EU | Bastion Command | bunkers, point defenses and SAM sites −25%; air-defense vehicles +20% range | no fighters |

Each Command also has **a unit of its own** (P5-02b) that no other Command, and not the standard one, can build. It is built at the usual factory and hidden there for everyone else; computer players with that Command add it to their unit mix (the weight in the Command's `units`). A Command can also steer its computer players toward its strengths with `ai_mix` (P5-02c: weight changes, such as more rocket launchers and fewer tanks for the Rocket Force):

| Command | Its own unit | Built at | What it does |
|---|---|---|---|
| Air Cavalry Command | Heavy Gunship (`us_heavy_gunship`) | Airbase | armored helicopter, 1400 hp: guided missiles for armor, rocket salvos with splash for infantry; slower than the attack helicopter |
| Precision Strike Command | Precision Missile Launcher (`us_strike_launcher`) | Vehicle depot | one heavy guided missile (420 damage) at a spotted target from 220 m, every 20 s |
| Swarm Command | Swarm Hunter Team (`cn_swarm_hunters`) | Barracks | infantry with small loitering munitions: 180 m, every 14 s, lighter hits than other teams |
| Scout Ranger Command | Ranger Tank Hunter (`ph_dune_hunter`) | Vehicle depot | fast patrol vehicle with anti-tank missiles |
| Coastal Defense Command | Coastal Radar Truck (`ph_radar_truck`) | Vehicle depot | unarmed spotter that sees 100 m, for the coastal missiles |
| Rocket Force Command | Long-Range Rocket System (`cn_long_range_rockets`) | Vehicle plant | guided rockets, 260 m, every 16 s, once a drone or spotter sees the target; can't hit anything closer than 40 m |
| Amphibious Assault Command | Amphibious Light Tank (`cn_amphibious_tank`) | Vehicle plant | fast light tank (850 hp) with a machine gun that also hits drones and aircraft |
| Rapid Reaction Force | Wheeled Gun Carrier (`eu_wheeled_gun`) | Vehicle works | eight-wheeled tank-gun carrier: almost a tank's punch at raider speed, light armor |
| Bastion Command | Mortar Carrier (`eu_mortar_carrier`) | Vehicle works | tracked heavy mortar, 90 m, fires every 3.5 s |

The EU's battlegroup doctrines (above) still work on top of its Commands. Numbers are first-pass: tune them with AI matches and playtests (P4-01).

## Former factions (replaced 2026-12-11)

North Korea and the United Arab Emirates were replaced by China and the Philippines. Their rosters were converted in P3-26c (2026-12-12) and P3-26d1 (2026-12-12); their old designs are in the git history of this file. Retired mechanics whose code stays (the sovereign fund, procurement, the laser shield, minefields, the scattering heavy rocket) are tested with their old data from `game/tests/fixtures/`.
