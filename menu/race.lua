-- BULLY MODERN - street races against the clock, and drift scoring. The same file runs on the PC and on the PS Vita
-- (Lua 5.0, no text functions). Nothing in here waits. What differs between the two comes in through RACE.start(env):
-- me() sit() = vehicle and whether it is a car, places() = the landmarks, goal(name, x, y, z) or goal() = the waypoint,
-- show(head, line), toast(head, body, kind), notify(s), get(i) set(i, v) = numbers that are kept, give(cents), earn(xp),
-- count(stat), best(stat, v), busy() = something else is going on, on() = drift scoring is switched on, sound(name), close().
-- Kept, by number: 1-28 best times in ms (two per course: bike, car), 40 best drift run.
RACE = {}
local E
-- a course leads along the game's landmarks; the first is the start, the last the finish
RACE.COURSES = {
	{"Town loop", {"Bike Shop", "Comic Shop", "Town Bus Stop", "Police Station", "Clothing Store", "Bike Shop"}},
	{"School to the station", {"School Bus Stop", "Bike Shop", "Town Square", "Train Station"}},
	{"Up the Vale", {"Boxing Gym", "Movie Theater", "Vale Garage", "Clothing Store (Vale)", "Tad's House"}},
	{"Carnival run", {"Boxing Gym", "Movie Theater", "Vale Garage", "Billy Crane's Carnival"}},
	{"New Coventry ring", {"Train Station", "BMX Park", "New Coventry", "Junkyard", "New Coventry Garage", "BMX Park"}},
	{"Docks dash", {"Tattoo Trailer", "Warehouse", "Townie Hideout", "Blue Skies Industrial Park", "Happy Volts Asylum Gate"}},
	{"Across Bullworth", {"Happy Volts Asylum Gate", "Warehouse", "New Coventry", "Train Station", "Town Square", "Bike Shop", "Boxing Gym", "Billy Crane's Carnival"}},
}
local GATE = 20 -- metres
-- average speeds in m/s for gold, silver, bronze; the way along the streets is about 1.4 times the straight line
local PACE = {{9, 7.5, 6}, {14, 11, 8.5}}
local MEDAL, PRIZE = {"GOLD", "SILVER", "BRONZE"}, {6000, 3500, 2000}
local RUN_MS, RUN_GOAL = 60000, {18000, 10000, 5000}
local R, D = nil, {pts = 0, hold = 0, v = 0}

local function is(f) -- for every frame: no table for "..."
	local ok, v = pcall(f)
	return ok and v and v ~= 0
end
local function clock(ms)
	local t = math.floor(ms / 100)
	local m = math.floor(t / 600)
	t = t - m * 600
	local s = math.floor(t / 10)
	if s < 10 then return m .. ":0" .. s .. "." .. t - s * 10 end
	return m .. ":" .. s .. "." .. t - s * 10
end
RACE.clock = clock
local function gates(n)
	local c = RACE.COURSES[n]
	if not c.gates then
		c.gates = {}
		for _, name in ipairs(c[2]) do
			for _, l in ipairs(E.places()) do if l[1] == name then table.insert(c.gates, l) break end end
		end
		c.way = 0
		for i = 2, table.getn(c.gates) do
			local a, b = c.gates[i - 1], c.gates[i]
			c.way = c.way + math.sqrt((a[2] - b[2]) * (a[2] - b[2]) + (a[3] - b[3]) * (a[3] - b[3])) * 1.4
		end
	end
	return c.gates, c.way
end
local function target(n, kind, medal) local _, way = gates(n) return math.floor(way / PACE[kind][medal]) * 1000 end
local function medalOf(v, goal, less) -- 1 gold, 2 silver, 3 bronze, 4 nothing
	for i = 1, 3 do if less and v <= goal(i) or not less and v >= goal(i) then return i end end
	return 4
end
local function best(n, kind) local t = E.get((n - 1) * 2 + kind) if t and t > 0 then return t end end
function RACE.on() return R ~= nil end

local function point() -- the waypoint to the gate that is next
	local g = R.gates[R.at]
	R.label = "Race: " .. g[1]
	E.goal(R.label, g[2], g[3], g[4])
end
local function stop(why)
	if not R then return end
	if R.gates then E.goal() end
	R = nil
	if why then E.toast("The race is over", why, "bad") end
end
RACE.stop = function() stop("You gave it up") end
function RACE.reset() R, D = nil, {pts = 0, hold = 0, v = 0} end -- another save: nothing to take back
function RACE.begin(n)
	if R then stop("You gave it up") return end
	if E.busy() then return end
	R = {n = n, gates = gates(n), at = 1, seen = GetTimer()}
	point()
	E.close()
	E.toast(RACE.COURSES[n][1], "Take a car or a bike to the start: " .. R.gates[1][1], "gold")
end
function RACE.drift()
	if R then stop("You gave it up") return end
	if E.busy() then return end
	local _, car = E.sit()
	if not car then E.notify("Get in a car first") return end
	D.pts, D.hold = 0, 0
	R = {drift = true, t = GetTimer(), seen = GetTimer(), total = 0}
	E.close()
	E.toast("Drift run", "60 seconds. Handbrake, and keep it sideways!", "gold")
end
local function award(medal, old, xp, line)
	local name = MEDAL[medal]
	local prize = 0
	for i = medal, math.min(old - 1, 3) do prize = prize + PRIZE[i] end -- every medal pays once
	if prize > 0 then E.give(prize) line = line .. "   $" .. prize / 100 end
	E.earn(xp + (4 - medal) * 30)
	E.sound(medal < 4 and "RightAnswer" or "WrongAnswer")
	if name then E.toast(name .. "!", line, "gold") else E.toast("Finished", line) end
end
local function finish(now)
	local n, kind, ms = R.n, R.kind, now - R.t
	local was = best(n, kind)
	local function goal(i) return target(n, kind, i) end
	local medal, old = medalOf(ms, goal, true), 4
	if was then old = medalOf(was, goal, true) end
	stop()
	local line = clock(ms)
	if not was or ms < was then
		E.set((n - 1) * 2 + kind, math.floor(ms))
		if was then line = line .. "   new record" end
	else line = line .. "   record " .. clock(was) end
	E.count("races")
	award(medal, old, 40, line)
end
local function endRun()
	local total, was = math.floor(R.total), E.get(40) or 0
	R = nil
	local function goal(i) return RUN_GOAL[i] end
	local line = total .. " points"
	if total > was then E.set(40, total) if was > 0 then line = line .. "   new record" end else line = line .. "   record " .. was end
	award(medalOf(total, goal), medalOf(was, goal), 20, line)
end

-- ============================================================ drifting: the car goes one way and points another
local function factor() return math.min(5, 1 + math.floor(D.hold / 2500)) end
local function bank()
	local total = math.floor(D.pts * factor())
	D.pts, D.hold = 0, 0
	if total < 100 then return end
	if R and R.drift then R.total = R.total + total return end
	if total >= 500 then
		E.earn(math.min(40, math.floor(total / 150)))
		if E.best("drift", total) then E.toast("BEST DRIFT", total .. " points", "gold") else E.notify("Drift: " .. total .. " points") end
	end
end
local function slide(now, car, x, y)
	local dt = now - (D.t or 0)
	if dt >= 0 and dt < 60 then return end
	local ox, oy = D.x, D.y
	D.t, D.x, D.y = now, x, y
	if not car or not ox or dt < 0 or dt > 400 then
		D.v, D.angle = 0, 0
		if not car and D.pts > 0 then bank() end
		return
	end
	local dx, dy = x - ox, y - oy
	local d = math.sqrt(dx * dx + dy * dy)
	local v = d / dt * 1000
	if v > 90 then D.x, D.v = nil, 0 return end -- moved by the game
	local was = D.v
	D.v = was + (v - was) * 0.5
	if was - D.v > 5 and D.pts > 0 then -- from fast to slow in no time: that was a wall
		D.pts, D.hold = 0, 0
		E.notify("Crashed: the drift is gone")
		return
	end
	local h = PedGetHeading(E.me())
	local a = 0
	if d > 0.05 then a = math.deg(math.acos(math.max(-1, math.min(1, (dy * math.cos(h) - dx * math.sin(h)) / d)))) end
	D.angle = ((D.angle or 0) + a) / 2
	if D.v > 7 and D.angle > 14 and D.angle < 110 then
		D.pts = D.pts + D.v * D.angle * dt / 2000
		D.hold, D.last = D.hold + dt, now
	elseif D.pts > 0 and now - D.last > 1200 then bank() end
end

-- ============================================================ every frame; off = a menu is open
local function race(now, x, y, veh, car)
	local g = R.gates[R.at]
	if R.t then
		if not veh then
			R.out = R.out or now
			if now - R.out > 12000 then return stop("You left your vehicle") end
		else R.out = nil if car then R.kind = 2 end end -- in a car for a part of the way: it counts as a car
		if now - R.t > target(R.n, 1, 3) * 3 then return stop("Too late") end
	end
	if not veh or (x - g[2]) * (x - g[2]) + (y - g[3]) * (y - g[3]) > GATE * GATE then return end
	if not R.t then
		R.t, R.kind = now, 1
		if car then R.kind = 2 end
		E.toast("GO!", "Gold " .. clock(target(R.n, R.kind, 1)) .. "   silver " .. clock(target(R.n, R.kind, 2)) .. "   bronze " .. clock(target(R.n, R.kind, 3)), "gold")
	end
	E.sound("ButtonUp")
	R.at = R.at + 1
	if R.at > table.getn(R.gates) then return finish(now) end
	point()
end
local function display(now)
	if now < (D.drawT or 0) and D.drawT - now < 1000 then return end
	D.drawT = now + 100
	local head, line
	if D.pts >= 50 then
		line = "Drift " .. math.floor(D.pts)
		if factor() > 1 then line = line .. "  x" .. factor() end
	end
	if R and R.drift then
		head = "DRIFT RUN   " .. math.max(0, math.ceil((RUN_MS - (now - R.t)) / 1000)) .. " s   " .. math.floor(R.total) .. " points"
		line = line or "Gold " .. RUN_GOAL[1] .. "   silver " .. RUN_GOAL[2] .. "   bronze " .. RUN_GOAL[3]
	elseif R and R.t then
		head = clock(now - R.t) .. "   " .. R.at - 1 .. " / " .. table.getn(R.gates) - 1
		line = line or "Next: " .. R.gates[R.at][1]
	elseif line then head = "DRIFT" end
	if head then E.show(head, line) end
end
function RACE.update(now, off)
	if R and (now < R.seen or now - R.seen > 15000) then R = nil end -- another save, or a long cutscene
	if R then R.seen = now end
	local driving = is(PlayerIsInAnyVehicle)
	if not R and not driving then if D.pts > 0 then bank() end D.x = nil return end
	if is(MissionActive) then D.pts, D.hold = 0, 0 return stop("A mission started") end
	if AreaGetVisible() ~= 0 then D.pts, D.hold = 0, 0 return stop("The race is outdoors") end
	local veh, car
	if driving then veh, car = E.sit() end
	local x, y = PlayerGetPosXYZ()
	if R and R.drift or E.on() then slide(now, veh and car, x, y) else D.pts = 0 end
	if R and R.gates then race(now, x, y, veh, car)
	elseif R and (now - R.t >= RUN_MS or not veh) then bank() endRun() end
	if not off then display(now) end
end

-- ============================================================ for the menu: entries as on the Vita, {label, action, value, d = text}
function RACE.rows()
	local rows = {}
	if R then table.insert(rows, {"Give up the race", RACE.stop, d = "Nothing is kept."}) end
	for i in ipairs(RACE.COURSES) do
		local n = i
		local g, way = gates(n)
		table.insert(rows, {RACE.COURSES[n][1], function() RACE.begin(n) end, function()
			local a, b = best(n, 2), best(n, 1)
			if a and b then return "car " .. clock(a) .. "  bike " .. clock(b) end
			if a then return "car " .. clock(a) end
			if b then return "bike " .. clock(b) end
			return "not driven yet"
		end, d = g[1][1] .. " to " .. g[table.getn(g)][1] .. ", about " .. math.floor(way / 10) * 10 .. " m. Gold: car " .. clock(target(n, 2, 1)) .. ", bike "
			.. clock(target(n, 1, 1)) .. ". Against the clock. Drive to the start and the time runs from there."})
	end
	table.insert(rows, {"Drift run", RACE.drift, function() local b = E.get(40) if b and b > 0 then return b .. " points" end return "60 seconds" end,
		d = "As many drift points as you can in 60 seconds, anywhere outdoors. Gold: " .. RUN_GOAL[1] .. ". The Drift setup under Tuning helps."})
	return rows
end
function RACE.start(env) E = env end
