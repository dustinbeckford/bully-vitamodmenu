-- BULLY MODERN for PS Vita - what the fighting games add to the fighter controls: attacks that change with the stick, attacks out of a dash,
-- 10-hit combos, unblockable moves, and two more fighters. combat.lua asks COMBAT.input what a button does and plays it.
-- The order of the limbs in the 10-hit combos and the strings is the one of the games (1 left punch, 2 right punch, 3 left kick, 4 right kick).
local m, SPARK, FIRE, BLAST = COMBAT.m, COMBAT.SPARK, COMBAT.FIRE, COMBAT.BLAST
local LIGHT, CIRCLE, TRIANGLE = 6, 8, 9

-- ============================================================ two more fighters, behind "My style": the style is kept as its number
local function fighter(name, third, heavy, ground, special)
	special.air = {m("left", "launch", 2), m("right", "launch", 2), m("kick", "fall", 7)}
	table.insert(COMBAT.STYLES, {name = name, groups = {"Boxing", "P_Striker", "Nemesis", "G_Striker"}, reach = 1.2,
		light = {m("left"), m("right"), third}, heavy = heavy, ground = m(ground), special = special})
end
fighter("Paul Phoenix", m("low"), m("straight", "fall", 18, "Phoenix Smasher", {fx = BLAST}), "punch", {
	wind = m("straight", "fall", 16, "Deathfist", {fx = BLAST}), demon = m("low", "trip", 7, "Falling Leaf", {follow = "hook"}), hook = m("cross", "fall", 9, "Leaf finisher"),
	sweep = m("low", "trip", 6, "Low kick"), tomb = m("upper", "launch", 7, "Uppercut"), splits = m("thrust", "fall", 11, "Shredder"), tornado = m("knee", "crumple", 9, "Demolition Man")})
fighter("King", m("knee"), m("thrust", "fall", 14, "Konvict Kick"), "stomp", {
	wind = m("hook", "fall", 13, "Giant Swing", {through = true}), demon = m("knee", "fall", 15, "Shining Wizard", {through = true}), sweep = m("low", "trip", 6, "Low kick"),
	tomb = m("upper", "launch", 7, "Snap Uppercut"), splits = m("thrust", "fall", 12, "Drop kick"), tornado = m("cross", "fall", 11, "Jaguar Lariat")})

-- ============================================================ 10-hit combos: every blow staggers them, the last one ends it
-- Order, strength and low kicks as in Tekken 6. A kick that is low there is the low one here, the others are high.
local LIMB = {m("left"), m("right"), m("kick"), m("kick")}
local LOW = m("low")
local LAST = {"hook", "straight", "thrust", "kick"}
local TENS = {
	["Mishima (Kazuya)"] = {2, 1, 2, 2, 3, 4, 4, 3, 2, 1}, ["Heihachi Mishima"] = {2, 1, 2, 2, 3, 4, 4, 1, 2, 1}, ["Jin Kazama"] = {2, 3, 3, 3, 2, 1, 2, 3, 4, 2},
	["Paul Phoenix"] = {1, 2, 3, 2, 1, 2, 1, 4, 2, 1}, ["King"] = {1, 2, 1, 1, 2, 4, 4, 4, 1, 3},
}
local PAIN = { -- the damage of each blow there, below 0 = low
	["Mishima (Kazuya)"] = {10, 8, 6, 7, 6, 11, -5, -5, 25, 30}, ["Heihachi Mishima"] = {7, 8, 6, 7, 6, 11, -5, 5, 8, 30}, ["Jin Kazama"] = {12, -7, 7, 10, 8, 8, 8, 10, -18, 25},
	["Paul Phoenix"] = {7, 12, 7, 5, 7, 4, 5, -7, 8, 30}, ["King"] = {7, 15, 10, 6, 6, -5, -5, -5, 7, 30},
}
-- dir: the stick with Square (L) or Triangle (T): f forward, s sideways, b back. run: the same buttons out of a dash
local DIR = {Lf = m("cross", "crumple", 5, "Lunge punch"), Ls = m("hook", "crumple", 5, "Side hook"), Tf = m("thrust", "fall", 8, "Front kick"), Ts = m("kick", "fall", 8, "Side kick"),
	Tb = m("upper", "launch", 6, "Uppercut")}
local RUN = {L = m("straight", "fall", 9, "Running punch"), T = m("knee", "launch", 8, "Running knee")}
local OTHER = m("hook", "fall", 7, "Side strike") -- somebody else who comes too close
for name, limbs in pairs(TENS) do
	local st = COMBAT.find(name)
	for i, l in ipairs(limbs) do
		local n = PAIN[name][i]
		local a = n < 0 and LOW or LIMB[l]
		st.special["ten" .. i] = {a[1], a[2], a[3], a[4], a[5], act = "crumple", hurt = math.abs(n) * 0.22, name = "Hit " .. i}
	end
	st.special.ten10 = m(LAST[limbs[10]], "fall", PAIN[name][10] * 0.47, "10 hits!", {fx = SPARK, through = name == "Mishima (Kazuya)" or nil}) -- his last one is unblockable
	st.rows = {{"10-hit combo", "ten1", "ten2", "ten3", "ten4", "ten5", "ten6", "ten7", "ten8", "ten9", "ten10", adv = true,
		does = "Keep the rhythm: one press for every blow. The last one sends them flying."}}
end
-- Kazuya's alone, nobody else may get these: the unblockable, electric after electric in the air (loop), dashes that follow each other at once (wave)
local KAZUYA = COMBAT.find("Mishima (Kazuya)")
KAZUYA.step = 200
table.insert(KAZUYA.rows, 1, {"Electric loop", "electric", "electric", "electric", "electric", "air1", "air2", "air3", does = "Up to three more electrics while they are in the air. Each one has to be in time."})
local again = {}
for k, v in pairs(KAZUYA.special.electric) do again[k] = v end
again.hurt = 5
KAZUYA.air = function(press, heavy, n) if press.id == "electric" and n < 3 then return again, "electric" end end
KAZUYA.dir = {Tb = m("straight", "fall", 24, "Unblockable", {through = true, delay = 750, glow = SPARK, fx = SPARK})}

-- ============================================================ their strings: the order of the blows, the strength of each one and which
-- are low, as in Tekken 6 (1 left punch, 2 right punch, 3 left kick, 4 right kick). A row is {name, {keys, animation, damage there}, ...}:
-- keys = what was pressed: s f = Square with the stick sideways / forward, S F = the same with Triangle, then L = Square, H = Triangle.
-- Steps that another row has already are only named. The last one knocks them down, all others stagger. up = the launcher after one light.
local STRINGS = {
	["Mishima (Kazuya)"] = {up = 20, {false, {"L", "left", 7}, {"LL", "right", 8}, {"LLL", "cross", 12}},
		{"1,2,4,3", "L", "LL", {"LLH", "low", 10}, {"LLHH", "thrust", 25}, hidden = true}, -- that is his Finisher in the list
		{"df+1,f+2", {"f", "left", 11}, {"fL", "straight", 22}}, {"df+1,4", "f", {"fH", "kick", 15}},
		{"b+2,4,1", {"s", "hook", 12}, {"sH", "kick", 12}, {"sHL", "straight", 22}},
		{"df+3,2,1", {"F", "knee", 13}, {"FL", "right", 15}, {"FLL", "straight", 21}}, {"4,3", {"S", "kick", 21}, {"SH", "thrust", 18}}},
	["Jin Kazama"] = {up = 15, {false, {"L", "left", 7}, {"LL", "right", 12}, {"LLL", "thrust", 20}}, {"1,2,4", "L", "LL", {"LLH", "kick", 25}, hidden = true},
		{"df+1,4", {"f", "left", 12}, {"fH", "thrust", 18}}, {"2,1,4", {"s", "right", 9}, {"sL", "left", 9}, {"sLH", "kick", 18}}, {"2,4", "s", {"sH", "kick", 16}},
		{"f+3,3,df+3", {"F", "thrust", 16}, {"FH", "kick", 20}, {"FHH", "knee", 13}}, {"3,1,4", {"S", "kick", 19}, {"SL", "left", 7}, {"SLH", "low", 18}}},
	["Heihachi Mishima"] = {up = 14, {false, {"L", "left", 7}, {"LL", "right", 8}, {"LLL", "cross", 12}}, {"1,2,2,1", "L", "LL", "LLL", {"LLLL", "hook", 20}},
		{"f+2,1", {"f", "cross", 21}, {"fL", "hook", 20}}, {"b+1,2", {"s", "left", 11}, {"sL", "right", 16}}, {"b+1,4", "s", {"sH", "low", 10}},
		{"3,4", {"F", "knee", 15}, {"FH", "thrust", 20}}, {"b+4,3", {"S", "kick", 20}, {"SH", "thrust", 25}}},
	["Paul Phoenix"] = {up = 13, {false, {"L", "left", 7}, {"LL", "right", 12}, {"LLL", "thrust", 7}}, {"1,2,3,1,2", "L", "LL", "LLL", {"LLLL", "left", 9}, {"LLLLL", "straight", 30}},
		{"f+2,3,1", {"f", "right", 12}, {"fH", "kick", 16}, {"fHL", "hook", 22}}, {"df+1,1,2", {"s", "left", 13}, {"sL", "left", 9}, {"sLL", "straight", 22}},
		{"df+3,4", {"F", "knee", 14}, {"FH", "thrust", 17}}, {"3,2", {"S", "kick", 16}, {"SL", "cross", 17}}},
	["King"] = {up = 12, {false, {"L", "left", 7}, {"LL", "right", 15}, {"LLL", "hook", 10}},
		{"f+2,2,2", {"f", "right", 12}, {"fL", "right", 14}, {"fLL", "straight", 21}}, {"b+1,2", {"s", "left", 13}, {"sL", "cross", 18}}, {"b+1,4", "s", {"sH", "thrust", 25}},
		{"df+3,4", {"F", "knee", 17}, {"FH", "kick", 17}}, {"df+4,3,4", {"S", "low", 10}, {"SH", "kick", 14}, {"SHH", "thrust", 23}}},
}
local STEP = {L = "L1", LL = "L2", LLL = "L3", LLH = "finisher"}
local FIRST = {f = "Forward + Square", s = "Side + Square", F = "Forward + Triangle", S = "Side + Triangle"}
for name, rows in pairs(STRINGS) do
	local st = COMBAT.find(name)
	local own = {LH = m("upper", "launch", rows.up * 0.3, "Launcher")}
	for _, t in ipairs(rows) do
		local row, last, n = {"String " .. (t[1] or "")}, "", table.getn(t)
		for i = 2, n do
			local s = t[i]
			if type(s) == "table" then
				local key, ends = s[1], i == n and t[1]
				local a = m(s[2], "crumple", s[3] * 0.3, nil, {stun = 0})
				if ends then a = m(s[2], s[2] == "low" and "trip" or "fall", s[3] * 0.45, t[1], {finish = true}) end
				a.how, a.tap = "Square", "Tap"
				if key == last .. "H" then a.how, a.tap = "Triangle", "Hold" end
				a.how = FIRST[key] or a.how
				own[key], s = a, key
			end
			last = s
			table.insert(row, STEP[s] or s)
		end
		if t[1] and not t.hidden then
			row.adv = FIRST[row[2]] ~= nil
			row.does = "His own from Tekken 6: 1 and 2 are punches, 3 and 4 kicks."
			table.insert(st.rows, row)
		end
	end
	st.strings, st.light, st.flow = own, {own.L, own.LL, own.LLL}, nil
end

local function explain(id, how, name) COMBAT.HOW[id], COMBAT.BUTTONS[id] = {how, name}, how end -- for the guide
explain("ten1", "Dash, then Triangle")
for i = 2, 10 do explain("ten" .. i, "any button") end

-- ============================================================ Captain Falcon's alone: he juggles. His combos as in Smash Bros. Ultimate:
-- a launcher (Raptor Boost, neutral air, down throw, stomp), up airs, and the knee at the end, which only hurts when it is in time
local FALCON = COMBAT.find("Captain Falcon")
local own = FALCON.special
local WEAK = m("knee", "fall", 6, "Weak knee")
own.upair, own.fair = m("upper", "launch", 4, "Up air"), m("knee", "fall", 17, "Knee Smash", {fx = SPARK})
own.dive = m("upper", "fall", 10, "Falcon Dive", {fx = FIRE})
own.throw = m("knee", "launch", 6, "Down throw", {through = true, throw = true})
own.jumpkick = m("stomp", "launch", 8, "Stomp", {fx = FIRE})
own.jumpin = m("kick", "launch", 5, "Neutral air")
FALCON.jumpkick, FALCON.jumpin = own.jumpkick, own.jumpin
FALCON.step = 240 -- the fastest of them: dashes farther, and sooner again
FALCON.run = {t = 640, L = m("hook", "launch", 7, "Turbo Shoulder"), T = own.demon, C = own.wind}
FALCON.air = function(press, heavy, n, late) -- n = blows in the air so far, late = ms between the last hit and the press
	if press.script and not press.id then return nil end
	if press.id == "upair" or not press.id and not heavy and n < 4 then return own.upair, "upair" end
	if press.id == "tomb" then return own.dive, "dive" end
	if press.script or late > -200 and late < 320 then return own.fair, "fair" end
	return WEAK, "weak"
end
FALCON.rows = {{"Up air ladder", "wind", "upair", "upair", "upair", "fair", does = "Raptor Boost, up airs, knee. The knee has to come right after the last hit."},
	{"Neutral air to knee", "jumpin", "upair", "upair", "fair", adv = true, does = "The way in: jump at them and keep them up."},
	{"Down throw to knee", "throw", "upair", "fair", adv = true, does = "Goes through a guard."}, {"Stomp to knee", "jumpkick", "fair", adv = true, does = "Short, and it hurts."}}
explain("upair", "Square", "Up air")
explain("fair", "Triangle", "Knee Smash")
explain("throw", "R + Square", "Down throw")

-- the third light attack with the stick ends the combo in another way
local ENDER = {f = m("thrust", "fall", 10, "Blast ender"), b = m("upper", "launch", 7, "Launch ender"), s = m("hook", "crumple", 7, "Stun ender")}

-- ============================================================ what a button does
local T -- a 10-hit combo: n = the next blow, t = the last press
local function other(c) -- somebody else Jimmy's stick points at, close enough to hit
	if not c.p or c.x * c.x + c.y * c.y < 0.36 then return nil end
	local x, y, z = PlayerGetPosXYZ()
	local ok, px, py = pcall(PedGetPosXYZ, c.p)
	if not ok or not px then return nil end
	local d = math.sqrt((px - x) * (px - x) + (py - y) * (py - y))
	if d < 0.1 then return nil end
	local fx, fy = (px - x) / d, (py - y) / d
	local len = math.sqrt(c.x * c.x + c.y * c.y)
	local dx, dy = (fx * c.y - fy * c.x) / len, (fy * c.y + fx * c.x) / len
	local best, at = nil, 0.75
	for _, p in ipairs(FOE.near(2.6)) do
		if p ~= c.p then
			local _, qx, qy = pcall(PedGetPosXYZ, p)
			if qx then
				local e = math.max(0.1, math.sqrt((qx - x) * (qx - x) + (qy - y) * (qy - y)))
				local dot = (dx * (qx - x) + dy * (qy - y)) / e
				if dot > at then best, at = p, dot end
			end
		end
	end
	if best and at > dx * fx + dy * fy then return best end -- not if he points at the first one
end
function COMBAT.air(st, press, heavy, n, late) -- another blow while they are in the air: nil = the usual three
	if st.air then return st.air(press, heavy, n, late) end
end
function COMBAT.input(now, b, c)
	local st = c.style
	local sp = st.special
	if c.hurt or c.up then
		T = nil
		if c.up and not c.hurt and not c.jump and b == LIGHT and c.dash and c.dash < 130 and st == KAZUYA then return {id = "electric"} end -- dash, electric, dash, electric
		return nil
	end
	if T and now - math.max(T.t, c.last) > 1100 and not c.busy then T = nil end
	if T and T.style == st then -- the next blow, whatever the button
		if c.full or T.n > 10 and (c.busy or now - T.t < 900) then return false end -- fast fingers: nothing pushes a blow out of the row
		if T.n > 10 then T = nil return nil end
		local id = "ten" .. T.n
		T.n, T.t = T.n + 1, now
		return {id = id, keep = 1400}
	end
	T = nil
	if c.dash and c.dash < (st.run and 740 or 480) then -- out of a dash
		if sp and sp.ten1 then
			if b == TRIANGLE then T = {n = 2, t = now, style = st} return {id = "ten1"} end
			if b == CIRCLE then return {id = "demon"} end
			if sp.electric and c.dash < 130 then return {id = "electric"} end
			return {id = "wind"}
		end
		local run = st.run or RUN
		if b == LIGHT then return {id = "run", mv = run.L} end
		if b == TRIANGLE then return {id = "run", mv = run.T} end
		return run.C and {id = "run", mv = run.C} or nil
	end
	if b == CIRCLE then return nil end
	local p = other(c)
	if p then return {id = "side", mv = OTHER, p = p} end
	if b == LIGHT and c.chain and (c.keys == "LL" and not c.more or c.keys == "L" and c.more) and not c.full then
		if c.y > 0.6 then return {id = "ender", mv = ENDER.f} end
		if c.y < -0.6 then return {id = "ender", mv = ENDER.b} end
		if math.abs(c.x) > 0.6 then return {id = "ender", mv = ENDER.s} end
	end
	if c.chain or c.busy then return nil end -- in the middle of a combo the stick changes nothing
	local dir, own = st.dir or DIR, not c.counter and st.strings
	if own and c.y > -0.6 then -- the start of one of his strings
		local side, key = math.abs(c.x) > 0.6 and math.abs(c.x) > math.abs(c.y), nil
		if side then key = b == LIGHT and "s" or "S" elseif c.y > 0.6 then key = b == LIGHT and "f" or "F" end
		if key then return {id = key, mv = own[key], keys = key} end
	end
	if b == LIGHT then -- back + Square is the sweep already
		if math.abs(c.x) > 0.6 and math.abs(c.x) > math.abs(c.y) then return {id = "dir", mv = dir.Ls, keys = "L"} end
		if c.y > 0.6 and c.p and FOE.distance(c.p) > 1.7 then return {id = "dir", mv = dir.Lf, keys = "L"} end
		return nil
	end
	if c.y < -0.6 then return {id = "dir", mv = dir.Tb} end
	if c.y > 0.6 and c.y >= math.abs(c.x) then return {id = "dir", mv = dir.Tf} end
	if math.abs(c.x) > 0.6 then return {id = "dir", mv = dir.Ts} end
end
