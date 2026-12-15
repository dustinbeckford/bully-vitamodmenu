# Bully Vita Mod Menu

An in-game mod menu for the PS Vita port of **Bully: Anniversary Edition**: fast travel, weapons, cars, cheats,
unlocks, a money multiplier, time and weather. Hold **D-pad Down** in free roam to open it.

The menu is a game script added to the port's script archive. A small taiHEN plugin draws it on screen, because
the port never draws text that scripts print.

> This repository contains no game files. You build the patched scripts from your own copy of the game.

## What's in the menu

| Page | Contents |
|---|---|
| Fast travel | Every district and its key landmarks; save a spot and return to it |
| Weapons | Any weapon with ammo, or all of them at once |
| Vehicles | Spawn any car, drive the nearest one, **Triangle enters any car** (on/off) |
| Cheats | Unlimited health, never wanted, unlimited ammo, 1-hit KO, super jump, refill health, clear trouble |
| Unlocks and money | Money multiplier (x1 to x10), give $100 / $1000, hobo fighting moves, gym wrestling moves, rubber band ball, skateboard, Pumpkin Head, Edna mask, Gnome and Grotto Master outfits, colour camera, infinite sprint, all weapons, all clothes, collectibles on the map |
| Time and weather | Skip an hour, set the time of day, freeze the clock, change the weather |

**Controls:** hold D-pad Down to open. Up/Down move, Cross selects, Circle goes back, Left/Right jump through long lists.

**Triangle enters any car:** the game normally only lets Jimmy ride bikes and scooters. With this on, pressing
Triangle next to a car (spawned or found on the street) gets him in, and pressing it again gets him out. Bikes
still work the usual way. It is off during missions.

**Money multiplier:** money you earn (errands, missions, money you find) is multiplied. The menu's own
"Give $" items and loading a save are not.

**Please note:**
- **Hobo moves and gym moves cannot be undone.** The game stores them as completed hidden missions.
  Unlocking the gym moves also counts the five gym classes as done.
- Most items are blocked during missions so they can't break one.
- Back up your saves before using the menu. The installer does this for you.

## Requirements

- A PS Vita with HENkaku/Ensō, taiHEN and VitaShell
- The Bully Vita port, with its game data in `ux0:data/Bully` (tested with
  [delon5/bully_vita v1.01](https://github.com/delon5/bully_vita/releases/tag/v1.01-release))
- A Windows PC with Python 3, on the same network as the Vita

## Install

1. On the Vita, open VitaShell and press **Select** to start its FTP server. Note the IP address it shows.
2. On the PC, from this folder:

   ```
   python tools/fetch_scripts.py --vita <vita-ip>
   python tools/build.py
   python tools/install.py --vita <vita-ip>
   ```

   - `fetch_scripts.py` copies the game's original `Scripts.img` / `Scripts.dir` out of your `patch.obb` into
     `original/`. It reads only those two entries, about 5 MB, over FTP. If you already have `patch.obb` on the
     PC, you can use `--obb path/to/patch.obb` instead.
   - `build.py` adds the menu to those scripts and writes the result to `out/`.
   - `install.py` backs up your saves and `ur0:tai/config.txt` to `backup/`, then uploads the scripts and the
     overlay plugin. It also adds this section to `ur0:tai/config.txt`:

     ```
     *BULLY0000
     ur0:tai/bmoverlay.suprx
     ```

3. Reboot the Vita once so taiHEN loads the new config.
4. Start Bully. A small "Bully Modern overlay loaded" box shows during loading. Walk a few steps and the hint
   "hold D-pad Down for the menu" appears.

## Uninstall

```
python tools/install.py --vita <vita-ip> --uninstall
```

The uninstaller:
1. Deletes `ux0:data/Bully/BullyOrig/Scripts/Scripts.img` and `Scripts.dir`.
2. Removes the `*BULLY0000` section from the config and deletes the plugin.
3. Leaves your original config on the Vita as `ur0:tai/config.txt.before_bmoverlay`.

Reboot afterwards. You can also remove the mod by hand: delete those two script files, then remove the
`*BULLY0000` section from `ur0:tai/config.txt`.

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
- **vluac:** `tools/vluac.c` is compiled against the Lua 5.0.2 sources, with `tools/num.h` force-included so
  numbers are 32-bit floats like the game's.

## Credits

- The Bully Vita port and its loader: [delon5/bully_vita](https://github.com/delon5/bully_vita) and the
  original port it builds on
- 8x8 font: `font8x8_basic.h` by Daniel Hepper (public domain)
- Lua 5.0 by PUC-Rio (MIT licence)

Bully is a trademark of Rockstar Games. This project is not affiliated with or endorsed by Rockstar Games.
