-- BULLY MODERN for PS Vita - playing missions again, map pins, photo mode, and what race.lua and maker.lua need from the Vita.
-- Kept by the plugin: 500-539 pins (five numbers each: used, x, y, z in tenths, area), 560-599 races, 600-619 combo maker.
REPLAY, PINS, PHOTO = {}, {}, {}
local try, yes, num, is, whole, notify, send, down = BM.try, BM.yes, BM.num, BM.is, BM.whole, BM.notify, BM.send, BM.down
local get, set = LIFE.get, LIFE.set
local function place() local x, y, z = PlayerGetPosXYZ() return x, y, z end
local function places()
	if not PINS.all then
		PINS.all = {}
		for _, g in ipairs(BMDATA[1]) do for _, l in ipairs(g.list) do table.insert(PINS.all, l) end end
	end
	return PINS.all
end

-- ============================================================ races and the combo maker: see race.lua and maker.lua
RACE.start({me = function() return BM.me end, sit = function() return BM.sit() end, places = places,
	goal = function(name, x, y) BM.goal(name, x, y) end, show = function(head, line) send("I" .. head .. "|" .. line) end,
	toast = UI.toast, notify = notify, get = function(i) return get(559 + i, 0) end, set = function(i, v) set(559 + i, v) end,
	give = LIFE.give, earn = function(n) LIFE.earn(n * (1 + TOGETHER.perk("race"))) end, count = LIFE.count, best = LIFE.best, sound = function(s) try(SoundPlay2D, s) end,
	on = function() return BM.S.drift end, close = UI.close,
	busy = function()
		if not BM.free() then return true end
		if JOBS.label() then notify("Finish the delivery first") return true end
		if AreaGetVisible() ~= 0 then notify("Only outdoors") return true end
	end})
UI.page("races", "RACES AND DRIFTING", function()
	local rows = RACE.rows()
	table.insert(rows, UI.toggle("Drift points", "drift"))
	return rows
end)
MAKER.start({get = function(i) return get(599 + i, 0) end, set = function(i, v) set(599 + i, v) end, notify = notify, changed = function() end,
	use = function()
		local _, n = COMBAT.find("My style")
		FIGHT.choose(n)
		notify("Style: My style")
	end,
	pick = function() BM.S.combo, BM.S.auto = "My combo", "One press" end})
UI.page("maker", "MY STYLE", MAKER.style)
UI.page("mycombo", "MY COMBO", function()
	local rows = MAKER.combo(FIGHT.style())
	table.insert(rows, 10, {"Practice it", function()
		local l = TRAIN.list()
		local n = table.getn(l)
		if not l[n] or l[n][1] ~= "My combo" then notify("Choose at least one step first") return end
		TRAIN.start(n)
	end, d = "In the warehouse, with somebody who can take it."})
	return rows
end)

-- ============================================================ missions again
-- The titles are those of the game's own mission list; this version of the game has no way to ask for them.
-- Missions that only lead from one chapter to the next are left out.
local CHAPTERS = {
	{"Chapter 1", {"1_02B", "This Is Your School", "1_03", "The Setup", "1_04", "The Slingshot", "1_05", "Save Algie", "1_07", "Defend Bucky", "1_08", "That Bitch",
		"1_09", "The Candidate", "1_10", "Betrayal", "1_G1", "The Diary", "1_S01", "Hattrick vs Galloway", "1_11x1", "Halloween", "1_11x2", "The Big Prank", "1_B", "Russell in the Hole"}},
	{"Chapter 2", {"2_01", "Last Minute Shopping", "2_02", "Comic Klepto", "2_03", "The Eggs", "2_04", "Race the Vale", "2_05", "Tad's House", "2_06", "Movie Tickets",
		"2_07", "Beach Rumble", "2_08", "Weed Killer", "2_G2", "Carnival Date", "2_S02", "Glass House", "2_S04", "Character Sheets", "2_S05", "Cook's Crush", "2_S05B", "Cook's Date",
		"2_S06", "Panty Raid", "2_S07", "Small Offences", "2_09", "Boxing Challenge", "2_B", "Dishonorable Fight"}},
	{"Chapter 3", {"3_01", "Jealous Johnny", "3_01A", "Balls of Snow", "3_01C", "Nutcrackin'", "3_01D", "Rudy the Red Nosed Santa", "3_02", "Bait", "3_03", "Mission 3_03",
		"3_04", "Wrong Part of Town", "3_05", "Tenements", "3_06", "The Rumble", "3_G3", "Lola's Race", "3_R07", "The Collector", "3_S03", "Cheating Time", "3_S10", "Tagging",
		"3_S11", "Galloway Away", "3_XM", "Miracle on Bullworth Street", "3_B", "Fighting Johnny Vincent"}},
	{"Chapter 4", {"4_01", "Paparazzi", "4_02", "Stronghold Assault", "4_03", "Defender of the Castle", "4_04", "Funhouse Fun", "4_05", "Nice Outfit", "4_06", "The Big Game",
		"4_G4", "Discretion Assured", "4_S11", "Mission 4_S11", "4_S12", "Here's to You Ms. Philips", "4_B1", "Nerd Boss Fight", "4_B2", "Jock Boss Fight"}},
	{"Chapter 5", {"5_01", "Rats in the Library", "5_02", "Preppies Vandalized", "5_03", "Finding Johnny Vincent", "5_04", "Gym is Burning", "5_05", "Revenge on Mr. Burton",
		"5_06", "Busting In", "5_09", "Making a Mark", "5_G5", "Smash It Up", "5_B", "Showdown at the Plant"}},
	{"Finale", {"6_02", "Save Russell", "6_03", "Complete Mayhem", "6_B", "Final Showdown"}},
}
REPLAY.CHAPTERS = CHAPTERS
local function replay(code, title)
	if type(ForceStartMission) ~= "function" then notify("This version of the game can't do that") return end
	if not BM.free() then return end
	if is(PlayerIsInAnyVehicle) then notify("Get out of the vehicle first") return end
	local now = GetTimer()
	if REPLAY.asked ~= code or now - REPLAY.askedT > 6000 or now < REPLAY.askedT then
		REPLAY.asked, REPLAY.askedT = code, now
		UI.toast("Have you saved your game?", "Press X again to start " .. title)
		return
	end
	REPLAY.asked = nil
	UI.close()
	RACE.reset()
	STREET.dismiss(true)
	BM.goal()
	BM.job(function()
		Wait(300)
		if not try(ForceStartMission, code) then notify("This one can't be started") return end
		LIFE.count("replays")
		if not BM.pause(15000, function() return is(MissionActive) end) then notify(title .. " did not start") end
	end)
end
UI.page("chapter", "REPLAY", function()
	local items, list = {}, CHAPTERS[REPLAY.look or 1][2]
	for i = 1, table.getn(list), 2 do
		local code, title = list[i], list[i + 1]
		if yes(IsMissionCompleated, code) then
			table.insert(items, {title, function() replay(code, title) end, d = "Save your game first. Press X twice to start. It runs for real, with the Jimmy you have now."})
		end
	end
	if not items[1] then table.insert(items, UI.info("Nothing finished here yet")) end
	return items
end)
UI.page("replay", "REPLAY MISSIONS", function()
	local items = {}
	for i, c in ipairs(CHAPTERS) do
		local n, done, all = i, 0, table.getn(c[2]) / 2
		for k = 1, all do if yes(IsMissionCompleated, c[2][k * 2 - 1]) then done = done + 1 end end
		local text = done .. " of " .. all
		table.insert(items, {c[1], function() REPLAY.look = n UI.push("chapter") end, function() return text end, to = true,
			d = "Every mission you finished can be played again. Save your game first."})
	end
	return items
end)

-- ============================================================ pins: places of his own, for travelling and for the map
local MOST = 8
local function base(n) return 495 + 5 * n end
local function pinName(n)
	local b = base(n)
	if get(b + 4, 0) ~= 0 then return n .. ". Indoors" end
	local x, y, near, far = get(b + 1, 0) / 10, get(b + 2, 0) / 10, nil, nil
	for _, l in ipairs(places()) do
		local d = (l[2] - x) * (l[2] - x) + (l[3] - y) * (l[3] - y)
		if not far or d < far then near, far = l[1], d end
	end
	return n .. ". Near " .. near
end
function PINS.add()
	if not UI.online() then notify("The overlay plugin is missing") return end
	for n = 1, MOST do
		local b = base(n)
		if get(b, 0) == 0 then
			local x, y, z = place()
			set(b + 1, whole(x * 10)) set(b + 2, whole(y * 10)) set(b + 3, whole(z * 10)) set(b + 4, AreaGetVisible()) set(b, 1)
			notify("Pinned: " .. pinName(n))
			return
		end
	end
	notify("Eight pins are the most: remove one first")
end
UI.page("pin", "PIN", function()
	local n = PINS.look or 1
	local b = base(n)
	if get(b, 0) == 0 then return {UI.info("Removed")} end
	local name = pinName(n)
	local x, y, z, area = get(b + 1, 0) / 10, get(b + 2, 0) / 10, get(b + 3, 0) / 10, get(b + 4, 0)
	local items = {{"Go there", function() BM.travel(name, area, x, y, z) end, d = "At once, when no mission is running."}}
	if area == 0 then table.insert(items, {"Show the way", function() BM.goal(name, x, y) notify("Waypoint: " .. name) end, d = "Puts the waypoint there."}) end
	table.insert(items, {"Move it here", function()
		x, y, z = place()
		set(b + 1, whole(x * 10)) set(b + 2, whole(y * 10)) set(b + 3, whole(z * 10)) set(b + 4, AreaGetVisible())
		notify("Moved: " .. pinName(n))
	end, d = "The pin is where you stand now."})
	table.insert(items, {"Remove it", function() set(b, 0) notify("Pin removed") end})
	return items
end)
UI.page("pins", "MY PINS", function()
	local items, n = {{"Pin this spot", PINS.add, d = "Remembers where you stand, indoors too. Eight at the most."}}, 0
	for i = 1, MOST do
		if get(base(i), 0) ~= 0 then
			local k = i
			table.insert(items, {pinName(k), function() PINS.look = k UI.push("pin") end, to = true, d = "Go there, show the way, or remove it."})
		end
	end
	return items
end)

-- ============================================================ photo mode: a camera that flies around Jimmy
-- The port draws nothing for scripts, so there are no colour filters as on the PC. PS button and START take the picture.
local P
function PHOTO.on() return P ~= nil end
function PHOTO.start()
	if type(CameraSetXYZ) ~= "function" then notify("This version of the game can't do that") return end
	if not BM.free() then return end
	if is(PlayerIsInAnyVehicle) then notify("Get out of the vehicle first") return end
	UI.close()
	FIGHT.release()
	local x, y, z = place()
	local h = PedGetHeading(BM.me)
	local okc, hour, minute = try(ClockGet)
	-- in front of him, looking back at him
	P = {x = x - math.sin(h) * 3, y = y + math.cos(h) * 3, z = z + 1.5, yaw = h + math.pi, pitch = -0.1, fov = 70, cx = x, cy = y, cz = z, last = GetTimer(),
		tips = true, hp = PlayerGetHealth() or 0, h = okc and hour, m = minute, area = AreaGetVisible(), was = {}}
	for b = 0, 9 do P.was[b] = true end -- only new presses count
	try(PlayerSetControl, 0)
	try(HUDSaveVisibility)
	try(HUDClearAllElements)
end
function PHOTO.stop()
	if not P then return end
	local p = P
	P = nil
	try(HUDRestoreVisibility)
	try(CameraReturnToPlayer)
	try(CameraDefaultFOV)
	if p.clock and p.h then try(ClockSet, p.h, p.m) end
	if p.weather then try(WeatherRelease) end
	try(PlayerSetControl, 1)
end
local function stick(id) local ok, v = pcall(GetStickValue, id, 0) if ok and type(v) == "number" and math.abs(v) > 0.15 then return v end return 0 end
local function tap(b)
	local d = down(b)
	local was = P.was[b]
	P.was[b] = d
	return d and not was
end
function PHOTO.update(now)
	if is(MissionActive) or AreaGetVisible() ~= P.area or (PlayerGetHealth() or 0) < P.hp then PHOTO.stop() return end
	local dt = math.max(0, math.min(0.1, (now - P.last) / 1000))
	P.last = now
	local f, s, u = stick(17), -stick(16), 0 -- the game counts left and up as positive
	if down(9) then u = 1 elseif down(7) then u = -1 end
	P.yaw = P.yaw + stick(18) * 1.8 * dt
	P.pitch = math.max(-1.4, math.min(1.4, P.pitch + stick(19) * 1.5 * dt))
	local v, sn, cs = 4 * dt, math.sin(P.yaw), math.cos(P.yaw)
	local x, y, z = P.x + (-sn * f + cs * s) * v, P.y + (cs * f + sn * s) * v, P.z + u * v
	local dx, dy, dz = x - P.cx, y - P.cy, z - P.cz
	if dx * dx + dy * dy + dz * dz < 400 then P.x, P.y, P.z = x, y, z end -- up to 20 metres away
	if down(12) or down(13) then P.fov = math.max(20, P.fov - 35 * dt) elseif down(10) or down(11) then P.fov = math.min(110, P.fov + 35 * dt) end
	local l, r, up, dn, hide, leave = tap(0), tap(1), tap(2), tap(3), tap(6), tap(8)
	if leave then PHOTO.stop() return end
	if hide then P.tips = not P.tips end
	if (up or dn) and P.h then
		local h = num(ClockGet) or 12
		if up then h = h + 1 else h = h + 23 end
		P.clock = true
		try(ClockSet, math.mod(h, 24), 0)
	end
	if l or r then
		if l then P.weather = math.mod((P.weather or 0) + 5, 6) else P.weather = math.mod((P.weather or 5) + 1, 6) end
		try(WeatherSet, P.weather)
	end
	local cp = math.cos(P.pitch)
	try(CameraSetFOV, P.fov)
	try(CameraSetXYZ, P.x, P.y, P.z, P.x - sn * cp * 5, P.y + cs * cp * 5, P.z + math.sin(P.pitch) * 5)
	if P.tips and now - (P.drawT or 0) > 150 then
		P.drawT = now
		send("IPHOTO MODE|Sticks: move, look   Triangle / X: up, down   L / R: zoom   D-pad: time, weather   Square: hide this   Circle: leave")
	end
end
local T = UI.TEXT
for k, v in pairs({
	["Races and drifting"] = "Seven courses against the clock, with a car or a bike, and points for driving sideways.",
	["Drift points"] = "Counts points whenever a car slides. Longer drifts count up to five times as much; a crash loses them.",
	["My pins"] = "Places of your own: go there or let the map show the way. They are kept when the game is closed.",
	["Replay missions"] = "Play finished missions again. Save your game first.",
	["Photo mode"] = "A camera that flies around Jimmy, with zoom, time of day and weather. PS button and START take the picture.",
	["Make your own style"] = "Choose every punch, kick and special yourself. It is in the list as My style.",
	["Make your own combo"] = "Up to eight steps, for the style you have on. One press of Square can do it all.",
}) do T[k] = v end
