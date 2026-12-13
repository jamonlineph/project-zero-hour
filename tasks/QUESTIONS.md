# Questions for the owner

Agents add questions here when a decision belongs to the owner. The owner answers inline, and answered questions are binding. Keep answered questions; don't delete them.

Format:

```
### Q-<number> · <short title> — OPEN | ANSWERED (date)
- Context: …
- Options: …
- Agent's recommendation: …
- Answer: …
```

---

### Q-1 · Final game name — ANSWERED 2026-11-26
- **Context:** "Signal Front" is a codename. A trademark and store search comes first (P0-10).
- **Agent's recommendation:** let an agent shortlist names in P0-10, then pick one.
- **Answer:** **Project Zero Hour** (owner). Applied to the game, the docs and the Android package (`io.github.jamonlineph.projectzerohour`). Agent's note: "Zero Hour" is also the name of the *Command & Conquer: Generals* expansion this game is inspired by, so a trademark and store-name check (P0-10) must still happen before any store release, and store listings must never mention or imply that game.

### Q-2 · Confirm the licenses — OPEN
- **Context:** ADR 0006 chose GPL-3.0-or-later for code and CC BY-SA 4.0 for assets.
  - These keep forks open.
  - MIT/CC BY would allow closed forks.
  - It's easy to change now, hard after outside contributors join.
- **Agent's recommendation:** keep GPL-3.0-or-later + CC BY-SA 4.0.
- **Answer:**

### Q-3 · Three or four factions at 1.0? — ANSWERED 2026-11-26 (lineup changed by Q-12 on 2026-12-11)
- **Context:** four factions is about 25% more art and balance work. The roadmap's scope levers allow shipping the Irregulars as the first update.
- **Agent's recommendation:** plan for four, decide at the Phase 3 midpoint.
- **Answer:** Four: **America, the United Arab Emirates, North Korea and the European Union** (owner). They replace the earlier China, Russia and Irregulars drafts. The existing Russia slice roster became North Korea's (`kp_` ids), so the vertical slice is America vs North Korea. Designs: `docs/design/factions.md`.

### Q-4 · Public or private repository until launch? — OPEN
- **Context:** public from day one attracts contributors and is honest open source. Private until the vertical slice avoids early judgement.
- **Agent's recommendation:** public from the start, with a clear "early development" note in the README.
- **Answer:**

### Q-5 · Money — OPEN
- **Context:** options:
  - free everywhere, with donations (GitHub Sponsors, Open Collective)
  - paid on Google Play, free on F-Droid and GitHub (the GPL allows selling)
  - no money at all
- **Agent's recommendation:** free with donations until 1.0, then decide.
- **Answer:**

### Q-6 · Art direction sign-off — ANSWERED 2026-11-26
- **Context:** [docs/04-art-pipeline.md](../docs/04-art-pipeline.md) proposes "clean stylized realism". The owner should approve it, or change it, before final art starts (Phase 2).
- **Answer:** "Same as Generals: Zero Hour" (owner). Recorded as the classic 2000s military RTS look in `docs/04-art-pipeline.md`: sunlit high-contrast battlefields, chunky readable hardware, strong team colors, big effects. Golden rule 1 still applies: the look is matched in spirit with original art; nothing from that game's models, textures, icons or UI is traced or recreated.

### Q-7 · Native code for the simulation's hot spots? — OPEN
- **Context:** the performance harness (P1-33) measures about 9–12 ms per sim tick at 300 units on a desktop CPU, after GDScript optimizations that cut it from 34–79 ms. A mid-range phone is roughly 3× slower, and the budget there is 8 ms. The biggest costs are separation (units pushing apart), movement, vision and combat targeting. ADR 0004 allows a C++ GDExtension for hot spots only through a new ADR with your approval.
- **Options:**
  - **C++ GDExtension** for separation, movement and vision (same integer rules, same tests and golden replays). Fastest, but adds a C++ toolchain, including the Android NDK, to CI and to anyone building from source.
  - **Stay in GDScript** and cut work: for example, run separation every other tick, or cap units at about 200 on phones. Simpler, but it changes the game rules or the scale.
- **Agent's recommendation:** first measure on a real mid-range phone (P0-12 and P1-36). If it misses the budget there, approve the C++ route for separation and movement only.
- **Update 2026-11-29 (Claude Code):** with Phases 2 and 3 in (more systems, tougher units), a 300-unit battle takes about 12.5 ms per tick on the development machine (P4-02 has the breakdown). Two smaller options to weigh too:
  - allow one float operation in the sim, `sqrt`, followed by an integer correction step so the result is exactly `floor(sqrt(n))` on every platform. IEEE square roots are correctly rounded, so this is safe, but golden rule 2 forbids floats in the sim, so it needs an ADR;
  - accept a lower unit cap on phones.
- **Update 2026-11-29, later (Claude Code):** separation now checks each nearby pair once, which took the 300-unit battle to a median of 7.4 ms per tick on the development machine (march 7.0 ms). That is under 8 ms here, but a phone is still expected to be 2–3× slower, so the question stands until a phone is measured.
- **Answer:**


### Q-8 · High ground and terrain types: what should they do? — ANSWERED 2026-12-01 (delegated)
- **Context:** two backlog items wait on a game-design rule only you can set. Maps already have heights (hills, cliffs, river banks), but height changes nothing in a fight, and the ground has no types (road, sand, mud). P3-23 wants a high-ground map, and P3-02d wants the UAE's desert raiders to be fast off-road.
- **Options for high ground:**
  - **Sight and range:** units on higher ground see further (for example +25% vision when 2 m or more above the target) and lower units can't see them until they're close. Classic, easy to read.
  - **Accuracy:** shots uphill do less damage (for example −25%); downhill normal. Simple, but invisible to the player unless the UI shows it.
  - **None:** heights stay cosmetic and movement-only (today's rule).
- **Options for terrain types:**
  - **Roads and rough ground:** maps paint roads (faster for wheeled vehicles, +25%) and rough ground (slower for wheeled vehicles, −25%; tracked and infantry unaffected). The raiders ignore rough ground. Needs a ground-type layer per map and in the editor.
  - **None:** the raiders get no special rule (at 11.5 m/s they're already the fastest UAE ground unit).
- **Agent's recommendation:** high ground: sight and range (+25% vision, seen only up close from below); terrain: roads and rough ground, with the raiders ignoring rough ground. Both are integer rules that fit the deterministic sim and the editor.
- **Answer (decided by the agent under the owner's delegation, Q-9 and 2026-11-30 "you decide what's best for the game"):** **None for now**, for both. The classic games this one plays like give heights no combat effect, the maps are balanced without one, and both rules would need every map's balance measured again. Heights stay cosmetic and movement-only; the raiders get no terrain rule. The owner can reopen this any time; the recommended rules above are ready to build then.

### Q-9 · Direction for finishing the game — ANSWERED 2026-11-30
- **Answer:** "Do your best to complete the game. Decide what's best to make it like Generals: Zero Hour" (owner). The owner delegates the design calls needed for that.
- **Agent's note (binding with the answer):** golden rule 1 still applies. "Like Zero Hour" means its genre mechanics, pace and classic look, built from original content: no names, units, powers, maps, story, art or UI layouts from that game. First steps taken under this answer: faction Commands (sub-faction variants, P5-02), a post-match score screen, radar alerts and queued waypoint orders.

### Q-10 · Hero units: what should they be? — ANSWERED 2026-12-01
- **Answer:** "Finish the missing features and continue working on it. You decide what's best for the game" (owner, 2026-11-30), on top of Q-9. The agent designed one original hero per faction (docs/design/units-and-buildings.md, "Heroes"): an infantry commander for America and North Korea, a command vehicle for the UAE and the EU, commander rank 3, one at a time, with the new EMP and Rally abilities. Nothing is taken from another game's heroes; the owner can rename or rework them at any time.

### Q-11 · Voices, music and interface art: who supplies them? — ANSWERED 2026-12-01
- **Answer:** "What you need from me is you decide for me. Create one if needed" (owner, on the look-and-feel plan's owner items: voices P4-15, music P4-16, interface art sign-off P4-21).
- **Agent's decisions under it:** voices are generated with espeak-ng (rule-based formant synthesis, no MBROLA voices, no AI model, no likeness of anyone) through a radio filter (`tools/gen_voices.py`); every line is our own wording. Music is generated by `tools/gen_music.py`. The interface art direction is the agent's call, following docs/04-art-pipeline.md. All of it is CC-BY-SA-4.0 like the rest of the game's assets, and the owner can swap in recordings or commissioned tracks later without code changes.

### Q-12 · Factions: China and the Philippines instead of North Korea and the UAE — ANSWERED 2026-12-11
- **Context:** the owner asked to change the factions to America, China, the Philippines and the EU, and to give the UAE's units names and functions relatable to the Philippines.
- **Agent's plan:** the conversion map is in `docs/design/factions.md`; the tasks are backlog P3-26.
  - **China is not North Korea renamed.** Golden rule 1 forbids renamed versions of *Generals*' China, and several North Korean features would read as that under a China label: minefields, a scattering rocket barrage, cheap mass infantry, a giant tank. China gets its own identity instead: drones, unmanned vehicles, precision rockets and jamming. It also takes the UAE's swarm drones.
  - **The Philippines** get light forces, coastal missiles, Bayanihan repair, a Remittance Office, a Supply Jeepney and the Haribon Command Vehicle.
- **Answer (owner, 2026-12-11):**
  1. Rename the internal ids: `kp` → `cn`, `ae` → `ph`.
  2. China's drone, unmanned and precision direction, with the swarm drones moving from the UAE: yes.
  3. The Filipino flavor (Remittance Office, Supply Jeepney, Bayanihan, Haribon): ok.
  4. China against the Philippines mirrors a live dispute: ok, with story and maps kept fictional (invented islands, no real incidents, leaders, flags or emblems). The game probably can't be listed in mainland Chinese app stores; accepted.

