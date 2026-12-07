# Store listing (P4-05)

Draft text and screenshots for Google Play, itch.io and F-Droid. The name is still waiting on the trademark check (P0-10, P4-07): don't publish a listing before the owner clears it.

## Title

Project Zero Hour

## Short description (80 characters at most)

Build a base and command drones, tanks and jets in a classic 2026 strategy war.

## Full description

Project Zero Hour is a free, open-source real-time strategy game in the classic base-building style, set in 2026. Build a base, gather supplies, and command tanks, infantry, helicopters, jets and swarms of drones, while jamming, decoys and sensor networks decide who sees whom.

**Four factions, four ways to fight**
- **America:** a kill chain of sensors and long-range precision fires.
- **The UAE:** a sovereign fund that grows with your savings, procurement of top-tier units on demand, and swarm drones.
- **North Korea:** mass, artillery, minefields, tank obstacles and electronic warfare.
- **The EU:** tough, well-rounded forces, field medicine and a battlegroup doctrine you choose each match.
- **Three Commands per faction:** before each match, pick a variant with its own strengths, limits and a unit no one else has.

**Play your way**
- Skirmish against the computer on 13 maps (9 for 1v1, 4 for 2v2), with three difficulties and five commander styles.
- A training mission for newcomers, and Operations: a short story campaign for each faction in one fictional 2026 crisis.
- The Gauntlet: beat seven computer commanders in a row.
- LAN games for up to four players, and online games through a relay server. Computer players fill empty seats and take over for anyone who leaves, and a player whose connection drops can rejoin and take their seat back.
- A map editor: draw your own maps with hills, rivers and bridges, mirrored for fairness, and play them at once.
- Mods: change the numbers or add units, buildings and maps with plain data files.

**Made for phones, tablets and PCs**
Touch controls with a command grid and gestures, or mouse and keyboard; resizable windows; colorblind-safe team colors; English and Spanish.

**Free and open**
No ads, no purchases, no accounts. The code and art are open source: anyone can read, change and share them.

F-Droid reads the title and descriptions from `fastlane/metadata/android/en-US/`: after editing this page, run `python3 tools/gen_store_metadata.py` (`check_repo` fails while they differ).

## Screenshots (16:9, from `docs/screenshots/`)

In this order:

1. `features/salt_flats_battle.png`: a tank battle
2. `maps/airfield.png`: the Airfield map
3. `operations/briefing_oil_and_water.png`: an Operations briefing
4. `maps/old_frontier.png`: Old Frontier's barrier line
5. `features/map_editor.png`: the map editor
6. `maps/frozen_bay_2v2.png`: a 2v2 map
7. `main_menu.png`: the main menu
8. `features/online_game.png`: online play

These are placeholder-art captures from a software renderer without a GPU. Replace them with captures from a phone once the final art (P2-13, P2-14) is in: Play recommends at least 1080 px on the short side.

## Content rating notes (for the questionnaire)

- Violence: military units fight; no blood, no people shown up close, no gore.
- No user-generated content shared through the game; mods and maps are local files.
- Online play: players exchange only game commands through a relay; there is no chat.
- No data collection, no ads, no in-app purchases. The draft privacy policy (`privacy-policy.md`, P4-07) says so.

## Still to do (owner)

- The name check (P0-10, P4-07), and a review and a public page for the draft privacy policy (`privacy-policy.md`).
- A feature graphic (1024×500) and an icon (512×512) made from the final art.
- A short trailer. Captured in game, like the screenshots, once the final art is in.
