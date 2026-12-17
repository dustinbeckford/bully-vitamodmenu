# Bully Vita Mod Menu

An in-game mod menu for the PS Vita port of **Bully: Anniversary Edition**: fast travel, weapons, cars, cheats,
unlocks, fighting styles, a money multiplier, time and weather, plus a minimap with the real town map, waypoints with directions
on the map, and car stealing. Hold **D-pad Down** in free roam to open it.

The menu is a game script added to the port's script archive. A small taiHEN plugin draws it on screen, because
the port never draws text that scripts print.

> This repository contains no game files. The installer builds what it needs from your own copy of the game.

## What's in the menu

| Page | Contents |
|---|---|
| Fast travel | Every district and its key landmarks; save a spot and return to it |
| Map and waypoint | Minimap (shows with a waypoint, or always on), clock and money on/off, set a waypoint to any landmark: the route follows the streets |
| Weapons | Any weapon with ammo, or everything Jimmy can store at once (14 items; bats, sticks and the like can only be held, so pick those one by one) |
| Vehicles | Spawn any car, drive the nearest one, **Triangle enters any car** (on/off), getting dragged out (on/off), car power (x1 to x3), unstick car |
| Cheats | Unlimited health, never wanted, unlimited ammo, 1-hit KO, super jump, refill health, clear trouble |
| Unlocks and money | Money multiplier (x1 to x10), give $100 / $1000, hobo fighting moves, gym wrestling moves, rubber band ball, skateboard, Pumpkin Head, Edna mask, Gnome and Grotto Master outfits, colour camera, infinite sprint, all weapons, all clothes, collectibles on the map |
| Fighting style | Brawler (from the start), Boxer, Greaser, Bully, Jock, Dropout, Gary, or Jimmy's original moves |
| Time and weather | Skip an hour, set the time of day, freeze the clock, change the weather |

**Controls:** hold D-pad Down to open. Up/Down move, Cross selects, Circle goes back, Left/Right jump through long lists.

**Triangle enters any car:** the game normally only lets Jimmy ride bikes and scooters. With this on, pressing
Triangle next to a car, parked or in traffic, gets him in, and pressing it again gets him out beside the door.
Bikes still work the usual way. It is off during missions.
- **If somebody is driving,** Jimmy opens the door, pulls the driver out, holds them and pushes them away. Most run,
  some fight back, the police always do, and you get some trouble for it.
- **It works both ways:** someone who is fighting you can drag Jimmy out of a car that stands still. Drive off in time
  to avoid it, or switch "People can drag you out" off.
- **Getting out:** Jimmy brakes first, then switches the engine off, so the car no longer rolls on by itself.

**Fighting styles:** bare-handed and locked on to someone close, tap **Square** for the style's combo, hold it for the
heavy move. Brawler, Greaser, Bully and Gary also have an attack for someone on the ground. Everything else (grabbing,
weapons, hitting the air) stays as it was. Change the style on the menu's Fighting style page, or at the closet in the dorm or a
hideout: hold D-pad Down there and the page opens directly. Styles work in missions too ("In missions too" switches that off),
except in the first fights of the game, the hobo's lessons, boxing matches and the wrestling class, which need Jimmy's own moves.
The moves belong to the game's own fighters.

**Money multiplier:** money you earn (errands, missions, money you find) is multiplied. The menu's own
"Give $" items and loading a save are not.

**Please note:**
- **Hobo moves and gym moves cannot be undone.** The game stores them as completed hidden missions.
  Unlocking the gym moves also counts the five gym classes as done.
- Most items are blocked during missions so they can't break one.
- Back up your saves before using the menu. The installer does this for you.

## Install

You need a PS Vita with HENkaku/Ensō, taiHEN and VitaShell, and the Bully Vita port with its game data in
`ux0:data/Bully` (tested with [delon5/bully_vita v1.01](https://github.com/delon5/bully_vita/releases/tag/v1.01-release)).
No PC is needed.

1. Copy [`release/BullyModMenu.vpk`](release/BullyModMenu.vpk) to the Vita and install it with VitaShell.
2. Close Bully, start **Bully Mod Menu** and press **Cross**.
3. The first time, press **Cross** again to restart the Vita.
4. Start Bully, walk a few steps, then hold **D-pad Down**.

The installer backs up your saves (`ux0:data/Bully/bm_backup`) and `config.txt`, adds the menu to the game's
scripts, and builds the street grid and the map picture from your own `patch.obb` and `main.obb`. To update, install
the new VPK and press Cross again.

## Uninstall

Start **Bully Mod Menu** and press **Triangle**, then restart the Vita.

## Install from a PC instead

With Python 3 on Windows and VitaShell's FTP server on (**Select** in VitaShell):

```
python tools/fetch_scripts.py --vita <vita-ip>
python tools/build.py
python tools/install.py --vita <vita-ip>
```

**If you used the longer view distance from version 1.1:** delete `ide.img` and `ide.dir` in
`ux0:data/Bully/BullyOrig/Objects/`. It makes the game load more map sections at once than it has room for, which can
crash it. The option has been removed.

For the map, also put `bmnav.bin` and `bmmap.bin` in `out/`: `tools/build_nav.py` makes the first from your
`patch.obb`, `tools/build_map.py` the second from a PC copy of the game. The VPK does both without a PC.
`python tools/install.py --vita <vita-ip> --uninstall` takes everything off again.

## How it works

- **Script:** `menu/menu.lua` (plus `menu/data.lua` for the fast-travel spots and clothing names) is compiled
  for the game's Lua 5.0 with `tools/vluac.exe` (floats as numbers, like the game). `tools/build.py` then
  modifies the archive:
  - It renames the original `SLvesEff` script, which the game's main script imports once at startup, to
    `SLvesOrg`.
  - It puts a boot script under the old name. The boot script runs the original and then launches the menu.
  - Nothing else in the archive changes. The port loads loose files in `BullyOrig/Scripts` before `patch.obb`.
- **Text:** the game copies text from `TextPrintString(text, secs, 0)` into five text slots, but the port never
  draws them. `overlay/main.c` is a taiHEN user plugin for BULLY0000 that hooks `sceDisplaySetFrameBuf`. Each
  frame it reads those slots from the game's memory and draws any that start with `BM:`. It finds the slots
  through `libBully.so`, which the port loads at `0x98000000`. It checks the address before reading, so a
  different game build just shows nothing.
- **Map:** scripts cannot draw, so the menu sends short commands through the same text call: `BM@P` position, `BM@G`
  waypoint, `BM@L` landmarks, `BM@T` clock and money, and so on. The plugin catches them before they reach a text slot,
  turns the map with the camera and finds the route over the game's own street grid (`overlay/map.h`).
- **Getting out of a car:** the game's `PedWarpOutOfCar` only lets go of Jimmy inside the car's body, and the physics
  then push him through the roof. The menu puts him beside the door in the same frame.
- **Fighting styles:** a style is a list of action nodes in `menu/data.lua` (`STYLES`), played with `PedSetActionNode`
  when Square is let go next to a target. Its animation groups are loaded when it is chosen. The closet is found by the
  point `CM_Corona`, which the game loads with the dorm and each hideout.
- **Script size:** the compiled menu must stay under 100,000 bytes (`tools/build.py` checks); the game is reported to
  crash at the start with scripts over 112 KB.
- **The game's Lua is cut down:** `string` has only `find` (a plain substring search) and `format` (numbers
  only). There's no `sub`, `len`, `gsub` or `upper`, so the menu builds every line with `..` alone.
- **Unlocks:** the hobo's moves are the hidden missions `1_06_01` to `1_06_17` (see `Config/cht_move.txt` in the
  game data). The gym moves are `C_Wrestling_1` to `C_Wrestling_5`. Both are unlocked with
  `MissionForceCompleted`. The rubber band ball is weapon 325, the reward the game gives for all 75 rubber bands.

## Building from source

- **Menu:** `python tools/build.py`. To test it without a Vita, run `tools/vluac.exe -r test/test.lua` from
  the repository root. This runs the menu against a mock of the game, using the same cut-down `string`
  library, and presses its buttons thousands of times.
- **Plugin:** install the [VitaSDK](https://vitasdk.org) and the taiHEN stubs (`vdpm taihen`), then
  `VITASDK=/path/to/vitasdk sh overlay/build.sh`. A prebuilt copy is in `release/`.
- **Installer:** `python tools/build.py --lur-only`, then `VITASDK=/path/to/vitasdk sh installer/build.sh`.
- **vluac:** `tools/vluac.c` is compiled against the Lua 5.0.2 sources, with `tools/num.h` force-included so
  numbers are 32-bit floats like the game's.

## Credits

- The Bully Vita port and its loader: [delon5/bully_vita](https://github.com/delon5/bully_vita) and the
  original port it builds on
- 8x8 font: `font8x8_basic.h` by Daniel Hepper (public domain)
- Lua 5.0 by PUC-Rio (MIT licence)

Bully is a trademark of Rockstar Games. This project is not affiliated with or endorsed by Rockstar Games.
