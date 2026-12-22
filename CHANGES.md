## 1.7

Install `BullyModMenu.vpk` with VitaShell, start it and press Cross. The same steps update an older version. It includes everything from the versions below.

- **Rivals:** a friend you keep hitting until the friendship is gone becomes a rival. Rivals don't answer calls or messages, send taunts now and then, and sometimes pick a fight when you meet. A present that brings the friendship back makes peace. "Rivals pick fights" on the Cliques page switches the fights and taunts off.
- **Cliques** (Friends > Cliques): what the Nerds, Jocks, Townies, Greasers, Preppies and Bullies think of you, from the game's own respect. Outings with their people raise it a little, a new rival lowers it, and a clique that likes you makes its people warm to you quicker. When a clique's opinion moves a step, somebody from it sends a message.
- **Meeting friends around school and town:** friends greet Jimmy when they see him, and that counts for the friendship once a day. Going steady, she always recognises him and never fights him, says hello when they meet, and writes in the morning and at night.
- **Who has time:** friends are in class from 9 to 11:30 and 1 to 3:30 (townies don't go to school), and on most days out with their own friends for a while in the afternoon or evening. The friend page shows it under "Right now". Going steady has no limit of one outing a day.

- **Modern car handling** (Cars: "Handling", Modern or Classic): sedans, the taxi, the limo, the police SUV and the trucks get the weight to turn of a real car and brakes with more of the work at the front, so a flick of the stick or a hard stop no longer spins them round. Classic is the game's own. Shared with the PC version; the plugin puts it in the game's handling table. Not yet tried on a Vita.
- **New fighting style: Rock Lee**, after Naruto Storm Generations. A nine-hit combo with three ways on after the fourth blow, six hits in the air, dash kicks, Leaf Whirlwind, Primary Lotus, and the gates as his super.
- **Captain Falcon and Mario rebuilt after Smash Bros. Melee:** its damage, its jabs, tilts and smash attacks, and their own attacks in a jump and in the air. New moves: Down Smash, Back Air and Up Smash for Falcon, Mario Tornado, Drill Kicks, Back Throw and up airs for Mario.
- **New animations for these three:** Jimmy's own charged kicks, shoulder charge and knockout punch, Gary's punches, and Johnny's roundhouse and axe kick. They land sooner than the moves the other styles use. If the game refuses one, a move that is known to work comes instead.
- **The phone works indoors too:** in the school, the dorm, the hideouts and the shops. Not in missions, classes and minigames, or while you shop or try on clothes, because the game needs the D-pad there. Others still only call you outdoors.
- **Fixed, the game's round clock under the health and power bars:** it came back after loading a save and after every knockout, because the game then forgets that the clock is switched off. The mod checks it all the time now.
- **Fixed:** after a launcher, the next press sometimes ignored the stick and did the plain heavy move.
- **Weapon wheel fixed:** it keeps every weapon Jimmy has had, also the bats and planks the game drops when he takes something else, and hands them back. Cross, or letting go of the right stick over a slot, takes the weapon; Circle, L and R go through the weapons in one slot. Weapons with ammo leave the wheel once they are used up.
- **Difficulty, as in the PC version** (WORLD > Difficulty): Easy, Normal, Hard or Brutal at once, or each part by itself: damage Jimmy takes, damage he deals, smarter enemies, enemy levels, prefects and police.
- **Weather by name** (Sunny, Cloudy, Rain, Fog, Bright sun, Storm, or Bully's own) and **the length of a day** (half, normal, or two, four or eight times as long), both kept, under WORLD.

Tested against a mock of the game only, not yet on a Vita.

## 1.6

Install `BullyModMenu.vpk` with VitaShell, start it and press Cross. The same steps update an older version. It includes everything from the versions below.

- **Enemy levels.** Opponents have a level now: yours, and more or less by the group they belong to. Nerds are weaker, bullies a bit stronger, greasers stronger, police the strongest. It decides how much they can take, how hard they hit and how often they see an attack coming, and it grows with your own level. You see it while you aim at them ("LV 14 GREASER"). "Enemy levels" in the fighting settings: Off, Normal, Hard. Not in missions and not in the fight club.
- **Mokujin practice.** An opponent in the warehouse who fights like somebody else every round: Kazuya, King, Ryu, the boxers and the rest, with the strings and specials of that fighter. D-pad left or right brings the next one. 20 XP for every round you win.
- **Going steady means something now.** Whoever you go steady with is always on your side: full friendship that nothing in the story takes away, never fights you, steps in when somebody attacks you, and has a small present for you once a day. Only you can end it. Story missions keep their own roles.
- **More to do together,** on the new page "Together": stay with me (for as long as you like, also in the car), a day out to three places, a foot race, something to eat, homework (25% more XP for ten minutes), and the fight club as a team.
- **Every partner is good for something:** Zoe for races, Beatrice for homework, Lola for cheaper vehicles, Pinky for bigger presents, Mandy for power in fights, Gord for money, Kirby for harder hits, Cornelius for XP, Vance for cheaper bribes, Trent for a bigger crew.
- **Team-up attack:** with the fighter controls, locked on and your partner near, R and D-pad Down: they stun the opponent, Jimmy does his heavy move, and they kick him away. Every 25 seconds, not in missions.
- **A real phone.** A short press of D-pad Up brings up a handset at the right, and Jimmy can keep walking while he looks at it. Home screen with nine apps and badges, the newest message on it, an inbox with one line per person, conversations with speech bubbles (your own messages too), a page for each friend, and calls on their own screen with subtitles. Four wallpapers. It goes away when somebody hits him. In a car he has to stop steering to use it. The menu's PHONE tab opens the same phone.
- **Faster file access.** The port opened and closed its archives for every file and asked the memory card thousands of times for loose files that don't exist. The plugin keeps the archives open, remembers which folders are empty and reads ahead. An empty file `ux0:data/Bully/no_fastio` turns this off.
- The names under the phone's apps have a dark plate, so they can be read over the sun in the picture.
- **Picture rate:** the game's own limiter holds it at about 28 pictures a second even when it has time to spare. "Picture rate" in the settings: Smoother (the new default) or As the game.
- **Memory reserve:** when the game runs out of memory, the plugin has 12 MB left to help out with, where the game used to crash. An empty file `ux0:data/Bully/no_spare` turns it off.
- **If the game fails to start twice in a row,** fast file access and the memory reserve switch themselves off. Delete `ux0:data/Bully/bmstart.txt` to try them again.
- **Log for tuning:** `ux0:data/Bully/bmperf.txt` gets a line every 30 seconds with picture rate, free memory and file times, and one for every long wait. It stays on the Vita.
- **The Tekken fighters have their own movesets**, rebuilt after Tekken 6: 28 strings with its order of blows, its low kicks and its damage, scaled to Bully. Kazuya 1,2,4,3 and df+1,f+2, Jin 2,1,4 and f+3,3,df+3, Heihachi 1,2,2,1, Paul 1,2,3,1,2 and f+2,3,1, King f+2,2,2 and df+4,3,4, and so on. With the fighter controls, the stick forward or sideways with Square or Triangle starts a string, and the buttons after it choose how it goes on. All of them are in the combo list, can be practised, and can be picked for the auto combo. The movements are still the closest ones Bully has.
- **Fixed, the game's round clock under the health and power bars** (the fix in 1.5.1 did nothing): the game only listens to a script that hides its clocks while they are locked, and the menu unlocked them.
- **Combo practice** keeps what you have learned for every combo of a style, not only the first 22.
- **Tekken fighters hit as in Tekken 6:** the strong moves of Kazuya, Jin, Heihachi, Paul and King have its damage, scaled to Bully, where Tekken 6 has the same move. In the 10-hit combos every blow has its own strength, the kicks that are low there are low here, and Kazuya's last blow goes through a guard.
- The menu is seven scripts now; the installer adds the new one.

The installer brings both the menu and the overlay plugin. On a real Vita the plugin starts and runs, and the first loading screen went from about 47 to 23 seconds in one short test. The memory reserve and the new fighting, practice and partner features were only tested against a mock of the game and in an emulator so far. Please report problems.

## 1.5.1

- **Fixed:** with the modern HUD, the game's own clock could show up under the health and power bars. That is the clock the game brings up when Jimmy should be in class; it is hidden now as well.
- **Fixed:** the strong-move buttons lit up when the move could not be done. Each one now lights only when it would work: Throw and Power move need someone to fight, Super needs its bars (fewer against someone nearly beaten, none with rage), Break only while somebody is hitting Jimmy.
- **Fixed:** the game's prompts for talking to people (Greet, Taunt, Apologize and the rest) were hidden under the strong-move buttons. The buttons move up while a prompt shows.

- **Stuns:** moves that stun in the fighters' own games now leave the opponent dazed and open for a moment instead of a quick stagger: Kazuya's Demon God Fist (2 s), Jin's Suigetsu Strike (1.8 s), Ryu's Focus Attack (2.2 s), and 1.5 s for stun enders, the Stunner, counters, Paul's Demolition Man and the Bully fighters' Big right, Switch hook, Hammer and Dirty knee. A wall hit dazes for 1.2 s. Any other blow that knocks them down or launches them ends the stun. Light hits that crumple still only stagger, and Mario's Cape doesn't stun, as in Smash.
- **Dizzy, for Ryu:** a stun meter as in Street Fighter. About 15 light blows without a long break, fewer with heavy ones, and the opponent is dizzy for 3 s, then can't be made dizzy again for 6 s. The meter drains while they get a rest.
- "Stuns" in the fighting settings turns both off. Not in missions.

Needs both the new menu and the new overlay plugin. Not tested on a real Vita yet.

## 1.5

Install `BullyModMenu.vpk` with VitaShell, start it and press Cross. The same steps update an older version. This release includes everything from 1.4 below.

- **First person:** R and D-pad Down, or the phone's Camera app. The right stick looks, the left stick walks where you look, and every other button does what it always does. Look speed, field of view, inverted look, head movement and hiding Jimmy's body can be set. Off in missions unless you want it.
- **Weapon wheel, as in GTA:** hold D-pad Left, pick a slot with the right stick, Circle for the next weapon in it, let go to take it. A quick tap goes back to the weapon before. Not while locked on.
- **Modern HUD, replacing the game's completely** outside missions: map, clock, money, weapon and ammo, trouble and health. Slim health and power bars, stars for trouble, money, a card with the next turn on the way to the waypoint, round corners and north on the map, and the four strong moves with the substitutions left. Needs the new overlay plugin (`overlay/hud.h`); with an older one, and in missions, the game's own HUD stays. "HUD" in the menu: Modern or Classic.
- **Substitution:** R right after a blow lands, and Jimmy changes places with whoever hit him, unhurt. Four of them; one comes back every seven seconds. Not in missions.
- **Charge power:** hold R and D-pad Up. There is no guard meanwhile.
- **Knockback:** heavy blows send people sliding. Into a wall it hurts again and leaves them dazed.
- **Three ways to end a combo:** the third light attack with the stick forward, back or sideways.
- **"Weighty" driving setup:** softer grip and slower steering, so cars lean into slides. "JIMMY VS" before a fight in the club.
- **Tekken fighters:** a 10-hit combo of his own for each, and attacks out of a dash. New: Paul Phoenix and King.
- **Only for Captain Falcon:** up airs while they are in the air, a knee that has to be in time, down throw, stomp and neutral air as launchers, and a longer dash.
- **Only for Kazuya:** an unblockable, electrics one after another in the air, and the wave dash.
- **Attacks change with the stick** in every style, and Jimmy can hit a second enemy without letting go of the first.
- **Rage:** with a quarter of his health left he hits harder, and one super is free.
- **Smarter enemies:** they dodge what you repeat, hit back, and every clique fights its own way. Off, Normal or Hard.

Tested against a mock of the game and with the overlay plugin running on the game's own library in an emulator, not yet on a real Vita. Please report problems.

## 1.4

Released together with 1.5.

- **Fighter controls** (were "Advanced targeting"): guard and parry with R, throws, dashes and sidesteps, a power meter with power moves, a super and a breaker, health bars and K.O.
- **Fight camera** from the side: in the fight club, always, or off.
- **Locking on** by itself when Jimmy hits back. It now prefers whoever is closest, also behind him.
- **Fixed:** while locked on, Jimmy could jump again in the air, higher and higher.
- **The phone has more apps:** contacts and crew, jobs, garage, map, camera and Jimmy's progress moved there. The first tab of the menu opens them too.
- **Phone:** a short press of D-pad Up opens it outdoors. Messages that are kept, contacts you can call, jobs, garage, map and camera. Friends, the courier office and the fight club call you while you walk around.
- **Replay missions:** play every mission you finished again. Save your game first.
- **Street races:** seven courses against the clock, with bronze, silver and gold for cars and for bikes. There are no opponents: you race the time.
- **Drift scoring:** points whenever a car goes sideways, up to five times as much for long drifts, and a 60-second drift run. A crash loses the points.
- **Make your own style:** choose three taps, a heavy move and six specials from 17 moves. It is in the list of styles as "My style".
- **Make your own combo:** up to eight steps, for any style. It can be the one-button combo, and be practised.
- **Going steady** with a friend, as in the PC version: 10% more XP and more invitations.
- **Photo mode:** a camera that flies around Jimmy, with zoom, time of day and weather.
- **Map pins:** eight places of your own, to travel to or to show on the map. They are kept when the game is closed, and replace the one saved spot.

Tested against a mock of the game only, not yet on a real Vita. Medal times and drift goals are estimates.

## 1.3

Install `BullyModMenu.vpk` with VitaShell, start it and press Cross. The same steps update an older version.

- **New menu:** tabs, switches, an explanation for every entry, and a proper font. L and R change the tab, Left and Right change a setting.
- **Settings are kept** when the game is closed.
- **Lock-on like in a hack and slash game:** tap L to stay locked on to an opponent and tap again to let go, or hold it for as long as you want. "Lock-on button" in the menu chooses between Tap or hold, Hold and Press. The lock reaches 25 metres. Flick the right stick, or click it, to go to the next one.
- **Dash attacks:** locked on, an attack from up to 7 metres away makes Jimmy rush at the opponent first.
- **New fighting style: Mario,** with the damage of his moves in Smash Bros. Ultimate: Fireball, Super Jump Punch, Cape, and smash attacks on the right stick.
- **Advanced targeting:** light, heavy and special attacks on their own buttons, a fighting jump with air attacks, and right stick flicks.
- **One-button combo:** one press of Square does a whole combo, and you choose which one.
- **Reverse grabs:** X at the right moment puts prefects, police and teachers on the ground instead of getting you busted.
- **Combo practice** for every style, with the combos you have learned.
- **Levels, perks, daily challenges and statistics.**
- **Friends, courier job and fight club.**
- **Your own vehicles:** they stay where you leave them. Friends and your crew ride along.
- **Dorm rooms** downstairs in the boys' dorm are open.
- **Fixed:** a crash when somebody disappeared in the middle of a fight, just as a blow was about to land.

Played on a real Vita. Please report problems.

## 1.2

Install `BullyModMenu.vpk` with VitaShell, start it and press Cross. The same steps update an older version.

- **New fighting style: Mishima (Kazuya).** Wind God Fist, the electric version, juggles, sweeps and more, with the stick and Square. The list is in the README.
- **Combo system** for every style: launchers, air combos, finishers, stunners and counters, with a hit count.
- **Four more fighting styles:** Jin Kazama, Heihachi Mishima, Ryu and Captain Falcon.
- **Auto combo** (Off / Tap / Full): every tap picks the best next move, or one tap does the whole combo.
- **Combo guide:** every combo of your style, what to press and what it does.
- **X against grabs:** dodges a grab, or breaks you free in the first moment of one. Prefects and police hold on.
- **No more of Jimmy's own punches and kicks in between** while a style is on, also when nobody is in reach. His grabs stay.
- **Combos work while locked on:** Jimmy steps in when the opponent is just out of reach, and a move the game pushes aside is tried again.
- **X to dodge:** with auto defence off, press X just as a punch or kick comes. On by default.
- **Fighting styles:** Jimmy now fights as a Brawler from the start. Also: Boxer, Greaser, Bully, Jock, Dropout, Gary, or his
  original moves. Tap Square for a combo, hold it for a heavy move. Change the style in the menu or at the closet in the dorm
  or a hideout. Works in missions too. This replaces the optional Brawling Style build.
- **Cars:** Jimmy brakes and switches the engine off before getting out. "Drive nearest vehicle" no longer puts him on top
  of a driver. New: car power (x1 to x3) and unstick car.
- **Faster and simpler:** the menu, the route search and the map drawing cost much less time. The minimap now only shows with a
  waypoint; map, clock and money can be switched on for good in the menu.
- **Fixed, hopefully:** a crash while moving through town, when the game ran out of room for the places where people stand and sit.
- **Mission circles are back.** The rings on the ground for missions, shops and beds were invisible with version 1.01 of the port.
- **Bribes and crew:** hold D-pad Up to pay off prefects and police, or to recruit up to three students who fight for you.
- **Smarter people:** prefects and police share where you were last seen and fight better (Off / Smart / Hard). Gang members help each other.
- **Auto defence** cheat: dodge or parry punches and kicks by itself.
- **Tuning and paint** for whatever you drive, a **speedometer**, crash damage, people who fall when hit, and realistic car weight.
- **Give all weapons** includes the skateboard and rubber band ball, and says what was really added.

Played on a real Vita. Please report problems.

## 1.1

Install `BullyModMenu.vpk` with VitaShell, start it and press Cross. No PC needed.

- **One-button installer** on the Vita itself, with update and removal. It backs up your saves first.
- **Minimap with the real town map**, clock and money, and waypoints with a route along the streets.
- **Car stealing:** pull the driver out with Triangle. People who are fighting you can do the same to you.
- **Fixed:** getting out of a car no longer drops Jimmy from above it.
- For PC installs: support for the Brawling Style mod from your own download.

The new parts were tested in an emulated setup with the game's own files, not yet for long on a real Vita. Please report problems.
