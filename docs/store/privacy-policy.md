# Privacy policy: Project Zero Hour

> **Draft (P4-07): the owner must review this, fill in the contact line, and remove this note before it is published.** `tools/launch_check.py` reports the policy as not done while this note is here. It describes the game as the code stands; if a later version adds anything that sends data (crash reports, accounts, a public relay with logs), this policy must change first.

Last updated: <date of publication>

Project Zero Hour is a free, open-source game. This policy says what the game does with information about you: almost nothing.

## What the game collects

Nothing. The game has no accounts, no ads, no analytics, no crash reporting and no in-app purchases. It doesn't ask for your name, email, location, contacts or any other personal information, and it doesn't send anything about you or your device to the developers or anyone else.

## What stays on your device

The game saves these files in its own storage on your device, and nowhere else:

- your settings (sound, controls, language, graphics);
- your progress in Operations and the Gauntlet, and saved games;
- replays of your matches;
- maps you make in the map editor, and mods you add;
- the address of the relay server you last typed for online games.

Uninstalling the game deletes them. Nobody else can read them through the game.

## Playing with others

- **LAN games** connect your device directly to the other players' devices on your local network. They exchange only game commands (for example "move these units here") and checks that the match is the same on every device.
- **Online games** go through a relay server whose address you type in. Your device sends the relay the same game commands, which it passes on to the other players in your room. Like any internet server, the relay sees your device's IP address while you are connected. The relay software in this project keeps no record of who connected and logs only how many rooms are open. Whoever runs the relay you choose is responsible for their server; the project doesn't run one.

There is no chat and no way to send other players anything but game commands.

## Children

The game collects no information from anyone, children included.

## Changes

If this policy changes, the new version will be published at the same address, with a new date at the top, before a game version that needs the change is released.

## Contact

Questions about this policy: <owner's contact address>. The game's source code, which shows everything it does, is at https://github.com/jamonlineph/project-zero-hour.
