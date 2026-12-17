-- BULLY MODERN for PS Vita - in-game menu (runs as a normal game script; Lua 5.0, no DSL)
-- Hold D-pad Down to open. Up/Down move, Cross select, Circle back, Left/Right change or jump.

-- the game takes scripts of up to 100 KB only, so there are three
ImportScript("BModStr.lua") -- data.lua and street.lua
ImportScript("BModFgt.lua") -- combat.lua
local LANDMARKS, CLOTHES, STYLES = BMDATA[1], BMDATA[2], COMBAT.STYLES
local UP, DOWN, LEFT, RIGHT, CROSS, CIRCLE, TRIANGLE = 2, 3, 0, 1, 7, 8, 9
local OPEN_MS, ROWS = 600, 6
local S = {god = false, wanted = false, ammo = false, ko = false, jump = false, clock = false, tri = true, sprint = false, money = 1,
	map = false, info = false, anim = true, drag = true, power = 1, fightM = true, flow = true, auto = "Off", hits = true}
for k, v in pairs(STREET.DEFAULTS) do S[k] = v end
local open, stack, cursor, toastText, toastT = false, {}, 1, nil, 0
local job, dirty, drawn = nil, true, 0
local held, rep = {}, {}
local me = 0

-- calls a game function safely; returns ok, results...
local function try(f, ...)
	if type(f) ~= "function" then return false end
	return pcall(f, unpack(arg))
end
local function yes(f, ...)
	local ok, v = try(f, unpack(arg))
	return ok and v and v ~= 0
end
local function notify(s) toastText, toastT, dirty = s, GetTimer(), true end

-- The Vita port never draws script text, so the menu's lines go out through TextPrintString(text, secs, 0),
-- which keeps them in the game's five generic text slots, and the bmoverlay plugin draws every slot that
-- starts with "BM:". Lines are joined with "|"; a line starting with # is a title, > the selected row, ~ a hint.
-- The mobile game's string library is not Lua's: string.find is a plain substring search and
-- string.format only formats numbers. Nothing here may use either on text; ".." is all there is.
-- Lines are short (labels stay under 60 characters), so four fit in one 255-byte slot.
local function show(lines, secs)
	try(TextClear)
	local chunk, inChunk, used = nil, 0, 0
	for _, l in ipairs(lines) do
		if chunk and inChunk == 4 then
			if used < 5 then try(TextPrintString, "BM:" .. chunk, secs, 0) end
			used, chunk, inChunk = used + 1, nil, 0
		end
		if chunk then chunk = chunk .. "|" .. l else chunk = l end
		inChunk = inChunk + 1
	end
	if chunk and used < 5 then try(TextPrintString, "BM:" .. chunk, secs, 0) end
end
local function say(s, secs) show({"#" .. s}, secs) end

-- For calls made every frame. try() and yes() build a table each time ("..." in Lua 5.0), and the game stands still
-- while such leftovers are cleared up; this does not. Only for functions without arguments.
local function is(f)
	local ok, v = pcall(f)
	return ok and v and v ~= 0
end
local function ready()
	if not is(SystemIsReady) or is(AreaIsLoading) or is(IsInTitleMenu) or is(GetCutsceneRunning) then return false end
	local hp = PlayerGetHealth()
	return hp and hp > 0
end
local function free()
	if yes(MissionActive) then notify("Not during missions") return false end
	return true
end

-- ============================================================ buttons
-- IsButtonPressed only reports new presses in this version of the game, so the live state is read instead
local function down(b)
	local ok, v = pcall(GetStickValue, b, 0)
	return ok and type(v) == "number" and v > 0.5
end
local function hit(b, now, rpt) -- true once per press, then repeating if rpt
	if not down(b) then held[b] = nil return false end
	if not held[b] then
		held[b], rep[b] = now, now + 400
		return true
	end
	if rpt and now > rep[b] then
		rep[b] = now + 110
		return true
	end
	return false
end

-- ============================================================ menu plumbing
local PAGES = {}
local function push(p) table.insert(stack, {page = p, cursor = cursor}) cursor = 1 end
local function closeMenu()
	if not open then return end
	open, stack = false, {}
	try(TextClear)
	try(PlayerSetControl, 1)
end
local function openMenu(name)
	open, stack, cursor, dirty = true, {{page = PAGES[name or "main"], cursor = 1}}, 1, true
	-- buttons still held from opening must be released first
	held[DOWN], rep[DOWN] = GetTimer(), GetTimer() + 100000
	try(PlayerSetControl, 0)
	try(SoundPlay2D, "ButtonUp")
end
local function back()
	local top = table.remove(stack)
	if table.getn(stack) == 0 then closeMenu() return end
	cursor = top.cursor
	try(SoundPlay2D, "ButtonDown")
end
local function link(label, name) return {label, function() push(PAGES[name]) end} end
local function toggle(label, key, after)
	return {label, function() S[key] = not S[key] if after then after() end end,
		function() if S[key] then return "ON" end return "OFF" end}
end

local function label(item)
	if item[3] then return item[1] .. ": " .. item[3]() end
	return item[1]
end
local VIEW = 12 -- rows shown at once
local function redraw(now)
	local page = stack[table.getn(stack)].page
	local items = page.items()
	local n = table.getn(items)
	if cursor > n then cursor = n end
	if cursor < 1 then cursor = 1 end
	local lines = {"#" .. page.title .. "   " .. cursor .. "/" .. n}
	local first = math.max(1, math.min(cursor - math.floor(VIEW / 2), n - VIEW + 1))
	for i = first, math.min(n, first + VIEW - 1) do
		if i == cursor then table.insert(lines, "> " .. label(items[i])) else table.insert(lines, "  " .. label(items[i])) end
	end
	if toastText then table.insert(lines, "#" .. toastText) end
	table.insert(lines, "~X select  O back  Left/Right jump")
	show(lines, 3)
	dirty, drawn = false, now
end

-- ============================================================ weapons
local WEAPONS = {
	{"Slingshot", 303, 50}, {"Super Slingshot", 306, 50}, {"Spud Gun", 305, 30}, {"Super Spud Gun", 396, 30},
	{"Bottle Rocket Launcher", 307, 20}, {"Firecrackers", 301, 20}, {"Marbles", 349, 10}, {"Stink Bombs", 309, 20},
	{"Itching Powder", 394, 10}, {"Eggs", 312, 30}, {"Snowballs", 313, 30}, {"Fire Extinguisher", 326, 1},
	{"Spray Can", 321, 1}, {"Camera", 328, 1}, {"Newspapers", 320, 30}, {"Bag of Poo", 399, 10},
	{"Baseball Bat", 300, 1}, {"Cricket Bat", 357, 1}, {"Yardstick", 299, 1}, {"Two-by-Four", 323, 1},
	{"Sledgehammer", 324, 1}, {"Water Pipe", 342, 1}, {"Umbrella", 404, 1}, {"Devil Fork", 409, 1},
	{"Pinky Wand", 410, 1}, {"Dead Rat", 346, 10}, {"Banana", 358, 10}, {"Kick Me Sign", 372, 5},
}
-- everything Jimmy can store, rubber band ball (325) and skateboard (437) included. Bats, sticks and the like can
-- only be held: the game drops them for the next weapon. Snowballs, kick me signs etc. are not known to be storable.
local KEEP = {{303, 50}, {306, 50}, {305, 30}, {396, 30}, {307, 20}, {301, 20}, {349, 10}, {309, 20},
	{394, 10}, {312, 30}, {321, 1}, {328, 1}, {325, 1}, {437, 1}}
local AMMO = {}
for _, w in ipairs(WEAPONS) do if w[3] > 1 then AMMO[w[2]] = w[3] end end

local function giveWeapon(w)
	if not free() then return end
	job = function()
		try(WeaponRequestModel, w[2])
		Wait(150)
		if try(PedSetWeapon, me, w[2], w[3]) then notify("Equipped: " .. w[1]) else notify("Couldn't give " .. w[1]) end
	end
end
local function allWeapons()
	local have, all = 0, table.getn(KEEP)
	for _, w in ipairs(KEEP) do
		if not yes(PlayerHasWeapon, w[1]) then try(GiveWeaponToPlayer, w[1], false) end
		if w[2] > 1 then try(GiveAmmoToPlayer, w[1], w[2], false) end
		if yes(PlayerHasWeapon, w[1]) then have = have + 1 end
	end
	if have == all then notify("All " .. all .. " storable weapons added, ammo filled")
	else notify("Got " .. have .. " of " .. all .. " storable weapons") end
end

-- ============================================================ clothes
local function allClothes()
	if not free() then return end
	job = function()
		notify("Working...")
		redraw(GetTimer())
		local list, total, added = {}, 0, 0
		for slot = 1, 6 do
			local names = CLOTHES[slot]
			local function add(n)
				if yes(ClothingPlayerOwns, n, slot - 1) then total = total + 1 else table.insert(list, {n, slot - 1}) end
			end
			for i, n in ipairs(names) do
				if type(n) == "string" then
					if type(names[i + 1]) == "number" then for k = names[i + 1], names[i + 2] do add(n .. k) end else add(n) end
				end
			end
			Wait(0)
		end
		for i, c in ipairs(list) do
			if total >= 355 then break end -- the wardrobe holds 375 items and drops the rest
			try(ClothingGivePlayer, c[1], c[2], false)
			if yes(ClothingPlayerOwns, c[1], c[2]) then total, added = total + 1, added + 1 end
			if math.mod(i, 6) == 0 then Wait(0) end
		end
		notify("Clothes added - see your wardrobe")
	end
end

-- ============================================================ vehicles
local CARS = {{"Police SUV", 295}, {"Taxi", 286}, {"Limo", 290}, {"Green Sedan", 293}, {"Station Wagon", 294},
	{"Foreign Sedan", 292}, {"Domestic Sedan", 296}, {"Pickup Truck", 297}, {"Delivery Truck", 291},
	{"Bulldozer", 288}, {"Go-Kart", 289}, {"Lawn Mower", 284}}
local myCar
local function enter(veh)
	if yes(PlayerIsInAnyVehicle) then
		try(PedWarpOutOfCar, me)
		Wait(100)
	end
	return try(PedWarpIntoCar, me, veh)
end
local function outside()
	if not free() then return false end
	if AreaGetVisible() ~= 0 then notify("Only outdoors") return false end
	return true
end
local function spawnCar(car)
	if not outside() then return end
	job = function()
		closeMenu()
		local x, y, z = PlayerGetPosXYZ()
		local h = PedGetHeading(me)
		try(VehicleRequestModel, car[2])
		local veh
		for i = 1, 40 do
			local ok, v = try(VehicleCreateXYZ, car[2], x - math.sin(h) * 4, y + math.cos(h) * 4, z + 0.3)
			if ok and v and v ~= -1 then veh = v break end
			Wait(100)
		end
		if not veh then notify("Couldn't spawn " .. car[1]) return end
		if myCar and myCar ~= veh and yes(VehicleIsValid, myCar) and not yes(PlayerIsInVehicle, myCar) then
			try(VehicleDelete, myCar)
		end
		myCar = veh
		Wait(50)
		enter(veh)
		notify(car[1])
	end
end
-- ============================================================ travel
local function travel(name, area, x, y, z)
	if not free() then return end
	job = function()
		closeMenu()
		if yes(PlayerIsInAnyVehicle) then
			try(PedWarpOutOfCar, me)
			Wait(200)
		end
		try(CameraFade, 400, 0)
		Wait(450)
		AreaTransitionXYZ(area, x, y, z) -- the game's own: loads the area and waits for it
		try(CameraFade, 500, 1)
		notify("Arrived: " .. name)
	end
end
local saved

-- ============================================================ cheats
local C = {last = 0, ammoT = 0, koT = 0, hp = {}, ground = 0, z = nil, t = 0}
local function gravity(on)
	if C.float == not on then return end
	if try(PedSetEffectedByGravity, me, on) then C.float = not on end
end
local function endJump()
	if C.jumpT or C.float then
		C.jumpT = nil
		gravity(true)
		try(PedSetNoDamageNextFall, me)
	end
end
local function superJump(now)
	if not S.jump or is(PlayerIsInAnyVehicle) then endJump() C.z = nil return end
	local _, _, z = PlayerGetPosXYZ()
	local dt = now - C.t
	if C.z and dt > 0 and dt < 250 then
		local v = (z - C.z) * 1000 / dt
		if math.abs(v) < 0.4 then C.ground = now end
		if C.jumpT then
			if now - C.jumpT > 550 then endJump() end
		elseif v > 2.5 and now - C.ground < 400 then
			C.jumpT = now
			try(PedSetNoDamageNextFall, me)
			gravity(false)
		end
	end
	C.z, C.t = z, now
end
local function oneHit()
	local x, y, z = PlayerGetPosXYZ()
	local peds = {PedFindInAreaXYZ(x, y, z, 8)}
	table.remove(peds, 1)
	local seen = {}
	for _, p in ipairs(peds) do
		if p ~= me and yes(PedIsValid, p) and not yes(PedIsDead, p) then
			local ok, h = try(PedGetHealth, p)
			if ok and h then
				local was = C.hp[p]
				if was and h < was and h > 0 then
					local okw, who = try(PedGetWhoHitMeLast, p)
					if okw and who == me then try(PedSetHealth, p, 0) h = 0 end
				end
				seen[p] = h
			end
		end
	end
	C.hp = seen
end
local function cheats(now)
	superJump(now)
	if now - C.last < 150 then return end -- the rest only needs a few checks a second
	C.last = now
	if S.ko then
		if now - C.koT > 3000 then C.koT = now try(PedSetDamageGivenMultiplier, me, 2, 100) end
		oneHit()
	elseif C.koT > 0 then
		C.koT, C.hp = 0, {}
		try(PedSetDamageGivenMultiplier, me, 2, 1)
	end
	if S.wanted then
		local ok, p = try(PlayerGetPunishmentPoints)
		if ok and p and p > 0 then PlayerSetPunishmentPoints(0) end
	end
	if S.god then
		C.god = true
		try(PlayerSetInvulnerable, true)
		local ok, max = try(PedGetMaxHealth, me)
		if ok and max and PlayerGetHealth() < max then PlayerSetHealth(max) end
	elseif C.god then
		C.god = nil
		try(PlayerSetInvulnerable, false)
	end
	if S.ammo and now - C.ammoT > 400 then
		C.ammoT = now
		local ok, w = try(PedGetWeapon, me)
		if ok and w and AMMO[w] and C.noFill ~= w then
			local okc, n = try(PedGetAmmoCount, me, w)
			if okc and type(n) == "number" and n < math.max(3, AMMO[w] / 3) then
				-- a refill that changed nothing is not repeated: re-equipping over and over locks Jimmy up
				if C.fillW == w and n <= C.fillN then C.noFill = w
				else C.fillW, C.fillN = w, n try(PedSetWeapon, me, w, AMMO[w]) end
			elseif C.fillW == w then C.fillW = nil end
		end
	end
end

-- ============================================================ HUD and street map
-- "BM@..." texts are commands for the bmoverlay plugin (see overlay/main.c); they never show up as text.
-- The plugin draws the map and finds the route. Nothing is sent while there is nothing to show: the game has its own
-- round map, so this one only comes up with a waypoint (or when it is switched on for good).
local function send(s) try(TextPrintString, "BM@" .. s, 0.1, 0) end
local N = {t = 0}
local function whole(v) return math.floor(v + 0.5) end
local function sendLandmarks()
	send("L")
	local s, n = "L", 0
	for _, g in ipairs(LANDMARKS) do
		for _, l in ipairs(g.list) do
			s, n = s .. " " .. whole(l[2] * 10) .. " " .. whole(l[3] * 10), n + 1
			if n == 12 then send(s) s, n = "L", 0 end
		end
	end
	if n > 0 then send(s) end
end
local function setGoal(name, x, y)
	if name then
		N.name, N.x, N.y = name, x, y
		send("G " .. whole(x * 10) .. " " .. whole(y * 10))
	else
		N.name = nil
		send("G")
	end
	N.t = 0
end
local function statusLine(x, y, outdoors)
	local s = ""
	if S.info then
		local h, m = ClockGet()
		local half = "AM"
		if h >= 12 then half = "PM" end
		h = math.mod(h, 12)
		if h == 0 then h = 12 end
		if m < 10 then m = "0" .. m end
		s = h .. ":" .. m .. " " .. half
		local ok, c = try(PlayerGetMoney)
		if ok and type(c) == "number" then
			local d = math.floor(c / 100)
			c = math.floor(c - d * 100)
			if c < 10 then c = "0" .. c end
			s = s .. "  $" .. d .. "." .. c
		end
	end
	if N.name then
		s = s .. "  " .. N.name
		if outdoors then s = s .. " " .. whole(math.sqrt((N.x - x) * (N.x - x) + (N.y - y) * (N.y - y))) .. "m" end
	end
	return s
end
-- fast: every frame, for jobs that move car doors (the plugin moves them a step with every position)
local function hud(now, fast)
	local busy = fast or now < (N.busy or 0)
	if not busy then
		if not (S.map or S.info or N.name) then return end
		if N.p and now < N.p and N.p - now < 1000 then return end
		N.p = now + 60
	end
	local x, y = PlayerGetPosXYZ()
	local outdoors = AreaGetVisible() == 0
	if now < N.t - 1000 or now >= N.t then -- a few times a second is enough for the rest
		if not N.sent or now - N.sent > 20000 or now < N.sent then N.sent = now sendLandmarks() if N.name then setGoal(N.name, N.x, N.y) end end
		N.t = now + 500
		if N.name and outdoors and math.abs(N.x - x) < 7 and math.abs(N.y - y) < 7 then
			notify("You have arrived: " .. N.name)
			setGoal()
		end
		send("T " .. statusLine(x, y, outdoors))
	end
	local h, range = PedGetHeading(me), 0
	if (S.map or N.name) and outdoors then
		range = 85
		if is(PlayerIsInAnyVehicle) then range = 130 end
	end
	send("P " .. whole(x * 10) .. " " .. whole(y * 10) .. " " .. whole(math.sin(h) * 1000) .. " " .. whole(math.cos(h) * 1000) .. " " .. range)
end
-- waits inside a job while the map and the car doors keep moving; stops early when done() says so
local function pause(ms, done)
	local t = GetTimer()
	while GetTimer() - t < ms do
		pcall(hud, GetTimer(), true)
		Wait(0)
		if done then
			local ok, v = pcall(done)
			if ok and v then return true end
		end
	end
	return false
end

-- ============================================================ pages
local function page(name, title, items)
	if type(items) == "table" then
		local t = items
		items = function() return t end
	end
	PAGES[name] = {title = title, items = items}
end
local function hour(h, label)
	return {label, function() if free() then ClockSet(h, 0) notify(label) end end}
end
local function weather(n, label) return {label, function() try(WeatherSet, n) notify(label) end} end

page("main", "BULLY MODERN", {
	link("Fast travel", "travel"), link("Map and waypoint", "map"), link("Weapons", "weapons"), link("Vehicles", "cars"), link("Cheats", "cheats"),
	link("Unlocks and money", "unlock"), link("Time and weather", "time"), link("Fighting style", "fight"),
	link("People and crew", "street"), {"Close", function() closeMenu() end},
})
local districts = {
	{"Save this spot", function()
		local x, y, z = PlayerGetPosXYZ()
		saved = {AreaGetVisible(), x, y, z}
		notify("Spot saved")
	end},
	{"Go to saved spot", function()
		if saved then travel("Saved spot", saved[1], saved[2], saved[3], saved[4]) else notify("No spot saved yet") end
	end},
}
for i, g in ipairs(LANDMARKS) do
	table.insert(districts, i, link(g.title, "travel" .. i))
	local list = {}
	for _, l in ipairs(g.list) do
		local m = l
		table.insert(list, {m[1], function() travel(m[1], 0, m[2], m[3], m[4]) end})
	end
	page("travel" .. i, g.title, list)
end
page("travel", "FAST TRAVEL", districts)
local mapItems = {
	{"Clear waypoint", function() setGoal() notify("Waypoint cleared") end, function() return N.name or "none" end},
	toggle("Always show map", "map"), toggle("Clock and money", "info", function() N.t = 0 end),
}
for i, g in ipairs(LANDMARKS) do
	table.insert(mapItems, i, link("To: " .. g.title, "goal" .. i))
	local list = {}
	for _, l in ipairs(g.list) do
		local m = l
		table.insert(list, {m[1], function() setGoal(m[1], m[2], m[3]) notify("Waypoint: " .. m[1]) end})
	end
	page("goal" .. i, "WAYPOINT - " .. g.title, list)
end
page("map", "MAP AND WAYPOINT", mapItems)
local wl = {{"Give all + fill ammo", allWeapons}}
for _, w in ipairs(WEAPONS) do
	local x = w
	table.insert(wl, {x[1], function() giveWeapon(x) end})
end
page("weapons", "WEAPONS", wl)
-- ============================================================ specific unlocks
-- moves are stored as hidden "missions": the hobo's in config/cht_move.txt, the gym teacher's in cht_wrst.txt
local HOBO_MOVES = {}
for i = 1, 17 do if i < 10 then HOBO_MOVES[i] = "1_06_0" .. i else HOBO_MOVES[i] = "1_06_" .. i end end
local GYM_MOVES = {"C_Wrestling_1", "C_Wrestling_2", "C_Wrestling_3", "C_Wrestling_4", "C_Wrestling_5"}
local function learned(list) for _, m in ipairs(list) do if not yes(IsMissionCompleated, m) then return false end end return true end
local function learn(list, what)
	return {what, function()
		if not free() then return end
		for _, m in ipairs(list) do if not yes(IsMissionCompleated, m) then try(MissionForceCompleted, m) end end
		if learned(list) then notify("Learned: " .. what) else notify("Couldn't unlock " .. what) end
	end, function() if learned(list) then return "learned" end return "locked" end}
end
local function giveItem(label, id, ammo)
	return {label, function()
		if not free() then return end
		if not yes(PlayerHasWeapon, id) then try(GiveWeaponToPlayer, id, false) end
		if ammo then try(GiveAmmoToPlayer, id, ammo, false) end
		if yes(PlayerHasWeapon, id) then notify("Got the " .. label) else notify("Couldn't give the " .. label) end
	end}
end
local function giveHat(label, name)
	return {label, function()
		if not free() then return end
		try(ClothingGivePlayer, name, 0, false)
		if yes(ClothingPlayerOwns, name, 0) then notify(label .. " is in your wardrobe") else notify("Couldn't give " .. label) end
	end}
end
local function giveOutfit(label, name)
	return {label, function()
		if not free() then return end
		try(ClothingGivePlayerOutfit, name, true, false)
		notify(label .. " is in your wardrobe")
	end}
end
local MULTS = {1, 2, 3, 5, 10}
local moneyItem = {"Money multiplier", function()
	local k = 1
	for i, m in ipairs(MULTS) do if m == S.money then k = i end end
	S.money = MULTS[math.mod(k, table.getn(MULTS)) + 1]
end, function() return "x" .. S.money end}

-- money earned is multiplied: every rise in money that the menu did not make itself gets topped up
local M = {last = nil, skip = 0}
local function gift(cents) M.skip = GetTimer() + 600 PlayerAddMoney(cents, false) end
local function moneyMult(now)
	if S.money <= 1 then M.last = nil return end
	local ok, m = pcall(PlayerGetMoney)
	-- not checked for a while (loading, a save being loaded): start over rather than multiply the jump
	if not ok or type(m) ~= "number" or now - (M.t or 0) > 1000 then M.last = nil end
	M.t = now
	if not ok or type(m) ~= "number" then return end
	if S.money > 1 and M.last and now > M.skip and m > M.last and m - M.last <= 500000 then
		local extra = (m - M.last) * (S.money - 1)
		try(PlayerAddMoney, extra, false)
		m = m + extra
	end
	M.last = m
end

-- ============================================================ Triangle and cars
-- The game only lets Jimmy ride bikes and the like. When it does nothing about a Triangle press near a car:
-- a tap gets in (throwing the driver out first) or out, holding it opens or closes the door he stands at.
local CAR_MODEL = {}
local T = {failIn = 0, failOut = 0}
local LEFT_FRONT = 2
local function nearestCar(reach, any) -- any: bikes as well, but not what he sits on
	local x, y, z = PlayerGetPosXYZ()
	local ok, list = try(VehicleFindInAreaXYZ, x, y, z, reach + 1, false)
	local best, bestD
	if ok and type(list) == "table" then
		for _, v in pairs(list) do
			local okm, model = try(VehicleGetModelId, v)
			local okp, vx, vy = try(VehicleGetPosXYZ, v)
			if okm and okp and vx and ((any and not yes(PlayerIsInVehicle, v)) or (not any and CAR_MODEL[model])) then
				local d = (vx - x) * (vx - x) + (vy - y) * (vy - y)
				if d < reach * reach and (not bestD or d < bestD) then best, bestD = v, d end
			end
		end
	end
	return best
end
local function driverOf(veh)
	local x, y, z = VehicleGetPosXYZ(veh)
	local peds = {PedFindInAreaXYZ(x, y, z, 6)}
	table.remove(peds, 1)
	for _, p in ipairs(peds) do
		if p ~= me and yes(PedIsValid, p) and yes(PedIsInVehicle, p, veh) then return p end
	end
end
local function door(veh, pct)
	if yes(VehicleIsValid, veh) then send("D " .. veh .. " " .. LEFT_FRONT .. " " .. pct) end
end
local function nobody(veh) -- in case the search above could not see somebody
	send("X " .. veh)
	pause(250)
end
-- >>> cars (made from _bully_modern_src/cars_shared.lua by put_cars.py: change it there)
local GRAB, GRAB_ACT = "/Global/Actions/Grapples/Front/Grapples", "Act/Globals/GlobalActions.act"
local GROUND = "/Global/HitTree/Standing/PostHit/"
local BESIDE = {[288] = 2.4, [291] = 2.3, [295] = 1.95, [297] = 1.95, [290] = 1.9, [289] = 1.3, [284] = 1.3} -- centre to door, by model
local function doorGap(veh)
	local ok, model = try(VehicleGetModelId, veh)
	return ok and BESIDE[model] or 1.75
end
-- a point beside the driver's door; h = heading of the car, which is also the heading of whoever sits in it
local function doorSpot(veh, h, along, more)
	if not yes(VehicleIsValid, veh) then return nil end
	local ok, x, y, z = try(VehicleGetPosXYZ, veh)
	if not ok or not x then return nil end
	local out, s, c = doorGap(veh) + (more or 0), math.sin(h), math.cos(h)
	return x - c * out - s * along, y - s * out + c * along, z + (T.dz or 0.1)
end
-- how far above the car's own height Jimmy stands here: used to put people on the ground again
local function learnHeight(veh)
	local ok, x, y, z = try(VehicleGetPosXYZ, veh)
	if not ok or not z or yes(PlayerIsInAnyVehicle) then return end
	local px, py, pz = PlayerGetPosXYZ()
	local d = pz - z
	if d > -1.2 and d < 1 then T.dz = d + 0.05 end
end
local function putBeside(ped, veh, h, along, more)
	local x, y, z = doorSpot(veh, h, along, more)
	if x then try(PedSetPosXYZ, ped, x, y, z) end
end
local function face(ped, h) try(PedFaceHeading, ped, math.mod(math.deg(h) + 720, 360), 0) end
local function within(ped, r, x, y)
	local ok, px, py = try(PedGetPosXYZ, ped)
	return ok and px and x and (px - x) * (px - x) + (py - y) * (py - y) < r * r
end
-- inside the outline of the car: the game would push him up through the roof
local function inBody(ped, veh, h)
	if not yes(VehicleIsValid, veh) then return false end
	local ok, x, y = try(VehicleGetPosXYZ, veh)
	local okp, px, py = try(PedGetPosXYZ, ped)
	if not ok or not okp or not x or not px then return false end
	local dx, dy, s, c = px - x, py - y, math.sin(h), math.cos(h)
	return math.abs(dx * c + dy * s) < doorGap(veh) - 0.5 and math.abs(dy * c - dx * s) < 3
end
local function warpOut(ped, veh, h, along, more)
	try(PedWarpOutOfCar, ped)
	putBeside(ped, veh, h, along, more) -- in the same frame, before the game can push him out
end
-- the game's own getting in/out is tried first; if Jimmy does not react he is simply put there
local function getIn(veh)
	local function inside() return yes(PedIsInVehicle, me, veh) end
	learnHeight(veh)
	if S.anim and T.failIn < 1 then
		try(PedEnterVehicle, me, veh)
		if pause(1500, inside) then T.failIn = 0 return true end
		T.failIn = T.failIn + 1
		try(PedClearObjectives, me)
	end
	if not yes(VehicleIsValid, veh) then return false end
	try(PedWarpIntoCar, me, veh)
	return pause(300, inside)
end
local function getOut(veh)
	local function outside() return not yes(PlayerIsInAnyVehicle) end
	local h = PedGetHeading(me)
	if S.anim and T.failOut < 1 then
		try(PedExitVehicle, me)
		if pause(1200, outside) then
			T.failOut = 0
			if veh and inBody(me, veh, h) then putBeside(me, veh, h, 0.2) end
			return
		end
		T.failOut = T.failOut + 1
		try(PedClearObjectives, me)
	end
	if veh then warpOut(me, veh, h, 0.2) else try(PedWarpOutOfCar, me) end
	pause(300, outside)
end
local function control(on) try(PlayerSetControl, on and 1 or 0) end
local function onGround(ped)
	if not yes(PedIsValid, ped) then return false end
	return yes(PedIsPlaying, ped, GROUND .. "BellyUp", true) or yes(PedIsPlaying, ped, GROUND .. "BellyDown", true)
end
local function knockDown(ped) try(PedSetActionNode, ped, GROUND .. "BellyUp/OnGroundBounce/BounceLegsUp_L", "Act/HitTree.act") end
local function normal() try(PedSetActionNode, me, "/Global/Player", "Act/Player.act") end
-- Jimmy walks to the door, pulls the driver out, holds him and pushes him over towards the back of the car
local function dragOut(driver, veh)
	local h = PedGetHeading(driver)
	local x, y, z = doorSpot(veh, h, 0.5)
	if not x then return end
	control(false)
	try(PedMoveToXYZ, me, 1, x, y, z)
	pause(1800, function() return within(me, 0.7, x, y) end)
	try(PedClearObjectives, me)
	door(veh, 100)
	pause(250)
	if yes(PedIsValid, driver) and yes(PedIsInVehicle, driver, veh) then
		h = PedGetHeading(driver)
		warpOut(driver, veh, h, -0.4)
		if not within(me, 0.9, x, y) then putBeside(me, veh, h, 0.5) end
		face(me, h + math.pi)
		face(driver, h)
		try(PedSetGrappleTarget, me, driver)
		try(PedSetGrappleTarget, driver, me)
		try(PedSetActionNode, me, GRAB .. "/GrappleAttempt", GRAB_ACT)
		local function held() return yes(PedIsValid, driver) and yes(PedIsPlaying, driver, GRAB, true) end
		if pause(700, held) then
			pause(450)
			try(PedSetActionNode, me, GRAB .. "/GrappleMoves/DirectionalPush/PushFwd", GRAB_ACT)
			pause(1000, function() return not held() or onGround(driver) end)
		end
		normal()
		if yes(PedIsValid, driver) and not onGround(driver) then knockDown(driver) end
		try(PedSetGrappleTarget, me, nil)
		if yes(PedIsValid, driver) then try(PedSetGrappleTarget, driver, nil) end
	end
	control(true)
end
local function takeCar(veh)
	if not yes(VehicleIsValid, veh) then return end
	local driver = driverOf(veh)
	learnHeight(veh)
	try(VehicleStop, veh)
	if driver then
		try(VehicleEnableEngine, veh, false)
		dragOut(driver, veh)
		if yes(PedIsValid, driver) then
			local ok, model = try(VehicleGetModelId, veh)
			if ok and (model == 295 or math.random(100) <= 35) then -- police always fight back, others sometimes
				try(PedAttackPlayer, driver, 3)
				T.angry, T.angryT = driver, GetTimer()
			else
				try(PedFlee, driver, me)
			end
		end
		if not S.wanted then -- one bar of trouble, as for other serious mischief
			local okp, p = try(PlayerGetPunishmentPoints)
			if okp and type(p) == "number" and p < 300 then try(PlayerSetPunishmentPoints, math.min(300, p + 100)) end
		end
	else
		door(veh, 100)
		nobody(veh)
	end
	if not yes(VehicleIsValid, veh) then return end
	if not getIn(veh) then notify("Couldn't get in") end
	if not yes(VehicleIsValid, veh) then return end
	try(VehicleEnableEngine, veh, true)
	door(veh, 0)
	T.dragT = GetTimer()
	pause(350)
end
local function driving()
	local ok, veh = try(VehicleFromDriver, me)
	if ok and type(veh) == "number" and veh >= 0 and yes(VehicleIsValid, veh) then return veh end
	veh = nearestCar(5)
	if veh and yes(PedIsInVehicle, me, veh) then return veh end
end
local function isCar(veh)
	local ok, model = try(VehicleGetModelId, veh)
	return ok and CAR_MODEL[model]
end
-- brakes first: stepping out at speed left the car rolling on without anybody in it
local function brake(veh)
	STREET.calm(4000)
	try(VehicleStop, veh)
	local x, y, t = nil, nil, 0
	pause(2000, function()
		if GetTimer() - t < 150 then return false end
		t = GetTimer()
		local ok, nx, ny = try(VehicleGetPosXYZ, veh)
		if not ok or not nx then return true end
		local still = x and math.abs(nx - x) + math.abs(ny - y) < 0.15
		x, y = nx, ny
		return still
	end)
end
local function leaveCar()
	local veh = driving()
	local car = veh and isCar(veh)
	if car then brake(veh) end
	if veh and not yes(VehicleIsValid, veh) then veh, car = nil, nil end
	if veh then door(veh, 100) pause(200) end
	getOut(veh)
	if car and yes(VehicleIsValid, veh) and not yes(PlayerIsInAnyVehicle) then
		if T.powered == veh then try(VehicleSetAccelerationMult, veh, 1) T.powered = nil end
		try(VehicleEnableEngine, veh, false)
	end
	if veh then door(veh, 0) pause(350) end
end
-- menu item: the nearest vehicle, whoever is in it
local function driveNearest()
	if not outside() then return end
	local best = nearestCar(15, true)
	if not best then notify("No vehicle nearby") return end
	job = function()
		closeMenu()
		local driver = driverOf(best)
		if driver then -- never put Jimmy into an occupied seat
			local okm, model = try(VehicleGetModelId, best)
			if not okm or not CAR_MODEL[model] then notify("Somebody is riding it") return end
			try(VehicleStop, best)
			warpOut(driver, best, PedGetHeading(driver), -0.4)
			try(PedFlee, driver, me)
			Wait(100)
		end
		if not yes(VehicleIsValid, best) then return end
		try(VehicleEnableEngine, best, true)
		enter(best)
	end
end
-- faster acceleration for the car Jimmy drives; goes back to normal when he leaves it
local function carPower(now)
	if now < (T.powerT or 0) then return end
	T.powerT = now + 1000
	local veh
	if yes(PlayerIsInAnyVehicle) and not yes(MissionActive) and (S.power > 1 or T.powered) then
		veh = driving()
		if veh and not isCar(veh) then veh = nil end
	end
	if T.powered and (T.powered ~= veh or S.power == 1) then
		if yes(VehicleIsValid, T.powered) then try(VehicleSetAccelerationMult, T.powered, 1) end
		T.powered = nil
	end
	if veh and S.power > 1 then try(VehicleSetAccelerationMult, veh, S.power) T.powered = veh end
end
local function unstick()
	local veh = yes(PlayerIsInAnyVehicle) and driving()
	if not veh or not isCar(veh) then notify("Get in a car first") return end
	if not free() then return end
	local ok, x, y, z = try(VehicleGetPosXYZ, veh)
	if ok and x and try(VehicleSetPosXYZ, veh, x, y, z + 1.5) then notify("Car lifted") end
end
-- somebody who is after Jimmy comes to the door and pulls him out; driving off in time prevents it
local function draggedOut(who, veh)
	local h = PedGetHeading(me)
	local x, y, z = doorSpot(veh, h, 0.5, 0.2)
	local function off() return not yes(PedIsInVehicle, me, veh) or not within(me, 2.5, T.atX, T.atY) or not yes(PedIsValid, who) or yes(PedIsDead, who) or onGround(who) end
	T.dragT = GetTimer()
	if not x then return end
	try(PedMoveToXYZ, who, 2, x, y, z)
	pause(2500, function() return off() or within(who, 1.1, x, y) end)
	if off() or not within(who, 1.6, x, y) then
		if yes(PedIsValid, who) and not yes(PedIsDead, who) then try(PedAttackPlayer, who, 3) end
		return
	end
	h = PedGetHeading(me)
	control(false)
	door(veh, 100)
	face(who, h + math.pi)
	pause(250)
	if yes(PedIsInVehicle, me, veh) and yes(PedIsValid, who) then
		warpOut(me, veh, h, -0.5)
		putBeside(who, veh, h, 0.5)
		try(PedSetActionNode, who, "/Global/Player/Social_Actions/HarassMoves/Shove_Still/Shove", "Act/Player.act")
		knockDown(me)
		pause(1200)
	end
	control(true)
	if yes(VehicleIsValid, veh) then door(veh, 0) end
	if yes(PedIsValid, who) and not yes(PedIsDead, who) then try(PedAttackPlayer, who, 3) end
	T.dragT = GetTimer()
end
-- is somebody close enough to pull Jimmy out of a car that is (nearly) standing still?
local function attackerNear(now)
	if not S.drag or now < (T.lookT or 0) then return nil end
	T.lookT = now + 400
	if not yes(PlayerIsInAnyVehicle) or yes(MissionActive) then T.slow = 0 return nil end
	local x, y, z = PlayerGetPosXYZ()
	local dx, dy = x - (T.atX or x + 9), y - (T.atY or y)
	T.atX, T.atY = x, y
	if dx * dx + dy * dy > 0.4 then T.slow = 0 return nil end
	T.slow = (T.slow or 0) + 1
	if T.slow < 2 or now - (T.dragT or 0) < 9000 then return nil end
	local veh = driving()
	if not veh then return nil end -- the game does not check car numbers itself
	local okm, model = try(VehicleGetModelId, veh)
	if not okm or not CAR_MODEL[model] then return nil end
	local peds = {PedFindInAreaXYZ(x, y, z, 5)}
	table.remove(peds, 1)
	for _, p in ipairs(peds) do
		if p ~= me and yes(PedIsValid, p) and not yes(PedIsDead, p) and not yes(PedIsInAnyVehicle, p) and not onGround(p) then
			local ok, t = try(PedGetTargetPed, p)
			if (p == T.angry and now - T.angryT < 45000) or (ok and t == me and yes(PedIsInCombat, p)) then return p, veh end
		end
	end
end
-- <<< cars
-- someone standing right in front of Jimmy: then Triangle is meant for them (grabbing)
local function grabbing()
	local ok, p = try(PedGetTargetPed, me)
	if not ok or type(p) ~= "number" or p < 0 or p == me or not yes(PedIsValid, p) or yes(PedIsInAnyVehicle, p) then return false end
	local okp, px, py = try(PedGetPosXYZ, p)
	if not okp or not px then return false end
	local x, y = PlayerGetPosXYZ()
	return (px - x) * (px - x) + (py - y) * (py - y) < 3
end
local function triangleCars(now)
	if not S.tri then T.go = nil return end
	if down(TRIANGLE) then
		if not T.held then
			T.held, T.used, T.at, T.go, T.inVeh, T.veh = true, false, now, nil, yes(PlayerIsInAnyVehicle), nil
			if not T.inVeh and not grabbing() then T.veh = nearestCar(5) end
		elseif not T.used and now - T.at > 600 then
			T.used = true
			if T.veh and not yes(PlayerIsInAnyVehicle) then
				N.busy = now + 1200        -- long enough for the door to swing
				hud(now)                   -- the plugin needs to know where Jimmy stands
				send("O " .. T.veh)
			end
		end
	elseif T.held then
		T.held = false
		if not T.used then T.go = math.max(now, T.at + 400) end
	end
	if not T.go or now < T.go then return end
	T.go = nil
	if yes(MissionActive) then return end
	local inVeh = yes(PlayerIsInAnyVehicle)
	if T.inVeh and inVeh then
		job = leaveCar
	elseif not T.inVeh and not inVeh and T.veh and yes(VehicleIsValid, T.veh) then
		local veh = T.veh
		job = function() takeCar(veh) end
	end
end

-- ============================================================ fighting styles
-- Jimmy keeps his own moves; only his punches at a target are replaced, by moves of the game's other fighters.
-- The styles and how the moves are done: combat.lua, the same file as on the PC.
local SQUARE = 6
local F = {style = 1, loaded = {}}
local function loadStyle(n)
	local st = STYLES[n]
	F.style, F.ready, F.want = n, false, nil
	COMBAT.use(st)
	local groups = {COMBAT.FLOW_GROUP}
	for _, g in ipairs(st.groups or {}) do table.insert(groups, g) end
	if not st.light then groups = {} end
	for _, g in ipairs(groups) do
		if not F.loaded[g] then
			try(LoadAnimationGroup, g)
			F.loaded[g] = true
			Wait(50) -- not all in one frame
		end
	end
	F.ready = st.light ~= nil
end
-- lessons wait for Jimmy's own moves: the first fights of the game, the hobo's and the wrestling class
local function lesson()
	if yes(MissionActiveSpecific, "1_02") then return true end
	for _, list in ipairs({HOBO_MOVES, GYM_MOVES}) do
		for _, m in ipairs(list) do if yes(MissionActiveSpecific, m) then return true end end
	end
	return false
end
local function canFight()
	if not F.ready or yes(PlayerIsInAnyVehicle) or (yes(MissionActive) and (not S.fightM or lesson())) then return false end
	local ok, w = try(PedGetWeapon, me)
	if not ok or w ~= -1 then return false end
	return not onGround(me) and not yes(PedIsPlaying, me, "/Global/HitTree", true) and not yes(PedIsPlaying, me, GRAB, true)
		and (COMBAT.tree() == "BoxingPlayer" or not yes(PedIsPlaying, me, "/Global/BoxingPlayer", true)) and not yes(PedIsPlaying, me, "/Global/WrestlingACT", true)
end
-- at the closet in the dorm or a hideout: its marker is the point CM_Corona of the interior that is loaded
local function closetPoint() return GetPointList(POINTLIST._CM_CORONA) end
local function atCloset()
	if AreaGetVisible() == 0 then return false end
	local ok, x, y, z = pcall(closetPoint)
	if not ok or type(x) ~= "number" or type(y) ~= "number" then return false end
	local px, py, pz = PlayerGetPosXYZ()
	return (px - x) * (px - x) + (py - y) * (py - y) < 4 and math.abs(pz - (z or pz)) < 3
end
local function closetHint(now)
	if now < (F.lookT or 0) then return end
	F.lookT = now + 500
	local at = atCloset()
	if at and not F.closet and not open then notify("Hold D-pad Down to change fighting style") end
	F.closet = at
end
COMBAT.start({me = function() return me end, can = canFight, onGround = onGround, normal = normal, notify = notify,
	attack = function() return down(SQUARE) end, missions = function() return yes(MissionActive) end,
	flow = function() return S.flow end, auto = function() return S.auto end,
	comboEnd = function(n, dmg)
		F.hits = nil
		if S.hits and n > 2 and not open and not yes(MissionActive) then notify(n .. " hits, " .. dmg .. " damage") end
	end})
-- every hit is counted on the screen; not in missions, whose own texts share the place
local function countHits()
	local c = COMBAT.combo()
	if not c or c.n == F.hits then return end
	F.hits = c.n
	if not S.hits or open or c.n < 2 or is(MissionActive) then return end
	local s = c.n .. " hits"
	if c.label and c.labelT == c.t then s = s .. "  " .. c.label end
	notify(s)
end
local function fighting(now)
	-- at the start, and after a pause (loading, a cutscene) in which the game may have dropped the animations
	if not F.seen or now - F.seen > 3000 and not job then F.loaded, F.want = {}, F.want or F.style end
	F.seen = now
	if F.want and not job then
		local n = F.want
		job = function() loadStyle(n) end
		return
	end
	COMBAT.update(now, open or job)
	countHits()
end

-- ============================================================ people, crew, speedometer, tuning: see street.lua
STREET.start({S = S, notify = notify, me = function() return me end, lesson = lesson,
	cross = function() return not open and down(7) end,
	free = function() return not is(MissionActive) and not job end,
	hold = function() return not open and down(UP) end,
	sit = function()
		local veh = driving()
		return veh, veh and isCar(veh)
	end,
	tune = function(row, a, b, c, d, e) send("H " .. row .. " " .. a .. " " .. b .. " " .. c .. " " .. d .. " " .. e) end})
local function street(now)
	STREET.update(now)
	local v, unit, hp = STREET.speedo()
	if v and not open and (v ~= T.shown or now > (T.shownT or 0)) then
		T.shown, T.shownT = v, now + 400
		if unit == "mph" then unit = 1 else unit = 0 end
		send("S " .. v .. " " .. unit .. " " .. hp)
	end
end

-- cheats, money and Triangle in one call: Lua 5.0 allows a function only 32 outside variables
local function everyFrame(now)
	cheats(now)
	moneyMult(now)
	carPower(now)
	fighting(now)
	closetHint(now)
	street(now)
	if S.sprint and now - (C.sprintT or 0) > 3000 then C.sprintT = now try(PedSetInfiniteSprint, me, true) end
	if not open then
		triangleCars(now)
		if not job then
			local who, veh = attackerNear(now)
			if who then job = function() draggedOut(who, veh) end end
		end
	end
	hud(now)
end

local function pick(label, key, list, pct) -- steps through a list of values
	return {label, function()
		local at = 1
		for i, v in ipairs(list) do if v == S[key] then at = i end end
		S[key] = list[math.mod(at, table.getn(list)) + 1]
	end, function() if pct then return whole(S[key] * 100) .. "%" end return S[key] end}
end
page("street", "PEOPLE AND CREW", {
	{"Recruit student", STREET.recruitNearest},
	{"Crew: attack my target", STREET.attack, function() return STREET.crewSize() .. " of " .. STREET.MAX end},
	{"Send the crew home", function() STREET.dismiss() end},
	{"Bribe prefect or police", STREET.bribeNearest},
	toggle("Hold D-pad Up for it", "st_talk"),
	pick("Prefects and police", "st_smart", STREET.SMART),
	toggle("Smarter students", "st_people"),
})
local tl = {{"Setup", function()
		local p = STREET.PRESETS[math.mod(STREET.preset(), table.getn(STREET.PRESETS)) + 1]
		S.t_top, S.t_acc, S.t_grip, S.t_brake, S.t_steer = p[2], p[3], p[4], p[5], p[6]
	end, function() local _, n = STREET.preset() return n end},
	pick("Top speed", "t_top", STREET.STEPS, true), pick("Engine", "t_acc", STREET.STEPS, true), pick("Grip", "t_grip", STREET.STEPS, true),
	pick("Brakes", "t_brake", STREET.STEPS, true), pick("Steering", "t_steer", {1, 1.1, 1.2, 1.35, 0.75}, true)}
for i, c in ipairs(STREET.PAINT) do
	local n = i
	table.insert(tl, {"Paint: " .. c[1], function() STREET.paint(n) end})
end
page("tuning", "TUNING", tl)
local cl = {link("Tuning and paint", "tuning"), pick("Speedometer", "st_speedo", STREET.UNITS), toggle("Crashes hurt", "st_crash"),
	{"Drive nearest vehicle", driveNearest}, toggle("Triangle takes any car", "tri"),
	toggle("Get-in animation", "anim", function() T.failIn, T.failOut = 0, 0 end),
	{"Get out", function() if yes(PlayerIsInAnyVehicle) then job = leaveCar end end},
	toggle("People can drag you out", "drag"),
	{"Car power", function()
		if S.power == 1 then S.power = 1.5 elseif S.power == 1.5 then S.power = 2 elseif S.power == 2 then S.power = 3 else S.power = 1 end
		T.powerT = 0
	end, function() return "x" .. S.power end},
	{"Unstick car", unstick}}
for _, c in ipairs(CARS) do
	CAR_MODEL[c[2]] = true
	local x = c
	table.insert(cl, {x[1], function() spawnCar(x) end})
end
page("cars", "VEHICLES", cl)
page("cheats", "CHEATS", {
	toggle("Unlimited health", "god"), toggle("Never wanted", "wanted"),
	toggle("Unlimited ammo", "ammo", function() C.noFill = nil end),
	toggle("1-hit KO", "ko"), toggle("Super jump", "jump"), pick("Auto defence", "st_guard", STREET.GUARDS), toggle("X to dodge", "st_dodge"),
	{"Refill health", function()
		local ok, max = try(PedGetMaxHealth, me)
		if ok and max then PlayerSetHealth(max) notify("Health refilled") end
	end},
	{"Clear trouble", function() PlayerSetPunishmentPoints(0) notify("Trouble cleared") end},
})
-- the guide: every combo of the style that is on; one page per combo with each hit, and Jimmy can show it
page("combo", "COMBO", function()
	local st, t = STYLES[F.want or F.style], F.look
	local line, all, does, more = COMBAT.explain(st, t)
	local items = {{"Show me (stand in front of someone)", function()
		if not S.flow then notify("Turn the combo system on first") return end
		local ids = {}
		for i = 2, table.getn(t) do table.insert(ids, t[i]) end
		closeMenu()
		COMBAT.play(ids)
	end}, {does, function() end}}
	if more then table.insert(items, 2, {more, function() end}) end
	for i = 2, table.getn(t) do
		local how, name = COMBAT.how(st, t[i])
		table.insert(items, {(i - 1) .. ". " .. how .. " - " .. name, function() end})
	end
	return items
end)
page("guide", "COMBO GUIDE", function()
	local st = STYLES[F.want or F.style]
	local items = {}
	for _, c in ipairs(COMBAT.list(st)) do
		local t = c
		local line = COMBAT.explain(st, t)
		table.insert(items, {t[1], function() F.look = t push(PAGES.combo) end, function() return line end})
	end
	if not items[1] then table.insert(items, {"Jimmy's own moves have no combos", function() end}) end
	table.insert(items, {"Counter", function() notify("Dodge a blow with X, then hit at once: stuns") end, function() return "X, then tap" end})
	table.insert(items, {"Against grabs", function() notify("X dodges it, or breaks free right after") end, function() return "X" end})
	table.insert(items, {"Tap, Hold: Square. Flick, Back, Up, Side: left stick", function() end})
	return items
end)
page("combos", "COMBOS", {
	link("Combo guide", "guide"), toggle("Combo system", "flow"),
	{"Auto combo", function()
		if S.auto == "Off" then S.auto = "Tap" notify("Every tap is the best next hit")
		elseif S.auto == "Tap" then S.auto = "Full" notify("One tap does the whole combo")
		else S.auto = "Off" end
	end, function() return S.auto end},
	toggle("Count the hits", "hits"), toggle("X to dodge, also grabs", "st_dodge"),
})
local styleItems = {link("Combos, guide, auto combo", "combos")}
for i, st in ipairs(STYLES) do
	local n, name = i, st.name
	table.insert(styleItems, {name, function() F.want = n notify("Style: " .. name) end,
		function() if (F.want or F.style) == n then return "ON" end return "-" end})
end
table.insert(styleItems, toggle("In missions too", "fightM"))
page("fight", "FIGHTING STYLE", styleItems)
page("unlock", "UNLOCKS AND MONEY", {
	moneyItem,
	{"Give $100", function() gift(10000) notify("+ $100") end},
	{"Give $1000", function() gift(100000) notify("+ $1000") end},
	learn(HOBO_MOVES, "Hobo fighting moves"), learn(GYM_MOVES, "Gym wrestling moves"),
	giveItem("Rubber band ball", 325), giveItem("Skateboard", 437),
	giveHat("Pumpkin head", "SP_Pumpkin_head"), giveHat("Edna mask", "SP_EdnaMask"),
	giveOutfit("Gnome outfit", "Gnome"), giveOutfit("Grotto Master outfit", "Grotto Master"),
	{"Colour camera", function() try(HUDPhotographySetColourUpgrade, true) notify("Camera takes colour photos") end},
	toggle("Infinite sprint", "sprint", function() try(PedSetInfiniteSprint, me, S.sprint) end),
	{"Give all weapons", allWeapons}, {"Unlock all clothes", allClothes},
	{"Show collectibles on map", function()
		for i = 0, 3 do try(CollectibleOnMapEnable, i, true) end
		notify("Collectibles shown on the map")
	end},
})
page("time", "TIME AND WEATHER", {
	{"Skip 1 hour", function()
		if not free() then return end
		local h = ClockGet()
		ClockSet(math.mod(h + 1, 24), 0)
		notify("Skipped 1 hour")
	end},
	hour(8, "Morning"), hour(12, "Noon"), hour(17, "Evening"), hour(22, "Night"),
	toggle("Freeze clock", "clock", function()
		if S.clock then try(PauseGameClock) else try(UnpauseGameClock) end
	end),
	weather(0, "Weather 1"), weather(1, "Weather 2"), weather(2, "Weather 3"), weather(3, "Weather 4"),
	weather(4, "Weather 5"), weather(5, "Weather 6"),
	{"Normal weather", function() try(WeatherRelease) notify("Normal weather") end},
})

-- ============================================================ main loop
local downSince
local H = {walk = 0}
local function frame(now)
	local ok, id = pcall(PlayerGetPedIndex)
	if ok and id then me = id end
	if toastText and now - toastT > 2500 then toastText, dirty = nil, true end
	if not ready() then
		if open then closeMenu() end
		endJump()
		downSince = nil
		return
	end
	if not S.hello then -- once the player has really walked a little (the script already runs behind loading screens)
		local x, y = PlayerGetPosXYZ()
		if H.x then
			local d = math.sqrt((x - H.x) * (x - H.x) + (y - H.y) * (y - H.y))
			if d < 1 then H.walk = H.walk + d else H.walk = 0 end
			if H.walk > 4 then
				S.hello = true
				notify("Bully Modern: hold D-pad Down for the menu")
			end
		end
		H.x, H.y = x, y
	end
	everyFrame(now)
	if not open then
		if down(DOWN) then
			downSince = downSince or now
			if now - downSince > OPEN_MS then downSince = nil openMenu(F.closet and "fight") end
		else
			downSince = nil
		end
		if toastText and dirty then say(toastText, 2.5) dirty = false end
		return
	end
	local n = table.getn(stack[table.getn(stack)].page.items())
	if hit(UP, now, true) then cursor = cursor - 1 if cursor < 1 then cursor = n end dirty = true end
	if hit(DOWN, now, true) then cursor = cursor + 1 if cursor > n then cursor = 1 end dirty = true end
	if hit(LEFT, now, true) then cursor = math.max(1, cursor - ROWS) dirty = true end
	if hit(RIGHT, now, true) then cursor = math.min(n, cursor + ROWS) dirty = true end
	if hit(CIRCLE, now) then
		dirty = true
		back()
	elseif hit(CROSS, now) then
		dirty = true
		local p = stack[table.getn(stack)].page
		p.items()[cursor][2]()
	end
	if open and (dirty or now - drawn > 2000) then redraw(now) end
end

function main()
	Wait(3000)
	local lastErr
	while true do
		local ok, err = pcall(frame, GetTimer())
		if not ok and err ~= lastErr then
			lastErr = err
			pcall(say, "Menu error: " .. tostring(err), 5)
		end
		if job then
			-- jobs may Wait(), which is not possible inside pcall
			local j = job
			job = nil
			j()
			dirty = true
		end
		Wait(0)
	end
end
