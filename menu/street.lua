-- BULLY MODERN - street life: bribes, Jimmy's crew, smarter authorities and people, speedometer, car tuning, crashes.
-- The same file runs on the PC and on the PS Vita (Lua 5.0, and no text functions: the Vita has hardly any).
-- Nothing in here waits; STREET.update(now) is called every frame. What differs between the two versions comes in
-- through STREET.start(env): me() S notify(s) free() hold() sit() lesson() cross() tune(row, top, power, grip, brakes, steering).
STREET = {speed = 0, hp = 100, discount = 1}
STREET.DEFAULTS = {st_talk = true, st_smart = "Smart", st_people = true, st_crash = true, st_speedo = "km/h", st_guard = "Off", st_dodge = true, st_reverse = true, st_ride = true, st_dorm = true, st_handling = "Modern",
	t_top = 1, t_acc = 1, t_grip = 1, t_brake = 1, t_steer = 1}
STREET.SMART = {"Off", "Smart", "Hard"}
STREET.GUARDS = {"Off", "Dodge", "Parry", "Both"}
STREET.UNITS = {"km/h", "mph", "Off"}
STREET.STEPS = {1, 1.1, 1.2, 1.35, 1.5, 1.75, 2, 0.75}
STREET.PRESETS = {{"Standard", 1, 1, 1, 1, 1}, {"Street", 1.1, 1.2, 1.1, 1.2, 1}, {"Sport", 1.2, 1.35, 1.2, 1.35, 1.1},
	{"Race", 1.35, 1.75, 1.35, 1.5, 1.1}, {"Drift", 1.1, 1.5, 0.75, 1, 1.2}, {"Weighty", 1, 1.1, 0.75, 1, 0.75}}
STREET.PAINT = {{"Black", 0}, {"White", 1}, {"Silver", 77}, {"Red", 14}, {"Dark red", 12}, {"Orange", 26}, {"Yellow", 6}, {"Green", 46},
	{"Bright blue", 7}, {"Dark blue", 53}, {"Purple", 5}}

local E, S
local ALL_STUDENTS = {[1] = "Nerd", [2] = "Jock", [3] = "Dropout", [4] = "Greaser", [5] = "Preppy", [6] = "Student", [11] = "Bully"}
local PREFECT, COP, JIMMY = 0, 7, 13
-- row of each vehicle in the game's handling table, by model
local ROW = {[272] = 88, [273] = 89, [274] = 90, [275] = 97, [276] = 96, [277] = 85, [278] = 86, [279] = 91, [280] = 92, [281] = 93,
	[282] = 94, [283] = 87, [284] = 60, [286] = 61, [288] = 62, [289] = 59, [290] = 61, [291] = 64, [292] = 61, [293] = 61,
	[294] = 61, [295] = 65, [296] = 61, [297] = 64}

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
local function round(v) return math.floor(v + 0.5) end
local function alive(p) return p and yes(PedIsValid, p) and not yes(PedIsDead, p) and (num(PedGetHealth, p) or 1) > 0 end
local function far2(p, x, y) -- squared distance; huge when there is no position
	local ok, px, py = try(PedGetPosXYZ, p)
	if not ok or not px then return 1000000 end
	return (px - x) * (px - x) + (py - y) * (py - y)
end
local function kind(p) return num(PedGetFaction, p) or -1 end
local function authority(p) local k = kind(p) return k == PREFECT or k == COP end
local function adult(p) -- everybody who is not a student: prefects, police, teachers, townspeople
	return not ALL_STUDENTS[kind(p)]
end
local function trouble() return num(PlayerGetPunishmentPoints) or 0 end
local function busy(p) return yes(PedIsInCombat, p) end
local function target(p)
	local t = num(PedGetTargetPed, p)
	if t and t >= 0 then return t end
end
local function around(r)
	local x, y, z = PlayerGetPosXYZ()
	local t = {PedFindInAreaXYZ(x, y, z, r)}
	table.remove(t, 1)
	local out, me = {}, E.me()
	for _, p in ipairs(t) do
		if p ~= me and table.getn(out) < 16 and alive(p) then table.insert(out, p) end
	end
	return out, x, y, z
end

-- ============================================================ crew
local crew = {} -- in the order they follow: the game chains allies one behind the other
STREET.MAX = 3
local function follow(boss, p) -- the same for a boss who is gone: then Jimmy himself
	if not yes(PedIsValid, p) then return false end
	if not yes(PedIsValid, boss) then boss = E.me() end
	return try(PedRecruitAlly, boss, p), boss
end
local function inCrew(p) for i, c in ipairs(crew) do if c.ped == p then return i end end end
local function letGo(i, ambient)
	local c = crew[i]
	if not c then return end
	table.remove(crew, i)
	if yes(PedIsValid, c.ped) then
		try(PedDismissAlly, c.boss, c.ped)
		if c.att then try(PedSetPedToTypeAttitude, c.ped, JIMMY, c.att) end
		if ambient then try(PedMakeAmbient, c.ped) end
	end
	-- whoever followed the one that left now follows the one in front
	local nxt = crew[i]
	if nxt and yes(PedIsValid, nxt.ped) then
		try(PedDismissAlly, c.ped, nxt.ped)
		local _, boss = follow(c.boss, nxt.ped)
		nxt.boss = boss
	end
end
function STREET.name(p) -- for the bar over his health
	local k = kind(p)
	return ALL_STUDENTS[k] or k == PREFECT and "Prefect" or k == COP and "Police" or "Opponent"
end
function STREET.mine(p) return inCrew(p) ~= nil or p ~= nil and (p == STREET.friend or p == STREET.partner) end -- nobody to fight; partner: together.lua
function STREET.crewSize() return table.getn(crew) end
function STREET.dismiss(quiet)
	local n = table.getn(crew)
	for i = n, 1, -1 do letGo(i, true) end
	if not quiet then if n > 0 then E.notify("Your crew goes home") else E.notify("Nobody is with you") end end
end
local function recruit(p)
	if inCrew(p) then E.notify("Already in your crew") return end
	if table.getn(crew) >= STREET.MAX then E.notify("Your crew is full (" .. STREET.MAX .. ")") return end
	local name = ALL_STUDENTS[kind(p)]
	if not name then E.notify("They won't join you") return end
	if busy(p) and target(p) == E.me() then E.notify("Not while you are fighting") return end
	local att, cost = num(PedGetPedToTypeAttitude, p, JIMMY) or 2, 0
	if att <= 1 then E.notify(name .. " can't stand you") try(SoundPlayAmbientSpeechEvent, p, "ALLY_ORDER_REJECT") return end
	if att == 2 then cost = math.floor((500 + 250 * table.getn(crew)) * STREET.discount) end
	if (num(PlayerGetMoney) or 0) < cost then E.notify(name .. " wants $" .. cost / 100) return end
	local boss = E.me()
	if crew[1] then boss = crew[table.getn(crew)].ped end
	local joined
	joined, boss = follow(boss, p)
	if not joined then E.notify("They won't join you") return end
	if cost > 0 then try(PlayerAddMoney, -cost, false) try(SoundPlay2D, "BuyItem") end
	try(PedSetPedToTypeAttitude, p, JIMMY, 4)
	try(PedSetAllyAutoEngage, p, true)
	table.insert(crew, {ped = p, boss = boss, att = att, kind = kind(p)})
	if cost > 0 then E.notify(name .. " joins you for $" .. cost / 100) else E.notify(name .. " joins you") end
end
function STREET.join(p) -- somebody who comes along without being asked for money
	if table.getn(crew) >= STREET.MAX or inCrew(p) then return false end
	local att, boss = num(PedGetPedToTypeAttitude, p, JIMMY) or 2, E.me()
	if crew[1] then boss = crew[table.getn(crew)].ped end
	local joined
	joined, boss = follow(boss, p)
	if not joined then return false end
	try(PedSetPedToTypeAttitude, p, JIMMY, 4)
	try(PedSetAllyAutoEngage, p, true)
	table.insert(crew, {ped = p, boss = boss, att = att, kind = kind(p)})
	return true
end
function STREET.attack()
	local t = target(E.me())
	if table.getn(crew) == 0 then E.notify("Nobody is with you") return end
	if not t or not alive(t) or inCrew(t) then E.notify("Lock on to somebody first") return end
	for _, c in ipairs(crew) do if alive(c.ped) then try(PedAttack, c.ped, t, 3) end end
	E.notify("Crew: get them!")
end
local function runCrew(now)
	if table.getn(crew) == 0 then return end
	local me = E.me()
	local x, y, z = PlayerGetPosXYZ()
	local foe = target(me)
	if foe and (not busy(me) or inCrew(foe) or not alive(foe)) then foe = nil end
	for i = table.getn(crew), 1, -1 do
		local c = crew[i]
		if not yes(PedIsValid, c.ped) then letGo(i) E.notify("You lost somebody of your crew")
		elseif not alive(c.ped) then letGo(i, true) E.notify("One of your crew is knocked out")
		else
			local d = far2(c.ped, x, y)
			if d > 1600 and not yes(PlayerIsInAnyVehicle) and not busy(c.ped) and now > (c.moved or 0) then
				c.moved = now + 5000
				local h = PedGetHeading(me)
				try(PedSetPosXYZ, c.ped, x + math.sin(h) * (1.5 + i), y - math.cos(h) * (1.5 + i), z + 0.1)
			elseif foe and d < 400 and not busy(c.ped) and now > (c.sent or 0) then
				c.sent = now + 2500
				try(PedAttack, c.ped, foe, 3)
			end
		end
	end
end

-- ============================================================ bribes
local B = {paid = 0, lookAway = 0, refused = 0, friends = {}}
local function price(p)
	local base, per = 500, 1500
	if kind(p) == COP then base, per = 1000, 3000 end
	return math.floor((base + per * math.min(trouble(), 300) / 300) * (1 + 0.5 * B.paid) * STREET.discount / 100) * 100
end
local function bribe(p, now)
	if kind(p) ~= PREFECT and kind(p) ~= COP then E.notify("They can't be bought") return end
	if now < B.lookAway then E.notify("Already paid: they look the other way") return end
	if now < B.refused then E.notify("Not again so soon") return end
	local cost = price(p)
	if (num(PlayerGetMoney) or 0) < cost then E.notify("The bribe is $" .. cost / 100 .. " - not enough money") return end
	local chance = 90 - 12 * B.paid
	if kind(p) == COP then chance = chance - 10 end
	if math.random(100) > math.max(chance, 35) then
		B.refused = now + 20000
		try(PlayerSetPunishmentPoints, math.min(300, trouble() + 50))
		E.notify("Refused! That makes it worse")
		return
	end
	try(PlayerAddMoney, -cost, false)
	try(SoundPlay2D, "BuyItem")
	B.paid, B.paidT, B.lookAway = B.paid + 1, now, now + 45000
	try(PlayerSetPunishmentPoints, 0)
	try(AreaResetPunishmentAlertLevels)
	for _, q in ipairs((around(30))) do
		if authority(q) then
			try(PedClearObjectives, q)
			try(PedClearHasAggressed, q)
			if not B.friends[q] then B.friends[q] = num(PedGetPedToTypeAttitude, q, JIMMY) or 2 end
			try(PedSetPedToTypeAttitude, q, JIMMY, 3)
		end
	end
	E.notify("Paid $" .. cost / 100 .. ": they look the other way")
	if E.bribed then E.bribed() end
end
local function runBribe(now)
	if B.lookAway > 0 then
		if now < B.lookAway and B.lookAway - now < 60000 then
			if trouble() > 0 and trouble() < 200 then try(PlayerSetPunishmentPoints, 0) end -- serious mischief still counts
		else
			B.lookAway = 0
			for q, att in pairs(B.friends) do if yes(PedIsValid, q) then try(PedSetPedToTypeAttitude, q, JIMMY, att) end end
			B.friends = {}
		end
	end
	if B.paid > 0 and now - B.paidT > 300000 then B.paid, B.paidT = B.paid - 1, now end
end

-- ============================================================ one button for all of it
local function nearest(want, reach)
	local list, x, y = around(reach)
	local best, bestD
	for _, p in ipairs(list) do
		local d = far2(p, x, y)
		if d < reach * reach and (not bestD or d < bestD) and not yes(PedIsInAnyVehicle, p) and want(p) then best, bestD = p, d end
	end
	return best
end
function STREET.bribeNearest()
	if not E.free() then E.notify("Not right now") return end
	local p = nearest(authority, 6)
	if p then bribe(p, GetTimer()) else E.notify("No prefect or police officer close by") end
end
function STREET.recruitNearest()
	if not E.free() then E.notify("Not right now") return end
	local t = target(E.me())
	local x, y = PlayerGetPosXYZ()
	if not t or not alive(t) or inCrew(t) or far2(t, x, y) > 36 then t = nearest(function(p) return ALL_STUDENTS[kind(p)] and not inCrew(p) end, 6) end
	if t then recruit(t) else E.notify("No student close by") end
end
local function act(now)
	local p = nearest(authority, 4)
	if p and (trouble() > 0 or busy(p)) then bribe(p, now) return end
	local t = target(E.me())
	if t and alive(t) and busy(E.me()) and table.getn(crew) > 0 and not inCrew(t) then STREET.attack() return end
	STREET.recruitNearest()
end

-- ============================================================ smarter authorities and people
-- Everybody is adjusted once, when he comes near. Nobody sees through walls: what one officer sees, the others are
-- told (the place, not where Jimmy goes next), so hiding and changing direction still work.
local A = {done = {}, hurt = {}, order = {}, helped = 0}
local function sharpen(p, k, hard)
	if k == PREFECT or k == COP then
		if hard then
			try(PedOverrideStat, p, 3, 22) try(PedOverrideStat, p, 12, 70) try(PedOverrideStat, p, 13, 50) try(PedOverrideStat, p, 20, 108)
		else
			try(PedOverrideStat, p, 3, 17) try(PedOverrideStat, p, 12, 50) try(PedOverrideStat, p, 13, 35)
		end
	end
end
local function steady(p, k) -- gang members defend themselves a little better
	if ALL_STUDENTS[k] and k ~= 6 then try(PedOverrideStat, p, 12, 40) try(PedOverrideStat, p, 13, 30) end
end
local function runPeople(now)
	local smart, hard = S.st_smart ~= "Off", S.st_smart == "Hard"
	if not smart and not S.st_people then return end
	local me = E.me()
	local list, x, y = around(25)
	local pts, seen, done = trouble(), false, {}
	local info = {}
	for _, p in ipairs(list) do
		local k = kind(p)
		info[p] = k
		local want = S.st_smart
		if A.done[p] == want .. k then done[p] = A.done[p]
		else
			done[p] = want .. k
			if smart then sharpen(p, k, hard) end
			if S.st_people then steady(p, k) end
		end
		if smart and pts > 0 and (k == PREFECT or k == COP) and not seen then
			if (busy(p) and target(p) == me) or yes(PedCanSeeObject, p, me, 3) then seen = true end
		end
	end
	A.done = done
	if now < B.lookAway then A.x = nil return end
	if seen then A.x, A.y, A.seenT = x, y, now local _, _, pz = PlayerGetPosXYZ() A.z = pz end
	local memory = 9000
	if hard then memory = 20000 end
	if smart and A.x and pts >= 50 and now - A.seenT < memory then
		local sent = 0
		for _, p in ipairs(list) do
			local k = info[p]
			if (k == PREFECT or k == COP) and not busy(p) and not yes(PedIsInAnyVehicle, p) and now > (A.order[p] or 0) and sent < 3
				and target(p) ~= me and far2(p, A.x, A.y) > 9 then
				A.order[p], sent = now + 4000, sent + 1
				try(PedMoveToXYZ, p, 2, A.x, A.y, A.z)
			end
		end
	elseif A.x and now - (A.seenT or 0) >= memory then A.x, A.order = nil, {} end
	if not S.st_people then return end
	-- friends step in, and somebody who is badly beaten may run
	local victim, vk
	for _, p in ipairs(list) do
		if not inCrew(p) and ALL_STUDENTS[info[p]] and busy(p) and target(p) == me then
			local hp, max = num(PedGetHealth, p), num(PedGetMaxHealth, p)
			if hp and max and max > 0 and max <= 250 * (LEVELS and LEVELS.size(p) or 1) and hp < max * 0.2 and not A.hurt[p] then
				A.hurt[p] = true
				if math.random(100) <= 40 then try(PedFlee, p, me) end
			end
			victim, vk = p, info[p]
		end
	end
	if not next(list) then A.hurt = {} end
	if victim and now > A.helped then
		local foeSide, mySide
		for _, p in ipairs(list) do
			if p ~= victim and not inCrew(p) and not busy(p) and far2(p, x, y) < 144 and not yes(PedIsInAnyVehicle, p) then
				local att = num(PedGetPedToTypeAttitude, p, JIMMY) or 2
				if info[p] == vk and vk ~= 6 and att <= 2 and not foeSide then foeSide = p end
				for _, c in ipairs(crew) do if c.kind == info[p] and c.kind ~= 6 and c.kind ~= vk and att >= 2 and not mySide then mySide = p end end
			end
		end
		if foeSide or mySide then A.helped = now + 7000 end
		if foeSide then try(PedAttack, foeSide, me, 3) end
		if mySide then try(PedAttack, mySide, victim, 3) E.notify("Friends of your crew help you") end
	end
end

-- ============================================================ auto defence (cheat): dodge or parry what comes in
-- Every fighter in the game has an action tree of his own with all his attacks below "Offense", so an attack is seen
-- the moment it begins. The dodges and the counter are moves of Gary's that use Jimmy's own animations.
local TREES = {"B_Striker_A", "G_Melee_A", "G_Ranged_A", "G_Striker_A", "G_Grappler_A", "G_Johnny", "J_Melee_A", "J_Striker_A", "J_Grappler_A",
	"J_Damon", "J_Ted", "J_Mascot", "N_Striker_A", "N_Striker_B", "N_Ranged_A", "N_Earnest", "P_Striker_A", "P_Striker_B", "P_Grappler_A",
	"DO_Striker_A", "DO_Melee_A", "DO_Grappler_A", "DO_Edgar", "GS_Male_A", "GS_Female_A", "GS_Fat_A", "CV_Male_A", "CV_Female_A", "CV_OLD",
	"TE_Female_A", "LE_Orderly_A", "Authority", "BOSS_Russell", "BOSS_Darby", "Russell_102", "Nemesis", "3_05_Norton", "TO_Siamese"}
local DODGES = {"Right/Right", "Left/Left", "Back"}
local D = {tree = {}, was = {}, nextT = 0, listT = 0, list = {}}
local function plays(p, node) return yes(PedIsValid, p) and yes(PedIsPlaying, p, node, true) end -- the Vita game crashes on somebody who is gone
local function attacking(p, now)
	local t = D.tree[p]
	if not t or now > t.t then -- which fighter is he? (again now and then: it can change)
		local name
		if t and t.name and plays(p, "/Global/" .. t.name) then name = t.name end
		if not name then for _, n in ipairs(TREES) do if plays(p, "/Global/" .. n) then name = n break end end end
		t = {name = name, t = now + 1000}
		if not name then t.t = now + 300 end
		D.tree[p] = t
	end
	return t.name and plays(p, "/Global/" .. t.name .. "/Offense")
end
local function canGuard(me)
	if yes(PlayerIsInAnyVehicle) or yes(MinigameIsActive) or (yes(MissionActive) and E.lesson()) then return false end
	return not plays(me, "/Global/HitTree") and not plays(me, "/Global/Actions/Grapples") and not plays(me, "/Global/BoxingPlayer")
		and not plays(me, "/Global/WrestlingACT")
end
-- Grabs: dodged, never parried. An attempt is one of the attacker's own moves or the game's common grapple. Once he has hold of Jimmy there is
-- a short moment to break free. Prefects and police too, before they get him busted: they end up on the floor (st_reverse).
local GRAPPLE = "/Global/Actions/Grapples"
local PARRY_MS = 260 -- a guard that goes up this late is a parry
local FREE_MS, GRIP_MS = 900, 1400 -- prefects, police and other grown-ups: Jimmy can turn their grip around for a little longer
local function throw(p, now) -- what the grown-up gets for it: on the floor, and Jimmy is free
	D.downP, D.downT = p, now + 250
	try(PedSetGrappleTarget, E.me(), nil)
	try(PedSetGrappleTarget, p, nil)
	E.notify("Reversed!")
end
local function dodgeBack(me) try(PedSetActionNode, me, "/Global/Nemesis/Defense/Evade/Back", "Act/Anim/Nemesis.act") end
local function breakFree(me, now, byHand)
	if not plays(me, GRAPPLE) then D.heldT, D.heldBy, D.grown = nil, nil, nil return false end
	if not D.heldT then
		D.heldT = now
		local by = D.tryBy and now - D.tryT < 900 and alive(D.tryBy) and D.tryBy
		if not by then -- nobody was seen coming: whoever is holding him
			local x, y = PlayerGetPosXYZ()
			for _, q in ipairs(D.list) do if alive(q) and not inCrew(q) and far2(q, x, y) < 4 and plays(q, GRAPPLE) and target(q) == me then by = q break end end
		end
		if by and (S.st_reverse or not authority(by)) then
			D.heldBy, D.grown = by, adult(by)
			if D.grown and byHand and now > (D.toldT or 0) then D.toldT = now + 60000 E.notify("X: reverse the grab!") end
		end
	end
	local p, ms = D.heldBy, FREE_MS
	if D.grown then ms = GRIP_MS end
	if not p or now - D.heldT > ms then return true end
	if byHand and (not D.press or now - D.press > 350) then return true end
	D.press, D.heldBy = nil, nil
	try(PedSetActionNode, p, "/Global/HitTree/Standing/BlockHits/Breaker/Breaker", "Act/HitTree.act")
	if D.grown and S.st_reverse then throw(p, now) end
	dodgeBack(me)
	D.hp, D.hpT = num(PlayerGetHealth), now + 650
	D.stuck, D.nextT = now + 1500, now + 700
	return true
end
function STREET.expect(p, till) D.sure = {p = p, t = till} end -- he hits Jimmy any moment now
function STREET.treeOf(p, now) attacking(p, now) return D.tree[p] and D.tree[p].name end -- the fighter he is
function STREET.threat(now) return D.tryBy ~= nil and now - D.tryT < 120 end -- somebody is attacking Jimmy right now
local function runGuard(now)
	-- with the cheat off he can still dodge by hand: Cross, just when a punch or kick comes
	local byHand = S.st_guard == "Off"
	local held = E.guard and E.guard() -- fighter controls: how long he has been guarding, in ms
	if byHand and not S.st_dodge and not held and not D.hp and not D.stuck then return end
	local me = E.me()
	if byHand then
		local c = E.cross and E.cross()
		if c and not D.cross then D.press = now end
		D.cross = c
	end
	if D.hp then -- a hit that lands while he dodges or parries does not count
		local hp = num(PlayerGetHealth)
		if hp and hp > 0 and hp < D.hp then try(PlayerSetHealth, D.hp) end
		if now > D.hpT then D.hp = nil end
	end
	if D.block then -- behind his guard: a blow doesn't throw him back
		if now > D.block then D.block = nil
		elseif plays(me, "/Global/HitTree") and not plays(me, "/Global/HitTree/Standing/BlockHits") then
			try(PedSetActionNode, me, "/Global/Player", "Act/Player.act")
		end
	end
	if D.stuck and now > D.stuck then -- a move that never ended by itself
		D.stuck = nil
		if plays(me, "/Global/Nemesis") and COMBAT.tree() ~= "Nemesis" then try(PedSetActionNode, me, "/Global/Player", "Act/Player.act") end
	end
	if D.downP and now > D.downT then
		if alive(D.downP) then try(PedSetActionNode, D.downP, "/Global/HitTree/Standing/Melee/Generic/KNOCKDOWN/FRONTKNOCKDOWNHARD/front/front", "Act/HitTree.act") end
		D.downP = nil
	end
	if D.hitT and now > D.hitT then -- the counter, once the attacker staggers
		D.hitT = nil
		if canGuard(me) and (num(PedGetWeapon, me) or -1) == -1 then
			try(PedSetActionNode, me, "/Global/Nemesis/Offense/Short/Strikes/HeavyAttacks/HeavyPunch1/Release", "Act/Anim/Nemesis.act")
			D.stuck = now + 1500
		end
	end
	if now >= D.listT then -- who is close; the attacks themselves are looked for every frame
		D.listT = now + 200
		local tree, was = {}, {}
		D.list = around(3.5)
		for _, p in ipairs(D.list) do tree[p], was[p] = D.tree[p], D.was[p] end
		D.tree, D.was = tree, was
	end
	local from, close, count = nil, nil, 0
	local x, y = PlayerGetPosXYZ()
	local grab = false
	for _, p in ipairs(D.list) do
		local hits, reach = false, false
		if not inCrew(p) and alive(p) then
			local t = target(p)
			if byHand then hits = t == me and busy(p) and attacking(p, now)
			elseif (not t or t == me) and attacking(p, now) then hits = true end
			if D.sure and D.sure.p == p and now < D.sure.t then hits = true end -- foe.lua says so
			if hits and D.tree[p] and D.tree[p].name then -- his own way to grab
				local own = "/Global/" .. D.tree[p].name .. "/Offense/"
				reach = plays(p, own .. "Short/Grapples") or plays(p, own .. "Medium/Grapples")
			end
			if not hits and (not t or t == me) and busy(p) and plays(p, GRAPPLE) and not plays(me, GRAPPLE) then hits, reach = true, true end
		end
		if hits then
			D.was[p] = D.was[p] or now
			-- a new attack, or the next one of a combo
			local d = far2(p, x, y)
			if d < 7 then
				count = count + 1
				if not close or d < close then from, close, grab = p, d, reach end
			end
		else D.was[p] = nil end
	end
	if from then D.tryBy, D.tryT = from, now end
	if breakFree(me, now, byHand) then return end
	if not from or now < D.nextT or not canGuard(me) then return end
	if held and not grab then -- a grab goes through a guard
		if held <= PARRY_MS then -- just in time: thrown back, and the next attack is a counter
			try(PedFaceObject, me, from, 2, 0)
			try(PedSetActionNode, from, "/Global/HitTree/Standing/BlockHits/Breaker/Breaker", "Act/HitTree.act")
			D.hp, D.hpT, D.nextT, D.was[from] = num(PlayerGetHealth), now + 650, now + 500, nil
			if E.parried then E.parried(now, from) end
		else
			D.hp, D.hpT = math.max(1, (num(PlayerGetHealth) or 1) - 1), now + 450
			D.block, D.nextT = now + 450, now + 200
			if E.blocked then E.blocked(now) end
		end
		return
	end
	if byHand then
		if not S.st_dodge then return end
		if not D.press or now - D.press > 350 then return end
		D.press = nil
		if COMBAT.dodged then COMBAT.dodged(now) end
	elseif D.last == from and D.lastT == D.was[from] and now - D.nextT < 250 then return -- still the same attack
	end
	D.last, D.lastT = from, D.was[from]
	D.hp, D.hpT = num(PlayerGetHealth), now + 650
	if grab and S.st_reverse and count == 1 and adult(from) then -- the grab of a grown-up, in time: turned around
		try(PedFaceObject, me, from, 2, 0)
		try(PedSetActionNode, from, "/Global/HitTree/Standing/BlockHits/Breaker/Breaker", "Act/HitTree.act")
		dodgeBack(me)
		throw(from, now)
		D.stuck, D.nextT = now + 1500, now + 900
		return
	end
	if not grab and S.st_guard == "Parry" or not grab and (S.st_guard == "Both" and count == 1 and close < 3.2) then
		try(PedFaceObject, me, from, 2, 0)
		try(PedSetActionNode, from, "/Global/HitTree/Standing/BlockHits/Breaker/Breaker", "Act/HitTree.act")
		D.hitT, D.nextT = now + 120, now + 900
		D.was[from] = nil
	else
		D.turn = math.mod((D.turn or 0) + 1, 3)
		if count > 1 then D.turn = 2 end -- away from all of them
		try(PedSetActionNode, me, "/Global/Nemesis/Defense/Evade/" .. DODGES[D.turn + 1], "Act/Anim/Nemesis.act")
		D.stuck, D.nextT = now + 1500, now + 600
	end
end

-- ============================================================ vehicles: speed, tuning, crashes
local V = {}
-- Modern handling: {rows, field, value, absolute}; a value without "a" is a percent of the game's own (after the weights).
-- Fields of the handling table: 3 turn mass, 9 centre of mass height, 37 brake bias (front share), 40 traction loss,
-- 41 traction bias (front share), 44 suspension damping, 49 how much a crash damages the car.
STREET.HANDLING = {"Modern", "Classic"}
STREET.MODERN = {
	{{61, 64, 65, 62}, 3, 180},       -- a car turns like it weighs something: it no longer spins round on a flick of the stick
	{{61, 64, 65, 62}, 37, 0.62, true}, -- brakes like a road car's, more at the front: braking hard no longer swings the rear out
}
function STREET.fixes()
	if S.st_handling == "Classic" then return "" end
	local t = {}
	for _, f in ipairs(STREET.MODERN) do
		for _, r in ipairs(f[1]) do table.insert(t, r .. ":" .. f[2] .. ":" .. f[3] .. (f[4] and "a" or "")) end
	end
	return table.concat(t, ",")
end
function STREET.weights() -- {row, percent of the game's own weight}: its sedans weigh 400 kg, less than two mopeds
	return {{61, 300}, {65, 400}}
end
local function tuned() return S.t_top ~= 1 or S.t_acc ~= 1 or S.t_grip ~= 1 or S.t_brake ~= 1 or S.t_steer ~= 1 end
local function runTune(veh)
	local row
	if veh and E.free() then
		local m = num(VehicleGetModelId, veh)
		row = m and ROW[m]
	end
	if row and not tuned() then row = nil end
	if V.row and V.row ~= row then E.tune(V.row, 100, 100, 100, 100, 100) V.row = nil end
	if not row then return end
	local key = S.t_top + S.t_acc * 10 + S.t_grip * 100 + S.t_brake * 1000 + S.t_steer * 10000
	if V.row == row and V.key == key then return end
	V.row, V.key = row, key
	E.tune(row, round(S.t_top * 100), round(S.t_acc * 100), round(S.t_grip * 100), round(S.t_brake * 100), round(S.t_steer * 100))
end
function STREET.preset()
	for i, p in ipairs(STREET.PRESETS) do
		if S.t_top == p[2] and S.t_acc == p[3] and S.t_grip == p[4] and S.t_brake == p[5] and S.t_steer == p[6] then return i, p[1] end
	end
	return 0, "Own"
end
function STREET.paint(i)
	local veh = E.sit()
	if not veh then E.notify("Get in a vehicle first") return end
	if try(VehicleSetColor, veh, STREET.PAINT[i][2], STREET.PAINT[i][2]) then
		E.notify("Painted: " .. STREET.PAINT[i][1])
		if E.painted then E.painted(veh, STREET.PAINT[i][2]) end
	end
end
local HITTREE = "/Global/HitTree"
local function knock(p) try(PedSetActionNode, p, HITTREE .. "/Standing/PostHit/BellyUp/OnGroundBounce/BounceLegsUp_L", "Act/HitTree.act") end
local function crash(drop)
	local hurt = math.min(40, round((drop - 20) * 0.6))
	local hp = PlayerGetHealth()
	if hurt < 1 or not hp or hp <= 6 then return end
	try(PlayerSetHealth, math.max(6, hp - hurt))
	E.notify("Crash!")
end
-- people who are hit by the car and stay on their feet (the game forgets about some)
local function bump(dx, dy, dist, veh)
	local ok, vx, vy, vz = try(VehicleGetPosXYZ, veh)
	if not ok or not vx then return end
	local t = {PedFindInAreaXYZ(vx + dx / dist * 2.2, vy + dy / dist * 2.2, vz, 1.3)}
	table.remove(t, 1)
	for _, p in ipairs(t) do
		if p ~= E.me() and alive(p) and not yes(PedIsInAnyVehicle, p) and not yes(PedIsPlaying, p, HITTREE, true) then
			knock(p)
			local hp = num(PedGetHealth, p)
			if hp and hp > 10 then try(PedSetHealth, p, math.max(5, hp - round(STREET.speed * 0.5))) end
		end
	end
end
function STREET.calm(ms) V.calm, V.peak, V.sudden = GetTimer() + ms, 0, nil end -- a stop that is no accident
local function runVehicle(now)
	if now < (V.t or 0) + 100 and now >= (V.t or 0) then return end
	local dt = now - (V.t or 0)
	V.t = now
	local veh, car = nil, false
	if yes(PlayerIsInAnyVehicle) then veh, car = E.sit() end
	if not veh then
		STREET.veh, STREET.speed, V.x, V.veh, V.calm = nil, 0, nil, nil, nil
		runTune(nil)
		return
	end
	local ok, x, y = try(VehicleGetPosXYZ, veh)
	if not ok or not x then return end
	if V.veh ~= veh or dt > 500 then V.x, V.veh, V.calm = nil, veh, now + 1500 STREET.speed = 0 end
	if V.x then
		local dx, dy = x - V.x, y - V.y
		local dist = math.sqrt(dx * dx + dy * dy)
		local kmh = dist / dt * 3600
		if kmh > 350 then V.calm, kmh = now + 1500, 0 end -- moved by the game, not driven
		local was = STREET.speed
		STREET.speed = was + (kmh - was) * 0.5
		if S.st_crash and car and E.free() and now > (V.calm or 0) then
			V.peak = math.max(kmh, (V.peak or 0) - dt * 0.14) -- 140 km/h per second: harder than the best brakes
			if V.peak - kmh > 28 and now > (V.crashT or 0) then
				if V.sudden then -- two looks in a row, so that one uneven frame is no crash
					V.crashT, V.sudden = now + 1500, nil
					crash(V.sudden0 - kmh)
					V.peak = kmh
				else V.sudden, V.sudden0 = true, V.peak end
			else V.sudden = nil end
			if kmh > 25 and dist > 0 then bump(dx, dy, dist, veh) end
		else V.peak = 0 end
	end
	V.x, V.y = x, y
	STREET.veh = veh
	if now > (V.hpT or 0) then
		V.hpT = now + 500
		local h = num(VehicleGetHealth, veh)
		if h then -- a vehicle in order has 100000
			V.full = math.max(V.full or 1000, h)
			STREET.hp = math.max(0, math.min(100, round(h / V.full * 100)))
		end
		runTune(veh)
	end
end
-- ============================================================ passengers: friends and the crew ride along
-- They walk up to the car and take the free seats (1 = next to the driver, 2 and 3 = behind); when Jimmy gets out, so do they.
local SEATS = {[286] = 3, [290] = 3, [292] = 3, [293] = 3, [294] = 3, [295] = 3, [296] = 3, [297] = 1, [291] = 1}
local R = {seat = {}}
function STREET.guest(p) R.guest, STREET.friend = p, p end -- somebody besides the crew: a friend Jimmy is out with
function STREET.rides(p) for _, q in pairs(R.seat) do if q == p then return true end end return false end
function STREET.riders() local n = 0 for _ in pairs(R.seat) do n = n + 1 end return n end
local function letOut(now)
	R.out, R.outT = {}, now + 1500
	for s, p in pairs(R.seat) do
		if alive(p) then
			try(PedExitVehicle, p)
			table.insert(R.out, p)
		end
	end
	R.seat = {}
end
local function runRiders(now)
	if now < (R.t or 0) and R.t - now < 1000 then return end
	R.t = now + 300
	if R.out and now > R.outT then -- somebody who didn't get out by himself
		local x, y, z = PlayerGetPosXYZ()
		for i, p in ipairs(R.out) do
			if alive(p) and yes(PedIsInAnyVehicle, p) then
				try(PedWarpOutOfCar, p)
				try(PedSetPosXYZ, p, x + 0.8 * i, y - 0.8, z + 0.1)
			end
		end
		R.out = nil
	end
	local veh, car
	if S.st_ride and yes(PlayerIsInAnyVehicle) then veh, car = E.sit() end
	if veh ~= R.veh then
		if next(R.seat) then letOut(now) end
		R.veh, R.since, R.came = veh, now, {}
	end
	if not veh or not car or not E.free() then return end
	local max = SEATS[num(VehicleGetModelId, veh) or 0] or 0
	for s, p in pairs(R.seat) do if not yes(PedIsValid, p) or not yes(PedIsInVehicle, p, veh) then R.seat[s] = nil end end
	if max == 0 or STREET.speed > 12 then return end
	local x, y, z = PlayerGetPosXYZ()
	local who = {}
	if R.guest then table.insert(who, R.guest) end
	for _, c in ipairs(crew) do if c.ped ~= R.guest then table.insert(who, c.ped) end end
	for _, p in ipairs(who) do
		if alive(p) and not STREET.rides(p) and not yes(PedIsInAnyVehicle, p) and not busy(p) then
			local free
			for s = max, 1, -1 do if not R.seat[s] then free = s end end
			if not free then return end
			local d = far2(p, x, y)
			if d < 400 then
				if not R.came[p] then
					R.came[p] = now
					try(PedMoveToXYZ, p, 2, x, y, z)
				elseif d < 9 or now - R.came[p] > 5000 and d < 150 then
					try(PedClearObjectives, p)
					if try(PedWarpIntoCar, p, veh, free) and yes(PedIsInVehicle, p, veh) then
						R.seat[free] = p
						if E.rode then E.rode(p) end
					else R.came[p] = now + 5000 end
				end
			end
		end
	end
end

-- what the speedometer shows: number, unit, condition in percent; nothing when there is nothing to show
function STREET.speedo()
	if not STREET.veh or S.st_speedo == "Off" then return nil end
	if S.st_speedo == "mph" then return round(STREET.speed * 0.6214), "mph", STREET.hp end
	return round(STREET.speed), "km/h", STREET.hp
end

-- ============================================================ the boys' dorm: the doors of the rooms downstairs
-- The game keeps them shut for Jimmy and sends students through them. They are unlocked and opened every time he comes in.
-- Should there be no floor behind one of them, he is put back to where he stood last.
local DORM, ROOMS = 14, {1, 2, 4, 5, 6, 7, 8}
local W = {}
local function runDorm(now)
	if not S.st_dorm or AreaGetVisible() ~= DORM then W.t, W.x = nil, nil return end
	local x, y, z = PlayerGetPosXYZ()
	if W.x and z < W.z - 3.5 then try(PlayerSetPosSimple, W.x, W.y, W.z + 0.2) return end
	W.x, W.y, W.z = x, y, z
	W.t = W.t or now + 2500
	if now < W.t then return end
	W.t = now + 15000
	for _, n in ipairs(ROOMS) do
		local name = "BdrDoorDownstairs" .. n
		try(AreaSetDoorLocked, name, false)
		try(AreaSetDoorLockedToPeds, name, false)
		try(AreaSetDoorOpen, name, true)
	end
end

-- ============================================================ every frame
local T = {slow = 0}
function STREET.start(env)
	E, S = env, env.S
end
function STREET.settings(s) S = s E.S = s end
function STREET.update(now)
	if not E then return end
	if now < T.slow - 5000 then -- the game's clock went back: another save
		T, crew, V = {slow = 0}, {}, {row = V.row}
		A = {done = {}, hurt = {}, order = {}, helped = 0}
		B = {paid = 0, lookAway = 0, refused = 0, friends = {}}
		D = {tree = {}, was = {}, nextT = 0, listT = 0, list = {}}
		R = {seat = {}}
	end
	runVehicle(now)
	runRiders(now)
	runGuard(now)
	if not E.free() then
		T.down = nil
		if table.getn(crew) > 0 and yes(MissionActive) then STREET.dismiss(true) end -- missions bring their own people
		return
	end
	if S.st_talk and E.hold() and not yes(PlayerIsInAnyVehicle) then
		T.down = T.down or now
		if T.down > 0 and now - T.down >= 600 then T.down = -1 act(now) end
	else T.down = nil end
	if now >= T.slow then
		T.slow = now + 600
		runBribe(now)
		runCrew(now)
		runDorm(now)
		T.turn = not T.turn
		if T.turn then runPeople(now) end
	end
end
