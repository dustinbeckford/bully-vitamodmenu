-- levels of the opponents, Mokujin and going steady (level.lua, together.lua, foe.lua with combat.lua and tekken.lua), against a small world of its own.
--   vluac -r test/level.lua [folder of the files]
local DIR = arg and arg[1] or "menu/"
local function has(s, w) return string.find(s, w, 1, true) ~= nil end
T, LOG, MISSION, BUSY = 0, {}, false, nil
P = {[0] = {x = 0, y = 0, hp = 200, max = 200}} -- the people: 0 is Jimmy
local function log(s) table.insert(LOG, s) end
local function count(w) local n = 0 for _, s in ipairs(LOG) do if has(s, w) then n = n + 1 end end return n end
GetTimer = function() return T end Wait = function() end
PlayerGetPosXYZ = function() return P[0].x, P[0].y, 0 end PedGetPosXYZ = function(p) return P[p].x, P[p].y, 0 end
PedIsValid = function(p) return P[p] ~= nil end PedIsDead = function(p) return P[p].hp <= 0 end
PedGetHealth = function(p) return P[p].hp end PedSetHealth = function(p, v) P[p].hp = math.min(v, P[p].max) end
PedGetMaxHealth = function(p) return P[p].max end PedSetMaxHealth = function(p, v) P[p].max = v end
PlayerGetHealth = function() return P[0].hp end PlayerSetHealth = function(v) P[0].hp = v end
PedSetMinHealth = function(p, v) P[p].min = v end
PedGetFaction = function(p) return P[p].k end PedIsModel = function(p, m) return P[p].m == m end
PedIsInCombat = function(p) return P[p].fight end PedGetTargetPed = function(p) return P[p].at or -1 end
PedSetDamageGivenMultiplier = function(p, t, v) assert(t == 2) P[p].hit = v end
PedFindInAreaXYZ = function(x, y, z, r) local t = {true} for p, e in pairs(P) do if p ~= 0 and (e.x - x) ^ 2 + (e.y - y) ^ 2 <= r * r then table.insert(t, p) end end return unpack(t) end
PedGetPedToTypeAttitude = function(p) return P[p].att or 2 end PedSetPedToTypeAttitude = function(p, t, v) assert(t == 13) P[p].att = v end
PedClearObjectives = function(p) P[p].fight, P[p].at = false, nil end PedClearHasAggressed = function() end
PedAttack = function(p, q) P[p].fight, P[p].at = true, q log("attack " .. p .. " " .. q) end
PedSetStationary = function(p, v) P[p].still = v end PedIgnoreStimuli = function() end
PedIsInAnyVehicle = function() return false end PlayerIsInAnyVehicle = function() return CAR end MissionActive = function() return MISSION end
PedFaceObjectNow = function() end LoadAnimationGroup = function(g) log("load " .. g) end CameraFade = function() end
PedMoveToXYZ = function(p, s, x, y) P[p].to = {x, y} end
PedSetActionNode = function(p, path) P[p].node, P[p].till = path, T + 700 log("node " .. p .. " " .. path) end
PedIsPlaying = function(p, path) -- his own fighter is G_Melee_A, unless he is in one of the moves
	local e = P[p] local at = e.node and T < (e.till or 0) and e.node or "/Global/" .. (e.tree or "G_Melee_A") .. "/x"
	return has(at, path)
end
local function try(f, ...) if type(f) ~= "function" then return false end return pcall(f, unpack(arg)) end
BM = {me = 0, S = {levels = "Normal", foes = "Normal"}, try = try, yes = function(f, ...) local ok, v = try(f, unpack(arg)) return ok and v and v ~= 0 end, notify = function(s) log("note " .. s) end,
	num = function(f, ...) local ok, v = try(f, unpack(arg)) if ok and type(v) == "number" then return v end end, onGround = function() return false end, send = function() end, whole = math.floor}
BM.is = BM.yes
UI = {toast = function(a, b) log("toast " .. a .. ": " .. (b or "")) end}
local XP, LV = 0, 1
LIFE = {level = function() return LV end, earn = function(n) XP = XP + n end}
LOCK = {target = function() end} BM.down = function() end
TRAIN = {on = function() return false end} FIGHT = {shout = function() end}
dofile(DIR .. "imported.lua") dofile(DIR .. "combat.lua") dofile(DIR .. "street.lua") dofile(DIR .. "tekken.lua") dofile(DIR .. "level.lua") dofile(DIR .. "together.lua") dofile(DIR .. "foe.lua")
STREET.start({S = {st_guard = "Off"}, me = function() return 0 end, notify = BM.notify})
COMBAT.advanced = function() return true end
local function run(ms, f) local to = T + ms while T < to do T = T + 33 LEVELS.update(T) TOGETHER.update(T) MOKUJIN.update(T) FOE.update(T) if f then f() end end end

-- ============================================================ levels
run(700)
local KIND = {Nerd = 1, Jock = 2, Greaser = 4, Preppy = 5, Student = 6, Bully = 11, Prefect = 0, Police = 7}
local function average(kind, lv) -- level, health and damage of thirty of them
	LV = lv
	local l, hp, hit = 0, 0, 0
	for i = 1, 30 do
		P[5] = {x = 1, y = 0, hp = 100, max = 100, k = KIND[kind], fight = true, at = 0}
		LEVELS.undo() T = T + 400 LEVELS.update(T)
		l, hp, hit = l + LEVELS.of(5), hp + P[5].max, hit + P[5].hit
		assert(P[5].hp == P[5].max, "somebody unhurt stays unhurt")
	end
	return l / 30, hp / 30, hit / 30
end
for _, lv in ipairs({1, 10, 30, 50}) do
	local n, nh, nd = average("Nerd", lv) local b, bh, bd = average("Bully", lv) local g, gh, gd = average("Greaser", lv)
	print("Jimmy " .. lv, "nerd " .. n .. " " .. nh .. " x" .. nd, "bully " .. b .. " " .. bh .. " x" .. bd, "greaser " .. g .. " " .. gh .. " x" .. gd)
	assert(n < b and b < g and nh < bh and bh < gh and nd < bd and bd < gd, "the order of the groups")
	assert(nh >= 70 and gh <= 300 and gd <= 2)
	if lv == 1 then assert(nh < 100 and bh < 125) end
end
local _, low = average("Bully", 1) local _, high = average("Bully", 40) assert(high > low * 1.4, "stronger with Jimmy's level")
-- hurt already: the same part of his health; and everything goes back for a mission
LV = 20 LEVELS.undo() P[5] = {x = 1, y = 0, hp = 50, max = 100, k = 4, fight = true, at = 0} run(700)
assert(P[5].max > 140 and math.abs(P[5].hp / P[5].max - 0.5) < 0.02, P[5].hp .. "/" .. P[5].max) assert(has(LEVELS.name(5), "LV ") and has(LEVELS.name(5), "Greaser")) assert(math.abs(LEVELS.size(5) - P[5].max / 100) < 0.01)
local was = P[5].max LV = 50 run(700) assert(P[5].max == was, "not while he fights him")
MISSION = true run(700) assert(P[5].max == 100 and P[5].hp == 50 and P[5].hit == 1 and LEVELS.of(5) == nil and LEVELS.name(5) == "Greaser", P[5].max) MISSION = false
-- left alone: who has nothing to do with Jimmy, and everybody when it is off
P[5] = {x = 1, y = 0, hp = 100, max = 100, k = 4} run(700) assert(P[5].max == 100 and LEVELS.of(5), "only a level") BM.S.levels = "Off" P[5].fight, P[5].at = true, 0 run(700) assert(P[5].max == 100 and not LEVELS.of(5) and LEVELS.edge(5) == 0)
BM.S.levels = "Hard" run(700) local hard = P[5].max BM.S.levels = "Normal" run(700) assert(hard >= P[5].max and P[5].max > 100, "hard is harder") BM.S.levels = "Off" run(700) assert(P[5].max == 100) BM.S.levels = "Normal"
-- the same number, somebody else
run(700) P[5] = {x = 1, y = 0, hp = 80, max = 80, k = 1, fight = true, at = 0} run(700) assert(LEVELS.name(5) ~= "Greaser" and has(LEVELS.name(5), "Nerd") and P[5].max < 240) print("levels ok")

-- ============================================================ going steady
P = {[0] = P[0]} LEVELS.undo() LOG = {}
local GIRL = {n = "Zoe", m = 48} local who, DONE, OUT, GAVE = GIRL, {}, nil, 0
local PLACES = {{"A", 0, 100, 0}, {"B", 0, 300, 0}, {"C", 150, 100, 0}, {"D", 900, 900, 0}}
local went, ended, boost
local applied = 0
TOGETHER.start({apply = function() applied = applied + 1 end, partner = function() return who end, name = function(p) return p.n end, is = function(q, p) return P[q].m == p.m end, once = function(p, w) if DONE[w] then return false end DONE[w] = true return true end,
	did = function(p, w) return DONE[w] end, out = function() return OUT end, go = function(p, l, mode) went = {l, mode} end, places = function() return PLACES end, favourite = function() return PLACES[1] end,
	pay = function() return true end, give = function(c) GAVE = GAVE + c end, job = function(f) f(function(ms) T = T + ms end) end, close = function() end, team = function() log("team") end, finish = function(o, text, good) ended = {text, good} OUT = nil end})
P[7] = {x = 3, y = 0, hp = 100, max = 100, m = 48, k = 6, att = 0, fight = true, at = 0} -- the story has turned everybody against him
run(600) assert(P[7].att == 4 and not P[7].fight and STREET.mine(7) and LEVELS.of(7) == nil, "never against him") assert(GAVE >= 300 and GAVE <= 1000, GAVE) local g = GAVE run(3000) assert(GAVE == g, "one present a day")
P[7].att = 1 run(600) assert(P[7].att == 4) -- again and again
P[8] = {x = 2, y = 0, hp = 100, max = 100, k = 4, fight = true, at = 0} run(5000) assert(P[7].fight and P[7].at == 8, "stands up for him") assert(count("toast Zoe") == 2, count("toast Zoe")) P[8] = nil P[7].fight, P[7].at = false, nil
MISSION = true P[7].att = 0 run(900) assert(P[7].att == 0 and not STREET.mine(7), "a mission has its own roles") MISSION = false run(900) assert(P[7].att == 4)
who = nil P[7].att = 0 run(900) assert(P[7].att == 0 and not STREET.mine(7), "only the one") who = GIRL
P[7].x = 400 run(900) assert(not STREET.mine(7)) P[7].x = 3
local items = TOGETHER.items(GIRL) assert(table.getn(items) == 7 and has(items[1][4], "Races")) table.remove(items, 1) assert(applied >= 1)
items[1][2]() assert(went[1] == nil and went[2] == "stay") items[2][2]() assert(went[2] == "day" and table.getn(went[1]) == 3 and went[1][1] == PLACES[1] and went[1][2] ~= went[1][3]) items[3][2]() assert(went[2] == "race" and went[1][1] == PLACES[1])
items[4][2]() assert(LOG[table.getn(LOG)] == "note Meet Zoe first") items[5][2]() assert(not DONE.study)
OUT = {p = GIRL, ped = 7} P[0].hp = 20 items[4][2]() assert(P[0].hp == 200 and DONE.meal and items[4][3]() == "done today") P[0].hp = 20 items[4][2]() assert(P[0].hp == 20, "once") P[0].hp = 200
assert(TOGETHER.boost() == 0) items[5][2]() assert(TOGETHER.boost() == 0.25) T = T + 700000 assert(TOGETHER.boost() == 0) items[6][2]() assert(count("team") == 1)
local function race(jimmy, her) -- metres a second
	P[0].x, P[0].y, P[7].x, P[7].y = 0, 0, 1, 0 ended = nil OUT = {p = GIRL, ped = 7, mode = "race", place = PLACES[1]} local o, x0 = OUT, XP
	for i = 1, 8000 do T = T + 33 TOGETHER.race(o, T) if ended then return ended, XP - x0 end if P[7].to then P[0].y, P[7].y = P[0].y + jimmy * 0.033, P[7].y + her * 0.033 end end
end
local e, xp = race(7, 5) assert(has(e[1], "You won") and e[2] and xp == 100) P[7].to = nil e, xp = race(4, 5) assert(has(e[1], "Too slow") and xp == 40) P[7].to = nil e = race(0, 0) assert(has(e[1], "draw")) CAR = true P[7].to = nil e = race(7, 5) assert(has(e[1], "On foot") and not e[2]) CAR = false P[0].y = 0 print("going steady ok")

-- what everybody is good for
local ids = {} for _, n in ipairs({"Zoe", "Beatrice", "Lola", "Pinky", "Mandy", "Gord", "Kirby", "Cornelius", "Vance", "Trent"}) do
	who = {n = n, m = 48} assert(TOGETHER.about(who) ~= "", n) local k = 0
	for _, id in ipairs({"race", "study", "cars", "gift", "cheer", "money", "hit", "xp", "bribe", "crew"}) do if TOGETHER.perk(id) > 0 then k = k + 1 assert(not ids[id]) ids[id] = n end end assert(k == 1, n)
end
who = nil assert(TOGETHER.perk("race") == 0) who = {n = "Cornelius", m = 48} assert(TOGETHER.boost() > 0.09 and TOGETHER.boost() < 0.11) who = GIRL
-- the team-up
local KEY, TARGET, played = {}, nil, nil
BM.down = function(b) return KEY[b] end LOCK = {target = function() return TARGET end} COMBAT.play = function(t) played = t[1] end COMBAT.free = function() end COMBAT.hurt = function(p, n) P[p].hp = P[p].hp - n end COMBAT.knock = function(_, p) log("knock " .. p) end COMBAT.stun = function(_, p, ms) log("stun " .. p .. " " .. ms) end
P = {[0] = {x = 0, y = 0, hp = 200, max = 200}, [7] = {x = 6, y = 4, hp = 100, max = 100, m = 48, k = 6, tree = "GS_Female_A"}, [8] = {x = 2, y = 0, hp = 100, max = 100, k = 11, at = 0, fight = true}}
PedSetPosXYZ = function(p, x, y) P[p].x, P[p].y = x, y end TARGET = 8 run(900) assert(STREET.partner == 7 and count("TEAM UP") == 0) assert(count("note Team-up ready") == 1) BM.S.foes = "Off"
local function duo() LOG, played = {}, nil KEY[12], KEY[3] = true, true run(100) KEY[3] = nil run(2500) KEY[12] = nil end
local h0 = P[8].hp duo() assert(played == "heavy" and h0 - P[8].hp == 16 and count("knock 8") == 1 and count("stun 8 1300") == 1 and has(LOG[1] .. LOG[2] .. LOG[3], "node 7"), table.concat(LOG, " | "))
assert(P[7].x < 2 and P[7].y > 0.5, "next to Jimmy") assert(count("node 7 /Global/GS_Female_A") == 1, "and back into her own moves")
duo() assert(not played and count("note Team-up: ") == 1, "not at once again") run(25000) P[7].x = 14 duo() assert(not played, "too far") P[7].x = 1 TARGET = nil duo() assert(not played and not TOGETHER.held()) TARGET = 8 MISSION = true duo() assert(not played) MISSION = false run(900) P[8].hp = 5 duo() assert(not played and P[8].hp <= 0, "he went down at the first blow") P[8].hp = 100 run(26000) P[7].tree = "nobody" run(2000) duo() assert(played == "heavy" and count("node 7") == 0, "an unknown fighter is left alone") BM.S.foes = "Normal" KEY = {} TARGET = nil print("team-up ok")

-- ============================================================ Mokujin
for _, st in ipairs(COMBAT.STYLES) do if st.light then
	local rows = MOKUJIN.rowsOf(st) assert(table.getn(rows) >= 4, st.name)
	for _, r in ipairs(rows) do assert(r[1] and table.getn(r) <= 10) for _, mv in ipairs(r) do assert(type(mv[1]) == "string" and type(mv[2]) == "string" and mv[3] > 0, st.name) end end
end end
assert(table.getn(MOKUJIN.rowsOf(COMBAT.find("Mishima (Kazuya)"))) > 8, "his strings as well")
P = {[0] = {x = 0, y = 0, hp = 200, max = 200}, [9] = {x = 1.3, y = 0, hp = 100, max = 100, k = 2}} who = nil LOG = {} BM.busy = "the fight club" TRAIN.on = function() return true end
local big = {}
MOKUJIN.start({ped = function() return 9 end, again = function() end, shout = function(a, b) table.insert(big, a .. "|" .. b) end})
assert(count("load ") == 6 and P[9].hp == 260 and MOKUJIN.who() and big[1] == "ROUND 1|Fights like: " .. MOKUJIN.who()) assert(not MOKUJIN.fighting()) run(1000) assert(count("node 9") == 0, "not before the bell")
local seen, styles = {}, 0
local function moves(st) local t = {} for _, r in ipairs(MOKUJIN.rowsOf(COMBAT.find(st))) do for _, mv in ipairs(r) do mv = mv.alt or mv t["node 9 /Global/" .. mv[1] .. (mv[4] or "/Offense/") .. mv[2]] = true end end return t end
for round = 1, 12 do
	local name, n = MOKUJIN.who(), 0 assert(not seen.last or seen.last ~= name, "somebody else every round") seen.last = name if not seen[name] then seen[name] = true styles = styles + 1 end
	LOG = {} run(16000) local ok = moves(name) ok["node 9 /Global/G_Melee_A"] = true -- and back into his own
	for _, s in ipairs(LOG) do if has(s, "node 9") then assert(ok[s], name .. ": " .. s) n = n + 1 end end assert(n >= 8, name .. " only " .. n)
	if math.mod(round, 2) == 1 then P[9].hp = 10 else P[0].hp = 12 end run(200) assert(has(big[table.getn(big)], "K.O.") and not MOKUJIN.fighting()) LOG = {} run(2000) assert(count("Offense") == 0, "nobody hits after the bell") run(2300)
	assert(P[0].hp == 200 and P[9].hp == 260 and MOKUJIN.fighting())
end
local won, lost, n = MOKUJIN.score() assert(won == 6 and lost == 6 and n == 13 and styles >= 5, styles) local name = MOKUJIN.who() MOKUJIN.skip() assert(MOKUJIN.who() ~= name) MOKUJIN.stop() assert(not MOKUJIN.on() and not MOKUJIN.rows()) LOG = {} run(5000) assert(count("node") <= 1, "quiet afterwards")
print("mokujin ok, " .. styles .. " styles in twelve rounds")
