-- BULLY MODERN - the combo maker: a fighting style of your own ("My style"), and a combo of your own for any style.
-- The same file runs on the PC and on the PS Vita. env: get(i) set(i, v) = numbers that are kept, notify(s), use() = switch to
-- My style, changed() = something is different now, pick() = make My combo the one-button combo.
-- Kept, by number: 1-10 the moves of the style, 11-18 the steps of the combo (0 = not chosen).
MAKER = {}
local E
local MOVES = COMBAT.MOVES
local PLACES = {
	{"1st hit", 1, "The first tap of Square."}, {"2nd hit", 2, "The second tap."}, {"3rd hit", 5, "The third tap ends the combo."},
	{"Hold", 6, "Square held down. Finisher, stunner and counter are made from it as well."},
	{"Flick, then tap", 7, "Flick the left stick up or sideways, then Square. If it launches, the automatic combo starts with it."},
	{"Flick, then hold", 11, "Flick the left stick, then hold Square."}, {"Back + tap", 9, "Left stick towards yourself."}, {"Back + hold", 8, "Left stick towards yourself, Square held."},
	{"Up + hold", 10, "Left stick at the opponent, Square held."}, {"Side + hold", 3, "Left stick sideways, Square held."},
}
local STEPS = {{"-"}, {"1st hit", "L1"}, {"2nd hit", "L2"}, {"3rd hit", "L3"}, {"Heavy move", "heavy"}, {"Launcher", "launcher"}, {"Finisher", "finisher"}, {"Stunner", "stunner"},
	{"Flick, then tap", "wind"}, {"Flick, then hold", "demon"}, {"Back + tap", "sweep"}, {"Back + hold", "tomb"}, {"Up + hold", "splits"}, {"Side + hold", "tornado"}}
local LAST = table.getn(MOVES)
local function move(i)
	local n = math.floor(E.get(i) or 0)
	if n < 1 or n > LAST or i < 4 and MOVES[n].shot then return PLACES[i][2] end
	return n
end
local function step(i)
	local n = math.floor(E.get(10 + i) or 0)
	if n < 1 or n > table.getn(STEPS) then return 1 end
	return n
end
function MAKER.load()
	local ids, mine = {}, {}
	for i in ipairs(PLACES) do ids[i] = move(i) end
	for i = 1, 8 do local s = STEPS[step(i)][2] if s then table.insert(mine, s) end end
	COMBAT.custom(ids)
	COMBAT.mine = mine
end
local function put(i, v)
	E.set(i, v)
	MAKER.load()
	E.changed()
end
local DOES = {launch = "launches", fall = "knocks down", trip = "trips", crumple = "stuns"}
function MAKER.style() -- entries for the menu
	local rows = {{"Fight with My style", E.use, d = "Switches to the style you build here. It is in the list of fighting styles too."}}
	for i, p in ipairs(PLACES) do
		local n, q = i, p
		local function turn(way)
			local v = move(n)
			repeat v = math.mod(v - 1 + way + LAST, LAST) + 1 until n > 3 or not MOVES[v].shot
			put(n, v)
		end
		table.insert(rows, {q[1], function() turn(1) end, function() return MOVES[move(n)][1] end, adj = turn, d = function()
			local mv = MOVES[move(n)]
			if n < 4 then return q[3] .. " Left and Right choose the move." end
			return q[3] .. " " .. mv[1] .. ": " .. DOES[mv.act] .. ", " .. mv.hurt .. " damage."
		end})
	end
	table.insert(rows, {"Start over", function() for i in ipairs(PLACES) do E.set(i, 0) end MAKER.load() E.changed() E.notify("The style is as it was") end, d = "Puts the ten moves back."})
	return rows
end
function MAKER.combo(st)
	local rows = {}
	for i = 1, 8 do
		local n = i
		local function turn(way) local all = table.getn(STEPS) put(10 + n, math.mod(step(n) - 1 + way + all, all) + 1) end
		table.insert(rows, {"Step " .. n, function() turn(1) end, function() return STEPS[step(n)][1] end, adj = turn,
			d = "Left and Right choose. Steps this style doesn't have are left out, and after a launcher the next hits land in the air, three at most."})
	end
	local t = COMBAT.own(st)
	table.insert(rows, {"Make it my one-button combo", function()
		if not COMBAT.own(st) then E.notify("Choose at least one step first") return end
		E.pick()
		E.notify("Square now does: My combo")
	end, function() if t then return table.getn(t) - 1 .. " hits" end return "empty" end, d = t and COMBAT.explain(st, t) .. "." or "Choose the steps above first."})
	table.insert(rows, {"Clear", function() for i = 11, 18 do E.set(i, 0) end MAKER.load() E.changed() end, d = "Takes all the steps out."})
	return rows
end
function MAKER.start(env) E = env end
