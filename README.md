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
| People and crew | Recruit a student, send the crew at your target or home, bribe a prefect or police officer, how smart they are |
| Vehicles | **Tuning and paint**, speedometer (km/h, mph, off), crash damage, spawn any car, drive the nearest one, **Triangle enters any car** (on/off), getting dragged out (on/off), car power (x1 to x3), unstick car |
| Cheats | Unlimited health, never wanted, unlimited ammo, 1-hit KO, super jump, auto defence, refill health, clear trouble |
| Unlocks and money | Money multiplier (x1 to x10), give $100 / $1000, hobo fighting moves, gym wrestling moves, rubber band ball, skateboard, Pumpkin Head, Edna mask, Gnome and Grotto Master outfits, colour camera, infinite sprint, all weapons, all clothes, collectibles on the map |
| Fighting style | Brawler (from the start), Boxer, Greaser, Bully, Jock, Dropout, Gary, Mishima (Kazuya), Jin Kazama, Heihachi Mishima, Ryu, Captain Falcon, or Jimmy's original moves; combo system, auto combo and combo guide |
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
heavy move. Every style also has an attack for someone on the ground. Everything else (grabbing,
weapons) stays as it was. Change the style on the menu's Fighting style page, or at the closet in the dorm or a
hideout: hold D-pad Down there and the page opens directly. Styles work in missions too ("In missions too" switches that off),
except in the first fights of the game, the hobo's lessons, boxing matches and the wrestling class, which need Jimmy's own moves.
The moves belong to the game's own fighters.

**Combo system:** works with every fighting style except Jimmy's original moves. Tap = tap Square, hold = hold Square.

| Input | Result |
|---|---|
| Tap, tap, tap | The style's own combo |
| Hold | Heavy move |
| Tap, hold | Launcher, then up to three hits in the air |
| Tap, tap, hold | Finisher that knocks them away |
| Tap, tap, tap, hold | Stunner: they stand dazed and you can start again |
| Attack right after dodging with X | Counter that stuns |

- A hit that lands lets the next one start at once. A miss has to finish first.
- Two presses are remembered, so quick tapping doesn't lose moves.
- Finishers get stronger the longer the combo is.
- When your opponent goes down, the combo carries on with the next person attacking you.
- Getting hit, or 2.2 seconds without landing one, ends the combo.
- In missions nobody is launched, knocked away or stunned by these moves.

The page **Combos, guide, auto combo** under Fighting style lists every combo of your style. Open one to see each hit, and
let Jimmy show it on whoever you are locked on to. **Auto combo** has three settings: Off, Tap (every tap is the best next hit) and
Full (one tap does it all).

**Mishima (Kazuya)** has more moves. They use the left stick, with inputs, strength and the electric's rules modelled on his
moveset in Smash Bros. Ultimate. The movements are the closest ones Bully's own fighters have.

| Input | Move |
|---|---|
| Square, Square, Square | Flash punch combo |
| Flick the stick up or sideways, then Square | Wind God Fist: launches them |
| Flick and Square in the same instant | Electric Wind God Fist: stronger, goes through a guard, Jimmy can't be hurt until it lands |
| Square while they are in the air | Up to three more hits |
| Flick, then hold Square | Spinning Demon: sweep, then a hook |
| Stick back + Square | Sweep |
| Stick back + hold Square | Tombstone Crusher: launches them |
| Hold Square | Demon God Fist: stuns them |
| Stick up + hold Square | Splits kick |
| Stick sideways + hold Square | Flash Tornado kick |

Extra damage below 30% health (rage). In missions nobody is launched or tripped, because some of them wait for certain hits.

**Jin Kazama, Heihachi Mishima, Ryu and Captain Falcon** use the same inputs. Jin and Heihachi are modelled on Tekken 8, Ryu and Captain Falcon on Smash Bros. Ultimate.
As with Kazuya, the movements are the closest ones Bully's own fighters have.

| Input | Jin Kazama | Heihachi Mishima | Ryu | Captain Falcon |
|---|---|---|---|---|
| Hold Square | Suigetsu Strike | Demon Breath | Focus Attack | Falcon Punch |
| Flick, then Square | Wind Hook Fist | Wind God Fist | Hadouken | Raptor Boost |
| Flick and Square together | Electric Wind Hook Fist | Electric Wind God Fist | Shakunetsu Hadouken | Raptor Boost |
| Flick, then hold | Thrusting Uppercut | Thunder God Fist | Shoryuken | Falcon Kick |
| Stick back + Square | Right Sweep | Eishomon | Low kick | Low kick |
| Stick back + hold | Crouching Uppercut | Ascension Upper | Heavy hook | Falcon Dive |
| Stick up + hold | Left Axe Kick | Left Splits Kick | Joudan Sokutou Geri | Knee Smash |
| Stick sideways + hold | Spinning Sidekick | Otoko Geri | Tatsumaki Senpukyaku | Roundhouse |

The Hadouken hits from up to eleven metres.

Jimmy steps in when a locked-on opponent is just out of reach.

**X to dodge:** with auto defence off, press X just as a punch or kick comes. It also dodges grabs. If you are already held, X in the first moment breaks you free, except from prefects and police.

**People and crew:**
- **Bribes:** hold **D-pad Up** next to a prefect or police officer while you are in trouble, or use the menu. The price rises with the trouble and with every bribe. They may refuse, which makes it worse. Once paid, they overlook small things for 45 seconds.
- **Your own crew:** hold **D-pad Up** next to a student to recruit them, up to three at a time. Friends join for free, others want money, and those who can't stand you refuse. They follow you and fight whoever you fight. They go home when a mission starts.
- **Smarter prefects and police** (Off / Smart / Hard): they see a bit further, block and dodge more, and tell each other where you were last seen. They are not told where you go next, so hiding and turning corners still works.
- **Smarter students:** gang members help their own and defend themselves better. Some run when badly beaten.

**Auto defence** (Off / Dodge / Parry / Both): Jimmy steps out of the way of punches and kicks, or breaks the attack and hits back. It is off in lessons, boxing and wrestling.

**Driving:**
- **Tuning and paint:** top speed, engine, grip, brakes and steering, with Street, Sport, Race and Drift setups, and 11 colours. It changes the game's own handling of the kind of vehicle you are driving, and puts it back when you get out.
- **Speedometer** in km/h or mph, with the state of the vehicle.
- **Collisions:** crashes hurt Jimmy (never fatally), and people hit by the car fall over. Sedans and the police SUV get a realistic weight, so bikes and small things no longer stop them.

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

**Mission circles missing?** Version 1.01 of the port draws the rings on the ground for missions, shops and beds without any
opacity. The overlay plugin corrects that when the game starts; nothing needs to be switched on.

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

- **Script:** `menu/menu.lua`, and a second script made of `menu/data.lua` (fast-travel spots, clothing names) and `menu/street.lua`, are compiled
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
- **Mission circles:** the shader of the rings uses `mod(position - time, 0.2)`. Newer versions of the port compile shaders on the
  Vita with `mod` replaced by `fmod`, which gives negative numbers here, so the rings become invisible seconds after the start. The
  plugin sits in front of the game's `glShaderSource` and writes `mod(a, b)` out as `((b)*fract((a)/(b)))`.
- **People, crew, tuning:** `menu/street.lua`, the same file as in the PC version. Tuning goes to the plugin (`BM@H`), which changes
  the game's handling table in memory (`overlay/tune.h`) and keeps the original numbers.
- **Map:** scripts cannot draw, so the menu sends short commands through the same text call: `BM@P` position, `BM@G`
  waypoint, `BM@L` landmarks, `BM@T` clock and money, and so on. The plugin catches them before they reach a text slot,
  turns the map with the camera and finds the route over the game's own street grid (`overlay/map.h`).
- **Getting out of a car:** the game's `PedWarpOutOfCar` only lets go of Jimmy inside the car's body, and the physics
  then push him through the roof. The menu puts him beside the door in the same frame.
- **Fighting styles:** a style is a list of action nodes in `menu/combat.lua` (`COMBAT.STYLES`, the same file as in the PC mod), played with `PedSetActionNode`
  when Square is let go next to a target. Its animation groups are loaded when it is chosen. The closet is found by the
  point `CM_Corona`, which the game loads with the dorm and each hideout.
- **Script size:** each compiled script must stay under 100,000 bytes (`tools/build.py` checks), so there are three: `BModMenu`, `BModStr` and `BModFgt`; the game is reported to
  crash at the start with scripts over 112 KB.
- **The game's Lua is cut down:** `string` has only `find` (a plain substring search) and `format` (numbers
  only). There's no `sub`, `len`, `gsub` or `upper`, so the menu builds every line with `..` alone.
- **Unlocks:** the hobo's moves are the hidden missions `1_06_01` to `1_06_17` (see `Config/cht_move.txt` in the
  game data). The gym moves are `C_Wrestling_1` to `C_Wrestling_5`. Both are unlocked with
  `MissionForceCompleted`. The rubber band ball is weapon 325, the reward the game gives for all 75 rubber bands.

## Building from source

- **Menu:** `python tools/build.py`. To test it without a Vita, run `tools/vluac.exe -r test/test.lua` and `test/street.lua` from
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
