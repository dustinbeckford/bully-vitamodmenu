-- BULLY MODERN for PS Vita - Jimmy's progress, friends, jobs, fight club and combo practice.
-- The same things as on the PC, made smaller. Everything is kept as whole numbers by the plugin (UI.put), by place:
-- 100 points, 101 day, 102 all of today done, 103 rank, 104 stake, 105 parking spaces, 106 whom he goes steady with (number in PEOPLE, 0 = nobody), 110-119 perks, 120-149 statistics,
-- 160-168 challenges, 200-263 friends, 300-395 vehicles (garage.lua), 400-499 combos learned (one per style, as bits; from 440 on the same for the combos after the 22nd), 500-619 see extra.lua
LIFE, SOCIAL, CLUB, TRAIN, JOBS = {}, {}, {}, {}, {}
local try, yes, num, is, whole, notify, send = BM.try, BM.yes, BM.num, BM.is, BM.whole, BM.notify, BM.send
local V, OUT, gone = {}, {}, 0
local function get(i, d)
	if V[i] == nil then
		if not UI.online() then return d end
		V[i] = UI.get(i) or d
	end
	return V[i]
end
local function set(i, v)
	if not UI.online() then return end
	V[i] = math.max(-9000000, math.min(9000000, v))
	OUT[i] = true
end
local function flush(now) -- a few at a time
	if now < gone and gone - now < 3000 then return end
	gone = now + 2500
	local n, sent = 0, {}
	for i in pairs(OUT) do
		n = n + 1
		if n <= 12 then sent[i] = true end
	end
	for i in pairs(sent) do UI.put(i, V[i]) OUT[i] = nil end
end
local function place() local x, y, z = PlayerGetPosXYZ() return x, y, z end
local function money() return num(PlayerGetMoney) or 0 end
local function dollars(c)
	local d = math.floor(c / 100)
	c = math.floor(c - d * 100)
	if c == 0 then return "$" .. d end
	if c < 10 then c = "0" .. c end
	return "$" .. d .. "." .. c
end
local function maxHealth() return num(PedGetMaxHealth, BM.me) or 200 end
local function pay(cents)
	if cents <= 0 then return true end
	if money() < cents then notify("That costs " .. dollars(cents)) return false end
	try(PlayerAddMoney, -cents, false)
	try(SoundPlay2D, "BuyItem")
	return true
end
local function give(cents) BM.gift(whole(cents)) end
LIFE.get, LIFE.set, LIFE.dollars, LIFE.pay, LIFE.give = get, set, dollars, pay, give

-- ============================================================ statistics, experience
local STATS = {"ko", "wins", "losses", "couriers", "outings", "earned", "spent", "missions", "bribes", "gifts", "fast", "drive", "run", "topspeed", "combo", "streak", "waves", "time", "replays", "races", "drift", "kisses"}
local AT = {}
for i, k in ipairs(STATS) do AT[k] = 119 + i end
function LIFE.stat(k) return math.floor(get(AT[k], 0)) end
function LIFE.count(k, n) set(AT[k], get(AT[k], 0) + (n or 1)) end
function LIFE.best(k, v) if v > get(AT[k], 0) then set(AT[k], v) return true end end
local TOP = 50
-- level n is reached with 75 * n * (n - 1) points: 150 for the second, 100 more for the ones after that, and so on
local function need(n) return 75 * n * (n - 1) end
function LIFE.level()
	local xp, n = get(100, 0), 1
	while n < TOP and xp >= need(n + 1) do n = n + 1 end
	return n, xp - need(n), need(n + 1) - need(n)
end
function LIFE.earn(points, why)
	local before = LIFE.level()
	if get(106, 0) > 0 then points = points * 1.1 end -- going steady
	points = math.floor(points * (1 + TOGETHER.boost()) + 0.5)
	set(100, get(100, 0) + points)
	local after = LIFE.level()
	if after > before then
		UI.toast("LEVEL " .. after, "New perk point: menu, Jimmy, Perks", "gold")
		try(SoundPlay2D, "RightAnswer")
	elseif why then UI.toast(why, "+" .. points .. " XP", "gold") end
end

-- ============================================================ perks
local PERKS = {
	{"fists", "Heavy hands", 3, "Punches and kicks do 15% more damage with every step."},
	{"heal", "Fast healer", 3, "Health comes back by itself, sooner and faster with every step."},
	{"lungs", "Iron lungs", 1, "Run as long as you like."},
	{"tongue", "Silver tongue", 3, "Bribes and recruits cost 20% less with every step."},
	{"leader", "Born leader", 2, "One more crew member with every step."},
	{"hustle", "Hustler", 3, "Couriers and the fight club pay 10% more with every step."},
	{"wheels", "Car nut", 2, "Papers and deliveries for your vehicles cost half, then nothing."},
	{"charm", "Good company", 2, "People get to like you faster."},
}
local function perk(id) for i, p in ipairs(PERKS) do if p[1] == id then return get(109 + i, 0) end end return 0 end
LIFE.perk = perk
local function points()
	local n = LIFE.level() - 1
	for i in ipairs(PERKS) do n = n - get(109 + i, 0) end
	return n
end
local function apply()
	STREET.MAX = 3 + perk("leader") + TOGETHER.perk("crew")
	STREET.discount = (1 - 0.2 * perk("tongue")) * (1 - TOGETHER.perk("bribe"))
	if not BM.S.ko then try(PedSetDamageGivenMultiplier, BM.me, 2, LIFE.damage()) end
end
function LIFE.damage() return 1 + 0.15 * perk("fists") + TOGETHER.perk("hit") end
local function reward(c) return c * (1 + 0.1 * perk("hustle") + TOGETHER.perk("money")) end
UI.page("perks", "PERKS", function()
	local items = {UI.info("Points to spend", points())}
	for i, p in ipairs(PERKS) do
		local at, q = 109 + i, p
		table.insert(items, {q[2], function()
			if get(at, 0) >= q[3] then notify("Already at its best") return end
			if points() < 1 then notify("No points: reach the next level") return end
			set(at, get(at, 0) + 1)
			apply()
			try(SoundPlay2D, "BuyItem")
			UI.toast(q[2], "Step " .. get(at, 0) .. " of " .. q[3], "gold")
		end, function() return get(at, 0) .. " / " .. q[3] end, d = q[4]})
	end
	table.insert(items, {"Take all points back", function()
		for i in ipairs(PERKS) do set(109 + i, 0) end
		apply()
		notify("All points are back")
	end})
	return items
end)

-- ============================================================ daily challenges
-- {statistic, {targets}, text, text after the number, factor from statistic to what is shown}
local KINDS = {
	{"ko", {4, 7, 12}, "Knock out", " opponents", 1}, {"drive", {1500, 3000}, "Drive", " m", 1}, {"run", {1000, 2000}, "Cover", " m on foot", 1},
	{"wins", {1, 2}, "Win", " fight club bouts", 1}, {"couriers", {1, 3}, "Make", " courier deliveries", 1}, {"outings", {1}, "Hang out with", " friend", 1},
	{"earned", {2000, 5000}, "Earn", " dollars", 100}, {"missions", {1}, "Finish", " mission", 1}, {"bribes", {1}, "Bribe", " prefect or officer", 1},
	{"gifts", {1, 2}, "Give", " presents", 1}, {"fast", {1, 3}, "Reach 80 km/h", " times", 1},
}
local function newDay()
	local used = {}
	for n = 0, 2 do
		local i
		repeat i = math.random(table.getn(KINDS)) until not used[i]
		used[i] = true
		local k = KINDS[i]
		set(160 + n * 3, i)
		set(161 + n * 3, k[2][math.random(table.getn(k[2]))])
		set(162 + n * 3, LIFE.stat(k[1]))
	end
	set(102, 0)
end
-- a target that was reached is kept as a negative number
local function challenges()
	if get(160, 0) == 0 then newDay() end
	local out = {}
	for n = 0, 2 do
		local k, goal = KINDS[get(160 + n * 3, 1)] or KINDS[1], get(161 + n * 3, 1)
		local done = goal < 0
		if done then goal = -goal end
		local at = math.max(0, math.min(goal, LIFE.stat(k[1]) - get(162 + n * 3, 0)))
		if done then at = goal end
		table.insert(out, {n = n, done = done, part = at * 100 / math.max(1, goal), at = math.floor(at / k[5]), goal = goal / k[5], text = k[3] .. " " .. goal / k[5] .. k[4], raw = goal})
	end
	return out
end
local function runChallenges()
	local all = true
	for _, c in ipairs(challenges()) do
		if not c.done and c.part >= 100 then
			set(161 + c.n * 3, -c.raw)
			give(1500)
			LIFE.earn(120)
			UI.toast("Challenge complete", c.text .. ": $15 and 120 XP", "gold")
			try(SoundPlay2D, "RightAnswer")
		elseif not c.done then all = false end
	end
	if all and get(102, 0) == 0 then
		set(102, 1)
		give(5000)
		LIFE.earn(300)
		UI.toast("All of today's challenges!", "$50 and 300 XP on top", "gold")
	end
end
UI.page("challenges", "DAILY CHALLENGES", function()
	local items = {}
	for _, c in ipairs(challenges()) do
		local e = c
		table.insert(items, {e.text, nil, function() if e.done then return "done" end return e.at .. " / " .. e.goal end,
			side = function() return {{"Progress", e.at .. " / " .. e.goal, e.part}, {"Reward", "$15 and 120 XP"}} end})
	end
	return items
end)
local SHOW = {{"Knock-outs", "ko"}, {"Best combo", "combo", " hits"}, {"Fight club wins", "wins"}, {"Fight club losses", "losses"}, {"Most waves survived", "waves"},
	{"Deliveries", "couriers"}, {"Most deliveries in a row", "streak"}, {"Time spent with friends", "outings", " times"}, {"Presents given", "gifts"}, {"Bribes", "bribes"},
	{"Missions passed", "missions"}, {"Missions replayed", "replays"}, {"Races finished", "races"}, {"Best drift", "drift", " points"}, {"Driven", "drive", " m"}, {"On foot", "run", " m"}, {"Top speed", "topspeed", " km/h"}}
UI.page("stats", "STATISTICS", function()
	local items = {}
	for _, s in ipairs(SHOW) do table.insert(items, UI.info(s[1], LIFE.stat(s[2]) .. (s[3] or ""))) end
	table.insert(items, UI.info("Earned", dollars(LIFE.stat("earned"))))
	table.insert(items, UI.info("Spent", dollars(LIFE.stat("spent"))))
	table.insert(items, UI.info("Time played", math.floor(LIFE.stat("time") / 3600) .. " h " .. math.floor(math.mod(LIFE.stat("time"), 3600) / 60) .. " min"))
	return items
end)
function LIFE.side()
	local n, at, all = LIFE.level()
	return {{"Level", n}, {"Experience", at .. " / " .. all, at * 100 / all}, {"Perk points", points()}, {"Knock-outs", LIFE.stat("ko")}, {"Best combo", LIFE.stat("combo") .. " hits"}}
end

-- ============================================================ what Jimmy does
local W = {t = 0, hit = {}}
local function scanKnockouts()
	local x, y, z = place()
	local t = {PedFindInAreaXYZ(x, y, z, 9)}
	table.remove(t, 1)
	local seen = {}
	for _, p in ipairs(t) do
		if p ~= BM.me and yes(PedIsValid, p) then
			local hp = num(PedGetHealth, p)
			if not (yes(PedIsDead, p) or hp and hp <= 0) then seen[p] = "up"
			elseif W.hit[p] == "up" then -- he was standing a moment ago
				if num(PedGetWhoHitMeLast, p) == BM.me then LIFE.count("ko") LIFE.earn(10) end
				seen[p] = "down"
			else seen[p] = W.hit[p] end
		end
	end
	W.hit = seen
end
local function moved(dt)
	local x, y = place()
	local area = AreaGetVisible()
	if W.x and W.area == area and dt < 1500 then
		local m = math.sqrt((x - W.x) * (x - W.x) + (y - W.y) * (y - W.y))
		if m < dt * 0.05 then -- anything faster than 180 km/h was a jump by the game
			if is(PlayerIsInAnyVehicle) then
				LIFE.count("drive", m)
				local v = STREET.speed
				if v < 150 then LIFE.best("topspeed", math.floor(v)) end
				if v > 80 and not W.fast then W.fast = true LIFE.count("fast") elseif v < 50 then W.fast = false end
			else LIFE.count("run", m) end
		end
	end
	W.x, W.y, W.area = x, y, area
end
local function perksAtWork(now)
	local heal, hp = perk("heal"), PlayerGetHealth() or 0
	if hp < (W.hp or 0) then W.hurt = now end
	W.hp = hp
	if heal > 0 and hp > 0 and hp < maxHealth() and now - (W.hurt or 0) > 9000 - heal * 2000 and now - (W.healT or 0) > 1000 then
		W.healT = now
		W.hp = math.min(maxHealth(), hp + heal * 2)
		PlayerSetHealth(W.hp)
	end
	if perk("lungs") > 0 and now - (W.lungs or 0) > 4000 then W.lungs = now try(PedSetInfiniteSprint, BM.me, true) end
	if LIFE.damage() > 1 and not BM.S.ko and now - (W.fists or 0) > 4000 then W.fists = now try(PedSetDamageGivenMultiplier, BM.me, 2, LIFE.damage()) end
end
local function runLife(now)
	if now < W.t then W = {t = now, hit = {}} return end -- another save
	if now - W.t < 250 then return end
	local dt = now - W.t
	W.t = now
	if not W.on then W.on = true apply() end
	if dt < 1500 then LIFE.count("time", dt / 1000) end
	moved(dt)
	local c = money()
	if W.money and c > W.money and c - W.money < 500000 then LIFE.count("earned", c - W.money) end
	if W.money and c < W.money and W.money - c < 500000 then LIFE.count("spent", W.money - c) end
	W.money = c
	local n = num(GetTotalMissionSuccessCount)
	if n then
		if W.missions and n > W.missions and n - W.missions < 4 then LIFE.count("missions") LIFE.earn(150, "Mission passed") end
		W.missions = n
	end
	local h = num(ClockGet) or 0
	if W.hour and W.hour >= 18 and h < 12 then -- past midnight
		set(101, get(101, 1) + 1)
		newDay()
		UI.toast("New daily challenges", "Menu, Jimmy, Daily challenges")
	end
	W.hour = h
	scanKnockouts()
	runChallenges()
	perksAtWork(now)
end

-- ============================================================ friends: spending time together, presents, help, and going steady with a schoolmate
-- who likes Jimmy a lot. As on the PC it is a word in the menu, more messages and a little more XP; nothing more than that.
-- name, model, what they like, favourite place. Place in the store: 196 + 4 * n: liking, day, what was done on that day (bits)
local PEOPLE = {
	{"Petey", 134, "Comic", "Comic Shop"}, {"Russell", 75, "Soda", "Gym & Pool"}, {"Zoe", 48, "Comic", "Billy Crane's Carnival"}, {"Beatrice", 3, "Book", "Library"},
	{"Lola", 25, "Soda", "Bike Shop"}, {"Pinky", 38, "Sweets", "Town Square"}, {"Mandy", 14, "Sweets", "Football Field"}, {"Gord", 30, "Sweets", "Clothing Store"},
	{"Kirby", 13, "Soda", "Football Field"}, {"Cornelius", 9, "Book", "Library"}, {"Vance", 27, "Soda", "Bike Shop"}, {"Trent", 85, "Soda", "Boys' Dorm"},
	{"Algie", 4, "Comic", "Comic Shop"}, {"Casey", 17, "Soda", "Gym & Pool"}, {"Norton", 29, "Soda", "Auto Shop"}, {"Omar", 47, "Book", "Train Station"},
}
local GIFTS = {{"Sweets", 300}, {"Comic", 400}, {"Book", 400}, {"Soda", 150}}
local STEPS = {{85, "Best friend"}, {60, "Close friend"}, {30, "Friend"}, {10, "Acquaintance"}, {0, "Stranger"}}
local DID = {text = 1, gift = 2, help = 4, out = 8, ride = 16, call = 32, day = 64, race = 128, meal = 256, study = 512, team = 1024, treat = 2048}
local O = {t = 0}
for i, p in ipairs(PEOPLE) do p.at, p.n = 196 + 4 * i, i end
for _, n in ipairs({3, 4, 5, 6, 7, 8, 9, 10, 11, 12}) do PEOPLE[n].may = true end -- the same ten as on the PC
-- p.at + 3 stores relationship status (0 friend, 1 dating, 2 steady) * 1000 + jealousy.
-- This uses the fourth existing friend slot, so no new native persistence range is required.
local function relation(p)
	local code = get(p.at + 3, 0)
	local state, jealousy = math.floor(code / 1000), math.mod(code, 1000)
	if state == 0 and get(106, 0) == p.n then state = 2 end -- migrate the old single-steady save
	return state, jealousy
end
local function setRelation(p, state, jealousy) set(p.at + 3, state * 1000 + math.max(0, math.min(100, jealousy or 0))) end
local function dating(p) local state = relation(p) return state >= 1 end
local function steady(p) local state = relation(p) return state == 2 end
local function like(p) return steady(p) and 100 or get(p.at, 5) end
local function status(p)
	if steady(p) then return "Going steady" end
	if dating(p) then return "Dating" end
	for _, s in ipairs(STEPS) do if like(p) >= s[1] then return s[2] end end return "Stranger" end
local function activePartner()
	local current = PEOPLE[get(106, 0)]
	if current and steady(current) then return current end
	for _, p in ipairs(PEOPLE) do if steady(p) then set(106, p.n) return p end end
	set(106, 0)
end
local function isActivePartner(p) return activePartner() == p end
local function selectPartner(p) if not steady(p) then return false end set(106, p.n) return true end
local function change(p, n)
	local before = status(p)
	local state, jealousy = relation(p)
	if n > 0 then n = n * (1 + 0.25 * perk("charm")) jealousy = math.max(0, jealousy - math.max(1, math.floor(n / 2))) end
	setRelation(p, state, jealousy)
	if steady(p) then return end
	set(p.at, math.max(0, math.min(100, whole(like(p) + n))))
	if n > 0 and status(p) ~= before then UI.toast(p[1] .. ": " .. status(p), "You get on better and better", "gold") end
end
local partnerPed
local function raiseJealousy(p)
	local target = partnerPed and partnerPed(p)
	if not target or not yes(PedIsValid, target) then return end
	for _, q in ipairs(PEOPLE) do
		if q ~= p and dating(q) then
			local witness = partnerPed and partnerPed(q)
			if witness and yes(PedCanSeeObject, witness, BM.me, 3) and yes(PedCanSeeObject, witness, target, 3) then
				local state, before = relation(q)
				local after = math.min(100, before + 20)
				setRelation(q, state, after)
				if before < 40 and after >= 40 then
					set(q.at, math.max(0, get(q.at, 5) - 3))
					UI.toast(q[1], "I saw you with " .. p[1] .. "...", "phone")
				end
			end
		end
	end
end
local function did(p, what) -- today already?
	if get(p.at + 1, 0) ~= get(101, 1) then return false end
	return math.mod(math.floor(get(p.at + 2, 0) / DID[what]), 2) == 1
end
local function today(p, what) -- once a day each
	if did(p, what) then return false end
	if get(p.at + 1, 0) ~= get(101, 1) then set(p.at + 1, get(101, 1)) set(p.at + 2, 0) end
	set(p.at + 2, get(p.at + 2, 0) + DID[what])
	return true
end
local RIDE = {"Nice car! Is it yours?", "Shotgun!", "Keep your eyes on the road, Hopkins.", "Can we put some music on?", "Slow down, will you?",
	"Beats walking.", "Whatever you did at school today, I don't want to know.", "Turn left. No, the other left!", "Don't let the prefects see us.",
	"We should do this more often."}
local PLACES
local function places()
	if PLACES then return PLACES end
	PLACES = {}
	for _, g in ipairs(BMDATA[1]) do for _, l in ipairs(g.list) do table.insert(PLACES, l) end end
	return PLACES
end
local function favourite(p) for _, l in ipairs(places()) do if l[1] == p[4] then return l end end return places()[1] end

local function bring(p) -- in a job: the person comes up to him
	local x, y, z = place()
	local t = {PedFindInAreaXYZ(x, y, z, 45)}
	table.remove(t, 1)
	for _, q in ipairs(t) do if q ~= BM.me and yes(PedIsValid, q) and not yes(PedIsDead, q) and yes(PedIsModel, q, p[2]) and (q == STREET.partner or not STREET.mine(q)) then return q end end
	try(PedRequestModel, p[2])
	local h = PedGetHeading(BM.me)
	for i = 1, 30 do
		BM.pause(100)
		local q = num(PedCreateXYZ, p[2], x + math.sin(h) * 2.5, y - math.cos(h) * 2.5, z + 0.1)
		if q and q ~= -1 and yes(PedIsValid, q) then return q end
	end
end
partnerPed = function(p)
	if O.visit and O.visit.p == p and yes(PedIsValid, O.visit.ped) then return O.visit.ped end
	if O.out and O.out.p == p and yes(PedIsValid, O.out.ped) then return O.out.ped end
	local x, y, z = place()
	local t = {PedFindInAreaXYZ(x, y, z, 60)}
	table.remove(t, 1)
	for _, q in ipairs(t) do if q ~= BM.me and yes(PedIsValid, q) and not yes(PedIsDead, q) and yes(PedIsModel, q, p[2]) then return q end end
end
function SOCIAL.canKiss(p)
	if not dating(p) then return false end
	local q = partnerPed(p)
	if not q then return false end
	local x, y = place()
	local px, py = PedGetPosXYZ(q)
	return px and (px - x) * (px - x) + (py - y) * (py - y) <= 9
end
function SOCIAL.kiss(p)
	if not dating(p) then notify("You need to be dating first") return end
	if O.kiss then notify("Give it a moment") return end
	local q = partnerPed(p)
	if not q then notify(p[1] .. " needs to be nearby") return end
	local x, y = place()
	local px, py = PedGetPosXYZ(q)
	if not px or (px - x) * (px - x) + (py - y) * (py - y) > 9 then notify("Move closer first") return end
	if BM.busy or is(MissionActive) or is(PlayerIsInAnyVehicle) then notify("Not right now") return end
	if O.holding and O.holding.p == p then SOCIAL.stopHolding() end
	if raiseJealousy then raiseJealousy(p) end
	UI.close()
	O.kiss = true
	BM.job(function()
		try(PedSetStationary, q, false)
		try(PedStop, q)
		try(PedClearObjectives, q)
		try(PedFaceObject, BM.me, q, 2, 1)
		try(PedFaceObject, q, BM.me, 3, 1)
		try(PedLockTarget, q, BM.me, 3)
		try(PedLockTarget, BM.me, q, 3)
		try(PedSetEmotionTowardsPed, q, BM.me, 8)
		BM.pause(500)
		local node = "/Global/Player/Social_Actions/MakeOut/Makeout/GrappleAttempt"
		local kiss = node .. "/Kisses"
		try(PedSetActionNode, BM.me, node, "Act/Player.act")
		local started = false
		for i = 1, 150 do
			if yes(PedIsPlaying, BM.me, kiss, true) then started = true break end
			BM.pause(20)
		end
		if started then
			for i = 1, 500 do
				if not yes(PedIsPlaying, BM.me, kiss, true) and not yes(PedIsPlaying, q, kiss, true) then break end
				BM.pause(20)
			end
			change(p, 5)
			LIFE.count("kisses")
			LIFE.earn(25)
			UI.toast(p[1], "That was nice.", "gold")
		else notify(p[1] .. " isn't ready for that right now") end
		try(PedLockTarget, BM.me, -1, 3)
		try(PedLockTarget, q, -1, 3)
		if not O.out and not O.visit and yes(PedIsValid, q) then try(PedMakeAmbient, q) try(PedWander, q, 0) end
		O.kiss = nil
	end)
end
function SOCIAL.holding() return O.holding end
function SOCIAL.stopHolding()
	local h = O.holding
	if not h then return end
	O.holding = nil
	if yes(PedIsValid, h.ped) then
		if O.out or O.visit then try(PedRecruitAlly, BM.me, h.ped)
		else
			try(PedDismissAlly, BM.me, h.ped)
			try(PedClearObjectives, h.ped)
			try(PedMakeAmbient, h.ped)
		end
	end
	STREET.guest(O.out and O.out.ped or O.visit and O.visit.ped or nil)
	if O.loveLoaded then try(UnLoadAnimationGroup, "NPC_Love") O.loveLoaded = nil end
end
function SOCIAL.holdHands(p)
	if O.holding and O.holding.p == p then SOCIAL.stopHolding() return end
	if not dating(p) then notify("You need to be dating first") return end
	local q = partnerPed(p)
	if not q then notify(p[1] .. " needs to be nearby") return end
	local x, y = place()
	local px, py = PedGetPosXYZ(q)
	if not px or (px - x) * (px - x) + (py - y) * (py - y) > 16 then notify("Move closer first") return end
	if BM.busy or is(MissionActive) or is(PlayerIsInAnyVehicle) then notify("Not right now") return end
	if O.holding then SOCIAL.stopHolding() end
	if not O.loveTreeLoaded then O.loveTreeLoaded = try(LoadActionTree, "Act/Conv/3_01.act") end
	local ok = try(LoadAnimationGroup, "NPC_Love")
	O.loveLoaded = ok
	try(PedStop, q)
	try(PedClearObjectives, q)
	try(PedFaceObjectNow, BM.me, q, 2)
	try(PedFaceObjectNow, q, BM.me, 2)
	try(PedRecruitAlly, BM.me, q, true)
	raiseJealousy(p)
	O.holding = {p = p, ped = q}
	STREET.guest(q)
	UI.toast(p[1], "You take " .. p[1] .. "'s hand.", "phone")
end
local function runHolding()
	local h = O.holding
	if not h then return end
	if not yes(PedIsValid, h.ped) or yes(PedIsDead, h.ped) or is(MissionActive) or is(PlayerIsInAnyVehicle) then SOCIAL.stopHolding() return end
	local x, y = place()
	local px, py = PedGetPosXYZ(h.ped)
	if px and (px - x) * (px - x) + (py - y) * (py - y) > 36 and GetTimer() > (h.push or 0) then
		h.push = GetTimer() + 2500
		try(PedMoveToObject, h.ped, BM.me, 1, 1)
	end
end
local function canMeet()
	if not BM.free() then return false end
	if AreaGetVisible() ~= 0 then notify("Only outdoors") return false end
	if O.out then notify("You're already out with " .. O.out.p[1]) return false end
	return true
end
local function help(p)
	if like(p) < 30 then UI.toast(p[1], "Why would I help you?", "phone") return end
	if not canMeet() then return end
	if did(p, "help") then notify(p[1] .. " already helped you today") return end
	UI.close()
	BM.job(function()
		local q = bring(p)
		if not q or not STREET.join(q, p[1]) then notify(p[1] .. " can't make it") return end
		today(p, "help")
		UI.toast(p[1], "I've got your back.", "phone")
	end)
end
local function endOuting(text, good)
	local o = O.out
	if o and O.holding and O.holding.ped == o.ped and SOCIAL.stopHolding then SOCIAL.stopHolding() end
	O.out = nil
	if not o then return end
	STREET.guest(nil)
	if yes(PedIsValid, o.ped) then
		try(PedDismissAlly, BM.me, o.ped)
		try(PedClearObjectives, o.ped)
		try(PedMakeAmbient, o.ped)
	end
	if BM.goalName() == o.label then BM.goal() end
	if not good then UI.toast(o.p[1], text, o.mode and "phone" or "bad") return end
	if o.mode == "race" then UI.toast(o.p[1], text, "gold") return end
	local n = 12
	if o.place[1] == o.p[4] then n = 17 end
	change(o.p, n)
	LIFE.count("outings")
	LIFE.earn(o.mode and 250 or 100)
	PlayerSetHealth(maxHealth())
	UI.toast("A good time with " .. o.p[1], text, "gold")
	try(SoundPlayAmbientSpeechEvent, o.ped, "THANKS_JIMMY")
end
local function heading(o, l) -- the next place
	if BM.goalName() == o.label then BM.goal() end
	o.place, o.label, o.there, o.t = l, l[1] .. " with " .. o.p[1], nil, GetTimer()
	BM.goal(o.label, l[2], l[3])
end
local function goOut(p, spot, invited, mode, more) -- mode: "stay", "day" with more places, "race" (together.lua)
	if like(p) < 10 and not invited then UI.toast(p[1], "I hardly know you.", "phone") return end
	if not canMeet() then return end
	local once = mode or "out"
	if mode ~= "stay" and did(p, once) then notify(mode and "Tomorrow again" or "You already went out with " .. p[1] .. " today") return end
	UI.close()
	BM.job(function()
		STREET.dismiss(true)
		local q = bring(p)
		if not q then notify(p[1] .. " can't make it") return end
		if mode ~= "stay" then today(p, once) end
		try(PedSetPedToTypeAttitude, q, 13, 4)
		try(PedRecruitAlly, BM.me, q)
		O.out = {p = p, ped = q, t = GetTimer(), mode = mode, more = more or {}}
		if dating(p) and mode ~= "race" then raiseJealousy(p) end
		STREET.guest(q)
		if not spot then UI.toast(p[1], "I'm with you. Where are we going?", "phone") return end
		heading(O.out, spot)
		UI.toast(p[1], mode == "race" and "Race you to the " .. spot[1] .. "!" or "Let's go to the " .. spot[1] .. "!", "phone")
	end)
end
local function follow(q, back, x, y, z)
	local h = PedGetHeading(BM.me)
	try(PedSetPosXYZ, q, x + math.sin(h) * back, y - math.cos(h) * back, z + 0.1)
end
local function runOuting(now)
	local o = O.out
	if not o then return end
	if is(MissionActive) then endOuting("You're busy, I see. Another time!") return end
	if not yes(PedIsValid, o.ped) then endOuting("I had to go. See you!") return end
	if yes(PedIsDead, o.ped) then change(o.p, -10) endOuting("Ouch. That was NOT fun.") return end
	if o.mode ~= "stay" and now - o.t > 900000 or now < o.t then endOuting("This is taking forever. I'm going home.") return end
	if AreaGetVisible() ~= 0 then return end
	if o.mode == "race" then TOGETHER.race(o, now) return end
	local x, y, z = place()
	local dx, dy = 1000, 0
	if o.place then dx, dy = x - o.place[2], y - o.place[3] end
	local px, py = PedGetPosXYZ(o.ped)
	if not px then return end
	local d, veh = (px - x) * (px - x) + (py - y) * (py - y), is(PlayerIsInAnyVehicle)
	if dx * dx + dy * dy < 200 and not veh then
		if d > 100 then follow(o.ped, 2, x, y, z) end
		o.there = o.there or now
		if now - o.there > 4000 and o.more[1] then
			UI.toast(o.p[1], "That was fun. Now the " .. o.more[1][1] .. "!", "phone")
			heading(o, table.remove(o.more, 1))
		elseif now - o.there > 4000 then endOuting("You hung out at the " .. o.place[1] .. " and feel great", true) end
		return
	end
	o.there = nil
	if veh then return end
	if d > 1600 then follow(o.ped, 3, x, y, z)
	elseif d > 64 and now > (o.push or 0) then
		o.push = now + 3000
		try(PedMoveToObject, o.ped, BM.me, 2, 2)
	end
end
function SOCIAL.rode(ped)
	for _, p in ipairs(PEOPLE) do
		if yes(PedIsModel, ped, p[2]) then
			O.ride = {p = p, ped = ped, t = GetTimer() + 6000, way = 0}
			if today(p, "ride") then change(p, 3) end
			return
		end
	end
end
local function runRide(now)
	local r = O.ride
	if not r then return end
	if not STREET.rides(r.ped) then O.ride = nil return end
	r.way = r.way + STREET.speed / 3.6 * 0.5
	if now > r.t and r.way > 80 then
		r.t, r.way = now + math.random(35000, 60000), 0
		local n = math.random(table.getn(RIDE))
		if n == O.said then n = math.mod(n, table.getn(RIDE)) + 1 end
		O.said = n
		UI.toast(r.p[1], RIDE[n], "phone")
	end
end
local function invites(now)
	if O.inv and now - O.inv.t > 240000 then O.inv = nil end
	O.nextInv = O.nextInv or now + 240000
	if now < O.nextInv or O.inv or O.out or is(MissionActive) or BM.busy then return end
	O.nextInv = now + math.random(360000, 720000)
	local may = {}
	for _, p in ipairs(PEOPLE) do
		if like(p) >= 20 and not did(p, "out") then for i = 1, steady(p) and 3 or 1 do table.insert(may, p) end end -- three times as likely
	end
	local n = table.getn(may)
	if n == 0 then return end
	local p = may[math.random(n)]
	O.inv = {p = p, place = favourite(p), t = now}
	if not PHONE.invite(p.n) then PHONE.receive(p.n, 21) end -- a call or a message
end
SOCIAL.PEOPLE, SOCIAL.like, SOCIAL.change, SOCIAL.today, SOCIAL.did, SOCIAL.goOut, SOCIAL.favourite = PEOPLE, like, change, today, did, goOut, favourite -- for phone.lua
function SOCIAL.who() return O.who or PEOPLE[1] end
function SOCIAL.show(p) O.who = p UI.push("friend") end
function SOCIAL.outing() return O.out end
function SOCIAL.invitation() return O.inv end
function SOCIAL.accept()
	local i = O.inv
	if not i then notify("Too late") return end
	O.inv = nil
	goOut(i.p, i.place, true)
end
function SOCIAL.write(p)
	if not today(p, "text") then notify(p[1] .. " hasn't answered yet. Try tomorrow.") return end
	change(p, 2)
	notify("Message sent")
	PHONE.answer(p.n)
end
local function quarrels(now) -- hitting a friend costs friendship
	local x, y, z = place()
	local t = {PedFindInAreaXYZ(x, y, z, 5)}
	table.remove(t, 1)
	for _, q in ipairs(t) do
		if q ~= BM.me and yes(PedIsValid, q) and num(PedGetWhoHitMeLast, q) == BM.me then
			for i, p in ipairs(PEOPLE) do
				if yes(PedIsModel, q, p[2]) and now > (O["hit" .. i] or 0) then
					O["hit" .. i] = now + 60000
					if steady(p) then UI.toast(p[1], "Careful! It's me!", "phone")
					elseif like(p) > 5 then change(p, -12) UI.toast(p[1], "What was THAT for?!", "bad") end
				end
			end
		end
	end
end
local function askDating(p)
	if steady(p) then UI.toast(p[1], "We're going steady. End that relationship first.", "phone") return end
	if dating(p) then
		setRelation(p, 0, 0)
		set(p.at, math.max(0, get(p.at, 5) - 8))
		notify("You and " .. p[1] .. " have broken up")
		return
	end
	if like(p) < 60 then UI.toast(p[1], "Let's get to know each other a little better first.", "phone") return end
	setRelation(p, 1, 0)
	UI.toast("You and " .. p[1] .. " are dating", "You can build this relationship while getting to know other people too.", "gold")
end
local function askSteady(p)
	if steady(p) then
		setRelation(p, 0, 0)
		set(p.at, 85)
		if get(106, 0) == p.n then set(106, 0) end
		activePartner()
		notify("You and " .. p[1] .. " are just friends now")
		return
	end
	if not dating(p) then UI.toast(p[1], "Let's start dating first.", "phone") return end
	if like(p) < 70 then UI.toast(p[1], "I like you, but let's get to know each other first.", "phone") return end
	setRelation(p, 2, 0)
	set(106, p.n) -- the latest steady partner is the active companion; others remain steady
	set(p.at, 100)
	LIFE.earn(200)
	UI.toast("You and " .. p[1] .. " are going steady", "Your other relationships remain intact. More to do together: Together, on the page", "gold")
end
-- ============================================================ dorm visits: boys' dorm (14) and girls' dorm (35)
local DORMS = {
	jimmy = {name = "Jimmy's dorm", area = 14, x = -502.2, y = 306.8, z = 31.5},
	hers = {name = "the girls' dorm", area = 35, x = -439, y = 322.4, z = -7.9},
}
local GIRL_MODELS = {[48] = true, [3] = true, [25] = true, [38] = true, [14] = true}
local function canVisitDorm(p) return p and p.may and GIRL_MODELS[p[2]] or false end
function SOCIAL.canVisitDorm(p) return canVisitDorm(p) end
function SOCIAL.visit() return O.visit end
function SOCIAL.isActivePartner(p) return isActivePartner(p) end
function SOCIAL.selectPartner(p) return selectPartner(p) end
local function releaseVisit(v)
	if not v then return end
	if O.holding and O.holding.ped == v.ped and SOCIAL.stopHolding then SOCIAL.stopHolding() end
	if O.visit == v then O.visit = nil end
	STREET.guest(nil)
	if yes(PedIsValid, v.ped) then
		try(PedDismissAlly, BM.me, v.ped)
		try(PedClearObjectives, v.ped)
		try(PedMakeAmbient, v.ped)
	end
end
function SOCIAL.endVisit()
	local v = O.visit
	if not v then return end
	O.visit = nil
	UI.close()
	BM.job(function()
		releaseVisit(v)
		if AreaGetVisible() == v.area then
			try(CameraFade, 400, 0)
			BM.pause(450)
			AreaTransitionXYZ(0, v.back[1], v.back[2], v.back[3])
			BM.pause(300)
			try(CameraFade, 500, 1)
		end
		notify("Dorm visit ended")
	end)
end
function SOCIAL.visitDorm(p, where)
	if not canVisitDorm(p) then notify("Only a girlfriend can invite you into her dorm") return end
	if not dating(p) then notify("You need to be dating first") return end
	if O.visit or O.out then notify("Finish the current visit or outing first") return end
	if not BM.free() or AreaGetVisible() ~= 0 or BM.busy or is(PlayerIsInAnyVehicle) then notify("Dorm visits are only available while free-roaming on foot") return end
	local d = DORMS[where]
	if not d then return end
	local bx, by, bz = place()
	UI.close()
	BM.job(function()
		try(CameraFade, 400, 0)
		BM.pause(450)
		AreaTransitionXYZ(d.area, d.x, d.y, d.z)
		BM.pause(300)
		if AreaGetVisible() ~= d.area then
			try(CameraFade, 500, 1)
			notify("Couldn't load " .. d.name)
			return
		end
		local q = bring(p)
		if not q then
			AreaTransitionXYZ(0, bx, by, bz)
			try(CameraFade, 500, 1)
			notify(p[1] .. " couldn't make it")
			return
		end
		try(PedSetPedToTypeAttitude, q, 13, 4)
		try(PedRecruitAlly, BM.me, q)
		O.visit = {p = p, ped = q, area = d.area, back = {bx, by, bz}}
		STREET.guest(q)
		try(CameraFade, 500, 1)
		UI.toast(p[1], where == "jimmy" and "Welcome to my place!" or "Come on in, Jimmy.", "phone")
	end)
end
local function runVisit()
	local v = O.visit
	if v and (AreaGetVisible() ~= v.area or is(MissionActive) or not yes(PedIsValid, v.ped)) then releaseVisit(v) end
end
SOCIAL.env = {apply = apply, partner = activePartner, name = function(p) return p[1] end, is = function(q, p) return yes(PedIsModel, q, p[2]) end,
	once = today, did = did, out = function() return O.out end, places = places, favourite = favourite, pay = pay, give = give, close = function() UI.close() end,
	go = function(p, l, mode) local spot = l and table.remove(l, 1) goOut(p, spot, true, mode, l) end,
	job = function(f) BM.job(function() f(BM.pause) end) end, finish = function(o, text, good) if O.out == o then endOuting(text, good) end end,
	team = function(p) CLUB.team(p) end}
UI.page("friend", "FRIEND", function()
	local p = O.who or PEOPLE[1]
	local items = {{"Write a message", function() SOCIAL.write(p) end, d = "Once a day. Keeps the friendship going. The answer comes a little later."},
		{"Call", function() PHONE.call(p) end, d = "Talk for a moment, and meet if you like. Counts once a day."},
		{"Hang out: " .. p[4], function() goOut(p, favourite(p)) end, d = "The place " .. p[1] .. " likes best. You walk or drive there together."},
		{"Hang out: Town Square", function() goOut(p, places()[12] or places()[1]) end, d = "Meet in town. You walk or drive there together."},
		{"Ask for help", function() help(p) end, d = "Comes over and fights on your side. Once a day, for friends."}}
	for _, g in ipairs(GIFTS) do
		local e = g
		table.insert(items, {"Present: " .. e[1], function()
			if did(p, "gift") then notify("One present a day is enough") return end
			if not pay(e[2]) then return end
			today(p, "gift")
			LIFE.count("gifts")
			if e[1] == p[3] then change(p, 9) UI.toast(p[1], "My favourite! Thank you, Jimmy!", "phone")
			else change(p, 4) UI.toast(p[1], "Oh, thanks. That's nice of you.", "phone") end
		end, function() return dollars(e[2]) end})
	end
	if dating(p) then
		table.insert(items, {"Kiss", function() SOCIAL.kiss(p) end, d = "Share a kiss when you're close enough."})
		local held = SOCIAL.holding()
		table.insert(items, {held and held.p == p and "Let go" or "Hold hands", function() if held and held.p == p then SOCIAL.stopHolding() else SOCIAL.holdHands(p) end end, d = "Walk together hand-in-hand."})
	end
	if canVisitDorm(p) and dating(p) then
		table.insert(items, {"Invite to Jimmy's dorm", function() SOCIAL.visitDorm(p, "jimmy") end, d = "Invite her to spend time in Jimmy's dorm."})
		table.insert(items, {"Visit her dorm", function() SOCIAL.visitDorm(p, "hers") end, d = "Visit her in the girls' dorm."})
	end
	if O.visit then table.insert(items, 1, {"End dorm visit", SOCIAL.endVisit, d = "Say goodbye and return outside."}) end
	if p.may then
		if not dating(p) then
			table.insert(items, {"Ask to start dating", function() askDating(p) end, d = "Needs 60% friendship. You can date more than one person."})
		elseif steady(p) then
			if not isActivePartner(p) then table.insert(items, {"Make active companion", function() selectPartner(p) end, d = "Choose who accompanies Jimmy and supplies the Together perks."}) end
			table.insert(items, {"Break up", function() askSteady(p) end, d = "End this relationship. Other relationships are unaffected."})
			table.insert(items, 1, UI.link("Together", "together", "Things for the two of you: stay together, a day out, a race, homework, the fight club as a team."))
		else
			table.insert(items, {"Break up", function() askDating(p) end, d = "End this dating relationship. Other relationships are unaffected."})
			table.insert(items, {"Ask to go steady", function() askSteady(p) end, d = "Needs 70% friendship. Makes this partner your active companion. " .. p[1] .. ": " .. TOGETHER.about(p)})
		end
	end
	return items
end, function() local p = O.who or PEOPLE[1] return {{p[1], status(p), like(p)}, {"Favourite place", p[4]}, {"Likes", p[3]}} end)
UI.page("together", "TOGETHER", function()
	local p = SOCIAL.env.partner()
	local items = {}
	if not p then return {{"You aren't going steady with anybody", nil, nil}} end
	if O.out then table.insert(items, {"Say goodbye to " .. O.out.p[1], SOCIAL.goodbye}) end
	for _, t in ipairs(TOGETHER.items(p)) do table.insert(items, {t[1], t[2], t[3], d = t[4]}) end
	return items
end)
function SOCIAL.goodbye()
	local o = O.out
	if not o then return end
	if o.mode then endOuting("See you later, Jimmy!") return end
	change(o.p, -3)
	endOuting("Oh. Okay. Another time, then.")
end
UI.page("friends", "FRIENDS", function()
	local items = {}
	if O.out then table.insert(items, {"Say goodbye to " .. O.out.p[1], SOCIAL.goodbye}) end
	if O.inv then
		table.insert(items, {"Accept: " .. O.inv.p[1], SOCIAL.accept, d = "Wants to hang out at the " .. O.inv.place[1] .. "."})
	end
	table.insert(items, UI.link("Your crew", "crew", "Recruit students, give orders, pay off prefects and police."))
	for _, p in ipairs(PEOPLE) do
		local q = p
		table.insert(items, {q[1], function() O.who = q UI.push("friend") end, function() return status(q) end, to = true, side = function() return {{"Friendship", status(q), like(q)}, {"Likes", q[3]}} end})
	end
	return items
end)

-- ============================================================ courier
local J = {}
local function dropJob(ok, text)
	if J.to and BM.goalName() == "Delivery: " .. J.to[1] then BM.goal() end
	if ok then
		local c = whole(reward(J.pay))
		give(c)
		LIFE.count("couriers")
		LIFE.earn(50 + J.streak * 10)
		LIFE.best("streak", J.streak + 1)
		UI.toast("Delivered! " .. J.streak + 1 .. " in a row", dollars(c) .. "  -  another one is waiting", "gold")
		J = {streak = J.streak + 1}
	else
		UI.toast("Delivery failed", text, "bad")
		J = {}
	end
end
function JOBS.start(factor) -- factor: pays more (a job offered on the phone)
	if J.to then dropJob(false, "You gave it up") return end
	if not BM.free() then return end
	if RACE.on() then notify("Finish the race first") return end
	if AreaGetVisible() ~= 0 then notify("Only outdoors") return end
	local x, y = place()
	local may = {}
	for _, l in ipairs(places()) do
		local d = math.sqrt((l[2] - x) * (l[2] - x) + (l[3] - y) * (l[3] - y))
		if d > 140 and d < 650 then table.insert(may, {l, d}) end
	end
	local k = table.getn(may)
	if k == 0 then notify("No orders around here") return end
	local m, n = may[math.random(k)], J.streak or 0
	-- the way is about 1.4 times as long as the straight line; every delivery in a row leaves a little less time
	local sec = math.floor(m[2] * 1.4 / 7.5 * math.max(0.7, 1 - n * 0.04) + 15)
	J = {to = m[1], streak = n, ends = GetTimer() + sec * 1000, pay = math.floor((300 + m[2] * 2 + n * 150) * (factor or 1)), began = GetTimer()}
	BM.goal("Delivery: " .. m[1][1], m[1][2], m[1][3])
	UI.close()
	UI.toast("Package for: " .. m[1][1], sec .. " seconds, " .. dollars(whole(reward(J.pay))), "phone")
end
function JOBS.label() if J.to then return "running" end end
local function runJob(now)
	if not J.to then return end
	if now < J.began then J = {} return end
	if is(MissionActive) then dropJob(false, "A mission started") return end
	local x, y = place()
	if now > J.ends then dropJob(false, "Too late") return end
	if AreaGetVisible() == 0 and (x - J.to[2]) * (x - J.to[2]) + (y - J.to[3]) * (y - J.to[3]) < 100 then dropJob(true) return end
	if UI.open or now < (J.drawT or 0) then return end
	J.drawT = now + 200
	local s = math.max(0, math.floor((J.ends - now) / 1000))
	local r = math.mod(s, 60)
	if r < 10 then r = "0" .. r end
	send("I" .. J.to[1] .. "|" .. math.floor(s / 60) .. ":" .. r)
end

-- ============================================================ fight club: the warehouse in the docks (interior 54)
-- Fists only, no prefects, no police, and nobody gets expelled: Jimmy's health is kept just above a knock-out, and that counts as lost.
local DOOR, RING = {195, -342.2, 2.1}, {x = -625, y = -158, z = 0.2}
local LADDER = { -- opponents: {model, name, factor on his own health}
	{title = "Rookie", prize = 1000, {72, "Ivan", 1}}, {title = "Brawler", prize = 1500, {99, "Davis", 1.1}}, {title = "Bruiser", prize = 2000, {22, "Hal", 1.1}},
	{title = "Contender", prize = 2500, {16, "Luis", 1.2}}, {title = "Double trouble", prize = 3500, {31, "Tad", 1}, {34, "Justin", 1}},
	{title = "Heavy", prize = 4000, {29, "Norton", 1.3}}, {title = "Outlaw", prize = 5000, {41, "Jerry", 1.2}, {43, "Leon", 1}},
	{title = "Contender for the belt", prize = 6500, {33, "Bif", 1.6}}, {title = "Three on one", prize = 8000, {12, "Damon", 1}, {18, "Bo", 1}, {13, "Kirby", 1}},
	{title = "Champion", prize = 15000, {75, "Russell", 0.6}},
}
local EXTRAS = {{99, "Davis"}, {145, "Ethan"}, {146, "Wade"}, {28, "Ricky"}, {24, "Lefty"}, {45, "Henry"}, {42, "Otto"}, {15, "Dan"}, {17, "Casey"}, {32, "Chad"}, {35, "Bryce"}}
local STAKES = {0, 500, 2000, 5000, 10000}
local C = {}
function CLUB.title() local r = LADDER[get(103, 0)] return r and r.title or "Nobody yet" end
local function pedAt(m, x, y)
	try(PedRequestModel, m)
	for i = 1, 25 do
		local p = num(PedCreateXYZ, m, x, y, RING.z)
		if p and p ~= -1 and yes(PedIsValid, p) then return p end
		BM.pause(80)
	end
end
local function remove(p) if p and yes(PedIsValid, p) then try(PedDelete, p) end end
local function shout(big, small, ms) -- large text in the middle, for a while
	local t = 0
	BM.pause(ms, function()
		local now = GetTimer()
		if now > t then t = now + 150 send("Y" .. big .. "|" .. (small or "")) end
		return C.quit
	end)
end
local function inRing()
	PlayerSetPosXYZ(RING.x, RING.y, RING.z)
	try(PedSetWeapon, BM.me, -1, 0)
end
local function opponents(foes)
	C.foes = {}
	for i, f in ipairs(foes) do
		local p = pedAt(f[1], RING.x + 3.5, RING.y + (i - 1) * 1.6)
		if p then
			try(PedClearAllWeapons, p)
			local hp = math.floor((num(PedGetMaxHealth, p) or 100) * (f[3] or 1))
			try(PedSetMaxHealth, p, hp)
			try(PedSetHealth, p, hp)
			try(PedSetPedToTypeAttitude, p, 13, 0)
			try(PedSetStationary, p, true)
			table.insert(C.foes, {ped = p, name = f[2], max = hp, hp = hp})
		end
	end
	return table.getn(C.foes) > 0
end
local function bout(title, foes, mate) -- one fight; true when he wins, nil when nobody came. mate = who fights on his side
	inRing()
	local max = maxHealth()
	PlayerSetHealth(max)
	try(PedSetMinHealth, BM.me, 12)
	if mate then
		mate = pedAt(mate[2], RING.x - 0.5, RING.y + 1.8)
		C.mate, STREET.partner = mate, mate
		if mate then try(PedSetPedToTypeAttitude, mate, 13, 4) try(PedSetMinHealth, mate, 20) try(PedSetStationary, mate, true) end
	end
	if not opponents(foes) then shout("No opponent showed up", "", 2000) return nil end
	C.hold = true
	try(PlayerSetControl, 0)
	local who = C.foes[1].name
	if table.getn(foes) > 1 then who = table.getn(foes) .. " FIGHTERS" end
	shout("JIMMY  VS  " .. who, title, 1600)
	for n = 3, 1, -1 do shout(n, title, 800) end
	C.hold = nil
	try(PlayerSetControl, 1)
	if mate then try(PedSetStationary, mate, false) end
	for _, f in ipairs(C.foes) do try(PedSetStationary, f.ped, false) try(PedAttack, f.ped, BM.me, 3) end
	local start, push, show, won = GetTimer(), 0, 0, nil
	BM.pause(300000, function()
		local now = GetTimer()
		if AreaGetVisible() ~= 54 or C.quit then won = false return true end
		local up, bars = 0, "F" .. math.max(0, math.floor(((PlayerGetHealth() or 0) - 12) * 100 / math.max(1, max - 12))) .. "|" .. FIGHT.me()
		for _, f in ipairs(C.foes) do
			local hp = num(PedGetHealth, f.ped)
			if not yes(PedIsValid, f.ped) or yes(PedIsDead, f.ped) or not hp or hp <= 0 then f.hp = 0 else f.hp = hp up = up + 1 end
			bars = bars .. "|" .. math.floor(f.hp * 100 / math.max(1, f.max)) .. "|" .. f.name
		end
		if now > show and not UI.open then
			show = now + 150
			send(bars)
			if now - start < 900 then send("YFIGHT!|") end
		end
		if up == 0 then won = true return true end
		if (PlayerGetHealth() or 0) <= 14 then won = false return true end
		if now > push then
			push = now + 2500
			if (num(PlayerGetPunishmentPoints) or 0) > 0 then PlayerSetPunishmentPoints(0) end
			for _, f in ipairs(C.foes) do
				if f.hp > 0 then
					if not yes(PedIsInCombat, f.ped) then try(PedAttack, f.ped, BM.me, 3) end
					if mate and not yes(PedIsInCombat, mate) then try(PedAttack, mate, f.ped, 3) end
				end
			end
		end
	end)
	C.time = math.floor((GetTimer() - start) / 1000)
	BM.pause(won and 1200 or 200)
	for _, f in ipairs(C.foes) do remove(f.ped) end
	C.foes = nil
	return won or false
end
local function settle(done) -- after a change of the place
	BM.pause(6000, function() return not is(AreaIsLoading) and done() end)
	UI.close()
	try(PlayerSetControl, 1)
	try(CameraFade, 300, 1)
end
local function run(f) -- the way in, what happens there, and the way out again
	if not BM.free() then return end
	if is(PlayerIsInAnyVehicle) then notify("Only on foot") return end
	UI.close()
	BM.job(function()
		C = {back = DOOR}
		local x, y, z = place()
		if AreaGetVisible() == 0 then C.back = {x, y, z} end
		STREET.dismiss(true)
		BM.busy = "the fight club"
		AreaTransitionXYZ(54, RING.x, RING.y, RING.z)
		settle(function() return AreaGetVisible() == 54 end)
		if AreaGetVisible() == 54 then f() else notify("The warehouse is closed") end
		for _, e in ipairs(C.foes or {}) do remove(e.ped) end
		remove(C.mate)
		STREET.partner = nil
		try(PedSetMinHealth, BM.me, 0)
		local back = C.back
		C = {}
		if not is(IsInTitleMenu) and AreaGetVisible() == 54 then
			PlayerSetHealth(maxHealth())
			try(PlayerSetPunishmentPoints, 0)
			UI.close()
			AreaTransitionXYZ(0, back[1], back[2], back[3])
			settle(function() return true end)
		end
		BM.busy = nil
	end)
end
local function result(won, prize, xp)
	if won then
		prize = whole(reward(prize))
		give(prize)
		LIFE.count("wins")
		LIFE.earn(xp)
		try(SoundPlay2D, "RightAnswer")
		shout("WINNER", dollars(prize) .. "   " .. xp .. " XP   " .. C.time .. " s", 2800)
	else
		LIFE.count("losses")
		try(SoundPlay2D, "WrongAnswer")
		shout("KNOCKED OUT", "Better luck next time", 2800)
	end
end
local function ladder(i)
	local r, rank = LADDER[i], get(103, 0)
	if i > rank + 1 then notify("Win the fights before it first") return end
	run(function()
		local won = bout(r.title, r)
		if won == nil then return end
		local prize = r.prize
		if i <= rank then prize = math.floor(prize / 4) end
		result(won, prize, 60 + i * 20)
		if won and i == rank + 1 then
			set(103, i)
			if i == table.getn(LADDER) then UI.toast("FIGHT CLUB CHAMPION", "Nobody in Bullworth hits harder", "gold")
			else UI.toast("New rank: " .. r.title, "Next: " .. LADDER[i + 1].title, "gold") end
		end
	end)
end
function CLUB.team(p) -- together.lua: the two of them against three
	run(function()
		today(p, "team")
		local foes, at = {}, math.random(table.getn(EXTRAS))
		for i = 1, 3 do local e = EXTRAS[math.mod(at + i * 3, table.getn(EXTRAS)) + 1] table.insert(foes, {e[1], e[2], 1}) end
		local won = bout("Jimmy and " .. p[1], foes, p)
		if won ~= nil then result(won, 1500, 120) end
	end)
end
local function survival()
	run(function()
		local wave, earned = 0, 0
		while not C.quit and AreaGetVisible() == 54 do
			local foes = {}
			for k = 1, math.min(4, 1 + math.floor(wave / 2)) do
				local e = EXTRAS[math.random(table.getn(EXTRAS))]
				table.insert(foes, {e[1], e[2], 0.6 + wave * 0.08})
			end
			if not bout("Wave " .. wave + 1, foes) then break end
			wave = wave + 1
			earned = earned + 300 + wave * 200
		end
		local best = LIFE.best("waves", wave)
		give(reward(earned))
		LIFE.earn(25 * wave)
		if wave > 0 then LIFE.count("wins") end
		shout(wave .. " waves", dollars(whole(reward(earned))) .. (best and "   New record!" or "   Record: " .. LIFE.stat("waves")), 3000)
	end)
end
local function bet() -- one fight against somebody, for money
	local stake = STAKES[get(104, 2)] or 500
	if money() < stake then notify("You don't have " .. dollars(stake)) return end
	run(function()
		if stake > 0 then try(PlayerAddMoney, -stake, false) end
		local e = EXTRAS[math.random(table.getn(EXTRAS))]
		local won = bout(e[2] .. ", stake " .. dollars(stake), {{e[1], e[2], 1 + stake / 10000}})
		if won == nil then give(stake) return end
		result(won, stake * 2, 40 + stake / 200)
	end)
end
function CLUB.hold() return C.hold end
function CLUB.foes() return C.foes ~= nil end -- a fight is on: the club shows the bars itself
function CLUB.next() -- who is next, and for how much; nothing when he is the champion
	local r = LADDER[get(103, 0) + 1]
	if r then return r[1][2] .. (r[2] and ", " .. r[2][2] or "") .. (r[3] and ", " .. r[3][2] or ""), dollars(r.prize) end
end
function CLUB.fight() ladder(math.min(get(103, 0) + 1, table.getn(LADDER))) end
UI.page("club", "FIGHT CLUB", function()
	if BM.busy then
		local t = {{"Leave", function() C.quit = true UI.close() end, d = "Out of the warehouse, back to where you came from."}}
		if TRAIN.on() then table.insert(t, MOKUJIN.on() and {"Combo practice", function() TRAIN.start(0) end} or {"Mokujin practice", TRAIN.mokujin}) end
		return t
	end
	local items = {{"Survival", survival, function() return "record " .. LIFE.stat("waves") end, d = "Wave after wave until you go down. The prize grows with every wave."},
		{"Fight for money", bet, function() return dollars(STAKES[get(104, 2)] or 500) end, d = "One fight. Win and the stake doubles. Left and Right change it.",
			adj = function(way) local n = table.getn(STAKES) set(104, math.mod(get(104, 2) - 1 + way + n, n) + 1) end}}
	for i, r in ipairs(LADDER) do
		local n, e = i, r
		table.insert(items, {i .. ". " .. r.title, function() ladder(n) end, function()
			if n <= get(103, 0) then return "won" elseif n == get(103, 0) + 1 then return dollars(e.prize) end
			return "locked"
		end, d = "Against " .. e[1][2] .. (e[2] and ", " .. e[2][2] or "") .. (e[3] and ", " .. e[3][2] or "") .. "."})
	end
	return items
end)

-- ============================================================ combo practice in the same room. combat.lua reports what landed
local P = {}
local BITS = {}
do local b = 1 for i = 1, 22 do BITS[i] = b b = b * 2 end end
local function styleAt() for i, n in ipairs(FIGHT.names()) do if n == FIGHT.style().name then return 399 + i end end return 400 end
function TRAIN.list() return COMBAT.list(FIGHT.style()) end
local function bit(i) if i > 22 then return styleAt() + 40, BITS[i - 22] end return styleAt(), BITS[i] end -- 22 in a number, two numbers for a style
function TRAIN.done(i)
	local at, b = bit(i)
	return b and math.mod(math.floor(get(at, 0) / b), 2) == 1
end
function TRAIN.count()
	local n, all = 0, table.getn(TRAIN.list())
	for i = 1, all do if TRAIN.done(i) then n = n + 1 end end
	return n, all
end
function TRAIN.on() return P.on end
function TRAIN.partner() return P.on and P.ped or nil end
local CAST = {99, 85, 146, 17} -- Mokujin: whose own moves foe.lua knows; the next one if it doesn't

function TRAIN.free() return P.on and P.n == 0 end -- no combo chosen: the one-button combo may be used as well
local function choose(n)
	local l = TRAIN.list()
	local all = table.getn(l)
	if n < 0 then n = all elseif n > all then n = 0 end
	P.n, P.trial, P.at, P.ok, P.demo, P.fail, P.drawT = n, l[n], 0, nil, nil, nil, 0
	P.steps = {}
	if P.trial then for i = 2, table.getn(P.trial) do table.insert(P.steps, P.trial[i]) end end
	COMBAT.stop()
end
function TRAIN.landed(id)
	if not P.on or not P.trial or P.ok then return end
	P.fail, P.drawT = nil, 0
	if P.steps[P.at + 1] == id then P.at = P.at + 1
	elseif P.steps[1] == id then P.at = 1
	else
		if P.at > 0 then P.fail = GetTimer() end
		P.at = 0
	end
	if P.at < table.getn(P.steps) then return end
	P.ok = GetTimer()
	if P.showing then return end
	try(SoundPlay2D, "RightAnswer")
	local at, b = bit(P.n)
	if b and not TRAIN.done(P.n) then
		set(at, get(at, 0) + b)
		LIFE.earn(15)
		local n, all = TRAIN.count()
		if n == all then UI.toast("All combos learned", FIGHT.style().name, "gold") LIFE.earn(150) end
	end
end
function TRAIN.ended() -- the combo is over
	if not P.on or not P.trial or P.ok then return end
	if P.at > 0 then P.fail = GetTimer() end
	P.at, P.showing, P.drawT = 0, nil, 0
end
local function beside() -- both back to their places, face to face
	PlayerSetPosXYZ(RING.x, RING.y, RING.z)
	try(PedSetPosXYZ, P.ped, RING.x + 1.3, RING.y, RING.z)
	try(PedFaceObjectNow, BM.me, P.ped, 2)
	try(PedFaceObjectNow, P.ped, BM.me, 3)
end
local function partner(m)
	P.ped = pedAt(m or 99, RING.x + 1.3, RING.y)
	if not P.ped then return false end
	try(PedClearAllWeapons, P.ped)
	try(PedSetMaxHealth, P.ped, 5000)
	try(PedSetHealth, P.ped, 5000)
	try(PedIgnoreStimuli, P.ped, true)
	try(PedSetStationary, P.ped, true)
	return true
end
local function drawPractice(now)
	if UI.open or now < P.drawT and P.drawT - now < 1000 then return end
	P.drawT = now + 180
	if MOKUJIN.on() then
		local won, lost, n = MOKUJIN.score()
		send("IMOKUJIN: " .. MOKUJIN.who() .. "|Round " .. n .. "   You " .. won .. " : " .. lost .. "    D-pad left / right: another fighter    Hold D-pad Down: menu")
		if BM.S.bars then send("F" .. math.max(0, math.floor(((PlayerGetHealth() or 0) - 12) * 100 / math.max(1, maxHealth() - 12))) .. "|" .. FIGHT.me() .. "|" .. MOKUJIN.health() .. "|MOKUJIN") end
		if P.big and now < P.bigT then send("Y" .. P.big) end
		return
	end
	if not P.trial then
		send("IFREE PRACTICE|D-pad right: the first of " .. table.getn(TRAIN.list()) .. " combos    Hold D-pad Down: menu")
		return
	end
	local line = ""
	for i, id in ipairs(P.steps) do
		if i > P.at then
			local how = COMBAT.how(FIGHT.style(), id)
			if i == P.at + 1 then line = "Now: " .. how elseif i == P.at + 2 then line = line .. "   then: " .. how elseif i < P.at + 6 then line = line .. ", " .. how end
		end
	end
	if line == "" then line = "All hits landed" end
	local learned = TRAIN.done(P.n) and "  (learned)" or ""
	send("I" .. P.n .. " / " .. table.getn(TRAIN.list()) .. "  " .. P.trial[1] .. learned .. "|" .. line .. "   -   D-pad left / right: combo, up: show me")
	if P.ok and not P.showing then send("YDONE!|" .. P.trial[1])
	elseif P.showing then send("YWATCH|" .. P.trial[1])
	elseif P.fail and now - P.fail < 1200 then send("YAgain!|") end
end
local function look() -- a few times a second: is everything as it should be?
	if not yes(PedIsValid, P.ped) or yes(PedIsDead, P.ped) then P.lost = true return false end
	if MOKUJIN.on() then
		if STREET.treeOf(P.ped, GetTimer()) then P.known = GetTimer()
		elseif not P.known and GetTimer() - P.came > 6000 and CAST[P.cast + 1] then P.swap = true end
	else
		if COMBAT.combo() then return true end
		try(PedSetHealth, P.ped, 5000)
		PlayerSetHealth(maxHealth())
	end
	if (num(PlayerGetPunishmentPoints) or 0) > 0 then PlayerSetPunishmentPoints(0) end
	local a, b = PedGetPosXYZ(P.ped)
	local x, y = place()
	if not UI.open and a and (a - x) * (a - x) + (b - y) * (b - y) > 36 then beside() end
	return true
end
local function practise() -- every frame; true = enough
	local now = GetTimer()
	if C.quit or AreaGetVisible() ~= 54 then return true end
	if now > (P.slow or 0) then
		P.slow = now + 400
		if not look() then return true end
	end
	MOKUJIN.update(now)
	if P.swap then return true end
	if P.demo and now > P.demo and not UI.open then P.demo = nil COMBAT.play(P.steps) end
	if P.ok and now - P.ok > 1700 then
		if P.showing then P.showing = nil choose(P.n) else choose(P.n + 1) end
	end
	if P.style ~= FIGHT.style().name or P.adv ~= BM.S.advanced then
		P.style, P.adv = FIGHT.style().name, BM.S.advanced
		if table.getn(TRAIN.list()) == 0 then return true end
		if P.trial then choose(1) end
	end
	if not UI.open and MOKUJIN.on() then
		if not COMBAT.aiming() and (BM.hit(0, now) or BM.hit(1, now)) then MOKUJIN.skip() end
	elseif not UI.open then
		local l, r, u = BM.hit(0, now), BM.hit(1, now), BM.hit(2, now)
		if COMBAT.aiming() then l, r = nil, nil end -- there they change the targeting
		if l then choose(P.n - 1) elseif r then choose(P.n + 1)
		elseif u and P.trial then choose(P.n) beside() P.demo, P.showing = now + 500, true end
	end
	drawPractice(now)
end
local function copycat() -- in the job: he comes in as Mokujin
	P.came = GetTimer()
	MOKUJIN.start({ped = function() return P.ped end, again = beside, shout = function(a, b, ms) P.big, P.bigT, P.drawT = a .. "|" .. b, GetTimer() + ms, 0 end})
end
function TRAIN.mokujin() TRAIN.start(0, true) end
function TRAIN.start(n, moku)
	if P.on then
		if moku and not MOKUJIN.on() then P.cast = 1 copycat() elseif not moku and MOKUJIN.on() then
			MOKUJIN.stop()
			try(PedSetMinHealth, P.ped, 0) try(PedSetMaxHealth, P.ped, 5000) try(PedSetHealth, P.ped, 5000)
			try(PedClearObjectives, P.ped) try(PedIgnoreStimuli, P.ped, true) try(PedSetStationary, P.ped, true)
		end
		choose(n or 0)
		UI.close()
		return
	end
	if table.getn(TRAIN.list()) == 0 then notify("Choose another fighting style first") return end
	run(function()
		inRing()
		if not partner() then P = {} notify("Nobody to practise with") return end
		P.on, P.style, P.adv = true, FIGHT.style().name, BM.S.advanced
		choose(n or 0)
		beside()
		try(PedSetMinHealth, BM.me, 12)
		P.cast = 1
		if moku then copycat() end
		repeat
			P.swap = nil
			BM.pause(7200000, practise)
			if P.swap then -- nobody knows his moves: somebody else
				remove(P.ped)
				P.cast = P.cast + 1
				if partner(CAST[P.cast]) then copycat() else P.swap = nil end
			end
		until not P.swap
		if P.lost then notify("The practice is over") end
		MOKUJIN.stop()
		remove(P.ped)
		COMBAT.stop()
		P = {}
	end)
end

-- ============================================================ every frame
local last
function LIFE.update(now)
	if not UI.loaded then return end
	if last and now < last - 1000 then J, O = {}, {t = 0} GARAGE.reset() RACE.reset() end -- another save
	last = now
	runLife(now)
	runJob(now)
	if not BM.hasJob() and not BM.busy then GARAGE.update(now) end
	if now >= O.t or O.t - now > 1000 then
		O.t = now + 500
		runOuting(now)
		runVisit()
		runHolding()
		runRide(now)
		if not BM.busy then invites(now) quarrels(now) end
	end
	flush(now)
end
