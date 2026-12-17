-- BULLY MODERN - fighting styles: the moves and how they are done. The same file runs on the PC and on the PS Vita
-- (Lua 5.0, no text functions). Nothing in here waits; what differs between the two comes in through COMBAT.start(env):
-- me() can() attack() onGround(p) normal() notify(s) missions() = true while the game's own mission runs.
-- Optional: flow() = true switches the combo system on, comboEnd(hits, damage) hears about every finished combo,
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

-- Fighters from other games. The inputs (see special), strength and order of their moves follow their own games: Kazuya, Ryu and
-- Captain Falcon as in Smash Bros. Ultimate (ultimateframedata.com), Jin and Heihachi as in Tekken 8 (wavu.wiki). Their movements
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
}
local function m(anim, act, hurt, name, more)
	local a = ANIM[anim]
	local t = {a[1], a[2], a[3], a[4], a[5], act = act, hurt = hurt, name = name}
	for k, v in pairs(more or {}) do t[k] = v end
	return t
end
local SPARK, FIRE, BLAST = "ElectricalSpark01", "TorchImpact", "BottleRocketExplosion"
local function guest(name, third, heavy, ground, special)
	special.air = special.air or {m("left", "launch", 2), m("right", "launch", 2), m("kick", "fall", 7)}
	table.insert(COMBAT.STYLES, table.getn(COMBAT.STYLES), {name = name, groups = {"Boxing", "P_Striker", "Nemesis", "G_Striker"}, reach = 1.2,
		light = {m("left"), m("right"), third}, heavy = heavy, ground = m(ground), special = special})
end
guest("Mishima (Kazuya)", m("cross"), m("straight", "crumple", 8, "Demon God Fist"), "punch", {
	wind = m("upper", "launch", 9, "Wind God Fist"), electric = m("upper", "launch", 13, "Electric Wind God Fist", {spark = true, fx = SPARK}),
	demon = m("low", "trip", 5, "Spinning Demon", {follow = "hook"}), hook = m("cross", "fall", 10, "Left hook"), sweep = m("low", "trip", 6, "Sweep"),
	tomb = m("upper", "launch", 11, "Tombstone Crusher"), splits = m("thrust", "fall", 11, "Splits kick"), tornado = m("kick", "fall", 9, "Flash Tornado")})
guest("Jin Kazama", m("thrust"), m("straight", "crumple", 10, "Suigetsu Strike"), "punch", {
	wind = m("upper", "launch", 10, "Wind Hook Fist"), electric = m("upper", "launch", 13, "Electric Wind Hook Fist", {spark = true, fx = SPARK}),
	demon = m("upper", "launch", 11, "Thrusting Uppercut"), sweep = m("low", "trip", 6, "Right Sweep"), tomb = m("upper", "launch", 7, "Crouching Uppercut"),
	splits = m("thrust", "fall", 10, "Left Axe Kick"), tornado = m("kick", "fall", 11, "Spinning Sidekick")})
guest("Heihachi Mishima", m("cross"), m("straight", "fall", 13, "Demon Breath"), "stomp", {
	wind = m("upper", "launch", 10, "Wind God Fist"), electric = m("upper", "launch", 13, "Electric Wind God Fist", {spark = true, fx = SPARK}),
	demon = m("straight", "fall", 15, "Thunder God Fist", {fx = SPARK}), sweep = m("low", "trip", 10, "Eishomon"), tomb = m("upper", "launch", 9, "Ascension Upper"),
	splits = m("thrust", "launch", 11, "Left Splits Kick"), tornado = m("kick", "fall", 11, "Otoko Geri")})
guest("Ryu", m("cross"), m("straight", "crumple", 9, "Focus Attack"), "punch", {
	wind = m("straight", "fall", 7, "Hadouken", {shot = SPARK, fx = BLAST}), electric = m("straight", "fall", 10, "Shakunetsu Hadouken", {shot = FIRE, fx = BLAST}),
	demon = m("upper", "launch", 13, "Shoryuken", {safe = true}), sweep = m("low", "trip", 5, "Low kick"), tomb = m("hook", "fall", 10, "Heavy hook"),
	splits = m("thrust", "fall", 13, "Joudan Sokutou Geri"), tornado = m("kick", "fall", 10, "Tatsumaki Senpukyaku"),
	air = {m("left", "launch", 2), m("right", "launch", 2), m("upper", "fall", 10, "Shoryuken")}})
guest("Captain Falcon", m("knee"), m("straight", "fall", 22, "Falcon Punch", {delay = 450, fx = BLAST, say = "FALCON PUNCH!"}), "stomp", {
	wind = m("hook", "launch", 8, "Raptor Boost", {fx = FIRE}), demon = m("thrust", "fall", 12, "Falcon Kick", {fx = FIRE}), sweep = m("low", "trip", 8, "Low kick"),
	tomb = m("upper", "launch", 11, "Falcon Dive", {fx = FIRE}), splits = m("knee", "fall", 15, "Knee Smash", {fx = SPARK}),
	tornado = m("kick", "fall", 10, "Roundhouse"), air = {m("left", "launch", 2), m("right", "launch", 2), m("knee", "fall", 14, "Knee Smash", {fx = SPARK})}})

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
-- The auto combo: "Tap" chooses the best next move for every tap, "Full" does the whole row after one tap, as long as it hits.
-- Stick back or a held button ends it.
local AUTO, AUTO_MISSION = {"L1", "L2", "launcher", "air1", "air2", "air3"}, {"L1", "L2", "finisher"}
local AUTO_GUEST = {"L1", "L2", "wind", "air1", "air2", "air3"}
local function autoOf(st)
	local w = st.special and st.special.wind
	if w and w.act == "launch" then return AUTO_GUEST end
	return AUTO
end
local FAR, SHOT, STEP_MS = 3, 11, 170 -- how far away (metres) an opponent may be, and how long Jimmy takes to step in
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
	local ok, v = pcall(PedIsPlaying, p, tree, true)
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
local function flow() return E.flow and E.flow() end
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
local function like(mv, act, hurt, label)
	return {mv[1], mv[2], mv[3], mv[4], mv[5] or 420, act = act, hurt = hurt, label = label, finish = true}
end
local ID = {L = "L1", LL = "L2", LLL = "L3", H = "heavy", LH = "launcher", LLH = "finisher", LLLH = "stunner"}
local KEYS = {}
for k, id in pairs(ID) do KEYS[id] = k end
local function flowOf(st)
	local fl = st.flow
	if not fl then
		fl = {LH = UPPER, LLH = like(st.heavy, "fall", 6, "Finisher"), LLLH = like(st.heavy, "crumple", 6, "Stunner"), H = st.heavy,
			L = st.light[1], LL = st.light[2], LLL = st.light[3], counter = like(st.heavy, "crumple", 9, "Counter")}
		st.flow = fl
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
	local mv, id = fl[F.keys], ID[F.keys]
	if heavy then F.keys = "" end
	return mv, id
end
local function choose(st, p, now, heavy, press)
	local sp = st.special
	if flow() then sp = flowOf(st) end
	local air = F.air
	if air and (air.p ~= p or now > air.till) then air, F.air = nil, nil end
	if sp and air then -- still in the air after a launcher: up to three more blows
		F.keys = ""
		air.n = air.n + 1
		F.step = 0
		local n = math.min(air.n, 3)
		return sp.air[n], true, "air" .. n
	end
	if p and E.onGround(p) and not press.script then F.step = 0 return st.ground end
	local mv, id = nil, nil
	if st.special and not press.script then mv, id = special(st.special, press, heavy) end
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
local function node(mv) try(PedSetActionNode, E.me(), "/Global/" .. mv[1] .. (mv[4] or "/Offense/") .. mv[2], "Act/Anim/" .. mv[1] .. ".act") end
local function go(now)
	local s = F.start
	local mv = s.mv
	node(mv)
	F.start = nil
	F.last, F.next, F.tree, F.stuck = now, now + mv[3], mv[1], now + mv[3] + 1500
	F.check = {mv = mv, t = now + 70, n = 0}
	F.blow = nil
	if s.p and (mv.act or flow()) then
		F.blow = {mv = mv, id = s.id, follow = s.follow, p = s.p, air = s.air, from = now + 80, t = now + (mv.act and mv[5] or mv[3] - 30), was = plays(s.p, HIT), hp = num(PedGetHealth, s.p)}
		if mv.spark or mv.safe then F.hp, F.hpT = num(PlayerGetHealth), now + mv[5] end
		if mv.shot then F.blow.from = F.blow.t end
	end
end
-- the next move of a row that is played by itself: the auto combo, or a demonstration
local function scripted(st, p, now)
	local s = F.script
	local id = s.ids[s.k]
	s.k = s.k + 1
	if F.air and (F.air.p ~= p or now > F.air.till) then F.air = nil end
	if F.air or id == "air1" or id == "air2" or id == "air3" then
		if not F.air then F.script = nil return nil end -- he was not thrown into the air after all
		return choose(st, p, now, false, {script = true, x = 0, y = 0, t = now})
	end
	F.keys = ""
	if KEYS[id] then
		F.keys = KEYS[id]
		local mv = flowOf(st)[F.keys]
		if id ~= "L1" and id ~= "L2" and id ~= "L3" then F.keys = "" end
		return mv, nil, id
	end
	return st.special and st.special[id], nil, id
end
local function plain(q) -- a tap without the stick, for a style with special moves
	if q.heavy then return false end
	return not F.style.special or not special(F.style.special, q, false)
end
local function autoRow(now, q)
	if q.script then return F.script ~= nil end
	local auto = E.auto and flow() and E.auto()
	if not auto or auto == "Off" or not plain(q) or F.counter and now < F.counter then F.script = nil return false end
	local s = F.script
	if not s or s.demo or not s.ids[s.k] or now > F.last + 1300 then
		local ids = autoOf(F.style)
		if E.missions() then ids = AUTO_MISSION end
		F.script = {ids = ids, k = 1}
	end
	F.script.full = auto == "Full"
	return true
end
-- false = not now (the press stays in the queue for a moment)
local function strike(now, q)
	local sp = F.style.special
	local shot = sp and not q.script and special(sp, q, q.heavy)
	if shot and not shot.shot then shot = nil end
	local p = opponent(shot and SHOT)
	if not E.can() then return false end
	local mv, air, id
	local lying = p and E.onGround(p) and not (F.air and F.air.p == p)
	if q.script and not F.script then return true end -- the row ended in the meantime
	if not p then -- nobody there: the same moves, into the air (never the game's own punch)
		if q.script then F.script = nil return true end
		mv, air, id = choose(F.style, nil, now, q.heavy, q)
	elseif autoRow(now, q) and not lying then mv, air, id = scripted(F.style, p, now)
	elseif lying and q.script then F.script = nil return true
	else mv, air, id = choose(F.style, p, now, q.heavy, q) end
	if not mv then return true end -- the game's own move goes on
	if mv.say then E.notify(mv.say) end
	F.start = {mv = mv, id = id, p = p, air = air, wait = mv.delay and now + mv.delay, t = now + STEP_MS + (mv.delay or 0), last = now}
	if p then try(PedFaceObjectNow, E.me(), p, 2) end
	return true
end
-- towards the opponent until the move can reach: locked on, Jimmy keeps a distance from which the moves hit nothing
local function stepIn(now)
	local s = F.start
	if not s.p then return go(now) end
	local want = F.style.reach or 1.4
	local d = distance(s.p)
	if not yes(PedIsValid, s.p) or d > (s.mv.shot and SHOT or FAR) + 1 then F.start = nil return end
	if s.mv.shot then return go(now) end -- from where he stands
	if d <= want + 0.05 or now >= s.t or not E.can() then return go(now) end
	local part = math.min(d - want, 9 * (now - s.last) / 1000) / d
	s.last = now
	if part <= 0 then return end
	local ok, px, py = try(PedGetPosXYZ, s.p)
	if not ok or not px then return go(now) end
	local x, y, z = PlayerGetPosXYZ()
	try(PlayerSetPosSimple, x + (px - x) * part, y + (py - y) * part, z)
end
local function hurt(p, n)
	local hp, max = num(PlayerGetHealth), num(PedGetMaxHealth, E.me())
	if hp and max and hp < max * 0.3 then n = n * 1.5 end -- rage
	try(PedApplyDamage, p, n)
end
local function finished()
	local c = F.combo
	F.combo = nil
	if c and E.comboEnd then E.comboEnd(c.n, math.floor(c.dmg + 0.5)) end
end
local function count(now, b)
	if not flow() then return end
	local c = F.combo or {n = 0, dmg = 0}
	F.combo = c
	c.n, c.t = c.n + 1, now
	if b.hp then c.dmg = c.dmg + math.max(0, b.hp - (num(PedGetHealth, b.p) or b.hp)) end
	if b.mv.label or b.mv.name then c.label, c.labelT = b.mv.label or b.mv.name, now end
	F.next = math.min(F.next, now + CANCEL_MS)
	if E.landed and b.id then E.landed(b.id) end
	local s = F.script
	if s and b.follow and s.ids[s.k] == b.id then s.k = s.k + 1 end
	if s and s.full and s.ids[s.k] and not b.mv.follow and not F.queued then F.queued = {script = true, at = now, t = now, x = 0, y = 0} end
end
local function land(now, seen)
	local b = F.blow
	if not b.mv.act then -- an ordinary move: the game does the rest
		F.blow = nil
		if seen and not plays(b.p, HIT .. "/Standing/BlockHits") then count(now, b) elseif F.script and F.script.full then F.script = nil end
		return
	end
	local p, mv = b.p, b.mv
	F.blow = nil
	if mv.shot and not b.flew then -- the fireball leaves his hands
		local x, y, z = PlayerGetPosXYZ()
		F.ball = {b = b, x = x, y = y, z = z + 1.1, t = now, till = now + 1500, fx = 0}
		return
	end
	if not yes(PedIsValid, p) or yes(PedIsDead, p) or not b.flew and (distance(p) > 2 or plays(E.me(), HIT)) then return end
	if plays(p, HIT .. "/Standing/BlockHits") and not mv.spark then return end -- blocked; the electric goes through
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
	if mv.act == "launch" then
		local n = 0
		if b.air and F.air then n = F.air.n end
		F.air = {p = p, n = n, till = now + 1000}
	else F.air = nil end
	if mv.follow then F.start = {mv = F.style.special[mv.follow], id = mv.follow, follow = true, p = p, t = now + 350, last = now, wait = now + 250} F.next = now + 900 end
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
function COMBAT.start(env) E = env end
function COMBAT.tree() return F.stuck and F.tree end -- the fighter whose move Jimmy is in right now
function COMBAT.find(name) for i, st in ipairs(COMBAT.STYLES) do if st.name == name then return st, i end end end
function COMBAT.use(st) F.style, F.step, F.queued, F.start, F.blow, F.air, F.check = st, 0, nil, nil, nil, nil, nil F.queued2, F.keys, F.script = nil, nil, nil end
function COMBAT.stop() F.script, F.queued, F.queued2, F.start, F.blow, F.air, F.keys = nil, nil, nil, nil, nil, nil, nil F.ball = nil end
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
	if off or not F.style or not F.style.light then F.queued2 = nil F.down, F.queued, F.start, F.blow, F.hp = nil, nil, nil, nil, nil return end
	readStick(now)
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
		if c.n >= 2 or plays(E.me(), "/Global/" .. c.mv[1]) or plays(E.me(), HIT) then F.check = nil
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
	if E.attack() then
		if not F.down then F.down, F.used, F.press = now, false, {t = now, x = F.sx, y = F.sy, flick = F.flick} F.flick = nil end
		if not F.used and now - F.down >= (F.combo and 220 or HOLD_MS) then F.press.heavy = true queue(now) end
	elseif F.down then
		if not F.used then queue(now) end
		F.down = nil
	end
	-- with a style on, Jimmy's own punches and kicks are stopped the moment they start. Grabs and everything else stay his own.
	if (plays(E.me(), VANILLA .. "Strikes") or plays(E.me(), VANILLA .. "GroundAttacks")) and E.can() then E.normal() end
	if F.start then
		if F.start.wait and now < F.start.wait then F.start.last = now else stepIn(now) end
	elseif F.queued and now >= F.next then
		-- a press from longer ago is forgotten
		if now - F.queued.at >= 500 or strike(now, F.queued) then
			F.queued, F.queued2 = F.queued2, nil
			if F.queued then F.queued.at = now end
		end
	end
end

-- ============================================================ the guide: every combo of a style, with what to press
local HOW = {L1 = {"Tap", "1st hit"}, L2 = {"Tap", "2nd hit"}, L3 = {"Tap", "3rd hit"}, heavy = {"Hold", "Heavy move"},
	launcher = {"Hold", "Launcher"}, finisher = {"Hold", "Finisher"}, stunner = {"Hold", "Stunner"},
	air1 = {"Tap", "Air hit"}, air2 = {"Tap", "Air hit"}, air3 = {"Tap", "Air finisher"}, wind = {"Flick, then tap"}, electric = {"Flick + tap at once"},
	sweep = {"Back + tap"}, demon = {"Flick, then hold"}, hook = {"(by itself)"}, tomb = {"Back + hold"}, splits = {"Up + hold"}, tornado = {"Side + hold"}}
local BASIC = {
	{"Basic combo", "L1", "L2", "L3"}, {"Heavy move", "heavy"}, {"Launcher", "L1", "launcher"}, {"Air combo", "L1", "launcher", "air1", "air2", "air3"},
	{"Finisher", "L1", "L2", "finisher"}, {"Stunner", "L1", "L2", "L3", "stunner"},
	{"The long one", "L1", "L2", "L3", "stunner", "L1", "launcher", "air1", "air2", "air3"},
}
local SLOTS = {"wind", "electric", "demon", "sweep", "tomb", "splits", "tornado"}
local DOES = {launch = "Throws them into the air: keep tapping.", fall = "Knocks them down.", trip = "Takes their legs away.", crumple = "Stuns them: the next combo can start at once."}
function COMBAT.how(st, id) -- what to press, what it is called
	local h = HOW[id]
	local sp = st and st.special
	local name = h[2]
	if id == "heavy" and st and st.heavy and st.heavy.name then name = st.heavy.name end
	if id == "air3" and sp and sp.air[3].name then name = sp.air[3].name end
	if sp and sp[id] then name = sp[id].name end
	return h[1], name
end
function COMBAT.list(st) -- {name, hit, hit, ...}
	local out = {}
	if not st or not st.light then return out end
	for _, t in ipairs(BASIC) do table.insert(out, t) end
	local sp = st.special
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
	return out
end
local PLAIN = {["Basic combo"] = "Safe and quick.", Launcher = DOES.launch, ["Air combo"] = "The last hit sends them away.", Finisher = "Knocks them away. Stronger the longer the combo is.",
	Stunner = DOES.crumple, ["The long one"] = "A stunner, and everything again.", ["Master class"] = "Two quick hits, then the electric."}
function COMBAT.explain(st, t) -- all the presses in one line, and what it does; the same again in one or two short lines
	local line, last, n = "", nil, 0
	for i = 2, table.getn(t) + 1 do
		local how = t[i] and HOW[t[i]][1]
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
	local sp = st.special
	local mv = sp and sp[t[2]] or t[2] == "heavy" and st.heavy
	local more
	local does = PLAIN[t[1]] or mv and DOES[mv.act] or "One strong blow."
	if mv and mv.shot then does = "A fireball: hits from up to eleven metres." end
	if mv and mv.spark then more = "Goes through a guard. Jimmy can't be hit until it lands." end
	if mv and mv.delay then does, more = "Hits harder than anything else.", "Keep holding: it takes a moment." end
	if more then return line, more .. " " .. does, does, more end
	return line, does, does
end
