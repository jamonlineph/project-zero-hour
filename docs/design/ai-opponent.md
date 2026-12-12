# Skirmish AI

The AI is an ordinary player. It sees the world through the same fog-of-war rules as a human (no cheating, except where a difficulty level says so), and it acts only by issuing `SimCommand`s. It runs inside the deterministic simulation, using `SimRng`, so replays and multiplayer with AI players stay in sync.

## Layers

1. **Economy manager:**
   - keeps gatherers busy
   - builds drop-offs near supply sites
   - expands when the current sites run low
   - keeps power positive
2. **Build planner:** follows a data-driven **build order** (`game/data/ai/<faction>_<style>.json`), then switches to reactive building based on what it scouts.
3. **Army manager:**
   - groups units into squads with roles (defense, raid, main army)
   - picks targets
   - retreats damaged units
4. **Tactics:**
   - focus fire on the best target
   - pull back from superweapon countdowns
   - use commander powers
   - counter-build: if it scouts many drones, it builds counter-drone units

## Difficulty

| Level | Behavior |
|---|---|
| Easy | Slow decisions (every 3 s), small army, no harassment, ignores counters |
| Normal | Decisions every 1 s, counter-builds, one harassment group |
| Hard | Decisions every 0.5 s, full build orders, multi-prong attacks, uses all powers |
| Brutal (P4-09) | Hard, thinking twice as often, with 3 more trucks, attacks 45 s sooner in smaller waves, and +20% income from every source (`SimPlayer.income_percent`, set by `MatchSetup` for computer players only). The menu labels it "Brutal (cheats: +20% income)" |

## Personalities (for Gauntlet and variety)

In the game since P3-13b: `game/data/ai/personalities.json` holds four styles that overlay any faction preset (`AiPersonality`), chosen in the skirmish menu ("Style", default Random):

| Style | What changes |
|---|---|
| Balanced | Nothing: the faction preset as it is |
| Rusher | First attack 90 s sooner, waves 2 smaller, one truck fewer, no research or superweapon, twice the weight on infantry and light vehicles |
| Turtle | Two more of each of its faction's defensive buildings (bunkers, trenches, air-defense sites), a 20 m wider defended area, first attack 150 s later with waves 4 bigger |
| Tech | Researches every global upgrade of its faction, three times the weight on aircraft, first attack 60 s later |

"Random" picks one per match from the AI's own seed at its first think, so every machine (and a replay) picks the same. Faction-flavored personalities like the ones below can be added as more entries in the same file.

Later examples:
- **Artillery Grinder:** North Korea, turtles and shells.
- **Drone Swarmer:** UAE, swarm drones and raids.
- **Precision Raider:** America, kill-chain strikes on the economy.
- **Shield Wall:** EU, layered air defense and armored pushes.

## Roadmap

| Version | Task | Scope |
|---|---|---|
| v0 ✅ | P1-31 | Build order from `game/data/ai/*.json`, keeps a builder and trucks, fills factories with the unit mix it lacks most, defends buildings, attacks in waves. Shortcut: it knows where enemy buildings are (start positions). Code: `game/src/ai/ai_player.gd` |
| v1 ✅ | P2-11 | Easy (thinks half as often, attacks later and bigger, no counters or research) and normal. Counter-building: every 3 visible enemies of an armor class add weight to the preset's `counters`. Spends commander points in `power_priority` order and aims powers (strikes at the biggest visible enemy group, reveals at the enemy base, decoys in front of its own). Researches `research` upgrades. Code: `game/src/ai/ai_strategy.gd`. Batch AI-vs-AI runs: `tests/tools/ai_matches.gd`. Fairness (P2-11c): every AI thinks on the same tick, and each AI has its own `SimRng` (seeded from the sim's state at its first think) that varies its wave size (±1), first attack (±15 s), unit mix and attack target, so each match seed plays out differently. Riverside (P2-12): it keeps at most `max_spotters` (default 2) unarmed recon drones, builds no units that only heal (the EU's medics) until it has `support_after` (default 6) armed units (P4-01, 2026-12-08), and an army that hasn't grown for 90 s attacks without a full wave, so a broke AI can still finish a match |
| v2 ✅ | P3-13 | All factions ✅, hard difficulty ✅ (P3-13a), personalities ✅ (P3-13b, above). P3-13c ✅ (`game/src/ai/ai_army.gd`): while the army gathers, idle armed infantry squads within 30 m of a ground transport with room board it, so they ride into the attack protected and firing through the ports (squads holding town houses or capturing stay out); aircraft that are flying home empty, or parked and still rearming or below 75% health, aren't sent out again until they're ready; a charged superweapon aims at the enemy building whose surroundings, within the blast, hold the most enemy value (buildings, visible units; HQ, factories and superweapons count double), less twice the value of its own units there. Transport helicopters (2026-11-29): the UAE, EU and North Korean AIs build one now and then (weight 1 in the unit mix). Squads board it while the army gathers, like a ground transport; while the army attacks, it waits at the rally point for new squads, stays over the army with them until the army's lead is within 60 m of the target, then flies in and sets them down within 30 m of it, and flies back empty for more (`AiArmy.airlift`). North Korea laid minefields (P3-10b); no preset lays them since China took its place (P3-26d1). Bridges (2026-11-29): with its build order done, an idle builder repairs the collapsed bridge nearest the HQ before anything else (repairs are free; the deck opens at half health; `AiArmy.repair_bridge`). Left for later: the AI blowing bridges to stop an attack |
