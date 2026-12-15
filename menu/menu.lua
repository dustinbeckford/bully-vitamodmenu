-- BULLY MODERN for PS Vita - in-game menu (runs as a normal game script; Lua 5.0, no DSL)
-- Hold D-pad Down to open. Up/Down move, Cross select, Circle back, Left/Right change or jump.

local UP, DOWN, LEFT, RIGHT, CROSS, CIRCLE, TRIANGLE = 2, 3, 0, 1, 7, 8, 9
local OPEN_MS, ROWS = 600, 6
local S = {god = false, wanted = false, ammo = false, ko = false, jump = false, clock = false, tri = true, sprint = false, money = 1}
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

local function ready()
	if not yes(SystemIsReady) or yes(AreaIsLoading) or yes(IsInTitleMenu) or yes(GetCutsceneRunning) then return false end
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
	local ok, v = try(GetStickValue, b, 0)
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
local function openMenu()
	open, stack, cursor, dirty = true, {{page = PAGES.main, cursor = 1}}, 1, true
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
local KEEP = {{303, 50}, {306, 50}, {305, 30}, {396, 30}, {307, 20}, {301, 20}, {349, 10}, {309, 20},
	{394, 10}, {312, 30}, {321, 1}, {328, 1}}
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
	for _, w in ipairs(KEEP) do
		if not yes(PlayerHasWeapon, w[1]) then try(GiveWeaponToPlayer, w[1], false) end
		if w[2] > 1 then try(GiveAmmoToPlayer, w[1], w[2], false) end
	end
	notify("All weapons added, ammo filled")
end

-- ============================================================ clothes
local function allClothes()
	if not free() then return end
	job = function()
		notify("Working...")
		redraw(GetTimer())
		local list, total, added = {}, 0, 0
		for slot = 1, 6 do
			for _, n in ipairs(CLOTHES[slot]) do
				if yes(ClothingPlayerOwns, n, slot - 1) then total = total + 1 else table.insert(list, {n, slot - 1}) end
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
local function driveNearest()
	if not outside() then return end
	local x, y, z = PlayerGetPosXYZ()
	local ok, list = try(VehicleFindInAreaXYZ, x, y, z, 15, false)
	local best, bestD
	if ok and type(list) == "table" then
		for _, v in pairs(list) do
			local okp, vx, vy = try(VehicleGetPosXYZ, v)
			if okp and vx then
				local d = (vx - x) * (vx - x) + (vy - y) * (vy - y)
				if not bestD or d < bestD then best, bestD = v, d end
			end
		end
	end
	if not best then notify("No vehicle nearby") return end
	job = function() closeMenu() enter(best) end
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
	if not S.jump or yes(PlayerIsInAnyVehicle) then endJump() C.z = nil return end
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
	link("Fast travel", "travel"), link("Weapons", "weapons"), link("Vehicles", "cars"), link("Cheats", "cheats"),
	link("Unlocks and money", "unlock"), link("Time and weather", "time"),
	{"Close", function() closeMenu() end},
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
	local ok, m = try(PlayerGetMoney)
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

-- Triangle gets in and out of cars: the game only lets Jimmy ride bikes and the like, so when it does nothing
-- about a Triangle press, the menu warps him into the nearest car (or out of the one he is in)
local CAR_MODEL = {}
local T = {}
local function triangleCars(now)
	if not S.tri then return end
	if down(TRIANGLE) then
		if not T.held then T.held, T.at, T.inVeh = true, now, yes(PlayerIsInAnyVehicle) end
	else
		T.held = false
	end
	if not T.at or now - T.at < 450 then return end
	T.at = nil
	if yes(MissionActive) then return end
	local inVeh = yes(PlayerIsInAnyVehicle)
	if T.inVeh and inVeh then
		try(PedWarpOutOfCar, me)
	elseif not T.inVeh and not inVeh then
		local x, y, z = PlayerGetPosXYZ()
		local ok, list = try(VehicleFindInAreaXYZ, x, y, z, 6, false)
		local best, bestD
		if ok and type(list) == "table" then
			for _, v in pairs(list) do
				local okm, model = try(VehicleGetModelId, v)
				local okp, vx, vy = try(VehicleGetPosXYZ, v)
				if okm and CAR_MODEL[model] and okp and vx then
					local d = (vx - x) * (vx - x) + (vy - y) * (vy - y)
					if d < 25 and (not bestD or d < bestD) then best, bestD = v, d end
				end
			end
		end
		if best then try(PedWarpIntoCar, me, best) end
	end
end

-- cheats, money and Triangle in one call: Lua 5.0 allows a function only 32 outside variables
local function everyFrame(now)
	cheats(now)
	moneyMult(now)
	if S.sprint and now - (C.sprintT or 0) > 3000 then C.sprintT = now try(PedSetInfiniteSprint, me, true) end
	if not open then triangleCars(now) end
end

local cl = {{"Drive nearest vehicle", driveNearest}, toggle("Triangle enters any car", "tri"),
	{"Get out", function() try(PedWarpOutOfCar, me) end}}
for _, c in ipairs(CARS) do
	CAR_MODEL[c[2]] = true
	local x = c
	table.insert(cl, {x[1], function() spawnCar(x) end})
end
page("cars", "VEHICLES", cl)
page("cheats", "CHEATS", {
	toggle("Unlimited health", "god"), toggle("Never wanted", "wanted"),
	toggle("Unlimited ammo", "ammo", function() C.noFill = nil end),
	toggle("1-hit KO", "ko"), toggle("Super jump", "jump"),
	{"Refill health", function()
		local ok, max = try(PedGetMaxHealth, me)
		if ok and max then PlayerSetHealth(max) notify("Health refilled") end
	end},
	{"Clear trouble", function() PlayerSetPunishmentPoints(0) notify("Trouble cleared") end},
})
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
	local ok, id = try(PlayerGetPedIndex)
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
			if now - downSince > OPEN_MS then downSince = nil openMenu() end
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
