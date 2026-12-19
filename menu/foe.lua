-- BULLY MODERN for PS Vita - enemies that fight back, while the fighter controls are on: they step out of the way of an attack that Jimmy
-- keeps opening with, answer it, and every clique has its own attacks. Not in missions: those have fights of their own.
-- They use the same animations as Jimmy's styles, which are loaded already. Somebody whose own fighter isn't known is left alone,
-- because he could not be put back into it afterwards.
FOE = {LEVELS = {"Off", "Normal", "Hard"}}
local try, num, yes, is = BM.try, BM.num, BM.yes, BM.is
local m = COMBAT.m
local HIT, EVADE = "/Global/HitTree", "/Global/Nemesis/Defense/Evade/"
local LEVEL = {Normal = {base = 5, more = 17, most = 55, from = 2600, to = 4800, row = 2}, Hard = {base = 14, more = 24, most = 75, from = 1400, to = 2900, row = 3}}
local JAB, STRAIGHT, HOOK, CROSS, UPPER = m("left"), m("right"), m("hook"), m("cross"), m("upper")
local KICK, KNEE, LOW, THRUST, BIG = m("kick"), m("knee"), m("low"), m("thrust"), m("straight")
local CLIQUE = {Nerd = {{LOW}, {JAB, LOW}}, Jock = {{THRUST}, {STRAIGHT, BIG}, {HOOK}}, Greaser = {{KNEE}, {STRAIGHT, KICK}, {JAB, THRUST}}, Preppy = {{JAB, STRAIGHT, CROSS}, {JAB, HOOK}, {STRAIGHT, UPPER}},
	Bully = {{HOOK}, {STRAIGHT, THRUST}}, Dropout = {{LOW, CROSS}, {KNEE}}, Prefect = {{STRAIGHT, CROSS}, {UPPER}, {JAB, THRUST}}, Police = {{CROSS}, {STRAIGHT, HOOK}}}
local COPY = {base = 10, more = 18, most = 50, from = 500, to = 1500, row = 10} -- Mokujin in the practice (level.lua)
local ANY = {{STRAIGHT}, {JAB, CROSS}, {THRUST}}

local W = {seen = {}, nextT = 0} -- act = somebody who does something now; back = who has to be put back into his own moves
local function valid(p) return p and yes(PedIsValid, p) and not yes(PedIsDead, p) and (num(PedGetHealth, p) or 0) > 0 end
local function plays(p, tree) return yes(PedIsValid, p) and yes(PedIsPlaying, p, tree, true) end
function FOE.distance(p)
	local x, y, z = PlayerGetPosXYZ()
	local ok, px, py, pz = pcall(PedGetPosXYZ, p)
	if not ok or not px or math.abs(pz - z) > 1.5 then return 1000 end
	return math.sqrt((px - x) * (px - x) + (py - y) * (py - y))
end
function FOE.near(r) -- who is after Jimmy, on his feet, and that close
	local x, y, z = PlayerGetPosXYZ()
	local t, out = {PedFindInAreaXYZ(x, y, z, r)}, {}
	table.remove(t, 1)
	for _, p in ipairs(t) do
		if p ~= BM.me and valid(p) and not STREET.mine(p) and yes(PedIsInCombat, p) and num(PedGetTargetPed, p) == BM.me and not yes(PedIsInAnyVehicle, p) and not BM.onGround(p)
			and FOE.distance(p) <= r then table.insert(out, p) end
	end
	return out
end
local function level()
	if MOKUJIN.on() then return MOKUJIN.fighting() and COPY or nil end
	if not COMBAT.advanced() or TRAIN.on() or is(MissionActive) then return nil end
	return LEVEL[BM.S.foes]
end
local function play(p, path, act) try(PedSetActionNode, p, path, act) end
local function act(p, mv) play(p, "/Global/" .. mv[1] .. (mv[4] or "/Offense/") .. mv[2], "Act/Anim/" .. mv[1] .. ".act") end
local function home(p, tree) -- back into his own moves, and on with the fight
	if not valid(p) or plays(p, HIT) or plays(p, "/Global/Actions/Grapples") then return end
	play(p, "/Global/" .. tree, "Act/Anim/" .. tree .. ".act")
	try(PedAttack, p, BM.me, 3)
end
local function stop(now)
	local a = W.act
	W.act = nil
	if a and a.last and valid(a.p) and (plays(a.p, "/Global/Nemesis") or plays(a.p, "/Global/" .. a.last)) then home(a.p, a.tree) end
end
local function begin(p, now, wait)
	local tree = STREET.treeOf(p, now)
	if not tree then return end
	local rows = MOKUJIN.rows() or CLIQUE[STREET.name(p)] or ANY
	W.act = {p = p, tree = tree, row = rows[math.random(table.getn(rows))], k = 1, t = now + (wait or 0)}
	return true
end

-- Jimmy starts an attack that is not part of a running combo. True: he got out of the way
function COMBAT.dodge(now, p, mv, id)
	local l = level()
	if not l or not valid(p) then return false end
	local key = mv.name or id or mv[2]
	local same = 0
	for i = table.getn(W.seen), 1, -1 do if W.seen[i] == key then same = same + 1 end end
	table.insert(W.seen, key)
	if table.getn(W.seen) > 4 then table.remove(W.seen, 1) end
	if mv.spark or mv.through or mv.shot or now < (W.calm or 0) or plays(p, HIT) or BM.onGround(p) or COMBAT.jumping() then return false end
	if math.random(100) > math.min(l.most, l.base + same * l.more + LEVELS.edge(p)) then return false end
	local tree = STREET.treeOf(p, now)
	if not tree then return false end
	W.calm = now + 1600
	stop(now)
	try(PedFaceObjectNow, p, BM.me, 2)
	play(p, EVADE .. "Back", "Act/Anim/Nemesis.act")
	if same >= 2 and now > (W.toldT or 0) then W.toldT = now + 20000 FIGHT.shout("DODGED", "Mix it up: the same attack gets easy to read", 1300)
	else FIGHT.shout("DODGED", "", 500) end
	begin(p, now, 420) -- and now he
	if W.act then W.act.last = "Nemesis" end
	return true
end

function FOE.update(now)
	if W.last and now < W.last - 1000 then W = {seen = {}, nextT = 0} end -- another save
	W.last = now
	local l = level()
	local a = W.act
	if a then
		if not l or not valid(a.p) then
			if not l then stop(now) else W.act = nil end
			return
		end
		if plays(a.p, HIT) or BM.onGround(a.p) or FOE.distance(a.p) > 3.2 and now > a.t then stop(now) return end -- Jimmy was faster
		if a.hitT and now >= a.hitT - 320 then -- the guard has to know, and only when the blow really is on its way
			if plays(a.p, "/Global/" .. a.last) then STREET.expect(a.p, a.hitT + 120) end
			a.hitT = nil
		end
		if now < a.t then return end
		local mv = a.row[a.k]
		if not mv or a.k > l.row then
			stop(now)
			W.nextT = now + math.random(l.from, l.to)
			return
		end
		mv = mv.alt or mv -- Jimmy's own moves are for him alone
		try(PedFaceObjectNow, a.p, BM.me, 2)
		act(a.p, mv)
		local at = mv[5] or math.floor(mv[3] * 0.45) -- when it lands; the moves of Bully's own fighters don't say
		a.last, a.k, a.hitT, a.t = mv[1], a.k + 1, now + at, now + math.min(mv[3], at + 330)
		return
	end
	if l == COPY and W.nextT > now + 120 then -- his own punches are not what he is here for
		for _, p in ipairs(FOE.near(2.4)) do local t = STREET.treeOf(p, now) if t and plays(p, "/Global/" .. t .. "/Offense") then W.nextT = now end end
	end
	if not l or now < W.nextT then return end
	W.nextT = now + 250
	if STREET.threat(now) and l ~= COPY or plays(BM.me, HIT) or plays(BM.me, "/Global/Actions/Grapples") then return end
	local list = FOE.near(2.1)
	if not list[1] then return end
	local p = list[math.random(table.getn(list))]
	if plays(p, HIT) then return end
	W.nextT = now + math.random(l.from, l.to)
	begin(p, now)
end
