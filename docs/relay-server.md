# Relay server (online play)

Online games (P3-15) go through a small **relay server**: phones are almost always behind NAT, so players can't reach each other directly. Everyone connects to the relay, which only forwards each player's commands to the others in the same room. The game itself runs on every player's device (deterministic lockstep, `docs/02-architecture.md` section 4). The relay never runs a match, needs no game data and uses very little CPU.

## Running it

It is the game itself, run headless with a different script:

```bash
godot --headless --path game --script res://src/main/relay_main.gd -- --port=7341
```

- The default port is **7341, UDP** (ENet). Open it in the firewall, and forward it on the router if the relay runs at home.
- It prints `relay: listening on UDP port 7341`, then a line a minute with the number of open rooms.
- One relay holds up to 64 connected players and watchers, in rooms of up to 6 players and 4 watchers.
- To keep it running on a Linux server, use a systemd service (adjust the paths):

```ini
[Unit]
Description=Project Zero Hour relay
After=network.target

[Service]
ExecStart=/opt/godot/godot --headless --path /opt/project-zero-hour/game --script res://src/main/relay_main.gd -- --port=7341
Restart=always
User=pzh

[Install]
WantedBy=multi-user.target
```

The relay must run the same game version as the players: the remote-call checks of Godot's multiplayer need the same `NetSession` script on both ends.

## Playing online

1. Main menu, "Online game". Type the relay's address (it's remembered).
2. One player presses **Create a room** and reads out the 4-letter code.
3. The others type the code and press **Join**. Each sees their player number and team (the odd players are one team, the even players the other).
4. Player 1 picks the map, credits and sides in the main menu beforehand and presses **Start the match**. A 1v1 map takes 2 players, a 2v2 map up to 4 and a 3v3 map (Long Valley) up to 6; computer players fill empty seats.

**Watching**: type the code and press **Watch** instead of Join. A watcher takes one of the room's four watch seats, has no player number, sees the whole map from player 1's side and gives no orders. Watchers can join before the match or while it runs: one who joins late gets the match so far from a player and catches up first (a progress label shows it). Watchers read the chat but can't write in it, since they see every side. When the last player leaves, the watchers are told the match is over.

Everyone needs the same game version and mods; the match refuses to start otherwise.

**Dropped out?** A computer plays your seat while you're gone. Open "Online game" again and press **Rejoin my last match** (the room and seat are remembered). Your device gets the match so far from another player, catches up (a progress label shows it), and a few seconds later the computer hands your seat back. This works while anyone is still in the room.

## What the relay does

- Seats players in rooms by code (`RelayRooms`; the relay's calls are in `NetRelay`, a child of the session): the creator is player 1, then the lowest free seat.
- Forwards each player's command batches and state hashes to the others in the room and its watchers, only for that player's own seat. Watchers send nothing.
- Forwards the match from player 1 when they start it, and closes the room to new players.
- If a player leaves mid-match, tells everyone in the room (watchers too) that a computer takes over their seat from the tick after their last batch, so every machine switches at the same tick.
- Lets watchers in (`NetWatch`): into a match that is running, it asks a player for a snapshot and passes it on, as for a returning player; the watcher never asks for a seat back. When the last player leaves, it closes the room and tells its watchers.

- Lets a player who dropped out take their seat back (`NetRejoin`): it asks another player in the room for a snapshot of the match, passes it on, and once the returning player has caught up, picks the tick the seat comes back (the latest batch anyone sent, plus the longest input delay and 3 seconds) and tells everyone.
- Pings everyone in a room once a second and sends the room the round trips, so each player's input delay can follow their connection (docs/02-architecture.md section 4).

LAN games can be rejoined the same way ("Rejoin my last game" on the LAN screen; the host plays the relay's part and must still be in the game).

Not yet: a public relay run by the project, and encryption (ENet traffic is not encrypted; commands carry no personal data).
