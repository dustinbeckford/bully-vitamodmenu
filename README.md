# Bully Vita Mod Menu

An in-game mod menu for the PS Vita port of **Bully: Anniversary Edition**: fast travel, weapons, cars, cheats,
unlocks, fighting styles, a money multiplier, time and weather, plus a minimap with the real town map, waypoints with directions
on the map, and car stealing. Hold **D-pad Down** in free roam to open it.

The menu is a game script added to the port's script archive. A small taiHEN plugin draws it on screen, because
the port never draws text that scripts print.

> This repository contains no game files. The installer builds what it needs from your own copy of the game.

## What's in the menu

| Tab | Contents |
|---|---|
| Phone | Opens the phone at one of its apps: messages, **contacts and crew**, **jobs** (courier, fight club, races and drifting, mission replay), **garage**, **map** (fast travel, waypoints, pins, street map), **camera**, **Jimmy** (perks, daily challenges, statistics), options |
| Cars | Spawn any car, tuning and paint, drive the nearest one, car power, friends ride along, Triangle enters any car, crash damage, speedometer |
| Fight | Fighting style, **fighter controls**, **fight camera**, **lock-on**, **one-button combo** and which combo it does, combo list, **combo practice**, **your own style and combo**, reversing grabs, dodge, auto defence |
| Jimmy | Weapons, unlocks and clothes, money multiplier |
| World | Difficulty, how smart prefects, police and students are, dorm rooms open, time of day, weather, length of a day |
| Cheats | Unlimited health, never wanted, unlimited ammo, 1-hit KO, super jump, infinite sprint, refill health, clear trouble |
| Settings | Colour of the menu, what is shown on the screen |

Every entry is explained next to the list. Settings and progress are kept on the memory card (`ux0:data/Bully/bmsave.bin`), also when the
game is closed. They are the same for all saves.

**Controls:** hold D-pad Down to open. Up/Down move, Cross selects, Circle goes back, Left/Right change a setting or jump through long lists, L/R go to the next tab.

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
weapons) stays as it was. Change the style in the menu's Fight tab, or at the closet in the dorm or a
hideout: hold D-pad Down there and the page opens directly. Styles work in missions too ("Styles in missions too" switches that off),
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

**Jin Kazama, Heihachi Mishima, Ryu and Captain Falcon** use the same inputs. Jin and Heihachi are modelled on Tekken 8, Ryu on Smash Bros. Ultimate, Captain Falcon on Smash Bros. Melee.
As with Kazuya, the movements are the closest ones Bully's own fighters have.

| Input | Jin Kazama | Heihachi Mishima | Ryu | Captain Falcon |
|---|---|---|---|---|
| Hold Square | Suigetsu Strike | Demon Breath | Focus Attack | Falcon Punch |
| Flick, then Square | Wind Hook Fist | Wind God Fist | Hadouken | Raptor Boost |
| Flick and Square together | Electric Wind Hook Fist | Electric Wind God Fist | Shakunetsu Hadouken | Raptor Boost |
| Flick, then hold | Thrusting Uppercut | Thunder God Fist | Shoryuken | Falcon Kick |
| Stick back + Square | Right Sweep | Eishomon | Low kick | Down Tilt: launches them |
| Stick back + hold | Crouching Uppercut | Ascension Upper | Heavy hook | Falcon Dive |
| Stick up + hold | Left Axe Kick | Left Splits Kick | Joudan Sokutou Geri | Up Smash |
| Stick sideways + hold | Spinning Sidekick | Otoko Geri | Tatsumaki Senpukyaku | Forward Smash |

The Hadouken hits from up to eleven metres.

**Mario** is modelled on Smash Bros. Melee too. With the fighter controls he has his tilts, up airs and a meteor punch in the air as well:

| Move | Input | With advanced targeting |
|---|---|---|
| Fireball, up to eleven metres | Flick, then Square | Circle |
| Super Jump Punch: can't be hurt at the start | Flick, then hold | Up + Circle |
| Cape: stuns | Stick sideways + hold | Sideways + Circle |
| Forward Smash | Hold Square | Triangle, or right stick left/right |
| Up Smash | Stick back + hold | Right stick up |
| Down Smash | Stick up + hold | Right stick down |
| Mario Tornado: launches them | | Back + Circle |
| Down Tilt | Stick back + Square | Back + Square |

**Rock Lee** is modelled on the young Lee of Naruto Storm Generations: the order of his punches and kicks, what each blow does, and the three ways his
combo goes on. The movements are Bully's own here too, so the nunchaku are only fists.

| Move | With the fighter controls |
|---|---|
| Strong Fist, nine hits | Square x9 |
| After the fourth hit: launcher | Triangle, or stick up + Square, then Square x3 |
| After the fourth hit: guard breaker | Stick down + Square, then Square x2 |
| After the fourth hit: nunchaku rush, launches them | Stick sideways + Square, then Square x11 |
| In the air: up to five hits, then down | Square, Triangle ends it |
| Dash kicks | Dash, then Square x4 |
| Leaf Whirlwind, two kicks | Circle |
| Primary Lotus: up, and down again | Up + Circle |
| Rising kick: launches them | Back + Circle |
| The gates, ten hits | R + Triangle with full power |

Without the fighter controls: tap for the nine hits, hold the fifth for the launcher, flick and tap for Leaf Whirlwind, flick and hold for Primary Lotus.

Jimmy steps in when a locked-on opponent is just out of reach.

**One-button combo:** "One press" does a whole combo with a single press of Square, "Tap" makes every press the best next hit. "Which combo" chooses the combo;
"Best" picks the one that suits the moment.

**Lock-on:** tap **L** and Jimmy stays on that opponent, up to 25 metres away, until you tap it again. Or hold it, and he lets go when you do. "Lock-on button" in the Fight tab can limit it to
one of the two. With a weapon in his hands L has to be held. More than 10 metres away from a tapped target the buttons are the normal ones, so Jimmy can sprint. A flick of the **right stick** goes to the next one on that side. When somebody goes
down, it moves on by itself.

**Dash attacks:** locked on, an attack from up to 7 metres away makes Jimmy rush at that opponent first. A wall or fence stops him.

**Locking on by itself:** hit somebody who is after Jimmy and he stays on them, without L. It lets go when the fight is over or you walk away, and a tap of L stops it. "Lock on by itself" can be set to "Always" or "Off".

**Fighter controls** (D-pad left or right while locked on switches them on and off):

| Button | Move |
|---|---|
| Square | Light attacks |
| Triangle | Heavy attacks, launcher, finisher |
| Circle, with a direction | Specials of the style |
| X | Jump: Square or Triangle in the air attack |
| Right stick flick | More specials. Left and right change the opponent when nobody is close |
| Hold R | Guard: blows hardly hurt. Grabs go through it |
| R just before a blow lands | Parry: they stumble, and the next hit is a counter |
| R + Square | Throw, goes through a guard |
| R + Circle, with a direction | Power move: that special, much harder (one bar) |
| R + Triangle | Super: a whole combo (three bars, or one when they have a fifth of their health left) |
| R + X, while being hit | Breaker (one bar) |
| Stick forward twice | Dash in |
| Stick back twice, or sideways twice | Dodge back, sidestep |

| Stick + Square | Side hook, sweep (back), lunge (forward, from farther away), at the start of a combo |
| Stick + Triangle | Front kick, side kick, uppercut (back) |
| Forward twice, then Square or Triangle | Running punch, running knee |
| Attack with the stick at a second enemy | Hits him, the lock stays |

**Tekken fighters** (Kazuya, Jin, Heihachi, Paul Phoenix, King):

| Input | Move |
|---|---|
| Forward twice, Triangle, then any button nine times | 10-hit combo |
| Forward twice, Square | Wind God Fist, Deathfist or Giant Swing |
| Forward twice, Circle | Spinning Demon, Falling Leaf and so on |
| Flick forward and Circle at once (Kazuya, Jin, Heihachi) | Electric |
| Stick forward or sideways + Square or Triangle | Starts one of his own strings from Tekken 6; the combo list shows how each goes on |

Every one of them has the 10-hit combo and the moves of his own game. **Only Kazuya** has these:

| Input | Move |
|---|---|
| Back + Triangle | Unblockable: slow, no guard stops it and nobody dodges it |
| The electric again, in time, while they are in the air | Electric loop: up to three more |
| Forward twice, again and again | Wave dash: his dashes follow each other at once |

**Captain Falcon** juggles, and only he can:

| Input | Move |
|---|---|
| Side + Circle, X then Square, X then Triangle, or R + Square | Raptor Boost, neutral air, stomp, down throw: each one throws them into the air |
| Square, while they are in the air | Up air, up to four |
| Triangle, right after a hit | Knee Smash, ends the combo. Too late it is a weak knee |
| Up + Circle, while they are in the air | Falcon Dive, ends it as well |
| Forward twice | The longest dash. Then Square Dash Attack, Triangle Falcon Kick, Circle Raptor Boost |
| X, then Triangle with the stick forward or back | Knee Smash or Back Air |
| Right stick | Smash attacks |

With a quarter of his health left Jimmy is in **rage**: he hits harder, and one super is free.

**For every fighter:** R right after a blow lands is a substitution (Jimmy changes places with them; four, one back every seven seconds). R + D-pad Up charges power.
The third Square with the stick ends the combo forward (sends them flying), back (launches) or sideways (stuns). Heavy blows push people into walls ("Knockback").

**Weapon wheel** (hold D-pad Left): right stick picks a slot, Circle, L or R the other weapons in it; Cross, letting go of the right stick or letting go of D-pad Left takes it; a tap goes back to the weapon before. It keeps the bats and other melee weapons the game drops.
Needs the new plugin to be drawn; with the old one the bottom line names the choice.

**First person** (R + D-pad Down, or the phone's Camera app): the right stick looks, the left stick walks where you look, every other button is as usual. It follows whoever
Jimmy is locked on to, looks at the road while driving (hold the right stick to look around), and hands over to the game while he aims a slingshot or the like. `menu/fpv.lua` is
the same file as on the PC; `test/fpv.lua` tests it.

**Smarter enemies** (Off, Normal, Hard): they dodge an attack you keep opening with, hit back, and every clique has its own attacks. Not in missions.

**Enemy levels** (Off, Normal, Hard): everybody has a level, yours and more or less by the group: nerds weaker, bullies a bit stronger, greasers stronger. It decides how much they take, how hard they hit and how often they dodge. You see it while you aim at them. Not in missions (`menu/level.lua`).

The power meter fills with hits, parries, and the hits Jimmy takes. Both fighters' health is at the top of the screen. The **fight camera** shows the fight from the side: never,
in the fight club, or always. With it, forward on the stick is towards the opponent on the screen.

**Combo practice:** in an empty warehouse, with somebody who can take anything. D-pad left and right choose the combo, up shows it, hold down for the menu.

**Mokujin practice:** an opponent who fights back like another fighter every round, with that one's strings and specials. D-pad left and right bring the next one.

**X to dodge:** with auto defence off, press X just as a punch or kick comes. It also dodges grabs. If you are already held, X in the first moment breaks you free. With "Reverse grabs of adults" on, prefects, police and teachers end up on the ground instead.

**People and crew:**
- **Bribes:** hold **D-pad Up** next to a prefect or police officer while you are in trouble, or use the menu. The price rises with the trouble and with every bribe. They may refuse, which makes it worse. Once paid, they overlook small things for 45 seconds.
- **Your own crew:** hold **D-pad Up** next to a student to recruit them, up to three at a time. Friends join for free, others want money, and those who can't stand you refuse. They follow you and fight whoever you fight. They go home when a mission starts. They and friends take the free seats of your car.
- **Phone:** press **D-pad Up** briefly, outdoors or indoors. A handset comes up at the right, and Jimmy can walk on while you look at it (not in a car). The D-pad moves, Cross opens, Circle goes back or puts it away; it also goes away when somebody hits him. Apps: messages, contacts, map, jobs, garage, fighting, camera, Jimmy and settings (calls, wallpaper). When it rings, D-pad Up answers and D-pad Down ignores; the same buttons say yes and no. Calls come now and then, often or never, and "Ring me now" in its settings brings one at once. Others only call while you are outdoors. It is off in missions, classes and minigames, while you shop or change clothes, and while you hold L or R. With an older overlay plugin it looks like the menu.
- **Going steady:** ten of the friends can be asked, as in the PC version, once the friendship is at 70%. It brings 10% more XP and more invitations, and from then on they are always on your side: full friendship whatever the story does, and they step in when somebody attacks you (story missions keep their own roles). The page "Together" has things for the two of you: stay with me, a day out, a race, something to eat, homework, the fight club as a team. One person at a time.
- **Friends:** write to people, bring presents, hang out somewhere, or ask for help in a fight. The better they know you, the more they do for you.
- **Fight club:** ten ranks, survival and bets in the warehouse at the docks. Fists only, and nobody gets expelled.
- **Smarter prefects and police** (Off / Smart / Hard): they see a bit further, block and dodge more, and tell each other where you were last seen. They are not told where you go next, so hiding and turning corners still works.
- **Smarter students:** gang members help their own and defend themselves better. Some run when badly beaten.

**Auto defence** (Off / Dodge / Parry / Both): Jimmy steps out of the way of punches and kicks, or breaks the attack and hits back. It is off in lessons, boxing and wrestling.

**Driving:**
- **Tuning and paint:** top speed, engine, grip, brakes and steering, with Street, Sport, Race, Drift and Weighty setups, and 11 colours. It changes the game's own handling of the kind of vehicle you are driving, and puts it back when you get out.
- **Speedometer** in km/h or mph, with the state of the vehicle.
- **Collisions:** crashes hurt Jimmy (never fatally), and people hit by the car fall over. Sedans and the police SUV get a realistic weight, so bikes and small things no longer stop them.

**Races and drifting** (phone, Jobs):
- **Races:** choose a course, drive to its start, and the time runs from there. The map shows the way from gate to gate. Cars and bikes have records and medals of their own, and every medal pays once. There are no opponents.
- **Drift points:** the more sideways and the faster, the more points. Keep it going for a higher factor (up to x5). Going straight for a moment banks the points, a crash loses them. The Drift setup under Tuning helps.
- **Drift run:** as many points as you can in 60 seconds.

**Your own style and combo** (Fight tab): choose what every tap, hold and stick move does, then pick "My style". A combo of your own has up to eight
steps and works with every style; steps a style doesn't have are left out, and after a launcher the next three hits land in the air.

**Replay missions** (phone, Jobs): the mission runs for real in the game you are playing, with the Jimmy you have now. Save first, in a slot you can go back to.

**Photo mode** (phone, Camera): sticks move and look, Triangle and X go up and down, L and R zoom, D-pad changes time and weather, Square hides the help,
Circle leaves. PS button and START take the picture. The time and weather go back to normal afterwards.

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

- **Script:** the files in `menu/` are compiled
  for the game's Lua 5.0 with `tools/vluac.exe` (floats as numbers, like the game). `tools/build.py` then
  modifies the archive:
  - It renames the original `SLvesEff` script, which the game's main script imports once at startup, to
    `SLvesOrg`.
  - It puts a boot script under the old name. The boot script runs the original and then launches the menu.
  - Nothing else in the archive changes. The port loads loose files in `BullyOrig/Scripts` before `patch.obb`.
- **Drawing:** the port never draws text that scripts print. So the menu sends short commands with `TextPrintString("BM@...", 0.1, 0)`, and
  `overlay/main.c`, a taiHEN user plugin for BULLY0000, catches them on their way through the library's `strncpy` pointer. It draws the menu,
  messages and fight display (`overlay/ui.h`) in its hook of `sceDisplaySetFrameBuf`. `libBully.so` is loaded at `0x98000000`; the plugin
  checks the address first, so a different game build just shows nothing.
- **Settings:** the same way back. `string.format("BM?k", place)` goes through the library's `sprintf` pointer, where the plugin answers with a
  number it has kept. `BM@K place number` keeps one.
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
- **Races, drifting, own style:** `menu/race.lua` and `menu/maker.lua`, the same files as in the PC version. `menu/extra.lua` connects them, and holds
  replay, pins and photo mode. The numbers the plugin keeps are listed at the top of `menu/more.lua` and `menu/extra.lua`.
- **Speed:** `overlay/io.h` keeps the archives open, answers for loose files that don't exist without asking the card, reads ahead for small reads, and keeps 12 MB for when the game runs out of memory. Empty files `no_fastio` and `no_spare` in `ux0:data/Bully` turn the two parts off, for finding the cause of a problem. `bmperf.txt` there has a line of numbers every 30 seconds; `bmperf_old.txt` is the one of the session before.
- **Script size:** each compiled script must stay under 100,000 bytes (`tools/build.py` checks), so there are six (the list is in that file); the game is reported to
  crash at the start with scripts over 112 KB.
- **The game's Lua is cut down:** `string` has only `find` (a plain substring search) and `format` (numbers
  only). There's no `sub`, `len`, `gsub` or `upper`, so the menu builds every line with `..` alone.
- **Unlocks:** the hobo's moves are the hidden missions `1_06_01` to `1_06_17` (see `Config/cht_move.txt` in the
  game data). The gym moves are `C_Wrestling_1` to `C_Wrestling_5`. Both are unlocked with
  `MissionForceCompleted`. The rubber band ball is weapon 325, the reward the game gives for all 75 rubber bands.

## Building from source

`release/bmoverlay.suprx` belongs to the scripts in `menu/`. After changing `overlay/`, run `overlay/build.sh`, put the result in `release/`, then run `installer/build.sh`.
The scripts ask the plugin what it can do: `string.format("BM?h", 0)` gives "2" when it has the HUD, `"BM?p"` gives "1" when it can draw the phone.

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
- Font of the menu: Barlow by Jeremy Tribby (SIL Open Font License, `overlay/Barlow-OFL.txt`), made into pictures by `tools/gen_font.py`
- 8x8 font of the installer: `font8x8_basic.h` by Daniel Hepper (public domain)
- Lua 5.0 by PUC-Rio (MIT licence)

Bully is a trademark of Rockstar Games. This project is not affiliated with or endorsed by Rockstar Games.
