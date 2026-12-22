-- BULLY MODERN - fighting styles: the moves and how they are done. The same file runs on the PC and on the PS Vita
-- (Lua 5.0, no text functions). Nothing in here waits; what differs between the two comes in through COMBAT.start(env):
-- me() can() attack() onGround(p) normal() notify(s) missions() = true while the game's own mission runs.
-- Advanced targeting: see there for what it needs. named() = true names its buttons in the guide.
-- Optional: flow() = true switches the combo system on, comboEnd(hits, damage) hears about every finished combo,
-- dash() = from how far away (metres) an attack on the one he is locked on to makes Jimmy rush at him, nil = not at all,
-- landed(id) about every blow, auto() = "Off", "Tap" or "Full" for the auto combo, partner() = somebody to hit without locking on.
-- Tap attack for a combo, hold it for a heavy move. The game's own punch winds up while the button is held, so the
-- new move starts when it is let go (or has been held long enough).
COMBAT = {}
-- Fighting styles, made of the game's own fighters' moves (nothing from another mod). "Brawler" is what Jimmy starts with.
-- groups: the animations to load. Moves are {action tree, node, ms until the next move may follow}; nodes are below
-- Offense/ unless the fourth value is "/". light = one per tap, the last of them ends the combo; heavy = hold the button;
-- ground = target is lying down; reach = how close (metres) the taps have to be to hit: Jimmy steps in first.
-- special = moves that need the stick as well, see COMBAT.update; a fifth value there is the ms until the blow lands.
-- Most fighter moves wait for an "ActionRequest" that only computer-controlled fighters get, and never start for Jimmy.
-- All moves here were played, timed and seen to hit someone (standing moves) in the PC game; the Vita has the same fighter files.
COMBAT.STYLES = {
	{name = "Brawler", groups = {"G_Striker", "Russell"},
		light = {{"G_Melee_A", "Short/Strikes/LightAttacks/RightHook", 510}, {"BOSS_Russell", "Short/Strikes/LightAttacks/OverHand", 510},
			{"G_Ranged_A", "Medium/Strikes/HeavyAttacks/HeavyKnee", 1000}},
		heavy = {"G_Striker_A", "Medium/Strikes/HeavyAttack/KickThrust", 1100}, ground = {"G_Striker_A", "GroundAttack/GroundPunch", 1150}},
	{name = "Boxer (Derby)", groups = {"Boxing"}, reach = 1.2,
		light = {{"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/LeftCharge", 450, "/"}, {"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/RightCharge", 460, "/"},
			{"BoxingPlayer", "Attacks/BoxingAttacks/LightAttacks/Right2/Release/Unblockable/Heavy1", 760, "/"}},
		heavy = {"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/BackCharge", 860, "/"},
		ground = {"Nemesis", "GroundAttacks/GroundAttacks/LightAttacks/GroundStomp", 880}},
	{name = "Greaser (Johnny)", groups = {"G_Striker"},
		light = {{"G_Melee_A", "Short/Strikes/LightAttacks/RightHook", 510}, {"G_Melee_A", "Short/Strikes/HeavyAttacks/MidKick", 720},
			{"G_Striker_A", "Medium/Strikes/HeavyAttack/KickThrust", 1100}},
		heavy = {"G_Ranged_A", "Medium/Strikes/HeavyAttacks/HeavyKnee", 1000}, ground = {"G_Striker_A", "GroundAttack/GroundPunch", 1150}},
	{name = "Bully (Russell)", groups = {"B_Striker", "Russell"},
		light = {{"B_Striker_A", "Short/Strikes/LightAttacks/WindMill_R", 500}, {"B_Striker_A", "Short/Strikes/HeavyAttacks/SwingPunch/SwingPunch_R", 480},
			{"BOSS_Russell", "Short/Strikes/HeavyAttacks/HammerStrike_L", 950}},
		heavy = {"BOSS_Russell", "Short/Strikes/Unblockable/DoubleAxeHandle", 1340}, ground = {"BOSS_Russell", "GroundAttack/GroundStomp1", 900}},
	{name = "Jock", groups = {"B_Striker", "Russell"},
		light = {{"BOSS_Russell", "Short/Strikes/LightAttacks/OverHand", 510}, {"B_Striker_A", "Short/Strikes/HeavyAttacks/GutKick/GutKick_R", 670},
			{"BOSS_Darby", "RunningAttacks/HeavyAttacks", 1050}},
		heavy = {"Russell_102", "Short/Medium/RisingAttacks", 1250}, ground = {"BOSS_Russell", "GroundAttack/GroundStomp1", 900}},
	{name = "Dropout", groups = {"B_Striker", "G_Striker"}, reach = 1.2,
		light = {{"CV_Male_A", "Short/LightAttacks/SloppyJab", 360}, {"B_Striker_A", "Short/Strikes/HeavyAttacks/SwingPunch/SwingPunch_R", 480},
			{"B_Striker_A", "Short/Strikes/HeavyAttacks/GutKick/GutKick_R", 1040}},
		heavy = {"G_Striker_A", "Medium/Strikes/HeavyAttack/KickThrust", 1100}, ground = {"G_Striker_A", "GroundAttack/GroundPunch", 1150}},
	{name = "Gary", groups = {"Nemesis"}, reach = 1.2,
		light = {{"Nemesis", "Short/Strikes/HeavyAttacks/HeavyPunch1/Release", 320}, {"Nemesis", "Short/Strikes/HeavyAttacks/HeavyPunch2/Release", 330},
			{"Nemesis", "Medium/Strikes/LightAttacks/OverHandR/HeavyAttacks/Knee/Release", 800}},
		heavy = {"Nemesis", "Medium/Strikes/HeavyAttacks/JackieKick", 950},
		ground = {"Nemesis", "GroundAttacks/GroundAttacks/LightAttacks/GroundStomp", 880}},
	{name = "Jimmy (original)"},
}

-- Fighters from other games. The inputs (see special), strength and order of their moves follow their own games: Kazuya and
-- Ryu as in Smash Bros. Ultimate (ultimateframedata.com), Captain Falcon and Mario as in Smash Bros. Melee, Jin and Heihachi as in Tekken 8 (wavu.wiki). How hard the
-- moves of the Tekken fighters hit that Tekken 6 has too: its damage x 0.55. Their movements
-- are the closest ones Bully's own fighters have. m(animation, act, hurt, name, more): act = what it does to the opponent.
-- wind = flick the stick, then tap; electric = flick and tap in the same instant; demon = flick, then hold;
-- sweep / tomb = stick back and tap / hold; splits / tornado = stick up / sideways and hold; air = three blows in the air.
-- fx = effect where it lands, spark = electric (goes through a guard, Jimmy cannot be hit before it lands), shot = flies,
-- delay = ms before it starts, follow = the move that comes by itself afterwards.
local ANIM = {
	left = {"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/LeftCharge", 330, "/", 160},
	right = {"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/RightCharge", 360, "/", 160},
	hook = {"BoxingPlayer", "EvadeBank/Evades/EvadeAttacks/BackCharge", 800, "/", 300},
	cross = {"BoxingPlayer", "Attacks/BoxingAttacks/LightAttacks/Right2/Release/Unblockable/Heavy1", 760, "/", 300},
	straight = {"BoxingPlayer", "Attacks/BoxingAttacks/LightAttacks/Right4/Release/Unblockable/Heavy1", 1000, "/", 420},
	upper = {"P_Striker_A", "Short/Strikes/HeavyAttacks/UpperCut", 700, nil, 260},
	kick = {"Nemesis", "Medium/Strikes/HeavyAttacks/JackieKick", 950, nil, 400},
	knee = {"G_Ranged_A", "Medium/Strikes/HeavyAttacks/HeavyKnee", 900, nil, 350},
	low = {"G_Melee_A", "Short/Strikes/HeavyAttacks/MidKick", 720, nil, 300},
	thrust = {"G_Striker_A", "Medium/Strikes/HeavyAttack/KickThrust", 1100, nil, 420},
	punch = {"G_Striker_A", "GroundAttack/GroundPunch", 1150, nil, 500},
	stomp = {"Nemesis", "GroundAttacks/GroundAttacks/LightAttacks/GroundStomp", 880, nil, 400},
	-- Jimmy's own charged moves, Gary's punches and Johnny's kicks: quicker than the ones above, the blow is there after 100 to 300 ms.
	-- file and tree = where they are, if that is not the usual place; alt = the move above that comes instead when the game refuses one.
	-- Some names in their paths are unknown; AAVVWZPK and the like have the same checksum.
	snap = {"Player", "Attacks/Strikes/LightAttacks/Left1/Right2/Release/Unblockable/LegKickReleaseMax", 650, "/", 200, alt = "low"},
	legs = {"Player", "Attacks/Strikes/LightAttacks/Left1/Right2/Left3/Right4/Release/Unblockable/AAVVWZPK", 900, "/", 270, alt = "low"},
	super = {"Player", "Attacks/Strikes/LightAttacks/Left1/Right2/Left3/Right4/Left5/Release/Unblockable/AAA2YS48", 800, "/", 260, alt = "upper"},
	push = {"Player", "Attacks/Strikes/LightAttacks/Left1/Release/Unblockable/ABVS6HVN", 700, "/", 150, alt = "cross"},
	ram = {"Player", "Attacks/Strikes/RunningAttacks/HeavyAttacks/RunShoulder", 800, "/", 330, alt = "hook"},
	ko = {"BoxingPlayer", "Attacks/Specials/KOPunch/HeavyAttacks/KnockOutCharge/Release/HeavyAttacks/Knockout", 1000, "/", 130, alt = "straight"},
	smash = {"Nemesis", "Short/Strikes/HeavyAttacks/HeavyPunch1/Release", 700, nil, 170, alt = "straight"},
	smash2 = {"Nemesis", "Short/Strikes/HeavyAttacks/HeavyPunch2/Release", 700, nil, 170, alt = "cross"},
	knee2 = {"Nemesis", "Medium/Strikes/LightAttacks/OverHandR/HeavyAttacks/Knee/Release", 700, nil, 320, alt = "knee"},
	boot = {"G_Striker_A", "Short/Strikes/HeavyAttacks/HeavyKick/HeavyKickLAND", 550, nil, 110, alt = "low"},
	boot2 = {"G_Melee_A", "Medium/Strikes/HeavyAttacks/HeavyKick/HeavyKickLAND", 600, nil, 180, alt = "kick"},
	jab = {"G_Johnny", "Cinematic/AAA9WW2B/AAD3O3RI", 400, "/", 210, alt = "left"},
	round = {"G_Johnny", "Cinematic/AAA9WW2B/AAD3O3RI/HeavyAttacks/RoundHouseKick_L", 620, "/", 290, alt = "kick"},
	axe = {"G_Johnny", "Cinematic/AAA9WW2B/AAD3O3RI/HeavyAttacks/RoundHouseKick_L/AxeKicks/AASQPXOP", 1100, "/", 600, alt = "thrust"},
}
local MELEE, STORM, TEKKEN = IMPORTED and IMPORTED.MELEE or {}, IMPORTED and IMPORTED.STORM or {}, IMPORTED and IMPORTED.TEKKEN or {} -- imported.lua
local function haveFile(name)
	local ok, f = pcall(OpenFile, name, "rb")
	if ok and f then pcall(CloseFile, f) return true end
	return false
end
local MELEE_ON = haveFile("melee_anims.txt")
local function imported(list, on)
	for i = 1, table.getn(list), 4 do
		local k, alt = list[i], list[i + 3]
		if on then ANIM[k] = {"BM_" .. string.sub(k, 1, 2), "Medium/Strikes/HeavyAttacks/" .. k, list[i + 1], nil, list[i + 2], alt = alt} -- one tree for each fighter (a character takes only 50 trees)
		else ANIM[k] = ANIM[alt] end
	end
end
imported(MELEE, MELEE_ON)
imported(STORM, haveFile("storm_anims.txt"))
imported(TEKKEN, haveFile("tekken_anims.txt"))
local function m(anim, act, hurt, name, more)
	local a = ANIM[anim]
	local t = {a[1], a[2], a[3], a[4], a[5], act = act, hurt = hurt, name = name, alt = a.alt and ANIM[a.alt]}
	for k, v in pairs(more or {}) do t[k] = v end
	return t
end
local SPARK, FIRE, BLAST = "ElectricalSpark01", "TorchImpact", "BottleRocketExplosion"
local function guest(name, third, heavy, ground, special, jabs) -- jabs: the first two light blows, if not the boxer's
	jabs = jabs or {"left", "right"}
	special.air = special.air or {m("left", "launch", 2), m("right", "launch", 2), m("kick", "fall", 7)}
	table.insert(COMBAT.STYLES, table.getn(COMBAT.STYLES), {name = name, groups = {"Boxing", "P_Striker", "Nemesis", "G_Striker"}, reach = 1.2,
		light = {m(jabs[1]), m(jabs[2]), third}, heavy = heavy, ground = m(ground), special = special})
end
guest("Mishima (Kazuya)", m("cross"), m("straight", "crumple", 8, "Demon God Fist", {stun = 2000}), "punch", {
	wind = m("upper", "launch", 13, "Wind God Fist"), electric = m("upper", "launch", 13, "Electric Wind God Fist", {spark = true, fx = SPARK}),
	demon = m("low", "trip", 8, "Spinning Demon", {follow = "hook"}), hook = m("cross", "fall", 8, "Left hook"), sweep = m("low", "trip", 9, "Sweep"),
	tomb = m("upper", "launch", 14, "Tombstone Crusher"), splits = m("thrust", "fall", 14, "Splits kick"), tornado = m("kick", "fall", 12, "Flash Tornado")})
guest("Jin Kazama", m("thrust"), m("straight", "crumple", 10, "Suigetsu Strike", {stun = 1800}), "punch", {
	wind = m("upper", "launch", 11, "Wind Hook Fist"), electric = m("upper", "launch", 14, "Electric Wind Hook Fist", {spark = true, fx = SPARK}),
	demon = m("upper", "launch", 12, "Thrusting Uppercut"), sweep = m("low", "trip", 8, "Right Sweep"), tomb = m("upper", "launch", 7, "Crouching Uppercut"),
	splits = m("thrust", "fall", 12, "Left Axe Kick"), tornado = m("kick", "fall", 11, "Spinning Sidekick")})
guest("Heihachi Mishima", m("cross"), m("straight", "fall", 13, "Demon Breath"), "stomp", {
	wind = m("upper", "launch", 13, "Wind God Fist"), electric = m("upper", "launch", 13, "Electric Wind God Fist", {spark = true, fx = SPARK}),
	demon = m("straight", "fall", 17, "Thunder God Fist", {fx = SPARK}), sweep = m("low", "trip", 10, "Eishomon"), tomb = m("upper", "launch", 9, "Ascension Upper"),
	splits = m("thrust", "launch", 11, "Left Splits Kick"), tornado = m("kick", "fall", 11, "Otoko Geri")})
guest("Ryu", m("cross"), m("straight", "crumple", 9, "Focus Attack", {stun = 2200}), "punch", {
	wind = m("straight", "fall", 7, "Hadouken", {shot = SPARK, fx = BLAST}), electric = m("straight", "fall", 10, "Shakunetsu Hadouken", {shot = FIRE, fx = BLAST}),
	demon = m("upper", "launch", 13, "Shoryuken", {safe = true}), sweep = m("low", "trip", 5, "Low kick"), tomb = m("hook", "fall", 10, "Heavy hook"),
	splits = m("thrust", "fall", 13, "Joudan Sokutou Geri"), tornado = m("kick", "fall", 10, "Tatsumaki Senpukyaku"),
	air = {m("left", "launch", 2), m("right", "launch", 2), m("upper", "fall", 10, "Shoryuken")}})
guest("Captain Falcon", m("ca_knee"), m("ca_punch", "fall", 27, "Falcon Punch", {delay = not MELEE_ON and 500 or nil, glow = FIRE, fx = BLAST, say = "FALCON PUNCH!"}), "ca_stomp", {
	wind = m("ca_raptor", "launch", 7, "Raptor Boost", {fx = FIRE}), demon = m("ca_fkick", "fall", 15, "Falcon Kick", {fx = FIRE}), sweep = m("ca_dtilt", "launch", 12, "Down Tilt"),
	tomb = m("ca_dive", "fall", 17, "Falcon Dive", {fx = FIRE, through = true}), splits = m("ca_usmash", "launch", 14, "Up Smash"), dsmash = m("ca_dsmash", "trip", 18, "Down Smash"),
	tornado = m("ca_fsmash", "fall", 20, "Forward Smash", {fx = FIRE}), air = {m("ca_uair", "launch", 6, "Up Air"), m("ca_uair", "launch", 6, "Up Air"), m("ca_knee", "fall", 18, "Knee Smash", {fx = SPARK})}},
	{"ca_jab1", "ca_jab2"})
guest("Mario", m("mr_jab3"), m("mr_fsmash", "fall", 18, "Forward Smash", {fx = FIRE}), "stomp", {
	wind = m("mr_fireball", "crumple", 5, "Fireball", {shot = FIRE, fx = FIRE}), demon = m("mr_sjp", "launch", 13, "Super Jump Punch", {safe = true}),
	sweep = m("mr_dtilt", "launch", 9, "Down Tilt"), tomb = m("mr_usmash", "launch", 15, "Up Smash"), splits = m("mr_dsmash", "trip", 16, "Down Smash"), twist = m("mr_tornado", "launch", 12, "Mario Tornado"),
	tornado = m("mr_cape", "crumple", 10, "Cape", {stun = 0}), air = {m("mr_uair", "launch", 5, "Up Air"), m("mr_uair", "launch", 5, "Up Air"), m("mr_meteor", "fall", 15, "Meteor Punch", {fx = FIRE})}},
	{"mr_jab1", "mr_jab2"})

-- Advanced targeting: while locked on, Square is light, Triangle heavy, Circle special and Cross a jump; the stick, or a flick
-- of the right stick, chooses the special. D-pad left/right goes back to the game's own controls and forth.
-- pad = which move is where: n (no direction), up, side, back with Circle; ru rd rl rr = right stick up, down, left, right.
local PAD = {n = "wind", up = "demon", side = "tornado", back = "tomb", ru = "demon", rd = "tomb", rl = "tornado", rr = "splits"}
COMBAT.find_ = function(name) for _, st in ipairs(COMBAT.STYLES) do if st.name == name then return st end end end
COMBAT.find_("Captain Falcon").pad = {n = "heavy", up = "tomb", side = "wind", back = "demon", ru = "splits", rd = "dsmash", rl = "tornado", rr = "tornado"} -- the right stick: smashes
COMBAT.find_("Ryu").dizzy = true -- Street Fighter's stun meter: enough blows in a row and they stand there dizzy
COMBAT.find_("Mario").pad = {n = "wind", up = "demon", side = "tornado", back = "twist", ru = "tomb", rd = "splits", rl = "heavy", rr = "heavy"} -- the right stick: smashes
-- the styles of Bully's own fighters have no special moves; with advanced targeting they get these, each with one of its own
local function own(tree, path, ms, at, act, hurt, name) return {tree, path, ms, nil, at, act = act, hurt = hurt, name = name} end
local SIGNATURE = {
	["Brawler"] = own("BOSS_Russell", "Short/Strikes/Unblockable/DoubleAxeHandle", 1340, 600, "fall", 10, "Axe handle"),
	["Boxer (Derby)"] = m("straight", "crumple", 9, "Big right"),
	["Greaser (Johnny)"] = m("cross", "crumple", 9, "Switch hook"),
	["Bully (Russell)"] = own("BOSS_Russell", "Short/Strikes/HeavyAttacks/HammerStrike_L", 950, 420, "crumple", 9, "Hammer"),
	["Jock"] = own("BOSS_Darby", "RunningAttacks/HeavyAttacks", 1050, 420, "fall", 10, "Tackle"),
	["Dropout"] = m("straight", "fall", 10, "Cheap shot"),
	["Gary"] = own("Nemesis", "Medium/Strikes/LightAttacks/OverHandR/HeavyAttacks/Knee/Release", 800, 350, "crumple", 9, "Dirty knee"),
}
for name, mv in pairs(SIGNATURE) do
	COMBAT.find_(name).basic = {wind = mv, demon = m("upper", "launch", 6, "Rising uppercut"), tornado = m("kick", "fall", 8, "Roundhouse"),
		tomb = m("knee", "launch", 6, "Rising knee"), splits = m("thrust", "fall", 9, "Front kick"), sweep = m("low", "trip", 5, "Low kick")}
end
COMBAT.find_ = nil
COMBAT.m, COMBAT.SPARK, COMBAT.FIRE, COMBAT.BLAST, COMBAT.ANIM = m, SPARK, FIRE, BLAST, ANIM -- for tekken.lua and foe.lua
-- My style: put together by the player (maker.lua) from these moves. {name, move, act and hurt for everything but plain taps}
local function pickable(name, mv, act, hurt, shot) return {name, mv, act = act, hurt = hurt, shot = shot} end
COMBAT.MOVES = {pickable("Left jab", ANIM.left, "crumple", 4), pickable("Right jab", ANIM.right, "crumple", 4), pickable("Roundhouse kick", ANIM.kick, "fall", 9),
	pickable("Hook", ANIM.hook, "fall", 8), pickable("Cross", ANIM.cross, "fall", 8), pickable("Big right", ANIM.straight, "crumple", 9), pickable("Uppercut", ANIM.upper, "launch", 9),
	pickable("Rising knee", ANIM.knee, "launch", 7), pickable("Low kick", ANIM.low, "trip", 6), pickable("Front kick", ANIM.thrust, "fall", 9),
	pickable("Axe handle", SIGNATURE["Brawler"], "fall", 10), pickable("Hammer", SIGNATURE["Bully (Russell)"], "crumple", 9), pickable("Tackle", SIGNATURE["Jock"], "fall", 10),
	pickable("Dirty knee", SIGNATURE["Gary"], "crumple", 9), pickable("Overhand", {"BOSS_Russell", "Short/Strikes/LightAttacks/OverHand", 510, nil, 230}, "fall", 7),
	pickable("Windmill", {"B_Striker_A", "Short/Strikes/LightAttacks/WindMill_R", 500, nil, 230}, "fall", 7), pickable("Fireball", ANIM.straight, "fall", 7, SPARK)}
-- at the end of the list: the Vita keeps the style as its number
local MINE = {name = "My style", groups = {"Boxing", "P_Striker", "Nemesis", "G_Striker", "Russell", "B_Striker"}, reach = 1.2, ground = m("punch")}
table.insert(COMBAT.STYLES, MINE)
function COMBAT.custom(ids) -- ten numbers in COMBAT.MOVES: three taps, hold, wind, demon, sweep, tomb, splits, tornado
	local used = {}
	local function full(n, unique)
		local c = COMBAT.MOVES[ids[n]]
		local a, name = c[2], c[1]
		if unique then -- combos are chosen by their name
			while used[name] do name = name .. " 2" end
			used[name] = true
		end
		return {a[1], a[2], a[3], a[4], a[5], act = c.act, hurt = c.hurt, name = name, shot = c.shot, fx = c.shot and BLAST}
	end
	local function tap(n) local a = COMBAT.MOVES[ids[n]][2] return {a[1], a[2], a[3], a[4], a[5]} end
	MINE.light, MINE.heavy = {tap(1), tap(2), tap(3)}, full(4)
	local last = full(4)
	last.act, last.hurt, last.shot = "fall", 7, nil
	MINE.special = {wind = full(5, true), demon = full(6, true), sweep = full(7, true), tomb = full(8, true), splits = full(9, true), tornado = full(10, true),
		air = {m("left", "launch", 2), m("right", "launch", 2), last}}
	MINE.flow = nil
end
COMBAT.custom({1, 2, 5, 6, 7, 11, 9, 8, 10, 3})
COMBAT.GROUPS = {"Boxing", "P_Striker", "Nemesis", "G_Striker"} -- the animations all of that needs
-- the jump. Two nodes on the way to the running jump have names nobody knows; these two spellings have the same checksum.
local LEAP, LEAPING = {"/Global/Player/JumpActions/Jump/JAV0NYA9/JB5I72OD/CompressLeft", "Act/Player.act"}, "/Global/Player/JumpActions"
local HOP, HOPPING = {"/Global/Nemesis/Defense/Evade/Back", "Act/Anim/Nemesis.act"}, "/Global/Nemesis"
local JUMP_V, JUMP_G = 7.1, 22.9 -- metres and seconds: 1.1 high, 0.62 long
local JUMPKICK, JUMPIN = m("kick", "fall", 8, "Jump kick"), m("knee", "crumple", 4, "Flying knee")
JUMPKICK.finish = true

local E
local HOLD_MS = 300
-- The combo system. Taps (L) and holds (H) in a row decide what comes next, in every style:
--   L L L  the style's own combo     H  its heavy move      L H  launcher, then up to three blows in the air
--   L L H  finisher, knocks them away     L L L H  stunner, they stand there dazed and the next combo can start
-- A blow that lands lets the next one start at once; one that hits nothing has to end first. Finishers get stronger with
-- the number of hits, and the combo goes on with the next attacker when the first one is down.
local UPPER = {"P_Striker_A", "Short/Strikes/HeavyAttacks/UpperCut", 700, nil, 260, act = "launch", hurt = 4, label = "Launcher"}
COMBAT.FLOW_GROUP = "P_Striker"
local COMBO_MS, CANCEL_MS = 2200, 130
-- The auto combo: "Tap" chooses the next move of the combo for every tap, "One press" does the whole combo by itself: it goes
-- on when a blow misses or is blocked, as long as the opponent is near. Stick back ends it. env.pick() = the name of the
-- combo from COMBAT.list, or "Best".
local AUTO, AUTO_MISSION = {"L1", "L2", "launcher", "air1", "air2", "air3"}, {"L1", "L2", "finisher"}
local AUTO_GUEST = {"L1", "L2", "wind", "air1", "air2", "air3"}
local function autoOf(st)
	local w = st.special and st.special.wind
	if w and w.act == "launch" then return AUTO_GUEST end
	return AUTO
end
COMBAT.AUTOS = {"Off", "Tap", "One press"}
local function rowOf(st) -- the combo that was chosen; a style that doesn't have it does its best one
	local want = E.pick and E.pick()
	if want and want ~= "Best" then
		for _, t in ipairs(COMBAT.list(st)) do
			if t[1] == want then
				local ids = {}
				for i = 2, table.getn(t) do table.insert(ids, t[i]) end
				return ids
			end
		end
	end
	return autoOf(st)
end
function COMBAT.picks(st) -- what can be chosen
	local out = {"Best"}
	for _, t in ipairs(COMBAT.list(st)) do table.insert(out, t[1]) end
	return out
end
local AIR = {air1 = true, air2 = true, air3 = true}
local FAR, SHOT, STEP_MS = 3, 11, 170 -- how far away (metres) an opponent may be, and how long Jimmy takes to step in
local DASH_MS, DASH_V, DASH_STEP = 750, 14, 0.3 -- the rush at somebody farther away; never so far in one frame that a fence is skipped
local F = {step = 0, next = 0, last = 0, stickT = 0}
local HIT = "/Global/HitTree"
local VANILLA = "/Global/Player/Attacks/"
local REACT = {launch = "/Standing/Melee/Generic/Float/HEADUPPERCUT/front/Front_Float", trip = "/Standing/Melee/Generic/Leg/LEG_FRONT_L_FALL/front/front",
	fall = "/Standing/Melee/Generic/KNOCKDOWN/FRONTKNOCKDOWNHARD/front/front", crumple = "/Standing/Melee/Generic/Stunned/BODYSTUN/Stun/StunCycle/Stunned"}

local function try(f, ...)
	if type(f) ~= "function" then return false end
	return pcall(f, unpack(arg))
end
local function yes(f, ...)
	local ok, v = try(f, unpack(arg))
	return ok and v and v ~= 0
end
local function num(f, ...)
	local ok, v = try(f, unpack(arg))
	if ok and type(v) == "number" then return v end
end
-- these two run every frame: without try(), which makes a table each time
local function plays(p, tree)
	local ok, v
	if p ~= E.me() then -- the Vita game crashes when it is asked about somebody who is gone, and pcall does not catch that
		ok, v = pcall(PedIsValid, p)
		if not ok or not v or v == 0 then return false end
	end
	ok, v = pcall(PedIsPlaying, p, tree, true)
	return ok and v and v ~= 0
end
local function stick(n)
	local ok, v = pcall(GetStickValue, n, 0)
	return ok and type(v) == "number" and v or 0
end
local function distance(p)
	local ok, px, py, pz = try(PedGetPosXYZ, p)
	if not ok or not px then return 1000 end
	local x, y, z = PlayerGetPosXYZ()
	if z and pz and math.abs(pz - z) > 1.5 then return 1000 end
	return math.sqrt((px - x) * (px - x) + (py - y) * (py - y))
end
local A = {} -- advanced targeting: on = it has the buttons now, was = the buttons of the last frame
local function flow() return A.on or E.flow and E.flow() end
local function specials(st) return st.special or (A.on or E.named and E.named()) and st.basic or nil end
-- somebody else who is after Jimmy, for a combo that goes on
local function another(not_)
	local x, y, z = PlayerGetPosXYZ()
	local t = {PedFindInAreaXYZ(x, y, z, 3.5)}
	table.remove(t, 1)
	local best, at = nil, 3.2
	for _, p in ipairs(t) do
		if p ~= not_ and p ~= E.me() and yes(PedIsValid, p) and not yes(PedIsDead, p) and (num(PedGetHealth, p) or 1) > 0 and not yes(PedIsInAnyVehicle, p)
			and num(PedGetTargetPed, p) == E.me() and yes(PedIsInCombat, p) and not E.onGround(p) then
			local d = distance(p)
			if d < at then best, at = p, d end
		end
	end
	return best
end
local function locked(far)
	local p = num(PedGetTargetPed, E.me())
	if not p or p < 0 or p == E.me() or not yes(PedIsValid, p) or yes(PedIsDead, p) or yes(PedIsInAnyVehicle, p) then return nil end
	if distance(p) < (far or FAR) then return p end
end
local function opponent(far)
	local q = E.partner and E.partner()
	if q and yes(PedIsValid, q) and not yes(PedIsDead, q) and distance(q) < (far or FAR) then return q end
	local p = locked(far)
	if F.combo and flow() and not (F.air and F.air.p == p) and (not p or E.onGround(p) or (num(PedGetHealth, p) or 1) <= 0) then return another(p) or p end
	return p
end

-- stick: F.flick = when it was pushed out of the middle (not towards Jimmy), F.sy F.sx = where it is. Up is positive.
local function readStick(now)
	local x, y = stick(16), stick(17)
	local side = E.side and E.side() -- the camera looks from the side: towards the opponent is right (1) or left (-1)
	if side then x, y = y * side, -x * side end
	local out = x * x + y * y
	if out < 0.09 then F.centre = true
	elseif out > 0.3 and F.centre then
		F.centre = nil
		if y > -0.5 then F.flick = now end
	end
	F.sx, F.sy = x, y
end
-- which move of a style with special moves, and the name of its place in the list; nil = the normal combo
local function slot(sp, id) if sp[id] then return sp[id], id end end
local function special(sp, press, heavy)
	local a = press.flick
	if a and press.t - a < 400 then -- a crouch dash
		if heavy then return slot(sp, "demon") end
		if press.t - a <= 100 and sp.electric then return slot(sp, "electric") end -- just in time
		return slot(sp, "wind")
	end
	if press.y < -0.6 then
		if heavy then return slot(sp, "tomb") end
		return slot(sp, "sweep")
	end
	if heavy then
		if press.y > 0.6 then return slot(sp, "splits") end
		if math.abs(press.x) > 0.6 then return slot(sp, "tornado") end
	end
end
local function like(mv, act, hurt, label, stun)
	return {mv[1], mv[2], mv[3], mv[4], mv[5] or 420, alt = mv.alt, act = act, hurt = hurt, label = label, finish = true, stun = stun}
end
local ID = {L = "L1", LL = "L2", LLL = "L3", H = "heavy", LH = "launcher", LLH = "finisher", LLLH = "stunner"}
local KEYS = {}
for k, id in pairs(ID) do KEYS[id] = k end
local function flowOf(st)
	local fl = st.flow
	if not fl then
		fl = {LH = UPPER, LLH = like(st.heavy, "fall", 6, "Finisher"), LLLH = like(st.heavy, "crumple", 6, "Stunner", 1500), H = st.heavy,
			L = st.light[1], LL = st.light[2], LLL = st.light[3], counter = like(st.heavy, "crumple", 9, "Counter")}
		st.flow = fl
		for k, mv in pairs(st.strings or {}) do fl[k] = mv end -- a fighter's own strings, by what was pressed: tekken.lua
		local air = st.special and st.special.air
		if not air then
			air = {like(st.light[1], "launch", 1), like(st.light[2], "launch", 1), like(st.heavy, "fall", 5, "Air finisher")}
			air[1].finish, air[2].finish, air[1][5], air[2][5] = nil, nil, 220, 220
		end
		fl.air = air
	end
	return fl
end
local function route(st, now, heavy)
	local fl = flowOf(st)
	if F.counter and now < F.counter then -- right after a dodge by hand
		F.counter, F.keys = nil, ""
		return fl.counter, "counter"
	end
	local key = "L"
	if heavy then key = "H" end
	if now > F.last + 1300 or not F.keys then F.keys = "" end
	if not fl[F.keys .. key] then F.keys = "" end
	F.keys = F.keys .. key
	local mv, id = fl[F.keys], ID[F.keys] or F.keys
	if not fl[F.keys .. "L"] and not fl[F.keys .. "H"] then F.keys = "" end -- nothing follows
	return mv, id
end
local function choose(st, p, now, heavy, press)
	local sp = specials(st)
	if flow() then sp = flowOf(st) end
	local air = F.air
	if air and (air.p ~= p or now > air.till) then air, F.air = nil, nil end
	if sp and sp.air and air then -- still in the air after a launcher: up to three more blows
		F.keys = ""
		local own, name
		if COMBAT.air and p then own, name = COMBAT.air(st, press, heavy, F.loops or 0, F.combo and press.t - F.combo.t or 0) end -- what only this fighter can do: tekken.lua
		if own then F.loops, F.step = (F.loops or 0) + 1, 0 return own, nil, name end
		air.n = air.n + 1
		if press.id then air.n = 3 end -- a special ends it
		F.step = 0
		local n = math.min(air.n, 3)
		return sp.air[n], true, "air" .. n
	end
	if p and E.onGround(p) and not press.script then F.step = 0 return st.ground end
	local mv, id = nil, nil
	if press.mv then F.step, F.keys = 0, press.keys or "" return press.mv, nil, press.id end
	if press.id then
		F.step, F.keys = 0, ""
		if press.id == "heavy" then return st.heavy, nil, "heavy" end
		sp = specials(st)
		return sp[press.id], nil, press.id
	elseif press.adv then
		sp = specials(st)
		if not heavy and press.y < -0.6 then mv, id = sp.sweep, "sweep" end
	elseif st.special and not press.script then mv, id = special(st.special, press, heavy) end
	if mv then F.step, F.keys = 0, "" return mv, nil, id end
	if flow() then
		mv, id = route(st, now, heavy)
		return mv, nil, id
	end
	if heavy then F.step = 0 return st.heavy end
	if now > F.last + 1300 or F.step >= table.getn(st.light) then F.step = 0 end
	F.step = F.step + 1
	return st.light[F.step]
end
-- Moves with an `alt` the game would not start twice: from then on it is the alt.
local BAD = {}
local function real(mv)
	if mv.alt and (BAD[mv[2]] or 0) >= 2 then return mv.alt end
	return mv
end
local function node(mv) -- returns the tree to ask for, whether he is in it
	local file = "Act/Anim/" .. mv[1] .. ".act"
	F.own = nil
	if mv[1] == "Player" then file, F.own = "Act/Player.act", GetTimer() + mv[3] end -- one of his own, so nobody stops it
	try(PedSetActionNode, E.me(), "/Global/" .. mv[1] .. (mv[4] or "/Offense/") .. mv[2], file)
	if mv[1] == "Player" then return "Player/Attacks" end
	return mv[1]
end
local function shield(now, ms) -- what hits Jimmy until then does not count
	if not F.hp then F.hp, F.hpT = num(PlayerGetHealth), 0 end
	F.hpT = math.max(F.hpT, now + ms)
end
local function go(now)
	local s = F.start
	local mv = s.mv
	local a = real(mv) -- how it looks, and how long it takes
	F.tree = node(a)
	F.start = nil
	F.last, F.next, F.stuck = now, now + a[3], now + a[3] + 1500
	F.check = {mv = a, t = now + 70, n = 0}
	F.blow = nil
	if s.p and (mv.act or flow()) then
		F.blow = {mv = mv, id = s.id, follow = s.follow, p = s.p, air = s.air, from = now + 80, t = now + (mv.act and a[5] or a[3] - 30), was = plays(s.p, HIT), hp = num(PedGetHealth, s.p)}
		if mv.spark or mv.safe then shield(now, a[5]) end
		if mv.shot then F.blow.from = F.blow.t end
		if COMBAT.dodge and A.on and not s.air and not (F.combo and now - F.combo.t < 800) and COMBAT.dodge(now, s.p, mv, s.id) then F.blow = nil end -- he got away
	end
end
-- the next move of a row that is played by itself: the auto combo, or a demonstration
local scripted
function scripted(st, p, now)
	local s = F.script
	local id = s.ids[s.k]
	s.k = s.k + 1
	if F.air and (F.air.p ~= p or now > F.air.till) then F.air = nil end
	if F.air or AIR[id] then
		if not F.air then -- he was not thrown into the air after all: once more from the launcher
			local k = s.k - 1
			while k > 0 and AIR[s.ids[k]] do k = k - 1 end
			if not s.full or s.again or k < 1 or E.missions() then F.script = nil return nil end
			s.again, s.k = true, k
			return scripted(st, p, now)
		end
		return choose(st, p, now, false, {script = true, x = 0, y = 0, t = now, id = not AIR[id] and specials(st) and specials(st)[id] and id or nil})
	end
	F.keys = ""
	if KEYS[id] or st.strings and st.strings[id] then
		F.keys = KEYS[id] or id
		local mv = flowOf(st)[F.keys]
		if id ~= "L1" and id ~= "L2" and id ~= "L3" then F.keys = "" end
		return mv, nil, id
	end
	local sp = specials(st)
	return sp and sp[id], nil, id
end
local function plain(q) -- a tap without the stick, for a style with special moves
	if q.heavy or q.id or q.jump then return false end
	if q.adv then return q.y >= -0.6 end
	return not F.style.special or not special(F.style.special, q, false)
end
local function autoRow(now, q)
	if q.script then return F.script ~= nil end
	local auto = E.auto and flow() and E.auto()
	if not auto or auto == "Off" or not plain(q) or F.counter and now < F.counter then F.script = nil return false end
	local s = F.script
	if not s or s.demo or not s.ids[s.k] or now > F.last + 1300 then
		local ids = rowOf(F.style)
		if E.missions() then for _, id in ipairs(ids) do if AIR[id] then ids = AUTO_MISSION break end end end -- nobody flies there
		F.script = {ids = ids, k = 1}
	end
	F.script.full = auto ~= "Tap"
	return true
end
-- false = not now (the press stays in the queue for a moment)
local jump
local function strike(now, q)
	local sp = F.style.special
	local shot
	if q.id then shot = sp and sp[q.id] elseif sp and not q.script and not q.adv then shot = special(sp, q, q.heavy) end
	if shot and not shot.shot then shot = nil end
	local p = opponent(shot and SHOT or E.dash and E.dash())
	if q.p and distance(q.p) < FAR and not E.onGround(q.p) then p = q.p end -- somebody else, without letting go of the first one
	if not E.can() then return false end
	local mv, air, id
	local lying = p and E.onGround(p) and not (F.air and F.air.p == p)
	if q.script and not F.script then return true end -- the row ended in the meantime
	local row = q.script and F.script.ids[F.script.k]
	if p and (row == "jumpkick" or row == "jumpin") then
		jump(now, row)
		if F.jump then F.script.k = F.script.k + 1 end
		return F.jump ~= nil
	end
	if not p then -- nobody there: the same moves, into the air (never the game's own punch)
		if q.script then F.script = nil return true end
		mv, air, id = choose(F.style, nil, now, q.heavy, q)
	elseif autoRow(now, q) and not lying then mv, air, id = scripted(F.style, p, now)
	elseif lying and q.script then F.script = nil return true
	else mv, air, id = choose(F.style, p, now, q.heavy, q) end
	if not mv then return true end -- the game's own move goes on
	if mv.say then E.notify(mv.say) end
	F.start = {mv = mv, id = id, p = p, air = air, wait = mv.delay and now + mv.delay, t = now + STEP_MS + (mv.delay or 0), last = now}
	if p and not mv.shot and distance(p) > FAR then F.start.dash, F.start.t = true, F.start.t + DASH_MS - STEP_MS end
	if p then try(PedFaceObjectNow, E.me(), p, 2) end
	return true
end
-- towards the opponent until the move can reach: locked on, Jimmy keeps a distance from which the moves hit nothing
local function stepIn(now)
	local s = F.start
	if not s.p then return go(now) end
	local want = F.style.reach or 1.4
	local d = distance(s.p)
	if not yes(PedIsValid, s.p) or d > ((s.mv.shot or s.dash) and SHOT or FAR) + 1 or s.dash and not E.can() then F.start = nil return end
	if s.mv.shot then return go(now) end -- from where he stands
	if d <= want + 0.05 or now >= s.t or not E.can() then return go(now) end
	local step = 9 * (now - s.last) / 1000
	if s.dash then step = math.min(DASH_V * (now - s.last) / 1000, DASH_STEP) end
	local part = math.min(d - want, step) / d
	s.last = now
	if part <= 0 then return end
	local ok, px, py = try(PedGetPosXYZ, s.p)
	if not ok or not px then return go(now) end
	local x, y, z = PlayerGetPosXYZ()
	if s.dash then
		if s.x and (x - s.x) * (x - s.x) + (y - s.y) * (y - s.y) > 0.015 then return go(now) end -- pushed back: a wall or a fence
		s.x, s.y = x + (px - x) * part, y + (py - y) * part
	end
	try(PlayerSetPosSimple, x + (px - x) * part, y + (py - y) * part, z)
end
local function hurt(p, n)
	local hp, max = num(PlayerGetHealth), num(PedGetMaxHealth, E.me())
	if hp and max and hp < max * 0.3 then n = n * 1.5 end -- rage
	if F.super then n = n * 1.6 end
	try(PedApplyDamage, p, n)
end
-- The power meter: three bars of 100. It fills with every blow that lands, with what Jimmy takes, and with every parry.
local function charge(n) F.power = math.max(0, math.min(300, (F.power or 0) + n)) end
local function finished()
	local c = F.combo
	F.combo, F.loops = nil, nil
	if c and E.comboEnd then E.comboEnd(c.n, math.floor(c.dmg + 0.5)) end
end
local function goOn(now) -- the next blow of a row that plays by itself
	local s = F.script
	if s and s.full and s.ids[s.k] and not F.queued then F.queued = {script = true, at = math.max(now, F.next), t = now, x = 0, y = 0} end
end
local function count(now, b)
	if not flow() then return end
	local c = F.combo or {n = 0, dmg = 0}
	F.combo = c
	c.n, c.t = c.n + 1, now
	if b.hp then c.dmg = c.dmg + math.max(0, b.hp - (num(PedGetHealth, b.p) or b.hp)) end
	if b.mv.label or b.mv.name then c.label, c.labelT = b.mv.label or b.mv.name, now end
	if F.super then hurt(b.p, 3) elseif not b.mv.ex then charge(9) end
	F.next = math.min(F.next, now + (b.mv.quick or CANCEL_MS))
	if E.landed and b.id then E.landed(b.id) end
	local s = F.script
	if s and b.follow and s.ids[s.k] == b.id then s.k = s.k + 1 end
	if not b.mv.follow then goOn(now) end
end
-- Stuns: a strong blow that crumples them (7 or more, or a move with its own `stun` in ms) keeps them dazed and open for a while,
-- instead of the one moment of the game's stun. Light ones that crumple only stagger. ninja.lua holds them there.
local function stunFor(mv)
	if mv.act ~= "crumple" then return 0 end
	if mv.stun then return mv.stun end
	if mv.hurt and mv.hurt >= 7 then return 1500 end
	return 0
end
-- the dizzy meter of the styles that have one (style.dizzy): it fills with every blow that lands and drains when they get a rest
local DZ = {}
local function dizzy(now, p, n)
	if not BM.S.stun or not F.style or not F.style.dizzy or E.missions() then return end
	if DZ.p ~= p then DZ = {p = p, v = 0, t = now} end
	DZ.v = math.max(0, DZ.v - (now - DZ.t) * 0.012) -- 12 a second
	DZ.t = now
	if now < (DZ.calm or 0) then return end -- just been dizzy
	DZ.v = DZ.v + n * 3
	if DZ.v >= 100 then DZ.v, DZ.calm = 0, now + 6000 COMBAT.stun(now, p, 3000, "DIZZY") end
end
local function land(now, seen)
	local b = F.blow
	if not b.mv.act then -- an ordinary move: the game does the rest
		F.blow = nil
		if seen and not plays(b.p, HIT .. "/Standing/BlockHits") then count(now, b) dizzy(now, b.p, 4) else goOn(now) end
		return
	end
	local p, mv = b.p, b.mv
	F.blow = nil
	if mv.shot and not b.flew then -- the fireball leaves his hands
		local x, y, z = PlayerGetPosXYZ()
		F.ball = {b = b, x = x, y = y, z = z + 1.1, t = now, till = now + 1500, fx = 0}
		return
	end
	if not yes(PedIsValid, p) or yes(PedIsDead, p) then return end
	if not b.flew and (distance(p) > 2 or plays(E.me(), HIT)) then return goOn(now) end
	if plays(p, HIT .. "/Standing/BlockHits") and not mv.spark and not mv.through then return goOn(now) end -- blocked; the electric and throws go through
	if mv.fx then
		local ok, x, y, z = try(PedGetPosXYZ, p)
		if ok and x then try(EffectCreate, mv.fx, x, y, z + 1.1) try(EffectCreate, mv.fx, x, y, z + 1.5) end
		if mv.fx == SPARK then try(SoundPlay2D, "ElectricSparks") end
	end
	if mv.spark and not flow() then E.notify(mv.name) end -- the combo counter shows it otherwise
	local n = mv.hurt
	if mv.finish and F.combo then n = n + math.min(F.combo.n, 12) * 0.7 end
	hurt(p, n)
	count(now, b)
	-- in missions people only react the way the game wants it: some of the bosses wait for certain hits
	if E.missions() or yes(PedIsDead, p) or (num(PedGetHealth, p) or 1) <= 0 then return end
	try(PedSetActionNode, p, HIT .. REACT[mv.act], "Act/HitTree.act")
	if BM.S.stun and COMBAT.stun then COMBAT.stun(now, p, stunFor(mv)) end -- 0: anything else ends a stun
	dizzy(now, p, n)
	if mv.act == "fall" then COMBAT.knock(now, p, mv) end
	if mv.act == "launch" then
		local n = 0
		if b.air and F.air then n = F.air.n end
		F.air = {p = p, n = n, till = now + 1000}
	else F.air = nil end
	if mv.follow then F.start = {mv = specials(F.style)[mv.follow], id = mv.follow, follow = true, p = p, t = now + 350, last = now, wait = now + 250} F.next = now + 900 end
end

-- a fireball on its way: straight at the opponent, until it hits, is too late or he is gone
local function fly(now)
	local s = F.ball
	local ok, x, y, z = try(PedGetPosXYZ, s.b.p)
	if now > s.till or not yes(PedIsValid, s.b.p) or not ok or not x then F.ball = nil return end
	local dx, dy, dz = x - s.x, y - s.y, z + 1.1 - s.z
	local d = math.sqrt(dx * dx + dy * dy + dz * dz)
	local step = 11 * (now - s.t) / 1000
	s.t = now
	if d <= step + 0.5 then
		F.ball = nil
		s.b.flew, F.blow = true, s.b
		return land(now)
	end
	s.x, s.y, s.z = s.x + dx / d * step, s.y + dy / d * step, s.z + dz / d * step
	if now >= s.fx then
		s.fx = now + 60
		try(EffectCreate, s.b.mv.shot, s.x, s.y, s.z)
	end
end
-- one press may wait for the move before it; with the combo system two, so that fast fingers lose nothing
local function queue(now)
	F.used, F.press.at = true, now
	if F.queued and flow() then F.queued2 = F.press else F.queued = F.press end
end
-- ------------------------------------------------------------ advanced targeting
-- env: aim() = true while Jimmy is locked on to somebody and may fight; advanced() = the setting; switch() changes it;
-- button(id); lock(on) takes the buttons from the game, or gives them back; threat(now) = a blow is coming, so Cross is a dodge
local LIGHT, CROSS, CIRCLE, TRIANGLE = 6, 7, 8, 9
local function edge(id) -- pressed just now
	local is = E.button(id)
	local was = A.was[id]
	A.was[id] = is
	return is and not was
end
local function give(now) -- the buttons go back to the game, once they are let go: a button still down would start a move of its own
	if not A.locked then return end
	if now and now - A.seen < 600 and (E.button(LIGHT) or E.button(CROSS) or E.button(CIRCLE) or E.button(TRIANGLE)) then return end
	A.locked = nil
	E.lock(false)
	F.down, F.press, F.wait = nil, nil, true
end
local function push(now, q)
	q.t, q.at, q.x, q.y, q.adv, q.jump = now, now, F.sx, F.sy, true, F.jump ~= nil
	if F.queued and F.queued.script then F.queued, F.script = nil, nil end
	if F.queued then F.queued2 = q else F.queued = q end
end
local function place(st, key) -- what is at that place
	local pad = st.pad or PAD
	local id = pad[key]
	if id ~= "heavy" and not specials(st)[id] then id = "wind" end
	return id
end
local function flickRight(now) -- which way the right stick was pushed out of the middle. Sideways, the game counts left as positive.
	local x, y = stick(18), stick(19)
	local out = x * x + y * y
	if out < 0.12 then A.centre = true
	elseif out > 0.5 and A.centre then
		A.centre = nil
		if math.abs(y) >= math.abs(x) then
			if y > 0 then return "ru" end
			return "rd"
		end
		if x > 0 then return "rl" end
		return "rr"
	end
end
-- The jump: a short arc of its own, not the game's climbing hop. Gravity is off meanwhile; switching it also stops whatever
-- speed he has, so every frame puts him exactly where the arc says. The stick at take-off gives the direction: up = at the
-- opponent, down = away, sideways. An attack comes out in the air and keeps him up until it has landed.
local function ground(now) -- down, or something got in the way
	local j = F.jump
	if not j then return end
	F.jump = nil
	try(PedSetEffectedByGravity, E.me(), true)
	F.fall = {t = now or j.last, still = now or j.last, z = j.z} -- no new jump before his feet are on the ground
	if not j.hit then F.next = (now or j.last) + 60 end
	if now and not j.hit and plays(E.me(), j.pose) then E.normal() end
end
-- After a jump he has to come to rest first. Without this a jump that ended early (a hit, a step, a camera or target change) could be
-- followed by the next one from where he was, higher and higher.
local LAND_MS, STILL_MS = 380, 130
local function settle(now)
	local f = F.fall
	if not f or F.jump then return end
	local _, _, z = PlayerGetPosXYZ()
	if math.abs(z - f.z) > 0.03 then f.z, f.still = z, now end
	if now - f.t >= LAND_MS and now - f.still >= STILL_MS or now - f.t > 4000 or now < f.t then F.fall = nil end
end
function jump(now, row)
	if F.fall then return end
	if F.jump or F.start or not E.can() or not row and now < F.next and not (F.combo and now - F.combo.t < 400) then return end
	if not row and E.threat and E.threat(now) then return end
	F.blow, F.check, F.stuck, F.queued, F.queued2 = nil, nil, nil, nil, nil
	if not row then F.script = nil end
	local x, y, z = PlayerGetPosXYZ()
	local p = opponent(12)
	local j = {t = now, last = now, x = x, y = y, z = z, floor = z, v = JUMP_V, g = JUMP_G, dx = 0, dy = 0, speed = 0, p = p, row = row, pose = LEAPING}
	local pose = LEAP
	if p then
		try(PedFaceObjectNow, E.me(), p, 2)
		local ok, px, py = try(PedGetPosXYZ, p)
		local d = distance(p)
		if ok and px and d > 0.1 and d < 1000 then
			local fx, fy = (px - x) / d, (py - y) / d
			if F.sy > 0.5 or row then j.dx, j.dy, j.speed, j.to = fx, fy, 5.5, true
			elseif F.sy < -0.5 then j.dx, j.dy, j.speed, pose, j.pose = -fx, -fy, 3.2, HOP, HOPPING
			elseif F.sx > 0.5 then j.dx, j.dy, j.speed = -fy, fx, 2.6
			elseif F.sx < -0.5 then j.dx, j.dy, j.speed = fy, -fx, 2.6 end
		end
	end
	F.jump, F.next = j, now + 1300
	try(PedSetEffectedByGravity, E.me(), false)
	try(PedSetActionNode, E.me(), pose[1], pose[2])
end
local function airKick(now, mv, id)
	local j = F.jump
	j.hit = true
	local p = opponent()
	if p then try(PedFaceObjectNow, E.me(), p, 2) end
	local a = real(mv)
	F.tree = node(a)
	F.next = now + a[3] -- sooner when it lands
	F.last, F.stuck, F.step, F.keys = now, now + a[3] + 1500, 0, ""
	if p then F.blow = {mv = mv, id = id, p = p, from = now + 80, t = now + a[5], was = plays(p, HIT), hp = num(PedGetHealth, p)} end
	-- he stays up until the blow is there
	local h, need = math.max(j.z - j.floor, 0.1), (a[5] + 60) / 1000
	if h + j.v * need - j.g * need * need / 2 < 0 then
		j.v = math.max(j.v, 1.2 - h / need)
		j.g = 2 * (h + j.v * need) / (need * need)
	end
end
local function inAir(now)
	local j = F.jump
	local x, y, z = PlayerGetPosXYZ()
	local ox, oy, oz = x - j.x, y - j.y, z - j.z
	if not E.can() or ox * ox + oy * oy + oz * oz > 9 or now - j.t > 1500 then return ground() end -- hit, grabbed, or put somewhere else by the game
	local q = F.queued
	if q then
		if q.jump and not q.id and not j.hit and now - j.t >= 90 then
			F.queued, F.queued2 = F.queued2, nil
			local mv, id
			if F.style.jumps then mv, id = F.style.jumps(q) end -- his own, by the stick: tekken.lua
			if mv then airKick(now, mv, id)
			elseif q.heavy then airKick(now, F.style.jumpkick or JUMPKICK, "jumpkick") else airKick(now, F.style.jumpin or JUMPIN, "jumpin") end
		else q.at = now end -- comes out on landing
	end
	if j.row and not j.hit and now - j.t >= 200 then
		if j.row == "jumpkick" then airKick(now, F.style.jumpkick or JUMPKICK, j.row) else airKick(now, F.style.jumpin or JUMPIN, j.row) end
	end
	if not j.hit and not j.again and now - j.t > 90 and not plays(E.me(), j.pose) then -- the pose did not start
		j.again, j.pose = true, HOPPING
		try(PedSetActionNode, E.me(), HOP[1], HOP[2])
	end
	local dt = math.min(now - j.last, 60) / 1000
	j.last = now
	if j.v < 0 and oz > 0.08 then return ground(now) end -- the ground came up: a slope, a step
	if j.v > 0 and oz < -0.12 then j.v = 0 end -- a ceiling
	if not j.to and ox * j.dx + oy * j.dy < -0.1 then j.x, j.y, j.speed = x, y, 0 end -- a wall
	local step = j.speed * dt
	if j.to then step = math.min(step, math.max(0, distance(j.p) - (F.style.reach or 1.4))) end
	j.x, j.y = j.x + j.dx * step, j.y + j.dy * step
	j.z = j.z + j.v * dt - j.g * dt * dt / 2
	j.v = j.v - j.g * dt
	local down = j.v < 0 and j.z <= j.floor
	if down then j.z = j.floor end
	try(PedSetEffectedByGravity, E.me(), false)
	try(PlayerSetPosSimple, j.x, j.y, j.z)
	if down then ground(now) end
end
-- ------------------------------------------------------------ guard, footwork, throws and power, as in a fighting game
local THROW = m("knee", "fall", 9, "Throw") -- goes through a guard
THROW.through, THROW.throw = true, true
local EVADE = {b = "Back", l = "Left/Left", r = "Right/Right"}
local function evade(now, way) -- out of the way: nothing hits him at the start of it
	F.queued, F.queued2, F.start, F.blow, F.script, F.check = nil, nil, nil, nil, nil, nil
	try(PedSetActionNode, E.me(), "/Global/Nemesis/Defense/Evade/" .. EVADE[way], "Act/Anim/Nemesis.act")
	shield(now, 260)
	F.tree, F.stuck, F.next = "Nemesis", now + 1100, now + 340
end
local function rush(now) -- a dash at the opponent
	local r = F.rush
	local d = distance(r.p)
	local want = F.style.reach or 1.4
	local ok, px, py = try(PedGetPosXYZ, r.p)
	if now > r.t or d <= want + 0.05 or d > 12 or not ok or not px or F.start or F.jump or not E.can() then F.rush = nil return end
	local x, y, z = PlayerGetPosXYZ()
	if r.x and (x - r.x) * (x - r.x) + (y - r.y) * (y - r.y) > 0.015 then F.rush = nil return end -- a wall or a fence
	local part = math.min(d - want, 10 * (now - r.last) / 1000, DASH_STEP) / d
	r.last, r.x, r.y = now, x + (px - x) * part, y + (py - y) * part
	try(PlayerSetPosSimple, r.x, r.y, z)
end
local function twice(now) -- the stick pushed the same way twice: f b l r
	local x, y = F.sx, F.sy
	local out = x * x + y * y
	if out < 0.12 then A.mid = true
	elseif out > 0.5 and A.mid then
		A.mid = nil
		local way
		if math.abs(y) >= math.abs(x) then if y > 0 then way = "f" else way = "b" end elseif x > 0 then way = "l" else way = "r" end
		if A.way == way and now - A.wayT < 320 then A.way = nil return way end
		A.way, A.wayT = way, now
	end
end
local function footwork(now)
	local way = twice(now)
	if not way or F.jump or F.fall or F.start or not E.can() or now < (A.stepT or 0) or now < F.next and not (F.combo and now - F.combo.t < 400) then return end
	local p = opponent(11)
	if not p then return end
	A.stepT = now + (F.style.step or 420)
	if way == "f" then A.dashT = now F.rush = {p = p, t = now + (F.style.run and F.style.run.t or 420), last = now}
	else try(PedFaceObjectNow, E.me(), p, 2) evade(now, way) end
end
local function pay(n, what)
	if (F.power or 0) < n then E.notify(what .. " needs " .. n / 100 .. (n > 100 and " bars" or " bar") .. " of power") return false end
	charge(-n)
	return true
end
local function better(mv) -- a special with power: harder, and nothing stops it
	if not mv.more then
		local t = {}
		for k, v in pairs(mv) do t[k] = v end
		t.hurt, t.spark, t.fx, t.ex, t.label = mv.hurt * 1.6, true, mv.fx or SPARK, true, "Power " .. (mv.name or "move")
		mv.more = t
	end
	return mv.more
end
local function wounded(p) return (num(PedGetHealth, p) or 1) <= (num(PedGetMaxHealth, p) or 100) * 0.2 end
function COMBAT.rage() -- badly hurt: every blow is harder, and the super is free, once
	local hp, max = num(PlayerGetHealth), num(PedGetMaxHealth, E.me())
	if not hp or not max or hp <= 0 then return false end
	if hp > max * 0.5 then F.raged = nil end
	return hp <= max * 0.25, not F.raged
end
local function super(now) -- all three bars, or one to finish somebody who can hardly stand
	local p = opponent(E.dash and E.dash() or FAR)
	if not p or E.onGround(p) or F.jump or not E.can() then return end
	local need = 300
	if wounded(p) then need = 100 end
	local rage, free = COMBAT.rage()
	if rage and free then need, F.raged = 0, true end
	if not pay(need, "The super") then return end
	local ids = {"L1", "L2", "L3", "launcher", "air1", "air2", "air3"}
	if F.style.super then ids = F.style.super end
	if E.missions() then ids = {"L1", "L2", "L3", "finisher"} end
	F.queued2, F.start, F.blow = nil, nil, nil
	F.script = {ids = ids, k = 1, full = true, demo = true}
	F.super, F.next = now + 6000, math.min(F.next, now + 60)
	shield(now, 2600)
	F.queued = {script = true, at = now, t = now, x = 0, y = 0}
	if E.shout then E.shout(need == 0 and "RAGE ART" or F.style.shout or "SUPER", F.style.name) end
end
-- R held: guard. With a button it is one of the strong moves. True while R has the buttons.
local function guarding(now)
	local held = E.guard and E.guard()
	if held and not A.guard then A.guard = now COMBAT.late(now, plays(E.me(), HIT) and not plays(E.me(), HIT .. "/Standing/BlockHits")) if not plays(E.me(), HIT) then F.queued, F.queued2 = nil, nil end
	elseif not held then A.guard = nil end
	if not held then A.charge = nil return false end
	if edge(LIGHT) then
		A.guard = 0 -- no parry any more
		F.queued = {t = now, at = now, x = 0, y = 0, adv = true, id = "throw", mv = F.style.special and F.style.special.throw or THROW}
	end
	if edge(TRIANGLE) then A.guard = 0 super(now) end
	if edge(CIRCLE) then
		A.guard = 0
		local key = "n"
		if F.sy > 0.5 then key = "up" elseif F.sy < -0.5 then key = "back" elseif math.abs(F.sx) > 0.5 then key = "side" end
		local id = place(F.style, key)
		local mv = id == "heavy" and F.style.heavy or specials(F.style)[id]
		if mv and mv.act and opponent(mv.shot and SHOT or E.dash and E.dash()) and pay(100, "A power move") then
			F.queued = {t = now, at = now, x = 0, y = 0, adv = true, id = id, mv = better(mv)}
		end
	end
	A.charge = COMBAT.focus(now)
	if edge(CROSS) then A.guard = 0 if plays(E.me(), HIT) and not plays(E.me(), HIT .. "/Standing/BlockHits") then COMBAT.breaker(now, opponent(2.6)) end end
	return true
end
function COMBAT.power() return F.power or 0 end
COMBAT.charge, COMBAT.pay, COMBAT.hurt, COMBAT.shield = charge, pay, hurt, shield -- for ninja.lua
function COMBAT.free(now, ms) E.normal() shield(now, ms) F.queued, F.queued2, F.start, F.blow, F.script, F.next = nil, nil, nil, nil, nil, now + 120 end
function COMBAT.guard(now) -- how long he has been guarding (ms); nil = he is not. Not while he hits somebody himself
	if not A.on or not A.guard or A.charge or A.seen ~= now and now - A.seen > 100 or F.jump or F.start or F.script or now < F.next then return nil end
	return now - A.guard
end
function COMBAT.parried(now) charge(25) COMBAT.dodged(now) end
function COMBAT.wounded() return F.style and F.style.light and (F.power or 0) >= 100 and A.on and opponent(4) and wounded(opponent(4)) end
-- what R and each button would do right now, by the same rules as guarding() and super(): throw, super, power move, breaker
function COMBAT.ready()
	local p, pw = opponent(E.dash and E.dash() or FAR), F.power or 0
	if not p then return false, false, false, false end
	local need = 300
	if wounded(p) then need = 100 end
	local rage, free = COMBAT.rage()
	if rage and free then need = 0 end
	local hit = plays(E.me(), HIT) and not plays(E.me(), HIT .. "/Standing/BlockHits")
	return true, pw >= need and not E.onGround(p) and not F.jump, pw >= 100, pw >= 100 and hit and opponent(2.6) ~= nil
end

-- what a button does now: tekken.lua knows about dashes, directions, 10-hit combos and other opponents. false = nothing at all
local function pressed(now, b, q)
	local r = COMBAT.input and COMBAT.input(now, b, {x = F.sx, y = F.sy, style = F.style, p = opponent(7), last = F.last, dash = A.dashT and now - A.dashT,
		chain = F.keys and F.keys ~= "" and now - F.last < 1300, keys = F.keys, more = F.queued ~= nil, full = F.queued2 ~= nil, busy = F.queued ~= nil or F.start ~= nil,
		up = F.air ~= nil and now <= F.air.till or F.jump ~= nil, hurt = plays(E.me(), HIT), jump = F.jump ~= nil, counter = F.counter and now < F.counter})
	if r == false then return end
	if r then A.dashT = nil end
	push(now, r or q)
end
local function advanced(now, off)
	local aim = not off and E.aim and F.style and F.style.light and E.aim()
	A.aim = aim
	if aim then
		if not A.aimed then A.was = {[0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [9] = true} A.centre = nil end -- only new presses count
		A.aimed = true
		local l, r = edge(0), edge(1)
		if l or r then E.switch() end
	else A.aimed = nil end
	A.on = aim and E.advanced()
	if not A.on then
		if off then give() else give(now) end
		return
	end
	A.seen = now
	if not A.locked or now > A.locked then -- again now and then: the game forgets it, for example when Jimmy passes out
		A.locked = now + 500
		E.lock(true)
	end
	local st = F.style
	local hp = num(PlayerGetHealth) or 0
	if A.hp and hp < A.hp and not F.hp then charge((A.hp - hp) * 0.8) end
	A.hp = hp
	if guarding(now) then flickRight(now) return end
	if F.rush then rush(now) end
	footwork(now)
	if edge(LIGHT) then pressed(now, LIGHT, {}) end
	if edge(TRIANGLE) then pressed(now, TRIANGLE, {heavy = true}) end
	if edge(CIRCLE) then
		local key = "n"
		local sp = specials(st)
		local id
		if F.sy > 0.5 then key = "up" elseif F.sy < -0.5 then key = "back" elseif math.abs(F.sx) > 0.5 then key = "side"
		elseif F.flick and now - F.flick < 400 and sp.electric then id = "electric" end
		F.flick = nil
		pressed(now, CIRCLE, {id = id or place(st, key)})
	end
	local way = flickRight(now)
	if way and (way == "rl" or way == "rr") and E.aside and E.aside(way) then way = nil end -- lock-on: to the next opponent
	if way then push(now, {id = place(st, way)}) end
	if edge(CROSS) then jump(now) end
end
function COMBAT.advanced() return A.on end
function COMBAT.aiming() return A.aim end
function COMBAT.jumping() return F.jump ~= nil end
function COMBAT.release() ground() give() A.on, A.aim, A.aimed, A.guard, A.hp, F.rush = nil, nil, nil, nil, nil, nil end

function COMBAT.start(env) E = env end
function COMBAT.tree() return F.stuck and F.tree end -- the fighter whose move Jimmy is in right now
function COMBAT.find(name) for i, st in ipairs(COMBAT.STYLES) do if st.name == name then return st, i end end end
function COMBAT.use(st) ground() F.style, F.step, F.queued, F.start, F.blow, F.air, F.check = st, 0, nil, nil, nil, nil, nil F.queued2, F.keys, F.script = nil, nil, nil end
function COMBAT.stop() ground() F.script, F.queued, F.queued2, F.start, F.blow, F.air, F.keys = nil, nil, nil, nil, nil, nil, nil F.ball = nil end
function COMBAT.play(ids) -- a demonstration
	COMBAT.stop()
	F.script = {ids = ids, k = 1, full = true, demo = true}
	F.queued = {script = true, at = GetTimer(), t = GetTimer(), x = 0, y = 0}
end
function COMBAT.combo() return F.combo, COMBO_MS end -- {n, dmg, t, label, labelT} while one runs
function COMBAT.dodged(now) -- by hand: the next attack is a counter
	if not E or not flow() then return end
	F.counter, F.next = now + 900, math.min(F.next, now + 200)
end
-- every frame; off = a menu is open or so
function COMBAT.update(now, off)
	if F.stuck and now > F.stuck then -- a move that never ended by itself
		F.stuck = nil
		if plays(E.me(), "/Global/" .. F.tree) then E.normal() end
	end
	if F.combo and (now - F.combo.t > COMBO_MS or plays(E.me(), HIT) and not plays(E.me(), HIT .. "/Standing/BlockHits")) then finished() end
	if F.style and F.style.light then readStick(now) end
	advanced(now, off)
	if off or not F.style or not F.style.light then ground() F.queued2 = nil F.down, F.queued, F.start, F.blow, F.hp = nil, nil, nil, nil, nil return end
	if F.super and (now > F.super or not F.script or not F.script.ids[F.script.k] and not F.blow and not F.start) then F.super = nil end
	if F.script and F.sy < -0.6 and not F.script.demo then
		F.script = nil
		if F.queued and F.queued.script then F.queued = nil end
	end
	if F.hp then -- the electric cannot be hit before it lands
		local hp = num(PlayerGetHealth)
		if hp and hp > 0 and hp < F.hp then try(PlayerSetHealth, F.hp) end
		if now > F.hpT then F.hp = nil end
	end
	if F.check and now >= F.check.t then -- locked on, the game's own punch may push the move aside: do it again
		local c = F.check
		if plays(E.me(), "/Global/" .. F.tree) then BAD[c.mv[2]], F.check = nil, nil
		elseif c.n >= 2 or plays(E.me(), HIT) then F.check = nil
		elseif c.n == 1 and c.mv.alt then -- the game does not want this one
			BAD[c.mv[2]] = (BAD[c.mv[2]] or 0) + 1
			if E.refused and BAD[c.mv[2]] == 2 then E.refused(c.mv[2]) end
			c.mv, c.n, c.t = c.mv.alt, 1, now + 70
			F.tree = node(c.mv)
			F.next, F.stuck = now + c.mv[3], now + c.mv[3] + 1500
			if F.blow then F.blow.t = now + c.mv[5] end
		else
			c.n, c.t = c.n + 1, now + 70
			node(c.mv)
			if F.blow then F.blow.t = F.blow.t + 70 end
		end
	end
	if F.ball then fly(now) end
	local b = F.blow
	if b and now >= b.from then
		local react = plays(b.p, HIT)
		if not react then b.was = false end
		local less = b.hp and (num(PedGetHealth, b.p) or b.hp) < b.hp
		if now >= b.t or less or (react and not b.was) then land(now, less or react and not b.was) end
	end
	settle(now)
	if F.jump then inAir(now) end
	if A.locked then F.down = nil
	elseif F.wait then F.wait = E.attack() or nil -- still held from before
	elseif E.attack() then
		if not F.down then F.down, F.used, F.press = now, false, {t = now, x = F.sx, y = F.sy, flick = F.flick} F.flick = nil end
		if not F.used and now - F.down >= (F.combo and 220 or HOLD_MS) then F.press.heavy = true queue(now) end
	elseif F.down then
		if not F.used then queue(now) end
		F.down = nil
	end
	-- with a style on, Jimmy's own punches and kicks are stopped the moment they start. Grabs and everything else stay his own,
	-- except with advanced targeting.
	if (not (F.own and now < F.own) and plays(E.me(), VANILLA .. "Strikes") or plays(E.me(), VANILLA .. "GroundAttacks")
		or A.on and (plays(E.me(), VANILLA .. "Grapples") or plays(E.me(), "/Global/Player/Social_Actions"))) and E.can() then E.normal() end
	if F.start then
		if F.start.wait and now < F.start.wait then
			F.start.last = now
			if F.start.mv.glow and now > (F.glowT or 0) then -- winding up
				F.glowT = now + 130
				local x, y, z = PlayerGetPosXYZ()
				try(EffectCreate, F.start.mv.glow, x, y, z + 1.2)
			end
		else stepIn(now) end
	elseif F.queued and now >= F.next and not F.jump then
		-- a press from longer ago is forgotten; counted from when it could first be used, so that one during a long blow is kept
		if now - math.max(F.queued.at, F.next) >= (F.queued.keep or 500) or strike(now, F.queued) then
			F.queued, F.queued2 = F.queued2, nil
			if F.queued then F.queued.at = now end
		end
	end
end

-- ============================================================ the guide: every combo of a style, with what to press
local HOW = {L1 = {"Tap", "1st hit"}, L2 = {"Tap", "2nd hit"}, L3 = {"Tap", "3rd hit"}, heavy = {"Hold", "Heavy move"},
	launcher = {"Hold", "Launcher"}, finisher = {"Hold", "Finisher"}, stunner = {"Hold", "Stunner"},
	air1 = {"Tap", "Air hit"}, air2 = {"Tap", "Air hit"}, air3 = {"Tap", "Air finisher"}, wind = {"Flick, then tap"}, electric = {"Flick + tap at once"},
	sweep = {"Back + tap"}, demon = {"Flick, then hold"}, hook = {"(by itself)"}, tomb = {"Back + hold"}, splits = {"Up + hold"}, tornado = {"Side + hold"}, jumpkick = {"(advanced targeting)", "Jump kick"}, jumpin = {"(advanced targeting)", "Flying knee"}}
local BASIC = {
	{"Basic combo", "L1", "L2", "L3"}, {"Heavy move", "heavy"}, {"Launcher", "L1", "launcher"}, {"Air combo", "L1", "launcher", "air1", "air2", "air3"},
	{"Finisher", "L1", "L2", "finisher"}, {"Stunner", "L1", "L2", "L3", "stunner"},
	{"The long one", "L1", "L2", "L3", "stunner", "L1", "launcher", "air1", "air2", "air3"},
}
local SLOTS = {"wind", "electric", "demon", "sweep", "tomb", "splits", "tornado"}
local DOES = {launch = "Throws them into the air: keep tapping.", fall = "Knocks them down.", trip = "Takes their legs away.", crumple = "Stuns them: the next combo can start at once."}
local PLACES = {{"n", "Circle"}, {"up", "Up + Circle"}, {"side", "Side + Circle"}, {"back", "Back + Circle"}, {"rr", "R-stick right"}, {"rl", "R-stick left"}, {"ru", "R-stick up"}, {"rd", "R-stick down"}}
local ADVANCED = {heavy = "Triangle", launcher = "Triangle", finisher = "Triangle", stunner = "Triangle", electric = "Flick, then Circle", sweep = "Back + Square", hook = "(by itself)", jumpkick = "X, then Triangle", jumpin = "X, then Square"}
local function named(st, id) -- with advanced targeting
	if ADVANCED[id] then return ADVANCED[id] end
	for _, p in ipairs(PLACES) do if st and (st.pad or PAD)[p[1]] == id then return p[2] end end
	return "Square"
end
COMBAT.HOW, COMBAT.BUTTONS = HOW, ADVANCED
function COMBAT.how(st, id) -- what to press, what it is called
	local adv = E.named and E.named()
	local s = st and st.strings and st.strings[id]
	if s then return adv and s.how or s.tap, s.name or "Next hit" end
	local h = HOW[id]
	if adv then h = {named(st, id), h[2]} end
	local sp = st and specials(st)
	local name = h[2]
	if id == "heavy" and st and st.heavy and st.heavy.name then name = st.heavy.name end
	if id == "air3" and sp and sp.air and sp.air[3].name then name = sp.air[3].name end
	if sp and sp[id] then name = sp[id].name end
	return h[1], name
end
-- My combo: the steps in COMBAT.mine, as far as this style has them. After a launch the next three blows land in the air.
function COMBAT.own(st)
	if not st or not st.light or not COMBAT.mine then return nil end
	local out, sp, air = {"My combo"}, specials(st), nil
	for _, id in ipairs(COMBAT.mine) do
		local mv = sp and sp[id]
		if air and air < 3 then
			air = air + 1
			table.insert(out, "air" .. air)
		elseif KEYS[id] or mv then
			table.insert(out, id)
			air = nil
			if id == "launcher" or mv and mv.act == "launch" or id == "heavy" and st.heavy.act == "launch" then air = 0 end
			if mv and mv.follow then table.insert(out, mv.follow) end
		end
	end
	if out[2] then return out end
end
local function combos(st)
	local out = {}
	if not st or not st.light then return out end
	for _, t in ipairs(BASIC) do
		if t[1] == "Finisher" and st.strings and st.strings.LLHH then t = {"Finisher", "L1", "L2", "finisher", "LLHH"} end
		table.insert(out, t)
	end
	local sp = specials(st)
	if E.named and E.named() then table.insert(out, {"Jump-in combo", "jumpin", "L1", "launcher", "air1", "air2", "air3"}) table.insert(out, {"Jump kick", "jumpkick"}) end
	if not sp then return out end
	for _, id in ipairs(SLOTS) do
		local mv = sp[id]
		if mv and mv.follow then table.insert(out, {mv.name, id, mv.follow})
		elseif mv then
			table.insert(out, {mv.name, id})
			if mv.act == "launch" then table.insert(out, {mv.name .. " + air combo", id, "air1", "air2", "air3"}) end
		end
	end
	if sp.electric and sp.electric.act == "launch" then table.insert(out, {"Master class", "L1", "L2", "electric", "air1", "air2", "air3"}) end
	for _, t in ipairs(st.rows or {}) do if not t.adv or E.named and E.named() then table.insert(out, t) end end
	return out
end
function COMBAT.list(st) -- {name, hit, hit, ...}; My combo is the last, so that the others keep their numbers
	local out = combos(st)
	local own = COMBAT.own(st)
	if own then table.insert(out, own) end
	return out
end
local PLAIN = {["My combo"] = "Your own.", ["Jump-in combo"] = "The jump-in stuns them: land and keep going.", ["Jump kick"] = "Knocks them down.", ["Basic combo"] = "Safe and quick.", Launcher = DOES.launch, ["Air combo"] = "The last hit sends them away.", Finisher = "Knocks them away. Stronger the longer the combo is.",
	Stunner = DOES.crumple, ["The long one"] = "A stunner, and everything again.", ["Master class"] = "Two quick hits, then the electric."}
function COMBAT.explain(st, t) -- all the presses in one line, and what it does; the same again in one or two short lines
	local line, last, n = "", nil, 0
	for i = 2, table.getn(t) + 1 do
		local how = t[i] and COMBAT.how(st, t[i])
		if how == last and how then n = n + 1
		else
			if last then
				if line ~= "" then line = line .. ", " end
				line = line .. last
				if n > 1 then line = line .. " x" .. n end
			end
			last, n = how, 1
		end
	end
	local sp = specials(st)
	local mv = sp and sp[t[2]] or t[2] == "heavy" and st.heavy
	local more
	local does = t.does or PLAIN[t[1]] or mv and DOES[mv.act] or "One strong blow."
	if mv and mv.shot then does = "A fireball: hits from up to eleven metres." end
	if mv and mv.spark then more = "Goes through a guard. Jimmy can't be hit until it lands." end
	if mv and mv.delay then does, more = "Hits harder than anything else.", "Keep holding: it takes a moment." end
	if more then return line, more .. " " .. does, does, more end
	return line, does, does
end
