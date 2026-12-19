-- BULLY MODERN - going steady: what the two of them can do together, and somebody who always stands by Jimmy. The same file runs on the PC and on the
-- PS Vita. They spend time together; nothing more than that.
-- TOGETHER.start(env): partner() = the person, or nil  name(p) is(ped, p)  once(p, what) = true the first time today  did(p, what)  out() = who is
-- with him now {p, ped, mode}  go(p, places, mode)  race(p, place)  places() favourite(p)  pay(cents) give(cents)  apply() = the perks have changed  job(f)  close()  team(p)  finish(o, text, good)
TOGETHER = {}
local try, num, yes, is, notify = BM.try, BM.num, BM.yes, BM.is, BM.notify
local JIMMY = 13
local E
local T = {t = 0}
function TOGETHER.start(env) E = env end
local function say(p, text) UI.toast(E.name(p), text, "phone") end
local function any(t) return t[math.random(table.getn(t))] end
local function apart(a, b) return math.sqrt((a[2] - b[2]) * (a[2] - b[2]) + (a[3] - b[3]) * (a[3] - b[3])) end
local function heal() PlayerSetHealth(num(PedGetMaxHealth, BM.me) or 200) end

-- ============================================================ what each of them is good for, while they go steady: {what, how much, text}
local PERK = {Zoe = {"race", 0.3, "Races and drifting bring 30% more XP."}, Beatrice = {"study", 0.25, "Homework together brings 50% more XP instead of 25%."},
	Lola = {"cars", 0.25, "Everything for your vehicles costs a quarter less."}, Pinky = {"gift", 2, "The daily present is three times as big."},
	Mandy = {"cheer", 2, "Your power fills up by itself in a fight while Mandy is near."}, Gord = {"money", 0.1, "You earn 10% more money."},
	Kirby = {"hit", 0.1, "Your punches and kicks hit 10% harder."}, Cornelius = {"xp", 0.1, "10% more XP for everything, on top of the usual."},
	Vance = {"bribe", 0.25, "Bribes and recruits cost a quarter less."}, Trent = {"crew", 1, "One more in your crew."}}
function TOGETHER.perk(id) -- 0: nobody brings that
	local p = E and E.partner()
	local k = p and PERK[E.name(p)]
	return k and k[1] == id and k[2] or 0
end
function TOGETHER.about(p) return PERK[E.name(p)] and PERK[E.name(p)][3] or "" end

-- ============================================================ things to do
local function dayOut(p) -- the favourite place, and two more on the way
	local stops, all = {E.favourite(p)}, E.places()
	for n = 1, 2 do
		local may = {}
		for _, l in ipairs(all) do
			local ok = apart(l, stops[n]) > 60 and apart(l, stops[n]) < 450
			for _, s in ipairs(stops) do if s == l then ok = false end end
			if ok then table.insert(may, l) end
		end
		if may[1] then table.insert(stops, any(may)) else break end
	end
	E.go(p, stops, "day")
end
local function raceTo(p)
	local x, y = PlayerGetPosXYZ()
	local here, best = {"", x, y}, nil
	for _, l in ipairs(E.places()) do
		local d = apart(l, here)
		if d > 45 and d < 170 and (not best or math.abs(d - 90) < math.abs(apart(best, here) - 90)) then best = l end
	end
	if not best then notify("No place near enough to race to") return end
	E.go(p, {best}, "race")
end
local function with(p) -- is this one here right now?
	local o = E.out()
	if o and o.p == p and yes(PedIsValid, o.ped) then return o.ped end
	notify("Meet " .. E.name(p) .. " first")
end
local function meal(p)
	local q = with(p)
	if not q then return end
	if E.did(p, "meal") then notify("You two already ate today") return end
	if not E.pay(800) then return end
	E.once(p, "meal")
	E.close()
	heal()
	try(PedSetHealth, q, num(PedGetMaxHealth, q) or 100)
	LIFE.earn(40)
	say(p, any({"Best fries in Bullworth. Thanks, Jimmy!", "Way better than the cafeteria.", "Next time it's on me."}))
end
local function study(p)
	local q = with(p)
	if not q then return end
	if E.did(p, "study") then notify("Enough homework for today") return end
	E.once(p, "study")
	E.close()
	E.job(function(pause)
		try(CameraFade, 500, 0)
		pause(900)
		try(CameraFade, 500, 1)
		T.boost = GetTimer() + 600000
		T.boostFrom = GetTimer()
		LIFE.earn(80)
		UI.toast("Homework done together", 25 + 100 * TOGETHER.perk("study") .. "% more XP for ten minutes", "gold")
		say(p, any({"See? It wasn't that hard.", "You're smarter than you let on, Hopkins.", "If Galloway asks, you did it all yourself."}))
	end)
end
local function sparring(p)
	if E.did(p, "team") then notify(E.name(p) .. " has had enough fighting for today") return end
	E.team(p)
end
-- {name, what it does, what is kept for "once a day", text}
TOGETHER.LIST = {
	{"Stay with me", function(p) E.go(p, nil, "stay") end, nil, "Comes along wherever you go, on foot or in the car, and stands up for you. Until you say goodbye."},
	{"A day out", dayOut, "day", "Three places one after the other, the favourite one first. 250 XP."},
	{"Race me there", raceTo, "race", "On foot, to a place close by. Who gets there first? 100 XP if you win, 40 if you don't."},
	{"Get something to eat", meal, "meal", "$8 for two, while you are out together. Both of you feel better afterwards."},
	{"Do homework", study, "study", "While you are out together. 80 XP, and 25% more XP for the next ten minutes."},
	{"Fight club as a team", sparring, "team", "The two of you against three. $15 and 120 XP."},
}
function TOGETHER.items(p) -- for the menu: {name, run, value, text}
	local items = {}
	table.insert(items, {"Good for", nil, function() return "see below" end, TOGETHER.about(p)})
	for _, t in ipairs(TOGETHER.LIST) do
		local e = t
		table.insert(items, {e[1], function() e[2](p) end, function() return e[3] and E.did(p, e[3]) and "done today" or "" end, e[4]})
	end
	return items
end
function TOGETHER.boost() -- doing homework together pays off for a while
	local now = GetTimer()
	if T.boost and now < T.boost and now >= T.boostFrom then return 0.25 + TOGETHER.perk("study") + TOGETHER.perk("xp") end
	return TOGETHER.perk("xp")
end

-- the race: o = who is with him, from the outings
local LINE = 81 -- 9 metres from the place
function TOGETHER.race(o, now)
	local x, y = PlayerGetPosXYZ()
	local ok, px, py = pcall(PedGetPosXYZ, o.ped)
	if not ok or not px then return end
	if not o.go then
		o.go, o.count = now + 3000, 3
		try(PedClearObjectives, o.ped)
	end
	if now < o.go then
		local n = math.ceil((o.go - now) / 1000)
		if n ~= o.said then o.said = n notify(n .. "...") end
		return
	end
	if o.said ~= 0 then o.said = 0 notify("GO!") end
	if is(PlayerIsInAnyVehicle) then E.finish(o, "On foot, I said! That doesn't count.") return end
	local l = o.place
	if now > (o.push or 0) then
		o.push = now + 2500
		try(PedMoveToXYZ, o.ped, 2, l[2], l[3], l[4])
	end
	if (x - l[2]) * (x - l[2]) + (y - l[3]) * (y - l[3]) < LINE then
		LIFE.earn(100)
		E.finish(o, "You won the race. Rematch tomorrow!", true)
	elseif (px - l[2]) * (px - l[2]) + (py - l[3]) * (py - l[3]) < LINE then
		LIFE.earn(40)
		E.finish(o, "Too slow, Hopkins! But it was fun.", true)
	elseif now - o.go > 150000 then E.finish(o, "Where were you? Let's call it a draw.", true) end
end

-- ============================================================ the two of them at once: guard and D-pad Down, locked on to somebody, with the partner near.
-- The partner stuns them, Jimmy does his heavy move, and the partner's kick ends it.
local WAIT_MS, NEAR = 25000, 144
local FIRST, LAST = COMBAT.m("cross"), COMBAT.m("thrust", "fall", 10)
local KNOCKED = "/Global/HitTree/Standing/Melee/Generic/KNOCKDOWN/FRONTKNOCKDOWNHARD/front/front"
local D = {} -- at = the attack that runs, next = when the next one may come
local function up(p) return p and p >= 0 and yes(PedIsValid, p) and not yes(PedIsDead, p) and (num(PedGetHealth, p) or 0) > 0 end
local function apart2(a, b)
	local ok, x, y = pcall(PedGetPosXYZ, a)
	local ok2, u, v = pcall(PedGetPosXYZ, b)
	if not ok or not ok2 or not x or not u then return 1000000 end
	return (x - u) * (x - u) + (y - v) * (y - v)
end
local function ready(now) -- partner and opponent, when it could start now
	local q, foe = STREET.partner, LOCK.target()
	if D.at or now < (D.next or 0) or not COMBAT.advanced() or is(MissionActive) or not up(q) or not up(foe) or foe == q then return end
	if FOE.distance(foe) > 5 or apart2(BM.me, q) > NEAR or yes(PedIsInAnyVehicle, q) or yes(PedIsPlaying, BM.me, "/Global/HitTree", true) or yes(PedIsPlaying, BM.me, "/Global/Actions/Grapples", true) then return end
	return q, foe
end
function TOGETHER.held() return STREET.partner ~= nil and LOCK.target() ~= nil and COMBAT.advanced() and (BM.down(12) or BM.down(13)) end -- D-pad Down belongs to this now
local function move(d, mv) -- the partner's part; only somebody whose own fighter is known can be put back into it
	if not d.tree then return end
	try(PedFaceObjectNow, d.q, d.foe, 2)
	try(PedSetActionNode, d.q, "/Global/" .. mv[1] .. (mv[4] or "/Offense/") .. mv[2], "Act/Anim/" .. mv[1] .. ".act")
end
local function home(d)
	if d.tree and up(d.q) and not yes(PedIsPlaying, d.q, "/Global/HitTree", true) then try(PedSetActionNode, d.q, "/Global/" .. d.tree, "Act/Anim/" .. d.tree .. ".act") end
	D.at = nil
end
local function duo(now) -- every frame
	if D.last and now < D.last - 1000 then D = {} end -- another save
	D.last = now
	local d = D.at
	if d then
		local t = now - d.t
		if not up(d.q) or not up(d.foe) or is(MissionActive) then home(d) return end
		if d.step == 0 and t >= FIRST[5] then
			d.step = 1
			COMBAT.hurt(d.foe, 6)
			if not up(d.foe) then home(d) FIGHT.shout("TEAM UP!", "Jimmy and " .. d.name, 1200) return end
			COMBAT.stun(now, d.foe, 1300, "TEAM UP!")
			COMBAT.free(now, 1500)
			COMBAT.play({"heavy"})
		elseif d.step == 1 and t >= 1050 then
			d.step = 2
			move(d, LAST)
		elseif d.step == 2 and t >= 1050 + LAST[5] then
			d.step = 3
			COMBAT.stun(now, d.foe, 0)
			COMBAT.hurt(d.foe, LAST.hurt)
			try(PedSetActionNode, d.foe, KNOCKED, "Act/HitTree.act")
			COMBAT.knock(now, d.foe, LAST)
			FIGHT.shout("TEAM UP!", "Jimmy and " .. d.name, 1200)
		elseif d.step == 3 and t >= 1050 + LAST[3] then home(d) end
		return
	end
	local press = TOGETHER.held() and BM.down(3)
	local hit = press and not D.press
	D.press = press
	local q, foe = ready(now)
	if not q then
		if hit and now < (D.next or 0) then notify("Team-up: " .. math.ceil((D.next - now) / 1000) .. " s") end
		return
	end
	if not hit then
		if now > (D.told or 0) then D.told = now + 120000 notify("Team-up ready: guard + D-pad Down") end
		return
	end
	local p = E.partner()
	D.next = now + WAIT_MS
	D.at = {q = q, foe = foe, t = now, step = 0, tree = STREET.treeOf(q, now), name = p and E.name(p) or "a friend"}
	if apart2(q, foe) > 4 then -- over here: next to Jimmy, where there is room
		local x, y, z = PlayerGetPosXYZ()
		local ok, fx, fy = pcall(PedGetPosXYZ, foe)
		local l = math.max(0.1, math.sqrt((fx - x) * (fx - x) + (fy - y) * (fy - y)))
		try(PedSetPosXYZ, q, x - (fy - y) / l * 0.8, y + (fx - x) / l * 0.8, z)
	end
	move(D.at, FIRST)
end

-- ============================================================ always on Jimmy's side, whatever the story does to the others of the group
local BACK = {"Hey! Leave Jimmy alone!", "You pick on him, you pick on me!", "Need a hand, Jimmy?"}
local GIFT = {"Found this and thought of you.", "Saved you something. Don't spend it all at once!", "For you. Just because."}
local function loyal(q, now)
	if (num(PedGetPedToTypeAttitude, q, JIMMY) or 4) ~= 4 then try(PedSetPedToTypeAttitude, q, JIMMY, 4) end
	if yes(PedIsInCombat, q) and num(PedGetTargetPed, q) == BM.me then -- somebody got in somebody's way: forgotten already
		try(PedClearObjectives, q)
		try(PedClearHasAggressed, q)
		T.help = now + 2000
	end
end
function TOGETHER.update(now)
	if E then duo(now) end
	if now < T.t and T.t - now < 1000 then return end
	if T.last and now < T.last - 1000 then T = {t = 0} end -- another save
	T.last, T.t = now, now + 400
	if not E or BM.busy then return end -- the fight club says itself who is on his side
	STREET.partner = nil
	local p = E.partner()
	if T.who ~= p or not T.applied then T.who, T.applied = p, true E.apply() end -- crew and bribes
	if not p or is(MissionActive) then return end -- a mission decides itself who does what
	local x, y, z = PlayerGetPosXYZ()
	local list = {PedFindInAreaXYZ(x, y, z, 25)}
	table.remove(list, 1)
	local q
	for _, c in ipairs(list) do if c ~= BM.me and yes(PedIsValid, c) and not yes(PedIsDead, c) and E.is(c, p) then q = c break end end
	if not q then return end
	STREET.partner = q
	if D.at then return end
	loyal(q, now)
	local foe = FOE.near(9)[1]
	if foe and TOGETHER.perk("cheer") > 0 then COMBAT.charge(TOGETHER.perk("cheer")) end
	if foe and now > (T.help or 0) and not yes(PedIsInCombat, q) and not yes(PedIsInAnyVehicle, q) then
		T.help = now + 2500
		try(PedAttack, q, foe, 3)
		if now > (T.told or 0) then T.told = now + 60000 say(p, any(BACK)) end
	end
	if E.once(p, "treat") then -- once a day, when they meet
		E.give(math.random(3, 10) * 100 * (1 + TOGETHER.perk("gift")))
		say(p, any(GIFT))
	end
end
