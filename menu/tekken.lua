-- BULLY MODERN - what the fighting games add to the fighter controls: attacks that change with the stick, attacks out of a dash,
-- The same code as on the PS Vita; change it there and here.
-- 10-hit combos, unblockable moves, and three more fighters. combat.lua asks COMBAT.input what a button does and plays it.
-- The order of the limbs in the 10-hit combos and the strings is the one of the games (1 left punch, 2 right punch, 3 left kick, 4 right kick).
local m, SPARK, FIRE, BLAST = COMBAT.m, COMBAT.SPARK, COMBAT.FIRE, COMBAT.BLAST
local LIGHT, CIRCLE, TRIANGLE = 6, 8, 9

-- ============================================================ three more fighters, behind "My style": the style is kept as its number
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
fighter("Rock Lee", m("right"), m("smash", "fall", 13, "Strong Fist"), "stomp", {
	wind = m("legs", "crumple", 5, "Leaf Whirlwind", {follow = "whirl", stun = 0}), whirl = m("round", "fall", 10, "Second kick"),
	demon = m("boot2", "launch", 7, "Primary Lotus", {follow = "lotus"}), lotus = m("axe", "fall", 18, "Lotus slam", {through = true, fx = BLAST}),
	sweep = m("legs", "trip", 6, "Leg sweep"), tomb = m("snap", "launch", 8, "Rising kick"), splits = m("kick", "fall", 12, "Flying kick"), tornado = m("round", "fall", 10, "Roundhouse"),
	throw = m("knee2", "fall", 10, "Throw", {through = true, throw = true})})
for _, n in ipairs({"Rock Lee", "Captain Falcon", "Mario"}) do table.insert(COMBAT.find(n).groups, "G_Johnny") end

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
	["Mishima (Kazuya)"] = {lh = "kz_df2", up = 20, {false, {"L", "left", 7, tk = "kz_1"}, {"LL", "right", 8, tk = "kz_12"}, {"LLL", "cross", 12, tk = "kz_122"}},
		{"1,2,4,3", "L", "LL", {"LLH", "low", 10, tk = "kz_124"}, {"LLHH", "thrust", 25, tk = "kz_1243"}, hidden = true}, -- that is his Finisher in the list
		{"df+1,f+2", {"f", "left", 11, tk = "kz_df1"}, {"fL", "straight", 22, tk = "kz_df1f2"}}, {"df+1,4", "f", {"fH", "kick", 15, tk = "kz_df14"}},
		{"b+2,4,1", {"s", "hook", 12, tk = "kz_b2"}, {"sH", "kick", 12, tk = "kz_b24"}, {"sHL", "straight", 22, tk = "kz_b241"}},
		{"df+3,2,1", {"F", "knee", 13, tk = "kz_df3"}, {"FL", "right", 15, tk = "kz_df32"}, {"FLL", "straight", 21, tk = "kz_df321"}}, {"4,3", {"S", "kick", 21, tk = "kz_4"}, {"SH", "thrust", 18, tk = "kz_43"}}},
	["Jin Kazama"] = {lh = "jn_df2", up = 15, {false, {"L", "left", 7, tk = "jn_1"}, {"LL", "right", 12, tk = "jn_12"}, {"LLL", "thrust", 20, tk = "jn_123"}}, {"1,2,4", "L", "LL", {"LLH", "kick", 25, tk = "jn_124"}, hidden = true},
		{"df+1,4", {"f", "left", 12, tk = "jn_df1"}, {"fH", "thrust", 18, tk = "jn_df14"}}, {"2,1,4", {"s", "right", 9, tk = "jn_2"}, {"sL", "left", 9, tk = "jn_21"}, {"sLH", "kick", 18, tk = "jn_df14"}}, {"2,4", "s", {"sH", "kick", 16, tk = "jn_24"}},
		{"f+3,3,df+3", {"F", "thrust", 16, tk = "jn_f3"}, {"FH", "kick", 20, tk = "jn_f33"}, {"FHH", "knee", 13, tk = "jn_f33d3"}}, {"3,1,4", {"S", "kick", 19, tk = "jn_3"}, {"SL", "left", 7, tk = "jn_31"}, {"SLH", "low", 18, tk = "jn_314"}}},
	["Heihachi Mishima"] = {lh = "hh_df2", up = 14, {false, {"L", "left", 7, tk = "hh_1"}, {"LL", "right", 8, tk = "hh_12"}, {"LLL", "cross", 12, tk = "hh_122"}}, {"1,2,2,1", "L", "LL", "LLL", {"LLLL", "hook", 20, tk = "hh_1221"}},
		{"f+2,1", {"f", "cross", 21, tk = "hh_f2"}, {"fL", "hook", 20, tk = "hh_f21"}}, {"b+1,2", {"s", "left", 11, tk = "hh_b1"}, {"sL", "right", 16, tk = "hh_b12"}}, {"b+1,4", "s", {"sH", "low", 10, tk = "hh_b14"}},
		{"3,4", {"F", "knee", 15, tk = "hh_3"}, {"FH", "thrust", 20, tk = "hh_34"}}, {"b+4,3", {"S", "kick", 20, tk = "hh_b4"}, {"SH", "thrust", 25, tk = "hh_b43"}}},
	["Paul Phoenix"] = {lh = "pl_df2", up = 13, {false, {"L", "left", 7, tk = "pl_1"}, {"LL", "right", 12, tk = "pl_12"}, {"LLL", "thrust", 7, tk = "pl_123"}}, {"1,2,3,1,2", "L", "LL", "LLL", {"LLLL", "left", 9, tk = "pl_1231"}, {"LLLLL", "straight", 30, tk = "pl_12312"}},
		{"f+2,3,1", {"f", "right", 12, tk = "pl_f2"}, {"fH", "kick", 16, tk = "pl_f23"}, {"fHL", "hook", 22, tk = "pl_f231"}}, {"df+1,1,2", {"s", "left", 13, tk = "pl_df1"}, {"sL", "left", 9, tk = "pl_df11"}, {"sLL", "straight", 22, tk = "pl_df112"}},
		{"df+3,4", {"F", "knee", 14, tk = "pl_df3"}, {"FH", "thrust", 17, tk = "pl_df34"}}, {"3,2", {"S", "kick", 16, tk = "pl_3"}, {"SL", "cross", 17, tk = "pl_32"}}},
	-- Smash Bros. Melee: the jabs, tilts and smashes with their damage there
	["Captain Falcon"] = {lh = "ca_raptor", up = 20, part = 0.5, last = 1, does = "From Smash Bros. Melee.", {false, {"L", "left", 2, tk = "ca_jab1"}, {"LL", "right", 3, tk = "ca_jab2"}, {"LLL", "knee2", 8, tk = "ca_knee"}},
		{"Forward Tilt", {"f", "round", 11, tk = "ca_fkick"}}, {"Up Tilt", {"s", "axe", 13}}, {"Down Smash, both sides", {"S", "legs", 18, tk = "ca_dsmash"}, {"SH", "boot2", 16}}},
	["Mario"] = {lh = "mr_usmash", up = 20, part = 0.5, last = 1, does = "From Smash Bros. Melee.", {false, {"L", "left", 3, tk = "mr_jab1"}, {"LL", "right", 2, tk = "mr_jab2"}, {"LLL", "boot", 5, tk = "mr_jab3"}},
		{"Forward Tilt", {"f", "round", 9}}, {"Up Tilt", {"s", "upper", 8, "launch"}}, {"Down Smash, both sides", {"S", "legs", 16, tk = "mr_dsmash"}, {"SH", "boot2", 12}}},
	-- Naruto Storm Generations, the young Lee: nine blows, and after the fourth three ways on. LLLLH is up, d down, n sideways; r is out of a dash
	["Rock Lee"] = {lh = "le_cmb12", up = 20, part = 0.6, last = 1, does = "From Naruto Storm Generations.",
		{"Strong Fist, 9 hits", {"L", "le_cmb00", 6.8}, {"LL", "le_cmb01", 4}, {"LLL", "le_cmb02", 3}, {"LLLL", "le_cmb03", 2.5}, {"LLLLL", "le_cmb04", 1}, {"LLLLLL", "le_cmb05", 5}, {"LLLLLLL", "le_cmb06", 5},
			{"LLLLLLLL", "le_cmb07", 1, "crumple", {stun = 900}}, {"LLLLLLLLL", "le_cmb08", 6}},
		{"Up: launcher", "L", "LL", "LLL", "LLLL", {"LLLLH", "le_cmb09", 2}, {"LLLLHL", "le_cmb10", 1}, {"LLLLHLL", "le_cmb11", 1}, {"LLLLHLLL", "le_cmb12", 5, "launch"}},
		{"Down: guard breaker", "L", "LL", "LLL", "LLLL", {"d", "le_cmb13", 1}, {"dL", "le_cmb14", 1}, {"dLL", "le_cmb15", 8, "trip", {through = true}}, adv = true},
		{"Side: nunchaku rush", "L", "LL", "LLL", "LLLL", {"n", "le_cmb16", 1}, {"nL", "le_cmb17", 1}, {"nLL", "le_cmb18", 1}, {"nLLL", "le_cmb19", 1}, {"nLLLL", "le_cmb20", 1},
			{"nLLLLL", "le_cmb21", 1}, {"nLLLLLL", "le_cmb20", 1}, {"nLLLLLLL", "le_cmb21", 1}, {"nLLLLLLLL", "le_cmb20", 1}, {"nLLLLLLLLL", "le_cmb21", 1}, {"nLLLLLLLLLL", "le_cmb22", 1}, {"nLLLLLLLLLLL", "le_cmb23", 5, "launch"}, adv = true},
		{"Dash kicks", {"r", "le_cmr00", 3}, {"rL", "le_cmr01", 3}, {"rLL", "le_cmr02", 3}, {"rLLL", "le_cmr03", 6, "trip"}, adv = true}},
	["King"] = {lh = "kg_df2", up = 12, {false, {"L", "left", 7, tk = "kg_1"}, {"LL", "right", 15, tk = "kg_12"}, {"LLL", "hook", 10, tk = "kg_121"}},
		{"f+2,2,2", {"f", "right", 12, tk = "kg_f2"}, {"fL", "right", 14, tk = "kg_f22"}, {"fLL", "straight", 21, tk = "kg_f222"}}, {"b+1,2", {"s", "left", 13, tk = "kg_b1"}, {"sL", "cross", 18, tk = "kg_b12"}}, {"b+1,4", "s", {"sH", "thrust", 25, tk = "kg_b14"}},
		{"df+3,4", {"F", "knee", 17, tk = "kg_df3"}, {"FH", "kick", 17, tk = "kg_df34"}}, {"df+4,3,4", {"S", "low", 10, tk = "kg_df4"}, {"SH", "kick", 14, tk = "kg_df43"}, {"SHH", "thrust", 23, tk = "kg_df434"}}},
}
local STEP = {L = "L1", LL = "L2", LLL = "L3", LLH = "finisher"}
local FIRST = {f = "Forward + Square", s = "Side + Square", F = "Forward + Triangle", S = "Side + Triangle", d = "Down + Square", n = "Side + Square", r = "Dash, then Square"}
for name, rows in pairs(STRINGS) do
	local st = COMBAT.find(name)
	st.rows = st.rows or {}
	local own = {LH = m(rows.lh and COMBAT.ANIM[rows.lh] and rows.lh or "upper", "launch", rows.up * 0.3, "Launcher")} -- lh: his own launcher from his game, when it is installed
	for _, t in ipairs(rows) do
		local row, last, n = {(rows.does and "" or "String ") .. (t[1] or "")}, "", table.getn(t)
		for i = 2, n do
			local s = t[i]
			if type(s) == "table" then
				local key, ends = s[1], i == n and t[1]
				local anim = s.tk and COMBAT.ANIM[s.tk] and s.tk or s[2] -- tk: the animation of that blow from his own game (Tekken 6, Melee), when it is installed (imported.lua)
				local a = m(anim, "crumple", s[3] * (rows.part or 0.3), nil, {stun = 0})
				if ends then a = m(anim, s[4] or s[2] == "low" and "trip" or "fall", s[3] * (rows.last or 0.45), t[1], {finish = s[4] ~= "launch"}) end
				for k, v in pairs(s[5] or {}) do a[k] = v end
				a.how, a.tap = "Square", "Tap"
				if key == last .. "H" then a.how, a.tap = "Triangle", "Hold" end
				a.how = FIRST[key] or a.how
				own[key], s = a, key
			end
			last = s
			table.insert(row, STEP[s] or s)
		end
		if t[1] and not t.hidden then
			row.adv = t.adv or FIRST[row[2]] ~= nil
			row.does = rows.does or "His own from Tekken 6: 1 and 2 are punches, 3 and 4 kicks."
			table.insert(st.rows, row)
		end
	end
	st.strings, st.light, st.flow = own, {own.L, own.LL, own.LLL}, nil
end

local function explain(id, how, name) COMBAT.HOW[id], COMBAT.BUTTONS[id] = {how, name}, how end -- for the guide
explain("ten1", "Dash, then Triangle")
for i = 2, 10 do explain("ten" .. i, "any button") end

-- ============================================================ Captain Falcon's alone: he juggles. His combos as in Smash Bros. Melee:
-- a launcher (Raptor Boost, neutral air, down throw, stomp), up airs, and the knee at the end, which only hurts when it is in time
local FALCON = COMBAT.find("Captain Falcon")
local own = FALCON.special
local WEAK = m("knee2", "fall", 6, "Weak knee")
own.upair, own.fair = m("boot2", "launch", 5, "Up Air"), m("knee2", "fall", 18, "Knee Smash", {fx = SPARK}) -- up air: 13 there, but four in a row would end any fight
own.dive = m("upper", "fall", 17, "Falcon Dive", {fx = FIRE})
own.throw = m("knee2", "launch", 7, "Down Throw", {through = true, throw = true})
own.jumpkick = m("stomp", "launch", 16, "Stomp", {fx = FIRE})
own.jumpin = m("boot", "launch", 7, "Neutral Air")
own.bair = m("smash2", "fall", 14, "Back Air")
FALCON.jumpkick, FALCON.jumpin = own.jumpkick, own.jumpin
FALCON.jumps = function(q) -- Triangle in a jump: the stick forward the knee, back the back air, else the stomp
	if q.heavy and q.y > 0.6 then return own.fair, "fair" end
	if q.heavy and q.y < -0.6 then return own.bair, "bair" end
end
FALCON.dir = {Lf = m("round", "fall", 11, "Forward Tilt"), Ls = m("axe", "fall", 13, "Up Tilt"), Tf = own.tornado, Ts = own.dsmash, Tb = own.splits}
FALCON.step = 240 -- the fastest of them: dashes farther, and sooner again
FALCON.run = {t = 640, L = m("ram", "launch", 10, "Dash Attack"), T = own.demon, C = own.wind}
FALCON.air = function(press, heavy, n, late) -- n = blows in the air so far, late = ms between the last hit and the press
	if press.script and not press.id then return nil end
	if press.id == "upair" or not press.id and not heavy and n < 4 then return own.upair, "upair" end
	if press.id == "tomb" then return own.dive, "dive" end
	if press.script or late > -200 and late < 320 then return own.fair, "fair" end
	return WEAK, "weak"
end
table.insert(FALCON.rows, {"Up air ladder", "wind", "upair", "upair", "upair", "fair", does = "Raptor Boost, up airs, knee. The knee has to come right after the last hit."})
table.insert(FALCON.rows, {"Neutral air to knee", "jumpin", "upair", "upair", "fair", adv = true, does = "The way in: jump at them and keep them up."})
table.insert(FALCON.rows, {"Down throw to knee", "throw", "upair", "fair", adv = true, does = "Goes through a guard."})
table.insert(FALCON.rows, {"Stomp to knee", "jumpkick", "fair", adv = true, does = "Short, and it hurts."})

-- ============================================================ Mario's alone, from Smash Bros. Melee too: up airs, and the meteor punch
local MARIO = COMBAT.find("Mario")
local his = MARIO.special
his.mair, his.meteor = m("boot2", "launch", 5, "Up Air"), m("smash", "fall", 15, "Meteor Punch", {fx = FIRE})
his.mback = m("kick", "fall", 11, "Back Air")
his.throw = m("hook", "fall", 12, "Back Throw", {through = true, throw = true})
his.rise = m("super", "fall", 13, "Super Jump Punch", {safe = true})
MARIO.jumpkick, MARIO.jumpin = m("stomp", "crumple", 10, "Drill Kicks", {stun = 900}), m("boot", "fall", 12, "Neutral Air")
MARIO.jumps = function(q)
	if q.heavy and q.y > 0.6 then return his.meteor, "meteor" end
	if q.heavy and q.y < -0.6 then return his.mback, "mback" end
end
MARIO.dir = {Lf = m("round", "fall", 9, "Forward Tilt"), Ls = m("upper", "launch", 8, "Up Tilt"), Tf = MARIO.heavy, Ts = his.splits, Tb = his.tomb}
MARIO.run = {t = 480, L = m("legs", "launch", 9, "Dash Attack"), T = MARIO.heavy, C = his.twist}
MARIO.air = function(press, heavy, n)
	if press.script and not press.id then return nil end
	if press.id == "mair" or not press.id and not heavy and n < 3 then return his.mair, "mair" end
	if press.id == "demon" then return his.rise, "rise" end
	return his.meteor, "meteor"
end
table.insert(MARIO.rows, {"Up tilt to meteor", "s", "mair", "mair", "meteor", adv = true, does = "Up tilt, up airs, and down with a punch."})
table.insert(MARIO.rows, {"Tornado to meteor", "twist", "mair", "meteor", adv = true, does = "The tornado throws them up."})

-- ============================================================ Rock Lee's alone, from Naruto Storm Generations: kicks in the air, the lotus,
-- and the open gates as his super
local LEE = COMBAT.find("Rock Lee")
local lee = LEE.special
for i, t in ipairs({{"le_cma00", 2.5}, {"le_cma01", 2}, {"le_cma02", 2.5}, {"le_cma03", 2.2}, {"le_cma04", 2.1}}) do lee["sky" .. i] = m(t[1], "launch", t[2], "Air hit") end
lee.sky6 = m("le_cma05", "fall", 9, "Smash down")
for i, t in ipairs({{"snap", 5.5}, {"left", 6}, {"right", 6.5}, {"jab", 3}, {"smash2", 3}}) do lee["gate" .. i] = m(t[1], "crumple", t[2] * 0.6, "Gate " .. i, {stun = 0}) end
lee.gate6 = m("super", "launch", 5, "Gate 6")
lee.reverse = m("axe", "fall", 16, "Reverse Lotus", {through = true, fx = BLAST})
LEE.super, LEE.shout = {"gate1", "gate2", "gate3", "gate4", "gate5", "gate6", "sky1", "sky2", "sky5", "reverse"}, "THE GATES OPEN"
LEE.step, LEE.jumpkick = 240, lee.splits
LEE.run = {t = 640, L = LEE.strings.r, T = lee.splits, C = lee.wind, keys = "r"}
LEE.branch = function(c) -- the fifth blow with the stick
	if c.y > 0.6 then return "LLLLH" end
	if c.y < -0.6 then return "d" end
	if math.abs(c.x) > 0.6 then return "n" end
end
LEE.air = function(press, heavy, n)
	if press.script and not press.id then return nil end
	if press.script and lee[press.id] then return lee[press.id], press.id end
	if heavy or press.id or n > 4 then return lee.sky6, "sky6" end
	return lee["sky" .. n + 1], "sky" .. n + 1
end
table.insert(LEE.rows, 1, {"Six in the air", "tomb", "sky1", "sky2", "sky3", "sky4", "sky5", "sky6", does = "Up with them, five blows, and back down. Triangle ends it sooner."})
for i = 1, 6 do explain("sky" .. i, "Square", i == 6 and "Smash down" or "Air hit") end
for id, name in pairs({whirl = "Second kick", lotus = "Lotus slam"}) do explain(id, "(by itself)", name) end
explain("mair", "Square", "Up Air")
explain("meteor", "Triangle", "Meteor Punch")
explain("twist", "Back + Circle", "Mario Tornado")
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
		if b == LIGHT and run.keys then return {id = run.keys, mv = run.L, keys = run.keys} end -- the first of a string
		if b == LIGHT then return {id = "run", mv = run.L} end
		if b == TRIANGLE then return {id = "run", mv = run.T} end
		return run.C and {id = "run", mv = run.C} or nil
	end
	if b == CIRCLE then return nil end
	local p = other(c)
	if p then return {id = "side", mv = OTHER, p = p} end
	if st.branch and c.chain and (c.keys == "LLLL" and not c.more or c.keys == "LLL" and c.more) and not c.full then
		local key = st.branch(c)
		if key then return {id = key, mv = st.strings[key], keys = key} end
	end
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
		if key and own[key] then return {id = key, mv = own[key], keys = key} end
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
