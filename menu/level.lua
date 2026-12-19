-- BULLY MODERN - levels of the opponents, and the opponent in practice who copies the other fighters. The same file runs on the PC and on the PS Vita.
-- Everybody has a level: Jimmy's own, and more or less of it by the group he belongs to. It decides how much he can take, how hard he
-- hits and how often he sees an attack coming. Only somebody Jimmy fights or aims at is changed, never in missions, and he is put back
-- when one starts. BM.S.levels = Off / Normal / Hard
LEVELS = {MODES = {"Off", "Normal", "Hard"}}
local try, num, yes, is = BM.try, BM.num, BM.yes, BM.is
local JIMMY = 13
-- levels above or below Jimmy's, and how strong the group is apart from that
local GROUP = {Nerd = {-3, 0.8}, Student = {-2, 0.85}, Preppy = {0, 0.95}, Opponent = {0, 1}, Bully = {1, 1.1}, Jock = {2, 1.15}, Dropout = {2, 1.15}, Prefect = {3, 1.2},
	Greaser = {3, 1.25}, Police = {5, 1.35}}
local STEP = {Normal = {hp = 0.02, hit = 0.01}, Hard = {hp = 0.032, hit = 0.016}} -- more with every level
local L = {who = {}, t = 0}
local function between(v, a, b) return math.max(a, math.min(b, v)) end
local function mode() return STEP[BM.S.levels] end
local function entry(p)
	local name = STREET.name(p)
	local e = L.who[p]
	if e and (e.name ~= name or e.max and num(PedGetMaxHealth, p) ~= e.now) then e = nil end -- the number belongs to somebody else by now
	if not e then
		local g = GROUP[name] or GROUP.Opponent
		e = {name = name, luck = math.random(-1, 1), group = g}
		L.who[p] = e
	end
	if not e.max then e.level = between(LIFE.level() + e.group[1] + e.luck, 1, 60) end -- stays the same through a fight
	return e
end
function LEVELS.of(p) -- nil: no levels now
	if not mode() or not p or is(MissionActive) or STREET.mine(p) or not yes(PedIsValid, p) then return nil end
	return entry(p).level
end
function LEVELS.name(p) -- "LV 7  Greaser"
	local n = LEVELS.of(p)
	if n then return "LV " .. n .. "  " .. STREET.name(p) end
	return STREET.name(p)
end
function LEVELS.edge(p) -- how much better he reads Jimmy's attacks, in percent
	if not LEVELS.of(p) then return 0 end
	local e = entry(p)
	return between(math.floor((e.level - 4) * 0.4 + e.group[1] * 2), -6, 18)
end
function LEVELS.size(p) local e = L.who[p] return e and e.max and e.now / e.max or 1 end -- his health compared to before
local function apply(p)
	local e, s = entry(p), mode()
	if e.max then return end
	local max, hp = num(PedGetMaxHealth, p), num(PedGetHealth, p)
	if not max or max <= 0 or not hp or hp <= 0 then return end
	local n = e.level - 1
	e.max, e.now = max, math.floor(max * between(e.group[2] * (1 + s.hp * n), 0.7, 3) + 0.5)
	try(PedSetMaxHealth, p, e.now)
	try(PedSetHealth, p, math.max(1, math.floor(hp * e.now / max + 0.5)))
	e.now = num(PedGetMaxHealth, p) or e.now -- as the game has it
	try(PedSetDamageGivenMultiplier, p, 2, between((0.5 + e.group[2] / 2) * (1 + s.hit * n), 0.8, 2))
end
function LEVELS.undo() -- everybody as he was
	for p, e in pairs(L.who) do
		if e.max and yes(PedIsValid, p) and num(PedGetMaxHealth, p) == e.now then
			local hp = num(PedGetHealth, p) or 0
			try(PedSetMaxHealth, p, e.max)
			if hp > 0 and not yes(PedIsDead, p) then try(PedSetHealth, p, math.max(1, math.floor(hp * e.max / e.now + 0.5))) end
			try(PedSetDamageGivenMultiplier, p, 2, 1)
		end
	end
	L.who = {}
end
local function alive(p) return p and p >= 0 and p ~= BM.me and yes(PedIsValid, p) and not yes(PedIsDead, p) and (num(PedGetHealth, p) or 0) > 0 and not STREET.mine(p) end
function LEVELS.update(now)
	if L.last and now < L.last - 1000 then L = {who = {}, t = 0} end -- another save
	L.last = now
	if now < L.t then return end
	L.t = now + 300
	if not mode() or L.mode ~= BM.S.levels or is(MissionActive) then
		if next(L.who) then LEVELS.undo() end
		L.mode = BM.S.levels
		return
	end
	if BM.busy then return end -- the fight club and the practice have their own strength
	local aimed = num(PedGetTargetPed, BM.me)
	if alive(aimed) and (yes(PedIsInCombat, aimed) or yes(PedIsInCombat, BM.me)) then apply(aimed) end
	local x, y, z = PlayerGetPosXYZ()
	local t = {PedFindInAreaXYZ(x, y, z, 15)}
	table.remove(t, 1)
	for _, p in ipairs(t) do
		if alive(p) and yes(PedIsInCombat, p) and num(PedGetTargetPed, p) == BM.me then apply(p) end
	end
	for p in pairs(L.who) do if not yes(PedIsValid, p) then L.who[p] = nil end end
end

-- ============================================================ Mokujin: an opponent who fights like somebody else every round
-- foe.lua does his moves; here are the rounds and the moves he may use. env: ped() = who it is, again() = both back to their places,
-- shout(big, small, ms)
MOKUJIN = {}
local GROUPS = {"Boxing", "P_Striker", "Nemesis", "G_Striker", "Russell", "B_Striker"}
local FULL, DOWN = 260, 14
local M = {}
local function rowsOf(st) -- his combos, as lists of moves
	local rows = {}
	local own = st.strings
	local function grow(keys, row) -- every string to its end
		local mv = own[keys]
		if not mv then return false end
		table.insert(row, mv)
		local longer = false
		for _, k in ipairs({"L", "H"}) do
			local copy = {}
			for _, v in ipairs(row) do table.insert(copy, v) end
			if grow(keys .. k, copy) then longer = true end
		end
		if not longer then table.insert(rows, row) end
		return true
	end
	if own then for _, k in ipairs({"L", "f", "s", "F", "S"}) do grow(k, {}) end
	else
		table.insert(rows, {st.light[1], st.light[2], st.light[3]})
		table.insert(rows, {st.light[1], st.light[2], st.heavy})
	end
	local sp = st.special or st.basic or {}
	for _, k in ipairs({"wind", "demon", "sweep", "tomb", "splits", "tornado"}) do
		if sp[k] and not sp[k].shot then table.insert(rows, {sp[k]}) table.insert(rows, {st.light[1], sp[k]}) end
	end
	return rows
end
MOKUJIN.rowsOf = rowsOf
function MOKUJIN.on() return M.on end
function MOKUJIN.rows() return M.on and M.rows end
function MOKUJIN.who() return M.on and M.style and M.style.name end
function MOKUJIN.score() return M.won or 0, M.lost or 0, M.round or 0 end
function MOKUJIN.health() return M.hp or 100 end -- his, in percent
local function pick() -- anybody but the one before, the original Jimmy and the player's own style
	local may = {}
	for _, st in ipairs(COMBAT.STYLES) do if st.light and st ~= M.style and st.name ~= "My style" then table.insert(may, st) end end
	M.style = may[math.random(table.getn(may))]
	M.rows = rowsOf(M.style)
end
local function fight(p)
	try(PedIgnoreStimuli, p, false)
	try(PedSetStationary, p, false)
	try(PedSetPedToTypeAttitude, p, JIMMY, 0)
	try(PedAttack, p, BM.me, 3)
end
function MOKUJIN.fresh() -- a round begins
	local p = M.env.ped()
	pick()
	M.round, M.over, M.hp = (M.round or 0) + 1, nil, 100
	try(PedSetMaxHealth, p, FULL)
	try(PedSetHealth, p, FULL)
	try(PedSetMinHealth, p, DOWN - 4) -- he goes down by the count, not for good
	PlayerSetHealth(num(PedGetMaxHealth, BM.me) or 200)
	M.env.again()
	M.env.shout("ROUND " .. M.round, "Fights like: " .. M.style.name, 1800)
	M.from = GetTimer() + 1500
	try(PedSetStationary, p, true)
	M.ready = nil
end
function MOKUJIN.start(env)
	M = {on = true, env = env, push = 0}
	for _, g in ipairs(GROUPS) do try(LoadAnimationGroup, g) end
	MOKUJIN.fresh()
end
function MOKUJIN.stop() M = {} end
function MOKUJIN.skip() if M.on then MOKUJIN.fresh() end end -- somebody else, please
local KNOCKED = "/Global/HitTree/Standing/Melee/Generic/KNOCKDOWN/FRONTKNOCKDOWNHARD/front/front"
function MOKUJIN.update(now) -- every frame
	if not M.on then return end
	if M.over then if now > M.over then MOKUJIN.fresh() end return end
	if now < M.from then return end
	local p = M.env.ped()
	if not M.ready then M.ready = true fight(p) end
	local hp = num(PedGetHealth, p) or 0
	M.hp = between(math.floor((hp - DOWN) * 100 / (FULL - DOWN)), 0, 100)
	if hp <= DOWN then
		M.won, M.over = (M.won or 0) + 1, now + 2600
		try(PedClearObjectives, p)
		try(PedSetActionNode, p, KNOCKED, "Act/HitTree.act")
		M.env.shout("K.O.", "You beat " .. M.style.name, 2200)
		LIFE.earn(20)
	elseif (PlayerGetHealth() or 0) <= 14 then -- the practice keeps him at 12
		M.lost, M.over = (M.lost or 0) + 1, now + 2600
		try(PedClearObjectives, p)
		try(PedSetStationary, p, true)
		M.env.shout("K.O.", M.style.name .. " wins this one", 2200)
	elseif now > M.push then -- he never loses interest
		M.push = now + 1500
		if not yes(PedIsInCombat, p) then fight(p) end
	end
end
function MOKUJIN.fighting() return M.on and M.ready and not M.over end
