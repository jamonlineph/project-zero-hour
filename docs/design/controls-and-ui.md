# Controls and UI

Touch and mouse are equals: every action must be possible with either. The HUD layout is original to this project. Don't copy another game's layout.

## Mouse and keyboard (Googlebook, PC, tablets with a mouse)

| Action | Input | Status |
|---|---|---|
| Select | Left-click; Shift adds | ✅ |
| Box select | Left-drag; Shift adds | ✅ |
| Select all of a type on screen | Double-click a unit | ✅ |
| Move | Right-click ground | ✅ |
| Stop | S | ✅ |
| Pan | Arrow keys, edge of screen, middle-drag, trackpad two-finger pan gesture | ✅ |
| Pan on trackpads without a middle button | Space + drag | ✅ |
| Zoom | Wheel, pinch on trackpad, = / − | ✅ |
| Rotate camera | , and . | ✅ |
| Attack-move / hold / guard / patrol | A / H / G (then click what to guard) / Patrol button (then click the far end); right-click cancels a pending order | ✅ |
| Select the army (P4-09) | Ctrl+A (Shift+Ctrl+A adds), or the touch bar's "Army" button: every armed unit you have that can move, not inside a building; builders and trucks stay out (`ControlGroups.army_ids`) | ✅ |
| Queued orders (waypoints, P4-09) | Hold Shift with a right-click move or attack, or with an attack-move click: the order joins the end of each selected unit's route instead of replacing it (up to 16 steps). Units idle when it is given start at once. The selected units' routes show as green (move) and red (attack) lines on the ground. Any order given without Shift drops the route (`Waypoints`, `WaypointLines`) | ✅ |
| Fire at the ground (P4-09) | Ctrl+right-click a point, or the "Fire at" button (in the jammers' slot of the command grid) and then a tap or click: selected units and defenses with area weapons (splash, against ground targets) shell it until another order, even into the fog, driving closer if it is out of range. Splash still hurts only enemies (`GroundFire`) | ✅ |
| Control groups | Ctrl+1–9 to set, 1–9 to select, double-tap to jump, Shift+1–9 to add | ✅ |
| Build menu hotkeys | Grid keys Q W E R / A S D F / Z X C V for the 12 slots of the open menu (Shift+key or right-click cancels one in production) | ✅ |
| Camera bookmarks | Ctrl+F5–F8 to save the view, F5–F8 to return to it | ✅ |
| Hover and cursor | The unit under the cursor gets a ring (red for enemies); the cursor shows select, move, attack or can't-build | ✅ |
| Menu / pause | Escape, or the Menu button (top right) | ✅ |
| Commander powers | "Commander" button (top center) opens the power tree; chosen powers get a button on the power bar next to it. Targeted powers then need a click on the map; right-click cancels | ✅ |

The keys for camera movement and unit orders can be rebound in Settings (control-group, bookmark and grid keys are fixed for now). Tooltips will show the current key.

## Touch (phones and tablets)

| Action | Gesture | Status |
|---|---|---|
| Select a unit | Tap it | ✅ |
| Move the selection | Tap the ground | ✅ |
| Pan | One-finger drag | ✅ |
| Box select | Hold still for 0.35 s, then drag | ✅ |
| Select all of a type on screen | Double-tap a unit | ✅ |
| Zoom / rotate / pan | Two fingers: pinch, twist, drag | ✅ |
| Deselect | "Clear" button in the touch bar (bottom left, above the minimap) | ✅ |
| Attack-move, stop, hold | Buttons in the command grid when units are selected | ✅ |
| Online game (P3-15) | Main menu, "Online game": type the relay server's address (remembered), then "Create a room" to get a 4-letter code for friends, or type a code and "Join". Each player sees their number and team; player 1 sets the match with the main menu's choices and presses Start. Same seats, computer fill and takeovers as LAN (docs/relay-server.md) | ✅ |
| LAN game (P3-14a/b) | Main menu, "LAN game": one device hosts (it shows its address), the others type that address and join; each joiner sees its player number and team. The host's menu choices (map, credits, "You" for the host's team, "Enemy" for the other team) set the match, and the host presses Start. A 1v1 map takes 2 players; a 2v2 map (four starts) takes up to 4, players 1 and 3 against 2 and 4, and computer players take the seats nobody joined. If a player leaves mid-match, a computer takes over their seat and everyone is told; if the host leaves, the match ends for the others | ✅ |
| Chat (P4-24) | In LAN and online matches: Enter (or the Chat button above the minimap on touch screens) opens a line; Enter sends it to everyone, Esc closes it. The last six lines show in their senders' colors and fade after 12 s. The LAN host or the relay checks that nobody writes in another player's name (`NetChat`, `ChatBox`) | ✅ |
| Watching a LAN match (P4-24) | "Watch" next to "Join" in the LAN screen (or joining when every seat is taken): no seat, the whole map shown from player 1's side, no orders; the watcher sends nothing, so the players never wait for it (`NetWatch`) | ✅ |
| Watching an online match (P4-24b) | "Watch" next to "Join" in the Online screen takes one of the room's four watch seats, before or during the match; joining a running match (online or LAN), the watcher catches up from a player's snapshot first ("Catching up with the match… n%"). Watchers read the chat but can't write in it (they see every side). When the last player leaves, a notice says there's nothing more to watch | ✅ |
| Six people in a network game (P4-24b) | On a six-start map (Long Valley) a LAN host or an online room's player 1 starts a 3v3 for up to six people; computers take the empty seats, odd players against even players | ✅ |
| Rematch (P4-24) | The end screen of a match played on one machine has "Rematch": the same sides, map and options with the next seed | ✅ |
| Rejoin after a dropped connection (P3-14, P3-15) | Open "LAN game" or "Online game" again and press "Rejoin my last game" (LAN: the host's address and seat are remembered) or "Rejoin my last match" (online: the room and seat). A "Rejoining the match… N%" label shows the catch-up; a few seconds later the computer that kept the seat hands it back. Others see "Player N is back." | ✅ |
| Radar alerts (P4-09) | When your units or buildings are hit, the minimap pings the spot with a widening red ring and the "under attack" sound plays (at most every 8 s). Backspace, or the "Alert" button that appears in the touch bar, jumps the camera there; pressing again goes back through older alerts (`RadarAlerts`) | ✅ |
| Unit ready (P4-09) | A short two-pip cue plays when one of your units leaves a factory (at most every 1.2 s, so a full queue doesn't chatter); "build complete" already plays for buildings | ✅ |
| Strong / weak hints (P4-09) | A unit's build tooltip ends with "Strong against: …. Weak to: …." worked out from the damage table: the armor classes its weapons hit at full effect or better, and the damage types that hit it that hard, worst first (`UnitHints`) | ✅ |
| Map preview (P4-09) | The skirmish menu shows the chosen map beside its buttons: ground shaded by height in the map's biome colors, water, obstacles, bridges and houses, supply sites (gold), capturable buildings (white) and the numbered start positions in their players' colors (`MapPreview`, drawn from the map data alone) | ✅ |
| Queue toggle (P4-09) | The touch bar's "Queue" button: while on, taps that move or attack join each unit's route, as Shift does with a mouse | ✅ |
| Call the computer ally (P3-23b) | In a 2v2 with a computer teammate: "Ally: attack here" next to the Commander button, then tap or click the map; the ally attacks the enemy nearest that point ("Your ally is on the way.") | ✅ |
| Map editor undo (P3-16) | "Undo" and "Redo" in the editor's tool grid, or Ctrl+Z, Ctrl+Y and Ctrl+Shift+Z (not while typing the map's name, where they edit the text) | ✅ |
| Computer difficulty | Easy, Normal, Hard (P3-13a: Hard thinks faster, runs more trucks and attacks sooner; no cheating), Brutal (P4-09: Hard pushed further, plus +20% income, labeled as cheating) | ✅ |
| Computer style | Random, Balanced, Rusher, Turtle, Tech (P3-13b, next to the difficulty in the skirmish menu; see `ai-opponent.md`) | ✅ |
| Skirmish mode | 1v1, 2v2 with a computer ally (P3-23b), or free-for-all against three computers (P4-09); next to the starting credits, and the map list follows the mode | ✅ |
| More selection and camera keys (P4-22) | Ctrl+Q selects the army on screen, Ctrl+W every unit of the selected types across the map, Ctrl+F makes the camera follow the first selected unit until you pan or it's gone. A promotion shows a banner ("Promoted to rank n…") with the announcer's line; top-rank veterans have bigger, brighter pips (`ControlGroups`, `RtsCamera.follow_target`) | ✅ |
| Skirmish options (P4-10) | "Options" next to "Watch computers" opens a screen with Superweapons (on/off: off means nobody can build one, computers included), Starting force (base only, or a small army: two infantry squads, an anti-tank team and two tanks each), Salvage crates (off/on: destroyed vehicles drop a crate worth 20% of their cost that the first ground unit to reach it collects, for 90 s) Game speed (75–150%, games against the computer only) and Your color (eight to choose from, P4-24; the other players take the free ones, `TeamColors.assign`). The choices go into the scenario, so replays and saves keep them, and a LAN or online host's choices apply to everyone in the match, game speed excepted (`SkirmishOptions`, `SkirmishOptionsMenu`) | ✅ |
| Stances (P4-10) | The command grid's Stance button (where Hold was; Hold stays on the H key and in the long-press menu) cycles the selected units through Aggressive (labeled "Engage" on the button; the default: an idle unit goes after enemy units that come within its range plus 10 m, gives up 30 m from its spot, then goes back), Hold ground ("Hold") and Hold fire ("No fire"; shoots only when ordered to attack, attack-move, guard, patrol or fire at a point). The button shows the selection's stance (`Stances`) | ✅ |
| Minimap orders (P4-09) | Right-click the minimap with units selected to move them there (attack-move if attack-move is armed; Shift queues it); with only buildings selected, it sets their rally point (`SmartOrder.at_point`) | ✅ |
| Replays (P4-09) | "Save replay" in the pause menu, or F9, keeps the match in `user://replays/`. Main menu → Replays lists them, newest first; picking one plays it back as a spectator with no fog: a bar at the top shows the time, Pause/Resume, the speed (1x, 2x, 4x, 8x) and +1:00, which jumps a minute ahead in a few frames without the skipped minute's sounds and effects (P4-10). A replay made with another version says when it stops matching (`ReplayViewer`, `ReplayBar`) | ✅ |
| Transports (P3-06) | Right-click or tap your IFV with infantry selected to board; select the IFV and press "Unload" (same grid slot as Spoof) to let them out | ✅ |
| Capture (P3-08a) | Right-click or tap a neutral or enemy capturable building (oil field, solar farm, field hospital, data center) with infantry selected; the selection panel shows "capturing n%" | ✅ |
| Superweapons (P3-03) | Select your superweapon building: its button shows the charge time left, then "Launch" (tap or click the target anywhere on the map). Every player sees every superweapon's countdown under the top bar, on the right | ✅ |
| Unit abilities (P3-02f) | Buttons in the command grid's last row (for example the special forces' "Call Strike" and "Disable Building"), greyed out while cooling down; then tap or click the point or the building. Heroes (P4-10) use the same buttons; a Rally needs no target and goes off at once. A hero's build button says when the commander rank is too low or one is already out | ✅ |
| Control groups | Group buttons 1–5 in the touch bar: tap to select (twice quickly jumps), hold 0.5 s to store | ✅ |
| Box-select mode | "Box" toggle in the touch bar, so a one-finger drag selects instead of pans | ✅ |
| Context order | Hold a finger still for 0.6 s: a radial menu with attack-move here, move here, patrol here, stop, hold, rally here, "fire here" when the selection has area weapons (P4-09), and "guard this" when held on your own unit or building | ✅ |

## HUD layout (landscape; adapts to the window size)

```
┌──────────────────────────────────────────────────────────────┐
│ credits  power  rank ★★☆  [powers bar]              [menu]   │
│                                                              │
│                         3D battlefield                       │
│                                                              │
│ [minimap]                                 [command / build]  │
│ [groups 1-5]        [selection panel]     [3x4 button grid]  │
└──────────────────────────────────────────────────────────────┘
```

- **Phones:**
  - Minimap and command grid can collapse to edge tabs.
  - Buttons are at least 48 dp.
  - Nothing important goes in the corners where notches and rounded screens cut in.
- **Tablets and Googlebook:** everything shown at once. The layout reflows as the window is resized.
- **Build icons** are rendered by Blender (`game/assets/icons/`). Command-grid buttons (88×80) show the icon, the name and cost, and the hotkey as an amber tag in the corner.
- **Top bar** (P4-21, `ResourceBar`): credits, power, rank and match time, each behind an icon in the faction's accent; a fund payment shows next to the credits, low power turns red.
- **Selection panel** (P4-21): when every selected unit or building is of one type, its build icon shows as a portrait on the left.

## Look (P2-17)

- One `Theme`, built in code by `UiTheme` (`game/src/ui/ui_theme.gd`) and set on the root window; the HUD's controls get it directly because a `CanvasLayer` stops theme inheritance.
- Classic 2000s military RTS style, all original: dark olive panels and buttons with steel-olive frames, amber for hover, focus, titles and hotkeys.
- Font: **Inter** (OFL-1.1, `game/assets/fonts/`, license in `OFL.txt`): Regular for text, SemiBold for buttons, Bold for titles.
- Sizes for the 1280×720 canvas, which phones scale down: body text 18 px (16 px in dense panels, 13 px on grid buttons), buttons at least 44 px tall.
- Since P4-21 the plates and buttons are textured (riveted steel, beveled), and the HUD wears the local player's faction skin: its paint and accent color (`UiTheme.for_faction`). Menus keep the olive and amber skin. The You and Enemy buttons open the faction cards (P4-21b, `FactionPicker`): one card per faction in its skin, with its units' pictures, how it plays, and its standard forces and Commands to pick from. The main menu sits on a plate over a live, silent battle (`MenuBattle`, off in battery-saver mode), and a loading screen (`LoadingScreen`) shows the map, the sides and a tip while a match builds.
- Screenshots: `docs/screenshots/ui/`.

## Accessibility (P3-20)

- UI scale: ✅ "Interface size" (75–150%, P1-35)
- Colorblind-safe team colors: ✅ setting, Okabe-Ito palette (blue, orange, reddish purple, bluish green), also on the minimap (P3-20)
- Remappable keys: ✅ (P1-35)
- Subtitles for voice lines (P4-15): Settings → "Subtitles for the announcer", on by default; the announcer's lines show as a short notice. Unit replies (select, move, attack) aren't subtitled.
- Confirm destructive commands: ✅ "Confirm before selling a building" (P3-20, on by default): the Sell button (a selected building of yours, half its price, less if damaged) needs a second tap within 3 s
- Reduced camera shake: ✅ "Camera shake: Full, Reduced, Off" (P3-20). The camera shakes a little when a building is destroyed or a wide blast (strike, superweapon) lands within 70 m of the view
- Language: ✅ (P3-18, `docs/localization.md`)
